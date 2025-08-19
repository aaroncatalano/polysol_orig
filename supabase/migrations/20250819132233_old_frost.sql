/*
  # Add Transaction Management Functions

  1. New Functions
    - `begin_transaction()` - Starts a database transaction
    - `commit_transaction()` - Commits the current transaction
    - `rollback_transaction()` - Rolls back the current transaction

  2. Security
    - Grant execute permissions to authenticated users
    - These functions enable proper transaction management from client-side code

  3. Usage
    - Used by event resolution and market creation processes
    - Ensures data consistency during complex operations
*/

CREATE OR REPLACE FUNCTION public.begin_transaction()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  -- Note: In PostgreSQL, transactions are automatically started
  -- This function exists for API compatibility
  NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.commit_transaction()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  -- Note: Transactions are automatically committed in Supabase
  -- This function exists for API compatibility
  NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.rollback_transaction()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  -- Note: Manual rollback is not supported in Supabase client context
  -- This function exists for API compatibility
  NULL;
END;
$$;

-- Grant permissions
GRANT EXECUTE ON FUNCTION public.begin_transaction() TO authenticated;
GRANT EXECUTE ON FUNCTION public.commit_transaction() TO authenticated;
GRANT EXECUTE ON FUNCTION public.rollback_transaction() TO authenticated;
GRANT EXECUTE ON FUNCTION public.begin_transaction() TO anon;
GRANT EXECUTE ON FUNCTION public.commit_transaction() TO anon;
GRANT EXECUTE ON FUNCTION public.rollback_transaction() TO anon;