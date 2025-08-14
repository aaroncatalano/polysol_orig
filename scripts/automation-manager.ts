import { supabase } from '../src/utils/database';
import { createDailyBitcoinEvent, resolveDailyBitcoinEvent, getBitcoinPriceData } from '../src/utils/automation';
import { parseArgs } from 'node:util';

/**
 * Automation Manager Script
 * Handles manual execution of automation tasks for testing and maintenance
 */

// Parse command line arguments
const options = {
  action: { type: 'string' },
  date: { type: 'string' },
  'up-odds': { type: 'string' },
  'down-odds': { type: 'string' },
  force: { type: 'boolean' }
};

const { values } = parseArgs({ options, strict: false });

// Function to log with timestamp
const log = (message: string) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
};

async function createEvent() {
  try {
    const date = values.date || new Date(Date.now() + 86400000).toISOString().split('T')[0];
    const upOdds = parseFloat(values['up-odds'] || '0.40');
    const downOdds = parseFloat(values['down-odds'] || '0.60');

    log(`Creating Bitcoin daily event for ${date}`);
    log(`Odds: Up=${upOdds}, Down=${downOdds}`);

    const result = await createDailyBitcoinEvent(date, upOdds, downOdds);
    
    log(`Successfully created event: ${result.title}`);
    log(`Market ID: ${result.marketId}`);
    
    return result;
  } catch (error: any) {
    log(`Error creating event: ${error.message}`);
    throw error;
  }
}

async function resolveEvent() {
  try {
    const date = values.date || new Date(Date.now() - 86400000).toISOString().split('T')[0];

    log(`Resolving Bitcoin daily event for ${date}`);

    // Get price data first
    const priceData = await getBitcoinPriceData(date);
    if (!priceData) {
      throw new Error('Failed to fetch price data');
    }

    log(`Price data: ${priceData.startPrice} → ${priceData.endPrice}`);
    log(`Result: ${priceData.endPrice > priceData.startPrice ? 'Up' : 'Down'}`);

    const result = await resolveDailyBitcoinEvent(date);
    
    log(`Successfully resolved event`);
    log(`Market ID: ${result.marketId}`);
    log(`Result: ${result.result}`);
    log(`Total Payouts: $${result.payouts}`);
    
    return result;
  } catch (error: any) {
    log(`Error resolving event: ${error.message}`);
    throw error;
  }
}

async function checkStatus() {
  try {
    log('Checking automation status...');

    const { data: status, error } = await supabase.rpc('get_automation_status');
    if (error) throw error;

    log('Automation Status:');
    log(`- Today's event exists: ${status.today_event_exists}`);
    log(`- Tomorrow's event exists: ${status.tomorrow_event_exists}`);
    log(`- Last run: ${status.last_run || 'Never'}`);
    log(`- Current date: ${status.current_date}`);

    // Get recent automation logs
    const { data: logs, error: logsError } = await supabase
      .from('automation_logs')
      .select('*')
      .order('execution_time', { ascending: false })
      .limit(10);

    if (logsError) throw logsError;

    if (logs && logs.length > 0) {
      log('\nRecent Automation Logs:');
      logs.forEach(logEntry => {
        log(`- ${logEntry.action}: ${logEntry.status} (${new Date(logEntry.execution_time).toLocaleString()})`);
      });
    }

    return status;
  } catch (error: any) {
    log(`Error checking status: ${error.message}`);
    throw error;
  }
}

async function testPriceData() {
  try {
    const date = values.date || new Date(Date.now() - 86400000).toISOString().split('T')[0];
    
    log(`Testing price data fetch for ${date}`);

    const priceData = await getBitcoinPriceData(date);
    
    if (priceData) {
      log(`Price data retrieved successfully:`);
      log(`- Start price: $${priceData.startPrice.toLocaleString()}`);
      log(`- End price: $${priceData.endPrice.toLocaleString()}`);
      log(`- Change: $${(priceData.endPrice - priceData.startPrice).toLocaleString()}`);
      log(`- Percentage: ${((priceData.endPrice - priceData.startPrice) / priceData.startPrice * 100).toFixed(2)}%`);
      log(`- Result: ${priceData.endPrice > priceData.startPrice ? 'Up' : 'Down'}`);
    } else {
      log('Failed to retrieve price data');
    }

    return priceData;
  } catch (error: any) {
    log(`Error testing price data: ${error.message}`);
    throw error;
  }
}

// Main execution
async function main() {
  try {
    const action = values.action;

    if (!action) {
      console.log('Usage: npm run automation-manager -- --action <action> [options]');
      console.log('');
      console.log('Actions:');
      console.log('  create     Create a new daily Bitcoin event');
      console.log('  resolve    Resolve a daily Bitcoin event');
      console.log('  status     Check automation status');
      console.log('  test-price Test price data fetching');
      console.log('');
      console.log('Options:');
      console.log('  --date YYYY-MM-DD    Specific date (default: tomorrow for create, yesterday for resolve)');
      console.log('  --up-odds 0.XX       Up odds (default: 0.40)');
      console.log('  --down-odds 0.XX     Down odds (default: 0.60)');
      console.log('  --force              Force action even if conditions not met');
      console.log('');
      console.log('Examples:');
      console.log('  npm run automation-manager -- --action create');
      console.log('  npm run automation-manager -- --action resolve --date 2025-01-15');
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
      case 'test-price':
        await testPriceData();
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