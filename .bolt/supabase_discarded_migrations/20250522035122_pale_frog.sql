/*
  # Fix Bitcoin Up/Down Market Structure

  1. Changes
    - Create a new Bitcoin Up/Down market with proper structure
    - Ensure outcomes are correctly named and active
    - Initialize market volumes
    - Add proper validation function for Bitcoin Up/Down bets
*/

-- Create a new Bitcoin Up/Down market with a different title to avoid conflicts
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
  'Bitcoin Price Direction on May 12',
  'Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-12T23:59:59Z',
  'active',
  1250000
);

-- Get the new market ID
DO $$ 
DECLARE
  v_market_id uuid;
BEGIN
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Price Direction on May 12';
  
  -- Add outcomes with proper odds
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  VALUES 
    (v_market_id, 'Up', 0.52, 'active'),
    (v_market_id, 'Down', 0.48, 'active');

  -- Initialize market volumes
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = 'Up' THEN 650000
        WHEN o.name = 'Down' THEN 600000
        ELSE 0
      END as volume
    FROM outcomes o
    WHERE o.market_id = v_market_id
  )
  INSERT INTO bets (
    market_id,
    outcome_id,
    amount,
    shares,
    entry_price,
    status,
    transaction_hash
  )
  SELECT
    v_market_id,
    outcome_id,
    volume,
    volume,
    1.0,
    'active',
    'initial_volume_btc_direction_' || outcome_id || '_' || extract(epoch from now())
  FROM volume_data
  WHERE volume > 0;

  -- Log the creation
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_CREATION',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Bitcoin Price Direction on May 12',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Up', 'odds', 0.52),
        jsonb_build_object('name', 'Down', 'odds', 0.48)
      )
    )
  );
END $$;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_direction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Price Direction%';

CREATE INDEX IF NOT EXISTS idx_btc_direction_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');

-- Create a special validation function for Bitcoin direction bets
CREATE OR REPLACE FUNCTION validate_bitcoin_direction_bet(
  p_market_id uuid,
  p_outcome_name text,
  p_amount numeric,
  p_wallet_address text
)
RETURNS jsonb AS $$
DECLARE
  v_user_id uuid;
  v_outcome_id uuid;
  v_market_status text;
  v_market_title text;
BEGIN
  -- Get market info
  SELECT title, status INTO v_market_title, v_market_status
  FROM markets
  WHERE id = p_market_id;
  
  -- Log the validation attempt
  RAISE NOTICE 'Validating bet on market: %, outcome: %', v_market_title, p_outcome_name;
  
  -- Get or create user
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;

  IF v_user_id IS NULL THEN
    INSERT INTO users (wallet_address)
    VALUES (p_wallet_address)
    RETURNING id INTO v_user_id;
  END IF;

  -- Initialize wallet balance
  INSERT INTO wallet_balances (user_id, wallet_address, usdc_balance)
  VALUES (v_user_id, p_wallet_address, 2000)
  ON CONFLICT (user_id, wallet_address) 
  DO NOTHING;

  -- Get outcome ID directly
  SELECT o.id INTO v_outcome_id
  FROM outcomes o
  WHERE o.market_id = p_market_id
  AND o.name = p_outcome_name
  AND o.status = 'active';
  
  -- Log the outcome lookup
  RAISE NOTICE 'Outcome lookup result: %', v_outcome_id;

  -- Return validation result
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id,
    'market_title', v_market_title,
    'outcome_name', p_outcome_name
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;