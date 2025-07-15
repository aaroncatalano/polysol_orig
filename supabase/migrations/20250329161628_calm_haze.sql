-- Create Canadian PM Election market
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
  'Next Prime Minister of Canada',
  'Who will be the Prime Minister of Canada after the next federal election? Market resolves based on the individual who is sworn in as Prime Minister following the election.',
  'politics',
  now(),
  '2025-04-28T23:59:59Z',
  'active',
  8000000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Canadian PM outcomes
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
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Pierre Poilievre' THEN 5680000
      WHEN o.name = 'Mark Carney' THEN 1200000
      WHEN o.name = 'Chrystia Freeland' THEN 640000
      WHEN o.name = 'Justin Trudeau' THEN 400000
      WHEN o.name = 'Jagmeet Singh' THEN 80000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Next Prime Minister of Canada'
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