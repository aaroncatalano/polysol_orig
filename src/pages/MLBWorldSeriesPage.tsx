import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Trophy, Info } from 'lucide-react';
import { supabase } from '../utils/database';
import BetConfirmationModal from '../components/BetConfirmationModal';
import TransactionStatus from '../components/TransactionStatus';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';

// Fallback data for when database connection fails
const FALLBACK_OUTCOMES = [
  { name: 'Los Angeles Dodgers', odds: 0.24 },
  { name: 'Atlanta Braves', odds: 0.11 },
  { name: 'New York Yankees', odds: 0.08 },
  { name: 'New York Mets', odds: 0.08 },
  { name: 'Philadelphia Phillies', odds: 0.07 },
  { name: 'Houston Astros', odds: 0.05 },
  { name: 'Baltimore Orioles', odds: 0.05 },
  { name: 'Boston Red Sox', odds: 0.04 },
  { name: 'Seattle Mariners', odds: 0.03 },
  { name: 'Arizona Diamondbacks', odds: 0.03 },
  { name: 'Other', odds: 0.22 }
];

const MLBWorldSeriesPage = () => {
  const [selectedOutcome, setSelectedOutcome] = useState('');
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('');
  const [isLoading, setIsLoading] = useState(true);
  const [outcomes, setOutcomes] = useState<Array<{ name: string; odds: number }>>(FALLBACK_OUTCOMES);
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
        console.log('Fetching MLB World Series market data...');
        
        setIsLoading(true);
        const { data: market, error: marketError } = await supabase
          .from('markets')
          .select(`
            id,
            title,
            volume,
            outcomes (
              id,
              name,
              odds,
              status
            )
          `)
          .eq('title', 'World Series Champion 2025')
          .maybeSingle();

        if (marketError) {
          console.error('Error fetching market:', marketError);
          // Continue with fallback data
          setVolume('$5.0M');
          setSelectedOutcome(FALLBACK_OUTCOMES[0].name);
          setIsLoading(false);
          return;
        }
        
        if (market) {
          console.log('Found MLB World Series market:', market);
          setMarketId(market.id);
          setVolume(formatVolume(market.volume));
          
          if (market.outcomes && market.outcomes.length > 0) {
            const activeOutcomes = market.outcomes.filter(o => o.status === 'active');
            if (activeOutcomes.length > 0) {
              setOutcomes(activeOutcomes);
              setSelectedOutcome(activeOutcomes[0].name);
            } else {
              console.log('No active outcomes found, using fallback');
              setOutcomes(FALLBACK_OUTCOMES);
              setSelectedOutcome(FALLBACK_OUTCOMES[0].name);
            }
          } else {
            console.log('No outcomes found, using fallback');
            setOutcomes(FALLBACK_OUTCOMES);
            setSelectedOutcome(FALLBACK_OUTCOMES[0].name);
          }
        } else {
          console.log('No market found, using fallback data');
          setVolume('$5.0M');
          setSelectedOutcome(FALLBACK_OUTCOMES[0].name);
        }
      } catch (err: any) {
        console.error('Error fetching market:', err);
        setError('Failed to load market data');
        setVolume('$5.0M');
        setSelectedOutcome(FALLBACK_OUTCOMES[0].name);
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
    if (!parsedAmount || parsedAmount <= 0) {
      setError('Please enter a valid amount');
      return;
    }
    setError(null);
    setIsConfirmationOpen(true);
  };

  const handleBetConfirm = async () => {
    if (!selectedOutcome) {
      setError('Please select a team');
      return;
    }
    
    try {
      setIsProcessing(true);
      setTransactionStatus({
        isOpen: true,
        status: 'processing',
        message: 'Processing your bet...'
      });

      await placeBet({
        marketId: marketId || 'mlb-world-series-2025',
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
    } catch (error: any) {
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
      <Link to="/sports" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Sports
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1566577739112-5180d4bf9390?auto=format&fit=crop&w=1200&q=80"
              alt="MLB World Series"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <div className="flex items-center mb-4">
              <Trophy className="h-6 w-6 text-yellow-500 mr-2" />
              <h1 className="text-2xl font-bold">World Series Champion 2025</h1>
            </div>
            <p className="text-gray-400 mb-6">
              Which team will win the 2025 MLB World Series? Market resolves based on the official MLB World Series champion.
            </p>
            <div className="flex items-center justify-between text-sm text-gray-400">
              <span>Resolution Date: November 1, 2025</span>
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
              <li>Market resolves based on the winner of the 2025 MLB World Series</li>
              <li>If the season is cancelled, all bets will be refunded</li>
              <li>Resolution source: Official MLB announcement</li>
              <li>Teams must participate in the tournament for bets to be valid</li>
            </ul>
          </div>
        </div>

        <div className="lg:col-span-1">
          <div className="bg-[#1A1B1E] rounded-xl p-6 sticky top-6">
            <h2 className="text-xl font-semibold mb-6">Place Your Bet</h2>
            
            {error && (
              <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-4">
                <div className="flex items-center">
                  <Info className="h-5 w-5 mr-2 flex-shrink-0" />
                  {error}
                </div>
              </div>
            )}
            
            {!marketId && !isLoading && (
              <div className="bg-yellow-500/10 text-yellow-500 p-4 rounded-lg mb-4">
                <div className="flex items-center">
                  <Info className="h-5 w-5 mr-2 flex-shrink-0" />
                  Using demo data - market not found in database
                </div>
              </div>
            )}
            
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-400 mb-2">
                  Select Team
                </label>
                <div className="space-y-2 max-h-96 overflow-y-auto">
                  {outcomes.map(outcome => (
                    <button
                      key={outcome.name}
                      className={`w-full p-3 rounded-lg border transition-colors ${
                        selectedOutcome === outcome.name
                          ? 'bg-blue-600 border-blue-500'
                          : 'border-gray-600 hover:border-gray-500'
                      }`}
                      onClick={() => setSelectedOutcome(outcome.name)}
                    >
                      <div className="flex justify-between items-center">
                        <span>{outcome.name}</span>
                        <span className="text-sm">{(outcome.odds * 100).toFixed(1)}%</span>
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
                {isProcessing ? 'Processing...' : !selectedOutcome ? 'Select a Team' : 'Place Bet'}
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

export default MLBWorldSeriesPage;