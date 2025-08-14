#!/usr/bin/env node

import { createClient } from '@supabase/supabase-js';

/**
 * Automation Manager Script
 * Handles manual execution of automation tasks for testing and maintenance
 */

// Get environment variables
const supabaseUrl = process.env.VITE_SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY;

if (!supabaseUrl || !supabaseKey) {
  console.error('Missing Supabase configuration');
  process.exit(1);
}

// Create Supabase client
const supabase = createClient(supabaseUrl, supabaseKey);

// Parse command line arguments manually
const args = process.argv.slice(2);
const getArg = (name: string): string | undefined => {
  const index = args.findIndex(arg => arg === `--${name}`);
  return index !== -1 && index + 1 < args.length ? args[index + 1] : undefined;
};

const hasFlag = (name: string): boolean => {
  return args.includes(`--${name}`);
};

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

// Function to get Bitcoin price data
async function getBitcoinPriceData(date: string): Promise<{
  startPrice: number;
  endPrice: number;
} | null> {
  try {
    log(`Fetching Bitcoin price data for ${date}`);

    const eventDate = new Date(date);
    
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

    log(`Price data: Start=${startPrice}, End=${endPrice}`);
    return { startPrice, endPrice };
  } catch (error: any) {
    log(`Error fetching Bitcoin price data: ${error.message}`);
    return null;
  }
}

// Function to create a daily Bitcoin event
async function createDailyBitcoinEvent(
  date: string,
  upOdds: number = 0.40,
  downOdds: number = 0.60
): Promise<{ marketId: string; title: string }> {
  try {
    log(`Creating daily Bitcoin event for ${date}`);
    log(`Odds: Up=${upOdds}, Down=${downOdds}`);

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
      log(`Market already exists: ${existingMarket.id}`);
      return { marketId: existingMarket.id, title: marketTitle };
    }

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
    log(`Created market: ${marketId}`);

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
      log(`Initialized volumes: Yes=${yesVolume}, No=${noVolume}`);
    }

    // Log creation
    await supabase.from('automation_logs').insert({
      action: 'CREATE_DAILY_EVENT',
      status: 'success',
      market_id: marketId,
      metadata: {
        market_title: marketTitle,
        date,
        upOdds,
        downOdds,
        automation: true
      }
    });

    log(`Successfully created daily Bitcoin event: ${marketTitle}`);
    return { marketId, title: marketTitle };

  } catch (error: any) {
    log(`Error creating daily Bitcoin event: ${error.message}`);
    
    // Log error
    await supabase.from('automation_logs').insert({
      action: 'CREATE_DAILY_EVENT',
      status: 'error',
      error_message: error.message,
      metadata: { date, upOdds, downOdds }
    });
    
    throw error;
  }
}

