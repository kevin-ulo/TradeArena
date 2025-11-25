# TradeArena

Real-time trading competitions with payouts for highest returns within risk parameters.

## Overview

TradeArena is a Clarity smart contract built on the Stacks blockchain that enables organizers to create and manage competitive trading competitions. Participants compete for the highest returns while staying within defined risk parameters, with winners receiving payouts from the prize pool funded by entry fees.

## Features

- **Competition Management**: Create and manage multiple trading competitions with customizable parameters
- **Risk-Based Competition**: Enforce maximum risk thresholds to ensure fair play within defined risk parameters
- **Entry Fee System**: Automated collection of entry fees to build prize pools
- **Real-time Updates**: Participants can submit returns multiple times during active competitions
- **Leaderboard Tracking**: Track participant performance and rankings throughout competitions
- **Winner Payouts**: Automated prize pool distribution to competition winners
- **Participant Controls**: Organizers can disqualify participants for rule violations
- **Competition States**: Built-in state management for active, finalized, and cancelled competitions
- **Transparent Operations**: All competition data and participant statistics are publicly readable

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Data Structures

#### Competitions
Each competition contains:
- Name (up to 50 ASCII characters)
- Organizer principal
- Entry fee amount
- Prize pool accumulation
- Start and end blocks
- Maximum risk percentage threshold
- Active/finalized status flags
- Winner information
- Total participant count

#### Participants
Each participant entry tracks:
- Entry block height
- Initial capital amount
- Current returns (percentage * 100)
- Risk score (percentage * 100)
- Disqualification status

#### Leaderboard
Performance tracking includes:
- Participant rank
- Return percentage

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks authorization |
| u101 | ERR_COMPETITION_NOT_FOUND | Competition ID does not exist |
| u102 | ERR_COMPETITION_ALREADY_EXISTS | Competition already created |
| u103 | ERR_COMPETITION_NOT_ACTIVE | Competition is not active |
| u104 | ERR_COMPETITION_ENDED | Competition has ended |
| u105 | ERR_ALREADY_REGISTERED | Participant already registered |
| u106 | ERR_NOT_REGISTERED | Participant not registered |
| u107 | ERR_INVALID_RETURN | Invalid return value submitted |
| u108 | ERR_RISK_EXCEEDED | Risk score exceeds maximum allowed |
| u109 | ERR_INVALID_PARAMETERS | Invalid competition parameters |
| u110 | ERR_INSUFFICIENT_PRIZE_POOL | Insufficient prize pool funds |
| u111 | ERR_TRANSFER_FAILED | STX transfer operation failed |
| u112 | ERR_COMPETITION_ACTIVE | Competition is still active |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TradeArena
```

2. Navigate to the contract directory:
```bash
cd TradeArena_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Competition

```clarity
;; Create a trading competition
;; Parameters: name, entry-fee, start-block, end-block, max-risk-percentage
(contract-call? .TradeArena create-competition
    "Q1 2024 Trading Challenge"
    u1000000  ;; 1 STX entry fee (in microSTX)
    u100000   ;; Start block
    u110000   ;; End block (10,000 blocks duration)
    u20)      ;; 20% maximum risk threshold
```

### Registering for a Competition

```clarity
;; Register as a participant
;; Parameters: competition-id, initial-capital
(contract-call? .TradeArena register-for-competition
    u0         ;; Competition ID
    u10000000) ;; 10 STX initial capital
```

### Submitting Trading Returns

```clarity
;; Submit returns during active competition
;; Parameters: competition-id, return-percentage, risk-score
(contract-call? .TradeArena submit-returns
    u0      ;; Competition ID
    u1250   ;; 12.50% return (1250 = 12.50% * 100)
    u1500)  ;; 15.00% risk score (1500 = 15.00% * 100)
```

### Finalizing a Competition

```clarity
;; Finalize competition and pay winner (organizer only)
;; Parameters: competition-id, winner-principal
(contract-call? .TradeArena finalize-competition
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Reading Competition Data

```clarity
;; Get competition details
(contract-call? .TradeArena get-competition u0)

