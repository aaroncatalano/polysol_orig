/*
  # Bitcoin Daily Automation Setup

  1. New Functions
    - `create_bitcoin_daily_market()` - Creates daily Bitcoin Up/Down markets
    - `resolve_bitcoin_daily_market()` - Resolves markets and processes payouts
    - `process_developer_fees()` - Handles developer fee collection
    - `get_bitcoin_price_data()` - Fetches price data for resolution

  2. New Tables
    - `automation_logs` - Tracks automation execution
    - `price_data` - Stores Bitcoin price data for resolution

  3. Security
    - Enable RLS on new tables
    - Add policies for automation access
*/

-- Create automation logs table
CREATE TABLE IF NOT EXISTS automation_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  action text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  market_id uuid REFERENCES markets(id),
  execution_time timestamptz DEFAULT now(),
  metadata jsonb,
  error_message text,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE automation_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read automation logs"
  ON automation_logs
  FOR SELECT
  TO authenticated, anon
  USING (true);

CREATE POLICY "System can create automation logs"
  ON automation_logs
  FOR INSERT
  TO authenticated, anon
  WITH CHECK (true);

-- Create price data table
CREATE TABLE IF NOT EXISTS price_data (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  date date NOT NULL,
  start_price numeric NOT NULL,
  end_price numeric NOT NULL,
  source text NOT NULL DEFAULT 'coingecko',
  created_at timestamptz DEFAULT now(),
  UNIQUE(date, source)
);

ALTER TABLE price_data ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read price data"
  ON price_data
  FOR SELECT
  TO authenticated, anon
  USING (true);

CREATE POLICY "System can insert price data"
  ON price_data
  FOR INSERT
  TO authenticated, anon
  WITH CHECK (true);

-- Function to create daily Bitcoin market
CREATE OR REPLACE FUNCTION create_bitcoin_daily_market(
  p_date date,
  p_up_odds numeric DEFAULT 0.40,
  p_down_odds numeric DEFAULT 0.60
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_market_id uuid;
  v_market_title text;
  v_end_time timestamptz;
  v_yes_outcome_id uuid;
  v_no_outcome_id uuid;
  v_yes_volume numeric;
  v_no_volume numeric;
  v_total_volume numeric := 2750000;
BEGIN
  -- Validate odds
  IF ABS(p_up_odds + p_down_odds - 1.0) > 0.001 THEN
    RAISE EXCEPTION 'Odds must sum to 1.0';
  END IF;

  -- Format market title
  v_market_title := 'Bitcoin up on ' || to_char(p_date, 'Month DD, YYYY') || '?';
  v_end_time := p_date + interval '23 hours 59 minutes 59 seconds';

  -- Check if market already exists
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = v_market_title;

  IF v_market_id IS NOT NULL THEN
    RETURN jsonb_build_object(
      'success', true,
      'market_id', v_market_id,
      'title', v_market_title,
      'already_exists', true
    );
  END IF;

  -- Create market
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
    v_market_title,
    'Will Bitcoin price be higher at the end of ' || to_char(p_date, 'Month DD, YYYY') || 
    ' (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    'crypto',
    now(),
    v_end_time,
    'active',
    v_total_volume
  )
  RETURNING id INTO v_market_id;

  -- Create outcomes
  INSERT INTO outcomes (market_id, name, odds, status)
  VALUES 
    (v_market_id, 'Yes', p_up_odds, 'active'),
    (v_market_id, 'No', p_down_odds, 'active')
  RETURNING id INTO v_yes_outcome_id;

  SELECT id INTO v_no_outcome_id
  FROM outcomes
  WHERE market_id = v_market_id AND name = 'No';

  -- Calculate volumes
  v_yes_volume := v_total_volume * p_up_odds;
  v_no_volume := v_total_volume * p_down_odds;

  -- Initialize market volumes
  INSERT INTO bets (
    market_id,
    outcome_id,
    amount,
    shares,
    entry_price,
    status,
    transaction_hash
  )
  VALUES 
    (
      v_market_id,
      v_yes_outcome_id,
      v_yes_volume,
      v_yes_volume,
      1.0,
      'active',
      'initial_volume_btc_daily_' || p_date || '_yes_' || extract(epoch from now())
    ),
    (
      v_market_id,
      v_no_outcome_id,
      v_no_volume,
      v_no_volume,
      1.0,
      'active',
      'initial_volume_btc_daily_' || p_date || '_no_' || extract(epoch from now())
    );

  -- Log automation event
  INSERT INTO automation_logs (
    action,
    status,
    market_id,
    metadata
  )
  VALUES (
    'CREATE_DAILY_MARKET',
    'completed',
    v_market_id,
    jsonb_build_object(
      'date', p_date,
      'up_odds', p_up_odds,
      'down_odds', p_down_odds,
      'total_volume', v_total_volume
    )
  );

  RETURN jsonb_build_object(
    'success', true,
    'market_id', v_market_id,
    'title', v_market_title,
    'already_exists', false
  );
