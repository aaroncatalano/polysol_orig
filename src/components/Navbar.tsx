import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { Menu, Bell, Wallet2, Trophy, BookOpen, Bitcoin, LogOut as LogOutIcon, X, Settings } from 'lucide-react';
import { connectPhantomWallet, isPhantomInstalled, getConnectedWallet, disconnectWallet } from '../utils/wallet';
import SearchBar from './SearchBar';

const Navbar = () => {
  const [walletAddress, setWalletAddress] = useState<string | null>(null);
  const [isConnecting, setIsConnecting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [showError, setShowError] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  useEffect(() => {
    const checkWalletConnection = async () => {
      try {
        console.log('[Navbar] Checking initial wallet connection');
        const address = await getConnectedWallet();
        if (address) {
          console.log('[Navbar] Found existing connection:', address);
          setWalletAddress(address);
        } else {
          console.log('[Navbar] No active wallet connection');
          setWalletAddress(null);
        }
      } catch (err) {
        console.error('[Navbar] Error checking wallet connection:', err);
        setWalletAddress(null);
      }
    };
    
    checkWalletConnection();

    // Listen for wallet events
    const handleConnect = (publicKey: any) => {
      console.log('[Navbar] Wallet connected event:', publicKey?.toString());
      setWalletAddress(publicKey?.toString());
    };

    const handleDisconnect = () => {
      console.log('[Navbar] Wallet disconnected event');
      setWalletAddress(null);
    };

    const handleAccountChange = (publicKey: any) => {
      console.log('[Navbar] Wallet account changed event:', publicKey?.toString());
      if (publicKey) {
        setWalletAddress(publicKey.toString());
      } else {
        setWalletAddress(null);
      }
    };

    const provider = (window as any).solana;
    if (provider) {
      provider.on('connect', handleConnect);
      provider.on('disconnect', handleDisconnect);
      provider.on('accountChanged', handleAccountChange);
    }

    return () => {
      if (provider) {
        provider.off('connect', handleConnect);
        provider.off('disconnect', handleDisconnect);
        provider.off('accountChanged', handleAccountChange);
      }
    };
  }, []);

  useEffect(() => {
    // Auto-hide error after 5 seconds
    if (error) {
      setShowError(true);
      const timer = setTimeout(() => {
        setShowError(false);
      }, 5000);
      return () => clearTimeout(timer);
    }
  }, [error]);

  const handleConnectWallet = async () => {
    setError(null);
    
    if (!isPhantomInstalled()) {
      console.log('[Navbar] Phantom not installed');
      window.open('https://phantom.app/', '_blank');
      return;
    }

    setIsConnecting(true);
    try {
      console.log('[Navbar] Initiating wallet connection');
      const address = await connectPhantomWallet();
      if (address) {
        console.log('[Navbar] Wallet connected successfully:', address);
        setWalletAddress(address);
      } else {
        console.log('[Navbar] Connection cancelled');
        setError('Connection cancelled');
      }
    } catch (err: any) {
      console.error('[Navbar] Connection error:', err);
      setError(err.message || 'Failed to connect wallet');
    } finally {
      setIsConnecting(false);
    }
  };

  const handleDisconnectWallet = async () => {
    try {
      await disconnectWallet();
      setWalletAddress(null);
    } catch (err: any) {
      console.error('[Navbar] Disconnect error:', err);
      setError(err.message || 'Failed to disconnect wallet');
    }
  };

  const toggleMobileMenu = () => {
    setMobileMenuOpen(!mobileMenuOpen);
  };

  return (
    <nav className="bg-[#1A1B1E] border-b border-gray-800">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16">
          <div className="flex items-center">
            <Link to="/" className="flex items-center">
              <span className="text-2xl font-bold text-white">PolySolMarkets</span>
            </Link>
            <div className="hidden md:flex items-center ml-8 space-x-2">
              <Link 
                to="/sports" 
                className="flex items-center space-x-2 px-3 py-1.5 rounded-lg text-white bg-purple-600/20 hover:bg-purple-600/30 transition-colors"
              >
                <Trophy className="h-4 w-4" />
                <span>Sports</span>
              </Link>
              <Link 
                to="/politics" 
                className="flex items-center space-x-2 px-3 py-1.5 rounded-lg text-white bg-blue-600/20 hover:bg-blue-600/30 transition-colors"
              >
                <Trophy className="h-4 w-4" />
                <span>Politics</span>
              </Link>
              <Link 
                to="/crypto" 
                className="flex items-center space-x-2 px-3 py-1.5 rounded-lg text-white bg-yellow-600/20 hover:bg-yellow-600/30 transition-colors"
              >
                <Bitcoin className="h-4 w-4" />
                <span>Crypto</span>
              </Link>
              <Link 
                to="/learn" 
                className="flex items-center space-x-2 px-3 py-1.5 rounded-lg text-white bg-green-600/20 hover:bg-green-600/30 transition-colors"
              >
                <BookOpen className="h-4 w-4" />
                <span>Learn</span>
              </Link>
              <Link 
                to="/admin" 
                className="flex items-center space-x-2 px-3 py-2 rounded-lg text-white bg-gray-600/20 hover:bg-gray-600/30 transition-colors"
                onClick={() => setMobileMenuOpen(false)}
              >
                <Settings className="h-4 w-4" />
                <span>Admin</span>
              </Link>
              <Link 
                to="/admin" 
                className="flex items-center space-x-2 px-3 py-1.5 rounded-lg text-white bg-gray-600/20 hover:bg-gray-600/30 transition-colors"
              >
                <Settings className="h-4 w-4" />
                <span>Admin</span>
              </Link>
            </div>
          </div>

          <div className="hidden md:block w-96">
            <SearchBar />
          </div>

          <div className="flex items-center space-x-4">
            <button className="p-2 rounded-lg hover:bg-gray-800">
              <Bell className="h-5 w-5 text-gray-400" />
            </button>
            {walletAddress ? (
              <div className="flex items-center space-x-2">
                <span className="text-green-500 text-sm hidden md:inline">Connected</span>
                <div className="relative group">
                  <button 
                    className="flex items-center space-x-2 px-4 py-2 rounded-lg bg-purple-600/30 hover:bg-purple-600/40 transition-colors"
                  >
                    <Wallet2 className="h-5 w-5" />
                    <span>{`${walletAddress.slice(0, 4)}...${walletAddress.slice(-4)}`}</span>
                  </button>
                  <div className="absolute right-0 mt-2 w-48 bg-[#2C2D31] rounded-lg shadow-lg py-1 z-10 hidden group-hover:block">
                    <button
                      onClick={handleDisconnectWallet}
                      className="flex items-center w-full px-4 py-2 text-sm text-gray-300 hover:bg-gray-700"
                    >
                      <LogOutIcon className="h-4 w-4 mr-2" />
                      Disconnect Wallet
                    </button>
                  </div>
                </div>
              </div>
            ) : (
              <button 
                onClick={handleConnectWallet}
                disabled={isConnecting}
                className={`flex items-center space-x-2 px-4 py-2 rounded-lg transition-colors ${
                  isConnecting 
                    ? 'bg-gray-600 cursor-not-allowed' 
                    : 'bg-blue-600 hover:bg-blue-700'
                }`}
              >
                <Wallet2 className="h-5 w-5" />
                <span>
                  {isConnecting 
                    ? 'Connecting...' 
                    : 'Connect Wallet'
                  }
                </span>
              </button>
            )}
            {showError && error && (
              <div className="absolute top-20 right-4 bg-red-500/10 text-red-500 px-4 py-2 rounded-lg text-sm">
                {error}
              </div>
            )}
            <button 
              className="md:hidden p-2 rounded-lg hover:bg-gray-800"
              onClick={toggleMobileMenu}
            >
              {mobileMenuOpen ? (
                <X className="h-6 w-6 text-gray-400" />
              ) : (
                <Menu className="h-6 w-6 text-gray-400" />
              )}
            </button>
          </div>
        </div>
      </div>

      {/* Mobile menu */}
      {mobileMenuOpen && (
        <div className="md:hidden bg-[#1A1B1E] border-t border-gray-800 py-2 px-4">
          <div className="flex flex-col space-y-2">
            <Link 
              to="/sports" 
              className="flex items-center space-x-2 px-3 py-2 rounded-lg text-white bg-purple-600/20 hover:bg-purple-600/30 transition-colors"
              onClick={() => setMobileMenuOpen(false)}
            >
              <Trophy className="h-4 w-4" />
              <span>Sports</span>
            </Link>
            <Link 
              to="/politics" 
              className="flex items-center space-x-2 px-3 py-2 rounded-lg text-white bg-blue-600/20 hover:bg-blue-600/30 transition-colors"
              onClick={() => setMobileMenuOpen(false)}
            >
              <Trophy className="h-4 w-4" />
              <span>Politics</span>
            </Link>
            <Link 
              to="/crypto" 
              className="flex items-center space-x-2 px-3 py-2 rounded-lg text-white bg-yellow-600/20 hover:bg-yellow-600/30 transition-colors"
              onClick={() => setMobileMenuOpen(false)}
            >
              <Bitcoin className="h-4 w-4" />
              <span>Crypto</span>
            </Link>
            <Link 
              to="/learn" 
              className="flex items-center space-x-2 px-3 py-2 rounded-lg text-white bg-green-600/20 hover:bg-green-600/30 transition-colors"
              onClick={() => setMobileMenuOpen(false)}
            >
              <BookOpen className="h-4 w-4" />
              <span>Learn</span>
            </Link>
            <div className="pt-2">
              <SearchBar />
            </div>
          </div>
        </div>
      )}
    </nav>
  );
};

export default Navbar;