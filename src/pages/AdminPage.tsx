import React, { useState, useEffect } from 'react';
import { Settings, Database, TrendingUp, Users, DollarSign } from 'lucide-react';
import AutomationDashboard from '../components/AutomationDashboard';
import { supabase } from '../utils/database';

const AdminPage = () => {
  const [activeTab, setActiveTab] = useState('automation');
  const [systemStats, setSystemStats] = useState<any>(null);
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    loadSystemStats();
  }, []);

  const loadSystemStats = async () => {
    try {
      setIsLoading(true);
      
      // Get basic system statistics
      const [marketsResult, usersResult, transactionsResult] = await Promise.all([
        supabase.from('markets').select('*', { count: 'exact', head: true }),
        supabase.from('users').select('*', { count: 'exact', head: true }),
        supabase.from('transactions').select('amount, type').eq('status', 'confirmed')
      ]);

      const totalVolume = transactionsResult.data?.reduce((sum, tx) => {
        if (tx.type === 'bet_placement') return sum + tx.amount;
        return sum;
      }, 0) || 0;

      const totalFees = transactionsResult.data?.reduce((sum, tx) => {
        if (tx.type === 'developer_fee') return sum + tx.amount;
        return sum;
      }, 0) || 0;

      setSystemStats({
        totalMarkets: marketsResult.count || 0,
        totalUsers: usersResult.count || 0,
        totalVolume,
        totalFees,
        totalTransactions: transactionsResult.data?.length || 0
      });
    } catch (error) {
      console.error('Error loading system stats:', error);
    } finally {
      setIsLoading(false);
    }
  };

  const tabs = [
    { id: 'automation', label: 'Automation', icon: TrendingUp },
    { id: 'system', label: 'System Stats', icon: Database },
    { id: 'users', label: 'Users', icon: Users },
    { id: 'fees', label: 'Developer Fees', icon: DollarSign }
  ];

  const renderSystemStats = () => (
    <div className="space-y-6">
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        <div className="bg-[#2C2D31] p-6 rounded-lg">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-gray-400 text-sm">Total Markets</p>
              <p className="text-2xl font-bold">{systemStats?.totalMarkets || 0}</p>
            </div>
            <Database className="h-8 w-8 text-blue-500" />
          </div>
        </div>

        <div className="bg-[#2C2D31] p-6 rounded-lg">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-gray-400 text-sm">Total Users</p>
              <p className="text-2xl font-bold">{systemStats?.totalUsers || 0}</p>
            </div>
            <Users className="h-8 w-8 text-green-500" />
          </div>
        </div>

        <div className="bg-[#2C2D31] p-6 rounded-lg">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-gray-400 text-sm">Total Volume</p>
              <p className="text-2xl font-bold">${(systemStats?.totalVolume || 0).toLocaleString()}</p>
            </div>
            <TrendingUp className="h-8 w-8 text-purple-500" />
          </div>
        </div>

        <div className="bg-[#2C2D31] p-6 rounded-lg">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-gray-400 text-sm">Developer Fees</p>
              <p className="text-2xl font-bold">${(systemStats?.totalFees || 0).toLocaleString()}</p>
            </div>
            <DollarSign className="h-8 w-8 text-yellow-500" />
          </div>
        </div>
      </div>

      <div className="bg-[#2C2D31] p-6 rounded-lg">
        <h3 className="text-lg font-medium mb-4">System Information</h3>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
          <div>
            <span className="text-gray-400">Database Status:</span>
            <span className="text-green-500 ml-2">Connected</span>
          </div>
          <div>
            <span className="text-gray-400">Network:</span>
            <span className="text-blue-500 ml-2">Solana Devnet</span>
          </div>
          <div>
            <span className="text-gray-400">USDC Mint:</span>
            <span className="text-gray-300 ml-2 font-mono text-xs">
              Gh9ZwEmdLJ8DscKNTkTqPbNwLNNBjuSzaG9Vp2KGtKJr
            </span>
          </div>
          <div>
            <span className="text-gray-400">Last Updated:</span>
            <span className="text-gray-300 ml-2">{new Date().toLocaleString()}</span>
          </div>
        </div>
      </div>
    </div>
  );

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <div className="flex items-center mb-8">
        <Settings className="h-8 w-8 text-blue-500 mr-3" />
        <h1 className="text-3xl font-bold">Admin Dashboard</h1>
      </div>

      {/* Tab Navigation */}
      <div className="flex space-x-1 mb-8 bg-[#2C2D31] p-1 rounded-lg">
        {tabs.map(tab => (
          <button
            key={tab.id}
            onClick={() => setActiveTab(tab.id)}
            className={`flex items-center space-x-2 px-4 py-2 rounded-lg transition-colors ${
              activeTab === tab.id
                ? 'bg-blue-600 text-white'
                : 'text-gray-400 hover:text-white hover:bg-[#3C3D41]'
            }`}
          >
            <tab.icon className="h-4 w-4" />
            <span>{tab.label}</span>
          </button>
        ))}
      </div>

      {/* Tab Content */}
      {activeTab === 'automation' && <AutomationDashboard />}
      {activeTab === 'system' && renderSystemStats()}
      {activeTab === 'users' && (
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <h2 className="text-xl font-semibold mb-4">User Management</h2>
          <p className="text-gray-400">User management features coming soon...</p>
        </div>
      )}
      {activeTab === 'fees' && (
        <div className="bg-[#1A1B1E] rounded-xl p-6">
          <h2 className="text-xl font-semibold mb-4">Developer Fee Analytics</h2>
          <p className="text-gray-400">Fee analytics dashboard coming soon...</p>
        </div>
      )}
    </div>
  );
};

export default AdminPage;