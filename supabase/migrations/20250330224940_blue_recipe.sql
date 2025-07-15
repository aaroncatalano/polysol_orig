-- Verify and fix politics markets
DO $$ 
DECLARE
  v_romania_id uuid;
  v_korea_id uuid;
BEGIN
  -- Get market IDs
  SELECT id INTO v_romania_id
  FROM markets
  WHERE title = 'Romania Presidential Election Winner';

  SELECT id INTO v_korea_id
  FROM markets
  WHERE title = 'Yoon out as president of South Korea before July?';

  -- Ensure markets are active and visible
  UPDATE markets 
  SET 
    status = 'active',
    updated_at = now()
  WHERE id IN (v_romania_id, v_korea_id);

  -- Ensure all outcomes are active
  UPDATE outcomes 
  SET status = 'active'
  WHERE market_id IN (v_romania_id, v_korea_id);

  -- Log verification
  INSERT INTO audit_logs (
    action,
    entity_type,
    entity_id,
    metadata
  ) VALUES (
    'MARKETS_VERIFICATION',
    'markets',
    v_romania_id,
    jsonb_build_object(
      'markets', array[
        'Romania Presidential Election Winner',
        'Yoon out as president of South Korea before July?'
      ],
      'verification_time', now()
    )
  );
END $$;

-- Add better indexes for politics markets
DROP INDEX IF EXISTS idx_politics_market_title;
CREATE INDEX idx_politics_market_title 
ON markets (title, category, status) 
WHERE category = 'politics';

-- Verify markets are properly configured
SELECT 
  m.id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  SUM(o.odds) as total_odds,
  array_agg(jsonb_build_object(
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title IN (
  'Romania Presidential Election Winner',
  'Yoon out as president of South Korea before July?'
)
GROUP BY m.id, m.title, m.status, m.volume;