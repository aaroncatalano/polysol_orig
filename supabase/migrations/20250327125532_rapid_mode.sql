-- Create Ethereum Price market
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
  'Ethereum Price on April 10, 2025',
  'What will be the price of Ethereum (ETH) on April 10, 2025 at 00:00 UTC?',
  'crypto',
  now(),
  '2025-04-10T00:00:00Z',
  'active',
  1500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Ethereum Price outcomes
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'Ethereum Price on April 10, 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  eth_market.id,
  name,
  odds,
  'active'
FROM eth_market,
(VALUES 
  ('$0 - $4,999', 0.05),
  ('$5,000 - $7,499', 0.15),
  ('$7,500 - $9,999', 0.25),
  ('$10,000 - $12,499', 0.30),
  ('$12,500 - $14,999', 0.15),
  ('$15,000+', 0.10)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create Solana Price market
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
  'Solana Price on April 10, 2025',
  'What will be the price of Solana (SOL) on April 10, 2025 at 00:00 UTC?',
  'crypto',
  now(),
  '2025-04-10T00:00:00Z',
  'active',
  750000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Solana Price outcomes
WITH sol_market AS (
  SELECT id FROM markets WHERE title = 'Solana Price on April 10, 2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  sol_market.id,
  name,
  odds,
  'active'
FROM sol_market,
(VALUES 
  ('$0 - $149', 0.05),
  ('$150 - $199', 0.15),
  ('$200 - $249', 0.25),
  ('$250 - $299', 0.30),
  ('$300 - $349', 0.15),
  ('$350+', 0.10)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;