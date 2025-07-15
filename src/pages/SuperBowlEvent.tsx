import React, { useState } from 'react';
import { ArrowLeft, ChevronUp, ChevronDown, Info } from 'lucide-react';
import { Link } from 'react-router-dom';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE, BetDetails } from '../utils/betting';

const OUTCOMES = [
  { name: 'Kansas City Chiefs', odds: 0.45 },
  { name: 'San Francisco 49ers', odds: 0.35 },
  { name: 'Other', odds: 0.20 }
];

const SuperBowlEvent = () => {
  const [selectedOutcome, setSelectedOutcome] = useState(OUTCOMES[0].name);
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);

  const selectedOdds = OUTCOMES.find(o => o.name === selectedOutcome)?.odds || 0;
  const parsedAmount = parseFloat(amount) || 0;
  const estimatedShares = calculateEstimatedShares(parsedAmount, selectedOdds);
  const tradingFee = parsedAmount * TRADING_FEE;

  const handleBetSubmit = async () => {
    if (!parsedAmount || parsedAmount <= 0) {
      alert('Please enter a valid amount');
      return;
    }
    setIsConfirmationOpen(true);
  };

  const handleBetConfirm = async () => {
    try {
      setIsProcessing(true);
      const betDetails: BetDetails = {
        outcome: selectedOutcome,
        amount: parsedAmount,
        odds: selectedOdds,
        estimatedPayout: estimatedShares
      };

      await placeBet(betDetails);
      
      alert('Bet placed successfully!');
      setAmount('');
      setIsConfirmationOpen(false);
    } catch (error) {
      alert(error.message);
    } finally {
      setIsProcessing(false);
    }
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <Link to="/" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Markets
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1612872087720-bb876e2e67d1?auto=format&fit=crop&w=1200&q=80" 
              alt="Super Bowl"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <h1 className="text-2xl font-bold mb-4">Super Bowl Champion 2025</h1>
            <p className="text-gray-400 mb-6">
              Who will win Super Bowl LIX? Trade on the outcome of the biggest sporting event in America.
            </p>
            <div className="flex items-center justify-between text-sm text-gray-400">
              <span>Resolution Date: Feb 11, 2025</span>
              <span>Volume: $2.5M</span>
            </div>
          </div>

          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-6">Market Outcomes</h2>
            
            <div className="space-y-4">
              {OUTCOMES.map((outcome) => (
                <div key={outcome.name} className="bg-[#2C2D31] p-4 rounded-lg">
                  <div className="flex items-center justify-between mb-2">
                    <span className="font-semibold">{outcome.name}</span>
                    <span className="text-green-500">${outcome.odds.toFixed(2)}</span>
                  </div>
                  <div className="w-full bg-gray-700 rounded-full h-2">
                    <div 
                      className="bg-green-500 h-2 rounded-full" 
                      style={{width: `${outcome.odds * 100}%`}}
                    ></div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>

        <div className="lg:col-span-1">
          <div className="bg-[#1A1B1E] rounded-xl p-6 sticky top-6">
            <h2 className="text-xl font-semibold mb-6">Trade</h2>
            
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-400 mb-2">
                  Select Outcome
                </label>
                <select 
                  className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg"
                  value={selectedOutcome}
                  onChange={(e) => setSelectedOutcome(e.target.value)}
                >
                  {OUTCOMES.map((outcome) => (
                    <option key={outcome.name} value={outcome.name}>
                      {outcome.name} (${outcome.odds.toFixed(2)})
                    </option>
                  ))}
                </select>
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
                } text-white`}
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
                  <span>Trading Fee</span>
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
    </div>
  );
}

export default SuperBowlEvent;