# TuneTip Smart Contract

A decentralized micropayment platform for independent musicians and podcast creators built on the Stacks blockchain using Clarity.

## Overview

TuneTip enables fans to directly support their favorite content creators through on-chain micropayments (tips) in STX tokens. The platform charges a small fee while ensuring transparency and immutability of all transactions.

## Features

### For Creators
- **Easy Registration**: Register as a creator with a name and description
- **Profile Management**: Update your profile information anytime
- **Earnings Tracking**: Automatic tracking of total tips received and tip count
- **Status Control**: Toggle between active/inactive status
- **Direct Payments**: Receive tips directly to your wallet (minus platform fee)

### For Fans
- **Simple Tipping**: Send tips to creators with just their wallet address
- **Minimum Tip**: 0.001 STX (1000 microSTX)
- **Transparent Fees**: Clear platform fee calculation (default 5%)
- **Transaction History**: All tips are recorded on-chain

### Platform Features
- **Low Fees**: 5% platform fee (adjustable by owner, max 20%)
- **Transparency**: All transactions and creator stats are publicly verifiable
- **Decentralized**: No centralized control over funds
- **Immutable Records**: Complete tip history stored on blockchain

## Contract Functions

### Read-Only Functions

#### `get-creator`
```clarity
(get-creator (creator principal))
```
Returns creator information including name, description, total tips received, and tip count.

#### `get-tip`
```clarity
(get-tip (tip-id uint))
```
Returns details of a specific tip transaction.

#### `get-platform-fee-percentage`
```clarity
(get-platform-fee-percentage)
```
Returns the current platform fee percentage.

#### `calculate-fee`
```clarity
(calculate-fee (amount uint))
```
Calculates the platform fee for a given tip amount.

#### `get-creator-earnings`
```clarity
(get-creator-earnings (creator principal))
```
Returns the total earnings for a specific creator.

### Public Functions

#### `register-creator`
```clarity
(register-creator (name (string-ascii 50)) (description (string-ascii 200)))
```
Registers the caller as a creator on the platform.

**Parameters:**
- `name`: Creator's display name (max 50 characters)
- `description`: Brief description of creator's content (max 200 characters)

**Example:**
```clarity
(contract-call? .tunetip register-creator "DJ MusicLover" "Electronic music producer and live performer")
```

#### `update-creator-profile`
```clarity
(update-creator-profile (name (string-ascii 50)) (description (string-ascii 200)))
```
Updates the caller's creator profile. Only the creator can update their own profile.

#### `send-tip`
```clarity
(send-tip (creator principal) (amount uint))
```
Sends a tip to a creator.

**Parameters:**
- `creator`: The wallet address (principal) of the creator
- `amount`: Tip amount in microSTX (must be >= 1000 microSTX)

**Returns:** Tip ID (uint)

**Example:**
```clarity
(contract-call? .tunetip send-tip 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 1000000)
;; Sends 1 STX tip (1,000,000 microSTX)
```

**Note:** The function automatically:
1. Deducts the platform fee
2. Transfers the net amount to the creator
3. Transfers the fee to the contract owner
4. Records the transaction on-chain
5. Updates creator statistics

#### `toggle-active-status`
```clarity
(toggle-active-status)
```
Toggles the creator's active status. Inactive creators cannot receive tips.

#### `update-platform-fee` (Admin Only)
```clarity
(update-platform-fee (new-fee uint))
```
Updates the platform fee percentage. Only the contract owner can call this function.

**Parameters:**
- `new-fee`: New fee percentage (max 20)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-unauthorized` | Caller is not authorized for this action |
| u101 | `err-invalid-amount` | Tip amount is below minimum or fee is invalid |
| u102 | `err-creator-not-found` | Creator does not exist or is inactive |
| u103 | `err-transfer-failed` | STX transfer failed |

## Deployment

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX for deployment

### Steps

1. Clone or create a new Clarinet project:
```bash
clarinet new tunetip-project
cd tunetip-project
```

2. Add the contract:
```bash
clarinet contract new tunetip
```

3. Copy the TuneTip contract code into `contracts/tunetip.clar`

4. Test the contract:
```bash
clarinet test
```

5. Deploy to testnet:
```bash
clarinet deploy --testnet
```

6. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Creator Workflow

1. **Register as a creator:**
```clarity
(contract-call? .tunetip register-creator 
  "Indie Band XYZ" 
  "Alternative rock band from Brooklyn. New album coming soon!")
```

2. **Update profile when needed:**
```clarity
(contract-call? .tunetip update-creator-profile 
  "Indie Band XYZ" 
  "Alternative rock band. New album 'Dreams' out now!")
```

3. **Check earnings:**
```clarity
(contract-call? .tunetip get-creator-earnings tx-sender)
```

4. **Pause receiving tips (if needed):**
```clarity
(contract-call? .tunetip toggle-active-status)
```

### Fan Workflow

1. **Find a creator's address** (from their website, social media, etc.)

2. **Send a tip:**
```clarity
(contract-call? .tunetip send-tip 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  5000000) ;; 5 STX
```

3. **View creator info:**
```clarity
(contract-call? .tunetip get-creator 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Fee Structure

- **Minimum Tip**: 0.001 STX (1,000 microSTX)
- **Platform Fee**: 5% (default, adjustable up to 20%)
- **Example**: 
  - Fan sends 1 STX (1,000,000 microSTX)
  - Platform fee: 0.05 STX (50,000 microSTX)
  - Creator receives: 0.95 STX (950,000 microSTX)

## Security Considerations

- Contract owner is set at deployment and cannot be changed
- Creators can only update their own profiles
- All STX transfers are atomic (all succeed or all fail)
- Platform fee is capped at 20% maximum
- Inactive creators cannot receive tips
- All transactions are publicly auditable on the blockchain

## Integration Guide

### For Web Applications

Use [@stacks/connect](https://github.com/hirosystems/connect) to interact with the contract:

```javascript
import { openContractCall } from '@stacks/connect';
import { uintCV, principalCV, stringAsciiCV } from '@stacks/transactions';

// Send a tip
const sendTip = async (creatorAddress, amount) => {
  await openContractCall({
    contractAddress: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7',
    contractName: 'tunetip',
    functionName: 'send-tip',
    functionArgs: [
      principalCV(creatorAddress),
      uintCV(amount)
    ],
  });
};

// Register as creator
const registerCreator = async (name, description) => {
  await openContractCall({
    contractAddress: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7',
    contractName: 'tunetip',
    functionName: 'register-creator',
    functionArgs: [
      stringAsciiCV(name),
      stringAsciiCV(description)
    ],
  });
};
```

## Future Enhancements

Possible improvements for future versions:
- Recurring tips/subscriptions
- Creator categories and discovery
- Tip leaderboards
- Multi-token support (SIP-010 tokens)
- Withdrawal functionality for accumulated fees
- Creator verification system
- Tip messages/comments
- Refund mechanism

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits before deploying to mainnet with real funds. The developers are not responsible for any losses incurred through the use of this contract.