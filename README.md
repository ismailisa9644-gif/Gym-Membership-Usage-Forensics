# Gym Membership Usage Forensics

A blockchain-based system for tracking and analyzing gym membership activity using Clarity smart contracts on the Stacks blockchain.

## Overview

The Gym Membership Usage Forensics project provides a comprehensive solution for investigating and recording gym attendance patterns. This system combines two powerful smart contracts to help gym members track their workout commitments and maintain an immutable record of their fitness journey.

## Features

### Aspirational Check-In Simulator
- Backfill and simulate workout check-ins
- Track imaginary and real workouts for motivational purposes
- Improve self-reporting accuracy
- Boost mirror morale through consistent tracking
- Maintain check-in history with timestamps

### Sweat Equity Ledger
- On-chain record of earned repetitions and workout efforts
- Transparent tracking of fitness achievements
- Immutable proof of work completed
- Decentralized fitness milestone verification
- Community-verifiable workout records

## Architecture

The system consists of two independent Clarity smart contracts:

1. **aspirational-checkin-simulator.clar** - Manages workout check-ins and attendance tracking
2. **sweat-equity-ledger.clar** - Records and validates workout repetitions and achievements

Both contracts operate independently without cross-contract calls, ensuring maximum simplicity and reliability.

## Use Cases

- **Personal Fitness Tracking**: Keep an honest record of gym visits and workouts
- **Accountability Systems**: Create verifiable proof of gym attendance
- **Motivation Tools**: Visualize workout consistency over time
- **Achievement Records**: Maintain permanent records of fitness milestones
- **Community Challenges**: Enable transparent fitness competitions

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet unit tests

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Gym-Membership-Usage-Forensics

# Check contracts
clarinet check

# Run tests
clarinet test
```

## Contract Details

### Aspirational Check-In Simulator

This contract allows users to record gym check-ins with timestamps and track their attendance patterns. It provides functionality for both real-time check-ins and historical backfills.

### Sweat Equity Ledger

This contract maintains a permanent ledger of workout repetitions and achievements. Each entry is cryptographically secured on the blockchain, providing tamper-proof records of fitness progress.

## Development

The project follows a standard Clarinet structure:

```
Gym-Membership-Usage-Forensics/
├── contracts/
│   ├── aspirational-checkin-simulator.clar
│   └── sweat-equity-ledger.clar
├── tests/
├── settings/
├── Clarinet.toml
└── README.md
```

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License - Feel free to use this project for your fitness tracking needs.

## Acknowledgments

Built with Clarity on the Stacks blockchain, empowering individuals to take ownership of their fitness data.
