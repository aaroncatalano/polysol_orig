/*
  # Fix user creation and wallet connection

  1. Changes
     - Add trigger to handle user creation conflicts
     - Add function to ensure user exists
     - Add index on wallet_address for faster lookups
  
  2. Security
     - Maintain existing RLS policies
*/

-- Create function to ensure user exists
CREATE OR REPLACE FUNCTION ensure_user_exists(p_wallet_address text)
RETURNS uuid AS $$
DECLARE
  v_user_id uuid;
BEGIN
  -- Try to get existing user
  SELECT id INTO v_user_id
  FROM users
  WHERE wallet_address = p_wallet_address;
  
  -- If user doesn't exist, create one
  IF v_user_id IS NULL THEN
    INSERT INTO users (wallet_address)
    VALUES (p_wallet_address)
    RETURNING id INTO v_user_id;
  END IF;
  
  RETURN v_user_id;
END;
$$ LANGUAGE plpgsql;

-- Add index on wallet_address for faster lookups
CREATE INDEX IF NOT EXISTS idx_users_wallet_address ON users(wallet_address);

-- Add trigger to handle conflicts on user creation
CREATE OR REPLACE FUNCTION handle_user_conflict()
RETURNS TRIGGER AS $$
BEGIN
  -- If there's a conflict, return the existing record
  IF EXISTS (SELECT 1 FROM users WHERE wallet_address = NEW.wallet_address) THEN
    SELECT * INTO NEW FROM users WHERE wallet_address = NEW.wallet_address;
    RETURN NEW;
  END IF;
  
  -- Otherwise, proceed with insert
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER handle_user_conflict_trigger
  BEFORE INSERT ON users
  FOR EACH ROW
  EXECUTE FUNCTION handle_user_conflict();