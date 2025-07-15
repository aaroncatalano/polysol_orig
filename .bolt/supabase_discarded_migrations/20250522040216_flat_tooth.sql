/*
  # Add Bitcoin Up/Down Market for May 23
  
  1. New Market
    - Add Bitcoin Up/Down market for May 23
    - Add Up/Down outcomes with 70%/30% odds
    - Initialize market volume
*/

-- Create Bitcoin Up/Down market for May 23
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
  'Bitcoin Up or Down on May 23?',
  'Will Bitcoin price be higher or lower at the end of May 23, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-23T23:59:59Z',
  'active',
  1500000
);

-- Get the new market ID
DO $$ 
DECLARE
  v_market_id uuid;
BEGIN
  SELECT id INTO v_market_id
  FROM markets
  WHERE title = 'Bitcoin Up or Down on May 23?';
  
  -- Add outcomes with proper odds
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  VALUES 
    (v_market_id, 'Up', 0.70, 'active'),
    (v_market_id, 'Down', 0.30, 'active');

  -- Initialize market volumes
  WITH volume_data AS (
    SELECT o.id as outcome_id, o.name,
      CASE 
        WHEN o.name = 'Up' THEN 1050000
        WHEN o.name = 'Down' THEN 450000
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
    'initial_volume_btc_updown_may23_' || outcome_id || '_' || extract(epoch from now())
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
      'market_title', 'Bitcoin Up or Down on May 23?',
      'creation_time', now(),
      'outcomes', jsonb_build_array(
        jsonb_build_object('name', 'Up', 'odds', 0.70),
        jsonb_build_object('name', 'Down', 'odds', 0.30)
      )
    )
  );
END $$;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_may23_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down on May 23%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_may23_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Up', 'Down');