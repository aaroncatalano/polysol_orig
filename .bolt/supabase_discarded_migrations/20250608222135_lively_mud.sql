/*
  # Add Fed Decision June 2024 Market

  1. New Market
    - Add Fed Decision June 2024 market
    - Add Yes/No outcomes with proper odds
    - Initialize market volume
*/

-- Create Fed Decision market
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
  'Fed decision in June 2024?',
  'Will the Federal Reserve raise rates at the June 2024 FOMC meeting? Market resolves to YES if the Federal Reserve raises the federal funds rate target range at the June 2024 FOMC meeting. Market resolves to NO if the Federal Reserve maintains or cuts rates.',
  'politics',
  now(),
  '2024-06-12T18:00:00Z',
  'active',
  2800000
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
  v_yes_outcome_id uuid;
  v_no_outcome_id uuid;
BEGIN
  -- Get market ID
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Fed decision in June 2024?';
  
  -- Log the market ID for debugging
  RAISE NOTICE 'Fed Decision June 2024 market ID: %', v_market_id;
  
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
    (v_market_id, 'Yes', 0.25, 'active'),
    (v_market_id, 'No', 0.75, 'active')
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
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'Yes'), 700000, 700000, 1.0, 'active', 'initial_volume_fed_june_yes_' || extract(epoch from now())),
    (v_market_id, (SELECT id FROM outcomes WHERE market_id = v_market_id AND name = 'No'), 2100000, 2100000, 1.0, 'active', 'initial_volume_fed_june_no_' || extract(epoch from now()));
  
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
      'market_title', 'Fed decision in June 2024?',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Yes', 'odds', 0.25, 'id', v_yes_outcome_id),
        jsonb_build_object('name', 'No', 'odds', 0.75, 'id', v_no_outcome_id)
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
CREATE INDEX IF NOT EXISTS idx_fed_decision_market 
ON markets (title, category) 
WHERE category = 'politics' AND title LIKE '%Fed decision%';

CREATE INDEX IF NOT EXISTS idx_fed_decision_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');