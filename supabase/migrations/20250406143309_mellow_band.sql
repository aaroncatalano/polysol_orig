/*
  # Add US Recession 2025 Market

  1. New Market
    - Add US recession prediction market
    - Add Yes/No outcomes with odds
    - Initialize market volume
*/

-- Create US Recession market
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
  'US recession in 2025?',
  'Will there be a US recession in 2025? Market resolves to YES if there are two consecutive quarters of negative real GDP growth in 2025, as reported by the U.S. Bureau of Economic Analysis (BEA). Market resolves to NO if there are not two consecutive quarters of negative real GDP growth in 2025.',
  'politics',
  now(),
  '2025-12-31T23:59:59Z',
  'active',
  2750000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH recession_market AS (
  SELECT id FROM markets WHERE title = 'US recession in 2025?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  recession_market.id,
  name,
  odds,
  'active'
FROM recession_market,
(VALUES 
  ('Yes', 0.42),
  ('No', 0.58)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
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

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_politics_market_title 
ON markets (title, category) 
WHERE category = 'politics';

CREATE INDEX IF NOT EXISTS idx_politics_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

-- Verify market creation
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  SUM(o.odds) as total_odds,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'US recession in 2025?'
GROUP BY m.id, m.title, m.status, m.volume;