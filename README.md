# eco-synthetic

A Clarity smart contract that enables synthetic exposure to carbon credit prices without requiring physical carbon credit ownership. Built on the Stacks blockchain, eco-synthetic allows users to mint collateral-backed synthetic tokens that track carbon credit prices.

## Overview

eco-synthetic provides a decentralized mechanism for creating synthetic carbon credit tokens (SYNTH-CARBON) backed by STX collateral. Users can gain price exposure to carbon credits while maintaining liquidity and avoiding the complexities of holding physical carbon credits.

## Features

- **Collateralized Synthetic Minting**: Mint synthetic carbon tokens by depositing STX as collateral
- **Over-Collateralization**: Requires 150% collateralization ratio to ensure system stability
- **Liquidation Mechanism**: Undercollateralized positions (below 120%) can be liquidated by anyone
- **Oracle Price Feeds**: Authorized oracle updates carbon credit prices
- **Position Management**: Deposit/withdraw collateral and mint/burn synthetic tokens
- **Transferable Tokens**: Synthetic carbon tokens can be transferred between users
- **Real-time Monitoring**: Query collateralization ratios and liquidation status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (version 3)
- **Token Standard**: SIP-010 compatible fungible token
- **Token Name**: Synthetic Carbon Credit
- **Token Symbol**: SYNTH-CARBON
- **Decimals**: 6
- **Collateral Ratio**: 150% (1.5x)
- **Liquidation Threshold**: 120% (1.2x)

## Architecture

The contract manages three core components:

1. **Positions**: User collateral and minted synthetic token tracking
2. **Price Oracle**: Authorized principal that updates carbon credit prices
3. **Synthetic Token**: Fungible token representing synthetic carbon credit exposure

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd eco-synthetic
```

2. Navigate to the contract directory:
```bash
cd eco-synthetic_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Minting Synthetic Tokens

To mint synthetic carbon tokens, deposit STX collateral and specify the amount of synthetic tokens to mint:

```clarity
;; Mint 100 SYNTH-CARBON tokens with 225,000 micro-STX collateral
;; Assuming carbon price is 1,000 micro-STX per unit
;; Required collateral: 100 * 1,000 * 1.5 = 150,000 micro-STX minimum
;; Depositing 225,000 provides 150% collateralization

(contract-call? .eco-synthetic mint-synth u225000 u100000000)
```

### Burning Synthetic Tokens

Burn synthetic tokens to reclaim collateral:

```clarity
;; Burn 50 SYNTH-CARBON tokens and withdraw 112,500 micro-STX
(contract-call? .eco-synthetic burn-synth u50000000 u112500)
```

### Checking Position Status

Query your current position:

```clarity
;; Get position details
(contract-call? .eco-synthetic get-position tx-sender)

;; Get collateralization ratio
(contract-call? .eco-synthetic get-collateralization-ratio tx-sender)

;; Check if position is liquidatable
(contract-call? .eco-synthetic is-liquidatable tx-sender)
```

### Liquidating Undercollateralized Positions

Anyone can liquidate positions below the 120% threshold:

