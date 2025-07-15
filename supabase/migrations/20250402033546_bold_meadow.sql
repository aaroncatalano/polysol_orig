/*
  # Fix Market Volumes

  1. Changes
    - Update volumes for all markets
    - Initialize bets for proper volume tracking
    - Add better indexes for volume queries
*/

-- Update market volumes and ensure they're active
UPDATE markets
SET 
  volume = CASE title
    WHEN 'Champions League Winner 2025' THEN 7500000
    WHEN 'Russia and Ukraine agree to ceasefire by June 29 2025' THEN 2500000
    WHEN 'What price will Bitcoin hit by April 28?' THEN 4250000
    WHEN 'NBA Champion 2024-2025' THEN 5200000
    WHEN 'World Series Champion 2025' THEN 5000000
    WHEN 'Romania Presidential Election Winner' THEN 4000000
    WHEN 'Next Prime Minister of Canada' THEN 8000000
    WHEN 'What price will Ethereum hit by April 29?' THEN 3359200
    ELSE volume
  END,
  status = 'active',
  updated_at = now()
WHERE title IN (
  'Champions League Winner 2025',
  'Russia and Ukraine agree to ceasefire by June 29 2025',
  'What price will Bitcoin hit by April 28?',
  'NBA Champion 2024-2025',
  'World Series Champion 2025',
  'Romania Presidential Election Winner',
  'Next Prime Minister of Canada',
  'What price will Ethereum hit by April 29?'
);

-- Initialize bets for proper volume tracking
WITH market_volumes AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id,
    o.name as outcome_name,
    m.title as market_title,
    CASE m.title
      WHEN 'Champions League Winner 2025' THEN
        CASE o.name
          WHEN 'Manchester City' THEN 2000000
          WHEN 'Real Madrid' THEN 1500000
          WHEN 'Bayern Munich' THEN 1250000
          WHEN 'PSG' THEN 1000000
          WHEN 'Arsenal' THEN 750000
          WHEN 'Barcelona' THEN 500000
          WHEN 'Inter Milan' THEN 250000
          WHEN 'Atletico Madrid' THEN 150000
          WHEN 'Borussia Dortmund' THEN 50000
          WHEN 'Other' THEN 50000
          ELSE 0
        END
      WHEN 'Russia and Ukraine agree to ceasefire by June 29 2025' THEN
        CASE o.name
          WHEN 'Yes' THEN 750000
          WHEN 'No' THEN 1750000
          ELSE 0
        END
      WHEN 'What price will Bitcoin hit by April 28?' THEN
        CASE o.name
          WHEN '$70,000 - $79,999' THEN 1250000
          WHEN '$80,000 - $89,999' THEN 1000000
          WHEN '$90,000 - $99,999' THEN 750000
          WHEN '$100,000 - $109,999' THEN 500000
          WHEN '$60,000 - $69,999' THEN 750000
          ELSE 0
        END
      WHEN 'NBA Champion 2024-2025' THEN
        CASE o.name
          WHEN 'Boston Celtics' THEN 1300000
          WHEN 'Denver Nuggets' THEN 1040000
          WHEN 'Milwaukee Bucks' THEN 780000
          WHEN 'Los Angeles Clippers' THEN 624000
          WHEN 'Phoenix Suns' THEN 520000
          WHEN 'Philadelphia 76ers' THEN 416000
          WHEN 'Cleveland Cavaliers' THEN 260000
          WHEN 'Other' THEN 260000
          ELSE 0
        END
      WHEN 'World Series Champion 2025' THEN
        CASE o.name
          WHEN 'Los Angeles Dodgers' THEN 1200000
          WHEN 'Atlanta Braves' THEN 550000
          WHEN 'New York Yankees' THEN 400000
          WHEN 'New York Mets' THEN 400000
          WHEN 'Philadelphia Phillies' THEN 350000
          WHEN 'Houston Astros' THEN 250000
          WHEN 'Baltimore Orioles' THEN 250000
          WHEN 'Boston Red Sox' THEN 200000
          WHEN 'Seattle Mariners' THEN 150000
          WHEN 'Arizona Diamondbacks' THEN 150000
          WHEN 'Texas Rangers' THEN 150000
          WHEN 'Chicago Cubs' THEN 150000
          WHEN 'Minnesota Twins' THEN 150000
          WHEN 'San Diego Padres' THEN 150000
          WHEN 'Toronto Blue Jays' THEN 100000
          WHEN 'Cleveland Guardians' THEN 100000
          WHEN 'Kansas City Royals' THEN 100000
          WHEN 'Detroit Tigers' THEN 100000
          WHEN 'Milwaukee Brewers' THEN 50000
          WHEN 'Tampa Bay Rays' THEN 50000
          WHEN 'St. Louis Cardinals' THEN 50000
          ELSE 0
        END
      WHEN 'Romania Presidential Election Winner' THEN
        CASE o.name
          WHEN 'Călin Georgescu' THEN 2160000
          WHEN 'Nicușor Dan' THEN 760000
          WHEN 'Crin Antonescu' THEN 360000
          WHEN 'Victor Ponta' THEN 280000
          WHEN 'Ilie Bolojan' THEN 240000
          WHEN 'George Simion' THEN 200000
          ELSE 0
        END
      WHEN 'Next Prime Minister of Canada' THEN
        CASE o.name
          WHEN 'Pierre Poilievre' THEN 5680000
          WHEN 'Mark Carney' THEN 1200000
          WHEN 'Chrystia Freeland' THEN 640000
          WHEN 'Justin Trudeau' THEN 400000
          WHEN 'Jagmeet Singh' THEN 80000
          ELSE 0
        END
      WHEN 'What price will Ethereum hit by April 29?' THEN
        CASE o.name
          WHEN '$1,700' THEN 839800
          WHEN '$1,600' THEN 839800
          WHEN '$1,550' THEN 671840
          WHEN '$1,450' THEN 671840
          WHEN '$1,250' THEN 671840
          WHEN '$1,050' THEN 671840
          ELSE 0
        END
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title IN (
    'Champions League Winner 2025',
    'Russia and Ukraine agree to ceasefire by June 29 2025',
    'What price will Bitcoin hit by April 28?',
    'NBA Champion 2024-2025',
    'World Series Champion 2025',
    'Romania Presidential Election Winner',
    'Next Prime Minister of Canada',
    'What price will Ethereum hit by April 29?'
  )
)
INSERT INTO bets (
  market_id,
  outcome_id,
  amount,
  shares,
  entry_price,
  status,
  transaction_hash
)
SELECT
  market_id,
  outcome_id,
  volume,
  volume,
  1.0,
  'active',
  'initial_volume_' || outcome_id
