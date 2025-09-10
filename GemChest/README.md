#  GemChest - Secure Digital Vault

**A smart contract-based digital vault for the Stacks blockchain that allows users to securely lock STX tokens with customizable time-locks and trusted guardian recovery mechanisms.**

## 🌟 Overview

GemChest is a sophisticated time-locked vault system built on the Stacks blockchain using Clarity smart contracts. It provides users with a secure way to lock their STX tokens for predetermined periods while incorporating safety mechanisms through trusted guardians who can recover funds under specific conditions.

## ✨ Key Features

### 🔒 Time-Locked Vaults
- **Flexible Duration**: Lock tokens for 1 day to 1 year
- **Customizable Periods**: Set your own lock duration within allowed limits
- **Extension Support**: Extend lock periods without unlocking funds
- **Automated Unlocking**: Funds automatically become available after the lock period

### 👥 Guardian Protection System
- **Trusted Guardians**: Appoint trusted individuals as guardians for your vault
- **Recovery Mechanism**: Guardians can recover funds if you become inactive
- **Configurable Recovery Periods**: Set custom recovery timeframes (default: 30 days)
- **Status Management**: Full control over guardian appointments and dismissals

### 🛡️ Security Features
- **Owner-Only Access**: Only vault owners can deposit, withdraw, and manage settings
- **Activity Tracking**: Automatic tracking of user activity to prevent premature guardian recovery
- **Validation Checks**: Comprehensive validation for all operations
- **Error Handling**: Detailed error codes for debugging and user feedback

## 🏗️ Architecture

### Core Data Structures

```clarity
;; Gem Chest structure
{
    gems: uint,                    ;; Amount of STX locked
    unlock-height: uint,           ;; Block height when funds unlock
    lock-duration: uint,           ;; Duration of the lock in blocks
    guardian: (optional principal), ;; Trusted guardian address
    guardian-status: uint,         ;; Guardian trust status
    recovery-period: uint,         ;; Blocks before guardian can recover
    last-activity: uint,           ;; Last activity block height
    gem-type: (string-ascii 32)   ;; Type of locked asset
}
```

### Guardian Status Levels
- `GUARDIAN-TRUSTED (1)`: Guardian can perform recovery operations
- `GUARDIAN-PROBATION (2)`: Reserved for future use
- `GUARDIAN-DISMISSED (0)`: No guardian or guardian dismissed

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for deposits and transaction fees
- Basic understanding of blockchain time-locks

### Deployment
1. Deploy the GemChest contract to the Stacks blockchain
2. Note the contract address for interaction
3. Verify deployment through a Stacks explorer

## 📚 Usage Guide

### Creating Your First Vault

```clarity
;; Create a vault locked for 30 days with a guardian
(contract-call? .gemchest create-chest u4320 (some 'SP1234...GUARDIAN) u4320)
```

**Parameters:**
- `lock-duration`: Duration in blocks (4320 blocks ≈ 30 days)
- `guardian`: Optional trusted guardian address
- `recovery-period`: Blocks before guardian can recover funds

### Depositing Gems (STX)

```clarity
;; Deposit 100 STX into your vault
(contract-call? .gemchest deposit-gems u100000000)
```
*Note: STX amounts are in microSTX (1 STX = 1,000,000 microSTX)*

### Withdrawing Gems

```clarity
;; Withdraw 50 STX after unlock period
(contract-call? .gemchest withdraw-gems u50000000)
```

### Managing Your Vault

#### Extending Lock Period
```clarity
;; Extend lock by 7 days (1008 blocks)
(contract-call? .gemchest extend-lock u1008)
```

#### Appointing a New Guardian
```clarity
;; Set a new guardian
(contract-call? .gemchest appoint-guardian (some 'SP5678...NEWGUARDIAN))

;; Remove guardian
(contract-call? .gemchest appoint-guardian none)
```

#### Updating Activity Status
```clarity
;; Reset inactivity timer
(contract-call? .gemchest update-activity)
```

## 🔍 Read-Only Functions

