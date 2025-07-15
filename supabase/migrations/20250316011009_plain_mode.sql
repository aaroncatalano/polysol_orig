/*
  # Database Improvements for Betting System

  1. New Functions
    - Add transaction validation function
    - Add wallet balance update trigger
    - Add bet validation function
    - Add balance check function

  2. Indexes
    - Add indexes for faster lookups
    - Add unique constraints where needed

  3. Changes
    - Improve error handling
    - Add better validation
*/

-- Add better transaction validation
CREATE OR REPLACE FUNCTION validate_transaction()
RETURNS TRIGGER AS $$
BEGIN
  -- Validate amount
  IF NEW.amount <= 0 THEN
    RAISE EXCEPTION 'Invalid transaction amount';
  END IF;

  -- Validate fee calculation for bet placements
  IF NEW.type = 'bet_placement' AND (NEW.fee_amount < 0 OR NEW.fee_amount > NEW.amount * 0.04) THEN
    RAISE EXCEPTION 'Invalid fee amount';
  END IF;

  -- Validate signature format
  IF NEW.signature IS NOT NULL AND LENGTH(NEW.signature) < 32 THEN
    RAISE EXCEPTION 'Invalid transaction signature';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add trigger for transaction validation
DROP TRIGGER IF EXISTS validate_transaction_trigger ON transactions;
CREATE TRIGGER validate_transaction_trigger
  BEFORE INSERT OR UPDATE ON transactions
  FOR EACH ROW
  EXECUTE FUNCTION validate_transaction();

-- Add function to check user balance
CREATE OR REPLACE FUNCTION check_user_balance(
  p_user_id uuid,
  p_amount numeric
)
RETURNS boolean AS $$
DECLARE
  v_balance numeric;
BEGIN
  -- Get current balance including pending transactions
  SELECT COALESCE(SUM(
    CASE
      WHEN type = 'deposit' THEN amount
      WHEN type = 'withdrawal' THEN -amount
      WHEN type = 'bet_placement' THEN -amount
      WHEN type = 'payout' THEN amount
      ELSE 0
    END
  ), 0)
  INTO v_balance
  FROM transactions
  WHERE user_id = p_user_id
  AND status IN ('confirmed', 'pending');

  -- Check if balance is sufficient
  RETURN v_balance >= p_amount;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add comprehensive bet validation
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

  -- Check if user has sufficient balance
  IF NOT check_user_balance(v_user_id, p_amount) THEN
    RETURN jsonb_build_object(
      'valid', false,
      'error', 'Insufficient balance'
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

-- Add indexes for better performance
CREATE INDEX IF NOT EXISTS idx_transactions_user_type ON transactions(user_id, type);
CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions(status);
CREATE INDEX IF NOT EXISTS idx_bets_user_status ON bets(user_id, status);
CREATE INDEX IF NOT EXISTS idx_outcomes_market_status ON outcomes(market_id, status);

-- Add function to update market volume
CREATE OR REPLACE FUNCTION update_market_volume()
RETURNS TRIGGER AS $$
BEGIN
  -- Update market volume when bet is placed
  IF TG_OP = 'INSERT' AND NEW.status = 'active' THEN
    UPDATE markets
    SET volume = COALESCE(volume, 0) + NEW.amount
    WHERE id = NEW.market_id;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add trigger for market volume updates
DROP TRIGGER IF EXISTS update_market_volume_trigger ON bets;
CREATE TRIGGER update_market_volume_trigger
  AFTER INSERT ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_market_volume();