import { createClient } from '@supabase/supabase-js';

// Enhanced logging function
const logDatabaseEvent = (event: string, data?: any) => {
  console.log(`[Database] ${event}`, data ? JSON.stringify(data, null, 2) : '');
};

// Get environment variables with validation - use import.meta.env for Vite
const getSupabaseConfig = () => {
  const url = import.meta.env.VITE_SUPABASE_URL;
  const key = import.meta.env.VITE_SUPABASE_ANON_KEY;

  if (!url || !key) {
    console.error('[Database] Missing Supabase configuration:', {
      hasUrl: !!url,
      hasKey: !!key,
      availableEnvVars: Object.keys(import.meta.env).filter(key => key.startsWith('VITE_'))
    });
    throw new Error('Missing Supabase configuration');
  }

  // Remove any trailing slashes from URL
  const cleanUrl = url.replace(/\/$/, '');

  return { url: cleanUrl, key };
};

// Create Supabase client
export const supabase = createClient(
  getSupabaseConfig().url,
  getSupabaseConfig().key,
  {
    auth: {
      autoRefreshToken: true,
      persistSession: true,
      detectSessionInUrl: false
    },
    global: {
      headers: {
        'x-client-info': 'kingtrademarket@0.0.1'
      }
    },
    db: {
      schema: 'public'
    }
  }
);

// Initialize database connection with retries
export const initializeDatabase = async (
  maxRetries = 3,
  backoffMs = 2000
): Promise<boolean> => {
  let attempt = 0;
  
  while (attempt < maxRetries) {
    try {
      logDatabaseEvent(`Attempting database connection (${attempt + 1}/${maxRetries})`, { url: getSupabaseConfig().url });
      
      // Use a simple ping with timeout
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 8000);
      
      const { error } = await supabase.rpc('ping', {}, { 
        signal: controller.signal 
      });
      
      clearTimeout(timeoutId);
      
      if (error) { 
        logDatabaseEvent(`Ping error:`, { error });
        throw error;
      }
      
      logDatabaseEvent('Database connection successful');
      return true;
    } catch (error) {
      attempt++;
      logDatabaseEvent(`Connection attempt ${attempt} failed`, { error });
      
      if (attempt === maxRetries) {
        logDatabaseEvent('All connection attempts failed');
        return false;
      }
      
      // Exponential backoff
      const delay = backoffMs * Math.pow(2, attempt - 1);
      logDatabaseEvent(`Retrying in ${delay}ms`);
      await new Promise(resolve => setTimeout(resolve, delay));
    }
  }
  
  return false;
};

// Create user if they don't exist
export const createUserIfNotExists = async (walletAddress: string): Promise<string | null> => {
  try {
    logDatabaseEvent('Creating user if not exists', { walletAddress });
    
    // First try RPC function
    try {
      const { data: userId, error: rpcError } = await supabase.rpc(
        'create_user_bypass_rls',
        { p_wallet_address: walletAddress }
      );
      
      if (!rpcError && userId) {
        logDatabaseEvent('User created via RPC', { userId });
        return userId;
      }
      
      logDatabaseEvent('RPC creation failed, trying direct query', { error: rpcError });
    } catch (rpcError) {
      logDatabaseEvent('RPC method failed', { error: rpcError });
    }
    
    // Try direct query
    try {
      const { data: existingUser, error: lookupError } = await supabase
        .from('users')
        .select('id')
        .eq('wallet_address', walletAddress)
        .single();

      if (!lookupError && existingUser) {
        logDatabaseEvent('Found existing user', { userId: existingUser.id });
        return existingUser.id;
      }
    } catch (lookupError) {
      logDatabaseEvent('Lookup failed', { error: lookupError });
    }
    
    // Try direct insert
    try {
      const { data: newUser, error: insertError } = await supabase
        .from('users')
        .insert({ wallet_address: walletAddress })
        .select()
        .single();

      if (!insertError && newUser) {
        logDatabaseEvent('User created via direct insert', { userId: newUser.id });
        return newUser.id;
      }
      
      if (insertError) {
        logDatabaseEvent('Insert failed', { error: insertError });
        if (insertError.code === 'PGRST301' || insertError.message.includes('violates row-level security policy')) {
          try {
            const { data: retryUser } = await supabase
              .from('users')
              .select('id')
              .eq('wallet_address', walletAddress)
              .single();
              
            if (retryUser) {
              logDatabaseEvent('Found user on retry', { userId: retryUser.id });
              return retryUser.id;
            }
          } catch (retryError) {
            logDatabaseEvent('Retry lookup failed', { error: retryError });
          }
        }
      }
    } catch (insertError) {
      logDatabaseEvent('Insert attempt failed', { error: insertError });
    }
    
    logDatabaseEvent('All creation methods failed, returning null');
    return null;
  } catch (error) {
    logDatabaseEvent('Error creating user', { error });
    return null;
  }
};

