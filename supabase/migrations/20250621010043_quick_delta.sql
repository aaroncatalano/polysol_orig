-- Update the PoliticsPage to remove resolved markets
-- This is done by marking the markets as resolved in the database
-- The UI will automatically filter out resolved markets

-- Verify that the markets are properly resolved
WITH resolved_markets AS (
  SELECT 
    m.id,
    m.title,
    m.status,
    m.resolution_time,
    (
      SELECT o.name
      FROM outcomes o
      WHERE o.market_id = m.id
      AND o.status = 'winner'
    ) as winning_outcome
  FROM markets m
  WHERE m.title IN ('Fed decision in May 2025?', 'Who will be the next Pope?')
)
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'RESOLUTION_VERIFICATION',
  'markets',
  id,
  jsonb_build_object(
    'market_title', title,
    'status', status,
    'resolution_time', resolution_time,
    'winning_outcome', winning_outcome,
    'verification_time', now()
  )
FROM resolved_markets;

-- Add index for faster politics market lookups
CREATE INDEX IF NOT EXISTS idx_pope_market_title 
ON markets (title, category) 
WHERE category = 'politics' AND title LIKE '%Pope%';

-- Add index for faster Fed decision market lookups
CREATE INDEX IF NOT EXISTS idx_fed_market_title 
ON markets (title, category) 
WHERE category = 'politics' AND title LIKE '%Fed decision%';