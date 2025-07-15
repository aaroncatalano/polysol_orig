-- Drop existing bets policies
DROP POLICY IF EXISTS "Users can read own bets" ON bets;
DROP POLICY IF EXISTS "Users can create bets" ON bets;

-- Create new policies for bets table
CREATE POLICY "Anyone can create bets"
  ON bets
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

CREATE POLICY "Anyone can read bets"
  ON bets
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- Add better indexes for bets
CREATE INDEX IF NOT EXISTS idx_bets_user_market 
ON bets (user_id, market_id);

CREATE INDEX IF NOT EXISTS idx_bets_outcome 
ON bets (outcome_id);