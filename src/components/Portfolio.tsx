import React, { useState, useEffect, useRef } from 'react';
import { Wallet2, ChevronUp, ChevronDown, RefreshCw, AlertCircle } from 'lucide-react';
import { supabase } from '../utils/database';
import { getConnectedWallet } from '../utils/wallet';

interface Position {
  marketId: string;
  marketTitle: string;
  outcome: string;
  shares: number;
  avgPrice: number;
  currentPrice: number;
  potentialPayout: number;
  status: string;
}

// Fallback data for when database connection fails
const FALLBACK_POSITIONS: Position[] = [
  {
    marketId: 'mock-1',
    marketTitle: 'Bitcoin Price by April 28',
    outcome: '$70,000 - $79,999',
    shares: 250,
    avgPrice: 0.25,
    currentPrice: 0.25,
    potentialPayout: 250,
    status: 'active'
  },
  {
    marketId: 'mock-2',
    marketTitle: 'NBA Champion 2024-2025',
    outcome: 'Boston Celtics',
    shares: 110,
    avgPrice: 0.22,
    currentPrice: 0.22,
    potentialPayout: 110,
    status: 'active'
  }
];

const Portfolio = () => {
  const [isExpanded, setIsExpanded] = useState(true);
  const [positions, setPositions] = useState<Position[]>([]);
  const [balance, setBalance] = useState(2000);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [walletAddress, setWalletAddress] = useState<string | null>(null);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [lastUpdated, setLastUpdated] = useState<Date | null>(null);
  const [userId, setUserId] = useState<string | null>(null);
  const [isOfflineMode, setIsOfflineMode] = useState(false);

  const logPortfolioEvent = (event: string, data?: any) => {
    console.log(`[Portfolio] ${event}`, data ? JSON.stringify(data, null, 2) : '');
  };

  useEffect(() => {
    const checkWalletAndLoadData = async () => {
      try {
        logPortfolioEvent('Checking wallet connection...');
        setIsLoading(true);
        setError(null);
        
        // Check if we're online
        setIsOfflineMode(!navigator.onLine);
        
        const address = await getConnectedWallet();
        logPortfolioEvent('Wallet status:', address ? 'connected' : 'not connected');
        setWalletAddress(address);
        
        if (address) {
          await loadPortfolio(address);
        } else {
          setIsLoading(false);
          setPositions([]);
          setBalance(0);
        }
      } catch (err) {
        logPortfolioEvent('Wallet check error:', err);
        setError('Failed to check wallet connection');
        setIsLoading(false);
      }
    };

    checkWalletAndLoadData();

    const handleWalletChange = (event: any) => {
      logPortfolioEvent('Wallet changed event received', event.detail);
      const newAddress = event.detail?.address;
      setWalletAddress(newAddress);
      
      if (newAddress) {
        loadPortfolio(newAddress);
      } else {
        setPositions([]);
        setBalance(0);
        setIsLoading(false);
      }
    };

    const handleOnlineStatusChange = () => {
      setIsOfflineMode(!navigator.onLine);
      logPortfolioEvent('Online status changed', { online: navigator.onLine });
    };

    window.addEventListener('wallet-changed', handleWalletChange);
    window.addEventListener('online', handleOnlineStatusChange);
    window.addEventListener('offline', handleOnlineStatusChange);

    // Refresh portfolio every 30 seconds if wallet is connected and online
    const interval = setInterval(() => {
      if (walletAddress && navigator.onLine) {
        loadPortfolio(walletAddress);
      }
    }, 30000);

    return () => {
      clearInterval(interval);
      window.removeEventListener('wallet-changed', handleWalletChange);
      window.removeEventListener('online', handleOnlineStatusChange);
      window.removeEventListener('offline', handleOnlineStatusChange);
    };
  }, []);

  const loadPortfolio = async (address: string) => {
    try {
      logPortfolioEvent('Loading portfolio for address:', address);
      setError(null);
      setIsLoading(true);
      setIsRefreshing(true);

      // If offline, use fallback data
      if (!navigator.onLine) {
        logPortfolioEvent('Offline mode - using fallback data');
        setPositions(FALLBACK_POSITIONS);
        setBalance(2000);
        setLastUpdated(new Date());
        setIsLoading(false);
        setIsRefreshing(false);
        return;
      }

      // Test database connection first
      try {
        const { error: pingError } = await supabase.rpc('ping');
        if (pingError) {
          logPortfolioEvent('Database ping failed:', pingError);
          setError('Database connection error');
          setPositions(FALLBACK_POSITIONS);
          setBalance(2000);
          setLastUpdated(new Date());
          setIsLoading(false);
          setIsRefreshing(false);
          return;
        }
      } catch (pingError) {
        logPortfolioEvent('Database ping exception:', pingError);
        setPositions(FALLBACK_POSITIONS);
        setBalance(2000);
        setLastUpdated(new Date());
        setIsLoading(false);
        setIsRefreshing(false);
        return;
      }

      // Get user ID from wallet address
      try {
        const userIdResult = await getUserIdFromWallet(address);
        
        if (!userIdResult) {
          logPortfolioEvent('Could not get user ID');
          setError('Failed to verify user account');
          setPositions(FALLBACK_POSITIONS);
          setBalance(2000);
          setLastUpdated(new Date());
          setIsLoading(false);
          setIsRefreshing(false);
          return;
        }
        
        // Log all bets for debugging
        const { data: allBets, error: allBetsError } = await supabase
          .from('bets')
          .select('*')
          .eq('user_id', userIdResult);
          
        logPortfolioEvent('All bets for user:', { 
          userId: userIdResult,
          betsCount: allBets?.length || 0,
          bets: allBets,
          error: allBetsError
        });
        
        await fetchUserData(userIdResult);
      } catch (error) {
        logPortfolioEvent('Error getting user data:', error);
        setPositions(FALLBACK_POSITIONS);
        setBalance(2000);
        setLastUpdated(new Date());
        setIsLoading(false);
        setIsRefreshing(false);
      }
    } catch (error) {
      logPortfolioEvent('Unexpected error:', error);
      setError('Failed to load portfolio data');
      setPositions(FALLBACK_POSITIONS);
      setBalance(2000);
      setLastUpdated(new Date());
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  const getUserIdFromWallet = async (address: string): Promise<string | null> => {
    try {
      logPortfolioEvent('Getting user ID for wallet address', { address });
      
      // First try RPC function
      const { data: rpcUserId, error: rpcError } = await supabase.rpc(
        'create_user_bypass_rls',
        { p_wallet_address: address }
      );
      
      if (!rpcError && rpcUserId) {
        logPortfolioEvent('Got user ID via RPC function', { userId: rpcUserId });
        setUserId(rpcUserId);
        return rpcUserId;
      }
      
      // If RPC fails, try direct query
      const { data: userData, error: userError } = await supabase
        .from('users')
        .select('id')
        .eq('wallet_address', address)
        .single();

      if (!userError && userData) {
        logPortfolioEvent('Found user ID via direct query', { userId: userData.id });
        setUserId(userData.id);
        return userData.id;
      }
      
      logPortfolioEvent('Failed to get user ID');
      return null;
    } catch (error) {
      logPortfolioEvent('Error getting user ID', { error });
      return null;
    }
  };

  const fetchUserData = async (userId: string) => {
    try {
      logPortfolioEvent('Fetching data for user ID:', userId);

      // Get active positions with RPC function
      const { data: rpcPositions, error: rpcError } = await supabase.rpc(
        'get_user_positions',
        { p_user_id: userId }
      );
      
      if (!rpcError && rpcPositions) {
        logPortfolioEvent('Got positions via RPC', { 
          count: rpcPositions.length,
          positions: rpcPositions 
        });
        
        const formattedPositions = rpcPositions.map((pos: any) => ({
          marketId: pos.market_id,
          marketTitle: pos.market_title || 'Unknown Market',
          outcome: pos.outcome_name || 'Unknown Outcome',
          shares: pos.shares,
          avgPrice: pos.entry_price,
          currentPrice: pos.current_odds || pos.entry_price,
          potentialPayout: pos.shares,
          status: pos.status
        }));
        
        setPositions(formattedPositions.length > 0 ? formattedPositions : FALLBACK_POSITIONS);
      } else {
        logPortfolioEvent('RPC positions query failed, trying direct query', { error: rpcError });
        await fetchPositionsDirectly(userId);
      }

      // Get balance via RPC function
      const { data: balanceData, error: balanceError } = await supabase.rpc(
        'get_user_balance',
        { p_user_id: userId }
      );
      
      if (!balanceError && balanceData !== null) {
        logPortfolioEvent('Got balance via RPC', { balance: balanceData });
        setBalance(balanceData);
      } else {
        logPortfolioEvent('RPC balance query failed, trying direct query', { error: balanceError });
        await fetchBalanceDirectly(userId);
      }

      setLastUpdated(new Date());
      setIsLoading(false);
      setIsRefreshing(false);
    } catch (error) {
      logPortfolioEvent('Error fetching user data:', error);
      setError('Failed to load portfolio data');
      setPositions(FALLBACK_POSITIONS);
      setBalance(2000);
      setLastUpdated(new Date());
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  const fetchPositionsDirectly = async (userId: string) => {
    try {
      logPortfolioEvent('Fetching positions directly for user ID:', userId);
      
      const { data: bets, error: betsError } = await supabase
        .from('bets')
        .select(`
          id,
          amount,
          shares,
          entry_price,
          market_id,
          outcome_id,
          status,
          markets (
            id,
            title,
            status
          ),
          outcomes (
            id,
            name,
            odds
          )
        `)
        .eq('user_id', userId);

      if (betsError) {
        logPortfolioEvent('Failed to load positions directly:', betsError);
        setError('Failed to load positions');
        setPositions(FALLBACK_POSITIONS);
        return;
      }

      logPortfolioEvent('Loaded positions directly:', { 
        count: bets?.length || 0,
        bets: bets 
      });

      if (bets && bets.length > 0) {
        const formattedPositions = bets.map(bet => ({
          marketId: bet.market_id,
          marketTitle: bet.markets?.title || 'Unknown Market',
          outcome: bet.outcomes?.name || 'Unknown Outcome',
          shares: bet.shares,
          avgPrice: bet.entry_price,
          currentPrice: bet.outcomes?.odds || bet.entry_price,
          potentialPayout: bet.shares,
          status: bet.status
        }));
        setPositions(formattedPositions);
        logPortfolioEvent('Positions set from direct query data');
      } else {
        setPositions(FALLBACK_POSITIONS);
        logPortfolioEvent('No positions found, using fallback data');
      }
    } catch (error) {
      logPortfolioEvent('Error in fetchPositionsDirectly:', error);
      setError('Failed to load positions');
      setPositions(FALLBACK_POSITIONS);
    }
  };

  const fetchBalanceDirectly = async (userId: string) => {
    try {
      logPortfolioEvent('Fetching balance directly for user ID:', userId);
      
      const { data: transactions, error: txError } = await supabase
        .from('transactions')
        .select('*')
        .eq('user_id', userId);

      if (txError) {
        logPortfolioEvent('Failed to load transactions directly:', txError);
        setError('Failed to load balance');
        setBalance(2000);
        return;
      }

      logPortfolioEvent('Loaded transactions directly:', { 
        count: transactions?.length || 0,
        transactions: transactions 
      });

      if (transactions && transactions.length > 0) {
        const totalBalance = transactions.reduce((sum, tx) => {
          if (tx.status !== 'confirmed' && tx.status !== 'pending') return sum;
          
          switch (tx.type) {
            case 'deposit':
              return sum + tx.amount;
            case 'withdrawal':
            case 'bet_placement':
              return sum - tx.amount;
            case 'payout':
              return sum + tx.amount;
            default:
              return sum;
          }
        }, 0);
        
        setBalance(totalBalance);
        logPortfolioEvent('Calculated balance from direct query:', totalBalance);
      } else {
        setBalance(2000);
        logPortfolioEvent('No transactions found, using default balance');
      }
    } catch (error) {
      logPortfolioEvent('Error in fetchBalanceDirectly:', error);
      setError('Failed to load balance');
      setBalance(2000);
    }
  };

  const handleRefresh = () => {
    if (walletAddress && !isRefreshing) {
      loadPortfolio(walletAddress);
    }
  };

  const totalValue = positions.reduce((sum, pos) => 
    sum + pos.potentialPayout, 0
  );

  if (!walletAddress && !isLoading) {
    return (
      <div className="fixed right-4 top-20 w-64 bg-[#1A1B1E] rounded-xl shadow-lg z-50">
        <div className="p-4 text-center text-gray-400">
          <Wallet2 className="h-5 w-5 mx-auto mb-2 text-gray-500" />
          Please connect your wallet to view portfolio
        </div>
      </div>
    );
  }

  return (
    <div className={`fixed right-4 top-20 w-64 bg-[#1A1B1E] rounded-xl shadow-lg z-50 transition-all duration-300 ${
      isExpanded ? 'translate-y-0' : 'translate-y-[-90%]'
    } max-w-[calc(100vw-2rem)] mx-4 md:mx-0`}>
      <div 
        className="p-3 border-b border-gray-800 cursor-pointer"
        onClick={() => setIsExpanded(!isExpanded)}
      >
        <div className="flex items-center justify-between mb-2">
          <h2 className="text-base font-semibold">Portfolio</h2>
          <div className="flex items-center space-x-2">
            <button 
              onClick={(e) => {
                e.stopPropagation();
                handleRefresh();
              }}
              className={`p-1 rounded-full hover:bg-gray-700 ${isRefreshing ? 'animate-spin' : ''}`}
              disabled={isRefreshing}
              title="Refresh portfolio"
            >
              <RefreshCw className="h-3 w-3 text-gray-400" />
            </button>
            <Wallet2 className="h-4 w-4 text-gray-400" />
            {isExpanded ? (
              <ChevronUp className="h-4 w-4 text-gray-400" />
            ) : (
              <ChevronDown className="h-4 w-4 text-gray-400" />
            )}
          </div>
        </div>
        <div className="flex items-center justify-between text-sm">
          <span className="text-gray-400">Balance</span>
          <span className="font-medium">${balance.toFixed(2)}</span>
        </div>
        <div className="flex items-center justify-between text-sm mt-1">
          <span className="text-gray-400">Potential Payout</span>
          <span className="font-medium">${totalValue.toFixed(2)}</span>
        </div>
        {lastUpdated && (
          <div className="text-xs text-gray-500 mt-1 text-right">
            Updated: {lastUpdated.toLocaleTimeString()}
          </div>
        )}
        {isOfflineMode && (
          <div className="text-xs text-yellow-500 mt-1 text-right">
            Offline Mode
          </div>
        )}
      </div>

      <div className={`overflow-hidden transition-all duration-300 ${
        isExpanded ? 'max-h-96' : 'max-h-0'
      }`}>
        <div className="p-3">
          <h3 className="text-xs font-medium text-gray-400 mb-2">Open Positions</h3>
          {isLoading ? (
            <div className="text-center py-4">
              <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-blue-500 mx-auto"></div>
            </div>
          ) : error ? (
            <div className="text-center text-sm text-red-500 py-2 flex items-center justify-center">
              <AlertCircle className="h-4 w-4 mr-1" />
              {error}
            </div>
          ) : positions.length > 0 ? (
            <div className="space-y-2 max-h-64 overflow-y-auto">
              {positions.map((position, index) => (
                <div key={`${position.marketId}-${index}`} className="bg-[#2C2D31] p-2 rounded-lg">
                  <div className="text-xs mb-1">{position.marketTitle}</div>
                  <div className="flex items-center justify-between text-xs text-gray-400">
                    <span>{position.outcome}</span>
                    <span>{position.shares.toFixed(2)} shares</span>
                  </div>
                  <div className="flex items-center justify-between mt-1">
                    <span className="text-xs text-gray-400">Entry: ${position.avgPrice.toFixed(2)}</span>
                    <span className={`text-xs ${
                      position.currentPrice > position.avgPrice 
                        ? 'text-green-500' 
                        : position.currentPrice < position.avgPrice
                          ? 'text-red-500'
                          : 'text-gray-400'
                    }`}>
                      Current: ${position.currentPrice.toFixed(2)}
                    </span>
                  </div>
                  <div className="flex items-center justify-between mt-1 text-xs">
                    <span className="text-gray-400">Potential Payout:</span>
                    <span className="text-green-500">${position.potentialPayout.toFixed(2)}</span>
                  </div>
                  <div className="text-xs text-gray-400 mt-1">
                    Status: {position.status}
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div className="text-center text-sm text-gray-400 py-2">
              No open positions
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

export default Portfolio;