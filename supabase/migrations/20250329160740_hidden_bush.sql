/*
  # Fix Market Volume Tracking

  1. Changes
    - Add unified volume tracking function
    - Update initial volumes for all markets
    - Add better indexes for volume queries
*/

-- Create unified volume tracking function
CREATE OR REPLACE FUNCTION update_market_volume()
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

-- Create unified trigger for volume updates
DROP TRIGGER IF EXISTS update_market_volume_trigger ON bets;
CREATE TRIGGER update_market_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_market_volume();

-- Add better indexes for volume queries
CREATE INDEX IF NOT EXISTS idx_bets_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_markets_title_status 
ON markets (title, status);

-- Update initial volumes for all markets
UPDATE markets
SET volume = (
  SELECT COALESCE(SUM(amount), 0)
  FROM bets
  WHERE bets.market_id = markets.id
  AND bets.status = 'active'
)
WHERE title IN (
  'Champions League Winner 2025',
  'What price will Bitcoin hit by April 28?',
  'What price will Ethereum hit by April 29?',
  'Russia and Ukraine agree to ceasefire by June 29 2025',
  'Will Trump pardon by July 1st 2025?'
);