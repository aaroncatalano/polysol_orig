import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Vote } from 'lucide-react';
import { supabase } from '../utils/database';
import BetConfirmationModal from '../components/BetConfirmationModal';
import TransactionStatus from '../components/TransactionStatus';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';

// Fallback data for when database connection fails
const FALLBACK_OUTCOMES = [
  { name: 'Matteo Zuppi', odds: 0.22 },
  { name: 'Luis Antonio Tagle', odds: 0.18 },
  { name: 'Peter Turkson', odds: 0.12 },
  { name: 'Pietro Parolin', odds: 0.10 },
  { name: 'Robert Sarah', odds: 0.08 },
  { name: 'Christoph Schönborn', odds: 0.07 },
  { name: 'Marc Ouellet', odds: 0.06 },
  { name: 'Péter Erdő', odds: 0.05 },
  { name: 'Sean Patrick O\'Malley', odds: 0.04 },
  { name: 'Angelo Scola', odds: 0.03 },
  { name: 'Other', odds: 0.05 }
];

const NextPopeEvent = () => {
  const [selectedOutcome, setSelectedOutcome] = useState(FALLBACK_OUTCOMES[0].name);
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('$3.8M');
  const [outcomes, setOutcomes] = useState(FALLBACK_OUTCOMES);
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
        const { data: market, error: marketError } = await supabase
          .from('markets')
          .select(`
            id,
            volume,
            outcomes (
              name,
              odds
            )
          `)
          .eq('title', 'Who will be the next Pope?')
          .single();

        if (marketError) throw marketError;
        if (market) {
          setMarketId(market.id);
          setVolume(formatVolume(market.volume));
          if (market.outcomes && market.outcomes.length > 0) {
            setOutcomes(market.outcomes);
            setSelectedOutcome(market.outcomes[0].name);
          }
        }
      } catch (err: any) {
        console.error('Error fetching market:', err);
        // Continue with fallback data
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
    try {
      setIsProcessing(true);
      setTransactionStatus({
        isOpen: true,
        status: 'processing',
        message: 'Processing your bet...'
      });

      await placeBet({
        marketId: marketId || 'fallback-id',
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
      <Link to="/politics" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Politics
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.pexels.com/photos/1797158/pexels-photo-1797158.jpeg?auto=compress&cs=tinysrgb&w=1200"
              alt="Italian Flag"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <div className="flex items-center mb-4">
              <Vote className="h-6 w-6 text-blue-500 mr-2" />
              <h1 className="text-2xl font-bold">Who will be the next Pope?</h1>
            </div>
            <p className="text-gray-400 mb-6">
              Who will be elected as the next Pope of the Catholic Church? Market resolves based on the official announcement from the Vatican following a papal conclave.
            </p>
            <div className="flex items-center justify-between text-sm text-gray-400">
              <span>Resolution Date: December 31, 2026</span>
              <span>Volume: {volume}</span>
            </div>
          </div>

          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-4">Market Rules</h2>
            <ul className="list-disc list-inside text-gray-400 space-y-2">
              <li>Market resolves based on the official announcement from the Vatican</li>
              <li>If Pope Francis remains in office past December 31, 2026, market will be extended</li>
              <li>If a cardinal not listed becomes Pope, market resolves to "Other"</li>
              <li>If a listed cardinal changes his name upon becoming Pope, market still resolves to his cardinal name</li>
              <li>Market will be resolved promptly after the official announcement</li>
            </ul>
          </div>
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
                  Select Cardinal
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
                  isProcessing
                    ? 'bg-gray-600 cursor-not-allowed'
                    : 'bg-blue-600 hover:bg-blue-700'
                }`}
                onClick={handleBetSubmit}
                disabled={isProcessing}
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

export default NextPopeEvent;