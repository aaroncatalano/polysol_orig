/*
  # Add Canadian PM Election Market

  1. New Market
    - Add Canadian PM Election 2025 market
    - Add outcomes with odds based on current data
    - Set end date to April 28, 2025
*/

-- Create Canadian PM market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
SELECT 
  'Next Prime Minister of Canada',
  'Who will be the Prime Minister of Canada after the next federal election? Market resolves based on the individual who is sworn in as Prime Minister following the election.',
  'politics',
  now(),
  '2025-04-28T23:59:59Z',
  'active'
WHERE NOT EXISTS (
  SELECT 1 FROM markets WHERE title = 'Next Prime Minister of Canada'
);

-- Add outcomes with current odds
WITH pm_market AS (
  SELECT id FROM markets WHERE title = 'Next Prime Minister of Canada'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  pm_market.id,
  name,
  odds,
  'active'
FROM pm_market,
(VALUES 
  ('Pierre Poilievre', 0.71),
  ('Mark Carney', 0.15),
  ('Chrystia Freeland', 0.08),
  ('Justin Trudeau', 0.05),
  ('Jagmeet Singh', 0.01)
) AS outcomes(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM outcomes o 
  JOIN markets m ON o.market_id = m.id 
  WHERE m.title = 'Next Prime Minister of Canada'
);