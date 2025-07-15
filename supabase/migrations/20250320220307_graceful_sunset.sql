/*
  # Fix Market Volume Calculation

  1. Changes
    - Add better volume calculation function
    - Add trigger to update volume on bet changes
    - Add index for faster volume queries
*/

-- Drop existing function and trigger
DROP TRIGGER IF EXISTS update_market_volume_trigger ON bets;
DROP FUNCTION IF EXISTS update_market_volume();

-- Create improved volume calculation function
CREATE OR REPLACE FUNCTION update_market_volume()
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
      'amount', NEW.amount,
      'new_volume', (
        SELECT volume 
        FROM markets 
        WHERE id = NEW.market_id
      )
    )
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for volume updates
CREATE TRIGGER update_market_volume_trigger
  AFTER INSERT OR UPDATE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_market_volume();

-- Add better index for volume calculations
DROP INDEX IF EXISTS idx_bets_market_volume;
CREATE INDEX idx_bets_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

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