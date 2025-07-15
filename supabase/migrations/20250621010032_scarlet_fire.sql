-- Begin transaction
BEGIN;

-- Lock the market and outcomes for update
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Who will be the next Pope?'
  AND o.name = 'Matteo Zuppi'
  FOR UPDATE OF m, o
)
-- Store the IDs in a temporary table for use in subsequent operations
SELECT market_id, outcome_id INTO TEMPORARY table_market_data FROM market_data;

-- Mark market as resolved
UPDATE markets
SET 
  status = 'resolved',
  resolution_time = now(),
  updated_at = now()
WHERE id = (SELECT market_id FROM table_market_data);

-- Update outcomes
UPDATE outcomes
SET status = 'winner', updated_at = now()
WHERE id = (SELECT outcome_id FROM table_market_data);

UPDATE outcomes
SET status = 'loser', updated_at = now()
WHERE market_id = (SELECT market_id FROM table_market_data)
AND id != (SELECT outcome_id FROM table_market_data);

-- Process winning bets and create payout transactions
WITH winning_bets AS (
  SELECT 
    b.id as bet_id,
    b.user_id,
    b.shares as payout_amount
  FROM bets b
  WHERE b.market_id = (SELECT market_id FROM table_market_data)
  AND b.outcome_id = (SELECT outcome_id FROM table_market_data)
  AND b.status = 'active'
  FOR UPDATE OF b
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
  'payout_pope_zuppi_' || wb.bet_id || '_' || extract(epoch from now())
FROM winning_bets wb;

-- Update winning bets
UPDATE bets
SET 
  status = 'won',
  payout_amount = shares,
  resolved_at = now(),
  updated_at = now()
WHERE market_id = (SELECT market_id FROM table_market_data)
AND outcome_id = (SELECT outcome_id FROM table_market_data)
AND status = 'active';

-- Update losing bets
UPDATE bets
SET 
  status = 'lost',
  resolved_at = now(),
  updated_at = now()
WHERE market_id = (SELECT market_id FROM table_market_data)
AND outcome_id != (SELECT outcome_id FROM table_market_data)
AND status = 'active';

-- Update wallet balances for winners
UPDATE wallet_balances wb
SET 
  usdc_balance = usdc_balance + t.amount,
  updated_at = now()
FROM transactions t
WHERE t.user_id = wb.user_id
AND t.type = 'payout'
AND t.signature LIKE 'payout_pope_zuppi_%'
AND t.created_at > now() - interval '5 minutes';

-- Calculate total payouts
WITH payout_sum AS (
  SELECT COALESCE(SUM(amount), 0) as total
  FROM transactions
  WHERE type = 'payout'
  AND signature LIKE 'payout_pope_zuppi_%'
  AND created_at > now() - interval '5 minutes'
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
    'market_title', 'Who will be the next Pope?',
    'winning_outcome', 'Matteo Zuppi',
    'total_payouts', (SELECT total FROM payout_sum),
    'resolution_time', now(),
    'resolution_source', 'Official Vatican announcement'
  )
FROM table_market_data;

-- Drop temporary table
DROP TABLE table_market_data;

-- Commit the transaction
COMMIT;