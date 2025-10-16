
A decentralized autonomous organization for rapid crisis response and disaster relief coordination using blockchain technology for transparent, efficient aid distribution.

## Overview

The Disaster Relief DAO enables communities and organizations to respond quickly to natural disasters, humanitarian crises, and emergency situations through decentralized governance and automated fund distribution. The system ensures transparency, accountability, and rapid deployment of resources when they're needed most.

## System Architecture

The ReliefDAO consists of two main smart contracts:

### 1. DAO Governance Contract (`dao-governance.clar`)
- **Proposal Creation**: Create disaster relief proposals with funding requirements
- **Voting System**: Democratic voting mechanism for proposal approval
- **Member Management**: Track DAO members and their voting power
- **Emergency Powers**: Fast-track critical disaster response proposals
- **Proposal Lifecycle**: Complete management from creation to execution

### 2. Relief Funds Contract (`relief-funds.clar`)
- **Donation Management**: Accept and track donations from various sources
- **Fund Allocation**: Distribute approved funds to disaster relief efforts
- **Beneficiary Tracking**: Manage relief recipients and their allocations
- **Financial Transparency**: Complete audit trail of all fund movements
- **Emergency Disbursement**: Rapid fund release for approved proposals

## Key Features

### Rapid Crisis Response
- **Emergency Proposals**: Fast-track voting for urgent disaster situations
- **Automated Execution**: Smart contract-based fund distribution
- **Real-time Tracking**: Live monitoring of relief efforts and fund utilization
- **Multi-stakeholder Coordination**: Facilitate collaboration between NGOs, governments, and individuals

### Transparent Governance
- **Democratic Decision Making**: Token-weighted or equal voting systems
- **Public Proposal Registry**: All proposals visible and auditable
- **Voting History**: Complete record of all governance decisions
- **Member Accountability**: Track member participation and contributions

### Financial Management
- **Donation Tracking**: Source and amount of all contributions
- **Budget Allocation**: Detailed breakdown of fund distribution
- **Impact Reporting**: Track effectiveness of relief spending
- **Reserve Management**: Maintain emergency reserves for rapid deployment

## Smart Contract Functions

### DAO Governance Functions
- `create-proposal()`: Submit new disaster relief proposals
- `vote-on-proposal()`: Cast votes for or against proposals
- `execute-proposal()`: Execute approved funding proposals
- `add-member()`: Add new members to the DAO
- `remove-member()`: Remove inactive or problematic members
- `get-proposal-info()`: Retrieve detailed proposal information
- `get-voting-results()`: View current voting status and results

### Relief Funds Functions
- `donate-funds()`: Accept donations to the relief fund
- `allocate-relief()`: Distribute funds to approved beneficiaries  
- `register-beneficiary()`: Add disaster victims to relief recipient list
- `track-distribution()`: Monitor fund distribution progress
- `get-balance()`: Check total available relief funds
- `get-allocation-history()`: View complete fund allocation history
- `emergency-withdrawal()`: Fast access for critical situations

## Data Structures

### Proposal Information
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  requested-amount: uint,
  disaster-type: (string-ascii 50),
  affected-area: (string-ascii 100),
  urgency-level: uint,
  votes-for: uint,
  votes-against: uint,
  status: (string-ascii 20),
  created-at: uint,
  deadline: uint
}
```

### Member Record
```clarity
{
  join-date: uint,
  voting-power: uint,
  proposals-created: uint,
  votes-cast: uint,
  reputation-score: uint,
  is-active: bool
}
```

### Beneficiary Information
```clarity
{
  location: (string-ascii 100),
  disaster-type: (string-ascii 50),
  family-size: uint,
  urgent-needs: (string-ascii 200),
  allocated-amount: uint,
  disbursed-amount: uint,
  registration-date: uint,
  status: (string-ascii 20)
}
```

### Donation Record
```clarity
{
  donor: principal,
  amount: uint,
  donation-date: uint,
  disaster-reference: (optional uint),
  donor-type: (string-ascii 30)
}
```

## Usage Examples

### Creating a Disaster Relief Proposal
```clarity
(contract-call? .dao-governance create-proposal 
  "Hurricane Maria Relief" 
  "Emergency relief for hurricane victims in coastal areas"
  u1000000 
  "hurricane" 
  "Eastern Coast" 
  u5)
