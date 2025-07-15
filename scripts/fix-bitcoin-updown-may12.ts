import { supabase } from '../src/utils/database';

/**
 * Script to fix the Bitcoin Up/Down market for May 12
 * This script handles the foreign key constraint issue by first deleting the bets
 * that reference the outcomes before deleting the outcomes
 */

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function fixBitcoinUpDownMarket() {
  try {
    log('Starting Bitcoin Up/Down May 12 market fix');

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Get market ID
      const { data: market, error: marketError } = await supabase
        .from('markets')
        .select('id, title')
        .eq('title', 'Bitcoin Up or Down on May 12?')
        .maybeSingle();

      if (marketError) throw marketError;

      if (!market) {
        log('Market not found, creating new market');
        
        // Create the market
        const { data: newMarket, error: createError } = await supabase
          .from('markets')
          .insert({
            title: 'Bitcoin Up or Down on May 12?',
            description: 'Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.',
            category: 'crypto',
            start_time: new Date().toISOString(),
            end_time: '2024-05-12T23:59:59Z',
            status: 'active',
            volume: 1250000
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
            { market_id: marketId, name: 'Up', odds: 0.52, status: 'active' },
            { market_id: marketId, name: 'Down', odds: 0.48, status: 'active' }
          ])
          .select();

        if (outcomesError) throw outcomesError;
        
        log(`Created ${outcomes.length} outcomes`);
        
        // Initialize volumes
        const upOutcome = outcomes.find(o => o.name === 'Up');
        const downOutcome = outcomes.find(o => o.name === 'Down');
        
        if (upOutcome && downOutcome) {
          const { error: betsError } = await supabase
            .from('bets')
            .insert([
              {
                market_id: marketId,
                outcome_id: upOutcome.id,
                amount: 650000,
                shares: 650000,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_updown_may12_up_${Date.now()}`
              },
              {
                market_id: marketId,
                outcome_id: downOutcome.id,
                amount: 600000,
                shares: 600000,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_updown_may12_down_${Date.now()}`
              }
            ]);
            
          if (betsError) throw betsError;
          log('Initialized market volumes');
        }
      } else {
        const marketId = market.id;
        log(`Found existing market with ID: ${marketId}`);
        
        // First, delete all bets associated with this market's outcomes
        const { error: deleteBetsError } = await supabase
          .from('bets')
          .delete()
          .eq('market_id', marketId);
          
        if (deleteBetsError) throw deleteBetsError;
        log('Deleted existing bets');
        
        // Now it's safe to delete the outcomes
        const { error: deleteOutcomesError } = await supabase
          .from('outcomes')
          .delete()
          .eq('market_id', marketId);
          
        if (deleteOutcomesError) throw deleteOutcomesError;
        log('Deleted existing outcomes');
        
        // Add new outcomes
        const { data: outcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .insert([
            { market_id: marketId, name: 'Up', odds: 0.52, status: 'active' },
            { market_id: marketId, name: 'Down', odds: 0.48, status: 'active' }
          ])
          .select();

        if (outcomesError) throw outcomesError;
        
        log(`Created ${outcomes.length} outcomes`);
        
        // Initialize volumes
        const upOutcome = outcomes.find(o => o.name === 'Up');
        const downOutcome = outcomes.find(o => o.name === 'Down');
        
        if (upOutcome && downOutcome) {
          const { error: betsError } = await supabase
            .from('bets')
            .insert([
              {
                market_id: marketId,
                outcome_id: upOutcome.id,
                amount: 650000,
                shares: 650000,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_updown_may12_up_${Date.now()}`
              },
              {
                market_id: marketId,
                outcome_id: downOutcome.id,
                amount: 600000,
                shares: 600000,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_updown_may12_down_${Date.now()}`
              }
            ]);
            
          if (betsError) throw betsError;
          log('Initialized market volumes');
        }
        
        // Update market volume
        const { error: updateMarketError } = await supabase
          .from('markets')
          .update({ volume: 1250000 })
          .eq('id', marketId);
          
        if (updateMarketError) throw updateMarketError;
        log('Updated market volume');
      }
      
      // Create indexes
      await supabase.query(`
        CREATE INDEX IF NOT EXISTS idx_btc_updown_market 
        ON markets (title, category) 
        WHERE category = 'crypto' AND title LIKE '%Bitcoin Up or Down%'
      `);
      
      await supabase.query(`
        CREATE INDEX IF NOT EXISTS idx_btc_updown_outcomes
        ON outcomes (market_id, name) 
        WHERE name IN ('Up', 'Down')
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
        .eq('title', 'Bitcoin Up or Down on May 12?')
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
      
      log('Successfully fixed Bitcoin Up/Down May 12 market');
    } catch (txError: any) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        log(`Error rolling back transaction: ${rollbackError.message}`);
      }
      throw txError;
    }
  } catch (error: any) {
    log(`Error fixing Bitcoin Up/Down market: ${error.message}`);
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