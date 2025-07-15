#!/bin/bash

# Bitcoin Daily Event Resolution Script
# This script resolves a "Bitcoin up on date?" market for a specified date
# Usage: ./resolve-bitcoin-daily.sh [date] [result]
# Example: ./resolve-bitcoin-daily.sh 2025-07-01 Yes

# Set default values
DATE=${1:-$(date -d "yesterday" +%Y-%m-%d)}
RESULT=${2:-""}

# Format date for display
FORMATTED_DATE=$(date -d "$DATE" +"%B %d, %Y")
YEAR=$(date -d "$DATE" +"%Y")
MONTH=$(date -d "$DATE" +"%B")
DAY=$(date -d "$DATE" +"%d")
MARKET_TITLE="Bitcoin up on $MONTH $DAY $YEAR?"

echo "Resolving Bitcoin Up/Down market for $FORMATTED_DATE"

# If result not provided, fetch Bitcoin price data to determine result
if [ -z "$RESULT" ]; then
  echo "No result provided, fetching price data..."
  
  # Fetch Bitcoin price at start of day
  START_TIME="${DATE}T00:00:00Z"
  START_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/coins/bitcoin/history?date=$(date -d "${START_TIME}" +%d-%m-%Y)")
  START_PRICE=$(echo $START_PRICE_RESPONSE | jq -r '.market_data.current_price.usd')

  if [ -z "$START_PRICE" ] || [ "$START_PRICE" = "null" ]; then
    echo "Error: Failed to fetch start price"
    exit 1
  fi

  echo "Bitcoin price at start of day: $START_PRICE USD"

  # Fetch Bitcoin price at end of day
  END_TIME="${DATE}T23:59:59Z"
  END_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
  END_PRICE=$(echo $END_PRICE_RESPONSE | jq -r '.bitcoin.usd')

  if [ -z "$END_PRICE" ] || [ "$END_PRICE" = "null" ]; then
    echo "Error: Failed to fetch end price"
    exit 1
  fi

  echo "Bitcoin price at end of day: $END_PRICE USD"

  # Determine if price went up or down
  if (( $(echo "$END_PRICE > $START_PRICE" | bc -l) )); then
    RESULT="Yes"
    echo "Bitcoin price went UP"
  else
    RESULT="No"
    echo "Bitcoin price went DOWN"
  fi
fi

echo "Resolving market: $MARKET_TITLE with winning outcome: $RESULT"

# Generate a unique timestamp for the migration file
TIMESTAMP=$(date +%Y%m%d%H%M%S)
MIGRATION_FILE="supabase/migrations/${TIMESTAMP}_resolve_bitcoin_${MONTH,,}_${DAY}.sql"

# Create the migration file
cat > "$MIGRATION_FILE" << EOF
-- Begin transaction
BEGIN;

-- Lock the market and outcomes for update
WITH market_data AS (
  SELECT 
    m.id as market_id,
    o.id as outcome_id
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = '$MARKET_TITLE'
  AND o.name = '$RESULT'
  FOR UPDATE OF m, o
)
-- Store the IDs in a temporary table for use in subsequent operations
CREATE TEMPORARY TABLE temp_market_data AS
SELECT market_id, outcome_id FROM market_data;

-- Mark market as resolved
UPDATE markets
SET 
  status = 'resolved',
  resolution_time = now(),
  updated_at = now()
WHERE id = (SELECT market_id FROM temp_market_data);

-- Update outcomes
UPDATE outcomes
SET status = 'winner', updated_at = now()
WHERE id = (SELECT outcome_id FROM temp_market_data);

UPDATE outcomes
SET status = 'loser', updated_at = now()
WHERE market_id = (SELECT market_id FROM temp_market_data)
AND id != (SELECT outcome_id FROM temp_market_data);

-- Process winning bets and create payout transactions
WITH winning_bets AS (
  SELECT 
    b.id as bet_id,
    b.user_id,
    b.shares as payout_amount
  FROM bets b
  WHERE b.market_id = (SELECT market_id FROM temp_market_data)
  AND b.outcome_id = (SELECT outcome_id FROM temp_market_data)
  AND b.status = 'active'
  FOR UPDATE OF b
)
INSERT INTO transactions (
  user_id,
  type,
  amount,
  status,
  signature
)
SELECT
  wb.user_id,
  'payout',
  wb.payout_amount,
  'confirmed',
  'payout_btc_${MONTH,,}${DAY}_' || wb.bet_id || '_' || extract(epoch from now())
FROM winning_bets wb;

-- Update winning bets
UPDATE bets
SET 
  status = 'won',
  payout_amount = shares,
  resolved_at = now(),
  updated_at = now()
WHERE market_id = (SELECT market_id FROM temp_market_data)
AND outcome_id = (SELECT outcome_id FROM temp_market_data)
AND status = 'active';

-- Update losing bets
UPDATE bets
SET 
  status = 'lost',
  resolved_at = now(),
  updated_at = now()
WHERE market_id = (SELECT market_id FROM temp_market_data)
AND outcome_id != (SELECT outcome_id FROM temp_market_data)
AND status = 'active';

-- Update wallet balances for winners
UPDATE wallet_balances wb
SET 
  usdc_balance = usdc_balance + t.amount,
  updated_at = now()
FROM transactions t
WHERE t.user_id = wb.user_id
AND t.type = 'payout'
AND t.signature LIKE 'payout_btc_${MONTH,,}${DAY}_%'
AND t.created_at > now() - interval '5 minutes';

-- Calculate total payouts
WITH payout_sum AS (
  SELECT COALESCE(SUM(amount), 0) as total
  FROM transactions
  WHERE type = 'payout'
  AND signature LIKE 'payout_btc_${MONTH,,}${DAY}_%'
  AND created_at > now() - interval '5 minutes'
)
-- Log resolution in audit trail
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_RESOLVED',
  'markets',
  market_id,
  jsonb_build_object(
    'market_title', '$MARKET_TITLE',
    'winning_outcome', '$RESULT',
    'total_payouts', (SELECT total FROM payout_sum),
    'resolution_time', now(),
    'resolution_source', 'CoinGecko API data'
  )
FROM temp_market_data;

-- Drop temporary table
DROP TABLE temp_market_data;

-- Commit the transaction
COMMIT;

-- Return the resolution status
SELECT 
  m.id as market_id,
  m.title,
  m.status,
  m.resolution_time,
  o.name as winning_outcome,
  (
    SELECT COUNT(*)
    FROM bets b
    WHERE b.market_id = m.id
    AND b.status = 'won'
  ) as winning_bets_count,
  (
    SELECT COALESCE(SUM(amount), 0)
    FROM transactions
    WHERE type = 'payout'
    AND signature LIKE 'payout_btc_${MONTH,,}${DAY}_%'
  ) as total_payouts
FROM markets m
JOIN outcomes o ON o.market_id = m.id
WHERE m.title = '$MARKET_TITLE'
AND o.status = 'winner';
EOF

echo "Created migration file: $MIGRATION_FILE"

# Execute the migration
echo "Applying database migration..."
npx supabase migration up

# Log resolution to audit file
echo "$(date -u +"%Y-%m-%d %H:%M:%S UTC") - Resolved $MARKET_TITLE - Winning outcome: $RESULT" >> bitcoin_resolution_log.txt

echo "Bitcoin Up/Down market for $FORMATTED_DATE resolved successfully!"