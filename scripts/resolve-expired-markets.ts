import { supabase } from '../src/utils/database';

/**
 * Script to identify and resolve all markets that have passed their end date
 * This helps ensure all completed events are properly resolved
 */

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

// Function to resolve a market
async function resolveMarket(marketId: string, marketTitle: string, winningOutcomeId: string, winningOutcomeName: string) {
  try {
    log(`Resolving market: ${marketTitle} (${marketId})`);
    log(`Winning outcome: ${winningOutcomeName} (${winningOutcomeId})`);

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Update market status
      const { error: marketError } = await supabase
        .from('markets')
        .update({ 
          status: 'resolved',
          resolution_time: new Date().toISOString()
        })
        .eq('id', marketId);

      if (marketError) throw marketError;

      // Update winning outcome
      const { error: outcomeError } = await supabase
        .from('outcomes')
        .update({ status: 'winner' })
        .eq('id', winningOutcomeId)
        .eq('market_id', marketId);

      if (outcomeError) throw outcomeError;

      // Update other outcomes
      const { error: otherOutcomesError } = await supabase
        .from('outcomes')
        .update({ status: 'loser' })
        .eq('market_id', marketId)
        .neq('id', winningOutcomeId);

      if (otherOutcomesError) throw otherOutcomesError;

      // Get winning bets
      const { data: winningBets, error: betsError } = await supabase
        .from('bets')
        .select('id, user_id, shares')
        .eq('market_id', marketId)
        .eq('outcome_id', winningOutcomeId)
        .eq('status', 'active');

      if (betsError) throw betsError;

      // Process payouts
      if (winningBets && winningBets.length > 0) {
        log(`Processing ${winningBets.length} winning bets`);
        
        // Create payout transactions
        const payoutData = winningBets.map(bet => ({
          user_id: bet.user_id,
          type: 'payout',
          amount: bet.shares,
          status: 'confirmed',
          signature: `payout_auto_${marketId}_${bet.id}_${Date.now()}`
        }));

        const { error: payoutError } = await supabase
          .from('transactions')
          .insert(payoutData);

        if (payoutError) throw payoutError;

        // Update winning bets
        const { error: updateWinningError } = await supabase
          .from('bets')
          .update({
            status: 'won',
            payout_amount: supabase.rpc('get_column', { column_name: 'shares' }),
            resolved_at: new Date().toISOString()
          })
          .eq('market_id', marketId)
          .eq('outcome_id', winningOutcomeId)
          .eq('status', 'active');

        if (updateWinningError) throw updateWinningError;
      } else {
        log('No winning bets found');
      }

      // Update losing bets
      const { error: losingBetsError } = await supabase
        .from('bets')
        .update({ 
          status: 'lost',
          resolved_at: new Date().toISOString()
        })
        .eq('market_id', marketId)
        .neq('outcome_id', winningOutcomeId)
        .eq('status', 'active');

      if (losingBetsError) throw losingBetsError;

      // Update wallet balances
      const { error: walletError } = await supabase.rpc('update_wallet_balances_for_payouts', {
        p_market_id: marketId
      });

      if (walletError) {
        log(`Warning: Failed to update wallet balances: ${walletError.message}`);
        // Continue with resolution even if wallet update fails
      }

      // Log audit event
      await supabase.from('audit_logs').insert({
        action: 'AUTO_RESOLVE_MARKET',
        entity_type: 'markets',
        entity_id: marketId,
        metadata: {
          winningOutcomeId,
          winningOutcomeName,
          resolutionSource: 'Automated resolution based on end time',
          timestamp: new Date().toISOString()
        }
      });

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;

      log(`Successfully resolved market: ${marketTitle}`);
      return true;
    } catch (txError: any) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        log(`Error rolling back transaction: ${rollbackError.message}`);
      }
      throw txError;
    }
  } catch (error: any) {
    log(`Error resolving market ${marketTitle}: ${error.message}`);
    return false;
  }
}

// Main function to find and resolve expired markets
async function resolveExpiredMarkets() {
  try {
    log('Starting expired markets resolution process');

    // Find markets that have ended but are not resolved
    // Add a buffer time (20 minutes) to ensure the event has truly ended
    const bufferTime = 20 * 60 * 1000; // 20 minutes
    const cutoffTime = new Date(Date.now() - bufferTime).toISOString();

    const { data: marketsToResolve, error: marketsError } = await supabase
      .from('markets')
      .select('id, title, end_time')
      .eq('status', 'active')
      .lt('end_time', cutoffTime)
      .order('end_time');

    if (marketsError) throw marketsError;

    if (!marketsToResolve || marketsToResolve.length === 0) {
      log('No markets need resolution');
      return;
    }

    log(`Found ${marketsToResolve.length} markets to resolve`);

    // Process each market
    for (const market of marketsToResolve) {
      try {
        // For this automated resolution, we'll select the outcome with the highest odds as the winner
        // In a real system, this would use oracle data or other verification methods
        const { data: outcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .select('id, name, odds')
          .eq('market_id', market.id)
          .eq('status', 'active')
          .order('odds', { ascending: false })
          .limit(1);

        if (outcomesError || !outcomes || outcomes.length === 0) {
          log(`Skipping market ${market.id} - no outcomes found`);
          continue;
        }

        const winningOutcome = outcomes[0];
        log(`Selected winning outcome for ${market.title}: ${winningOutcome.name} (odds: ${winningOutcome.odds})`);

        await resolveMarket(market.id, market.title, winningOutcome.id, winningOutcome.name);
      } catch (error: any) {
        log(`Error processing market ${market.id}: ${error.message}`);
        // Continue with next market even if one fails
      }
    }

    log('Completed expired markets resolution process');
  } catch (error: any) {
    log(`Error in resolveExpiredMarkets: ${error.message}`);
  }
}

// Execute the main function
resolveExpiredMarkets()
  .then(() => {
    log('Script execution completed');
    process.exit(0);
  })
  .catch((error) => {
    log(`Script execution failed: ${error.message}`);
    process.exit(1);
  });