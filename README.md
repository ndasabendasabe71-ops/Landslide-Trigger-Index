# Landslide-Trigger-Index

A parametric community fund for landslide risk management using rainfall intensity-duration thresholds.

## Overview

The Landslide-Trigger-Index system is a decentralized parametric insurance platform built on the Stacks blockchain using Clarity smart contracts. This system provides automated payouts to communities at risk of landslides based on objective rainfall and terrain data, eliminating the need for traditional insurance claims processing.

## Problem Statement

Landslides pose a significant threat to communities in mountainous and hilly regions, particularly during periods of intense rainfall. Traditional insurance models for such natural disasters are:

- **Slow**: Claims require extensive verification and processing time
- **Subjective**: Damage assessment can be disputed
- **Expensive**: High administrative overhead increases premiums
- **Inaccessible**: Many at-risk communities lack access to traditional insurance

## Solution

Our parametric approach replaces subjective damage assessment with objective, verifiable triggers based on:

1. **Rainfall Intensity-Duration (ID) curves**: Scientific thresholds that indicate landslide risk
2. **Terrain susceptibility mapping**: Pre-identified high-risk areas based on geological factors
3. **Automated smart contracts**: Instant payouts when conditions meet predefined thresholds

## How It Works

### System Architecture

The system consists of three interconnected smart contracts:

```
┌─────────────────────┐
│ rainfall-id-oracle  │  ← Monitors rainfall data & soil conditions
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ susceptibility-map  │  ← Manages high-risk area classifications
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│  trigger-payouts    │  ← Executes automatic community payouts
└─────────────────────┘
```

### Smart Contracts

#### 1. rainfall-id-oracle
Manages real-time environmental monitoring data:
- Radar rainfall measurements
- Soil saturation levels
- Slope angle measurements
- ID curve threshold calculations

#### 2. susceptibility-map
Maintains geographical risk assessment:
- Lithological (rock type) classifications
- Land cover analysis
- Road cut and infrastructure risk factors
- Area risk scoring system

#### 3. trigger-payouts
Executes the parametric insurance logic:
- Monitors for ID curve exceedance events
- Cross-references with susceptibility maps
- Triggers automatic payouts to affected areas
- Manages fund distribution and claims

## Key Features

- **Transparent**: All risk parameters and payout triggers are visible on-chain
- **Automatic**: No claims filing required - payouts execute automatically
- **Fast**: Immediate fund distribution when trigger conditions are met
- **Fair**: Objective criteria eliminate disputes and subjective assessments
- **Community-focused**: Designed for collective risk management
- **Verifiable**: All data sources and calculations are auditable

## Use Cases

- **Community disaster funds**: Villages pool resources for collective protection
- **Agricultural risk management**: Protect farming communities from landslide crop damage
- **Infrastructure protection**: Road and utility providers hedge against damage costs
- **Development projects**: Construction in hilly terrain with automatic risk coverage

## Technical Details

### Built With
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

### Data Sources
The system integrates with:
- Weather radar systems for rainfall intensity
- Soil moisture sensors
- Topographical databases
- Geological survey data

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for contract deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/ndasabendasabe71-ops/Landslide-Trigger-Index.git

# Navigate to project directory
cd Landslide-Trigger-Index

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

### Local Development

```bash
# Start Clarinet console
clarinet console

# Deploy contracts locally
clarinet integrate
```

## Contract Deployment

The contracts must be deployed in the following order:
1. susceptibility-map (establishes risk zones)
2. rainfall-id-oracle (begins monitoring)
3. trigger-payouts (enables payout logic)

## Testing

```bash
# Run all contract tests
npm test

# Run specific contract tests
clarinet test tests/rainfall-id-oracle_test.ts
clarinet test tests/susceptibility-map_test.ts
clarinet test tests/trigger-payouts_test.ts
```

## Security Considerations

- All contracts are designed without cross-contract calls for maximum security
- Oracle data should be verified from multiple sources before production use
- Fund management includes safety checks and owner controls
- Time-locked payout mechanisms prevent rapid fund drainage

## Roadmap

- [ ] Multi-oracle integration for data redundancy
- [ ] Mobile app for community fund participation
- [ ] Integration with existing disaster response systems
- [ ] Expansion to other parametric risk models (floods, earthquakes)
- [ ] DAO governance for threshold adjustments

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Rainfall ID curve methodology based on hydrological research
- Geological susceptibility models from international landslide databases
- Community risk management frameworks from parametric insurance studies

## Contact

- **Project Lead**: ndasabendasabe71-ops
- **Email**: ndasabendasabe71@gmail.com
- **GitHub**: https://github.com/ndasabendasabe71-ops/Landslide-Trigger-Index

## Disclaimer

This system is designed for parametric risk management and should be used as part of a comprehensive disaster preparedness strategy. It does not replace traditional insurance, emergency services, or proper land use planning.

---

Built with ❤️ for resilient communities
