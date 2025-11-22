# VeriVote

A decentralized endorsement platform for professional capabilities using stake-weighted peer validation and on-chain reputation accreditation mechanics on the Stacks blockchain.

## Overview

VeriVote enables professionals to build verifiable, on-chain reputations through a peer endorsement system backed by economic stakes. Unlike traditional endorsement platforms where validations carry no cost or accountability, VeriVote requires endorsers to stake STX tokens, ensuring that endorsements are meaningful and credible.

The platform implements a reputation system where endorsement weights are calculated based on the endorser's accumulated reputation, creating a virtuous cycle where established, trusted validators carry more influence.

## Features

### Core Functionality

- **User Profile Management**: Register user profiles with reputation tracking and endorsement history
- **Skill Registry**: Decentralized catalog of professional skills and capabilities
- **Skill Claims**: Users can claim proficiency levels (1-5) for registered skills
- **Stake-Weighted Endorsements**: Endorsements require minimum STX stake (1 STX) to ensure accountability
- **Reputation-Based Weighting**: Endorser reputation amplifies endorsement impact (weight = reputation/100 + 1)
- **Endorsement Revocation**: Endorsers can revoke endorsements and reclaim staked tokens
- **Stake Pool Management**: Deposit and withdraw STX for endorsement activities
- **Anti-Gaming Mechanisms**: Prevention of self-endorsement and duplicate endorsements

### Security Features

- **Ownership Controls**: Admin functions restricted to contract owner
- **Platform Toggle**: Emergency circuit breaker for platform-wide operations
- **Validation Guards**: Comprehensive input validation and error handling
- **Stake Requirements**: Minimum stake threshold prevents spam endorsements

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Minimum Endorsement Stake**: 1,000,000 microSTX (1 STX)
- **Proficiency Levels**: 1-5 scale
- **String Limits**:
  - Skill names: 50 ASCII characters
  - Skill descriptions: 200 UTF-8 characters
  - Endorsement comments: 500 UTF-8 characters

### Data Structures

**User Profiles**
- Reputation score (cumulative from endorsements received)
- Total endorsements received and given
- Stake balance
- Registration block height

**Skills**
- Unique skill ID
- Name and description
- Creator and creation timestamp
- Active status flag

**User Skills**
- Proficiency level (1-5)
- Endorsement count
- Total stake-weighted score
- Claim timestamp

**Endorsements**
- Endorser and endorsed principals
- Associated skill ID
- Stake amount and calculated weight
- Optional comment
- Active status and creation timestamp

## Installation

### Prerequisites

- Node.js v18 or higher
- Clarinet v2.0 or higher
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/VeriVote.git
cd VeriVote
```

2. Install dependencies:
```bash
cd VeriVote_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### Register as a User

```clarity
(contract-call? .VeriVote register-user)
```

### Register a New Skill

```clarity
(contract-call? .VeriVote register-skill
  "Smart Contract Development"
  u"Ability to design, develop, and audit blockchain smart contracts")
```

### Claim a Skill

```clarity
;; Claim skill ID 1 with proficiency level 4
(contract-call? .VeriVote claim-skill u1 u4)
```

### Deposit Stake

```clarity
;; Deposit 5 STX (5,000,000 microSTX)
(contract-call? .VeriVote deposit-stake u5000000)
```

### Endorse Another User

```clarity
(contract-call? .VeriVote endorse-skill
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; endorsed user
  u1                                            ;; skill-id
  u1000000                                      ;; 1 STX stake
  u"Excellent smart contract developer with deep Clarity expertise")
```

### Revoke an Endorsement

```clarity
;; Revoke endorsement ID 5
(contract-call? .VeriVote revoke-endorsement u5)
```

### Withdraw Stake

```clarity
;; Withdraw 2 STX
(contract-call? .VeriVote withdraw-stake u2000000)
```

### Query User Profile

```clarity
(contract-call? .VeriVote get-user-profile
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Query Skill Information

```clarity
;; By skill ID
(contract-call? .VeriVote get-skill u1)

;; By skill name
(contract-call? .VeriVote get-skill-by-name "Smart Contract Development")
```

### Query User's Skill Details

```clarity
(contract-call? .VeriVote get-user-skill
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1)
```

### Check Endorsement Status

```clarity
(contract-call? .VeriVote check-endorsement
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; endorser
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; endorsed
  u1)                                           ;; skill-id
