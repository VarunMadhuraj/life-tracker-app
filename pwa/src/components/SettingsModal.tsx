import { Eye, EyeOff, Sprout, X } from 'lucide-react';
import { useState, type FormEvent } from 'react';
import type { GitHubConfig } from '../types/tracker';

interface SettingsModalProps {
  isOpen: boolean;
  canClose: boolean;
  initialConfig: GitHubConfig | null;
  onSave: (config: GitHubConfig) => void;
  onClose: () => void;
  onClear?: () => void;
}

export function SettingsModal({
  isOpen,
  canClose,
  initialConfig,
  onSave,
  onClose,
  onClear,
}: SettingsModalProps) {
  const [owner, setOwner] = useState(initialConfig?.owner ?? '');
  const [repo, setRepo] = useState(initialConfig?.repo ?? 'life-tracker');
  const [pat, setPat] = useState(initialConfig?.pat ?? '');
  const [showPat, setShowPat] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  if (!isOpen) return null;

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault();
    if (!owner.trim() || !repo.trim() || !pat.trim()) {
      setFormError('Please fill in all three fields.');
      return;
    }
    setFormError(null);
    onSave({
      owner: owner.trim(),
      repo: repo.trim(),
      pat: pat.trim(),
    });
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-md">
      <div className="w-full max-w-md rounded-3xl border border-[#f2ede4]/10 bg-[#1a1e1a] p-6 shadow-2xl">
        <div className="mb-5 flex items-start justify-between gap-3">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-[#7ec18a]/15 text-[#7ec18a]">
              <Sprout className="h-5 w-5" />
            </div>
            <div>
              <h2 className="font-display text-lg font-medium text-[#f2ede4]">
                Sync Connection
              </h2>
              <p className="text-xs text-[#9ca396]">
                Private repository storage via GitHub
              </p>
            </div>
          </div>

          {canClose && (
            <button
              type="button"
              onClick={onClose}
              aria-label="Close settings"
              className="rounded-full p-1.5 text-[#9ca396] transition hover:bg-[#f2ede4]/10 hover:text-[#f2ede4]"
            >
              <X className="h-4 w-4" />
            </button>
          )}
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="mb-1.5 block text-xs font-medium text-[#d4cfc4]">
              GitHub Username
            </label>
            <input
              type="text"
              value={owner}
              onChange={(e) => setOwner(e.target.value)}
              placeholder="e.g. VarunMadhuraj"
              autoComplete="username"
              className="w-full rounded-2xl border border-[#f2ede4]/10 bg-[#121512] px-3.5 py-2.5 text-sm text-[#f2ede4] placeholder-[#6e756a] outline-none transition focus:border-[#7ec18a]"
            />
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-medium text-[#d4cfc4]">
              Repository Name
            </label>
            <input
              type="text"
              value={repo}
              onChange={(e) => setRepo(e.target.value)}
              placeholder="e.g. life-tracker"
              className="w-full rounded-2xl border border-[#f2ede4]/10 bg-[#121512] px-3.5 py-2.5 text-sm text-[#f2ede4] placeholder-[#6e756a] outline-none transition focus:border-[#7ec18a]"
            />
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-medium text-[#d4cfc4]">
              Personal Access Token{' '}
              <span className="text-[#6e756a]">(Contents: Read &amp; Write)</span>
            </label>
            <div className="relative">
              <input
                type={showPat ? 'text' : 'password'}
                value={pat}
                onChange={(e) => setPat(e.target.value)}
                placeholder="github_pat_..."
                autoComplete="off"
                className="w-full rounded-2xl border border-[#f2ede4]/10 bg-[#121512] py-2.5 pl-3.5 pr-10 text-sm text-[#f2ede4] placeholder-[#6e756a] outline-none transition focus:border-[#7ec18a]"
              />
              <button
                type="button"
                onClick={() => setShowPat((v) => !v)}
                aria-label={showPat ? 'Hide token' : 'Show token'}
                className="absolute right-2.5 top-1/2 -translate-y-1/2 rounded-full p-1 text-[#9ca396] hover:text-[#f2ede4]"
              >
                {showPat ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
              </button>
            </div>
            <p className="mt-1.5 text-[11px] leading-relaxed text-[#6e756a]">
              Saved only in this device&apos;s browser storage and sent directly to GitHub.
            </p>
          </div>

          {formError && (
            <p className="rounded-2xl border border-[#d9776c]/30 bg-[#d9776c]/10 px-3.5 py-2 text-xs text-[#eab1a9]">
              {formError}
            </p>
          )}

          <div className="flex items-center justify-between gap-2 pt-1">
            {onClear && initialConfig ? (
              <button
                type="button"
                onClick={onClear}
                className="rounded-full border border-[#f2ede4]/10 px-4 py-2 text-xs font-medium text-[#9ca396] transition hover:border-[#d9776c]/40 hover:text-[#eab1a9]"
              >
                Disconnect
              </button>
            ) : (
              <span />
            )}

            <button
              type="submit"
              className="rounded-full bg-[#7ec18a] px-5 py-2.5 text-sm font-semibold text-[#121512] transition hover:bg-[#8fd19a]"
            >
              Save &amp; Sync
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
