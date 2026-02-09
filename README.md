## Blockchain Traffic Fines - Transparent Penalties

FineChain is a decentralized smart contract system built on the Stacks blockchain that manages traffic violations and fines with complete transparency and immutability. The system ensures fair, auditable, and tamper-proof traffic fine management.

## Overview

The FineChain system provides:
- **Transparent Fine Management**: All traffic fines are recorded on the blockchain for complete transparency
- **Authority-Based System**: Only authorized traffic authorities can issue fines
- **Appeal Process**: Citizens can appeal fines with proper documentation
- **Payment Tracking**: Secure payment processing and tracking
- **Immutable Records**: All violations and payments are permanently recorded

## Features

### Core Functionality
- Issue traffic fines with detailed violation information
- Process fine payments with STX tokens
- Handle fine appeals and resolutions
- Track violation history for repeat offenders
- Manage authorized traffic authorities
- Generate violation reports and statistics

### Data Management
- Vehicle registration and owner tracking
- Violation type classification and penalties
- Payment status and transaction history
- Appeal status and resolution tracking
- Authority management and permissions

## Smart Contract Architecture

The FineChain smart contract (`traffic-fines.clar`) implements:

### Data Structures
- **Fines Map**: Stores all issued fines with detailed information
- **Vehicle Owners Map**: Links license plates to owner addresses
- **Authorities Map**: Manages authorized personnel who can issue fines
- **Violation Types Map**: Defines violation categories and standard penalties
- **Appeals Map**: Tracks appeal requests and their status

### Key Functions
- `issue-fine`: Create new traffic violation fine
- `pay-fine`: Process fine payment
- `appeal-fine`: Submit appeal for a fine
- `resolve-appeal`: Authority resolution of appeals
- `register-vehicle`: Link vehicle to owner
- `add-authority`: Authorize traffic personnel
- `get-fine-details`: Retrieve complete fine information

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- STX tokens for testing payments
- Node.js and npm for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd FineChain
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage

#### For Traffic Authorities
1. Register as an authorized authority
2. Issue fines for traffic violations
3. Review and resolve appeals
4. Generate violation reports

#### For Vehicle Owners
1. Register vehicle ownership
2. View issued fines
3. Pay fines using STX tokens
4. Submit appeals if necessary

## Contract Interface

### Public Functions

#### `issue-fine`
Issues a new traffic fine for a violation.
```clarity
(issue-fine (license-plate (string-ascii 20)) (violation-type (string-ascii 50)) 
           (amount uint) (location (string-ascii 100)) (description (string-ascii 200)))
```

#### `pay-fine`
Processes payment for an outstanding fine.
```clarity
(pay-fine (fine-id uint))
```

#### `appeal-fine`
Submits an appeal for a contested fine.
```clarity
(appeal-fine (fine-id uint) (reason (string-ascii 200)))
```

### Read-Only Functions

#### `get-fine-details`
Retrieves complete information about a specific fine.
```clarity
(get-fine-details (fine-id uint))
```

#### `get-vehicle-owner`
Returns the owner of a registered vehicle.
```clarity
(get-vehicle-owner (license-plate (string-ascii 20)))
```

## Data Types and Structures

### Fine Structure
```clarity
{
  id: uint,
  license-plate: (string-ascii 20),
  violation-type: (string-ascii 50),
  amount: uint,
  location: (string-ascii 100),
  description: (string-ascii 200),
  issued-by: principal,
  issued-at: uint,
  status: (string-ascii 20),
  paid-at: (optional uint),
  appeal-reason: (optional (string-ascii 200)),
  appeal-status: (optional (string-ascii 20))
}
```

## Error Codes

- `ERR-NOT-AUTHORIZED (u1001)`: Action requires authority privileges
- `ERR-INVALID-FINE (u1002)`: Fine ID does not exist
- `ERR-ALREADY-PAID (u1003)`: Fine has already been paid
- `ERR-INSUFFICIENT-PAYMENT (u1004)`: Payment amount is insufficient
- `ERR-VEHICLE-NOT-REGISTERED (u1005)`: Vehicle not found in registry
- `ERR-APPEAL-NOT-ALLOWED (u1006)`: Fine cannot be appealed
- `ERR-INVALID-APPEAL (u1007)`: Appeal request is invalid

## Testing

Run the test suite:
```bash
clarinet test
```

Test coverage includes:
- Fine issuance by authorized authorities
- Payment processing and validation
- Appeal submission and resolution
- Authority management
- Error condition handling

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Security Considerations

- All functions validate caller permissions
- Payment amounts are verified before processing
- Appeal processes include proper validation
- Authority management requires careful access control
- All state changes are atomic and reversible

## Support

For support and questions:
- Create an issue in the repository
- Check the documentation
- Review test cases for usage examples

---

**FineChain** - Bringing transparency and accountability to traffic fine management through blockchain technology.