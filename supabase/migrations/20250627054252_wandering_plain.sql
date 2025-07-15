-- Begin transaction
BEGIN;

-- 1. Resolve Bitcoin Price on April 10, 2025 market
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
  WHERE m.title = 'Bitcoin Price on April 10, 2025'
  AND o.name LIKE '%75,000%99,999%'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    -- Try with a different outcome name format
    SELECT m.id, o.id INTO v_market_id, v_outcome_id
    FROM markets m
    JOIN outcomes o ON o.market_id = m.id
    WHERE m.title = 'Bitcoin Price on April 10, 2025'
    AND (o.name LIKE '%75,000%' OR o.name LIKE '%75000%' OR o.name LIKE '%75k%99k%')
    AND m.status = 'active'
    FOR UPDATE OF m, o;
    
    IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
      RAISE NOTICE 'Bitcoin Price on April 10, 2025 market or outcome not found, trying alternative title';
      
      -- Try with alternative title
      SELECT m.id, o.id INTO v_market_id, v_outcome_id
      FROM markets m
      JOIN outcomes o ON o.market_id = m.id
      WHERE m.title LIKE '%Bitcoin%April 10%2025%'
      AND (o.name LIKE '%75,000%' OR o.name LIKE '%75000%' OR o.name LIKE '%75k%99k%')
      AND m.status = 'active'
      FOR UPDATE OF m, o;
      
      IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
        RAISE NOTICE 'Bitcoin Price on April 10, 2025 market or outcome not found, skipping';
        RETURN;
      END IF;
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
      'payout_btc_apr10_' || wb.bet_id || '_' || extract(epoch from now())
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
  AND t.signature LIKE 'payout_btc_apr10_%'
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
      'market_title', 'Bitcoin Price on April 10, 2025',
      'winning_outcome', '$75,000 - $99,999',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'CoinGecko API data'
    )
  );

  RAISE NOTICE 'Bitcoin Price on April 10, 2025 market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

-- 2. Resolve Premier League Winner 2024-2025 market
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
  WHERE m.title = 'Premier League Winner 2024-25'
  AND o.name = 'Arsenal'
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    -- Try with alternative title
    SELECT m.id, o.id INTO v_market_id, v_outcome_id
    FROM markets m
    JOIN outcomes o ON o.market_id = m.id
    WHERE (m.title = 'EPL Winner 2024-25' OR m.title LIKE '%Premier League%2024-25%' OR m.title LIKE '%EPL%2024-25%')
    AND o.name = 'Arsenal'
    AND m.status = 'active'
    FOR UPDATE OF m, o;
    
    IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
      RAISE NOTICE 'Premier League Winner 2024-25 market or outcome not found, skipping';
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
      'payout_epl_arsenal_' || wb.bet_id || '_' || extract(epoch from now())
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
  AND t.signature LIKE 'payout_epl_arsenal_%'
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
      'market_title', 'Premier League Winner 2024-25',
      'winning_outcome', 'Arsenal',
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'Official Premier League results'
    )
  );

  RAISE NOTICE 'Premier League Winner 2024-25 market resolved successfully. Total payouts: %', v_total_payouts;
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
  'Bitcoin Price on April 10, 2025',
  'Premier League Winner 2024-25'
)
OR m.title LIKE '%Bitcoin%April 10%2025%'
OR m.title LIKE '%Premier League%2024-25%'
OR m.title LIKE '%EPL%2024-25%';