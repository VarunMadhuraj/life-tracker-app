import { AlertCircle, Check, Loader2 } from 'lucide-react';
import type { SyncStatus } from '../types/tracker';

interface SyncPillProps {
  status: SyncStatus;
  errorMessage: string | null;
  onRetry: () => void;
}

export function SyncPill({ status, errorMessage, onRetry }: SyncPillProps) {
  if (status === 'syncing') {
    return (
      <span className="inline-flex items-center gap-1.5 rounded-full border border-[#7ec18a]/30 bg-[#7ec18a]/10 px-3 py-1 text-xs font-medium text-[#7ec18a]">
        <Loader2 className="h-3 w-3 animate-spin" />
        Saving
      </span>
    );
  }

  if (status === 'error') {
    return (
      <button
        type="button"
        onClick={onRetry}
        title={errorMessage ?? 'Sync error — tap to retry'}
        className="inline-flex items-center gap-1.5 rounded-full border border-[#d9776c]/40 bg-[#d9776c]/10 px-3 py-1 text-xs font-medium text-[#eab1a9] transition hover:bg-[#d9776c]/20"
      >
        <AlertCircle className="h-3 w-3" />
        Retry
      </button>
    );
  }

  if (status === 'synced') {
    return (
      <span className="inline-flex items-center gap-1 rounded-full border border-[#7ec18a]/25 bg-[#7ec18a]/10 px-3 py-1 text-xs font-medium text-[#8fd19a]">
        Saved <Check className="h-3 w-3 stroke-[2.5]" />
      </span>
    );
  }

  return (
    <span className="inline-flex items-center gap-1.5 rounded-full border border-[#f2ede4]/10 bg-[#1a1e1a] px-3 py-1 text-xs font-medium text-[#9ca396]">
      Local
    </span>
  );
}
