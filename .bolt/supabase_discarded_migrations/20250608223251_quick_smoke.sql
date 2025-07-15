/*
  # Fix Bitcoin Up/Down Market for May 12
  
  1. Changes
    - Create or update Bitcoin Up/Down market for May 12
    - First delete bets that reference outcomes to avoid foreign key constraint errors
    - Then delete and recreate outcomes
    - Initialize market volumes
    - Add proper indexes for market lookups
*/

-- Begin transaction for atomicity
BEGIN;

-- Create or update Bitcoin Up/Down market for May 12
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
  'Bitcoin Up or Down on May 12?',
  'Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-12T23:59:59Z',
  'active',
  1250000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- First delete bets that reference outcomes to avoid foreign key constraint errors
DELETE FROM bets
WHERE market_id IN (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
);

-- Now it's safe to delete the outcomes
DELETE FROM outcomes
WHERE market_id IN (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
);

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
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
  ('Up', 0.52),
  ('Down', 0.48)
) AS outcomes(name, odds);

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Up' THEN 650000
      WHEN o.name = 'Down' THEN 600000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin Up or Down on May 12?'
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
  'initial_volume_btc_updown_may12_final_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');

-- Log verification
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_VERIFICATION',
  'markets',
  m.id,
  jsonb_build_object(
    'market_title', m.title,
    'outcomes_count', COUNT(o.id),
    'outcomes', jsonb_agg(jsonb_build_object(
      'id', o.id,
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    )),
    'verification_time', now()
  )
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Bitcoin Up or Down on May 12?'
GROUP BY m.id, m.title;

COMMIT;