
A blockchain-based solution for managing and enforcing fishing quotas through tokenized catch allocations, helping preserve marine ecosystems and ensure sustainable fishing practices.

## Overview

The Fishery Catch Quota Tracking System provides a transparent and immutable ledger for tracking fishing quotas across commercial fishing operations. By tokenizing catch quotas and recording all fishing activities on-chain, this system helps regulatory bodies, fishing companies, and conservation organizations collaborate to prevent overfishing and maintain healthy fish populations.

## Core Features

### Quota Management
- **Seasonal Allocation**: Distribute fishing quotas based on regulatory seasons and species
- **Tokenized Quotas**: Each quota unit represents a specific weight of fish that can be caught
- **Multi-Species Support**: Track different species with separate quota pools
- **Transfer Mechanism**: Allow authorized transfers of quota units between licensed operators

### Catch Reporting
- **Real-Time Recording**: Log catch data immediately upon landing
- **Species Verification**: Validate catches against allocated quotas
- **Weight Tracking**: Monitor total catch weight per vessel and per season
- **Automated Enforcement**: Prevent quota overruns through smart contract validation

### Vessel Registry
- **License Management**: Register fishing vessels with unique identifiers
- **Operator Verification**: Link vessel licenses to authorized operators
- **Status Tracking**: Monitor active, suspended, or revoked vessel licenses
- **Quota Assignment**: Allocate quota units to specific vessels

### Regulatory Compliance
- **Season Management**: Define open and closed fishing seasons per species
- **Quota Limits**: Set maximum catch limits per vessel, operator, and species
- **Audit Trail**: Maintain complete history of all quota transactions and catches
- **Reporting System**: Generate compliance reports for regulatory review

## Technical Architecture

### Data Structures

**Vessel Registry**
- Vessel ID (unique identifier)
- Operator principal
- License status
- Registration date
- Total quota holdings per species

**Quota Tokens**
- Species code
- Quota amount (in kilograms)
- Season identifier
- Expiration date
- Current holder

**Catch Records**
- Catch ID
- Vessel ID
- Species caught
- Weight reported
- Timestamp
- Location zone
- Verification status

**Season Parameters**
- Species code
- Start date
- End date
- Total available quota
- Remaining quota
- Active status

## Use Cases

### Commercial Fishing Operations
Fishing companies receive quota allocations at the beginning of each season. Captains report catches in real-time, and the system automatically deducts from their available quota. This prevents accidental overruns and provides clear visibility into remaining allocations.

### Regulatory Agencies
Government fisheries departments can monitor quota utilization across the entire fleet, identify potential violations, and generate accurate reports on fishing activity. The immutable blockchain record provides reliable data for stock assessments and policy decisions.

### Quota Trading
Licensed operators can transfer unused quota units to other vessels, creating a market mechanism that rewards efficient operations while ensuring total catch limits are maintained. All transfers are recorded transparently on-chain.

### Conservation Monitoring
Environmental organizations can track total fishing pressure on specific species and geographic zones, providing early warning signals when catch levels approach sustainability thresholds.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
npm install
```

### Running Tests

```bash
clarinet test
```

### Deployment

The contract can be deployed to Stacks blockchain mainnet or testnet using Clarinet deployment plans.

## Contract Functions

### Administrative Functions
- `initialize-season`: Set up a new fishing season with quota parameters
- `register-vessel`: Add a new vessel to the authorized registry
- `issue-quota`: Allocate quota units to a vessel
- `suspend-vessel`: Temporarily revoke a vessel's fishing privileges

### Operational Functions
- `report-catch`: Record a fishing catch and deduct from quota
- `transfer-quota`: Move quota units between vessels
- `verify-catch`: Confirm catch report accuracy
- `check-quota-balance`: View remaining quota for a vessel

### Query Functions
- `get-vessel-info`: Retrieve vessel registration details
- `get-season-status`: Check current season parameters
- `get-catch-history`: View past catch records
- `get-total-catches`: Calculate aggregate catch data

## Security Considerations

- Only the contract owner can initialize seasons and register vessels
- Vessel operators can only report catches for their own vessels
- Quota transfers require both sender and receiver verification
- All state changes are atomic to prevent partial updates
- Season parameters cannot be modified once active

## Sustainability Impact

By providing transparent and enforceable quota management, this system contributes to:
- Reduced illegal, unreported, and unregulated (IUU) fishing
- Better data for stock assessments and fisheries science
- Fairer distribution of fishing opportunities
- Increased accountability across the fishing industry
- Long-term preservation of marine biodiversity

## Future Enhancements

- Integration with vessel tracking systems (AIS/VMS)
- Automated catch verification through AI-powered image recognition
- Dynamic quota adjustment based on real-time stock assessments
- Cross-border quota coordination for migratory species
- Rewards program for operators with excellent compliance records

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass before submission.

## Contact

For questions or support, please open an issue in the project repository.
