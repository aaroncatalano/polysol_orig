/*
  # Add Bitcoin Up on June 21, 2025 Market

  1. New Market
    - Add Bitcoin Up on June 21, 2025 market
    - Add Yes/No outcomes with 70%/30% odds
    - Initialize market volume
    - Add proper indexes for market lookups
*/

-- Create Bitcoin Up on June 21, 2025 market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status,
  volume
)
VALUES (
  'Bitcoin up on June 21 2025?',
  'Will Bitcoin price be higher at the end of June 21, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
  'crypto',
  now(),
  '2025-06-21T15:59:59-04:00', -- 11:59 AM EST on June 21, 2025
  'active',
  2750000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin up on June 21 2025?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  btc_market.id,
  name,
  odds,
  'active'
FROM btc_market,
(VALUES 
  ('Yes', 0.70),
  ('No', 0.30)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 1925000
      WHEN o.name = 'No' THEN 825000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin up on June 21 2025?'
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
  'initial_volume_btc_up_june21_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_direction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Price Direction%';

-- Add better indexes for outcome lookups
CREATE INDEX IF NOT EXISTS idx_btc_direction_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Log market creation in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id
  FROM markets m
  WHERE m.title = 'Bitcoin up on June 21 2025?'
)
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_CREATION',
  'markets',
  md.market_id,
  jsonb_build_object(
    'market_title', 'Bitcoin up on June 21 2025?',
    'outcomes', array['Yes', 'No'],
    'odds', array[0.70, 0.30],
    'creation_time', now()
  )
FROM market_data md;

-- Verify market creation
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  m.end_time,
  COUNT(o.id) as outcome_count,
  SUM(o.odds) as total_odds,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Bitcoin up on June 21 2025?'
GROUP BY m.id, m.title, m.status, m.volume, m.end_time;