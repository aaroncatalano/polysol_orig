// Polyfills for Node.js globals in browser environment
import { Buffer } from 'buffer';
import process from 'process';

// Set up global polyfills
if (typeof window !== 'undefined') {
  window.Buffer = Buffer;
  window.process = process;
  window.global = window;
}

globalThis.Buffer = Buffer;
globalThis.process = process;
globalThis.global = globalThis;

// Export for explicit imports if needed
export { Buffer, process };