/*
  # Update Sports Markets and Events

  1. Changes
    - Update NBA Magic vs Hornets game
    - Update EPL games with latest odds
    - Add proper indexes for market lookups
*/

-- Update Magic vs Hornets game
UPDATE markets 
SET description = 'NBA game between Orlando Magic and Charlotte Hornets on March 25, 2024',
    start_time = '2024-03-25T19:00:00-04:00',
    end_time = '2024-03-25T22:00:00-04:00'
WHERE title = 'Orlando Magic vs Charlotte Hornets';

-- Update outcomes for Magic vs Hornets
UPDATE outcomes o
SET odds = v.odds
FROM (VALUES 
  ('Orlando Magic', 0.65),
  ('Charlotte Hornets', 0.35)
) AS v(name, odds)
WHERE o.name = v.name
AND o.market_id = (
  SELECT id FROM markets 
  WHERE title = 'Orlando Magic vs Charlotte Hornets'
);

-- Update EPL games
UPDATE markets
SET description = 'Premier League match between Manchester City and Arsenal',
    start_time = '2024-03-31T15:30:00Z',
    end_time = '2024-03-31T17:30:00Z'
WHERE title = 'Manchester City vs Arsenal';

UPDATE markets
SET description = 'Premier League match between Newcastle United and West Ham United',
    start_time = '2024-03-30T12:30:00Z',
    end_time = '2024-03-30T14:30:00Z'
WHERE title = 'Newcastle vs West Ham';

UPDATE markets
SET description = 'Premier League match between Aston Villa and Wolverhampton Wanderers',
    start_time = '2024-03-30T17:30:00Z',
    end_time = '2024-03-30T19:30:00Z'
WHERE title = 'Aston Villa vs Wolves';

-- Update EPL game outcomes
UPDATE outcomes o
SET odds = v.odds
FROM (VALUES 
  ('Manchester City', 0.425),
  ('Arsenal', 0.325),
  ('Draw', 0.25)
) AS v(name, odds)
WHERE o.name = v.name
AND o.market_id = (
  SELECT id FROM markets 
  WHERE title = 'Manchester City vs Arsenal'
);

UPDATE outcomes o
SET odds = v.odds
FROM (VALUES 
  ('Newcastle United', 0.45),
  ('West Ham United', 0.30),
  ('Draw', 0.25)
) AS v(name, odds)
WHERE o.name = v.name
AND o.market_id = (
  SELECT id FROM markets 
  WHERE title = 'Newcastle vs West Ham'
);

UPDATE outcomes o
SET odds = v.odds
FROM (VALUES 
  ('Aston Villa', 0.50),
  ('Wolverhampton Wanderers', 0.25),
  ('Draw', 0.25)
) AS v(name, odds)
WHERE o.name = v.name
AND o.market_id = (
  SELECT id FROM markets 
  WHERE title = 'Aston Villa vs Wolves'
);

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_markets_title_status 
ON markets (title, status);

CREATE INDEX IF NOT EXISTS idx_outcomes_market_name_odds 
ON outcomes (market_id, name, odds);

-- Add function to verify market data
CREATE OR REPLACE FUNCTION verify_market_data(p_title text)
RETURNS jsonb AS $$
DECLARE
  v_market_info jsonb;
BEGIN
  SELECT jsonb_build_object(
    'market_id', m.id,
    'title', m.title,
    'status', m.status,
    'start_time', m.start_time,
    'end_time', m.end_time,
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
  GROUP BY m.id, m.title, m.status, m.start_time, m.end_time;

  RETURN v_market_info;
END;
$$ LANGUAGE plpgsql;

-- Test the updates
SELECT verify_market_data('Orlando Magic vs Charlotte Hornets');
SELECT verify_market_data('Manchester City vs Arsenal');
SELECT verify_market_data('Newcastle vs West Ham');
SELECT verify_market_data('Aston Villa vs Wolves');