# CivicScore

A voting behavior reputation oracle for the Stacks blockchain that analyzes participation consistency, informed voting patterns, and democratic engagement while preserving anonymity through reputation mechanics.

## Overview

CivicScore is a Clarity smart contract that tracks and scores civic participation in decentralized governance systems. It provides a transparent, tamper-proof reputation system that incentivizes active and informed participation in democratic processes without compromising voter privacy.

## Features

- **Multi-Dimensional Reputation Scoring**: Evaluates civic engagement across three key metrics:
  - Participation Score (40% weight): Measures voting frequency and consistency
  - Informed Voting Score (35% weight): Tracks quality of voting decisions
  - Engagement Score (25% weight): Rewards sustained participation through streak tracking

- **Anonymity-Preserving Design**: Links reputation to principals without exposing individual vote choices

- **Dynamic Reputation Levels**: Five-tier classification system from "New Participant" to "Exemplary Citizen"

- **Streak Tracking**: Rewards consistent participation with bonus points for maintaining voting streaks

- **Oracle-Based Architecture**: Authorized oracles can submit vote data, enabling integration with various governance systems

- **Owner Controls**: Contract owner can manage authorized oracles and adjust participation thresholds

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Score Calculation

#### Weight Distribution
- Participation: 40%
- Informed Voting: 35%
- Engagement: 25%

#### Reputation Levels
| Score Range | Level |
|------------|-------|
| 90-100 | Exemplary Citizen |
| 75-89 | Active Participant |
| 50-74 | Engaged Voter |
| 25-49 | Occasional Voter |
| 0-24 | New Participant |

#### Streak Mechanics
- Maintained if user votes within 1,440 blocks (~10 days) of previous vote
- Each streak adds 10 points to participation score (max 50 points)
- Contributes 15 points per streak to engagement score (max 75 points)

### Data Structures

#### Reputation Scores Map
```clarity
{
    participation-score: uint,
    informed-voting-score: uint,
    engagement-score: uint,
    total-score: uint,
    total-votes: uint,
    streak-count: uint,
    last-vote-height: uint,
    reputation-level: (string-ascii 20)
}
```

#### Proposals Map
```clarity
{
    proposal-id: uint,
    created-at: uint,
    total-votes: uint,
    active: bool,
    proposal-hash: (buff 32)
}
```

#### Vote Records Map
```clarity
{
    voted-at: uint,
    vote-weight: uint,
    informed: bool
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or later
- Node.js v16+ (optional, for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CivicScore
```

2. Navigate to the contract directory:
```bash
cd CivicScore_contract
```

3. Install dependencies (if using tests):
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Users

#### Initialize Your Reputation
```clarity
(contract-call? .CivicScore initialize-reputation)
```

#### Check Your Total Score
```clarity
(contract-call? .CivicScore get-total-score tx-sender)
```

#### View Your Reputation Level
```clarity
(contract-call? .CivicScore get-reputation-level tx-sender)
```

#### Get Complete Reputation Details
```clarity
(contract-call? .CivicScore get-reputation-score tx-sender)
```

#### Check Voting Status on a Proposal
```clarity
(contract-call? .CivicScore has-voted tx-sender u1)
```

### For Authorized Oracles

#### Create a New Proposal
```clarity
(contract-call? .CivicScore create-proposal 0x1234567890abcdef...)
```

#### Record a Vote
```clarity
;; Record an informed vote
(contract-call? .CivicScore record-vote 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1 true)

;; Record an uninformed vote
(contract-call? .CivicScore record-vote 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1 false)
```

#### Close a Proposal
```clarity
(contract-call? .CivicScore close-proposal u1)
```

### For Contract Owner

