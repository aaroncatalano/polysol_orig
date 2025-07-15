/*
  # Add New Politics and Crypto Events

  1. New Markets
    - Russia-Ukraine Ceasefire by June 29, 2025
    - Bitcoin Price on April 4, 2025
    
  2. Changes
    - Add proper market data and outcomes
    - Set initial volumes
    - Add indexes for lookups
*/

-- Create Russia-Ukraine Ceasefire market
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
  'Russia and Ukraine agree to ceasefire by June 29 2025',
  'Will Russia and Ukraine agree to a comprehensive ceasefire by June 29, 2025? Market resolves to YES if both countries officially announce and implement a ceasefire agreement that lasts for at least 24 hours.',
  'politics',
  now(),
  '2025-06-29T23:59:59Z',
  'active',
  2500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add ceasefire outcomes
WITH ceasefire_market AS (
  SELECT id FROM markets WHERE title = 'Russia and Ukraine agree to ceasefire by June 29 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  ceasefire_market.id,
  name,
  odds,
  'active'
FROM ceasefire_market,
(VALUES 
  ('Yes', 0.30),
  ('No', 0.70)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create Bitcoin Price April 4 market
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
  'Bitcoin Price on April 4, 2025',
  'What will be the price of Bitcoin (BTC) on April 4, 2025 at 00:00 UTC? Market resolves based on the volume-weighted average price across major exchanges.',
  'crypto',
  now(),
  '2025-04-04T00:00:00Z',
  'active',
  3750000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Bitcoin price outcomes
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin Price on April 4, 2025'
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

-- Initialize market volumes
WITH volume_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id,
    CASE 
      WHEN m.title = 'Russia and Ukraine agree to ceasefire by June 29 2025' THEN
        CASE o.name
          WHEN 'Yes' THEN 750000
          WHEN 'No' THEN 1750000
          ELSE 0
        END
      WHEN m.title = 'Bitcoin Price on April 4, 2025' THEN
        CASE o.name
          WHEN '$70,000 - $79,999' THEN 1000000
          WHEN '$80,000 - $89,999' THEN 750000
          WHEN '$90,000 - $99,999' THEN 750000
          WHEN '$100,000 - $109,999' THEN 500000
          WHEN '$60,000 - $69,999' THEN 750000
          ELSE 0
        END
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title IN (
    'Russia and Ukraine agree to ceasefire by June 29 2025',
    'Bitcoin Price on April 4, 2025'
  )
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

-- Ensure volume tracking triggers are enabled
DROP TRIGGER IF EXISTS update_crypto_volume_trigger ON bets;
CREATE TRIGGER update_crypto_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_crypto_market_volume();