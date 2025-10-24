# Decentralized Climate Impact Tracker

A blockchain-based platform for tracking, verifying, and rewarding climate impact actions through smart contracts, NFTs, and PayPal USD stablecoin integration.

## 🌱 Overview

The Decentralized Climate Impact Tracker is a comprehensive platform that incentivizes climate-positive actions by:

- **Tracking Carbon Actions**: Users submit climate impact actions with evidence
- **Verification System**: Certified verifiers validate submitted actions
- **Reward Mechanism**: Users earn PayPal USD tokens for verified actions
- **NFT Milestones**: Mint unique NFTs for climate impact achievements
- **Donation Platform**: Accept fiat and crypto donations for climate causes

## 🏗️ Architecture

### Smart Contracts

1. **CarbonFootprintTracker.sol** - Core contract for action submission and verification
2. **ClimateImpactNFT.sol** - NFT contract for milestone achievements
3. **PayPalUSDIntegration.sol** - PayPal USD stablecoin integration for donations

### Key Features

- **Action Submission**: Users submit climate actions with evidence
- **Verification System**: Decentralized verification by certified validators
- **Reward Distribution**: Automatic token rewards for verified actions
- **NFT Minting**: Unique NFTs for milestone achievements
- **IPFS Integration**: Decentralized storage using Lighthouse
- **PayPal USD Support**: Fiat-backed stablecoin transactions

## 🚀 Quick Start

### Prerequisites

- Node.js (v16 or higher)
- npm or yarn
- Hardhat
- Git

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Decentralized-Climate-Impact-Tracker
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Set up environment variables**
   ```bash
   cp env.example .env
   # Edit .env with your configuration
   ```

4. **Compile contracts**
   ```bash
   npm run compile
   ```

### Configuration

Create a `.env` file with the following variables:

```env
# Network Configuration
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY
POLYGON_RPC_URL=https://polygon-mainnet.infura.io/v3/YOUR_INFURA_KEY

# Private Keys (NEVER commit real private keys)
PRIVATE_KEY=your_private_key_here

# API Keys
ETHERSCAN_API_KEY=your_etherscan_api_key
POLYGONSCAN_API_KEY=your_polygonscan_api_key

# Lighthouse Storage
LIGHTHOUSE_API_KEY=your_lighthouse_api_key

# PayPal USD Configuration
PAYPAL_USD_ADDRESS=0x... # PayPal USD token address on the network
```

## 📦 Deployment

### Local Development

1. **Start local Hardhat network**
   ```bash
   npx hardhat node
   ```

2. **Deploy contracts**
   ```bash
   npm run deploy:local
   ```

### Testnet Deployment

1. **Deploy to Sepolia**
   ```bash
   npm run deploy:sepolia
   ```

2. **Verify contracts**
   ```bash
   npm run verify
   ```

### Mainnet Deployment

1. **Deploy to Polygon**
   ```bash
   npm run deploy:polygon
   ```

## 🧪 Testing

Run the test suite:

```bash
npm test
```

Run with coverage:

```bash
npm run coverage
```

## 📋 Usage

### For Users

1. **Submit Climate Action**
   ```typescript
   await carbonTracker.submitAction(
     "transportation",
     ethers.parseUnits("1000", 0), // 1000 grams
     "Used bicycle instead of car",
     "QmEvidenceHash"
   );
   ```

2. **Claim Rewards**
   ```typescript
   await carbonTracker.claimReward(actionId);
   ```

### For Verifiers

1. **Verify Actions**
   ```typescript
   await carbonTracker.verifyAction(
     actionId,
     true,
     "Valid evidence provided"
   );
   ```

### For Donors

1. **Make Donation**
   ```typescript
   await paypalIntegration.makeDonation(
     ethers.parseEther("100"),
     "carbon_verification"
   );
   ```

## 🔧 Smart Contract Details

### CarbonFootprintTracker

**Key Functions:**
- `submitAction()` - Submit a climate action
- `verifyAction()` - Verify an action (verifiers only)
- `claimReward()` - Claim reward for verified action
- `addVerifier()` - Add new verifier (owner only)

**Events:**
- `ActionSubmitted` - When action is submitted
- `ActionVerified` - When action is verified
- `RewardClaimed` - When reward is claimed

### ClimateImpactNFT

**Key Functions:**
- `mintMilestoneNFT()` - Mint NFT for milestone (Carbon Tracker only)
- `getTokenDetails()` - Get NFT details
- `getUserTokens()` - Get user's NFTs

**Features:**
- Automatic milestone calculation
- IPFS metadata storage
- Dynamic attributes based on action type

### PayPalUSDIntegration

**Key Functions:**
- `makeDonation()` - Make donation in PayPal USD
- `processFiatDonation()` - Process fiat donation (processor only)
- `distributeDonation()` - Distribute donation (owner only)

## 🌐 IPFS Integration

The platform uses Lighthouse for IPFS storage:

```typescript
import { lighthouseStorage } from './utils/lighthouse';

// Upload metadata
const ipfsHash = await lighthouseStorage.uploadNFTMetadata(
  "transportation",
  1000,
  "Used bicycle instead of car",
  "Level 1"
);
```

## 🔒 Security Features

- **Access Control**: Role-based permissions
- **Reentrancy Protection**: Prevents reentrancy attacks
- **Input Validation**: Comprehensive parameter validation
- **Emergency Functions**: Owner can pause/withdraw in emergencies

## 📊 Gas Optimization

- **Batch Operations**: Batch multiple operations in single transaction
- **Storage Optimization**: Efficient storage patterns
- **Function Optimization**: Optimized for gas efficiency

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support and questions:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation

## 🔮 Roadmap

- [ ] Multi-chain deployment
- [ ] Advanced verification mechanisms
- [ ] Carbon credit marketplace
- [ ] Mobile application
- [ ] API for third-party integrations

---

**Built with ❤️ for the planet**
