# Event Resolution Guide

This guide outlines the procedures for resolving different types of events (Sports, Politics, Crypto) and processing payouts.

## General Resolution Process

1. Lock the market and related records
2. Update market status to 'resolved'
3. Mark winning/losing outcomes
4. Process winning bets and create payouts
5. Update wallet balances
6. Create audit trail
7. Hide event from UI (automatic when status = 'resolved')

## Command Line Resolution

The easiest way to resolve markets is using the provided scripts:

```bash
# Resolve by title (recommended)
npm run resolve-market-by-title -- --title "Market Title" --winning-outcome "Outcome Name" --resolution-source "Source"

# Example:
npm run resolve-market-by-title -- --title "2025 NCAA Tournament Winner" --winning-outcome "Houston" --resolution-source "Official NCAA results"

# Resolve by ID (alternative)
npm run resolve-market -- --market-id <ID> --winning-outcome "Outcome Name" --resolution-source "Source"
```

## SQL Templates

For more complex scenarios or batch processing, you can use SQL migrations:

### 1. Sports Events

```sql
BEGIN;

-- Lock and resolve market
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '[MARKET_TITLE]'
  AND o.name = '[WINNING_OUTCOME]'
  FOR UPDATE OF m, o
)
-- Process all updates within a single transaction
DO $$ 
DECLARE
  v_market_id uuid;
  v_winning_outcome_id uuid;
  v_total_payouts numeric := 0;
BEGIN
  -- Get locked IDs
  SELECT market_id, outcome_id INTO v_market_id, v_winning_outcome_id
  FROM market_data;

  IF v_market_id IS NULL OR v_winning_outcome_id IS NULL THEN
    RAISE EXCEPTION 'Market or outcome not found';
  END IF;

  -- Mark market as resolved
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now(),
    updated_at = now()
  WHERE id = v_market_id;

  -- Update outcomes
  UPDATE outcomes
  SET status = 'winner', updated_at = now()
  WHERE id = v_winning_outcome_id;

  UPDATE outcomes
  SET status = 'loser', updated_at = now()
  WHERE market_id = v_market_id
  AND id != v_winning_outcome_id;

  -- Process winning bets and create payout transactions atomically
  WITH winning_bets AS (
    SELECT 
      b.id as bet_id,
      b.user_id,
      b.shares as payout_amount
    FROM bets b
    WHERE b.market_id = v_market_id
    AND b.outcome_id = v_winning_outcome_id
    AND b.status = 'active'
    FOR UPDATE OF b
  )
  INSERT INTO transactions (
    user_id,
    type,
    amount,
    status,
    signature
  )
  SELECT
    wb.user_id,
    'payout',
    wb.payout_amount,
    'confirmed',
    'payout_sports_' || wb.bet_id || '_' || extract(epoch from now())
  FROM winning_bets wb
  RETURNING SUM(amount) INTO v_total_payouts;

  -- Update winning bets
  UPDATE bets
  SET 
    status = 'won',
    payout_amount = shares,
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id = v_winning_outcome_id
  AND status = 'active';

  -- Update losing bets
  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id != v_winning_outcome_id
  AND status = 'active';

  -- Update wallet balances for winners
  UPDATE wallet_balances wb
  SET 
    usdc_balance = usdc_balance + t.amount,
    updated_at = now()
  FROM transactions t
  WHERE t.user_id = wb.user_id
  AND t.type = 'payout'
  AND t.signature LIKE 'payout_sports_%'
  AND t.created_at > now() - interval '5 minutes';

  -- Log resolution in audit trail
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_RESOLVED',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', '[MARKET_TITLE]',
      'winning_outcome', '[WINNING_OUTCOME]',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', '[RESOLUTION_SOURCE]'
    )
  );

  RAISE NOTICE 'Market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

COMMIT;
```

### 2. Politics Events

```sql
BEGIN;

-- Same structure as sports events, but with politics-specific signature
DO $$ 
DECLARE
  v_market_id uuid;
  v_winning_outcome_id uuid;
BEGIN
  -- Get market and winning outcome IDs with proper locking
  SELECT m.id, o.id INTO v_market_id, v_winning_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '[MARKET_TITLE]'
  AND o.name = '[WINNING_OUTCOME]'
  FOR UPDATE OF m, o;
  
  -- ... Rest of resolution logic ...
  -- Use 'payout_politics_' prefix for transaction signatures
END $$;

COMMIT;
```

### 3. Crypto Events

```sql
BEGIN;

-- Same structure but with additional price verification
DO $$ 
DECLARE
  v_market_id uuid;
  v_winning_outcome_id uuid;
BEGIN
  -- Get market and winning outcome IDs with proper locking
  SELECT m.id, o.id INTO v_market_id, v_winning_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '[MARKET_TITLE]'
  AND o.name = '[WINNING_PRICE_RANGE]'
  FOR UPDATE OF m, o;
  
  -- ... Rest of resolution logic ...
  -- Use 'payout_crypto_' prefix for transaction signatures
END $$;

COMMIT;
```

## Usage Examples

1. Resolve NBA Championship:
```bash
npm run resolve-market-by-title -- \
  --title "NBA Champion 2024-2025" \
  --winning-outcome "Boston Celtics" \
  --resolution-source "Official NBA Championship results"
```

2. Resolve Presidential Election:
```bash
npm run resolve-market-by-title -- \
  --title "Romania Presidential Election Winner" \
  --winning-outcome "Călin Georgescu" \
  --resolution-source "Official election results from Romania"
```

3. Resolve Bitcoin Price:
```bash
npm run resolve-market-by-title -- \
  --title "What price will Bitcoin hit by April 28?" \
  --winning-outcome "$80,000 - $89,999" \
  --resolution-source "CoinMarketCap data"
```

## Important Notes

1. Always use transactions (BEGIN/COMMIT)
2. Always use FOR UPDATE to lock records
3. Process everything atomically
4. Create detailed audit logs
5. Verify payouts after resolution

## Verification

After resolving any event, verify:

1. Market status is 'resolved'
2. Winning outcome is marked
3. Payouts are processed
4. Wallet balances are updated
5. Event is hidden from UI

Use this command to verify:
```bash
npm run verify-resolution -- --title "Market Title"
```

Or use this SQL query:
```sql
SELECT 
  m.id,
  m.title,
  m.status,
  m.resolution_time,
  (
    SELECT jsonb_agg(jsonb_build_object(
      'name', o.name,
      'status', o.status,
      'total_bets', COUNT(b.id),
      'total_payouts', SUM(CASE WHEN b.status = 'won' THEN b.payout_amount ELSE 0 END)
    ))
    FROM outcomes o
    LEFT JOIN bets b ON b.outcome_id = o.id
    WHERE o.market_id = m.id
    GROUP BY o.id, o.name, o.status
  ) as outcomes_summary
FROM markets m
WHERE m.title = '[MARKET_TITLE]';
```

## Troubleshooting

If resolution fails:

1. Check if market exists and is active
2. Verify outcome name is correct (case-sensitive)
3. Ensure no concurrent updates are happening
4. Check for database locks or constraints
5. Review transaction logs for errors

For assistance, contact the database administrator or development team.