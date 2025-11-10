# Wearable Health Data Monetization Smart Contract

A Clarity smart contract enabling individuals to monetize their wearable health data while maintaining privacy and control. Health data owners can list their data for sale, and researchers can purchase time-limited access.

## Overview

This decentralized marketplace connects health data providers (individuals with wearable devices) with researchers and organizations seeking health data for studies, creating a transparent and secure data economy.

## Key Features

### 📊 Data Listing Management
- Create health data listings with custom pricing
- Specify data type (heart rate, sleep patterns, activity levels, etc.)
- Set access duration (days)
- Toggle listings active/inactive
- Update prices dynamically

### 💰 Monetization System
- Automatic payment processing via STX transfers
- Platform fee structure (default 5%, max 20%)
- Seller receives payment minus platform fee
- Track total earnings and sales history

### 🔬 Researcher Registration
- Researchers register with organization details
- Verification system by contract owner
- Build trust through verification badges
- Track research organization credentials

### ⭐ Rating & Reputation
- Buyers rate data quality (1-5 stars)
- Average ratings calculated per listing
- One rating per purchase to prevent manipulation
- Reputation scores for data providers

### 🔐 Access Control
- Time-based access using blockchain block heights
- Prevents duplicate purchases during active periods
- Automatic expiration tracking
- Secure authorization checks

### 📈 Analytics & Tracking
- User profiles with earnings/spending history
- Total listings and purchases count
- Platform-wide statistics
- Individual listing performance metrics

## Smart Contract Functions

### Public Functions

#### For Data Providers

**`create-data-listing`**
```clarity
(create-data-listing (dtype (string-ascii 50)) (desc (string-utf8 256)) (price uint) (duration uint))
```
Create a new health data listing.
- `dtype`: Type of health data (e.g., "heart-rate", "sleep-data")
- `desc`: Detailed description of the data
- `price`: Price in microSTX
- `duration`: Access duration in days (1-3650)

**`toggle-listing-status`**
```clarity
(toggle-listing-status (listing-id uint))
```
Activate or deactivate your listing.

**`update-listing-price`**
```clarity
(update-listing-price (listing-id uint) (new-price uint))
```
Update the price of your listing.

**`withdraw-earnings`**
```clarity
(withdraw-earnings (amount uint))
```
Withdraw accumulated earnings from data sales.

#### For Researchers/Buyers

**`register-researcher`**
```clarity
(register-researcher (org (string-utf8 100)))
```
Register as a researcher with organization name.

**`purchase-data-access`**
```clarity
(purchase-data-access (listing-id uint))
```
Purchase time-limited access to health data listing.

**`rate-data-listing`**
```clarity
(rate-data-listing (lid uint) (rating uint))
```
Rate a purchased data listing (1-5 stars).

#### For Contract Owner

**`verify-researcher`**
```clarity
(verify-researcher (researcher principal))
```
Verify a registered researcher's credentials.

**`set-platform-fee`**
```clarity
(set-platform-fee (new-fee uint))
```
Adjust platform fee percentage (max 20%).

### Read-Only Functions

- `get-data-listing`: Retrieve listing details
- `get-user-profile`: View user statistics and reputation
- `get-purchase-info`: Check purchase details and expiry
- `get-researcher-info`: View researcher registration
- `has-active-access`: Check if user has active access
- `get-listing-rating`: Get average rating for a listing
- `get-platform-stats`: View platform-wide statistics

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Listing or resource not found |
| u102 | err-unauthorized | User not authorized for this action |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-price | Invalid price value |
| u105 | err-insufficient-funds | Insufficient balance |
| u106 | err-expired | Access has expired |
| u107 | err-already-purchased | Active access already exists |
| u108 | err-invalid-rating | Rating must be 1-5 |
| u109 | err-invalid-input | Invalid input parameters |

## Usage Example

### As a Data Provider

1. Create a listing for your fitness data:
```clarity
(contract-call? .health-data create-data-listing 
    "fitness-activity" 
    "6 months of daily step count, heart rate, and calories burned"
    u1000000  ;; 1 STX
    u30)      ;; 30 days access
```

2. Monitor your earnings through your profile
3. Update pricing based on demand
4. Withdraw earnings when ready

### As a Researcher

1. Register your organization:
```clarity
(contract-call? .health-data register-researcher "University Research Lab")
```

2. Wait for verification from contract owner

3. Purchase access to relevant data:
```clarity
(contract-call? .health-data purchase-data-access u1)
```

4. Rate the data quality after use:
```clarity
(contract-call? .health-data rate-data-listing u1 u5)
```

## Technical Details

### Block Height Calculations
- Duration is converted to block heights (144 blocks ≈ 1 day)
- Access expiry: `current-block + (duration-days × 144)`

### Payment Flow
1. Buyer initiates purchase
2. Platform fee transferred to contract owner
3. Remaining amount transferred to data seller
4. Purchase record created with expiry date
5. Statistics updated for both parties

### Security Features
- Input validation on all user-provided data
- Authorization checks for sensitive operations
- Duplicate purchase prevention
- Owner-only administrative functions
- Secure STX transfer handling

## Best Practices

### For Data Providers
- Provide detailed, accurate descriptions
- Price competitively based on data quality
- Maintain high ratings through quality data
- Keep listings active and updated

### For Researchers
- Complete registration with legitimate organization
- Rate data honestly to help the ecosystem
- Check expiry dates before access lapses
- Build reputation through verified research

## Future Enhancements

Potential additions for future versions:
- Data encryption and secure off-chain storage integration
- Subscription models for recurring access
- Dispute resolution mechanism
- Data aggregation features
- Privacy-preserving computation integration
- Multi-signature verification for sensitive research

