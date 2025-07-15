import { supabase } from '../src/utils/database';
import { parseArgs } from 'node:util';

/**
 * Script to create a Bitcoin daily market
 * This script creates a new Bitcoin Up/Down market for a specific date
 */

// Parse command line arguments
const options = {
  date: { type: 'string' },
  'up-odds': { type: 'string' },
  'down-odds': { type: 'string' },
  'up-volume': { type: 'string' },
  'down-volume': { type: 'string' }
};

const { values } = parseArgs({ options, strict: false });

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function createBitcoinDailyMarket() {
  try {
    // Get date from command line or use tomorrow
    const dateStr = values.date || new Date(Date.now() + 86400000).toISOString().split('T')[0];
    const date = new Date(dateStr);
    
    // Format date for display
    const formattedDate = date.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    });
    
    // Get odds from command line or use defaults
    const upOdds = parseFloat(values['up-odds'] || '0.70');
    const downOdds = parseFloat(values['down-odds'] || '0.30');
    
    // Get volumes from command line or use defaults
    const upVolume = parseInt(values['up-volume'] || '1925000');
    const downVolume = parseInt(values['down-volume'] || '825000');
    const totalVolume = upVolume + downVolume;
    
    log(`Creating Bitcoin daily market for ${formattedDate}`);
    log(`Odds: Up=${upOdds}, Down=${downOdds}`);
    log(`Volumes: Up=${upVolume}, Down=${downVolume}, Total=${totalVolume}`);

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Format date for market title
      const monthDay = date.toLocaleDateString('en-US', { month: 'long', day: 'numeric' });
      const marketTitle = `Bitcoin up on ${monthDay} 2025?`;
      
      // Check if market already exists
      const { data: existingMarket, error: checkError } = await supabase
        .from('markets')
        .select('id')
        .eq('title', marketTitle)
        .maybeSingle();
        
      if (checkError) throw checkError;
      
      let marketId: string;
      
      if (existingMarket) {
        log(`Market already exists with ID: ${existingMarket.id}`);
        marketId = existingMarket.id;
        
        // Update existing market
        const { error: updateError } = await supabase
          .from('markets')
          .update({
            status: 'active',
            volume: totalVolume,
            updated_at: new Date().toISOString()
          })
          .eq('id', marketId);
          
        if (updateError) throw updateError;
        log('Updated existing market');
      } else {
        // Create new market
        const endDate = new Date(date);
        endDate.setHours(23, 59, 59);
        
        const { data: newMarket, error: createError } = await supabase
          .from('markets')
          .insert({
            title: marketTitle,
            description: `Will Bitcoin price be higher at the end of ${monthDay}, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.`,
            category: 'crypto',
            start_time: new Date().toISOString(),
            end_time: endDate.toISOString(),
            status: 'active',
            volume: totalVolume
          })
          .select()
          .single();
          
        if (createError) throw createError;
        
        marketId = newMarket.id;
        log(`Created new market with ID: ${marketId}`);
      }
      
      // Check if outcomes exist
      const { data: existingOutcomes, error: outcomesCheckError } = await supabase
        .from('outcomes')
        .select('id, name, odds, status')
        .eq('market_id', marketId);
        
      if (outcomesCheckError) throw outcomesCheckError;
      
      if (!existingOutcomes || existingOutcomes.length === 0) {
        // Create outcomes
        const { data: outcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .insert([
            { market_id: marketId, name: 'Yes', odds: upOdds, status: 'active' },
            { market_id: marketId, name: 'No', odds: downOdds, status: 'active' }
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
                amount: upVolume,
                shares: upVolume,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_daily_${dateStr}_yes_${Date.now()}`
              },
              {
                market_id: marketId,
                outcome_id: noOutcome.id,
                amount: downVolume,
                shares: downVolume,
                entry_price: 1.0,
                status: 'active',
                transaction_hash: `initial_volume_btc_daily_${dateStr}_no_${Date.now()}`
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
              odds: outcome.name === 'Yes' ? upOdds : downOdds,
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
                  amount: upVolume,
                  shares: upVolume,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: `initial_volume_btc_daily_${dateStr}_yes_${Date.now()}`
                },
                {
                  market_id: marketId,
                  outcome_id: noOutcome.id,
                  amount: downVolume,
                  shares: downVolume,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: `initial_volume_btc_daily_${dateStr}_no_${Date.now()}`
                }
              ]);
              
            if (betsError) throw betsError;
            log('Initialized market volumes');
          }
        } else {
          log(`Found ${betCount} existing bets, skipping volume initialization`);
        }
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
        .eq('title', marketTitle)
        .single();
        
      if (verificationError) throw verificationError;
      
      const { error: auditError } = await supabase
        .from('audit_logs')
        .insert({
          action: 'MARKET_CREATION',
          entity_type: 'markets',
          entity_id: verificationData.id,
          metadata: {
            market_title: verificationData.title,
            outcomes_count: verificationData.outcomes.length,
            outcomes: verificationData.outcomes,
            creation_time: new Date().toISOString()
          }
        });
        
      if (auditError) throw auditError;
      log('Added creation log');

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;
      
      log(`Successfully created Bitcoin daily market for ${formattedDate}`);
      
      // Return market info
      return {
        id: marketId,
        title: marketTitle,
        date: dateStr,
        upOdds,
        downOdds,
        totalVolume
      };
    } catch (txError: any) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        log(`Error rolling back transaction: ${rollbackError.message}`);
      }
      throw txError;
    }
  } catch (error: any) {
    log(`Error creating Bitcoin daily market: ${error.message}`);
    throw error;
  }
}

// Execute the main function
createBitcoinDailyMarket()
  .then((marketInfo) => {
    log(`Market created successfully: ${JSON.stringify(marketInfo)}`);
    process.exit(0);
  })
  .catch((error) => {
    log(`Script execution failed: ${error.message}`);
    process.exit(1);
  });