import { supabase } from './database';

export const getMarketVolume = async (marketId: string): Promise<number> => {
  try {
    const { data: bets } = await supabase
      .from('bets')
      .select(`
        amount
      `)
      .eq('market_id', marketId)
      .eq('status', 'active');
    
    return bets?.reduce((sum, bet) => sum + bet.amount, 0) || 0;
  } catch (error) {
    console.error('Error fetching market volume:', error);
    return 0;
  }
};

export const formatVolume = (volume: number): string => {
  if (!volume) return '$0';
  
  if (volume >= 1000000) {
    return `$${(volume / 1000000).toFixed(2)}M`;
  } else if (volume >= 1000) {
    return `$${(volume / 1000).toFixed(1)}K`;
  }
  return `$${volume.toFixed(2)}`;
};

export const validateMarket = (marketData: any): string[] => {
  const errors: string[] = [];

  if (!marketData.title) {
    errors.push('Title is required');
  }

  if (!marketData.description) {
    errors.push('Description is required');
  }

  if (!marketData.category) {
    errors.push('Category is required');
  }

  if (!marketData.outcomes || !Array.isArray(marketData.outcomes)) {
    errors.push('Outcomes must be an array');
  } else {
    const oddsSum = marketData.outcomes.reduce((sum: number, outcome: any) => sum + outcome.odds, 0);
    if (Math.abs(oddsSum - 1) > 0.0001) {
      errors.push('Outcome odds must sum to 1.0');
    }
  }

  return errors;
};

export const createMarket = async (marketData: any): Promise<any> => {
  try {
    // Create market
    const { data: market, error: marketError } = await supabase
      .from('markets')
      .insert({
        title: marketData.title,
        description: marketData.description,
        category: marketData.category,
        start_time: new Date().toISOString(),
        end_time: marketData.resolutionDate || marketData.endDate,
        status: 'active',
        volume: marketData.initialVolume || 0 // Initialize with volume if provided
      })
      .select()
      .single();

    if (marketError) throw marketError;

    // Create outcomes
    const outcomesData = marketData.outcomes.map((outcome: any) => ({
      market_id: market.id,
      name: outcome.name,
      odds: outcome.odds,
      status: 'active'
    }));

    const { error: outcomesError } = await supabase
      .from('outcomes')
      .insert(outcomesData);

    if (outcomesError) throw outcomesError;

    // Initialize market volume if specified
    if (marketData.initialVolume && marketData.initialVolume > 0) {
      // Create initial bets to establish volume
      const initialBets = [];
      
      // Get the outcome IDs from the database
      const { data: outcomes } = await supabase
        .from('outcomes')
        .select('id, name, odds')
        .eq('market_id', market.id);
        
      if (outcomes && outcomes.length > 0) {
        for (const outcome of outcomes) {
          // Distribute volume based on odds
          const volumeForOutcome = marketData.initialVolume * outcome.odds;
          
          initialBets.push({
            market_id: market.id,
            outcome_id: outcome.id,
            amount: volumeForOutcome,
            shares: volumeForOutcome,
            entry_price: 1.0,
            status: 'active',
            transaction_hash: `initial_volume_${market.id}_${outcome.name}_${Date.now()}`
          });
        }
        
        // Insert the initial bets
        await supabase.from('bets').insert(initialBets);
      }
    }

    return market;
  } catch (error) {
    console.error('Error creating market:', error);
    throw error;
  }
};

export const updateMarket = async (marketId: string, updates: any): Promise<any> => {
  try {
    const { data: market, error: marketError } = await supabase
      .from('markets')
      .update(updates)
      .eq('id', marketId)
      .select()
      .single();

    if (marketError) throw marketError;
    return market;
  } catch (error) {
    console.error('Error updating market:', error);
    throw error;
  }
};

