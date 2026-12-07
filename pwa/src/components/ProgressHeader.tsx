import { Flame, RefreshCw, SlidersHorizontal, Sprout } from 'lucide-react';
import { formatHumanDate, getTimeGreeting } from '../lib/resetRules';
import type { SyncStatus } from '../types/tracker';
import { SyncPill } from './SyncPill';

interface ProgressHeaderProps {
  completed: number;
  total: number;
  streak: number;
  logicalDateLabel: string;
  syncStatus: SyncStatus;
  errorMessage: string | null;
  onRefresh: () => void;
  onOpenSettings: () => void;
}

export function ProgressHeader({
  completed,
  total,
  streak,
  logicalDateLabel,
  syncStatus,
  errorMessage,
  onRefresh,
  onOpenSettings,
}: ProgressHeaderProps) {
  const ratio = total > 0 ? completed / total : 0;
  const pct = Math.round(ratio * 100);
  const ringRadius = 26;
  const ringCircumference = 2 * Math.PI * ringRadius;
  const strokeDashoffset = ringCircumference * (1 - ratio);

  return (
    <header className="space-y-5">
      <div className="flex items-center justify-between gap-3">
        <div className="flex items-center gap-3">
          <div className="flex h-10 w-10 items-center justify-center rounded-2xl border border-[#7ec18a]/25 bg-[#7ec18a]/12 text-[#7ec18a] shadow-inner shadow-[#7ec18a]/10">
            <Sprout className="h-5 w-5 stroke-[1.9]" />
          </div>
          <div>
            <h1 className="font-display text-xl font-medium tracking-tight text-[#f2ede4]">
              Life Tracker
            </h1>
            <p className="text-xs text-[#9ca396]">
              {getTimeGreeting()} · {formatHumanDate(logicalDateLabel)}
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2">
          <SyncPill
            status={syncStatus}
            errorMessage={errorMessage}
            onRetry={onRefresh}
          />
          <button
            type="button"
            onClick={onRefresh}
            aria-label="Refresh habits"
            className="flex h-8 w-8 items-center justify-center rounded-full border border-[#f2ede4]/10 bg-[#1a1e1a] text-[#9ca396] transition hover:border-[#f2ede4]/20 hover:text-[#f2ede4]"
          >
            <RefreshCw
              className={`h-3.5 w-3.5 ${syncStatus === 'syncing' ? 'animate-spin text-[#7ec18a]' : ''}`}
            />
          </button>
          <button
            type="button"
            onClick={onOpenSettings}
            aria-label="Sync settings"
            className="flex h-8 w-8 items-center justify-center rounded-full border border-[#f2ede4]/10 bg-[#1a1e1a] text-[#9ca396] transition hover:border-[#f2ede4]/20 hover:text-[#f2ede4]"
          >
            <SlidersHorizontal className="h-3.5 w-3.5" />
          </button>
        </div>
      </div>

      <div className="relative overflow-hidden rounded-3xl border border-[#f2ede4]/[0.08] bg-[#1a1e1a]/95 p-5 shadow-xl shadow-black/25">
        <div
          className="pointer-events-none absolute -right-12 -top-12 h-40 w-40 rounded-full opacity-35 blur-2xl"
          style={{
            background:
              'radial-gradient(circle, rgba(126,193,138,0.35) 0%, rgba(229,169,109,0.12) 60%, transparent 100%)',
          }}
        />

        <div className="relative flex items-center justify-between gap-4">
          <div className="flex items-center gap-4">
            <div className="relative flex h-16 w-16 shrink-0 items-center justify-center">
              <svg className="h-16 w-16 -rotate-90" viewBox="0 0 64 64">
                <circle
                  cx="32"
                  cy="32"
                  r={ringRadius}
                  fill="none"
                  stroke="rgba(242, 237, 228, 0.08)"
                  strokeWidth="5.5"
                />
                <circle
                  cx="32"
                  cy="32"
                  r={ringRadius}
                  fill="none"
                  stroke="#7ec18a"
                  strokeWidth="5.5"
                  strokeLinecap="round"
                  strokeDasharray={ringCircumference}
                  strokeDashoffset={strokeDashoffset}
                  className="transition-all duration-500 ease-out"
                />
              </svg>
              <span className="absolute text-xs font-semibold text-[#f2ede4]">
                {pct}%
              </span>
            </div>

            <div>
              <p className="text-xs font-medium text-[#9ca396]">
                Today&apos;s Rhythm
              </p>
              <p className="mt-0.5 font-display text-2xl font-medium text-[#f2ede4]">
                {completed}{' '}
                <span className="text-base font-normal text-[#6e756a]">
                  of {total}
                </span>
              </p>
              <p className="mt-0.5 text-[11px] text-[#8fa48d]">
                {completed === total && total > 0
                  ? 'Every daily intention complete'
                  : `${total - completed} remaining today`}
              </p>
            </div>
          </div>

          <div
            className={`flex items-center gap-2 rounded-2xl border px-3.5 py-2.5 ${
              streak > 0
                ? 'border-[#e5a96d]/30 bg-[#e5a96d]/10'
                : 'border-[#f2ede4]/[0.07] bg-[#121512]/70'
            }`}
          >
            <Flame
              className={`h-4 w-4 ${
                streak > 0
                  ? 'fill-[#e5a96d]/30 text-[#e5a96d]'
                  : 'text-[#6e756a]'
              }`}
            />
            <div className="text-right">
              <div className="text-sm font-semibold leading-none text-[#f2ede4]">
                {streak}d
              </div>
              <div className="mt-1 text-[10px] leading-none text-[#9ca396]">
                full day
              </div>
            </div>
          </div>
        </div>

        <div className="relative mt-4 h-2 w-full overflow-hidden rounded-full bg-[#121512]">
          <div
            className="h-full rounded-full bg-gradient-to-r from-[#5ea46b] to-[#8fd19a] transition-all duration-500 ease-out"
            style={{ width: `${pct}%` }}
          />
        </div>
      </div>
    </header>
  );
}
