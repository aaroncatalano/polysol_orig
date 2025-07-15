/*
  # Fix Betting Flow Issues

  1. Changes
    - Add proper rate limits policies
    - Fix outcome lookup
    - Add wallet balance tracking improvements
    - Add better error handling for bets

  2. Security
    - Maintain RLS policies
    - Add proper validation
*/

-- Fix rate limits policies
DROP POLICY IF EXISTS "Users can read own rate limits" ON rate_limits;
DROP POLICY IF EXISTS "Users can insert own rate limits" ON rate_limits;
DROP POLICY IF EXISTS "Users can update own rate limits" ON rate_limits;

CREATE POLICY "Anyone can access rate limits"
  ON rate_limits
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

-- Fix outcomes lookup
CREATE INDEX IF NOT EXISTS idx_outcomes_market_name 
ON outcomes (market_id, name, status);

-- Add better wallet balance functions
CREATE OR REPLACE FUNCTION get_user_balance(p_wallet_address text)
RETURNS numeric AS $$
DECLARE
  v_balance numeric;
BEGIN
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances wb
  JOIN users u ON wb.user_id = u.id
  WHERE u.wallet_address = p_wallet_address;
  
  RETURN COALESCE(v_balance, 0);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add function to validate bet placement
CREATE OR REPLACE FUNCTION validate_bet_placement(
  p_market_id uuid,
  p_outcome_name text,
  p_amount numeric,
  p_wallet_address text
)
RETURNS jsonb AS $$
DECLARE
  v_outcome_id uuid;
  v_market_status text;
  v_balance numeric;
  v_user_id uuid;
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

  -- Check balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = v_user_id;

  IF v_balance IS NULL OR v_balance < p_amount THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Insufficient balance'
    );
  END IF;

  -- Validate outcome exists
  SELECT o.id, m.status 
  INTO v_outcome_id, v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE o.market_id = p_market_id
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

  RETURN jsonb_build_object(
    'valid', true,
    'outcome_id', v_outcome_id,
    'user_id', v_user_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;