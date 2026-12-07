import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { HabitList } from './components/HabitList';
import { ProgressHeader } from './components/ProgressHeader';
import { SettingsModal } from './components/SettingsModal';
import { INITIAL_TRACKER_DATA, cloneTrackerData } from './lib/defaults';
import {
  commitTrackerFile,
  fetchTrackerFile,
  syncTrackerWithLatestSha,
  type PendingToggleMap,
} from './lib/github';
import { applyAutoResets, calculateStreak } from './lib/resetRules';
import {
  clearGitHubConfig,
  loadCachedState,
  loadGitHubConfig,
  saveCachedState,
  saveGitHubConfig,
} from './lib/storage';
import type {
  GitHubConfig,
  HabitCategory,
  SyncStatus,
  TrackerData,
} from './types/tracker';

const TABS: { key: HabitCategory; label: string }[] = [
  { key: 'daily', label: 'Daily' },
  { key: 'weekly', label: 'Weekly' },
  { key: 'monthly', label: 'Monthly' },
  { key: 'yearly', label: '2027 Goals' },
];

const DEBOUNCE_MS = 1500;

export default function App() {
  const [config, setConfig] = useState<GitHubConfig | null>(() => loadGitHubConfig());
  const [isSettingsOpen, setIsSettingsOpen] = useState<boolean>(() => !loadGitHubConfig());
  const [activeTab, setActiveTab] = useState<HabitCategory>('daily');

  const [data, setData] = useState<TrackerData>(() => {
    const cached = loadCachedState();
    const base = cached?.data ?? INITIAL_TRACKER_DATA;
    return applyAutoResets(base).data;
  });

  const [syncStatus, setSyncStatus] = useState<SyncStatus>('idle');
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  const dataRef = useRef<TrackerData>(data);
  dataRef.current = data;

  const pendingTogglesRef = useRef<PendingToggleMap>(new Map());
  const debounceTimerRef = useRef<number | null>(null);
  const isFlushingRef = useRef<boolean>(false);

  const loadFromGitHub = useCallback(async (activeConfig: GitHubConfig) => {
    setSyncStatus('syncing');
    setErrorMessage(null);

    try {
      const result = await fetchTrackerFile(activeConfig);
      const { data: resetData, changed } = applyAutoResets(result.data);

      const merged = cloneTrackerData(resetData);
      for (const [id, pending] of pendingTogglesRef.current.entries()) {
        const target = merged.habits[pending.category].find((h) => h.id === id);
        if (target) target.done = pending.done;
      }

      setData(merged);

      if (result.wasMissingOrEmpty || changed) {
        const { sha } = await commitTrackerFile(
          activeConfig,
          merged,
          result.sha,
          result.wasMissingOrEmpty
            ? 'chore: initialize tracker.json'
            : undefined,
        );
        saveCachedState(merged, sha);
      } else {
        saveCachedState(merged, result.sha);
      }

      setSyncStatus('synced');
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Failed to sync with GitHub';
      setErrorMessage(msg);
      setSyncStatus('error');
    }
  }, []);

  useEffect(() => {
    if (config) {
      void loadFromGitHub(config);
    }
  }, [config, loadFromGitHub]);

  useEffect(() => {
    const checkRollover = () => {
      const { data: resetData, changed } = applyAutoResets(dataRef.current);
      if (changed) {
        setData(resetData);
        saveCachedState(resetData, null);
        if (config) {
          void loadFromGitHub(config);
        }
      }
    };

    const onVisibility = () => {
      if (document.visibilityState === 'visible') {
        checkRollover();
      }
    };

    document.addEventListener('visibilitychange', onVisibility);
    const interval = window.setInterval(checkRollover, 60_000);
    return () => {
      document.removeEventListener('visibilitychange', onVisibility);
      window.clearInterval(interval);
    };
  }, [config, loadFromGitHub]);

  const flushPendingWrites = useCallback(async () => {
    if (!config || isFlushingRef.current) return;
    if (pendingTogglesRef.current.size === 0) return;

    isFlushingRef.current = true;
    const batch = new Map(pendingTogglesRef.current);
    pendingTogglesRef.current.clear();

    setSyncStatus('syncing');
    setErrorMessage(null);

    try {
      const { data: committed, sha } = await syncTrackerWithLatestSha(
        config,
        dataRef.current,
        batch,
      );

      const withNewToggles = cloneTrackerData(committed);
      for (const [id, pending] of pendingTogglesRef.current.entries()) {
        const target = withNewToggles.habits[pending.category].find((h) => h.id === id);
        if (target) target.done = pending.done;
      }

      setData(withNewToggles);
      saveCachedState(withNewToggles, sha);

      if (pendingTogglesRef.current.size > 0) {
        isFlushingRef.current = false;
        void flushPendingWrites();
        return;
      }

      setSyncStatus('synced');
    } catch (err) {
      for (const [id, pending] of batch.entries()) {
        if (!pendingTogglesRef.current.has(id)) {
          pendingTogglesRef.current.set(id, pending);
        }
      }
      const msg = err instanceof Error ? err.message : 'GitHub commit failed';
      setErrorMessage(msg);
      setSyncStatus('error');
    } finally {
      isFlushingRef.current = false;
    }
  }, [config]);

  const handleToggle = useCallback(
    (id: string) => {
      const { data: currentReset } = applyAutoResets(dataRef.current);
      const next = cloneTrackerData(currentReset);
      const target = next.habits[activeTab].find((item) => item.id === id);
      if (!target) return;

      target.done = !target.done;
      setData(next);
      saveCachedState(next, null);

      pendingTogglesRef.current.set(id, {
        category: activeTab,
        done: target.done,
      });

      if (!config) {
        setIsSettingsOpen(true);
        return;
      }

      setSyncStatus('syncing');
      if (debounceTimerRef.current !== null) {
        window.clearTimeout(debounceTimerRef.current);
      }
      debounceTimerRef.current = window.setTimeout(() => {
        debounceTimerRef.current = null;
        void flushPendingWrites();
      }, DEBOUNCE_MS);
    },
    [activeTab, config, flushPendingWrites],
  );

  useEffect(() => {
    const flushOnHide = () => {
      if (debounceTimerRef.current !== null) {
        window.clearTimeout(debounceTimerRef.current);
        debounceTimerRef.current = null;
      }
      if (pendingTogglesRef.current.size > 0) {
        void flushPendingWrites();
      }
    };

    const onVisibilityHide = () => {
      if (document.visibilityState === 'hidden') {
        flushOnHide();
      }
    };

    document.addEventListener('visibilitychange', onVisibilityHide);
    window.addEventListener('pagehide', flushOnHide);
    return () => {
      document.removeEventListener('visibilitychange', onVisibilityHide);
      window.removeEventListener('pagehide', flushOnHide);
      if (debounceTimerRef.current !== null) {
        window.clearTimeout(debounceTimerRef.current);
      }
    };
  }, [flushPendingWrites]);

  const handleSaveConfig = (nextConfig: GitHubConfig) => {
    saveGitHubConfig(nextConfig);
    setConfig(nextConfig);
    setIsSettingsOpen(false);
  };

  const handleClearConfig = () => {
    clearGitHubConfig();
    setConfig(null);
    setSyncStatus('idle');
    setIsSettingsOpen(true);
  };

  const handleRefresh = () => {
    if (!config) {
      setIsSettingsOpen(true);
      return;
    }
    if (pendingTogglesRef.current.size > 0) {
      void flushPendingWrites();
    } else {
      void loadFromGitHub(config);
    }
  };

  const dailyCompleted = useMemo(
    () => data.habits.daily.filter((h) => h.done).length,
    [data.habits.daily],
  );
  const streak = useMemo(() => calculateStreak(data), [data]);

  return (
    <div className="organic-canvas min-h-screen text-[#f2ede4]">
      <main className="mx-auto flex min-h-screen w-full max-w-xl flex-col px-4 pb-12 pt-6 sm:px-6">
        <ProgressHeader
          completed={dailyCompleted}
          total={data.habits.daily.length}
          streak={streak}
          logicalDateLabel={data.lastReset.daily}
          syncStatus={syncStatus}
          errorMessage={errorMessage}
          onRefresh={handleRefresh}
          onOpenSettings={() => setIsSettingsOpen(true)}
        />

        {errorMessage && (
          <div className="mt-3 flex items-center justify-between gap-2 rounded-2xl border border-[#d9776c]/30 bg-[#d9776c]/10 px-4 py-2.5 text-xs text-[#eab1a9]">
            <span className="truncate">{errorMessage}</span>
            <button
              type="button"
              onClick={handleRefresh}
              className="shrink-0 font-semibold underline underline-offset-2"
            >
              Retry
            </button>
          </div>
        )}

        <nav
          aria-label="Habit categories"
          className="mt-5 grid grid-cols-4 gap-1.5 rounded-2xl border border-[#f2ede4]/[0.07] bg-[#1a1e1a]/90 p-1.5"
        >
          {TABS.map((tab) => {
            const list = data.habits[tab.key];
            const doneCount = list.filter((item) => item.done).length;
            const isActive = activeTab === tab.key;

            return (
              <button
                key={tab.key}
                type="button"
                onClick={() => setActiveTab(tab.key)}
                className={`flex flex-col items-center justify-center rounded-xl px-2 py-2 text-xs font-medium transition-all ${
                  isActive
                    ? 'bg-[#7ec18a] text-[#121512] shadow-sm'
                    : 'text-[#9ca396] hover:bg-[#f2ede4]/[0.05] hover:text-[#f2ede4]'
                }`}
              >
                <span className="truncate font-semibold">{tab.label}</span>
                <span
                  className={`mt-0.5 text-[10px] ${
                    isActive ? 'text-[#121512]/75' : 'text-[#6e756a]'
                  }`}
                >
                  {doneCount}/{list.length}
                </span>
              </button>
            );
          })}
        </nav>

        <section className="mt-4 flex-1">
          <HabitList
            category={activeTab}
            items={data.habits[activeTab]}
            onToggle={handleToggle}
          />
        </section>

        <footer className="mt-8 flex items-center justify-between border-t border-[#f2ede4]/[0.06] pt-4 text-[11px] text-[#6e756a]">
          <span>Fresh day starts at 8:00 AM</span>
          <span>
            {data.history.length} {data.history.length === 1 ? 'day' : 'days'} recorded
          </span>
        </footer>
      </main>

      <SettingsModal
        key={config ? `${config.owner}/${config.repo}` : 'empty'}
        isOpen={isSettingsOpen}
        canClose={Boolean(config)}
        initialConfig={config}
        onSave={handleSaveConfig}
        onClose={() => setIsSettingsOpen(false)}
        onClear={config ? handleClearConfig : undefined}
      />
    </div>
  );
}
