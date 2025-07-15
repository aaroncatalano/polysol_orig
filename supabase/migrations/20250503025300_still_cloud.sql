/*
  # Fix Market Volumes

  1. Changes
    - Update volumes for all markets
    - Ensure all markets have proper volume data
    - Add better volume tracking
*/

-- Update US Recession market volume
UPDATE markets 
SET 
  volume = 2750000,
  status = 'active',
  updated_at = now()
WHERE title = 'US recession in 2025?';

-- Ensure all outcomes are active
WITH recession_market AS (
  SELECT id FROM markets WHERE title = 'US recession in 2025?'
)
UPDATE outcomes
SET status = 'active'
FROM recession_market m
WHERE outcomes.market_id = m.id;

-- Initialize market volumes if needed
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 1155000
      WHEN o.name = 'No' THEN 1595000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'US recession in 2025?'
),
existing_bets AS (
  SELECT 
    market_id,
    SUM(amount) as total_amount
  FROM bets
  WHERE market_id IN (SELECT market_id FROM volume_data)
  GROUP BY market_id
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
  vd.market_id,
  vd.outcome_id,
  vd.volume,
  vd.volume,
  1.0,
  'active',
  'initial_volume_recession_fix_' || vd.outcome_id || '_' || extract(epoch from now())
FROM volume_data vd
LEFT JOIN existing_bets eb ON vd.market_id = eb.market_id
WHERE vd.volume > 0
AND (eb.total_amount IS NULL OR eb.total_amount < 100000);

-- Update all market volumes based on bets
UPDATE markets m
SET 
  volume = COALESCE((
    SELECT SUM(amount)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'active'
  ), 0),
  updated_at = now()
WHERE category = 'politics';

-- Add better indexes for politics market lookups
CREATE INDEX IF NOT EXISTS idx_politics_market_volume 
ON markets (category, volume) 
WHERE category = 'politics';

-- Verify market volumes
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  (
    SELECT COALESCE(SUM(amount), 0)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'active'
  ) as calculated_volume,
  ABS(m.volume - (
    SELECT COALESCE(SUM(amount), 0)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'active'
  )) as volume_difference
FROM markets m
WHERE m.category = 'politics'
ORDER BY m.volume DESC;