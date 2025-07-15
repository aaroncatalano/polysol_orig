-- Begin transaction
BEGIN;

-- Resolve NBA Champion 2024-2025 market
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_id uuid;
  v_total_payouts numeric := 0;
  v_market_title text := 'NBA Champion 2024-2025';
  v_winning_outcome text := 'Boston Celtics';
BEGIN
  -- Get the market and outcome IDs using title-based lookup
  SELECT m.id, o.id INTO v_market_id, v_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = v_market_title
  AND o.name = v_winning_outcome
  AND m.status = 'active'
  FOR UPDATE OF m, o;

  IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
    -- Try with alternative title formats
    SELECT m.id, o.id INTO v_market_id, v_outcome_id
    FROM markets m
    JOIN outcomes o ON o.market_id = m.id
    WHERE (m.title LIKE '%NBA Champion%2024%25%' OR m.title LIKE '%NBA Champion%2024-25%' OR m.title LIKE '%NBA Champion%2024/25%')
    AND o.name = v_winning_outcome
    AND m.status = 'active'
    FOR UPDATE OF m, o;
    
    IF v_market_id IS NULL OR v_outcome_id IS NULL THEN
      RAISE EXCEPTION 'NBA Champion 2024-2025 market or Boston Celtics outcome not found';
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
      'payout_nba_celtics_' || wb.bet_id || '_' || extract(epoch from now())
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
  AND t.signature LIKE 'payout_nba_celtics_%'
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
      'market_title', v_market_title,
      'winning_outcome', v_winning_outcome,
      'total_payouts', v_total_payouts,
      'resolution_time', now(),
      'resolution_source', 'Official NBA Championship results'
    )
  );

  RAISE NOTICE 'NBA Champion 2024-2025 market resolved successfully. Total payouts: %', v_total_payouts;
END $$;

COMMIT;

-- Verify the resolution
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
  ) as winning_bets_count,
  (
    SELECT COALESCE(SUM(amount), 0)
    FROM transactions
    WHERE type = 'payout'
    AND signature LIKE 'payout_nba_celtics_%'
    AND created_at > now() - interval '1 day'
  ) as total_payouts
FROM markets m
WHERE m.title = 'NBA Champion 2024-2025'
OR m.title LIKE '%NBA Champion%2024%25%'
OR m.title LIKE '%NBA Champion%2024-25%';