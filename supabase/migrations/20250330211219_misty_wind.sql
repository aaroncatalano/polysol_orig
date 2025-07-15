-- Verify Romania market exists and is active
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  SUM(o.odds) as total_odds
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Romania Presidential Election Winner'
GROUP BY m.id, m.title, m.status, m.volume;

-- Check market outcomes
SELECT 
  o.name,
  o.odds,
  o.status
FROM outcomes o
JOIN markets m ON m.id = o.market_id
WHERE m.title = 'Romania Presidential Election Winner'
ORDER BY o.odds DESC;