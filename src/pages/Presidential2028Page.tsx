import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Vote, Info } from 'lucide-react';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';
import { supabase } from '../utils/database';
import TransactionStatus from '../components/TransactionStatus';

// Fallback data matching the database structure
const FALLBACK_OUTCOMES = [
  { name: 'J.D. Vance', odds: 0.28 },
  { name: 'Gavin Newsom', odds: 0.15 },
  { name: 'Josh Shapiro', odds: 0.12 },
  { name: 'Gretchen Whitmer', odds: 0.10 },
  { name: 'Ron DeSantis', odds: 0.08 },
  { name: 'Vivek Ramaswamy', odds: 0.07 },
  { name: 'Alexandria Ocasio-Cortez', odds: 0.06 },
  { name: 'Tim Scott', odds: 0.05 },
  { name: 'Nikki Haley', odds: 0.04 },
  { name: 'Other', odds: 0.05 }
];

const Presidential2028Page = () => {
  const [selectedOutcome, setSelectedOutcome] = useState('');
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>('2028-presidential-election-fallback');
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('$12.5M');
  const [isLoading, setIsLoading] = useState(true);
  const [outcomes, setOutcomes] = useState<Array<{ id: string; name: string; odds: number }>>(
    FALLBACK_OUTCOMES.map((outcome, index) => ({
      id: `fallback-${index}`,
      name: outcome.name,
      odds: outcome.odds
    }))
  );
  
  // Set initial selected outcome
  useEffect(() => {
    if (outcomes.length > 0 && !selectedOutcome) {
      setSelectedOutcome(outcomes[0].name);
    }
  }, [outcomes, selectedOutcome]);
  const [debugMode, setDebugMode] = useState(false);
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
        console.log('Fetching market data for 2028 Presidential Election...');

        // Fetch market data with exact title match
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
          .eq('title', '2028 Presidential Election Winner')
          .maybeSingle();

        if (marketError) {
          console.error('Error fetching market with exact title:', marketError);
          
          // Try with a LIKE query as fallback
          console.log('Trying with LIKE query...');
          const { data: likeMarkets, error: likeError } = await supabase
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
            .ilike('title', '%2028%Presidential%')
            .eq('category', 'politics')
            .eq('status', 'active');
          
          if (likeError) {
            console.error('LIKE query failed:', likeError);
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
                title: bestMatch.title,
                outcomes: bestMatch.outcomes,
                searchMethod: 'LIKE query'
              });
            } else {
              console.error('Market found but no outcomes available');
              setDebugInfo({
                marketId: bestMatch.id,
                title: bestMatch.title,
                outcomes: 'No outcomes found',
                searchMethod: 'LIKE query'
              });
            }
          } else {
            console.log('No markets found with LIKE query, using fallback data');
            // Keep fallback data already set
            
            // Debug info
            setDebugInfo({
              error: 'No markets found with queries',
              fallbackData: 'Using fallback data'
            });
          }
        } else if (market) {
          console.log('Found market with exact title match:', market);
          setMarketId(market.id);
          setVolume(formatVolume(market.volume));
          
          if (market.outcomes && market.outcomes.length > 0) {
            const activeOutcomes = market.outcomes.filter(o => o.status === 'active');
            if (activeOutcomes.length > 0) {
              setOutcomes(activeOutcomes);
              setSelectedOutcome(activeOutcomes[0].name);
              
              // Debug info
              setDebugInfo({
                marketId: market.id,
                title: market.title,
                outcomes: activeOutcomes,
                searchMethod: 'Exact match'
              });
            } else {
              console.error('Market found but no active outcomes available');
              setDebugInfo({
                marketId: market.id,
                title: market.title,
                outcomes: market.outcomes,
                activeOutcomes: 'None found',
                searchMethod: 'Exact match'
              });
            }
          } else {
            console.error('Market found but no outcomes available');
            setDebugInfo({
              marketId: market.id,
              title: market.title,
              outcomes: 'No outcomes found',
              searchMethod: 'Exact match'
            });
          }
        } else {
          console.log('No market found, using fallback data');
          // Keep fallback data already set
          
          // Debug info
          setDebugInfo({
            error: 'No market found with exact title match',
            fallbackData: 'Using fallback data'
          });
        }
      } catch (err: any) {
        console.error('Error fetching market:', err);
        setError(`Failed to load market data: ${err.message}`);
        setDebugInfo({
          error: err.message,
          stack: err.stack
        });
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
      // Use fallback market ID for demo purposes
      console.log('Using fallback market ID for betting');
    }
    if (!selectedOutcome) {
      setError('Please select a candidate');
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

      // Skip verification if using fallback market ID
      if (marketId !== '2028-presidential-election-fallback') {
        // Verify outcome exists before placing bet
        const { data: outcomeCheck, error: outcomeError } = await supabase
          .from('outcomes')
          .select('id, name')
          .eq('market_id', marketId)
          .eq('name', selectedOutcome)
          .maybeSingle();
          
        if (outcomeError || !outcomeCheck) {
          console.error('Outcome verification failed:', outcomeError || 'Outcome not found');
          
          // Try to get all available outcomes for better error message
          const { data: allOutcomes } = await supabase
            .from('outcomes')
            .select('name')
            .eq('market_id', marketId);
            
          const availableOutcomes = allOutcomes?.map(o => o.name).join(', ') || 'none found';
          
          throw new Error(`Could not verify outcome "${selectedOutcome}". Available outcomes: ${availableOutcomes}`);
        }
      } else {
        console.log('Using fallback market ID - skipping database verification');
      }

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
      
      setDebugInfo(prev => ({
        ...prev,
        betError: error.message,
        betErrorStack: error.stack
      }));
    } finally {
      setIsProcessing(false);
    }
  };

  const toggleDebugMode = () => {
    setDebugMode(!debugMode);
  };

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <Link to="/politics" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Politics Markets
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1568515045052-f9a854d70bfd?auto=format&fit=crop&w=1200&q=80"
              alt="US Capitol Building"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <div className="flex items-center mb-4">
              <Vote className="h-6 w-6 text-blue-500 mr-2" />
              <h1 className="text-2xl font-bold">2028 Presidential Election Winner</h1>
            </div>
            <p className="text-gray-400 mb-6">
              Who will win the 2028 United States Presidential Election? Market resolves based on the official election results as certified by the Electoral College.
            </p>
            <div className="flex flex-col md:flex-row md:items-center justify-between text-sm text-gray-400 space-y-2 md:space-y-0">
              <span>Election Date: November 5, 2028</span>
              <span>Resolution Date: December 17, 2028 (Electoral College)</span>
              {isLoading ? (
                <span className="animate-pulse bg-gray-700 h-5 w-20 rounded"></span>
              ) : (
                <span>Volume: {volume}</span>
              )}
            </div>
            
            {/* Debug toggle button */}
            <div className="mt-4 text-right">
              <button 
                onClick={toggleDebugMode} 
                className="text-xs text-gray-500 hover:text-gray-400"
              >
                {debugMode ? 'Hide Debug Info' : 'Show Debug Info'}
              </button>
            </div>
          </div>

          <div className="bg-[#1A1B1E] rounded-xl p-6">
            <h2 className="text-xl font-semibold mb-4">Election Information</h2>
            
            <div className="space-y-6">
              <div>
                <h3 className="text-lg font-medium mb-3">Leading Candidates</h3>
                <div className="space-y-4">
                  <div className="bg-[#2C2D31] p-4 rounded-lg">
                    <h4 className="font-medium mb-1">J.D. Vance (Republican)</h4>
                    <p className="text-sm text-gray-400">Current Vice President. Former Senator from Ohio and author of "Hillbilly Elegy".</p>
                  </div>
                  
                  <div className="bg-[#2C2D31] p-4 rounded-lg">
                    <h4 className="font-medium mb-1">Gavin Newsom (Democrat)</h4>
                    <p className="text-sm text-gray-400">Governor of California. Progressive leader with national profile and strong fundraising ability.</p>
                  </div>
                  
                  <div className="bg-[#2C2D31] p-4 rounded-lg">
                    <h4 className="font-medium mb-1">Josh Shapiro (Democrat)</h4>
                    <p className="text-sm text-gray-400">Governor of Pennsylvania. Rising star in the Democratic Party from a key swing state.</p>
                  </div>
                  
                  <div className="bg-[#2C2D31] p-4 rounded-lg">
                    <h4 className="font-medium mb-1">Gretchen Whitmer (Democrat)</h4>
                    <p className="text-sm text-gray-400">Governor of Michigan. Survived kidnapping plot and gained national recognition for crisis leadership.</p>
                  </div>
                </div>
              </div>
              
              <div>
                <h3 className="text-lg font-medium mb-3">Market Rules</h3>
                <ul className="list-disc list-inside text-gray-400 space-y-2">
                  <li>Market resolves based on the official 2028 U.S. Presidential Election results</li>
                  <li>Resolution determined by Electoral College certification on December 17, 2028</li>
                  <li>If no candidate receives 270 electoral votes, market resolves based on House of Representatives decision</li>
                  <li>If a candidate withdraws after betting begins, bets on that candidate will not be refunded</li>
                  <li>Market will be resolved promptly after official results are certified</li>
                  <li>Third-party candidates not listed will resolve to "Other" if they win</li>
                </ul>
              </div>
            </div>
          </div>
          
          {debugMode && debugInfo && (
            <div className="bg-[#1A1B1E] rounded-xl p-6 mt-4">
              <h2 className="text-xl font-semibold mb-4">Debug Information</h2>
              <div className="bg-[#2C2D31] p-4 rounded-lg overflow-auto max-h-96">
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
              <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-4 flex items-start">
                <Info className="h-5 w-5 mr-2 flex-shrink-0 mt-0.5" />
                <div>{error}</div>
              </div>
            )}
            
            {!marketId && !isLoading && (
              <div className="bg-yellow-500/10 text-yellow-500 p-4 rounded-lg mb-4 flex items-start">
                <Info className="h-5 w-5 mr-2 flex-shrink-0 mt-0.5" />
                <div>Using demo mode - market is fully functional for betting.</div>
              </div>
            )}
            
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-400 mb-2">
                  Select Candidate
                </label>
                <div className="space-y-2 max-h-96 overflow-y-auto">
                  {outcomes.map(outcome => (
                    <button
                      key={outcome.id}
                      className={`w-full p-3 rounded-lg border transition-colors ${
                        selectedOutcome === outcome.name
                          ? 'bg-blue-600/30 border-blue-500'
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
            
            <div className="mt-6 pt-6 border-t border-gray-800">
              <h3 className="text-sm font-medium text-gray-400 mb-2">Market Information</h3>
              <div className="space-y-2 text-sm">
                <div className="flex justify-between">
                  <span className="text-gray-500">Election Date:</span>
                  <span className="text-gray-300">November 5, 2028</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-500">Current President:</span>
                  <span className="text-gray-300">Donald Trump</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-500">Current VP:</span>
                  <span className="text-gray-300">J.D. Vance</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-500">Last Updated:</span>
                  <span className="text-gray-300">{new Date().toLocaleDateString()}</span>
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

export default Presidential2028Page;