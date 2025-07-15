/*
  # Fix Fed Decision Market

  1. Changes
    - Update market title from "Fed decision in June 2024?" to "Fed decision in June 2025?"
    - Ensure outcomes are properly set and active
    - Fix validation issues with Yes/No outcomes
*/

-- Update Fed Decision market title
UPDATE markets 
SET 
  title = 'Fed decision in June 2025?',
  description = 'Will the Federal Reserve raise rates at the June 2025 FOMC meeting? Market resolves to YES if the Federal Reserve raises the federal funds rate target range at the June 2025 FOMC meeting. Market resolves to NO if the Federal Reserve maintains or cuts rates.',
  end_time = '2025-06-11T18:00:00Z',
  updated_at = now()
WHERE title = 'Fed decision in June 2024?';

-- Ensure all outcomes are active
WITH fed_market AS (
  SELECT id FROM markets WHERE title = 'Fed decision in June 2025?'
)
UPDATE outcomes
SET status = 'active'
FROM fed_market m
WHERE outcomes.market_id = m.id;

-- Verify outcomes exist and create if missing
WITH fed_market AS (
  SELECT id FROM markets WHERE title = 'Fed decision in June 2025?'
),
existing_outcomes AS (
  SELECT name
  FROM outcomes o
  JOIN fed_market m ON o.market_id = m.id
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
FROM fed_market m
CROSS JOIN (
  VALUES 
    ('Yes', 0.25),
    ('No', 0.75)
) AS o(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM existing_outcomes eo
  WHERE eo.name = o.name
);

-- Log verification
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_UPDATE',
  'markets',
  m.id,
  jsonb_build_object(
    'old_title', 'Fed decision in June 2024?',
    'new_title', 'Fed decision in June 2025?',
    'outcomes', array_agg(o.name),
    'update_time', now()
  )
FROM markets m
JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Fed decision in June 2025?'
GROUP BY m.id;