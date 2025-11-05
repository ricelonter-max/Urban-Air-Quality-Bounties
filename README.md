# Urban-Air-Quality-Bounties

## Overview

Urban-Air-Quality-Bounties is a blockchain-based incentive system for community-driven air quality monitoring. By rewarding sensor operators for validated pollution data, this platform creates a decentralized network of environmental sensors that generate real-time, verified air quality information across urban zones.

## Problem Statement

Urban air quality monitoring faces critical challenges:
- **Limited Coverage**: Government sensors cover only ~5% of urban areas
- **High Costs**: Official monitoring stations cost $50,000-$200,000 each
- **Data Gaps**: Poor neighborhoods often lack air quality monitoring
- **Slow Updates**: Official data may be hours or days old
- **Trust Issues**: Centralized data can be manipulated or withheld
- **No Incentives**: Community members lack motivation to deploy sensors

These gaps leave millions of urban residents uninformed about the air they breathe, contributing to preventable health issues and environmental injustice.

## Solution

This smart contract system creates a decentralized air quality monitoring network through:

- **Community Sensor Deployment**: Anyone can deploy sensors and earn rewards
- **Data Validation**: Stake-slashing mechanisms ensure data quality
- **Automated Rewards**: Quality-weighted token distribution per zone
- **Oracle Bridge**: Signed sensor submissions with outlier detection
- **Transparent Verification**: On-chain proof of data authenticity
- **Zone-Based Incentives**: Higher rewards for underserved areas

## Architecture

The system consists of two primary smart contracts:

### 1. Sensor Oracle Bridge (`sensor-oracle-bridge.clar`)

Manages sensor registration, data submissions, and quality validation:

- **Sensor Registration**: Operators stake tokens to register sensors
- **Data Submission**: Signed PM2.5 and NO2 readings with timestamps
- **Outlier Detection**: Statistical validation against zone averages
- **Stake Slashing**: Penalties for submitting invalid/fraudulent data
- **Reputation System**: Track sensor accuracy over time
- **Geographic Zones**: Zone-based sensor distribution tracking
- **Signature Verification**: Cryptographic proof of sensor identity

### 2. Data Reward Pool (`data-reward-pool.clar`)

Handles token distribution and quality-weighted rewards:

- **Reward Calculation**: Quality score based on consistency and accuracy
- **Zone Weighting**: Higher rewards for underserved zones
- **Periodic Distribution**: Automated reward cycles (e.g., weekly)
- **Pool Management**: Deposit rewards, track balances
- **Quality Metrics**: Uptime, accuracy, geographic coverage
- **Claim System**: Sensor operators claim accumulated rewards
- **Transparency**: Public view of reward distribution logic

## Key Features

### For Sensor Operators
- Earn tokens for submitting validated air quality data
- Higher rewards for deploying sensors in underserved zones
- Build reputation through consistent, accurate submissions
- Transparent reward calculations
- Passive income from sensor networks

### For Data Consumers
- Access real-time air quality data across urban areas
- Verify data authenticity on blockchain
- High-density coverage in critical areas
- Historical trends and patterns
- Community-validated information

### For Cities & Researchers
- Cost-effective environmental monitoring infrastructure
- Fill data gaps in underserved neighborhoods
- Real-time pollution event detection
- Granular spatial resolution
- Open data for policy decisions

### For Public Health
- Hyper-local air quality alerts
- Identify pollution hotspots
- Track exposure in vulnerable communities
- Early warning systems
- Evidence for environmental justice advocacy

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Pollutants Tracked**: PM2.5, NO2 (extensible to others)
- **Data Format**: Signed sensor readings with timestamps
- **Reward Token**: Custom fungible token (or STX)
- **Update Frequency**: Configurable (e.g., hourly submissions)
- **Stake Requirement**: Minimum stake to prevent spam
- **Slashing Rate**: Configurable penalty for bad data

## Use Cases

### 1. Community Sensor Network
A neighborhood association deploys 10 low-cost sensors across their area. Each sensor operator stakes tokens and submits hourly readings. Consistent, validated data earns rewards, creating a sustainable monitoring network.

### 2. Pollution Hotspot Detection
Sensors near a factory detect elevated PM2.5 levels. The spike is validated across multiple sensors, triggering alerts and earning bonus rewards for operators who captured critical data.

### 3. Environmental Justice Documentation
Activists deploy sensors in underserved communities lacking official monitoring. The blockchain-verified data provides evidence for policy advocacy and earns operators rewards for filling data gaps.

### 4. Research Data Collection
University researchers access validated, timestamped air quality data across the city. They pay for premium data access, funding the reward pool for sensor operators.

## Smart Contract Functions

### Sensor Oracle Bridge Contract

**Public Functions:**
- `register-sensor` - Stake tokens and register new sensor
- `submit-reading` - Submit PM2.5/NO2 data with signature
- `update-sensor-location` - Change sensor zone assignment
- `slash-sensor` - Penalize sensor for bad data (validator only)
- `deregister-sensor` - Remove sensor and recover stake
- `authorize-validator` - Add trusted validator (admin)

**Read-Only Functions:**
- `get-sensor-details` - Query sensor information
- `get-reading` - Retrieve specific data submission
- `get-zone-average` - Calculate zone pollution average
- `is-outlier` - Check if reading deviates significantly
- `get-sensor-reputation` - Query accuracy score
- `get-stake-amount` - Check required/current stake

