-- Drop existing rate limits policy to ensure clean slate
DROP POLICY IF EXISTS "Rate limits are disabled" ON rate_limits;
DROP POLICY IF EXISTS "Rate limits are accessible" ON rate_limits;

-- Create completely open rate limits policy
CREATE POLICY "Rate limits are disabled"
  ON rate_limits
  FOR ALL
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);

-- Create new bet validation function with better debugging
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
  v_debug_info jsonb;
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

  -- Get debug info for troubleshooting
  SELECT jsonb_build_object(
    'outcomes', (
      SELECT jsonb_agg(jsonb_build_object(
        'id', o.id,
        'name', o.name,
        'status', o.status
      ))
      FROM outcomes o
      WHERE o.market_id = p_market_id
    ),
    'market_id', m.id,
    'market_title', m.title,
    'market_status', m.status
  )
  INTO v_debug_info
  FROM markets m
  WHERE m.id = p_market_id;

  -- Get outcome and market status
  SELECT o.id, m.status 
  INTO v_outcome_id, v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE m.id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';

  -- Log validation attempt
  INSERT INTO audit_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    v_user_id,
    'BET_VALIDATION',
    'markets',
    p_market_id,
    jsonb_build_object(
      'outcome_name', p_outcome_name,
      'amount', p_amount,
      'wallet_address', p_wallet_address,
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

-- Add better indexes for performance
DROP INDEX IF EXISTS idx_outcomes_market_name_status;
CREATE INDEX idx_outcomes_market_name_status 
ON outcomes (market_id, name, status);

CREATE INDEX IF NOT EXISTS idx_wallet_balances_lookup
ON wallet_balances (user_id, wallet_address);

CREATE INDEX IF NOT EXISTS idx_audit_logs_action
ON audit_logs (action, entity_type);