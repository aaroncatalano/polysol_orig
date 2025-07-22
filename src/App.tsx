import React from 'react';
import { BrowserRouter as Router, Routes, Route } from 'react-router-dom';
import Navbar from './components/Navbar';
import Footer from './components/Footer';
import HomePage from './pages/HomePage';
import TrumpUkraineEvent from './pages/TrumpUkraineEvent';
import EPLWinnerEvent from './pages/EPLWinnerEvent';
import NCAATournamentEvent from './pages/NCAATournamentEvent';
import GameEvent from './pages/GameEvent';
import LearnPage from './pages/LearnPage';
import BitcoinPredictionPage from './pages/BitcoinPredictionPage';
import BitcoinUpDownPage from './pages/BitcoinUpDownPage';
import BitcoinUpJuly12Page from './pages/BitcoinUpJuly12Page';
import BitcoinUpJuly22Page from './pages/BitcoinUpJuly22Page';
import SuperBowl2026Page from './pages/SuperBowl2026Page';
import BitcoinUpJuly24Page from './pages/BitcoinUpJuly24Page';
import ChampionsLeaguePage from './pages/ChampionsLeaguePage';
import EventResolutionPage from './pages/EventResolutionPage';
import Portfolio from './components/Portfolio';
import RavensBillsPage from './pages/RavensBillsPage';
import VikingsBearsPage from './pages/VikingsBearsPage';
import LiverpoolBournemouthPage from './pages/LiverpoolBournemouthPage';
import NotificationCenter from './components/NotificationCenter';
import CryptoPage from './pages/CryptoPage';
import SportsPage from './pages/SportsPage';
import PoliticsPage from './pages/PoliticsPage';
import NYCMayorPage from './pages/NYCMayorPage';

function App() {
  return (
    <Router>
      <div className="min-h-screen bg-[#0E0E0F] text-white flex flex-col">
        <Navbar />
        <main className="flex-1">
          <Routes>
            <Route path="/" element={<HomePage />} />
            <Route path="/sports" element={<SportsPage />} />
            <Route path="/politics" element={<PoliticsPage />} />
            <Route path="/crypto" element={<CryptoPage />} />
            <Route path="/politics/trump-ukraine" element={<TrumpUkraineEvent />} />
            <Route path="/politics/nyc-mayor" element={<NYCMayorPage />} />
            <Route path="/sports/epl-winner" element={<EPLWinnerEvent />} />
            <Route path="/sports/ncaa-tournament" element={<NCAATournamentEvent />} />
            <Route path="/sports/champions-league" element={<ChampionsLeaguePage />} />
            <Route path="/sports/ravens-bills" element={<RavensBillsPage />} />
            <Route path="/sports/vikings-bears" element={<VikingsBearsPage />} />
            <Route path="/sports/liverpool-bournemouth" element={<LiverpoolBournemouthPage />} />
            <Route path="/sports/super-bowl-2026" element={<SuperBowl2026Page />} />
            <Route path="/crypto/bitcoin-prediction" element={<BitcoinPredictionPage />} />
            <Route path="/crypto/bitcoin-up-down" element={<BitcoinUpDownPage />} />
            <Route path="/crypto/bitcoin-up-july12" element={<BitcoinUpJuly12Page />} />
            <Route path="/crypto/bitcoin-up-july22" element={<BitcoinUpJuly22Page />} />
            <Route path="/crypto/bitcoin-up-july24" element={<BitcoinUpJuly24Page />} />
            <Route path="/game/:id" element={<GameEvent />} />
            <Route path="/learn" element={<LearnPage />} />
            <Route path="/admin/resolve" element={<EventResolutionPage />} />
          </Routes>
        </main>
        <Footer />
        <NotificationCenter />
        <Portfolio />
      </div>
    </Router>
  );
}

export default App;