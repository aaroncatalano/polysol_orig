-- Begin transaction
BEGIN;

-- 1. Resolve Aston Villa vs Wolves market
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_id uuid;
  v_total_payouts numeric := 0;
BEGIN
  -- Get the market and outcome IDs using title-based lookup
  SELECT m.id, o.id INTO v_market_id, v_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Aston Villa vs Wolves'
  AND o.name = 'Aston Villa'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    RAISE NOTICE 'Aston Villa vs Wolves market or outcome not found, skipping';
    RETURN;
  END IF;

  -- Mark market as resolved
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now(),
    updated_at = now()
  WHERE id = v_market_id;

  -- Update outcomes
  UPDATE outcomes
  SET status = 'winner', updated_at = now()
  WHERE id = v_outcome_id;

  UPDATE outcomes
  SET status = 'loser', updated_at = now()
  WHERE market_id = v_market_id
  AND id != v_outcome_id;

  -- Process winning bets and create payout transactions atomically
  WITH winning_bets AS (
    SELECT 
      b.id as bet_id,
      b.user_id,
      b.shares as payout_amount
    FROM bets b
    WHERE b.market_id = v_market_id
    AND b.outcome_id = v_outcome_id
    AND b.status = 'active'
    FOR UPDATE OF b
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
      wb.user_id,
      'payout',
      wb.payout_amount,
      'confirmed',
      'payout_villa_' || wb.bet_id || '_' || extract(epoch from now())
    FROM winning_bets wb
    RETURNING amount
  )
  SELECT COALESCE(SUM(amount), 0) INTO v_total_payouts FROM inserted_transactions;

  -- Update winning bets
  UPDATE bets
  SET 
    status = 'won',
    payout_amount = shares,
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id = v_outcome_id
  AND status = 'active';

  -- Update losing bets
  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id != v_outcome_id
  AND status = 'active';

  -- Update wallet balances for winners
  UPDATE wallet_balances wb
  SET 
    usdc_balance = usdc_balance + t.amount,
    updated_at = now()
  FROM transactions t
  WHERE t.user_id = wb.user_id
  AND t.type = 'payout'
  AND t.signature LIKE 'payout_villa_%'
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
      'market_title', 'Aston Villa vs Wolves',
      'winning_outcome', 'Aston Villa',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'Official Premier League results'
    )
  );

  RAISE NOTICE 'Aston Villa vs Wolves market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

-- 2. Mark Newcastle vs West Ham market as resolved
DO $$ 
DECLARE
  v_market_id uuid;
BEGIN
  -- Get the market ID using title-based lookup
  SELECT m.id INTO v_market_id
  FROM markets m
  WHERE m.title = 'Newcastle vs West Ham'
  AND m.status = 'active'
  FOR UPDATE OF m;

  IF v_market_id IS NULL THEN
    RAISE NOTICE 'Newcastle vs West Ham market not found, skipping';
    RETURN;
  END IF;

  -- Mark market as resolved
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now(),
    updated_at = now()
  WHERE id = v_market_id;

  -- Update all outcomes to inactive
  UPDATE outcomes
  SET status = 'inactive', updated_at = now()
  WHERE market_id = v_market_id;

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
      'market_title', 'Newcastle vs West Ham',
      'resolution_time', now(),
      'resolution_source', 'Event has been resolved'
    )
  );

  RAISE NOTICE 'Newcastle vs West Ham market marked as resolved';
END $$;

-- 3. Resolve Manchester City vs Arsenal market
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_id uuid;
  v_total_payouts numeric := 0;
BEGIN
  -- Get the market and outcome IDs using title-based lookup
  SELECT m.id, o.id INTO v_market_id, v_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Manchester City vs Arsenal'
  AND o.name = 'Arsenal'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    RAISE NOTICE 'Manchester City vs Arsenal market or outcome not found, skipping';
    RETURN;
  END IF;

  -- Mark market as resolved
  UPDATE markets
  SET 
    status = 'resolved',
    resolution_time = now(),
    updated_at = now()
  WHERE id = v_market_id;

  -- Update outcomes
  UPDATE outcomes
  SET status = 'winner', updated_at = now()
  WHERE id = v_outcome_id;

  UPDATE outcomes
  SET status = 'loser', updated_at = now()
  WHERE market_id = v_market_id
  AND id != v_outcome_id;

  -- Process winning bets and create payout transactions atomically
  WITH winning_bets AS (
    SELECT 
      b.id as bet_id,
      b.user_id,
      b.shares as payout_amount
    FROM bets b
    WHERE b.market_id = v_market_id
    AND b.outcome_id = v_outcome_id
    AND b.status = 'active'
    FOR UPDATE OF b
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
      wb.user_id,
      'payout',
      wb.payout_amount,
      'confirmed',
      'payout_arsenal_' || wb.bet_id || '_' || extract(epoch from now())
    FROM winning_bets wb
    RETURNING amount
  )
  SELECT COALESCE(SUM(amount), 0) INTO v_total_payouts FROM inserted_transactions;

  -- Update winning bets
  UPDATE bets
  SET 
    status = 'won',
    payout_amount = shares,
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id = v_outcome_id
  AND status = 'active';

  -- Update losing bets
  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id != v_outcome_id
  AND status = 'active';

  -- Update wallet balances for winners
  UPDATE wallet_balances wb
  SET 
    usdc_balance = usdc_balance + t.amount,
    updated_at = now()
  FROM transactions t
  WHERE t.user_id = wb.user_id
  AND t.type = 'payout'
  AND t.signature LIKE 'payout_arsenal_%'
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
      'market_title', 'Manchester City vs Arsenal',
      'winning_outcome', 'Arsenal',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'Official Premier League results'
    )
  );

  RAISE NOTICE 'Manchester City vs Arsenal market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

COMMIT;

-- Verify the resolutions
SELECT 
  m.id as market_id,
  m.title,
  m.status,
  m.resolution_time,
  (
    SELECT o.name
    FROM outcomes o
    WHERE o.market_id = m.id
    AND o.status = 'winner'
  ) as winning_outcome,
  (
    SELECT COUNT(*)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'won'
  ) as winning_bets_count
FROM markets m
WHERE m.title IN (
  'Aston Villa vs Wolves',
  'Newcastle vs West Ham',
  'Manchester City vs Arsenal'
);