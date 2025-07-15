/*
  # Add Bitcoin Price Prediction Market for June 25th
  
  1. New Market
    - Add Bitcoin price prediction market for June 25th
    - Add Yes/No outcomes with specified odds
    - Initialize market volume
*/

-- Create Bitcoin Price Prediction market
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
SET volume = EXCLUDED.volume;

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
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN 2250000
      WHEN o.name = 'No' THEN 1500000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Will Bitcoin price go over $120K by June 25th?'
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
  'initial_volume_btc_120k_' || outcome_id
FROM volume_data
WHERE volume > 0;

-- Add better indexes for crypto market lookups
CREATE INDEX IF NOT EXISTS idx_btc_prediction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%';

CREATE INDEX IF NOT EXISTS idx_btc_prediction_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';