/*
  # Fix User Creation

  1. New Functions
    - `ensure_user_exists_simple` - A simplified version of the user creation function
    - `get_or_create_user` - A function to get or create a user with proper error handling
  
  2. Indexes
    - Add index on wallet_address for faster lookups
*/

-- Drop any existing functions to avoid conflicts
DROP FUNCTION IF EXISTS ensure_user_exists(text);
DROP FUNCTION IF EXISTS get_user_by_wallet(text);
DROP FUNCTION IF EXISTS is_valid_wallet_address(text);

-- Create a simplified function to ensure a user exists
CREATE OR REPLACE FUNCTION ensure_user_exists_simple(p_wallet_address text)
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
$$ LANGUAGE plpgsql;

-- Create a function to get or create a user
CREATE OR REPLACE FUNCTION get_or_create_user(p_wallet_address text)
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
  
  -- Create new user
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
$$ LANGUAGE plpgsql;

-- Make sure we have the index for wallet address lookups
DROP INDEX IF EXISTS idx_users_wallet_address;
CREATE INDEX idx_users_wallet_address ON users(wallet_address);