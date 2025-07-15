/*
  # Fix Wallet Balance Validation

  1. Changes
    - Add initial balance when creating wallet record
    - Improve balance validation function
    - Add better error handling
*/

-- Add function to initialize wallet balance
CREATE OR REPLACE FUNCTION initialize_wallet_balance(
  p_user_id uuid,
  p_wallet_address text,
  p_initial_balance numeric DEFAULT 2000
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
    p_initial_balance
  )
  ON CONFLICT (user_id, wallet_address) 
  DO UPDATE SET
    usdc_balance = EXCLUDED.usdc_balance,
    updated_at = now();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Improve bet validation to handle wallet initialization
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
  v_current_odds numeric;
  v_balance numeric;
  v_total_required numeric;
BEGIN
  -- Get or create user
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'User not found'
    );
  END IF;

  -- Initialize wallet balance if not exists
  IF NOT EXISTS (
    SELECT 1 FROM wallet_balances 
    WHERE user_id = v_user_id AND wallet_address = p_wallet_address
  ) THEN
    PERFORM initialize_wallet_balance(v_user_id, p_wallet_address);
  END IF;

  -- Calculate total required amount including fee
  v_total_required := p_amount + (p_amount * 0.04);

  -- Get current balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = v_user_id AND wallet_address = p_wallet_address;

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

  -- Validate market and outcome
  SELECT 
    o.id,
    o.odds,
    m.status
  INTO 
    v_outcome_id,
    v_current_odds,
    v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE m.id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';

  -- Check if outcome exists
  IF v_outcome_id IS NULL THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Invalid outcome selected'
    );
  END IF;

  -- Check market status
  IF v_market_status != 'active' THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Market is not active'
    );
  END IF;

  -- Return success with IDs
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id,
    'current_odds', v_current_odds
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add better balance update trigger
CREATE OR REPLACE FUNCTION update_wallet_balance()
RETURNS TRIGGER AS $$
BEGIN
  -- Update wallet balance based on transaction type
  IF NEW.type = 'bet_placement' THEN
    UPDATE wallet_balances
    SET 
      usdc_balance = usdc_balance - (NEW.amount + NEW.fee_amount),
      updated_at = now()
    WHERE user_id = NEW.user_id;
  ELSIF NEW.type = 'payout' THEN
    UPDATE wallet_balances
    SET 
      usdc_balance = usdc_balance + NEW.amount,
      updated_at = now()
    WHERE user_id = NEW.user_id;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;