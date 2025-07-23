import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { Search, Bitcoin, TrendingUp } from 'lucide-react';
import { supabase } from '../utils/database';
import { formatVolume } from '../utils/markets';
import BetConfirmationModal from '../components/BetConfirmationModal';
import TransactionStatus from '../components/TransactionStatus';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting'; 

// Fallback data for when database connection fails
const FALLBACK_MARKETS = [
  {
    id: 'bitcoin-price-april-28',
    title: 'What price will Bitcoin hit by April 28?',
    description: 'What will be the highest price that Bitcoin (BTC) reaches by April 28, 2025? Market resolves to the highest price reached on major exchanges.',
    outcomes: [
      { name: '$150,000+', odds: 0.001 },
      { name: '$140,000 - $149,999', odds: 0.001 },
      { name: '$130,000 - $139,999', odds: 0.001 },
      { name: '$120,000 - $129,999', odds: 0.01 },
      { name: '$110,000 - $119,999', odds: 0.05 },
      { name: '$100,000 - $109,999', odds: 0.10 },
      { name: '$90,000 - $99,999', odds: 0.15 },
      { name: '$80,000 - $89,999', odds: 0.20 },
      { name: '$70,000 - $79,999', odds: 0.25 },
      { name: '$60,000 - $69,999', odds: 0.15 },
      { name: '$50,000 - $59,999', odds: 0.05 },
      { name: '$40,000 - $49,999', odds: 0.001 },
      { name: '$30,000 - $39,999', odds: 0.001 }
    ],
    endDate: '2025-04-28T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$4.25M'
  },
  {
    id: 'bitcoin-price-2025',
    title: 'What price will Bitcoin hit in 2025?',
    description: 'What will be the highest price that Bitcoin (BTC) reaches in 2025? Market resolves to the highest price reached on major exchanges during the 2025 calendar year.',
    outcomes: [
      { name: '$0 - $99,999', odds: 0.01 },
      { name: '$100,000 - $149,999', odds: 0.05 },
      { name: '$150,000 - $199,999', odds: 0.15 },
      { name: '$200,000 - $249,999', odds: 0.20 },
      { name: '$250,000 - $299,999', odds: 0.25 },
      { name: '$300,000 - $349,999', odds: 0.15 },
      { name: '$350,000 - $399,999', odds: 0.10 },
      { name: '$400,000 - $449,999', odds: 0.05 },
      { name: '$450,000 - $499,999', odds: 0.02 },
      { name: '$500,000+', odds: 0.02 }
    ],
    endDate: '2025-12-31T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$5.5M'
  },
  {
    id: 'ethereum-price-april-29',
    title: 'What price will Ethereum hit by April 29?',
    description: 'What will be the highest price that Ethereum (ETH) reaches by April 29, 2025? Market resolves to the highest price reached on major exchanges.',
    outcomes: [
      { name: '$3,500', odds: 0.001 },
      { name: '$3,000', odds: 0.001 },
      { name: '$2,800', odds: 0.001 },
      { name: '$2,600', odds: 0.01 },
      { name: '$2,000', odds: 0.08 },
      { name: '$1,900', odds: 0.07 },
      { name: '$1,800', odds: 0.06 },
      { name: '$1,700', odds: 0.15 },
      { name: '$1,600', odds: 0.15 },
      { name: '$1,550', odds: 0.12 },
      { name: '$1,450', odds: 0.12 },
      { name: '$1,250', odds: 0.12 },
      { name: '$1,050', odds: 0.12 }
    ],
    endDate: '2025-04-29T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$3.36M'
  },
  {
    id: 'bitcoin-price-120k-june',
    title: 'Will Bitcoin price go over $120K by June 25th?',
    description: 'Will the price of Bitcoin (BTC) exceed $120,000 at any point before June 25th, 2025? Market resolves to YES if the price on any major exchange exceeds $120,000 before the end date.',
    outcomes: [
      { name: 'Yes', odds: 0.60 },
      { name: 'No', odds: 0.40 }
    ],
    endDate: '2025-06-25T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$3.75M'
  },
  {
    id: 'bitcoin-up-down-may-12',
    title: 'Bitcoin Price Direction on May 12',
    description: 'Will Bitcoin price be higher or lower at the end of May 12, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)?',
    outcomes: [
      { name: 'Up', odds: 0.52 },
      { name: 'Down', odds: 0.48 }
    ],
    endDate: '2024-05-12T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$1.25M'
  },
  {
    id: 'bitcoin-up-down-may24',
    title: 'Bitcoin Up or Down on May 24?',
    description: 'Will Bitcoin price be higher or lower at the end of May 24, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)?',
    outcomes: [
      { name: 'Up', odds: 0.65 },
      { name: 'Down', odds: 0.35 }
    ],
    endDate: '2024-05-24T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$1.75M'
  },
  {
    id: 'bitcoin-up-down-may25',
    title: 'Bitcoin Up or Down on May 25?',
    description: 'Will Bitcoin price be higher or lower at the end of May 25, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)?',
    outcomes: [
      { name: 'Up', odds: 0.60 },
      { name: 'Down', odds: 0.40 }
    ],
    endDate: '2024-05-25T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.0M'
  },
  {
    id: 'bitcoin-up-down-may28-2025',
    title: 'Bitcoin Up or Down on May 28, 2025?',
    description: 'Will Bitcoin price be higher or lower at the end of May 28, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)?',
    outcomes: [
      { name: 'Up', odds: 0.60 },
      { name: 'Down', odds: 0.40 }
    ],
    endDate: '2025-05-28T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.25M'
  },
  {
    id: 'bitcoin-up-may29',
    title: 'Bitcoin Up on May 29?',
    description: 'Will Bitcoin price be higher at the end of May 29, 2024 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)?',
    outcomes: [
      { name: 'Yes', odds: 0.60 },
      { name: 'No', odds: 0.40 }
    ],
    endDate: '2024-05-29T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.5M'
  },
  {
    id: 'bitcoin-122k-june',
    title: 'Will Bitcoin go over 122K in June?',
    description: 'Will the price of Bitcoin (BTC) exceed $122,000 at any point during June 2024? Market resolves to "Yes" if the price on any major exchange exceeds $122,000 before the end of June 2024.',
    outcomes: [
      { name: 'Yes', odds: 0.60 },
      { name: 'No', odds: 0.40 }
    ],
    endDate: '2024-06-30T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$3.0M'
  },
  {
    id: 'bitcoin-price-june',
    title: 'What Price will Bitcoin hit in June?',
    description: 'What will be the highest price that Bitcoin (BTC) reaches in June 2024? Market resolves to the highest price reached on major exchanges during the month of June 2024.',
    outcomes: [
      { name: '$0 - $69,999', odds: 0.01 },
      { name: '$70,000 - $79,999', odds: 0.05 },
      { name: '$80,000 - $89,999', odds: 0.10 },
      { name: '$90,000 - $99,999', odds: 0.15 },
      { name: '$100,000 - $109,999', odds: 0.20 },
      { name: '$110,000 - $119,999', odds: 0.20 },
      { name: '$120,000 - $129,999', odds: 0.15 },
      { name: '$130,000 - $139,999', odds: 0.08 },
      { name: '$140,000 - $149,999', odds: 0.04 },
      { name: '$150,000+', odds: 0.02 }
    ],
    endDate: '2024-06-30T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$3.5M'
  },
  {
    id: 'bitcoin-up-june21-2025',
    title: 'Bitcoin up on June 21 2025?',
    description: 'Will Bitcoin price be higher at the end of June 21, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.70 },
      { name: 'No', odds: 0.30 }
    ],
    endDate: '2025-06-21T15:59:59-04:00',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
  },
  {
    id: 'bitcoin-up-june22-2025',
    title: 'Bitcoin up on June 22 2025?',
    description: 'Will Bitcoin price be higher at the end of June 22, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.75 },
      { name: 'No', odds: 0.25 }
    ],
    endDate: '2025-06-22T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
  },
  {
    id: 'bitcoin-up-june23-2025',
    title: 'Bitcoin up on June 23 2025?',
    description: 'Will Bitcoin price be higher at the end of June 23, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.65 },
      { name: 'No', odds: 0.35 }
    ],
    endDate: '2025-06-23T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
  },
  {
    id: 'bitcoin-up-august1-2025',
    title: 'Bitcoin up on August 1 2025?',
    description: 'Will Bitcoin price be higher at the end of August 1, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.65 },
      { name: 'No', odds: 0.35 }
    ],
    endDate: '2025-08-01T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
  },
  {
    id: 'bitcoin-up-july1-2025',
    title: 'Bitcoin up on July 1 2025?',
    description: 'Will Bitcoin price be higher at the end of July 1, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.40 },
      { name: 'No', odds: 0.60 }
    ],
    endDate: '2025-07-01T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
  },
  {
    id: 'bitcoin-up-july24-2025',
    title: 'Bitcoin up on July 24 2025?',
    description: 'Will Bitcoin price be higher at the end of July 24, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.58 },
      { name: 'No', odds: 0.42 }
    ],
    endDate: '2025-07-24T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
  },
  {
    id: 'bitcoin-up-july12-2025',
    title: 'Bitcoin up on July 12 2025?',
    description: 'Will Bitcoin price be higher at the end of July 12, 2025 (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: 0.40 },
      { name: 'No', odds: 0.60 }
    ],
    endDate: '2025-07-01T23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '$2.75M'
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

