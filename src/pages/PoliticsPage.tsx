import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { Search, Vote } from 'lucide-react';
import { supabase } from '../utils/database';
import { formatVolume } from '../utils/markets';
import BetConfirmationModal from '../components/BetConfirmationModal';
import TransactionStatus from '../components/TransactionStatus';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';

// Fallback data for when database connection fails
const FALLBACK_MARKETS = [
  {
    id: 'politics-1',
    title: 'Romania Presidential Election Winner',
    description: 'Who will win the Romanian Presidential Election? Market resolves based on the official election results.',
    category: 'politics',
    status: 'active',
    volume: 4000000,
    outcomes: [
      { id: 'ro-1', name: 'Călin Georgescu', odds: 0.54, status: 'active' },
      { id: 'ro-2', name: 'Nicușor Dan', odds: 0.19, status: 'active' },
      { id: 'ro-3', name: 'Crin Antonescu', odds: 0.09, status: 'active' },
      { id: 'ro-4', name: 'Victor Ponta', odds: 0.07, status: 'active' },
      { id: 'ro-5', name: 'Ilie Bolojan', odds: 0.06, status: 'active' },
      { id: 'ro-6', name: 'George Simion', odds: 0.05, status: 'active' }
    ]
  },
  {
    id: 'politics-2',
    title: 'Next Prime Minister of Canada',
    description: 'Who will be the Prime Minister of Canada after the next federal election?',
    category: 'politics',
    status: 'active',
    volume: 8000000,
    outcomes: [
      { id: 'ca-1', name: 'Pierre Poilievre', odds: 0.71, status: 'active' },
      { id: 'ca-2', name: 'Mark Carney', odds: 0.15, status: 'active' },
      { id: 'ca-3', name: 'Chrystia Freeland', odds: 0.08, status: 'active' },
      { id: 'ca-4', name: 'Justin Trudeau', odds: 0.05, status: 'active' },
      { id: 'ca-5', name: 'Jagmeet Singh', odds: 0.01, status: 'active' }
    ]
  },
  {
    id: 'politics-3',
    title: 'Russia and Ukraine agree to ceasefire by June 29 2025',
    description: 'Will Russia and Ukraine agree to a comprehensive ceasefire by June 29, 2025?',
    category: 'politics',
    status: 'active',
    volume: 2500000,
    outcomes: [
      { id: 'ru-1', name: 'Yes', odds: 0.30, status: 'active' },
      { id: 'ru-2', name: 'No', odds: 0.70, status: 'active' }
    ]
  },
  {
    id: 'politics-4',
    title: 'Who will be the next Pope?',
    description: 'Who will be elected as the next Pope of the Catholic Church? Market resolves based on the official announcement from the Vatican following a papal conclave.',
    category: 'politics',
    status: 'active',
    volume: 3800000,
    outcomes: [
      { id: 'pope-1', name: 'Matteo Zuppi', odds: 0.22, status: 'active' },
      { id: 'pope-2', name: 'Luis Antonio Tagle', odds: 0.18, status: 'active' },
      { id: 'pope-3', name: 'Peter Turkson', odds: 0.12, status: 'active' },
      { id: 'pope-4', name: 'Pietro Parolin', odds: 0.10, status: 'active' },
      { id: 'pope-5', name: 'Robert Sarah', odds: 0.08, status: 'active' },
      { id: 'pope-6', name: 'Christoph Schönborn', odds: 0.07, status: 'active' },
      { id: 'pope-7', name: 'Marc Ouellet', odds: 0.06, status: 'active' },
      { id: 'pope-8', name: 'Péter Erdő', odds: 0.05, status: 'active' },
      { id: 'pope-9', name: 'Sean Patrick O\'Malley', odds: 0.04, status: 'active' },
      { id: 'pope-10', name: 'Angelo Scola', odds: 0.03, status: 'active' },
      { id: 'pope-11', name: 'Other', odds: 0.05, status: 'active' }
    ]
  },
  {
    id: 'politics-5',
    title: 'US recession in 2025?',
    description: 'Will there be a US recession in 2025? Market resolves to YES if there are two consecutive quarters of negative real GDP growth in 2025, as reported by the U.S. Bureau of Economic Analysis (BEA).',
    category: 'politics',
    status: 'active',
    volume: 2750000,
    outcomes: [
      { id: 'rec-1', name: 'Yes', odds: 0.42, status: 'active' },
      { id: 'rec-2', name: 'No', odds: 0.58, status: 'active' }
    ]
  },
  {
    id: 'politics-6',
    title: 'Trump Ukraine War Resolution',
    description: 'Will Trump end the Ukraine war within 90 days if elected?',
    category: 'politics',
    status: 'active',
    volume: 1500000,
    outcomes: [
      { id: 'trump-1', name: 'Yes', odds: 0.12, status: 'active' },
      { id: 'trump-2', name: 'No', odds: 0.88, status: 'active' }
    ]
  },
  {
    id: 'politics-7',
    title: 'New York City Mayoral Election',
    description: 'Who will win the New York City Mayoral Election? Market resolves based on the official election results.',
    category: 'politics',
    status: 'active',
    volume: 3500000,
    outcomes: [
      { id: 'nyc-1', name: 'Eric Adams', odds: 0.42, status: 'active' },
      { id: 'nyc-2', name: 'Jumaane Williams', odds: 0.28, status: 'active' },
      { id: 'nyc-3', name: 'Jessica Ramos', odds: 0.15, status: 'active' },
      { id: 'nyc-4', name: 'Brad Lander', odds: 0.08, status: 'active' },
      { id: 'nyc-5', name: 'Mark Levine', odds: 0.04, status: 'active' },
      { id: 'nyc-6', name: 'Other', odds: 0.03, status: 'active' }
    ]
  },
  {
    id: 'politics-8',
    title: '2028 Presidential Election Winner',
    description: 'Who will win the 2028 United States Presidential Election? Market resolves based on the official election results as certified by the Electoral College.',
    category: 'politics',
    status: 'active',
    volume: 12500000,
    outcomes: [
      { id: '2028-1', name: 'J.D. Vance', odds: 0.28, status: 'active' },
      { id: '2028-2', name: 'Gavin Newsom', odds: 0.15, status: 'active' },
      { id: '2028-3', name: 'Josh Shapiro', odds: 0.12, status: 'active' },
      { id: '2028-4', name: 'Gretchen Whitmer', odds: 0.10, status: 'active' },
      { id: '2028-5', name: 'Ron DeSantis', odds: 0.08, status: 'active' },
      { id: '2028-6', name: 'Vivek Ramaswamy', odds: 0.07, status: 'active' },
      { id: '2028-7', name: 'Alexandria Ocasio-Cortez', odds: 0.06, status: 'active' },
      { id: '2028-8', name: 'Tim Scott', odds: 0.05, status: 'active' },
      { id: '2028-9', name: 'Nikki Haley', odds: 0.04, status: 'active' },
      { id: '2028-10', name: 'Other', odds: 0.05, status: 'active' }
    ]
  }
];

