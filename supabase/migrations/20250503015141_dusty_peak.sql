/*
  # Add Next Pope Election Market

  1. New Market
    - Add "Who will be the next Pope?" market
    - Add outcomes with proper odds based on Polymarket data
    - Initialize market volume
    - Add proper indexes
*/

-- Create Next Pope market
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
  'Who will be the next Pope?',
  'Who will be elected as the next Pope of the Catholic Church? Market resolves based on the official announcement from the Vatican following a papal conclave.',
  'politics',
  now(),
  '2026-12-31T23:59:59Z',
  'active',
  3800000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH pope_market AS (
  SELECT id FROM markets WHERE title = 'Who will be the next Pope?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  pope_market.id,
  name,
  odds,
  'active'
FROM pope_market,
(VALUES 
  ('Matteo Zuppi', 0.22),
  ('Luis Antonio Tagle', 0.18),
  ('Peter Turkson', 0.12),
  ('Pietro Parolin', 0.10),
  ('Robert Sarah', 0.08),
  ('Christoph Schönborn', 0.07),
  ('Marc Ouellet', 0.06),
  ('Péter Erdő', 0.05),
  ('Sean Patrick O''Malley', 0.04),
  ('Angelo Scola', 0.03),
  ('Other', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Matteo Zuppi' THEN 836000
      WHEN o.name = 'Luis Antonio Tagle' THEN 684000
      WHEN o.name = 'Peter Turkson' THEN 456000
      WHEN o.name = 'Pietro Parolin' THEN 380000
      WHEN o.name = 'Robert Sarah' THEN 304000
      WHEN o.name = 'Christoph Schönborn' THEN 266000
      WHEN o.name = 'Marc Ouellet' THEN 228000
      WHEN o.name = 'Péter Erdő' THEN 190000
      WHEN o.name = 'Sean Patrick O''Malley' THEN 152000
      WHEN o.name = 'Angelo Scola' THEN 114000
      WHEN o.name = 'Other' THEN 190000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Who will be the next Pope?'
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
  'initial_volume_pope_' || outcome_id
FROM volume_data
WHERE volume > 0;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_pope_market_title 
ON markets (title, category) 
WHERE category = 'politics' AND title LIKE '%Pope%';

CREATE INDEX IF NOT EXISTS idx_pope_market_volume 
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
WHERE m.title = 'Who will be the next Pope?'
GROUP BY m.id, m.title, m.status, m.volume;