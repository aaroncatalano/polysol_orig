-- Create Ravens vs Bills NFL game
DO $$ 
DECLARE
  v_market_id uuid;
  v_ravens_outcome_id uuid;
  v_bills_outcome_id uuid;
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
    'Baltimore Ravens at Buffalo Bills',
    'NFL game between Baltimore Ravens and Buffalo Bills on September 7, 2024',
    'sports',
    '2024-09-07T13:00:00-04:00',
    '2024-09-07T16:30:00-04:00',
    'active',
    1500000
  )
  ON CONFLICT (title) DO UPDATE
  SET 
    description = EXCLUDED.description,
    start_time = EXCLUDED.start_time,
    end_time = EXCLUDED.end_time,
    status = 'active',
    volume = EXCLUDED.volume
  RETURNING id INTO v_market_id;
  
  RAISE NOTICE 'Created/updated Ravens vs Bills market with ID: %', v_market_id;
  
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
    (v_market_id, 'Baltimore Ravens', 0.55, 'active'),
    (v_market_id, 'Buffalo Bills', 0.45, 'active')
  RETURNING id, name INTO v_ravens_outcome_id, v_bills_outcome_id;
  
  RAISE NOTICE 'Created outcomes: Ravens (%), Bills (%)', v_ravens_outcome_id, v_bills_outcome_id;
  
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
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Baltimore Ravens'), 825000, 825000, 1.0, 'active', 'initial_volume_ravens_bills_ravens_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Buffalo Bills'), 675000, 675000, 1.0, 'active', 'initial_volume_ravens_bills_bills_' || extract(epoch from now()));
  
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
      'market_title', 'Baltimore Ravens at Buffalo Bills',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Baltimore Ravens', 'odds', 0.55, 'id', v_ravens_outcome_id),
        jsonb_build_object('name', 'Buffalo Bills', 'odds', 0.45, 'id', v_bills_outcome_id)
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

-- Create Vikings vs Bears NFL game
DO $$ 
DECLARE
  v_market_id uuid;
  v_vikings_outcome_id uuid;
  v_bears_outcome_id uuid;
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
    'Minnesota Vikings at Chicago Bears',
    'NFL game between Minnesota Vikings and Chicago Bears on September 8, 2024',
    'sports',
    '2024-09-08T13:00:00-04:00',
    '2024-09-08T16:30:00-04:00',
    'active',
    1500000
  )
  ON CONFLICT (title) DO UPDATE
  SET 
    description = EXCLUDED.description,
    start_time = EXCLUDED.start_time,
    end_time = EXCLUDED.end_time,
    status = 'active',
    volume = EXCLUDED.volume
  RETURNING id INTO v_market_id;
  
  RAISE NOTICE 'Created/updated Vikings vs Bears market with ID: %', v_market_id;
  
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
    (v_market_id, 'Minnesota Vikings', 0.55, 'active'),
    (v_market_id, 'Chicago Bears', 0.45, 'active')
  RETURNING id, name INTO v_vikings_outcome_id, v_bears_outcome_id;
  
  RAISE NOTICE 'Created outcomes: Vikings (%), Bears (%)', v_vikings_outcome_id, v_bears_outcome_id;
  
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
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Minnesota Vikings'), 825000, 825000, 1.0, 'active', 'initial_volume_vikings_bears_vikings_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Chicago Bears'), 675000, 675000, 1.0, 'active', 'initial_volume_vikings_bears_bears_' || extract(epoch from now()));
  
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
      'market_title', 'Minnesota Vikings at Chicago Bears',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Minnesota Vikings', 'odds', 0.55, 'id', v_vikings_outcome_id),
        jsonb_build_object('name', 'Chicago Bears', 'odds', 0.45, 'id', v_bears_outcome_id)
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

-- Add better indexes for NFL market lookups
CREATE INDEX IF NOT EXISTS idx_nfl_games_market 
ON markets (title, category) 
WHERE category = 'sports' AND description LIKE '%NFL game%';

CREATE INDEX IF NOT EXISTS idx_nfl_games_outcomes
ON outcomes (market_id, name);

-- Create a function to verify the NFL market setup
CREATE OR REPLACE FUNCTION verify_nfl_games()
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_agg(
    jsonb_build_object(
      'market_id', m.id,
      'title', m.title,
      'status', m.status,
      'volume', m.volume,
      'outcomes', (
        SELECT jsonb_agg(jsonb_build_object(
          'id', o.id,
          'name', o.name,
          'odds', o.odds,
          'status', o.status
        ))
        FROM outcomes o
        WHERE o.market_id = m.id
      )
    )
  )
  INTO v_market_info
  FROM markets m
  WHERE m.description LIKE '%NFL game%'
  AND m.status = 'active';

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_nfl_games();