-- Begin transaction
BEGIN;

-- Lock the market and outcomes for update
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin Up or Down on June 4?'
  AND o.name = 'No'
  FOR UPDATE OF m, o
)
-- Store the IDs in a temporary table for use in subsequent operations
, locked_ids AS (
  SELECT market_id, outcome_id FROM market_data
)
-- Mark market as resolved
, update_market AS (
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now(),
    updated_at = now()
  WHERE id IN (SELECT market_id FROM locked_ids)
  RETURNING id
)
-- Update winning outcome
, update_winning_outcome AS (
  UPDATE outcomes
  SET status = 'winner', updated_at = now()
  WHERE id IN (SELECT outcome_id FROM locked_ids)
  RETURNING id
)
-- Update losing outcomes
, update_losing_outcomes AS (
  UPDATE outcomes
  SET status = 'loser', updated_at = now()
  WHERE market_id IN (SELECT market_id FROM locked_ids)
  AND id NOT IN (SELECT outcome_id FROM locked_ids)
  RETURNING id
)
-- Process winning bets and create payout transactions
, winning_bets AS (
  SELECT 
    b.id as bet_id,
    b.user_id,
    b.shares as payout_amount
  FROM bets b
  WHERE b.market_id IN (SELECT market_id FROM locked_ids)
  AND b.outcome_id IN (SELECT outcome_id FROM locked_ids)
  AND b.status = 'active'
  FOR UPDATE OF b
)
, create_payouts AS (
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
    'payout_btc_updown_june4_' || wb.bet_id || '_' || extract(epoch from now())
  FROM winning_bets wb
  RETURNING amount
)
-- Update winning bets
, update_winning_bets AS (
  UPDATE bets
  SET 
    status = 'won',
    payout_amount = shares,
    resolved_at = now(),
    updated_at = now()
  WHERE market_id IN (SELECT market_id FROM locked_ids)
  AND outcome_id IN (SELECT outcome_id FROM locked_ids)
  AND status = 'active'
  RETURNING id
)
-- Update losing bets
, update_losing_bets AS (
  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE market_id IN (SELECT market_id FROM locked_ids)
  AND outcome_id NOT IN (SELECT outcome_id FROM locked_ids)
  AND status = 'active'
  RETURNING id
)
-- Update wallet balances for winners
, update_wallets AS (
  UPDATE wallet_balances wb
  SET 
    usdc_balance = usdc_balance + t.amount,
    updated_at = now()
  FROM transactions t
  WHERE t.user_id = wb.user_id
  AND t.type = 'payout'
  AND t.signature LIKE 'payout_btc_updown_june4_%'
  AND t.created_at > now() - interval '5 minutes'
  RETURNING wb.id
)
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
  market_id,
  jsonb_build_object(
    'market_title', 'Bitcoin Up or Down on June 4?',
    'winning_outcome', 'No',
    'total_payouts', COALESCE((SELECT SUM(amount) FROM create_payouts), 0),
    'resolution_time', now(),
    'resolution_source', 'Admin resolution'
  )
FROM locked_ids;

-- Commit the transaction
COMMIT;