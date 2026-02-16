# MigrationFlow

A Clarity smart contract for tracking climate-induced migration patterns and their impact on synthetic asset valuations on the Stacks blockchain.

## Overview

MigrationFlow enables the reporting, verification, and tracking of climate displacement events and models their economic impact on region-specific synthetic assets. The contract creates a transparent, decentralized system for correlating environmental migration patterns with asset valuations, providing real-world utility for climate finance applications.

## Features

- **Migration Event Tracking**: Report and verify climate displacement events with detailed metadata including region, displaced population count, severity levels, and climate factors
- **Synthetic Asset Management**: Create and manage synthetic assets tied to specific geographic regions
- **Dynamic Asset Valuation**: Automatically calculate and apply migration event impacts to synthetic asset values
- **Regional Statistics**: Aggregate migration data by region for trend analysis
- **Asset Transfer System**: Enable peer-to-peer transfer of synthetic asset tokens
- **Verification System**: Contract owner verification mechanism for reported migration events
- **Impact History**: Complete audit trail linking migration events to asset value changes

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Data Structures

#### Migration Events
Stores climate displacement events with the following attributes:
- Region identifier (50 character ASCII string)
- Displaced population count
- Severity level (1-10 scale)
- Timestamp (block height)
- Climate factor description (flooding, drought, extreme heat, etc.)
- Reporter principal
- Verification status

#### Synthetic Assets
Region-specific assets that respond to migration patterns:
- Asset name and unique ID
- Owner principal
- Base and current valuation
- Geographic region
- Impact multiplier (percentage-based)
- Creation timestamp
- Active status flag

#### Asset Impacts
Historical records of how migration events affected asset values:
- Value change amount
- Impact percentage
- Application timestamp

#### Regional Statistics
Aggregated data per region:
- Total migration events
- Total displaced population
- Average severity level
- Last update timestamp

### Impact Calculation Formula

The contract uses the following formula to calculate migration event impact on asset values:

```
impact_factor = (severity × displaced_count) / 1000
value_change = (base_value × impact_factor) / 100
final_impact = -value_change
```

Migration events generally produce negative impacts on asset valuations, reflecting the economic disruption caused by climate displacement.

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/MigrationFlow.git
cd MigrationFlow
```

2. Navigate to the contract directory:
```bash
cd MigrationFlow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Reporting a Migration Event

```clarity
(contract-call? .MigrationFlow report-migration-event
    "sub-saharan-africa"     ;; region
    u50000                    ;; displaced count
    u8                        ;; severity (1-10)
    "extreme-drought"         ;; climate factor
)
;; Returns: (ok u1) - event ID
```

### Verifying a Migration Event (Owner Only)

```clarity
(contract-call? .MigrationFlow verify-migration-event u1)
;; Returns: (ok true)
```

### Creating a Synthetic Asset

```clarity
(contract-call? .MigrationFlow create-synthetic-asset
    "SAF-AGRI-2026"          ;; asset name
    "sub-saharan-africa"     ;; region
    u1000000                 ;; base value (in microstacks)
    u10000                   ;; initial supply
)
;; Returns: (ok u1) - asset ID
```

### Applying Event Impact to Asset

```clarity
(contract-call? .MigrationFlow apply-event-impact
    u1                       ;; asset ID
    u1                       ;; event ID
)
;; Returns: (ok { new-value: uint, impact: int })
```

### Transferring Asset Tokens

```clarity
(contract-call? .MigrationFlow transfer-asset
    u1                                   ;; asset ID
    u100                                 ;; amount
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; recipient
)
;; Returns: (ok true)
```

### Querying Migration Event Details

```clarity
(contract-call? .MigrationFlow get-migration-event u1)
;; Returns: (some { region: "...", displaced-count: uint, ... })
```

### Checking Asset Balance

```clarity
(contract-call? .MigrationFlow get-asset-balance
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u1
)
;; Returns: uint (balance amount)
```

### Viewing Regional Statistics

```clarity
(contract-call? .MigrationFlow get-region-stats "sub-saharan-africa")
;; Returns: (some { total-events: uint, total-displaced: uint, ... })
```

## Contract Functions Documentation

### Public Functions

#### report-migration-event
```clarity
(define-public (report-migration-event
    (region (string-ascii 50))
    (displaced-count uint)
    (severity-level uint)
    (climate-factor (string-ascii 100)))
)
```
Reports a new climate displacement event. Severity must be between 1-10. Updates regional statistics and global displaced population counter.

**Returns**: `(ok uint)` - Event ID

**Errors**:
- `err-invalid-amount` (u103): Invalid severity level or displaced count

#### verify-migration-event
```clarity
(define-public (verify-migration-event (event-id uint)))
```
Verifies a reported migration event. Only callable by contract owner. Verified events can impact asset valuations.

**Returns**: `(ok true)`

**Errors**:
- `err-owner-only` (u100): Caller is not contract owner
- `err-not-found` (u101): Event does not exist

#### create-synthetic-asset
```clarity
(define-public (create-synthetic-asset
    (name (string-ascii 50))
    (region (string-ascii 50))
    (base-value uint)
    (initial-supply uint))
)
```
Creates a new synthetic asset tied to a specific region. Creator receives initial supply.

