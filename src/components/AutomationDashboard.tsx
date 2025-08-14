import React, { useState, useEffect } from 'react';
import { Clock, Play, Pause, RefreshCw, AlertCircle, CheckCircle, Bitcoin, DollarSign } from 'lucide-react';
import { 
  startAutomationScheduler, 
  stopAutomationScheduler, 
  getSchedulerStatus, 
  triggerAutomationManually,
  getNextAutomationTimes 
} from '../utils/scheduler';
import { getAutomationStatus } from '../utils/automation';

const AutomationDashboard = () => {
  const [schedulerStatus, setSchedulerStatus] = useState<any>(null);
  const [automationStatus, setAutomationStatus] = useState<any>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [isManualRunning, setIsManualRunning] = useState(false);

  useEffect(() => {
    loadStatus();
    
    // Refresh status every 30 seconds
    const interval = setInterval(loadStatus, 30000);
    return () => clearInterval(interval);
  }, []);

  const loadStatus = async () => {
    try {
      setError(null);
      
      const [scheduler, automation, nextTimes] = await Promise.all([
        getSchedulerStatus(),
        getAutomationStatus(),
        getNextAutomationTimes()
      ]);

      setSchedulerStatus({ ...scheduler, ...nextTimes });
      setAutomationStatus(automation);
      setIsLoading(false);
    } catch (err: any) {
      setError(err.message);
      setIsLoading(false);
    }
  };

  const handleStartScheduler = () => {
    try {
      startAutomationScheduler();
      loadStatus();
    } catch (err: any) {
      setError(err.message);
    }
  };

  const handleStopScheduler = () => {
    try {
      stopAutomationScheduler();
      loadStatus();
    } catch (err: any) {
      setError(err.message);
    }
  };

  const handleManualTrigger = async () => {
    try {
      setIsManualRunning(true);
      setError(null);
      await triggerAutomationManually();
      await loadStatus();
    } catch (err: any) {
      setError(err.message);
    } finally {
      setIsManualRunning(false);
    }
  };

  if (isLoading) {
    return (
      <div className="bg-[#1A1B1E] rounded-xl p-6">
        <div className="flex justify-center">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-500"></div>
        </div>
      </div>
    );
  }

  return (
    <div className="bg-[#1A1B1E] rounded-xl p-6">
      <div className="flex items-center justify-between mb-6">
        <h2 className="text-xl font-semibold flex items-center">
          <Bitcoin className="h-6 w-6 text-yellow-500 mr-2" />
          Bitcoin Daily Automation
        </h2>
        <button
          onClick={loadStatus}
          className="p-2 rounded-lg hover:bg-gray-700 transition-colors"
        >
          <RefreshCw className="h-5 w-5 text-gray-400" />
        </button>
      </div>

      {error && (
        <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-6 flex items-center">
          <AlertCircle className="h-5 w-5 mr-2" />
          {error}
        </div>
      )}

      <div className="grid grid-cols-1 md:grid-cols-2 gap-6 mb-6">
        {/* Scheduler Status */}
        <div className="bg-[#2C2D31] p-4 rounded-lg">
          <h3 className="text-lg font-medium mb-3 flex items-center">
            <Clock className="h-5 w-5 mr-2 text-blue-500" />
            Scheduler Status
          </h3>
          <div className="space-y-2 text-sm">
            <div className="flex justify-between">
              <span className="text-gray-400">Status:</span>
              <span className={schedulerStatus?.isRunning ? 'text-green-500' : 'text-red-500'}>
                {schedulerStatus?.isRunning ? 'Running' : 'Stopped'}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400">EST Time:</span>
              <span className="text-gray-300">
                {schedulerStatus?.estTime ? new Date(schedulerStatus.estTime).toLocaleString() : 'N/A'}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400">Next Check:</span>
              <span className="text-gray-300">
                {schedulerStatus?.nextCheck ? new Date(schedulerStatus.nextCheck).toLocaleTimeString() : 'N/A'}
              </span>
            </div>
          </div>
        </div>

        {/* Event Status */}
        <div className="bg-[#2C2D31] p-4 rounded-lg">
          <h3 className="text-lg font-medium mb-3 flex items-center">
            <CheckCircle className="h-5 w-5 mr-2 text-green-500" />
            Event Status
          </h3>
          <div className="space-y-2 text-sm">
            <div className="flex justify-between">
              <span className="text-gray-400">Today's Event:</span>
              <span className={automationStatus?.todayEventExists ? 'text-green-500' : 'text-red-500'}>
                {automationStatus?.todayEventExists ? 'Created' : 'Missing'}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400">Tomorrow's Event:</span>
              <span className={automationStatus?.tomorrowEventExists ? 'text-green-500' : 'text-yellow-500'}>
                {automationStatus?.tomorrowEventExists ? 'Created' : 'Pending'}
              </span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400">Last Run:</span>
              <span className="text-gray-300">
                {automationStatus?.lastRun ? new Date(automationStatus.lastRun).toLocaleString() : 'Never'}
              </span>
            </div>
          </div>
        </div>
      </div>

      {/* Next Automation Times */}
      <div className="bg-[#2C2D31] p-4 rounded-lg mb-6">
        <h3 className="text-lg font-medium mb-3">Next Automation Times (EST)</h3>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
          <div>
            <span className="text-gray-400">Next Event Creation:</span>
            <div className="text-green-500 font-medium">
              12:02 AM EST - {schedulerStatus?.nextCreation ? 
                new Date(schedulerStatus.nextCreation).toLocaleDateString() : 'N/A'}
            </div>
          </div>
          <div>
            <span className="text-gray-400">Next Event Resolution:</span>
            <div className="text-blue-500 font-medium">
              12:05 AM EST - {schedulerStatus?.nextResolution ? 
                new Date(schedulerStatus.nextResolution).toLocaleDateString() : 'N/A'}
            </div>
          </div>
        </div>
      </div>

      {/* Controls */}
      <div className="flex flex-col sm:flex-row space-y-3 sm:space-y-0 sm:space-x-4">
        {schedulerStatus?.isRunning ? (
          <button
            onClick={handleStopScheduler}
            className="flex items-center justify-center px-4 py-2 bg-red-600 hover:bg-red-700 text-white rounded-lg transition-colors"
          >
            <Pause className="h-5 w-5 mr-2" />
            Stop Automation
          </button>
        ) : (
          <button
            onClick={handleStartScheduler}
            className="flex items-center justify-center px-4 py-2 bg-green-600 hover:bg-green-700 text-white rounded-lg transition-colors"
          >
            <Play className="h-5 w-5 mr-2" />
            Start Automation
          </button>
        )}

        <button
          onClick={handleManualTrigger}
          disabled={isManualRunning}
          className={`flex items-center justify-center px-4 py-2 rounded-lg transition-colors ${
            isManualRunning
              ? 'bg-gray-600 cursor-not-allowed'
              : 'bg-blue-600 hover:bg-blue-700 text-white'
          }`}
        >
          <RefreshCw className={`h-5 w-5 mr-2 ${isManualRunning ? 'animate-spin' : ''}`} />
          {isManualRunning ? 'Running...' : 'Manual Trigger'}
        </button>
      </div>

      {/* Developer Fee Information */}
      <div className="mt-6 bg-[#2C2D31] p-4 rounded-lg">
        <h3 className="text-lg font-medium mb-3 flex items-center">
          <DollarSign className="h-5 w-5 mr-2 text-green-500" />
          Developer Fee Configuration
        </h3>
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
          <div>
            <span className="text-gray-400">Fee Rate:</span>
            <div className="text-green-500 font-medium">4.0%</div>
          </div>
          <div>
            <span className="text-gray-400">Developer Wallet:</span>
            <div className="text-gray-300 font-mono text-xs">
              A7GZMJLFzGSPn1nYHsGhLbU5pby4q96AessVHn5qVXFZ
            </div>
          </div>
          <div>
            <span className="text-gray-400">Fee Collection:</span>
            <div className="text-blue-500 font-medium">On Resolution</div>
          </div>
        </div>
      </div>

      {/* Automation Process */}
      <div className="mt-6 bg-[#2C2D31] p-4 rounded-lg">
        <h3 className="text-lg font-medium mb-3">Automation Process</h3>
        <div className="space-y-3 text-sm text-gray-400">
          <div className="flex items-start space-x-3">
            <div className="bg-green-500 rounded-full w-2 h-2 mt-2 flex-shrink-0"></div>
            <div>
              <div className="font-medium text-white">12:02 AM EST - Create Tomorrow's Event</div>
              <div>Creates new Bitcoin Up (40%) / Down (60%) market for next day</div>
            </div>
          </div>
          <div className="flex items-start space-x-3">
            <div className="bg-blue-500 rounded-full w-2 h-2 mt-2 flex-shrink-0"></div>
            <div>
              <div className="font-medium text-white">12:05 AM EST - Resolve Previous Day</div>
              <div>Fetches price data from CoinGecko API and resolves yesterday's market</div>
            </div>
          </div>
          <div className="flex items-start space-x-3">
            <div className="bg-yellow-500 rounded-full w-2 h-2 mt-2 flex-shrink-0"></div>
            <div>
              <div className="font-medium text-white">Process Payouts & Fees</div>
              <div>Distributes winnings to users and collects 4% developer fees</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default AutomationDashboard;