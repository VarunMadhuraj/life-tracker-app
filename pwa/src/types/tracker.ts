export type HabitCategory = 'daily' | 'weekly' | 'monthly' | 'yearly';

export interface HabitItem {
  id: string;
  label: string;
  done: boolean;
  streak?: number;
}

export interface HistoryEntry {
  date: string;
  completed: number;
  total: number;
  completedIds?: string[];
}

export interface TrackerData {
  lastReset: {
    daily: string;
    weekly: string;
    monthly: string;
  };
  habits: {
    daily: HabitItem[];
    weekly: HabitItem[];
    monthly: HabitItem[];
    yearly: HabitItem[];
  };
  history: HistoryEntry[];
}

export interface GitHubConfig {
  owner: string;
  repo: string;
  pat: string;
}

export type SyncStatus = 'idle' | 'syncing' | 'synced' | 'error';
