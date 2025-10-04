# 🎟️ Invite-Only Token Distribution

🚀 A Clarity smart contract for access-based token minting on Stacks blockchain

## 📖 Overview

This smart contract implements an **invite-only token distribution system** where only invited users can mint tokens. Perfect for exclusive token drops, private sales, or community rewards! 

## ✨ Key Features

- 🔐 **Access Control**: Only invited users can claim tokens
- 👑 **Admin Management**: Contract owner controls invitations
- 💰 **Flexible Amounts**: Different token amounts per invite
- 🎯 **One-Time Claims**: Each invite can only be claimed once
- 📊 **Supply Management**: Configurable max supply limits
- 🔥 **Token Burns**: Users and admins can burn tokens
- 📈 **Full Transparency**: Read-only functions for status checking
- ⏰ **Token Vesting**: Time-locked token releases with cliff periods
- 🔗 **Transfer Allowances**: Delegated spending for DeFi composability

## 🏗️ Contract Structure

### Core Functions

#### 📋 Read-Only Functions
- `get-name()` - Token name
- `get-symbol()` - Token symbol  
- `get-balance(user)` - User's token balance
- `is-invited(user)` - Check if user has an invite
- `has-claimed(user)` - Check if user already claimed
- `get-invite-amount(user)` - Token amount for user's invite
- `can-claim(user)` - Check if user can claim tokens
- `get-vesting-schedule(user)` - Get user's vesting details
- `get-vested-amount(user)` - Calculate currently vested tokens
- `get-claimable-vested-amount(user)` - Get claimable vested tokens
- `get-allowance(owner, spender)` - Check spending allowance

#### 🎬 Public Functions
- `claim-tokens()` - Claim your invited tokens
- `transfer(amount, from, to, memo)` - Transfer tokens
- `burn-tokens(amount)` - Burn your own tokens
- `claim-vested-tokens()` - Claim available vested tokens
- `approve(spender, amount)` - Approve spender to use tokens
- `transfer-from(owner, recipient, amount)` - Transfer tokens on behalf of owner
- `increase-allowance(spender, increment)` - Increase spending allowance
- `decrease-allowance(spender, decrement)` - Decrease spending allowance
- `revoke-allowance(spender)` - Remove all spending permission

#### 👑 Admin Functions
- `add-invite(user)` - Add new invite with default amount
- `add-invite-with-amount(user, amount)` - Add invite with custom amount
- `remove-invite(user)` - Remove user's invite
- `add-multiple-invites(users)` - Bulk add invites
- `mint-to-user(user, amount)` - Direct mint to user
- `admin-burn(user, amount)` - Admin burn user tokens
- `set-tokens-per-invite(amount)` - Change default invite amount
- `set-max-supply(amount)` - Update max token supply
- `create-vesting-schedule(user, total-amount, cliff-blocks, vesting-blocks)` - Create vesting schedule
- `revoke-vesting-schedule(user)` - Remove user's vesting schedule

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm/yarn

### Installation

1. **Clone and setup:**
```bash
git clone <repository-url>
cd Invite-Only-Token-Distribution
npm install
```

2. **Deploy locally:**
```bash
clarinet console
```

3. **Deploy to testnet:**
```bash
clarinet deployments apply --network testnet
```

## 💡 Usage Examples

### For Administrators 

