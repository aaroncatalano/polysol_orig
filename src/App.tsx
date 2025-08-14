import React from 'react';
import { BrowserRouter as Router, Routes, Route } from 'react-router-dom';
import Navbar from './components/Navbar';
import Footer from './components/Footer';
import HomePage from './pages/HomePage';
import LearnPage from './pages/LearnPage';
import Portfolio from './components/Portfolio';
import NotificationCenter from './components/NotificationCenter';
import ErrorBoundary from './components/ErrorBoundary';

// Lazy load pages with error handling
const LazyPage = ({ importFunc, fallback = null }: { importFunc: () => Promise<any>, fallback?: React.ReactNode }) => {
  const [Component, setComponent] = React.useState<React.ComponentType | null>(null);
  const [error, setError] = React.useState<string | null>(null);
  const [loading, setLoading] = React.useState(true);

  React.useEffect(() => {
    importFunc()
      .then((module) => {
        setComponent(() => module.default);
        setLoading(false);
      })
      .catch((err) => {
        console.warn('Failed to load page component:', err);
        setError(err.message);
        setLoading(false);
      });
  }, []);

  if (loading) {
    return (
      <div className="min-h-screen bg-[#0E0E0F] flex items-center justify-center">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-500"></div>
      </div>
    );
  }

  if (error || !Component) {
    return fallback || (
      <div className="min-h-screen bg-[#0E0E0F] text-white flex items-center justify-center p-4">
        <div className="bg-[#1A1B1E] rounded-xl p-6 max-w-md w-full">
          <h2 className="text-xl font-bold mb-4 text-yellow-500">Page Not Available</h2>
          <p className="text-gray-300 mb-4">
            This page is temporarily unavailable. Please try again later or return to the homepage.
          </p>
          <button
            onClick={() => window.location.href = '/'}
            className="w-full py-2 bg-blue-600 hover:bg-blue-700 text-white rounded-lg transition-colors"
          >
            Return to Homepage
          </button>
        </div>
      </div>
    );
  }

  return <Component />;
};

// Page import functions with error handling
const importCryptoPage = () => import('./pages/CryptoPage').catch(() => ({ default: () => <div>Crypto page unavailable</div> }));
const importSportsPage = () => import('./pages/SportsPage').catch(() => ({ default: () => <div>Sports page unavailable</div> }));
const importPoliticsPage = () => import('./pages/PoliticsPage').catch(() => ({ default: () => <div>Politics page unavailable</div> }));
const importNYCMayorPage = () => import('./pages/NYCMayorPage').catch(() => ({ default: () => <div>NYC Mayor page unavailable</div> }));
const importRavensBillsPage = () => import('./pages/RavensBillsPage').catch(() => ({ default: () => <div>Ravens vs Bills page unavailable</div> }));
const importVikingsBearsPage = () => import('./pages/VikingsBearsPage').catch(() => ({ default: () => <div>Vikings vs Bears page unavailable</div> }));
const importLiverpoolBournemouthPage = () => import('./pages/LiverpoolBournemouthPage').catch(() => ({ default: () => <div>Liverpool vs Bournemouth page unavailable</div> }));
const importSuperBowl2026Page = () => import('./pages/SuperBowl2026Page').catch(() => ({ default: () => <div>Super Bowl page unavailable</div> }));
const importEaglesVsCowboysPage = () => import('./pages/EaglesVsCowboysPage').catch(() => ({ default: () => <div>Eagles vs Cowboys page unavailable</div> }));
const importBitcoinPredictionPage = () => import('./pages/BitcoinPredictionPage').catch(() => ({ default: () => <div>Bitcoin prediction page unavailable</div> }));
const importBitcoinUpDownPage = () => import('./pages/BitcoinUpDownPage').catch(() => ({ default: () => <div>Bitcoin up/down page unavailable</div> }));
const importBitcoinPrice2025Page = () => import('./pages/BitcoinPrice2025Page').catch(() => ({ default: () => <div>Bitcoin price 2025 page unavailable</div> }));
const importBitcoinUpJuly22Page = () => import('./pages/BitcoinUpJuly22Page').catch(() => ({ default: () => <div>Bitcoin July 22 page unavailable</div> }));
const importBitcoinUpJuly24Page = () => import('./pages/BitcoinUpJuly24Page').catch(() => ({ default: () => <div>Bitcoin July 24 page unavailable</div> }));
const importBitcoinUpAugust1Page = () => import('./pages/BitcoinUpAugust1Page').catch(() => ({ default: () => <div>Bitcoin August 1 page unavailable</div> }));
const importMLBWorldSeriesPage = () => import('./pages/MLBWorldSeriesPage').catch(() => ({ default: () => <div>MLB World Series page unavailable</div> }));
const importGameEvent = () => import('./pages/GameEvent').catch(() => ({ default: () => <div>Game event page unavailable</div> }));
const importPresidential2028Page = () => import('./pages/Presidential2028Page').catch(() => ({ default: () => <div>2028 Presidential Election page unavailable</div> }));
const importChiefsChargersPage = () => import('./pages/ChiefsChargersPage').catch(() => ({ default: () => <div>Chiefs vs Chargers page unavailable</div> }));

