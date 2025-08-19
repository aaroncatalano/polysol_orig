# Bitcoin Daily Automation System

## Overview
The Bitcoin Daily Automation System automatically creates and resolves daily Bitcoin Up/Down prediction markets. Users bet on whether Bitcoin's price will be higher or lower at the end of each day compared to the start.

## How It Works

### 1. Daily Event Creation
- **When**: Every day at 12:02 AM EST (5:02 AM UTC)
- **What**: Creates tomorrow's "Bitcoin up on [date]?" market
- **Default Odds**: Up 40% / Down 60%
- **Initial Volume**: $2.75M (distributed based on odds)

### 2. Daily Event Resolution
- **When**: Every day at 12:05 AM EST (5:05 AM UTC)
- **What**: Resolves yesterday's Bitcoin market
- **Data Source**: CoinGecko API for price data
- **Payouts**: Automatic distribution to winners

### 3. Fee Collection
- **Rate**: 4% of all bet amounts
- **Recipient**: Developer wallet `A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ`
- **Timing**: Collected when markets are resolved

## Manual Commands

### Create Events

```bash
# Create tomorrow's Bitcoin event with default odds
npm run create-bitcoin-simple

# Create event for specific date with custom odds
npm run automation-manager -- --action create --date 2025-08-20 --up-odds 0.45 --down-odds 0.55

# Create using TypeScript version (if working)
npm run create-daily-bitcoin
```

### Check Status

```bash
# Check automation status (JavaScript version)
npm run automation-status-simple

# Check status with TypeScript version
npm run automation-status

# Verify specific market exists
npm run verify-bitcoin-daily -- --date 2025-08-20
```

### Resolve Events

```bash
# Resolve yesterday's event automatically
npm run resolve-daily-bitcoin

# Resolve specific date with manual result
npm run automation-manager -- --action resolve --date 2025-08-19 --result Yes

# Resolve with price data
npm run resolve-bitcoin-daily -- --date 2025-08-19 --result Yes --start-price 65000 --end-price 67500
```

## Verification Commands

### Check Event Payouts

```bash
# Verify payouts for a specific market
node -e "
import { createClient } from '@supabase/supabase-js';
const supabase = createClient(process.env.VITE_SUPABASE_URL, process.env.VITE_SUPABASE_ANON_KEY);

async function verifyPayouts() {
  const marketTitle = 'Bitcoin up on August 19, 2025?';
  
  const { data: market } = await supabase
    .from('markets')
    .select(\`
      id,
      title,
      status,
      resolution_time,
      outcomes (
        id,
        name,
        status
      )
    \`)
    .eq('title', marketTitle)
    .single();
    
  if (!market) {
    console.log('Market not found:', marketTitle);
    return;
  }
  
  console.log('Market Status:', market.status);
  console.log('Resolution Time:', market.resolution_time);
  
  const winningOutcome = market.outcomes.find(o => o.status === 'winner');
  console.log('Winning Outcome:', winningOutcome?.name || 'None');
  
  // Get payout transactions
  const { data: payouts } = await supabase
    .from('transactions')
    .select('user_id, amount, status, created_at')
    .eq('type', 'payout')
    .like('signature', \`%\${market.id}%\`);
    
  console.log('Total Payouts:', payouts?.length || 0);
  console.log('Total Payout Amount:', payouts?.reduce((sum, p) => sum + p.amount, 0) || 0);
}

verifyPayouts().catch(console.error);
"
```

### Check Developer Fees

```bash
# Check developer fees for a specific market
node -e "
import { createClient } from '@supabase/supabase-js';
const supabase = createClient(process.env.VITE_SUPABASE_URL, process.env.VITE_SUPABASE_ANON_KEY);

async function checkDevFees() {
  const marketTitle = 'Bitcoin up on August 19, 2025?';
  
  // Get market ID
  const { data: market } = await supabase
    .from('markets')
    .select('id, title')
    .eq('title', marketTitle)
    .single();
    
  if (!market) {
    console.log('Market not found:', marketTitle);
    return;
  }
  
  // Get all bets for this market
  const { data: bets } = await supabase
    .from('bets')
    .select('amount, status')
    .eq('market_id', market.id);
    
  const totalBetAmount = bets?.reduce((sum, bet) => sum + bet.amount, 0) || 0;
  const expectedDevFee = totalBetAmount * 0.04;
  
  // Get actual developer fee transactions
  const { data: devFees } = await supabase
    .from('transactions')
    .select('amount, status, created_at')
    .eq('type', 'developer_fee')
    .like('signature', \`%\${market.id}%\`);
    
  const actualDevFee = devFees?.reduce((sum, fee) => sum + fee.amount, 0) || 0;
  
  console.log('=== DEVELOPER FEE ANALYSIS ===');
  console.log('Market:', marketTitle);
  console.log('Total Bet Amount:', totalBetAmount);
  console.log('Expected Dev Fee (4%):', expectedDevFee);
  console.log('Actual Dev Fee Collected:', actualDevFee);
  console.log('Fee Transactions:', devFees?.length || 0);
  console.log('Developer Wallet:', 'A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ');
}

checkDevFees().catch(console.error);
"
```