#### Add Single Invite
```clarity
(contract-call? .invite-only-token-distribution add-invite 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

#### Add Invite with Custom Amount
```clarity
(contract-call? .invite-only-token-distribution add-invite-with-amount 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE u500)
```

#### Bulk Add Invites
```clarity
(contract-call? .invite-only-token-distribution add-multiple-invites 
  (list 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE 
        'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB))
```

### For Users

#### Check Your Invite Status
```clarity
(contract-call? .invite-only-token-distribution get-invite-status tx-sender)
```

#### Claim Your Tokens
```clarity
(contract-call? .invite-only-token-distribution claim-tokens)
```

#### Check Your Balance
```clarity
(contract-call? .invite-only-token-distribution get-balance tx-sender)
```

#### Create Vesting Schedule (Admin)
```clarity
(contract-call? .invite-only-token-distribution create-vesting-schedule 
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE u1000 u144 u4320)
```

#### Claim Vested Tokens
```clarity
(contract-call? .invite-only-token-distribution claim-vested-tokens)
```

#### Check Vesting Status
```clarity
(contract-call? .invite-only-token-distribution get-vesting-schedule tx-sender)
(contract-call? .invite-only-token-distribution get-claimable-vested-amount tx-sender)
```

#### Approve Token Spending
```clarity
(contract-call? .invite-only-token-distribution approve 
  'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB u500)
```

#### Transfer Tokens on Behalf of Owner
```clarity
(contract-call? .invite-only-token-distribution transfer-from 
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE 
  'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB 
  u100)
```

#### Manage Allowances
```clarity
(contract-call? .invite-only-token-distribution increase-allowance 
  'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB u200)

(contract-call? .invite-only-token-distribution decrease-allowance 
  'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB u50)

(contract-call? .invite-only-token-distribution revoke-allowance 
  'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB)
```

#### Check Allowance
```clarity
(contract-call? .invite-only-token-distribution get-allowance 
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE 
  'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB)
```

## 🔧 Configuration

### Default Settings
- **Token Name**: "InviteToken"
- **Token Symbol**: "INVITE" 
- **Decimals**: 6
- **Max Supply**: 1,000,000 tokens
- **Default Tokens per Invite**: 100 tokens

### Customize Settings
```clarity
(contract-call? .invite-only-token-distribution set-token-info "MyToken" "MTK" u8)
(contract-call? .invite-only-token-distribution set-max-supply u5000000)
(contract-call? .invite-only-token-distribution set-tokens-per-invite u250)
```

## 🛡️ Security Features

- ✅ **Owner-only admin functions**
- ✅ **Single-claim protection**
- ✅ **Supply limit enforcement** 
- ✅ **Input validation**
- ✅ **Transfer restrictions**

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

Test specific functions:
```bash
clarinet console
>>> (contract-call? .invite-only-token-distribution get-contract-info)
```

## 📊 Contract Info

Get complete contract information:
```clarity
(contract-call? .invite-only-token-distribution get-contract-info)
```

Returns:
```clarity
{
  name: "InviteToken",
  symbol: "INVITE", 
  decimals: u6,
  total-supply: u0,
  max-supply: u1000000,
  tokens-per-invite: u100,
  admin: ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
}
```

## 🎯 Use Cases

- 🎪 **Exclusive NFT Drops** - Gate token access for VIP collectors
- 🏆 **Community Rewards** - Distribute tokens to active members  
- 💼 **Private Sales** - Controlled token distribution to investors
- 🎓 **Educational Rewards** - Tokens for course completion
- 🎮 **Gaming Rewards** - Achievement-based token distribution
- 🔄 **DeFi Integration** - Seamless DEX and protocol interactions via allowances

## 🚨 Error Codes

| Code | Description |
|------|-------------|
| `u100` | Owner only function |
| `u101` | User not invited |
| `u102` | Invite already claimed |
| `u103` | No tokens left in supply |
| `u104` | Invalid amount |
| `u105` | Transfer failed |
| `u106` | Invite not found |
| `u107` | Insufficient balance |
| `u108` | No vesting schedule found |
| `u109` | Tokens not vested yet |
| `u110` | Vesting schedule already exists |
| `u111` | Insufficient allowance |
| `u112` | Cannot approve self |

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes  
4. Push to the branch
5. Open a Pull Request

## 📜 License

This project is open source and available under the [MIT License](LICENSE).

---

**Built with ❤️ for the Stacks ecosystem** 🟠