// Import the page directly instead of lazy loading for critical pages
import MLBWorldSeriesPage from './pages/MLBWorldSeriesPage';
import AdminPage from './pages/AdminPage';

function App() {
  return (
    <ErrorBoundary>
      <Router>
        <div className="min-h-screen bg-[#0E0E0F] text-white flex flex-col">
          <Navbar />
          <main className="flex-1">
            <Routes>
              <Route path="/" element={<HomePage />} />
              <Route path="/learn/*" element={<LearnPage />} />
              <Route 
                path="/sports" 
                element={<LazyPage importFunc={importSportsPage} />} 
              />
              <Route 
                path="/politics" 
                element={<LazyPage importFunc={importPoliticsPage} />} 
              />
              <Route 
                path="/crypto" 
                element={<LazyPage importFunc={importCryptoPage} />} 
              />
              <Route 
                path="/politics/nyc-mayor" 
                element={<LazyPage importFunc={importNYCMayorPage} />} 
              />
              <Route 
                path="/sports/ravens-vs-bills" 
                element={<LazyPage importFunc={importRavensBillsPage} />} 
              />
              <Route 
                path="/sports/vikings-vs-bears" 
                element={<LazyPage importFunc={importVikingsBearsPage} />} 
              />
              <Route 
                path="/sports/liverpool-vs-bournemouth" 
                element={<LazyPage importFunc={importLiverpoolBournemouthPage} />} 
              />
              <Route 
                path="/sports/super-bowl-2026" 
                element={<LazyPage importFunc={importSuperBowl2026Page} />} 
              />
              <Route 
                path="/sports/eagles-vs-cowboys" 
                element={<LazyPage importFunc={importEaglesVsCowboysPage} />} 
              />
              <Route 
                path="/crypto/bitcoin-prediction" 
                element={<LazyPage importFunc={importBitcoinPredictionPage} />} 
              />
              <Route 
                path="/crypto/bitcoin-up-down" 
                element={<LazyPage importFunc={importBitcoinUpDownPage} />} 
              />
              <Route 
                path="/crypto/bitcoin-price-2025" 
                element={<LazyPage importFunc={importBitcoinPrice2025Page} />} 
              />
              <Route 
                path="/crypto/bitcoin-up-july22" 
                element={<LazyPage importFunc={importBitcoinUpJuly22Page} />} 
              />
              <Route 
                path="/crypto/bitcoin-up-july24" 
                element={<LazyPage importFunc={importBitcoinUpJuly24Page} />} 
              />
              <Route 
                path="/crypto/bitcoin-up-august1" 
                element={<LazyPage importFunc={importBitcoinUpAugust1Page} />} 
              />
              <Route 
                path="/sports/mlb-world-series" 
                element={<MLBWorldSeriesPage />} 
              />
              <Route 
                path="/sports/chiefs-vs-chargers" 
                element={<LazyPage importFunc={importChiefsChargersPage} />} 
              />
              <Route 
                path="/politics/2028-presidential-election" 
                element={<LazyPage importFunc={importPresidential2028Page} />} 
              />
              <Route 
                path="/admin" 
                element={<AdminPage />} 
              />
              <Route 
                path="/game/:id" 
                element={<LazyPage importFunc={importGameEvent} />} 
              />
              {/* Catch-all route for any unmatched paths */}
              <Route 
                path="*" 
                element={
                  <div className="min-h-screen bg-[#0E0E0F] text-white flex items-center justify-center p-4">
                    <div className="bg-[#1A1B1E] rounded-xl p-6 max-w-md w-full text-center">
                      <h2 className="text-xl font-bold mb-4">Page Not Found</h2>
                      <p className="text-gray-300 mb-4">
                        The page you're looking for doesn't exist or is temporarily unavailable.
                      </p>
                      <button
                        onClick={() => window.location.href = '/'}
                        className="w-full py-2 bg-blue-600 hover:bg-blue-700 text-white rounded-lg transition-colors"
                      >
                        Return to Homepage
                      </button>
                    </div>
                  </div>
                } 
              />
            </Routes>
          </main>
          <Footer />
          <NotificationCenter />
          <Portfolio />
        </div>
      </Router>
    </ErrorBoundary>
  );
}

export default App;