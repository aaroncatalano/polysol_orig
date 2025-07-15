/*
  # Add South Korea Presidential Market

  1. New Market
    - Add Next President of South Korea market
    - Add outcomes with proper odds
    - Initialize market volume
*/

-- Create South Korea Presidential market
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
  'Next president of South Korea',
  'Who will be the next president of South Korea? Market resolves to the winner of the next South Korean presidential election. If no new president is elected by January 1, 2028, this market will resolve to the incumbent.',
  'politics',
  now(),
  '2027-12-31T23:59:59Z',
  'active',
  4500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH korea_market AS (
  SELECT id FROM markets WHERE title = 'Next president of South Korea'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  korea_market.id,
  name,
  odds,
  'active'
FROM korea_market,
(VALUES 
  ('Lee Jae-myung', 0.38),
  ('Han Dong-hoon', 0.32),
  ('Yoo Seung-min', 0.12),
  ('Ahn Cheol-soo', 0.08),
  ('Lee Nak-yon', 0.06),
  ('Other', 0.04)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Lee Jae-myung' THEN 1710000
      WHEN o.name = 'Han Dong-hoon' THEN 1440000
      WHEN o.name = 'Yoo Seung-min' THEN 540000
      WHEN o.name = 'Ahn Cheol-soo' THEN 360000
      WHEN o.name = 'Lee Nak-yon' THEN 270000
      WHEN o.name = 'Other' THEN 180000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Next president of South Korea'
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

-- Ensure Romania Presidential Election is active and visible
UPDATE markets 
SET 
  status = 'active',
  updated_at = now()
WHERE title = 'Romania Presidential Election Winner';

-- Ensure all outcomes for Romania election are active
UPDATE outcomes o
SET status = 'active'
FROM markets m
WHERE o.market_id = m.id
AND m.title = 'Romania Presidential Election Winner';

-- Add better indexes for politics markets
CREATE INDEX IF NOT EXISTS idx_politics_market_title 
ON markets (title, category) 
WHERE category = 'politics';

CREATE INDEX IF NOT EXISTS idx_politics_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';