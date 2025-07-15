/**
 * Network Configuration Utility
 * Manages Solana network connection settings
 */

export type Network = 'mainnet-beta' | 'devnet';

export const NETWORK_URLS = {
  'mainnet-beta': 'https://api.mainnet-beta.solana.com',
  'devnet': 'https://api.devnet.solana.com'
};

let currentNetwork: Network = 'devnet';

export const getCurrentNetwork = (): Network => currentNetwork;

export const setNetwork = (network: Network) => {
  currentNetwork = network;
  console.log(`[Network] Switched to ${network}`);
};

export const getEndpoint = (): string => NETWORK_URLS[currentNetwork];