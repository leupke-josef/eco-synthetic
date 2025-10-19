# Eco-Synthetic Smart Contract

## Overview
The eco-synthetic contract creates synthetic exposure to carbon credit prices without requiring users to hold physical carbon credits. Users can deposit STX as collateral and mint synthetic carbon tokens (SYNTH-CARBON) that track the price of carbon credits.

## Key Features

### 1. Collateralized Synthetic Tokens
- Users deposit STX as collateral to mint synthetic carbon tokens
- Required collateralization ratio: **150%** (over-collateralized)
- Liquidation threshold: **120%** (positions below this can be liquidated)

### 2. Oracle Price Feed
- Carbon credit prices are set by an authorized oracle
- Prices are denominated in micro-STX per carbon credit unit
- Only the authorized oracle can update prices

### 3. Position Management
- **Mint**: Deposit collateral and mint synthetic tokens
- **Burn**: Burn synthetic tokens and withdraw collateral
- **Liquidate**: Liquidate undercollateralized positions

### 4. Fungible Token
- Token name: "Synthetic Carbon Credit"
- Token symbol: "SYNTH-CARBON"
- Decimals: 6
- Fully transferable between users

## Main Functions

### Public Functions

#### `set-carbon-price(new-price uint)`
- Sets the current carbon credit price
- Only callable by the authorized oracle
- Used to update the synthetic token's tracked price

#### `set-oracle(new-oracle principal)`
- Updates the authorized oracle address
- Only callable by the contract owner

#### `mint-synth(collateral-amount uint, synth-amount uint)`
- Deposits STX collateral and mints synthetic tokens
- Validates minimum collateralization ratio (150%)
- Creates or updates user position

#### `burn-synth(synth-amount uint, collateral-to-withdraw uint)`
- Burns synthetic tokens and withdraws collateral
- Ensures remaining position stays properly collateralized
- Deletes position if fully closed

#### `liquidate-position(user principal)`
- Liquidates undercollateralized positions (below 120%)
- Liquidator must have enough synthetic tokens to burn
- Liquidator receives the user's collateral as reward

#### `transfer(amount uint, sender principal, recipient principal, memo)`
- Transfers synthetic tokens between users
- Standard token transfer function

### Read-Only Functions

- `get-carbon-price()`: Returns current carbon credit price
- `get-position(user)`: Returns user's collateral and minted synth amounts
- `get-collateralization-ratio(user)`: Calculates user's collateral ratio
- `is-liquidatable(user)`: Checks if a position can be liquidated
- `get-balance(account)`: Returns synthetic token balance
- `get-total-supply()`: Returns total supply of synthetic tokens
- `get-total-collateral()`: Returns total STX collateral in contract
- `get-name()`, `get-symbol()`, `get-decimals()`: Token metadata

## How It Works

### Example: Minting Synthetic Tokens

1. Oracle sets carbon price to 1,000,000 micro-STX (1 STX per credit)
2. User wants to mint 100 synthetic carbon tokens
3. Required collateral: 100 × 1,000,000 × 1.5 = 150,000,000 micro-STX (150 STX)
4. User calls `mint-synth(150000000, 100000000)` (assuming 6 decimals)
5. Contract locks 150 STX and mints 100 SYNTH-CARBON tokens

### Example: Liquidation

1. User has 150 STX collateral and 100 SYNTH-CARBON tokens minted
2. Carbon price increases to 1,500,000 micro-STX (1.5 STX per credit)
3. New collateral ratio: (150 × 100) / (100 × 1.5) = 100% (below 120% threshold!)
4. Liquidator calls `liquidate-position(user)`
5. Liquidator burns 100 SYNTH-CARBON tokens and receives 150 STX collateral
6. Liquidator gains 150 STX - (100 × 1.5 STX) = 0 STX (but gets to buy at old ratio)

## Security Features

- Over-collateralization requirement (150%)
- Liquidation mechanism to protect system solvency
- Owner-only oracle management
- Input validation on all public functions
- Position tracking prevents double-spending

## Deployment Notes

- The contract is written in Clarity 3
- Compatible with Stacks blockchain
- Ready for deployment using Clarinet
- Consider implementing a multi-sig oracle or Chainlink integration for production

## Testing Recommendations

1. Test minting with various collateral ratios
2. Test liquidation scenarios with price changes
3. Test edge cases (zero amounts, insufficient balances)
4. Test oracle price updates
5. Test token transfers between users
