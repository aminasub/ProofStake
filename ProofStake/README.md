# ProofStake Smart Contract

A comprehensive staking smart contract built on the Stacks blockchain using Clarity language. ProofStake allows users to stake STX tokens and earn rewards based on their stake amount and duration.

## Overview

ProofStake is a decentralized staking protocol that enables STX token holders to:
- Stake their tokens to earn passive rewards
- Participate in network security through proof-of-stake mechanisms
- Withdraw their stakes after a predetermined lock period
- Claim accumulated rewards at any time

The contract implements a time-locked staking mechanism with configurable reward rates and emergency controls for enhanced security.

## Features

### Core Functionality
- ✅ **STX Token Staking**: Stake STX tokens with minimum requirements
- ✅ **Time-locked Stakes**: Enforced lock period to ensure commitment
- ✅ **Reward Distribution**: Automatic reward calculation based on stake duration
- ✅ **Flexible Unstaking**: Withdraw stakes after lock period expires
- ✅ **Reward Claims**: Claim accumulated rewards independently of unstaking

### Security Features
- 🔒 **Owner Controls**: Administrative functions restricted to contract owner
- 🔒 **Emergency Pause**: Contract can be paused in emergency situations
- 🔒 **Input Validation**: Comprehensive validation of all user inputs
- 🔒 **Balance Checks**: Prevents overdrafts and invalid operations
- 🔒 **Error Handling**: Descriptive error codes for all failure scenarios

### Transparency Features
- 📊 **Public Statistics**: View total staked amounts and reward pools
- 📊 **User Analytics**: Check individual stake information and rewards
- 📊 **Contract Status**: Monitor contract health and configuration

## Contract Architecture

### Constants
```clarity
MIN-STAKE-AMOUNT: 1,000,000 microSTX (1 STX)
LOCK-PERIOD: 1,008 blocks (~1 week)
REWARD-RATE: 0.1% per lock period
```

### Data Structures

#### Stakes Map
```clarity
stakes: {
  principal -> {
    amount: uint,           // Staked amount in microSTX
    start-block: uint,      // Block when stake was created
    last-claim-block: uint  // Last block when rewards were claimed
  }
}
```

#### User Rewards Map
```clarity
user-rewards: {
  principal -> uint  // Accumulated unclaimed rewards
}
```

### State Variables
- `total-staked`: Total amount of STX staked across all users
- `reward-pool`: Available rewards for distribution
- `contract-active`: Emergency pause status

## Installation & Deployment

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For deployment
- Node.js 16+ (for testing frameworks)

### Local Development Setup

1. **Clone and Setup**
```bash
git clone <repository-url>
cd proofstake-contract
clarinet new proofstake
```

2. **Add Contract**
```bash
# Copy the contract code to contracts/proofstake.clar
cp proofstake.clar contracts/
```

3. **Configure Clarinet.toml**
```toml
[project]
name = "proofstake"
requirements = []
telemetry = false

[contracts.proofstake]
path = "contracts/proofstake.clar"
clarity_version = 2
epoch = "2.4"
```

4. **Local Testing**
```bash
clarinet check
clarinet test
```

### Testnet Deployment

1. **Prepare Deployment Script**
```bash
stx deploy_contract proofstake.clar proofstake \
  --testnet \
  --private-key <your-private-key>
```

2. **Initialize Contract**
```bash
stx call_contract_func <contract-address> proofstake initialize-contract \
  -t "(u10000000)" \  # 10 STX initial reward pool
  --testnet \
  --private-key <your-private-key>
```

### Mainnet Deployment

⚠️ **Warning**: Thoroughly test on testnet before mainnet deployment

```bash
stx deploy_contract proofstake.clar proofstake \
  --mainnet \
  --private-key <your-private-key>
```

## Usage Guide

### For Stakers

#### 1. Staking STX Tokens

```bash
# Stake 5 STX (5,000,000 microSTX)
stx call_contract_func <contract-address> proofstake stake \
  -t "(u5000000)" \
  --testnet \
  --private-key <your-private-key>
```

**Requirements:**
- Minimum stake: 1 STX
- Must have sufficient STX balance
- Contract must be active

#### 2. Checking Stake Information

```bash
stx call_read_only_func <contract-address> proofstake get-stake-info \
  -t "(<your-principal-address>)" \
  --testnet
```

