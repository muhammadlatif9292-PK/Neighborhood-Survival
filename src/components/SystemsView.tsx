import React, { useMemo, useState } from 'react';
import { ChevronRight, Search, Smartphone, X } from 'lucide-react';
import { filterSystems } from '../lib/analytics';
import { GameSystemItem, SystemStatus } from '../types/game';

interface SystemsViewProps {
  systems: GameSystemItem[];
  onCycleStatus: (id: string) => void;
  onUpdateStatus: (id: string, status: SystemStatus, progress: number) => void;
}

const STATUS_LABEL: Record<SystemStatus, string> = {
  built: 'Built',
  in_progress: 'Next Up',
  missing: 'Missing',
};

const STATUS_TEXT_CLASS: Record<SystemStatus, string> = {
  built: 'text-emerald-700',
  in_progress: 'text-amber-700',
  missing: 'text-rose-700',
};

const CATEGORIES = [
  'All',
  'Controls & Run',
  'Combat & Safety',
  'Story & World',
  'Kids & Houses',
  'Faith & Save',
  'Audio & Release',
] as const;

export const SystemsView: React.FC<SystemsViewProps> = ({
  systems,
  onCycleStatus,
  onUpdateStatus,
}) => {
  const [statusFilter, setStatusFilter] = useState<SystemStatus | 'all'>('all');
  const [categoryFilter, setCategoryFilter] = useState<string>('All');
  const [search, setSearch] = useState('');
  const [activeId, setActiveId] = useState<string | null>(null);

  const filtered = useMemo(
    () => filterSystems(systems, statusFilter, categoryFilter, search),
    [systems, statusFilter, categoryFilter, search]
  );

  const activeItem = useMemo(
    () => systems.find((s) => s.id === activeId) ?? null,
    [systems, activeId]
  );

  const builtCount = systems.filter((s) => s.status === 'built').length;
  const inProgressCount = systems.filter((s) => s.status === 'in_progress').length;
  const missingCount = systems.filter((s) => s.status === 'missing').length;

  return (
    <div className="space-y-6">
      {/* Honest Playable Today Bar */}
      <section className="bg-white border border-slate-200 rounded-xl p-5 grid grid-cols-1 md:grid-cols-2 gap-6">
        <div className="space-y-1.5">
          <div className="text-xs font-medium text-emerald-700">Playable Today</div>
          <div className="text-sm font-semibold text-slate-900">
            Greybox Road, Two-Thumb Controls & Kids Safety
          </div>
          <div className="text-xs text-slate-500">
            Steer · Vault · Arena gate · 5 kid safety locks · 32-rak’ah data
          </div>
        </div>
        <div className="space-y-1.5 md:border-l md:border-slate-100 md:pl-6">
          <div className="text-xs font-medium text-rose-700">Not Playable Yet</div>
          <div className="text-sm font-semibold text-slate-900">
            Hamad’s Room, Boxing/Pipe Fight, Oil Chase & Sound
          </div>
          <div className="text-xs text-slate-500">
            Health/ESCAPE · Bandage · Rust-seized revolver · Pashto voices
          </div>
        </div>
      </section>

      {/* Filter & Search Toolbar */}
      <section className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
        <div className="flex flex-wrap items-center gap-1 p-1 bg-slate-100 rounded-lg w-fit">
          {(
            [
              { key: 'all', label: `All (${systems.length})` },
              { key: 'built', label: `Built (${builtCount})` },
              { key: 'in_progress', label: `Next Up (${inProgressCount})` },
              { key: 'missing', label: `Missing (${missingCount})` },
            ] as const
          ).map((tab) => (
            <button
              key={tab.key}
              type="button"
              onClick={() => setStatusFilter(tab.key)}
              className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                statusFilter === tab.key
                  ? 'bg-white text-slate-900 shadow-xs'
                  : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>

        <div className="flex flex-wrap items-center gap-3">
          <label className="relative block">
            <span className="sr-only">Search game areas</span>
            <Search className="h-4 w-4 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" />
            <input
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search area..."
              className="pl-9 pr-3 py-2 text-xs bg-white border border-slate-200 rounded-lg text-slate-900 placeholder:text-slate-400 focus:outline-none focus:border-amber-600 w-48"
            />
          </label>

          <label className="block">
            <span className="sr-only">Filter by category</span>
            <select
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
              className="px-3 py-2 text-xs bg-white border border-slate-200 rounded-lg text-slate-700 focus:outline-none focus:border-amber-600 cursor-pointer"
            >
              {CATEGORIES.map((cat) => (
                <option key={cat} value={cat}>
                  {cat}
                </option>
              ))}
            </select>
          </label>
        </div>
      </section>

      {/* Clean Scannable Grid (Zero long text on cards) */}
      {filtered.length === 0 ? (
        <div className="bg-white border border-slate-200 rounded-xl p-10 text-center space-y-3">
          <div className="text-sm font-semibold text-slate-900">No matching areas</div>
          <button
            type="button"
            onClick={() => {
              setStatusFilter('all');
              setCategoryFilter('All');
              setSearch('');
            }}
            className="px-4 py-2 text-xs font-medium bg-slate-900 text-white rounded-lg hover:bg-slate-800 cursor-pointer"
          >
            Reset Filters
          </button>
        </div>
      ) : (
        <section aria-label="Game systems list" className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
          {filtered.map((item) => (
            <div
              key={item.id}
              className="bg-white border border-slate-200 rounded-xl p-5 flex flex-col justify-between gap-4 hover:border-slate-300 transition-colors"
            >
              <div className="space-y-2.5">
                <div className="flex items-center justify-between gap-2 text-xs">
                  <span className="text-slate-500 truncate">{item.category}</span>
                  <span className={`font-medium shrink-0 ${STATUS_TEXT_CLASS[item.status]}`}>
                    {STATUS_LABEL[item.status]}
                  </span>
                </div>

                <div>
                  <h3 className="text-base font-semibold text-slate-900">{item.title}</h3>
                  <div className="text-xs text-slate-500 mt-1">{item.shortHint}</div>
                </div>

                <div className="space-y-1.5 pt-1">
                  <div className="flex items-center justify-between text-xs">
                    <span className="text-slate-500">{item.proofLabel}</span>
                    <span className="font-mono font-medium text-slate-700 tabular-nums">
                      {item.progress}%
                    </span>
                  </div>
                  <div className="h-1.5 w-full rounded-full bg-slate-100 overflow-hidden">
                    <div
                      className={`h-full rounded-full ${
                        item.status === 'built'
                          ? 'bg-emerald-600'
                          : item.status === 'in_progress'
                            ? 'bg-amber-500'
                            : 'bg-slate-300'
                      }`}
                      style={{ width: `${Math.max(item.progress, item.status === 'missing' ? 4 : item.progress)}%` }}
                    />
                  </div>
                </div>
              </div>

              <div className="flex items-center justify-between pt-3 border-t border-slate-100 gap-2">
                <button
                  type="button"
                  onClick={() => onCycleStatus(item.id)}
                  className="text-xs font-medium text-slate-600 hover:text-slate-900 whitespace-nowrap cursor-pointer"
                >
                  Change State
                </button>
                <button
                  type="button"
                  onClick={() => setActiveId(item.id)}
                  className="inline-flex items-center gap-1 text-xs font-medium text-amber-700 hover:text-amber-800 whitespace-nowrap cursor-pointer"
                >
                  Details <ChevronRight className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>
          ))}
        </section>
      )}

      {/* Slide-Over Detail Drawer */}
      {activeItem && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="system-drawer-title"
          className="fixed inset-0 z-50 bg-slate-950/45 flex justify-end"
          onClick={() => setActiveId(null)}
        >
          <div
            className="bg-white w-full max-w-md h-full overflow-y-auto p-6 flex flex-col justify-between border-l border-slate-200 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="space-y-6">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <div className="text-xs text-slate-500">
                    {activeItem.category} · {activeItem.proofLabel}
                  </div>
                  <h3 id="system-drawer-title" className="text-xl font-semibold text-slate-900 mt-1">
                    {activeItem.title}
                  </h3>
                </div>
                <button
                  type="button"
                  aria-label="Close system drawer"
                  onClick={() => setActiveId(null)}
                  className="p-2 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>

              {/* Status Selector */}
              <div className="space-y-2">
                <div className="text-xs font-medium text-slate-500">Update Progress State</div>
                <div className="grid grid-cols-3 gap-2">
                  {(
                    [
                      { status: 'missing', label: 'Missing', pct: 0 },
                      { status: 'in_progress', label: 'Next Up', pct: 45 },
                      { status: 'built', label: 'Built', pct: 100 },
                    ] as const
                  ).map((opt) => (
                    <button
                      key={opt.status}
                      type="button"
                      onClick={() => onUpdateStatus(activeItem.id, opt.status, opt.pct)}
                      className={`py-2 px-3 rounded-lg text-xs font-medium border transition-colors whitespace-nowrap cursor-pointer ${
                        activeItem.status === opt.status
                          ? 'bg-slate-900 text-white border-slate-900'
                          : 'bg-white text-slate-700 border-slate-200 hover:border-slate-300'
                      }`}
                    >
                      {opt.label}
                    </button>
                  ))}
                </div>
              </div>

              {/* Phone Verification Note */}
              <div className="flex items-center gap-3 p-3.5 rounded-xl bg-slate-50 border border-slate-200/80 text-xs">
                <Smartphone className="h-4 w-4 text-slate-600 shrink-0" />
                <span className="text-slate-700">
                  {activeItem.deviceTested
                    ? 'Verified on Tecno Spark Go 2024'
                    : 'Not yet verified on Tecno Spark phone'}
                </span>
              </div>

              {/* What Works */}
              <div className="space-y-2.5">
                <div className="text-xs font-semibold text-emerald-700">What Is Done</div>
                <ul className="space-y-2 text-sm text-slate-700">
                  {activeItem.whatsWorking.map((point, idx) => (
                    <li key={idx} className="leading-relaxed">
                      • {point}
                    </li>
                  ))}
                </ul>
              </div>

              {/* What Is Left */}
              <div className="space-y-2.5">
                <div className="text-xs font-semibold text-rose-700">What Is Still Left</div>
                <ul className="space-y-2 text-sm text-slate-700">
                  {activeItem.whatsMissing.map((point, idx) => (
                    <li key={idx} className="leading-relaxed">
                      • {point}
                    </li>
                  ))}
                </ul>
              </div>
            </div>

            <div className="pt-6 border-t border-slate-100 flex justify-end">
              <button
                type="button"
                onClick={() => setActiveId(null)}
                className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-sm font-medium whitespace-nowrap cursor-pointer"
              >
                Done
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
