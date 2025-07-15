/*
  # Update Ethereum Market and Outcomes
  
  1. Changes
    - Update market volume
    - Update existing outcomes
    - Add new outcomes
    - Handle joins properly
*/

-- Update Ethereum Price market volume
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
)
UPDATE markets 
SET volume = 3359200
WHERE id IN (SELECT id FROM eth_market);

-- Update existing outcomes
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
),
new_odds AS (
  SELECT * FROM (VALUES 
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
  ) AS t(name, odds)
)
UPDATE outcomes
SET 
  odds = n.odds,
  status = 'active'
FROM eth_market m, new_odds n
WHERE outcomes.market_id = m.id
AND outcomes.name = n.name;

-- Set non-matching outcomes to inactive
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
),
valid_names AS (
  SELECT unnest(ARRAY[
    '$3,500', '$3,000', '$2,800', '$2,600', '$2,000', '$1,900', '$1,800',
    '$1,700', '$1,600', '$1,550', '$1,450', '$1,250', '$1,050'
  ]) as name
)
UPDATE outcomes
SET status = 'inactive'
FROM eth_market m
WHERE outcomes.market_id = m.id
AND outcomes.name NOT IN (SELECT name FROM valid_names);

-- Add new outcomes
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
),
new_odds AS (
  SELECT * FROM (VALUES 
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
  ) AS t(name, odds)
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  m.id,
  n.name,
  n.odds,
  'active'
FROM eth_market m
CROSS JOIN new_odds n
WHERE NOT EXISTS (
  SELECT 1 
  FROM outcomes o 
  WHERE o.market_id = m.id 
  AND o.name = n.name
);