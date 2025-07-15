import React, { useState, useEffect, useRef } from 'react';
import { Search, X } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../utils/database';

interface SearchResult {
  id: string;
  title: string;
  category: string;
  volume: number;
  status: string;
  path: string;
}

const SearchBar: React.FC = () => {
  const [query, setQuery] = useState('');
  const [isOpen, setIsOpen] = useState(false);
  const [results, setResults] = useState<SearchResult[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const searchRef = useRef<HTMLDivElement>(null);
  const searchTimeout = useRef<NodeJS.Timeout>();
  const navigate = useNavigate();

  useEffect(() => {
    const handleClickOutside = (event: MouseEvent) => {
      if (searchRef.current && !searchRef.current.contains(event.target as Node)) {
        setIsOpen(false);
      }
    };

    document.addEventListener('mousedown', handleClickOutside);
    return () => document.removeEventListener('mousedown', handleClickOutside);
  }, []);

  useEffect(() => {
    const searchMarkets = async () => {
      if (query.length < 2) {
        setResults([]);
        return;
      }

      setIsLoading(true);

      try {
        const { data: markets, error } = await supabase
          .from('markets')
          .select(`
            id,
            title,
            category,
            volume,
            status
          `)
          .or(`
            title.ilike.%${query}%,
            category.ilike.%${query}%,
            description.ilike.%${query}%
          `)
          .order('volume', { ascending: false })
          .limit(10);

        if (error) throw error;

        const formattedResults: SearchResult[] = markets.map(market => ({
          id: market.id,
          title: market.title,
          category: market.category,
          volume: market.volume,
          status: market.status,
          path: getMarketPath(market.category, market.title)
        }));

        setResults(formattedResults);
        setIsOpen(true);
      } catch (error) {
        console.error('Search error:', error);
        setResults([]);
      } finally {
        setIsLoading(false);
      }
    };

    // Debounce search to avoid too many database queries
    if (searchTimeout.current) {
      clearTimeout(searchTimeout.current);
    }

    searchTimeout.current = setTimeout(() => {
      searchMarkets();
    }, 300);

    return () => {
      if (searchTimeout.current) {
        clearTimeout(searchTimeout.current);
      }
    };
  }, [query]);

  const getMarketPath = (category: string, title: string): string => {
    const slug = title.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    
    switch (category) {
      case 'sports':
        if (title.includes('NCAA')) return '/sports/ncaa-tournament';
        if (title.includes('Premier League')) return '/sports/epl-winner';
        if (title.includes('Eagles') && title.includes('Cowboys')) return '/sports/eagles-vs-cowboys';
        return `/sports/${slug}`;
      case 'crypto':
        if (title.includes('Bitcoin')) return '/crypto/bitcoin-price';
        return `/crypto/${slug}`;
      case 'politics':
        return `/politics/${slug}`;
      default:
        return `/market/${slug}`;
    }
  };

  const handleSelect = (result: SearchResult) => {
    navigate(result.path);
    setQuery('');
    setIsOpen(false);
  };

  return (
    <div className="relative w-full" ref={searchRef}>
      <div className="relative">
        <input
          type="text"
          placeholder="Search markets"
          className="w-full bg-[#2C2D31] text-white px-4 py-2 rounded-lg pl-10 pr-10"
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          onFocus={() => setIsOpen(true)}
        />
        <Search className={`absolute left-3 top-2.5 h-5 w-5 ${isLoading ? 'animate-spin text-blue-400' : 'text-gray-400'}`} />
        {query && (
          <button
            onClick={() => setQuery('')}
            className="absolute right-3 top-2.5 text-gray-400 hover:text-white"
          >
            <X className="h-5 w-5" />
          </button>
        )}
      </div>

      {isOpen && results.length > 0 && (
        <div className="absolute top-full left-0 right-0 mt-2 bg-[#2C2D31] rounded-lg shadow-lg overflow-hidden z-50 max-h-[60vh] overflow-y-auto">
          {results.map((result) => (
            <button
              key={result.id}
              className="w-full px-4 py-3 text-left hover:bg-[#3C3D41] transition-colors"
              onClick={() => handleSelect(result)}
            >
              <div className="flex justify-between items-start">
                <div>
                  <div className="text-white">{result.title}</div>
                  <div className="text-sm text-gray-400 capitalize">{result.category}</div>
                </div>
                <div className="text-right">
                  <div className="text-sm text-blue-400">${result.volume.toLocaleString()} Vol</div>
                  <div className="text-xs text-green-500">{result.status}</div>
                </div>
              </div>
            </button>
          ))}
        </div>
      )}

      {isOpen && query.length >= 2 && results.length === 0 && (
        <div className="absolute top-full left-0 right-0 mt-2 bg-[#2C2D31] rounded-lg shadow-lg overflow-hidden z-50">
          <div className="px-4 py-3 text-gray-400">
            {isLoading ? 'Searching...' : 'No results found'}
          </div>
        </div>
      )}
    </div>
  );
};

export default SearchBar;