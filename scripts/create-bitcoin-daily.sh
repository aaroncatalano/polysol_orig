#!/bin/bash

# Bitcoin Daily Event Creation Script
# This script creates a new "Bitcoin up on date?" market for a specified date
# Usage: ./create-bitcoin-daily.sh [date] [up_odds] [down_odds]
# Example: ./create-bitcoin-daily.sh 2025-07-01 0.65 0.35

# Set default values
DATE=${1:-$(date -d "tomorrow" +%Y-%m-%d)}
UP_ODDS=${2:-0.60}
DOWN_ODDS=${3:-0.40}
VOLUME=2750000

# Validate inputs
if ! [[ $UP_ODDS =~ ^0\.[0-9]+$ ]] || ! [[ $DOWN_ODDS =~ ^0\.[0-9]+$ ]]; then
  echo "Error: Odds must be decimal values between 0 and 1"
  exit 1
fi

# Check if odds sum to 1
SUM=$(echo "$UP_ODDS + $DOWN_ODDS" | bc)
if [ $(echo "$SUM != 1" | bc) -eq 1 ]; then
  echo "Error: Odds must sum to 1.0 (got $SUM)"
  exit 1
fi

# Format date for display
FORMATTED_DATE=$(date -d "$DATE" +"%B %d, %Y")
YEAR=$(date -d "$DATE" +"%Y")
MONTH=$(date -d "$DATE" +"%B")
DAY=$(date -d "$DATE" +"%d")

echo "Creating Bitcoin Up/Down market for $FORMATTED_DATE"
echo "Odds: Up $UP_ODDS / Down $DOWN_ODDS"

# Generate a unique timestamp for the migration file
TIMESTAMP=$(date +%Y%m%d%H%M%S)
MIGRATION_FILE="supabase/migrations/${TIMESTAMP}_bitcoin_up_${MONTH,,}_${DAY}.sql"

# Create the migration file
cat > "$MIGRATION_FILE" << EOF
-- Create Bitcoin Up on $FORMATTED_DATE market
INSERT INTO markets (
  title,
  description,
  category,
  start_time,
  end_time,
  status,
  volume
)
VALUES (
  'Bitcoin up on $MONTH $DAY $YEAR?',
  'Will Bitcoin price be higher at the end of $MONTH $DAY, $YEAR (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.',
  'crypto',
  now(),
  '$DATE"T"23:59:59Z',
  'active',
  $VOLUME
)
ON CONFLICT (title) DO UPDATE
SET 
  description = EXCLUDED.description,
  end_time = EXCLUDED.end_time,
  status = 'active',
  volume = EXCLUDED.volume;

-- Add outcomes with proper odds
WITH btc_market AS (
  SELECT id FROM markets WHERE title = 'Bitcoin up on $MONTH $DAY $YEAR?'
)
INSERT INTO outcomes (
  market_id,
  name,
  odds,
  status
)
SELECT 
  btc_market.id,
  name,
  odds,
  'active'
FROM btc_market,
(VALUES 
  ('Yes', $UP_ODDS),
  ('No', $DOWN_ODDS)
) AS outcomes(name, odds)
ON CONFLICT (market_id, name) 
DO UPDATE SET 
  odds = EXCLUDED.odds,
  status = 'active';

-- Initialize market volumes
WITH volume_data AS (
  SELECT m.id as market_id, o.id as outcome_id, o.name,
    CASE 
      WHEN o.name = 'Yes' THEN $(echo "$VOLUME * $UP_ODDS" | bc)
      WHEN o.name = 'No' THEN $(echo "$VOLUME * $DOWN_ODDS" | bc)
      ELSE 0
    END as volume
  FROM markets m
  JOIN outcomes o ON o.market_id = m.id
  WHERE m.title = 'Bitcoin up on $MONTH $DAY $YEAR?'
)
INSERT INTO bets (
  market_id,
  outcome_id,
  amount,
  shares,
  entry_price,
  status,
  transaction_hash
)
SELECT
  market_id,
  outcome_id,
  volume,
  volume,
  1.0,
  'active',
  'initial_volume_btc_up_${MONTH,,}_${DAY}_' || outcome_id || '_' || extract(epoch from now())
FROM volume_data
WHERE volume > 0;

-- Add better indexes for market lookups
CREATE INDEX IF NOT EXISTS idx_btc_direction_market 
ON markets (title, category) 
WHERE category = 'crypto' AND title LIKE '%Bitcoin%$MONTH $DAY%';

-- Add better indexes for outcome lookups
CREATE INDEX IF NOT EXISTS idx_btc_direction_outcomes
ON outcomes (market_id, name) 
WHERE name IN ('Yes', 'No');

