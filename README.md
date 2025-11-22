# ValidatorVote

A comprehensive stake-weighted voting system for blockchain validator selection and rotation on the Stacks blockchain. This smart contract implements commitment bonding, stake-weighted voting mechanics, and slashing-based reputation management for decentralized validator governance.

## Overview

ValidatorVote enables decentralized validator management through a transparent, stake-based voting mechanism. Validators must stake STX tokens to participate, and their voting power is proportional to their stake. The system includes built-in mechanisms for reputation tracking, slashing penalties for misbehavior, and time-locked unstaking periods to ensure network security.

## Features

- **Stake-Based Validator Registration**: Validators must stake a minimum amount of STX to participate in the network
- **Weighted Voting System**: Voting power is proportional to staked amount, ensuring skin-in-the-game governance
- **Epoch-Based Rotation**: Time-bound voting periods (epochs) for regular validator set updates
- **Reputation Management**: Dynamic reputation scores based on validator behavior and slash history
- **Slashing Mechanism**: Penalty system for validator misbehavior with automatic stake reduction
- **Cooldown Periods**: Time-locked unstaking to prevent sudden exits and ensure network stability
- **Active Validator Cap**: Maximum limit on active validators to maintain network efficiency
- **Transparent Vote Tracking**: On-chain record of all votes and validator performance metrics

## Technical Specifications

### Contract Details

- **Language**: Clarity (Stacks Smart Contract)
- **Clarity Version**: 3
- **Blockchain**: Stacks
- **Contract Name**: ValidatorVote

### Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| MIN-STAKE | 1,000,000 microSTX (1 STX) | Minimum stake required to register as validator |
| MAX-VALIDATORS | 21 | Maximum number of active validators |
| VOTING-PERIOD | 144 blocks (~24 hours) | Duration of each voting epoch |
| SLASH-PERCENTAGE | 10% | Percentage of stake slashed for violations |
| COOLDOWN-PERIOD | 1,008 blocks (~7 days) | Waiting period after unstaking request |

### Data Structures

#### Validator Record
```clarity
{
    stake: uint,                    // Amount of STX staked
    reputation-score: uint,         // Score from 0-100
    is-active: bool,                // Active validator status
    joined-epoch: uint,             // Epoch when validator joined
    total-votes-received: uint,     // Cumulative votes received
    slash-count: uint,              // Number of times slashed
    last-active-epoch: uint         // Last epoch when active
}
```

#### Vote Record
```clarity
{
    voted-for: principal,           // Validator being voted for
    vote-weight: uint,              // Weight of vote (stake amount)
    block-height: uint              // Block when vote was cast
}
```

#### Unstaking Request
```clarity
{
    amount: uint,                   // Amount to unstake
    unlock-block: uint              // Block height when unstaking completes
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) v16 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ValidatorVote
```

