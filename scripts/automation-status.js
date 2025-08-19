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

// Simple automation status checker without TypeScript complications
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

async function checkAutomationStatus() {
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
  } catch (error) {
    log(`Error checking status: ${error.message}`);
    throw error;
  }
}

// Execute the function
checkAutomationStatus()
  .then((status) => {
    log('Status check completed successfully');
    process.exit(0);
  })
  .catch((error) => {
    log(`Status check failed: ${error.message}`);
    process.exit(1);
  });