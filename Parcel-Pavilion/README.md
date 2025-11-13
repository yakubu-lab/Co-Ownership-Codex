# Real Estate Fractional Ownership Contract

## Overview

The Real Estate Fractional Ownership Contract is a blockchain-based smart contract system for managing tokenized property shares backed by real estate assets. This contract enables fractional ownership of properties through digital shares, providing secure transfer mechanisms, delegation capabilities, and comprehensive property registry management on the Stacks blockchain.

## Features

- Fractional property ownership through tokenized shares
- Secure share transfer and trustee delegation mechanisms
- Certified broker system for property registration
- Property ledger with deed verification
- Administrative controls for platform management
- Emergency recovery procedures

## Contract Information

- **Share Title**: Property Shares
- **Share Ticker**: PSHARE
- **Division**: 8 decimal places
- **Language**: Clarity (Stacks blockchain)

## Core Functionality

### Share Management

#### Create Shares
Mints new property shares and assigns them to a recipient. Only certified brokers can create shares, and shares must be tied to a registered property.

```clarity
(create-shares (recipient principal) (share-count uint) (property-id uint))
```

#### Destroy Shares
Burns shares from the caller's holdings, reducing total supply.

```clarity
(destroy-shares (share-count uint))
```

### Transfer Operations

#### Move Shares
Direct transfer of shares from sender to recipient with optional memo.

```clarity
(move-shares (share-count uint) (recipient principal) (memo (optional (buff 34))))
```

#### Trustee Move
Allows an authorized trustee to transfer shares on behalf of the shareholder.

```clarity
(trustee-move (shareholder principal) (recipient principal) (share-count uint))
```

#### Authorize Trustee
Grant another principal permission to transfer shares on your behalf.

```clarity
(authorize-trustee (trustee principal) (share-count uint))
```

### Property Registry Management

#### Register Property
Records physical property details in the blockchain ledger system. Only certified brokers can register properties.

```clarity
(register-property 
  (square-footage uint) 
  (valuation uint) 
  (address (string-ascii 100))
  (broker principal)
  (deed-hash (buff 32))
)
```

## Read-Only Functions

### Share Information
- `get-share-title`: Returns the share title
- `get-share-ticker`: Returns the share ticker symbol
- `get-share-division`: Returns decimal division
- `get-total-shares`: Returns total shares in circulation

### Holdings and Delegation
- `get-shareholder-balance (shareholder principal)`: Returns share balance for an address
- `get-delegation-rights (shareholder principal) (trustee principal)`: Returns trustee allowance

### Property Information
- `get-property-info (property-id uint)`: Returns property specifications for a given ID
- `get-property-sequence`: Returns total number of registered properties

### Platform Status
- `is-platform-suspended`: Returns whether the platform is suspended

## Administrative Functions

### Access Control
- `certify-broker (broker principal)`: Grants broker certification privileges
- `revoke-broker (broker principal)`: Removes broker certification

### Platform Control
- `set-platform-suspension (suspended bool)`: Suspends or activates the platform
- `toggle-share-creation (enabled bool)`: Enables or disables share creation
- `toggle-share-destruction (enabled bool)`: Enables or disables share destruction

### Emergency Operations
- `emergency-share-recovery (source principal) (destination principal) (share-count uint)`: Allows controller to move shares during emergency (requires platform to be suspended)

## Error Codes

- `u300`: Controller-only function
- `u301`: Not a shareholder
- `u302`: Insufficient shares
- `u303`: Property not found
- `u304`: Invalid share count
- `u305`: Platform suspended
- `u306`: Unauthorized action
- `u307`: Invalid address
- `u308`: Invalid data

## Security Features

### Protected Addresses
The contract prevents transfers to:
- Contract address itself
- Burn address (SP000000000000000000002Q6VF78)

### Share Count Validation
All share counts must be:
- Greater than zero
- Less than or equal to maximum value (u340282366920938463463374607431768211455)

### Role-Based Access
- **Platform Controller**: Full control over platform settings and emergency functions
- **Certified Brokers**: Can create shares and register properties
- **Shareholders**: Can transfer and delegate their shares

## Data Structures

### Property Ledger Record
```clarity
{
  square-footage: uint,
  valuation: uint,
  address: (string-ascii 100),
  broker: principal,
  deed-hash: (buff 32)
}
```

## Usage Guidelines

### For Shareholders
1. Check your share balance using `get-shareholder-balance`
2. Transfer shares using `move-shares`
3. Grant trustee permissions using `authorize-trustee`
4. Destroy shares when destruction is enabled

### For Brokers
1. Must be certified by platform controller
2. Register properties using `register-property`
3. Create shares tied to property IDs
4. Maintain 32-byte deed hash for authenticity

### For Platform Controller
1. Manage broker certification
2. Control platform suspension status
3. Toggle share creation and destruction
4. Execute emergency recovery when necessary

## Deployment Notes

- The contract deployer becomes the platform controller
- Platform starts active with share creation and destruction enabled
- No shares exist at deployment
- Broker list starts empty (controller has implicit broker rights)

## Property Registration Requirements

### Square Footage
- Must be greater than zero
- Cannot exceed maximum value

### Valuation
- Must be less than or equal to 1000 (representing a scale or percentage)

### Address
- Must be a non-empty ASCII string up to 100 characters
- Should contain complete property address information

### Deed Hash
- Must be exactly 32 bytes
- Represents cryptographic hash of property deed documentation
- Should be verifiable against off-chain records

## Best Practices

1. Always verify platform status before operations
2. Maintain off-chain records of deed hashes and property documentation
3. Use detailed property addresses with complete information
4. Implement multi-signature controls for controller operations
5. Regular audits of share holdings and property records
6. Emergency procedures should be documented and tested
7. Coordinate share creation with legal property ownership transfers
8. Maintain clear records of shareholder distributions per property

## Workflow Examples

### Property Tokenization Workflow
1. Broker registers property with complete details
2. Property receives unique property-id
3. Broker creates shares tied to property-id
4. Shares distributed to initial investors
5. Shareholders can trade shares freely

### Share Transfer Workflow
1. Shareholder checks balance
2. Shareholder initiates transfer using `move-shares`
3. Recipient receives shares in their balance
4. Transaction recorded on blockchain

### Trustee Delegation Workflow
1. Shareholder authorizes trustee with specific share count
2. Trustee can transfer up to authorized amount
3. Each transfer reduces remaining delegation
4. Shareholder can update authorization at any time

## Compliance Considerations

This smart contract handles fractional property ownership. Users should ensure compliance with:
- Local real estate regulations
- Securities laws regarding tokenized assets
- Property transfer and recording requirements
- Tax implications of fractional ownership
- KYC/AML requirements for participants.