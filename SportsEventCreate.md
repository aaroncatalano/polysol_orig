# Creating a New Sports Event

## Overview
This guide outlines the steps to create a new sports event market, including database setup and GUI integration.

## 1. Create Market and Outcomes

```sql
-- Create the market
WITH new_market AS (
  INSERT INTO markets (
    title,
    description,
    category,
    start_time,
    end_time,
    status
  )
  VALUES (
    'Miami Heat vs Philadelphia 76ers',
    'NBA game between Miami Heat and Philadelphia 76ers',
    'sports',
    '2024-03-27T19:30:00-04:00',
    '2024-03-27T22:30:00-04:00',
    'active'
  )
  RETURNING id
)
-- Add outcomes
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  new_market.id,
  name,
  odds,
  'active'
FROM new_market,
(VALUES 
  ('Miami Heat', 0.75),
  ('Philadelphia 76ers', 0.25)
) AS outcomes(name, odds);
```

## 2. Initialize Volume

```sql
-- Initialize volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id,
    CASE o.name
      WHEN 'Miami Heat' THEN 937500
      WHEN 'Philadelphia 76ers' THEN 312500
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Miami Heat vs Philadelphia 76ers'
)
INSERT INTO bets (
  market_id,
  outcome_id,
  amount,
  shares,
  entry_price,
  status,
  transaction_hash
)
SELECT
  market_id,
  outcome_id,
  volume,
  volume,
  1.0,
  'active',
  'initial_volume_' || outcome_id
FROM volume_data
WHERE volume > 0;
```

## 3. Add to HomePage

```tsx
// In src/pages/HomePage.tsx
<Link 
  to={`/game/${marketId}`}
  className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
>
  <div className="flex justify-between items-center mb-1">
    <span className="font-medium">Miami Heat vs Philadelphia 76ers</span>
    <span className="text-blue-500 text-sm">
      {formatVolume(marketVolumes['Miami Heat vs Philadelphia 76ers'] || 1250000)}
    </span>
  </div>
  <div className="text-sm text-gray-400">Heat favored at 75%</div>
</Link>
```

## 4. CLI Commands

```bash
# Create market
npm run create-market -- \
  --title "Miami Heat vs Philadelphia 76ers" \
  --description "NBA game between Miami Heat and Philadelphia 76ers" \
  --category sports \
  --start-time "2024-03-27T19:30:00-04:00" \
  --end-time "2024-03-27T22:30:00-04:00" \
  --outcomes '[{"name":"Miami Heat","odds":0.75},{"name":"Philadelphia 76ers","odds":0.25}]'

# Verify market
npm run verify-events
```

## Important Notes

1. Market Status
   - Set status='active' for immediate display
   - Market appears in UI after creation

2. Volume Display
   - Volume updates automatically
   - GUI shows formatted volume
   - Updates in real-time with bets

3. Navigation
   - Event appears in sports list
   - Links to dedicated game page
   - Updates homepage featured events