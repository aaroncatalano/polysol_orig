-- Update Ethereum Price market outcomes
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
)
DELETE FROM outcomes 
WHERE market_id IN (SELECT id FROM eth_market)
AND name IN ('$6,000', '$5,000', '$4,500');

-- Add new outcomes
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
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
  ('$3,500', 0.001),
  ('$3,000', 0.001),
  ('$2,800', 0.001),
  ('$2,600', 0.01),
  ('$2,000', 0.08),
  ('$1,900', 0.07),
  ('$1,800', 0.06),
  ('$1,700', 0.15),
  ('$1,600', 0.15),
  ('$1,550', 0.12),
  ('$1,450', 0.12),
  ('$1,250', 0.12),
  ('$1,050', 0.12)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Update initial volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = '$3,000' THEN 555863
      WHEN o.name = '$2,800' THEN 515967
      WHEN o.name = '$2,600' THEN 894102
      WHEN o.name = '$1,500' THEN 795550
      WHEN o.name = '$1,050' THEN 597718
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Ethereum hit by April 29?'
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

-- Recalculate market volume
UPDATE markets m
SET volume = (
  SELECT COALESCE(SUM(amount), 0)
  FROM bets b
  WHERE b.market_id = m.id
  AND b.status = 'active'
)
WHERE title = 'What price will Ethereum hit by April 29?';