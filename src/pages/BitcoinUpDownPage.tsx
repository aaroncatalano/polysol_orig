import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Bitcoin, TrendingUp, TrendingDown } from 'lucide-react';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';
import { supabase } from '../utils/database';
import TransactionStatus from '../components/TransactionStatus';

const BitcoinUpDownPage = () => {
  const [selectedOutcome, setSelectedOutcome] = useState('');
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('');
  const [isLoading, setIsLoading] = useState(true);
  const [outcomes, setOutcomes] = useState<Array<{ name: string; odds: number }>>([
    { name: 'Up', odds: 0.52 },
    { name: 'Down', odds: 0.48 }
  ]);
  const [currentPrice, setCurrentPrice] = useState<string | null>(null);
  const [debugInfo, setDebugInfo] = useState<any>(null);
  const [transactionStatus, setTransactionStatus] = useState<{
    isOpen: boolean;
    status: 'processing' | 'success' | 'error';
    message: string;
  }>({
    isOpen: false,
    status: 'processing',
    message: ''
  });

  useEffect(() => {
    const fetchMarketData = async () => {
      try {
        setIsLoading(true);
        
        // Fetch current Bitcoin price
        try {
          const response = await fetch('https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd');
          const data = await response.json();
          if (data && data.bitcoin && data.bitcoin.usd) {
            setCurrentPrice(`$${data.bitcoin.usd.toLocaleString()}`);
          }
        } catch (priceError) {
          console.error('Error fetching Bitcoin price:', priceError);
        }

        // First try with the new title format
        const { data: market, error: marketError } = await supabase
          .from('markets')
          .select(`
            id,
            volume,
            outcomes (
              id,
              name,
              odds
            )
          `)
          .eq('title', 'Bitcoin Price Direction on May 12')
          .maybeSingle();

        if (marketError) {
          console.error('Error fetching market with new title:', marketError);
          throw marketError;
        }
        
        if (market) {
          console.log('Found market with new title match:', market);
          setMarketId(market.id);
          setVolume(formatVolume(market.volume));
          if (market.outcomes && market.outcomes.length > 0) {
            setOutcomes(market.outcomes);
            setSelectedOutcome(market.outcomes[0].name);
            
            // Debug info
            setDebugInfo({
              marketId: market.id,
              outcomes: market.outcomes
            });
          } else {
            console.error('Market found but no outcomes available');
            setDebugInfo({
              marketId: market.id,
              outcomes: 'No outcomes found'
            });
          }
        } else {
          // Try with old title as fallback
          console.log('No match with new title, trying old title');
          const { data: oldMarket, error: oldMarketError } = await supabase
            .from('markets')
            .select(`
              id,
              volume,
              outcomes (
                id,
                name,
                odds
              )
            `)
            .eq('title', 'Bitcoin Up or Down on May 12?')
            .maybeSingle();

          if (oldMarketError) {
            console.error('Error fetching market with old title:', oldMarketError);
            throw oldMarketError;
          }
          
          if (oldMarket) {
            console.log('Found market with old title match:', oldMarket);
            setMarketId(oldMarket.id);
            setVolume(formatVolume(oldMarket.volume));
            if (oldMarket.outcomes && oldMarket.outcomes.length > 0) {
              setOutcomes(oldMarket.outcomes);
              setSelectedOutcome(oldMarket.outcomes[0].name);
              
              // Debug info
              setDebugInfo({
                marketId: oldMarket.id,
                outcomes: oldMarket.outcomes
              });
            }
          } else {
            // Try with LIKE query as fallback
            console.log('No exact match found, trying LIKE query');
            const { data: likeMarkets, error: likeError } = await supabase
              .from('markets')
              .select(`
                id,
                title,
                volume,
                outcomes (
                  id,
                  name,
                  odds
                )
              `)
              .ilike('title', '%Bitcoin%Up or Down%')
              .eq('category', 'crypto')
              .eq('status', 'active');

            if (likeError) {
              console.error('Error with LIKE query:', likeError);
              throw likeError;
            }

            if (likeMarkets && likeMarkets.length > 0) {
              const bestMatch = likeMarkets[0];
              console.log('Found market with LIKE query:', bestMatch);
              setMarketId(bestMatch.id);
              setVolume(formatVolume(bestMatch.volume));
              if (bestMatch.outcomes && bestMatch.outcomes.length > 0) {
                setOutcomes(bestMatch.outcomes);
                setSelectedOutcome(bestMatch.outcomes[0].name);
                
                // Debug info
                setDebugInfo({
                  marketId: bestMatch.id,
                  outcomes: bestMatch.outcomes
                });
              }
            } else {
              console.log('No markets found with LIKE query, using fallback data');
              setMarketId('a4fab91b-8f18-4c7d-815e-e83441e305fb'); // Fallback ID
              setVolume('$1.25M');
              
              // Debug info
              setDebugInfo({
                marketId: 'a4fab91b-8f18-4c7d-815e-e83441e305fb',
                outcomes: 'Using fallback data'
              });
            }
          }
        }
      } catch (err: any) {
        console.error('Error fetching market:', err);
        setError('Failed to load market data. Please try again later.');
      } finally {
        setIsLoading(false);
      }
    };

    fetchMarketData();
  }, []);

  const formatVolume = (volume: number): string => {
    if (volume >= 1000000) {
      return `$${(volume / 1000000).toFixed(2)}M`;
    } else if (volume >= 1000) {
      return `$${(volume / 1000).toFixed(1)}K`;
    }
    return `$${volume.toFixed(2)}`;
  };

  const selectedOdds = outcomes.find(o => o.name === selectedOutcome)?.odds || 0;
  const parsedAmount = parseFloat(amount) || 0;
  const estimatedShares = calculateEstimatedShares(parsedAmount, selectedOdds);
  const tradingFee = parsedAmount * TRADING_FEE;

  const handleBetSubmit = () => {
    if (!marketId) {
      setError('Market not found');
      return;
    }
    if (!selectedOutcome) {
      setError('Please select an outcome (Up or Down)');
      return;
    }
    if (!parsedAmount || parsedAmount <= 0) {
      setError('Please enter a valid amount');
      return;
    }
    setError(null);
    setIsConfirmationOpen(true);
  };

  const handleBetConfirm = async () => {
    if (!marketId || !selectedOutcome) return;
    
    try {
      setIsProcessing(true);
      setTransactionStatus({
        isOpen: true,
        status: 'processing',
        message: 'Processing your bet...'
      });

      // Log debug info before placing bet
      console.log('Placing bet with:', {
        marketId,
        outcome: selectedOutcome,
        amount: parsedAmount,
        odds: selectedOdds
      });

      await placeBet({
        marketId,
        outcome: selectedOutcome,
        amount: parsedAmount,
        odds: selectedOdds,
        estimatedPayout: estimatedShares
      });

      setTransactionStatus({
        isOpen: true,
        status: 'success',
        message: 'Your bet has been placed successfully!'
      });

      setAmount('');
      setIsConfirmationOpen(false);
      
      // Refresh volume data after successful bet
      const { data: updatedMarket } = await supabase
        .from('markets')
        .select('volume')
        .eq('id', marketId)
        .single();
        
      if (updatedMarket) {
        setVolume(formatVolume(updatedMarket.volume));
      }
    } catch (error: any) {
      console.error('Bet placement error:', error);
      setTransactionStatus({
        isOpen: true,
        status: 'error',
        message: error.message || 'Failed to place bet'
      });
    } finally {
      setIsProcessing(false);
    }
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <Link to="/crypto" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Crypto Markets
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=1200&q=80"
              alt="Bitcoin Chart"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <div className="flex items-center mb-4">
              <Bitcoin className="h-6 w-6 text-yellow-500 mr-2" />
              <h1 className="text-2xl font-bold">Bitcoin Price Direction on May 12</h1>
            </div>
            <p className="text-gray-400 mb-6">
              Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Up" if the price is higher, and "Down" if the price is lower.
            </p>
            <div className="flex flex-col md:flex-row md:items-center justify-between text-sm text-gray-400 space-y-2 md:space-y-0">
              <span>Resolution Date: May 12, 2024</span>
              {currentPrice && (
                <span className="bg-[#2C2D31] px-3 py-1 rounded-full">
                  Current Price: {currentPrice}
                </span>
              )}
              {isLoading ? (
                <span className="animate-pulse bg-gray-700 h-5 w-20 rounded"></span>
              ) : (
                <span>Volume: {volume}</span>
              )}
            </div>
          </div>

          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-4">Market Rules</h2>
            <ul className="list-disc list-inside text-gray-400 space-y-2">
              <li>Market resolves based on the price difference between 00:00:00 UTC and 23:59:59 UTC on May 12, 2024</li>
              <li>Price will be determined by the volume-weighted average price across major exchanges (Binance, Coinbase, Kraken)</li>
              <li>If the price is exactly the same (to 2 decimal places), the market will be voided and all bets refunded</li>
              <li>Resolution source: CoinGecko API</li>
              <li>All times are in UTC</li>
            </ul>
          </div>
          
          {debugInfo && (
            <div className="bg-[#1A1B1E] rounded-xl p-6 mt-4">
              <h2 className="text-xl font-semibold mb-4">Debug Information</h2>
              <div className="bg-[#2C2D31] p-4 rounded-lg overflow-auto">
                <pre className="text-xs text-gray-400">
                  {JSON.stringify(debugInfo, null, 2)}
                </pre>
              </div>
            </div>
          )}
        </div>

        <div className="lg:col-span-1">
          <div className="bg-[#1A1B1E] rounded-xl p-6 sticky top-6">
            <h2 className="text-xl font-semibold mb-6">Place Your Bet</h2>
            
            {error && (
              <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-4">
                {error}
              </div>
            )}
            
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-400 mb-2">
                  Select Outcome
                </label>
                <div className="space-y-2">
                  {outcomes.map(outcome => (
                    <button
                      key={outcome.name}
                      className={`w-full p-3 rounded-lg border transition-colors ${
                        selectedOutcome === outcome.name
                          ? outcome.name === 'Up' 
                            ? 'bg-green-600/30 border-green-500' 
                            : 'bg-red-600/30 border-red-500'
                          : 'border-gray-600 hover:border-gray-500'
                      }`}
                      onClick={() => setSelectedOutcome(outcome.name)}
                    >
                      <div className="flex justify-between items-center">
                        <div className="flex items-center">
                          {outcome.name === 'Up' ? (
                            <TrendingUp className="h-4 w-4 text-green-500 mr-2" />
                          ) : (
                            <TrendingDown className="h-4 w-4 text-red-500 mr-2" />
                          )}
                          <span>{outcome.name}</span>
                        </div>
                        <span className="text-sm">{(outcome.odds * 100).toFixed(0)}%</span>
                      </div>
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <label className="block text-sm font-medium text-gray-400 mb-2">
                  Amount (USDC)
                </label>
                <input
                  type="number"
                  className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg"
                  placeholder="0.00"
                  value={amount}
                  onChange={(e) => setAmount(e.target.value)}
                  min="0"
                  step="0.01"
                />
              </div>

              <button 
                className={`w-full py-3 rounded-lg transition-colors ${
                  isProcessing || !selectedOutcome
                    ? 'bg-gray-600 cursor-not-allowed'
                    : 'bg-blue-600 hover:bg-blue-700'
                }`}
                onClick={handleBetSubmit}
                disabled={isProcessing || !selectedOutcome}
              >
                {isProcessing ? 'Processing...' : 'Place Bet'}
              </button>

              <div className="text-sm text-gray-400">
                <div className="flex items-center justify-between mb-2">
                  <span>Estimated Shares</span>
                  <span>{estimatedShares.toFixed(2)}</span>
                </div>
                <div className="flex items-center justify-between">
                  <span>Trading Fee (4%)</span>
                  <span>{tradingFee.toFixed(2)} USDC</span>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <BetConfirmationModal
        isOpen={isConfirmationOpen}
        onClose={() => setIsConfirmationOpen(false)}
        onConfirm={handleBetConfirm}
        betDetails={{
          outcome: selectedOutcome,
          amount: parsedAmount,
          estimatedShares,
          tradingFee
        }}
      />

      <TransactionStatus
        isOpen={transactionStatus.isOpen}
        status={transactionStatus.status}
        message={transactionStatus.message}
        onClose={() => setTransactionStatus(prev => ({ ...prev, isOpen: false }))}
      />
    </div>
  );
};

export default BitcoinUpDownPage;