**Returns**: `(ok uint)` - Asset ID

**Errors**:
- `err-invalid-amount` (u103): Invalid base value or initial supply

#### apply-event-impact
```clarity
(define-public (apply-event-impact (asset-id uint) (event-id uint)))
```
Applies a verified migration event's impact to an asset's value. Only works if asset and event regions match.

**Returns**: `(ok { new-value: uint, impact: int })`

**Errors**:
- `err-not-found` (u101): Asset or event does not exist
- `err-unauthorized` (u105): Event not verified or regions do not match

#### transfer-asset
```clarity
(define-public (transfer-asset (asset-id uint) (amount uint) (recipient principal)))
```
Transfers synthetic asset tokens from sender to recipient.

**Returns**: `(ok true)`

**Errors**:
- `err-invalid-amount` (u103): Transfer amount is zero
- `err-insufficient-balance` (u104): Sender has insufficient balance

#### deactivate-asset
```clarity
(define-public (deactivate-asset (asset-id uint)))
```
Deactivates an asset. Only callable by asset owner.

**Returns**: `(ok true)`

**Errors**:
- `err-owner-only` (u100): Caller is not asset owner
- `err-not-found` (u101): Asset does not exist

### Read-Only Functions

#### get-migration-event
```clarity
(define-read-only (get-migration-event (event-id uint)))
```
Retrieves migration event details.

**Returns**: `(optional { region: ..., displaced-count: ..., ... })`

#### get-synthetic-asset
```clarity
(define-read-only (get-synthetic-asset (asset-id uint)))
```
Retrieves synthetic asset details.

**Returns**: `(optional { name: ..., owner: ..., current-value: ..., ... })`

#### get-asset-balance
```clarity
(define-read-only (get-asset-balance (owner principal) (asset-id uint)))
```
Returns the balance of a specific asset for an owner.

**Returns**: `uint`

#### get-asset-impact
```clarity
(define-read-only (get-asset-impact (asset-id uint) (event-id uint)))
```
Retrieves the impact record of a specific event on an asset.

**Returns**: `(optional { value-change: int, impact-percentage: int, applied-at: uint })`

#### get-region-stats
```clarity
(define-read-only (get-region-stats (region (string-ascii 50))))
```
Returns aggregated statistics for a region.

**Returns**: `(optional { total-events: uint, total-displaced: uint, ... })`

#### get-total-displaced
```clarity
(define-read-only (get-total-displaced))
```
Returns the global total of displaced population across all events.

**Returns**: `uint`

#### get-event-count
```clarity
(define-read-only (get-event-count))
```
Returns the total number of migration events reported.

**Returns**: `uint`

#### get-asset-count
```clarity
(define-read-only (get-asset-count))
```
Returns the total number of synthetic assets created.

**Returns**: `uint`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `MigrationFlow_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Note the deployed contract address for interaction

### Mainnet Deployment

1. Configure mainnet settings in `MigrationFlow_contract/settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify the contract on a Stacks explorer

### Post-Deployment Steps

1. Store the contract principal securely
2. Document the contract address in your application
3. Test all functions on testnet before mainnet usage
4. Set up monitoring for contract events
5. Establish a verification process for migration events

## Security Notes

### Access Control

- **Contract Owner**: The deploying address has exclusive rights to verify migration events
- **Asset Owners**: Only asset creators can deactivate their assets
- **Event Reporters**: Any address can report migration events, but they require owner verification before impacting assets

### Safety Mechanisms

1. **Verification Requirement**: Migration events must be verified before they can affect asset valuations, preventing malicious manipulation
2. **Region Matching**: Asset impacts only apply to events in the same region, preventing cross-region contamination
3. **Balance Checks**: Transfer functions include sufficient balance validation
4. **Value Protection**: Asset values cannot go below zero when negative impacts are applied
5. **Input Validation**: Severity levels are capped at 10, and amounts must be positive

### Best Practices

- **Event Verification**: Implement a robust off-chain verification process before calling `verify-migration-event`
- **Access Management**: Secure the contract owner's private keys with hardware wallets or multi-sig solutions
- **Monitoring**: Track all migration events and asset value changes for anomaly detection
- **Regional Data**: Maintain accurate geographic data to ensure proper region matching
- **Testing**: Thoroughly test impact calculations with various severity and displacement scenarios

### Known Limitations

1. **Region Matching**: Current implementation uses exact string matching for regions. Adjacent region impacts are not yet supported
2. **Impact Formula**: The impact calculation is simplified and may not reflect complex real-world economic relationships
3. **Verification Centralization**: Single owner verification creates a centralization point
4. **No Reversal**: Applied impacts cannot be reversed once executed

### Audit Status

This contract has not undergone a formal security audit. Use at your own risk, especially on mainnet with real assets.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and research purposes. Please add appropriate licensing before production use.

## Contact and Support

For questions, issues, or collaboration inquiries, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Developed to address the intersection of climate change, human migration, and decentralized finance.
