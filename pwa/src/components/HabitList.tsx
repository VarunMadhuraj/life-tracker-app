import { Check, Flame } from 'lucide-react';
import { getHabitStreak } from '../lib/resetRules';
import type { HabitCategory, HabitItem } from '../types/tracker';

interface HabitListProps {
  category: HabitCategory;
  items: HabitItem[];
  onToggle: (id: string) => void;
}

const UNIT_BY_CATEGORY: Record<HabitCategory, string> = {
  daily: 'd',
  weekly: 'w',
  monthly: 'mo',
  yearly: '',
};

export function HabitList({ category, items, onToggle }: HabitListProps) {
  if (items.length === 0) {
    return (
      <div className="rounded-3xl border border-[#f2ede4]/[0.07] bg-[#1a1e1a] p-8 text-center text-sm text-[#9ca396]">
        Nothing planted in this section yet.
      </div>
    );
  }

  const unit = UNIT_BY_CATEGORY[category];

  return (
    <ul className="space-y-2.5">
      {items.map((item) => {
        const streakCount = getHabitStreak(item);
        const carriedStreak = item.streak ?? 0;

        return (
          <li key={item.id}>
            <button
              type="button"
              onClick={() => onToggle(item.id)}
              aria-pressed={item.done}
              className={`group flex w-full items-center gap-3.5 rounded-2xl border px-4 py-3.5 text-left transition-all duration-200 active:scale-[0.99] ${
                item.done
                  ? 'border-[#7ec18a]/30 bg-[#1e261f] shadow-sm shadow-[#7ec18a]/5'
                  : 'border-[#f2ede4]/[0.07] bg-[#1a1e1a]/90 hover:border-[#f2ede4]/15 hover:bg-[#1e231e]'
              }`}
            >
              <span
                className={`flex h-6 w-6 shrink-0 items-center justify-center rounded-full border transition-all duration-200 ${
                  item.done
                    ? 'scale-105 border-[#7ec18a] bg-[#7ec18a] text-[#121512]'
                    : 'border-[#6e756a]/60 bg-[#121512]/60 text-transparent group-hover:border-[#9ca396]'
                }`}
              >
                <Check className="h-3.5 w-3.5 stroke-[2.75]" />
              </span>

              <span
                className={`flex-1 text-[15px] font-medium leading-snug transition-colors ${
                  item.done ? 'text-[#9ca396]' : 'text-[#f2ede4]'
                }`}
              >
                {item.label}
              </span>

              {category === 'yearly' ? (
                <span
                  className={`shrink-0 rounded-full px-2.5 py-1 text-[11px] font-medium transition ${
                    item.done
                      ? 'bg-[#7ec18a]/15 text-[#8fd19a]'
                      : 'bg-[#121512]/60 text-[#6e756a]'
                  }`}
                >
                  {item.done ? 'Achieved' : '2027'}
                </span>
              ) : (
                <span
                  title={
                    item.done
                      ? `${streakCount}${unit} streak`
                      : carriedStreak > 0
                        ? `Complete today to extend your ${carriedStreak}${unit} streak`
                        : 'Start a new streak'
                  }
                  className={`inline-flex shrink-0 items-center gap-1 rounded-full border px-2.5 py-1 text-[11px] font-semibold transition ${
                    streakCount > 0 && item.done
                      ? 'border-[#e5a96d]/35 bg-[#e5a96d]/15 text-[#eab885]'
                      : streakCount > 0
                        ? 'border-[#e5a96d]/25 bg-[#e5a96d]/[0.07] text-[#d69f69]'
                        : 'border-[#f2ede4]/[0.06] bg-[#121512]/50 text-[#6e756a]'
                  }`}
                >
                  <Flame
                    className={`h-3 w-3 ${
                      streakCount > 0 && item.done
                        ? 'fill-[#e5a96d]/40 text-[#e5a96d]'
                        : streakCount > 0
                          ? 'text-[#d69f69]'
                          : 'text-[#555c52]'
                    }`}
                  />
                  <span>
                    {streakCount}
                    {unit}
                  </span>
                </span>
              )}
            </button>
          </li>
        );
      })}
    </ul>
  );
}
