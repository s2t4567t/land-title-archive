
A decentralized solution for establishing immutable proof of ownership for rural and disputed lands using blockchain technology.

## Overview

The Land Title Archive smart contract provides a transparent, tamper-proof system for recording and managing land ownership rights. Built on the Stacks blockchain using Clarity, this system addresses challenges faced by rural communities and areas with disputed land claims by creating permanent, verifiable records of land ownership.

## Key Features

### Land Registration & Management
- **Comprehensive Land Records**: Store detailed information including coordinates, area, region, and verification data
- **Boundary Mapping**: Support for polygon boundaries with multiple coordinate points
- **Status Tracking**: Active, disputed, pending transfer, and archived states
- **Document Uploads**: Attach supporting documentation with cryptographic hashes

### Ownership Transfer
- **Approved Transfers**: Two-step transfer process requiring approval from current owner
- **Witness Support**: Optional witnesses can be recorded for transfers
- **Transfer Conditions**: Document specific conditions and terms
- **Historical Chain**: Complete ownership history preserved on-chain

### Dispute Resolution
- **Open Disputes**: Any party can file disputes against registered land
- **Arbitration System**: Contract owner acts as arbitrator for resolution
- **Dispute Types**: Categorized dispute types for better tracking
- **Resolution Records**: All dispute outcomes permanently recorded

### Supporting Documentation
- **Document Registry**: Upload and track land-related documents
- **Hash Verification**: Cryptographic proof of document integrity
- **Official Verification**: Contract owner can verify document authenticity
- **Multiple Document Types**: Support for surveys, deeds, tax records, and more

## Data Structures

### Land Title Record
Each registered parcel contains:
- Owner principal address
- GPS coordinates (latitude/longitude)
- Total area in square meters
- Regional designation
- Detailed description
- Registration and last update timestamps
- Current status
- Verification hash
- Surveyor identification
- Tax identification number

### Boundary Points
- Supports multiple coordinate points per parcel
- Indexed for efficient retrieval
- Validation for coordinate accuracy

### Ownership History
- Previous and new owner records
- Transfer date and type
- Recording party information

### Dispute Records
- Disputing parties
- Dispute type and description
- Filing and resolution timestamps
- Arbitrator information
- Final resolution details

## Core Functions

### Registration Functions
- `register-land-title`: Create new land title with full details
- `add-boundary-point`: Define parcel boundaries with coordinates
- `update-land-description`: Modify land description

### Transfer Functions
- `approve-transfer`: Current owner approves transfer to new owner
- `execute-transfer`: New owner accepts and completes transfer

### Dispute Functions
- `file-dispute`: Submit dispute against registered land
- `resolve-dispute`: Arbitrator resolves open disputes

### Document Functions
- `upload-document`: Attach supporting documentation
- `verify-document`: Official verification by contract owner

### Query Functions
- `get-land-title`: Retrieve complete land record
- `get-land-boundary`: Fetch specific boundary point
- `get-ownership-history`: Review ownership chain
- `get-dispute`: Access dispute details
- `is-land-owner`: Verify ownership

## Security Model

### Access Control
- Only land owners can modify their property records
- Only contract owner can arbitrate disputes and verify documents
- Transfer execution requires approval and correct recipient

### Coordinate Validation
- Latitude range: -90° to 90° (stored as microunits)
- Longitude range: -180° to 180° (stored as microunits)
- Area must be greater than zero

### Dispute Protection
- Owners cannot dispute their own land
- Disputed land status automatically updated
- Resolution requires proper authorization

## Use Cases

### Rural Land Registration
Perfect for areas lacking formal land registry systems, enabling farmers and rural communities to establish verifiable ownership claims.

### Disputed Territory Resolution
Provides neutral ground for documenting competing claims and tracking dispute resolution processes transparently.

### Property Transfer Documentation
Creates auditable trail for land sales and inheritance, reducing fraud and ownership disputes.

### Tax Assessment Support
Integration of tax IDs enables coordination with local government revenue systems.

### Survey Verification
Surveyors can submit verification hashes linked to official survey documents.

## Technical Specifications

- **Language**: Clarity (v2)
- **Blockchain**: Stacks
- **Contract Size**: 537 lines
- **Data Maps**: 10 primary storage structures
- **Public Functions**: 12
- **Read-only Functions**: 10
- **Error Codes**: 14

## Status Codes

### Land Status
- `1`: Active - Normal operational status
- `2`: Disputed - Under dispute resolution
- `3`: Pending Transfer - Approved for transfer
- `4`: Archived - Historical record

### Dispute Status
- `1`: Open - Newly filed
- `2`: Investigating - Under review
- `3`: Resolved - Dispute settled
- `4`: Dismissed - Dispute rejected

## Error Codes

- `u100`: Not authorized
- `u101`: Land not found
- `u102`: Land already registered
- `u103`: Invalid coordinates
- `u104`: Invalid area
- `u105`: Transfer not approved
- `u106`: Already approved
- `u107`: Dispute already exists
- `u108`: Dispute not found
- `u109`: Invalid resolution
- `u110`: Cannot dispute own land
- `u111`: Document not found
- `u112`: Invalid status
- `u113`: Boundary overlap

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm (for testing)
- Stacks wallet for deployment

### Installation
```bash
# Clone or navigate to project
cd land-title-archive

# Install dependencies
npm install

# Run syntax check
clarinet check

# Run tests
npm test
```

### Testing
```bash
# Check contract syntax
clarinet check

# Run TypeScript tests
npm test

# Open Clarinet console
clarinet console
```

## Example Usage

### Registering Land
```clarity
(contract-call? .land-registry register-land-title
  45123456  ;; latitude (45.123456° in microunits)
  -93876543  ;; longitude (-93.876543° in microunits)
  u50000  ;; area: 50,000 square meters
  "Western District"
  u"Rural farmland parcel with creek access"
  0x1234...  ;; verification hash
  "SURV-2024-001"
  "TAX-12345"
)
```

### Approving Transfer
```clarity
(contract-call? .land-registry approve-transfer
  u1  ;; land-id
  'ST2PRINCIPAL...  ;; new owner
  u"Sale: $50,000 cash payment"
  (some 'ST3WITNESS1...)
  (some 'ST4WITNESS2...)
)
```

### Filing Dispute
```clarity
(contract-call? .land-registry file-dispute
  u1  ;; land-id
  "boundary-dispute"
  u"The eastern boundary encroaches on my registered parcel #5"
)
```

## Deployment

1. Configure network settings in Clarinet.toml
2. Deploy using Clarinet or Stacks CLI
3. Initialize contract owner if needed
4. Begin registering land titles

## Contributing

This project addresses real-world land ownership challenges. Contributions welcome for:
- Enhanced boundary validation algorithms
- Integration with external mapping services
- Multi-signature approval workflows
- Advanced dispute resolution mechanisms

## License

Open source - verify specific license file for terms.

## Support

For questions or issues related to land registration systems or blockchain implementation, consult the Clarity documentation and Stacks community resources.
