# 🏆 Interactive Sports Sponsorships

> Fan staking platform with performance-based rewards tied to live sports metrics

## 🌟 Overview

Interactive Sports Sponsorships is a revolutionary blockchain platform where fans can stake tokens to support their favorite players and teams. Rewards are dynamically calculated based on real-world performance metrics, creating an engaging and interactive sports experience.

## ✨ Features

- **🎯 Player Staking**: Fans can stake STX tokens on individual players
- **📊 Performance Tracking**: Real-time performance metrics (points, assists, goals)
- **🏅 Dynamic Rewards**: Rewards tied to player performance with bonus multipliers  
- **⚽ Team Pools**: Collective staking on entire teams
- **📈 Fan Statistics**: Track your staking history and rewards
- **🔒 Season Management**: Admin controls for season activation/deactivation

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX tokens

### Installation

1. Clone the repository
2. Navigate to the project directory
3. Run `clarinet check` to verify the contract

## 🎮 Usage

### For Contract Owners

#### Initialize a New Season
```clarity
(contract-call? .Interactive-Sports-Sponsorships initialize-season)
```

#### Register a Player  
```clarity
(contract-call? .Interactive-Sports-Sponsorships register-player u1 "Lionel Messi" "PSG")
```

#### Update Player Performance
```clarity
(contract-call? .Interactive-Sports-Sponsorships update-performance u1 u1 u25 u8 u3)
;; player-id: 1, week: 1, points: 25, assists: 8, goals: 3
```

### For Fans

#### Stake on a Player
```clarity
(contract-call? .Interactive-Sports-Sponsorships stake-on-player u1 u5000000)
;; Stake 5 STX on player ID 1
```

#### Claim Rewards
```clarity
(contract-call? .Interactive-Sports-Sponsorships claim-rewards u1)
```

#### Unstake Tokens
```clarity
(contract-call? .Interactive-Sports-Sponsorships unstake u1)
```

### Read-Only Functions

#### Get Player Information
```clarity
(contract-call? .Interactive-Sports-Sponsorships get-player u1)
```

#### Check Your Stakes
```clarity
(contract-call? .Interactive-Sports-Sponsorships get-stake tx-sender u1)
```

#### View Fan Statistics
```clarity
(contract-call? .Interactive-Sports-Sponsorships get-fan-stats tx-sender)
```

#### Calculate Potential Rewards
```clarity
(contract-call? .Interactive-Sports-Sponsorships calculate-potential-reward tx-sender u1)
```

## 💡 How Rewards Work

### Base Reward Calculation
- Base reward = (Staked Amount × 150%) / 100
- Example: 5 STX staked = 7.5 STX base reward

### Performance Bonus
- Bonus triggered when performance score > 75
- Bonus = (Base Reward × (Performance Score - 75)) / 100
- Higher performance = Higher rewards! 🎉

### Performance Score Formula
- Points × 2 + Assists × 3 + Goals × 5
- Example: 25 points, 8 assists, 3 goals = 89 performance score

## 📋 Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| MIN_STAKE_AMOUNT | 1,000,000 μSTX | Minimum stake (1 STX) |
| MAX_STAKE_AMOUNT | 100,000,000 μSTX | Maximum stake (100 STX) |
| REWARD_MULTIPLIER | 150 | Base reward percentage |
| PERFORMANCE_THRESHOLD | 75 | Minimum score for bonus |

## 🛡️ Security Features

- Owner-only administrative functions
- Season activation controls
- Balance verification before transfers
- Stake amount limits
- Active status validation

## 📊 Contract Statistics

View real-time contract statistics:
```clarity
(contract-call? .Interactive-Sports-Sponsorships get-contract-stats)
```

Returns:
- Total staked amount across all players
- Number of registered players
- Current season status
- Available reward pool

## 🔄 Workflow

1. **🏁 Season Start**: Contract owner initializes new season
2. **👥 Player Registration**: Owner registers players with team info
3. **💰 Fan Staking**: Fans stake STX on preferred players
4. **📈 Performance Updates**: Owner updates weekly performance metrics
5. **🎁 Reward Claims**: Fans claim performance-based rewards
6. **🔄 Unstaking**: Fans can unstake anytime during active season
7. **🏆 Season End**: Owner closes season when complete

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

---

**Ready to revolutionize sports fan engagement? Start staking today! 🚀⚽🏀🏈**
