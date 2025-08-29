// vite.config.ts
import { defineConfig } from "file:///home/project/node_modules/vite/dist/node/index.js";
import react from "file:///home/project/node_modules/@vitejs/plugin-react/dist/index.mjs";
var envPlugin = {
  name: "env-config-plugin",
  config: () => ({
    define: {
      global: "globalThis",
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
        global: "globalThis",
        Buffer: "globalThis.Buffer",
        process: "globalThis.process"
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
//# sourceMappingURL=data:application/json;base64,ewogICJ2ZXJzaW9uIjogMywKICAic291cmNlcyI6IFsidml0ZS5jb25maWcudHMiXSwKICAic291cmNlc0NvbnRlbnQiOiBbImNvbnN0IF9fdml0ZV9pbmplY3RlZF9vcmlnaW5hbF9kaXJuYW1lID0gXCIvaG9tZS9wcm9qZWN0XCI7Y29uc3QgX192aXRlX2luamVjdGVkX29yaWdpbmFsX2ZpbGVuYW1lID0gXCIvaG9tZS9wcm9qZWN0L3ZpdGUuY29uZmlnLnRzXCI7Y29uc3QgX192aXRlX2luamVjdGVkX29yaWdpbmFsX2ltcG9ydF9tZXRhX3VybCA9IFwiZmlsZTovLy9ob21lL3Byb2plY3Qvdml0ZS5jb25maWcudHNcIjtpbXBvcnQgeyBkZWZpbmVDb25maWcgfSBmcm9tICd2aXRlJztcbmltcG9ydCByZWFjdCBmcm9tICdAdml0ZWpzL3BsdWdpbi1yZWFjdCc7XG5cbi8vIFBsdWdpbiB0byBwcm9wZXJseSBoYW5kbGUgZW52aXJvbm1lbnQgdmFyaWFibGVzIGFuZCBwb2x5ZmlsbHNcbmNvbnN0IGVudlBsdWdpbiA9IHtcbiAgbmFtZTogJ2Vudi1jb25maWctcGx1Z2luJyxcbiAgY29uZmlnOiAoKSA9PiAoe1xuICAgIGRlZmluZToge1xuICAgICAgZ2xvYmFsOiAnZ2xvYmFsVGhpcycsXG4gICAgICAncHJvY2Vzcy5lbnYnOiBwcm9jZXNzLmVudlxuICAgIH1cbiAgfSlcbn07XG5cbmV4cG9ydCBkZWZhdWx0IGRlZmluZUNvbmZpZyh7XG4gIHBsdWdpbnM6IFtyZWFjdCgpLCBlbnZQbHVnaW5dLFxuICBidWlsZDoge1xuICAgIHNvdXJjZW1hcDogdHJ1ZSxcbiAgICAvLyBBZGQgY2FjaGUgYnVzdGluZ1xuICAgIHJvbGx1cE9wdGlvbnM6IHtcbiAgICAgIG91dHB1dDoge1xuICAgICAgICBtYW51YWxDaHVua3M6IHtcbiAgICAgICAgICAnc29sYW5hJzogWydAc29sYW5hL3dlYjMuanMnLCAnQHNvbGFuYS9zcGwtdG9rZW4nXSxcbiAgICAgICAgICAncmVhY3QtdmVuZG9yJzogWydyZWFjdCcsICdyZWFjdC1kb20nLCAncmVhY3Qtcm91dGVyLWRvbSddLFxuICAgICAgICAgICdzdXBhYmFzZSc6IFsnQHN1cGFiYXNlL3N1cGFiYXNlLWpzJ11cbiAgICAgICAgfSxcbiAgICAgICAgLy8gQWRkIHRpbWVzdGFtcCB0byBjaHVuayBmaWxlbmFtZXNcbiAgICAgICAgY2h1bmtGaWxlTmFtZXM6IGBhc3NldHMvW25hbWVdLVtoYXNoXS0ke0RhdGUubm93KCl9LmpzYCxcbiAgICAgICAgZW50cnlGaWxlTmFtZXM6IGBhc3NldHMvW25hbWVdLVtoYXNoXS0ke0RhdGUubm93KCl9LmpzYCxcbiAgICAgICAgYXNzZXRGaWxlTmFtZXM6IGBhc3NldHMvW25hbWVdLVtoYXNoXS0ke0RhdGUubm93KCl9LltleHRdYFxuICAgICAgfVxuICAgIH0sXG4gICAgY29tbW9uanNPcHRpb25zOiB7XG4gICAgICB0cmFuc2Zvcm1NaXhlZEVzTW9kdWxlczogdHJ1ZVxuICAgIH1cbiAgfSxcbiAgcmVzb2x2ZToge1xuICAgIGFsaWFzOiB7XG4gICAgICAnYnVmZmVyJzogJ2J1ZmZlcicsXG4gICAgICAncHJvY2Vzcyc6ICdwcm9jZXNzL2Jyb3dzZXInLFxuICAgICAgJ3N0cmVhbSc6ICdzdHJlYW0tYnJvd3NlcmlmeScsXG4gICAgICAnemxpYic6ICdicm93c2VyaWZ5LXpsaWInLFxuICAgICAgJ3V0aWwnOiAndXRpbCcsXG4gICAgICAnY3J5cHRvJzogJ2NyeXB0by1icm93c2VyaWZ5JyxcbiAgICAgICdldmVudHMnOiAnZXZlbnRzJyxcbiAgICAgICdhc3NlcnQnOiAnYXNzZXJ0JyxcbiAgICAgICdwYXRoJzogJ3BhdGgtYnJvd3NlcmlmeSdcbiAgICB9XG4gIH0sXG4gIG9wdGltaXplRGVwczoge1xuICAgIGVzYnVpbGRPcHRpb25zOiB7XG4gICAgICBkZWZpbmU6IHtcbiAgICAgICAgZ2xvYmFsOiAnZ2xvYmFsVGhpcycsXG4gICAgICAgIEJ1ZmZlcjogJ2dsb2JhbFRoaXMuQnVmZmVyJyxcbiAgICAgICAgcHJvY2VzczogJ2dsb2JhbFRoaXMucHJvY2VzcydcbiAgICAgIH1cbiAgICB9LFxuICAgIGluY2x1ZGU6IFtcbiAgICAgICdidWZmZXInLFxuICAgICAgJ3Byb2Nlc3MvYnJvd3NlcicsXG4gICAgICAnc3RyZWFtLWJyb3dzZXJpZnknLFxuICAgICAgJ3V0aWwnLFxuICAgICAgJ0Bzb2xhbmEvd2ViMy5qcycsXG4gICAgICAnQHNvbGFuYS9zcGwtdG9rZW4nLFxuICAgICAgJ2Jyb3dzZXJpZnktemxpYicsXG4gICAgICAnY3J5cHRvLWJyb3dzZXJpZnknLFxuICAgICAgJ2V2ZW50cycsXG4gICAgICAnYXNzZXJ0JyxcbiAgICAgICdwYXRoLWJyb3dzZXJpZnknXG4gICAgXVxuICB9XG59KTsiXSwKICAibWFwcGluZ3MiOiAiO0FBQXlOLFNBQVMsb0JBQW9CO0FBQ3RQLE9BQU8sV0FBVztBQUdsQixJQUFNLFlBQVk7QUFBQSxFQUNoQixNQUFNO0FBQUEsRUFDTixRQUFRLE9BQU87QUFBQSxJQUNiLFFBQVE7QUFBQSxNQUNOLFFBQVE7QUFBQSxNQUNSLGVBQWUsUUFBUTtBQUFBLElBQ3pCO0FBQUEsRUFDRjtBQUNGO0FBRUEsSUFBTyxzQkFBUSxhQUFhO0FBQUEsRUFDMUIsU0FBUyxDQUFDLE1BQU0sR0FBRyxTQUFTO0FBQUEsRUFDNUIsT0FBTztBQUFBLElBQ0wsV0FBVztBQUFBO0FBQUEsSUFFWCxlQUFlO0FBQUEsTUFDYixRQUFRO0FBQUEsUUFDTixjQUFjO0FBQUEsVUFDWixVQUFVLENBQUMsbUJBQW1CLG1CQUFtQjtBQUFBLFVBQ2pELGdCQUFnQixDQUFDLFNBQVMsYUFBYSxrQkFBa0I7QUFBQSxVQUN6RCxZQUFZLENBQUMsdUJBQXVCO0FBQUEsUUFDdEM7QUFBQTtBQUFBLFFBRUEsZ0JBQWdCLHdCQUF3QixLQUFLLElBQUksQ0FBQztBQUFBLFFBQ2xELGdCQUFnQix3QkFBd0IsS0FBSyxJQUFJLENBQUM7QUFBQSxRQUNsRCxnQkFBZ0Isd0JBQXdCLEtBQUssSUFBSSxDQUFDO0FBQUEsTUFDcEQ7QUFBQSxJQUNGO0FBQUEsSUFDQSxpQkFBaUI7QUFBQSxNQUNmLHlCQUF5QjtBQUFBLElBQzNCO0FBQUEsRUFDRjtBQUFBLEVBQ0EsU0FBUztBQUFBLElBQ1AsT0FBTztBQUFBLE1BQ0wsVUFBVTtBQUFBLE1BQ1YsV0FBVztBQUFBLE1BQ1gsVUFBVTtBQUFBLE1BQ1YsUUFBUTtBQUFBLE1BQ1IsUUFBUTtBQUFBLE1BQ1IsVUFBVTtBQUFBLE1BQ1YsVUFBVTtBQUFBLE1BQ1YsVUFBVTtBQUFBLE1BQ1YsUUFBUTtBQUFBLElBQ1Y7QUFBQSxFQUNGO0FBQUEsRUFDQSxjQUFjO0FBQUEsSUFDWixnQkFBZ0I7QUFBQSxNQUNkLFFBQVE7QUFBQSxRQUNOLFFBQVE7QUFBQSxRQUNSLFFBQVE7QUFBQSxRQUNSLFNBQVM7QUFBQSxNQUNYO0FBQUEsSUFDRjtBQUFBLElBQ0EsU0FBUztBQUFBLE1BQ1A7QUFBQSxNQUNBO0FBQUEsTUFDQTtBQUFBLE1BQ0E7QUFBQSxNQUNBO0FBQUEsTUFDQTtBQUFBLE1BQ0E7QUFBQSxNQUNBO0FBQUEsTUFDQTtBQUFBLE1BQ0E7QUFBQSxNQUNBO0FBQUEsSUFDRjtBQUFBLEVBQ0Y7QUFDRixDQUFDOyIsCiAgIm5hbWVzIjogW10KfQo=
