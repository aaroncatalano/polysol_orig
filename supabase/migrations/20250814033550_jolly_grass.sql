/*
  # Create 2028 Presidential Election Winner Market

  1. New Tables
    - Creates market for 2028 Presidential Election Winner
    - Adds outcomes for major candidates with realistic odds
    - Initializes market volume at $12.5M

  2. Security
    - Uses existing RLS policies on markets and outcomes tables
    - Enables proper betting functionality

  3. Market Details
    - Category: politics
    - End date: November 5, 2028
    - Multiple candidate outcomes with distributed odds
*/

-- Create the 2028 Presidential Election market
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
  '2028 Presidential Election Winner',
  'Who will win the 2028 United States Presidential Election? Market resolves based on the official election results as certified by the Electoral College.',
  'politics',
  now(),
  '2028-11-05T23:59:59Z',
  'active',
  12500000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes for major candidates
WITH election_market AS (
  SELECT id FROM markets WHERE title = '2028 Presidential Election Winner'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  election_market.id,
  name,
  odds,
  'active'
FROM election_market,
(VALUES 
  ('J.D. Vance', 0.28),
  ('Gavin Newsom', 0.15),
  ('Josh Shapiro', 0.12),
  ('Gretchen Whitmer', 0.10),
  ('Ron DeSantis', 0.08),
  ('Vivek Ramaswamy', 0.07),
  ('Alexandria Ocasio-Cortez', 0.06),
  ('Tim Scott', 0.05),
  ('Nikki Haley', 0.04),
  ('Other', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes based on odds
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'J.D. Vance' THEN 3500000
      WHEN o.name = 'Gavin Newsom' THEN 1875000
      WHEN o.name = 'Josh Shapiro' THEN 1500000
      WHEN o.name = 'Gretchen Whitmer' THEN 1250000
      WHEN o.name = 'Ron DeSantis' THEN 1000000
      WHEN o.name = 'Vivek Ramaswamy' THEN 875000
      WHEN o.name = 'Alexandria Ocasio-Cortez' THEN 750000
      WHEN o.name = 'Tim Scott' THEN 625000
      WHEN o.name = 'Nikki Haley' THEN 500000
      WHEN o.name = 'Other' THEN 625000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '2028 Presidential Election Winner'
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
  'initial_volume_2028_election_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0
ON CONFLICT (transaction_hash) DO NOTHING;

-- Add indexes for better performance
CREATE INDEX IF NOT EXISTS idx_2028_election_market 
ON markets (title, category) 
WHERE category = 'politics' AND title = '2028 Presidential Election Winner';

CREATE INDEX IF NOT EXISTS idx_2028_election_outcomes
ON outcomes (market_id, name) 
WHERE market_id IN (SELECT id FROM markets WHERE title = '2028 Presidential Election Winner');

-- Log market creation in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id,
    COUNT(o.id) as outcome_count
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '2028 Presidential Election Winner'
  GROUP BY m.id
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
    'market_title', '2028 Presidential Election Winner',
    'outcome_count', md.outcome_count,
    'total_volume', 12500000,
    'creation_time', now()
  )
FROM market_data md;

-- Verify market creation
SELECT 
  m.id as market_id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  ) ORDER BY o.odds DESC) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = '2028 Presidential Election Winner'
GROUP BY m.id, m.title, m.status, m.volume;