/*
  # Fix MLB Market Volume Tracking

  1. Changes
    - Add better volume calculation for MLB markets
    - Update existing MLB market volumes
    - Add proper indexes and triggers
*/

-- Drop existing MLB volume trigger if exists
DROP TRIGGER IF EXISTS update_mlb_volume_trigger ON bets;

-- Create improved MLB volume calculation function
CREATE OR REPLACE FUNCTION update_mlb_market_volume()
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

  -- Only process MLB markets
  IF v_market_title NOT LIKE '%World Series%' 
     AND v_market_title NOT LIKE '%League Winner%' THEN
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
    'MLB_VOLUME_UPDATE',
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

-- Create trigger for MLB volume updates
CREATE TRIGGER update_mlb_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_mlb_market_volume();

-- Update World Series Champion 2025 volume
UPDATE markets 
SET volume = (
  SELECT COALESCE(SUM(amount), 0)
  FROM bets
  WHERE market_id = markets.id
  AND status = 'active'
)
WHERE title = 'World Series Champion 2025';

-- Add function to get MLB market volume
CREATE OR REPLACE FUNCTION get_mlb_market_volume(p_market_id uuid)
RETURNS numeric AS $$
BEGIN
  RETURN COALESCE(
    (
      SELECT SUM(amount)
      FROM bets
      WHERE market_id = p_market_id
      AND status = 'active'
    ),
    0
  );
END;
$$ LANGUAGE plpgsql;

-- Add better indexes for MLB market lookups
DROP INDEX IF EXISTS idx_mlb_market_volume;
CREATE INDEX idx_mlb_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

DROP INDEX IF EXISTS idx_mlb_market_title;
CREATE INDEX idx_mlb_market_title 
ON markets (title, category) 
WHERE category = 'sports' AND (
  title LIKE '%World Series%' OR
  title LIKE '%League Winner%'
);

-- Add validation function for MLB bets
CREATE OR REPLACE FUNCTION validate_mlb_bet(
  p_market_id uuid,
  p_amount numeric
)
RETURNS boolean AS $$
BEGIN
  -- Validate bet amount
  IF p_amount <= 0 THEN
    RETURN false;
  END IF;

  -- Validate market status
  RETURN EXISTS (
    SELECT 1 
    FROM markets
    WHERE id = p_market_id
    AND status = 'active'
    AND category = 'sports'
    AND (
      title LIKE '%World Series%' OR
      title LIKE '%League Winner%'
    )
  );
END;
$$ LANGUAGE plpgsql;