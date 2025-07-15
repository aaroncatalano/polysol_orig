-- Delete the specific outcome that's causing the constraint violation
-- First, we need to delete the bets that reference this outcome

-- Delete bets referencing the problematic outcome
DELETE FROM bets
WHERE outcome_id = '55229226-20b8-4079-ab32-29e0108dec26';

-- Now we can safely delete the outcome
DELETE FROM outcomes
WHERE id = '55229226-20b8-4079-ab32-29e0108dec26';

-- Log the deletion in audit logs
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
VALUES (
  'MANUAL_CLEANUP',
  'outcomes',
  '55229226-20b8-4079-ab32-29e0108dec26',
  jsonb_build_object(
    'reason', 'Removed outcome causing foreign key constraint violation',
    'outcome_id', '55229226-20b8-4079-ab32-29e0108dec26',
    'cleanup_time', now()
  )
);