#!/usr/bin/env node

// Load environment variables from .env file
import { readFileSync } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

// Read .env file and set environment variables
try {
  const envFile = readFileSync(join(__dirname, '..', '.env'), 'utf8');
  const envLines = envFile.split('\n');
  
  envLines.forEach(line => {
    const [key, value] = line.split('=');
    if (key && value) {
      process.env[key.trim()] = value.trim();
    }
  });
} catch (error) {
  console.error('Error loading .env file:', error.message);
}

// Simple Bitcoin daily event creator without TypeScript complications
import { createClient } from '@supabase/supabase-js';

// Get environment variables
const supabaseUrl = process.env.VITE_SUPABASE_URL || process.env.SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY || process.env.SUPABASE_ANON_KEY;

if (!supabaseUrl || !supabaseKey) {
  console.error('Missing Supabase configuration');
  console.error('Available env vars:', Object.keys(process.env).filter(key => key.includes('SUPABASE')));
  process.exit(1);
}

const supabase = createClient(supabaseUrl, supabaseKey);

// Function to log with timestamp
const log = (message) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function createBitcoinDailyEvent() {
  try {
    // Get tomorrow's date
    const tomorrow = new Date();
    tomorrow.setDate(tomorrow.getDate() + 1);
    const date = tomorrow.toISOString().split('T')[0];
    
    // Format date for market title
    const monthDay = tomorrow.toLocaleDateString('en-US', { 
      month: 'long', 
      day: 'numeric',
      year: 'numeric'
    });
    
    const marketTitle = `Bitcoin up on ${monthDay}?`;
    const endTime = new Date(tomorrow);
    endTime.setHours(23, 59, 59, 999);

    log(`Creating Bitcoin daily event: ${marketTitle}`);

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

    if (marketError) {
      log(`Error creating market: ${marketError.message}`);
      throw marketError;
    }

    log(`Created market: ${market.id}`);

    // Create outcomes
    const { data: outcomes, error: outcomesError } = await supabase
      .from('outcomes')
      .insert([
        { market_id: market.id, name: 'Yes', odds: 0.40, status: 'active' },
        { market_id: market.id, name: 'No', odds: 0.60, status: 'active' }
      ])
      .select();

    if (outcomesError) {
      log(`Error creating outcomes: ${outcomesError.message}`);
      throw outcomesError;
    }

    log(`Created ${outcomes.length} outcomes`);

    // Initialize volumes
    const yesOutcome = outcomes.find(o => o.name === 'Yes');
    const noOutcome = outcomes.find(o => o.name === 'No');

    if (yesOutcome && noOutcome) {
      const { error: betsError } = await supabase
        .from('bets')
        .insert([
          {
            market_id: market.id,
            outcome_id: yesOutcome.id,
            amount: 1100000, // 40% of 2.75M
            shares: 1100000,
            entry_price: 1.0,
            status: 'active',
            transaction_hash: `initial_volume_btc_daily_${date}_yes_${Date.now()}`
          },
          {
            market_id: market.id,
            outcome_id: noOutcome.id,
            amount: 1650000, // 60% of 2.75M
            shares: 1650000,
            entry_price: 1.0,
            status: 'active',
            transaction_hash: `initial_volume_btc_daily_${date}_no_${Date.now()}`
          }
        ]);

      if (betsError) {
        log(`Error creating initial bets: ${betsError.message}`);
        throw betsError;
      }

      log('Initialized market volumes');
    }

    // Log creation in audit trail
    await supabase.from('automation_logs').insert({
      action: 'CREATE_DAILY_EVENT',
      status: 'success',
      market_id: market.id,
      metadata: {
        market_title: marketTitle,
        date,
        upOdds: 0.40,
        downOdds: 0.60,
        automation: false,
        manual_trigger: true
      }
    });

    log(`SUCCESS: Created Bitcoin daily event for ${monthDay}`);
    log(`Market ID: ${market.id}`);
    log(`Title: ${marketTitle}`);

    return { marketId: market.id, title: marketTitle };

  } catch (error) {
    log(`FAILED: ${error.message}`);
    throw error;
  }
}

// Execute the function
createBitcoinDailyEvent()
  .then((result) => {
    log(`Event creation completed: ${JSON.stringify(result)}`);
    process.exit(0);
  })
  .catch((error) => {
    log(`Event creation failed: ${error.message}`);
    process.exit(1);
  });