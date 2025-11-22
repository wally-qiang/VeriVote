;; title: VeriVote
;; version: 1.0.0
;; summary: Decentralized endorsement platform for professional capabilities
;; description: Implements stake-weighted peer validation and on-chain reputation accreditation mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-stake (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-weight (err u105))
(define-constant err-self-endorsement (err u106))
(define-constant err-already-endorsed (err u107))
(define-constant err-invalid-skill (err u108))

;; Minimum stake required to create endorsements (in microSTX)
(define-constant min-endorsement-stake u1000000) ;; 1 STX

;; data vars
(define-data-var next-skill-id uint u1)
(define-data-var next-endorsement-id uint u1)
(define-data-var platform-active bool true)

;; data maps

;; User profiles with reputation scores
(define-map user-profiles
    principal
    {
        reputation-score: uint,
        total-endorsements-received: uint,
        total-endorsements-given: uint,
        stake-balance: uint,
        joined-at: uint
    }
)

;; Skills registry - tracks all registered skills
(define-map skills
    uint ;; skill-id
    {
        name: (string-ascii 50),
        description: (string-utf8 200),
        created-by: principal,
        created-at: uint,
        active: bool
    }
)

;; User skills - tracks which skills users claim to have
(define-map user-skills
    { user: principal, skill-id: uint }
    {
        level: uint, ;; 1-5 proficiency level
        endorsement-count: uint,
        total-stake-weight: uint,
        claimed-at: uint
    }
)

;; Endorsements - tracks peer validations
(define-map endorsements
    uint ;; endorsement-id
    {
        endorser: principal,
        endorsed: principal,
        skill-id: uint,
        stake-amount: uint,
        weight: uint, ;; calculated based on endorser's reputation
        comment: (string-utf8 500),
        created-at: uint,
        active: bool
    }
)

;; Track if user A has endorsed user B for a specific skill
(define-map endorsement-tracking
    { endorser: principal, endorsed: principal, skill-id: uint }
    uint ;; endorsement-id
)

;; Skill name to ID mapping for easy lookup
(define-map skill-names
    (string-ascii 50)
    uint
)

;; public functions

;; Initialize or update user profile
(define-public (register-user)
    (let
        (
            (existing-profile (map-get? user-profiles tx-sender))
        )
        (match existing-profile
            profile (ok false) ;; User already registered
            (begin
                (map-set user-profiles tx-sender {
                    reputation-score: u0,
                    total-endorsements-received: u0,
                    total-endorsements-given: u0,
                    stake-balance: u0,
                    joined-at: stacks-block-height
                })
                (ok true)
            )
        )
    )
)

;; Register a new skill in the platform
(define-public (register-skill (name (string-ascii 50)) (description (string-utf8 200)))
    (let
        (
            (skill-id (var-get next-skill-id))
            (existing-skill (map-get? skill-names name))
        )
        (asserts! (is-none existing-skill) err-already-exists)
        (map-set skills skill-id {
            name: name,
            description: description,
            created-by: tx-sender,
            created-at: stacks-block-height,
            active: true
        })
        (map-set skill-names name skill-id)
        (var-set next-skill-id (+ skill-id u1))
        (ok skill-id)
    )
)

;; Claim a skill for your profile
(define-public (claim-skill (skill-id uint) (level uint))
    (let
        (
            (skill (unwrap! (map-get? skills skill-id) err-not-found))
            (user-skill-key { user: tx-sender, skill-id: skill-id })
            (existing-claim (map-get? user-skills user-skill-key))
            (existing-profile (map-get? user-profiles tx-sender))
        )
        (asserts! (get active skill) err-invalid-skill)
        (asserts! (and (>= level u1) (<= level u5)) err-invalid-weight)
        (asserts! (is-none existing-claim) err-already-exists)

        ;; Ensure user is registered
        (if (is-none existing-profile)
            (map-set user-profiles tx-sender {
                reputation-score: u0,
                total-endorsements-received: u0,
                total-endorsements-given: u0,
                stake-balance: u0,
                joined-at: stacks-block-height
            })
            true
        )

        (map-set user-skills user-skill-key {
            level: level,
            endorsement-count: u0,
            total-stake-weight: u0,
            claimed-at: stacks-block-height
        })
        (ok true)
    )
)

