-- Fix Eagles vs Cowboys market
DO $$ 
DECLARE
  v_market_id uuid;
  v_eagles_outcome_id uuid;
  v_cowboys_outcome_id uuid;
BEGIN
  -- Create or update market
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
    'Philadelphia Eagles vs Dallas Cowboys',
    'NFL game between Philadelphia Eagles and Dallas Cowboys on September 4, 2024',
    'sports',
    '2024-09-04T20:20:00-04:00',
    '2024-09-04T23:30:00-04:00',
    'active',
    2500000
  )
  ON CONFLICT (title) DO UPDATE
  SET 
    description = EXCLUDED.description,
    start_time = EXCLUDED.start_time,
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
    (v_market_id, 'Philadelphia Eagles', 0.30, 'active'),
    (v_market_id, 'Dallas Cowboys', 0.70, 'active')
  RETURNING id, name INTO v_eagles_outcome_id, v_cowboys_outcome_id;
  
  RAISE NOTICE 'Created outcomes: Eagles (%), Cowboys (%)', v_eagles_outcome_id, v_cowboys_outcome_id;
  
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
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Philadelphia Eagles'), 750000, 750000, 1.0, 'active', 'initial_volume_eagles_cowboys_eagles_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Dallas Cowboys'), 1750000, 1750000, 1.0, 'active', 'initial_volume_eagles_cowboys_cowboys_' || extract(epoch from now()));
  
  -- Log the creation in audit logs
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_CREATION_FIX',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Philadelphia Eagles vs Dallas Cowboys',
      'fix_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Philadelphia Eagles', 'odds', 0.30, 'id', v_eagles_outcome_id),
        jsonb_build_object('name', 'Dallas Cowboys', 'odds', 0.70, 'id', v_cowboys_outcome_id)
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
CREATE INDEX IF NOT EXISTS idx_nfl_eagles_cowboys_market 
ON markets (title, category) 
WHERE category = 'sports' AND title LIKE '%Eagles%Cowboys%';

CREATE INDEX IF NOT EXISTS idx_nfl_eagles_cowboys_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Philadelphia Eagles', 'Dallas Cowboys');

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_eagles_cowboys_market()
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
  WHERE m.title = 'Philadelphia Eagles vs Dallas Cowboys'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_eagles_cowboys_market();