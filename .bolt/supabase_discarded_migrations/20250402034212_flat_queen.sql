-- Create Purdue vs NC State market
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
  'Purdue vs NC State - Final Four',
  'NCAA Tournament Final Four game between Purdue and NC State. Market resolves based on the winner of the game.',
  'sports',
  '2024-04-06T23:49:00Z',
  '2024-04-07T02:49:00Z',
  'active',
  1250000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes for Purdue vs NC State
WITH purdue_ncstate AS (
  SELECT id FROM markets WHERE title = 'Purdue vs NC State - Final Four'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  purdue_ncstate.id,
  name,
  odds,
  'active'
FROM purdue_ncstate,
(VALUES 
  ('Purdue', 0.82),
  ('NC State', 0.18)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create Alabama vs UConn market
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
  'Alabama vs UConn - Final Four',
  'NCAA Tournament Final Four game between Alabama and UConn. Market resolves based on the winner of the game.',
  'sports',
  '2024-04-06T21:09:00Z',
  '2024-04-07T00:09:00Z',
  'active',
  1500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes for Alabama vs UConn
WITH alabama_uconn AS (
  SELECT id FROM markets WHERE title = 'Alabama vs UConn - Final Four'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  alabama_uconn.id,
  name,
  odds,
  'active'
FROM alabama_uconn,
(VALUES 
  ('Alabama', 0.25),
  ('UConn', 0.75)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize volumes for both games
WITH volume_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id,
    CASE m.title
      WHEN 'Purdue vs NC State - Final Four' THEN
        CASE o.name
          WHEN 'Purdue' THEN 1025000
          WHEN 'NC State' THEN 225000
          ELSE 0
        END
      WHEN 'Alabama vs UConn - Final Four' THEN
        CASE o.name
          WHEN 'Alabama' THEN 375000
          WHEN 'UConn' THEN 1125000
          ELSE 0
        END
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title IN (
    'Purdue vs NC State - Final Four',
    'Alabama vs UConn - Final Four'
  )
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
  'initial_volume_' || outcome_id
FROM volume_data
WHERE volume > 0;

-- Add better indexes for NCAA games
CREATE INDEX IF NOT EXISTS idx_ncaa_games_date 
ON markets (end_time) 
WHERE category = 'sports' AND description LIKE '%NCAA Tournament%';

CREATE INDEX IF NOT EXISTS idx_ncaa_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE '%NCAA Tournament%';