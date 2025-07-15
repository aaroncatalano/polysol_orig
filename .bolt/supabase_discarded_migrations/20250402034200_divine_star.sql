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
  status = 'active'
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

-- Delete any existing bets for these markets to reset volumes
DELETE FROM bets 
WHERE market_id IN (
  SELECT id FROM markets 
  WHERE title IN (
    'Champions League Winner 2025',
    'Russia and Ukraine agree to ceasefire by June 29 2025',
    'What price will Bitcoin hit by April 28?',
    'NBA Champion 2024-2025',
    'World Series Champion 2025',
    'Romania Presidential Election Winner',
    'Next Prime Minister of Canada',
    'What price will Ethereum hit by April 29?'
  )
);

-- Create fresh bets to establish correct volumes
WITH market_volumes AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id,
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
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title IN (
    'Champions League Winner 2025',
    'Russia and Ukraine agree to ceasefire by June 29 2025',
    'What price will Bitcoin hit by April 28?'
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
WHERE volume > 0;