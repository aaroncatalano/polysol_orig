import React, { useState } from 'react';
import { Routes, Route, Link, useLocation } from 'react-router-dom';
import { ChevronRight, BookOpen, HelpCircle, Wallet2, TrendingUp, Shield, AlertCircle, DollarSign } from 'lucide-react';

const LearnPage = () => {
  const location = useLocation();
  const [isMenuOpen, setIsMenuOpen] = useState(true);

  const menuItems = [
    {
      title: 'Getting Started',
      icon: BookOpen,
      items: [
        { path: '/learn', label: 'What is PolySolMarkets?' },
        { path: '/learn/signup', label: 'How to Sign Up' },
        { path: '/learn/deposit', label: 'How to Deposit' }
      ]
    },
    {
      title: 'Trading Guide',
      icon: TrendingUp,
      items: [
        { path: '/learn/shares', label: 'Understanding Shares' },
        { path: '/learn/placing-trades', label: 'Placing Trades' },
        { path: '/learn/managing-positions', label: 'Managing Positions' }
      ]
    },
    {
      title: 'Wallet & Payments',
      icon: Wallet2,
      items: [
        { path: '/learn/phantom-wallet', label: 'Setting up Phantom Wallet' },
        { path: '/learn/usdc', label: 'About USDC' }
      ]
    }
  ];

  const renderDefaultContent = () => (
    <div className="max-w-3xl">
      <h1 className="text-3xl font-bold mb-6">Welcome to PolySolMarkets</h1>
      
      <div className="prose prose-invert">
        <p className="text-lg text-gray-300 mb-6">
          PolySolMarkets is a decentralized prediction market platform built on Solana, allowing you to trade on the outcomes of real-world events.
        </p>

        <div className="space-y-6">
          <div className="bg-[#1A1B1E] p-6 rounded-lg">
            <h3 className="text-xl font-semibold mb-4">What are Prediction Markets?</h3>
            <p className="text-gray-400">
              Prediction markets are platforms where you can trade on the outcome of events. Each market represents a question about a future event, and you can buy or sell shares representing different possible outcomes.
            </p>
          </div>

          <div className="bg-[#1A1B1E] p-6 rounded-lg">
            <h3 className="text-xl font-semibold mb-4">How it Works</h3>
            <p className="text-gray-400">
              When you trade on PolySolMarkets, you're buying shares in potential outcomes. If your prediction is correct, each share will be worth $1.00 USDC. The current price of shares indicates the market's estimate of the probability of that outcome occurring.
            </p>
          </div>

          <div className="bg-[#1A1B1E] p-6 rounded-lg">
            <h3 className="text-xl font-semibold mb-4">Getting Started</h3>
            <p className="text-gray-400">
              To start trading, you'll need:
              <ul className="list-disc list-inside mt-2 space-y-2">
                <li>A Phantom wallet with SOL</li>
                <li>USDC tokens for trading</li>
                <li>Basic understanding of the events you want to trade on</li>
              </ul>
            </p>
          </div>
        </div>
      </div>
    </div>
  );

  const renderContent = () => {
    if (location.pathname === '/learn') {
      return renderDefaultContent();
    }
    
    switch (location.pathname) {
      case '/learn/shares':
        return (
          <div className="max-w-3xl">
            <h1 className="text-3xl font-bold mb-6">Understanding Shares</h1>
            
            <div className="prose prose-invert">
              <p className="text-lg text-gray-300 mb-6">
                On PolySolMarkets, trading is done through shares that represent potential outcomes of events. Understanding how shares work is crucial for successful trading.
              </p>

              <div className="space-y-6">
                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">What are Shares?</h3>
                  <p className="text-gray-400">
                    Shares represent your stake in a particular outcome. They're always priced between $0.00 and $1.00 USDC, and winning outcome shares are worth $1.00 USDC each when the market resolves.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Share Pricing</h3>
                  <p className="text-gray-400">
                    Share prices reflect the market's estimate of the probability of an outcome. For example, shares trading at $0.75 suggest a 75% probability of that outcome occurring.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Collateralization</h3>
                  <p className="text-gray-400">
                    Every pair of opposing outcomes is fully collateralized by $1.00 USDC. This ensures that there's always enough funds to pay out winning shares at $1.00 USDC each.
                  </p>
                </div>
              </div>
            </div>
          </div>
        );

      case '/learn/placing-trades':
        return (
          <div className="max-w-3xl">
            <h1 className="text-3xl font-bold mb-6">Placing Trades</h1>
            
            <div className="prose prose-invert">
              <p className="text-lg text-gray-300 mb-6">
                Learn how to place trades effectively on PolySolMarkets and understand the different types of orders available.
              </p>

              <div className="space-y-6">
                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Step 1: Choose a Market</h3>
                  <p className="text-gray-400">
                    Browse available markets and select one you want to trade. Markets are organized by category (Sports, Politics, etc.) and show current share prices and trading volume.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Step 2: Select Position</h3>
                  <p className="text-gray-400">
                    Choose which outcome you want to back. Consider the current share price and your confidence in the outcome.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Step 3: Enter Amount</h3>
                  <p className="text-gray-400">
                    Specify how much USDC you want to trade. The platform will show you the estimated number of shares you'll receive based on current prices.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Step 4: Confirm Trade</h3>
                  <p className="text-gray-400">
                    Review the trade details, including fees and potential payout. Confirm the transaction through your Phantom wallet.
                  </p>
                </div>
              </div>
            </div>
          </div>
        );

      case '/learn/managing-positions':
        return (
          <div className="max-w-3xl">
            <h1 className="text-3xl font-bold mb-6">Managing Positions</h1>
            
            <div className="prose prose-invert">
              <p className="text-lg text-gray-300 mb-6">
                Learn how to effectively manage your trading positions and maximize your potential returns.
              </p>

              <div className="space-y-6">
                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Monitoring Positions</h3>
                  <p className="text-gray-400">
                    Keep track of your open positions through your portfolio. Monitor share price movements and market developments that might affect your positions.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Taking Profits</h3>
                  <p className="text-gray-400">
                    You can sell your shares before market resolution if their price has increased. This allows you to lock in profits without waiting for the event outcome.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Risk Management</h3>
                  <p className="text-gray-400">
                    Don't put all your funds into a single position. Diversify across different markets and maintain a balanced portfolio.
                  </p>
                </div>
              </div>
            </div>
          </div>
        );

      case '/learn/phantom-wallet':
        return (
          <div className="max-w-3xl">
            <h1 className="text-3xl font-bold mb-6">Setting up Phantom Wallet</h1>
            
            <div className="prose prose-invert">
              <p className="text-lg text-gray-300 mb-6">
                Phantom is your gateway to trading on PolySolMarkets. Here's how to set it up and use it effectively.
              </p>

              <div className="space-y-6">
                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Installation</h3>
                  <p className="text-gray-400">
                    Visit phantom.app and install the browser extension. Phantom is available for Chrome, Brave, Firefox, and Edge.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Creating a Wallet</h3>
                  <p className="text-gray-400">
                    Follow the setup process to create a new wallet. Make sure to securely store your seed phrase - it's the only way to recover your wallet if needed.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Connecting to PolySolMarkets</h3>
                  <p className="text-gray-400">
                    Click the "Connect Wallet" button on PolySolMarkets and select Phantom. Approve the connection request in your wallet.
                  </p>
                </div>
              </div>
            </div>
          </div>
        );

      case '/learn/usdc':
        return (
          <div className="max-w-3xl">
            <h1 className="text-3xl font-bold mb-6">About USDC</h1>
            
            <div className="prose prose-invert">
              <p className="text-lg text-gray-300 mb-6">
                USDC (USD Coin) is the stablecoin used for all transactions on PolySolMarkets. Understanding USDC is essential for trading.
              </p>

              <div className="space-y-6">
                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">What is USDC?</h3>
                  <p className="text-gray-400">
                    USDC is a stablecoin that's pegged to the US Dollar at a 1:1 ratio. Each USDC is backed by actual US Dollars held in regulated financial institutions.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Getting USDC</h3>
                  <p className="text-gray-400">
                    You can obtain USDC through various cryptocurrency exchanges. Make sure to use the Solana version of USDC when transferring to your Phantom wallet.
                  </p>
                </div>

                <div className="bg-[#1A1B1E] p-6 rounded-lg">
                  <h3 className="text-xl font-semibold mb-4">Using USDC on PolySolMarkets</h3>
                  <p className="text-gray-400">
                    All bets and payouts are denominated in USDC. When you win a bet, you'll receive your payout in USDC directly to your connected wallet.
                  </p>
                </div>
              </div>
            </div>
          </div>
        );

      default:
        return renderDefaultContent();
    }
  };

  return (
    <div className="flex min-h-screen bg-[#0E0E0F]">
      <div className={`w-80 bg-[#1A1B1E] border-r border-gray-800 p-6 ${isMenuOpen ? '' : 'hidden'}`}>
        <div className="mb-8">
          <h2 className="text-xl font-bold mb-2">Documentation</h2>
          <p className="text-sm text-gray-400">Learn how to use PolySolMarkets</p>
        </div>

        <nav className="space-y-8">
          {menuItems.map((section) => (
            <div key={section.title}>
              <div className="flex items-center text-sm font-medium text-gray-400 mb-2">
                <section.icon className="h-4 w-4 mr-2" />
                {section.title}
              </div>
              <ul className="space-y-2">
                {section.items.map((item) => (
                  <li key={item.path}>
                    <Link
                      to={item.path}
                      className={`flex items-center text-sm py-1 px-4 rounded-lg transition-colors ${
                        location.pathname === item.path
                          ? 'bg-blue-600/20 text-blue-500'
                          : 'text-gray-300 hover:text-white'
                      }`}
                    >
                      <ChevronRight className={`h-4 w-4 mr-2 ${
                        location.pathname === item.path ? 'text-blue-500' : 'text-gray-600'
                      }`} />
                      {item.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </nav>
      </div>

      <div className="flex-1 p-8">
        {renderContent()}
      </div>
    </div>
  );
};

export default LearnPage;