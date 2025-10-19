# WhistleblowerFund

A multi-signature wallet smart contract for managing whistleblower rewards on the Stacks blockchain. This contract implements a secure dual-approval process requiring both agency representative and legal counsel authorization before releasing funds to whistleblowers.

## Overview

WhistleblowerFund provides a transparent and accountable mechanism for distributing whistleblower rewards. The contract ensures that all reward payments undergo proper scrutiny by requiring signatures from two independent authorities: an agency representative and legal counsel. This dual-approval system helps maintain compliance and prevents unauthorized disbursements.

## Features

- **Multi-Signature Authorization**: Requires approval from both agency and legal signers before fund release
- **Reward Proposal System**: Authorized signers can propose whistleblower rewards with descriptions
- **Approval Tracking**: Maintains detailed records of who approved each reward
- **Payment Status Management**: Prevents double-payment and tracks reward lifecycle
- **Flexible Signer Management**: Contract owner can update authorized signers as needed
- **Public Deposit Function**: Anyone can contribute funds to the reward pool
- **Balance Verification**: Built-in checks ensure sufficient funds before releasing rewards
- **Immutable Audit Trail**: All transactions and approvals are permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Name**: WhistleblowerFund

### Data Structures

#### Reward Record
```clarity
{
  whistleblower: principal,
  amount: uint,
  description: (string-ascii 256),
  agency-approved: bool,
  legal-approved: bool,
  paid: bool,
  created-at: uint
}
```

#### Approval Record
```clarity
{
  approved: bool
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller is not an authorized signer |
| u102 | err-already-approved | Signer has already approved this reward |
| u103 | err-reward-not-found | Reward ID does not exist |
| u104 | err-reward-already-paid | Reward has already been paid out |
| u105 | err-not-enough-approvals | Missing required approvals |
| u106 | err-insufficient-funds | Contract lacks sufficient STX balance |
| u107 | err-invalid-amount | Amount must be greater than zero |
| u108 | err-already-signer | Address is already assigned as a signer |
| u109 | err-not-signer | Address is not an authorized signer |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- Node.js (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WhistleblowerFund
```

2. Navigate to the contract directory:
```bash
cd WhistleblowerFund_contract
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Depositing Funds

Anyone can deposit STX into the contract to fund whistleblower rewards:

```clarity
(contract-call? .WhistleblowerFund deposit u1000000)
```

### Proposing a Reward

Authorized signers can propose a new reward:

```clarity
(contract-call? .WhistleblowerFund propose-reward
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u500000
  "Reporting financial fraud in department X")
```

This returns the reward-id for tracking purposes.

### Approving a Reward

Each authorized signer must approve the reward:

```clarity
;; Agency signer approves
(contract-call? .WhistleblowerFund approve-reward u0)

