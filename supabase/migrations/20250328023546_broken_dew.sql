/*
  # Add Bitcoin Price Event for April 28
  
  1. New Market
    - Bitcoin price prediction market
    - Multiple price range outcomes based on Polymarket
    - Set end date to April 28, 2025
    - Initialize with proper volume tracking
*/

-- Create Bitcoin Price market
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
  'What price will Bitcoin hit by April 28?',
  'What will be the highest price that Bitcoin (BTC) reaches by April 28, 2025? Market resolves to the highest price reached on major exchanges.',
  'crypto',
  now(),
  '2025-04-28T23:59:59Z',
  'active',
  4250000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with proper odds distribution
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'What price will Bitcoin hit by April 28?'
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
  ('$150,000+', 0.001),
  ('$140,000 - $149,999', 0.001),
  ('$130,000 - $139,999', 0.001),
  ('$120,000 - $129,999', 0.01),
  ('$110,000 - $119,999', 0.05),
  ('$100,000 - $109,999', 0.10),
  ('$90,000 - $99,999', 0.15),
  ('$80,000 - $89,999', 0.20),
  ('$70,000 - $79,999', 0.25),
  ('$60,000 - $69,999', 0.15),
  ('$50,000 - $59,999', 0.05),
  ('$40,000 - $49,999', 0.001),
  ('$30,000 - $39,999', 0.001)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volume data
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = '$70,000 - $79,999' THEN 1250000
      WHEN o.name = '$80,000 - $89,999' THEN 1000000
      WHEN o.name = '$90,000 - $99,999' THEN 750000
      WHEN o.name = '$100,000 - $109,999' THEN 500000
      WHEN o.name = '$60,000 - $69,999' THEN 750000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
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

-- Ensure crypto volume tracking is enabled
DROP TRIGGER IF EXISTS update_crypto_volume_trigger ON bets;
CREATE TRIGGER update_crypto_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_crypto_market_volume();

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_crypto_market_title 
ON markets (title, category) 
WHERE category = 'crypto';

CREATE INDEX IF NOT EXISTS idx_crypto_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';