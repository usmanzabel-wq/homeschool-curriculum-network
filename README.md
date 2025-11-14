
A blockchain-based educational content platform that enables parents to access premium homeschooling materials through token-based subscriptions. The system manages curriculum access rights, content provider registrations, and subscriber memberships using smart contracts on the Stacks blockchain.

## Overview

This platform connects educational content creators with homeschooling families through a decentralized subscription model. Parents purchase access tokens to unlock various curriculum packages, while content providers earn revenue directly from subscriptions. The smart contract handles all access verification, subscription management, and payment distribution automatically.

## Core Features

### Subscription Management
- Parents can purchase monthly, quarterly, or annual subscription tiers
- Multiple subscription levels with different access privileges
- Automatic expiration tracking and renewal capabilities
- Family account support for multiple children

### Content Access Control
- Token-gated curriculum modules organized by subject and grade level
- Real-time access verification for educational materials
- Content provider registration and curriculum submission
- Subject categorization including math, science, literature, history, and more

### Revenue Distribution
- Direct payments from subscribers to content creators
- Platform fee collection for network maintenance
- Transparent earning tracking for content providers
- Automated payment processing on subscription renewal

### Administrative Functions
- Platform administrators can set subscription pricing
- Content approval and quality control mechanisms
- Emergency pause functionality for system maintenance
- Provider and subscriber statistics tracking

## Contract Architecture

The smart contract implements:
- Subscriber registration and profile management
- Multi-tier subscription plan handling
- Content provider onboarding and verification
- Curriculum module registration with metadata
- Access control logic for gated content
- Payment processing and revenue splitting
- Administrative control functions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd homeschool-curriculum-network
clarinet check
clarinet test
```

### Configuration

The project includes configuration files for multiple networks:
- `settings/Devnet.toml` - Local development
- `settings/Testnet.toml` - Stacks testnet
- `settings/Mainnet.toml` - Production deployment

## Usage

### For Parents
1. Register as a subscriber with family details
2. Select and purchase a subscription tier
3. Access curriculum content based on active subscription
4. Renew subscriptions before expiration

### For Content Providers
1. Register as an educational content creator
2. Submit curriculum modules with metadata
3. Wait for administrator approval
4. Earn revenue from subscriber access

### For Administrators
1. Configure subscription pricing tiers
2. Review and approve content submissions
3. Monitor platform activity and statistics
4. Manage emergency controls if needed

## Development

The contract is written in Clarity and tested using Clarinet's testing framework. All business logic is contained within a single contract file for simplicity and auditability.

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Security Considerations

- All payments are processed through the blockchain
- Access control is enforced at the contract level
- No external dependencies or cross-contract calls
- Administrator functions are protected by owner checks
- Subscription expiration is automatically validated

## License

This project is open source and available for educational purposes.
