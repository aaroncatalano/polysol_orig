/*
  # Resolve NBA Games

  1. Changes
    - Mark Golden State Warriors vs Los Angeles Lakers game as resolved
    - Mark Denver Nuggets vs Phoenix Suns game as resolved
    - Set winning outcomes
    - Process payouts
*/

-- Resolve Golden State Warriors vs Los Angeles Lakers game
BEGIN;

-- Lock the market and outcomes for update
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Golden State Warriors vs Los Angeles Lakers'
  AND o.name = 'Los Angeles Lakers'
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
  WHERE m.title = 'Golden State Warriors vs Los Angeles Lakers'
  AND o.name = 'Los Angeles Lakers'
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
    'payout_nba_lakers_' || wb.bet_id || '_' || extract(epoch from now())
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

-- Resolve Denver Nuggets vs Phoenix Suns game
BEGIN;

-- Lock the market and outcomes for update
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Denver Nuggets vs Phoenix Suns'
  AND o.name = 'Denver Nuggets'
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
  WHERE m.title = 'Denver Nuggets vs Phoenix Suns'
  AND o.name = 'Denver Nuggets'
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
    'payout_nba_nuggets_' || wb.bet_id || '_' || extract(epoch from now())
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

-- Log resolution in audit trail
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_RESOLVED',
  'markets',
  m.id,
  jsonb_build_object(
    'market_title', m.title,
    'winning_team', CASE 
      WHEN m.title = 'Golden State Warriors vs Los Angeles Lakers' THEN 'Los Angeles Lakers'
      WHEN m.title = 'Denver Nuggets vs Phoenix Suns' THEN 'Denver Nuggets'
      ELSE NULL
    END,
    'resolution_time', m.resolution_time,
    'resolved_by', 'admin'
  )
FROM markets m
WHERE m.title IN (
  'Golden State Warriors vs Los Angeles Lakers',
  'Denver Nuggets vs Phoenix Suns'
)
AND m.status = 'resolved';

-- Verify resolution
SELECT 
  m.id,
  m.title,
  m.status,
  m.resolution_time,
  (
    SELECT jsonb_build_object(
      'name', o.name,
      'status', o.status
    )
    FROM outcomes o
    WHERE o.market_id = m.id
    AND o.status = 'winner'
  ) as winning_outcome,
  (
    SELECT COUNT(*)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'won'
  ) as winning_bets_count,
  (
    SELECT COUNT(*)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'lost'
  ) as losing_bets_count
FROM markets m
WHERE m.title IN (
  'Golden State Warriors vs Los Angeles Lakers',
  'Denver Nuggets vs Phoenix Suns'
);