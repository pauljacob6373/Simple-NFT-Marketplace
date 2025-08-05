# 🏪 Simple NFT Marketplace

A basic NFT marketplace smart contract built with Clarity for the Stacks blockchain. This contract demonstrates core marketplace functionality including minting, listing, and trading NFTs with fixed prices.

## ✨ Features

- 🎨 **NFT Minting**: Create new NFTs with unique token IDs
- 📝 **Listing System**: List NFTs for sale with custom prices
- 💰 **Buy/Sell**: Purchase listed NFTs with STX tokens
- 🔄 **Price Updates**: Modify listing prices for owned NFTs
- 💸 **Marketplace Fees**: Configurable fee system for trades
- 🛡️ **Owner Controls**: Admin functions for marketplace management

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

1. Clone or copy the contract into your Clarinet project
2. Deploy the contract to your preferred network

```bash
clarinet console
```

## 📖 Usage

### Minting NFTs

```clarity
(contract-call? .simple-nft-marketplace mint-nft 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Listing an NFT

```clarity
(contract-call? .simple-nft-marketplace list-nft u1 u1000000)
```

### Buying an NFT

```clarity
(contract-call? .simple-nft-marketplace buy-nft u1)
```

### Checking Listings

```clarity
(contract-call? .simple-nft-marketplace get-listing u1)
```

### Updating Price

```clarity
(contract-call? .simple-nft-marketplace update-listing-price u1 u2000000)
```

### Unlisting an NFT

```clarity
(contract-call? .simple-nft-marketplace unlist-nft u1)
```

## 🔧 Contract Functions

### Public Functions

| Function | Description |
|----------|-------------|
| `mint-nft` | 🎨 Mint a new NFT to specified recipient |
| `list-nft` | 📝 List an NFT for sale at specified price |
| `unlist-nft` | ❌ Remove NFT from marketplace |
| `buy-nft` | 💰 Purchase a listed NFT |
| `update-listing-price` | 🔄 Change the price of a listed NFT |
| `transfer` | 📤 Transfer NFT to another address |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-owner` | 👤 Get the owner of a specific NFT |
| `get-listing` | 📋 Get listing details for an NFT |
| `get-last-token-id` | 🔢 Get the most recently minted token ID |
| `get-marketplace-fee` | 💸 Get current marketplace fee percentage |

### Admin Functions

| Function | Description |
|----------|-------------|
| `set-marketplace-fee` | ⚙️ Update marketplace fee (owner only) |
| `withdraw-fees` | 💰 Withdraw collected fees (owner only) |
| `batch-mint` | 🎨 Mint multiple NFTs at once (owner only) |
| `emergency-unlist` | 🚨 Force unlist an NFT (owner only) |

## 💡 Key Concepts

### Marketplace Fee
- Default fee: 2.5% (250 basis points)
- Collected on each sale
- Only contract owner can modify

### Error Codes
- `u100`: Owner only function
- `u101`: Not token owner
- `u102`: Listing not found
- `u103`: Insufficient funds
- `u104`: Token not found
- `u105`: Cannot buy own token
- `u106`: Token already listed
- `u107`: Invalid price

## 🛠️ Development

This contract serves as an educational example for:
- NFT standards implementation
- Marketplace listing systems
- Fee collection mechanisms
- Access control patterns
- State management in Clarity

## 📄 License

This project is open source and available under the MIT License.

## 🤝 Contributing

Contributions, issues, and feature requests are welcome! Feel free to check the issues page.

---

Built with ❤️ using Clarity and Clarinet
```

**Git Commit Message:**
```
feat: implement simple NFT marketplace with listing system
```

**GitHub Pull Request Title:**
```
🏪 Add Simple NFT Marketplace Contract
```

**GitHub Pull Request Description:**
```
## Summary
Added a complete Simple NFT Marketplace smart contract that demonstrates core marketplace functionality for buying and selling NFTs with fixed prices.

## What's Added
- ✅ NFT minting functionality with unique token IDs
- ✅ Listing system for setting NFT prices
- ✅ Buy/sell mechanism with STX payments
- ✅ Marketplace fee collection (2.5% default)
- ✅ Price update functionality for listed items
- ✅ Owner controls and admin functions
- ✅ Comprehensive error handling
- ✅ Complete README with usage examples

## Key Features
- 🎨 Mint NFTs to any recipient
- 📝 List/unlist NFTs with custom pricing
- 💰 Purchase listed NFTs with automatic fee deduction
- 🔄 Update listing prices dynamically
- 🛡️ Admin controls for marketplace management

## Testing
Contract includes proper error handling and access controls. Ready for deployment and testing in Clarinet environment.

This implementation serves as an excellent educational example for understanding marketplace listing systems and NFT trading mechanics.

