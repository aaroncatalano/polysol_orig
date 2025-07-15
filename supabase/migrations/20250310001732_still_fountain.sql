-- Drop existing policies
DROP POLICY IF EXISTS "Markets are readable by everyone" ON markets;
DROP POLICY IF EXISTS "Only admins can create markets" ON markets;

-- Add new policies
CREATE POLICY "Anyone can read markets"
  ON markets
  FOR SELECT
  TO anon, authenticated
  USING (true);

CREATE POLICY "Anyone can create markets"
  ON markets
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

-- Add policy for updating markets
CREATE POLICY "Anyone can update markets"
  ON markets
  FOR UPDATE
  TO anon, authenticated
  USING (true)
  WITH CHECK (true);