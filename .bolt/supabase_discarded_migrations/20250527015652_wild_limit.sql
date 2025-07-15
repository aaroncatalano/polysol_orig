-- Create Bitcoin 122K June market
DO $$ 
DECLARE
  v_market_id uuid;
  v_yes_outcome_id uuid;
  v_no_outcome_id uuid;
BEGIN
  -- Create new market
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
    'Will Bitcoin go over 122K in June?',
    'Will the price of Bitcoin (BTC) exceed $122,000 at any point during June 2024? Market resolves to "Yes" if the price on any major exchange exceeds $122,000 before the end of June 2024.',
    'crypto',
    now(),
    '2024-06-30T23:59:59Z',
    'active',
    3000000
  )
  ON CONFLICT (title) DO UPDATE
  SET 
    description = EXCLUDED.description,
    end_time = EXCLUDED.end_time,
    status = 'active',
    volume = EXCLUDED.volume
  RETURNING id INTO v_market_id;
  
  RAISE NOTICE 'Created/updated market with ID: %', v_market_id;
  
  -- Delete existing outcomes to ensure clean state
  DELETE FROM outcomes
  WHERE market_id = v_market_id;
  
  -- Add outcomes with proper odds
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  VALUES 
    (v_market_id, 'Yes', 0.60, 'active'),
    (v_market_id, 'No', 0.40, 'active')
  RETURNING id, name INTO v_yes_outcome_id, v_no_outcome_id;
  
  RAISE NOTICE 'Created outcomes: Yes (%), No (%)', v_yes_outcome_id, v_no_outcome_id;
  
  -- Delete existing bets to avoid duplicates
  DELETE FROM bets
  WHERE market_id = v_market_id;
  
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
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Yes'), 1800000, 1800000, 1.0, 'active', 'initial_volume_btc_122k_june_yes_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'No'), 1200000, 1200000, 1.0, 'active', 'initial_volume_btc_122k_june_no_' || extract(epoch from now()));
  
  -- Log the creation in audit logs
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
      'market_title', 'Will Bitcoin go over 122K in June?',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Yes', 'odds', 0.60, 'id', v_yes_outcome_id),
        jsonb_build_object('name', 'No', 'odds', 0.40, 'id', v_no_outcome_id)
      )
    )
  );
  
  -- Print the outcomes for verification
  RAISE NOTICE 'Final outcomes:';
  FOR r IN (
    SELECT id, name, odds, status
    FROM outcomes
    WHERE market_id = v_market_id
  ) LOOP
    RAISE NOTICE 'ID: %, Name: %, Odds: %, Status: %', r.id, r.name, r.odds, r.status;
  END LOOP;
  
  -- Update market volume based on bets
  UPDATE markets
  SET volume = (
    SELECT COALESCE(SUM(amount), 0)
    FROM bets
    WHERE market_id = v_market_id
    AND status = 'active'
  )
  WHERE id = v_market_id;
END $$;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_122k_june_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%122K%June%';

CREATE INDEX IF NOT EXISTS idx_btc_122k_june_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_bitcoin_122k_june_market()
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
  WHERE m.title = 'Will Bitcoin go over 122K in June?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_bitcoin_122k_june_market();