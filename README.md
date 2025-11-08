# Task-Comment-Sarcasm-Disambiguator

A blockchain-based system for parsing and analyzing the true intent behind ambiguous comments and feedback. This project leverages Clarity smart contracts on the Stacks blockchain to determine whether phrases like "great idea" are sincere or sarcastic.

## Overview

The Task-Comment-Sarcasm-Disambiguator is designed to provide objective analysis of text-based communication by examining multiple linguistic indicators. The system breaks down comment analysis into three specialized components, each handling a specific aspect of intent detection.

## Purpose

In modern digital communication, tone and intent are often lost or misinterpreted. This system aims to:

- Parse ambiguous phrases to determine genuine vs. sarcastic intent
- Analyze emoji usage and contextual meaning
- Detect passive voice constructions that obscure accountability
- Map tone indicators to actionable next steps

## Smart Contracts

### 1. Emoji Intonation Model

Weighs the difference between similar emoji to detect subtle tone variations. This contract analyzes emoji patterns and frequencies to determine emotional context.

**Key Features:**
- Emoji sentiment scoring
- Pattern recognition for emoji combinations
- Context-aware emoji interpretation
- Tone weighting based on emoji placement

### 2. Passive Voice Detector

Highlights passive voice constructions that indicate ownership ambiguity or deflection. Identifies phrases like "mistakes were made" as potentially evasive communication.

**Key Features:**
- Passive voice pattern identification
- Ownership clarity scoring
- Accountability detection
- Linguistic structure analysis

### 3. Tone to Action Mapper

Maps detected sarcasm or ambiguous tone to specific, non-snarky actionable steps. Converts unclear feedback into constructive guidance.

**Key Features:**
- Intent classification
- Action item generation
- Tone neutralization
- Constructive feedback conversion

## Architecture

The system uses three independent smart contracts that work together conceptually but maintain no cross-contract dependencies. Each contract operates autonomously with its own data structures and logic.

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Task-Comment-Sarcasm-Disambiguator

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Run the console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Specifications

Each contract is built with:
- Clean, readable Clarity syntax
- Comprehensive error handling
- Efficient data structures
- No external dependencies or trait usage
- At least 150 lines of functional code

## Use Cases

1. **Code Review Feedback Analysis**: Determine if reviewer comments are constructive or dismissive
2. **Project Management**: Parse team member responses to identify genuine concerns vs. passive agreement
3. **Customer Support**: Analyze customer feedback tone to prioritize responses
4. **Communication Training**: Provide objective analysis for improving communication clarity

## Testing

The project includes comprehensive test suites for each contract:

```bash
# Run all tests
npm test

# Run specific contract tests
npm test -- emoji-intonation-model
```

## Configuration

Contract configurations are managed in `Clarinet.toml`. Network-specific settings are located in:
- `settings/Devnet.toml`
- `settings/Testnet.toml`
- `settings/Mainnet.toml`

## Contributing

This is an experimental project exploring linguistic analysis on the blockchain. Contributions are welcome for:
- Enhanced pattern recognition algorithms
- Additional tone detection models
- Performance optimizations
- Test coverage improvements

## Security Considerations

- All data is stored on-chain and publicly visible
- No private keys or sensitive data should be analyzed through these contracts
- Contract logic is deterministic and transparent

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

## Contact

For questions or feedback about this project, please open an issue on GitHub.

---

**Note:** This system provides analysis based on linguistic patterns and should not be considered a definitive judgment of intent. Human communication is complex and context-dependent.
