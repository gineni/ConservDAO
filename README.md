# ConservDAO

Natural resource protection voting contract enabling community-driven wildlife management decisions and conservation priority setting via token-weighted governance mechanics.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

ConservDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain using Clarity. It provides a transparent, token-weighted governance system for making collective decisions about conservation priorities, wildlife protection initiatives, and natural resource management.

The contract enables communities to:
- Create and vote on conservation proposals
- Allocate funding to approved projects
- Track conservation project progress
- Participate in democratic decision-making with proportional voting power

## Features

### Token-Weighted Governance
- **CONSERV-TOKEN**: Native fungible token for governance participation
- Voting power proportional to token holdings
- Minimum token threshold (1,000 tokens) required to create proposals

### Proposal System
- Five conservation-focused categories:
  1. Wildlife Protection
  2. Habitat Restoration
  3. Anti-Poaching
  4. Research Funding
  5. Community Education
- Configurable funding amounts per proposal
- Automatic proposal lifecycle management

### Voting Mechanics
- 7-day voting period (~1,008 blocks)
- 30% quorum requirement for proposal validity
- Simple majority determines outcome
- One vote per member per proposal
- Vote weight equals token balance at time of voting

### Treasury Management
- STX contributions to conservation treasury
- Automatic fund allocation to approved projects
- Transparent balance tracking

### Token Locking
- Optional token locking mechanism
- Track member participation history

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 1,008 blocks (~7 days) |
| Quorum Requirement | 30% of total supply |
| Proposal Threshold | 1,000 tokens |
| Max Title Length | 100 characters |
| Max Description Length | 500 characters |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Specified proposal does not exist |
| u102 | ERR-ALREADY-VOTED | Member has already voted on proposal |
| u103 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u104 | ERR-PROPOSAL-STILL-ACTIVE | Voting period not yet complete |
| u105 | ERR-INSUFFICIENT-TOKENS | Inadequate token balance |
| u106 | ERR-INVALID-PROPOSAL | Invalid proposal parameters |
| u107 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal already finalized |
| u108 | ERR-ZERO-AMOUNT | Amount must be greater than zero |
| u109 | ERR-TRANSFER-FAILED | Token transfer unsuccessful |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ConservDAO.git
cd ConservDAO
```

2. Install dependencies:
```bash
cd ConservDAO_contract
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a wildlife protection proposal requesting 50,000 microSTX
(contract-call? .ConservDAO create-proposal
    "Protect Endangered Rhinos"
    "Fund anti-poaching patrols in Kruger National Park region"
    u1  ;; CATEGORY-WILDLIFE-PROTECTION
    u50000
)
```

### Casting a Vote

```clarity
;; Vote in favor of proposal #1
(contract-call? .ConservDAO vote u1 true)

;; Vote against proposal #2
(contract-call? .ConservDAO vote u2 false)
```

### Executing a Passed Proposal

```clarity
;; Execute proposal after voting period ends
(contract-call? .ConservDAO execute-proposal u1)
```

### Contributing to Treasury

```clarity
;; Contribute 10,000 microSTX to the conservation treasury
(contract-call? .ConservDAO contribute-to-treasury u10000)
```

### Querying Proposal Status

```clarity
;; Get proposal details
(contract-call? .ConservDAO get-proposal u1)

;; Check if proposal is still active
(contract-call? .ConservDAO is-proposal-active u1)

