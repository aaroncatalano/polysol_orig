-- Fix Bitcoin Up on June 23, 2025 market
DO $$ 
DECLARE
  v_market_id uuid;
  v_yes_outcome_id uuid;
  v_no_outcome_id uuid;
  v_bet_count integer;
BEGIN
  -- Get or create market
  SELECT id INTO v_market_id FROM markets WHERE title = 'Bitcoin up on June 23 2025?';
  
  IF v_market_id IS NULL THEN
    -- Create market if it doesn't exist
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
      'Bitcoin up on June 23 2025?',
      'Will Bitcoin price be higher at the end of June 23, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
      'crypto',
      now(),
      '2025-06-23T23:59:59Z',
      'active',
      2750000
    )
    RETURNING id INTO v_market_id;
    
    RAISE NOTICE 'Created new market with ID: %', v_market_id;
  ELSE
    -- Update existing market
    UPDATE markets
    SET 
      description = 'Will Bitcoin price be higher at the end of June 23, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
      status = 'active',
      volume = 2750000,
      updated_at = now()
    WHERE id = v_market_id;
    
    RAISE NOTICE 'Updated existing market with ID: %', v_market_id;
  END IF;
  
  -- Get or create Yes outcome
  SELECT id INTO v_yes_outcome_id 
  FROM outcomes 
  WHERE market_id = v_market_id AND name = 'Yes';
  
  IF v_yes_outcome_id IS NULL THEN
    -- Create Yes outcome
    INSERT INTO outcomes (
      market_id,
      name,
      odds,
      status
    )
    VALUES (
      v_market_id,
      'Yes',
      0.65,
      'active'
    )
    RETURNING id INTO v_yes_outcome_id;
    
    RAISE NOTICE 'Created Yes outcome with ID: %', v_yes_outcome_id;
  ELSE
    -- Update Yes outcome
    UPDATE outcomes
    SET 
      odds = 0.65,
      status = 'active',
      updated_at = now()
    WHERE id = v_yes_outcome_id;
    
    RAISE NOTICE 'Updated Yes outcome with ID: %', v_yes_outcome_id;
  END IF;
  
  -- Get or create No outcome
  SELECT id INTO v_no_outcome_id 
  FROM outcomes 
  WHERE market_id = v_market_id AND name = 'No';
  
  IF v_no_outcome_id IS NULL THEN
    -- Create No outcome
    INSERT INTO outcomes (
      market_id,
      name,
      odds,
      status
    )
    VALUES (
      v_market_id,
      'No',
      0.35,
      'active'
    )
    RETURNING id INTO v_no_outcome_id;
    
    RAISE NOTICE 'Created No outcome with ID: %', v_no_outcome_id;
  ELSE
    -- Update No outcome
    UPDATE outcomes
    SET 
      odds = 0.35,
      status = 'active',
      updated_at = now()
    WHERE id = v_no_outcome_id;
    
    RAISE NOTICE 'Updated No outcome with ID: %', v_no_outcome_id;
  END IF;
  
  -- Check if bets exist
  SELECT COUNT(*) INTO v_bet_count 
  FROM bets 
  WHERE market_id = v_market_id;
  
  IF v_bet_count = 0 THEN
    -- Create initial bets for volume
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
      (
        v_market_id,
        v_yes_outcome_id,
        1787500,
        1787500,
        1.0,
        'active',
        'initial_volume_btc_up_june23_yes_' || extract(epoch from now())
      ),
      (
        v_market_id,
        v_no_outcome_id,
        962500,
        962500,
        1.0,
        'active',
        'initial_volume_btc_up_june23_no_' || extract(epoch from now())
      );
      
    RAISE NOTICE 'Created initial bets for volume';
  ELSE
    RAISE NOTICE 'Bets already exist, skipping volume initialization';
  END IF;
  
  -- Update market volume based on bets
  UPDATE markets
  SET 
    volume = (
      SELECT COALESCE(SUM(amount), 0)
      FROM bets
      WHERE market_id = v_market_id
      AND status = 'active'
    ),
    updated_at = now()
  WHERE id = v_market_id;
  
  -- Create or update indexes
  EXECUTE 'CREATE INDEX IF NOT EXISTS idx_btc_june23_market 
    ON markets (title, category) 
    WHERE category = ''crypto'' AND title LIKE ''%Bitcoin%June 23%''';
    
  EXECUTE 'CREATE INDEX IF NOT EXISTS idx_btc_june23_outcomes
    ON outcomes (market_id, name) 
    WHERE market_id = ''' || v_market_id || '''';
    
  -- Log verification
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  )
  VALUES (
    'MARKET_VERIFICATION',
    'markets',
    v_market_id,
    jsonb_build_object(
      'market_title', 'Bitcoin up on June 23 2025?',
      'yes_outcome_id', v_yes_outcome_id,
      'no_outcome_id', v_no_outcome_id,
      'bet_count', v_bet_count,
      'verification_time', now()
    )
  );
  
  RAISE NOTICE 'Market verification complete';
END $$;

-- Verify the market is properly set up
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  array_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes,
  (
    SELECT COUNT(*)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'active'
  ) as bet_count
FROM markets m
JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Bitcoin up on June 23 2025?'
GROUP BY m.id, m.title, m.status, m.volume;