;; Legal signer approves
(contract-call? .WhistleblowerFund approve-reward u0)
```

### Releasing Funds

Once both approvals are obtained, any authorized signer can release the funds:

```clarity
(contract-call? .WhistleblowerFund release-reward u0)
```

### Checking Reward Status

Query reward details to verify approval status:

```clarity
(contract-call? .WhistleblowerFund get-reward u0)
(contract-call? .WhistleblowerFund is-fully-approved u0)
```

### Managing Signers

Only the contract owner can update authorized signers:

```clarity
;; Update agency signer
(contract-call? .WhistleblowerFund set-agency-signer
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Update legal signer
(contract-call? .WhistleblowerFund set-legal-signer
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

## Contract Functions Documentation

### Read-Only Functions

#### get-agency-signer
Returns the current agency signer address.

**Returns**: `(response principal uint)`

#### get-legal-signer
Returns the current legal signer address.

**Returns**: `(response principal uint)`

#### get-reward (reward-id uint)
Retrieves complete details for a specific reward.

**Parameters**:
- `reward-id`: The unique identifier of the reward

**Returns**: `(response (optional reward-data) uint)`

#### is-fully-approved (reward-id uint)
Checks if a reward has received both required approvals.

**Parameters**:
- `reward-id`: The unique identifier of the reward

**Returns**: `(response bool uint)`

#### get-balance
Returns the current STX balance of the contract.

**Returns**: `(response uint uint)`

#### has-approved (reward-id uint) (signer principal)
Checks if a specific signer has approved a reward.

**Parameters**:
- `reward-id`: The unique identifier of the reward
- `signer`: The principal address to check

**Returns**: `bool`

### Public Functions

#### deposit (amount uint)
Deposits STX into the contract. Can be called by anyone.

**Parameters**:
- `amount`: Amount of STX to deposit (in microSTX)

**Returns**: `(response bool uint)`

**Errors**: `err-invalid-amount`

#### propose-reward (whistleblower principal) (amount uint) (description string-ascii)
Creates a new reward proposal. Only authorized signers can call this.

**Parameters**:
- `whistleblower`: Principal address of the reward recipient
- `amount`: Reward amount in microSTX
- `description`: Description of the reward (max 256 characters)

**Returns**: `(response uint uint)` - Returns the new reward-id

**Errors**: `err-not-authorized`, `err-invalid-amount`

#### approve-reward (reward-id uint)
Approves a reward proposal. Must be called by an authorized signer who hasn't already approved.

**Parameters**:
- `reward-id`: The unique identifier of the reward to approve

**Returns**: `(response bool uint)`

**Errors**: `err-not-authorized`, `err-reward-not-found`, `err-reward-already-paid`, `err-already-approved`

#### release-reward (reward-id uint)
Releases funds to the whistleblower. Requires both approvals and sufficient contract balance.

**Parameters**:
- `reward-id`: The unique identifier of the reward to release

**Returns**: `(response bool uint)`

**Errors**: `err-not-authorized`, `err-reward-not-found`, `err-reward-already-paid`, `err-not-enough-approvals`, `err-insufficient-funds`

#### set-agency-signer (new-signer principal)
Updates the agency signer address. Only callable by contract owner.

**Parameters**:
- `new-signer`: Principal address of the new agency signer

**Returns**: `(response bool uint)`

**Errors**: `err-owner-only`, `err-already-signer`

#### set-legal-signer (new-signer principal)
Updates the legal signer address. Only callable by contract owner.

**Parameters**:
- `new-signer`: Principal address of the new legal signer

**Returns**: `(response bool uint)`

**Errors**: `err-owner-only`, `err-already-signer`

## Deployment Guide

### Local Development Network

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .WhistleblowerFund deposit u10000000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address for interaction

### Mainnet Deployment

1. Thoroughly test the contract on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on a Stacks explorer

### Post-Deployment Steps

1. Set the agency signer address:
```clarity
(contract-call? .WhistleblowerFund set-agency-signer '<agency-address>)
```

2. Set the legal signer address:
```clarity
(contract-call? .WhistleblowerFund set-legal-signer '<legal-address>)
```

3. Deposit initial funds:
```clarity
(contract-call? .WhistleblowerFund deposit u<amount>)
```

4. Test the complete workflow with a small reward proposal

## Security Considerations

### Access Control
- **Owner Privileges**: Only the contract owner (deployer) can modify authorized signers
- **Signer Authorization**: Only designated agency and legal signers can propose, approve, and release rewards
- **Separation of Duties**: The same address cannot be both agency and legal signer

### Payment Security
- **Double-Payment Prevention**: The contract prevents releasing the same reward twice
- **Balance Verification**: Checks ensure sufficient funds before transfer
- **Approval Requirements**: Both signers must approve before fund release
- **Immutable Records**: Once created, reward proposals cannot be deleted or modified (only their approval status changes)

### Best Practices

1. **Signer Key Management**: Store signer private keys securely using hardware wallets or secure key management systems

2. **Regular Audits**: Periodically review all pending and paid rewards using the read-only functions

3. **Balance Monitoring**: Regularly check contract balance to ensure adequate funding for pending rewards

4. **Proposal Descriptions**: Use clear, detailed descriptions for all reward proposals to maintain transparency

5. **Approval Workflow**: Establish internal processes to verify reward legitimacy before approvals

6. **Address Verification**: Always verify whistleblower addresses before proposing rewards to prevent sending funds to incorrect recipients

### Known Limitations

- Reward proposals cannot be cancelled or modified once created
- No built-in time-locks or expiration for reward proposals
- Signer addresses cannot overlap (agency and legal must be different)
- Description field limited to 256 ASCII characters
- No built-in notification system for pending approvals

### Recommended Enhancements

For production use, consider implementing:
- Multi-sig wallet for contract owner operations
- Time-based expiration for old reward proposals
- Emergency pause functionality
- Event logging for off-chain monitoring
- Proposal cancellation mechanism with multi-sig approval
- Integration with identity verification systems

## License

[Specify your license here]

## Support

For questions, issues, or contributions, please [specify contact method or repository issues page].

## Version History

- **1.0.0** - Initial release with core multi-signature functionality
