/*
  # Fix Bitcoin Prediction Market

  1. Changes
    - Ensure Bitcoin prediction market exists
    - Fix volume display
    - Add proper indexes
*/

-- Create Bitcoin Price Prediction market with proper ID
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
  'Will Bitcoin price go over $120K by June 25th?',
  'Will the price of Bitcoin (BTC) exceed $120,000 at any point before June 25th, 2025? Market resolves to YES if the price on any major exchange exceeds $120,000 before the end date.',
  'crypto',
  now(),
  '2025-06-25T23:59:59Z',
  'active',
  3750000
)
ON CONFLICT (title) DO UPDATE
SET 
  volume = 3750000,
  status = 'active';

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Will Bitcoin price go over $120K by June 25th?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  btc_market.id,
  name,
  odds,
  'active'
FROM btc_market,
(VALUES 
  ('Yes', 0.60),
  ('No', 0.40)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes if needed
WITH volume_data AS (
  SELECT 
    m.id as market_id, 
    o.id as outcome_id, 
    o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 2250000
      WHEN o.name = 'No' THEN 1500000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Will Bitcoin price go over $120K by June 25th?'
),
existing_bets AS (
  SELECT 
    market_id,
    SUM(amount) as total_amount
  FROM bets
  WHERE market_id IN (SELECT market_id FROM volume_data)
  GROUP BY market_id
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
  'initial_volume_btc_120k_' || vd.outcome_id || '_' || extract(epoch from now())
FROM volume_data vd
LEFT JOIN existing_bets eb ON vd.market_id = eb.market_id
WHERE vd.volume > 0
AND (eb.total_amount IS NULL OR eb.total_amount < 100000);

-- Add better indexes for crypto market lookups
CREATE INDEX IF NOT EXISTS idx_btc_prediction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%';

CREATE INDEX IF NOT EXISTS idx_btc_prediction_volume 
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
WHERE m.title = 'Will Bitcoin price go over $120K by June 25th?'
GROUP BY m.id, m.title, m.status, m.volume;