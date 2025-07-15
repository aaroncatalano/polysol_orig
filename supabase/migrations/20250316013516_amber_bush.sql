-- Fix bet validation function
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
    -- Create user if not exists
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
  IF v_balance < (p_amount * 1.04) THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', format('Insufficient balance. Required: %s USDC (including fees), Available: %s USDC',
        round((p_amount * 1.04)::numeric, 2),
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

  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add index for faster outcome lookups
CREATE INDEX IF NOT EXISTS idx_outcomes_market_name_status 
ON outcomes (market_id, name, status);