;; Check if quorum has been reached
(contract-call? .ConservDAO is-quorum-reached u1)
```

### Token Operations

```clarity
;; Check token balance
(contract-call? .ConservDAO get-token-balance 'SP123...)

;; Transfer tokens to another member
(contract-call? .ConservDAO transfer-tokens u500 tx-sender 'SP456...)

;; Lock tokens for governance
(contract-call? .ConservDAO lock-tokens u1000)

;; Unlock tokens
(contract-call? .ConservDAO unlock-tokens u500)
```

## Contract Functions

### Public Functions

#### Token Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-tokens` | `recipient: principal, amount: uint` | Mint governance tokens (owner only) |
| `transfer-tokens` | `amount: uint, sender: principal, recipient: principal` | Transfer tokens between members |
| `lock-tokens` | `amount: uint` | Lock tokens for governance participation |
| `unlock-tokens` | `amount: uint` | Unlock previously locked tokens |

#### Proposal Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii, description: string-ascii, category: uint, funding-amount: uint` | Create a new conservation proposal |
| `vote` | `proposal-id: uint, support: bool` | Cast a token-weighted vote |
| `execute-proposal` | `proposal-id: uint` | Finalize proposal after voting ends |

#### Treasury

| Function | Parameters | Description |
|----------|------------|-------------|
| `contribute-to-treasury` | `amount: uint` | Contribute STX to the treasury |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-proposal` | `proposal-id: uint` | `optional proposal` | Get proposal details |
| `get-vote` | `proposal-id: uint, voter: principal` | `optional vote` | Get vote information |
| `get-member-info` | `member: principal` | `optional member-info` | Get member statistics |
| `get-proposal-count` | - | `uint` | Total number of proposals |
| `get-total-supply` | - | `uint` | Total token supply |
| `get-treasury-balance` | - | `uint` | Current treasury balance |
| `get-token-balance` | `member: principal` | `uint` | Member's token balance |
| `is-proposal-active` | `proposal-id: uint` | `bool` | Check if voting is active |
| `get-voting-power` | `member: principal` | `uint` | Get member's voting power |
| `get-conservation-project` | `project-id: uint` | `optional project` | Get approved project details |
| `is-quorum-reached` | `proposal-id: uint` | `bool` | Check quorum status |
| `get-category-name` | `category: uint` | `string-ascii` | Get category display name |

### Data Structures

#### Proposal

```clarity
{
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: uint,
    funding-amount: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
}
```

#### Vote

```clarity
{
    amount: uint,
    support: bool
}
```

#### Member Info

```clarity
{
    tokens-locked: uint,
    proposals-created: uint,
    last-vote-block: uint
}
```

#### Conservation Project

```clarity
{
    name: (string-ascii 100),
    location: (string-ascii 100),
    status: (string-ascii 20),
    funds-allocated: uint,
    proposal-id: uint
}
```

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
cd ConservDAO_contract
clarinet console
```

2. Deploy and interact with the contract:
```clarity
;; The contract is automatically deployed as .ConservDAO
;; Mint initial tokens to yourself
(contract-call? .ConservDAO mint-tokens tx-sender u10000)
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update `settings/Mainnet.toml` with production parameters

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Execute deployment:
```bash
clarinet deployments apply --mainnet
```

5. Verify deployment on [Stacks Explorer](https://explorer.stacks.co)

## Security Notes

### Access Control
- Token minting restricted to contract owner
- Token transfers require sender authorization
- Proposal creation requires minimum token threshold

### Voting Security
- Single vote per member per proposal enforced
- Vote weight captured at voting time (snapshot)
- Votes are immutable once cast

### Proposal Safeguards
- Proposals cannot be executed during active voting
- Quorum requirement prevents low-participation decisions
- Category validation prevents invalid proposal types

### Known Considerations

1. **Flash Loan Protection**: Voting power is based on token balance at vote time. Consider implementing time-weighted voting for additional protection against flash loan attacks.

2. **Token Concentration**: Large token holders have proportionally more voting power. Consider implementing vote caps or quadratic voting for more equitable governance.

3. **Proposal Spam**: The 1,000 token threshold helps prevent spam but may be adjusted based on community needs.

4. **Treasury Management**: Treasury funds are held by the contract. Implement additional multi-sig or timelock mechanisms for fund disbursement in production.

5. **Upgrade Path**: This contract version is immutable once deployed. Plan for governance-controlled upgrade mechanisms if needed.

### Audit Recommendations

Before mainnet deployment:
- Conduct formal security audit
- Perform extensive testnet testing
- Review all access control patterns
- Validate arithmetic operations for overflow/underflow
- Test edge cases for all voting scenarios

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

Built with Clarity on Stacks Blockchain
