# StackFoundry

A decentralized crowdfunding platform built on Stacks blockchain using Clarity smart contracts.

## Overview

StackFoundry is a comprehensive DAO-powered milestone crowdfunding platform that includes:

- 🎯 Milestone-based funding
- 🎁 Backer rewards system
- 📅 Subscription support
- 🏛️ DAO governance
- ⚡ Fee distribution mechanism

## Features

- **Milestone Crowdfunding**: Projects are funded in stages, with each milestone requiring community approval
- **Backer Rewards**: 15% of platform fees are distributed back to active backers
- **DAO Governance**: Admin controls are managed through a simple DAO structure
- **Subscription System**: Supports recurring payments for ongoing project support
- **Safety Guards**: Built-in checks and balances to protect both creators and backers

## Technical Details

- **Contract Language**: Clarity v2
- **Architecture**: Single-file modular design with guard clauses
- **Fee Structure**: 
  - Platform fee: 3% (300 basis points)
  - Backer rewards: 15% of fees (1500 basis points)
  - Quorum requirement: 20% (2000 basis points)
  - Approval threshold: 60% (6000 basis points)

## Security

- Input validation on all public functions
- Proper error handling with custom error codes
- Protected admin functions with DAO governance
- Built-in fund safety mechanisms

## Development

To work with this contract:

1. Clone the repository
2. Use Clarinet for local testing
3. Run the test suite before deployment
4. Audit and lint before mainnet deployment

## License

MIT License
