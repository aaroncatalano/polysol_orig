-- Create Bitcoin Up/Down market for June 4
DO $$ 
DECLARE
  v_market_id uuid;
  v_up_outcome_id uuid;
  v_down_outcome_id uuid;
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
    'Bitcoin Up or Down on June 4?',
    'Will Bitcoin price be higher or lower at the end of June 4, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
    'crypto',
    now(),
    '2024-06-04T23:59:59Z',
    'active',
    2500000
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
    (v_market_id, 'Up', 0.70, 'active'),
    (v_market_id, 'Down', 0.30, 'active')
  RETURNING id, name INTO v_up_outcome_id, v_down_outcome_id;
  
  RAISE NOTICE 'Created outcomes: Up (%), Down (%)', v_up_outcome_id, v_down_outcome_id;
  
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
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Up'), 1750000, 1750000, 1.0, 'active', 'initial_volume_btc_updown_june4_up_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Down'), 750000, 750000, 1.0, 'active', 'initial_volume_btc_updown_june4_down_' || extract(epoch from now()));
  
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
      'market_title', 'Bitcoin Up or Down on June 4?',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Up', 'odds', 0.70, 'id', v_up_outcome_id),
        jsonb_build_object('name', 'Down', 'odds', 0.30, 'id', v_down_outcome_id)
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
CREATE INDEX IF NOT EXISTS idx_btc_updown_june4_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on June 4%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_june4_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');

-- Create a function to verify the market setup
CREATE OR REPLACE FUNCTION verify_bitcoin_updown_june4_market()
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
  WHERE m.title = 'Bitcoin Up or Down on June 4?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify the market setup
SELECT verify_bitcoin_updown_june4_market();