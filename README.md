# Decentralized Renewable Energy Certificate Trading Platform

A comprehensive blockchain-based system for verifying, tracking, and trading renewable energy certificates (RECs) with integrated carbon offset calculations.

## System Overview

This platform consists of five interconnected smart contracts that create a complete ecosystem for renewable energy verification and certificate trading:

### Core Contracts

1. **Solar Energy Production Verification** (`solar-verification.clar`)
    - Validates actual electricity generation from solar installations
    - Tracks production metrics and efficiency ratings
    - Manages solar farm registration and verification status

2. **Wind Farm Output Monitoring** (`wind-monitoring.clar`)
    - Monitors renewable energy production from wind facilities
    - Records turbine performance and weather conditions
    - Validates wind farm capacity and output data

3. **Renewable Energy Certificate Issuance** (`rec-issuance.clar`)
    - Creates tradeable certificates for verified clean energy production
    - Manages certificate lifecycle and ownership transfers
    - Implements certificate burning and retirement mechanisms

4. **Grid Integration Compliance** (`grid-compliance.clar`)
    - Ensures renewable energy systems meet electrical grid requirements
    - Tracks compliance status and certification validity
    - Manages grid connection approvals and monitoring

5. **Carbon Offset Calculation** (`carbon-offset.clar`)
    - Converts renewable energy production into verified carbon reduction credits
    - Calculates offset values based on regional emission factors
    - Manages carbon credit issuance and trading

## Key Features

- **Decentralized Verification**: No single point of failure in energy production validation
- **Transparent Trading**: All certificate transactions recorded on blockchain
- **Automated Compliance**: Smart contract enforcement of grid and regulatory requirements
- **Carbon Credit Integration**: Direct conversion of renewable energy to carbon offsets
- **Multi-Source Support**: Handles both solar and wind energy sources
- **Fraud Prevention**: Cryptographic verification prevents double-counting and manipulation

## Technical Architecture

### Data Structures

- **Energy Producers**: Registered entities with verification status
- **Production Records**: Timestamped energy generation data
- **Certificates**: Tradeable tokens representing verified renewable energy
- **Compliance Records**: Grid integration and regulatory compliance tracking
- **Carbon Credits**: Offset certificates derived from renewable energy production

### Security Features

- Role-based access control for different user types
- Multi-signature requirements for critical operations
- Time-locked certificate issuance to prevent manipulation
- Automated validation of production data integrity

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js 18+ for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy contracts: `clarinet deploy`

### Usage Examples

#### Register Solar Farm
\`\`\`clarity
(contract-call? .solar-verification register-solar-farm
"Solar Farm Alpha"
u1000000 ;; 1MW capacity in watts
"Location coordinates")
\`\`\`

#### Record Energy Production
\`\`\`clarity
(contract-call? .solar-verification record-production
u1 ;; farm-id
u500000 ;; 500kWh production
u1640995200) ;; timestamp
\`\`\`

#### Issue REC Certificate
\`\`\`clarity
(contract-call? .rec-issuance issue-certificate
u1 ;; producer-id
u1000 ;; MWh amount
"solar") ;; energy source
\`\`\`

## Testing

The platform includes comprehensive test coverage using Vitest:

- Unit tests for each contract function
- Integration tests for cross-contract workflows
- Edge case testing for security vulnerabilities
- Performance testing for high-volume scenarios

Run tests with: `npm test`

## Deployment

### Local Development
\`\`\`bash
clarinet console
\`\`\`

### Testnet Deployment
\`\`\`bash
clarinet deploy --testnet
\`\`\`

### Mainnet Deployment
\`\`\`bash
clarinet deploy --mainnet
\`\`\`

## Contributing

1. Fork the repository
2. Create feature branch
3. Add comprehensive tests
4. Submit pull request with detailed description

## License

MIT License - see LICENSE file for details

## Support

For technical support or questions about the renewable energy certificate platform, please open an issue in the repository.
