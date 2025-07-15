-- Create improved validation function
CREATE OR REPLACE FUNCTION create_improved_validation_function()
RETURNS void AS $$
BEGIN
  -- Create improved bet validation function
  CREATE OR REPLACE FUNCTION validate_bet_placement(
    p_market_id uuid,
    p_outcome_name text,
    p_amount numeric,
    p_wallet_address text
  )
  RETURNS jsonb AS $$
  DECLARE
    v_user_id uuid;
    v_outcome_id uuid;
    v_market_status text;
    v_market_title text;
    v_debug_info jsonb;
    v_outcome_name text;
  BEGIN
    -- Get market info
    SELECT title, status INTO v_market_title, v_market_status
    FROM markets
    WHERE id = p_market_id;
    
    -- Log the validation attempt
    RAISE NOTICE 'Validating bet on market: %, outcome: %', v_market_title, p_outcome_name;
    
    -- Get or create user
    SELECT id INTO v_user_id
    FROM users
    WHERE wallet_address = p_wallet_address;

    IF v_user_id IS NULL THEN
      INSERT INTO users (wallet_address)
      VALUES (p_wallet_address)
      RETURNING id INTO v_user_id;
    END IF;

    -- Initialize wallet balance
    INSERT INTO wallet_balances (user_id, wallet_address, usdc_balance)
    VALUES (v_user_id, p_wallet_address, 2000)
    ON CONFLICT (user_id, wallet_address) 
    DO NOTHING;

    -- Get outcome ID with multiple fallback methods
    -- 1. Try exact match first
    SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
    FROM outcomes o
    WHERE o.market_id = p_market_id
    AND o.name = p_outcome_name
    AND o.status = 'active';
    
    -- 2. If not found, try case-insensitive match
    IF v_outcome_id IS NULL THEN
      SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
      FROM outcomes o
      WHERE o.market_id = p_market_id
      AND LOWER(o.name) = LOWER(p_outcome_name)
      AND o.status = 'active';
      
      -- Log if found with case-insensitive match
      IF v_outcome_id IS NOT NULL THEN
        RAISE NOTICE 'Found outcome with case-insensitive match: % (ID: %)', v_outcome_name, v_outcome_id;
      END IF;
    END IF;
    
    -- 3. If still not found, try partial match
    IF v_outcome_id IS NULL THEN
      SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
      FROM outcomes o
      WHERE o.market_id = p_market_id
      AND (
        o.name ILIKE '%' || p_outcome_name || '%' OR
        p_outcome_name ILIKE '%' || o.name || '%'
      )
      AND o.status = 'active'
      LIMIT 1;
      
      -- Log if found with partial match
      IF v_outcome_id IS NOT NULL THEN
        RAISE NOTICE 'Found outcome with partial match: % (ID: %)', v_outcome_name, v_outcome_id;
      END IF;
    END IF;
    
    -- 4. If still not found, try special cases
    IF v_outcome_id IS NULL THEN
      -- Handle Yes/No vs Up/Down
      IF p_outcome_name = 'Yes' OR p_outcome_name = 'Up' THEN
        SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
        FROM outcomes o
        WHERE o.market_id = p_market_id
        AND (o.name = 'Yes' OR o.name = 'Up')
        AND o.status = 'active'
        LIMIT 1;
      ELSIF p_outcome_name = 'No' OR p_outcome_name = 'Down' THEN
        SELECT o.id, o.name INTO v_outcome_id, v_outcome_name
        FROM outcomes o
        WHERE o.market_id = p_market_id
        AND (o.name = 'No' OR o.name = 'Down')
        AND o.status = 'active'
        LIMIT 1;
      END IF;
      
      -- Log if found with special case
      IF v_outcome_id IS NOT NULL THEN
        RAISE NOTICE 'Found outcome with special case match: % (ID: %)', v_outcome_name, v_outcome_id;
      END IF;
    END IF;
    
    -- Get debug info for troubleshooting
    SELECT jsonb_build_object(
      'market_id', m.id,
      'market_title', m.title,
      'market_status', m.status,
      'outcomes', jsonb_agg(jsonb_build_object(
        'id', o.id,
        'name', o.name,
        'status', o.status
      ))
    )
    INTO v_debug_info
    FROM markets m
    LEFT JOIN outcomes o ON o.market_id = m.id
    WHERE m.id = p_market_id
    GROUP BY m.id, m.title, m.status;

    -- Log validation attempt
    INSERT INTO audit_logs (
      action,
      entity_type,
      entity_id,
      metadata
    ) VALUES (
      'BET_VALIDATION_IMPROVED',
      'markets',
      p_market_id,
      jsonb_build_object(
        'outcome_name', p_outcome_name,
        'matched_outcome', v_outcome_name,
        'wallet_address', p_wallet_address,
        'outcome_id', v_outcome_id,
        'market_status', v_market_status,
        'debug_info', v_debug_info
      )
    );

    -- Return validation result
    RETURN jsonb_build_object(
      'valid', true,
      'user_id', v_user_id,
      'outcome_id', v_outcome_id,
      'matched_outcome', v_outcome_name,
      'debug_info', v_debug_info
    );
  END;
  $$ LANGUAGE plpgsql SECURITY DEFINER;

  -- Add better indexes for outcome lookups
  DROP INDEX IF EXISTS idx_outcomes_market_name_lower;
  CREATE INDEX idx_outcomes_market_name_lower
  ON outcomes (market_id, LOWER(name));

  DROP INDEX IF EXISTS idx_outcomes_market_status;
  CREATE INDEX idx_outcomes_market_status
  ON outcomes (market_id, status);

  RAISE NOTICE 'Improved validation function created successfully';