;; Deposit stake to endorsement pool
(define-public (deposit-stake (amount uint))
    (let
        (
            (profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
            (current-stake (get stake-balance profile))
        )
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set user-profiles tx-sender
            (merge profile { stake-balance: (+ current-stake amount) })
        )
        (ok true)
    )
)

;; Withdraw stake from endorsement pool
(define-public (withdraw-stake (amount uint))
    (let
        (
            (profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
            (current-stake (get stake-balance profile))
        )
        (asserts! (>= current-stake amount) err-insufficient-stake)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set user-profiles tx-sender
            (merge profile { stake-balance: (- current-stake amount) })
        )
        (ok true)
    )
)

;; Endorse a user for a specific skill with stake
(define-public (endorse-skill
    (endorsed principal)
    (skill-id uint)
    (stake-amount uint)
    (comment (string-utf8 500))
)
    (let
        (
            (endorsement-id (var-get next-endorsement-id))
            (endorser-profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
            (endorsed-profile (unwrap! (map-get? user-profiles endorsed) err-not-found))
            (skill (unwrap! (map-get? skills skill-id) err-not-found))
            (user-skill-key { user: endorsed, skill-id: skill-id })
            (user-skill (unwrap! (map-get? user-skills user-skill-key) err-not-found))
            (tracking-key { endorser: tx-sender, endorsed: endorsed, skill-id: skill-id })
            (existing-endorsement (map-get? endorsement-tracking tracking-key))
            (current-stake (get stake-balance endorser-profile))
            ;; Calculate weight based on reputation (reputation/100 + 1, min 1)
            (endorser-weight (+ u1 (/ (get reputation-score endorser-profile) u100)))
        )
        ;; Validations
        (asserts! (is-eq (var-get platform-active) true) err-unauthorized)
        (asserts! (not (is-eq tx-sender endorsed)) err-self-endorsement)
        (asserts! (is-none existing-endorsement) err-already-endorsed)
        (asserts! (>= stake-amount min-endorsement-stake) err-insufficient-stake)
        (asserts! (>= current-stake stake-amount) err-insufficient-stake)
        (asserts! (get active skill) err-invalid-skill)

        ;; Deduct stake from endorser's balance
        (map-set user-profiles tx-sender
            (merge endorser-profile {
                stake-balance: (- current-stake stake-amount),
                total-endorsements-given: (+ (get total-endorsements-given endorser-profile) u1)
            })
        )

        ;; Create endorsement record
        (map-set endorsements endorsement-id {
            endorser: tx-sender,
            endorsed: endorsed,
            skill-id: skill-id,
            stake-amount: stake-amount,
            weight: endorser-weight,
            comment: comment,
            created-at: stacks-block-height,
            active: true
        })

        ;; Track this endorsement relationship
        (map-set endorsement-tracking tracking-key endorsement-id)

        ;; Update user skill metrics
        (map-set user-skills user-skill-key
            (merge user-skill {
                endorsement-count: (+ (get endorsement-count user-skill) u1),
                total-stake-weight: (+ (get total-stake-weight user-skill) (* stake-amount endorser-weight))
            })
        )

        ;; Update endorsed user's reputation
        (map-set user-profiles endorsed
            (merge endorsed-profile {
                reputation-score: (+ (get reputation-score endorsed-profile) endorser-weight),
                total-endorsements-received: (+ (get total-endorsements-received endorsed-profile) u1)
            })
        )

        (var-set next-endorsement-id (+ endorsement-id u1))
        (ok endorsement-id)
    )
)

;; Revoke an endorsement and reclaim stake
(define-public (revoke-endorsement (endorsement-id uint))
    (let
        (
            (endorsement (unwrap! (map-get? endorsements endorsement-id) err-not-found))
            (endorser (get endorser endorsement))
            (endorsed (get endorsed endorsement))
            (skill-id (get skill-id endorsement))
            (stake-amount (get stake-amount endorsement))
            (weight (get weight endorsement))
            (endorser-profile (unwrap! (map-get? user-profiles endorser) err-not-found))
            (endorsed-profile (unwrap! (map-get? user-profiles endorsed) err-not-found))
            (user-skill-key { user: endorsed, skill-id: skill-id })
            (user-skill (unwrap! (map-get? user-skills user-skill-key) err-not-found))
            (tracking-key { endorser: endorser, endorsed: endorsed, skill-id: skill-id })
        )
        ;; Only endorser can revoke
        (asserts! (is-eq tx-sender endorser) err-unauthorized)
        (asserts! (get active endorsement) err-not-found)

        ;; Mark endorsement as inactive
        (map-set endorsements endorsement-id
            (merge endorsement { active: false })
        )

        ;; Return stake to endorser
        (map-set user-profiles endorser
            (merge endorser-profile {
                stake-balance: (+ (get stake-balance endorser-profile) stake-amount),
                total-endorsements-given: (- (get total-endorsements-given endorser-profile) u1)
            })
        )

        ;; Update endorsed user's metrics
        (map-set user-profiles endorsed
            (merge endorsed-profile {
                reputation-score: (if (>= (get reputation-score endorsed-profile) weight)
                    (- (get reputation-score endorsed-profile) weight)
                    u0
                ),
                total-endorsements-received: (- (get total-endorsements-received endorsed-profile) u1)
            })
        )

        ;; Update skill metrics
        (map-set user-skills user-skill-key
            (merge user-skill {
                endorsement-count: (- (get endorsement-count user-skill) u1),
                total-stake-weight: (if (>= (get total-stake-weight user-skill) (* stake-amount weight))
                    (- (get total-stake-weight user-skill) (* stake-amount weight))
                    u0
                )
            })
        )

        ;; Remove tracking entry
        (map-delete endorsement-tracking tracking-key)

        (ok true)
    )
)

;; Admin function to toggle platform status
(define-public (toggle-platform-status)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set platform-active (not (var-get platform-active)))
        (ok (var-get platform-active))
    )
)

