# Dependency-Hell-Navigator

## Overview

**Dependency-Hell-Navigator** is a blockchain-based smart contract system designed to provide 3D visualization insights into your node_modules folder and track the exponential growth of dependencies. This Clarity smart contract suite helps developers understand and monitor the complexity of their dependency trees through two specialized contracts.

## Description

3D visualization of your node_modules folder slowly consuming all disk space and sanity. This project implements blockchain-powered analytics to track, measure, and predict dependency chaos in modern software development.

## Architecture

The system consists of two independent smart contracts:

### 1. Transitive Dependency Explosion Coefficient Contract

This contract measures how installing one package pulls in hundreds of others you've never heard of. It tracks:

- Package installation events
- Transitive dependency counts
- Explosion coefficients per package
- Historical data for trend analysis
- Developer sanity metrics

**Key Features:**
- Record package installations with dependency counts
- Calculate explosion coefficients
- Query dependency statistics
- Track individual package metrics
- Monitor overall ecosystem health

### 2. Breaking Change Cascade Predictor Contract

This contract forecasts which minor version bump will brick your entire build pipeline at 3 AM. It provides:

- Version bump tracking
- Breaking change predictions
- Build failure risk assessment
- Cascade impact analysis
- Alert severity levels

**Key Features:**
- Log version changes and their impacts
- Predict breaking change probability
- Calculate cascade risk scores
- Query historical breaking changes
- Generate risk reports for packages

## Use Cases

1. **Dependency Audit**: Understand the true cost of adding a new dependency
2. **Risk Assessment**: Evaluate which packages pose the highest breaking change risk
3. **Historical Analysis**: Track dependency growth over time
4. **Build Safety**: Predict potential build failures before they happen
5. **Team Awareness**: Share dependency complexity metrics across teams

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Project Structure

```
Dependency-Hell-Navigator/
├── contracts/
│   ├── transitive-dependency-explosion-coefficient.clar
│   └── breaking-change-cascade-predictor.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (optional, for additional tooling)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Dependency-Hell-Navigator
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Deployment

Deploy to devnet for testing:
```bash
clarinet integrate
```

Deploy to testnet or mainnet following Stacks deployment procedures.

## Contract Interaction

### Transitive Dependency Explosion Coefficient

**Record a package installation:**
```clarity
(contract-call? .transitive-dependency-explosion-coefficient 
    record-installation "express" u847)
```

**Query explosion coefficient:**
```clarity
(contract-call? .transitive-dependency-explosion-coefficient 
    get-explosion-coefficient "express")
```

### Breaking Change Cascade Predictor

**Log a version change:**
```clarity
(contract-call? .breaking-change-cascade-predictor 
    log-version-change "react" "18.2.0" "18.3.0" u8)
```

**Get risk score:**
```clarity
(contract-call? .breaking-change-cascade-predictor 
    get-risk-score "react")
```

## Data Models

### Dependency Record
- Package name
- Direct dependencies count
- Total transitive dependencies
- Explosion coefficient
- Timestamp

### Version Change Record
- Package name
- From version
- To version
- Risk level (0-10)
- Cascade impact score
- Breaking change flag

## Security Considerations

- Only authorized principals can record data (configurable)
- Immutable historical records
- Gas-efficient data structures
- No external dependencies or cross-contract calls

## Contributing

Contributions are welcome! Please ensure:

1. All contracts pass `clarinet check`
2. Tests are included for new features
3. Code follows Clarity best practices
4. Documentation is updated

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem. Inspired by the daily struggles of developers navigating dependency hell.

---

**Remember:** Every dependency is a liability. Choose wisely. 🚀
