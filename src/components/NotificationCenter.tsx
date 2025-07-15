import React, { useEffect, useState } from 'react';
import { CheckCircle, XCircle, AlertCircle, Info, X } from 'lucide-react';
import { subscribeToNotifications } from '../utils/notifications';

interface Notification {
  type: 'success' | 'error' | 'info' | 'warning';
  message: string;
}

const NotificationCenter: React.FC = () => {
  const [notifications, setNotifications] = useState<Notification[]>([]);

  useEffect(() => {
    const unsubscribe = subscribeToNotifications(setNotifications);
    return unsubscribe;
  }, []);

  if (notifications.length === 0) return null;

  return (
    <div className="fixed bottom-4 right-4 z-50 space-y-2 max-w-[calc(100vw-2rem)]">
      {notifications.map((notification, index) => (
        <div
          key={index}
          className={`flex items-center justify-between p-4 rounded-lg shadow-lg min-w-[300px] max-w-md ${
            notification.type === 'success' ? 'bg-green-500/10 text-green-500' :
            notification.type === 'error' ? 'bg-red-500/10 text-red-500' :
            notification.type === 'warning' ? 'bg-yellow-500/10 text-yellow-500' :
            'bg-blue-500/10 text-blue-500'
          }`}
        >
          <div className="flex items-center space-x-2 pr-2">
            {notification.type === 'success' && <CheckCircle className="h-5 w-5 flex-shrink-0" />}
            {notification.type === 'error' && <XCircle className="h-5 w-5 flex-shrink-0" />}
            {notification.type === 'warning' && <AlertCircle className="h-5 w-5 flex-shrink-0" />}
            {notification.type === 'info' && <Info className="h-5 w-5 flex-shrink-0" />}
            <span className="text-sm break-words">{notification.message}</span>
          </div>
          <button
            onClick={() => setNotifications(prev => prev.filter((_, i) => i !== index))}
            className="ml-2 p-1 hover:bg-white/10 rounded-full transition-colors flex-shrink-0"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
      ))}
    </div>
  );
};

export default NotificationCenter;