;; Get participant data
(contract-call? .TradeArena get-participant
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get leaderboard entry
(contract-call? .TradeArena get-leaderboard-entry
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check registration status
(contract-call? .TradeArena is-registered
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get competition count
(contract-call? .TradeArena get-competition-count)

;; Get competition status
(contract-call? .TradeArena get-competition-status u0)
```

## Contract Functions Documentation

### Public Functions

#### create-competition
Creates a new trading competition.

**Parameters:**
- `name` (string-ascii 50): Competition name
- `entry-fee` (uint): Entry fee amount in microSTX
- `start-block` (uint): Competition start block height
- `end-block` (uint): Competition end block height
- `max-risk-percentage` (uint): Maximum allowed risk percentage (0-100)

**Returns:** `(ok uint)` - Competition ID

**Authorization:** Any principal

**Validations:**
- End block must be after start block
- End block must be in the future
- Max risk percentage must be <= 100

#### register-for-competition
Registers a participant for a competition.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `initial-capital` (uint): Participant's initial capital amount

**Returns:** `(ok bool)`

**Authorization:** Any principal (once per competition)

**Validations:**
- Competition must be active
- Competition must have started
- Competition must not have ended
- Participant must not be already registered
- Entry fee transfer must succeed

#### submit-returns
Submits or updates trading returns for a participant.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `return-percentage` (uint): Return percentage * 100 (e.g., 1250 = 12.50%)
- `risk-score` (uint): Risk score * 100 (e.g., 1500 = 15.00%)

**Returns:** `(ok bool)`

**Authorization:** Registered participant

**Validations:**
- Competition must be active and ongoing
- Participant must be registered and not disqualified
- Risk score must not exceed maximum threshold

#### finalize-competition
Finalizes competition and transfers prize pool to winner.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `winner` (principal): Address of the winning participant

**Returns:** `(ok bool)`

**Authorization:** Competition organizer only

**Validations:**
- Caller must be organizer
- Competition must have ended
- Competition must not be already finalized
- Winner must be registered and not disqualified

#### disqualify-participant
Disqualifies a participant from the competition.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `participant` (principal): Address of participant to disqualify

**Returns:** `(ok bool)`

**Authorization:** Competition organizer only

**Validations:**
- Caller must be organizer
- Competition must be active
- Participant must be registered

#### cancel-competition
Cancels an active competition.

**Parameters:**
- `competition-id` (uint): ID of the competition to cancel

**Returns:** `(ok bool)`

**Authorization:** Competition organizer or contract owner

**Validations:**
- Caller must be organizer or contract owner
- Competition must be active and not finalized

### Read-Only Functions

#### get-competition
Retrieves complete competition data.

**Parameters:**
- `competition-id` (uint): ID of the competition

**Returns:** `(ok (optional {competition-data}))`

#### get-participant
Retrieves participant data for a specific competition.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `participant` (principal): Participant address

**Returns:** `(ok (optional {participant-data}))`

#### get-leaderboard-entry
Retrieves leaderboard entry for a participant.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `participant` (principal): Participant address

**Returns:** `(ok (optional {leaderboard-data}))`

#### is-registered
Checks if a participant is registered for a competition.

**Parameters:**
- `competition-id` (uint): ID of the competition
- `participant` (principal): Participant address

**Returns:** `(ok bool)`

#### get-competition-count
Returns the total number of competitions created.

**Returns:** `(ok uint)`

#### get-competition-status
Returns current status flags for a competition.

**Parameters:**
- `competition-id` (uint): ID of the competition

**Returns:** `(ok {is-active, is-finalized, has-started, has-ended})`

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Best Practices

1. **Authorization Controls**: The contract enforces strict authorization checks for sensitive operations (finalization, disqualification, cancellation)

2. **State Validation**: All state transitions are validated to prevent invalid operations

3. **STX Transfer Safety**: Uses unwrap! on transfer operations to ensure atomic success/failure

4. **Risk Management**: Built-in risk threshold enforcement prevents excessive risk-taking

5. **Registration Limits**: Participants can only register once per competition

### Potential Considerations

1. **Winner Selection**: The contract relies on the organizer to manually select the winner. Consider implementing automated winner selection based on leaderboard data for fully trustless operation.

2. **Refund Mechanism**: Currently no refund mechanism for cancelled competitions. Consider adding functionality to refund entry fees if a competition is cancelled.

3. **Oracle Integration**: The contract does not verify submitted returns or risk scores. In production, integrate with price oracles or require cryptographic proofs of trading performance.

4. **Time-based Operations**: Uses block height for timing. Be aware that block times can vary on the Stacks blockchain.

5. **Prize Distribution**: Currently winner-takes-all. Consider implementing tiered prize distribution for top performers.

6. **Participant Verification**: No identity verification required. Consider adding KYC/AML compliance for regulated environments.

### Audit Recommendations

Before mainnet deployment with real funds:
- Conduct professional security audit
- Implement comprehensive test coverage
- Perform gas optimization analysis
- Test edge cases and attack vectors
- Implement emergency pause functionality
- Add multi-signature controls for high-value operations

## License

Please specify license terms for this project.

## Contributing

Contributions are welcome. Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized trading competitions.
