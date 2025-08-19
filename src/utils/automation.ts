/**
 * Automation utilities for daily Bitcoin Up/Down events
 * Handles automatic creation, resolution, and payout processing
 */

import { supabase } from './database';

const DEVELOPER_FEE_RATE = 0.04; // 4% developer fee
const DEVELOPER_WALLET_ID = 'A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ';

// Enhanced logging function
const logAutomationEvent = (event: string, data?: any) => {
  console.log(`[Automation] ${event}`, data ? JSON.stringify(data, null, 2) : '');
};

/**
 * Creates a new daily Bitcoin Up/Down event
 */
export const createDailyBitcoinEvent = async (
  date: string,
  upOdds: number = 0.40,
  downOdds: number = 0.60
): Promise<{ marketId: string; title: string }> => {
  try {
    logAutomationEvent('Creating daily Bitcoin event', { date, upOdds, downOdds });

    // Validate odds
    if (Math.abs(upOdds + downOdds - 1.0) > 0.001) {
      throw new Error('Odds must sum to 1.0');
    }

    // Format date for market title
    const eventDate = new Date(date);
    const monthDay = eventDate.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    });
    
    const marketTitle = `Bitcoin up on ${monthDay}?`;
    const endTime = new Date(eventDate);
    endTime.setHours(23, 59, 59, 999);

    // Check if market already exists
    const { data: existingMarket } = await supabase
      .from('markets')
      .select('id')
      .eq('title', marketTitle)
      .maybeSingle();

    if (existingMarket) {
      logAutomationEvent('Market already exists', { marketId: existingMarket.id });
      return { marketId: existingMarket.id, title: marketTitle };
    }

    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Create market
      const { data: market, error: marketError } = await supabase
        .from('markets')
        .insert({
          title: marketTitle,
          description: `Will Bitcoin price be higher at the end of ${monthDay} (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.`,
          category: 'crypto',
          start_time: new Date().toISOString(),
          end_time: endTime.toISOString(),
          status: 'active',
          volume: 2750000
        })
        .select()
        .single();

      if (marketError) throw marketError;

      const marketId = market.id;
      logAutomationEvent('Created market', { marketId, title: marketTitle });

      // Create outcomes
      const { data: outcomes, error: outcomesError } = await supabase
        .from('outcomes')
        .insert([
          { market_id: marketId, name: 'Yes', odds: upOdds, status: 'active' },
          { market_id: marketId, name: 'No', odds: downOdds, status: 'active' }
        ])
        .select();

      if (outcomesError) throw outcomesError;

      // Initialize market volumes
      const yesOutcome = outcomes.find(o => o.name === 'Yes');
      const noOutcome = outcomes.find(o => o.name === 'No');

      if (yesOutcome && noOutcome) {
        const yesVolume = Math.floor(2750000 * upOdds);
        const noVolume = Math.floor(2750000 * downOdds);

        const { error: betsError } = await supabase
          .from('bets')
          .insert([
            {
              market_id: marketId,
              outcome_id: yesOutcome.id,
              amount: yesVolume,
              shares: yesVolume,
              entry_price: 1.0,
              status: 'active',
              transaction_hash: `initial_volume_btc_daily_${date}_yes_${Date.now()}`
            },
            {
              market_id: marketId,
              outcome_id: noOutcome.id,
              amount: noVolume,
              shares: noVolume,
              entry_price: 1.0,
              status: 'active',
              transaction_hash: `initial_volume_btc_daily_${date}_no_${Date.now()}`
            }
          ]);

        if (betsError) throw betsError;
        logAutomationEvent('Initialized market volumes', { yesVolume, noVolume });
      }

      // Log creation in audit trail
      await supabase.from('audit_logs').insert({
        action: 'AUTO_CREATE_MARKET',
        entity_type: 'markets',
        entity_id: marketId,
        metadata: {
          market_title: marketTitle,
          date,
          upOdds,
          downOdds,
          creation_time: new Date().toISOString(),
          automation: true
        }
      });

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;

      logAutomationEvent('Successfully created daily Bitcoin event', { marketId, title: marketTitle });
      return { marketId, title: marketTitle };

    } catch (txError) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        logAutomationEvent('Error rolling back transaction', rollbackError);
      }
      throw txError;
    }
  } catch (error: any) {
    logAutomationEvent('Error creating daily Bitcoin event', error);
    throw error;
  }
};

