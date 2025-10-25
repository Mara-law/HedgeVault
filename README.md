# HedgeVault

A multi-signature investment fund smart contract built on the Stacks blockchain using Clarity. HedgeVault enables secure fund management requiring approval from multiple fund managers for withdrawals and investment operations.

## Overview

HedgeVault is designed for investment funds that require governance and oversight. The contract implements a multi-signature approval system where critical operations such as investor withdrawals and fund investments must be approved by multiple fund managers before execution. This ensures transparency, security, and collective decision-making in fund management.

## Features

- **Multi-Signature Governance**: Requires minimum 2 approvals from fund managers for proposal execution
- **Investor Deposits**: Investors can deposit STX tokens into the fund with automatic balance tracking
- **Withdrawal Proposals**: Investors can create withdrawal requests subject to manager approval
- **Investment Proposals**: Fund managers can propose investments from the fund's capital
- **Time-Bound Proposals**: Proposals expire after 144 blocks (approximately 24 hours)
- **Role-Based Access Control**: Separate permissions for contract owner, fund managers, and investors
- **Balance Tracking**: Maintains individual investor balances and total fund balance
- **Proposal Auditing**: Complete history of proposals with approval status and execution state

## Technical Specifications

### Blockchain
- **Platform**: Stacks
- **Language**: Clarity
- **Version**: 3 (Clarity Version 3)
- **Epoch**: Latest

### Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Minimum Approvals | 2 | Required approvals to execute proposals |
| Proposal Expiration | 144 blocks | Approximately 24 hours |

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-manager | Caller is not a fund manager |
| u102 | err-already-manager | Principal is already a fund manager |
| u103 | err-insufficient-balance | Insufficient balance for operation |
| u104 | err-proposal-not-found | Proposal ID does not exist |
| u105 | err-already-approved | Manager already approved this proposal |
| u106 | err-proposal-not-approved | Proposal lacks required approvals |
| u107 | err-proposal-expired | Proposal has exceeded expiration time |
| u108 | err-invalid-amount | Amount must be greater than zero |
| u109 | err-not-investor | Caller is not an investor |
| u110 | err-proposal-executed | Proposal has already been executed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd HedgeVault
```

2. Navigate to the contract directory:
```bash
cd HedgeVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Contract Owner