// Function to resolve a daily Bitcoin event
async function resolveDailyBitcoinEvent(date: string): Promise<{
  marketId: string;
  result: string;
  payouts: number;
}> {
  try {
    log(`Resolving daily Bitcoin event for ${date}`);

    // Get price data
    const priceData = await getBitcoinPriceData(date);
    if (!priceData) {
      throw new Error('Failed to fetch Bitcoin price data');
    }

    const { startPrice, endPrice } = priceData;
    const result = endPrice > startPrice ? 'Yes' : 'No';
    
    log(`Price analysis: ${startPrice} → ${endPrice} = ${result}`);

    // Format date for market title
    const eventDate = new Date(date);
    const monthDay = eventDate.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    });
    const marketTitle = `Bitcoin up on ${monthDay}?`;

    // Get market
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
      log('Market already resolved');
      return { marketId: market.id, result, payouts: 0 };
    }

    const winningOutcome = market.outcomes.find(o => o.name === result);
    if (!winningOutcome) {
      throw new Error(`Outcome "${result}" not found`);
    }

    // Mark market as resolved
    await supabase
      .from('markets')
      .update({
        status: 'resolved',
        resolution_time: new Date().toISOString()
      })
      .eq('id', market.id);

    // Update outcomes
    await supabase
      .from('outcomes')
      .update({ status: 'winner' })
      .eq('id', winningOutcome.id);

    await supabase
      .from('outcomes')
      .update({ status: 'loser' })
      .eq('market_id', market.id)
      .neq('id', winningOutcome.id);

    // Process winning bets
    const { data: winningBets } = await supabase
      .from('bets')
      .select('id, user_id, shares, amount')
      .eq('market_id', market.id)
      .eq('outcome_id', winningOutcome.id)
      .eq('status', 'active');

    let totalPayouts = 0;
    let totalDevFees = 0;

    if (winningBets && winningBets.length > 0) {
      const payoutTransactions = [];
      const devFeeTransactions = [];

      for (const bet of winningBets) {
        const devFee = bet.amount * 0.04; // 4% developer fee
        const payout = bet.shares;
        
        totalDevFees += devFee;
        totalPayouts += payout;

        // Developer fee transaction
        devFeeTransactions.push({
          user_id: null,
          type: 'developer_fee',
          amount: devFee,
          status: 'confirmed',
          signature: `dev_fee_btc_daily_${date}_${bet.id}_${Date.now()}`
        });

        // Payout transaction
        payoutTransactions.push({
          user_id: bet.user_id,
          type: 'payout',
          amount: payout,
          status: 'confirmed',
          signature: `payout_btc_daily_${date}_${bet.id}_${Date.now()}`
        });
      }

      // Insert transactions
      if (devFeeTransactions.length > 0) {
        await supabase.from('transactions').insert(devFeeTransactions);
      }
      if (payoutTransactions.length > 0) {
        await supabase.from('transactions').insert(payoutTransactions);
      }

      // Update winning bets
      await supabase
        .from('bets')
        .update({
          status: 'won',
          payout_amount: supabase.rpc('get_column', { column_name: 'shares' }),
          resolved_at: new Date().toISOString()
        })
        .eq('market_id', market.id)
        .eq('outcome_id', winningOutcome.id)
        .eq('status', 'active');
    }

    // Update losing bets
    await supabase
      .from('bets')
      .update({
        status: 'lost',
        resolved_at: new Date().toISOString()
      })
      .eq('market_id', market.id)
      .neq('outcome_id', winningOutcome.id)
      .eq('status', 'active');

    // Log resolution
    await supabase.from('automation_logs').insert({
      action: 'RESOLVE_DAILY_EVENT',
      status: 'success',
      market_id: market.id,
      metadata: {
        market_title: marketTitle,
        winning_outcome: result,
        start_price: startPrice,
        end_price: endPrice,
        total_payouts: totalPayouts,
        total_dev_fees: totalDevFees,
        automation: true
      }
    });

    log(`Successfully resolved: ${marketTitle} - Winner: ${result}`);
    log(`Payouts: $${totalPayouts}, Dev Fees: $${totalDevFees}`);
    
    return { marketId: market.id, result, payouts: totalPayouts };

  } catch (error: any) {
    log(`Error resolving daily Bitcoin event: ${error.message}`);
    
    // Log error
    await supabase.from('automation_logs').insert({
      action: 'RESOLVE_DAILY_EVENT',
      status: 'error',
      error_message: error.message,
      metadata: { date }
    });
    
    throw error;
  }
}