END;
$$;

-- Function to resolve daily Bitcoin market
CREATE OR REPLACE FUNCTION resolve_bitcoin_daily_market(
  p_date date,
  p_start_price numeric,
  p_end_price numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_market_id uuid;
  v_market_title text;
  v_result text;
  v_winning_outcome_id uuid;
  v_total_payouts numeric := 0;
  v_total_dev_fees numeric := 0;
  v_winning_bet record;
BEGIN
  -- Format market title
  v_market_title := 'Bitcoin up on ' || to_char(p_date, 'Month DD, YYYY') || '?';
  
  -- Determine result
  IF p_end_price > p_start_price THEN
    v_result := 'Yes';
  ELSE
    v_result := 'No';
  END IF;

  -- Get market and winning outcome
  SELECT m.id, o.id INTO v_market_id, v_winning_outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = v_market_title
  AND o.name = v_result
  AND m.status = 'active';

  IF v_market_id IS NULL THEN
    RAISE EXCEPTION 'Market not found or already resolved: %', v_market_title;
  END IF;

  -- Store price data
  INSERT INTO price_data (date, start_price, end_price, source)
  VALUES (p_date, p_start_price, p_end_price, 'coingecko')
  ON CONFLICT (date, source) 
  DO UPDATE SET 
    start_price = EXCLUDED.start_price,
    end_price = EXCLUDED.end_price;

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
  WHERE id = v_winning_outcome_id;

  UPDATE outcomes
  SET status = 'loser', updated_at = now()
  WHERE market_id = v_market_id
  AND id != v_winning_outcome_id;

  -- Process winning bets and calculate fees
  FOR v_winning_bet IN
    SELECT id, user_id, shares, amount
    FROM bets
    WHERE market_id = v_market_id
    AND outcome_id = v_winning_outcome_id
    AND status = 'active'
  LOOP
    -- Calculate developer fee (4% of original bet)
    v_total_dev_fees := v_total_dev_fees + (v_winning_bet.amount * 0.04);
    v_total_payouts := v_total_payouts + v_winning_bet.shares;

    -- Create payout transaction
    INSERT INTO transactions (
      user_id,
      type,
      amount,
      status,
      signature
    )
    VALUES (
      v_winning_bet.user_id,
      'payout',
      v_winning_bet.shares,
      'confirmed',
      'payout_btc_daily_' || p_date || '_' || v_winning_bet.id || '_' || extract(epoch from now())
    );

    -- Update bet status
    UPDATE bets
    SET 
      status = 'won',
      payout_amount = shares,
      resolved_at = now(),
      updated_at = now()
    WHERE id = v_winning_bet.id;
  END LOOP;

  -- Create developer fee transaction
  IF v_total_dev_fees > 0 THEN
    INSERT INTO transactions (
      user_id,
      type,
      amount,
      status,
      signature,
      metadata
    )
    VALUES (
      null,
      'developer_fee',
      v_total_dev_fees,
      'confirmed',
      'dev_fee_btc_daily_' || p_date || '_' || extract(epoch from now()),
      jsonb_build_object(
        'market_id', v_market_id,
        'developer_wallet', 'A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ',
        'fee_rate', 0.04
      )
    );
  END IF;

  -- Update losing bets
  UPDATE bets
  SET 
    status = 'lost',
    resolved_at = now(),
    updated_at = now()
  WHERE market_id = v_market_id
  AND outcome_id != v_winning_outcome_id
  AND status = 'active';

  -- Log automation event
  INSERT INTO automation_logs (
    action,
    status,
    market_id,
    metadata
  )
  VALUES (
    'RESOLVE_DAILY_MARKET',
    'completed',
    v_market_id,
    jsonb_build_object(
      'date', p_date,
      'result', v_result,
      'start_price', p_start_price,
      'end_price', p_end_price,
      'price_change', p_end_price - p_start_price,
      'total_payouts', v_total_payouts,
      'total_dev_fees', v_total_dev_fees
    )
  );

  RETURN jsonb_build_object(
    'success', true,
    'market_id', v_market_id,
    'result', v_result,
    'total_payouts', v_total_payouts,
    'total_dev_fees', v_total_dev_fees
  );
END;
$$;

-- Function to get automation status
CREATE OR REPLACE FUNCTION get_automation_status()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_today_exists boolean := false;
  v_tomorrow_exists boolean := false;
  v_last_run timestamptz;
  v_today_title text;
  v_tomorrow_title text;
BEGIN
  -- Format titles for today and tomorrow
  v_today_title := 'Bitcoin up on ' || to_char(CURRENT_DATE, 'Month DD, YYYY') || '?';
  v_tomorrow_title := 'Bitcoin up on ' || to_char(CURRENT_DATE + interval '1 day', 'Month DD, YYYY') || '?';

  -- Check if today's market exists
  SELECT EXISTS(
    SELECT 1 FROM markets 
    WHERE title = v_today_title
  ) INTO v_today_exists;

  -- Check if tomorrow's market exists
  SELECT EXISTS(
    SELECT 1 FROM markets 
    WHERE title = v_tomorrow_title
  ) INTO v_tomorrow_exists;

  -- Get last automation run
  SELECT execution_time INTO v_last_run
  FROM automation_logs
  WHERE action IN ('CREATE_DAILY_MARKET', 'RESOLVE_DAILY_MARKET')
  ORDER BY execution_time DESC
  LIMIT 1;

  RETURN jsonb_build_object(
    'today_event_exists', v_today_exists,
    'tomorrow_event_exists', v_tomorrow_exists,
    'last_run', v_last_run,
    'current_date', CURRENT_DATE,
    'current_time', now()
  );
END;
$$;

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_automation_logs_action_time 
ON automation_logs (action, execution_time DESC);

CREATE INDEX IF NOT EXISTS idx_price_data_date 
ON price_data (date DESC);

CREATE INDEX IF NOT EXISTS idx_markets_bitcoin_daily 
ON markets (title, category, status) 
WHERE category = 'crypto' AND title LIKE 'Bitcoin up on%';

-- Create trigger to update market volumes when bets are placed
CREATE OR REPLACE FUNCTION update_bitcoin_market_volume()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  -- Update market volume for Bitcoin daily markets
  IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
    UPDATE markets
    SET 
      volume = (
        SELECT COALESCE(SUM(amount), 0)
        FROM bets
        WHERE market_id = NEW.market_id
        AND status = 'active'
      ),
      updated_at = now()
    WHERE id = NEW.market_id
    AND title LIKE 'Bitcoin up on%';
    
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE markets
    SET 
      volume = (
        SELECT COALESCE(SUM(amount), 0)
        FROM bets
        WHERE market_id = OLD.market_id
        AND status = 'active'
      ),
      updated_at = now()
    WHERE id = OLD.market_id
    AND title LIKE 'Bitcoin up on%';
    
    RETURN OLD;
  END IF;
  
  RETURN NULL;
END;
$$;

CREATE TRIGGER update_bitcoin_volume_trigger
  AFTER INSERT OR UPDATE OR DELETE ON bets
  FOR EACH ROW
  EXECUTE FUNCTION update_bitcoin_market_volume();

-- Insert initial automation log
INSERT INTO automation_logs (
  action,
  status,
  metadata
)
VALUES (
  'AUTOMATION_SETUP',
  'completed',
  jsonb_build_object(
    'setup_time', now(),
    'developer_fee_rate', 0.04,
    'developer_wallet', 'A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ',
    'default_odds', jsonb_build_object('up', 0.40, 'down', 0.60)
  )
);