/**
 * Resolves a daily Bitcoin Up/Down event based on price data
 */
export const resolveDailyBitcoinEvent = async (
  date: string
): Promise<{ marketId: string; result: string; payouts: number }> => {
  try {
    logAutomationEvent('Resolving daily Bitcoin event', { date });

    // Get price data from CoinGecko API
    const priceData = await getBitcoinPriceData(date);
    if (!priceData) {
      throw new Error('Failed to fetch Bitcoin price data');
    }

    const { startPrice, endPrice } = priceData;
    const result = endPrice > startPrice ? 'Yes' : 'No';
    
    logAutomationEvent('Price analysis', { 
      date, 
      startPrice, 
      endPrice, 
      result,
      change: endPrice - startPrice,
      changePercent: ((endPrice - startPrice) / startPrice * 100).toFixed(2)
    });

    // Format date for market title
    const eventDate = new Date(date);
    const monthDay = eventDate.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    });
    const marketTitle = `Bitcoin up on ${monthDay}?`;

    // Get market and outcome data
    const { data: market, error: marketError } = await supabase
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
      .single();

    if (marketError) throw marketError;
    if (!market) throw new Error(`Market not found: ${marketTitle}`);
    if (market.status === 'resolved') {
      logAutomationEvent('Market already resolved', { marketId: market.id });
      return { marketId: market.id, result, payouts: 0 };
    }

    const winningOutcome = market.outcomes.find(o => o.name === result);
    if (!winningOutcome) {
      throw new Error(`Outcome "${result}" not found for market`);
    }

    // Begin transaction for resolution
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Mark market as resolved
      const { error: updateMarketError } = await supabase
        .from('markets')
        .update({
          status: 'resolved',
          resolution_time: new Date().toISOString(),
          updated_at: new Date().toISOString()
        })
        .eq('id', market.id);

      if (updateMarketError) throw updateMarketError;

      // Update outcomes
      const { error: updateWinningError } = await supabase
        .from('outcomes')
        .update({ status: 'winner', updated_at: new Date().toISOString() })
        .eq('id', winningOutcome.id);

      if (updateWinningError) throw updateWinningError;

      const { error: updateLosingError } = await supabase
        .from('outcomes')
        .update({ status: 'loser', updated_at: new Date().toISOString() })
        .eq('market_id', market.id)
        .neq('id', winningOutcome.id);

      if (updateLosingError) throw updateLosingError;

      // Process winning bets and payouts
      const { data: winningBets, error: betsError } = await supabase
        .from('bets')
        .select('id, user_id, shares, amount')
        .eq('market_id', market.id)
        .eq('outcome_id', winningOutcome.id)
        .eq('status', 'active');

      if (betsError) throw betsError;

      let totalPayouts = 0;
      let totalDevFees = 0;

      if (winningBets && winningBets.length > 0) {
        logAutomationEvent(`Processing ${winningBets.length} winning bets`);

        // Calculate developer fees from original bet amounts
        const devFeeTransactions = [];
        const payoutTransactions = [];

        for (const bet of winningBets) {
          const devFee = bet.amount * DEVELOPER_FEE_RATE;
          const payout = bet.shares; // Each share is worth 1 USDC
          
          totalDevFees += devFee;
          totalPayouts += payout;

          // Create developer fee transaction
          devFeeTransactions.push({
            user_id: null, // System transaction
            type: 'developer_fee',
            amount: devFee,
            status: 'confirmed',
            signature: `dev_fee_btc_daily_${date}_${bet.id}_${Date.now()}`,
            metadata: {
              source_bet_id: bet.id,
              market_id: market.id,
              developer_wallet: DEVELOPER_WALLET_ID
            }
          });

          // Create payout transaction
          payoutTransactions.push({
            user_id: bet.user_id,
            type: 'payout',
            amount: payout,
            status: 'confirmed',
            signature: `payout_btc_daily_${date}_${bet.id}_${Date.now()}`
          });
        }

        // Insert developer fee transactions
        if (devFeeTransactions.length > 0) {
          const { error: devFeeError } = await supabase
            .from('transactions')
            .insert(devFeeTransactions);

          if (devFeeError) throw devFeeError;
          logAutomationEvent('Processed developer fees', { totalDevFees, count: devFeeTransactions.length });
        }

        // Insert payout transactions
        if (payoutTransactions.length > 0) {
          const { error: payoutError } = await supabase
            .from('transactions')
            .insert(payoutTransactions);

          if (payoutError) throw payoutError;
          logAutomationEvent('Created payout transactions', { totalPayouts, count: payoutTransactions.length });
        }

        // Update winning bets
        const { error: updateWinningBetsError } = await supabase
          .from('bets')
          .update({
            status: 'won',
            payout_amount: supabase.rpc('get_column', { column_name: 'shares' }),
            resolved_at: new Date().toISOString(),
            updated_at: new Date().toISOString()
          })
          .eq('market_id', market.id)
          .eq('outcome_id', winningOutcome.id)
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
        .eq('market_id', market.id)
        .neq('outcome_id', winningOutcome.id)
        .eq('status', 'active');

      if (updateLosingBetsError) throw updateLosingBetsError;

      // Update wallet balances for winners
      const { error: walletError } = await supabase.rpc('update_wallet_balances_for_payouts', {
        p_market_id: market.id
      });

      if (walletError) {
        logAutomationEvent('Warning: Failed to update wallet balances', walletError);
      }

      // Log resolution in audit trail
      await supabase.from('audit_logs').insert({
        action: 'AUTO_RESOLVE_MARKET',
        entity_type: 'markets',
        entity_id: market.id,
        metadata: {
          market_title: marketTitle,
          winning_outcome: result,
          start_price: startPrice,
          end_price: endPrice,
          price_change: endPrice - startPrice,
          price_change_percent: ((endPrice - startPrice) / startPrice * 100),
          total_payouts: totalPayouts,
          total_dev_fees: totalDevFees,
          resolution_source: 'CoinGecko API',
          resolution_time: new Date().toISOString(),
          automation: true
        }
      });

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;

      logAutomationEvent('Successfully resolved daily Bitcoin event', {
        marketId: market.id,
        result,
        totalPayouts,
        totalDevFees
      });

      return { marketId: market.id, result, payouts: totalPayouts };

    } catch (txError) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        logAutomationEvent('Error rolling back transaction', rollbackError);
      }
      throw txError;
    }
  } catch (error: any) {
    logAutomationEvent('Error resolving daily Bitcoin event', error);
    throw error;
  }
};

