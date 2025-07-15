/*
  # Add Bitcoin Up/Down Market for May 28, 2025
  
  1. New Market
    - Add Bitcoin Up/Down market for May 28, 2025
    - Add Up/Down outcomes with 60%/40% odds
    - Initialize market volume
*/

-- Create Bitcoin Up/Down market for May 28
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
  'Bitcoin Up or Down on May 28, 2025?',
  'Will Bitcoin price be higher or lower at the end of May 28, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2025-05-28T23:59:59Z',
  'active',
  2250000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Get the market ID
DO $$ 
DECLARE
  v_market_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Up or Down on May 28, 2025?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Bitcoin Up/Down May 28, 2025 market ID: %', v_market_id;
  
  -- Delete existing outcomes to ensure clean state
  DELETE FROM outcomes
  WHERE market_id = v_market_id;
  
  -- Add outcomes with proper odds
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  VALUES 
    (v_market_id, 'Up', 0.60, 'active'),
    (v_market_id, 'Down', 0.40, 'active');
    
  -- Initialize market volumes
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = 'Up' THEN 1350000
        WHEN o.name = 'Down' THEN 900000
        ELSE 0
      END as volume
    FROM outcomes o
    WHERE o.market_id = v_market_id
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
    v_market_id,
    outcome_id,
    volume,
    volume,
    1.0,
    'active',
    'initial_volume_btc_updown_may28_2025_' || outcome_id || '_' || extract(epoch from now())
  FROM volume_data
  WHERE volume > 0;
  
  -- Log the creation in audit logs
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_CREATION',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Bitcoin Up or Down on May 28, 2025?',
      'creation_time', now(),
      'outcomes', (
        SELECT jsonb_agg(jsonb_build_object(
          'id', o.id,
          'name', o.name,
          'odds', o.odds,
          'status', o.status
        ))
        FROM outcomes o
        WHERE o.market_id = v_market_id
      )
    )
  );
END $$;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_may28_2025_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on May 28%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_may28_2025_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');