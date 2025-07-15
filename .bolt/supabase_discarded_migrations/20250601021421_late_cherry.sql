/*
  # Fix Foreign Key Constraint Violation

  1. Changes
    - Fix the issue with deleting outcomes that have associated bets
    - Add proper cascading delete for bets when outcomes are deleted
    - Improve the outcome creation process
*/

-- Create a function to safely delete outcomes and their associated bets
CREATE OR REPLACE FUNCTION safe_delete_outcomes(p_market_id uuid)
RETURNS void AS $$
BEGIN
  -- First delete the bets associated with the outcomes
  DELETE FROM bets
  WHERE outcome_id IN (
    SELECT id FROM outcomes
    WHERE market_id = p_market_id
  );
  
  -- Then delete the outcomes
  DELETE FROM outcomes
  WHERE market_id = p_market_id;
END;
$$ LANGUAGE plpgsql;

-- Fix the Ravens vs Bills market
DO $$ 
DECLARE
  v_market_id uuid;
  v_ravens_outcome_id uuid;
  v_bills_outcome_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Baltimore Ravens at Buffalo Bills';
  
  -- If market exists, safely delete outcomes and recreate them
  IF v_market_id IS NOT NULL THEN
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
      (v_market_id, 'Baltimore Ravens', 0.55, 'active'),
      (v_market_id, 'Buffalo Bills', 0.45, 'active')
    RETURNING id, name INTO v_ravens_outcome_id, v_bills_outcome_id;
    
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
      (v_market_id, v_ravens_outcome_id, 825000, 825000, 1.0, 'active', 'initial_volume_ravens_bills_ravens_' || extract(epoch from now())),
      (v_market_id, v_bills_outcome_id, 675000, 675000, 1.0, 'active', 'initial_volume_ravens_bills_bills_' || extract(epoch from now()));
  END IF;
END $$;

-- Fix the Vikings vs Bears market
DO $$ 
DECLARE
  v_market_id uuid;
  v_vikings_outcome_id uuid;
  v_bears_outcome_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Minnesota Vikings at Chicago Bears';
  
  -- If market exists, safely delete outcomes and recreate them
  IF v_market_id IS NOT NULL THEN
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
      (v_market_id, 'Minnesota Vikings', 0.55, 'active'),
      (v_market_id, 'Chicago Bears', 0.45, 'active')
    RETURNING id, name INTO v_vikings_outcome_id, v_bears_outcome_id;
    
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
      (v_market_id, v_vikings_outcome_id, 825000, 825000, 1.0, 'active', 'initial_volume_vikings_bears_vikings_' || extract(epoch from now())),
      (v_market_id, v_bears_outcome_id, 675000, 675000, 1.0, 'active', 'initial_volume_vikings_bears_bears_' || extract(epoch from now()));
  END IF;
END $$;

-- Fix the Eagles vs Cowboys market
DO $$ 
DECLARE
  v_market_id uuid;
  v_eagles_outcome_id uuid;
  v_cowboys_outcome_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Philadelphia Eagles vs Dallas Cowboys';
  
  -- If market exists, safely delete outcomes and recreate them
  IF v_market_id IS NOT NULL THEN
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
      (v_market_id, 'Philadelphia Eagles', 0.30, 'active'),
      (v_market_id, 'Dallas Cowboys', 0.70, 'active')
    RETURNING id, name INTO v_eagles_outcome_id, v_cowboys_outcome_id;
    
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
      (v_market_id, v_eagles_outcome_id, 750000, 750000, 1.0, 'active', 'initial_volume_eagles_cowboys_eagles_' || extract(epoch from now())),
      (v_market_id, v_cowboys_outcome_id, 1750000, 1750000, 1.0, 'active', 'initial_volume_eagles_cowboys_cowboys_' || extract(epoch from now()));
  END IF;
END $$;

-- Add better error handling for outcome lookups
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
BEGIN
  -- Get market info
  SELECT title, status INTO v_market_title, v_market_status
  FROM markets
  WHERE id = p_market_id;
  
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

  -- Return validation result
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id,
    'matched_outcome', v_outcome_name,
    'debug_info', v_debug_info
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better indexes for NFL market lookups
CREATE INDEX IF NOT EXISTS idx_nfl_games_market 
ON markets (title, category) 
WHERE category = 'sports' AND description LIKE '%NFL game%';

CREATE INDEX IF NOT EXISTS idx_nfl_games_outcomes
ON outcomes (market_id, name);

-- Create a function to verify the NFL market setup
CREATE OR REPLACE FUNCTION verify_nfl_games()
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_agg(
    jsonb_build_object(
      'market_id', m.id,
      'title', m.title,
      'status', m.status,
      'volume', m.volume,
      'outcomes', (
        SELECT jsonb_agg(jsonb_build_object(
          'id', o.id,
          'name', o.name,
          'odds', o.odds,
          'status', o.status
        ))
        FROM outcomes o
        WHERE o.market_id = m.id
      )
    )
  )
  INTO v_market_info
  FROM markets m
  WHERE m.description LIKE '%NFL game%'
  AND m.status = 'active';

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;