FROM market_volumes
WHERE volume > 0
ON CONFLICT DO NOTHING;

-- Add better indexes for volume queries
CREATE INDEX IF NOT EXISTS idx_bets_market_volume 
ON bets (market_id, status, amount) 
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_markets_title_volume 
ON markets (title, volume);

-- Create a temporary table to store outcome volumes
CREATE TEMP TABLE outcome_volumes AS
SELECT 
  o.market_id,
  o.name as outcome_name,
  COALESCE(SUM(b.amount), 0) as volume
FROM outcomes o
LEFT JOIN bets b ON b.outcome_id = o.id AND b.status = 'active'
GROUP BY o.market_id, o.name;

-- Verify volumes are correct
SELECT 
  m.title,
  m.volume as market_volume,
  COUNT(DISTINCT o.id) as outcome_count,
  COALESCE(SUM(b.amount), 0) as actual_volume,
  (
    SELECT jsonb_agg(jsonb_build_object(
      'outcome', ov.outcome_name,
      'volume', ov.volume
    ))
    FROM outcome_volumes ov
    WHERE ov.market_id = m.id
  ) as outcome_volumes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
LEFT JOIN bets b ON b.outcome_id = o.id AND b.status = 'active'
WHERE m.title IN (
  'Champions League Winner 2025',
  'Russia and Ukraine agree to ceasefire by June 29 2025',
  'What price will Bitcoin hit by April 28?',
  'NBA Champion 2024-2025',
  'World Series Champion 2025',
  'Romania Presidential Election Winner',
  'Next Prime Minister of Canada',
  'What price will Ethereum hit by April 29?'
)
GROUP BY m.id, m.title, m.volume
ORDER BY m.volume DESC;

-- Clean up
DROP TABLE outcome_volumes;