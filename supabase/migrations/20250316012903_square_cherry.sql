/*
  # Update Elon Musk Tweet Event

  1. Changes
     - Add new Elon Musk tweet event for March 17-23
     - Update market data
*/

DO $$ 
BEGIN
  -- Create new market for Elon tweets
  INSERT INTO markets (
    title,
    description,
    category,
    start_time,
    end_time,
    status
  )
  VALUES (
    'Elon Musk # of tweets Mar 17-23?',
    'How many tweets will Elon Musk post between March 17-23, 2024? Resolution source: Twitter API data for @elonmusk account.',
    'social-media',
    '2024-03-17T00:00:00Z',
    '2024-03-23T23:59:59Z',
    'active'
  )
  ON CONFLICT (title) DO NOTHING
  RETURNING id;

  -- Add outcomes for the new market
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  SELECT 
    m.id,
    o.name,
    o.odds,
    'active'
  FROM markets m
  CROSS JOIN (
    VALUES 
      ('<400', 0.01),
      ('400-449', 0.001),
      ('450-499', 0.01),
      ('500-549', 0.001),
      ('550-599', 0.01),
      ('600-649', 0.07),
      ('650-699', 0.12),
      ('700-749', 0.12),
      ('750-799', 0.13),
      ('800-849', 0.15),
      ('850-899', 0.17),
      ('900+', 0.26)
  ) AS o(name, odds)
  WHERE m.title = 'Elon Musk # of tweets Mar 17-23?'
  ON CONFLICT DO NOTHING;
END $$;