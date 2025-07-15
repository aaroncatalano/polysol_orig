-- Fix Bitcoin daily markets
DO $$ 
DECLARE
  v_june21_id uuid;
  v_june22_id uuid;
  v_june23_id uuid;
  v_outcome_count_june21 integer;
  v_outcome_count_june22 integer;
  v_outcome_count_june23 integer;
BEGIN
  -- Get market IDs
  SELECT id INTO v_june21_id FROM markets WHERE title = 'Bitcoin up on June 21 2025?';
  SELECT id INTO v_june22_id FROM markets WHERE title = 'Bitcoin up on June 22 2025?';
  SELECT id INTO v_june23_id FROM markets WHERE title = 'Bitcoin up on June 23 2025?';
  
  -- Count existing outcomes
  SELECT COUNT(*) INTO v_outcome_count_june21 FROM outcomes WHERE market_id = v_june21_id;
  SELECT COUNT(*) INTO v_outcome_count_june22 FROM outcomes WHERE market_id = v_june22_id;
  SELECT COUNT(*) INTO v_outcome_count_june23 FROM outcomes WHERE market_id = v_june23_id;
  
  -- Ensure all markets are active
  UPDATE markets 
  SET 
    status = 'active',
    updated_at = now()
  WHERE id IN (v_june21_id, v_june22_id, v_june23_id);
  
  -- For June 21 market
  IF v_june21_id IS NOT NULL THEN
    -- If outcomes exist, update them
    IF v_outcome_count_june21 > 0 THEN
      -- Update existing outcomes
      UPDATE outcomes
      SET 
        odds = CASE name
          WHEN 'Yes' THEN 0.70
          WHEN 'No' THEN 0.30
          ELSE odds
        END,
        status = 'active',
        updated_at = now()
      WHERE market_id = v_june21_id;
    ELSE
      -- Create new outcomes if none exist
      INSERT INTO outcomes (
        market_id,
        name,
        odds,
        status
      )
      VALUES 
        (v_june21_id, 'Yes', 0.70, 'active'),
        (v_june21_id, 'No', 0.30, 'active');
    END IF;
  END IF;
  
  -- For June 22 market
  IF v_june22_id IS NOT NULL THEN
    -- If outcomes exist, update them
    IF v_outcome_count_june22 > 0 THEN
      -- Update existing outcomes
      UPDATE outcomes
      SET 
        odds = CASE name
          WHEN 'Yes' THEN 0.75
          WHEN 'No' THEN 0.25
          ELSE odds
        END,
        status = 'active',
        updated_at = now()
      WHERE market_id = v_june22_id;
    ELSE
      -- Create new outcomes if none exist
      INSERT INTO outcomes (
        market_id,
        name,
        odds,
        status
      )
      VALUES 
        (v_june22_id, 'Yes', 0.75, 'active'),
        (v_june22_id, 'No', 0.25, 'active');
    END IF;
  END IF;
  
  -- For June 23 market
  IF v_june23_id IS NOT NULL THEN
    -- If outcomes exist, update them
    IF v_outcome_count_june23 > 0 THEN
      -- Update existing outcomes
      UPDATE outcomes
      SET 
        odds = CASE name
          WHEN 'Yes' THEN 0.65
          WHEN 'No' THEN 0.35
          ELSE odds
        END,
        status = 'active',
        updated_at = now()
      WHERE market_id = v_june23_id;
    ELSE
      -- Create new outcomes if none exist
      INSERT INTO outcomes (
        market_id,
        name,
        odds,
        status
      )
      VALUES 
        (v_june23_id, 'Yes', 0.65, 'active'),
        (v_june23_id, 'No', 0.35, 'active');
    END IF;
  END IF;
END $$;

-- Initialize market volumes only if they don't already have bets
WITH market_data AS (
  SELECT 
    m.id as market_id,
    m.title,
    (
      SELECT COUNT(*) 
      FROM bets b 
      WHERE b.market_id = m.id
    ) as bet_count
  FROM markets m
  WHERE m.title IN ('Bitcoin up on June 21 2025?', 'Bitcoin up on June 22 2025?', 'Bitcoin up on June 23 2025?')
),
volume_data AS (
  SELECT 
    md.market_id,
    o.id as outcome_id, 
    o.name,
    CASE 
      WHEN md.title = 'Bitcoin up on June 21 2025?' THEN
        CASE o.name
          WHEN 'Yes' THEN 1925000
          WHEN 'No' THEN 825000
          ELSE 0
        END
      WHEN md.title = 'Bitcoin up on June 22 2025?' THEN
        CASE o.name
          WHEN 'Yes' THEN 2062500
          WHEN 'No' THEN 687500
          ELSE 0
        END
      WHEN md.title = 'Bitcoin up on June 23 2025?' THEN
        CASE o.name
          WHEN 'Yes' THEN 1787500
          WHEN 'No' THEN 962500
          ELSE 0
        END
      ELSE 0
    END as volume
  FROM market_data md
  JOIN outcomes o ON o.market_id = md.market_id
  WHERE md.bet_count = 0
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
  market_id,
  outcome_id,
  volume,
  volume,
  1.0,
  'active',
  'initial_volume_fix_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Update market volumes based on bets
UPDATE markets m
SET 
  volume = COALESCE((
    SELECT SUM(amount)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'active'
  ), 0),
  updated_at = now()
WHERE title IN ('Bitcoin up on June 21 2025?', 'Bitcoin up on June 22 2025?', 'Bitcoin up on June 23 2025?');

-- Add better indexes for Bitcoin daily markets
DROP INDEX IF EXISTS idx_btc_updown_market;
CREATE INDEX idx_btc_updown_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE 'Bitcoin up on%';

DROP INDEX IF EXISTS idx_btc_updown_outcomes;
CREATE INDEX idx_btc_updown_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Log verification of fixed markets
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_VERIFICATION',
  'markets',
  m.id,
  jsonb_build_object(
    'market_title', m.title,
    'outcomes_count', COUNT(o.id),
    'outcomes', jsonb_agg(jsonb_build_object(
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    )),
    'verification_time', now()
  )
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title IN ('Bitcoin up on June 21 2025?', 'Bitcoin up on June 22 2025?', 'Bitcoin up on June 23 2025?')
GROUP BY m.id, m.title;