-- Add better market validation
CREATE OR REPLACE FUNCTION validate_market_creation(
  p_title text,
  p_description text,
  p_category text,
  p_start_time timestamptz,
  p_end_time timestamptz,
  p_outcomes jsonb
)
RETURNS jsonb AS $$
DECLARE
  v_errors text[];
  v_odds_sum numeric := 0;
  v_outcome jsonb;
BEGIN
  -- Basic validation
  IF p_title IS NULL OR length(p_title) < 3 THEN
    v_errors := array_append(v_errors, 'Title is required and must be at least 3 characters');
  END IF;

  IF p_description IS NULL OR length(p_description) < 10 THEN
    v_errors := array_append(v_errors, 'Description is required and must be at least 10 characters');
  END IF;

  IF p_category IS NULL THEN
    v_errors := array_append(v_errors, 'Category is required');
  END IF;

  IF p_start_time <= now() THEN
    v_errors := array_append(v_errors, 'Start time must be in the future');
  END IF;

  IF p_end_time <= p_start_time THEN
    v_errors := array_append(v_errors, 'End time must be after start time');
  END IF;

  -- Validate outcomes
  IF jsonb_array_length(p_outcomes) < 2 THEN
    v_errors := array_append(v_errors, 'At least two outcomes are required');
  END IF;

  -- Calculate odds sum
  FOR v_outcome IN SELECT * FROM jsonb_array_elements(p_outcomes)
  LOOP
    v_odds_sum := v_odds_sum + (v_outcome->>'odds')::numeric;
  END LOOP;

  IF abs(v_odds_sum - 1) > 0.0001 THEN
    v_errors := array_append(v_errors, 'Outcome odds must sum to 1.0');
  END IF;

  -- Return validation result
  RETURN jsonb_build_object(
    'valid', v_errors IS NULL,
    'errors', v_errors
  );
END;
$$ LANGUAGE plpgsql;

-- Add function to create market with validation
CREATE OR REPLACE FUNCTION create_market_with_validation(
  p_title text,
  p_description text,
  p_category text,
  p_start_time timestamptz,
  p_end_time timestamptz,
  p_outcomes jsonb
)
RETURNS uuid AS $$
DECLARE
  v_validation jsonb;
  v_market_id uuid;
BEGIN
  -- Validate market data
  v_validation := validate_market_creation(
    p_title,
    p_description,
    p_category,
    p_start_time,
    p_end_time,
    p_outcomes
  );

  IF NOT (v_validation->>'valid')::boolean THEN
    RAISE EXCEPTION 'Invalid market data: %', v_validation->>'errors';
  END IF;

  -- Create market
  INSERT INTO markets (
    title,
    description,
    category,
    start_time,
    end_time,
    status
  )
  VALUES (
    p_title,
    p_description,
    p_category,
    p_start_time,
    p_end_time,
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
  SELECT
    v_market_id,
    (value->>'name')::text,
    (value->>'odds')::numeric,
    'active'
  FROM jsonb_array_elements(p_outcomes);

  RETURN v_market_id;
END;
$$ LANGUAGE plpgsql;