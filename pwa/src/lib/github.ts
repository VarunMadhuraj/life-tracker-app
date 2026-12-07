import type { GitHubConfig, HabitCategory, TrackerData } from '../types/tracker';
import { cloneTrackerData, INITIAL_TRACKER_DATA } from './defaults';
import { applyAutoResets, formatCommitTimestamp } from './resetRules';

const TRACKER_PATH = 'tracker.json';

export class GitHubApiError extends Error {
  status: number;

  constructor(status: number, message: string) {
    super(message);
    this.name = 'GitHubApiError';
    this.status = status;
  }
}

function contentsUrl(config: GitHubConfig): string {
  const owner = encodeURIComponent(config.owner.trim());
  const repo = encodeURIComponent(config.repo.trim());
  return `https://api.github.com/repos/${owner}/${repo}/contents/${TRACKER_PATH}`;
}

function buildHeaders(pat: string): HeadersInit {
  return {
    Accept: 'application/vnd.github+json',
    Authorization: `Bearer ${pat.trim()}`,
    'X-GitHub-Api-Version': '2022-11-28',
  };
}

export function encodeBase64Utf8(text: string): string {
  const bytes = new TextEncoder().encode(text);
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
}

export function decodeBase64Utf8(base64: string): string {
  const cleaned = base64.replace(/\s+/g, '');
  const binary = atob(cleaned);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return new TextDecoder().decode(bytes);
}

interface GitHubContentsGetResponse {
  sha?: string;
  size?: number;
  content?: string;
  message?: string;
}

interface GitHubContentsPutResponse {
  content?: {
    sha?: string;
  };
  message?: string;
}

export interface FetchTrackerResult {
  data: TrackerData;
  sha: string | null;
  wasMissingOrEmpty: boolean;
}

export async function fetchTrackerFile(config: GitHubConfig): Promise<FetchTrackerResult> {
  const res = await fetch(contentsUrl(config), {
    method: 'GET',
    headers: buildHeaders(config.pat),
    cache: 'no-store',
  });

  if (res.status === 404) {
    const reset = applyAutoResets(INITIAL_TRACKER_DATA);
    return {
      data: reset.data,
      sha: null,
      wasMissingOrEmpty: true,
    };
  }

  const payload = (await res.json().catch(() => ({}))) as GitHubContentsGetResponse;

  if (!res.ok) {
    throw new GitHubApiError(
      res.status,
      payload.message || `GitHub GET failed (${res.status})`,
    );
  }

  const rawContent = payload.content ? decodeBase64Utf8(payload.content).trim() : '';
  if (!rawContent) {
    if (payload.size && payload.size > 0) {
      throw new GitHubApiError(502, 'GitHub returned empty content for non-empty tracker.json');
    }
    const reset = applyAutoResets(INITIAL_TRACKER_DATA);
    return {
      data: reset.data,
      sha: payload.sha ?? null,
      wasMissingOrEmpty: true,
    };
  }

  const parsed = JSON.parse(rawContent) as TrackerData;
  return {
    data: parsed,
    sha: payload.sha ?? null,
    wasMissingOrEmpty: false,
  };
}

export async function commitTrackerFile(
  config: GitHubConfig,
  data: TrackerData,
  sha: string | null,
  message?: string,
): Promise<{ sha: string }> {
  const commitMessage = message ?? `chore: update tracker (${formatCommitTimestamp()})`;
  const content = encodeBase64Utf8(`${JSON.stringify(data, null, 2)}\n`);

  const body: Record<string, string> = {
    message: commitMessage,
    content,
  };
  if (sha) {
    body.sha = sha;
  }

  const res = await fetch(contentsUrl(config), {
    method: 'PUT',
    headers: {
      ...buildHeaders(config.pat),
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });

  const payload = (await res.json().catch(() => ({}))) as GitHubContentsPutResponse;

  if (!res.ok) {
    throw new GitHubApiError(
      res.status,
      payload.message || `GitHub PUT failed (${res.status})`,
    );
  }

  const nextSha = payload.content?.sha;
  if (!nextSha) {
    throw new GitHubApiError(500, 'GitHub PUT succeeded but returned no file sha');
  }

  return { sha: nextSha };
}

export type PendingToggleMap = Map<string, { category: HabitCategory; done: boolean }>;

function applyPendingToggles(base: TrackerData, pending: PendingToggleMap): TrackerData {
  if (pending.size === 0) return base;
  const next = cloneTrackerData(base);
  for (const [id, change] of pending.entries()) {
    const list = next.habits[change.category];
    const target = list.find((item) => item.id === id);
    if (target) {
      target.done = change.done;
    }
  }
  return next;
}

/**
 * Always fetches the latest file sha before writing to prevent 409 conflicts,
 * merges any pending local toggles onto the latest remote state (with auto-resets applied),
 * and retries once on a 409 race.
 */
export async function syncTrackerWithLatestSha(
  config: GitHubConfig,
  fallbackData: TrackerData,
  pendingToggles: PendingToggleMap,
  commitMessage?: string,
): Promise<{ data: TrackerData; sha: string }> {
  let attempt = 0;
  while (attempt < 2) {
    attempt += 1;
    const remote = await fetchTrackerFile(config);
    if (remote.wasMissingOrEmpty && remote.sha) {
      throw new GitHubApiError(502, 'Refusing to overwrite existing tracker.json from empty read');
    }
    const baseData = remote.wasMissingOrEmpty ? fallbackData : remote.data;
    const { data: resetData } = applyAutoResets(baseData);
    const mergedData = applyPendingToggles(resetData, pendingToggles);

    try {
      const { sha: newSha } = await commitTrackerFile(
        config,
        mergedData,
        remote.sha,
        commitMessage,
      );
      return { data: mergedData, sha: newSha };
    } catch (err) {
      if (err instanceof GitHubApiError && err.status === 409 && attempt < 2) {
        continue;
      }
      throw err;
    }
  }

  throw new GitHubApiError(409, 'Conflict persisted while updating tracker.json');
}