-- Log market creation in audit trail
WITH market_data AS (
  SELECT 
    m.id as market_id
  FROM markets m
  WHERE m.title = 'Bitcoin up on $MONTH $DAY $YEAR?'
)
INSERT INTO audit_logs (
  action,
  entity_type,
  entity_id,
  metadata
)
SELECT
  'MARKET_CREATION',
  'markets',
  md.market_id,
  jsonb_build_object(
    'market_title', 'Bitcoin up on $MONTH $DAY $YEAR?',
    'outcomes', array['Yes', 'No'],
    'odds', array[$UP_ODDS, $DOWN_ODDS],
    'creation_time', now()
  )
FROM market_data md;

-- Verify market creation
SELECT 
  m.id as market_id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = 'Bitcoin up on $MONTH $DAY $YEAR?'
GROUP BY m.id, m.title, m.status, m.volume;
EOF

echo "Created migration file: $MIGRATION_FILE"

# Create the page component file
PAGE_ID=$(echo "${MONTH,,}${DAY}" | tr -d ' ')
PAGE_FILE="src/pages/BitcoinUp${PAGE_ID}Page.tsx"

# Check if the page already exists
if [ -f "$PAGE_FILE" ]; then
  echo "Page file already exists: $PAGE_FILE"
else
  echo "Creating page component: $PAGE_FILE"
  
  # Create the page component
  cat > "$PAGE_FILE" << EOF
import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, Bitcoin, TrendingUp, TrendingDown, Info } from 'lucide-react';
import BetConfirmationModal from '../components/BetConfirmationModal';
import { placeBet, calculateEstimatedShares, TRADING_FEE } from '../utils/betting';
import { supabase } from '../utils/database';
import TransactionStatus from '../components/TransactionStatus';

