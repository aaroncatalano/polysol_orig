/*
  # Add Ping Function

  1. New Functions
    - `ping` - A simple function to test database connectivity
  
  2. Purpose
    - Provides a lightweight way to verify database connection
    - Used by the wallet connection process to ensure database is available
*/

-- Create a simple ping function to test database connectivity
CREATE OR REPLACE FUNCTION ping()
RETURNS boolean AS $$
BEGIN
  RETURN true;
EXCEPTION
  WHEN OTHERS THEN
    RETURN false;
END;
$$ LANGUAGE plpgsql;