import { supabase } from '../src/utils/database';

/**
 * Script to fix the Bitcoin Up/Down market for August 1
 * This script handles the foreign key constraint issue by updating outcomes instead of deleting them
 */

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function fixBitcoinUpDownMarket() {
  try {
    log('Starting Bitcoin Up on August 1 market fix');

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Get market ID
      const { data: market, error: marketError } = await supabase
        .from('markets')
        .select('id, title, volume')
        .eq('title', 'Bitcoin up on August 1 2025?')
        .maybeSingle();

      if (marketError) throw marketError;

      if (!market) {
        log('Market not found, creating new market');
        
        // Create the market
        const { data: newMarket, error: createError } = await supabase
          .from('markets')
          .insert({
            title: 'Bitcoin up on August 1 2025?',
            description: 'Will Bitcoin price be higher at the end of August 1, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
            category: 'crypto',
            start_time: new Date().toISOString(),
            end_time: '2025-08-01T23:59:59Z',
            status: 'active',
            volume: 2750000
          })
          .select()
          .single();

        if (createError) throw createError;
        
        const marketId = newMarket.id;
        log(`Created new market with ID: ${marketId}`);
        
        // Add outcomes
        const { data: outcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .insert([
            { market_id: marketId, name: 'Yes', odds: 0.65, status: 'active' },
            { market_id: marketId, name: 'No', odds: 0.35, status: 'active' }
          ])
          .select();

        if (outcomesError) throw outcomesError;
        
        log(`Created ${outcomes.length} outcomes`);
        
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
                amount: 1787500,
                shares: 1787500,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_updown_august1_yes_${Date.now()}`
              },
              {
                market_id: marketId,
                outcome_id: noOutcome.id,
                amount: 962500,
                shares: 962500,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_updown_august1_no_${Date.now()}`
              }
            ]);
            
          if (betsError) throw betsError;
          log('Initialized market volumes');
        }
      } else {
        const marketId = market.id;
        log(`Found existing market with ID: ${marketId}`);
        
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
              { market_id: marketId, name: 'Yes', odds: 0.65, status: 'active' },
              { market_id: marketId, name: 'No', odds: 0.35, status: 'active' }
            ])
            .select();
            
          if (createOutcomesError) throw createOutcomesError;
          
          log(`Created ${newOutcomes.length} outcomes`);
          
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
                  amount: 1787500,
                  shares: 1787500,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: `initial_volume_btc_updown_august1_yes_${Date.now()}`
                },
                {
                  market_id: marketId,
                  outcome_id: noOutcome.id,
                  amount: 962500,
                  shares: 962500,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: `initial_volume_btc_updown_august1_no_${Date.now()}`
                }
              ]);
              
            if (betsError) throw betsError;
            log('Initialized market volumes');
          }
        } else {
          log(`Found ${existingOutcomes.length} existing outcomes`);
          
          // Update existing outcomes
          for (const outcome of existingOutcomes) {
            const { error: updateError } = await supabase
              .from('outcomes')
              .update({
                odds: outcome.name === 'Yes' ? 0.65 : 0.35,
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
                    amount: 1787500,
                    shares: 1787500,
                    entry_price: 1.0,
                    status: 'active',
                    transaction_hash: `initial_volume_btc_updown_august1_yes_${Date.now()}`
                  },
                  {
                    market_id: marketId,
                    outcome_id: noOutcome.id,
                    amount: 962500,
                    shares: 962500,
                    entry_price: 1.0,
                    status: 'active',
                    transaction_hash: `initial_volume_btc_updown_august1_no_${Date.now()}`
                  }
                ]);
                
              if (betsError) throw betsError;
              log('Initialized market volumes');
            }
          } else {
            log(`Found ${betCount} existing bets, skipping volume initialization`);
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
      await supabase.query(`
        CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
        ON markets (title, category) 
        WHERE category = 'crypto' AND title LIKE 'Bitcoin up on%'
      `);
      
      await supabase.query(`
        CREATE INDEX IF NOT EXISTS idx_btc_updown_outcomes
        ON outcomes (market_id, name) 
        WHERE name IN ('Yes', 'No')
      `);
      
      log('Created indexes');
      
      // Log verification
      const { data: verificationData, error: verificationError } = await supabase
        .from('markets')
        .select(`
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
        `)
        .eq('title', 'Bitcoin up on August 1 2025?')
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
      
      log('Successfully fixed Bitcoin Up on August 1 market');
    } catch (txError: any) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        log(`Error rolling back transaction: ${rollbackError.message}`);
      }
      throw txError;
    }
  } catch (error: any) {
    log(`Error fixing Bitcoin Up market: ${error.message}`);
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
    log(`Script execution failed: ${error.message}`);
    process.exit(1);
  });