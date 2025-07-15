/*
  # Add Bitcoin Price Market for April 2025

  1. New Market
    - Bitcoin Price prediction for April 10, 2025
    - Multiple price range outcomes
    - Active status
*/

DO $$ 
DECLARE
  v_market_id uuid;
BEGIN
  -- Create the market
  INSERT INTO markets (
    title,
    description,
    category,
    start_time,
    end_time,
    status
  )
  VALUES (
    'Bitcoin Price on April 10, 2025',
    'What will be the price of Bitcoin (BTC) on April 10, 2025 at 00:00 UTC?',
    'crypto',
    now(),
    '2025-04-10T00:00:00Z',
    'active'
  )
  RETURNING id INTO v_market_id;

  -- Create outcomes
  INSERT INTO outcomes (
    market_id,
    name,
    odds,
    status
  )
  VALUES 
    (v_market_id, '$0 - $49,999', 0.05, 'active'),
    (v_market_id, '$50,000 - $74,999', 0.10, 'active'),
    (v_market_id, '$75,000 - $99,999', 0.15, 'active'),
    (v_market_id, '$100,000 - $124,999', 0.25, 'active'),
    (v_market_id, '$125,000 - $149,999', 0.20, 'active'),
    (v_market_id, '$150,000 - $174,999', 0.15, 'active'),
    (v_market_id, '$175,000+', 0.10, 'active');
END $$;