/**
 * Fetches Bitcoin price data for a specific date
 */
export const getBitcoinPriceData = async (date: string): Promise<{
  startPrice: number;
  endPrice: number;
} | null> => {
  try {
    logAutomationEvent('Fetching Bitcoin price data', { date });

    const eventDate = new Date(date);
    const startOfDay = new Date(eventDate);
    startOfDay.setUTCHours(0, 0, 0, 0);
    
    const endOfDay = new Date(eventDate);
    endOfDay.setUTCHours(23, 59, 59, 999);

    // Format date for CoinGecko API (DD-MM-YYYY)
    const apiDate = eventDate.toLocaleDateString('en-GB');

    // Get historical price for the specific date
    const historyResponse = await fetch(
      `https://api.coingecko.com/api/v3/coins/bitcoin/history?date=${apiDate}`
    );

    if (!historyResponse.ok) {
      throw new Error(`Failed to fetch historical price: ${historyResponse.status}`);
    }

    const historyData = await historyResponse.json();
    const startPrice = historyData?.market_data?.current_price?.usd;

    if (!startPrice) {
      throw new Error('Start price not found in API response');
    }

    // For end price, if it's today or future date, use current price
    // Otherwise, use the same historical price (this is a simplification)
    let endPrice = startPrice;
    
    const now = new Date();
    if (eventDate.toDateString() === now.toDateString()) {
      // If it's today, get current price
      const currentResponse = await fetch(
        'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd'
      );

      if (currentResponse.ok) {
        const currentData = await currentResponse.json();
        endPrice = currentData?.bitcoin?.usd || startPrice;
      }
    }

    logAutomationEvent('Fetched price data', { 
      date, 
      startPrice, 
      endPrice,
      change: endPrice - startPrice,
      changePercent: ((endPrice - startPrice) / startPrice * 100).toFixed(2)
    });

    return { startPrice, endPrice };
  } catch (error: any) {
    logAutomationEvent('Error fetching Bitcoin price data', error);
    return null;
  }
};

