
## Overview

DriveDAO is a decentralized autonomous organization (DAO) smart contract designed to manage collective freight earnings for truck drivers. This system enables truck drivers to pool their resources, collectively manage freight earnings, vote on key decisions, and fairly distribute profits among members.

## Features

### Core Functionality
- **Member Management**: Register and manage truck driver members
- **Freight Job Tracking**: Record and track freight deliveries and earnings
- **Earnings Pool**: Collectively manage freight revenue
- **Voting System**: Democratic decision-making for fund withdrawals and proposals
- **Profit Distribution**: Fair distribution of earnings based on contribution
- **Membership Tiers**: Different membership levels based on contributions

### Key Capabilities
- Add and remove DAO members
- Record freight job completions and earnings
- Track individual driver contributions
- Create and vote on proposals
- Distribute pooled earnings proportionally
- Emergency withdrawal mechanisms
- Configurable voting thresholds

## Smart Contract Architecture

The DriveDAO contract implements:
- Member registration with contribution tracking
- Freight job logging with timestamp and amount
- Proposal creation and voting mechanism
- Earnings distribution based on weighted contributions
- Admin controls for membership management
- Read-only functions for transparency

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet new drive-dao
cd drive-dao
```

### Testing

```bash
clarinet check
clarinet test
```

## Contract Functions

### Public Functions
- `register-member`: Join the DAO as a truck driver
- `record-freight-job`: Log a completed freight delivery
- `create-proposal`: Propose a fund withdrawal or decision
- `vote-on-proposal`: Cast vote on active proposals
- `execute-proposal`: Execute approved proposals
- `distribute-earnings`: Distribute pooled funds to members

### Read-Only Functions
- `get-member-info`: Retrieve member details
- `get-total-pool`: Check total DAO treasury
- `get-proposal-details`: View proposal information
- `get-member-share`: Calculate member's earnings share
- `is-member`: Check membership status

## Usage Example

1. **Register as a Member**
   ```clarity
   (contract-call? .drive-dao register-member)
   ```

2. **Record a Freight Job**
   ```clarity
   (contract-call? .drive-dao record-freight-job u50000)
   ```

3. **Create a Proposal**
   ```clarity
   (contract-call? .drive-dao create-proposal "Purchase new equipment" u10000)
   ```

4. **Vote on Proposal**
   ```clarity
   (contract-call? .drive-dao vote-on-proposal u1 true)
   ```

## Configuration

Edit `Clarinet.toml` to configure deployment settings for different networks (Devnet, Testnet, Mainnet).

## License

MIT License

## Contributing

Contributions welcome! Please submit pull requests or open issues for improvements.

## Support

For questions or support, please open an issue in the repository.
