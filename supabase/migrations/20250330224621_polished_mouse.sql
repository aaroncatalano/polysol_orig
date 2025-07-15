/*
  # Add South Korea Presidential Market

  1. New Market
    - Add "Yoon out as president of South Korea before July?" market
    - Add Yes/No outcomes with proper odds
    - Initialize market volume
    - Add proper indexes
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
  'Yoon out as president of South Korea before July?',
  'Will Yoon Suk-yeol no longer be the president of South Korea before July 1st, 2025? Market resolves to YES if Yoon Suk-yeol is no longer the president of South Korea for any reason (including but not limited to: resignation, impeachment, death, or removal from office) before July 1st, 2025 at 00:00 UTC.',
  'politics',
  now(),
  '2025-06-30T23:59:59Z',
  'active',
  3500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH korea_market AS (
  SELECT id FROM markets WHERE title = 'Yoon out as president of South Korea before July?'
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
  ('Yes', 0.18),
  ('No', 0.82)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 630000
      WHEN o.name = 'No' THEN 2870000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Yoon out as president of South Korea before July?'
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

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_politics_market_title 
ON markets (title, category) 
WHERE category = 'politics';

CREATE INDEX IF NOT EXISTS idx_politics_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

-- Verify market creation
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  SUM(o.odds) as total_odds,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Yoon out as president of South Korea before July?'
GROUP BY m.id, m.title, m.status, m.volume;