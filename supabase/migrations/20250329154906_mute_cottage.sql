-- Create Trump Pardon market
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
  'Will Trump pardon by July 1st 2025?',
  'Will Donald Trump issue a pardon to himself or any of his family members by July 1st, 2025? Market resolves to YES if Trump issues a presidential pardon to himself or any of his family members by July 1st, 2025.',
  'politics',
  now(),
  '2025-07-01T23:59:59Z',
  'active',
  1500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Trump Pardon outcomes
WITH pardon_market AS (
  SELECT id FROM markets WHERE title = 'Will Trump pardon by July 1st 2025?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  pardon_market.id,
  name,
  odds,
  'active'
FROM pardon_market,
(VALUES 
  ('Yes', 0.65),
  ('No', 0.35)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 975000
      WHEN o.name = 'No' THEN 525000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Will Trump pardon by July 1st 2025?'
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