/**
 * Scheduler for automated Bitcoin daily events
 * Handles timing and execution of daily automation tasks
 */

import { runDailyAutomation } from './automation';

let automationInterval: NodeJS.Timeout | null = null;
let isAutomationRunning = false;

// Enhanced logging function
const logSchedulerEvent = (event: string, data?: any) => {
  console.log(`[Scheduler] ${event}`, data ? JSON.stringify(data, null, 2) : '');
};

/**
 * Starts the automation scheduler
 */
export const startAutomationScheduler = (): void => {
  if (automationInterval) {
    logSchedulerEvent('Automation scheduler already running');
    return;
  }

  logSchedulerEvent('Starting automation scheduler');

  // Check every minute for automation tasks
  automationInterval = setInterval(async () => {
    if (isAutomationRunning) {
      logSchedulerEvent('Automation already running, skipping this cycle');
      return;
    }

    try {
      isAutomationRunning = true;
      
      const now = new Date();
      const estHour = (now.getUTCHours() - 5 + 24) % 24; // Convert UTC to EST
      const estMinute = now.getUTCMinutes();

      // Log current time for debugging
      logSchedulerEvent('Checking automation schedule', {
        utcTime: now.toISOString(),
        estHour,
        estMinute,
        shouldCreateEvent: estHour === 0 && estMinute >= 2 && estMinute <= 5,
        shouldResolveEvent: estHour === 0 && estMinute >= 5 && estMinute <= 8
      });

      // Run automation if it's the right time
      if ((estHour === 0 && estMinute >= 2 && estMinute <= 8)) {
        logSchedulerEvent('Running daily automation');
        await runDailyAutomation();
      }
    } catch (error: any) {
      logSchedulerEvent('Error in automation cycle', error);
    } finally {
      isAutomationRunning = false;
    }
  }, 60000); // Check every minute

  logSchedulerEvent('Automation scheduler started - checking every minute');
};

/**
 * Stops the automation scheduler
 */
export const stopAutomationScheduler = (): void => {
  if (automationInterval) {
    clearInterval(automationInterval);
    automationInterval = null;
    logSchedulerEvent('Automation scheduler stopped');
  } else {
    logSchedulerEvent('Automation scheduler was not running');
  }
};

/**
 * Gets the current scheduler status
 */
export const getSchedulerStatus = (): {
  isRunning: boolean;
  nextCheck: string;
  estTime: string;
} => {
  const now = new Date();
  const nextCheck = new Date(now.getTime() + 60000); // Next minute
  
  // Calculate EST time
  const estTime = new Date(now.getTime() - (5 * 60 * 60 * 1000));

  return {
    isRunning: !!automationInterval,
    nextCheck: nextCheck.toISOString(),
    estTime: estTime.toISOString()
  };
};

/**
 * Manually triggers the automation process (for testing)
 */
export const triggerAutomationManually = async (): Promise<void> => {
  try {
    logSchedulerEvent('Manually triggering automation');
    
    if (isAutomationRunning) {
      throw new Error('Automation is already running');
    }

    isAutomationRunning = true;
    await runDailyAutomation();
    logSchedulerEvent('Manual automation completed');
  } catch (error: any) {
    logSchedulerEvent('Error in manual automation', error);
    throw error;
  } finally {
    isAutomationRunning = false;
  }
};

/**
 * Calculates the next automation run times
 */
export const getNextAutomationTimes = (): {
  nextCreation: string;
  nextResolution: string;
} => {
  const now = new Date();
  
  // Next creation time (12:02 AM EST)
  const nextCreation = new Date();
  nextCreation.setUTCHours(5, 2, 0, 0); // 12:02 AM EST = 5:02 AM UTC
  
  // If we've passed today's creation time, set for tomorrow
  if (now.getUTCHours() > 5 || (now.getUTCHours() === 5 && now.getUTCMinutes() >= 2)) {
    nextCreation.setDate(nextCreation.getDate() + 1);
  }

  // Next resolution time (12:05 AM EST)
  const nextResolution = new Date();
  nextResolution.setUTCHours(5, 5, 0, 0); // 12:05 AM EST = 5:05 AM UTC
  
  // If we've passed today's resolution time, set for tomorrow
  if (now.getUTCHours() > 5 || (now.getUTCHours() === 5 && now.getUTCMinutes() >= 5)) {
    nextResolution.setDate(nextResolution.getDate() + 1);
  }

  return {
    nextCreation: nextCreation.toISOString(),
    nextResolution: nextResolution.toISOString()
  };
};