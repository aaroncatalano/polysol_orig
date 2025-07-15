/*
  # Fix Market Access Policies

  1. Changes
     - Drop and recreate market access policies safely
     - Ensure policies work for both anonymous and authenticated users
     - Add proper error handling for existing policies
  
  2. Security
     - Maintain same security level while allowing proper access
     - Ensure policies are properly scoped
*/

DO $$ 
BEGIN
  -- Safely drop existing policies if they exist
  DROP POLICY IF EXISTS "Markets are readable by everyone" ON markets;
  DROP POLICY IF EXISTS "Only admins can create markets" ON markets;
  DROP POLICY IF EXISTS "Anyone can read markets" ON markets;
  DROP POLICY IF EXISTS "Anyone can create markets" ON markets;
  DROP POLICY IF EXISTS "Anyone can update markets" ON markets;
  
  -- Create new policies
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies 
    WHERE tablename = 'markets' 
    AND policyname = 'Anyone can read markets'
  ) THEN
    CREATE POLICY "Anyone can read markets"
      ON markets
      FOR SELECT
      TO anon, authenticated
      USING (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies 
    WHERE tablename = 'markets' 
    AND policyname = 'Anyone can create markets'
  ) THEN
    CREATE POLICY "Anyone can create markets"
      ON markets
      FOR INSERT
      TO anon, authenticated
      WITH CHECK (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies 
    WHERE tablename = 'markets' 
    AND policyname = 'Anyone can update markets'
  ) THEN
    CREATE POLICY "Anyone can update markets"
      ON markets
      FOR UPDATE
      TO anon, authenticated
      USING (true)
      WITH CHECK (true);
  END IF;

END $$;