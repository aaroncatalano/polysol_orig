/*
  # Add Super Bowl LX Winner Market

  1. New Market
    - Add Super Bowl LX Winner market
    - Add team outcomes with proper odds
    - Initialize market volume
    - Add proper indexes for NFL lookups
*/

-- Create Super Bowl LX Winner market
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
  'Super Bowl LX Winner',
  'Which team will win Super Bowl LX in February 2026? Market resolves based on the official NFL Super Bowl LX champion.',
  'sports',
  now(),
  '2026-02-08T23:59:59Z',
  'active',
  6500000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH sb_market AS (
  SELECT id FROM markets WHERE title = 'Super Bowl LX Winner'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  sb_market.id,
  name,
  odds,
  'active'
FROM sb_market,
(VALUES 
  ('Kansas City Chiefs', 0.18),
  ('San Francisco 49ers', 0.15),
  ('Baltimore Ravens', 0.12),
  ('Buffalo Bills', 0.10),
  ('Detroit Lions', 0.08),
  ('Philadelphia Eagles', 0.07),
  ('Dallas Cowboys', 0.06),
  ('Cincinnati Bengals', 0.05),
  ('Green Bay Packers', 0.04),
  ('Houston Texans', 0.04),
  ('Miami Dolphins', 0.03),
  ('Los Angeles Rams', 0.03),
  ('New York Jets', 0.02),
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
      WHEN o.name = 'Kansas City Chiefs' THEN 1170000
      WHEN o.name = 'San Francisco 49ers' THEN 975000
      WHEN o.name = 'Baltimore Ravens' THEN 780000
      WHEN o.name = 'Buffalo Bills' THEN 650000
      WHEN o.name = 'Detroit Lions' THEN 520000
      WHEN o.name = 'Philadelphia Eagles' THEN 455000
      WHEN o.name = 'Dallas Cowboys' THEN 390000
      WHEN o.name = 'Cincinnati Bengals' THEN 325000
      WHEN o.name = 'Green Bay Packers' THEN 260000
      WHEN o.name = 'Houston Texans' THEN 260000
      WHEN o.name = 'Miami Dolphins' THEN 195000
      WHEN o.name = 'Los Angeles Rams' THEN 195000
      WHEN o.name = 'New York Jets' THEN 130000
      WHEN o.name = 'Other' THEN 195000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Super Bowl LX Winner'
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
  'initial_volume_super_bowl_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Add better indexes for NFL market lookups
CREATE INDEX IF NOT EXISTS idx_nfl_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND title LIKE '%Super Bowl%';

CREATE INDEX IF NOT EXISTS idx_nfl_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Kansas City Chiefs', 'San Francisco 49ers', 'Baltimore Ravens');

-- Verify market creation
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Super Bowl LX Winner'
GROUP BY m.id, m.title, m.status, m.volume;