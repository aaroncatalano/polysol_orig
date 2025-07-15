/*
  # NFL Markets Creation

  1. New Tables
    - Add NFL game markets
    - Add outcomes with proper odds
    - Initialize market volumes
    - Set up proper indexes for NFL lookups

  2. Changes
    - Add NFL-specific volume tracking
    - Add indexes for faster NFL market queries
    - Add validation functions for NFL bets
*/

-- Create NFL Super Bowl market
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
  'Super Bowl LX Winner',
  'Which team will win Super Bowl LX in February 2026?',
  'sports',
  now(),
  '2026-02-08T23:59:59Z',
  'active',
  6500000
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add Super Bowl outcomes
WITH sb_market AS (
  SELECT id FROM markets WHERE title = 'Super Bowl LX Winner'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  sb_market.id,
  name,
  odds,
  'active'
FROM sb_market,
(VALUES 
  ('Kansas City Chiefs', 0.18),
  ('San Francisco 49ers', 0.15),
  ('Baltimore Ravens', 0.12),
  ('Buffalo Bills', 0.10),
  ('Detroit Lions', 0.08),
  ('Philadelphia Eagles', 0.07),
  ('Dallas Cowboys', 0.06),
  ('Cincinnati Bengals', 0.05),
  ('Green Bay Packers', 0.04),
  ('Houston Texans', 0.04),
  ('Miami Dolphins', 0.03),
  ('Los Angeles Rams', 0.03),
  ('New York Jets', 0.02),
  ('Other', 0.03)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create NFL Conference Championship markets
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
    'AFC Championship Winner 2026',
    'Which team will win the AFC Championship for the 2025-2026 NFL season?',
    'sports',
    now(),
    '2026-01-25T23:59:59Z',
    'active',
    3200000
  ),
  (
    'NFC Championship Winner 2026',
    'Which team will win the NFC Championship for the 2025-2026 NFL season?',
    'sports',
    now(),
    '2026-01-25T23:59:59Z',
    'active',
    2800000
  );

-- Add AFC Championship outcomes
WITH afc_market AS (
  SELECT id FROM markets WHERE title = 'AFC Championship Winner 2026'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  afc_market.id,
  name,
  odds,
  'active'
FROM afc_market,
(VALUES 
  ('Kansas City Chiefs', 0.25),
  ('Baltimore Ravens', 0.20),
  ('Buffalo Bills', 0.18),
  ('Cincinnati Bengals', 0.12),
  ('Houston Texans', 0.08),
  ('Miami Dolphins', 0.07),
  ('New York Jets', 0.05),
  ('Other AFC Team', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Add NFC Championship outcomes
WITH nfc_market AS (
  SELECT id FROM markets WHERE title = 'NFC Championship Winner 2026'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nfc_market.id,
  name,
  odds,
  'active'
FROM nfc_market,
(VALUES 
  ('San Francisco 49ers', 0.24),
  ('Detroit Lions', 0.18),
  ('Philadelphia Eagles', 0.16),
  ('Dallas Cowboys', 0.14),
  ('Green Bay Packers', 0.10),
  ('Los Angeles Rams', 0.08),
  ('Tampa Bay Buccaneers', 0.05),
  ('Other NFC Team', 0.05)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create NFL Regular Season games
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
    'Kansas City Chiefs vs Baltimore Ravens',
    'NFL game between Kansas City Chiefs and Baltimore Ravens on September 5, 2025',
    'sports',
    '2025-09-05T20:20:00-04:00',
    '2025-09-05T23:30:00-04:00',
    'active',
    1850000
  ),
  (
    'San Francisco 49ers vs Detroit Lions',
    'NFL game between San Francisco 49ers and Detroit Lions on September 7, 2025',
    'sports',
    '2025-09-07T16:25:00-04:00',
    '2025-09-07T19:30:00-04:00',
    'active',
    1650000
  ),
  (
    'Dallas Cowboys vs Philadelphia Eagles',
    'NFL game between Dallas Cowboys and Philadelphia Eagles on September 7, 2025',
    'sports',
    '2025-09-07T20:20:00-04:00',
    '2025-09-07T23:30:00-04:00',
    'active',
    1750000
  );

-- Add outcomes for Chiefs vs Ravens
WITH chiefs_ravens AS (
  SELECT id FROM markets WHERE title = 'Kansas City Chiefs vs Baltimore Ravens'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  chiefs_ravens.id,
  name,
  odds,
  'active'
FROM chiefs_ravens,
(VALUES 
  ('Kansas City Chiefs', 0.52),
  ('Baltimore Ravens', 0.48)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Add outcomes for 49ers vs Lions
WITH niners_lions AS (
  SELECT id FROM markets WHERE title = 'San Francisco 49ers vs Detroit Lions'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  niners_lions.id,
  name,
  odds,
  'active'
FROM niners_lions,
(VALUES 
  ('San Francisco 49ers', 0.58),
  ('Detroit Lions', 0.42)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Add outcomes for Cowboys vs Eagles
WITH cowboys_eagles AS (
  SELECT id FROM markets WHERE title = 'Dallas Cowboys vs Philadelphia Eagles'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  cowboys_eagles.id,
  name,
  odds,
  'active'
FROM cowboys_eagles,
(VALUES 
  ('Dallas Cowboys', 0.45),
  ('Philadelphia Eagles', 0.55)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Initialize market volumes for NFL games
WITH volume_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id,
    o.name as outcome_name,
    m.title as market_title,
    CASE 
      WHEN m.title = 'Kansas City Chiefs vs Baltimore Ravens' THEN
        CASE o.name
          WHEN 'Kansas City Chiefs' THEN 962000
          WHEN 'Baltimore Ravens' THEN 888000
          ELSE 0
        END
      WHEN m.title = 'San Francisco 49ers vs Detroit Lions' THEN
        CASE o.name
          WHEN 'San Francisco 49ers' THEN 957000
          WHEN 'Detroit Lions' THEN 693000
          ELSE 0
        END
      WHEN m.title = 'Dallas Cowboys vs Philadelphia Eagles' THEN
        CASE o.name
          WHEN 'Dallas Cowboys' THEN 787500
          WHEN 'Philadelphia Eagles' THEN 962500
          ELSE 0
        END
      WHEN m.title = 'Super Bowl LX Winner' THEN
        CASE o.name
          WHEN 'Kansas City Chiefs' THEN 1170000
          WHEN 'San Francisco 49ers' THEN 975000
          WHEN 'Baltimore Ravens' THEN 780000
          WHEN 'Buffalo Bills' THEN 650000
          WHEN 'Detroit Lions' THEN 520000
          WHEN 'Philadelphia Eagles' THEN 455000
          WHEN 'Dallas Cowboys' THEN 390000
          WHEN 'Cincinnati Bengals' THEN 325000
          WHEN 'Green Bay Packers' THEN 260000
          WHEN 'Houston Texans' THEN 260000
          WHEN 'Miami Dolphins' THEN 195000
          WHEN 'Los Angeles Rams' THEN 195000
          WHEN 'New York Jets' THEN 130000
          WHEN 'Other' THEN 195000
          ELSE 0
        END
      WHEN m.title = 'AFC Championship Winner 2026' THEN
        CASE o.name
          WHEN 'Kansas City Chiefs' THEN 800000
          WHEN 'Baltimore Ravens' THEN 640000
          WHEN 'Buffalo Bills' THEN 576000
          WHEN 'Cincinnati Bengals' THEN 384000
          WHEN 'Houston Texans' THEN 256000
          WHEN 'Miami Dolphins' THEN 224000
          WHEN 'New York Jets' THEN 160000
          WHEN 'Other AFC Team' THEN 160000
          ELSE 0
        END
      WHEN m.title = 'NFC Championship Winner 2026' THEN
        CASE o.name
          WHEN 'San Francisco 49ers' THEN 672000
          WHEN 'Detroit Lions' THEN 504000
          WHEN 'Philadelphia Eagles' THEN 448000
          WHEN 'Dallas Cowboys' THEN 392000
          WHEN 'Green Bay Packers' THEN 280000
          WHEN 'Los Angeles Rams' THEN 224000
          WHEN 'Tampa Bay Buccaneers' THEN 140000
          WHEN 'Other NFC Team' THEN 140000
          ELSE 0
        END
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title IN (
    'Kansas City Chiefs vs Baltimore Ravens',
    'San Francisco 49ers vs Detroit Lions',
    'Dallas Cowboys vs Philadelphia Eagles',
    'Super Bowl LX Winner',
    'AFC Championship Winner 2026',
    'NFC Championship Winner 2026'
  )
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
  'initial_volume_nfl_' || outcome_id
FROM volume_data
WHERE volume > 0
ON CONFLICT DO NOTHING;

-- Add function to track NFL market volume
CREATE OR REPLACE FUNCTION update_nfl_market_volume()
RETURNS TRIGGER AS $$
DECLARE
  v_old_volume numeric;
  v_new_volume numeric;
  v_market_title text;
BEGIN
  -- Get market title
  SELECT title INTO v_market_title
  FROM markets
  WHERE id = NEW.market_id;

  -- Only process NFL markets
  IF v_market_title NOT LIKE '%Super Bowl%' 
     AND v_market_title NOT LIKE '%NFL%'
     AND v_market_title NOT LIKE '%AFC Championship%'
     AND v_market_title NOT LIKE '%NFC Championship%'
     AND v_market_title NOT LIKE '%Chiefs%'
     AND v_market_title NOT LIKE '%49ers%'
     AND v_market_title NOT LIKE '%Ravens%'
     AND v_market_title NOT LIKE '%Eagles%'
     AND v_market_title NOT LIKE '%Cowboys%'
     AND v_market_title NOT LIKE '%Lions%' THEN
    RETURN NEW;
  END IF;

  -- Get old volume
  SELECT volume INTO v_old_volume
  FROM markets
  WHERE id = NEW.market_id;

  -- Calculate new volume
  SELECT COALESCE(SUM(amount), 0) INTO v_new_volume
  FROM bets
  WHERE market_id = NEW.market_id
  AND status = 'active';

  -- Update market volume
  UPDATE markets
  SET 
    volume = v_new_volume,
    updated_at = now()
  WHERE id = NEW.market_id;

  -- Log volume update
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    'NFL_VOLUME_UPDATE',
    'markets',
    NEW.market_id,
    jsonb_build_object(
      'market_title', v_market_title,
      'old_volume', v_old_volume,
      'new_volume', v_new_volume,
      'change', v_new_volume - v_old_volume,
      'timestamp', now()
    )
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for NFL volume updates
DROP TRIGGER IF EXISTS update_nfl_volume_trigger ON bets;
CREATE TRIGGER update_nfl_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_nfl_market_volume();

-- Add better indexes for NFL market lookups
CREATE INDEX IF NOT EXISTS idx_nfl_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_nfl_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND (
  title LIKE '%Super Bowl%' OR
  title LIKE '%NFL%' OR
  title LIKE '%AFC Championship%' OR
  title LIKE '%NFC Championship%'
);

-- Add function to verify NFL market creation
CREATE OR REPLACE FUNCTION verify_nfl_market_creation(p_title text)
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_build_object(
    'market_id', m.id,
    'title', m.title,
    'status', m.status,
    'volume', m.volume,
    'outcomes', jsonb_agg(jsonb_build_object(
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    ))
  )
  INTO v_market_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = p_title
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Add function to get NFL market ID by teams and date
CREATE OR REPLACE FUNCTION get_nfl_market_id(
  p_home_team text,
  p_away_team text,
  p_date date
)
RETURNS uuid AS $$
DECLARE
  v_market_id uuid;
BEGIN
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = format('%s vs %s', p_away_team, p_home_team)
  AND category = 'sports'
  AND description LIKE 'NFL game%';
  
  RETURN v_market_id;
END;
$$ LANGUAGE plpgsql;

-- Verify NFL markets creation
SELECT verify_nfl_market_creation('Super Bowl LX Winner');
SELECT verify_nfl_market_creation('AFC Championship Winner 2026');
SELECT verify_nfl_market_creation('NFC Championship Winner 2026');
SELECT verify_nfl_market_creation('Kansas City Chiefs vs Baltimore Ravens');
SELECT verify_nfl_market_creation('San Francisco 49ers vs Detroit Lions');
SELECT verify_nfl_market_creation('Dallas Cowboys vs Philadelphia Eagles');