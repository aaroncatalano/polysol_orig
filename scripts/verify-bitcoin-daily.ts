import { supabase } from '../src/utils/database';
import { parseArgs } from 'node:util';

/**
 * Script to verify a Bitcoin daily market
 * This script checks if a Bitcoin Up/Down market for a specific date exists and is properly configured
 */

// Parse command line arguments
const options = {
  date: { type: 'string' }
};

const { values } = parseArgs({ options, strict: false });

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function verifyBitcoinDailyMarket() {
  try {
    // Get date from command line or use today
    const dateStr = values.date || new Date().toISOString().split('T')[0];
    const date = new Date(dateStr);
    
    // Format date for market title
    const monthDay = date.toLocaleDateString('en-US', { month: 'long', day: 'numeric' });
    const marketTitle = `Bitcoin up on ${monthDay} 2025?`;
    
    log(`Verifying Bitcoin daily market: ${marketTitle}`);

    // Check if market exists
    const { data: market, error: marketError } = await supabase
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
      .maybeSingle();
      
    if (marketError) throw marketError;
    
    if (!market) {
      log(`Market not found: ${marketTitle}`);
      console.log("VERIFICATION_FAILED: Market not found");
      return false;
    }
    
    log(`Found market with ID: ${market.id}`);
    
    // Check if market is active
    if (market.status !== 'active') {
      log(`Market is not active. Current status: ${market.status}`);
      console.log("VERIFICATION_FAILED: Market is not active");
      return false;
    }
    
    // Check if outcomes exist
    if (!market.outcomes || market.outcomes.length < 2) {
      log(`Market has insufficient outcomes: ${market.outcomes?.length || 0}`);
      console.log("VERIFICATION_FAILED: Insufficient outcomes");
      return false;
    }
    
    // Check if Yes/No outcomes exist
    const yesOutcome = market.outcomes.find(o => o.name === 'Yes');
    const noOutcome = market.outcomes.find(o => o.name === 'No');
    
    if (!yesOutcome || !noOutcome) {
      log(`Market is missing Yes/No outcomes. Found: ${market.outcomes.map(o => o.name).join(', ')}`);
      console.log("VERIFICATION_FAILED: Missing Yes/No outcomes");
      return false;
    }
    
    // Check if outcomes are active
    if (yesOutcome.status !== 'active' || noOutcome.status !== 'active') {
      log(`Outcomes are not active. Yes: ${yesOutcome.status}, No: ${noOutcome.status}`);
      console.log("VERIFICATION_FAILED: Outcomes not active");
      return false;
    }
    
    // Check if odds sum to 1.0
    const oddsSum = market.outcomes.reduce((sum, o) => sum + o.odds, 0);
    if (Math.abs(oddsSum - 1.0) > 0.001) {
      log(`Odds do not sum to 1.0. Sum: ${oddsSum}`);
      console.log("VERIFICATION_FAILED: Odds do not sum to 1.0");
      return false;
    }
    
    // Check if bets exist
    const { count: betCount, error: countError } = await supabase
      .from('bets')
      .select('*', { count: 'exact', head: true })
      .eq('market_id', market.id);
      
    if (countError) throw countError;
    
    if (betCount === 0) {
      log(`Market has no bets`);
      console.log("VERIFICATION_FAILED: No bets found");
      return false;
    }
    
    // All checks passed
    log(`Market verification successful: ${marketTitle}`);
    log(`Status: ${market.status}, Volume: ${market.volume}`);
    log(`Outcomes: ${market.outcomes.map(o => `${o.name} (${o.odds})`).join(', ')}`);
    log(`Bet count: ${betCount}`);
    
    console.log("VERIFICATION_SUCCESS");
    return true;
  } catch (error: any) {
    log(`Error verifying Bitcoin daily market: ${error.message}`);
    console.log(`VERIFICATION_ERROR: ${error.message}`);
    return false;
  }
}

// Execute the main function
verifyBitcoinDailyMarket()
  .then((success) => {
    process.exit(success ? 0 : 1);
  })
  .catch((error) => {
    log(`Script execution failed: ${error.message}`);
    process.exit(1);
  });