/**
 * Runs the daily automation process
 */
export const runDailyAutomation = async (): Promise<void> => {
  try {
    logAutomationEvent('Starting daily automation process');

    const now = new Date();
    const tomorrow = new Date(now.getTime() + 86400000).toISOString().split('T')[0];
    const yesterday = new Date(now.getTime() - 86400000).toISOString().split('T')[0];

    // Check if it's time to create tomorrow's event (12:02 AM EST)
    const estHour = (now.getUTCHours() - 5 + 24) % 24; // Convert UTC to EST
    const estMinute = now.getUTCMinutes();

    logAutomationEvent('Checking automation schedule', {
      utcTime: now.toISOString(),
      estHour,
      estMinute,
      shouldCreateEvent: estHour === 0 && estMinute >= 2 && estMinute <= 5,
      shouldResolveEvent: estHour === 0 && estMinute >= 5 && estMinute <= 8
    });

    // Always try to create tomorrow's event if it doesn't exist
    const tomorrowDate = new Date(tomorrow);
    const tomorrowTitle = `Bitcoin up on ${tomorrowDate.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    })}?`;

    // Check if tomorrow's event exists
    const { data: tomorrowMarket } = await supabase
      .from('markets')
      .select('id')
      .eq('title', tomorrowTitle)
      .maybeSingle();

    if (!tomorrowMarket) {
      logAutomationEvent('Tomorrow\'s event missing, creating now', { date: tomorrow });
      try {
        const result = await createDailyBitcoinEvent(tomorrow, 0.40, 0.60);
        logAutomationEvent('Successfully created tomorrow\'s event', result);
        
        // Trigger home page refresh
        if (typeof window !== 'undefined') {
          window.dispatchEvent(new CustomEvent('market-created', { 
            detail: { marketId: result.marketId, title: result.title } 
          }));
        }
      } catch (createError) {
        logAutomationEvent('Error creating tomorrow\'s event', createError);
      }
    }
    
    if (estHour === 0 && estMinute >= 2 && estMinute <= 5) {
      logAutomationEvent('Creating tomorrow\'s Bitcoin event', { date: tomorrow });
      
      try {
        const result = await createDailyBitcoinEvent(tomorrow, 0.40, 0.60);
        logAutomationEvent('Successfully created tomorrow\'s event');
        return; // Exit after successful creation
      } catch (createError) {
        logAutomationEvent('Error creating tomorrow\'s event', createError);
      }
    }

    // Check if it's time to resolve yesterday's event (12:05 AM EST)
    if (estHour === 0 && estMinute >= 5 && estMinute <= 8) {
      logAutomationEvent('Resolving yesterday\'s Bitcoin event', { date: yesterday });
      
      try {
        const resolution = await resolveDailyBitcoinEvent(yesterday);
        logAutomationEvent('Successfully resolved yesterday\'s event', resolution);
      } catch (resolveError) {
        logAutomationEvent('Error resolving yesterday\'s event', resolveError);
      }
    }

    logAutomationEvent('Daily automation process completed');
  } catch (error: any) {
    logAutomationEvent('Error in daily automation process', error);
    throw error;
  }
};

