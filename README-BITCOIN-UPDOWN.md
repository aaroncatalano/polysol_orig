# Bitcoin Up/Down Daily Events

This document outlines how to create and manage Bitcoin Up/Down daily events using the provided templates and scripts.

## Overview

The Bitcoin Up/Down daily events are prediction markets where users bet on whether the Bitcoin price will be higher or lower at the end of a specific day compared to the start of that day.

## Creating a New Event

### Using the Command Line

```bash
# Create an event for a specific date
npm run create-bitcoin-updown -- --date "2024-06-01" --up-odds 0.60 --down-odds 0.40

# Create an event with custom initial volumes (in USDC)
npm run create-bitcoin-updown -- --date "2024-06-01" --up-volume 1500000 --down-volume 1000000

# Create tomorrow's event with default settings
npm run create-bitcoin-updown
```

### Using the Template Directly

```typescript
import { createBitcoinUpDownEvent } from './templates/bitcoin-updown-daily';

// Create a new event
const event = await createBitcoinUpDownEvent({
  date: '2024-06-01',
  upOdds: 0.60,
  downOdds: 0.40,
  initialUpVolume: 1500000,
  initialDownVolume: 1000000
});

console.log(`Created event: ${event.title} with ID: ${event.id}`);
```

## Resolving an Event

### Using the Command Line

```bash
# Resolve an event with a specific result
npm run resolve-bitcoin-updown -- --date "2024-06-01" --result "Up"

# Resolve with price information for better audit logs
npm run resolve-bitcoin-updown -- \
  --date "2024-06-01" \
  --result "Up" \
  --start-price 70000 \
  --end-price 72500 \
  --source "CoinGecko API"
```

### Using the Template Directly

```typescript
import { resolveBitcoinUpDownEvent } from './templates/bitcoin-updown-resolve';

// Resolve an event
const resolution = await resolveBitcoinUpDownEvent({
  date: '2024-06-01',
  result: 'Up',
  startPrice: 70000,
  endPrice: 72500,
  resolutionSource: 'CoinGecko API'
});

console.log(`Resolved event: ${resolution.title} with result: ${resolution.result}`);
```

## Automating with Cron Jobs

You can use the provided `bitcoin-updown-cron.sh` script to automate the creation and resolution of events:

```bash
# Make the script executable
chmod +x templates/bitcoin-updown-cron.sh

# Create tomorrow's event
./templates/bitcoin-updown-cron.sh create

# Resolve yesterday's event
./templates/bitcoin-updown-cron.sh resolve
```

### Example Cron Entries

Add these to your crontab to automate the process:

```
# Create tomorrow's Bitcoin Up/Down event at 23:00 UTC
0 23 * * * cd /path/to/project && ./templates/bitcoin-updown-cron.sh create

# Resolve yesterday's Bitcoin Up/Down event at 00:05 UTC
5 0 * * * cd /path/to/project && ./templates/bitcoin-updown-cron.sh resolve
```

## Database Structure

The events use the following database tables:

1. `markets` - Stores the main event information
2. `outcomes` - Stores the possible outcomes (Up/Down)
3. `bets` - Stores user bets on outcomes
4. `transactions` - Stores payout transactions when events are resolved

## Required Files

1. Templates:
   - `templates/bitcoin-updown-daily.ts` - Template for creating events
   - `templates/bitcoin-updown-resolve.ts` - Template for resolving events
   - `templates/bitcoin-updown-cron.sh` - Shell script for cron automation

2. Scripts:
   - `scripts/create-bitcoin-updown-daily.ts` - CLI script for creating events
   - `scripts/resolve-bitcoin-updown-daily.ts` - CLI script for resolving events
   - `scripts/create-bitcoin-updown-june1.ts` - Example script for a specific date

3. Database:
   - The events use the existing database structure with no additional migrations required

## Best Practices

1. **Creating Events**:
   - Create events at least 24 hours in advance
   - Use realistic odds based on recent market trends
   - Set appropriate initial volumes to ensure market liquidity

2. **Resolving Events**:
   - Resolve events promptly after the end time
   - Always include price data for audit purposes
   - Use reliable price sources (e.g., CoinGecko, Coinbase)

3. **Monitoring**:
   - Regularly check event status and volumes
   - Monitor for unusual betting patterns
   - Ensure resolution data is accurate before finalizing

## Troubleshooting

If you encounter issues:

1. **Event Creation Fails**:
   - Check if an event with the same title already exists
   - Verify that odds sum to 1.0
   - Ensure the date is in the correct format (YYYY-MM-DD)

2. **Event Resolution Fails**:
   - Verify the market exists and is active
   - Check that the result is either "Up" or "Down"
   - Ensure the market hasn't already been resolved

3. **Database Issues**:
   - Run `npm run test:db` to test database connectivity
   - Check for any errors in the console output
   - Verify that the market and outcomes exist in the database