/*
  # Fix Bet Validation and Wallet Balance

  1. Changes
     - Add automatic wallet balance initialization
     - Improve bet validation logic
     - Add better error handling

  2. Security
     - Maintain existing RLS policies
     - Add proper validation checks
*/

-- Add function to ensure wallet balance exists
CREATE OR REPLACE FUNCTION ensure_wallet_balance(
  p_user_id uuid,
  p_wallet_address text
)
RETURNS void AS $$
BEGIN
  INSERT INTO wallet_balances (
    user_id,
    wallet_address,
    usdc_balance
  )
  VALUES (
    p_user_id,
    p_wallet_address,
    2000  -- Initial balance for testing
  )
  ON CONFLICT (user_id, wallet_address) 
  DO NOTHING;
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
BEGIN
  -- Get user ID
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'User not found'
    );
  END IF;

  -- Ensure wallet balance exists
  PERFORM ensure_wallet_balance(v_user_id, p_wallet_address);

  -- Get current balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = v_user_id;

  -- Validate outcome and market status
  SELECT o.id, m.status 
  INTO v_outcome_id, v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE o.market_id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';

  -- Validate outcome exists
  IF v_outcome_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Invalid outcome selected'
    );
  END IF;

  -- Validate market status
  IF v_market_status != 'active' THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Market is not active'
    );
  END IF;

  -- Validate balance
  IF v_balance < (p_amount * 1.04) THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Insufficient balance'
    );
  END IF;

  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;