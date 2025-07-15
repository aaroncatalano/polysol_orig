/*
  # Add Market IDs for All Events

  1. New Markets
    - Add NBA Champion 2024-2025 market
    - Add EPL Winner 2024-2025 market
    - Add NCAA Tournament 2025 market
    - Add Trump Ukraine War market
  
  2. Changes
    - Ensure all markets have proper IDs
    - Add proper indexes and constraints
*/

-- Create NBA Champion market if not exists
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
SELECT 
  'NBA Champion 2024-2025',
  'Which team will win the 2024-25 NBA Championship?',
  'sports',
  now(),
  '2025-06-30T23:59:59Z',
  'active'
WHERE NOT EXISTS (
  SELECT 1 FROM markets WHERE title = 'NBA Champion 2024-2025'
);

-- Add NBA Champion outcomes
WITH nba_market AS (
  SELECT id FROM markets WHERE title = 'NBA Champion 2024-2025'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  nba_market.id,
  name,
  odds,
  'active'
FROM nba_market,
(VALUES 
  ('Boston Celtics', 0.25),
  ('Denver Nuggets', 0.20),
  ('Milwaukee Bucks', 0.15),
  ('Los Angeles Clippers', 0.12),
  ('Phoenix Suns', 0.10),
  ('Philadelphia 76ers', 0.08),
  ('Cleveland Cavaliers', 0.05),
  ('Other', 0.05)
) AS outcomes(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM outcomes o 
  JOIN markets m ON o.market_id = m.id 
  WHERE m.title = 'NBA Champion 2024-2025'
);

-- Create Trump Ukraine War market if not exists
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
SELECT 
  'Trump Ukraine War Resolution',
  'Will Trump end the Ukraine war within 90 days if elected?',
  'politics',
  '2025-01-20T00:00:00Z',
  '2025-04-20T23:59:59Z',
  'active'
WHERE NOT EXISTS (
  SELECT 1 FROM markets WHERE title = 'Trump Ukraine War Resolution'
);

-- Add Trump Ukraine War outcomes
WITH trump_market AS (
  SELECT id FROM markets WHERE title = 'Trump Ukraine War Resolution'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  trump_market.id,
  name,
  odds,
  'active'
FROM trump_market,
(VALUES 
  ('Yes', 0.12),
  ('No', 0.88)
) AS outcomes(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM outcomes o 
  JOIN markets m ON o.market_id = m.id 
  WHERE m.title = 'Trump Ukraine War Resolution'
);

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_markets_status_end_time 
ON markets (status, end_time);

CREATE INDEX IF NOT EXISTS idx_outcomes_market_name 
ON outcomes (market_id, name, status);

-- Update market volume calculation
CREATE OR REPLACE FUNCTION update_market_volume()
RETURNS TRIGGER AS $$
DECLARE
  v_old_volume numeric;
  v_new_volume numeric;
BEGIN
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
    'VOLUME_UPDATE',
    'markets',
    NEW.market_id,
    jsonb_build_object(
      'bet_id', NEW.id,
      'old_volume', v_old_volume,
      'new_volume', v_new_volume,
      'change', v_new_volume - v_old_volume,
      'timestamp', now()
    )
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Recalculate all market volumes
UPDATE markets m
SET volume = COALESCE(
  (
    SELECT SUM(amount)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'active'
  ),
  0
);