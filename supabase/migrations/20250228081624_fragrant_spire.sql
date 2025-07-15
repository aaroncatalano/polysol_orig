/*
  # Event Resolution System

  1. New Columns
    - `bets.payout_amount` - Stores the amount paid out for winning bets
    - `bets.resolved_at` - Timestamp when the bet was resolved
    - `markets.resolution_time` - Timestamp when the market was resolved

  2. New Statuses
    - Added 'won' and 'lost' statuses for bets
    - Added 'winner' and 'loser' statuses for outcomes

  3. Indexes
    - Added indexes for faster market resolution queries
*/

-- Add new columns to bets table
ALTER TABLE bets ADD COLUMN IF NOT EXISTS payout_amount numeric;
ALTER TABLE bets ADD COLUMN IF NOT EXISTS resolved_at timestamptz;

-- Add resolution_time to markets table
ALTER TABLE markets ADD COLUMN IF NOT EXISTS resolution_time timestamptz;

-- Create index for faster market resolution queries
CREATE INDEX IF NOT EXISTS idx_markets_status_end_time ON markets(status, end_time);
CREATE INDEX IF NOT EXISTS idx_bets_market_outcome ON bets(market_id, outcome_id);
CREATE INDEX IF NOT EXISTS idx_bets_user_status ON bets(user_id, status);

-- Create a function to resolve a market
CREATE OR REPLACE FUNCTION resolve_market(
  p_market_id uuid,
  p_winning_outcome_id uuid,
  p_admin_id uuid DEFAULT NULL,
  p_resolution_source text DEFAULT NULL
)
RETURNS void AS $$
DECLARE
  v_market_status text;
BEGIN
  -- Check if market exists and is not already resolved
  SELECT status INTO v_market_status
  FROM markets
  WHERE id = p_market_id;
  
  IF v_market_status IS NULL THEN
    RAISE EXCEPTION 'Market not found';
  END IF;
  
  IF v_market_status = 'resolved' THEN
    RAISE EXCEPTION 'Market is already resolved';
  END IF;
  
  -- Update market status
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now()
  WHERE id = p_market_id;
  
  -- Update winning outcome
  UPDATE outcomes
  SET status = 'winner'
  WHERE id = p_winning_outcome_id
  AND market_id = p_market_id;
  
  -- Update losing outcomes
  UPDATE outcomes
  SET status = 'loser'
  WHERE market_id = p_market_id
  AND id != p_winning_outcome_id;
  
  -- Process payouts for winning bets
  -- Each share is worth $1 when the outcome is correct
  WITH winning_bets AS (
    SELECT 
      b.id AS bet_id,
      b.user_id,
      b.shares AS payout_amount
    FROM bets b
    WHERE b.market_id = p_market_id
    AND b.outcome_id = p_winning_outcome_id
    AND b.status = 'active'
  ),
  payout_transactions AS (
    INSERT INTO transactions (
      user_id,
      type,
      amount,
      status,
      signature,
      fee_amount,
      fee_type
    )
    SELECT
      user_id,
      'payout',
      payout_amount,
      'confirmed',
      'payout_' || bet_id || '_' || extract(epoch from now()),
      0,
      'none'
    FROM winning_bets
    RETURNING user_id, amount
  )
  UPDATE bets b
  SET 
    status = 'won',
    payout_amount = wb.payout_amount,
    resolved_at = now()
  FROM winning_bets wb
  WHERE b.id = wb.bet_id;
  
  -- Update losing bets
  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now()
  WHERE market_id = p_market_id
  AND outcome_id != p_winning_outcome_id
  AND status = 'active';
  
  -- Log audit event if admin provided
  IF p_admin_id IS NOT NULL THEN
    INSERT INTO audit_logs (
      user_id,
      action,
      entity_type,
      entity_id,
      metadata
    )
    VALUES (
      p_admin_id,
      'RESOLVE_MARKET',
      'markets',
      p_market_id,
      jsonb_build_object(
        'winningOutcomeId', p_winning_outcome_id,
        'resolutionSource', p_resolution_source,
        'timestamp', now()
      )
    );
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create a function to check for markets that need resolution
CREATE OR REPLACE FUNCTION check_markets_for_resolution()
RETURNS TABLE (
  market_id uuid,
  market_title text,
  end_time timestamptz
) AS $$
BEGIN
  -- Get markets that have ended but are not yet resolved
  -- We add a 20-minute buffer after end_time before auto-resolving
  RETURN QUERY
  SELECT 
    m.id AS market_id,
    m.title AS market_title,
    m.end_time
  FROM markets m
  WHERE m.status = 'active'
  AND m.end_time < (now() - interval '20 minutes');
END;
$$ LANGUAGE plpgsql;