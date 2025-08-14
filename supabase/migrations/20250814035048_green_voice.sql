/*
  # Create NFL Chiefs vs Chargers Market

  1. New Tables
    - Creates market for Kansas City Chiefs vs Los Angeles Chargers
    - Adds outcomes with proper odds (Chiefs -3 at 40%, Chargers +3 at 60%)
    - Initializes market volume based on odds distribution

  2. Security
    - Enable RLS on all tables (already enabled)
    - Uses existing policies for market access

  3. Changes
    - Creates new NFL market for September 5, 2025
    - Sets up initial betting volume
    - Adds proper indexes for performance
*/

-- Create the NFL Chiefs vs Chargers market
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
  'Kansas City Chiefs vs Los Angeles Chargers',
  'NFL game between Kansas City Chiefs and Los Angeles Chargers on September 5, 2025. Chiefs are 3-point favorites.',
  'sports',
  '2025-09-05T20:00:00-04:00',
  '2025-09-06T00:01:00-04:00',
  'active',
  3500000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH nfl_market AS (
  SELECT id FROM markets WHERE title = 'Kansas City Chiefs vs Los Angeles Chargers'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nfl_market.id,
  name,
  odds,
  'active'
FROM nfl_market,
(VALUES 
  ('Kansas City Chiefs -3', 0.40),
  ('Los Angeles Chargers +3', 0.60)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes based on odds
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Kansas City Chiefs -3' THEN 1400000
      WHEN o.name = 'Los Angeles Chargers +3' THEN 2100000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Kansas City Chiefs vs Los Angeles Chargers'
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
  'initial_volume_chiefs_chargers_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Resolve Bitcoin markets to "Yes"
UPDATE markets
SET 
  status = 'resolved',
  resolution_time = now(),
  updated_at = now()
WHERE title IN (
  'Bitcoin up on July 22 2025?',
  'Bitcoin up on July 24 2025?',
  'Bitcoin up on August 1 2025?'
);

-- Update winning outcomes (Yes) for Bitcoin markets
UPDATE outcomes
SET status = 'winner', updated_at = now()
WHERE market_id IN (
  SELECT id FROM markets WHERE title IN (
    'Bitcoin up on July 22 2025?',
    'Bitcoin up on July 24 2025?',
    'Bitcoin up on August 1 2025?'
  )
) AND name = 'Yes';

-- Update losing outcomes (No) for Bitcoin markets
UPDATE outcomes
SET status = 'loser', updated_at = now()
WHERE market_id IN (
  SELECT id FROM markets WHERE title IN (
    'Bitcoin up on July 22 2025?',
    'Bitcoin up on July 24 2025?',
    'Bitcoin up on August 1 2025?'
  )
) AND name = 'No';

-- Process winning bets for Bitcoin markets
WITH winning_bets AS (
  SELECT 
    b.id as bet_id,
    b.user_id,
    b.shares as payout_amount,
    m.title as market_title
  FROM bets b
  JOIN outcomes o ON b.outcome_id = o.id
  JOIN markets m ON b.market_id = m.id
  WHERE m.title IN (
    'Bitcoin up on July 22 2025?',
    'Bitcoin up on July 24 2025?',
    'Bitcoin up on August 1 2025?'
  )
  AND o.name = 'Yes'
  AND b.status = 'active'
)
INSERT INTO transactions (
  user_id,
  type,
  amount,
  status,
  signature
)
SELECT
  wb.user_id,
  'payout',
  wb.payout_amount,
  'confirmed',
  'payout_bitcoin_resolved_' || wb.bet_id || '_' || extract(epoch from now())
FROM winning_bets wb;

-- Update winning bets status
UPDATE bets
SET 
  status = 'won',
  payout_amount = shares,
  resolved_at = now(),
  updated_at = now()
WHERE market_id IN (
  SELECT id FROM markets WHERE title IN (
    'Bitcoin up on July 22 2025?',
    'Bitcoin up on July 24 2025?',
    'Bitcoin up on August 1 2025?'
  )
) AND outcome_id IN (
  SELECT id FROM outcomes WHERE name = 'Yes' AND market_id IN (
    SELECT id FROM markets WHERE title IN (
      'Bitcoin up on July 22 2025?',
      'Bitcoin up on July 24 2025?',
      'Bitcoin up on August 1 2025?'
    )
  )
) AND status = 'active';

-- Update losing bets status
UPDATE bets
SET 
  status = 'lost',
  resolved_at = now(),
  updated_at = now()
WHERE market_id IN (
  SELECT id FROM markets WHERE title IN (
    'Bitcoin up on July 22 2025?',
    'Bitcoin up on July 24 2025?',
    'Bitcoin up on August 1 2025?'
  )
) AND outcome_id IN (
  SELECT id FROM outcomes WHERE name = 'No' AND market_id IN (
    SELECT id FROM markets WHERE title IN (
      'Bitcoin up on July 22 2025?',
      'Bitcoin up on July 24 2025?',
      'Bitcoin up on August 1 2025?'
    )
  )
) AND status = 'active';

-- Add indexes for better performance
CREATE INDEX IF NOT EXISTS idx_nfl_chiefs_chargers_market 
ON markets (title, category) 
WHERE category = 'sports' AND title = 'Kansas City Chiefs vs Los Angeles Chargers';

CREATE INDEX IF NOT EXISTS idx_nfl_chiefs_chargers_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Kansas City Chiefs -3', 'Los Angeles Chargers +3');

-- Log market creation in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id
  FROM markets m
  WHERE m.title = 'Kansas City Chiefs vs Los Angeles Chargers'
)
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_CREATION',
  'markets',
  md.market_id,
  jsonb_build_object(
    'market_title', 'Kansas City Chiefs vs Los Angeles Chargers',
    'outcomes', array['Kansas City Chiefs -3', 'Los Angeles Chargers +3'],
    'odds', array[0.40, 0.60],
    'creation_time', now(),
    'game_date', '2025-09-05T20:01:00-04:00'
  )
FROM market_data md;

-- Log Bitcoin market resolutions
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_RESOLVED',
  'markets',
  m.id,
  jsonb_build_object(
    'market_title', m.title,
    'winning_outcome', 'Yes',
    'resolution_time', now(),
    'resolution_source', 'Administrative resolution'
  )
FROM markets m
WHERE m.title IN (
  'Bitcoin up on July 22 2025?',
  'Bitcoin up on July 24 2025?',
  'Bitcoin up on August 1 2025?'
);

-- Verify market creation
SELECT 
  m.id as market_id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Kansas City Chiefs vs Los Angeles Chargers'
GROUP BY m.id, m.title, m.status, m.volume;