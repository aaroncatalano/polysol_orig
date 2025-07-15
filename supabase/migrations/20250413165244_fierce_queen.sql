/*
  # Verify NCAA Tournament Market Resolution
  
  1. Verification
    - Check market resolution status
    - Verify winner was set correctly
    - Confirm payouts were initiated
    - Validate transaction records
*/

-- Verify market resolution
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
    FROM outcomes o
    WHERE o.market_id = m.id
    AND o.status = 'loser'
  ) as losing_outcomes_count,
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
  ) as losing_bets_count,
  (
    SELECT COALESCE(SUM(amount), 0)
    FROM transactions
    WHERE type = 'payout'
    AND signature LIKE 'payout_ncaa_%'
  ) as total_payouts,
  (
    SELECT COUNT(*)
    FROM audit_logs
    WHERE action = 'MARKET_RESOLVED'
    AND entity_type = 'markets'
    AND entity_id = m.id
  ) as resolution_audit_count
FROM markets m
WHERE m.title = '2025 NCAA Tournament Winner';

-- Log verification results
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'RESOLUTION_VERIFICATION',
  'markets',
  m.id,
  jsonb_build_object(
    'market_title', m.title,
    'verification_time', now(),
    'status', m.status,
    'resolution_time', m.resolution_time,
    'winning_outcome', (
      SELECT o.name
      FROM outcomes o
      WHERE o.market_id = m.id
      AND o.status = 'winner'
    ),
    'payouts_processed', (
      SELECT COUNT(*) > 0
      FROM transactions
      WHERE type = 'payout'
      AND signature LIKE 'payout_ncaa_%'
    )
  )
FROM markets m
WHERE m.title = '2025 NCAA Tournament Winner';