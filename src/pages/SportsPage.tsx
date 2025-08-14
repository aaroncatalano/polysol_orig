import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { Search, Trophy, Percent as Soccer, ShoppingBasket as Basketball, Baseline as Baseball, Info, AlertCircle } from 'lucide-react';
import { formatVolume } from '../utils/markets';
import { supabase } from '../utils/database';
import BetConfirmationModal from '../components/BetConfirmationModal';
import TransactionStatus from '../components/TransactionStatus';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';

// Fallback data for when database connection fails
const FALLBACK_MARKETS = [
  {
    id: 'sports-1',
    title: 'NBA Champion 2024-2025',
    description: 'Which team will win the 2024-25 NBA Championship?',
    category: 'sports',
    status: 'resolved',
    volume: 5200000,
    start_time: '2024-10-22T00:00:00Z',
    end_time: '2025-06-30T23:59:59Z',
    outcomes: [
      { id: 'nba-1', name: 'Boston Celtics', odds: 0.22, status: 'loser' },
      { id: 'nba-2', name: 'Denver Nuggets', odds: 0.18, status: 'loser' },
      { id: 'nba-3', name: 'Los Angeles Lakers', odds: 0.15, status: 'loser' },
      { id: 'nba-4', name: 'Oklahoma City Thunder', odds: 0.12, status: 'winner' },
      { id: 'nba-5', name: 'Milwaukee Bucks', odds: 0.10, status: 'loser' },
      { id: 'nba-6', name: 'Los Angeles Clippers', odds: 0.08, status: 'loser' },
      { id: 'nba-7', name: 'Phoenix Suns', odds: 0.06, status: 'loser' },
      { id: 'nba-8', name: 'Golden State Warriors', odds: 0.04, status: 'loser' },
      { id: 'nba-9', name: 'Philadelphia 76ers', odds: 0.03, status: 'loser' },
      { id: 'nba-10', name: 'Other', odds: 0.02, status: 'loser' }
    ]
  },
  {
    id: 'sports-2',
    title: 'Champions League Winner 2025',
    description: 'Which team will win the 2024-25 UEFA Champions League?',
    category: 'sports',
    status: 'active',
    volume: 7500000,
    start_time: '2024-09-17T00:00:00Z',
    end_time: '2025-06-01T23:59:59Z',
    outcomes: [
      { id: 'cl-1', name: 'Manchester City', odds: 0.25, status: 'active' },
      { id: 'cl-2', name: 'Real Madrid', odds: 0.20, status: 'active' },
      { id: 'cl-3', name: 'Bayern Munich', odds: 0.15, status: 'active' },
      { id: 'cl-4', name: 'PSG', odds: 0.10, status: 'active' },
      { id: 'cl-5', name: 'Arsenal', odds: 0.08, status: 'active' },
      { id: 'cl-6', name: 'Barcelona', odds: 0.07, status: 'active' },
      { id: 'cl-7', name: 'Inter Milan', odds: 0.05, status: 'active' },
      { id: 'cl-8', name: 'Atletico Madrid', odds: 0.04, status: 'active' },
      { id: 'cl-9', name: 'Borussia Dortmund', odds: 0.03, status: 'active' },
      { id: 'cl-10', name: 'Other', odds: 0.03, status: 'active' }
    ]
  },
  {
    id: 'sports-3',
    title: 'World Series Champion 2025',
    description: 'Which team will win the 2025 MLB World Series?',
    category: 'sports',
    status: 'active',
    volume: 5000000,
    start_time: '2025-04-01T00:00:00Z',
    end_time: '2025-11-01T23:59:59Z',
    outcomes: [
      { id: 'mlb-1', name: 'Los Angeles Dodgers', odds: 0.24, status: 'active' },
      { id: 'mlb-2', name: 'Atlanta Braves', odds: 0.11, status: 'active' },
      { id: 'mlb-3', name: 'New York Yankees', odds: 0.08, status: 'active' },
      { id: 'mlb-4', name: 'New York Mets', odds: 0.08, status: 'active' },
      { id: 'mlb-5', name: 'Philadelphia Phillies', odds: 0.07, status: 'active' },
      { id: 'mlb-6', name: 'Houston Astros', odds: 0.05, status: 'active' },
      { id: 'mlb-7', name: 'Baltimore Orioles', odds: 0.05, status: 'active' },
      { id: 'mlb-8', name: 'Boston Red Sox', odds: 0.04, status: 'active' },
      { id: 'mlb-9', name: 'Seattle Mariners', odds: 0.03, status: 'active' },
      { id: 'mlb-10', name: 'Arizona Diamondbacks', odds: 0.03, status: 'active' }
    ]
  },
  {
    id: 'sports-4',
    title: 'Super Bowl LX Winner',
    description: 'Which team will win Super Bowl LX in February 2026?',
    category: 'sports',
    status: 'active',
    volume: 6500000,
    start_time: '2025-09-01T00:00:00Z',
    end_time: '2026-02-08T23:59:59Z',
    outcomes: [
      { id: 'nfl-1', name: 'Kansas City Chiefs', odds: 0.18, status: 'active' },
      { id: 'nfl-2', name: 'San Francisco 49ers', odds: 0.15, status: 'active' },
      { id: 'nfl-3', name: 'Baltimore Ravens', odds: 0.12, status: 'active' },
      { id: 'nfl-4', name: 'Buffalo Bills', odds: 0.10, status: 'active' },
      { id: 'nfl-5', name: 'Detroit Lions', odds: 0.08, status: 'active' },
      { id: 'nfl-6', name: 'Philadelphia Eagles', odds: 0.07, status: 'active' },
      { id: 'nfl-7', name: 'Dallas Cowboys', odds: 0.06, status: 'active' },
      { id: 'nfl-8', name: 'Cincinnati Bengals', odds: 0.05, status: 'active' },
      { id: 'nfl-9', name: 'Green Bay Packers', odds: 0.04, status: 'active' },
      { id: 'nfl-10', name: 'Houston Texans', odds: 0.04, status: 'active' },
      { id: 'nfl-11', name: 'Miami Dolphins', odds: 0.03, status: 'active' },
      { id: 'nfl-12', name: 'Los Angeles Rams', odds: 0.03, status: 'active' },
      { id: 'nfl-13', name: 'New York Jets', odds: 0.02, status: 'active' },
      { id: 'nfl-14', name: 'Other', odds: 0.03, status: 'active' }
    ]
  },
  {
    id: 'sports-5',
    title: 'Philadelphia Eagles vs Dallas Cowboys',
    description: 'NFL game between Philadelphia Eagles and Dallas Cowboys on September 4, 2024',
    category: 'sports',
    status: 'active',
    volume: 2500000,
    start_time: '2024-09-04T20:20:00-04:00',
    end_time: '2024-09-04T23:30:00-04:00',
    outcomes: [
      { id: 'eagles-cowboys-1', name: 'Philadelphia Eagles', odds: 0.30, status: 'active' },
      { id: 'eagles-cowboys-2', name: 'Dallas Cowboys', odds: 0.70, status: 'active' }
    ]
  },
  {
    id: 'sports-6',
    title: 'Baltimore Ravens at Buffalo Bills',
    description: 'NFL game between Baltimore Ravens and Buffalo Bills on September 7, 2024',
    category: 'sports',
    status: 'active',
    volume: 1500000,
    start_time: '2024-09-07T13:00:00-04:00',
    end_time: '2024-09-07T16:30:00-04:00',
    outcomes: [
      { id: 'ravens-bills-1', name: 'Baltimore Ravens', odds: 0.55, status: 'active' },
      { id: 'ravens-bills-2', name: 'Buffalo Bills', odds: 0.45, status: 'active' }
    ]
  },
  {
    id: 'sports-7',
    title: 'Minnesota Vikings at Chicago Bears',
    description: 'NFL game between Minnesota Vikings and Chicago Bears on September 8, 2024',
    category: 'sports',
    status: 'active',
    volume: 1500000,
    start_time: '2024-09-08T13:00:00-04:00',
    end_time: '2024-09-08T16:30:00-04:00',
    outcomes: [
      { id: 'vikings-bears-1', name: 'Minnesota Vikings', odds: 0.55, status: 'active' },
      { id: 'vikings-bears-2', name: 'Chicago Bears', odds: 0.45, status: 'active' }
    ]
  },
  {
    id: 'sports-8',
    title: 'Liverpool vs AFC Bournemouth',
    description: 'Premier League match between Liverpool and AFC Bournemouth on August 15, 2024. Liverpool (-1.5) vs Bournemouth (+1.5)',
    category: 'sports',
    status: 'active',
    volume: 1500000,
    start_time: '2024-08-15T19:45:00Z',
    end_time: '2024-08-15T21:45:00Z',
    outcomes: [
      { id: 'liverpool-bournemouth-1', name: 'Liverpool (-1.5)', odds: 0.35, status: 'active' },
      { id: 'liverpool-bournemouth-2', name: 'Bournemouth (+1.5)', odds: 0.65, status: 'active' }
    ]
  },
  {
    id: 'sports-9',
    title: 'Manchester United vs Arsenal',
    description: 'Premier League match between Manchester United and Arsenal on August 17, 2024',
    category: 'sports',
    status: 'active',
    volume: 1800000,
    start_time: '2024-08-17T16:30:00Z',
    end_time: '2024-08-17T18:30:00Z',
    outcomes: [
      { id: 'man-utd-arsenal-1', name: 'Manchester United', odds: 0.60, status: 'active' },
      { id: 'man-utd-arsenal-2', name: 'Arsenal', odds: 0.35, status: 'active' },
      { id: 'man-utd-arsenal-3', name: 'Draw', odds: 0.05, status: 'active' }
    ]
  },
  {
    id: 'sports-10',
    title: 'Kansas City Chiefs vs Los Angeles Chargers',
    description: 'NFL game between Kansas City Chiefs and Los Angeles Chargers on September 5, 2025. Chiefs are 3-point favorites.',
    category: 'sports',
    status: 'active',
    volume: 3500000,
    start_time: '2025-09-05T20:00:00-04:00',
    end_time: '2025-09-06T00:01:00-04:00',
    outcomes: [
      { id: 'chiefs-chargers-1', name: 'Kansas City Chiefs -3', odds: 0.40, status: 'active' },
      { id: 'chiefs-chargers-2', name: 'Los Angeles Chargers +3', odds: 0.60, status: 'active' }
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
  start_time: string;
  end_time: string;
  outcomes: Array<{
    id: string;
    name: string;
    odds: number;
    status: string;
  }>;
}

const SportsPage = () => {
  const [searchTerm, setSearchTerm] = useState('');
  const [markets, setMarkets] = useState<Market[]>(FALLBACK_MARKETS);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedOutcomes, setSelectedOutcomes] = useState<Record<string, string>>({});
  const [betAmounts, setBetAmounts] = useState<Record<string, string>>({});
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [selectedMarket, setSelectedMarket] = useState<string | null>(null);
  const [selectedOutcome, setSelectedOutcome] = useState<string>('');
  const [betAmount, setBetAmount] = useState<string>('');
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
        console.log('Fetching sports markets...');
        setIsLoading(true);
        setError(null);

        const { data: sportsMarkets, error: marketsError } = await supabase
          .from('markets')
          .select(`
            id,
            title,
            description,
            category,
            status,
            volume,
            start_time,
            end_time,
            outcomes (
              id,
              name,
              odds,
              status
            )
          `)
          .eq('category', 'sports')
          .eq('status', 'active')
          .order('volume', { ascending: false });
        
        console.log('Sports markets query result:', { data: sportsMarkets, error: marketsError });

        if (marketsError) throw marketsError;
        
        if (sportsMarkets && sportsMarkets.length > 0) {
          setMarkets(sportsMarkets);
        } else {
          // Use fallback data if no markets returned
          // Filter out the resolved NBA Champion market
          const activeMarkets = FALLBACK_MARKETS.filter(market => 
            market.title !== 'NBA Champion 2024-2025' || market.status === 'active'
          ); 
          console.log('Using filtered fallback markets:', activeMarkets.length);
          setMarkets(activeMarkets);
        }
      } catch (err) {
        console.error('Error fetching markets:', err);
        setError('Failed to load markets');
        // Use fallback data on error, but filter out resolved markets
        const activeMarkets = FALLBACK_MARKETS.filter(market => 
          market.title !== 'NBA Champion 2024-2025' || market.status === 'active'
        );
        console.log('Using filtered fallback markets due to error:', activeMarkets.length);
        setMarkets(activeMarkets);
      } finally {
        console.log('Finished loading sports markets');
        setIsLoading(false);
      }
    };

    fetchMarkets();
  }, []);

  const filteredMarkets = markets.filter(market =>
    market.title.toLowerCase().includes(searchTerm.toLowerCase())
  );

  const formatDate = (dateString: string) => {
    return new Date(dateString).toLocaleString('en-US', {
      weekday: 'long',
      month: 'long',
      day: 'numeric',
      hour: 'numeric',
      minute: 'numeric',
      timeZoneName: 'short'
    });
  };

  const renderMarketCard = (market: Market) => (
    <div
      key={market.id}
      className="bg-[#2C2D31] p-4 rounded-lg hover:bg-[#3C3D41] transition-colors"
    >
      <Link to={`/game/${market.id}`} className="block">
        <h3 className="text-lg font-semibold mb-2">{market.title}</h3>
      </Link>
      <p className="text-gray-400 text-sm mb-4">{market.description}</p>
      
      <div className="space-y-2 mb-4">
        {market.outcomes.slice(0, 3).map(outcome => (
          <button
            key={outcome.id}
            className={`w-full flex justify-between items-center text-sm p-2 rounded transition-colors ${
              selectedOutcomes[market.id] === outcome.name
                ? 'bg-blue-600'
                : 'bg-[#1A1B1E] hover:bg-[#2C2D31]'
            }`}
            onClick={() => handleOutcomeSelect(market.id, outcome.name)}
          >
            <span>{outcome.name}</span>
            <span className="text-green-500">{(outcome.odds * 100).toFixed(0)}%</span>
          </button>
        ))}
        {market.outcomes.length > 3 && (
          <div className="text-center text-sm text-gray-400 mt-2">
            +{market.outcomes.length - 3} more outcomes
          </div>
        )}
      </div>

      {selectedOutcomes[market.id] && (
        <div className="mt-4 p-4 bg-[#1A1B1E] rounded-lg">
          <div className="flex items-center space-x-4">
            <div className="flex-1">
              <input
                type="number"
                placeholder="Enter amount in USDC"
                className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg"
                value={betAmounts[market.id] || ''}
                onChange={(e) => setBetAmounts(prev => ({
                  ...prev,
                  [market.id]: e.target.value
                }))}
              />
            </div>
            <button
              className={`px-6 py-2 rounded-lg transition-colors ${
                isProcessing
                  ? 'bg-gray-600 cursor-not-allowed'
                  : 'bg-blue-600 hover:bg-blue-700'
              }`}
              onClick={() => handleBetSubmit(market.id)}
              disabled={isProcessing}
            >
              Place Bet
            </button>
          </div>

          {betAmounts[market.id] && (
            <div className="mt-3 text-sm text-gray-400">
              <div className="flex justify-between mb-1">
                <span>Trading Fee (4%)</span>
                <span>{(parseFloat(betAmounts[market.id]) * TRADING_FEE).toFixed(2)} USDC</span>
              </div>
              <div className="flex justify-between">
                <span>Potential Payout</span>
                <span className="text-green-500">
                  {calculateEstimatedShares(
                    parseFloat(betAmounts[market.id]),
                    market.outcomes.find(o => o.name === selectedOutcomes[market.id])?.odds || 0
                  ).toFixed(2)} USDC
                </span>
              </div>
            </div>
          )}
        </div>
      )}

      <div className="flex flex-col space-y-2 text-sm">
        <div className="flex justify-between items-center">
          <span className="text-blue-500">{formatVolume(market.volume)} Volume</span>
          <span className="bg-green-500/10 text-green-500 px-2 py-1 rounded-full">
            {market.status}
          </span>
        </div>
        <div className="text-gray-400">
          {formatDate(market.start_time)}
        </div>
      </div>
    </div>
  );

  const handleOutcomeSelect = (marketId: string, outcomeName: string) => {
    setSelectedOutcomes(prev => ({
      ...prev,
      [marketId]: outcomeName
    }));
  };

  const handleBetSubmit = async (marketId: string) => {
    const outcome = selectedOutcomes[marketId];
    const amount = betAmounts[marketId];
    
    if (!outcome || !amount) {
      setError('Please select an outcome and enter a bet amount');
      return;
    }

    const parsedAmount = parseFloat(amount);
    if (!parsedAmount || parsedAmount <= 0) {
      setError('Please enter a valid amount');
      return;
    }

    setError(null);
    setSelectedMarket(marketId);
    setSelectedOutcome(outcome);
    setBetAmount(amount);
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
      setSelectedOutcomes(prev => {
        const updated = { ...prev };
        delete updated[selectedMarket!];
        return updated;
      });
      setBetAmounts(prev => {
        const updated = { ...prev };
        delete updated[selectedMarket!];
        return updated;
      });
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
          <h1 className="text-3xl font-bold">Sports Markets</h1>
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
          <Info className="h-5 w-5 mr-2 flex-shrink-0" />
          {error}
        </div>
      )}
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
      
      {!isLoading && filteredMarkets.length === 0 && (
        <div className="text-center py-12">
          <p className="text-gray-400">No markets found matching your search criteria.</p>
        </div>
      )}

      {!isLoading && filteredMarkets.length > 0 && (
      <div className="space-y-8">
        {/* Premier League Games */}
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <div className="flex items-center justify-between mb-6">
            <div className="flex items-center space-x-2">
              <Soccer className="h-5 w-5 text-green-500" />
              <span className="text-lg font-semibold">Premier League</span>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {filteredMarkets
              .filter(market => 
                market.description?.includes('Premier League') || 
                market.title?.includes('Liverpool') ||
                market.title?.includes('Manchester United') ||
                market.title?.includes('Arsenal') ||
                market.title?.includes('Bournemouth')
              )
              .map(renderMarketCard)}
          </div>
        </div>

        {/* NFL Games */}
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <div className="flex items-center justify-between mb-6">
            <div className="flex items-center space-x-2">
              <Trophy className="h-5 w-5 text-yellow-500" />
              <span className="text-lg font-semibold">NFL Games</span>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {filteredMarkets
              .filter(market => 
                market.description?.includes('NFL game')
              )
              .map(renderMarketCard)}
          </div>
        </div>

        {/* Championship Markets */}
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <div className="flex items-center justify-between mb-6">
            <div className="flex items-center space-x-2">
              <Trophy className="h-5 w-5 text-yellow-500" />
              <span className="text-lg font-semibold">Championship Markets</span>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {filteredMarkets
              .filter(market => 
                (market.title.includes('Champion') || 
                market.title.includes('Winner') ||
                market.title.includes('Super Bowl')) &&
                market.title !== 'NBA Champion 2024-2025'
              )
              .map(renderMarketCard)}
          </div>
        </div>

        {/* NBA Games */}
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <div className="flex items-center justify-between mb-6">
            <div className="flex items-center space-x-2">
              <Basketball className="h-5 w-5 text-orange-500" />
              <span className="text-lg font-semibold">NBA Games</span>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {filteredMarkets
              .filter(market => 
                market.description?.includes('NBA game')
              )
              .map(renderMarketCard)}
          </div>
        </div>

        {/* MLB Markets */}
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <div className="flex items-center justify-between mb-6">
            <div className="flex items-center space-x-2">
              <Baseball className="h-5 w-5 text-yellow-500" />
              <span className="text-lg font-semibold">MLB Markets</span>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {filteredMarkets
              .filter(market => 
                market.title.includes('MLB') || 
                market.title.includes('World Series')
              )
              .map(renderMarketCard)}
          </div>
        </div>
      </div>
      )}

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

export default SportsPage;