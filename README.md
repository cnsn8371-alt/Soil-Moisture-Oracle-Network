# Soil-Moisture-Oracle-Network

> Crowd-sourced soil probes with slashing and calibration rewards.

## Overview

The Soil-Moisture-Oracle-Network is a decentralized system that leverages crowd-sourced soil moisture data from a network of distributed sensor operators. The system incentivizes accurate data reporting through a sophisticated staking and rewards mechanism, ensuring data reliability through cross-probe consistency validation.

## Architecture

The network consists of two primary smart contracts that work together to create a robust, trustless soil moisture oracle system:

### 1. Probe-Staking Contract

The probe-staking contract manages the operator network by handling:

- **Operator Registration**: Operators stake tokens to become part of the network and submit soil moisture readings
- **Calibrated Readings Submission**: Staked operators can submit calibrated soil moisture readings with location data
- **Stake Management**: Operators can increase their stake to improve reputation and unlock higher rewards
- **Slashing Mechanism**: Operators who submit inaccurate or manipulated data face stake reductions
- **Operator Withdrawal**: Operators can exit the network and reclaim their stake (minus any slashing)

Key features:
- Minimum stake requirement ensures operator commitment
- Location-based probe registration prevents geographic monopolization
- Time-stamped readings enable temporal data analysis
- Operator reputation tracking based on submission history

### 2. Quality-Rewards Contract

The quality-rewards contract ensures data integrity by:

- **Cross-Probe Validation**: Compares readings from multiple operators in similar geographic regions
- **Consistency Scoring**: Calculates how well an operator's reading aligns with peer submissions
- **Weighted Reward Distribution**: Operators receive rewards proportional to their data consistency score
- **Reward Pool Management**: Manages the allocation and distribution of rewards to operators
- **Quality Metrics Tracking**: Maintains historical quality scores for each operator

Key features:
- Statistical consistency algorithms for multi-operator validation
- Geographic clustering for regional data comparison
- Time-weighted validation windows to account for environmental changes
- Graduated reward tiers based on performance metrics

## Use Cases

### Agricultural Monitoring
Farmers can access real-time, verified soil moisture data to optimize irrigation schedules, reducing water waste and improving crop yields.

### Climate Research
Researchers gain access to a distributed network of soil moisture data points for climate modeling and environmental studies.

### Smart Irrigation Systems
IoT irrigation systems can integrate with the oracle network to make data-driven watering decisions.

### Insurance & Risk Assessment
Agricultural insurance providers can use verified soil moisture data for accurate risk assessment and claim validation.

## Technical Specifications

### Smart Contract Features

**Probe-Staking Contract:**
- Operator registration with STX staking
- Geographic coordinate storage for probe locations
- Reading submission with timestamp tracking
- Stake adjustment mechanisms
- Emergency pause functionality

**Quality-Rewards Contract:**
- Multi-operator reading aggregation
- Statistical consistency algorithms
- Reward pool initialization and funding
- Automated reward distribution
- Quality score calculation and storage

### Data Structure

Each soil moisture reading includes:
- Moisture percentage (0-100%)
- GPS coordinates (latitude/longitude)
- Timestamp
- Operator principal
- Calibration metadata

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/cnsn8371-alt/Soil-Moisture-Oracle-Network.git

# Navigate to project directory
cd Soil-Moisture-Oracle-Network

# Run contract checks
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Operator Onboarding

### Becoming a Network Operator

1. **Stake Tokens**: Lock a minimum amount of STX to register as an operator
2. **Register Probe Location**: Submit your probe's GPS coordinates
3. **Calibrate Sensors**: Ensure your soil moisture sensors are properly calibrated
4. **Submit Readings**: Regularly submit moisture readings to earn rewards

### Earning Rewards

Operators earn rewards based on:
- **Consistency**: How well your readings align with nearby operators
- **Frequency**: Regular submissions earn bonus multipliers
- **Stake Weight**: Higher stakes receive proportionally higher rewards
- **Geographic Coverage**: Operators in under-served regions receive bonuses

## Economic Model

### Staking Requirements
- Minimum stake: 1,000 STX
- Recommended stake: 5,000+ STX for optimal rewards
- Maximum slash: 30% of staked amount per incident

### Reward Distribution
- Rewards distributed every 144 blocks (~24 hours)
- Reward pool funded by data consumers and network fees
- Top 25% performers by consistency receive 60% of rewards
- Middle 50% performers receive 35% of rewards
- Bottom 25% performers receive 5% of rewards

### Slashing Conditions
- Readings >20% deviation from peer average: 5% slash
- Readings >40% deviation from peer average: 15% slash
- Multiple consecutive poor-quality submissions: 30% slash
- Proven manipulation or false data: 100% slash + network ban

## Governance

The network operates with the following governance parameters:
- Contract deployer has admin privileges for emergency situations
- Parameter updates require multi-signature approval
- Slashing decisions can be appealed through governance process
- Community proposals for reward formula adjustments

## Security Considerations

- Sybil resistance through economic stake requirements
- Geographic distribution requirements prevent location spoofing
- Multi-operator validation reduces single point of failure
- Time-weighted averages prevent flash attack manipulation
- Gradual reward release prevents economic attacks

## Roadmap

- **Phase 1**: Core contract deployment and testing (Current)
- **Phase 2**: Operator onboarding and initial network bootstrapping
- **Phase 3**: Integration with consumer applications and data APIs
- **Phase 4**: Decentralized governance implementation
- **Phase 5**: Cross-chain oracle bridges for expanded utility

## Contributing

We welcome contributions! Please see our contributing guidelines for:
- Code style standards
- Testing requirements
- Pull request process
- Community guidelines

## License

This project is licensed under the MIT License - see LICENSE file for details.

## Support & Community

- **Documentation**: [Full technical docs](https://docs.soilmoisture.network)
- **Discord**: Join our community server
- **Twitter**: @SoilOracleNet
- **Email**: support@soilmoisture.network

## Acknowledgments

Special thanks to the Stacks community and Clarity language developers for providing the infrastructure that makes decentralized oracles possible.

---

**Built with Clarity on Stacks** 🌱
