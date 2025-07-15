/*
  # Enhanced Security and Transaction Management

  1. New Tables
    - audit_logs: Track all system activity
    - rate_limits: Implement rate limiting
    - system_metrics: Monitor system health

  2. Security
    - Enable RLS on all new tables
    - Add rate limiting functions
    - Add transaction validation functions

  3. Enhancements
    - Add transaction status tracking
    - Add fee collection tracking
    - Add system monitoring
*/

-- Audit Logs table
CREATE TABLE IF NOT EXISTS audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES users(id),
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id uuid NOT NULL,
  metadata jsonb,
  ip_address text,
  user_agent text,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Only admins can read audit logs"
  ON audit_logs
  FOR SELECT
  TO authenticated
  USING (EXISTS (
    SELECT 1 FROM users
    WHERE id = auth.uid() 
    AND wallet_address = ANY(ARRAY['admin_wallet_1', 'admin_wallet_2'])
  ));

-- Rate Limits table
CREATE TABLE IF NOT EXISTS rate_limits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES users(id),
  action_type text NOT NULL,
  request_count int DEFAULT 1,
  window_start timestamptz DEFAULT now(),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE rate_limits ENABLE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX rate_limits_user_action ON rate_limits (user_id, action_type);

-- System Metrics table
CREATE TABLE IF NOT EXISTS system_metrics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  metric_name text NOT NULL,
  metric_value numeric NOT NULL,
  metadata jsonb,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE system_metrics ENABLE ROW LEVEL SECURITY;

-- Add fee tracking to transactions
ALTER TABLE transactions 
ADD COLUMN fee_amount numeric DEFAULT 0,
ADD COLUMN fee_type text,
ADD COLUMN refund_status text,
ADD COLUMN error_message text,
ADD COLUMN signature text;

-- Add validation trigger for transactions
CREATE OR REPLACE FUNCTION validate_transaction()
RETURNS TRIGGER AS $$
BEGIN
  -- Validate amount
  IF NEW.amount <= 0 THEN
    RAISE EXCEPTION 'Invalid transaction amount';
  END IF;

  -- Validate fee calculation
  IF NEW.fee_amount < 0 OR NEW.fee_amount > NEW.amount * 0.04 THEN
    RAISE EXCEPTION 'Invalid fee amount';
  END IF;

  -- Validate signature if present
  IF NEW.signature IS NOT NULL AND LENGTH(NEW.signature) < 64 THEN
    RAISE EXCEPTION 'Invalid transaction signature';
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER validate_transaction_trigger
  BEFORE INSERT OR UPDATE ON transactions
  FOR EACH ROW
  EXECUTE FUNCTION validate_transaction();

-- Rate limiting function
CREATE OR REPLACE FUNCTION check_rate_limit(
  p_user_id uuid,
  p_action_type text,
  p_max_requests int,
  p_window_minutes int
)
RETURNS boolean AS $$
DECLARE
  v_current_count int;
  v_window_start timestamptz;
BEGIN
  -- Get or create rate limit record
  INSERT INTO rate_limits (user_id, action_type)
  VALUES (p_user_id, p_action_type)
  ON CONFLICT (user_id, action_type) DO UPDATE
  SET request_count = 
    CASE 
      WHEN rate_limits.window_start < now() - (p_window_minutes * interval '1 minute')
      THEN 1
      ELSE rate_limits.request_count + 1
    END,
    window_start = 
      CASE 
      WHEN rate_limits.window_start < now() - (p_window_minutes * interval '1 minute')
      THEN now()
      ELSE rate_limits.window_start
      END
  RETURNING request_count INTO v_current_count;

  -- Check if limit exceeded
  RETURN v_current_count <= p_max_requests;
END;
$$ LANGUAGE plpgsql;

-- Audit logging function
CREATE OR REPLACE FUNCTION log_audit_event(
  p_user_id uuid,
  p_action text,
  p_entity_type text,
  p_entity_id uuid,
  p_metadata jsonb DEFAULT NULL,
  p_ip_address text DEFAULT NULL,
  p_user_agent text DEFAULT NULL
)
RETURNS void AS $$
BEGIN
  INSERT INTO audit_logs (
    user_id, action, entity_type, entity_id, 
    metadata, ip_address, user_agent
  )
  VALUES (
    p_user_id, p_action, p_entity_type, p_entity_id,
    p_metadata, p_ip_address, p_user_agent
  );
END;
$$ LANGUAGE plpgsql;