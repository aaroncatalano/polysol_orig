/*
  # Fix Volume Calculation

  1. Changes
    - Add better volume calculation function
    - Add trigger to update volume on bet changes
    - Add audit logging for volume updates
    - Recalculate all market volumes
*/

-- Drop existing function and trigger to avoid conflicts
DROP TRIGGER IF EXISTS update_market_volume_trigger ON bets;
DROP FUNCTION IF EXISTS update_market_volume();

-- Create improved volume calculation function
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

-- Create trigger for volume updates
CREATE TRIGGER update_market_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_market_volume();

-- Add better indexes for volume calculations
DROP INDEX IF EXISTS idx_bets_market_volume;
CREATE INDEX idx_bets_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX idx_bets_market_status
ON bets (market_id, status);

-- Recalculate volumes for all markets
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

-- Add function to get market volume
CREATE OR REPLACE FUNCTION get_market_volume(p_market_id uuid)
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