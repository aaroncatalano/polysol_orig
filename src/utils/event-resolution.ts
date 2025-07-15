/**
 * Event Resolution Utilities
 * 
 * This module provides functions for resolving markets and processing payouts.
 */

import { supabase } from './database';
import { logAuditEvent } from './database';

const logResolutionEvent = (event: string, data?: any) => {
  console.log(`[EventResolution] ${event}`, data ? JSON.stringify(data, null, 2) : '');
};

/**
 * Resolves a market by its ID and processes payouts
 * @param marketId The ID of the market to resolve
 * @param winningOutcomeId The ID of the winning outcome
 * @param adminId Optional admin user ID for audit logging
 * @param resolutionSource Source of resolution information
 */
export const resolveMarket = async (
  marketId: string,
  winningOutcomeId: string,
  adminId?: string,
  resolutionSource?: string
): Promise<void> => {
  try {
    logResolutionEvent('Starting market resolution', { 
      marketId, 
      winningOutcomeId,
      adminId,
      resolutionSource
    });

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
        // Create payout transactions
        const payoutData = winningBets.map(bet => ({
          user_id: bet.user_id,
          type: 'payout',
          amount: bet.shares,
          status: 'confirmed',
          signature: `payout_${marketId}_${bet.id}_${Date.now()}`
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
        logResolutionEvent('Warning: Failed to update wallet balances', walletError);
        // Continue with resolution even if wallet update fails
      }

      // Log audit event
      if (adminId) {
        await logAuditEvent(adminId, 'RESOLVE_MARKET', 'markets', marketId, {
          winningOutcomeId,
          resolutionSource,
          timestamp: new Date().toISOString()
        });
      }

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;

      logResolutionEvent('Market resolved successfully');
    } catch (txError) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        logResolutionEvent('Error rolling back transaction', rollbackError);
      }
      throw txError;
    }
  } catch (error) {
    logResolutionEvent('Error resolving market', error);
    throw error;
  }
};

/**
 * Resolves a market by its title and processes payouts
 * @param marketTitle The title of the market to resolve
 * @param winningOutcomeName The name of the winning outcome
 * @param adminId Optional admin user ID for audit logging
 * @param resolutionSource Source of resolution information
 */
export const resolveMarketByTitle = async (
  marketTitle: string,
  winningOutcomeName: string,
  adminId?: string,
  resolutionSource?: string
): Promise<void> => {
  try {
    logResolutionEvent('Starting market resolution by title', { 
      marketTitle, 
      winningOutcomeName,
      adminId,
      resolutionSource
    });

    // Get market and outcome IDs
    const { data, error } = await supabase
      .rpc('get_market_and_outcome_ids', {
        p_market_title: marketTitle,
        p_outcome_name: winningOutcomeName
      });

    if (error) throw error;
    if (!data || !data.market_id || !data.outcome_id) {
      throw new Error(`Market "${marketTitle}" or outcome "${winningOutcomeName}" not found`);
    }

    // Resolve the market
    await resolveMarket(
      data.market_id,
      data.outcome_id,
      adminId,
      resolutionSource
    );

    logResolutionEvent('Market resolved successfully by title');
  } catch (error) {
    logResolutionEvent('Error resolving market by title', error);
    throw error;
  }
};

/**
 * Checks for markets that need to be resolved and processes them
 */
export const checkMarketsForResolution = async (): Promise<void> => {
  try {
    logResolutionEvent('Checking for markets to resolve');

    const bufferTime = 20 * 60 * 1000; // 20 minutes
    const cutoffTime = new Date(Date.now() - bufferTime).toISOString();

    const { data: marketsToResolve, error: marketsError } = await supabase
      .from('markets')
      .select('id, title, end_time')
      .eq('status', 'active')
      .lt('end_time', cutoffTime);

    if (marketsError) throw marketsError;
    if (!marketsToResolve || marketsToResolve.length === 0) {
      logResolutionEvent('No markets need resolution');
      return;
    }

    logResolutionEvent(`Found ${marketsToResolve.length} markets to resolve`);

    for (const market of marketsToResolve) {
      try {
        // In a real system, this would use oracle data to determine the winner
        // For this example, we'll just get the first outcome
        const { data: outcomes, error: outcomesError } = await supabase
          .from('outcomes')
          .select('id, name')
          .eq('market_id', market.id)
          .order('odds', { ascending: false })
          .limit(1);

        if (outcomesError || !outcomes || outcomes.length === 0) {
          logResolutionEvent(`Skipping market ${market.id} - no outcomes found`);
          continue;
        }

        logResolutionEvent(`Auto-resolving market: ${market.title} with outcome: ${outcomes[0].name}`);

        await resolveMarket(
          market.id,
          outcomes[0].id,
          undefined,
          'Automated resolution based on end time'
        );

        logResolutionEvent(`Successfully resolved market: ${market.title}`);
      } catch (error) {
        logResolutionEvent(`Error resolving market ${market.id}`, error);
        // Continue with next market even if one fails
      }
    }
  } catch (error) {
    logResolutionEvent('Error checking markets for resolution', error);
    throw error;
  }
};

/**
 * Manually resolves a market and processes payouts
 * @param marketId The ID of the market to resolve
 * @param winningOutcomeId The ID of the winning outcome
 * @param adminId Admin user ID for audit logging
 * @param resolutionSource Source of resolution information
 */
export const manuallyResolveMarket = async (
  marketId: string,
  winningOutcomeId: string,
  adminId: string,
  resolutionSource: string
): Promise<void> => {
  try {
    logResolutionEvent('Manual market resolution initiated', { 
      marketId, 
      winningOutcomeId,
      adminId,
      resolutionSource
    });

    // Verify the market is eligible for resolution
    const { data: market, error: marketError } = await supabase
      .from('markets')
      .select('status, end_time, title')
      .eq('id', marketId)
      .single();

    if (marketError) {
      throw new Error(`Failed to fetch market: ${marketError.message}`);
    }

    // Check if market is already resolved
    if (market.status === 'resolved') {
      throw new Error('This market has already been resolved');
    }

    // Resolve the market
    await resolveMarket(marketId, winningOutcomeId, adminId, resolutionSource);

    logResolutionEvent('Manual market resolution completed successfully', { 
      marketId, 
      marketTitle: market.title,
      winningOutcomeId 
    });
  } catch (error: any) {
    logResolutionEvent('Error in manual market resolution', error);
    throw error;
  }
};