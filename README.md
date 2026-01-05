
A blockchain-based crop insurance system that leverages satellite weather data to automate claim verification and payout distribution to farmers.

## Overview

This smart contract revolutionizes traditional agricultural insurance by eliminating manual claims processing and reducing fraud. Farmers purchase insurance policies for their crops, and when adverse weather conditions are detected through satellite data feeds, payouts are automatically triggered without requiring paperwork or lengthy approval processes.

## How It Works

### Policy Registration
Farmers register their land parcels with specific coordinates, crop types, and coverage amounts. Each policy has a defined premium, coverage period, and weather thresholds that trigger automatic payouts.

### Weather Data Oracle
Authorized weather data providers (oracles) submit verified satellite weather readings including rainfall measurements, temperature records, and storm intensity data. The contract validates this data and checks it against active policies.

### Automatic Payouts
When weather conditions exceed policy thresholds (drought, excessive rainfall, extreme temperatures, or storms), the contract automatically calculates and releases compensation to affected farmers based on the severity of the event and their coverage terms.

### Governance
The contract owner manages oracle authorization, adjusts system parameters, and can pause operations in emergency situations. This ensures data integrity while maintaining decentralized automation.

## Key Features

- **Zero-Paperwork Claims**: Payouts trigger automatically based on verified weather data
- **Geographic Precision**: Latitude/longitude tracking ensures accurate coverage zones
- **Multi-Peril Coverage**: Supports drought, flood, temperature extremes, and storm damage
- **Transparent Premium Calculation**: On-chain premium rates based on risk factors
- **Oracle Security**: Only authorized data providers can submit weather information
- **Claim History**: Complete audit trail of all policies and payouts
- **Emergency Controls**: Admin functions for system maintenance and risk management

## Policy Types

### Drought Protection
Triggers when rainfall drops below minimum thresholds during growing season.

### Flood Coverage
Activates when precipitation exceeds maximum safe levels for crop survival.

### Temperature Insurance
Pays out during unseasonable freezes or heat waves that damage crops.

### Storm Damage
Compensates for wind, hail, or severe weather events above defined intensity levels.

## Technical Architecture

Built entirely in Clarity smart contract language for the Stacks blockchain. The system maintains separate data structures for:

- Policy registry with farmer details and coverage parameters
- Weather event logs with timestamp and geographic data
- Payout records for accounting and transparency
- Oracle whitelist for data provider authorization

## Security Model

- **Role-Based Access**: Distinct permissions for admin, oracles, and policyholders
- **Data Validation**: Weather readings must include coordinates, timestamps, and measurement type
- **Double-Claim Prevention**: Policies can only receive one payout per weather event
- **Premium Escrow**: Funds locked in contract until valid claim conditions are met

## Usage Guide

### For Farmers
1. Purchase policy by calling `purchase-policy` with your land coordinates and crop details
2. Pay premium amount in STX tokens
3. Receive automatic notification and payout if insured weather event occurs
4. Check policy status and claim history anytime on-chain

### For Weather Data Providers
1. Receive oracle authorization from contract administrator
2. Submit verified satellite data via `submit-weather-data` function
3. Data automatically processed against all active policies
4. Maintain consistent reporting frequency for accuracy

### For Administrators
1. Authorize trusted weather data sources
2. Monitor contract balance and payout ratios
3. Adjust parameters as agricultural conditions evolve
4. Pause system if critical issues detected

## Development

This contract is built using Clarinet, the Clarity development environment.

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contract language
- Familiarity with blockchain insurance concepts

### Testing
Run comprehensive test suite:
```bash
clarinet test
```

### Deployment
Deploy to testnet/mainnet via Clarinet configuration files in `/settings` directory.

## Economic Model

Premium rates are calculated based on:
- Historical weather patterns in policy location
- Crop type vulnerability to weather events
- Coverage amount and deductible structure
- Policy duration and seasonal risk factors

Payout amounts are determined by:
- Severity of weather event vs. policy thresholds
- Total coverage amount in policy terms
- Pro-rata calculation based on damage assessment
- Contract reserve requirements for sustainability

## Future Enhancements

- Integration with multiple satellite data providers for redundancy
- Support for crop yield sensors and IoT device verification
- Machine learning risk models for dynamic premium pricing
- Reinsurance pool mechanisms for catastrophic event coverage
- Multi-season policy bundles with loyalty rewards

## License

This project is provided as-is for agricultural insurance innovation.
