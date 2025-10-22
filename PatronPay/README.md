# PatronPay - Membership Subscription Allocator

## Overview

PatronPay is a blockchain-based subscription revenue allocation system built on the Stacks blockchain. It automatically distributes membership fees among multiple service providers in a platform ecosystem, perfect for SaaS marketplaces, multi-vendor platforms, and subscription services with revenue-sharing models.

## Problem Statement

Multi-vendor subscription platforms face revenue distribution challenges:
- Manual payment processing to multiple providers
- Complex revenue-sharing calculations
- Delayed payments affecting provider cash flow
- Lack of transparency in platform finances
- Disputes over commission structures
- High administrative overhead

PatronPay automates the entire revenue-sharing process with blockchain transparency.

## Features

### 🎯 Core Capabilities
- **9 Provider Slots**: Support diverse service provider ecosystems
- **Quota-Based Distribution**: Precise percentage allocation using basis points
- **Monthly Ceilings**: Control maximum payouts per provider
- **Operational Status**: Enable/disable providers without data loss
- **Accumulated Tracking**: Monitor lifetime provider earnings
- **Automated Disbursement**: One-click distribution to all providers

### 🔒 Security Features
- Platform admin-only controls
- Input validation on all operations
- Immutable payment history
- Transparent on-chain accounting

## Technical Specifications

- **Blockchain**: Stacks (Clarity Smart Contract)
- **Max Providers**: 9
- **Contract Size**: ~151 lines
- **Error Codes**: 500-504

## Smart Contract Architecture

### Data Structures

```clarity
service-providers map:
  - provider-id (uint)
  - account (principal)
  - quota-percentage (uint, basis points)
  - monthly-ceiling (uint)
  - accumulated (uint)
  - operational (bool)
```

### State Variables
- `provider-total`: Total registered providers
- `subscription-pool`: Current undisbursed subscriptions
- `lifetime-subscriptions`: All-time platform revenue
- `disbursement-round`: Number of payment cycles completed

## Function Reference

### Administrative Functions

#### `register-provider`
Add a new service provider with revenue quota.

**Parameters:**
- `account` (principal): Provider wallet address
- `quota-percentage` (uint): Revenue share in basis points (100 = 1%)
- `monthly-ceiling` (uint): Maximum monthly payout in microSTX

**Returns:** `(ok provider-id)` on success

**Example:**
```clarity
;; Core service provider: 30% quota, max 300 STX/month
(contract-call? .patronpay register-provider 
  'ST1PROVIDER1... 
  u3000 
  u300000000)

;; Premium feature provider: 20% quota, max 200 STX/month
(contract-call? .patronpay register-provider 
  'ST1PROVIDER2... 
  u2000 
  u200000000)

;; Analytics service: 10% quota, max 100 STX/month
(contract-call? .patronpay register-provider 
  'ST1ANALYTICS... 
  u1000 
  u100000000)
```

**Requirements:**
- Only platform admin can call
- Quota-percentage must be 1-10000 basis points
- Monthly-ceiling must be > 0
- Less than 9 providers already registered

#### `modify-provider-status`
Enable or disable a provider's operational status.

**Parameters:**
- `provider-id` (uint): ID of the provider
- `operational` (bool): true to enable, false to disable

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Temporarily suspend provider #4
(contract-call? .patronpay modify-provider-status u4 false)

;; Reactivate provider
(contract-call? .patronpay modify-provider-status u4 true)
```

### Subscription Functions

#### `collect-subscriptions`
Add subscription revenue to the pool for distribution.

**Parameters:**
- `amount` (uint): Amount in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** `(ok amount)` on success

**Example:**
```clarity
;; Collect daily subscription revenue: 50 STX
(contract-call? .patronpay collect-subscriptions u50000000)

;; Batch collect weekly revenue: 350 STX
(contract-call? .patronpay collect-subscriptions u350000000)
```

**Requirements:**
- Amount must be > 0
- Caller must have sufficient STX balance
- Multiple collections accumulate before disbursement

#### `disburse-payments`
Distribute all accumulated subscription revenue to operational providers.

**Parameters:** None

**Returns:** `(ok disbursement-round-id)` on success

**Example:**
```clarity
;; Monthly disbursement cycle
(contract-call? .patronpay disburse-payments)
```

**Requirements:**
- Subscription pool must have balance > 0
- Distributes to all operational providers
- Increments disbursement round
- Resets pool to 0 after distribution

### Query Functions

#### `platform-metrics`
Retrieve platform statistics.

**Returns:**
```clarity
{
  providers: uint,
  lifetime-subscriptions: uint,
  subscription-pool: uint,
  disbursement-round: uint
}
```

**Example:**
```clarity
(contract-call? .patronpay platform-metrics)
;; Returns: {providers: u6, lifetime-subscriptions: u1000000000, subscription-pool: u50000000, disbursement-round: u24}
```

#### `query-provider`
Get detailed information about a specific provider.

**Parameters:**
- `provider-id` (uint): Provider ID

**Returns:** Provider details or none

**Example:**
```clarity
(contract-call? .patronpay query-provider u3)
```

#### `all-providers`
Retrieve all registered providers.

**Returns:** List of provider records

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 500 | ERR-UNAUTHORIZED-ACCESS | Caller is not platform admin |
| 501 | ERR-INVALID-PARAMETER | Invalid parameter value |
| 502 | ERR-PROVIDER-OVERFLOW | Maximum providers reached |
| 503 | ERR-INSUFFICIENT-FUNDS | Pool has no funds |
| 504 | ERR-INVALID-QUOTA | Quota percentage out of range |

## Usage Examples

### Example 1: SaaS Marketplace Setup

```clarity
;; Platform takes 40% for infrastructure
(contract-call? .patronpay register-provider 'ST1PLATFORM... u4000 u500000000)

;; Core CRM provider: 25%
(contract-call? .patronpay register-provider 'ST1CRM... u2500 u300000000)

;; Email marketing provider: 15%
(contract-call? .patronpay register-provider 'ST1EMAIL... u1500 u200000000)

;; Analytics provider: 10%
(contract-call? .patronpay register-provider 'ST1ANALYTICS... u1000 u150000000)

;; Support ticketing provider: 10%
(contract-call? .patronpay register-provider 'ST1SUPPORT... u1000 u150000000)

;; Daily subscription collection (automated)
(contract-call? .patronpay collect-subscriptions u100000000)

;; Monthly disbursement
(contract-call? .patronpay disburse-payments)
```