/**
 * Processes developer fees for resolved markets
 */
export const processDeveloperFees = async (marketId: string): Promise<number> => {
  try {
    logAutomationEvent('Processing developer fees', { marketId });

    // Get all bets for this market
    const { data: allBets, error: betsError } = await supabase
      .from('bets')
      .select('id, amount, status')
      .eq('market_id', marketId);

    if (betsError) throw betsError;

    if (!allBets || allBets.length === 0) {
      logAutomationEvent('No bets found for market', { marketId });
      return 0;
    }

    // Calculate total developer fees
    const totalBetAmount = allBets.reduce((sum, bet) => sum + bet.amount, 0);
    const totalDevFees = totalBetAmount * DEVELOPER_FEE_RATE;

    // Create developer fee transaction
    const { error: devFeeError } = await supabase
      .from('transactions')
      .insert({
        user_id: null, // System transaction
        type: 'developer_fee',
        amount: totalDevFees,
        status: 'confirmed',
        signature: `dev_fee_market_${marketId}_${Date.now()}`,
        metadata: {
          market_id: marketId,
          total_bet_amount: totalBetAmount,
          fee_rate: DEVELOPER_FEE_RATE,
          developer_wallet: DEVELOPER_WALLET_ID,
          bet_count: allBets.length
        }
      });

    if (devFeeError) throw devFeeError;

    logAutomationEvent('Processed developer fees', {
      marketId,
      totalBetAmount,
      totalDevFees,
      feeRate: DEVELOPER_FEE_RATE,
      betCount: allBets.length
    });

    return totalDevFees;
  } catch (error: any) {
    logAutomationEvent('Error processing developer fees', error);
    throw error;
  }
};

/**
 * Gets the current automation status
 */
export const getAutomationStatus = async (): Promise<{
  isRunning: boolean;
  lastRun: string | null;
  nextRun: string | null;
  todayEventExists: boolean;
  tomorrowEventExists: boolean;
}> => {
  try {
    const now = new Date();
    const today = now.toISOString().split('T')[0];
    const tomorrow = new Date(now.getTime() + 86400000).toISOString().split('T')[0];

    // Check if today's event exists
    const todayDate = new Date(today);
    const todayTitle = `Bitcoin up on ${todayDate.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    })}?`;

    const { data: todayMarket } = await supabase
      .from('markets')
      .select('id')
      .eq('title', todayTitle)
      .maybeSingle();

    // Check if tomorrow's event exists
    const tomorrowDate = new Date(tomorrow);
    const tomorrowTitle = `Bitcoin up on ${tomorrowDate.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    })}?`;

    const { data: tomorrowMarket } = await supabase
      .from('markets')
      .select('id')
      .eq('title', tomorrowTitle)
      .maybeSingle();

    // Get last automation run from audit logs
    const { data: lastRun } = await supabase
      .from('audit_logs')
      .select('created_at')
      .eq('action', 'AUTO_CREATE_MARKET')
      .order('created_at', { ascending: false })
      .limit(1)
      .maybeSingle();

    // Calculate next run time (12:02 AM EST tomorrow)
    const nextRun = new Date();
    nextRun.setDate(nextRun.getDate() + 1);
    nextRun.setUTCHours(5, 2, 0, 0); // 12:02 AM EST = 5:02 AM UTC

    return {
      isRunning: false, // This would be true if automation is actively running
      lastRun: lastRun?.created_at || null,
      nextRun: nextRun.toISOString(),
      todayEventExists: !!todayMarket,
      tomorrowEventExists: !!tomorrowMarket
    };
  } catch (error: any) {
    logAutomationEvent('Error getting automation status', error);
    throw error;
  }
};