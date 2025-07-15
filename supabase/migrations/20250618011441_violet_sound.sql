-- Begin transaction
BEGIN;

-- Lock and resolve market
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$140,000 - $149,999'
  FOR UPDATE
)
-- Mark market as resolved
UPDATE markets
SET 
  status = 'resolved',
  resolution_time = now(),
  updated_at = now()
FROM market_data
WHERE markets.id = market_data.market_id;

-- Update winning outcome
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$140,000 - $149,999'
  FOR UPDATE
)
UPDATE outcomes
SET status = 'winner', updated_at = now()
FROM market_data
WHERE outcomes.id = market_data.outcome_id;

-- Update losing outcomes
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$140,000 - $149,999'
  FOR UPDATE
)
UPDATE outcomes
SET status = 'loser', updated_at = now()
FROM market_data
WHERE outcomes.market_id = market_data.market_id
AND outcomes.id != market_data.outcome_id;

-- Process winning bets and create payout transactions
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$140,000 - $149,999'
  FOR UPDATE
),
winning_bets AS (
  SELECT 
    b.id as bet_id,
    b.user_id,
    b.shares as payout_amount
  FROM bets b
  JOIN market_data md ON b.market_id = md.market_id AND b.outcome_id = md.outcome_id
  WHERE b.status = 'active'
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
  'payout_btc_apr28_' || wb.bet_id || '_' || extract(epoch from now())
FROM winning_bets wb;

-- Update winning bets
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$140,000 - $149,999'
  FOR UPDATE
)
UPDATE bets
SET 
  status = 'won',
  payout_amount = shares,
  resolved_at = now(),
  updated_at = now()
FROM market_data
WHERE bets.market_id = market_data.market_id
AND bets.outcome_id = market_data.outcome_id
AND bets.status = 'active';

-- Update losing bets
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$140,000 - $149,999'
  FOR UPDATE
)
UPDATE bets
SET 
  status = 'lost',
  resolved_at = now(),
  updated_at = now()
FROM market_data
WHERE bets.market_id = market_data.market_id
AND bets.outcome_id != market_data.outcome_id
AND bets.status = 'active';

-- Update wallet balances for winners
UPDATE wallet_balances wb
SET 
  usdc_balance = usdc_balance + t.amount,
  updated_at = now()
FROM transactions t
WHERE t.user_id = wb.user_id
AND t.type = 'payout'
AND t.signature LIKE 'payout_btc_apr28_%'
AND t.created_at > now() - interval '5 minutes';

-- Log resolution in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id
  FROM markets m
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
),
payout_data AS (
  SELECT 
    COALESCE(SUM(amount), 0) as total_payouts
  FROM transactions
  WHERE type = 'payout'
  AND signature LIKE 'payout_btc_apr28_%'
  AND created_at > now() - interval '5 minutes'
)
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_RESOLVED',
  'markets',
  md.market_id,
  jsonb_build_object(
    'market_title', 'What price will Bitcoin hit by April 28?',
    'winning_outcome', '$140,000 - $149,999',
    'total_payouts', pd.total_payouts,
    'resolution_time', now(),
    'resolution_source', 'CoinGecko API data'
  )
FROM market_data md, payout_data pd;

COMMIT;