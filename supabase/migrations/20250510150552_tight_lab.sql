/*
  # Fix Bitcoin Up/Down Market

  1. Changes
    - Ensure outcomes are properly created and active
    - Fix outcome IDs and relationships
    - Update market status
*/

-- Update Bitcoin Up/Down market for May 12
UPDATE markets 
SET 
  status = 'active',
  updated_at = now()
WHERE title = 'Bitcoin Up or Down on May 12?';

-- Ensure all outcomes are active
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
)
UPDATE outcomes
SET status = 'active'
FROM btc_market m
WHERE outcomes.market_id = m.id;

-- Verify outcomes exist and create if missing
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
),
existing_outcomes AS (
  SELECT name
  FROM outcomes o
  JOIN btc_market m ON o.market_id = m.id
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  m.id,
  o.name,
  o.odds,
  'active'
FROM btc_market m
CROSS JOIN (
  VALUES 
    ('Up', 0.52),
    ('Down', 0.48)
) AS o(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM existing_outcomes eo
  WHERE eo.name = o.name
);

-- Add better indexes for market lookups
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