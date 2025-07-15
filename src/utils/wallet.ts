import { supabase } from './database';
import { Connection, PublicKey, Transaction, SystemProgram, LAMPORTS_PER_SOL } from '@solana/web3.js';
import { getAssociatedTokenAddress, TOKEN_PROGRAM_ID } from '@solana/spl-token';
import { getCurrentNetwork } from './network';

// Network-specific configuration
const NETWORK_CONFIG = {
  'devnet': {
    endpoint: 'https://api.devnet.solana.com',
    usdcMint: new PublicKey('Gh9ZwEmdLJ8DscKNTkTqPbNwLNNBjuSzaG9Vp2KGtKJr')
  }
};

// Developer wallet address
const DEVELOPER_WALLET = new PublicKey('A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ');

// Enhanced logging function
const logWalletEvent = (event: string, data?: any) => {
  console.log(`[Wallet] ${event}`, data ? JSON.stringify(data, null, 2) : '');
};

export const connectPhantomWallet = async (): Promise<string | null> => {
  try {
    logWalletEvent('Initiating wallet connection');
    const provider = (window as any).solana;

    if (!provider) {
      logWalletEvent('No Solana provider found');
      throw new Error('Please install Phantom wallet');
    }

    if (!provider.isPhantom) {
      logWalletEvent('Non-Phantom wallet detected');
      throw new Error('Please install Phantom wallet');
    }

    logWalletEvent('Phantom wallet detected', { version: provider.version });

    let walletAddress: string;
    if (provider.isConnected && provider.publicKey) {
      walletAddress = provider.publicKey.toString();
      logWalletEvent('Using existing connection', { walletAddress });
    } else {
      try {
        const resp = await provider.connect();
        if (!resp.publicKey) {
          throw new Error('No public key returned from wallet connection');
        }
        walletAddress = resp.publicKey.toString();
        logWalletEvent('New connection established', { walletAddress });
      } catch (connectError: any) {
        if (connectError.code === 4001) {
          logWalletEvent('User rejected connection request');
          return null;
        }
        throw connectError;
      }
    }

    // Validate the wallet address is a valid Solana public key
    try {
      new PublicKey(walletAddress);
    } catch (error) {
      logWalletEvent('Invalid wallet address format', { walletAddress });
      throw new Error('Invalid wallet address format');
    }

    // For offline mode, just return the wallet address without DB operations
    if (!navigator.onLine) {
      logWalletEvent('Operating in offline mode, skipping user creation');
      window.dispatchEvent(new CustomEvent('wallet-changed', { detail: { address: walletAddress } }));
      return walletAddress;
    }

    // Create user in database if needed
    try {
      const userId = await createUserIfNotExists(walletAddress);
      if (!userId) {
        logWalletEvent('Failed to create/verify user account');
        throw new Error('Failed to verify user account');
      }
    } catch (dbError) {
      logWalletEvent('Database error during user creation', { error: dbError });
      // Continue with wallet connection even if DB operations fail
    }

    window.dispatchEvent(new CustomEvent('wallet-changed', { detail: { address: walletAddress } }));
    return walletAddress;
  } catch (error: any) {
    logWalletEvent('Connection error', { 
      message: error.message,
      stack: error.stack 
    });
    throw new Error(error.message || 'Failed to connect wallet');
  }
};

const createUserIfNotExists = async (walletAddress: string): Promise<string | null> => {
  try {
    logWalletEvent('Creating user if not exists', { walletAddress });
    
    // Try RPC function first
    try {
      const { data: userId, error: rpcError } = await supabase.rpc(
        'create_user_bypass_rls',
        { p_wallet_address: walletAddress }
      );
      
      if (!rpcError && userId) {
        logWalletEvent('User created via RPC', { userId });
        return userId;
      }
      
      logWalletEvent('RPC creation failed, trying direct query', { error: rpcError });
    } catch (rpcError) {
      logWalletEvent('RPC method failed', { error: rpcError });
    }
    
    // Try direct query
    try {
      const { data: existingUser, error: lookupError } = await supabase
        .from('users')
        .select('id')
        .eq('wallet_address', walletAddress)
        .single();

      if (!lookupError && existingUser) {
        logWalletEvent('Found existing user', { userId: existingUser.id });
        return existingUser.id;
      }
    } catch (lookupError) {
      logWalletEvent('Lookup failed', { error: lookupError });
    }
    
    // Try direct insert
    try {
      const { data: newUser, error: insertError } = await supabase
        .from('users')
        .insert({ wallet_address: walletAddress })
        .select()
        .single();

      if (!insertError && newUser) {
        logWalletEvent('User created via direct insert', { userId: newUser.id });
        return newUser.id;
      }
      
      if (insertError) {
        logWalletEvent('Insert failed', { error: insertError });
        if (insertError.code === 'PGRST301' || insertError.message.includes('violates row-level security policy')) {
          try {
            const { data: retryUser } = await supabase
              .from('users')
              .select('id')
              .eq('wallet_address', walletAddress)
              .single();
              
            if (retryUser) {
              logWalletEvent('Found user on retry', { userId: retryUser.id });
              return retryUser.id;
            }
          } catch (retryError) {
            logWalletEvent('Retry lookup failed', { error: retryError });
          }
        }
      }
    } catch (insertError) {
      logWalletEvent('Insert attempt failed', { error: insertError });
    }
    
    logWalletEvent('All creation methods failed, returning null');
    return null;
  } catch (error) {
    logWalletEvent('Error creating user', { error });
    return null;
  }
};

