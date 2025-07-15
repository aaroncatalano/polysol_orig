-- Mark old NBA games as resolved
UPDATE markets
SET status = 'resolved'
WHERE category = 'sports'
AND description LIKE 'NBA game%'
AND end_time < now();

-- Update outcomes for resolved markets
UPDATE outcomes o
SET status = 'inactive'
FROM markets m
WHERE o.market_id = m.id
AND m.status = 'resolved';

-- Process payouts for resolved games
WITH resolved_games AS (
  SELECT id, title FROM markets 
  WHERE category = 'sports'
  AND description LIKE 'NBA game%'
  AND status = 'resolved'
)
UPDATE bets b
SET 
  status = 'resolved',
  payout_amount = b.shares,
  resolved_at = now()
FROM resolved_games m
WHERE b.market_id = m.id;

-- Create new NBA games for March 30, 2026
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status,
  volume
)
VALUES 
  (
    'Boston Celtics vs New York Knicks',
    'NBA game between Boston Celtics and New York Knicks on March 30, 2026',
    'sports',
    '2026-03-30T19:30:00-04:00',
    '2026-03-30T22:30:00-04:00',
    'active',
    2500000
  ),
  (
    'Denver Nuggets vs Phoenix Suns',
    'NBA game between Denver Nuggets and Phoenix Suns on March 30, 2026',
    'sports',
    '2026-03-30T21:00:00-04:00',
    '2026-03-30T00:00:00-04:00',
    'active',
    1800000
  ),
  (
    'Golden State Warriors vs Los Angeles Lakers',
    'NBA game between Golden State Warriors and Los Angeles Lakers on March 30, 2026',
    'sports',
    '2026-03-30T22:00:00-04:00',
    '2026-03-31T01:00:00-04:00',
    'active',
    3100000
  );

-- Add outcomes for Celtics vs Knicks
WITH celtics_knicks AS (
  SELECT id FROM markets WHERE title = 'Boston Celtics vs New York Knicks'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  celtics_knicks.id,
  name,
  odds,
  'active'
FROM celtics_knicks,
(VALUES 
  ('Boston Celtics', 0.65),
  ('New York Knicks', 0.35)
) AS outcomes(name, odds);

-- Add outcomes for Nuggets vs Suns
WITH nuggets_suns AS (
  SELECT id FROM markets WHERE title = 'Denver Nuggets vs Phoenix Suns'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nuggets_suns.id,
  name,
  odds,
  'active'
FROM nuggets_suns,
(VALUES 
  ('Denver Nuggets', 0.55),
  ('Phoenix Suns', 0.45)
) AS outcomes(name, odds);

-- Add outcomes for Warriors vs Lakers
WITH warriors_lakers AS (
  SELECT id FROM markets WHERE title = 'Golden State Warriors vs Los Angeles Lakers'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  warriors_lakers.id,
  name,
  odds,
  'active'
FROM warriors_lakers,
(VALUES 
  ('Golden State Warriors', 0.48),
  ('Los Angeles Lakers', 0.52)
) AS outcomes(name, odds);

-- Add better indexes for NBA games
CREATE INDEX IF NOT EXISTS idx_nba_games_date 
ON markets (end_time) 
WHERE category = 'sports' AND description LIKE 'NBA game%';

CREATE INDEX IF NOT EXISTS idx_nba_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE 'NBA game%';