#### Add a Fund Manager
```clarity
(contract-call? .HedgeVault add-fund-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Remove a Fund Manager
```clarity
(contract-call? .HedgeVault remove-fund-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### For Investors

#### Deposit Funds
```clarity
;; Deposit 1000 STX (1000000000 microSTX)
(contract-call? .HedgeVault deposit u1000000000)
```

#### Create Withdrawal Proposal
```clarity
;; Request withdrawal of 500 STX
(contract-call? .HedgeVault create-withdrawal-proposal u500000000)
```

#### Check Your Balance
```clarity
(contract-call? .HedgeVault get-investor-balance tx-sender)
```

### For Fund Managers

#### Create Investment Proposal
```clarity
;; Propose investment of 1000 STX to a recipient
(contract-call? .HedgeVault create-investment-proposal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000000000)
```

#### Approve a Proposal
```clarity
;; Approve proposal with ID 0
(contract-call? .HedgeVault approve-proposal u0)
```

#### Execute an Approved Proposal
```clarity
;; Execute proposal with ID 0 (requires minimum approvals)
(contract-call? .HedgeVault execute-proposal u0)
```

### Read-Only Functions

#### Check Fund Balance
```clarity
(contract-call? .HedgeVault get-fund-balance)
```

#### Check Manager Status
```clarity
(contract-call? .HedgeVault check-is-fund-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Proposal Details
```clarity
(contract-call? .HedgeVault get-proposal u0)
```

## Contract Functions Documentation

### Manager Management

#### add-fund-manager
Adds a new fund manager to the contract.

**Access**: Contract owner only
**Parameters**:
- `new-manager` (principal): Address of the new fund manager

**Returns**: `(ok true)` on success

**Example**:
```clarity
(contract-call? .HedgeVault add-fund-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### remove-fund-manager
Removes an existing fund manager from the contract.

**Access**: Contract owner only
**Parameters**:
- `manager` (principal): Address of the manager to remove

**Returns**: `(ok true)` on success

### Investor Operations

#### deposit
Allows investors to deposit STX into the fund.

**Access**: Any principal
**Parameters**:
- `amount` (uint): Amount in microSTX to deposit

**Returns**: `(ok true)` on success

**Notes**: Automatically tracks investor balance and updates total fund balance.

#### create-withdrawal-proposal
Creates a proposal for an investor to withdraw their funds.

**Access**: Investors with sufficient balance
**Parameters**:
- `amount` (uint): Amount in microSTX to withdraw

**Returns**: `(ok proposal-id)` with the new proposal ID

**Notes**: Requires approval from fund managers before execution.

### Fund Operations

#### create-investment-proposal
Creates a proposal to invest fund capital to a recipient.

**Access**: Fund managers only
**Parameters**:
- `recipient` (principal): Address to receive the investment
- `amount` (uint): Amount in microSTX to invest

**Returns**: `(ok proposal-id)` with the new proposal ID

#### approve-proposal
Approves a pending proposal.

**Access**: Fund managers only
**Parameters**:
- `proposal-id` (uint): ID of the proposal to approve

**Returns**: `(ok true)` on success

**Notes**: Each manager can only approve once per proposal.

#### execute-proposal
Executes a proposal that has received sufficient approvals.

**Access**: Fund managers only
**Parameters**:
- `proposal-id` (uint): ID of the proposal to execute

**Returns**: `(ok true)` on success

**Requirements**:
- Minimum 2 approvals
- Proposal not expired
- Proposal not already executed
- Sufficient balance for the operation

### Read-Only Functions

#### get-fund-balance
Returns the total balance of the fund.

**Returns**: `(ok uint)` with total fund balance

#### get-investor-balance
Returns the balance of a specific investor.

**Parameters**:
- `investor` (principal): Address of the investor

**Returns**: `(ok uint)` with investor balance

#### check-is-fund-manager
Checks if a principal is a fund manager.

**Parameters**:
- `account` (principal): Address to check

**Returns**: `(ok bool)` indicating manager status

#### get-fund-manager-count
Returns the total number of fund managers.

**Returns**: `(ok uint)` with manager count

#### get-proposal
Retrieves details of a specific proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal

**Returns**: `(ok (optional proposal-data))` with proposal details

#### get-proposal-approval
Checks if a specific manager has approved a proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal
- `approver` (principal): Address of the potential approver

**Returns**: `(ok bool)` indicating approval status

#### get-next-proposal-id
Returns the next proposal ID that will be assigned.

**Returns**: `(ok uint)` with next proposal ID

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract in Clarinet console:
```clarity
::deploy .HedgeVault
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply -p default --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review all contract code and security considerations

3. Deploy using Clarinet:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply -p default --mainnet
```

**Warning**: Ensure thorough testing and security audits before mainnet deployment.

## Security Notes

### Access Control
- **Contract Owner**: Has exclusive rights to add/remove fund managers
- **Fund Managers**: Can create investment proposals, approve any proposal, and execute approved proposals
- **Investors**: Can deposit funds and create withdrawal proposals for their own balances

### Security Features

1. **Multi-Signature Protection**: Critical operations require multiple approvals, preventing single-point-of-failure risks.

2. **Time-Bound Proposals**: Proposals automatically expire after 144 blocks, preventing stale proposals from being executed.

3. **Balance Verification**: All withdrawals and investments verify sufficient balances before execution.

4. **One-Time Execution**: Proposals can only be executed once, preventing double-spending.

5. **Approval Tracking**: Each manager can only approve a proposal once, preventing approval manipulation.

6. **Role Separation**: Clear distinction between contract owner, fund managers, and investors.

### Best Practices

- **Multiple Managers**: Maintain at least 2 active fund managers to ensure the multi-signature system functions properly.

- **Manager Vetting**: Carefully vet all fund managers before adding them to the contract.

- **Regular Audits**: Periodically review proposal history and fund balances.

- **Timely Execution**: Execute approved proposals before expiration to avoid re-approval overhead.

- **Amount Validation**: Always validate amounts are in microSTX (1 STX = 1,000,000 microSTX).

### Known Limitations

1. **Fixed Approval Threshold**: The minimum approval count is hardcoded to 2 and cannot be changed after deployment.

2. **No Proposal Cancellation**: Once created, proposals cannot be cancelled, only allowed to expire.

3. **Investment Tracking**: Investment proposals transfer funds but don't track return on investment within the contract.

4. **No Partial Withdrawals of Proposals**: Withdrawal proposals must be for exact amounts; partial execution is not supported.

### Recommendations for Production Use

- Conduct a professional security audit before mainnet deployment
- Implement comprehensive testing including edge cases
- Consider adding proposal cancellation functionality
- Implement event logging for off-chain monitoring
- Document operational procedures for fund managers
- Establish governance policies for proposal approval timeframes
- Consider implementing configurable approval thresholds for different proposal types

## License

Please specify your license here.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support, please open an issue in the repository.