interface Market {
  id: string;
  title: string;
  description: string;
  category: string;
  status: string;
  volume: number;
  outcomes: Array<{
    id: string;
    name: string;
    odds: number;
    status: string;
  }>;
}

const PoliticsPage = () => {
  const [searchTerm, setSearchTerm] = useState('');
  const [markets, setMarkets] = useState<Market[]>(FALLBACK_MARKETS);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedMarket, setSelectedMarket] = useState<string | null>(null);
  const [selectedOutcome, setSelectedOutcome] = useState<string | null>(null);
  const [betAmount, setBetAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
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
    const fetchMarkets = async () => {
      try {
        console.log('Fetching politics markets...');
        setIsLoading(true);
        setError(null);

        // Check if we're online
        if (!navigator.onLine) {
          console.log('Offline mode - using fallback data for politics markets');
          setIsLoading(false);
          return;
        }

        const { data: politicsMarkets, error: marketsError } = await supabase
          .from('markets')
          .select(`
            id,
            title,
            description,
            category,
            status,
            volume,
            outcomes (
              id,
              name,
              odds,
              status
            )
          `)
          .eq('category', 'politics')
          .eq('status', 'active')
          .order('volume', { ascending: false });
        
        console.log('Politics markets query result:', { data: politicsMarkets, error: marketsError });

        if (marketsError) {
          console.error('Error fetching markets:', marketsError);
          throw marketsError;
        }
        
        if (politicsMarkets && politicsMarkets.length > 0) {
          // Merge with fallback data to ensure all markets are represented
          console.log('Found politics markets in database:', politicsMarkets.length);
          const mergedMarkets = [...FALLBACK_MARKETS];
          
          // Update existing markets with database data
          politicsMarkets.forEach(dbMarket => {
            const existingIndex = mergedMarkets.findIndex(m => m.title === dbMarket.title);
            if (existingIndex >= 0) {
              mergedMarkets[existingIndex] = {
                ...mergedMarkets[existingIndex],
                id: dbMarket.id,
                volume: dbMarket.volume || mergedMarkets[existingIndex].volume,
                outcomes: dbMarket.outcomes || mergedMarkets[existingIndex].outcomes
              };
            } else {
              // Add new market from database
              mergedMarkets.push(dbMarket);
            }
          });
          
          setMarkets(mergedMarkets);
        } else {
          console.log('No politics markets found in database, using fallback data');
          // Use fallback data if no markets returned
          setMarkets(FALLBACK_MARKETS);
        }
      } catch (err) {
        console.error('Error fetching markets:', err);
        setError('Failed to load markets');
        // Use fallback data on error
        setMarkets(FALLBACK_MARKETS);
      } finally {
        console.log('Finished loading politics markets');
        setIsLoading(false);
      }
    };

    fetchMarkets();
  }, []);

  const filteredMarkets = markets.filter(market =>
    market.title.toLowerCase().includes(searchTerm.toLowerCase())
  );

  const handleOutcomeSelect = (marketId: string, outcomeName: string) => {
    setSelectedMarket(marketId);
    setSelectedOutcome(outcomeName);
  };

  const handleBetSubmit = async () => {
    if (!selectedMarket || !selectedOutcome) {
      setError('Please select an outcome');
      return;
    }

    const amount = parseFloat(betAmount);
    if (!amount || amount <= 0) {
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

      const market = markets.find(m => m.id === selectedMarket);
      if (!market) throw new Error('Market not found');

      const outcome = market.outcomes.find(o => o.name === selectedOutcome);
      if (!outcome) throw new Error('Outcome not found');

      const amount = parseFloat(betAmount);
      const shares = calculateEstimatedShares(amount, outcome.odds);

      await placeBet({
        marketId: market.id,
        outcome: outcome.name,
        amount,
        odds: outcome.odds,
        estimatedPayout: shares
      });

      setTransactionStatus({
        isOpen: true,
        status: 'success',
        message: 'Your bet has been placed successfully!'
      });

      setBetAmount('');
      setSelectedOutcome(null);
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

  const renderMarketCard = (market: Market) => (
    <div key={market.id} className="bg-[#2C2D31] p-4 rounded-lg">
      <h3 className="text-lg font-semibold mb-2">{market.title}</h3>
      <p className="text-gray-400 text-sm mb-4">{market.description}</p>
      
      <div className="space-y-2 mb-4">
        {market.outcomes.map(outcome => (
          <button
            key={outcome.id}
            className={`w-full flex justify-between items-center text-sm p-2 rounded transition-colors ${
              selectedMarket === market.id && selectedOutcome === outcome.name
                ? 'bg-blue-600'
                : 'bg-[#1A1B1E] hover:bg-[#2C2D31]'
            }`}
            onClick={() => handleOutcomeSelect(market.id, outcome.name)}
          >
            <span>{outcome.name}</span>
            <span className="text-green-500">{(outcome.odds * 100).toFixed(1)}%</span>
          </button>
        ))}
      </div>

      {selectedMarket === market.id && (
        <div className="mt-4 p-4 bg-[#1A1B1E] rounded-lg">
          <div className="flex items-center space-x-4">
            <div className="flex-1">
              <input
                type="number"
                placeholder="Enter amount in USDC"
                className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg"
                value={betAmount}
                onChange={(e) => setBetAmount(e.target.value)}
              />
            </div>
            <button
              className={`px-6 py-2 rounded-lg transition-colors ${
                isProcessing
                  ? 'bg-gray-600 cursor-not-allowed'
                  : 'bg-blue-600 hover:bg-blue-700'
              }`}
              onClick={handleBetSubmit}
              disabled={isProcessing}
            >
              Place Bet
            </button>
          </div>

          {error && (
            <p className="mt-2 text-red-500 text-sm">{error}</p>
          )}

          {betAmount && (
            <div className="mt-3 text-sm text-gray-400">
              <div className="flex justify-between mb-1">
                <span>Trading Fee (4%)</span>
                <span>{(parseFloat(betAmount) * TRADING_FEE).toFixed(2)} USDC</span>
              </div>
              <div className="flex justify-between">
                <span>Potential Payout</span>
                <span className="text-green-500">
                  {calculateEstimatedShares(
                    parseFloat(betAmount),
                    market.outcomes.find(o => o.name === selectedOutcome)?.odds || 0
                  ).toFixed(2)} USDC
                </span>
              </div>
            </div>
          )}
        </div>
      )}

      <div className="flex justify-between items-center text-sm mt-4">
        <span className="text-blue-500">{formatVolume(market.volume)} Volume</span>
        <span className="bg-green-500/10 text-green-500 px-2 py-1 rounded-full">
          {market.status}
        </span>
      </div>
    </div>
  );

  if (isLoading) {
    return (
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <div className="flex justify-center">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-500"></div>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <div className="mb-8">
        <div className="flex flex-col md:flex-row items-start md:items-center justify-between mb-6">
          <h1 className="text-3xl font-bold">Politics Markets</h1>
          <div className="relative w-full md:w-64 mt-4 md:mt-0">
            <input
              type="text"
              placeholder="Search markets"
              className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg pl-10"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
            />
            <Search className="absolute left-3 top-2.5 text-gray-400 h-5 w-5" />
          </div>
        </div>
      </div>

      {error && (
        <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-6 flex items-center">
          <AlertCircle className="h-5 w-5 mr-2 flex-shrink-0" />
          {error}
        </div>
      )}
      
      {isLoading && (
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-500"></div>
        </div>
      )}
      
      {!isLoading && !error && filteredMarkets.length === 0 && (
        <div className="text-center py-12">
          <p className="text-gray-400">No markets found matching your search criteria.</p>
        </div>
      )}

      {!isLoading && filteredMarkets.length > 0 && <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        {filteredMarkets.map(renderMarketCard)}
      </div>}

      <BetConfirmationModal
        isOpen={isConfirmationOpen}
        onClose={() => setIsConfirmationOpen(false)}
        onConfirm={handleBetConfirm}
        betDetails={{
          outcome: selectedOutcome || '',
          amount: parseFloat(betAmount || '0'),
          estimatedShares: calculateEstimatedShares(
            parseFloat(betAmount || '0'),
            markets.find(m => m.id === selectedMarket)?.outcomes.find(o => o.name === selectedOutcome)?.odds || 0
          ),
          tradingFee: parseFloat(betAmount || '0') * TRADING_FEE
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

export default PoliticsPage;