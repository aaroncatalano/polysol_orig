type NotificationType = 'success' | 'error' | 'info' | 'warning';

interface Notification {
  type: NotificationType;
  message: string;
  duration?: number;
}

const notifications: Notification[] = [];
let listeners: ((notifications: Notification[]) => void)[] = [];

export const addNotification = (notification: Notification) => {
  notifications.push(notification);
  notifyListeners();
  
  if (notification.duration !== undefined) {
    setTimeout(() => {
      removeNotification(notification);
    }, notification.duration);
  }
};

export const removeNotification = (notification: Notification) => {
  const index = notifications.indexOf(notification);
  if (index > -1) {
    notifications.splice(index, 1);
    notifyListeners();
  }
};

export const subscribeToNotifications = (
  listener: (notifications: Notification[]) => void
) => {
  listeners.push(listener);
  return () => {
    listeners = listeners.filter(l => l !== listener);
  };
};

const notifyListeners = () => {
  listeners.forEach(listener => listener([...notifications]));
};

export const showSuccess = (message: string, duration = 5000) => {
  addNotification({
    type: 'success',
    message,
    duration
  });
};

export const showError = (message: string, duration = 5000) => {
  addNotification({
    type: 'error',
    message,
    duration
  });
};

export const showInfo = (message: string, duration = 5000) => {
  addNotification({
    type: 'info',
    message,
    duration
  });
};

export const showWarning = (message: string, duration = 5000) => {
  addNotification({
    type: 'warning',
    message,
    duration
  });
};