#### 3. Viewing Rewards

```bash
stx call_read_only_func <contract-address> proofstake get-user-rewards \
  -t "(<your-principal-address>)" \
  --testnet
```

#### 4. Claiming Rewards

```bash
stx call_contract_func <contract-address> proofstake claim-rewards \
  --testnet \
  --private-key <your-private-key>
```

#### 5. Unstaking Tokens

```bash
# Unstake 2 STX after lock period
stx call_contract_func <contract-address> proofstake unstake \
  -t "(u2000000)" \
  --testnet \
  --private-key <your-private-key>
```

**Requirements:**
- Lock period must have passed (1008 blocks ≈ 1 week)
- Cannot unstake more than staked amount

### For Contract Owners

#### Adding to Reward Pool

```bash
stx call_contract_func <contract-address> proofstake add-to-reward-pool \
  -t "(u5000000)" \  # Add 5 STX to reward pool
  --testnet \
  --private-key <owner-private-key>
```

#### Emergency Controls

```bash
# Pause/unpause contract
stx call_contract_func <contract-address> proofstake toggle-contract-status \
  --testnet \
  --private-key <owner-private-key>
```

## API Reference

### Public Functions

#### `stake(amount: uint)`
Stakes STX tokens for the calling principal.

**Parameters:**
- `amount`: Amount to stake in microSTX (minimum 1,000,000)

**Returns:** `(response uint uint)`
- Success: Staked amount
- Error codes: `u105` (invalid amount), `u101` (not authorized)

#### `unstake(amount: uint)`
Withdraws staked tokens after lock period.

**Parameters:**
- `amount`: Amount to unstake in microSTX

**Returns:** `(response uint uint)`
- Success: Unstaked amount
- Error codes: `u103` (no stake found), `u104` (stake locked), `u102` (insufficient balance)

#### `claim-rewards()`
Claims all accumulated rewards for the calling principal.

**Returns:** `(response uint uint)`
- Success: Claimed reward amount
- Error codes: `u102` (insufficient balance), `u106` (pool empty)

#### `initialize-contract(initial-reward-pool: uint)` *(Owner Only)*
Initializes the contract with an initial reward pool.

**Parameters:**
- `initial-reward-pool`: Initial amount for reward distribution

#### `add-to-reward-pool(amount: uint)` *(Owner Only)*
Adds STX to the reward pool for distribution.

**Parameters:**
- `amount`: Amount to add in microSTX

#### `toggle-contract-status()` *(Owner Only)*
Pauses or unpauses the contract.

### Read-Only Functions

#### `get-stake-info(user: principal)`
Returns stake information for a user.

**Returns:**
```clarity
(optional {
  amount: uint,
  start-block: uint,
  last-claim-block: uint
})
```

#### `get-user-rewards(user: principal)`
Returns total rewards (claimed + pending) for a user.

**Returns:** `uint`

#### `get-contract-stats()`
Returns contract statistics and configuration.

**Returns:**
```clarity
{
  total-staked: uint,
  reward-pool: uint,
  contract-active: bool,
  min-stake-amount: uint,
  lock-period: uint
}
```

#### `get-total-staked()`
Returns total amount staked across all users.

**Returns:** `uint`

#### `get-reward-pool()`
Returns available reward pool balance.

**Returns:** `uint`

#### `is-contract-active()`
Returns contract active status.

