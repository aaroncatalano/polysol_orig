/*
  # NCAA Tournament Market and Volume Tracking

  1. New Tables
    - Create NCAA Tournament market
    - Add outcomes with odds
    - Add volume tracking function

  2. Changes
    - Add market volume update trigger
    - Add proper indexes
*/

-- Create NCAA Tournament market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
VALUES (
  '2025 NCAA Tournament Winner',
  'Which team will win the 2025 NCAA Men''s Basketball Tournament?',
  'sports',
  now(),
  '2025-04-08T23:59:59Z',
  'active'
);

-- Create outcomes for the market
WITH new_market AS (
  SELECT id FROM markets WHERE title = '2025 NCAA Tournament Winner'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  new_market.id,
  name,
  odds,
  'active'
FROM new_market,
(VALUES 
  ('UConn', 0.20),
  ('Houston', 0.15),
  ('Purdue', 0.12),
  ('Tennessee', 0.10),
  ('Arizona', 0.08),
  ('North Carolina', 0.08),
  ('Duke', 0.07),
  ('Kansas', 0.07),
  ('Kentucky', 0.07),
  ('Field', 0.06)
) AS outcomes(name, odds);

-- Create function to update market volume
CREATE OR REPLACE FUNCTION update_market_volume()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE markets
  SET volume = (
    SELECT COALESCE(SUM(amount), 0)
    FROM bets
    WHERE market_id = NEW.market_id
    AND status = 'active'
  )
  WHERE id = NEW.market_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for volume updates
DROP TRIGGER IF EXISTS update_market_volume_trigger ON bets;
CREATE TRIGGER update_market_volume_trigger
  AFTER INSERT OR UPDATE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_market_volume();

-- Add index for faster volume calculations
CREATE INDEX IF NOT EXISTS idx_bets_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';