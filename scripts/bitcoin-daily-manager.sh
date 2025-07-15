#!/bin/bash

# Bitcoin Daily Market Manager
# This script manages Bitcoin daily markets, including creation, verification, and fixing

# Load environment variables
source .env

# Function to log with timestamp
log() {
  echo "[$(date -u +"%Y-%m-%d %H:%M:%S UTC")] $1"
}

# Function to create a new Bitcoin daily market
create_market() {
  DATE=${1:-$(date -d "tomorrow" +%Y-%m-%d)}
  UP_ODDS=${2:-0.70}
  DOWN_ODDS=${3:-0.30}
  
  log "Creating Bitcoin daily market for $DATE with odds: Up=$UP_ODDS, Down=$DOWN_ODDS"
  
  # Run the creation script
  node --loader ts-node/esm scripts/create-bitcoin-daily.ts --date "$DATE" --up-odds "$UP_ODDS" --down-odds "$DOWN_ODDS"
  
  # Verify the market was created properly
  verify_market "$DATE"
}

# Function to verify a Bitcoin daily market
verify_market() {
  DATE=${1:-$(date +%Y-%m-%d)}
  
  log "Verifying Bitcoin daily market for $DATE"
  
  # Query the database to check if the market exists with proper outcomes
  MARKET_INFO=$(node --loader ts-node/esm scripts/verify-bitcoin-daily.ts --date "$DATE")
  
  # Check if verification was successful
  if [[ $MARKET_INFO == *"VERIFICATION_SUCCESS"* ]]; then
    log "Market verification successful for $DATE"
    return 0
  else
    log "Market verification failed for $DATE: $MARKET_INFO"
    return 1
  fi
}

