-- Drop existing rate limits policy
DROP POLICY IF EXISTS "Anyone can access rate limits" ON rate_limits;

-- Create more permissive rate limits policy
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
  v_balance numeric;
  v_total_required numeric;
BEGIN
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

-- Add function to check rate limits with better error handling
CREATE OR REPLACE FUNCTION check_rate_limit(
  p_user_id uuid,
  p_action_type text,
  p_max_requests int DEFAULT 10,
  p_window_minutes int DEFAULT 1
)
RETURNS boolean AS $$
DECLARE
  v_current_count int;
  v_window_start timestamptz;
BEGIN
  -- Get or create rate limit record
  INSERT INTO rate_limits (
    user_id, 
    action_type,
    request_count,
    window_start
  )
  VALUES (
    p_user_id,
    p_action_type,
    1,
    now()
  )
  ON CONFLICT (user_id, action_type) DO UPDATE
  SET 
    request_count = 
      CASE 
        WHEN rate_limits.window_start < now() - (p_window_minutes * interval '1 minute')
        THEN 1
        ELSE rate_limits.request_count + 1
      END,
    window_start = 
      CASE 
        WHEN rate_limits.window_start < now() - (p_window_minutes * interval '1 minute')
        THEN now()
        ELSE rate_limits.window_start
      END
  RETURNING request_count INTO v_current_count;

  RETURN COALESCE(v_current_count <= p_max_requests, true);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better indexes for performance
CREATE INDEX IF NOT EXISTS idx_rate_limits_lookup 
ON rate_limits (user_id, action_type, window_start);

CREATE INDEX IF NOT EXISTS idx_wallet_balances_lookup
ON wallet_balances (user_id, wallet_address);