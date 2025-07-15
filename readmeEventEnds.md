# Event Resolution Procedures

## Overview
This document outlines the procedures for resolving prediction market events and processing payouts to winners.

## Pre-Resolution Checklist

1. Verify event end time has passed
2. Confirm outcome from official sources
3. Ensure admin wallet has sufficient balance for gas fees
4. Check all relevant transaction signatures are finalized

## Resolution Process

### 1. Automatic Resolution Check
The system automatically checks for markets ready to be resolved every hour using:
```bash
npm run check-markets
```

### 2. Manual Resolution (if needed)
If automatic resolution fails or manual intervention is needed:

```bash
npm run resolve-market -- \
  --market-id <MARKET_ID> \
  --winning-outcome <OUTCOME_NAME> \
  --resolution-source <SOURCE>
```

Example:
```bash
npm run resolve-market -- \
  --market-id abc123 \
  --winning-outcome "Pierre Poilievre" \
  --resolution-source "Official Government of Canada announcement"
```

### 3. Resolution with Payout Processing
For markets requiring immediate payout processing:

```bash
npm run resolve-market-with-payout -- \
  --market-id <MARKET_ID> \
  --winning-outcome <OUTCOME_NAME> \
  --resolution-source <SOURCE>
```

## Payout Processing

1. **Market Resolution**
   - Market status changes to "resolved"
   - Winning outcome is marked
   - All other outcomes marked as "lost"

2. **Payout Calculation**
   - Each winning share = 1.00 USDC
   - System calculates total payout per winner
   - Developer fee (4%) is already deducted from initial bets

3. **Transaction Processing**
   - System creates payout transactions
   - Transfers USDC to winner wallets
   - Updates transaction records

## Verification Steps

1. Check market status is "resolved"
2. Verify winning outcome is correctly marked
3. Confirm all payouts were processed:
```bash
npm run verify-payouts -- --market-id <MARKET_ID>
```
4. Review audit logs for completion

## Troubleshooting

### Common Issues

1. **Failed Transactions**
   ```bash
   npm run retry-failed-payouts -- --market-id <MARKET_ID>
   ```

2. **Stuck Processing Status**
   ```bash
   npm run force-resolve -- --market-id <MARKET_ID>
   ```

3. **Balance Discrepancies**
   ```bash
   npm run audit-payouts -- --market-id <MARKET_ID>
   ```

### Emergency Procedures

1. **Pause Payouts**
   ```bash
   npm run pause-payouts -- --market-id <MARKET_ID>
   ```

2. **Resume Payouts**
   ```bash
   npm run resume-payouts -- --market-id <MARKET_ID>
   ```

## Support

For technical support or resolution assistance:
1. Open an issue in the repository
2. Contact the dev team in Discord
3. Email support@kingtrademarket.com

## Important Notes

- Never resolve markets before their official end time
- Always verify outcome from multiple official sources
- Keep detailed records of resolution sources
- Monitor the payout process until completion
- Maintain audit trail of all resolution actions