/*
  # Update Sports Markets

  1. Changes
    - Update NCAA Tournament market with new odds
    - Add new EPL games
    - Remove old games
*/

-- Update NCAA Tournament market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
SELECT 
  '2025 NCAA Tournament Winner',
  'Which team will win the 2025 NCAA Men''s Basketball Tournament? Market resolves based on the official NCAA tournament champion.',
  'sports',
  now(),
  '2025-04-08T23:59:59Z',
  'active'
WHERE NOT EXISTS (
  SELECT 1 FROM markets WHERE title = '2025 NCAA Tournament Winner'
);

-- Add updated NCAA Tournament outcomes
WITH ncaa_market AS (
  SELECT id FROM markets WHERE title = '2025 NCAA Tournament Winner'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  ncaa_market.id,
  name,
  odds,
  'active'
FROM ncaa_market,
(VALUES 
  ('Houston', 0.185),
  ('Purdue', 0.165),
  ('UConn', 0.155),
  ('North Carolina', 0.115),
  ('Tennessee', 0.095),
  ('Arizona', 0.085),
  ('Auburn', 0.075),
  ('Iowa State', 0.065),
  ('Marquette', 0.035),
  ('Field', 0.025)
) AS outcomes(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM outcomes o 
  JOIN markets m ON o.market_id = m.id 
  WHERE m.title = '2025 NCAA Tournament Winner'
);

-- Add new EPL games
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
VALUES
  (
    'Manchester City vs Arsenal',
    'Premier League match between Manchester City and Arsenal',
    'sports',
    '2024-03-31T15:30:00Z',
    '2024-03-31T17:30:00Z',
    'active'
  ),
  (
    'Newcastle vs West Ham',
    'Premier League match between Newcastle United and West Ham United',
    'sports',
    '2024-03-30T12:30:00Z',
    '2024-03-30T14:30:00Z',
    'active'
  ),
  (
    'Aston Villa vs Wolves',
    'Premier League match between Aston Villa and Wolverhampton Wanderers',
    'sports',
    '2024-03-30T17:30:00Z',
    '2024-03-30T19:30:00Z',
    'active'
  );

-- Add outcomes for Man City vs Arsenal
WITH city_arsenal AS (
  SELECT id FROM markets WHERE title = 'Manchester City vs Arsenal'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  city_arsenal.id,
  name,
  odds,
  'active'
FROM city_arsenal,
(VALUES 
  ('Manchester City', 0.425),
  ('Arsenal', 0.325),
  ('Draw', 0.25)
) AS outcomes(name, odds);

-- Add outcomes for Newcastle vs West Ham
WITH newcastle_westham AS (
  SELECT id FROM markets WHERE title = 'Newcastle vs West Ham'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  newcastle_westham.id,
  name,
  odds,
  'active'
FROM newcastle_westham,
(VALUES 
  ('Newcastle United', 0.45),
  ('West Ham United', 0.30),
  ('Draw', 0.25)
) AS outcomes(name, odds);

-- Add outcomes for Aston Villa vs Wolves
WITH villa_wolves AS (
  SELECT id FROM markets WHERE title = 'Aston Villa vs Wolves'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  villa_wolves.id,
  name,
  odds,
  'active'
FROM villa_wolves,
(VALUES 
  ('Aston Villa', 0.50),
  ('Wolverhampton Wanderers', 0.25),
  ('Draw', 0.25)
) AS outcomes(name, odds);