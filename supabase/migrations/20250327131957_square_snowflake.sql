/*
  # Add MLB Events Volume Fix

  1. Changes
    - Add volume tracking for MLB events
    - Update market volumes
    - Add proper indexes for MLB lookups
*/

-- Add index for MLB games
CREATE INDEX IF NOT EXISTS idx_mlb_games_status 
ON markets (status, category) 
WHERE category = 'sports' AND description LIKE 'MLB%';

-- Update World Series Champion 2025 volume
UPDATE markets 
SET volume = 5000000
WHERE title = 'World Series Champion 2025';

-- Update American League Winner 2025 volume
UPDATE markets
SET volume = 75000
WHERE title = 'American League Winner 2025';

-- Update National League Winner 2025 volume
UPDATE markets
SET volume = 125000
WHERE title = 'National League Winner 2025';

-- Add function to track MLB market volume
CREATE OR REPLACE FUNCTION update_mlb_market_volume()
RETURNS TRIGGER AS $$
BEGIN
  -- Update market volume based on all active bets
  WITH market_volume AS (
    SELECT COALESCE(SUM(amount), 0) as total_volume
    FROM bets
    WHERE market_id = NEW.market_id
    AND status = 'active'
  )
  UPDATE markets
  SET 
    volume = market_volume.total_volume,
    updated_at = now()
  FROM market_volume
  WHERE id = NEW.market_id
  AND category = 'sports'
  AND (
    title LIKE '%World Series%' OR
    title LIKE '%League Winner%'
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for MLB volume updates
DROP TRIGGER IF EXISTS update_mlb_volume_trigger ON bets;
CREATE TRIGGER update_mlb_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_mlb_market_volume();

-- Add better indexes for MLB market lookups
CREATE INDEX IF NOT EXISTS idx_mlb_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_mlb_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND (
  title LIKE '%World Series%' OR
  title LIKE '%League Winner%'
);