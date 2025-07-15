import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Info } from 'lucide-react';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';
import { supabase } from '../utils/database';
import TransactionStatus from '../components/TransactionStatus';

const OUTCOMES = [
  { name: 'UConn', odds: 0.20 },
  { name: 'Houston', odds: 0.15 },
  { name: 'Purdue', odds: 0.12 },
  { name: 'Tennessee', odds: 0.10 },
  { name: 'Arizona', odds: 0.08 },
  { name: 'North Carolina', odds: 0.08 },
  { name: 'Duke', odds: 0.07 },
  { name: 'Kansas', odds: 0.07 },
  { name: 'Kentucky', odds: 0.07 },
  { name: 'Field', odds: 0.06 }
];

const NCAATournamentEvent = () => {
  const [selectedOutcome, setSelectedOutcome] = useState(OUTCOMES[0].name);
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('');
  const [isLoading, setIsLoading] = useState(true);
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
        const { data: market, error: marketError } = await supabase
          .from('markets')
          .select('id, volume')
          .eq('title', '2025 NCAA Tournament Winner')
          .single();

        if (marketError) {
          if (marketError.code === 'PGRST116') {
            const { data: newMarket, error: createError } = await supabase
              .from('markets')
              .insert({
                title: '2025 NCAA Tournament Winner',
                description: 'Which team will win the 2025 NCAA Men\'s Basketball Tournament?',
                category: 'sports',
                start_time: new Date().toISOString(),
                end_time: '2025-04-08T23:59:59Z',
                status: 'active'
              })
              .select()
              .single();

            if (createError) throw createError;
            setMarketId(newMarket.id);
            setVolume('$0');

            const outcomesData = OUTCOMES.map(outcome => ({
              market_id: newMarket.id,
              name: outcome.name,
              odds: outcome.odds,
              status: 'active'
            }));

            const { error: outcomesError } = await supabase
              .from('outcomes')
              .insert(outcomesData);

            if (outcomesError) throw outcomesError;
          } else {
            throw marketError;
          }
        } else {
          setMarketId(market.id);
          setVolume(formatVolume(market.volume));
        }
        setIsLoading(false);
      } catch (err: any) {
        console.error('Error fetching market:', err);
        setError(err.message);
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

  const selectedOdds = OUTCOMES.find(o => o.name === selectedOutcome)?.odds || 0;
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
    if (!marketId) return;
    
    try {
      setIsProcessing(true);
      setTransactionStatus({
        isOpen: true,
        status: 'processing',
        message: 'Processing your bet...'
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
              src="https://images.unsplash.com/photo-1546519638-68e109498ffc?auto=format&fit=crop&w=1200&q=80"
              alt="NCAA Tournament"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <h1 className="text-2xl font-bold mb-4">2025 NCAA Tournament Winner</h1>
            <p className="text-gray-400 mb-6">
              Which team will win the 2025 NCAA Men's Basketball Tournament? Market resolves based on the official NCAA tournament champion.
            </p>
            <div className="flex items-center justify-between text-sm text-gray-400">
              <span>Resolution Date: April 8, 2025</span>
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
              <li>Market will resolve based on the official NCAA tournament champion</li>
              <li>If tournament is cancelled, market will be voided</li>
              <li>Teams must participate in tournament for bets to be valid</li>
              <li>Vacated titles will not affect market resolution</li>
              <li>Resolution source: NCAA.com official results</li>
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
                  Select Team
                </label>
                <div className="space-y-2">
                  {OUTCOMES.map(outcome => (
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

export default NCAATournamentEvent;