export const isPhantomInstalled = (): boolean => {
  const provider = (window as any).solana;
  const isInstalled = !!(provider && provider.isPhantom);
  logWalletEvent('Checking Phantom installation', { isInstalled });
  return isInstalled;
};

export const getConnectedWallet = async (): Promise<string | null> => {
  try {
    const provider = (window as any).solana;
    if (!provider?.isPhantom) {
      logWalletEvent('No Phantom provider found');
      return null;
    }
    
    if (provider.isConnected && provider.publicKey) {
      const address = provider.publicKey.toString();
      // Validate the address is a valid Solana public key
      try {
        new PublicKey(address);
        logWalletEvent('Found connected wallet', { address });
        return address;
      } catch (error) {
        logWalletEvent('Invalid wallet address format', { address });
        return null;
      }
    }
    
    logWalletEvent('Wallet not connected');
    return null;
  } catch (error) {
    logWalletEvent('Error checking connected wallet', { error });
    return null;
  }
};

export const disconnectWallet = async (): Promise<void> => {
  try {
    const provider = (window as any).solana;
    if (provider?.isPhantom && provider.isConnected) {
      logWalletEvent('Disconnecting wallet');
      await provider.disconnect();
      logWalletEvent('Wallet disconnected');
      window.dispatchEvent(new CustomEvent('wallet-changed', { detail: { address: null } }));
    } else {
      logWalletEvent('No connected wallet to disconnect');
    }
  } catch (error) {
    logWalletEvent('Error disconnecting wallet', { error });
    throw error;
  }
};

export const getWalletBalance = async (address: string): Promise<number> => {
  try {
    // Validate address is a valid Solana public key
    try {
      new PublicKey(address);
    } catch (error) {
      logWalletEvent('Invalid wallet address format', { address });
      return 0;
    }

    // For offline mode, return a mock balance
    if (!navigator.onLine) {
      logWalletEvent('Offline mode - returning mock balance', { address });
      return 2000; // Return a mock balance of 2000 USDC
    }

    const network = getCurrentNetwork();
    const config = NETWORK_CONFIG[network as keyof typeof NETWORK_CONFIG];
    
    if (!config) {
      logWalletEvent('Invalid network configuration', { network });
      return 0;
    }

    const connection = new Connection(config.endpoint, 'confirmed');
    const publicKey = new PublicKey(address);

    logWalletEvent('Getting wallet balance', { 
      network,
      address,
      usdcMint: config.usdcMint.toString()
    });

    // Get the associated token account address for USDC
    const tokenAccountAddress = await getAssociatedTokenAddress(
      config.usdcMint,
      publicKey
    );

    logWalletEvent('Fetching USDC token account', { 
      tokenAccountAddress: tokenAccountAddress.toString() 
    });

    try {
      // Get token account info
      const accountInfo = await connection.getTokenAccountBalance(tokenAccountAddress);
      
      if (!accountInfo.value) {
        logWalletEvent('No USDC account found or zero balance');
        return 0;
      }

      // Convert from smallest unit (USDC has 6 decimals)
      const usdcBalance = Number(accountInfo.value.uiAmount) || 0;
      logWalletEvent('Fetched USDC balance', { address, usdcBalance });
      return usdcBalance;
    } catch (tokenError: any) {
      if (tokenError.message.includes('TokenAccountNotFoundError') || 
          tokenError.message.includes('TokenInvalidAccountOwnerError')) {
        logWalletEvent('USDC token account not found, returning 0', { address });
        return 0;
      }
      throw tokenError;
    }
  } catch (error: any) {
    logWalletEvent('Failed to fetch USDC balance', { error });
    return 2000; // Return a default balance for testing
  }
};