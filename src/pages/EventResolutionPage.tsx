import React, { useState, useEffect } from 'react';
import { supabase } from '../utils/database';
import { manuallyResolveMarket } from '../utils/event-resolution';
import { AlertCircle, CheckCircle, Clock, RefreshCw } from 'lucide-react';

const EventResolutionPage = () => {
  const [markets, setMarkets] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedMarket, setSelectedMarket] = useState<string | null>(null);
  const [selectedOutcome, setSelectedOutcome] = useState<string | null>(null);
  const [outcomes, setOutcomes] = useState<any[]>([]);
  const [resolutionSource, setResolutionSource] = useState('');
  const [resolving, setResolving] = useState(false);
  const [success, setSuccess] = useState<string | null>(null);

  useEffect(() => {
    loadMarkets();
  }, []);

  const loadMarkets = async () => {
    try {
      setLoading(true);
      setError(null);
      
      // Get markets that have ended but are not resolved
      const { data, error } = await supabase
        .from('markets')
        .select('id, title, category, end_time')
        .eq('status', 'active')
        .lt('end_time', new Date().toISOString())
        .order('end_time', { ascending: false });
      
      if (error) throw error;
      
      setMarkets(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const loadOutcomes = async (marketId: string) => {
    try {
      setSelectedMarket(marketId);
      setSelectedOutcome(null);
      
      const { data, error } = await supabase
        .from('outcomes')
        .select('id, name, odds')
        .eq('market_id', marketId)
        .order('odds', { ascending: false });
      
      if (error) throw error;
      
      setOutcomes(data || []);
    } catch (err: any) {
      setError(err.message);
    }
  };

  const handleResolve = async () => {
    if (!selectedMarket || !selectedOutcome || !resolutionSource) {
      setError('Please select a market, outcome, and provide a resolution source');
      return;
    }
    
    try {
      setResolving(true);
      setError(null);
      setSuccess(null);
      
      // Get admin ID (in a real app, this would be the authenticated admin)
      const adminWalletAddress = 'admin_wallet_address'; // Mock admin address
      
      // Get admin user ID
      const { data: adminUser, error: adminError } = await supabase
        .from('users')
        .select('id')
        .eq('wallet_address', adminWalletAddress)
        .single();
      
      if (adminError || !adminUser) {
        throw new Error('Admin user not found');
      }
      
      // Resolve the market
      await manuallyResolveMarket(
        selectedMarket,
        selectedOutcome,
        adminUser.id,
        resolutionSource
      );
      
      setSuccess('Market resolved successfully! Payouts have been processed.');
      
      // Reload markets
      await loadMarkets();
      
      // Clear selections
      setSelectedMarket(null);
      setSelectedOutcome(null);
      setOutcomes([]);
      setResolutionSource('');
    } catch (err: any) {
      setError(err.message);
    } finally {
      setResolving(false);
    }
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <div className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold">Event Resolution</h1>
        <button
          onClick={loadMarkets}
          className="flex items-center space-x-2 px-4 py-2 bg-gray-700 hover:bg-gray-600 rounded-lg transition-colors"
          disabled={loading}
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          <span>Refresh</span>
        </button>
      </div>
      
      {error && (
        <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-6 flex items-center">
          <AlertCircle className="h-5 w-5 mr-2" />
          {error}
        </div>
      )}
      
      {success && (
        <div className="bg-green-500/10 text-green-500 p-4 rounded-lg mb-6 flex items-center">
          <CheckCircle className="h-5 w-5 mr-2" />
          {success}
        </div>
      )}
      
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-1">
          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-4">Markets Ready for Resolution</h2>
            
            {loading ? (
              <div className="flex justify-center py-8">
                <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-500"></div>
              </div>
            ) : markets.length === 0 ? (
              <div className="text-center py-8 text-gray-400">
                <Clock className="h-12 w-12 mx-auto mb-2 text-gray-500" />
                <p>No markets are ready for resolution</p>
              </div>
            ) : (
              <div className="space-y-2 max-h-[600px] overflow-y-auto">
                {markets.map(market => (
                  <button
                    key={market.id}
                    className={`w-full text-left p-4 rounded-lg transition-colors ${
                      selectedMarket === market.id
                        ? 'bg-blue-600/20 border border-blue-500'
                        : 'bg-[#2C2D31] hover:bg-[#3C3D41]'
                    }`}
                    onClick={() => loadOutcomes(market.id)}
                  >
                    <h3 className="font-medium">{market.title}</h3>
                    <div className="flex justify-between text-sm text-gray-400 mt-1">
                      <span>{market.category}</span>
                      <span>Ended: {new Date(market.end_time).toLocaleDateString()}</span>
                    </div>
                  </button>
                ))}
              </div>
            )}
          </div>
        </div>
        
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-6">Resolve Market</h2>
            
            {!selectedMarket ? (
              <div className="text-center py-8 text-gray-400">
                <p>Select a market from the list to resolve</p>
              </div>
            ) : (
              <div className="space-y-6">
                <div>
                  <h3 className="text-lg font-medium mb-4">Select Winning Outcome</h3>
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                    {outcomes.map(outcome => (
                      <button
                        key={outcome.id}
                        className={`p-4 rounded-lg transition-colors ${
                          selectedOutcome === outcome.id
                            ? 'bg-green-600/20 border border-green-500'
                            : 'bg-[#2C2D31] hover:bg-[#3C3D41]'
                        }`}
                        onClick={() => setSelectedOutcome(outcome.id)}
                      >
                        <div className="flex justify-between items-center">
                          <span className="font-medium">{outcome.name}</span>
                          <span className="text-sm text-gray-400">{(outcome.odds * 100).toFixed(0)}%</span>
                        </div>
                      </button>
                    ))}
                  </div>
                </div>
                
                <div>
                  <label className="block text-sm font-medium text-gray-400 mb-2">
                    Resolution Source
                  </label>
                  <input
                    type="text"
                    className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg"
                    placeholder="e.g., Official Premier League results"
                    value={resolutionSource}
                    onChange={(e) => setResolutionSource(e.target.value)}
                  />
                </div>
                
                <button
                  onClick={handleResolve}
                  disabled={!selectedOutcome || !resolutionSource || resolving}
                  className={`w-full py-3 rounded-lg transition-colors ${
                    !selectedOutcome || !resolutionSource || resolving
                      ? 'bg-gray-600 cursor-not-allowed'
                      : 'bg-green-600 hover:bg-green-700'
                  }`}
                >
                  {resolving ? 'Processing...' : 'Resolve Market & Process Payouts'}
                </button>
                
                <div className="bg-[#2C2D31] p-4 rounded-lg text-sm">
                  <h4 className="font-medium mb-2">Resolution Process:</h4>
                  <ol className="list-decimal list-inside space-y-1 text-gray-400">
                    <li>Market status will be updated to "resolved"</li>
                    <li>Selected outcome will be marked as the winner</li>
                    <li>All bets on the winning outcome will be paid out</li>
                    <li>Each share is worth $1.00 USDC when correct</li>
                    <li>Payouts will be processed automatically</li>
                    <li>Transaction records will be created for all payouts</li>
                  </ol>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

export default EventResolutionPage;