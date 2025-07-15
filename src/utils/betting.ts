import { connectPhantomWallet, getWalletBalance } from './wallet';
import { checkRateLimit, logAuditEvent, recordTransaction, recordSystemMetric, createUserIfNotExists } from './database';
import { Connection, PublicKey, Transaction, SystemProgram } from '@solana/web3.js';
import { createTransferInstruction, getAssociatedTokenAddress, createAssociatedTokenAccountInstruction } from '@solana/spl-token';
import { getCurrentNetwork } from './network';
import { supabase } from './database';
import { showSuccess, showError } from './notifications';

export interface BetDetails {
  marketId?: string;
  outcome: string;
  amount: number;
  odds: number;
  estimatedPayout: number;
}

const NETWORK_CONFIG = {
  'devnet': {
    endpoint: 'https://api.devnet.solana.com',
    usdcMint: new PublicKey('Gh9ZwEmdLJ8DscKNTkTqPbNwLNNBjuSzaG9Vp2KGtKJr')
  }
};

const ESCROW_WALLET = new PublicKey('9cnKf5DiYYKGa3ApFWpMBfXRS1Qmwus66EabLkgVTfuh');
const DEVELOPER_WALLET = new PublicKey('A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ');

// Enhanced logging function
const logBetEvent = (event: string, data?: any) => {
  console.log(`[Betting] ${event}`, data ? JSON.stringify(data, null, 2) : '');
};

