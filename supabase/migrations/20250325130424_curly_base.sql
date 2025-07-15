/*
  # Add Magic vs Hornets NBA Game

  1. New Market
    - Orlando Magic vs Charlotte Hornets NBA game
    - March 25, 2024 at 7:00 PM ET
    - Two outcomes with odds
*/

-- Create the market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status
)
SELECT 
  'Orlando Magic vs Charlotte Hornets',
  'NBA game between Orlando Magic and Charlotte Hornets on March 25, 2024',
  'sports',
  '2024-03-25T19:00:00-04:00',
  '2024-03-25T22:00:00-04:00',
  'active'
WHERE NOT EXISTS (
  SELECT 1 FROM markets WHERE title = 'Orlando Magic vs Charlotte Hornets'
);

-- Add outcomes
WITH game_market AS (
  SELECT id FROM markets WHERE title = 'Orlando Magic vs Charlotte Hornets'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  game_market.id,
  name,
  odds,
  'active'
FROM game_market,
(VALUES 
  ('Orlando Magic', 0.65),
  ('Charlotte Hornets', 0.35)
) AS outcomes(name, odds)
WHERE NOT EXISTS (
  SELECT 1 FROM outcomes o 
  JOIN markets m ON o.market_id = m.id 
  WHERE m.title = 'Orlando Magic vs Charlotte Hornets'
);

-- Add test function to verify market creation
CREATE OR REPLACE FUNCTION verify_market_creation(p_title text)
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_build_object(
    'market_id', m.id,
    'title', m.title,
    'status', m.status,
    'outcomes', jsonb_agg(jsonb_build_object(
      'name', o.name,
      'odds', o.odds,
      'status', o.status
    ))
  )
  INTO v_market_info
  FROM markets m
  LEFT JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = p_title
  GROUP BY m.id, m.title, m.status;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Test the market creation
SELECT verify_market_creation('Orlando Magic vs Charlotte Hornets');