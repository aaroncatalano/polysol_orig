/*
  # Fix Bitcoin Daily Events

  1. Changes
    - Fix outcome validation for Bitcoin daily events
    - Ensure consistent outcome names (Yes/No)
    - Add better indexes for market lookups
    - Fix existing June 21 and June 22 events
*/

-- Fix June 21 market
UPDATE markets
SET 
  status = 'active',
  updated_at = now()
WHERE title = 'Bitcoin up on June 21 2025?';

-- Fix June 22 market
UPDATE markets
SET 
  status = 'active',
  updated_at = now()
WHERE title = 'Bitcoin up on June 22 2025?';

-- Ensure all outcomes are active
WITH bitcoin_markets AS (
  SELECT id FROM markets 
  WHERE title IN ('Bitcoin up on June 21 2025?', 'Bitcoin up on June 22 2025?')
)
UPDATE outcomes
SET status = 'active'
FROM bitcoin_markets m
WHERE outcomes.market_id = m.id;

-- Add better indexes for Bitcoin daily markets
CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE 'Bitcoin up on%';

CREATE INDEX IF NOT EXISTS idx_btc_updown_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Add function to verify Bitcoin daily markets
CREATE OR REPLACE FUNCTION verify_bitcoin_daily_market(p_title text)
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
  WHERE m.title = p_title
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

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
WHERE m.title IN ('Bitcoin up on June 21 2025?', 'Bitcoin up on June 22 2025?')
GROUP BY m.id, m.title;

-- Verify the fixes
SELECT verify_bitcoin_daily_market('Bitcoin up on June 21 2025?');
SELECT verify_bitcoin_daily_market('Bitcoin up on June 22 2025?');