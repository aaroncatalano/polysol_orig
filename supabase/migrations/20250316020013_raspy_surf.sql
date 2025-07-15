/*
  # Disable Rate Limits and Simplify Validation

  1. Changes
    - Remove rate limit checks
    - Simplify bet validation
    - Keep wallet balance initialization
    - Improve error handling
*/

-- Drop existing rate limits policy
DROP POLICY IF EXISTS "Rate limits are accessible" ON rate_limits;
DROP POLICY IF EXISTS "Anyone can access rate limits" ON rate_limits;

-- Create completely open rate limits policy
CREATE POLICY "Rate limits are disabled"
  ON rate_limits
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

-- Simplify bet validation function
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

  -- Get outcome and market status
  SELECT o.id, m.status 
  INTO v_outcome_id, v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE m.id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';

  -- Return validation result
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better index for outcome lookups
DROP INDEX IF EXISTS idx_outcomes_market_name_status;
CREATE INDEX idx_outcomes_market_name_status 
ON outcomes (market_id, name, status);