```

### Donating to Relief Fund
```clarity
(contract-call? .relief-funds donate-funds u50000 "individual")
```

### Voting on Proposal
```clarity
(contract-call? .dao-governance vote-on-proposal u1 true)
```

### Allocating Relief Funds
```clarity
(contract-call? .relief-funds allocate-relief 'ST1BENEFICIARY u5000 u1)
```

## Installation & Setup

1. **Prerequisites**: Ensure you have Clarinet installed
2. **Clone Project**: Get the project files
3. **Navigate**: `cd disaster-relief-dao`
4. **Check Contracts**: `clarinet check`
5. **Run Tests**: `clarinet test`

## Development

### Contract Validation
```bash
clarinet check
```

### Running Tests
```bash
clarinet test
```

### Local Deployment
```bash
clarinet integrate
```

## Governance Model

### Proposal Types
- **Emergency Relief**: Immediate disaster response (24-hour voting)
- **Preparedness**: Disaster preparation and prevention (7-day voting)
- **Recovery**: Long-term recovery and rebuilding (14-day voting)
- **Governance**: DAO operational changes (7-day voting)

### Voting Mechanisms
- **Emergency Proposals**: Require 60% approval with minimum 30% participation
- **Standard Proposals**: Require 50% approval with minimum 25% participation
- **Constitutional Changes**: Require 75% approval with minimum 50% participation

### Member Categories
- **Core Members**: Full voting rights, can create any proposal type
- **Relief Organizations**: Specialized voting on disaster response
- **Community Representatives**: Local area voting representation
- **Donors**: Voting power proportional to contribution history

## Security Considerations

- **Multi-signature Controls**: Critical operations require multiple approvals
- **Time Locks**: Prevent immediate execution of large fund movements
- **Audit Trails**: Complete immutable record of all transactions
- **Emergency Stops**: Circuit breakers for suspicious activity
- **Member Verification**: KYC/identity verification for large operations

## Impact Metrics

### Disaster Response Effectiveness
- **Response Time**: Average time from disaster to first aid distribution
- **Fund Utilization**: Percentage of donations reaching beneficiaries
- **Coverage**: Number of disaster victims assisted
- **Recovery Rate**: Long-term improvement in affected communities

### DAO Performance
- **Proposal Success Rate**: Percentage of proposals approved and executed
- **Member Engagement**: Active participation in governance
- **Transparency Score**: Public access to decision-making processes
- **Financial Efficiency**: Administrative costs vs. direct aid spending

## Roadmap

- **Phase 1**: Basic DAO governance and fund management
- **Phase 2**: Integration with emergency alert systems
- **Phase 3**: AI-powered disaster prediction and preparation
- **Phase 4**: Cross-chain compatibility for broader fund sources
- **Phase 5**: Real-world asset tokenization for in-kind donations

## Community Benefits

- **Rapid Response**: Faster deployment of aid during crises
- **Transparency**: Public visibility into relief efforts and spending
- **Global Coordination**: Connect donors worldwide with local needs
- **Reduced Overhead**: Lower administrative costs through automation
- **Accountability**: Immutable records prevent fraud and mismanagement

## Contributing

We welcome contributions from disaster relief professionals, blockchain developers, and community members. Please ensure all contracts pass `clarinet check` before submitting.

## Emergency Contacts

For critical disaster situations requiring immediate DAO attention:
- Emergency Proposal Creation: Available to verified relief organizations
- Fast-track Voting: Enabled during declared disaster states
- Emergency Fund Access: Multi-signature emergency withdrawal system

## License

Open source under humanitarian license - designed to save lives and support communities in crisis.

---

Built with ❤️ for humanitarian causes using Stacks blockchain and Clarity smart contracts.

*"In times of crisis, technology should serve humanity - not the other way around."*