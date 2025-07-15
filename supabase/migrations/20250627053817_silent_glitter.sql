-- Begin transaction
BEGIN;

-- 1. Resolve Bitcoin up on June 21 2025 market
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
  WHERE m.title = 'Bitcoin up on June 21 2025?'
  AND o.name = 'Yes'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    RAISE NOTICE 'Bitcoin up on June 21 2025 market or outcome not found, skipping';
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
      'payout_btc_june21_' || wb.bet_id || '_' || extract(epoch from now())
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
  AND t.signature LIKE 'payout_btc_june21_%'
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
      'market_title', 'Bitcoin up on June 21 2025?',
      'winning_outcome', 'Yes',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'CoinGecko API data'
    )
  );

  RAISE NOTICE 'Bitcoin up on June 21 2025 market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

-- 2. Resolve What price will Bitcoin hit by April 28 market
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
  WHERE m.title = 'What price will Bitcoin hit by April 28?'
  AND o.name = '$110,000 - $119,999'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    RAISE NOTICE 'What price will Bitcoin hit by April 28 market or outcome not found, skipping';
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
      'payout_btc_apr28_' || wb.bet_id || '_' || extract(epoch from now())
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
  AND t.signature LIKE 'payout_btc_apr28_%'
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
      'market_title', 'What price will Bitcoin hit by April 28?',
      'winning_outcome', '$110,000 - $119,999',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'CoinGecko API data'
    )
  );

  RAISE NOTICE 'What price will Bitcoin hit by April 28 market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

-- 3. Resolve What price will Ethereum hit by April 29 market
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
  WHERE m.title = 'What price will Ethereum hit by April 29?'
  AND o.name = '$2,000'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    -- Try with a different outcome name format
    SELECT m.id, o.id INTO v_market_id, v_outcome_id
    FROM markets m
    JOIN outcomes o ON o.market_id = m.id
    WHERE m.title = 'What price will Ethereum hit by April 29?'
    AND o.name LIKE '%2,000%'
    AND m.status = 'active'
    FOR UPDATE OF m, o;
    
    IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
      RAISE NOTICE 'What price will Ethereum hit by April 29 market or outcome not found, skipping';
      RETURN;
    END IF;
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
      'payout_eth_apr29_' || wb.bet_id || '_' || extract(epoch from now())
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
  AND t.signature LIKE 'payout_eth_apr29_%'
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
      'market_title', 'What price will Ethereum hit by April 29?',
      'winning_outcome', '$2,000',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'CoinGecko API data'
    )
  );

  RAISE NOTICE 'What price will Ethereum hit by April 29 market resolved successfully. Total payouts: %', v_total_payouts;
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
  'Bitcoin up on June 21 2025?',
  'What price will Bitcoin hit by April 28?',
  'What price will Ethereum hit by April 29?'
);