### Check All Developer Fees

```bash
# Check total developer fees across all markets
node -e "
import { createClient } from '@supabase/supabase-js';
const supabase = createClient(process.env.VITE_SUPABASE_URL, process.env.VITE_SUPABASE_ANON_KEY);

async function checkAllDevFees() {
  const { data: devFees } = await supabase
    .from('transactions')
    .select('amount, created_at, signature')
    .eq('type', 'developer_fee')
    .order('created_at', { ascending: false });
    
  const totalFees = devFees?.reduce((sum, fee) => sum + fee.amount, 0) || 0;
  
  console.log('=== ALL DEVELOPER FEES ===');
  console.log('Total Fee Transactions:', devFees?.length || 0);
  console.log('Total Fees Collected:', totalFees, 'USDC');
  console.log('Developer Wallet:', 'A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ');
  
  if (devFees && devFees.length > 0) {
    console.log('\\nRecent Fee Collections:');
    devFees.slice(0, 5).forEach(fee => {
      console.log(\`- \${fee.amount} USDC on \${new Date(fee.created_at).toLocaleDateString()}\`);
    });
  }
}

checkAllDevFees().catch(console.error);
"
```

## Automation Schedule

### EST Times (Eastern Standard Time)
- **12:02 AM EST**: Create tomorrow's Bitcoin event
- **12:05 AM EST**: Resolve yesterday's Bitcoin event
- **12:06 AM EST**: Process payouts and developer fees

### UTC Times (Coordinated Universal Time)
- **5:02 AM UTC**: Create tomorrow's Bitcoin event
- **5:05 AM UTC**: Resolve yesterday's Bitcoin event
- **5:06 AM UTC**: Process payouts and developer fees

## Market Structure

### Event Format
- **Title**: "Bitcoin up on [Month Day, Year]?"
- **Description**: Price comparison between start (00:00:00 UTC) and end (23:59:59 UTC) of the day
- **Outcomes**: "Yes" (price goes up) / "No" (price goes down)
- **Resolution**: Based on CoinGecko API price data

### Volume Distribution
- **Total Volume**: $2.75M
- **Yes Volume**: $1.1M (40%)
- **No Volume**: $1.65M (60%)

## Troubleshooting

### Common Issues

1. **Market Already Exists**
   ```bash
   # Check if market exists
   npm run verify-bitcoin-daily -- --date 2025-08-20
   ```

2. **RLS Policy Violations**
   ```bash
   # Use service role key for admin operations
   # Scripts automatically use SUPABASE_SERVICE_ROLE_KEY
   ```

3. **Price Data Fetch Failures**
   ```bash
   # Manually resolve with price data
   npm run resolve-bitcoin-daily -- --date 2025-08-19 --result Yes --start-price 65000 --end-price 67500
   ```

4. **Missing Payouts**
   ```bash
   # Check payout status
   node -e "/* verification script above */"
   ```

## Database Tables Used

- **markets**: Main event information
- **outcomes**: Yes/No options for each event
- **bets**: User bets on outcomes
- **transactions**: Payouts and developer fees
- **automation_logs**: Automation execution logs
- **audit_logs**: Market creation and resolution logs

## Developer Wallet

**Address**: `A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ`
**Fee Rate**: 4% of all bet amounts
**Collection**: Automatic on market resolution

## Support

For issues with the automation system:
1. Check the automation logs in the admin dashboard
2. Verify database connectivity with `npm run test:db`
3. Run manual status check with `npm run automation-status-simple`
4. Contact the development team for assistance