/*
  # Add Champions League Winner 2025 Market

  1. New Market
    - Champions League Winner 2025
    - Multiple team outcomes with odds
    - Initial volume setup
*/

-- Create Champions League Winner market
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
  'Champions League Winner 2025',
  'Which team will win the 2024-25 UEFA Champions League? Market resolves based on the winner of the final match.',
  'sports',
  now(),
  '2025-06-01T23:59:59Z',
  'active',
  7500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Champions League outcomes
WITH cl_market AS (
  SELECT id FROM markets WHERE title = 'Champions League Winner 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  cl_market.id,
  name,
  odds,
  'active'
FROM cl_market,
(VALUES 
  ('Manchester City', 0.25),
  ('Real Madrid', 0.20),
  ('Bayern Munich', 0.15),
  ('PSG', 0.10),
  ('Arsenal', 0.08),
  ('Barcelona', 0.07),
  ('Inter Milan', 0.05),
  ('Atletico Madrid', 0.04),
  ('Borussia Dortmund', 0.03),
  ('Other', 0.03)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Manchester City' THEN 2000000
      WHEN o.name = 'Real Madrid' THEN 1500000
      WHEN o.name = 'Bayern Munich' THEN 1250000
      WHEN o.name = 'PSG' THEN 1000000
      WHEN o.name = 'Arsenal' THEN 750000
      WHEN o.name = 'Barcelona' THEN 500000
      WHEN o.name = 'Inter Milan' THEN 250000
      WHEN o.name = 'Atletico Madrid' THEN 150000
      WHEN o.name = 'Borussia Dortmund' THEN 50000
      WHEN o.name = 'Other' THEN 50000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Champions League Winner 2025'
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
  'initial_volume_' || vd.outcome_id
FROM volume_data vd
WHERE vd.volume > 0;

-- Add better indexes for Champions League market
CREATE INDEX IF NOT EXISTS idx_cl_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_cl_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND title LIKE '%Champions League%';