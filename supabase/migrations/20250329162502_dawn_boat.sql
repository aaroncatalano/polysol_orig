/*
  # Add Miami Heat vs Philadelphia Game

  1. New Market
    - Add Miami Heat vs Philadelphia 76ers NBA game
    - Set proper odds and initial volume
    - Add indexes for NBA games
*/

-- Create Miami Heat vs Philadelphia game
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
  'Miami Heat vs Philadelphia 76ers',
  'NBA game between Miami Heat and Philadelphia 76ers on March 27, 2025',
  'sports',
  '2025-03-27T19:30:00-04:00',
  '2025-03-27T22:30:00-04:00',
  'active',
  1250000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add game outcomes
WITH heat_sixers AS (
  SELECT id FROM markets WHERE title = 'Miami Heat vs Philadelphia 76ers'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  heat_sixers.id,
  name,
  odds,
  'active'
FROM heat_sixers,
(VALUES 
  ('Miami Heat', 0.75),
  ('Philadelphia 76ers', 0.25)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Miami Heat' THEN 937500
      WHEN o.name = 'Philadelphia 76ers' THEN 312500
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Miami Heat vs Philadelphia 76ers'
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

-- Add better indexes for NBA games
CREATE INDEX IF NOT EXISTS idx_nba_games_date 
ON markets (end_time) 
WHERE category = 'sports' AND description LIKE 'NBA game%';

CREATE INDEX IF NOT EXISTS idx_nba_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE 'NBA game%';