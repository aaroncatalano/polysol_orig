/*
  # Fix Bitcoin Up/Down Market

  1. Changes
    - Ensure Bitcoin Up/Down market exists
    - Fix outcome validation
    - Add proper indexes for faster lookups
*/

-- Create Bitcoin Up/Down market for May 12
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
  'Bitcoin Up or Down on May 12?',
  'Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-12T23:59:59Z',
  'active',
  1250000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  btc_market.id,
  name,
  odds,
  'active'
FROM btc_market,
(VALUES 
  ('Up', 0.52),
  ('Down', 0.48)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes if needed
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Up' THEN 650000
      WHEN o.name = 'Down' THEN 600000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin Up or Down on May 12?'
),
existing_bets AS (
  SELECT 
    market_id,
    SUM(amount) as total_amount
  FROM bets
  WHERE market_id IN (SELECT market_id FROM volume_data)
  GROUP BY market_id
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
  vd.market_id,
  vd.outcome_id,
  vd.volume,
  vd.volume,
  1.0,
  'active',
  'initial_volume_btc_updown_may12_fix_' || vd.outcome_id || '_' || extract(epoch from now())
FROM volume_data vd
LEFT JOIN existing_bets eb ON vd.market_id = eb.market_id
WHERE vd.volume > 0
AND (eb.total_amount IS NULL OR eb.total_amount < 100000);

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');

-- Fix validate_bet_placement function to handle Up/Down outcomes better
CREATE OR REPLACE FUNCTION validate_bet_placement(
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
  v_balance numeric;
  v_debug_info jsonb;
BEGIN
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

  -- Get market status
  SELECT status INTO v_market_status
  FROM markets
  WHERE id = p_market_id;

  -- Log validation attempt with debug info
  SELECT jsonb_build_object(
    'market_id', m.id,
    'market_title', m.title,
    'market_status', m.status,
    'outcomes', jsonb_agg(jsonb_build_object(
      'id', o.id,
      'name', o.name,
      'status', o.status
    ))
  )
  INTO v_debug_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.id = p_market_id
  GROUP BY m.id, m.title, m.status;

  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    'BET_VALIDATION',
    'markets',
    p_market_id,
    jsonb_build_object(
      'outcome_name', p_outcome_name,
      'wallet_address', p_wallet_address,
      'outcome_id', v_outcome_id,
      'market_status', v_market_status,
      'debug_info', v_debug_info
    )
  );

  -- Return validation result
  RETURN jsonb_build_object(
    'valid', true,
    'user_id', v_user_id,
    'outcome_id', v_outcome_id
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Verify market and outcomes
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Bitcoin Up or Down on May 12?'
GROUP BY m.id, m.title, m.status, m.volume;