#### Authorize an Oracle
```clarity
(contract-call? .CivicScore add-authorized-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Remove an Oracle
```clarity
(contract-call? .CivicScore remove-authorized-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Update Minimum Participation Threshold
```clarity
(contract-call? .CivicScore set-min-participation-threshold u5)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-reputation-score`
```clarity
(define-read-only (get-reputation-score (user principal)))
```
Returns complete reputation data for a user, including all component scores, vote count, streak information, and reputation level.

**Parameters:**
- `user`: Principal address to query

**Returns:** `(optional { participation-score: uint, ... })`

---

#### `get-total-score`
```clarity
(define-read-only (get-total-score (user principal)))
```
Returns the weighted total civic score for a user.

**Parameters:**
- `user`: Principal address to query

**Returns:** `(response uint uint)` - Score from 0-100 or error

---

#### `get-reputation-level`
```clarity
(define-read-only (get-reputation-level (user principal)))
```
Returns the reputation level string for a user.

**Parameters:**
- `user`: Principal address to query

**Returns:** `(response (string-ascii 20) uint)`

---

#### `get-proposal`
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves proposal information by ID.

**Parameters:**
- `proposal-id`: Unique proposal identifier

**Returns:** `(optional { proposal-id: uint, ... })`

---

#### `has-voted`
```clarity
(define-read-only (has-voted (user principal) (proposal-id uint)))
```
Checks if a user has voted on a specific proposal.

**Parameters:**
- `user`: Principal address to check
- `proposal-id`: Proposal identifier

**Returns:** `(response bool uint)` - true if voted, false otherwise

---

#### `get-vote-record`
```clarity
(define-read-only (get-vote-record (user principal) (proposal-id uint)))
```
Retrieves vote record details for a specific user and proposal.

**Parameters:**
- `user`: Principal address
- `proposal-id`: Proposal identifier

**Returns:** `(optional { voted-at: uint, vote-weight: uint, informed: bool })`

---

#### `is-authorized-oracle`
```clarity
(define-read-only (is-authorized-oracle (oracle principal)))
```
Checks if a principal is an authorized oracle.

**Parameters:**
- `oracle`: Principal address to check

**Returns:** `bool`

---

#### `calculate-reputation-level`
```clarity
(define-read-only (calculate-reputation-level (score uint)))
```
Converts a numeric score to a reputation level string.

**Parameters:**
- `score`: Numeric score (0-100)

**Returns:** `(response (string-ascii 20) uint)`

---

### Public Functions

#### `initialize-reputation`
```clarity
(define-public (initialize-reputation))
```
Initializes reputation tracking for the caller. Must be called before a user can accumulate reputation.

**Access:** Any user (once per principal)

**Returns:** `(response bool uint)`

**Errors:**
- `err-already-exists (u102)`: User already initialized

---

#### `create-proposal`
```clarity
(define-public (create-proposal (proposal-hash (buff 32))))
```
Creates a new proposal for vote tracking.

**Access:** Authorized oracles only

**Parameters:**
- `proposal-hash`: 32-byte hash identifying the proposal

**Returns:** `(response bool uint)` - true with new proposal ID

**Errors:**
- `err-unauthorized (u104)`: Caller is not an authorized oracle

---

#### `record-vote`
```clarity
(define-public (record-vote (user principal) (proposal-id uint) (informed bool)))
```
Records a vote and updates the user's reputation scores.

**Access:** Authorized oracles only

**Parameters:**
- `user`: Principal address of the voter
- `proposal-id`: ID of the proposal being voted on
- `informed`: Boolean indicating if the vote was informed

**Returns:** `(response bool uint)`

**Errors:**
- `err-unauthorized (u104)`: Caller is not authorized
- `err-not-found (u101)`: Proposal doesn't exist
- `err-already-exists (u102)`: User already voted on this proposal
- `err-invalid-parameters (u105)`: Proposal is not active

---

#### `close-proposal`
```clarity
(define-public (close-proposal (proposal-id uint)))
```
Marks a proposal as inactive, preventing further votes.

**Access:** Authorized oracles only

**Parameters:**
- `proposal-id`: ID of proposal to close

**Returns:** `(response bool uint)`

**Errors:**
- `err-unauthorized (u104)`: Caller is not authorized
- `err-not-found (u101)`: Proposal doesn't exist

---

#### `add-authorized-oracle`
```clarity
(define-public (add-authorized-oracle (oracle principal)))
```
Grants oracle privileges to a principal.

**Access:** Contract owner only

**Parameters:**
- `oracle`: Principal to authorize

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

---

#### `remove-authorized-oracle`
```clarity
(define-public (remove-authorized-oracle (oracle principal)))
```
Revokes oracle privileges from a principal.

**Access:** Contract owner only

**Parameters:**
- `oracle`: Principal to deauthorize

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

---

#### `set-min-participation-threshold`
```clarity
(define-public (set-min-participation-threshold (threshold uint)))
```
Updates the minimum number of votes required for consistency bonus.

**Access:** Contract owner only

**Parameters:**
- `threshold`: New minimum vote count

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet integrate
```

3. Or deploy using Stacks CLI:
```bash
stacks-cli deploy ./contracts/CivicScore.clar --network testnet
```

4. Initialize the contract by authorizing your first oracle:
```bash
# Using clarinet console
(contract-call? .CivicScore add-authorized-oracle '<oracle-address>)
```

### Mainnet Deployment

1. Audit the contract thoroughly before mainnet deployment

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
stacks-cli deploy ./contracts/CivicScore.clar --network mainnet
```

4. Verify contract deployment:
```bash
# Check contract on Stacks explorer
https://explorer.stacks.co/txid/<deployment-txid>
```

5. Set up initial oracles and configure parameters

### Post-Deployment Checklist

- [ ] Verify contract deployed successfully
- [ ] Authorize initial oracles
- [ ] Test oracle functionality on testnet
- [ ] Set appropriate participation thresholds
- [ ] Document oracle addresses for governance system integration
- [ ] Set up monitoring for contract events
- [ ] Create user documentation for your specific implementation

## Integration Guide

### Integrating with a Governance System

1. **Deploy CivicScore Contract**: Deploy the contract to your desired network

2. **Authorize Your Oracle**: Your governance system's backend should be authorized as an oracle

3. **Initialize Users**: Users should call `initialize-reputation` when first participating

4. **Track Proposals**: When creating governance proposals, create corresponding CivicScore proposals

5. **Record Votes**: After each vote in your governance system, call `record-vote` with appropriate parameters

6. **Determine "Informed" Status**: Implement logic to determine if a vote should be marked as informed based on:
   - User reviewed proposal details
   - User participated in discussions
   - User met minimum engagement criteria
   - Time spent on proposal page

7. **Display Reputation**: Query and display user reputation scores in your governance UI

### Example Integration Flow

```clarity
;; 1. User votes in your governance system
(contract-call? .your-governance vote proposal-id vote-choice)

;; 2. Your oracle backend calls CivicScore
(contract-call? .CivicScore record-vote voter-principal proposal-id informed-status)

;; 3. Display updated reputation in UI
(contract-call? .CivicScore get-reputation-score voter-principal)
```

## Security Notes

### Access Control

- **Owner Privileges**: The contract owner has exclusive rights to:
  - Add and remove authorized oracles
  - Modify participation thresholds
  - Owner is set at deployment and cannot be changed

- **Oracle Authorization**: Only authorized oracles can:
  - Create proposals
  - Record votes
  - Close proposals
  - Update user reputations

### Security Best Practices

1. **Oracle Security**:
   - Carefully vet all authorized oracles
   - Use multi-signature wallets for oracle accounts
   - Implement off-chain validation before submitting votes
   - Monitor oracle activity for anomalies

2. **Data Integrity**:
   - Proposal hashes should be cryptographically secure
   - Verify all vote records are accurate before submission
   - Implement rate limiting in oracle systems

3. **Privacy Considerations**:
   - Vote choices are not stored on-chain
   - Only participation and informed status are tracked
   - Reputation scores are public but don't reveal vote details
   - Consider implementing zero-knowledge proofs for enhanced privacy

4. **Error Handling**:
   - All public functions return proper error codes
   - Validate inputs before calling contract functions
   - Handle edge cases (inactive proposals, duplicate votes)

5. **Testing**:
   - Test all functions with valid and invalid inputs
   - Verify score calculations with various scenarios
   - Test access control mechanisms
   - Simulate long-term usage patterns

### Known Limitations

- **Reputation Reset**: No mechanism to reset or decay reputation scores over time
- **Gaming Prevention**: Limited protection against Sybil attacks (multiple accounts per user)
- **Oracle Trust**: System relies on honest oracle behavior
- **Score Permanence**: Reputation scores cannot be decreased or removed once earned

### Audit Recommendations

Before production use, consider professional security audits focusing on:
- Access control mechanisms
- Score calculation logic
- Oracle authorization workflow
- Edge cases in streak tracking
- Integer overflow/underflow protection (handled by Clarity)
- Data structure integrity

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-already-exists | Resource already exists (duplicate) |
| u103 | err-invalid-score | Score value is invalid |
| u104 | err-unauthorized | Caller lacks required permissions |
| u105 | err-invalid-parameters | Invalid function parameters provided |

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Run `clarinet check` to verify syntax
6. Submit a pull request with detailed description

## License

This project is provided as-is. Review the license file for specific terms.

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Roadmap

Potential future enhancements:

- Reputation decay mechanisms for inactive users
- Weighted voting based on reputation scores
- Delegation and proxy voting integration
- Cross-chain reputation bridging
- Governance token integration
- Advanced analytics and reporting
- Reputation NFT minting for top participants
- Time-locked reputation transfers

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
