/*
  # Add Ethereum Price Event for April 29

  1. New Market
    - Add Ethereum price prediction market for April 29
    - Add outcomes with specified volumes
    - Apply volume tracking
*/

-- Create Ethereum Price market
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
  'What price will Ethereum hit by April 29?',
  'What will be the highest price that Ethereum (ETH) reaches by April 29, 2025? Market resolves to the highest price reached on major exchanges.',
  'crypto',
  now(),
  '2025-04-29T23:59:59Z',
  'active',
  3359200
)
ON CONFLICT (title) DO UPDATE
SET volume = EXCLUDED.volume;

-- Add outcomes with volumes
WITH eth_market AS (
  SELECT id FROM markets WHERE title = 'What price will Ethereum hit by April 29?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  eth_market.id,
  name,
  odds,
  'active'
FROM eth_market,
(VALUES 
  ('$6,000', 0.15),
  ('$5,000', 0.12),
  ('$4,500', 0.10),
  ('$3,500', 0.001),
  ('$3,000', 0.001),
  ('$2,800', 0.001),
  ('$2,600', 0.01),
  ('$2,000', 0.08),
  ('$1,900', 0.07),
  ('$1,800', 0.06),
  ('$1,500', 0.01),
  ('$1,000', 0.001)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET odds = EXCLUDED.odds;

-- Create function to track crypto market volume
CREATE OR REPLACE FUNCTION update_crypto_market_volume()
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

  -- Only process crypto price markets
  IF v_market_title NOT LIKE 'What price will%' THEN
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
    'CRYPTO_VOLUME_UPDATE',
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

-- Create trigger for crypto volume updates
DROP TRIGGER IF EXISTS update_crypto_volume_trigger ON bets;
CREATE TRIGGER update_crypto_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_crypto_market_volume();

-- Add better indexes for crypto market lookups
CREATE INDEX IF NOT EXISTS idx_crypto_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_crypto_market_title 
ON markets (title, category) 
WHERE category = 'crypto';

-- Update initial volumes by creating bets
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = '$3,000' THEN 555863
      WHEN o.name = '$2,800' THEN 515967
      WHEN o.name = '$2,600' THEN 894102
      WHEN o.name = '$1,500' THEN 795550
      WHEN o.name = '$1,000' THEN 597718
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Ethereum hit by April 29?'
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
  vd.market_id,
  vd.outcome_id,
  vd.volume,
  vd.volume,
  1.0,
  'active',
  'initial_volume_' || vd.outcome_id
FROM volume_data vd
WHERE vd.volume > 0;