2. Navigate to the contract directory:
```bash
cd ValidatorVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

The contract must be initialized before use (only contract owner):

```clarity
(contract-call? .ValidatorVote initialize)
```

### Register as a Validator

Register with the minimum required stake (1 STX = 1,000,000 microSTX):

```clarity
(contract-call? .ValidatorVote register-validator u1000000)
```

### Add Additional Stake

Increase your stake to gain more voting power:

```clarity
(contract-call? .ValidatorVote add-stake u500000)
```

### Vote for a Validator

Cast a stake-weighted vote for a validator during an active epoch:

```clarity
(contract-call? .ValidatorVote vote-for-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Activate Validator Status

Become an active validator (requires owner approval or self-activation):

```clarity
(contract-call? .ValidatorVote activate-validator tx-sender)
```

### Request Unstaking

Initiate unstaking process (only for inactive validators):

```clarity
(contract-call? .ValidatorVote request-unstake u500000)
```

### Complete Unstaking

After cooldown period expires, complete the unstaking:

```clarity
(contract-call? .ValidatorVote complete-unstake)
```

### End Current Epoch

Any user can end an epoch after the voting period expires:

```clarity
(contract-call? .ValidatorVote end-epoch)
```

## Contract Functions Documentation

### Read-Only Functions

#### get-validator-info
```clarity
(get-validator-info (validator principal))
```
Returns complete validator information including stake, reputation, and voting history.

#### get-total-staked
```clarity
(get-total-staked)
```
Returns the total amount of STX staked across all validators.

#### get-current-epoch
```clarity
(get-current-epoch)
```
Returns the current epoch number.

#### get-validator-count
```clarity
(get-validator-count)
```
Returns the total number of registered validators.

#### get-active-validator-count
```clarity
(get-active-validator-count)
```
Returns the number of currently active validators.

#### is-voting-active
```clarity
(is-voting-active)
```
Returns true if the current epoch's voting period is still active.

#### get-vote-info
```clarity
(get-vote-info (voter principal) (epoch uint))
```
Returns vote information for a specific voter in a specific epoch.

#### get-validator-votes
```clarity
(get-validator-votes (validator principal) (epoch uint))
```
Returns total vote weight received by a validator in a specific epoch.

#### get-epoch-results
```clarity
(get-epoch-results (epoch uint))
```
Returns results for a completed epoch.

#### get-unstaking-request
```clarity
(get-unstaking-request (staker principal))
```
Returns pending unstaking request details for a staker.

#### calculate-reputation
```clarity
(calculate-reputation (validator principal))
```
Calculates current reputation score (0-100) based on slash history.

### Public Functions

#### register-validator
```clarity
(register-validator (stake-amount uint))
```
Register as a new validator with initial stake. Requires minimum stake of 1 STX.

**Errors:**
- ERR-INSUFFICIENT-STAKE (u103): Stake below minimum requirement
- ERR-ALREADY-REGISTERED (u101): Address already registered

#### add-stake
```clarity
(add-stake (additional-stake uint))
```
Add more stake to existing validator position.

**Errors:**
- ERR-NOT-REGISTERED (u102): Validator not registered
- ERR-INVALID-AMOUNT (u104): Invalid stake amount

#### request-unstake
```clarity
(request-unstake (amount uint))
```
Request to unstake tokens. Initiates cooldown period of 7 days.

**Errors:**
- ERR-NOT-REGISTERED (u102): Validator not registered
- ERR-INSUFFICIENT-STAKE (u103): Requesting more than staked
- ERR-VALIDATOR-ACTIVE (u110): Cannot unstake while active

#### complete-unstake
```clarity
(complete-unstake)
```
Complete unstaking after cooldown period expires.

**Errors:**
- ERR-NO-STAKE (u108): No unstaking request found
- ERR-COOLDOWN-ACTIVE (u112): Cooldown period not expired

#### vote-for-validator
```clarity
(vote-for-validator (validator principal))
```
Cast a stake-weighted vote for a validator in the current epoch.

**Errors:**
- ERR-NOT-REGISTERED (u102): Voter or validator not registered
- ERR-VOTING-ENDED (u106): Voting period expired
- ERR-ALREADY-VOTED (u105): Already voted in current epoch
- ERR-NO-STAKE (u108): No stake to vote with

#### end-epoch
```clarity
(end-epoch)
```
End current voting epoch and start new one. Can be called by anyone after voting period.

**Errors:**
- ERR-VOTING-NOT-ENDED (u107): Voting period still active

#### activate-validator
```clarity
(activate-validator (validator principal))
```
Activate a validator to join the active set. Limited to MAX-VALIDATORS.

**Errors:**
- ERR-NOT-AUTHORIZED (u100): Not owner or validator
- ERR-NOT-REGISTERED (u102): Validator not registered
- ERR-ALREADY-REGISTERED (u101): Already active

#### deactivate-validator
```clarity
(deactivate-validator (validator principal))
```
Deactivate a validator from the active set.

**Errors:**
- ERR-NOT-AUTHORIZED (u100): Not owner or validator
- ERR-NOT-ACTIVE-VALIDATOR (u111): Validator not active

#### slash-validator
```clarity
(slash-validator (validator principal) (reason (string-ascii 256)))
```
Slash a validator for misbehavior. Reduces stake by SLASH-PERCENTAGE and deactivates validator.

**Errors:**
- ERR-NOT-AUTHORIZED (u100): Not contract owner
- ERR-NOT-REGISTERED (u102): Validator not registered
- ERR-NO-STAKE (u108): No stake to slash

#### initialize
```clarity
(initialize)
```
Initialize the contract and start first epoch. Can only be called once by contract owner.

**Errors:**
- ERR-NOT-AUTHORIZED (u100): Not contract owner
- ERR-ALREADY-REGISTERED (u101): Already initialized

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize:
```clarity
(contract-call? .ValidatorVote initialize)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
clarinet run --testnet initialize.ts
```

### Mainnet Deployment

1. Update mainnet configuration in `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the contract with the owner account

5. Monitor initial validator registrations and first epoch

## Security Considerations

### Access Control

- **Contract Owner Privileges**: The contract owner can slash validators and has special activation rights. Choose a secure, possibly multi-sig address for the owner.
- **Self-Governance**: Validators can activate/deactivate themselves, enabling decentralized participation.

### Economic Security

- **Minimum Stake Requirement**: 1 STX minimum prevents spam registrations while keeping barrier to entry reasonable.
- **Cooldown Period**: 7-day unstaking delay prevents rapid exit during network stress.
- **Slashing Risk**: 10% penalty per violation creates strong incentive for honest behavior.
- **Reputation System**: Cumulative slash count creates long-term consequences for misbehavior.

### Operational Security

- **Voting Period**: 24-hour epochs balance responsiveness with stability.
- **Active Validator Cap**: 21 validator limit ensures manageable consensus set.
- **Vote Finality**: Votes cannot be changed once cast in an epoch.
- **No Emergency Stops**: Contract has no pause mechanism; thoroughly test before deployment.

### Known Limitations

1. **No Stake Delegation**: Validators must use their own stake; delegation not supported.
2. **Manual Slashing**: Owner must manually invoke slash function; no automatic slashing.
3. **Fixed Parameters**: Constants like voting period and slash percentage cannot be changed after deployment.
4. **Single Vote Per Epoch**: Each validator can only vote once per epoch.
5. **No Vote Withdrawal**: Votes cannot be retracted or changed during an epoch.

### Best Practices

- Regularly monitor validator reputation scores
- Implement off-chain monitoring for validator performance
- Use multi-signature wallet for contract owner operations
- Document all slashing events with detailed reasons
- Maintain transparency through public validator dashboards
- Test epoch transitions thoroughly before mainnet use
- Implement proper key management for validator accounts

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-REGISTERED | Entity already registered/initialized |
| u102 | ERR-NOT-REGISTERED | Validator not found in registry |
| u103 | ERR-INSUFFICIENT-STAKE | Stake amount below requirement |
| u104 | ERR-INVALID-AMOUNT | Invalid amount provided |
| u105 | ERR-ALREADY-VOTED | Already voted in current epoch |
| u106 | ERR-VOTING-ENDED | Voting period has expired |
| u107 | ERR-VOTING-NOT-ENDED | Voting period still active |
| u108 | ERR-NO-STAKE | No stake available |
| u109 | ERR-SLASHING-FAILED | Slashing operation failed |
| u110 | ERR-VALIDATOR-ACTIVE | Validator currently active |
| u111 | ERR-NOT-ACTIVE-VALIDATOR | Validator not in active set |
| u112 | ERR-COOLDOWN-ACTIVE | Cooldown period not expired |

## License

This project is provided as-is for educational and development purposes. Please review and test thoroughly before any production use.

## Contributing

Contributions are welcome! Please ensure all tests pass and add new tests for any additional functionality.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
