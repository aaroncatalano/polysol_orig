// vite.config.ts
import { defineConfig } from "file:///home/project/node_modules/vite/dist/node/index.js";
import react from "file:///home/project/node_modules/@vitejs/plugin-react/dist/index.mjs";
var envPlugin = {
  name: "env-config-plugin",
  config: () => ({
    define: {
      "global": "globalThis",
      "process.env": process.env
    }
  })
};
var vite_config_default = defineConfig({
  plugins: [react(), envPlugin],
  build: {
    sourcemap: true,
    // Add cache busting
    rollupOptions: {
      output: {
        manualChunks: {
          "solana": ["@solana/web3.js", "@solana/spl-token"],
          "react-vendor": ["react", "react-dom", "react-router-dom"],
          "supabase": ["@supabase/supabase-js"]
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
      "buffer": "buffer",
      "process": "process/browser",
      "stream": "stream-browserify",
      "zlib": "browserify-zlib",
      "util": "util",
      "crypto": "crypto-browserify",
      "events": "events",
      "assert": "assert",
      "path": "path-browserify"
    }
  },
  optimizeDeps: {
    esbuildOptions: {
      define: {
        global: "globalThis"
      }
    },
    include: [
      "buffer",
      "process/browser",
      "stream-browserify",
      "util",
      "@solana/web3.js",
      "@solana/spl-token",
      "browserify-zlib",
      "crypto-browserify",
      "events",
      "assert",
      "path-browserify"
    ]
  }
});
export {
  vite_config_default as default
};
//# sourceMappingURL=data:application/json;base64,ewogICJ2ZXJzaW9uIjogMywKICAic291cmNlcyI6IFsidml0ZS5jb25maWcudHMiXSwKICAic291cmNlc0NvbnRlbnQiOiBbImNvbnN0IF9fdml0ZV9pbmplY3RlZF9vcmlnaW5hbF9kaXJuYW1lID0gXCIvaG9tZS9wcm9qZWN0XCI7Y29uc3QgX192aXRlX2luamVjdGVkX29yaWdpbmFsX2ZpbGVuYW1lID0gXCIvaG9tZS9wcm9qZWN0L3ZpdGUuY29uZmlnLnRzXCI7Y29uc3QgX192aXRlX2luamVjdGVkX29yaWdpbmFsX2ltcG9ydF9tZXRhX3VybCA9IFwiZmlsZTovLy9ob21lL3Byb2plY3Qvdml0ZS5jb25maWcudHNcIjtpbXBvcnQgeyBkZWZpbmVDb25maWcgfSBmcm9tICd2aXRlJztcbmltcG9ydCByZWFjdCBmcm9tICdAdml0ZWpzL3BsdWdpbi1yZWFjdCc7XG5cbi8vIFBsdWdpbiB0byBwcm9wZXJseSBoYW5kbGUgZW52aXJvbm1lbnQgdmFyaWFibGVzIGFuZCBwb2x5ZmlsbHNcbmNvbnN0IGVudlBsdWdpbiA9IHtcbiAgbmFtZTogJ2Vudi1jb25maWctcGx1Z2luJyxcbiAgY29uZmlnOiAoKSA9PiAoe1xuICAgIGRlZmluZToge1xuICAgICAgJ2dsb2JhbCc6ICdnbG9iYWxUaGlzJyxcbiAgICAgICdwcm9jZXNzLmVudic6IHByb2Nlc3MuZW52XG4gICAgfVxuICB9KVxufTtcblxuZXhwb3J0IGRlZmF1bHQgZGVmaW5lQ29uZmlnKHtcbiAgcGx1Z2luczogW3JlYWN0KCksIGVudlBsdWdpbl0sXG4gIGJ1aWxkOiB7XG4gICAgc291cmNlbWFwOiB0cnVlLFxuICAgIC8vIEFkZCBjYWNoZSBidXN0aW5nXG4gICAgcm9sbHVwT3B0aW9uczoge1xuICAgICAgb3V0cHV0OiB7XG4gICAgICAgIG1hbnVhbENodW5rczoge1xuICAgICAgICAgICdzb2xhbmEnOiBbJ0Bzb2xhbmEvd2ViMy5qcycsICdAc29sYW5hL3NwbC10b2tlbiddLFxuICAgICAgICAgICdyZWFjdC12ZW5kb3InOiBbJ3JlYWN0JywgJ3JlYWN0LWRvbScsICdyZWFjdC1yb3V0ZXItZG9tJ10sXG4gICAgICAgICAgJ3N1cGFiYXNlJzogWydAc3VwYWJhc2Uvc3VwYWJhc2UtanMnXVxuICAgICAgICB9LFxuICAgICAgICAvLyBBZGQgdGltZXN0YW1wIHRvIGNodW5rIGZpbGVuYW1lc1xuICAgICAgICBjaHVua0ZpbGVOYW1lczogYGFzc2V0cy9bbmFtZV0tW2hhc2hdLSR7RGF0ZS5ub3coKX0uanNgLFxuICAgICAgICBlbnRyeUZpbGVOYW1lczogYGFzc2V0cy9bbmFtZV0tW2hhc2hdLSR7RGF0ZS5ub3coKX0uanNgLFxuICAgICAgICBhc3NldEZpbGVOYW1lczogYGFzc2V0cy9bbmFtZV0tW2hhc2hdLSR7RGF0ZS5ub3coKX0uW2V4dF1gXG4gICAgICB9XG4gICAgfSxcbiAgICBjb21tb25qc09wdGlvbnM6IHtcbiAgICAgIHRyYW5zZm9ybU1peGVkRXNNb2R1bGVzOiB0cnVlXG4gICAgfVxuICB9LFxuICByZXNvbHZlOiB7XG4gICAgYWxpYXM6IHtcbiAgICAgICdidWZmZXInOiAnYnVmZmVyJyxcbiAgICAgICdwcm9jZXNzJzogJ3Byb2Nlc3MvYnJvd3NlcicsXG4gICAgICAnc3RyZWFtJzogJ3N0cmVhbS1icm93c2VyaWZ5JyxcbiAgICAgICd6bGliJzogJ2Jyb3dzZXJpZnktemxpYicsXG4gICAgICAndXRpbCc6ICd1dGlsJyxcbiAgICAgICdjcnlwdG8nOiAnY3J5cHRvLWJyb3dzZXJpZnknLFxuICAgICAgJ2V2ZW50cyc6ICdldmVudHMnLFxuICAgICAgJ2Fzc2VydCc6ICdhc3NlcnQnLFxuICAgICAgJ3BhdGgnOiAncGF0aC1icm93c2VyaWZ5J1xuICAgIH1cbiAgfSxcbiAgb3B0aW1pemVEZXBzOiB7XG4gICAgZXNidWlsZE9wdGlvbnM6IHtcbiAgICAgIGRlZmluZToge1xuICAgICAgICBnbG9iYWw6ICdnbG9iYWxUaGlzJ1xuICAgICAgfVxuICAgIH0sXG4gICAgaW5jbHVkZTogW1xuICAgICAgJ2J1ZmZlcicsXG4gICAgICAncHJvY2Vzcy9icm93c2VyJyxcbiAgICAgICdzdHJlYW0tYnJvd3NlcmlmeScsXG4gICAgICAndXRpbCcsXG4gICAgICAnQHNvbGFuYS93ZWIzLmpzJyxcbiAgICAgICdAc29sYW5hL3NwbC10b2tlbicsXG4gICAgICAnYnJvd3NlcmlmeS16bGliJyxcbiAgICAgICdjcnlwdG8tYnJvd3NlcmlmeScsXG4gICAgICAnZXZlbnRzJyxcbiAgICAgICdhc3NlcnQnLFxuICAgICAgJ3BhdGgtYnJvd3NlcmlmeSdcbiAgICBdXG4gIH1cbn0pOyJdLAogICJtYXBwaW5ncyI6ICI7QUFBeU4sU0FBUyxvQkFBb0I7QUFDdFAsT0FBTyxXQUFXO0FBR2xCLElBQU0sWUFBWTtBQUFBLEVBQ2hCLE1BQU07QUFBQSxFQUNOLFFBQVEsT0FBTztBQUFBLElBQ2IsUUFBUTtBQUFBLE1BQ04sVUFBVTtBQUFBLE1BQ1YsZUFBZSxRQUFRO0FBQUEsSUFDekI7QUFBQSxFQUNGO0FBQ0Y7QUFFQSxJQUFPLHNCQUFRLGFBQWE7QUFBQSxFQUMxQixTQUFTLENBQUMsTUFBTSxHQUFHLFNBQVM7QUFBQSxFQUM1QixPQUFPO0FBQUEsSUFDTCxXQUFXO0FBQUE7QUFBQSxJQUVYLGVBQWU7QUFBQSxNQUNiLFFBQVE7QUFBQSxRQUNOLGNBQWM7QUFBQSxVQUNaLFVBQVUsQ0FBQyxtQkFBbUIsbUJBQW1CO0FBQUEsVUFDakQsZ0JBQWdCLENBQUMsU0FBUyxhQUFhLGtCQUFrQjtBQUFBLFVBQ3pELFlBQVksQ0FBQyx1QkFBdUI7QUFBQSxRQUN0QztBQUFBO0FBQUEsUUFFQSxnQkFBZ0Isd0JBQXdCLEtBQUssSUFBSSxDQUFDO0FBQUEsUUFDbEQsZ0JBQWdCLHdCQUF3QixLQUFLLElBQUksQ0FBQztBQUFBLFFBQ2xELGdCQUFnQix3QkFBd0IsS0FBSyxJQUFJLENBQUM7QUFBQSxNQUNwRDtBQUFBLElBQ0Y7QUFBQSxJQUNBLGlCQUFpQjtBQUFBLE1BQ2YseUJBQXlCO0FBQUEsSUFDM0I7QUFBQSxFQUNGO0FBQUEsRUFDQSxTQUFTO0FBQUEsSUFDUCxPQUFPO0FBQUEsTUFDTCxVQUFVO0FBQUEsTUFDVixXQUFXO0FBQUEsTUFDWCxVQUFVO0FBQUEsTUFDVixRQUFRO0FBQUEsTUFDUixRQUFRO0FBQUEsTUFDUixVQUFVO0FBQUEsTUFDVixVQUFVO0FBQUEsTUFDVixVQUFVO0FBQUEsTUFDVixRQUFRO0FBQUEsSUFDVjtBQUFBLEVBQ0Y7QUFBQSxFQUNBLGNBQWM7QUFBQSxJQUNaLGdCQUFnQjtBQUFBLE1BQ2QsUUFBUTtBQUFBLFFBQ04sUUFBUTtBQUFBLE1BQ1Y7QUFBQSxJQUNGO0FBQUEsSUFDQSxTQUFTO0FBQUEsTUFDUDtBQUFBLE1BQ0E7QUFBQSxNQUNBO0FBQUEsTUFDQTtBQUFBLE1BQ0E7QUFBQSxNQUNBO0FBQUEsTUFDQTtBQUFBLE1BQ0E7QUFBQSxNQUNBO0FBQUEsTUFDQTtBQUFBLE1BQ0E7QUFBQSxJQUNGO0FBQUEsRUFDRjtBQUNGLENBQUM7IiwKICAibmFtZXMiOiBbXQp9Cg==