;; read only functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (ok (map-get? user-profiles user))
)

;; Get skill information
(define-read-only (get-skill (skill-id uint))
    (ok (map-get? skills skill-id))
)

;; Get skill by name
(define-read-only (get-skill-by-name (name (string-ascii 50)))
    (match (map-get? skill-names name)
        skill-id (ok (map-get? skills skill-id))
        (ok none)
    )
)

;; Get user's skill claim
(define-read-only (get-user-skill (user principal) (skill-id uint))
    (ok (map-get? user-skills { user: user, skill-id: skill-id }))
)

;; Get endorsement details
(define-read-only (get-endorsement (endorsement-id uint))
    (ok (map-get? endorsements endorsement-id))
)

;; Check if endorsement exists between users for a skill
(define-read-only (check-endorsement (endorser principal) (endorsed principal) (skill-id uint))
    (ok (map-get? endorsement-tracking {
        endorser: endorser,
        endorsed: endorsed,
        skill-id: skill-id
    }))
)

;; Get platform status
(define-read-only (is-platform-active)
    (ok (var-get platform-active))
)

;; Get next skill ID
(define-read-only (get-next-skill-id)
    (ok (var-get next-skill-id))
)

;; Get next endorsement ID
(define-read-only (get-next-endorsement-id)
    (ok (var-get next-endorsement-id))
)

;; Calculate reputation score for a user's specific skill
(define-read-only (get-skill-reputation (user principal) (skill-id uint))
    (ok (map-get? user-skills { user: user, skill-id: skill-id }))
)
