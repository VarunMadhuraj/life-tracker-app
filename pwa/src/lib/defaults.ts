import type { TrackerData } from '../types/tracker';

export const INITIAL_TRACKER_DATA: TrackerData = {
  lastReset: {
    daily: '2026-12-05',
    weekly: '2026-11-30',
    monthly: '2026-12-01',
  },
  habits: {
    daily: [
      { id: 'd1', label: 'Wake up by 8:00 AM', done: false },
      { id: 'd2', label: 'Eat Healthy', done: false },
      { id: 'd3', label: 'Study 1 hour CAT', done: false },
      { id: 'd4', label: 'Study 1 hour CS', done: false },
      { id: 'd5', label: 'Exercise once', done: false },
      { id: 'd6', label: '15 mins of no inputs', done: false },
      { id: 'd7', label: 'Drink water', done: false },
      { id: 'd8', label: 'Wash clothes', done: false },
      { id: 'd9', label: 'Sleep by 1:00 AM', done: false },
      { id: 'd10', label: 'GitHub commit', done: false },
    ],
    weekly: [
      { id: 'w1', label: '1 cover per week', done: false },
      { id: 'w2', label: 'Meal prep', done: false },
      { id: 'w3', label: 'Clean up', done: false },
      { id: 'w4', label: 'Go out (alone or with others)', done: false },
    ],
    monthly: [
      { id: 'm1', label: 'One GitHub project completed', done: false },
      { id: 'm2', label: 'One full mock CAT test', done: false },
      { id: 'm3', label: 'Update resume', done: false },
      { id: 'm4', label: 'Contact someone new on LinkedIn', done: false },
      { id: 'm5', label: 'Review all covers from the month', done: false },
    ],
    yearly: [
      { id: 'y1', label: 'Get a good job by August 2027', done: false },
      { id: 'y2', label: 'Join music lessons', done: false },
      { id: 'y3', label: 'Write CAT 2027', done: false },
    ],
  },
  history: [],
};

export function cloneTrackerData(data: TrackerData): TrackerData {
  return {
    lastReset: { ...data.lastReset },
    habits: {
      daily: data.habits.daily.map((item) => ({ ...item })),
      weekly: data.habits.weekly.map((item) => ({ ...item })),
      monthly: data.habits.monthly.map((item) => ({ ...item })),
      yearly: data.habits.yearly.map((item) => ({ ...item })),
    },
    history: data.history.map((entry) => ({ ...entry })),
  };
}
