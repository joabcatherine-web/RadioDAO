## Overview

RadioDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain that enables tokenized listener participation in radio content governance and rewards. The system allows listeners to earn tokens through participation, vote on content decisions, and collectively manage a radio station's programming.

## Features

### Core Functionality
- **Tokenized Listening**: Listeners earn RADIO tokens for active participation
- **Content Voting**: Token holders vote on music playlists, show schedules, and programming decisions  
- **Reward Distribution**: Automatic distribution of rewards to active listeners and content contributors
- **Governance**: Decentralized decision-making for radio station operations
- **Listener Staking**: Stake tokens to increase voting power and earn additional rewards

### Key Components
- **Listener Registration**: Users can register as listeners and start earning tokens
- **Participation Tracking**: System tracks listening time and engagement metrics
- **Voting System**: Proposals for content changes with token-weighted voting
- **Reward Pool**: Managed treasury for distributing listener rewards
- **Token Economics**: Balanced minting and burning mechanisms

## Smart Contract Architecture

The RadioDAO consists of a single main contract (`radio-dao.clar`) that handles:

1. **Token Management**: RADIO token minting, burning, and transfers
2. **Listener Registry**: Registration and tracking of active listeners
3. **Voting Mechanism**: Proposal creation and voting with token weights
4. **Reward System**: Automatic reward calculation and distribution
5. **Governance**: DAO parameter management and upgrades

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js and npm (for testing framework)

### Installation
```bash
git clone <repository-url>
cd RadioDAO
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Token Economics

- **Token Symbol**: RADIO
- **Initial Supply**: 1,000,000 RADIO tokens
- **Reward Rate**: 10 tokens per hour of active listening
- **Voting Threshold**: 1,000 tokens minimum for proposal creation
- **Staking Rewards**: 5% annual yield for staked tokens

## Governance

RadioDAO operates under the following governance principles:

1. **Token Holders Rule**: All decisions are made by RADIO token holders
2. **Proposal System**: Any holder with 1,000+ tokens can create proposals
3. **Voting Period**: 7 days for all proposals
4. **Execution Threshold**: 51% approval required for proposal execution
5. **Emergency Actions**: Multi-sig capability for critical security issues

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement your changes
4. Add tests for new functionality
5. Submit a pull request

## License

MIT License - see LICENSE file for details.

## Support

For questions and support, please open an issue in the GitHub repository.