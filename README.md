# CommunityVault DAO

A decentralized autonomous organization (DAO) smart contract built on Stacks blockchain using Clarity. CommunityVault enables token-based governance where community members can submit motions, vote on proposals, and collectively make decisions about the organization's direction.

## Features

### Core Governance
- **Motion Submission**: Members with sufficient stake can propose governance motions
- **Voting System**: Stake-weighted voting with comprehensive validation
- **Time-delayed Execution**: Configurable delays between voting and execution
- **Participation Quorum**: Minimum participation requirements for valid motions

### Security & Safety
- **Emergency Controls**: Admin freeze functionality for critical situations
- **Vote Validation**: Prevents duplicate voting and unauthorized actions
- **Cooldown Periods**: Rate limiting for motion submissions
- **Access Control**: Role-based permissions with clear authorization

### Token Management
- **Stake Tracking**: Individual member stake balances
- **Secure Transfers**: Protected token transfer functionality
- **Balance Queries**: Easy access to member stakes and voting power

## Contract Configuration

| Parameter | Value | Description |
|-----------|-------|-------------|
| `GOVERNANCE-DURATION` | 288 blocks (~48 hours) | Voting period for motions |
| `MIN-STAKE-REQUIRED` | 50,000 tokens | Minimum stake to submit motion |
| `PARTICIPATION-FLOOR` | 250,000 tokens | Minimum total votes for validity |
| `MOTION-COOLDOWN` | 144 blocks (~24 hours) | Cooldown between motion submissions |

## Usage Examples

### Submitting a Motion
```clarity
(contract-call? .communityvault submit-motion 
    "Treasury Allocation" 
    "Proposal to allocate 100k tokens for development fund" 
    u72)  ;; 12-hour execution delay
```

### Casting a Vote
```clarity
(contract-call? .communityvault cast-vote u0 true)  ;; Vote 'yes' on motion #0
```

### Finalizing a Motion
```clarity
(contract-call? .communityvault finalize-motion u0)  ;; Execute motion #0
```

## Public Functions

### Governance Functions
- `submit-motion(subject, details, time-delay)` - Create new governance motion
- `cast-vote(motion-id, supports)` - Vote on an active motion
- `finalize-motion(motion-id)` - Execute approved motion after delay
- `cancel-motion(motion-id)` - Cancel motion (creator/admin only)

### Token Functions
- `stake-transfer(amount, receiver)` - Transfer tokens between members

### Administrative Functions
- `freeze-system(frozen)` - Emergency system control (admin only)

## Read-Only Functions

- `get-motion-details(motion-id)` - Retrieve motion information
- `get-member-vote(motion-id, member)` - Check member's vote on motion
- `get-member-stake(member)` - Get member's token balance
- `get-motion-count()` - Total number of motions created
- `is-system-frozen()` - Check system status

## Error Codes

| Code | Description |
|------|-------------|
| u200 | Unauthorized action |
| u201 | Motion not found |
| u202 | Invalid vote choice |
| u203 | Already voted on motion |
| u204 | Voting period closed |
| u205 | Motion already finalized |
| u206 | Motion failed to pass |
| u207 | Zero amount transfer |
| u208 | Insufficient participation |
| u209 | Invalid motion content |
| u210 | Cooldown period active |

## Development

### Prerequisites
- Stacks blockchain development environment
- Clarity language support
- Testing framework (clarinet recommended)

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --network testnet
```

## Security Considerations

- **Stake Validation**: All voting actions require positive stake balance
- **Time Locks**: Execution delays prevent rushed decisions
- **Participation Thresholds**: Quorum requirements ensure community engagement
- **Access Controls**: Admin functions protected with proper authorization

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## Community

- **Governance**: All major decisions made through on-chain voting
- **Transparency**: All votes and motions publicly visible on blockchain
- **Decentralization**: No single point of control beyond emergency functions

---

**CommunityVault DAO** - Empowering decentralized governance through transparent, stake-weighted decision making.