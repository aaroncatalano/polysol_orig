/*
  # Add Bitcoin Price 2025 Market

  1. New Market
    - Add Bitcoin price prediction market for 2025
    - Add multiple price range outcomes with odds
    - Initialize market volume
    - Add proper indexes for lookups
*/

-- Create Bitcoin Price 2025 market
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
  'What price will Bitcoin hit in 2025?',
  'What will be the highest price that Bitcoin (BTC) reaches in 2025? Market resolves to the highest price reached on major exchanges during the 2025 calendar year.',
  'crypto',
  now(),
  '2025-12-31T23:59:59Z',
  'active',
  5500000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'What price will Bitcoin hit in 2025?'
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
  ('$0 - $99,999', 0.01),
  ('$100,000 - $149,999', 0.05),
  ('$150,000 - $199,999', 0.15),
  ('$200,000 - $249,999', 0.20),
  ('$250,000 - $299,999', 0.25),
  ('$300,000 - $349,999', 0.15),
  ('$350,000 - $399,999', 0.10),
  ('$400,000 - $449,999', 0.05),
  ('$450,000 - $499,999', 0.02),
  ('$500,000+', 0.02)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = '$0 - $99,999' THEN 55000
      WHEN o.name = '$100,000 - $149,999' THEN 275000
      WHEN o.name = '$150,000 - $199,999' THEN 825000
      WHEN o.name = '$200,000 - $249,999' THEN 1100000
      WHEN o.name = '$250,000 - $299,999' THEN 1375000
      WHEN o.name = '$300,000 - $349,999' THEN 825000
      WHEN o.name = '$350,000 - $399,999' THEN 550000
      WHEN o.name = '$400,000 - $449,999' THEN 275000
      WHEN o.name = '$450,000 - $499,999' THEN 110000
      WHEN o.name = '$500,000+' THEN 110000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit in 2025?'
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
  'initial_volume_btc_2025_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_2025_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%2025%';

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
WHERE m.title = 'What price will Bitcoin hit in 2025?'
GROUP BY m.id, m.title, m.status, m.volume;