// Function to check automation status
async function checkStatus() {
  try {
    log('Checking automation status...');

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
      .select('id, status, volume')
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
      .select('id, status, volume')
      .eq('title', tomorrowTitle)
      .maybeSingle();

    // Get recent automation logs
    const { data: logs } = await supabase
      .from('automation_logs')
      .select('*')
      .order('execution_time', { ascending: false })
      .limit(5);

    // Get system stats
    const { count: totalMarkets } = await supabase
      .from('markets')
      .select('*', { count: 'exact', head: true });

    const { count: totalUsers } = await supabase
      .from('users')
      .select('*', { count: 'exact', head: true });

    log('=== AUTOMATION STATUS ===');
    log(`Current Date: ${today}`);
    log(`Today's Event (${todayTitle}):`);
    log(`  - Exists: ${!!todayMarket}`);
    log(`  - Status: ${todayMarket?.status || 'N/A'}`);
    log(`  - Volume: $${todayMarket?.volume?.toLocaleString() || '0'}`);
    
    log(`Tomorrow's Event (${tomorrowTitle}):`);
    log(`  - Exists: ${!!tomorrowMarket}`);
    log(`  - Status: ${tomorrowMarket?.status || 'N/A'}`);
    log(`  - Volume: $${tomorrowMarket?.volume?.toLocaleString() || '0'}`);

    log(`System Stats:`);
    log(`  - Total Markets: ${totalMarkets || 0}`);
    log(`  - Total Users: ${totalUsers || 0}`);

    if (logs && logs.length > 0) {
      log('Recent Automation Logs:');
      logs.forEach(logEntry => {
        const time = new Date(logEntry.execution_time || logEntry.created_at).toLocaleString();
        log(`  - ${logEntry.action}: ${logEntry.status} (${time})`);
        if (logEntry.error_message) {
          log(`    Error: ${logEntry.error_message}`);
        }
      });
    }

    return {
      todayEventExists: !!todayMarket,
      tomorrowEventExists: !!tomorrowMarket,
      totalMarkets: totalMarkets || 0,
      totalUsers: totalUsers || 0
    };
  } catch (error: any) {
    log(`Error checking status: ${error.message}`);
    throw error;
  }
}

// Function to create event
async function createEvent() {
  try {
    const date = getArg('date') || new Date(Date.now() + 86400000).toISOString().split('T')[0];
    const upOdds = parseFloat(getArg('up-odds') || '0.40');
    const downOdds = parseFloat(getArg('down-odds') || '0.60');

    const result = await createDailyBitcoinEvent(date, upOdds, downOdds);
    
    log(`SUCCESS: Created event "${result.title}"`);
    log(`Market ID: ${result.marketId}`);
    
    return result;
  } catch (error: any) {
    log(`FAILED: ${error.message}`);
    throw error;
  }
}

// Function to resolve event
async function resolveEvent() {
  try {
    const date = getArg('date') || new Date(Date.now() - 86400000).toISOString().split('T')[0];

    const result = await resolveDailyBitcoinEvent(date);
    
    log(`SUCCESS: Resolved event`);
    log(`Market ID: ${result.marketId}`);
    log(`Result: ${result.result}`);
    log(`Total Payouts: $${result.payouts}`);
    
    return result;
  } catch (error: any) {
    log(`FAILED: ${error.message}`);
    throw error;
  }
}

// Main execution
async function main() {
  try {
    const action = getArg('action');

    if (!action) {
      console.log('Bitcoin Daily Automation Manager');
      console.log('');
      console.log('Usage: npm run automation-manager -- --action <action> [options]');
      console.log('');
      console.log('Actions:');
      console.log('  create     Create a new daily Bitcoin event');
      console.log('  resolve    Resolve a daily Bitcoin event');
      console.log('  status     Check automation status');
      console.log('');
      console.log('Options:');
      console.log('  --date YYYY-MM-DD    Specific date (default: tomorrow for create, yesterday for resolve)');
      console.log('  --up-odds 0.XX       Up odds (default: 0.40)');
      console.log('  --down-odds 0.XX     Down odds (default: 0.60)');
      console.log('');
      console.log('Examples:');
      console.log('  npm run create-daily-bitcoin');
      console.log('  npm run resolve-daily-bitcoin');
      console.log('  npm run automation-status');
      console.log('  npm run automation-manager -- --action create --date 2025-01-16 --up-odds 0.45 --down-odds 0.55');
      process.exit(0);
    }

    switch (action) {
      case 'create':
        await createEvent();
        break;
      case 'resolve':
        await resolveEvent();
        break;
      case 'status':
        await checkStatus();
        break;
      default:
        throw new Error(`Unknown action: ${action}`);
    }

    log('Script execution completed successfully');
    process.exit(0);
  } catch (error: any) {
    log(`Script execution failed: ${error.message}`);
    process.exit(1);
  }
}

// Execute main function
main();