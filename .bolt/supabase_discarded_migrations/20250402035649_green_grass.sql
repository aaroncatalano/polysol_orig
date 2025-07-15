-- Update Houston vs Duke market
UPDATE markets
SET 
  status = 'active',
  volume = 1750000,
  description = 'NCAA Tournament Sweet Sixteen game between Houston and Duke. Market resolves based on the winner of the game.',
  start_time = '2025-03-28T23:00:00Z',
  end_time = '2025-03-29T01:30:00Z'
WHERE title = 'Houston vs Duke - NCAA Tournament';

-- Ensure outcomes are active and have correct odds
WITH houston_duke AS (
  SELECT id FROM markets WHERE title = 'Houston vs Duke - NCAA Tournament'
)
UPDATE outcomes o
SET 
  status = 'active',
  odds = CASE o.name
    WHEN 'Houston' THEN 0.68
    WHEN 'Duke' THEN 0.32
  END
FROM houston_duke m
WHERE o.market_id = m.id;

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
  'initial_volume_' || outcome_id || '_' || now()
FROM volume_data
WHERE volume > 0
ON CONFLICT DO NOTHING;

-- Add better indexes for NCAA games
CREATE INDEX IF NOT EXISTS idx_ncaa_games_date 
ON markets (end_time) 
WHERE category = 'sports' AND description LIKE '%NCAA Tournament%';

CREATE INDEX IF NOT EXISTS idx_ncaa_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE '%NCAA Tournament%';

-- Verify market setup
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  m.start_time,
  m.end_time,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes,
  COALESCE(SUM(b.amount), 0) as actual_volume
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
LEFT JOIN bets b ON b.outcome_id = o.id AND b.status = 'active'
WHERE m.title = 'Houston vs Duke - NCAA Tournament'
GROUP BY m.id, m.title, m.status, m.volume, m.start_time, m.end_time;