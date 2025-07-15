/*
  # Add NBA Games for March 27, 2025
  
  1. New Markets
    - Spurs vs Cavaliers
    - Hawks vs Heat  
    - Lakers vs Bulls
*/

-- Create Spurs vs Cavaliers game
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
  'San Antonio Spurs vs Cleveland Cavaliers',
  'NBA game between San Antonio Spurs and Cleveland Cavaliers on March 27, 2025',
  'sports',
  '2025-03-27T19:00:00-04:00',
  '2025-03-27T22:00:00-04:00',
  'active',
  650.87
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  start_time = EXCLUDED.start_time,
  end_time = EXCLUDED.end_time,
  volume = EXCLUDED.volume;

-- Add Spurs vs Cavaliers outcomes
WITH spurs_cavs AS (
  SELECT id FROM markets WHERE title = 'San Antonio Spurs vs Cleveland Cavaliers'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  spurs_cavs.id,
  name,
  odds,
  'active'
FROM spurs_cavs,
(VALUES 
  ('San Antonio Spurs', 0.35),
  ('Cleveland Cavaliers', 0.65)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create Hawks vs Heat game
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
  'Atlanta Hawks vs Miami Heat',
  'NBA game between Atlanta Hawks and Miami Heat on March 27, 2025',
  'sports',
  '2025-03-27T19:30:00-04:00',
  '2025-03-27T22:30:00-04:00',
  'active',
  90.68
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  start_time = EXCLUDED.start_time,
  end_time = EXCLUDED.end_time,
  volume = EXCLUDED.volume;

-- Add Hawks vs Heat outcomes
WITH hawks_heat AS (
  SELECT id FROM markets WHERE title = 'Atlanta Hawks vs Miami Heat'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  hawks_heat.id,
  name,
  odds,
  'active'
FROM hawks_heat,
(VALUES 
  ('Atlanta Hawks', 0.48),
  ('Miami Heat', 0.52)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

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
  891.11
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

-- Add better indexes for NBA games
CREATE INDEX IF NOT EXISTS idx_nba_games_date 
ON markets (end_time) 
WHERE category = 'sports' AND description LIKE 'NBA game%';

CREATE INDEX IF NOT EXISTS idx_nba_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE 'NBA game%';

-- Add function to verify NBA games
CREATE OR REPLACE FUNCTION verify_nba_games()
RETURNS TABLE (
  game_title text,
  start_time timestamptz,
  end_time timestamptz,
  volume numeric,
  outcomes_count bigint,
  total_odds numeric
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    m.title,
    m.start_time,
    m.end_time,
    m.volume,
    COUNT(o.id) as outcomes_count,
    SUM(o.odds) as total_odds
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.category = 'sports'
  AND m.description LIKE 'NBA game%'
  AND m.status = 'active'
  GROUP BY m.id, m.title, m.start_time, m.end_time, m.volume
  ORDER BY m.start_time;
END;
$$ LANGUAGE plpgsql;

-- Verify the updates
SELECT * FROM verify_nba_games();