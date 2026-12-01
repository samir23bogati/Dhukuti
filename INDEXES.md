# Firestore Indexes Documentation

## Overview
This document explains the composite indexes required for the Suvha Investment app's transaction management system.

## Required Indexes

### 1. Admin Transaction Management (Approved & Rejected)
**Query**: `transactions.where('status', isEqualTo: 'approved/rejected').orderBy('approvedAt', descending: true)`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "status", "mode": "ASCENDING" },
    { "fieldPath": "approvedAt", "mode": "DESCENDING" }
  ]
}
```

**Used in**:
- `AdminTransactionsScreen` - Approved/Rejected tabs
- `AdminTransactionsScreenV2` - Approved/Rejected tabs

---

### 2. User Transaction History
**Query**: `transactions.where('userId', isEqualTo: userId).orderBy('timestamp', descending: true)`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "userId", "mode": "ASCENDING" },
    { "fieldPath": "timestamp", "mode": "DESCENDING" }
  ]
}
```

**Used in**:
- `TransactionHistoryScreen` - User's transaction history

---

### 3. Pending Transactions (Admin)
**Query**: `transactions.where('status', isEqualTo: 'pending').orderBy('timestamp', descending: true)`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "status", "mode": "ASCENDING" },
    { "fieldPath": "timestamp", "mode": "DESCENDING" }
  ]
}
```

**Used in**:
- `AdminTransactionApprovalScreen` - Pending transactions
- `AdminTransactionsScreen` - Pending tab
- `AdminDashboard` - Pending count

---

### 4. Filtered User Transactions (Advanced)
**Query**: `transactions.where('userId', isEqualTo: userId).where('status', isEqualTo: status).orderBy('timestamp', descending: true)`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "userId", "mode": "ASCENDING" },
    { "fieldPath": "status", "mode": "ASCENDING" },
    { "fieldPath": "timestamp", "mode": "DESCENDING" }
  ]
}
```

**Used in**:
- `TransactionService.searchTransactions()` - Advanced filtering
- Future: User filtered history views

---

## Deployment

### Option 1: Firebase CLI (Recommended)
```bash
# From project root
firebase deploy --only firestore:indexes
```

### Option 2: Firebase Console
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project (dhukuti-1e030)
3. Navigate to **Firestore** → **Indexes**
4. Click **Add Index** for each index above
5. Wait for indexes to build (can take several minutes)

### Option 3: Direct Link (from error logs)
The error logs provide direct links to create missing indexes:
- Approved: `https://console.firebase.google.com/v1/r/project/dhukuti-1e030/firestore/indexes?create_composite=...`
- Rejected: `https://console.firebase.google.com/v1/r/project/dhukuti-1e030/firestore/indexes?create_composite=...`

---

## Index Status Monitoring

Indexes go through these states:
1. **Building** - Index is being created (can take minutes to hours)
2. **Ready** - Index is active and queries will work
3. **Error** - Something went wrong (check quota, field types)

### Check Index Status
```bash
firebase firestore:indexes --project dhukuti-1e030
```

---

## Production Checklist

- [ ] All 4 indexes deployed
- [ ] All indexes show "Ready" status
- [ ] Test admin approved transactions tab
- [ ] Test admin rejected transactions tab
- [ ] Test user transaction history
- [ ] Test pending transactions (admin)
- [ ] Verify no "FAILED_PRECONDITION" errors in logs

---

## Troubleshooting

### "The query requires an index" error
1. Check the error message for the direct Firebase Console link
2. Click the link to auto-create the index
3. Wait for index to build (check status in console)
4. Retry the query

### Index stuck in "Building"
- Large collections take longer
- Check Firebase quotas (200 indexes per project max)
- Ensure field types match (timestamp vs string)

### Permission denied on index creation
- Ensure you have `Owner` or `Editor` role on the Firebase project
- Check if Firebase Admin SDK has proper permissions

---

## Field Definitions

| Field | Type | Description |
|-------|------|-------------|
| `status` | string | Transaction status: 'pending', 'approved', 'rejected', 'completed' |
| `approvedAt` | timestamp | When transaction was approved/rejected |
| `timestamp` | timestamp | When transaction was created |
| `userId` | string | User who created the transaction |

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2024 | Initial indexes for transaction management |