/*
  # Add NYC Mayoral Election Market

  1. New Market
    - Add New York City Mayoral Election market
    - Add candidates with proper odds
    - Initialize market volume
    - Add proper indexes for market lookups
*/

-- Create NYC Mayoral Election market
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
  'New York City Mayoral Election',
  'Who will win the New York City Mayoral Election? Market resolves based on the official election results.',
  'politics',
  now(),
  '2025-11-04T23:59:59Z',
  'active',
  3500000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH nyc_market AS (
  SELECT id FROM markets WHERE title = 'New York City Mayoral Election'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nyc_market.id,
  name,
  odds,
  'active'
FROM nyc_market,
(VALUES 
  ('Eric Adams', 0.42),
  ('Jumaane Williams', 0.28),
  ('Jessica Ramos', 0.15),
  ('Brad Lander', 0.08),
  ('Mark Levine', 0.04),
  ('Other', 0.03)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Eric Adams' THEN 1470000
      WHEN o.name = 'Jumaane Williams' THEN 980000
      WHEN o.name = 'Jessica Ramos' THEN 525000
      WHEN o.name = 'Brad Lander' THEN 280000
      WHEN o.name = 'Mark Levine' THEN 140000
      WHEN o.name = 'Other' THEN 105000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'New York City Mayoral Election'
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
  'initial_volume_nyc_mayor_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_nyc_mayor_market 
ON markets (title, category) 
WHERE category = 'politics' AND title LIKE '%New York City%';

-- Log market creation in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id
  FROM markets m
  WHERE m.title = 'New York City Mayoral Election'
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
    'market_title', 'New York City Mayoral Election',
    'outcomes', array['Eric Adams', 'Jumaane Williams', 'Jessica Ramos', 'Brad Lander', 'Mark Levine', 'Other'],
    'odds', array[0.42, 0.28, 0.15, 0.08, 0.04, 0.03],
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
WHERE m.title = 'New York City Mayoral Election'
GROUP BY m.id, m.title, m.status, m.volume, m.end_time;