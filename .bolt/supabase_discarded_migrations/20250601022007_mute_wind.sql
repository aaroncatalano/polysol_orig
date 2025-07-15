/*
  # Fix Bitcoin Prediction Market Outcome Lookup

  1. Changes
    - Fix outcome lookup for Bitcoin prediction market
    - Ensure outcomes are correctly named and active
    - Add better error handling for outcome validation
*/

-- Fix Bitcoin Prediction market
DO $$ 
DECLARE
  v_market_id uuid;
  v_yes_outcome_id uuid;
  v_no_outcome_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Will Bitcoin price go over $120K by June 25th?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Bitcoin Prediction market ID: %', v_market_id;
  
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
      'Will Bitcoin price go over $120K by June 25th?',
      'Will the price of Bitcoin (BTC) exceed $120,000 at any point before June 25th, 2025? Market resolves to YES if the price on any major exchange exceeds $120,000 before the end date.',
      'crypto',
      now(),
      '2025-06-25T23:59:59Z',
      'active',
      3750000
    )
    RETURNING id INTO v_market_id;
    
    RAISE NOTICE 'Created new market with ID: %', v_market_id;
  ELSE
    -- Update existing market to ensure it's active
    UPDATE markets 
    SET 
      status = 'active',
      volume = 3750000,
      updated_at = now()
    WHERE id = v_market_id;
    
    RAISE NOTICE 'Updated existing market with ID: %', v_market_id;
  END IF;
  
  -- Safely delete outcomes and their bets
  PERFORM safe_delete_outcomes(v_market_id);
  
  -- Add outcomes with proper odds
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  VALUES 
    (v_market_id, 'Yes', 0.60, 'active'),
    (v_market_id, 'No', 0.40, 'active')
  RETURNING id, name INTO v_yes_outcome_id, v_no_outcome_id;
  
  RAISE NOTICE 'Created outcomes: Yes (%), No (%)', v_yes_outcome_id, v_no_outcome_id;
  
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
    (v_market_id, v_yes_outcome_id, 2250000, 2250000, 1.0, 'active', 'initial_volume_btc_prediction_yes_' || extract(epoch from now())),
    (v_market_id, v_no_outcome_id, 1500000, 1500000, 1.0, 'active', 'initial_volume_btc_prediction_no_' || extract(epoch from now()));
  
  -- Log the creation in audit logs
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
      'market_title', 'Will Bitcoin price go over $120K by June 25th?',
      'fix_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Yes', 'odds', 0.60, 'id', v_yes_outcome_id),
        jsonb_build_object('name', 'No', 'odds', 0.40, 'id', v_no_outcome_id)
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

-- Improve validate_bet_placement function to better handle Yes/No outcomes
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
  v_outcome_name text;
  v_available_outcomes text;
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

  -- Get all available outcomes for this market for better error messages
  SELECT string_agg(name, ', ') INTO v_available_outcomes
  FROM outcomes
  WHERE market_id = p_market_id
  AND status = 'active';
  
  RAISE NOTICE 'Available outcomes: %', v_available_outcomes;

  -- Get outcome ID with multiple fallback methods
  BEGIN
    -- 1. Try exact match first
    SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
    FROM outcomes o
    WHERE o.market_id = p_market_id
    AND o.name = p_outcome_name
    AND o.status = 'active';
    
    -- 2. If not found, try case-insensitive match
    IF v_outcome_id IS NULL THEN
      SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
      FROM outcomes o
      WHERE o.market_id = p_market_id
      AND LOWER(o.name) = LOWER(p_outcome_name)
      AND o.status = 'active';
    END IF;
    
    -- 3. If still not found, try partial match
    IF v_outcome_id IS NULL THEN
      SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
      FROM outcomes o
      WHERE o.market_id = p_market_id
      AND (
        o.name ILIKE '%' || p_outcome_name || '%' OR
        p_outcome_name ILIKE '%' || o.name || '%'
      )
      AND o.status = 'active'
      LIMIT 1;
    END IF;
    
    -- 4. If still not found, try special cases
    IF v_outcome_id IS NULL THEN
      -- Handle Yes/No vs Up/Down
      IF p_outcome_name = 'Yes' OR p_outcome_name = 'Up' THEN
        SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
        FROM outcomes o
        WHERE o.market_id = p_market_id
        AND (o.name = 'Yes' OR o.name = 'Up')
        AND o.status = 'active'
        LIMIT 1;
      ELSIF p_outcome_name = 'No' OR p_outcome_name = 'Down' THEN
        SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
        FROM outcomes o
        WHERE o.market_id = p_market_id
        AND (o.name = 'No' OR o.name = 'Down')
        AND o.status = 'active'
        LIMIT 1;
      END IF;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    -- Log the error but continue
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
      'matched_outcome', v_outcome_name,
      'wallet_address', p_wallet_address,
      'outcome_id', v_outcome_id,
      'market_status', v_market_status,
      'debug_info', v_debug_info
    )
  );

  -- Return validation result with better error handling
  IF v_outcome_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Outcome not found. Available outcomes: ' || v_available_outcomes,
      'user_id', v_user_id,
      'debug_info', v_debug_info
    );
  ELSE
    RETURN jsonb_build_object(
      'valid', true,
      'user_id', v_user_id,
      'outcome_id', v_outcome_id,
      'matched_outcome', v_outcome_name,
      'debug_info', v_debug_info
    );
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better indexes for crypto market lookups
CREATE INDEX IF NOT EXISTS idx_btc_prediction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%120K%';

CREATE INDEX IF NOT EXISTS idx_btc_prediction_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_bitcoin_prediction_market()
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
  WHERE m.title = 'Will Bitcoin price go over $120K by June 25th?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_bitcoin_prediction_market();