```

## Contract Functions Documentation

### Public Functions

#### `register-user`
Initializes a user profile on the platform.

**Parameters**: None

**Returns**: `(response bool uint)`

**Errors**: None (idempotent operation)

---

#### `register-skill`
Creates a new skill in the global skill registry.

**Parameters**:
- `name` (string-ascii 50): Unique skill name
- `description` (string-utf8 200): Skill description

**Returns**: `(response uint uint)` - Returns new skill ID on success

**Errors**:
- `err-already-exists (u102)`: Skill name already registered

---

#### `claim-skill`
Claims proficiency in a registered skill.

**Parameters**:
- `skill-id` (uint): ID of the skill to claim
- `level` (uint): Proficiency level (1-5)

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Skill does not exist
- `err-invalid-skill (u108)`: Skill is inactive
- `err-invalid-weight (u105)`: Level not in range 1-5
- `err-already-exists (u102)`: User already claimed this skill

---

#### `deposit-stake`
Deposits STX tokens into the user's endorsement stake pool.

**Parameters**:
- `amount` (uint): Amount in microSTX to deposit

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: User profile not found

**Notes**: Tokens are transferred to contract custody

---

#### `withdraw-stake`
Withdraws STX tokens from the user's endorsement stake pool.

**Parameters**:
- `amount` (uint): Amount in microSTX to withdraw

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: User profile not found
- `err-insufficient-stake (u103)`: Insufficient balance

---

#### `endorse-skill`
Creates a stake-backed endorsement for another user's skill claim.

**Parameters**:
- `endorsed` (principal): User receiving the endorsement
- `skill-id` (uint): Skill being endorsed
- `stake-amount` (uint): STX amount to stake (minimum 1,000,000 microSTX)
- `comment` (string-utf8 500): Optional endorsement comment

**Returns**: `(response uint uint)` - Returns endorsement ID on success

**Errors**:
- `err-unauthorized (u104)`: Platform is inactive
- `err-self-endorsement (u106)`: Cannot endorse yourself
- `err-already-endorsed (u107)`: Already endorsed this user for this skill
- `err-insufficient-stake (u103)`: Stake below minimum or insufficient balance
- `err-not-found (u101)`: Endorser, endorsed, or skill not found
- `err-invalid-skill (u108)`: Skill is inactive

**Effects**:
- Deducts stake from endorser's balance
- Increases endorsed user's reputation score
- Updates skill endorsement metrics
- Creates permanent endorsement record

---

#### `revoke-endorsement`
Cancels a previous endorsement and returns the staked tokens.

**Parameters**:
- `endorsement-id` (uint): ID of endorsement to revoke

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Endorsement does not exist or already revoked
- `err-unauthorized (u104)`: Caller is not the original endorser

**Effects**:
- Returns stake to endorser
- Decreases endorsed user's reputation
- Updates skill endorsement metrics
- Marks endorsement as inactive

---

#### `toggle-platform-status`
Emergency function to pause/unpause platform operations.

**Parameters**: None

**Returns**: `(response bool uint)` - Returns new platform status

**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner

**Restrictions**: Owner-only function

---

### Read-Only Functions

#### `get-user-profile`
Retrieves a user's complete profile data.

**Parameters**:
- `user` (principal): User's principal address

**Returns**: `(response (optional user-profile) uint)`

---

#### `get-skill`
Retrieves skill information by ID.

**Parameters**:
- `skill-id` (uint): Skill identifier

**Returns**: `(response (optional skill) uint)`

---

#### `get-skill-by-name`
Retrieves skill information by name.

**Parameters**:
- `name` (string-ascii 50): Skill name

**Returns**: `(response (optional skill) uint)`

---

#### `get-user-skill`
Retrieves a user's claim for a specific skill.

**Parameters**:
- `user` (principal): User's principal address
- `skill-id` (uint): Skill identifier

**Returns**: `(response (optional user-skill) uint)`

---

#### `get-endorsement`
Retrieves endorsement details by ID.

**Parameters**:
- `endorsement-id` (uint): Endorsement identifier

**Returns**: `(response (optional endorsement) uint)`

---

#### `check-endorsement`
Checks if an endorsement exists between two users for a skill.

**Parameters**:
- `endorser` (principal): Endorsing user
- `endorsed` (principal): Endorsed user
- `skill-id` (uint): Skill identifier

**Returns**: `(response (optional uint) uint)` - Returns endorsement ID if exists

---

#### `is-platform-active`
Checks if the platform is currently operational.

**Parameters**: None

**Returns**: `(response bool uint)`

---

#### `get-next-skill-id`
Returns the next available skill ID.

**Parameters**: None

**Returns**: `(response uint uint)`

---

#### `get-next-endorsement-id`
Returns the next available endorsement ID.

**Parameters**: None

**Returns**: `(response uint uint)`

---

#### `get-skill-reputation`
Alias for `get-user-skill` - retrieves skill-specific reputation data.

**Parameters**:
- `user` (principal): User's principal address
- `skill-id` (uint): Skill identifier

**Returns**: `(response (optional user-skill) uint)`

---

## Deployment Guide

### Local Development with Clarinet

1. Check contract syntax:
```bash
clarinet check
```

2. Run the Clarinet console:
```bash
clarinet console
```

3. Deploy to local devnet:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your `Clarinet.toml` for testnet deployment:
```toml
[network.testnet]
stacks-node = "https://stacks-node-api.testnet.stacks.co"
```

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update `Clarinet.toml` for mainnet:
```toml
[network.mainnet]
stacks-node = "https://stacks-node-api.mainnet.stacks.co"
```

2. Ensure sufficient STX for deployment fees in your wallet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer:
```
https://explorer.stacks.co/
```

### Post-Deployment Steps

1. Verify contract is deployed correctly by calling read-only functions
2. Test basic operations on testnet before mainnet deployment
3. Monitor initial platform usage and reputation calculations
4. Document deployed contract address for user reference

## Security Notes

### Contract Security

- **No Upgrade Path**: This contract is immutable once deployed. Ensure thorough testing before mainnet deployment.
- **Stake Custody**: User stakes are held in contract custody. The contract logic ensures stakes can only be withdrawn by the original depositor or used for endorsements.
- **Reputation Integrity**: Reputation scores can only increase through receiving endorsements and decrease through revocations. No admin functions can manipulate reputation.
- **Economic Disincentives**: The minimum stake requirement (1 STX) creates an economic barrier against spam endorsements.

### Known Limitations

- **No Endorsement Modification**: Once created, endorsement comments cannot be edited. Endorsers must revoke and create new endorsements to update.
- **No Skill Deactivation for Users**: Only contract owner can mark skills as inactive (via future updates).
- **Linear Reputation Growth**: Reputation increases linearly with endorsements. Very active users can accumulate high reputation quickly.
- **No Dispute Resolution**: No built-in mechanism for challenging fraudulent endorsements beyond revocation.

### Best Practices

1. **Start Small**: Begin with small stake amounts when testing endorsements
2. **Verify Recipients**: Always verify the principal address before endorsing
3. **Regular Monitoring**: Check your endorsement history and stake balance regularly
4. **Stake Management**: Don't deposit more stake than needed for planned endorsements
5. **Skill Naming**: Use clear, standardized skill names to avoid duplicates
6. **Professional Comments**: Endorsement comments are permanent and public

### Emergency Procedures

If critical issues are discovered:

1. Contract owner can toggle platform status to pause new endorsements
2. Existing stakes can still be withdrawn even when platform is paused
3. All data remains immutable and accessible
4. Migration to a new contract version would require users to manually claim and re-establish endorsements

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-already-exists | Resource already exists (duplicate) |
| u103 | err-insufficient-stake | Insufficient stake balance |
| u104 | err-unauthorized | Unauthorized operation or platform inactive |
| u105 | err-invalid-weight | Invalid proficiency level (must be 1-5) |
| u106 | err-self-endorsement | Cannot endorse yourself |
| u107 | err-already-endorsed | Already endorsed this user for this skill |
| u108 | err-invalid-skill | Skill is inactive or invalid |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass: `npm test`
5. Submit a pull request with detailed description

## License

ISC License - See LICENSE file for details

## Contact

For questions, issues, or suggestions, please open an issue on GitHub.

---

**Disclaimer**: This smart contract handles real STX tokens. Users should understand the risks involved in blockchain transactions and only stake amounts they can afford to lock up. Always test on testnet before using on mainnet.