### Check Vault Details
```clarity
(contract-call? .gemchest get-chest-details 'SP1234...OWNER)
```

### Check Lock Status
```clarity
(contract-call? .gemchest is-unlocked 'SP1234...OWNER)
```

### Get Remaining Lock Time
```clarity
(contract-call? .gemchest get-remaining-lock-time 'SP1234...OWNER)
```

### Verify Guardian Recovery Eligibility
```clarity
(contract-call? .gemchest can-perform-guardian-recovery 'SP1234...OWNER 'SP5678...GUARDIAN)
```

## 🔐 Guardian Recovery System

### How It Works
1. **Inactivity Detection**: If vault owner doesn't interact for the recovery period
2. **Post-Unlock Recovery**: After the unlock period + recovery period has passed
3. **Guardian Action**: Trusted guardian can recover all funds
4. **Vault Closure**: Vault is automatically closed after recovery

### Recovery Conditions
A guardian can recover funds when **either** condition is met:
- Current block height ≥ (unlock height + recovery period)
- Owner inactivity duration ≥ recovery period

### Example Recovery Scenario
```clarity
;; Guardian recovers inactive owner's funds
(contract-call? .gemchest guardian-recovery 'SP1234...INACTIVEOWNER)
```

## ⚠️ Important Considerations

### Time Calculations
- **Stacks blocks**: ~10 minutes per block average
- **Daily blocks**: ~144 blocks
- **Monthly blocks**: ~4,320 blocks
- **Yearly blocks**: ~52,560 blocks

### Security Best Practices
1. **Choose Trusted Guardians**: Only appoint guardians you completely trust
2. **Regular Activity**: Update activity periodically to prevent premature recovery
3. **Secure Keys**: Keep your private keys secure and backed up
4. **Test Small Amounts**: Start with small deposits to understand the system
5. **Monitor Status**: Regularly check your vault status and remaining time

### Limitations
- **Single Asset Type**: Currently supports only STX tokens
- **No Partial Guardian Recovery**: Guardians recover all funds or none
- **Irreversible Operations**: Guardian recovery and withdrawals cannot be undone
- **Block Time Variations**: Actual times may vary due to network conditions

## 🐛 Error Codes Reference

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-ACCESS-DENIED | Unauthorized access attempt |
| u101 | ERR-NO-CHEST | Vault doesn't exist |
| u102 | ERR-CHEST-EXISTS | Vault already exists for this owner |
| u103 | ERR-STILL-LOCKED | Vault is still locked |
| u104 | ERR-RECOVERY-EXPIRED | Recovery period has expired |
| u105 | ERR-INSUFFICIENT-GEMS | Insufficient funds in vault |
| u106 | ERR-INVALID-LOCK-DURATION | Invalid lock duration specified |
| u107 | ERR-EXTENSION-TOO-SHORT | Lock extension too short |
| u108 | ERR-INVALID-GUARDIAN | Invalid guardian specified |
| u109 | ERR-NO-GUARDIAN | No guardian appointed |
| u110 | ERR-GUARDIAN-NOT-TRUSTED | Guardian not trusted |

## 🧪 Testing

### Basic Flow Test
1. Deploy contract
2. Create vault with 1-day lock
3. Deposit STX
4. Wait for unlock period
5. Withdraw funds
6. Verify vault status

### Guardian Recovery Test
1. Create vault with guardian and short recovery period
2. Deposit STX
3. Wait for recovery conditions
4. Have guardian perform recovery
5. Verify funds transferred and vault closed

## 🤝 Contributing

We welcome contributions to GemChest! Please follow these guidelines:

1. **Fork** the repository
2. **Create** a feature branch
3. **Write** tests for new functionality
4. **Ensure** all tests pass
5. **Submit** a pull request with detailed description

### Development Setup
```bash
# Install Clarinet CLI
npm install -g @hirosystems/clarinet-cli

# Clone repository
git clone https://github.com/yourusername/gemchest
cd gemchest

# Run tests
clarinet test

# Check syntax
clarinet check
```