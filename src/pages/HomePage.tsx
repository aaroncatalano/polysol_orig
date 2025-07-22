import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { TrendingUp, Award, Zap, Crown, Bitcoin, Trophy } from 'lucide-react';
import { supabase } from '../utils/database';
import { formatVolume } from '../utils/markets';
import BetConfirmationModal from '../components/BetConfirmationModal';
import TransactionStatus from '../components/TransactionStatus';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';

// Fallback data for when database connection fails
const FALLBACK_VOLUMES = {
  'Russia and Ukraine agree to ceasefire by June 29 2025': 2500000,
  'Romania Presidential Election Winner': 4000000,
  'Next Prime Minister of Canada': 8000000,
  'Bitcoin Up or Down on May 24?': 1750000,
  'Bitcoin Up or Down on May 25?': 2000000,
  'Bitcoin Up or Down on May 28, 2025?': 2250000,
  'Bitcoin Up on May 29?': 2500000,
  'Will Bitcoin go over 122K in June?': 3000000,
  'What price will Bitcoin hit in 2025?': 5500000,
  'Super Bowl LX Winner': 6500000,
  'Philadelphia Eagles vs Dallas Cowboys': 2500000,
  'Baltimore Ravens at Buffalo Bills': 1500000,
  'Minnesota Vikings at Chicago Bears': 1500000,
  'Bitcoin up on June 22 2025?': 2750000,
  'Bitcoin up on June 23 2025?': 2750000,
  'Bitcoin up on August 1 2025?': 2750000,
  'Bitcoin up on July 1 2025?': 2750000,
  'Bitcoin up on July 3 2025?': 2750000,
  'Bitcoin up on July 12 2025?': 2750000,
  'Bitcoin up on July 22 2025?': 2750000
  'Bitcoin up on July 24 2025?': 2750000,
};

interface MarketVolume {
  id: string;
  title: string;
  volume: number;
  outcomes: Array<{
    name: string;
    odds: number;
  }>;
}