END;
$$ LANGUAGE plpgsql;

-- Execute the function to create the improved validation function
SELECT create_improved_validation_function();

-- Create a function to test outcome lookup
CREATE OR REPLACE FUNCTION test_outcome_lookup(
  p_market_id uuid,
  p_outcome_name text
)
RETURNS jsonb AS $$
DECLARE
  v_outcome_id uuid;
  v_outcome_name text;
  v_result jsonb;
BEGIN
  -- Try exact match
  SELECT id, name INTO v_outcome_id, v_outcome_name
  FROM outcomes
  WHERE market_id = p_market_id
  AND name = p_outcome_name
  AND status = 'active';
  
  IF v_outcome_id IS NOT NULL THEN
    v_result := jsonb_build_object(
      'found', true,
      'method', 'exact match',
      'outcome_id', v_outcome_id,
      'outcome_name', v_outcome_name
    );
    RETURN v_result;
  END IF;
  
  -- Try case-insensitive match
  SELECT id, name INTO v_outcome_id, v_outcome_name
  FROM outcomes
  WHERE market_id = p_market_id
  AND LOWER(name) = LOWER(p_outcome_name)
  AND status = 'active';
  
  IF v_outcome_id IS NOT NULL THEN
    v_result := jsonb_build_object(
      'found', true,
      'method', 'case-insensitive match',
      'outcome_id', v_outcome_id,
      'outcome_name', v_outcome_name
    );
    RETURN v_result;
  END IF;
  
  -- Try partial match
  SELECT id, name INTO v_outcome_id, v_outcome_name
  FROM outcomes
  WHERE market_id = p_market_id
  AND (
    name ILIKE '%' || p_outcome_name || '%' OR
    p_outcome_name ILIKE '%' || name || '%'
  )
  AND status = 'active'
  LIMIT 1;
  
  IF v_outcome_id IS NOT NULL THEN
    v_result := jsonb_build_object(
      'found', true,
      'method', 'partial match',
      'outcome_id', v_outcome_id,
      'outcome_name', v_outcome_name
    );
    RETURN v_result;
  END IF;
  
  -- Try special cases
  IF p_outcome_name = 'Yes' OR p_outcome_name = 'Up' THEN
    SELECT id, name INTO v_outcome_id, v_outcome_name
    FROM outcomes
    WHERE market_id = p_market_id
    AND (name = 'Yes' OR name = 'Up')
    AND status = 'active'
    LIMIT 1;
  ELSIF p_outcome_name = 'No' OR p_outcome_name = 'Down' THEN
    SELECT id, name INTO v_outcome_id, v_outcome_name
    FROM outcomes
    WHERE market_id = p_market_id
    AND (name = 'No' OR name = 'Down')
    AND status = 'active'
    LIMIT 1;
  END IF;
  
  IF v_outcome_id IS NOT NULL THEN
    v_result := jsonb_build_object(
      'found', true,
      'method', 'special case match',
      'outcome_id', v_outcome_id,
      'outcome_name', v_outcome_name
    );
    RETURN v_result;
  END IF;
  
  -- Not found
  v_result := jsonb_build_object(
    'found', false,
    'market_id', p_market_id,
    'outcome_name', p_outcome_name,
    'available_outcomes', (
      SELECT jsonb_agg(name)
      FROM outcomes
      WHERE market_id = p_market_id
      AND status = 'active'
    )
  );
  
  RETURN v_result;
END;
$$ LANGUAGE plpgsql;