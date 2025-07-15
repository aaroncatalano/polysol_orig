/*
  # Add Premier League Events for August 2024
  
  1. New Markets
    - Liverpool vs AFC Bournemouth (August 15, 2024)
    - Manchester United vs Arsenal (August 17, 2024)
    
  2. Changes
    - Add proper market data and outcomes
    - Initialize market volumes
    - Add proper indexes for EPL lookups
*/

-- Create Liverpool vs AFC Bournemouth market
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
  'Liverpool vs AFC Bournemouth',
  'Premier League match between Liverpool and AFC Bournemouth on August 15, 2024. Liverpool (-1.5) vs Bournemouth (+1.5)',
  'sports',
  '2024-08-15T19:45:00Z',
  '2024-08-15T21:45:00Z',
  'active',
  1500000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  start_time = EXCLUDED.start_time,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes for Liverpool vs Bournemouth
WITH liverpool_bournemouth AS (
  SELECT id FROM markets WHERE title = 'Liverpool vs AFC Bournemouth'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  liverpool_bournemouth.id,
  name,
  odds,
  'active'
FROM liverpool_bournemouth,
(VALUES 
  ('Liverpool (-1.5)', 0.35),
  ('Bournemouth (+1.5)', 0.65)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Create Manchester United vs Arsenal market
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
  'Manchester United vs Arsenal',
  'Premier League match between Manchester United and Arsenal on August 17, 2024',
  'sports',
  '2024-08-17T16:30:00Z',
  '2024-08-17T18:30:00Z',
  'active',
  1800000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  start_time = EXCLUDED.start_time,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes for Manchester United vs Arsenal
WITH man_utd_arsenal AS (
  SELECT id FROM markets WHERE title = 'Manchester United vs Arsenal'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  man_utd_arsenal.id,
  name,
  odds,
  'active'
FROM man_utd_arsenal,
(VALUES 
  ('Manchester United', 0.60),
  ('Arsenal', 0.35),
  ('Draw', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes for Liverpool vs Bournemouth
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Liverpool (-1.5)' THEN 525000
      WHEN o.name = 'Bournemouth (+1.5)' THEN 975000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Liverpool vs AFC Bournemouth'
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
  'initial_volume_liverpool_bournemouth_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0
ON CONFLICT DO NOTHING;

-- Initialize market volumes for Manchester United vs Arsenal
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Manchester United' THEN 1080000
      WHEN o.name = 'Arsenal' THEN 630000
      WHEN o.name = 'Draw' THEN 90000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Manchester United vs Arsenal'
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
  'initial_volume_man_utd_arsenal_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0
ON CONFLICT DO NOTHING;

-- Add better indexes for EPL market lookups
CREATE INDEX IF NOT EXISTS idx_epl_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND (
  title LIKE '%Liverpool%' OR
  title LIKE '%Manchester United%' OR
  title LIKE '%Arsenal%' OR
  title LIKE '%Bournemouth%'
);

-- Log market creation in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id,
    m.title
  FROM markets m
  WHERE m.title IN ('Liverpool vs AFC Bournemouth', 'Manchester United vs Arsenal')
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
    'market_title', md.title,
    'creation_time', now()
  )
FROM market_data md;

-- Verify market creation
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  m.start_time,
  m.end_time,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title IN ('Liverpool vs AFC Bournemouth', 'Manchester United vs Arsenal')
GROUP BY m.id, m.title, m.status, m.volume, m.start_time, m.end_time;