### Data Reward Pool Contract

**Public Functions:**
- `deposit-rewards` - Add tokens to reward pool
- `claim-rewards` - Sensor operator claims earned tokens
- `calculate-quality-score` - Compute weighted reward amount
- `distribute-cycle-rewards` - Trigger periodic distribution
- `update-zone-weights` - Adjust incentives by zone
- `emergency-withdraw` - Admin recovery function

**Read-Only Functions:**
- `get-pool-balance` - Query available rewards
- `get-pending-rewards` - Check unclaimed rewards for sensor
- `get-quality-metrics` - View sensor performance stats
- `get-zone-weight` - Query reward multiplier per zone
- `get-distribution-stats` - Historical reward data
- `get-cycle-info` - Current reward period details

## Reward Calculation

Rewards are calculated based on multiple factors:

```
Reward = Base Rate × Quality Score × Zone Weight × Uptime Factor

Quality Score = (Accuracy × 0.5) + (Consistency × 0.3) + (Coverage × 0.2)

Accuracy = 1 - (Outlier Rate)
Consistency = (Successful Submissions) / (Expected Submissions)  
Coverage = (Unique Time Periods) / (Total Periods)
Zone Weight = 1.0 to 3.0 (higher for underserved areas)
```

## Data Validation

Sensors are validated through:

1. **Statistical Outlier Detection**: Readings compared to zone averages
2. **Temporal Consistency**: Values change gradually, not erratically
3. **Cross-Sensor Correlation**: Nearby sensors show similar patterns
4. **Stake at Risk**: Repeated outliers result in stake slashing
5. **Reputation Decay**: Accuracy score decreases with bad data

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Air quality sensor hardware (e.g., PMS5003, MQ135)
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/ricelonter-max/Urban-Air-Quality-Bounties.git

# Navigate to project directory
cd Urban-Air-Quality-Bounties

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

## Development

### Project Structure

```
Urban-Air-Quality-Bounties/
├── contracts/
│   ├── sensor-oracle-bridge.clar
│   └── data-reward-pool.clar
├── tests/
│   ├── sensor-oracle-bridge.test.ts
│   └── data-reward-pool.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Run in console mode
clarinet console
```

## Sensor Integration

### Supported Sensors
- PMS5003 (PM2.5)
- SDS011 (PM2.5, PM10)
- MQ135 (NO2, CO2)
- CCS811 (VOCs, eCO2)

### Data Submission Example

```javascript
// Pseudo-code for sensor submission
const reading = {
  sensorId: "sensor-001",
  timestamp: Date.now(),
  pm25: 12.5,  // μg/m³
  no2: 40.2,   // ppb
  signature: signData(sensorPrivateKey, data)
};

await submitReading(reading);
```

## Economics

### Reward Pool Funding
- Initial token allocation
- Transaction fees from data consumers
- City/NGO grants for underserved zones
- Research institution data purchases
- Carbon credit linkages

### Stake Requirements
- Minimum stake: 1000 tokens
- Stake locked during sensor operation
- Returned upon deregistration (minus slashing)
- Prevents spam and ensures commitment

### Token Distribution
- 60% - Sensor operator rewards
- 20% - Zone bonus pools
- 10% - Validator compensation
- 10% - Protocol development

## Security Considerations

- Stake-slashing prevents fraudulent data
- Multi-sensor validation reduces manipulation
- Cryptographic signatures ensure data provenance
- Time-locked rewards prevent gaming
- Geographic distribution requirements
- Reputation system tracks long-term behavior
- Emergency pause functions for admin

## Roadmap

- **Phase 1**: Core oracle and reward contracts
- **Phase 2**: Mobile app for sensor operators
- **Phase 3**: Public API for data consumers
- **Phase 4**: Integration with city alert systems
- **Phase 5**: Machine learning outlier detection
- **Phase 6**: Multi-city network expansion

## Impact Metrics

Target outcomes from implementation:

- **500+ sensors** in pilot city (Year 1)
- **90% uptime** for network coverage
- **50m resolution** for air quality data
- **24/7 monitoring** in all zones
- **$50/month** average operator earnings
- **100x cheaper** than official stations

## Data Access

### Public API (Coming Soon)
```
GET /api/zones/{zone-id}/current
GET /api/sensors/{sensor-id}/history
GET /api/alerts/high-pollution
```

### Blockchain Queries
All data permanently stored on Stacks blockchain for verification and historical analysis.

## Environmental Impact

Expected benefits:
- Early pollution event detection
- Evidence for environmental regulations
- Empowerment of environmental justice communities
- Reduced health risks through awareness
- Cost-effective regulatory compliance monitoring

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with clear description

## License

MIT License - See LICENSE file for details

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Contact: ricelonter-max

## Acknowledgments

Built with Clarinet and deployed on Stacks blockchain. This project aims to democratize environmental monitoring and empower communities with transparent, incentivized air quality data.

## Research & References

- EPA Air Quality Index (AQI) Standards
- PurpleAir community sensor network
- OpenAQ global air quality data platform
- Environmental justice mapping tools
- Low-cost sensor calibration research

---

**Disclaimer**: This is a development platform. Sensor data should be calibrated and validated. Do not rely solely on this data for critical health decisions. Consult official sources for regulatory compliance.
