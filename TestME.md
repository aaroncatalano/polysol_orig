# KingTradeMarket Testing Guide

## Prerequisites
- Solana CLI tools installed
- Phantom Wallet browser extension
- Access to admin wallet

## 1. Environment Setup

```bash
# Switch to devnet for testing
npm run test:betting-flow

# Create test wallets
solana-keygen new --outfile test-user-1.json
solana-keygen new --outfile test-user-2.json

# Airdrop SOL to test wallets (devnet only)
solana airdrop 2 $(solana-keygen pubkey test-user-1.json) --url devnet
solana airdrop 2 $(solana-keygen pubkey test-user-2.json) --url devnet
```

## 2. Market Creation Testing

1. Login with admin wallet
2. Create test market:
   ```bash
   npm run create-market -- \
     --title "Test Super Bowl 2025" \
     --description "Test market for Super Bowl LIX" \
     --category sports \
     --resolution-date "2025-02-11T23:59:59Z" \
     --outcomes '[{"name":"Kansas City Chiefs","odds":0.45},{"name":"San Francisco 49ers","odds":0.35},{"name":"Other","odds":0.20}]'
   ```
3. Verify market appears in UI
4. Check market data in devtools

## 3. Betting Flow Testing

1. Connect test wallet 1
2. Place test bet:
   - Select outcome
   - Enter amount
   - Confirm transaction
3. Verify:
   - Wallet balance updated
   - Bet appears in history
   - Market volume updated

## 4. Market Resolution Testing

1. Login with admin wallet
2. Resolve market:
   ```bash
   npm run resolve-market -- \
     --market-id <MARKET_ID> \
     --winning-outcome "Kansas City Chiefs" \
     --resolution-source "NFL.com official results"
   ```
3. Verify:
   - Market status changed to "Resolved"
   - Winners can claim rewards
   - Dev wallet receives fees

## 5. Payout Testing

1. Connect winning wallet
2. Claim winnings:
   - Navigate to resolved market
   - Click "Claim Winnings"
   - Confirm transaction
3. Verify:
   - Correct payout amount
   - Transaction successful
   - Wallet balance updated

## 6. Fee Collection Testing

1. Check dev wallet:
   ```bash
   solana balance <DEV_WALLET_ADDRESS> --url devnet
   ```
2. Verify fee calculation:
   - 2% of total bet amount
   - Correctly transferred to dev wallet

## 7. Network Switch Testing

1. Test mainnet switch:
   ```bash
   npm run switch-network -- --network mainnet-beta
   ```
2. Verify:
   - Network indicator updated
   - Correct RPC endpoint
   - Transactions route to mainnet

## Common Test Scenarios

1. Invalid Bet Amounts
   - Try betting below minimum
   - Try betting above maximum
   - Try betting with insufficient funds

2. Market Creation Edge Cases
   - Invalid resolution dates
   - Incorrect odds totals
   - Missing required fields

3. Resolution Edge Cases
   - Early resolution attempt
   - Multiple resolution attempts
   - Invalid outcome selection

## Troubleshooting

1. Transaction Failures
   - Check wallet balance
   - Verify network connection
   - Check transaction logs

2. Market Creation Issues
   - Validate input data
   - Check admin permissions
   - Verify network status

3. Payout Problems
   - Confirm market resolution
   - Check claim eligibility
   - Verify contract balance