-- Create Fed Decision market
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
  'Fed decision in May 2025?',
  'Will the Federal Reserve raise rates at the May 2025 FOMC meeting? Market resolves to YES if the Federal Reserve raises the federal funds rate target range at the May 2025 FOMC meeting. Market resolves to NO if the Federal Reserve maintains or cuts rates.',
  'politics',
  now(),
  '2025-05-01T18:00:00Z',
  'active',
  2100000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH fed_market AS (
  SELECT id FROM markets WHERE title = 'Fed decision in May 2025?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  fed_market.id,
  name,
  odds,
  'active'
FROM fed_market,
(VALUES 
  ('Yes', 0.22),
  ('No', 0.78)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 462000
      WHEN o.name = 'No' THEN 1638000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Fed decision in May 2025?'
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