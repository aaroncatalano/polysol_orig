-- Create Bitcoin Up/Down market for May 24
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
  'Bitcoin Up or Down on May 24?',
  'Will Bitcoin price be higher or lower at the end of May 24, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-24T23:59:59Z',
  'active',
  1750000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = 1750000;

-- Get the market ID
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_count integer;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Up or Down on May 24?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Bitcoin Up/Down May 24 market ID: %', v_market_id;
  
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
    (v_market_id, 'Up', 0.65, 'active'),
    (v_market_id, 'Down', 0.35, 'active');
    
  RAISE NOTICE 'Created new outcomes for market';
  
  -- Initialize market volumes
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = 'Up' THEN 1137500
        WHEN o.name = 'Down' THEN 612500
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
    'initial_volume_btc_updown_may24_' || outcome_id || '_' || extract(epoch from now())
  FROM volume_data
  WHERE volume > 0;
  
  -- Log the outcomes after creation
  RAISE NOTICE 'Final outcomes:';
  FOR r IN (
    SELECT id, name, odds, status
    FROM outcomes
    WHERE market_id = v_market_id
  ) LOOP
    RAISE NOTICE 'ID: %, Name: %, Odds: %, Status: %', r.id, r.name, r.odds, r.status;
  END LOOP;
  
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
      'market_title', 'Bitcoin Up or Down on May 24?',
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
CREATE INDEX IF NOT EXISTS idx_btc_updown_may24_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on May 24%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_may24_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');