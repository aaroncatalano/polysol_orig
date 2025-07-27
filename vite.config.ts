import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Plugin to properly handle environment variables and polyfills
const envPlugin = {
  name: 'env-config-plugin',
  config: () => ({
    define: {
      global: 'globalThis',
      'process.env': process.env,
      Buffer: 'Buffer',
      process: 'process'
    }
  })
};

export default defineConfig({
  plugins: [react(), envPlugin],
  build: {
    sourcemap: true,
    // Add cache busting
    rollupOptions: {
      output: {
        manualChunks: {
          'solana': ['@solana/web3.js', '@solana/spl-token'],
          'react-vendor': ['react', 'react-dom', 'react-router-dom'],
          'supabase': ['@supabase/supabase-js']
        },
        // Add timestamp to chunk filenames
        chunkFileNames: `assets/[name]-[hash]-${Date.now()}.js`,
        entryFileNames: `assets/[name]-[hash]-${Date.now()}.js`,
        assetFileNames: `assets/[name]-[hash]-${Date.now()}.[ext]`
      }
    },
    commonjsOptions: {
      transformMixedEsModules: true
    }
  },
  resolve: {
    alias: {
      'buffer': 'buffer',
      'process': 'process/browser',
      'stream': 'stream-browserify',
      'zlib': 'browserify-zlib',
      'util': 'util',
      'crypto': 'crypto-browserify',
      'events': 'events',
      'assert': 'assert',
      'path': 'path-browserify'
    }
  },
  optimizeDeps: {
    esbuildOptions: {
      define: {
        global: 'globalThis',
        Buffer: 'globalThis.Buffer',
        process: 'globalThis.process'
      }
    },
    include: [
      'buffer',
      'process/browser',
      'stream-browserify',
      'util',
      '@solana/web3.js',
      '@solana/spl-token',
      'browserify-zlib',
      'crypto-browserify',
      'events',
      'assert',
      'path-browserify'
    ]
  }
});