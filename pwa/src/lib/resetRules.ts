import type { HabitItem, TrackerData } from '../types/tracker';
import { cloneTrackerData } from './defaults';

function pad2(n: number): string {
  return String(n).padStart(2, '0');
}

function parseUTCDateMs(yyyyMmDd: string): number | null {
  const parts = yyyyMmDd.split('-').map(Number);
  if (parts.length !== 3 || parts.some((n) => Number.isNaN(n))) return null;
  const [y, m, d] = parts;
  return Date.UTC(y, m - 1, d);
}

function diffCalendarDays(fromStr: string, toStr: string): number {
  const a = parseUTCDateMs(fromStr);
  const b = parseUTCDateMs(toStr);
  if (a === null || b === null) return 0;
  return Math.round((b - a) / 86_400_000);
}

function diffCalendarMonths(fromStr: string, toStr: string): number {
  const p1 = fromStr.split('-').map(Number);
  const p2 = toStr.split('-').map(Number);
  if (p1.length < 2 || p2.length < 2) return 0;
  return (p2[0] - p1[0]) * 12 + (p2[1] - p1[1]);
}

/**
 * Returns the local logical date rolling over at 08:00 local time.
 * Before 08:00, the logical day is still yesterday.
 */
export function getLogicalDate(now: Date = new Date()): Date {
  const offsetDays = now.getHours() < 8 ? -1 : 0;
  return new Date(now.getFullYear(), now.getMonth(), now.getDate() + offsetDays);
}

export function formatDateYYYYMMDD(date: Date): string {
  return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())}`;
}

export function formatCommitTimestamp(now: Date = new Date()): string {
  return `${formatDateYYYYMMDD(now)} ${pad2(now.getHours())}:${pad2(now.getMinutes())}`;
}

export function formatHumanDate(yyyyMmDd: string): string {
  const parts = yyyyMmDd.split('-').map(Number);
  if (parts.length !== 3 || parts.some((n) => Number.isNaN(n))) return yyyyMmDd;
  const date = new Date(parts[0], parts[1] - 1, parts[2]);
  return date.toLocaleDateString('en-US', {
    weekday: 'long',
    month: 'short',
    day: 'numeric',
  });
}

export function getTimeGreeting(now: Date = new Date()): string {
  const h = now.getHours();
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  return 'Good evening';
}

export function getLogicalMondayYYYYMMDD(logicalDate: Date): string {
  const dayOfWeek = logicalDate.getDay(); // 0 = Sun, 1 = Mon, ...
  const daysSinceMonday = (dayOfWeek + 6) % 7;
  const monday = new Date(
    logicalDate.getFullYear(),
    logicalDate.getMonth(),
    logicalDate.getDate() - daysSinceMonday,
  );
  return formatDateYYYYMMDD(monday);
}

export function getLogicalMonthYYYYMM01(logicalDate: Date): string {
  return `${logicalDate.getFullYear()}-${pad2(logicalDate.getMonth() + 1)}-01`;
}

/**
 * Returns the live streak for an individual task:
 * consecutive past completed periods + 1 if completed in the current period.
 */
export function getHabitStreak(item: HabitItem): number {
  return (item.streak ?? 0) + (item.done ? 1 : 0);
}

/**
 * Applies daily, weekly, and monthly auto-reset rules (08:00 local rollover),
 * updating individual task streaks on period transitions.
 * Yearly habits are never auto-reset.
 */
export function applyAutoResets(
  input: TrackerData,
  now: Date = new Date(),
): { data: TrackerData; changed: boolean } {
  const data = cloneTrackerData(input);
  let changed = false;

  const logicalDate = getLogicalDate(now);
  const logicalToday = formatDateYYYYMMDD(logicalDate);
  const logicalMonday = getLogicalMondayYYYYMMDD(logicalDate);
  const logicalMonth = getLogicalMonthYYYYMM01(logicalDate);

  // 1. Daily reset + history archive + per-task streak rollover
  if (data.lastReset.daily !== logicalToday) {
    const previousDate = data.lastReset.daily;
    const daysDiff = previousDate ? diffCalendarDays(previousDate, logicalToday) : 0;

    if (previousDate) {
      const completedItems = data.habits.daily.filter((h) => h.done);
      const completed = completedItems.length;
      const total = data.habits.daily.length;
      const existingIndex = data.history.findIndex((h) => h.date === previousDate);
      if (existingIndex === -1) {
        data.history.push({
          date: previousDate,
          completed,
          total,
          completedIds: completedItems.map((h) => h.id),
        });
      }
    }

    data.habits.daily = data.habits.daily.map((h) => ({
      ...h,
      streak: daysDiff === 1 && h.done ? (h.streak ?? 0) + 1 : 0,
      done: false,
    }));
    data.lastReset.daily = logicalToday;
    changed = true;
  }

  // 2. Weekly reset (every Monday at 08:00 local time)
  if (data.lastReset.weekly !== logicalMonday) {
    const daysDiff = data.lastReset.weekly
      ? diffCalendarDays(data.lastReset.weekly, logicalMonday)
      : 0;
    data.habits.weekly = data.habits.weekly.map((h) => ({
      ...h,
      streak: daysDiff === 7 && h.done ? (h.streak ?? 0) + 1 : 0,
      done: false,
    }));
    data.lastReset.weekly = logicalMonday;
    changed = true;
  }

  // 3. Monthly reset (1st of month rolling over at 08:00 local time)
  if (data.lastReset.monthly !== logicalMonth) {
    const monthsDiff = data.lastReset.monthly
      ? diffCalendarMonths(data.lastReset.monthly, logicalMonth)
      : 0;
    data.habits.monthly = data.habits.monthly.map((h) => ({
      ...h,
      streak: monthsDiff === 1 && h.done ? (h.streak ?? 0) + 1 : 0,
      done: false,
    }));
    data.lastReset.monthly = logicalMonth;
    changed = true;
  }

  return { data, changed };
}

/**
 * Computes consecutive perfect-day completion streak from archived history,
 * plus today if all daily habits are completed.
 */
export function calculateStreak(data: TrackerData, now: Date = new Date()): number {
  const byDate = new Map<string, { completed: number; total: number }>();
  for (const entry of data.history) {
    byDate.set(entry.date, { completed: entry.completed, total: entry.total });
  }

  const logicalToday = getLogicalDate(now);
  let streak = 0;

  for (let offset = 1; offset <= 3650; offset++) {
    const d = new Date(
      logicalToday.getFullYear(),
      logicalToday.getMonth(),
      logicalToday.getDate() - offset,
    );
    const key = formatDateYYYYMMDD(d);
    const entry = byDate.get(key);
    if (entry && entry.total > 0 && entry.completed === entry.total) {
      streak += 1;
    } else {
      break;
    }
  }

  if (data.habits.daily.length > 0 && data.habits.daily.every((h) => h.done)) {
    streak += 1;
  }

  return streak;
}
