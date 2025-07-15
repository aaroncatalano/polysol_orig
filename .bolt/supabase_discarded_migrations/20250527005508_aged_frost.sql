/*
  # Fix Bitcoin Prediction Market

  1. Changes
    - Ensure Bitcoin prediction market exists with correct title
    - Fix outcome names to match exactly what the frontend expects
    - Add proper indexes for faster lookups
*/

-- Create Bitcoin Prediction market if it doesn't exist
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
  'Will Bitcoin price go over $120K by June 25th?',
  'Will the price of Bitcoin (BTC) exceed $120,000 at any point before June 25th, 2025? Market resolves to YES if the price on any major exchange exceeds $120,000 before the end date.',
  'crypto',
  now(),
  '2025-06-25T23:59:59Z',
  'active',
  3750000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Get the market ID
DO $$ 
DECLARE
  v_market_id uuid;
  v_outcome_count integer;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Will Bitcoin price go over $120K by June 25th?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Bitcoin Prediction market ID: %', v_market_id;
  
  -- Count existing outcomes
  SELECT COUNT(*) INTO v_outcome_count
  FROM outcomes
  WHERE market_id = v_market_id;
  
  RAISE NOTICE 'Existing outcome count: %', v_outcome_count;
  
  -- If no outcomes exist, create them
  IF v_outcome_count = 0 THEN
    -- Add outcomes with proper odds
    INSERT INTO outcomes (
      market_id,
      name,
      odds,
      status
    )
    VALUES 
      (v_market_id, 'Yes', 0.60, 'active'),
      (v_market_id, 'No', 0.40, 'active');
      
    RAISE NOTICE 'Created new outcomes for market';
  ELSE
    -- Update existing outcomes to ensure they have the correct names
    UPDATE outcomes
    SET 
      name = CASE 
        WHEN name ILIKE '%yes%' THEN 'Yes'
        WHEN name ILIKE '%no%' THEN 'No'
        ELSE name
      END,
      odds = CASE 
        WHEN name ILIKE '%yes%' THEN 0.60
        WHEN name ILIKE '%no%' THEN 0.40
        ELSE odds
      END,
      status = 'active'
    WHERE market_id = v_market_id;
    
    RAISE NOTICE 'Updated existing outcomes for market';
  END IF;
  
  -- Initialize market volumes if needed
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = 'Yes' THEN 2250000
        WHEN o.name = 'No' THEN 1500000
        ELSE 0
      END as volume
    FROM outcomes o
    WHERE o.market_id = v_market_id
  ),
  existing_bets AS (
    SELECT 
      outcome_id,
      SUM(amount) as total_amount
    FROM bets
    WHERE market_id = v_market_id
    GROUP BY outcome_id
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
    vd.outcome_id,
    vd.volume,
    vd.volume,
    1.0,
    'active',
    'initial_volume_btc_prediction_fix_' || vd.outcome_id || '_' || extract(epoch from now())
  FROM volume_data vd
  LEFT JOIN existing_bets eb ON vd.outcome_id = eb.outcome_id
  WHERE vd.volume > 0
  AND (eb.total_amount IS NULL OR eb.total_amount < 10000);
  
  -- Log the outcomes after creation/update
  RAISE NOTICE 'Final outcomes:';
  FOR r IN (
    SELECT id, name, odds, status
    FROM outcomes
    WHERE market_id = v_market_id
  ) LOOP
    RAISE NOTICE 'ID: %, Name: %, Odds: %, Status: %', r.id, r.name, r.odds, r.status;
  END LOOP;
  
  -- Log the creation/update in audit logs
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_FIX',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Will Bitcoin price go over $120K by June 25th?',
      'fix_time', now(),
      'outcomes', (
        SELECT jsonb_agg(jsonb_build_object(
          'id', o.id,
          'name', o.name,
          'odds', o.odds,
          'status', o.status
        ))
        FROM outcomes o
        WHERE o.market_id = v_market_id
      )
    )
  );
END $$;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_prediction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%120K%';

CREATE INDEX IF NOT EXISTS idx_btc_prediction_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_bitcoin_prediction_market()
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_build_object(
    'market_id', m.id,
    'title', m.title,
    'status', m.status,
    'volume', m.volume,
    'outcomes', jsonb_agg(jsonb_build_object(
      'id', o.id,
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    ))
  )
  INTO v_market_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Will Bitcoin price go over $120K by June 25th?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_bitcoin_prediction_market();