```clarity
;; Liquidate an undercollateralized position
;; Liquidator must hold enough SYNTH-CARBON to cover the position
(contract-call? .eco-synthetic liquidate-position 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Transferring Synthetic Tokens

Transfer synthetic tokens to another address:

```clarity
;; Transfer 10 SYNTH-CARBON to another user
(contract-call? .eco-synthetic transfer u10000000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

## Contract Functions Documentation

### Public Functions

#### `set-carbon-price`
```clarity
(define-public (set-carbon-price (new-price uint)))
```
Updates the carbon credit price. Only callable by authorized oracle.

**Parameters**:
- `new-price`: New carbon price in micro-STX per unit

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only (u100)`: Caller is not authorized oracle
- `err-invalid-amount (u102)`: Price must be greater than 0

---

#### `set-oracle`
```clarity
(define-public (set-oracle (new-oracle principal)))
```
Updates the authorized oracle address. Only callable by contract owner.

**Parameters**:
- `new-oracle`: Principal address of new oracle

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner

---

#### `mint-synth`
```clarity
(define-public (mint-synth (collateral-amount uint) (synth-amount uint)))
```
Deposits STX collateral and mints synthetic carbon tokens.

**Parameters**:
- `collateral-amount`: Amount of STX (in micro-STX) to deposit
- `synth-amount`: Amount of synthetic tokens to mint (with 6 decimals)

**Returns**: `(ok { collateral: uint, synth-minted: uint })`

**Errors**:
- `err-invalid-amount (u102)`: Amounts must be greater than 0
- `err-price-not-set (u105)`: Oracle must set price first
- `err-insufficient-collateral (u101)`: Collateral ratio below 150%

---

#### `burn-synth`
```clarity
(define-public (burn-synth (synth-amount uint) (collateral-to-withdraw uint)))
```
Burns synthetic tokens and withdraws STX collateral.

**Parameters**:
- `synth-amount`: Amount of synthetic tokens to burn
- `collateral-to-withdraw`: Amount of STX to withdraw

**Returns**: `(ok { collateral: uint, synth-minted: uint })`

**Errors**:
- `err-invalid-amount (u102)`: Amount must be greater than 0
- `err-insufficient-balance (u104)`: Insufficient tokens or collateral
- `err-price-not-set (u105)`: Oracle must set price first
- `err-insufficient-collateral (u101)`: Remaining position under-collateralized

---

#### `liquidate-position`
```clarity
(define-public (liquidate-position (user principal)))
```
Liquidates an undercollateralized position. Liquidator receives collateral in exchange for burning synthetic tokens.

**Parameters**:
- `user`: Principal address of position to liquidate

**Returns**: `(ok { liquidated-collateral: uint, burned-synth: uint })`

**Errors**:
- `err-position-not-found (u103)`: User has no position
- `err-price-not-set (u105)`: Oracle must set price first
- `err-insufficient-balance (u104)`: Liquidator lacks sufficient tokens
- `err-liquidation-not-allowed (u106)`: Position above liquidation threshold

---

#### `transfer`
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34)))))
```
Transfers synthetic carbon tokens between addresses.

**Parameters**:
- `amount`: Amount of tokens to transfer
- `sender`: Sender's principal address
- `recipient`: Recipient's principal address
- `memo`: Optional memo buffer

**Returns**: `(ok true)`

**Errors**:
- `err-owner-only (u100)`: Caller must be sender

---

### Read-Only Functions

#### `get-carbon-price`
Returns the current carbon credit price in micro-STX.

```clarity
(define-read-only (get-carbon-price))
```

---

#### `get-position`
Returns user's position details (collateral and minted synthetic tokens).

```clarity
(define-read-only (get-position (user principal)))
```

---

#### `get-collateralization-ratio`
Returns user's collateralization ratio as a percentage (e.g., 150 = 150%).

```clarity
(define-read-only (get-collateralization-ratio (user principal)))
```

---

#### `is-liquidatable`
Checks if a user's position can be liquidated.

```clarity
(define-read-only (is-liquidatable (user principal)))
```

---

#### `get-balance`
Returns synthetic carbon token balance for an account.

```clarity
(define-read-only (get-balance (account principal)))
```

---

#### `get-total-supply`
Returns total supply of synthetic carbon tokens.

```clarity
(define-read-only (get-total-supply))
```

---

#### `get-total-collateral`
Returns total STX collateral held in the contract.

```clarity
(define-read-only (get-total-collateral))
```

---

#### `get-name`
Returns the token name: "Synthetic Carbon Credit".

```clarity
(define-read-only (get-name))
```

---

#### `get-symbol`
Returns the token symbol: "SYNTH-CARBON".

```clarity
(define-read-only (get-symbol))
```

---

#### `get-decimals`
Returns the token decimals: 6.

```clarity
(define-read-only (get-decimals))
```

---

## Deployment Guide

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy the contract:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. **Set Oracle Address**: Update the oracle to a trusted price feed provider
```clarity
(contract-call? .eco-synthetic set-oracle '<oracle-principal>')
```

2. **Initialize Price**: Set initial carbon credit price
```clarity
(contract-call? .eco-synthetic set-carbon-price u1000000) ;; 1 STX per carbon unit
```

3. **Monitor Contract**: Set up monitoring for liquidation opportunities and system health

## Security Considerations

### Collateralization Requirements

- **Minimum Ratio**: All positions must maintain 150% collateralization
- **Liquidation Threshold**: Positions falling below 120% can be liquidated
- **Buffer Zone**: 30% buffer between minimum and liquidation thresholds provides safety margin

### Oracle Security

- **Single Oracle Risk**: Contract relies on a single authorized oracle for price updates
- **Mitigation**: Choose a reputable oracle provider and monitor price feeds
- **Recommendation**: Consider multi-oracle setup or decentralized price feeds in future versions

### Smart Contract Risks

- **Code Audit**: This contract has not been formally audited
- **Testing**: Thoroughly test on testnet before mainnet deployment
- **Liquidity Risk**: Ensure sufficient market liquidity for synthetic tokens

### Best Practices

1. **Monitor Positions**: Regularly check collateralization ratios to avoid liquidation
2. **Price Volatility**: Maintain higher collateralization during volatile market conditions
3. **Gradual Unwinding**: Close positions gradually to minimize market impact
4. **Oracle Updates**: Ensure oracle updates prices regularly and accurately

### Known Limitations

- Single oracle creates centralization risk
- No emergency pause mechanism for crisis scenarios
- Liquidations are incentivized but not guaranteed to occur immediately
- Price precision limited to micro-STX units

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not authorized |
| u101 | err-insufficient-collateral | Collateral ratio too low |
| u102 | err-invalid-amount | Amount must be greater than zero |
| u103 | err-position-not-found | No position exists for user |
| u104 | err-insufficient-balance | Insufficient token or collateral balance |
| u105 | err-price-not-set | Carbon price not initialized |
| u106 | err-liquidation-not-allowed | Position above liquidation threshold |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is open source. Please review the LICENSE file for details.

## Contact

For questions, issues, or suggestions, please open an issue in the repository.

## Disclaimer

This smart contract is provided as-is without warranties. Users should conduct their own security audits and risk assessments before deploying to mainnet or interacting with deployed contracts. Carbon credit price exposure carries inherent risks including price volatility and liquidation risk.