const CryptoPage = () => {
  const [searchTerm, setSearchTerm] = useState('');
  const [markets, setMarkets] = useState<Market[]>([]);
  const [volumes, setVolumes] = useState<Record<string, string>>({});
  const [selectedOutcomes, setSelectedOutcomes] = useState<Record<string, string>>({});
  const [betAmounts, setBetAmounts] = useState<Record<string, string>>({});
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedMarket, setSelectedMarket] = useState<string | null>(null);
  const [selectedOutcome, setSelectedOutcome] = useState<string>('');
  const [betAmount, setBetAmount] = useState<string>('');
  const [marketIds, setMarketIds] = useState<Record<string, string>>({});
  const [events, setEvents] = useState(FALLBACK_MARKETS);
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
        console.log('Fetching crypto markets...');
        setIsLoading(true);
        setError(null);

        const { data: markets, error: marketsError } = await supabase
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
          .eq('category', 'crypto')
          .eq('status', 'active')
          .order('volume', { ascending: false });
        
        console.log('Markets query result:', { data: markets, error: marketsError });

        if (marketsError) {
          console.error('Error fetching markets:', marketsError);
          setError('Failed to load markets. Using fallback data.');
          setMarkets(FALLBACK_MARKETS);
          return;
        }
        
        if (markets && markets.length > 0) {
          // Merge with fallback data to ensure all markets are represented
          console.log('Found markets in database:', markets.length);
          let mergedMarkets = [...FALLBACK_MARKETS];
          
          // Update existing markets with database data
          markets.forEach(dbMarket => {
            const existingIndex = mergedMarkets.findIndex(m => m.title === dbMarket.title);
            if (existingIndex !== -1) {
              mergedMarkets[existingIndex] = {
                ...mergedMarkets[existingIndex],
                ...dbMarket,
                volume: formatVolume(dbMarket.volume)
              };
            } else {
              // Add new market from database
              mergedMarkets.push({
                ...dbMarket,
                volume: formatVolume(dbMarket.volume)
              });
            }
          });
          
          setMarkets(mergedMarkets);
        } else {
          console.log('No markets found in database, using fallback data');
          // Use fallback data if no markets returned
          setMarkets(FALLBACK_MARKETS);
        }
      } catch (error) {
        console.error('Error in fetchMarkets:', error);
        setError('Failed to load markets. Using fallback data.');
        // Use fallback data on error
        setMarkets(FALLBACK_MARKETS);
      } finally {
        console.log('Finished loading crypto markets');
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
    console.log('Selected outcome:', { marketId, outcomeName });
  };

  const handleBetSubmit = async () => {
    if (!selectedMarket || !selectedOutcome || !betAmount) {
      setError('Please select an outcome and enter a bet amount');
      return;
    }

    const parsedAmount = parseFloat(betAmount);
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

      const market = markets.find(m => m.id === selectedMarket);
      if (!market) throw new Error('Market not found');

      const outcome = market.outcomes.find(o => o.name === selectedOutcome);
      if (!outcome) throw new Error('Outcome not found');

      const parsedAmount = parseFloat(betAmount);
      const shares = calculateEstimatedShares(parsedAmount, outcome.odds);

      await placeBet({
        marketId: selectedMarket,
        outcome: outcome.name,
        amount: parsedAmount,
        odds: outcome.odds,
        estimatedPayout: shares
      });

      setTransactionStatus({
        isOpen: true,
        status: 'success',
        message: 'Your bet has been placed successfully!'
      });

      setBetAmount('');
      setSelectedOutcome('');
      setSelectedMarket(null);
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
      <div className="mb-8">
        <div className="flex flex-col md:flex-row items-start md:items-center justify-between mb-6">
          <h1 className="text-3xl font-bold">Crypto Markets</h1>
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

      <div className="grid grid-cols-1 gap-6">
        {isLoading && (
          <div className="flex justify-center py-12">
            <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-500"></div>
          </div>
        )}
        
        {error && (
          <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-6">
            {error}
          </div>
        )}
        
        {!isLoading && !error && filteredMarkets.length === 0 && (
          <div className="text-center py-12">
            <p className="text-gray-400">No markets found matching your search criteria.</p>
          </div>
        )}
        
        {filteredMarkets.map(event => (
          <div
            key={event.id}
            className="bg-[#1A1B1E] p-6 rounded-xl"
          >
            <div className="flex items-center justify-between mb-4">
              <div className="flex items-center space-x-2">
                <Bitcoin className="h-5 w-5 text-yellow-500" />
                <h2 className="text-xl font-semibold">{event.title}</h2>
              </div>
              <span className="text-blue-500">{volumes[event.id] || event.volume} Volume</span>
            </div>

            <p className="text-gray-400 mb-4">{event.description}</p>

            <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
              {event.outcomes.slice(0, 8).map(outcome => (
                <div 
                  key={outcome.name}
                  className={`bg-[#2C2D31] p-3 rounded-lg cursor-pointer transition-colors ${
                    selectedOutcomes[event.id] === outcome.name ? 'ring-2 ring-blue-500' : ''
                  }`}
                  onClick={() => handleOutcomeSelect(event.id, outcome.name)}
                >
                  <div className="flex justify-between items-center">
                    <span className="text-sm">{outcome.name}</span>
                    <span className="text-green-500 text-sm">
                      {(outcome.odds * 100).toFixed(1)}%
                    </span>
                  </div>
                </div>
              ))}
            </div>
            
            {event.outcomes.length > 8 && (
              <div className="mt-2 text-center">
                <Link 
                  to={`/crypto/${event.id === 'bitcoin-price-april-28' ? 'bitcoin-price' : 
                        event.id === 'bitcoin-price-2025' ? 'bitcoin-price-2025' :
                        event.id === 'ethereum-price-april-29' ? 'ethereum-price-april-2025' : 
                        event.id === 'bitcoin-price-120k-june' ? 'bitcoin-prediction' :
                        event.id === 'bitcoin-up-down-may-12' ? 'bitcoin-up-down' :
                        event.id === 'bitcoin-up-down-may24' ? 'bitcoin-up-down-may24' :
                        event.id === 'bitcoin-up-down-may25' ? 'bitcoin-up-down-may25' :
                        event.id === 'bitcoin-up-down-may28-2025' ? 'bitcoin-up-down-may28' :
                        event.id === 'bitcoin-up-may29' ? 'bitcoin-up-down-may29' :
                        event.id === 'bitcoin-122k-june' ? 'bitcoin-122k-june' :
                        event.id === 'bitcoin-price-june' ? 'bitcoin-price-june' :
                        event.id === 'bitcoin-up-june21-2025' ? 'bitcoin-up-june21' :
                        event.id === 'bitcoin-up-june22-2025' ? 'bitcoin-up-june22' :
                        event.id === 'bitcoin-up-june23-2025' ? 'bitcoin-up-june23' :
                        event.id === 'bitcoin-up-august1-2025' ? 'bitcoin-up-august1' :
                       event.id === 'bitcoin-up-july1-2025' ? 'bitcoin-up-july1' : 
                       event.id === 'bitcoin-up-july12-2025' ? 'bitcoin-up-july12' :
                        event.id === 'bitcoin-up-july22-2025' ? 'bitcoin-up-july22' :
                        event.id === 'bitcoin-up-july24-2025' ? 'bitcoin-up-july24' :
                        event.id === 'bitcoin-up-july12-2025' ? 'bitcoin-up-july12' :
                        'bitcoin-up-down'}`} 
                  className="text-blue-500 text-sm hover:underline"
                >
                  + {event.outcomes.length - 8} more outcomes
                </Link>
              </div>
            )}

            {selectedOutcomes[event.id] && (
              <div className="mt-4 p-4 bg-[#2C2D31] rounded-lg">
                <div className="flex items-center space-x-4">
                  <div className="flex-1">
                    <input
                      type="number"
                      placeholder="Enter amount in USDC"
                      className="w-full bg-[#1A1B1E] text-white px-4 py-2 rounded-lg"
                      value={betAmounts[event.id] || ''}
                      onChange={(e) => setBetAmounts(prev => ({
                        ...prev,
                        [event.id]: e.target.value
                      }))}
                    />
                  </div>
                  <button
                    className={`px-6 py-2 rounded-lg transition-colors ${
                      isProcessing
                        ? 'bg-gray-600 cursor-not-allowed'
                        : 'bg-blue-600 hover:bg-blue-700'
                    }`}
                    onClick={() => handleBetSubmit(event.id)}
                    disabled={isProcessing}
                  >
                    Place Bet
                  </button>
                </div>

                {error && (
                  <p className="mt-2 text-red-500 text-sm">{error}</p>
                )}

                {betAmounts[event.id] && (
                  <div className="mt-3 text-sm text-gray-400">
                    <div className="flex justify-between mb-1">
                      <span>Trading Fee (4%)</span>
                      <span>{(parseFloat(betAmounts[event.id]) * TRADING_FEE).toFixed(2)} USDC</span>
                    </div>
                    <div className="flex justify-between">
                      <span>Potential Payout</span>
                      <span className="text-green-500">
                        {calculateEstimatedShares(
                          parseFloat(betAmounts[event.id]),
                          event.outcomes.find(o => o.name === selectedOutcomes[event.id])?.odds || 0
                        ).toFixed(2)} USDC
                      </span>
                    </div>
                  </div>
                )}
              </div>
            )}

            <div className="mt-4 flex justify-between text-sm text-gray-400">
              <span>Resolution: {new Date(event.endDate).toLocaleDateString()}</span>
              <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                {event.status}
              </span>
            </div>
          </div>
        ))}
      </div>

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

export default CryptoPage;