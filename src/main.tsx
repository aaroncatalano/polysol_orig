import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import App from './App.tsx';
import './index.css';
import { supabase, initializeDatabase } from './utils/database.ts';

// Set up Buffer and process polyfills
import { Buffer } from 'buffer';
import process from 'process';

// Set up global polyfills before anything else
if (typeof window !== 'undefined') {
  window.Buffer = Buffer;
  window.process = process;
  window.global = window;
}

globalThis.Buffer = Buffer;
globalThis.process = process;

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

  // Render app regardless of database status
  createRoot(document.getElementById('root')!).render(
    <StrictMode>
      <App />
    </StrictMode>
  );
}

// Start the application
initApp();