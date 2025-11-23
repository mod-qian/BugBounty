# BugBounty

A Clarity smart contract that issues SIP-010 compliant fungible tokens to reward whitehat hackers for security disclosures, tracking the on-chain impact of their contributions.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

BugBounty is a decentralized bug bounty platform built on the Stacks blockchain. It enables organizations to reward security researchers with BBT (BugBounty Token) based on the severity and impact of their vulnerability disclosures. The contract implements the SIP-010 fungible token standard and includes a comprehensive disclosure tracking system with tiered rewards.

## Features

- **SIP-010 Compliant Token**: Full implementation of the Stacks fungible token standard
- **Tiered Severity System**: Four severity levels (Low, Medium, High, Critical) with corresponding base rewards
- **Impact-Based Rewards**: Dynamic reward calculation based on severity, impact score, and reviewer-assigned multipliers
- **Reviewer Authorization**: Multi-reviewer system with owner-controlled authorization
- **Disclosure Tracking**: On-chain tracking of all security disclosures with timestamps and status
- **Reporter Statistics**: Track individual reporter contributions and total rewards earned
- **Bonus Minting**: Owner can mint additional tokens for special recognition
- **Event Logging**: Comprehensive event emission for off-chain tracking

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-010 |
| Token Name | BugBounty Token |
| Token Symbol | BBT |
| Decimals | 6 |
| Contract Version | 1.0.0 |

### Severity Levels and Base Rewards

| Severity | Level | Base Reward (BBT) |
|----------|-------|-------------------|
| Low | 1 | 100 |
| Medium | 2 | 500 |
| High | 3 | 2,000 |
| Critical | 4 | 10,000 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-invalid-amount | Invalid token amount specified |
| u103 | err-disclosure-not-found | Disclosure ID does not exist |
| u104 | err-already-rewarded | Disclosure has already been rewarded |
| u105 | err-invalid-severity | Severity level out of valid range |
| u106 | err-disclosure-exists | Disclosure already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/BugBounty.git
cd BugBounty
```

2. Install dependencies:
```bash
cd BugBounty_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### Using Clarinet Console

Start the Clarinet console for local development:

```bash
cd BugBounty_contract
clarinet console
```

### Example Interactions

#### Submit a Security Disclosure

```clarity
;; Submit a high-severity disclosure with impact score of 75
(contract-call? .BugBounty submit-disclosure u3 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef u75)
```

#### Add an Authorized Reviewer (Owner Only)

