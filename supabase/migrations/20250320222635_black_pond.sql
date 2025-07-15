-- Add indexes to improve search performance
CREATE INDEX IF NOT EXISTS idx_markets_title_search ON markets USING gin(to_tsvector('english', title));
CREATE INDEX IF NOT EXISTS idx_markets_description_search ON markets USING gin(to_tsvector('english', description));
CREATE INDEX IF NOT EXISTS idx_markets_category_search ON markets USING gin(to_tsvector('english', category));

-- Add function for full text search
CREATE OR REPLACE FUNCTION search_markets(search_query text)
RETURNS TABLE (
  id uuid,
  title text,
  category text,
  volume numeric,
  status text,
  rank float4
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    m.id,
    m.title,
    m.category,
    m.volume,
    m.status,
    ts_rank(
      setweight(to_tsvector('english', m.title), 'A') ||
      setweight(to_tsvector('english', COALESCE(m.description, '')), 'B') ||
      setweight(to_tsvector('english', m.category), 'C'),
      plainto_tsquery('english', search_query)
    ) as rank
  FROM markets m
  WHERE 
    to_tsvector('english', m.title) @@ plainto_tsquery('english', search_query) OR
    to_tsvector('english', COALESCE(m.description, '')) @@ plainto_tsquery('english', search_query) OR
    to_tsvector('english', m.category) @@ plainto_tsquery('english', search_query)
  ORDER BY rank DESC, volume DESC
  LIMIT 10;
END;
$$ LANGUAGE plpgsql;

-- Add policy for search access
CREATE POLICY "Anyone can search markets"
  ON markets
  FOR SELECT
  TO anon, authenticated
  USING (true);