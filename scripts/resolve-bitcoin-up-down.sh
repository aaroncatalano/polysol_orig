#!/bin/bash

# Bitcoin Up/Down Market Resolution Script
# This script resolves the "Bitcoin Up or Down on May 12?" market
# Usage: ./resolve-bitcoin-up-down.sh

# Load environment variables
source .env

# Set date parameters
RESOLUTION_DATE="2024-05-12"
START_TIME="${RESOLUTION_DATE}T00:00:00Z"
END_TIME="${RESOLUTION_DATE}T23:59:59Z"

echo "Resolving Bitcoin Up/Down market for ${RESOLUTION_DATE}"

# Fetch Bitcoin price at start of day
START_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/coins/bitcoin/history?date=$(date -d "${START_TIME}" +%d-%m-%Y)")
START_PRICE=$(echo $START_PRICE_RESPONSE | jq -r '.market_data.current_price.usd')

if [ -z "$START_PRICE" ] || [ "$START_PRICE" = "null" ]; then
  echo "Error: Failed to fetch start price"
  exit 1
fi

echo "Bitcoin price at start of day: $START_PRICE USD"

# Fetch Bitcoin price at end of day
END_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/coins/bitcoin/history?date=$(date -d "${END_TIME}" +%d-%m-%Y)")
END_PRICE=$(echo $END_PRICE_RESPONSE | jq -r '.market_data.current_price.usd')

if [ -z "$END_PRICE" ] || [ "$END_PRICE" = "null" ]; then
  echo "Error: Failed to fetch end price"
  exit 1
fi

echo "Bitcoin price at end of day: $END_PRICE USD"

# Determine if price went up or down
if (( $(echo "$END_PRICE > $START_PRICE" | bc -l) )); then
  WINNING_OUTCOME="Up"
  echo "Bitcoin price went UP"
elif (( $(echo "$END_PRICE < $START_PRICE" | bc -l) )); then
  WINNING_OUTCOME="Down"
  echo "Bitcoin price went DOWN"
else
  echo "Bitcoin price remained UNCHANGED - Market will be voided"
  exit 0
fi

# Get market ID
MARKET_TITLE="Bitcoin Up or Down on May 12?"
echo "Resolving market: $MARKET_TITLE with winning outcome: $WINNING_OUTCOME"

# Resolve the market using the resolve-market-by-title script
NODE_OPTIONS="--loader ts-node/esm" node --experimental-specifier-resolution=node scripts/resolve-market-by-title.ts --title "$MARKET_TITLE" --winning-outcome "$WINNING_OUTCOME" --resolution-source "CoinGecko API data"

# Check if resolution was successful
if [ $? -eq 0 ]; then
  echo "Market resolved successfully!"
  echo "Winning outcome: $WINNING_OUTCOME"
  echo "Start price: $START_PRICE USD"
  echo "End price: $END_PRICE USD"
  echo "Price change: $(echo "$END_PRICE - $START_PRICE" | bc -l) USD"
else
  echo "Failed to resolve market"
  exit 1
fi

# Log resolution to audit file
echo "$(date -u +"%Y-%m-%d %H:%M:%S UTC") - Resolved $MARKET_TITLE - Winning outcome: $WINNING_OUTCOME - Start: $START_PRICE USD, End: $END_PRICE USD" >> bitcoin_resolution_log.txt

exit 0