const HomePage = () => {
  const [marketVolumes, setMarketVolumes] = useState<Record<string, number>>(FALLBACK_VOLUMES);
  const [marketStatuses, setMarketStatuses] = useState<Record<string, string>>({});
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    const fetchMarketVolumes = async () => {
      try {
        setIsLoading(true);
        console.log('Fetching market volumes...');
        
        const { data: markets, error } = await supabase
          .from('markets')
          .select(`
            id,
            title,
            volume,
            status,
            outcomes (
              name,
              odds
            )
          `)
          .in('title', [
            'Russia and Ukraine agree to ceasefire by June 29 2025',
            'Next president of South Korea',
            'Next Prime Minister of Canada',
            'Will Bitcoin price go over $120K by June 25th?',
            'What price will Bitcoin hit in 2025?',
            'Bitcoin Price Direction on May 12',
            'Bitcoin Up or Down on May 24?',
            'Bitcoin Up or Down on May 25?',
            'Bitcoin Up or Down on May 28, 2025?',
            'Bitcoin Up on May 29?',
            'Will Bitcoin go over 122K in June?',
            'Super Bowl LX Winner',
            'Philadelphia Eagles vs Dallas Cowboys',
            'Baltimore Ravens at Buffalo Bills',
            'Minnesota Vikings at Chicago Bears',
            'Bitcoin up on June 22 2025?',
            'Bitcoin up on June 23 2025?',
            'Bitcoin up on July 22 2025?',
            'Bitcoin up on August 1 2025?',
            'Bitcoin up on July 1 2025?',
            'Bitcoin up on July 3 2025?',
            'Bitcoin up on July 24 2025?',
            'Bitcoin up on July 12 2025?'
            'Bitcoin up on July 24 2025?',
          ]);

        if (error) throw error;

        if (markets && markets.length > 0) {
          const volumes: Record<string, number> = { ...FALLBACK_VOLUMES };
          const statuses: Record<string, string> = {};
          
          markets?.forEach(market => {
            volumes[market.title] = market.volume;
            statuses[market.title] = market.status;
          });

          setMarketVolumes(volumes);
          setMarketStatuses(statuses);
        }
      } catch (err) {
        console.error('Error fetching market volumes:', err);
        // Keep using fallback data on error
      } finally {
        setIsLoading(false);
      }
    };

    fetchMarketVolumes();
  }, []);

  // Helper function to check if a market is active
  const isMarketActive = (title: string) => {
    return marketStatuses[title] !== 'resolved';
  };
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      {/* Hero Section */}
      <div className="mb-12 text-center relative">
        <h1 className="text-3xl md:text-4xl font-bold mb-4 bg-gradient-to-r from-purple-400/50 via-purple-500/50 to-purple-600/50 bg-clip-text text-transparent">
          PolySolMarkets
        </h1>
        <p className="text-xl text-gray-400 max-w-3xl mx-auto mb-2">
          The premier decentralized prediction market platform built on Solana, using USDC for secure and instant settlements
        </p>
        <p className="text-gray-500">
          Trade on real-world events with USDC, featuring lightning-fast settlement and minimal fees
        </p>
      </div>

      {/* Featured Markets */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 mb-8">
        <Link 
          to="/sports/super-bowl-2026"
          className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
        >
          <div className="h-40 overflow-hidden">
            <img 
              src="https://images.pexels.com/photos/2570139/pexels-photo-2570139.jpeg?auto=compress&cs=tinysrgb&w=600"
              alt="Super Bowl"
              className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
            />
          </div>
          <div className="p-4">
            <div className="flex items-center space-x-2 mb-2">
              <Trophy className="h-4 w-4 text-yellow-500" />
              <h3 className="text-base font-semibold">Super Bowl LX Winner</h3>
            </div>
            <div className="flex items-center justify-between text-sm">
              <span className="text-blue-500">
                {formatVolume(marketVolumes['Super Bowl LX Winner'] || 6500000)}
              </span>
              <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                Active
              </span>
            </div>
          </div>
        </Link>

        <Link 
          to="/crypto/bitcoin-price-2025"
          className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
        >
          <div className="h-40 overflow-hidden">
            <img 
              src="https://images.unsplash.com/photo-1523961131990-5ea7c61b2107?auto=format&fit=crop&w=600&q=80"
              alt="Bitcoin 2025"
              className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
            />
          </div>
          <div className="p-4">
            <div className="flex items-center space-x-2 mb-2">
              <Bitcoin className="h-4 w-4 text-yellow-500" />
              <h3 className="text-base font-semibold">Bitcoin Price in 2025</h3>
            </div>
            <div className="flex items-center justify-between text-sm">
              <span className="text-blue-500">
                {formatVolume(marketVolumes['What price will Bitcoin hit in 2025?'] || 5500000)}
              </span>
              <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                Active
              </span>
            </div>
          </div>
        </Link>

        {isMarketActive('Bitcoin up on July 1 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-july1"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on July 1</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on July 1 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}

        {isMarketActive('Bitcoin up on July 12 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-july12"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on July 12</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on July 12 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}

        {isMarketActive('Bitcoin up on July 22 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-july22"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on July 22</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on July 22 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}

        {!isMarketActive('Bitcoin up on July 1 2025?') && isMarketActive('Bitcoin up on July 3 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-july3"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on July 3</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on July 3 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}

        {!isMarketActive('Bitcoin up on July 1 2025?') && !isMarketActive('Bitcoin up on July 3 2025?') && isMarketActive('Bitcoin up on August 1 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-august1"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on August 1</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on August 1 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}

        {isMarketActive('Bitcoin up on July 24 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-july24"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on July 24</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on July 24 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}

        {!isMarketActive('Bitcoin up on July 1 2025?') && !isMarketActive('Bitcoin up on July 3 2025?') && !isMarketActive('Bitcoin up on August 1 2025?') && isMarketActive('Bitcoin up on June 22 2025?') && (
          <Link 
            to="/crypto/bitcoin-up-june22"
            className="bg-[#1A1B1E] rounded-lg overflow-hidden hover:bg-[#2C2D31] transition-colors group"
          >
            <div className="h-40 overflow-hidden">
              <img 
                src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=600&q=80"
                alt="Bitcoin Chart"
                className="w-full h-full object-cover object-center group-hover:scale-105 transition-transform"
              />
            </div>
            <div className="p-4">
              <div className="flex items-center space-x-2 mb-2">
                <Bitcoin className="h-4 w-4 text-yellow-500" />
                <h3 className="text-base font-semibold">Bitcoin Up on June 22</h3>
              </div>
              <div className="flex items-center justify-between text-sm">
                <span className="text-blue-500">
                  {formatVolume(marketVolumes['Bitcoin up on June 22 2025?'] || 2750000)}
                </span>
                <span className="bg-green-500/10 text-green-500 px-2 py-0.5 rounded-full text-xs">
                  Active
                </span>
              </div>
            </div>
          </Link>
        )}
      </div>

      {/* Market Categories */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
        {/* Sports Markets */}
        <div className="space-y-4">
          <h2 className="text-lg font-semibold flex items-center">
            <Trophy className="h-5 w-5 mr-2 text-yellow-500" />
            Sports Markets
          </h2>
          <div className="space-y-2">
            <Link 
              to="/sports/mlb-world-series"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">World Series 2025</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['World Series Champion 2025'] || 5000000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">Dodgers favored at 24%</div>
            </Link>
            
            {isMarketActive('Baltimore Ravens at Buffalo Bills') && (
              <Link 
                to="/sports/ravens-vs-bills"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">Ravens vs Bills - Sept 7</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Baltimore Ravens at Buffalo Bills'] || 1500000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">Ravens favored at 55%</div>
              </Link>
            )}

            {isMarketActive('Minnesota Vikings at Chicago Bears') && (
              <Link 
                to="/sports/vikings-vs-bears"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">Vikings vs Bears - Sept 8</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Minnesota Vikings at Chicago Bears'] || 1500000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">Vikings favored at 55%</div>
              </Link>
            )}

            <Link 
              to="/sports/liverpool-vs-bournemouth"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">Liverpool vs Bournemouth</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['Liverpool vs AFC Bournemouth'] || 1500000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">Bournemouth favored at 65%</div>
            </Link>
          </div>
        </div>

        {/* Politics Markets */}
        <div className="space-y-4">
          <h2 className="text-lg font-semibold flex items-center">
            <Trophy className="h-5 w-5 mr-2 text-blue-500" />
            Politics Markets
          </h2>
          <div className="space-y-2">
            <Link 
              to="/politics/nyc-mayor"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">NYC Mayoral Election</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['New York City Mayoral Election'] || 3500000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">Eric Adams leads at 42%</div>
            </Link>

            <Link 
              to="/politics"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">Next President of South Korea</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['Next president of South Korea'] || 4500000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">Lee Jae-myung leads at 38%</div>
            </Link>

            <Link 
              to="/politics"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">Next Canadian PM</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['Next Prime Minister of Canada'] || 8000000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">Poilievre favored at 71%</div>
            </Link>

            <Link 
              to="/politics"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">Romania Presidential Election</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['Romania Presidential Election Winner'] || 4000000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">Călin Georgescu leads at 54%</div>
            </Link>
          </div>
        </div>

        {/* Crypto Markets */}
        <div className="space-y-4">
          <h2 className="text-lg font-semibold flex items-center">
            <Bitcoin className="h-5 w-5 mr-2 text-yellow-500" />
            Crypto Markets
          </h2>
          <div className="space-y-2">
            <Link 
              to="/crypto/bitcoin-price-2025"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">Bitcoin Price in 2025</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['What price will Bitcoin hit in 2025?'] || 5500000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">$250K-$300K leading at 25%</div>
            </Link>
            
            {isMarketActive('Will Bitcoin go over 122K in June?') && (
              <Link 
                to="/crypto/bitcoin-122k-june"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">BTC Over 122K in June</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Will Bitcoin go over 122K in June?'] || 3000000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">Yes leading at 60%</div>
              </Link>
            )}

            {isMarketActive('Will Bitcoin price go over $120K by June 25th?') && (
              <Link 
                to="/crypto/bitcoin-prediction"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">BTC Over $120K by June 25th</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Will Bitcoin price go over $120K by June 25th?'] || 3750000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">Yes leading at 60%</div>
              </Link>
            )}
            
            {isMarketActive('Bitcoin up on July 1 2025?') && (
              <Link 
                to="/crypto/bitcoin-up-july1"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">BTC Up on July 1, 2025</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Bitcoin up on July 1 2025?'] || 2750000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">No favored at 60%</div>
              </Link>
            )}
            <Link 
              to="/crypto/bitcoin-up-july12"
              className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-medium">BTC Up on July 12, 2025</span>
                <span className="text-blue-500 text-sm">
                  {formatVolume(marketVolumes['Bitcoin up on July 12 2025?'] || 2750000)}
                </span>
              </div>
              <div className="text-sm text-gray-400">No favored at 65%</div>
            </Link>

            {isMarketActive('Bitcoin up on July 12 2025?') && (
              <Link 
                to="/crypto/bitcoin-up-july12"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">BTC Up on July 12, 2025</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Bitcoin up on July 12 2025?'] || 2750000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">No favored at 65%</div>
              </Link>
            )}

            {isMarketActive('Bitcoin up on July 3 2025?') && (
              <Link 
                to="/crypto/bitcoin-up-july3"
                className="block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors"
              >
                <div className="flex justify-between items-center mb-1">
                  <span className="font-medium">BTC Up on July 3, 2025</span>
                  <span className="text-blue-500 text-sm">
                    {formatVolume(marketVolumes['Bitcoin up on July 3 2025?'] || 2750000)}
                  </span>
                </div>
                <div className="text-sm text-gray-400">Yes favored at 60%</div>
              </Link>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

export default HomePage;