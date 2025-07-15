/*
  # Fix Romania Presidential Election Market Display

  1. Changes
    - Ensure market is active
    - Update market status
    - Verify outcomes are properly set
*/

-- Update Romania market to ensure it's active
UPDATE markets 
SET 
  status = 'active',
  updated_at = now()
WHERE title = 'Romania Presidential Election Winner';

-- Ensure all outcomes are active
UPDATE outcomes o
SET status = 'active'
FROM markets m
WHERE o.market_id = m.id
AND m.title = 'Romania Presidential Election Winner';

-- Verify market and outcomes
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(o.name) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Romania Presidential Election Winner'
GROUP BY m.id, m.title, m.status, m.volume;