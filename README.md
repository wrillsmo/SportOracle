# SportOracle

A decentralized sports betting settlement protocol built on the Stacks blockchain using Clarity smart contracts. SportOracle enables trustless betting through verified oracle-submitted game results with automatic settlement and payout distribution.

## Overview

SportOracle is an automated sports betting platform that leverages blockchain technology to ensure transparent, fair, and trustless betting operations. The protocol uses authorized oracles to submit verified game results, manages betting pools for different outcomes, and automatically calculates and distributes winnings to participants.

## Features

- **Decentralized Oracle System**: Authorized oracles submit verified sports game results
- **Multi-Outcome Betting**: Support for team wins and draw outcomes
- **Automated Settlement**: Games are settled on-chain with verifiable outcomes
- **Pool-Based Payouts**: Winnings distributed proportionally based on betting pools
- **Platform Fee Management**: Configurable platform fees for sustainability
- **User Bet Tracking**: Users can track all their active and historical bets
- **Minimum Bet Protection**: 1 STX minimum bet to prevent spam
- **Claim-Based Withdrawals**: Users must claim their winnings after game settlement

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Minimum Bet**: 1,000,000 micro-STX (1 STX)
- **Default Platform Fee**: 2%
- **Maximum User Games**: 200 games per user
- **Outcome Types**:
  - 0: Not settled
  - 1: Team 1 wins
  - 2: Team 2 wins
  - 3: Draw

## Contract Architecture

### Data Structures

**Games Map**
```clarity
{
  team1: string-ascii 50,
  team2: string-ascii 50,
  game-time: uint,
  outcome: uint,
  settled: bool,
  settled-by: optional principal,
  settled-at: optional uint,
  total-pool: uint,
  team1-pool: uint,
  team2-pool: uint,
  draw-pool: uint
}
```

**Bets Map**
```clarity
{
  amount: uint,
  prediction: uint,
  claimed: bool
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-oracle | Only authorized oracles can perform this action |
| u102 | err-already-oracle | Oracle already registered |
| u103 | err-game-not-found | Game ID does not exist |
| u104 | err-game-already-settled | Game has already been settled |
| u105 | err-bet-not-found | No bet found for this user and game |
| u106 | err-invalid-outcome | Invalid outcome value (must be 1, 2, or 3) |
| u107 | err-game-already-started | Cannot bet on settled games |
| u108 | err-insufficient-funds | Insufficient STX balance |
| u109 | err-minimum-bet | Bet amount below minimum threshold |
| u110 | err-game-not-settled | Game must be settled before claiming |
| u111 | err-already-claimed | Winnings already claimed |
| u112 | err-no-winnings | No winnings available to claim |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SportOracle
```