// Check rate limits
export const checkRateLimit = async (
  userId: string,
  actionType: string
): Promise<boolean> => {
  try {
    const { data: rateLimit, error } = await supabase
      .from('rate_limits')
      .select('*')
      .eq('user_id', userId)
      .eq('action_type', actionType)
      .single();

    if (error) {
      logDatabaseEvent('Rate limit check failed', { error });
      return true; // Allow action on error
    }

    if (!rateLimit) {
      await supabase.from('rate_limits').insert({
        user_id: userId,
        action_type: actionType,
        request_count: 1,
        window_start: new Date().toISOString()
      });
      return true;
    }

    const windowStart = new Date(rateLimit.window_start);
    const windowEnd = new Date(windowStart.getTime() + 60000); // 1 minute window
    const now = new Date();

    if (now > windowEnd) {
      await supabase.from('rate_limits').update({
        request_count: 1,
        window_start: now.toISOString()
      }).eq('id', rateLimit.id);
      return true;
    }

    if (rateLimit.request_count >= 10) { // Max 10 requests per minute
      return false;
    }

    await supabase.from('rate_limits').update({
      request_count: rateLimit.request_count + 1
    }).eq('id', rateLimit.id);
    
    return true;
  } catch (error) {
    logDatabaseEvent('Rate limit check error', { error });
    return true; // Allow action on error
  }
};

// Log audit events
export const logAuditEvent = async (
  userId: string,
  action: string,
  entityType: string,
  entityId: string,
  metadata?: Record<string, any>
): Promise<void> => {
  try {
    await supabase.from('audit_logs').insert({
      user_id: userId,
      action,
      entity_type: entityType,
      entity_id: entityId,
      metadata,
      user_agent: typeof window !== 'undefined' ? window.navigator.userAgent : 'node'
    });
  } catch (error) {
    logDatabaseEvent('Audit log error', { error });
  }
};

// Record transaction
export const recordTransaction = async (
  userId: string,
  type: string,
  amount: number,
  feeAmount: number,
  signature: string
): Promise<void> => {
  try {
    await supabase.from('transactions').insert({
      user_id: userId,
      type,
      amount,
      fee_amount: feeAmount,
      status: 'pending',
      signature
    });
  } catch (error) {
    logDatabaseEvent('Transaction record error', { error });
    throw error;
  }
};

// Record system metrics
export const recordSystemMetric = async (
  metricName: string,
  metricValue: number,
  metadata?: Record<string, any>
): Promise<void> => {
  try {
    await supabase.from('system_metrics').insert({
      metric_name: metricName,
      metric_value: metricValue,
      metadata
    });
  } catch (error) {
    logDatabaseEvent('Metric record error', { error });
  }
};

// Get all markets
export const getAllMarkets = async () => {
  try {
    const { data: markets, error } = await supabase
      .from('markets')
      .select(`
        *,
        outcomes (*)
      `)
      .eq('status', 'active')
      .order('created_at', { ascending: false });

    if (error) throw error;
    return markets || [];
  } catch (error) {
    logDatabaseEvent('Error fetching markets', { error });
    return [];
  }
};

// Get market by ID with retry and fallback
export const getMarketByIdWithRetry = async (id: string, maxRetries = 3): Promise<any> => {
  let attempt = 0;
  
  while (attempt < maxRetries) {
    try {
      const { data: market, error } = await supabase
        .from('markets')
        .select(`
          *,
          outcomes (
            id,
            name,
            odds,
            status
          )
        `)
        .eq('id', id)
        .single();

      if (error) {
        attempt++;
        logDatabaseEvent(`Attempt ${attempt} failed to fetch market ${id}`, { error });
        
        if (attempt === maxRetries) {
          throw error;
        }
        
        // Wait before retrying
        await new Promise(resolve => setTimeout(resolve, 1000 * attempt));
        continue;
      }
      
      return market;
    } catch (error) {
      attempt++;
      logDatabaseEvent(`Attempt ${attempt} failed with exception for market ${id}`, { error });
      
      if (attempt === maxRetries) {
        throw error;
      }
      
      // Wait before retrying
      await new Promise(resolve => setTimeout(resolve, 1000 * attempt));
    }
  }
  
  return null;
};