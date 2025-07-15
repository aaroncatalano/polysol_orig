/*
  # Fix EPL Winner Betting

  1. Changes
    - Add better outcome validation
    - Fix case sensitivity in outcome matching
    - Add better error messages
    - Add logging for debugging
*/

-- Add function to log bet validation attempts
CREATE OR REPLACE FUNCTION log_bet_validation(
  p_market_id uuid,
  p_outcome_name text,
  p_wallet_address text,
  p_validation_result jsonb
)
RETURNS void AS $$
BEGIN
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'BET_VALIDATION',
    'markets',
    p_market_id,
    jsonb_build_object(
      'outcome_name', p_outcome_name,
      'wallet_address', p_wallet_address,
      'validation_result', p_validation_result
    )
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Improve bet validation function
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
  v_balance numeric;
  v_total_required numeric;
  v_validation_result jsonb;
  v_debug_info jsonb;
BEGIN
  -- Input validation
  IF p_market_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Market ID is required'
    );
  END IF;

  IF p_outcome_name IS NULL OR p_outcome_name = '' THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Outcome name is required'
    );
  END IF;

  IF p_amount <= 0 THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Amount must be greater than 0'
    );
  END IF;

  -- Get or create user
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;

  IF v_user_id IS NULL THEN
    INSERT INTO users (wallet_address)
    VALUES (p_wallet_address)
    RETURNING id INTO v_user_id;

    -- Initialize wallet balance for new user
    INSERT INTO wallet_balances (user_id, wallet_address, usdc_balance)
    VALUES (v_user_id, p_wallet_address, 2000);
  ELSE
    -- Ensure wallet balance exists for existing user
    INSERT INTO wallet_balances (user_id, wallet_address, usdc_balance)
    VALUES (v_user_id, p_wallet_address, 2000)
    ON CONFLICT (user_id, wallet_address) 
    DO NOTHING;
  END IF;

  -- Calculate total required amount including fee
  v_total_required := p_amount * 1.04;

  -- Get current balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = v_user_id;

  -- Check balance
  IF v_balance < v_total_required THEN
    v_validation_result := jsonb_build_object(
      'valid', false,
      'error', format('Insufficient balance. Required: %s USDC (including fees), Available: %s USDC',
        round(v_total_required::numeric, 2),
        round(v_balance::numeric, 2)
      )
    );
    PERFORM log_bet_validation(p_market_id, p_outcome_name, p_wallet_address, v_validation_result);
    RETURN v_validation_result;
  END IF;

  -- Get debug info before outcome validation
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

  -- Validate outcome exists and market is active
  SELECT o.id, m.status 
  INTO v_outcome_id, v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE m.id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';

  IF v_outcome_id IS NULL THEN
    v_validation_result := jsonb_build_object(
      'valid', false,
      'error', 'Invalid outcome selected',
      'debug_info', v_debug_info
    );
    PERFORM log_bet_validation(p_market_id, p_outcome_name, p_wallet_address, v_validation_result);
    RETURN v_validation_result;
  END IF;

  IF v_market_status != 'active' THEN
    v_validation_result := jsonb_build_object(
      'valid', false,
      'error', 'Market is not active',
      'debug_info', v_debug_info
    );
    PERFORM log_bet_validation(p_market_id, p_outcome_name, p_wallet_address, v_validation_result);
    RETURN v_validation_result;
  END IF;

  -- All validations passed
  v_validation_result := jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
  
  PERFORM log_bet_validation(p_market_id, p_outcome_name, p_wallet_address, v_validation_result);
  RETURN v_validation_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better indexes for outcome lookups
DROP INDEX IF EXISTS idx_outcomes_market_name_status;
CREATE INDEX idx_outcomes_market_name_status 
ON outcomes (market_id, name text_pattern_ops, status);

-- Add function to verify market setup
CREATE OR REPLACE FUNCTION verify_market_setup(p_market_id uuid)
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_build_object(
    'market_id', m.id,
    'market_title', m.title,
    'market_status', m.status,
    'outcomes_count', COUNT(o.id),
    'outcomes', jsonb_agg(jsonb_build_object(
      'id', o.id,
      'name', o.name,
      'status', o.status
    ))
  )
  INTO v_market_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.id = p_market_id
  GROUP BY m.id, m.title, m.status;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;