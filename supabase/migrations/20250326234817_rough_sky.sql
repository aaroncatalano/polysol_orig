-- Fix Spurs vs Cavaliers game
UPDATE markets
SET volume = 650.87
WHERE title = 'San Antonio Spurs vs Cleveland Cavaliers';

-- Create Lakers vs Bulls game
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
  'Los Angeles Lakers vs Chicago Bulls',
  'NBA game between Los Angeles Lakers and Chicago Bulls on March 27, 2025',
  'sports',
  '2025-03-27T20:00:00-04:00',
  '2025-03-27T23:00:00-04:00',
  'active',
  3270
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  start_time = EXCLUDED.start_time,
  end_time = EXCLUDED.end_time,
  volume = EXCLUDED.volume;

-- Add Lakers vs Bulls outcomes
WITH lakers_bulls AS (
  SELECT id FROM markets WHERE title = 'Los Angeles Lakers vs Chicago Bulls'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  lakers_bulls.id,
  name,
  odds,
  'active'
FROM lakers_bulls,
(VALUES 
  ('Los Angeles Lakers', 0.65),
  ('Chicago Bulls', 0.35)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create Grizzlies vs Thunder game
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
  'Memphis Grizzlies vs Oklahoma City Thunder',
  'NBA game between Memphis Grizzlies and Oklahoma City Thunder on March 27, 2025',
  'sports',
  '2025-03-27T20:00:00-04:00',
  '2025-03-27T23:00:00-04:00',
  'active',
  636.50
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  start_time = EXCLUDED.start_time,
  end_time = EXCLUDED.end_time,
  volume = EXCLUDED.volume;

-- Add Grizzlies vs Thunder outcomes
WITH grizzlies_thunder AS (
  SELECT id FROM markets WHERE title = 'Memphis Grizzlies vs Oklahoma City Thunder'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  grizzlies_thunder.id,
  name,
  odds,
  'active'
FROM grizzlies_thunder,
(VALUES 
  ('Memphis Grizzlies', 0.45),
  ('Oklahoma City Thunder', 0.55)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_markets_title_status 
ON markets (title, status);

CREATE INDEX IF NOT EXISTS idx_outcomes_market_name_odds 
ON outcomes (market_id, name, odds);