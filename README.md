# 🏠 Rental Deposit Pools

A decentralized smart contract solution for managing rental deposits with automated refund processing based on condition evaluations. Built on Stacks blockchain using Clarity.

## 🌟 Features

- 🔒 **Secure Deposit Management**: Deposits are held in smart contracts, not by landlords
- 🤖 **Automated Refunds**: Automatic processing when all conditions are met
- ✅ **Condition Tracking**: Track damage assessment, cleaning, key return, and notice requirements
- 👥 **Multi-party Control**: Both landlords and tenants can interact with the contract
- 💰 **Flexible Refund Options**: Full automatic refunds or partial landlord-controlled refunds
- 🔍 **Transparency**: All lease data and conditions are publicly verifiable

## 🚀 Quick Start

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for interaction

### Installation

```bash
git clone https://github.com/your-username/rental-deposit-pools.git
cd rental-deposit-pools
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy --network testnet
```

## 📋 Usage

### Creating a Lease

Landlords can create a new lease with customizable refund conditions:

```clarity
(contract-call? .rental-deposit-pools create-lease
  'SP1TENANT123...  ;; tenant principal
  u100000000       ;; deposit amount (in microSTX)
  u50000000        ;; monthly rent (in microSTX)
  u1440            ;; lease duration in blocks (~10 days)
  true             ;; require damage assessment
  true             ;; require cleaning completion
  true             ;; require key return
  true             ;; require notice given
)
```

### Updating Lease Conditions

Landlords can update various condition statuses:

```clarity
;; Mark property as undamaged
(contract-call? .rental-deposit-pools update-damage-assessment u1 true)

;; Mark cleaning as complete
(contract-call? .rental-deposit-pools update-cleaning-status u1 true)

;; Mark keys as returned
(contract-call? .rental-deposit-pools update-keys-status u1 true)
```

### Giving Notice

Either party can give notice when required:

```clarity
(contract-call? .rental-deposit-pools give-notice u1)
```

### Processing Refunds

Automatic refund when all conditions are met:

```clarity
(contract-call? .rental-deposit-pools process-refund u1)
```

Landlord-controlled partial refund:

```clarity
(contract-call? .rental-deposit-pools force-refund u1 u80000000) ;; 80% refund
```

### Checking Lease Information

```clarity
;; Get complete lease details
(contract-call? .rental-deposit-pools get-lease u1)

;; Check refund eligibility
(contract-call? .rental-deposit-pools check-refund-eligibility u1)

;; Get user's leases
(contract-call? .rental-deposit-pools get-user-leases 'SP1USER123...)
```

## 🏗️ Contract Architecture

### Core Data Structures

- **Leases Map**: Stores all lease information including parties, amounts, conditions, and status
- **User Leases Map**: Tracks which leases each user is involved in
- **Condition Tracking**: Boolean flags for each required condition

### Key Functions

| Function | Description | Access |
|----------|-------------|--------|
| `create-lease` | Creates new rental lease | Landlord |
| `update-damage-assessment` | Updates damage status | Landlord |
| `update-cleaning-status` | Updates cleaning status | Landlord |
| `update-keys-status` | Updates key return status | Landlord |
| `give-notice` | Records notice given | Both parties |
| `process-refund` | Automatic full refund | Anyone (if eligible) |
| `force-refund` | Manual partial refund | Landlord |
| `get-lease` | View lease details | Public |
| `check-refund-eligibility` | Check refund status | Public |

### Refund Conditions

Refunds are processed based on four main conditions:

1. 🔍 **Damage Assessment**: Property evaluated for damages
2. 🧽 **Cleaning Complete**: Property cleaned to standards
3. 🗝️ **Keys Returned**: All keys returned to landlord
4. 📢 **Notice Given**: Proper notice provided by tenant

## 🔧 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Contract owner only function |
| u101 | `err-not-found` | Lease not found |
| u102 | `err-unauthorized` | Unauthorized access |
| u103 | `err-already-exists` | Lease already exists |
| u104 | `err-invalid-amount` | Invalid amount specified |
| u105 | `err-insufficient-deposit` | Insufficient deposit |
| u106 | `err-lease-active` | Lease still active |
| u107 | `err-lease-expired` | Lease has expired |
| u108 | `err-already-refunded` | Already processed refund |
| u109 | `err-conditions-not-met` | Refund conditions not met |

## 💡 Example Scenarios

### Perfect Tenant Scenario 🌟
1. Landlord creates lease with all conditions required
2. Tenant pays deposit (handled by contract)
3. At lease end, landlord marks all conditions as met
4. Tenant receives full automatic refund

### Damage Scenario 🔧
1. Landlord finds property damage during assessment
2. Landlord marks damage assessment as failed
3. Landlord uses `force-refund` to return partial amount
4. Tenant receives reduced refund based on damages

### Flexible Lease Scenario 🤝
1. Landlord creates lease with only key return required
2. Other conditions auto-pass (set to false in creation)
3. Simple refund process with minimal requirements

## 🔐 Security Features

- **Principal-based Access Control**: Only authorized parties can modify lease data
- **Immutable Deposit Storage**: Deposits safely held in contract until refund
- **Condition Verification**: Multiple checkpoints before refund processing
- **Transparent Operations**: All transactions recorded on blockchain


## 📄 License

MIT License - see LICENSE file for details

## 🛠️ Development

```bash
# Run tests
clarinet test

# Check contract syntax
clarinet check

# Console testing
clarinet console
```

---

**Built with ❤️ using Clarity on Stacks**
