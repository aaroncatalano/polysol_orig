import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import './polyfills';
import App from './App.tsx';
import './index.css';
import { supabase, initializeDatabase } from './utils/database.ts';
import { startAutomationScheduler } from './utils/scheduler.ts';
import { runDailyAutomation } from './utils/automation.ts';

// Initialize application
async function initApp() {
  console.log('[Main] Initializing application...');
  console.log('[Main] Environment:', import.meta.env.MODE);
  
  // Try to initialize database but continue even if it fails
  try {
    const connected = await initializeDatabase();
    if (connected) {
      console.log('[Main] Database connection established');
      
      // Test the connection
      const { data, error } = await supabase.from('markets').select('count');
      if (error) {
        console.warn('[Main] Database query test failed:', error.message);
      } else {
        console.log('[Main] Database query test successful', data);
      }
    } else {
      console.warn('[Main] Database connection failed, continuing in offline mode');
    }
  } catch (err) {
    console.error('[Main] Database initialization error:', err instanceof Error ? err.message : 'Unknown error occurred');
    console.warn('[Main] Continuing in offline mode');
  }

  // Add offline mode detection
  const handleOnline = () => console.log('[Main] Application is online');
  const handleOffline = () => console.log('[Main] Application is offline, switching to local data');
  
  window.addEventListener('online', handleOnline);
  window.addEventListener('offline', handleOffline);

  // Start automation scheduler
  try {
    startAutomationScheduler();
    console.log('[Main] Automation scheduler started');
    
    // Run initial automation check
    setTimeout(async () => {
      try {
        console.log('[Main] Running initial automation check...');
        await runDailyAutomation();
        console.log('[Main] Initial automation check completed');
      } catch (err) {
        console.error('[Main] Initial automation check failed:', err);
      }
    }, 5000); // Wait 5 seconds after app start
  } catch (err) {
    console.error('[Main] Failed to start automation scheduler:', err);
  }

  // Render app regardless of database status
  createRoot(document.getElementById('root')!).render(
    <StrictMode>
      <App />
    </StrictMode>
  );
}

// Start the application
initApp();