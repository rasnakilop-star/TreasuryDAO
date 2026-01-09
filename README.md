## Overview

TreasuryDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain using Clarity smart contracts. It enables communities to collectively fund local entrepreneurship through tokenized governance and democratic decision-making.

## Core Features

### 🏛️ Governance Token System
- Community members receive governance tokens for contributions
- Token-weighted voting on funding proposals
- Transparent and immutable governance process

### 💰 Treasury Management
- Secure community treasury for funding projects
- Multi-signature-style approval process
- Automatic fund distribution upon proposal approval

### 📋 Proposal System
- Entrepreneurs can submit funding proposals
- Detailed proposal tracking and voting history
- Time-bound voting periods with clear outcomes

### 🤝 Community Participation
- Stake governance tokens to participate in voting
- Reward system for active community members
- Transparent fund allocation and usage tracking

## Smart Contract Architecture

The system consists of a main treasury contract (`treasury-dao.clar`) that handles:

1. **Token Management**: Minting and distributing governance tokens
2. **Proposal Creation**: Allowing users to submit funding requests
3. **Voting System**: Token-weighted voting on proposals
4. **Treasury Operations**: Secure fund management and distribution
5. **Governance**: Admin functions and system parameters

## Key Functions

### For Community Members
- `get-governance-tokens`: Receive tokens for community participation
- `vote-on-proposal`: Cast votes on funding proposals
- `stake-tokens`: Stake tokens to increase voting power

### For Entrepreneurs
- `submit-proposal`: Submit funding requests with project details
- `claim-funding`: Claim approved funding for projects

### For Treasury Management
- `deposit-funds`: Add funds to the community treasury
- `execute-proposal`: Distribute funds for approved proposals

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for mainnet deployment

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd TreasuryDAO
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

### Development

To create new contracts:
```bash
clarinet contract new <contract-name>
```

To deploy to testnet:
```bash
clarinet deploy --testnet
```

## Contract Details

### Data Structures

- **Proposals**: Store project details, funding amount, votes, and status
- **Governance Tokens**: Track token balances and voting power
- **Treasury**: Manage community funds and spending history
- **Voting Records**: Maintain transparent voting history

### Security Features

- Multi-signature approval requirements
- Time-locked proposals to prevent rushed decisions
- Token staking requirements for voting participation
- Immutable voting records for transparency

## Use Cases

1. **Local Startup Funding**: Communities can fund promising local startups
2. **Community Projects**: Fund infrastructure or social projects
3. **Educational Initiatives**: Support learning and development programs
4. **Innovation Challenges**: Reward innovative solutions to local problems

## Governance Model

- **Proposal Threshold**: Minimum tokens required to submit proposals
- **Voting Period**: Standard 7-day voting period for all proposals
- **Quorum Requirements**: Minimum participation for valid votes
- **Approval Threshold**: Majority vote required for proposal approval

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests with `clarinet test`
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or support, please open an issue in the repository or contact the development team.

## Roadmap

- [ ] Multi-contract support for complex proposals
- [ ] Integration with external oracles for project validation
- [ ] Mobile app for easier community participation
- [ ] Advanced analytics dashboard
- [ ] Cross-chain compatibility

---

**Built with ❤️ for local communities and entrepreneurs**