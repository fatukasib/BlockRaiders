# BlockRaiders 🏴‍☠️

**Crypto-powered treasure hunts on the Stacks blockchain**

BlockRaiders transforms blockchain gaming by creating epic treasure hunting expeditions where raiders compete to solve cryptographic puzzles, claim legendary rewards, and build their reputation as master treasure hunters.

## 🎯 Overview

BlockRaiders is a smart contract-based treasure hunting game built on Stacks (STX) where players participate in time-limited expeditions to solve riddles and claim cryptocurrency treasures. Each expedition features unique challenges, competitive gameplay, and substantial STX rewards for successful raiders.

### Key Features

- **Time-Limited Expeditions**: Dynamic treasure hunts with configurable durations
- **Cryptographic Challenges**: Solve riddles and puzzles to prove your worthiness
- **STX Treasure Pools**: Real cryptocurrency rewards funded by participation fees
- **Reputation System**: Build your legend through consecutive victories
- **Competitive Gameplay**: Race against other raiders to claim treasures
- **Transparent Rewards**: Smart contract-enforced fair distribution

## 🏗️ Architecture

### Core Components

1. **Expeditions**: Time-bound treasure hunts with riddles and reward pools
2. **Raiders**: Players who join expeditions and compete for treasures
3. **Treasure Vault**: Smart contract-managed STX rewards system
4. **Legend System**: Persistent player statistics and achievements
5. **Quest Master**: Administrative oversight and emergency controls

### Smart Contract Structure

```
BlockRaiders Contract
├── Constants & Variables
├── Data Maps (Expeditions, Attempts, Legends)
├── Read-Only Functions (Query game state)
├── Private Functions (Internal logic)
├── Public Functions (Player interactions)
└── Admin Functions (Quest master controls)
```

## 🎮 How to Play

### For Expedition Creators (Dungeon Keepers)

1. **Create Expedition**: Design riddles and set duration
2. **Fund Initial Treasure**: Pay tribute fee to seed reward pool
3. **Wait for Raiders**: Watch as players join your expedition
4. **Evaluate Results**: Assess raider attempts after completion

### For Raiders (Players)

1. **Join Expedition**: Pay tribute fee and submit solution attempt
2. **Solve Riddles**: Analyze clues and determine optimal solution path
3. **Claim Victory**: Prove your solution matches the optimal path
4. **Collect Treasures**: Claim your share of the STX reward pool

## 📋 Game Flow

```mermaid
graph TD
    A[Create Expedition] --> B[Raiders Join & Pay Tribute]
    B --> C[Expedition Timer Runs]
    C --> D[Expedition Ends]
    D --> E[Evaluate Raider Attempts]
    E --> F[Successful Raiders Claim Treasures]
    F --> G[Update Raider Legends]
```

## 🔧 Technical Specifications

### Contract Functions

#### Expedition Management
- `create-blockraiders-expedition` - Launch new treasure hunt
- `finish-blockraiders-expedition` - Close expedition for evaluation
- `evaluate-blockraiders-expedition` - Mark expedition as evaluated

#### Raider Actions
- `enroll-in-raid` - Join expedition with solution attempt
- `assess-raider-attempt` - Evaluate individual raider performance
- `claim-treasures` - Withdraw earned STX rewards

#### Query Functions
- `get-blockraiders-expedition` - Retrieve expedition details
- `get-raid-info` - Get public expedition information
- `get-raider-attempt` - Check raider's submission
- `get-raider-legend` - View raider statistics

### Data Structures

#### Expedition Record
```clarity
{
  dungeon-riddle: string-ascii(200),
  optimal-solution-path: string-ascii(100),
  dungeon-keeper: principal,
  expedition-start-block: uint,
  treasure-found-block: uint,
  treasure-pool: uint,
  enrolled-raiders: uint,
  victorious-raiders: uint,
  is-finished: bool,
  is-evaluated: bool
}
```

#### Raider Attempt
```clarity
{
  solution-path: string-ascii(100),
  enrolled-at: uint,
  is-victor: optional(bool),
  treasures-claimed: bool
}
```

#### Raider Legend
```clarity
{
  raids-attempted: uint,
  raids-conquered: uint,
  total-treasures: uint,
  victory-streak: uint,
  legendary-streak: uint
}
```

## 💰 Economics

### Fee Structure
- **Tribute Fee**: 1 STX (1,000,000 microSTX) per participation
- **Treasure Pool**: Accumulated from all tribute fees
- **Reward Distribution**: 50% of total pool split among victors

### Example Economics
```
Expedition with 10 Raiders:
- Total Tribute Fees: 10 STX
- Treasure Pool: 10 STX
- Rewards per Victor: 5 STX (if 1 victor)
- Net Gain for Victor: 4 STX profit
```

## 🛡️ Security Features

### Access Controls
- Quest Master privileges for emergency functions
- Raider enrollment validation
- Duplicate participation prevention
- Time-based expedition controls

### State Validation
- Expedition lifecycle management
- Solution attempt verification
- Treasure claim validation
- Balance and transfer checks

### Error Handling
```clarity
err-master-only (u100)
err-raid-not-found (u101)
err-already-enrolled (u102)
err-raid-completed (u103)
err-insufficient-tribute (u104)
err-invalid-solution-path (u401)
err-no-treasures-to-claim (u107)
```

## 🚀 Deployment

### Prerequisites
- Stacks blockchain access
- STX tokens for testing/deployment
- Clarity smart contract development environment

### Deployment Steps

1. **Compile Contract**
   ```bash
   clarinet check
   ```

2. **Run Tests**
   ```bash
   clarinet test
   ```

3. **Deploy to Testnet**
   ```bash
   clarinet deploy --network testnet
   ```

4. **Verify Deployment**
   ```bash
   clarinet console
   ```

### Configuration
- Set initial tribute fee (default: 1 STX)
- Configure quest master address
- Initialize contract state
