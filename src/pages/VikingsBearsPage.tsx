import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Trophy, Info } from 'lucide-react';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';
import { supabase } from '../utils/database';
import TransactionStatus from '../components/TransactionStatus';

const VikingsBearsPage = () => {
  const [selectedOutcome, setSelectedOutcome] = useState('');
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('$1.5M');
  const [isLoading, setIsLoading] = useState(true);
  const [outcomes, setOutcomes] = useState<Array<{ id: string; name: string; odds: number }>>([
    { id: 'placeholder-vikings', name: 'Minnesota Vikings', odds: 0.55 },
    { id: 'placeholder-bears', name: 'Chicago Bears', odds: 0.45 }
  ]);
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
        console.log('Fetching market data for Vikings vs Bears...');

        // Create market if it doesn't exist
        const { data: existingMarket, error: checkError } = await supabase
          .from('markets')
          .select('id')
          .eq('title', 'Minnesota Vikings at Chicago Bears')
          .maybeSingle();

        if (checkError) {
          console.error('Error checking for existing market:', checkError);
        }

        let market;
        if (!existingMarket) {
          console.log('Market not found, creating new market...');
          
          // Create market
          const { data: newMarket, error: createError } = await supabase
            .from('markets')
            .insert({
              title: 'Minnesota Vikings at Chicago Bears',
              description: 'NFL game between Minnesota Vikings and Chicago Bears on September 8, 2024',
              category: 'sports',
              start_time: '2024-09-08T13:00:00-04:00',
              end_time: '2024-09-08T16:30:00-04:00',
              status: 'active',
              volume: 1500000
            })
            .select()
            .single();
          
          if (createError) {
            console.error('Error creating market:', createError);
            throw createError;
          }
          
          market = newMarket;
          console.log('Created new market:', market);
          
          // Create outcomes
          const { data: newOutcomes, error: outcomesError } = await supabase
            .from('outcomes')
            .insert([
              { market_id: market.id, name: 'Minnesota Vikings', odds: 0.55, status: 'active' },
              { market_id: market.id, name: 'Chicago Bears', odds: 0.45, status: 'active' }
            ])
            .select();
          
          if (outcomesError) {
            console.error('Error creating outcomes:', outcomesError);
            throw outcomesError;
          }
          
          // Initialize market volumes
          const vikingsOutcome = newOutcomes.find(o => o.name === 'Minnesota Vikings');
          const bearsOutcome = newOutcomes.find(o => o.name === 'Chicago Bears');
          
          if (vikingsOutcome && bearsOutcome) {
            const { error: betsError } = await supabase
              .from('bets')
              .insert([
                {
                  market_id: market.id,
                  outcome_id: vikingsOutcome.id,
                  amount: 825000,
                  shares: 825000,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: `initial_volume_vikings_bears_vikings_${Date.now()}`
                },
                {
                  market_id: market.id,
                  outcome_id: bearsOutcome.id,
                  amount: 675000,
                  shares: 675000,
                  entry_price: 1.0,
                  status: 'active',
                  transaction_hash: `initial_volume_vikings_bears_bears_${Date.now()}`
                }
              ]);
            
            if (betsError) {
              console.error('Error creating initial bets:', betsError);
            }
          }
          
          // Fetch the outcomes to display
          const { data: outcomes } = await supabase
            .from('outcomes')
            .select('id, name, odds, status')
            .eq('market_id', market.id)
            .eq('status', 'active');
          
          if (outcomes && outcomes.length > 0) {
            setOutcomes(outcomes);
            setSelectedOutcome(outcomes[0].name);
          }
        } else {
          console.log('Market found, fetching details...');
          
          // Fetch existing market details
          const { data: existingMarketDetails, error: detailsError } = await supabase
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
            .eq('id', existingMarket.id)
            .single();
          
          if (detailsError) {
            console.error('Error fetching market details:', detailsError);
            throw detailsError;
          }
          
          market = existingMarketDetails;
          
          if (market.outcomes && market.outcomes.length > 0) {
            const activeOutcomes = market.outcomes.filter(o => o.status === 'active');
            if (activeOutcomes.length > 0) {
              setOutcomes(activeOutcomes);
              setSelectedOutcome(activeOutcomes[0].name);
            }
          }
        }
        
        // Set market data
        setMarketId(market.id);
        setVolume(formatVolume(market.volume));
        
        // Set debug info
        setDebugInfo({
          marketId: market.id,
          title: market.title,
          outcomes: market.outcomes,
          searchMethod: 'Direct creation/query'
        });
      } catch (err: any) {
        console.error('Error fetching/creating market:', err);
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
      setError('Market not found. Please try refreshing the page.');
      setDebugInfo(prev => ({
        ...prev,
        error: 'Market ID not found when submitting bet',
        marketId,
        selectedOutcome
      }));
      return;
    }
    if (!selectedOutcome) {
      setError('Please select a team');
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
      <Link to="/sports" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Sports
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1566577739112-5180d4bf9390?auto=format&fit=crop&w=1200&q=80"
              alt="NFL Football"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <div className="flex items-center mb-4">
              <Trophy className="h-6 w-6 text-yellow-500 mr-2" />
              <h1 className="text-2xl font-bold">Minnesota Vikings at Chicago Bears</h1>
            </div>
            <p className="text-gray-400 mb-6">
              NFL game between Minnesota Vikings and Chicago Bears on September 8, 2024. Place your bets on which team will win this exciting NFC North divisional matchup.
            </p>
            <div className="flex flex-col md:flex-row md:items-center justify-between text-sm text-gray-400 space-y-2 md:space-y-0">
              <span>Game Date: September 8, 2024 at 1:00 PM ET</span>
              <span>Venue: Soldier Field, Chicago, IL</span>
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
            <h2 className="text-xl font-semibold mb-4">Team Stats</h2>
            
            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              <div className="bg-[#2C2D31] p-4 rounded-lg">
                <h3 className="text-lg font-medium mb-3 text-purple-500">Minnesota Vikings</h3>
                <div className="space-y-2 text-sm text-gray-400">
                  <div className="flex justify-between">
                    <span>2023 Record:</span>
                    <span>7-10</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Away Record:</span>
                    <span>2-6</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Points Per Game:</span>
                    <span>21.9</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Yards Per Game:</span>
                    <span>344.2</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Last Season vs Bears:</span>
                    <span>1-1</span>
                  </div>
                </div>
              </div>
              
              <div className="bg-[#2C2D31] p-4 rounded-lg">
                <h3 className="text-lg font-medium mb-3 text-blue-500">Chicago Bears</h3>
                <div className="space-y-2 text-sm text-gray-400">
                  <div className="flex justify-between">
                    <span>2023 Record:</span>
                    <span>7-10</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Home Record:</span>
                    <span>5-3</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Points Per Game:</span>
                    <span>21.2</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Yards Per Game:</span>
                    <span>323.2</span>
                  </div>
                  <div className="flex justify-between">
                    <span>Last Season vs Vikings:</span>
                    <span>1-1</span>
                  </div>
                </div>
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
                <div>Market data is still loading or could not be found. Please wait or refresh the page.</div>
              </div>
            )}
            
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-400 mb-2">
                  Select Team
                </label>
                <div className="space-y-2">
                  {outcomes.map(outcome => (
                    <button
                      key={outcome.id}
                      className={`w-full p-3 rounded-lg border transition-colors ${
                        selectedOutcome === outcome.name
                          ? outcome.name === 'Minnesota Vikings' 
                            ? 'bg-purple-600/30 border-purple-500' 
                            : 'bg-blue-600/30 border-blue-500'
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
                  isProcessing || !selectedOutcome || !marketId
                    ? 'bg-gray-600 cursor-not-allowed'
                    : 'bg-blue-600 hover:bg-blue-700'
                }`}
                onClick={handleBetSubmit}
                disabled={isProcessing || !selectedOutcome || !marketId}
              >
                {isProcessing ? 'Processing...' : !marketId ? 'Market Not Available' : 'Place Bet'}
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

export default VikingsBearsPage;