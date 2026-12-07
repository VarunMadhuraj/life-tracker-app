import type { GitHubConfig, TrackerData } from '../types/tracker';

const CONFIG_KEY = 'life_tracker_github_config_v1';
const CACHE_KEY = 'life_tracker_cached_state_v1';

export interface CachedState {
  data: TrackerData;
  sha: string | null;
  updatedAt: string;
}

export function loadGitHubConfig(): GitHubConfig | null {
  try {
    const raw = localStorage.getItem(CONFIG_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Partial<GitHubConfig>;
    if (!parsed.owner || !parsed.repo || !parsed.pat) return null;
    return {
      owner: parsed.owner.trim(),
      repo: parsed.repo.trim(),
      pat: parsed.pat.trim(),
    };
  } catch {
    return null;
  }
}

export function saveGitHubConfig(config: GitHubConfig): void {
  const normalized: GitHubConfig = {
    owner: config.owner.trim(),
    repo: config.repo.trim(),
    pat: config.pat.trim(),
  };
  localStorage.setItem(CONFIG_KEY, JSON.stringify(normalized));
}

export function clearGitHubConfig(): void {
  localStorage.removeItem(CONFIG_KEY);
}

export function loadCachedState(): CachedState | null {
  try {
    const raw = localStorage.getItem(CACHE_KEY);
    if (!raw) return null;
    return JSON.parse(raw) as CachedState;
  } catch {
    return null;
  }
}

export function saveCachedState(data: TrackerData, sha: string | null): void {
  const payload: CachedState = {
    data,
    sha,
    updatedAt: new Date().toISOString(),
  };
  localStorage.setItem(CACHE_KEY, JSON.stringify(payload));
}
