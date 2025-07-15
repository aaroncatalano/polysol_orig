-- Update NBA Champion market volume and odds
UPDATE markets
SET volume = 5200000
WHERE title = 'NBA Champion 2024-2025';

-- Update NBA Champion outcomes
WITH nba_market AS (
  SELECT id FROM markets WHERE title = 'NBA Champion 2024-2025'
)
UPDATE outcomes o
SET 
  odds = CASE o.name
    WHEN 'Boston Celtics' THEN 0.22
    WHEN 'Denver Nuggets' THEN 0.18
    WHEN 'Los Angeles Lakers' THEN 0.15
    WHEN 'Oklahoma City Thunder' THEN 0.12
    WHEN 'Milwaukee Bucks' THEN 0.10
    WHEN 'Los Angeles Clippers' THEN 0.08
    WHEN 'Phoenix Suns' THEN 0.06
    WHEN 'Golden State Warriors' THEN 0.04
    WHEN 'Philadelphia 76ers' THEN 0.03
    WHEN 'Other' THEN 0.02
    ELSE o.odds
  END
FROM nba_market m
WHERE o.market_id = m.id;

-- Initialize volumes for NBA Champion market
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE o.name
      WHEN 'Boston Celtics' THEN 1144000
      WHEN 'Denver Nuggets' THEN 936000
      WHEN 'Los Angeles Lakers' THEN 780000
      WHEN 'Oklahoma City Thunder' THEN 624000
      WHEN 'Milwaukee Bucks' THEN 520000
      WHEN 'Los Angeles Clippers' THEN 416000
      WHEN 'Phoenix Suns' THEN 312000
      WHEN 'Golden State Warriors' THEN 208000
      WHEN 'Philadelphia 76ers' THEN 156000
      WHEN 'Other' THEN 104000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'NBA Champion 2024-2025'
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

-- Add better indexes for NBA markets
CREATE INDEX IF NOT EXISTS idx_nba_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_nba_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND title LIKE '%NBA%';