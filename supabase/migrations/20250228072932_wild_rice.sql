/*
  # Fix Row Level Security Policies

  1. Changes
     - Update RLS policies for users table to allow anon inserts
     - Add policy for anon users to create records
     - Add policy for anon users to update their own records
     - Fix betting flow by ensuring proper permissions
*/

-- First, let's fix the users table policies
DROP POLICY IF EXISTS "Users can insert own data" ON users;

-- Allow anonymous users to insert records
CREATE POLICY "Anyone can create users"
  ON users
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

-- Allow users to update their own records
CREATE POLICY "Users can update own data"
  ON users
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Allow anonymous users to read user data
CREATE POLICY "Anyone can read users"
  ON users
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- Create a function to create users without RLS restrictions
CREATE OR REPLACE FUNCTION create_user_bypass_rls(p_wallet_address text)
RETURNS uuid AS $$
DECLARE
  v_user_id uuid;
BEGIN
  -- Basic validation
  IF p_wallet_address IS NULL OR length(p_wallet_address) < 4 THEN
    RAISE EXCEPTION 'Invalid wallet address';
  END IF;
  
  -- Try to get existing user
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;
  
  -- If user exists, return the ID
  IF v_user_id IS NOT NULL THEN
    RETURN v_user_id;
  END IF;
  
  -- Create new user with security definer to bypass RLS
  INSERT INTO users (wallet_address)
  VALUES (p_wallet_address)
  RETURNING id INTO v_user_id;
  
  RETURN v_user_id;
EXCEPTION
  WHEN unique_violation THEN
    -- If there was a unique violation, someone else inserted at the same time
    -- Try to get the user again
    SELECT id INTO v_user_id
    FROM users
    WHERE wallet_address = p_wallet_address;
    
    IF v_user_id IS NULL THEN
      RAISE EXCEPTION 'Failed to create or get user';
    END IF;
    
    RETURN v_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;