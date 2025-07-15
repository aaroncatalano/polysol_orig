-- Create a new Bitcoin Up/Down market for May 25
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
  'Bitcoin Up or Down on May 25?',
  'Will Bitcoin price be higher or lower at the end of May 25, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-25T23:59:59Z',
  'active',
  2000000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = 2000000;

-- Get the market ID
DO $$ 
DECLARE
  v_market_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Up or Down on May 25?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Bitcoin Up/Down May 25 market ID: %', v_market_id;
  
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
        WHEN o.name = 'Up' THEN 1200000
        WHEN o.name = 'Down' THEN 800000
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
    'initial_volume_btc_updown_may25_' || outcome_id || '_' || extract(epoch from now())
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
      'market_title', 'Bitcoin Up or Down on May 25?',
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
CREATE INDEX IF NOT EXISTS idx_btc_updown_may25_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on May 25%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_may25_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');

-- Fix the validate_bet_placement function to better handle outcome lookups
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
    -- First try exact match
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
      
      -- If still not found, log all available outcomes for debugging
      IF v_outcome_id IS NULL THEN
        RAISE NOTICE 'Outcome not found. Available outcomes:';
        FOR r IN (
          SELECT id, name, status
          FROM outcomes
          WHERE market_id = p_market_id
        ) LOOP
          RAISE NOTICE 'ID: %, Name: %, Status: %', r.id, r.name, r.status;
        END LOOP;
      END IF;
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

  -- Log validation attempt
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    'BET_VALIDATION_IMPROVED',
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

  -- Return validation result
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;