/*
  # Add Bitcoin Up/Down Market for May 12
  
  1. New Market
    - Replace Bitcoin Up/Down on May 8 with May 12
    - Add outcomes with proper odds
    - Initialize market volume
*/

-- Create Bitcoin Up/Down market for May 12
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
  'Bitcoin Up or Down on May 12?',
  'Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
  'crypto',
  now(),
  '2024-05-12T23:59:59Z',
  'active',
  1250000
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin Up or Down on May 12?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  btc_market.id,
  name,
  odds,
  'active'
FROM btc_market,
(VALUES 
  ('Up', 0.52),
  ('Down', 0.48)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Up' THEN 650000
      WHEN o.name = 'Down' THEN 600000
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin Up or Down on May 12?'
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
  'initial_volume_btc_updown_may12_' || outcome_id
FROM volume_data
WHERE volume > 0
ON CONFLICT DO NOTHING;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down%';

-- Add function to verify market creation
CREATE OR REPLACE FUNCTION verify_btc_updown_market(p_date text)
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
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    ))
  )
  INTO v_market_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin Up or Down on ' || p_date || '?'
  GROUP BY m.id, m.title, m.status, m.volume;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Verify market creation
SELECT verify_btc_updown_market('May 12');