export const resolveMarket = async (
  marketId: string,
  winningOutcomeId: string
): Promise<void> => {
  try {
    // Begin transaction
    const { error: beginError } = await supabase.rpc('begin_transaction');
    if (beginError) throw beginError;

    try {
      // Update market status
      const { error: marketError } = await supabase
        .from('markets')
        .update({ 
          status: 'resolved',
          resolution_time: new Date().toISOString()
        })
        .eq('id', marketId);

      if (marketError) throw marketError;

      // Update winning outcome
      const { error: outcomeError } = await supabase
        .from('outcomes')
        .update({ status: 'winner' })
        .eq('id', winningOutcomeId)
        .eq('market_id', marketId);

      if (outcomeError) throw outcomeError;

      // Update other outcomes
      const { error: otherOutcomesError } = await supabase
        .from('outcomes')
        .update({ status: 'loser' })
        .eq('market_id', marketId)
        .neq('id', winningOutcomeId);

      if (otherOutcomesError) throw otherOutcomesError;

      // Get winning bets
      const { data: winningBets, error: betsError } = await supabase
        .from('bets')
        .select('id, user_id, shares')
        .eq('market_id', marketId)
        .eq('outcome_id', winningOutcomeId)
        .eq('status', 'active');

      if (betsError) throw betsError;

      // Process payouts
      if (winningBets && winningBets.length > 0) {
        // Create payout transactions
        const payoutData = winningBets.map(bet => ({
          user_id: bet.user_id,
          type: 'payout',
          amount: bet.shares,
          status: 'confirmed',
          signature: `payout_${marketId}_${bet.id}_${Date.now()}`
        }));

        const { error: payoutError } = await supabase
          .from('transactions')
          .insert(payoutData);

        if (payoutError) throw payoutError;

        // Update winning bets
        const { error: updateWinningError } = await supabase
          .from('bets')
          .update({
            status: 'won',
            payout_amount: supabase.rpc('get_column', { column_name: 'shares' }),
            resolved_at: new Date().toISOString()
          })
          .eq('market_id', marketId)
          .eq('outcome_id', winningOutcomeId)
          .eq('status', 'active');

        if (updateWinningError) throw updateWinningError;
      }

      // Update losing bets
      const { error: losingBetsError } = await supabase
        .from('bets')
        .update({ 
          status: 'lost',
          resolved_at: new Date().toISOString()
        })
        .eq('market_id', marketId)
        .neq('outcome_id', winningOutcomeId)
        .eq('status', 'active');

      if (losingBetsError) throw losingBetsError;

      // Commit transaction
      const { error: commitError } = await supabase.rpc('commit_transaction');
      if (commitError) throw commitError;
    } catch (txError) {
      // Rollback on error
      const { error: rollbackError } = await supabase.rpc('rollback_transaction');
      if (rollbackError) {
        console.error('Error rolling back transaction:', rollbackError);
      }
      throw txError;
    }
  } catch (error) {
    console.error('Error resolving market:', error);
    throw error;
  }
};

export const getMarketByTitle = async (title: string): Promise<any> => {
  try {
    const { data: market, error } = await supabase
      .from('markets')
      .select(`
        *,
        outcomes (
          id,
          name,
          odds,
          status
        )
      `)
      .eq('title', title)
      .single();

    if (error) throw error;
    return market;
  } catch (error) {
    console.error(`Error fetching market with title "${title}":`, error);
    throw error;
  }
};

export const getMarketById = async (id: string): Promise<any> => {
  try {
    const { data: market, error } = await supabase
      .from('markets')
      .select(`
        *,
        outcomes (
          id,
          name,
          odds,
          status
        )
      `)
      .eq('id', id)
      .single();

    if (error) throw error;
    return market;
  } catch (error) {
    console.error(`Error fetching market with id "${id}":`, error);
    throw error;
  }
};

export const hideResolvedMarkets = async (): Promise<void> => {
  try {
    // This function doesn't actually delete or hide markets in the database
    // It's used by the UI to filter out resolved markets
    console.log('Hiding resolved markets in UI');
  } catch (error) {
    console.error('Error hiding resolved markets:', error);
    throw error;
  }
};

// Function to get all active markets with volumes
export const getAllMarketsWithVolumes = async (): Promise<Record<string, number>> => {
  try {
    const { data: markets, error } = await supabase
      .from('markets')
      .select('id, title, volume')
      .eq('status', 'active');
    
    if (error) throw error;
    
    const volumes: Record<string, number> = {};
    markets?.forEach(market => {
      volumes[market.title] = market.volume || 0;
    });
    
    return volumes;
  } catch (error) {
    console.error('Error fetching market volumes:', error);
    return {};
  }
};

// Function to get market data with fallback mechanisms
export const getMarketWithFallback = async (title: string, category: string): Promise<any> => {
  try {
    // Try exact title match first
    const { data: market, error: marketError } = await supabase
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
      .eq('title', title)
      .maybeSingle();
    
    if (!marketError && market) {
      console.log(`Found market with exact title match: ${market.id}`);
      return market;
    }
    
    // Try with LIKE query if exact match fails
    console.log(`No exact match for "${title}", trying LIKE query...`);
    const searchTerms = title.split(' ').filter(term => term.length > 3);
    
    if (searchTerms.length === 0) {
      console.log('No suitable search terms found');
      return null;
    }
    
    // Build LIKE query with multiple terms
    let query = supabase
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
      .eq('category', category)
      .eq('status', 'active');
    
    // Add the first search term
    query = query.ilike('title', `%${searchTerms[0]}%`);
    
    // Add additional search terms if available
    for (let i = 1; i < Math.min(searchTerms.length, 3); i++) {
      query = query.ilike('title', `%${searchTerms[i]}%`);
    }
    
    const { data: markets, error: likeError } = await query;
    
    if (likeError) {
      console.error('LIKE query failed:', likeError);
      return null;
    }
    
    if (markets && markets.length > 0) {
      console.log(`Found ${markets.length} markets with LIKE query`);
      return markets[0]; // Return the first match
    }
    
    console.log('No markets found with LIKE query');
    return null;
  } catch (error) {
    console.error('Error in getMarketWithFallback:', error);
    return null;
  }
};