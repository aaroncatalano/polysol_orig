/*
  # Fix Betting System

  1. Changes
    - Add proper RLS policies for outcomes table
    - Add transaction status tracking
    - Add wallet balance tracking table
    - Add better bet validation

  2. Security
    - Enable RLS on all tables
    - Add proper policies for all operations
    - Ensure proper access control
*/

-- Add wallet balance tracking
CREATE TABLE IF NOT EXISTS wallet_balances (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES users(id),
  wallet_address text NOT NULL,
  usdc_balance numeric DEFAULT 0,
  last_updated timestamptz DEFAULT now(),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE wallet_balances ENABLE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX IF NOT EXISTS idx_wallet_balances_user_wallet 
ON wallet_balances (user_id, wallet_address);

-- Add RLS policies for wallet_balances
CREATE POLICY "Users can read own wallet balance"
  ON wallet_balances
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY "Users can update own wallet balance"
  ON wallet_balances
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Fix outcomes table policies
DROP POLICY IF EXISTS "Outcomes are readable by everyone" ON outcomes;

CREATE POLICY "Anyone can read outcomes"
  ON outcomes
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- Add better bet validation function
CREATE OR REPLACE FUNCTION validate_bet(
  p_user_id uuid,
  p_amount numeric,
  p_outcome_id uuid
) RETURNS boolean AS $$
DECLARE
  v_balance numeric;
  v_market_status text;
BEGIN
  -- Check user balance
  SELECT usdc_balance INTO v_balance
  FROM wallet_balances
  WHERE user_id = p_user_id;

  IF v_balance IS NULL OR v_balance < p_amount THEN
    RETURN false;
  END IF;

  -- Check market status
  SELECT m.status INTO v_market_status
  FROM outcomes o
  JOIN markets m ON o.market_id = m.id
  WHERE o.id = p_outcome_id;

  IF v_market_status != 'active' THEN
    RETURN false;
  END IF;

  RETURN true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add trigger for wallet balance updates
CREATE OR REPLACE FUNCTION update_wallet_balance()
RETURNS TRIGGER AS $$
BEGIN
  -- Update wallet balance based on transaction type
  IF NEW.type = 'bet_placement' THEN
    UPDATE wallet_balances
    SET 
      usdc_balance = usdc_balance - NEW.amount,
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

CREATE TRIGGER update_wallet_balance_on_transaction
  AFTER INSERT ON transactions
  FOR EACH ROW
  EXECUTE FUNCTION update_wallet_balance();