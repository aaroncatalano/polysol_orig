-- Update MLB World Series volume
UPDATE markets
SET volume = 5000000
WHERE title = 'World Series Champion 2025';

-- Create Houston vs Duke market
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
  'Houston vs Duke - NCAA Tournament',
  'NCAA Tournament game between Houston and Duke. Market resolves based on the winner of the game.',
  'sports',
  '2025-03-28T23:00:00Z',
  '2025-03-29T01:30:00Z',
  'active',
  1750000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes for Houston vs Duke
WITH houston_duke AS (
  SELECT id FROM markets WHERE title = 'Houston vs Duke - NCAA Tournament'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  houston_duke.id,
  name,
  odds,
  'active'
FROM houston_duke,
(VALUES 
  ('Houston', 0.68),
  ('Duke', 0.32)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize volumes for Houston vs Duke
WITH volume_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id,
    CASE o.name
      WHEN 'Houston' THEN 1190000
      WHEN 'Duke' THEN 560000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Houston vs Duke - NCAA Tournament'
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
  'initial_volume_' || outcome_id
FROM volume_data
WHERE volume > 0;

-- Add better indexes for NCAA games
CREATE INDEX IF NOT EXISTS idx_ncaa_games_date 
ON markets (end_time) 
WHERE category = 'sports' AND description LIKE '%NCAA Tournament%';

CREATE INDEX IF NOT EXISTS idx_ncaa_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE '%NCAA Tournament%';

-- Verify volumes are correct
SELECT 
  m.title,
  m.volume as market_volume,
  COUNT(DISTINCT o.id) as outcome_count,
  COALESCE(SUM(b.amount), 0) as actual_volume
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
LEFT JOIN bets b ON b.outcome_id = o.id AND b.status = 'active'
WHERE m.title IN (
  'World Series Champion 2025',
  'Houston vs Duke - NCAA Tournament'
)
GROUP BY m.id, m.title, m.volume
ORDER BY m.volume DESC;