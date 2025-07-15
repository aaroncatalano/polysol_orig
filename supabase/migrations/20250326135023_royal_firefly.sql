/*
  # Add Required Unique Constraints
  
  1. Changes
    - Add unique constraint on markets.title
    - Add unique constraint on outcomes (market_id, name)
*/

-- Add unique constraint for market titles
ALTER TABLE markets 
ADD CONSTRAINT markets_title_key UNIQUE (title);

-- Add unique constraint for outcomes
ALTER TABLE outcomes 
ADD CONSTRAINT outcomes_market_id_name_key UNIQUE (market_id, name);