**Returns:** `bool`

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-OWNER-ONLY` | Operation restricted to contract owner |
| 101 | `ERR-NOT-AUTHORIZED` | Contract is paused or user not authorized |
| 102 | `ERR-INSUFFICIENT-BALANCE` | Insufficient balance for operation |
| 103 | `ERR-NO-STAKE-FOUND` | No stake exists for user |
| 104 | `ERR-STAKE-LOCKED` | Stake is still in lock period |
| 105 | `ERR-INVALID-AMOUNT` | Amount below minimum or invalid |
| 106 | `ERR-POOL-EMPTY` | Reward pool insufficient for payout |

## Security Considerations

### Smart Contract Security

1. **Access Control**: Administrative functions are restricted to the contract owner
2. **Input Validation**: All user inputs are validated before processing
3. **Integer Overflow**: Clarity's built-in protection against integer overflow
4. **Reentrancy**: Contract design prevents reentrancy attacks
5. **Emergency Controls**: Owner can pause contract in emergency situations

### Economic Security

1. **Minimum Stake**: Prevents spam attacks with dust amounts
2. **Lock Period**: Ensures commitment and prevents quick arbitrage
3. **Reward Pool Management**: Rewards can only be distributed from funded pool
4. **Balance Checks**: Prevents overdrafts and maintains solvency

### Operational Security

1. **Owner Key Management**: Secure storage of owner private keys
2. **Multi-signature**: Consider multi-sig wallet for owner functions
3. **Monitoring**: Regular monitoring of contract state and unusual activity
4. **Upgrade Strategy**: Plan for potential contract upgrades or migration

## Testing

### Unit Tests

Create comprehensive test suites covering:

```bash
# Example test structure
tests/
├── integration_test.ts
├── unit_tests/
│   ├── staking_test.ts
│   ├── rewards_test.ts
│   ├── unstaking_test.ts
│   └── admin_test.ts
└── helpers/
    └── test_utils.ts
```

### Test Coverage Areas

1. **Staking Logic**
   - Minimum stake enforcement
   - Multiple stakes accumulation
   - Balance transfers

2. **Reward Calculation**
   - Time-based reward accrual
   - Accurate reward calculations
   - Reward claiming

3. **Unstaking Process**
   - Lock period enforcement
   - Partial unstaking
   - Complete unstaking

4. **Administrative Functions**
   - Owner-only access
   - Emergency pause/unpause
   - Reward pool management

5. **Edge Cases**
   - Zero amounts
   - Maximum values
   - Contract pause scenarios

### Running Tests

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/unit_tests/staking_test.ts

# Generate coverage report
clarinet test --coverage
```

## Gas Optimization

The contract is optimized for gas efficiency:

1. **Efficient Data Structures**: Minimal storage footprint
2. **Batch Operations**: Single transaction for multiple operations where possible
3. **Lazy Calculations**: Rewards calculated on-demand rather than stored
4. **Minimal External Calls**: Reduced cross-contract interactions

## Monitoring and Analytics

### Key Metrics to Track

1. **Usage Metrics**
   - Total Value Locked (TVL)
   - Number of active stakers
   - Average stake size and duration

2. **Financial Metrics**
   - Total rewards distributed
   - Reward pool utilization
   - Yield rates

3. **Operational Metrics**
   - Contract health status
   - Error rates and types
   - Gas usage patterns

### Dashboard Integration

Consider integrating with:
- DeFi Pulse for TVL tracking
- Dune Analytics for custom dashboards
- The Graph Protocol for indexing
- Custom monitoring solutions

## Roadmap

### Phase 1: Core Implementation ✅
- Basic staking and unstaking
- Reward calculations
- Administrative controls

### Phase 2: Enhanced Features 🚧
- Delegation mechanisms
- Slashing conditions
- Governance integration

### Phase 3: Advanced Features 📋
- Liquid staking tokens
- Cross-chain compatibility
- DeFi integrations

## Contributing

We welcome contributions! Please follow these guidelines:

### Development Process

1. **Fork and Clone**
```bash
git fork <repository>
git clone <your-fork>
cd proofstake-contract
```

2. **Create Feature Branch**
```bash
git checkout -b feature/your-feature-name
```

3. **Development Standards**
- Follow Clarity best practices
- Add comprehensive tests
- Update documentation
- Follow commit message conventions

4. **Testing Requirements**
- All tests must pass
- Maintain 95%+ test coverage
- Include integration tests

5. **Pull Request Process**
- Create detailed PR description
- Reference related issues
- Request reviews from maintainers

### Code Style

- Use descriptive variable names
- Include comprehensive comments
- Follow Clarity naming conventions
- Maintain consistent indentation

### Bug Reports

Please include:
- Contract version
- Environment details
- Steps to reproduce
- Expected vs actual behavior
- Relevant logs or error messages

## Community

- **Discord**: [Join our community](https://discord.gg/stacks)
- **Twitter**: [@StacksOrg](https://twitter.com/StacksOrg)
- **Forum**: [Stacks Community Forum](https://forum.stacks.org)
- **GitHub**: [Report Issues](https://github.com/your-org/proofstake/issues)