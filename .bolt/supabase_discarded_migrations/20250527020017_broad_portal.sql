-- Create Bitcoin Price June market
DO $$ 
DECLARE
  v_market_id uuid;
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
    'What Price will Bitcoin hit in June?',
    'What will be the highest price that Bitcoin (BTC) reaches in June 2024? Market resolves to the highest price reached on major exchanges during the month of June 2024.',
    'crypto',
    now(),
    '2024-06-30T23:59:59Z',
    'active',
    3500000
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
    (v_market_id, '$0 - $69,999', 0.01, 'active'),
    (v_market_id, '$70,000 - $79,999', 0.05, 'active'),
    (v_market_id, '$80,000 - $89,999', 0.10, 'active'),
    (v_market_id, '$90,000 - $99,999', 0.15, 'active'),
    (v_market_id, '$100,000 - $109,999', 0.20, 'active'),
    (v_market_id, '$110,000 - $119,999', 0.20, 'active'),
    (v_market_id, '$120,000 - $129,999', 0.15, 'active'),
    (v_market_id, '$130,000 - $139,999', 0.08, 'active'),
    (v_market_id, '$140,000 - $149,999', 0.04, 'active'),
    (v_market_id, '$150,000+', 0.02, 'active');
  
  -- Delete existing bets to avoid duplicates
  DELETE FROM bets
  WHERE market_id = v_market_id;
  
  -- Initialize market volumes
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = '$0 - $69,999' THEN 35000
        WHEN o.name = '$70,000 - $79,999' THEN 175000
        WHEN o.name = '$80,000 - $89,999' THEN 350000
        WHEN o.name = '$90,000 - $99,999' THEN 525000
        WHEN o.name = '$100,000 - $109,999' THEN 700000
        WHEN o.name = '$110,000 - $119,999' THEN 700000
        WHEN o.name = '$120,000 - $129,999' THEN 525000
        WHEN o.name = '$130,000 - $139,999' THEN 280000
        WHEN o.name = '$140,000 - $149,999' THEN 140000
        WHEN o.name = '$150,000+' THEN 70000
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
    'initial_volume_btc_price_june_' || outcome_id || '_' || extract(epoch from now())
  FROM volume_data
  WHERE volume > 0;
  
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
      'market_title', 'What Price will Bitcoin hit in June?',
      'creation_time', now(),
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
CREATE INDEX IF NOT EXISTS idx_btc_price_june_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%June%';

CREATE INDEX IF NOT EXISTS idx_btc_price_june_outcomes
ON outcomes (market_id, name);

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_bitcoin_price_june_market()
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
  WHERE m.title = 'What Price will Bitcoin hit in June?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_bitcoin_price_june_market();