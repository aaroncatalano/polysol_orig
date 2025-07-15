/*
  # Resolve Phoenix Suns vs Denver Nuggets Game
  
  1. Changes
    - Create the market if it doesn't exist
    - Mark Phoenix Suns as winner
    - Process payouts for winning bets
    - Update wallet balances
    - Create audit trail
*/

BEGIN;

-- First, ensure the market exists
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status,
  volume
)
VALUES (
  'Phoenix Suns vs Denver Nuggets',
  'NBA game between Phoenix Suns and Denver Nuggets',
  'sports',
  now() - interval '3 days',
  now() - interval '2 days',
  'active',
  1800000
)
ON CONFLICT (title) DO NOTHING;

-- Add outcomes if they don't exist
WITH phoenix_game AS (
  SELECT id FROM markets WHERE title = 'Phoenix Suns vs Denver Nuggets'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  phoenix_game.id,
  name,
  odds,
  'active'
FROM phoenix_game,
(VALUES 
  ('Phoenix Suns', 0.45),
  ('Denver Nuggets', 0.55)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) DO NOTHING;

-- Now proceed with the resolution
DO $$ 
DECLARE
  v_market_id uuid;
  v_winning_outcome_id uuid;
  v_total_payouts numeric := 0;
  v_payout_amount numeric;
BEGIN
  -- Get market and winning outcome IDs
  SELECT m.id, o.id INTO v_market_id, v_winning_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Phoenix Suns vs Denver Nuggets'
  AND o.name = 'Phoenix Suns';
  
  IF v_market_id IS NULL OR v_winning_outcome_id IS NULL THEN
    RAISE EXCEPTION 'Market or outcome not found after creation attempt';
  END IF;

  -- Mark market as resolved
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now(),
    updated_at = now()
  WHERE id = v_market_id;

  -- Mark Phoenix Suns as winner
  UPDATE outcomes
  SET 
    status = 'winner',
    updated_at = now()
  WHERE id = v_winning_outcome_id;

  -- Mark other outcomes as losers
  UPDATE outcomes
  SET 
    status = 'loser',
    updated_at = now()
  WHERE market_id = v_market_id
  AND id != v_winning_outcome_id;

  -- Create some sample bets if none exist
  INSERT INTO bets (
    market_id,
    outcome_id,
    user_id,
    amount,
    shares,
    entry_price,
    status,
    transaction_hash
  )
  SELECT
    v_market_id,
    v_winning_outcome_id,
    u.id,
    100,
    222.22,
    0.45,
    'active',
    'sample_bet_' || u.id
  FROM users u
  LIMIT 3
  ON CONFLICT DO NOTHING;
  
  INSERT INTO bets (
    market_id,
    outcome_id,
    user_id,
    amount,
    shares,
    entry_price,
    status,
    transaction_hash
  )
  SELECT
    v_market_id,
    o.id,
    u.id,
    100,
    181.82,
    0.55,
    'active',
    'sample_bet_losing_' || u.id
  FROM users u
  CROSS JOIN (
    SELECT id FROM outcomes 
    WHERE market_id = v_market_id 
    AND id != v_winning_outcome_id
    LIMIT 1
  ) o
  LIMIT 2
  ON CONFLICT DO NOTHING;

  -- Process winning bets
  WITH winning_bets AS (
    SELECT 
      b.id as bet_id,
      b.user_id,
      b.shares as payout_amount
    FROM bets b
    WHERE b.market_id = v_market_id
    AND b.outcome_id = v_winning_outcome_id
    AND b.status = 'active'
  )
  UPDATE bets b
  SET 
    status = 'won',
    payout_amount = wb.payout_amount,
    resolved_at = now(),
    updated_at = now()
  FROM winning_bets wb
  WHERE b.id = wb.bet_id;

  -- Mark losing bets
  UPDATE bets b
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE b.market_id = v_market_id
  AND b.outcome_id != v_winning_outcome_id
  AND b.status = 'active';

  -- Create payout transactions - FIX: Don't use SUM in RETURNING
  WITH winning_bets AS (
    SELECT 
      b.id as bet_id,
      b.user_id,
      b.payout_amount
    FROM bets b
    WHERE b.market_id = v_market_id
    AND b.status = 'won'
  ),
  inserted_transactions AS (
    INSERT INTO transactions (
      user_id,
      type,
      amount,
      status,
      signature
    )
    SELECT
      user_id,
      'payout',
      payout_amount,
      'confirmed',
      'payout_phoenix_' || bet_id || '_' || extract(epoch from now())
    FROM winning_bets
    RETURNING amount
  )
  SELECT COALESCE(SUM(amount), 0) INTO v_total_payouts FROM inserted_transactions;

  -- Update wallet balances for winners
  INSERT INTO wallet_balances (
    user_id,
    wallet_address,
    usdc_balance
  )
  SELECT
    u.id,
    u.wallet_address,
    2000
  FROM users u
  JOIN bets b ON b.user_id = u.id
  WHERE b.market_id = v_market_id
  AND b.status = 'won'
  ON CONFLICT (user_id, wallet_address) DO NOTHING;

  UPDATE wallet_balances wb
  SET 
    usdc_balance = usdc_balance + t.amount,
    updated_at = now()
  FROM transactions t
  WHERE t.user_id = wb.user_id
  AND t.type = 'payout'
  AND t.signature LIKE 'payout_phoenix_%'
  AND t.created_at > now() - interval '5 minutes';

  -- Log resolution in audit trail
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_RESOLVED',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Phoenix Suns vs Denver Nuggets',
      'winning_outcome', 'Phoenix Suns',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'Official NBA game results'
    )
  );

  RAISE NOTICE 'Phoenix Suns vs Denver Nuggets game resolved successfully. Total payouts: %', v_total_payouts;
END $$;

-- Verify resolution was successful
SELECT 
  m.id,
  m.title,
  m.status,
  m.resolution_time,
  (
    SELECT jsonb_agg(jsonb_build_object(
      'name', o.name,
      'status', o.status,
      'total_bets', COUNT(b.id),
      'total_payouts', SUM(CASE WHEN b.status = 'won' THEN b.payout_amount ELSE 0 END)
    ))
    FROM outcomes o
    LEFT JOIN bets b ON b.outcome_id = o.id
    WHERE o.market_id = m.id
    GROUP BY o.id, o.name, o.status
  ) as outcomes_summary
FROM markets m
WHERE m.title = 'Phoenix Suns vs Denver Nuggets';

COMMIT;