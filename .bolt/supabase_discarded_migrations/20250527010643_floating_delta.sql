-- Fix Bitcoin Up/Down market for May 28, 2025
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_count integer;
  v_up_outcome_id uuid;
  v_down_outcome_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Up or Down on May 28, 2025?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Bitcoin Up/Down May 28, 2025 market ID: %', v_market_id;
  
  -- If market doesn't exist, create it
  IF v_market_id IS NULL THEN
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
    RETURNING id INTO v_market_id;
    
    RAISE NOTICE 'Created new market with ID: %', v_market_id;
  ELSE
    -- Update existing market to ensure it's active
    UPDATE markets 
    SET 
      status = 'active',
      volume = 2250000,
      updated_at = now()
    WHERE id = v_market_id;
    
    RAISE NOTICE 'Updated existing market with ID: %', v_market_id;
  END IF;
  
  -- Count existing outcomes
  SELECT COUNT(*) INTO v_outcome_count
  FROM outcomes
  WHERE market_id = v_market_id;
  
  RAISE NOTICE 'Existing outcome count: %', v_outcome_count;
  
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
    (v_market_id, 'Down', 0.40, 'active')
  RETURNING id, name INTO v_up_outcome_id, v_down_outcome_id;
  
  RAISE NOTICE 'Created new outcomes: Up (%), Down (%)', v_up_outcome_id, v_down_outcome_id;
  
  -- Delete existing bets to avoid duplicates
  DELETE FROM bets
  WHERE market_id = v_market_id;
  
  -- Initialize market volumes
  INSERT INTO bets (
    market_id,
    outcome_id,
    amount,
    shares,
    entry_price,
    status,
    transaction_hash
  )
  VALUES
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Up'), 1350000, 1350000, 1.0, 'active', 'initial_volume_btc_updown_may28_2025_up_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Down'), 900000, 900000, 1.0, 'active', 'initial_volume_btc_updown_may28_2025_down_' || extract(epoch from now()));
  
  -- Log the creation in audit logs
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_CREATION_FIXED',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Bitcoin Up or Down on May 28, 2025?',
      'fix_time', now(),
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
  
  -- Print the outcomes for verification
  RAISE NOTICE 'Final outcomes:';
  FOR r IN (
    SELECT id, name, odds, status
    FROM outcomes
    WHERE market_id = v_market_id
  ) LOOP
    RAISE NOTICE 'ID: %, Name: %, Odds: %, Status: %', r.id, r.name, r.odds, r.status;
  END LOOP;
  
  -- Update market volume based on bets
  UPDATE markets
  SET volume = (
    SELECT COALESCE(SUM(amount), 0)
    FROM bets
    WHERE market_id = v_market_id
    AND status = 'active'
  )
  WHERE id = v_market_id;
END $$;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_may28_2025_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on May 28%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_may28_2025_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_bitcoin_updown_may28_market()
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_build_object(
    'market_id', m.id,
    'title', m.title,
    'status', m.status,
    'volume', m.volume,
    'outcomes', jsonb_agg(jsonb_build_object(
      'id', o.id,
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    ))
  )
  INTO v_market_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin Up or Down on May 28, 2025?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_bitcoin_updown_may28_market();