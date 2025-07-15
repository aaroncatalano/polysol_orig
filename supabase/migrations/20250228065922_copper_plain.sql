/*
  # Fix wallet connection issues

  1. Changes
     - Add better error handling for user creation
     - Improve wallet address handling
     - Add additional indexes for performance
*/

-- Drop the existing trigger if it exists to avoid conflicts
DROP TRIGGER IF EXISTS handle_user_conflict_trigger ON users;

-- Improve the user creation function with better error handling
CREATE OR REPLACE FUNCTION ensure_user_exists(p_wallet_address text)
RETURNS uuid AS $$
DECLARE
  v_user_id uuid;
  v_attempts integer := 0;
  v_max_attempts integer := 3;
BEGIN
  -- Try multiple times to handle race conditions
  WHILE v_attempts < v_max_attempts LOOP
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
      
      -- If we got here, we succeeded
      RETURN v_user_id;
    EXCEPTION WHEN unique_violation THEN
      -- If there was a unique violation, someone else inserted at the same time
      -- Just retry the select
      v_attempts := v_attempts + 1;
      IF v_attempts >= v_max_attempts THEN
        RAISE EXCEPTION 'Failed to create or get user after % attempts', v_max_attempts;
      END IF;
    END;
  END LOOP;
  
  -- This should never happen due to the exception above
  RETURN v_user_id;
END;
$$ LANGUAGE plpgsql;

-- Create a function to get user by wallet address with better error handling
CREATE OR REPLACE FUNCTION get_user_by_wallet(p_wallet_address text)
RETURNS TABLE (
  id uuid,
  wallet_address text,
  created_at timestamptz,
  updated_at timestamptz
) AS $$
BEGIN
  RETURN QUERY
  SELECT u.id, u.wallet_address, u.created_at, u.updated_at
  FROM users u
  WHERE u.wallet_address = p_wallet_address;
END;
$$ LANGUAGE plpgsql;

-- Make sure we have the index for wallet address lookups
DROP INDEX IF EXISTS idx_users_wallet_address;
CREATE INDEX idx_users_wallet_address ON users(wallet_address);

-- Add a function to validate wallet addresses
CREATE OR REPLACE FUNCTION is_valid_wallet_address(p_wallet_address text)
RETURNS boolean AS $$
BEGIN
  -- Basic validation - can be expanded as needed
  RETURN p_wallet_address IS NOT NULL AND length(p_wallet_address) >= 4;
END;
$$ LANGUAGE plpgsql;