import { supabase } from '../src/utils/database';
import { parseArgs } from 'node:util';

/**
 * Script to resolve a Bitcoin daily market
 * This script resolves a Bitcoin Up/Down market for a specific date
 */

// Parse command line arguments
const options = {
  date: { type: 'string' },
  result: { type: 'string' },
  'start-price': { type: 'string' },
  'end-price': { type: 'string' },
  source: { type: 'string' }
};

const { values } = parseArgs({ options, strict: false });

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function resolveBitcoinDailyMarket() {
  try {
    // Get date from command line or use yesterday
    const dateStr = values.date || new Date(Date.now() - 86400000).toISOString().split('T')[0];
    const date = new Date(dateStr);
    
    // Format date for market title
    const monthDay = date.toLocaleDateString('en-US', { month: 'long', day: 'numeric' });
    const marketTitle = `Bitcoin up on ${monthDay} 2025?`;
    
    // Get result from command line
    const result = values.result;
    if (!result || (result !== 'Yes' && result !== 'No')) {
      throw new Error('Invalid result. Must be "Yes" or "No"');
    }
    
    // Get price data if provided
    const startPrice = values['start-price'] ? parseFloat(values['start-price']) : null;
    const endPrice = values['end-price'] ? parseFloat(values['end-price']) : null;
    const source = values.source || 'Manual resolution';
    
    log(`Resolving Bitcoin daily market: ${marketTitle}`);
    log(`Result: ${result}`);
    if (startPrice && endPrice) {
      log(`Price data: ${startPrice} → ${endPrice}`);
    }
    log(`Source: ${source}`);

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Get market and outcome IDs
      const { data: marketData, error: marketError } = await supabase
        .from('markets')
        .select(`
          id,
          title,
          status,
          outcomes (
            id,
            name,
            status
          )
        `)
        .eq('title', marketTitle)
        .maybeSingle();
        
      if (marketError) throw marketError;
      
      if (!marketData) {
        throw new Error(`Market not found: ${marketTitle}`);
      }
      
      if (marketData.status === 'resolved') {
        log(`Market is already resolved`);
        return {
          id: marketData.id,
          title: marketData.title,
          result,
          alreadyResolved: true
        };
      }
      
      const marketId = marketData.id;
      
      // Find winning outcome
      const winningOutcome = marketData.outcomes.find(o => o.name === result);
      if (!winningOutcome) {
        throw new Error(`Outcome "${result}" not found for market`);
      }
      
      const winningOutcomeId = winningOutcome.id;
      
      // Mark market as resolved
      const { error: updateMarketError } = await supabase
        .from('markets')
        .update({
          status: 'resolved',
          resolution_time: new Date().toISOString(),
          updated_at: new Date().toISOString()
        })
        .eq('id', marketId);
        
      if (updateMarketError) throw updateMarketError;
      
      // Update winning outcome
      const { error: updateWinningError } = await supabase
        .from('outcomes')
        .update({
          status: 'winner',
          updated_at: new Date().toISOString()
        })
        .eq('id', winningOutcomeId);
        
      if (updateWinningError) throw updateWinningError;
      
      // Update losing outcomes
      const { error: updateLosingError } = await supabase
        .from('outcomes')
        .update({
          status: 'loser',
          updated_at: new Date().toISOString()
        })
        .eq('market_id', marketId)
        .neq('id', winningOutcomeId);
        
      if (updateLosingError) throw updateLosingError;
      
      // Process winning bets
      const { data: winningBets, error: betsError } = await supabase
        .from('bets')
        .select('id, user_id, shares')
        .eq('market_id', marketId)
        .eq('outcome_id', winningOutcomeId)
        .eq('status', 'active');
        
      if (betsError) throw betsError;
      
      if (winningBets && winningBets.length > 0) {
        log(`Processing ${winningBets.length} winning bets`);
        
        // Create payout transactions
        const payoutData = winningBets.map(bet => ({
          user_id: bet.user_id,
          type: 'payout',
          amount: bet.shares,
          status: 'confirmed',
          signature: `payout_btc_daily_${dateStr}_${bet.id}_${Date.now()}`
        }));
        
        const { error: payoutError } = await supabase
          .from('transactions')
          .insert(payoutData);
          
        if (payoutError) throw payoutError;
        
        // Update winning bets
        const { error: updateWinningBetsError } = await supabase
          .from('bets')
          .update({
            status: 'won',
            payout_amount: supabase.rpc('get_column', { column_name: 'shares' }),
            resolved_at: new Date().toISOString(),
            updated_at: new Date().toISOString()
          })
          .eq('market_id', marketId)
          .eq('outcome_id', winningOutcomeId)
          .eq('status', 'active');
          
        if (updateWinningBetsError) throw updateWinningBetsError;
      }
      
      // Update losing bets
      const { error: updateLosingBetsError } = await supabase
        .from('bets')
        .update({
          status: 'lost',
          resolved_at: new Date().toISOString(),
          updated_at: new Date().toISOString()
        })
        .eq('market_id', marketId)
        .neq('outcome_id', winningOutcomeId)
        .eq('status', 'active');
        
      if (updateLosingBetsError) throw updateLosingBetsError;
      
      // Update wallet balances
      const { error: walletError } = await supabase.rpc('update_wallet_balances_for_payouts', {
        p_market_id: marketId
      });
      
      if (walletError) {
        log(`Warning: Failed to update wallet balances: ${walletError.message}`);
      }
      
      // Log resolution in audit trail
      const { error: auditError } = await supabase
        .from('audit_logs')
        .insert({
          action: 'MARKET_RESOLVED',
          entity_type: 'markets',
          entity_id: marketId,
          metadata: {
            market_title: marketTitle,
            winning_outcome: result,
            start_price: startPrice,
            end_price: endPrice,
            resolution_source: source,
            resolution_time: new Date().toISOString()
          }
        });
        
      if (auditError) throw auditError;
      
      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;
      
      log(`Successfully resolved market: ${marketTitle}`);
      
      return {
        id: marketId,
        title: marketTitle,
        result,
        startPrice,
        endPrice,
        source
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
    log(`Error resolving Bitcoin daily market: ${error.message}`);
    throw error;
  }
}

// Execute the main function
resolveBitcoinDailyMarket()
  .then((result) => {
    log(`Resolution completed: ${JSON.stringify(result)}`);
    process.exit(0);
  })
  .catch((error) => {
    log(`Script execution failed: ${error.message}`);
    process.exit(1);
  });