```clarity
;; Add a reviewer address
(contract-call? .BugBounty add-reviewer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Approve a Disclosure and Issue Reward

```clarity
;; Approve disclosure ID 0 with 150% multiplier (1.5x)
(contract-call? .BugBounty approve-disclosure u0 u150)
```

#### Transfer Tokens

```clarity
;; Transfer 1000 BBT to another address
(contract-call? .BugBounty transfer u1000 tx-sender 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG none)
```

#### Query Disclosure Details

```clarity
;; Get disclosure information
(contract-call? .BugBounty get-disclosure u0)
```

#### Check Reporter Statistics

```clarity
;; Get total rewards earned by a reporter
(contract-call? .BugBounty get-reporter-total-rewards 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get all disclosure IDs for a reporter
(contract-call? .BugBounty get-reporter-disclosures 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Public Functions

#### Token Operations (SIP-010)

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer` | `amount: uint, sender: principal, recipient: principal, memo: (optional (buff 34))` | Transfer tokens between accounts |

#### Administrative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-reviewer` | `reviewer: principal` | Add an authorized reviewer (owner only) |
| `remove-reviewer` | `reviewer: principal` | Remove an authorized reviewer (owner only) |
| `mint-bonus` | `amount: uint, recipient: principal` | Mint bonus tokens for special rewards (owner only) |
| `set-token-uri` | `new-uri: (optional (string-utf8 256))` | Update the token metadata URI (owner only) |

#### Disclosure Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-disclosure` | `severity: uint, description-hash: (buff 32), impact-score: uint` | Submit a new security vulnerability disclosure |
| `approve-disclosure` | `disclosure-id: uint, reward-multiplier: uint` | Approve and reward a disclosure (reviewers/owner only) |

### Read-Only Functions

#### Token Information (SIP-010)

| Function | Returns | Description |
|----------|---------|-------------|
| `get-name` | `(response (string-ascii 32) uint)` | Get token name |
| `get-symbol` | `(response (string-ascii 10) uint)` | Get token symbol |
| `get-decimals` | `(response uint uint)` | Get token decimals |
| `get-balance` | `(response uint uint)` | Get balance for an address |
| `get-total-supply` | `(response uint uint)` | Get total token supply |
| `get-token-uri` | `(response (optional (string-utf8 256)) uint)` | Get token metadata URI |

#### Disclosure Queries

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-disclosure` | `disclosure-id: uint` | `(optional {...})` | Get full disclosure details |
| `get-total-disclosures` | - | `uint` | Get total number of disclosures |
| `get-total-rewards-issued` | - | `uint` | Get total rewards issued |
| `get-reporter-disclosures` | `reporter: principal` | `(list 100 uint)` | Get all disclosure IDs for a reporter |
| `get-reporter-total-rewards` | `reporter: principal` | `uint` | Get total rewards earned by reporter |
| `get-base-reward` | `severity: uint` | `uint` | Get base reward for severity level |
| `is-authorized-reviewer` | `who: principal` | `bool` | Check if address is authorized reviewer |

### Reward Calculation

The final reward is calculated using the following formula:

```
final_reward = (base_reward * (100 + impact_score) * multiplier) / 10000
```

Where:
- `base_reward`: Base reward based on severity (100, 500, 2000, or 10000)
- `impact_score`: Score from 1-100 indicating disclosure impact
- `multiplier`: Percentage multiplier set by reviewer (100 = 1x, 200 = 2x)

**Example**: A critical severity (base: 10,000) with impact score 50 and 1.5x multiplier:
```
reward = (10000 * 150 * 150) / 10000 = 22,500 BBT
```

## Deployment

### Testnet Deployment

1. Configure your testnet account in `settings/Devnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate and apply deployment plan:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add authorized reviewers:
```clarity
(contract-call? .BugBounty add-reviewer 'REVIEWER_ADDRESS)
```

2. Set token URI (optional):
```clarity
(contract-call? .BugBounty set-token-uri (some u"https://example.com/token-metadata.json"))
```

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive access to administrative functions including adding/removing reviewers and minting bonus tokens. The owner is set to the deployer's address at contract initialization.
- **Authorized Reviewers**: Can approve disclosures and issue rewards. Must be explicitly added by the contract owner.
- **Public Users**: Can submit disclosures and transfer tokens they own.

### Important Considerations

1. **Owner Key Security**: The contract owner private key should be stored securely, preferably in a hardware wallet or multi-signature setup. Loss of this key means loss of administrative control.

2. **Reviewer Trust**: Authorized reviewers have significant power to mint tokens through disclosure approval. Only add trusted addresses as reviewers.

3. **Description Hash**: Disclosures store a hash of the vulnerability description rather than the full text. This protects sensitive security information while maintaining verifiability.

4. **No Token Burn**: The contract does not include a burn function. Once minted, tokens can only be transferred.

5. **Reward Limits**: There are no maximum limits on reward multipliers or impact scores. Reviewers should follow established guidelines when approving disclosures.

6. **Re-entrancy**: Clarity's design inherently prevents re-entrancy attacks, but all state changes are performed before external calls as a best practice.

7. **Integer Overflow**: Clarity automatically checks for integer overflow, protecting against arithmetic-related vulnerabilities.

### Audit Recommendations

Before mainnet deployment:

- Conduct a professional security audit
- Test extensively on testnet with realistic scenarios
- Establish operational procedures for reviewer authorization
- Document severity classification guidelines
- Set up monitoring for contract events

## Testing

Run the test suite:

```bash
cd BugBounty_contract
npm test
```

Or using Clarinet directly:

```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- [Stacks Foundation](https://stacks.org/) for the Stacks blockchain
- [Hiro Systems](https://www.hiro.so/) for Clarinet development tools
- The whitehat security community for making the ecosystem safer
