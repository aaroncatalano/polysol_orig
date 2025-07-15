/*
  # Add MLB Markets
  
  1. New Markets
    - World Series Champion 2025
    - American League Winner 2025
    - National League Winner 2025
    
  2. Changes
    - Add proper market data and outcomes
    - Set initial volumes
*/

-- Create World Series Champion 2025 market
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
  'World Series Champion 2025',
  'Which team will win the 2025 MLB World Series?',
  'sports',
  now(),
  '2025-11-01T23:59:59Z',
  'active',
  5000000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add World Series outcomes
WITH ws_market AS (
  SELECT id FROM markets WHERE title = 'World Series Champion 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  ws_market.id,
  name,
  odds,
  'active'
FROM ws_market,
(VALUES 
  ('Los Angeles Dodgers', 0.24),
  ('Atlanta Braves', 0.11),
  ('New York Yankees', 0.08),
  ('New York Mets', 0.08),
  ('Philadelphia Phillies', 0.07),
  ('Houston Astros', 0.05),
  ('Baltimore Orioles', 0.05),
  ('Boston Red Sox', 0.04),
  ('Seattle Mariners', 0.03),
  ('Arizona Diamondbacks', 0.03),
  ('Texas Rangers', 0.03),
  ('Chicago Cubs', 0.03),
  ('Minnesota Twins', 0.03),
  ('San Diego Padres', 0.03),
  ('Toronto Blue Jays', 0.02),
  ('Cleveland Guardians', 0.02),
  ('Kansas City Royals', 0.02),
  ('Detroit Tigers', 0.02),
  ('Milwaukee Brewers', 0.01),
  ('Tampa Bay Rays', 0.01),
  ('St. Louis Cardinals', 0.01),
  ('Cincinnati Reds', 0.01),
  ('San Francisco Giants', 0.01),
  ('Athletics', 0.01),
  ('Pittsburgh Pirates', 0.01),
  ('Colorado Rockies', 0.01),
  ('Chicago White Sox', 0.01),
  ('Los Angeles Angels', 0.01),
  ('Miami Marlins', 0.01),
  ('Washington Nationals', 0.01)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create American League Winner 2025 market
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
  'American League Winner 2025',
  'Which team will win the American League Championship in 2025?',
  'sports',
  now(),
  '2025-10-20T23:59:59Z',
  'active',
  75000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add American League outcomes
WITH al_market AS (
  SELECT id FROM markets WHERE title = 'American League Winner 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  al_market.id,
  name,
  odds,
  'active'
FROM al_market,
(VALUES 
  ('New York Yankees', 0.21),
  ('Baltimore Orioles', 0.15),
  ('Houston Astros', 0.11),
  ('Boston Red Sox', 0.09),
  ('Texas Rangers', 0.09),
  ('Seattle Mariners', 0.08),
  ('Detroit Tigers', 0.07),
  ('Minnesota Twins', 0.07),
  ('Cleveland Guardians', 0.06),
  ('Kansas City Royals', 0.06),
  ('Tampa Bay Rays', 0.05),
  ('Toronto Blue Jays', 0.04),
  ('Los Angeles Angels', 0.02),
  ('Athletics', 0.01),
  ('Chicago White Sox', 0.01)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create National League Winner 2025 market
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
  'National League Winner 2025',
  'Which team will win the National League Championship in 2025?',
  'sports',
  now(),
  '2025-10-20T23:59:59Z',
  'active',
  125000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add National League outcomes
WITH nl_market AS (
  SELECT id FROM markets WHERE title = 'National League Winner 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nl_market.id,
  name,
  odds,
  'active'
FROM nl_market,
(VALUES 
  ('Los Angeles Dodgers', 0.35),
  ('Atlanta Braves', 0.16),
  ('New York Mets', 0.11),
  ('Philadelphia Phillies', 0.09),
  ('Arizona Diamondbacks', 0.06),
  ('Chicago Cubs', 0.05),
  ('San Diego Padres', 0.05),
  ('Milwaukee Brewers', 0.03),
  ('St. Louis Cardinals', 0.02),
  ('Cincinnati Reds', 0.02),
  ('San Francisco Giants', 0.02),
  ('Pittsburgh Pirates', 0.01),
  ('Colorado Rockies', 0.01),
  ('Miami Marlins', 0.01),
  ('Washington Nationals', 0.01)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;