2. Navigate to the contract directory:
```bash
cd SportOracle_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### For Contract Owner

#### Add an Oracle
```clarity
(contract-call? .SportOracle add-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Remove an Oracle
```clarity
(contract-call? .SportOracle remove-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Set Platform Fee
```clarity
;; Set fee to 3%
(contract-call? .SportOracle set-platform-fee u3)
```

### For Oracles

#### Create a Game
```clarity
(contract-call? .SportOracle create-game
  "Lakers"
  "Warriors"
  u1704067200) ;; Unix timestamp for game time
```

#### Settle a Game
```clarity
;; Settle game ID 0 with Team 1 winning
(contract-call? .SportOracle settle-game u0 u1)
```

### For Users

#### Place a Bet
```clarity
;; Bet 5 STX on Team 1 winning game 0
(contract-call? .SportOracle place-bet u0 u1 u5000000)
```

#### Claim Winnings
```clarity
(contract-call? .SportOracle claim-winnings u0)
```

#### Check Game Status
```clarity
(contract-call? .SportOracle get-game u0)
```

#### View Your Bet
```clarity
(contract-call? .SportOracle get-bet u0 tx-sender)
```

#### Calculate Potential Winnings
```clarity
(contract-call? .SportOracle calculate-winnings u0 tx-sender)
```

#### View All Your Games
```clarity
(contract-call? .SportOracle get-user-games tx-sender)
```

## Contract Functions Documentation

### Public Functions

#### Owner Functions

**add-oracle**
- Description: Adds a new authorized oracle
- Parameters: `oracle` (principal)
- Returns: `(response bool uint)`
- Access: Contract owner only

**remove-oracle**
- Description: Removes an authorized oracle
- Parameters: `oracle` (principal)
- Returns: `(response bool uint)`
- Access: Contract owner only

**set-platform-fee**
- Description: Updates the platform fee percentage
- Parameters: `new-fee` (uint)
- Returns: `(response bool uint)`
- Access: Contract owner only

#### Oracle Functions

**create-game**
- Description: Creates a new betting game
- Parameters: `team1` (string-ascii 50), `team2` (string-ascii 50), `game-time` (uint)
- Returns: `(response uint uint)` - Game ID on success
- Access: Contract owner or authorized oracles

**settle-game**
- Description: Settles a game with the final outcome
- Parameters: `game-id` (uint), `outcome` (uint) - 1, 2, or 3
- Returns: `(response bool uint)`
- Access: Contract owner or authorized oracles

#### User Functions

**place-bet**
- Description: Places a bet on a game outcome
- Parameters: `game-id` (uint), `prediction` (uint), `amount` (uint)
- Returns: `(response bool uint)`
- Access: Any user
- Notes:
  - Transfers STX from user to contract
  - Updates existing bet if user has already bet on this game
  - Minimum bet: 1 STX (1,000,000 micro-STX)

**claim-winnings**
- Description: Claims winnings from a settled game
- Parameters: `game-id` (uint)
- Returns: `(response uint uint)` - Amount claimed on success
- Access: Any user who placed a winning bet
- Notes: Can only be called once per user per game

### Read-Only Functions

**is-oracle**
- Description: Checks if an address is an authorized oracle
- Parameters: `address` (principal)
- Returns: `bool`

**is-oracle-or-owner**
- Description: Checks if an address is the owner or an authorized oracle
- Parameters: `address` (principal)
- Returns: `bool`

**get-game**
- Description: Retrieves game information
- Parameters: `game-id` (uint)
- Returns: `(optional {...})` - Game data or none

**get-bet**
- Description: Retrieves bet information for a specific user and game
- Parameters: `game-id` (uint), `bettor` (principal)
- Returns: `(optional {...})` - Bet data or none

**get-platform-fee**
- Description: Returns the current platform fee percentage
- Returns: `uint`

**get-game-nonce**
- Description: Returns the next game ID to be created
- Returns: `uint`

**get-user-games**
- Description: Returns list of game IDs a user has bet on
- Parameters: `user` (principal)
- Returns: `(list 200 uint)`

**calculate-winnings**
- Description: Calculates potential or actual winnings for a user's bet
- Parameters: `game-id` (uint), `bettor` (principal)
- Returns: `uint` - Amount in micro-STX
- Notes: Returns 0 if game not settled, user didn't win, or no winning pool

## Deployment Guide

### Deploy to Testnet

1. Configure your Clarinet.toml with testnet settings:
```toml
[network]
name = "testnet"
```

2. Deploy the contract:
```bash
clarinet deployments apply --network=testnet
```

3. Note the deployed contract address for interaction

### Deploy to Mainnet

1. Update Clarinet.toml for mainnet:
```toml
[network]
name = "mainnet"
```

2. Ensure you have sufficient STX for deployment fees

3. Deploy the contract:
```bash
clarinet deployments apply --network=mainnet
```

4. Verify deployment on Stacks Explorer

### Post-Deployment Steps

1. Add initial oracle addresses using `add-oracle`
2. Verify platform fee is set correctly (default: 2%)
3. Create test game to verify functionality
4. Document the deployed contract address for users

## Payout Calculation

Winnings are calculated using a pool-based system:

1. **Gross Winnings** = (User Bet Amount × Total Pool) / Winning Pool
2. **Platform Fee** = Gross Winnings × Platform Fee Percentage / 100
3. **Net Winnings** = Gross Winnings - Platform Fee

### Example

- Total Pool: 100 STX
- Team 1 Pool: 30 STX (winning side)
- Team 2 Pool: 50 STX
- Draw Pool: 20 STX
- User Bet: 10 STX on Team 1
- Platform Fee: 2%

Calculation:
- Gross Winnings: (10 × 100) / 30 = 33.33 STX
- Platform Fee: 33.33 × 2 / 100 = 0.67 STX
- Net Winnings: 33.33 - 0.67 = 32.66 STX

## Security Considerations

### Access Control
- Owner-only functions protected by `err-owner-only`
- Oracle functions restricted to authorized oracles
- Double-spend prevention through claim tracking

### Game Integrity
- Games cannot be settled twice
- Outcomes validated to be 1, 2, or 3
- Bets only accepted before settlement
- Settlement recorded with oracle address and block height

### Financial Security
- Minimum bet requirement prevents dust spam
- STX transfers use Clarity's built-in `stx-transfer?`
- Winnings calculated before transfer
- Claims marked to prevent double-claiming

### Best Practices
- Always verify oracle addresses before authorization
- Monitor platform fee adjustments
- Regularly audit settled games and payouts
- Implement off-chain monitoring for unusual betting patterns
- Consider implementing time-locks for game settlement
- Validate oracle data sources before settlement

### Known Limitations
- Maximum 200 games tracked per user
- Team names limited to 50 ASCII characters
- No refund mechanism for cancelled games
- Platform fee changes affect future calculations only

## Testing

Run the test suite:
```bash
npm test
```

Or using Clarinet:
```bash
clarinet test
```

Test coverage should include:
- Oracle management (add/remove)
- Game creation and settlement
- Bet placement and validation
- Winnings calculation
- Claim functionality
- Access control
- Error conditions

## License

This project is licensed under the terms specified in the LICENSE file.

## Contributing

Contributions are welcome. Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain.
