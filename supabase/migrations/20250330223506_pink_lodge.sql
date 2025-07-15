-- Verify and fix Romania market status
DO $$ 
DECLARE
  v_market_id uuid;
  v_odds_sum numeric;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Romania Presidential Election Winner';

  -- Calculate sum of odds
  SELECT SUM(odds) INTO v_odds_sum
  FROM outcomes
  WHERE market_id = v_market_id;

  -- Ensure market is active and visible
  UPDATE markets 
  SET 
    status = 'active',
    volume = 4000000,
    updated_at = now()
  WHERE id = v_market_id;

  -- Ensure all outcomes are active
  UPDATE outcomes 
  SET status = 'active'
  WHERE market_id = v_market_id;

  -- Log verification
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    'MARKET_VERIFICATION',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Romania Presidential Election Winner',
      'odds_sum', v_odds_sum,
      'verification_time', now()
    )
  );
END $$;

-- Add index for faster market lookups
CREATE INDEX IF NOT EXISTS idx_markets_title_status 
ON markets (title, status);

-- Verify the market is properly configured
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  SUM(o.odds) as total_odds,
  array_agg(o.name) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Romania Presidential Election Winner'
GROUP BY m.id, m.title, m.status, m.volume;