#!/bin/bash

# Bitcoin Up/Down Daily Cron Script
# This script can be run as a cron job to create and resolve Bitcoin Up/Down events
# 
# Example cron entries:
# # Create tomorrow's Bitcoin Up/Down event at 23:00 UTC
# 0 23 * * * /path/to/bitcoin-updown-cron.sh create
#
# # Resolve yesterday's Bitcoin Up/Down event at 00:05 UTC
# 5 0 * * * /path/to/bitcoin-updown-cron.sh resolve

# Load environment variables
source .env

# Set date parameters
CURRENT_DATE=$(date +%Y-%m-%d)
TOMORROW_DATE=$(date -d "tomorrow" +%Y-%m-%d)
YESTERDAY_DATE=$(date -d "yesterday" +%Y-%m-%d)

# Function to create tomorrow's event
create_event() {
  echo "Creating Bitcoin Up/Down event for $TOMORROW_DATE"
  
  # Fetch current Bitcoin price to help determine odds
  PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
  CURRENT_PRICE=$(echo $PRICE_RESPONSE | jq -r '.bitcoin.usd')
  
  # Default odds
  UP_ODDS=0.60
  DOWN_ODDS=0.40
  
  # Adjust odds based on recent price movement (optional)
  # This is a simple example - you might want to use more sophisticated logic
  YESTERDAY_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/coins/bitcoin/history?date=$(date -d "yesterday" +%d-%m-%Y)")
  YESTERDAY_PRICE=$(echo $YESTERDAY_PRICE_RESPONSE | jq -r '.market_data.current_price.usd')
  
  if [ ! -z "$YESTERDAY_PRICE" ] && [ "$YESTERDAY_PRICE" != "null" ] && [ ! -z "$CURRENT_PRICE" ] && [ "$CURRENT_PRICE" != "null" ]; then
    if (( $(echo "$CURRENT_PRICE > $YESTERDAY_PRICE" | bc -l) )); then
      # Price went up yesterday, slightly higher chance it goes up again
      UP_ODDS=0.65
      DOWN_ODDS=0.35
    elif (( $(echo "$CURRENT_PRICE < $YESTERDAY_PRICE" | bc -l) )); then
      # Price went down yesterday, slightly higher chance it goes down again
      UP_ODDS=0.55
      DOWN_ODDS=0.45
    fi
  fi
  
  # Create the event
  NODE_OPTIONS="--loader ts-node/esm" node --experimental-specifier-resolution=node scripts/create-bitcoin-updown-daily.ts \
    --date "$TOMORROW_DATE" \
    --up-odds $UP_ODDS \
    --down-odds $DOWN_ODDS
}

# Function to resolve yesterday's event
resolve_event() {
  echo "Resolving Bitcoin Up/Down event for $YESTERDAY_DATE"
  
  # Fetch yesterday's start and end prices
  START_TIME="${YESTERDAY_DATE}T00:00:00Z"
  END_TIME="${YESTERDAY_DATE}T23:59:59Z"
  
  # Get start price (beginning of day)
  START_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/coins/bitcoin/history?date=$(date -d "$YESTERDAY_DATE" +%d-%m-%Y)")
  START_PRICE=$(echo $START_PRICE_RESPONSE | jq -r '.market_data.current_price.usd')
  
  # Get end price (end of day)
  END_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
  END_PRICE=$(echo $END_PRICE_RESPONSE | jq -r '.bitcoin.usd')
  
  # Determine result
  if [ -z "$START_PRICE" ] || [ "$START_PRICE" = "null" ] || [ -z "$END_PRICE" ] || [ "$END_PRICE" = "null" ]; then
    echo "Error: Failed to fetch prices"
    exit 1
  fi
  
  if (( $(echo "$END_PRICE > $START_PRICE" | bc -l) )); then
    RESULT="Up"
  else
    RESULT="Down"
  fi
  
  echo "Bitcoin price on $YESTERDAY_DATE: $START_PRICE → $END_PRICE ($RESULT)"
  
  # Resolve the event
  NODE_OPTIONS="--loader ts-node/esm" node --experimental-specifier-resolution=node scripts/resolve-bitcoin-updown-daily.ts \
    --date "$YESTERDAY_DATE" \
    --result "$RESULT" \
    --start-price $START_PRICE \
    --end-price $END_PRICE \
    --source "CoinGecko API"
}

# Main script logic
case "$1" in
  create)
    create_event
    ;;
  resolve)
    resolve_event
    ;;
  *)
    echo "Usage: $0 {create|resolve}"
    exit 1
    ;;
esac

exit 0