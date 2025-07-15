-- Create Romania Presidential Election market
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
  'Romania Presidential Election Winner',
  'Who will win the Romanian Presidential Election? Market resolves based on the official election results.',
  'politics',
  now(),
  '2024-11-10T23:59:59Z',
  'active',
  4000000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH romania_market AS (
  SELECT id FROM markets WHERE title = 'Romania Presidential Election Winner'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  romania_market.id,
  name,
  odds,
  'active'
FROM romania_market,
(VALUES 
  ('Călin Georgescu', 0.54),
  ('Nicușor Dan', 0.19),
  ('Crin Antonescu', 0.09),
  ('Victor Ponta', 0.07),
  ('Ilie Bolojan', 0.06),
  ('George Simion', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Călin Georgescu' THEN 2160000
      WHEN o.name = 'Nicușor Dan' THEN 760000
      WHEN o.name = 'Crin Antonescu' THEN 360000
      WHEN o.name = 'Victor Ponta' THEN 280000
      WHEN o.name = 'Ilie Bolojan' THEN 240000
      WHEN o.name = 'George Simion' THEN 200000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Romania Presidential Election Winner'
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

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_politics_market_title 
ON markets (title, category) 
WHERE category = 'politics';

CREATE INDEX IF NOT EXISTS idx_politics_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';