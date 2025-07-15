import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';
import { supabase } from '../utils/database';
import TransactionStatus from '../components/TransactionStatus';

const OUTCOMES = [
  { name: 'Yes', odds: 0.30 },
  { name: 'No', odds: 0.70 }
];

const TrumpUkraineEvent = () => {
  const [selectedOutcome, setSelectedOutcome] = useState(OUTCOMES[0].name);
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('$2.5M');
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
          .select('id, volume')
          .eq('title', 'Russia and Ukraine agree to ceasefire by June 29 2025')
          .single();

        if (marketError) throw marketError;
        if (market) {
          setMarketId(market.id);
          setVolume(formatVolume(market.volume));
        }
      } catch (err: any) {
        console.error('Error fetching market:', err);
        setError(err.message);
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
      <Link to="/politics" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Politics
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1580128660010-fd027e1e587a?auto=format&fit=crop&w=1200&q=80"
              alt="Trump Ukraine"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <h1 className="text-2xl font-bold mb-4">Russia-Ukraine Ceasefire</h1>
            <p className="text-gray-400 mb-6">
              Will Russia and Ukraine agree to a comprehensive ceasefire by June 29, 2025? Market resolves to YES if both countries officially announce and implement a ceasefire agreement that lasts for at least 24 hours.
            </p>
            <div className="flex items-center justify-between text-sm text-gray-400">
              <span>Resolution Date: June 29, 2025</span>
              <span>Volume: {volume}</span>
            </div>
          </div>

          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-4">Market Rules</h2>
            <ul className="list-disc list-inside text-gray-400 space-y-2">
              <li>Market resolves to YES if both Russia and Ukraine officially announce a ceasefire</li>
              <li>The ceasefire must last for at least 24 hours to be considered valid</li>
              <li>Resolution source: Official government announcements and major news sources</li>
              <li>If a ceasefire is announced but breaks down within 24 hours, market resolves to NO</li>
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
                  Select Outcome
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

export default TrumpUkraineEvent;