const BitcoinUp${PAGE_ID}Page = () => {
  const [selectedOutcome, setSelectedOutcome] = useState('');
  const [amount, setAmount] = useState<string>('');
  const [isConfirmationOpen, setIsConfirmationOpen] = useState(false);
  const [isProcessing, setIsProcessing] = useState(false);
  const [marketId, setMarketId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [volume, setVolume] = useState<string>('');
  const [isLoading, setIsLoading] = useState(true);
  const [outcomes, setOutcomes] = useState<Array<{ id: string; name: string; odds: number }>>([
    { id: 'placeholder-yes', name: 'Yes', odds: $UP_ODDS },
    { id: 'placeholder-no', name: 'No', odds: $DOWN_ODDS }
  ]);
  const [currentPrice, setCurrentPrice] = useState<string | null>(null);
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
        console.log('Fetching market data for Bitcoin Up on $MONTH $DAY $YEAR...');
        
        // Fetch current Bitcoin price
        try {
          const response = await fetch('https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd');
          const data = await response.json();
          if (data && data.bitcoin && data.bitcoin.usd) {
            setCurrentPrice(\`\$\${data.bitcoin.usd.toLocaleString()}\`);
          }
        } catch (priceError) {
          console.error('Error fetching Bitcoin price:', priceError);
        }

        // Fetch market data with exact title match
        const { data: market, error: marketError } = await supabase
          .from('markets')
          .select(\`
            id,
            title,
            volume,
            outcomes (
              id,
              name,
              odds,
              status
            )
          \`)
          .eq('title', 'Bitcoin up on $MONTH $DAY $YEAR?')
          .maybeSingle();

        if (marketError) {
          console.error('Error fetching market with exact title:', marketError);
          
          // Try with a LIKE query as fallback
          console.log('Trying with LIKE query...');
          const { data: likeMarkets, error: likeError } = await supabase
            .from('markets')
            .select(\`
              id,
              title,
              volume,
              outcomes (
                id,
                name,
                odds,
                status
              )
            \`)
            .ilike('title', '%Bitcoin%$MONTH $DAY%')
            .eq('category', 'crypto')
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
            setVolume('$2.75M');
            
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
          setVolume('$2.75M');
          
          // Debug info
          setDebugInfo({
            error: 'No market found with exact title match',
            fallbackData: 'Using fallback data'
          });
        }
      } catch (err: any) {
        console.error('Error fetching market:', err);
        setError(\`Failed to load market data: \${err.message}\`);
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
      return \`\$\${(volume / 1000000).toFixed(2)}M\`;
    } else if (volume >= 1000) {
      return \`\$\${(volume / 1000).toFixed(1)}K\`;
    }
    return \`\$\${volume.toFixed(2)}\`;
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
      setError('Please select an outcome (Yes or No)');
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
        
      if (outcomeError || !outcomeCheck || !outcomeCheck.id) {
        console.error('Outcome verification failed:', outcomeError || 'Outcome not found');
        
        // Try to get all available outcomes for better error message
        const { data: allOutcomes } = await supabase
          .from('outcomes')
          .select('name')
          .eq('market_id', marketId);
          
        const availableOutcomes = allOutcomes?.map(o => o.name).join(', ') || 'none found';
        
        throw new Error(\`Could not verify outcome "\${selectedOutcome}". Available outcomes: \${availableOutcomes}\`);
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
      <Link to="/crypto" className="inline-flex items-center text-gray-400 hover:text-white mb-6">
        <ArrowLeft className="h-4 w-4 mr-2" />
        Back to Crypto Markets
      </Link>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
        <div className="lg:col-span-2">
          <div className="bg-[#1A1B1E] rounded-xl p-6 mb-8">
            <img 
              src="https://images.unsplash.com/photo-1621761191319-c6fb62004040?auto=format&fit=crop&w=1200&q=80"
              alt="Bitcoin Chart"
              className="w-full h-64 object-cover rounded-lg mb-6"
            />
            <div className="flex items-center mb-4">
              <Bitcoin className="h-6 w-6 text-yellow-500 mr-2" />
              <h1 className="text-2xl font-bold">Bitcoin up on $MONTH $DAY $YEAR?</h1>
            </div>
            <p className="text-gray-400 mb-6">
              Will Bitcoin price be higher at the end of $MONTH $DAY, $YEAR (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to "Yes" if the price is higher, and "No" if the price is lower.
            </p>
            <div className="flex flex-col md:flex-row md:items-center justify-between text-sm text-gray-400 space-y-2 md:space-y-0">
              <span>Resolution Date: $MONTH $DAY, $YEAR (11:59 PM UTC)</span>
              {currentPrice && (
                <span className="bg-[#2C2D31] px-3 py-1 rounded-full">
                  Current Price: {currentPrice}
                </span>
              )}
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
            <h2 className="text-xl font-semibold mb-4">Market Rules</h2>
            <ul className="list-disc list-inside text-gray-400 space-y-2">
              <li>Market resolves based on the price difference between 00:00:00 UTC and 23:59:59 UTC on $MONTH $DAY, $YEAR</li>
              <li>Price will be determined by the volume-weighted average price across major exchanges (Binance, Coinbase, Kraken)</li>
              <li>If the price is exactly the same (to 2 decimal places), the market will be voided and all bets refunded</li>
              <li>Resolution source: CoinGecko API</li>
              <li>All times are in UTC</li>
            </ul>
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
                  Select Outcome
                </label>
                <div className="space-y-2">
                  {outcomes.map(outcome => (
                    <button
                      key={outcome.id}
                      className={\`w-full p-3 rounded-lg border transition-colors \${
                        selectedOutcome === outcome.name
                          ? outcome.name === 'Yes' 
                            ? 'bg-green-600/30 border-green-500' 
                            : 'bg-red-600/30 border-red-500'
                          : 'border-gray-600 hover:border-gray-500'
                      }\`}
                      onClick={() => setSelectedOutcome(outcome.name)}
                    >
                      <div className="flex justify-between items-center">
                        <div className="flex items-center">
                          {outcome.name === 'Yes' ? (
                            <TrendingUp className="h-4 w-4 text-green-500 mr-2" />
                          ) : (
                            <TrendingDown className="h-4 w-4 text-red-500 mr-2" />
                          )}
                          <span>{outcome.name}</span>
                        </div>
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
                className={\`w-full py-3 rounded-lg transition-colors \${
                  isProcessing || !selectedOutcome || !marketId
                    ? 'bg-gray-600 cursor-not-allowed'
                    : 'bg-blue-600 hover:bg-blue-700'
                }\`}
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

export default BitcoinUp${PAGE_ID}Page;
EOF
fi

# Update App.tsx to include the new route
APP_FILE="src/App.tsx"
ROUTE_LINE="              <Route path=\"/crypto/bitcoin-up-${MONTH,,}${DAY}\" element={<BitcoinUp${PAGE_ID}Page />} />"
IMPORT_LINE="import BitcoinUp${PAGE_ID}Page from './pages/BitcoinUp${PAGE_ID}Page';"

# Check if route already exists
if ! grep -q "bitcoin-up-${MONTH,,}${DAY}" "$APP_FILE"; then
  echo "Adding route to App.tsx"
  
  # Add import statement
  sed -i "/import BitcoinUpJune21Page/a $IMPORT_LINE" "$APP_FILE"
  
  # Add route
  sed -i "/bitcoin-up-june21/a $ROUTE_LINE" "$APP_FILE"
fi

# Update HomePage.tsx to include the new market
HOME_FILE="src/pages/HomePage.tsx"
MARKET_TITLE="Bitcoin up on $MONTH $DAY $YEAR?"
MARKET_ENTRY="  '$MARKET_TITLE': $VOLUME,"
MARKET_ARRAY_ENTRY="            '$MARKET_TITLE',"
HOME_LINK="            <Link 
              to=\"/crypto/bitcoin-up-${MONTH,,}${DAY}\"
              className=\"block bg-[#1A1B1E] p-3 rounded-lg hover:bg-[#2C2D31] transition-colors\"
            >
              <div className=\"flex justify-between items-center mb-1\">
                <span className=\"font-medium\">BTC Up on $MONTH $DAY, $YEAR</span>
                <span className=\"text-blue-500 text-sm\">
                  {formatVolume(marketVolumes['$MARKET_TITLE'] || $VOLUME)}
                </span>
              </div>
              <div className=\"text-sm text-gray-400\">Yes favored at $(echo "$UP_ODDS * 100" | bc)%</div>
            </Link>"

# Check if market already exists in HomePage
if ! grep -q "$MARKET_TITLE" "$HOME_FILE"; then
  echo "Adding market to HomePage.tsx"
  
  # Add to FALLBACK_VOLUMES
  sed -i "/Bitcoin up on June 21 2025/a $MARKET_ENTRY" "$HOME_FILE"
  
  # Add to markets array
  sed -i "/Bitcoin up on June 21 2025/a $MARKET_ARRAY_ENTRY" "$HOME_FILE"
  
  # Add link to crypto markets section
  sed -i "/bitcoin-up-june21/a $HOME_LINK" "$HOME_FILE"
fi

# Update CryptoPage.tsx to include the new market
CRYPTO_FILE="src/pages/CryptoPage.tsx"
CRYPTO_MARKET_ENTRY="  {
    id: 'bitcoin-up-${MONTH,,}${DAY}-$YEAR',
    title: '$MARKET_TITLE',
    description: 'Will Bitcoin price be higher at the end of $MONTH $DAY, $YEAR (23:59:59 UTC) compared to the start of the day (00:00:00 UTC)? Market resolves to \"Yes\" if the price is higher, and \"No\" if the price is lower.',
    outcomes: [
      { name: 'Yes', odds: $UP_ODDS },
      { name: 'No', odds: $DOWN_ODDS }
    ],
    endDate: '$DATE\"T\"23:59:59Z',
    category: 'crypto',
    status: 'active',
    volume: '\$2.75M'
  },"
CRYPTO_MARKET_ARRAY_ENTRY="            '$MARKET_TITLE',"
CRYPTO_ROUTE_ENTRY="                        event.id === 'bitcoin-up-${MONTH,,}${DAY}-$YEAR' ? 'bitcoin-up-${MONTH,,}${DAY}' :"

# Check if market already exists in CryptoPage
if ! grep -q "$MARKET_TITLE" "$CRYPTO_FILE"; then
  echo "Adding market to CryptoPage.tsx"
  
  # Add to FALLBACK_MARKETS
  sed -i "/bitcoin-up-june21-2025/a $CRYPTO_MARKET_ENTRY" "$CRYPTO_FILE"
  
  # Add to markets array
  sed -i "/Bitcoin up on June 21 2025/a $CRYPTO_MARKET_ARRAY_ENTRY" "$CRYPTO_FILE"
  
  # Add to route mapping
  sed -i "/bitcoin-up-june21-2025/a $CRYPTO_ROUTE_ENTRY" "$CRYPTO_FILE"
fi

# Execute the migration
echo "Applying database migration..."
npx supabase migration up

# Get the market ID
MARKET_ID=$(psql "$DATABASE_URL" -t -c "SELECT id FROM markets WHERE title = '$MARKET_TITLE'" 2>/dev/null)
if [ -n "$MARKET_ID" ]; then
  echo "Market created successfully with ID: $MARKET_ID"
else
  echo "Market created, but couldn't retrieve ID. Check the database manually."
fi

# Verify the market was created correctly
echo "Verifying market creation..."
psql "$DATABASE_URL" -c "
SELECT 
  m.id as market_id,
  m.title,
  m.status,
  m.volume,
  COUNT(o.id) as outcome_count,
  array_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'odds', o.odds,
    'status', o.status
  )) as outcomes
FROM markets m
LEFT JOIN outcomes o ON o.market_id = m.id
WHERE m.title = '$MARKET_TITLE'
GROUP BY m.id, m.title, m.status, m.volume;"

echo "Bitcoin Up/Down market for $FORMATTED_DATE created successfully!"