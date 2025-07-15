/*
  # Portfolio Helper Functions

  1. New Functions
    - `get_user_positions` - Retrieves a user's active positions with market and outcome details
    - `get_user_balance` - Calculates a user's balance from their transaction history

  2. Security
    - Both functions use SECURITY DEFINER to bypass RLS
    - Functions are designed to only return data for the specified user
*/

-- Function to get user positions with market and outcome details
CREATE OR REPLACE FUNCTION get_user_positions(p_user_id uuid)
RETURNS TABLE (
  bet_id uuid,
  market_id uuid,
  market_title text,
  outcome_id uuid,
  outcome_name text,
  shares numeric,
  entry_price numeric,
  current_odds numeric,
  amount numeric,
  status text
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    b.id AS bet_id,
    b.market_id,
    m.title AS market_title,
    b.outcome_id,
    o.name AS outcome_name,
    b.shares,
    b.entry_price,
    o.odds AS current_odds,
    b.amount,
    b.status
  FROM bets b
  LEFT JOIN markets m ON b.market_id = m.id
  LEFT JOIN outcomes o ON b.outcome_id = o.id
  WHERE b.user_id = p_user_id
  AND b.status = 'active';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to calculate user balance from transactions
CREATE OR REPLACE FUNCTION get_user_balance(p_user_id uuid)
RETURNS numeric AS $$
DECLARE
  v_balance numeric := 0;
BEGIN
  SELECT 
    COALESCE(
      SUM(
        CASE
          WHEN type = 'deposit' THEN amount
          WHEN type = 'withdrawal' THEN -amount
          WHEN type = 'bet_placement' THEN -amount
          WHEN type = 'payout' THEN amount
          ELSE 0
        END
      ),
      0
    ) INTO v_balance
  FROM transactions
  WHERE user_id = p_user_id
  AND (status = 'confirmed' OR status = 'pending');
  
  RETURN v_balance;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to ping the database (simple connectivity test)
CREATE OR REPLACE FUNCTION ping()
RETURNS boolean AS $$
BEGIN
  RETURN true;
EXCEPTION
  WHEN OTHERS THEN
    RETURN false;
END;
$$ LANGUAGE plpgsql;