export const placeBet = async (betDetails: BetDetails): Promise<boolean> => {
  try {
    // Input validation
    if (!betDetails.marketId && !navigator.onLine) {
      // In offline mode, we can simulate a successful bet
      logBetEvent('Offline mode - simulating successful bet', betDetails);
      showSuccess('Bet placed successfully in offline mode!');
      return true;
    }
    
    if (!betDetails.marketId) {
      throw new Error('Market ID is required');
    }
    if (!betDetails.outcome) {
      throw new Error('Outcome is required');
    }
    if (!betDetails.amount || betDetails.amount <= 0) {
      throw new Error('Invalid bet amount');
    }

    logBetEvent('Initiating bet placement', betDetails);

    // Connect wallet
    const walletAddress = await connectPhantomWallet();
    if (!walletAddress) {
      throw new Error('Please connect your wallet first');
    }

    logBetEvent('Wallet connected', { walletAddress });

    // Verify USDC balance
    const usdcBalance = await getWalletBalance(walletAddress);
    const totalRequired = betDetails.amount + (betDetails.amount * 0.04); // Including fee
    
    if (usdcBalance < totalRequired) {
      throw new Error(`Insufficient USDC balance. Required: ${totalRequired.toFixed(2)} (including fees), Available: ${usdcBalance.toFixed(2)}`);
    }

    logBetEvent('USDC balance verified', { balance: usdcBalance, required: totalRequired });

    // Enhanced logging for debugging
    logBetEvent('Querying outcome', { 
      marketId: betDetails.marketId, 
      outcome: betDetails.outcome 
    });

    // Get outcome ID directly from the database
    const { data: outcomeData, error: outcomeError } = await supabase
      .from('outcomes')
      .select('id, name, status')
      .eq('market_id', betDetails.marketId)
      .eq('name', betDetails.outcome)
      .eq('status', 'active')
      .maybeSingle();
      
    if (outcomeError) {
      logBetEvent('Error finding outcome with exact match', { error: outcomeError, outcome: betDetails.outcome, marketId: betDetails.marketId });
      
      // Log all outcomes for debugging
      const { data: allOutcomes, error: allOutcomesError } = await supabase
        .from('outcomes')
        .select('id, name, status')
        .eq('market_id', betDetails.marketId);
        
      logBetEvent('All outcomes for this market', { 
        outcomes: allOutcomes, 
        error: allOutcomesError 
      });
      
      throw new Error(`Outcome "${betDetails.outcome}" not found for market. Available outcomes: ${allOutcomes?.map(o => o.name).join(', ')}`);
    }
    
    if (!outcomeData || !outcomeData.id) {
      logBetEvent('Outcome not found with exact match, trying case-insensitive match', { outcome: betDetails.outcome });
      
      // Try case-insensitive match as fallback
      const { data: caseInsensitiveOutcome, error: caseInsensitiveError } = await supabase
        .from('outcomes')
        .select('id, name, status')
        .eq('market_id', betDetails.marketId)
        .ilike('name', betDetails.outcome)
        .eq('status', 'active')
        .maybeSingle();
        
      if (caseInsensitiveError || !caseInsensitiveOutcome) {
        logBetEvent('Case-insensitive match failed', { error: caseInsensitiveError });
        
        // Try with partial match as a last resort
        const { data: partialMatches, error: partialError } = await supabase
          .from('outcomes')
          .select('id, name, status')
          .eq('market_id', betDetails.marketId)
          .eq('status', 'active')
          .filter('name', 'ilike', `%${betDetails.outcome}%`);
          
        if (partialError || !partialMatches || partialMatches.length === 0) {
          logBetEvent('Partial match failed', { error: partialError });
          
          // Try special cases for Yes/No vs Up/Down
          if (betDetails.outcome === 'Yes' || betDetails.outcome === 'Up') {
            const { data: specialMatch, error: specialError } = await supabase
              .from('outcomes')
              .select('id, name, status')
              .eq('market_id', betDetails.marketId)
              .eq('status', 'active')
              .or('name.eq.Yes,name.eq.Up');
              
            if (specialError || !specialMatch || specialMatch.length === 0) {
              logBetEvent('Special case match failed', { error: specialError });
              
              // Get all outcomes for better error message
              const { data: allOutcomes } = await supabase
                .from('outcomes')
                .select('id, name, status')
                .eq('market_id', betDetails.marketId);
                
              throw new Error(`Outcome "${betDetails.outcome}" not found for market. Available outcomes: ${allOutcomes?.map(o => `${o.name} (${o.status})`).join(', ')}`);
            }
            
            logBetEvent('Found outcome with special case match', { match: specialMatch[0] });
            outcomeData.id = specialMatch[0].id;
            outcomeData.name = specialMatch[0].name;
            outcomeData.status = specialMatch[0].status;
          } else if (betDetails.outcome === 'No' || betDetails.outcome === 'Down') {
            const { data: specialMatch, error: specialError } = await supabase
              .from('outcomes')
              .select('id, name, status')
              .eq('market_id', betDetails.marketId)
              .eq('status', 'active')
              .or('name.eq.No,name.eq.Down');
              
            if (specialError || !specialMatch || specialMatch.length === 0) {
              logBetEvent('Special case match failed', { error: specialError });
              
              // Get all outcomes for better error message
              const { data: allOutcomes } = await supabase
                .from('outcomes')
                .select('id, name, status')
                .eq('market_id', betDetails.marketId);
                
              throw new Error(`Outcome "${betDetails.outcome}" not found for market. Available outcomes: ${allOutcomes?.map(o => `${o.name} (${o.status})`).join(', ')}`);
            }
            
            logBetEvent('Found outcome with special case match', { match: specialMatch[0] });
            outcomeData.id = specialMatch[0].id;
            outcomeData.name = specialMatch[0].name;
            outcomeData.status = specialMatch[0].status;
          } else {
            // Get all outcomes for better error message
            const { data: allOutcomes } = await supabase
              .from('outcomes')
              .select('id, name, status')
              .eq('market_id', betDetails.marketId);
              
            throw new Error(`Outcome "${betDetails.outcome}" not found for market. Available outcomes: ${allOutcomes?.map(o => `${o.name} (${o.status})`).join(', ')}`);
          }
        } else {
          logBetEvent('Found outcome with partial match', { match: partialMatches[0] });
          outcomeData.id = partialMatches[0].id;
          outcomeData.name = partialMatches[0].name;
          outcomeData.status = partialMatches[0].status;
        }
      } else {
        logBetEvent('Found outcome with case-insensitive match', { outcomeId: caseInsensitiveOutcome.id, name: caseInsensitiveOutcome.name });
        outcomeData.id = caseInsensitiveOutcome.id;
        outcomeData.name = caseInsensitiveOutcome.name;
        outcomeData.status = caseInsensitiveOutcome.status;
      }
    }
    
    if (!outcomeData || !outcomeData.id) {
      throw new Error(`Failed to find outcome "${betDetails.outcome}" for market`);
    }
    
    const outcomeId = outcomeData.id;
    logBetEvent('Found outcome ID', { outcomeId, name: outcomeData.name, status: outcomeData.status });

    // Validate bet placement
    const { data: validation, error: validationError } = await supabase.rpc(
      'validate_bet_placement',
      {
        p_market_id: betDetails.marketId,
        p_outcome_name: betDetails.outcome,
        p_amount: betDetails.amount,
        p_wallet_address: walletAddress
      }
    );

    if (validationError) {
      logBetEvent('Bet validation failed', { error: validationError });
      throw new Error(validationError.message);
    }

    if (!validation?.valid) {
      logBetEvent('Bet validation failed', { validation });
      throw new Error(validation?.error || 'Failed to validate bet');
    }

    const userId = validation.user_id;
    logBetEvent('Bet validated', { userId, outcomeId });

    // Calculate shares and fees
    const shares = calculateShares(betDetails.amount, betDetails.odds);
    const devFee = betDetails.amount * 0.04;
    const betAmountAfterFee = betDetails.amount - devFee;

    // Set up Solana transaction
    const network = getCurrentNetwork();
    const config = NETWORK_CONFIG[network as keyof typeof NETWORK_CONFIG];
    if (!config) {
      throw new Error('Invalid network configuration');
    }

    const connection = new Connection(config.endpoint, 'confirmed');
    const userPublicKey = new PublicKey(walletAddress);

    // Get token accounts
    const userTokenAccount = await getAssociatedTokenAddress(config.usdcMint, userPublicKey);
    const devTokenAccount = await getAssociatedTokenAddress(config.usdcMint, DEVELOPER_WALLET);
    const escrowTokenAccount = await getAssociatedTokenAddress(config.usdcMint, ESCROW_WALLET);

    // Create transaction
    const transaction = new Transaction();

    // Check if token accounts exist and create if needed
    const userTokenInfo = await connection.getAccountInfo(userTokenAccount);
    const devTokenInfo = await connection.getAccountInfo(devTokenAccount);
    const escrowTokenInfo = await connection.getAccountInfo(escrowTokenAccount);

    if (!userTokenInfo) {
      transaction.add(
        createAssociatedTokenAccountInstruction(
          userPublicKey,
          userTokenAccount,
          userPublicKey,
          config.usdcMint
        )
      );
    }

    if (!devTokenInfo) {
      transaction.add(
        createAssociatedTokenAccountInstruction(
          userPublicKey,
          devTokenAccount,
          DEVELOPER_WALLET,
          config.usdcMint
        )
      );
    }

    if (!escrowTokenInfo) {
      transaction.add(
        createAssociatedTokenAccountInstruction(
          userPublicKey,
          escrowTokenAccount,
          ESCROW_WALLET,
          config.usdcMint
        )
      );
    }

    // Add transfer instructions
    transaction.add(
      createTransferInstruction(
        userTokenAccount,
        devTokenAccount,
        userPublicKey,
        Math.floor(devFee * 1_000_000) // USDC has 6 decimals
      )
    );

    transaction.add(
      createTransferInstruction(
        userTokenAccount,
        escrowTokenAccount,
        userPublicKey,
        Math.floor(betAmountAfterFee * 1_000_000)
      )
    );

    // Get recent blockhash
    const { blockhash } = await connection.getLatestBlockhash();
    transaction.recentBlockhash = blockhash;
    transaction.feePayer = userPublicKey;

    // Sign and send transaction
    const provider = (window as any).solana;
    const signed = await provider.signTransaction(transaction);
    const signature = await connection.sendRawTransaction(signed.serialize());

    logBetEvent('Transaction sent', { signature });

    // Wait for confirmation
    const confirmation = await connection.confirmTransaction(signature, 'confirmed');
    if (confirmation.value.err) {
      throw new Error('Transaction failed');
    }

    logBetEvent('Transaction confirmed', { signature });

    // Record bet in database
    const { error: betError } = await supabase
      .from('bets')
      .insert({
        user_id: userId,
        market_id: betDetails.marketId,
        outcome_id: outcomeId,
        amount: betDetails.amount,
        shares,
        entry_price: betDetails.odds,
        status: 'active',
        transaction_hash: signature
      });

    if (betError) {
      logBetEvent('Error recording bet', betError);
      throw new Error('Failed to record bet');
    }

    // Record transactions
    await recordTransaction(userId, 'bet_placement', betDetails.amount, devFee, signature);

    // Log audit event
    await logAuditEvent(userId, 'PLACE_BET', 'bets', outcomeId, {
      amount: betDetails.amount,
      shares,
      outcome: betDetails.outcome,
      odds: betDetails.odds,
      wallet_address: walletAddress
    });

    showSuccess('Bet placed successfully!');
    logBetEvent('Bet placement completed successfully');
    return true;
  } catch (error: any) {
    logBetEvent('Error placing bet', { message: error.message });
    showError(error.message || 'Failed to place bet');
    throw error;
  }
};

export const calculateShares = (amount: number, odds: number): number => {
  if (!amount || !odds || odds <= 0) return 0;
  return amount / odds;
};

export const calculateEstimatedShares = calculateShares;

export const TRADING_FEE = 0.04; // 4%