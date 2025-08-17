# CarbonCredit - Synthetic Assets Smart Contract

A Clarity smart contract for the Stacks blockchain that enables synthetic exposure to carbon credits and ESG (Environmental, Social, and Governance) instruments through a collateralized synthetic asset system.

## Overview

CarbonCredit is a synthetic assets protocol that allows users to gain exposure to traditional carbon credits and ESG instruments without directly holding the underlying assets. The contract uses a collateralization mechanism where users lock STX tokens to mint synthetic carbon credit tokens (CCS) that track the price of real-world carbon credits and ESG instruments.

## Features

### 🌿 Synthetic Asset Creation
- Mint synthetic carbon credit tokens backed by STX collateral
- Support for multiple carbon credit and ESG asset types
- Collateralization ratio of 150% for secure positions

### 📊 Multi-Asset Support
- Support for various carbon credit standards (VCS, Gold Standard, etc.)
- ESG bonds and green energy certificates
- Extensible asset registry system

### 🔒 Risk Management
- Over-collateralization requirements (150% minimum ratio)
- Liquidation threshold at 120% collateral ratio
- Emergency shutdown capability

### 🏛️ Oracle Integration
- Authorized oracle system for price feeds
- Real-time price updates for tracked assets
- Multi-oracle support for price reliability

### 💰 Economic Features
- Configurable minting fees (default 1%)
- Fee collection mechanism for protocol sustainability
- Proportional collateral return on token burning

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 Fungible Token
- **Token Symbol**: CCS (Carbon Credit Synthetic)
- **Decimals**: 6
- **Minimum Collateral Ratio**: 150% (15,000 basis points)
- **Liquidation Threshold**: 120% (12,000 basis points)
- **Default Minting Fee**: 1% (100 basis points)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CarbonCredit
```

2. Install dependencies:
```bash
cd CarbonCredit_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Deploy Contract

```bash
clarinet deploy --testnet
```

### Mint Synthetic Carbon Credits

```clarity
;; Mint 100 synthetic VCS carbon credits with 200 STX collateral
(contract-call? .CarbonCredit mint-synthetic u0 u100000000 u200000000)
```

### Burn Synthetic Tokens

```clarity
;; Burn 50 synthetic tokens and retrieve proportional collateral
(contract-call? .CarbonCredit burn-synthetic u0 u50000000)
```

### Add New Asset (Owner Only)

```clarity
;; Add a new ESG bond asset
(contract-call? .CarbonCredit add-asset 
  "Green Bond Index" 
  "GBI" 
  u2000000 
  "esg-bond")
```

## Contract Functions Documentation

### Public Functions

#### SIP-010 Token Functions
- `transfer(amount, from, to, memo)` - Transfer synthetic tokens
- `get-name()` - Returns token name
- `get-symbol()` - Returns token symbol  
- `get-decimals()` - Returns decimal places
- `get-balance(user)` - Get user token balance
- `get-total-supply()` - Get total token supply
- `get-token-uri()` - Get token metadata URI

#### Asset Management
- `add-asset(name, symbol, initial-price, asset-type)` - Add new tracked asset (owner only)
- `update-asset-price(asset-id, new-price)` - Update asset price (authorized oracles only)

#### Synthetic Token Operations
- `mint-synthetic(asset-id, synthetic-amount, collateral-stx)` - Mint synthetic tokens with STX collateral
- `burn-synthetic(asset-id, synthetic-amount)` - Burn synthetic tokens and retrieve collateral

#### Oracle Management
- `authorize-oracle(oracle)` - Authorize price oracle (owner only)
- `revoke-oracle(oracle)` - Revoke oracle authorization (owner only)

#### Administrative Functions
- `set-emergency-shutdown(shutdown)` - Enable/disable emergency shutdown (owner only)
- `set-minting-fee(new-fee)` - Update minting fee (owner only, max 10%)

### Read-Only Functions

- `get-asset(asset-id)` - Get asset information
- `get-position(user, asset-id)` - Get user position details
- `is-oracle-authorized(oracle)` - Check oracle authorization status
- `calculate-required-collateral(asset-id, synthetic-amount)` - Calculate collateral requirements
- `get-collateral-ratio(user, asset-id)` - Get user's collateral ratio
- `is-position-liquidatable(user, asset-id)` - Check if position can be liquidated
- `get-contract-owner()` - Get contract owner address
- `get-minting-fee()` - Get current minting fee

## Testing

Run the test suite:

```bash
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet publish --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production parameters
2. Thoroughly test on testnet first
3. Deploy to mainnet:
```bash
clarinet publish --mainnet
```

### Post-Deployment Setup

1. **Authorize Oracles**: Add trusted price feed providers
```clarity
(contract-call? .CarbonCredit authorize-oracle 'SP1ABC...)
```

2. **Add Assets**: Register carbon credit and ESG assets
```clarity
(contract-call? .CarbonCredit add-asset "Gold Standard" "GS" u1500000 "carbon-credit")
```

3. **Configure Fees**: Set appropriate minting fees
```clarity
(contract-call? .CarbonCredit set-minting-fee u50) ;; 0.5% fee
```

## Security Considerations

### ⚠️ Important Security Notes

1. **Oracle Dependency**: The contract relies on authorized oracles for price feeds. Ensure oracle security and consider multi-oracle systems.

2. **Collateral Management**: Users must maintain adequate collateral ratios to avoid liquidation risk.

3. **Emergency Controls**: The contract owner has emergency shutdown capabilities for crisis situations.

4. **Price Manipulation**: Be aware of potential price manipulation attacks on oracle feeds.

5. **Smart Contract Risk**: As with all smart contracts, there are inherent risks including bugs and unexpected behavior.

### Best Practices

- Always test on testnet before mainnet deployment
- Use multiple independent oracles for price feeds
- Monitor collateral ratios regularly
- Implement circuit breakers for unusual market conditions
- Regular security audits recommended

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-OWNER-ONLY` | Function restricted to contract owner |
| 101 | `ERR-NOT-TOKEN-OWNER` | Sender doesn't own the tokens |
| 102 | `ERR-INSUFFICIENT-BALANCE` | Insufficient token balance |
| 103 | `ERR-INVALID-AMOUNT` | Invalid amount specified |
| 104 | `ERR-ASSET-NOT-FOUND` | Asset doesn't exist or inactive |
| 105 | `ERR-ASSET-ALREADY-EXISTS` | Asset already registered |
| 106 | `ERR-ORACLE-NOT-AUTHORIZED` | Oracle not authorized |
| 107 | `ERR-INVALID-PRICE` | Invalid price value |
| 108 | `ERR-COLLATERAL-INSUFFICIENT` | Insufficient collateral provided |

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

[MIT License](LICENSE)

## Support

For support and questions:
- Open an issue on GitHub
- Join our Discord community
- Check the documentation wiki

---

**Disclaimer**: This software is provided as-is. Users should understand the risks involved in DeFi protocols and synthetic assets before participating. Always conduct thorough testing and consider professional audits before deploying to mainnet.