# Function to fix a Bitcoin daily market
fix_market() {
  DATE=${1:-$(date +%Y-%m-%d)}
  
  log "Fixing Bitcoin daily market for $DATE"
  
  # Format the date for the script filename
  FORMATTED_DATE=$(date -d "$DATE" +%b%d | tr '[:upper:]' '[:lower:]')
  
  # Check if a specific fix script exists for this date
  if [[ -f "scripts/fix-bitcoin-updown-${FORMATTED_DATE}.ts" ]]; then
    log "Running specific fix script for $DATE"
    node --loader ts-node/esm scripts/fix-bitcoin-updown-${FORMATTED_DATE}.ts
  else
    # Create a generic fix script
    log "Creating and running generic fix script for $DATE"
    
    # Create a temporary fix script
    cat > scripts/fix-bitcoin-updown-temp.ts << EOF
import { supabase } from '../src/utils/database';

/**
 * Script to fix the Bitcoin Up/Down market for ${DATE}
 */

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(\`[\${timestamp}] \${message}\`);
};

async function fixBitcoinUpDownMarket() {
  try {
    log('Starting Bitcoin Up on ${DATE} market fix');

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Get market ID
      const { data: market, error: marketError } = await supabase
        .from('markets')
        .select('id, title')
        .eq('title', 'Bitcoin up on ${DATE} 2025?')
        .maybeSingle();

      if (marketError) throw marketError;

      if (!market) {
        log('Market not found, creating new market');
        
        // Create the market
        const { data: newMarket, error: createError } = await supabase
          .from('markets')
          .insert({
            title: 'Bitcoin up on ${DATE} 2025?',
            description: 'Will Bitcoin price be higher at the end of ${DATE}, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
            category: 'crypto',
            start_time: new Date().toISOString(),
            end_time: '2025-${DATE}T23:59:59Z',
            status: 'active',
            volume: 2750000
          })
          .select()
          .single();

        if (createError) throw createError;
        
        const marketId = newMarket.id;
        log(\`Created new market with ID: \${marketId}\`);
        
        // Add outcomes
        const { data: outcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .insert([
            { market_id: marketId, name: 'Yes', odds: 0.70, status: 'active' },
            { market_id: marketId, name: 'No', odds: 0.30, status: 'active' }
          ])
          .select();

        if (outcomesError) throw outcomesError;
        
        log(\`Created \${outcomes.length} outcomes\`);
        
        // Initialize volumes
        const yesOutcome = outcomes.find(o => o.name === 'Yes');
        const noOutcome = outcomes.find(o => o.name === 'No');
        
        if (yesOutcome && noOutcome) {
          const { error: betsError } = await supabase
            .from('bets')
            .insert([
              {
                market_id: marketId,
                outcome_id: yesOutcome.id,
                amount: 1925000,
                shares: 1925000,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: \`initial_volume_btc_updown_${DATE}_yes_\${Date.now()}\`
              },
              {
                market_id: marketId,
                outcome_id: noOutcome.id,
                amount: 825000,
                shares: 825000,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: \`initial_volume_btc_updown_${DATE}_no_\${Date.now()}\`
              }
            ]);
            
          if (betsError) throw betsError;
          log('Initialized market volumes');
        }
      } else {
        const marketId = market.id;
        log(\`Found existing market with ID: \${marketId}\`);
        
        // Check if outcomes exist
        const { data: existingOutcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .select('id, name, odds, status')
          .eq('market_id', marketId);
          
        if (outcomesError) throw outcomesError;
        
        if (!existingOutcomes || existingOutcomes.length === 0) {
          log('No outcomes found, creating new outcomes');
          
          // Create outcomes
          const { data: newOutcomes, error: createOutcomesError } = await supabase
            .from('outcomes')
            .insert([
              { market_id: marketId, name: 'Yes', odds: 0.70, status: 'active' },
              { market_id: marketId, name: 'No', odds: 0.30, status: 'active' }
            ])
            .select();
            
          if (createOutcomesError) throw createOutcomesError;
          
          log(\`Created \${newOutcomes.length} outcomes\`);
          
          // Initialize volumes
          const yesOutcome = newOutcomes.find(o => o.name === 'Yes');
          const noOutcome = newOutcomes.find(o => o.name === 'No');
          
          if (yesOutcome && noOutcome) {
            const { error: betsError } = await supabase
              .from('bets')
              .insert([
                {
                  market_id: marketId,
                  outcome_id: yesOutcome.id,
                  amount: 1925000,
                  shares: 1925000,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: \`initial_volume_btc_updown_${DATE}_yes_\${Date.now()}\`
                },
                {
                  market_id: marketId,
                  outcome_id: noOutcome.id,
                  amount: 825000,
                  shares: 825000,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: \`initial_volume_btc_updown_${DATE}_no_\${Date.now()}\`
                }
              ]);
              
            if (betsError) throw betsError;
            log('Initialized market volumes');
          }
        } else {
          log(\`Found \${existingOutcomes.length} existing outcomes\`);
          
          // Update existing outcomes
          for (const outcome of existingOutcomes) {
            const { error: updateError } = await supabase
              .from('outcomes')
              .update({
                odds: outcome.name === 'Yes' ? 0.70 : 0.30,
                status: 'active',
                updated_at: new Date().toISOString()
              })
              .eq('id', outcome.id);
              
            if (updateError) throw updateError;
          }
          
          log('Updated existing outcomes');
          
          // Check if bets exist
          const { count: betCount, error: countError } = await supabase
            .from('bets')
            .select('*', { count: 'exact', head: true })
            .eq('market_id', marketId);
            
          if (countError) throw countError;
          
          if (betCount === 0) {
            log('No bets found, initializing volumes');
            
            const yesOutcome = existingOutcomes.find(o => o.name === 'Yes');
            const noOutcome = existingOutcomes.find(o => o.name === 'No');
            
            if (yesOutcome && noOutcome) {
              const { error: betsError } = await supabase
                .from('bets')
                .insert([
                  {
                    market_id: marketId,
                    outcome_id: yesOutcome.id,
                    amount: 1925000,
                    shares: 1925000,
                    entry_price: 1.0,
                    status: 'active',
                    transaction_hash: \`initial_volume_btc_updown_${DATE}_yes_\${Date.now()}\`
                  },
                  {
                    market_id: marketId,
                    outcome_id: noOutcome.id,
                    amount: 825000,
                    shares: 825000,
                    entry_price: 1.0,
                    status: 'active',
                    transaction_hash: \`initial_volume_btc_updown_${DATE}_no_\${Date.now()}\`
                  }
                ]);
                
              if (betsError) throw betsError;
              log('Initialized market volumes');
            }
          } else {
            log(\`Found \${betCount} existing bets, skipping volume initialization\`);
          }
        }
        
        // Update market volume
        const { error: updateMarketError } = await supabase
          .from('markets')
          .update({ 
            volume: 2750000,
            status: 'active',
            updated_at: new Date().toISOString()
          })
          .eq('id', marketId);
          
        if (updateMarketError) throw updateMarketError;
        log('Updated market volume');
      }
      
      // Create indexes
      await supabase.query(\`
        CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
        ON markets (title, category) 
        WHERE category = 'crypto' AND title LIKE 'Bitcoin up on%'
      \`);
      
      await supabase.query(\`
        CREATE INDEX IF NOT EXISTS idx_btc_updown_outcomes
        ON outcomes (market_id, name) 
        WHERE name IN ('Yes', 'No')
      \`);
      
      log('Created indexes');
      
      // Log verification
      const { data: verificationData, error: verificationError } = await supabase
        .from('markets')
        .select(\`
          id,
          title,
          status,
          volume,
          outcomes (
            id,
            name,
            odds,
            status
          )
        \`)
        .eq('title', 'Bitcoin up on ${DATE} 2025?')
        .single();
        
      if (verificationError) throw verificationError;
      
      const { error: auditError } = await supabase
        .from('audit_logs')
        .insert({
          action: 'MARKET_VERIFICATION',
          entity_type: 'markets',
          entity_id: verificationData.id,
          metadata: {
            market_title: verificationData.title,
            outcomes_count: verificationData.outcomes.length,
            outcomes: verificationData.outcomes,
            verification_time: new Date().toISOString()
          }
        });
        
      if (auditError) throw auditError;
      log('Added verification log');

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;
      
      log('Successfully fixed Bitcoin Up on ${DATE} market');
    } catch (txError: any) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        log(\`Error rolling back transaction: \${rollbackError.message}\`);
      }
      throw txError;
    }
  } catch (error: any) {
    log(\`Error fixing Bitcoin Up market: \${error.message}\`);
    throw error;
  }
}

// Execute the main function
fixBitcoinUpDownMarket()
  .then(() => {
    log('Script execution completed');
    process.exit(0);
  })
  .catch((error) => {
    log(\`Script execution failed: \${error.message}\`);
    process.exit(1);
  });
EOF
    
    # Run the temporary fix script
    node --loader ts-node/esm scripts/fix-bitcoin-updown-temp.ts
    
    # Clean up
    rm scripts/fix-bitcoin-updown-temp.ts
  fi
  
  # Verify the fix was successful
  verify_market "$DATE"
}

# Function to resolve a Bitcoin daily market
resolve_market() {
  DATE=${1:-$(date -d "yesterday" +%Y-%m-%d)}
  RESULT=${2:-""}
  
  log "Resolving Bitcoin daily market for $DATE"
  
  # If result is not provided, determine it from price data
  if [[ -z "$RESULT" ]]; then
    # Fetch Bitcoin price at start of day
    START_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/coins/bitcoin/history?date=$(date -d "${DATE}" +%d-%m-%Y)")
    START_PRICE=$(echo $START_PRICE_RESPONSE | jq -r '.market_data.current_price.usd')

    # Fetch Bitcoin price at end of day
    END_PRICE_RESPONSE=$(curl -s "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
    END_PRICE=$(echo $END_PRICE_RESPONSE | jq -r '.bitcoin.usd')

    # Determine result
    if (( $(echo "$END_PRICE > $START_PRICE" | bc -l) )); then
      RESULT="Yes"
    else
      RESULT="No"
    fi
    
    log "Determined result automatically: $RESULT (Start: $START_PRICE, End: $END_PRICE)"
  fi
  
  # Run the resolution script
  node --loader ts-node/esm scripts/resolve-bitcoin-daily.ts --date "$DATE" --result "$RESULT"
}

# Main script logic
case "$1" in
  create)
    create_market "${2:-}" "${3:-}" "${4:-}"
    ;;
  verify)
    verify_market "${2:-}"
    ;;
  fix)
    fix_market "${2:-}"
    ;;
  resolve)
    resolve_market "${2:-}" "${3:-}"
    ;;
  *)
    echo "Usage: $0 {create|verify|fix|resolve} [date] [additional_params]"
    echo ""
    echo "Commands:"
    echo "  create [date] [up_odds] [down_odds]  - Create a new Bitcoin daily market"
    echo "  verify [date]                        - Verify a Bitcoin daily market"
    echo "  fix [date]                           - Fix a Bitcoin daily market"
    echo "  resolve [date] [result]              - Resolve a Bitcoin daily market"
    echo ""
    echo "Examples:"
    echo "  $0 create                            - Create tomorrow's market with default odds"
    echo "  $0 create 2025-06-25 0.65 0.35       - Create market for specific date with custom odds"
    echo "  $0 verify 2025-06-22                 - Verify market for specific date"
    echo "  $0 fix 2025-06-21                    - Fix market for specific date"
    echo "  $0 resolve 2025-06-20 Yes            - Resolve market with specific result"
    exit 1
    ;;
esac

exit 0