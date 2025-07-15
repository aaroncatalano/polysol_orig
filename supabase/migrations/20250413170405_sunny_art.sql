BEGIN;

-- Lock the market and outcomes for update
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '2025 NCAA Tournament Winner'
  AND o.name = 'Houston'
  FOR UPDATE
)
-- Mark market as resolved
UPDATE markets
SET 
  status = 'resolved',
  resolution_time = now(),
  updated_at = now()
WHERE id = (SELECT market_id FROM market_data);

-- Process all updates within a single transaction
DO $$ 
DECLARE
  v_market_id uuid;
  v_winning_outcome_id uuid;
BEGIN
  -- Get locked IDs
  SELECT m.id, o.id INTO v_market_id, v_winning_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '2025 NCAA Tournament Winner'
  AND o.name = 'Houston'
  FOR UPDATE;

  -- Update outcomes
  UPDATE outcomes
  SET status = 'winner', updated_at = now()
  WHERE id = v_winning_outcome_id;

  UPDATE outcomes
  SET status = 'loser', updated_at = now()
  WHERE market_id = v_market_id
  AND id != v_winning_outcome_id;

  -- Update bets and create payouts atomically
  WITH winning_bets AS (
    SELECT 
      b.id as bet_id,
      b.user_id,
      b.shares as payout_amount
    FROM bets b
    WHERE b.market_id = v_market_id
    AND b.outcome_id = v_winning_outcome_id
    AND b.status = 'active'
    FOR UPDATE
  )
  INSERT INTO transactions (
    user_id,
    type,
    amount,
    status,
    signature
  )
  SELECT
    wb.user_id,
    'payout',
    wb.payout_amount,
    'confirmed',
    'payout_ncaa_' || wb.bet_id || '_' || extract(epoch from now())
  FROM winning_bets wb;

  -- Update bet statuses
  UPDATE bets
  SET 
    status = 'won',
    payout_amount = shares,
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id = v_winning_outcome_id
  AND status = 'active';

  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id != v_winning_outcome_id
  AND status = 'active';

END $$;

COMMIT;