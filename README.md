# Blockchain-Based Pet Adoption and Care Tracking System

A comprehensive smart contract system built on the Stacks blockchain using Clarity smart contracts to facilitate transparent pet adoption processes and reliable care tracking for adopted pets.

## 🐾 Project Overview

This system addresses two critical needs in pet adoption:

1. **Transparent Adoption Management**: A decentralized registry that tracks pet information, ownership transfers, and adoption history
2. **Care Validation**: A verification system that ensures adopted pets receive proper care through periodic check-ins and validation

The blockchain-based approach ensures immutable records, transparent processes, and accountability for all parties involved in pet adoption and care.

## 🏗️ Architecture

The system consists of two main smart contracts:

### Pet Registry Contract (`pet-registry.clar`)
- **Purpose**: Manages pet profiles, adoption processes, and ownership transfers
- **Core Functions**:
  - Pet registration and profile management
  - Adoption process handling
  - Ownership transfers between parties
  - Pet information queries
  - Adoption history tracking

### Care Validator Contract (`care-validator.clar`)
- **Purpose**: Tracks and validates care activities for adopted pets
- **Core Functions**:
  - Care event recording
  - Care validation and verification
  - Care history tracking
  - Care requirement monitoring
  - Compliance checking

## 🎯 Key Features

### Pet Registry System
- **Pet Profiles**: Store comprehensive pet information including name, species, medical history, and adoption status
- **Adoption Workflow**: Secure adoption processes with proper ownership transfers
- **Multi-Owner Support**: Handle complex ownership scenarios and transfers
- **Adoption History**: Complete historical records of all adoption events
- **Search & Discovery**: Efficient querying of available pets and owner information

### Care Validation System
- **Care Recording**: Log care events with timestamps, descriptions, and caregiver information
- **Automated Validation**: Built-in rules for care frequency and compliance
- **Care History**: Comprehensive records of all care activities
- **Compliance Monitoring**: Track and alert for care requirements
- **Verification System**: Validate care quality and frequency

## 💾 Data Structures

### Pet Registry
```clarity
;; Pet information structure
{
  name: (buff 50),
  species: (buff 30),
  breed: (buff 30),
  age: uint,
  medical-info: (buff 500),
  adopted-by: (optional principal),
  adoption-date: (optional uint),
  previous-owners: (list 10 principal)
}
```

### Care Validator
```clarity
;; Care record structure
{
  pet-id: uint,
  date: uint,
  description: (buff 500),
  caregiver: principal,
  care-type: (buff 50),
  validated: bool
}
```

## 🚀 Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development toolkit
- Node.js (v16 or later)
- Git

### Installation
```bash
# Clone the repository
git clone https://github.com/tolaniayo058/blockchain-based-pet-adoption-and-care-tracking.git
cd blockchain-based-pet-adoption-and-care-tracking

# Install dependencies
npm install

# Verify Clarinet installation
clarinet --version
```

### Development Workflow
```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Console (interactive testing)
clarinet console

# Integration tests
clarinet integrate
```

## 🧪 Testing

### Unit Tests
```bash
# Run all tests
npm test

# Run specific contract tests
npm test -- --testNamePattern="pet-registry"
npm test -- --testNamePattern="care-validator"
```

### Integration Testing
```bash
# Test complete adoption workflow
clarinet integrate --no-dashboard

# Test care validation scenarios
clarinet integrate tests/care-validation_test.ts
```

## 📋 Smart Contract Functions

### Pet Registry Functions
- `add-pet`: Register a new pet in the system
- `adopt-pet`: Process pet adoption
- `transfer-pet`: Transfer pet ownership
- `get-pet`: Retrieve pet information
- `get-pets-by-owner`: List all pets owned by an address
- `update-pet-info`: Update pet medical or profile information
- `get-adoption-history`: View complete adoption history

### Care Validator Functions
- `record-care`: Log a care event for a pet
- `validate-care`: Validate recorded care events
- `get-care-history`: Retrieve care history for a pet
- `needs-care`: Check if pet requires care
- `set-care-requirements`: Define care frequency rules
- `get-compliance-status`: Check care compliance

## 🔐 Security Features

- **Access Control**: Only authorized parties can modify pet records
- **Ownership Verification**: Secure ownership transfer mechanisms
- **Data Integrity**: Immutable blockchain storage ensures data reliability
- **Care Validation**: Multi-party verification of care activities
- **Audit Trail**: Complete historical records for all activities

## 🌐 Deployment

### Testnet Deployment
```bash
# Deploy to testnet
clarinet deployments generate --testnet

# Apply deployment
clarinet deployments apply --testnet
```

### Mainnet Deployment
```bash
# Generate mainnet deployment plan
clarinet deployments generate --mainnet

# Apply to mainnet (after thorough testing)
clarinet deployments apply --mainnet
```

## 🤝 Contributing

We welcome contributions to improve the pet adoption and care tracking system!

### Development Process
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for new functionality
4. Implement your changes
5. Run the test suite (`npm test`)
6. Run syntax checks (`clarinet check`)
7. Commit your changes (`git commit -m 'Add amazing feature'`)
8. Push to the branch (`git push origin feature/amazing-feature`)
9. Open a Pull Request

### Code Standards
- Follow Clarity best practices
- Include comprehensive tests for new functions
- Document all public functions
- Maintain backwards compatibility
- Use descriptive variable and function names

### Bug Reports
Please use the GitHub issues tracker to report bugs or suggest enhancements.

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [Stacks Blockchain](https://stacks.co/) for providing the platform
- [Clarity Language](https://clarity-lang.org/) for smart contract development
- [Clarinet](https://github.com/hirosystems/clarinet) for development tools
- Pet adoption organizations for inspiration and requirements

## 📞 Support

For questions, suggestions, or support:
- Open an issue on GitHub
- Join our community discussions
- Check the documentation and examples

---

**Made with ❤️ for pet welfare and blockchain innovation**
