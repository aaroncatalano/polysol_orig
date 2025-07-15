-- Update Bitcoin Price market volume
UPDATE markets 
SET volume = 4250000
WHERE title = 'What price will Bitcoin hit by April 28?';

-- Ensure all outcomes are active
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'What price will Bitcoin hit by April 28?'
)
UPDATE outcomes
SET status = 'active'
WHERE market_id IN (SELECT id FROM btc_market);

-- Add better indexes for crypto market lookups
CREATE INDEX IF NOT EXISTS idx_crypto_market_title 
ON markets (title, category) 
WHERE category = 'crypto';

CREATE INDEX IF NOT EXISTS idx_crypto_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

-- Ensure crypto volume tracking is enabled
DROP TRIGGER IF EXISTS update_crypto_volume_trigger ON bets;
CREATE TRIGGER update_crypto_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_crypto_market_volume();