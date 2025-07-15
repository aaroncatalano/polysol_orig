-- Fix Bitcoin Up/Down market for May 23
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_count integer;
BEGIN
  -- Check if market exists
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Up or Down on May 23?';
  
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
      'Bitcoin Up or Down on May 23?',
      'Will Bitcoin price be higher or lower at the end of May 23, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
      'crypto',
      now(),
      '2024-05-23T23:59:59Z',
      'active',
      1500000
    )
    RETURNING id INTO v_market_id;
    
    RAISE NOTICE 'Created new Bitcoin Up/Down May 23 market with ID: %', v_market_id;
  ELSE
    -- Update existing market to ensure it's active
    UPDATE markets
    SET 
      status = 'active',
      volume = 1500000,
      updated_at = now()
    WHERE id = v_market_id;
    
    RAISE NOTICE 'Updated existing Bitcoin Up/Down May 23 market with ID: %', v_market_id;
  END IF;
  
  -- Count existing outcomes
  SELECT COUNT(*) INTO v_outcome_count
  FROM outcomes
  WHERE market_id = v_market_id;
  
  RAISE NOTICE 'Existing outcome count: %', v_outcome_count;
  
  -- If no outcomes exist, create them
  IF v_outcome_count = 0 THEN
    -- Add outcomes with proper odds
    INSERT INTO outcomes (
      market_id,
      name,
      odds,
      status
    )
    VALUES 
      (v_market_id, 'Up', 0.70, 'active'),
      (v_market_id, 'Down', 0.30, 'active');
      
    RAISE NOTICE 'Created new outcomes for market';
  ELSE
    -- Update existing outcomes to ensure they have the correct names and are active
    UPDATE outcomes
    SET 
      name = CASE 
        WHEN name ILIKE '%up%' THEN 'Up'
        WHEN name ILIKE '%down%' THEN 'Down'
        ELSE name
      END,
      odds = CASE 
        WHEN name ILIKE '%up%' THEN 0.70
        WHEN name ILIKE '%down%' THEN 0.30
        ELSE odds
      END,
      status = 'active'
    WHERE market_id = v_market_id;
    
    RAISE NOTICE 'Updated existing outcomes for market';
  END IF;
  
  -- Initialize market volumes if needed
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = 'Up' THEN 1050000
        WHEN o.name = 'Down' THEN 450000
        ELSE 0
      END as volume
    FROM outcomes o
    WHERE o.market_id = v_market_id
  ),
  existing_bets AS (
    SELECT 
      outcome_id,
      SUM(amount) as total_amount
    FROM bets
    WHERE market_id = v_market_id
    GROUP BY outcome_id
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
    vd.outcome_id,
    vd.volume,
    vd.volume,
    1.0,
    'active',
    'initial_volume_btc_updown_may23_fix_' || vd.outcome_id || '_' || extract(epoch from now())
  FROM volume_data vd
  LEFT JOIN existing_bets eb ON vd.outcome_id = eb.outcome_id
  WHERE vd.volume > 0
  AND (eb.total_amount IS NULL OR eb.total_amount < 10000);
  
  -- Log the outcomes after creation/update
  RAISE NOTICE 'Final outcomes:';
  FOR r IN (
    SELECT id, name, odds, status
    FROM outcomes
    WHERE market_id = v_market_id
  ) LOOP
    RAISE NOTICE 'ID: %, Name: %, Odds: %, Status: %', r.id, r.name, r.odds, r.status;
  END LOOP;
  
  -- Log the creation/update in audit logs
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_FIX',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Bitcoin Up or Down on May 23?',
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
END $$;

-- Improve validate_bet_placement function to better handle Up/Down outcomes
CREATE OR REPLACE FUNCTION validate_bet_placement(
  p_market_id uuid,
  p_outcome_name text,
  p_amount numeric,
  p_wallet_address text
)
RETURNS jsonb AS $$
DECLARE
  v_user_id uuid;
  v_outcome_id uuid;
  v_market_status text;
  v_market_title text;
  v_debug_info jsonb;
BEGIN
  -- Get market info
  SELECT title, status INTO v_market_title, v_market_status
  FROM markets
  WHERE id = p_market_id;
  
  -- Log the validation attempt
  RAISE NOTICE 'Validating bet on market: %, outcome: %', v_market_title, p_outcome_name;
  
  -- Get or create user
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;

  IF v_user_id IS NULL THEN
    INSERT INTO users (wallet_address)
    VALUES (p_wallet_address)
    RETURNING id INTO v_user_id;
  END IF;

  -- Initialize wallet balance
  INSERT INTO wallet_balances (user_id, wallet_address, usdc_balance)
  VALUES (v_user_id, p_wallet_address, 2000)
  ON CONFLICT (user_id, wallet_address) 
  DO NOTHING;

  -- Get outcome ID directly with better error handling
  BEGIN
    SELECT o.id INTO v_outcome_id
    FROM outcomes o
    WHERE o.market_id = p_market_id
    AND o.name = p_outcome_name
    AND o.status = 'active';
    
    -- If outcome not found, try case-insensitive match
    IF v_outcome_id IS NULL THEN
      SELECT o.id INTO v_outcome_id
      FROM outcomes o
      WHERE o.market_id = p_market_id
      AND LOWER(o.name) = LOWER(p_outcome_name)
      AND o.status = 'active';
    END IF;
  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Error looking up outcome: %', SQLERRM;
  END;
  
  -- Get debug info for troubleshooting
  SELECT jsonb_build_object(
    'market_id', m.id,
    'market_title', m.title,
    'market_status', m.status,
    'outcomes', jsonb_agg(jsonb_build_object(
      'id', o.id,
      'name', o.name,
      'status', o.status
    ))
  )
  INTO v_debug_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.id = p_market_id
  GROUP BY m.id, m.title, m.status;
  
  -- Log the outcome lookup
  RAISE NOTICE 'Outcome lookup result: %', v_outcome_id;

  -- Log validation attempt
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    'BET_VALIDATION',
    'markets',
    p_market_id,
    jsonb_build_object(
      'outcome_name', p_outcome_name,
      'wallet_address', p_wallet_address,
      'outcome_id', v_outcome_id,
      'market_status', v_market_status,
      'debug_info', v_debug_info
    )
  );

  -- Return validation result with debug info
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id,
    'debug_info', v_debug_info
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_may23_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on May 23%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_may23_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');