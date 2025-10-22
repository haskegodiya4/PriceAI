
## Overview

PriceAI is a blockchain-based system that tokenizes verified AI-generated real estate price predictions. The smart contract enables users to submit property data, receive AI-powered price predictions, and tokenize these predictions for trading and verification purposes.

## Features

- **Property Registration**: Register real estate properties with comprehensive metadata
- **AI Price Predictions**: Submit and store AI-generated price predictions with confidence scores
- **Prediction Tokenization**: Convert price predictions into tradeable tokens (PPTs - Price Prediction Tokens)
- **Verification System**: Validate predictions against actual market outcomes
- **Prediction Marketplace**: Trade prediction tokens with other users
- **Reputation System**: Track predictor performance and accuracy over time

## Smart Contract Architecture

### Core Functions

1. **Property Management**
   - Register new properties with location, size, and features
   - Update property information
   - Query property details

2. **Price Prediction Engine**
   - Submit AI-generated price predictions
   - Store prediction metadata (confidence, model version, timestamp)
   - Tokenize predictions into transferrable assets

3. **Verification & Accuracy Tracking**
   - Submit actual sale prices for verification
   - Calculate prediction accuracy
   - Update predictor reputation scores

4. **Token Trading System**
   - Transfer prediction tokens between users
   - Set token prices for marketplace trading
   - Execute trades with escrow functionality

## Data Structures

- **Property**: Comprehensive property information including location, features, and historical data
- **Prediction**: AI-generated price predictions with confidence metrics
- **PredictionToken**: Tokenized predictions with ownership and trading information
- **Predictor**: User profiles with accuracy statistics and reputation scores

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain development environment

### Installation
```bash
git clone <repository-url>
cd PriceAI
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Usage Examples

### Register a Property
```clarity
(contract-call? .price-ai register-property 
  "123 Main St" 
  u2000 
  u3 
  u2 
  "Single Family")
```

### Submit Price Prediction
```clarity
(contract-call? .price-ai submit-prediction 
  u1 
  u500000 
  u85 
  "GPT-4-Real-Estate-v2.1")
```

### Tokenize Prediction
```clarity
(contract-call? .price-ai tokenize-prediction u1)
```

## Contract Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: Custom fungible token implementation
- **Testing Framework**: Clarinet/Vitest

## Security Features

- Input validation for all user data
- Ownership verification for all operations
- Protection against double-spending and reentrancy
- Immutable prediction records

## Future Enhancements

- Integration with external real estate APIs
- Advanced ML model version tracking
- Decentralized prediction aggregation
- Cross-chain compatibility

## License

MIT License - See LICENSE file for details

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## Support

For questions and support, please open an issue on GitHub or contact the development team.