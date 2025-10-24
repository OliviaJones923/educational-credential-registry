# Educational Credential Registry

A blockchain-based platform for issuing, managing, and verifying academic credentials using Clarity smart contracts on the Stacks blockchain.

## Overview

The Educational Credential Registry is a verifiable academic credential platform designed to eliminate degree fraud and simplify verification for employers. This decentralized system enables universities and educational institutions to issue tamper-proof digital credentials while providing instant verification capabilities for employers, graduate schools, and licensing boards.

## Key Features

### For Educational Institutions
- **Digital Credential Issuance**: Issue tamper-proof degrees, diplomas, certificates, and transcripts
- **Comprehensive Metadata**: Embed institution name, degree program, graduation date, honors, and GPA
- **Micro-Credentials Support**: Issue badges for specific skills, courses, or competencies with learning outcomes
- **Credential Templates**: Ensure consistency while allowing institutional branding
- **Revocation Management**: Handle cases of academic dishonesty or fraudulently obtained degrees
- **Integration Ready**: Compatible with student information systems for automated issuance

### For Employers & Verifiers
- **Instant Verification**: Real-time credential authentication through API or web portal
- **Cryptographic Validation**: Verify authenticity using issuing institution's public key
- **Privacy-Preserving**: Display credential details without exposing unnecessary private information
- **Audit Trails**: Complete logs of all verification requests for compliance
- **Batch Processing**: Support for recruitment firms processing multiple candidates
- **Selective Disclosure**: Students share only relevant credentials for specific applications

### For Students
- **Portable Credentials**: Control your credentials in digital wallets
- **Lifelong Learning Portfolios**: Accumulate and showcase credentials throughout your career
- **Global Recognition**: Interoperability with international credential frameworks
- **Self-Sovereign Identity**: You own and control your academic achievements

## Smart Contracts

### credential-issuer.clar
Manages the issuance of digital credentials by educational institutions. Features include:
- Credential creation with comprehensive metadata
- Template-based issuance for consistency
- Revocation capabilities for fraud cases
- Institution authentication and authorization
- Support for degrees, diplomas, certificates, and micro-credentials

### verification-gateway.clar
Provides verification services for credential authenticity. Features include:
- Instant credential verification via cryptographic signatures
- Audit logging of verification requests
- Batch verification support
- Privacy-preserving verification protocols
- International interoperability standards

## Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Consensus**: Proof of Transfer (PoX)

## Benefits

### Security
- Immutable credential records on blockchain
- Cryptographic proof of authenticity
- Protection against credential fraud
- Tamper-proof verification

### Efficiency
- Instant verification (vs. weeks for traditional methods)
- Automated issuance processes
- Reduced administrative overhead
- Lower verification costs

### Trust
- Decentralized verification removes intermediaries
- Transparent audit trails
- Institution sovereignty over their credentials
- Student data privacy

### Accessibility
- Global credential portability
- 24/7 verification availability
- API integration for seamless workflows
- Support for diverse credential types

## Use Cases

1. **University Degree Verification**: Employers verify candidate degrees instantly during hiring
2. **Professional Licensing**: Boards verify educational requirements for licensure
3. **Graduate School Admissions**: Universities verify applicant transcripts and degrees
4. **Continuing Education**: Track and verify professional development credentials
5. **International Recognition**: Cross-border credential verification for immigration or employment
6. **Micro-Credentialing**: Verify specific skills and competencies for specialized roles

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/OliviaJones923/educational-credential-registry.git
cd educational-credential-registry

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Project Structure

```
educational-credential-registry/
├── contracts/
│   ├── credential-issuer.clar
│   └── verification-gateway.clar
├── tests/
│   ├── credential-issuer.test.ts
│   └── verification-gateway.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Please ensure all tests pass and contracts are properly formatted before submitting pull requests.

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain, enabling secure and verifiable academic credentials for the global education ecosystem.
