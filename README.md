# Prescription Drug Marketplace

A transparent pharmaceutical marketplace designed to reduce drug costs through price competition and eliminate pharmacy benefit manager markups.

## Overview

This system provides a decentralized platform that connects patients, healthcare providers, pharmacies, and drug manufacturers to create a more transparent and cost-effective prescription drug ecosystem.

## Key Features

### Price Transparency
- Real-time drug price comparison across multiple pharmacies
- Visibility into pharmacy benefit manager spreads and rebate arrangements
- Reference pricing using international markets
- Direct manufacturer-to-pharmacy pricing without intermediary markups

### Patient Benefits
- Cost comparison across chains, independents, mail-order, and international pharmacies
- Generic drug promotion and therapeutic equivalent recommendations
- Prescription history tracking for comprehensive medication management
- Medication adherence monitoring to improve health outcomes
- Drug interaction warnings for enhanced patient safety
- Patient assistance program matching for low-income individuals
- Cost savings reports showing actual savings versus traditional pharmacy benefits

### Provider Integration
- Electronic prescription receipt from healthcare providers
- Automatic routing to patient's chosen pharmacy
- Prior authorization management with insurers and prescribers
- Automatic prescription transfer and refill coordination

## Smart Contracts

### 1. Prescription Router (`prescription-router.clar`)
Handles the complete prescription lifecycle from provider submission to pharmacy fulfillment.

**Core Functions:**
- Receives electronic prescriptions with patient details and medication instructions
- Compares prices across participating pharmacies
- Recommends cost-effective options including generic alternatives
- Routes prescriptions to chosen pharmacies
- Manages prior authorization requirements
- Tracks prescription history
- Sends medication reminders and adherence tracking

### 2. Pricing Transparency (`pricing-transparency.clar`)
Ensures complete price visibility and enables direct contracting to reduce costs.

**Core Functions:**
- Displays real-time drug prices from all participating pharmacies
- Exposes pharmacy benefit manager spreads and rebates
- Enables direct manufacturer-pharmacy contracting
- Implements reference pricing using international comparisons
- Checks drug interaction warnings
- Provides patient assistance program matching
- Generates cost savings reports

## Technology Stack

- **Blockchain Platform:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/ArthurMoreau973/prescription-drug-marketplace.git
cd prescription-drug-marketplace

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
npm test
```

## Architecture

The system consists of two primary smart contracts that work together to provide a complete pharmaceutical marketplace:

1. **Prescription Router** - Manages prescription flow and routing logic
2. **Pricing Transparency** - Handles price discovery and cost reporting

Both contracts operate independently without cross-contract calls, ensuring maximum simplicity and reliability.

## Benefits

### For Patients
- Lower out-of-pocket costs through price competition
- Better medication adherence through tracking and reminders
- Improved safety with drug interaction warnings
- Access to patient assistance programs

### For Pharmacies
- Direct access to patients without PBM intermediaries
- Fair pricing visibility
- Simplified prescription routing

### For Manufacturers
- Direct-to-pharmacy pricing channels
- Better patient outcomes through adherence monitoring

### For Healthcare Providers
- Simplified prescription submission
- Better patient medication history visibility
- Reduced prior authorization friction

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.
