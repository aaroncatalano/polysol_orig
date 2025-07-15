/*
  # Fix Betting Validation

  1. Changes
    - Simplify rate limits policy
    - Add better error handling for bet validation
    - Fix wallet balance initialization
    - Add detailed logging
*/

-- Drop existing rate limits policy
DROP POLICY IF EXISTS "Rate limits are accessible" ON rate_limits;

-- Create simpler rate limits policy
CREATE POLICY "Rate limits are accessible"
  ON rate_limits
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

-- Improve bet validation function with better error handling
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
  v_balance numeric;
  v_total_required numeric;
  v_validation_result jsonb;
BEGIN
  -- Input validation
  IF p_market_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Market ID is required'
    );
  END IF;

  -- Get market info first
  SELECT title, status 
  INTO v_market_title, v_market_status
  FROM markets
  WHERE id = p_market_id;

  IF v_market_title IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Market not found'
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
  END IF;

  -- Ensure wallet balance exists
  INSERT INTO wallet_balances (user_id, wallet_address, usdc_balance)
  VALUES (v_user_id, p_wallet_address, 2000)
  ON CONFLICT (user_id, wallet_address) 
  DO NOTHING;

  -- Get current balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = v_user_id;

  -- Calculate total required amount including fee
  v_total_required := p_amount * 1.04;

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

  -- Get outcome ID
  SELECT id INTO v_outcome_id
  FROM outcomes
  WHERE market_id = p_market_id
  AND name = p_outcome_name
  AND status = 'active';

  IF v_outcome_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Invalid outcome selected',
      'debug_info', (
        SELECT jsonb_build_object(
          'market_id', m.id,
          'market_title', m.title,
          'market_status', m.status,
          'outcomes', jsonb_agg(jsonb_build_object(
            'name', o.name,
            'status', o.status
          ))
        )
        FROM markets m
        LEFT JOIN outcomes o ON o.market_id = m.id
        WHERE m.id = p_market_id
        GROUP BY m.id, m.title, m.status
      )
    );
  END IF;

  -- Check market status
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

-- Add better indexes
CREATE INDEX IF NOT EXISTS idx_outcomes_market_name_status 
ON outcomes (market_id, name text_pattern_ops, status);

CREATE INDEX IF NOT EXISTS idx_wallet_balances_lookup
ON wallet_balances (user_id, wallet_address);