/*
  # Add NBA Champions Market

  1. New Market
    - Add NBA Champions 2024-2025 market
    - Add outcomes with proper odds
    - Set initial volumes
*/

-- Create NBA Champions market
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
  'NBA Champion 2024-2025',
  'Which team will win the 2024-25 NBA Championship? Market resolves based on the official NBA championship winner.',
  'sports',
  now(),
  '2025-06-30T23:59:59Z',
  'active',
  5200000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes
WITH nba_market AS (
  SELECT id FROM markets WHERE title = 'NBA Champion 2024-2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nba_market.id,
  name,
  odds,
  'active'
FROM nba_market,
(VALUES 
  ('Boston Celtics', 0.25),
  ('Denver Nuggets', 0.20),
  ('Milwaukee Bucks', 0.15),
  ('Los Angeles Clippers', 0.12),
  ('Phoenix Suns', 0.10),
  ('Philadelphia 76ers', 0.08),
  ('Cleveland Cavaliers', 0.05),
  ('Other', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Boston Celtics' THEN 1300000
      WHEN o.name = 'Denver Nuggets' THEN 1040000
      WHEN o.name = 'Milwaukee Bucks' THEN 780000
      WHEN o.name = 'Los Angeles Clippers' THEN 624000
      WHEN o.name = 'Phoenix Suns' THEN 520000
      WHEN o.name = 'Philadelphia 76ers' THEN 416000
      WHEN o.name = 'Cleveland Cavaliers' THEN 260000
      WHEN o.name = 'Other' THEN 260000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'NBA Champion 2024-2025'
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

-- Add better indexes for NBA markets
CREATE INDEX IF NOT EXISTS idx_nba_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND title LIKE '%NBA%';

CREATE INDEX IF NOT EXISTS idx_nba_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';