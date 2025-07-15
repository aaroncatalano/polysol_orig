/**
 * Sports Data and Market Management
 */

import { supabase } from './database';

export interface TeamStats {
  wins: number;
  losses: number;
  draws?: number;
  winPercentage: string;
  streak: string;
}

export interface Game {
  id: string;
  homeTeam: {
    name: string;
    stats: TeamStats;
    odds: number;
  };
  awayTeam: {
    name: string;
    stats: TeamStats;
    odds: number;
  };
  drawOdds?: number;
  date: string;
  time: string;
  venue: string;
  status: 'upcoming' | 'live' | 'resolved';
  volume?: string;
}

// NBA Games Data
export const NBA_GAMES: Game[] = [
  {
    id: 'nba_bos_nyk_20260330',
    homeTeam: {
      name: 'Boston Celtics',
      stats: {
        wins: 42,
        losses: 12,
        winPercentage: '.778',
        streak: 'W5'
      },
      odds: 0.65
    },
    awayTeam: {
      name: 'New York Knicks',
      stats: {
        wins: 35,
        losses: 20,
        winPercentage: '.636',
        streak: 'W3'
      },
      odds: 0.35
    },
    date: '2026-03-30',
    time: '7:30 PM ET',
    venue: 'TD Garden',
    status: 'upcoming',
    volume: '$2.5M'
  },
  {
    id: 'nba_den_phx_20260330',
    homeTeam: {
      name: 'Denver Nuggets',
      stats: {
        wins: 39,
        losses: 15,
        winPercentage: '.722',
        streak: 'W4'
      },
      odds: 0.55
    },
    awayTeam: {
      name: 'Phoenix Suns',
      stats: {
        wins: 33,
        losses: 22,
        winPercentage: '.600',
        streak: 'L2'
      },
      odds: 0.45
    },
    date: '2026-03-30',
    time: '9:00 PM ET',
    venue: 'Ball Arena',
    status: 'upcoming',
    volume: '$1.8M'
  },
  {
    id: 'nba_gsw_lal_20260330',
    homeTeam: {
      name: 'Golden State Warriors',
      stats: {
        wins: 31,
        losses: 24,
        winPercentage: '.564',
        streak: 'W2'
      },
      odds: 0.48
    },
    awayTeam: {
      name: 'Los Angeles Lakers',
      stats: {
        wins: 32,
        losses: 23,
        winPercentage: '.582',
        streak: 'L1'
      },
      odds: 0.52
    },
    date: '2026-03-30',
    time: '10:00 PM ET',
    venue: 'Chase Center',
    status: 'upcoming',
    volume: '$3.1M'
  }
];

// Premier League Games
export const EPL_GAMES: Game[] = [
  {
    id: 'epl_mci_ars_20240331',
    homeTeam: {
      name: 'Manchester City',
      stats: {
        wins: 18,
        losses: 3,
        draws: 5,
        winPercentage: '.731',
        streak: 'W3'
      },
      odds: 0.425
    },
    awayTeam: {
      name: 'Arsenal',
      stats: {
        wins: 19,
        losses: 4,
        draws: 3,
        winPercentage: '.750',
        streak: 'W5'
      },
      odds: 0.325
    },
    drawOdds: 0.25,
    date: '2024-03-31',
    time: '11:30 AM ET',
    venue: 'Etihad Stadium',
    status: 'upcoming'
  }
];

// Premier League Winner Market
export const EPL_WINNER_MARKET = {
  id: 'epl_winner_2024_25',
  title: 'Premier League Winner 2024-25',
  description: 'Which team will win the 2024-25 Premier League season?',
  outcomes: [
    { name: 'Manchester City', odds: 0.35 },
    { name: 'Arsenal', odds: 0.25 },
    { name: 'Liverpool', odds: 0.20 },
    { name: 'Tottenham', odds: 0.08 },
    { name: 'Aston Villa', odds: 0.06 },
    { name: 'Manchester United', odds: 0.04 },
    { name: 'Newcastle', odds: 0.01 },
    { name: 'Other', odds: 0.01 }
  ],
  endDate: '2025-05-19',
  status: 'active'
};