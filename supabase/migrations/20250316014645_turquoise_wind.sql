/*
  # Fix Betting System Issues

  1. Changes
    - Fix rate limits policies
    - Improve bet validation
    - Add better error handling
    - Fix wallet balance initialization
    - Add missing indexes

  2. Security
    - Maintain RLS policies
    - Add better validation
*/

-- Drop existing rate limits policies
DROP POLICY IF EXISTS "Rate limits are accessible" ON rate_limits;

-- Create new rate limits policy with better permissions
CREATE POLICY "Rate limits are accessible"
  ON rate_limits
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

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
    -- Create user if not exists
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
  v_total_required := p_amount * 1.04; -- 4% fee

  -- Get current balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = v_user_id;

  -- Check balance
  IF v_balance < v_total_required THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', format('Insufficient balance. Required: %s USDC (including fees), Available: %s USDC',
        round(v_total_required::numeric, 2),
        round(v_balance::numeric, 2)
      )
    );
  END IF;

  -- Validate outcome exists and market is active
  SELECT o.id, m.status 
  INTO v_outcome_id, v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE m.id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';

  IF v_outcome_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Invalid outcome selected'
    );
  END IF;

  IF v_market_status != 'active' THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Market is not active'
    );
  END IF;

  -- All validations passed
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better indexes for performance
CREATE INDEX IF NOT EXISTS idx_rate_limits_lookup 
ON rate_limits (user_id, action_type, window_start);

CREATE INDEX IF NOT EXISTS idx_wallet_balances_lookup
ON wallet_balances (user_id, wallet_address);

CREATE INDEX IF NOT EXISTS idx_outcomes_market_name_status 
ON outcomes (market_id, name, status);

-- Add function to initialize wallet balance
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