import React, { useMemo, useState } from 'react';
import { ChevronRight, Minus, Plus, X } from 'lucide-react';
import { PRAYER_SCHEDULE } from '../data/gameSeed';
import { filterAssets } from '../lib/analytics';
import { AssetItem, AssetRightsStatus, KidCastTier } from '../types/game';

interface AssetsViewProps {
  assets: AssetItem[];
  kidTiers: KidCastTier[];
  onCycleAssetStatus: (id: string) => void;
  onUpdateAssetStatus: (id: string, status: AssetRightsStatus) => void;
  onAdjustConsent: (tierId: string, delta: number) => void;
}

const STATUS_META: Record<AssetRightsStatus, { label: string; textClass: string }> = {
  cleared: { label: 'Cleared', textClass: 'text-emerald-700' },
  recording: { label: 'To Record', textClass: 'text-amber-700' },
  needed: { label: 'Needed', textClass: 'text-slate-600' },
  private_only: { label: 'Private Only', textClass: 'text-rose-700' },
};

const ASSET_CATEGORIES = [
  'All',
  '3D Models',
  'World & Props',
  'Animations',
  'Voices & Audio',
  'Consent & Legal',
] as const;

export const AssetsView: React.FC<AssetsViewProps> = ({
  assets,
  kidTiers,
  onCycleAssetStatus,
  onUpdateAssetStatus,
  onAdjustConsent,
}) => {
  const [statusFilter, setStatusFilter] = useState<AssetRightsStatus | 'all'>('all');
  const [categoryFilter, setCategoryFilter] = useState<string>('All');
  const [activeAssetId, setActiveAssetId] = useState<string | null>(null);

  const filtered = useMemo(
    () => filterAssets(assets, statusFilter, categoryFilter),
    [assets, statusFilter, categoryFilter]
  );

  const activeAsset = useMemo(
    () => assets.find((a) => a.id === activeAssetId) ?? null,
    [assets, activeAssetId]
  );

  const totalConsentsDone = kidTiers.reduce((sum, t) => sum + t.consentsDone, 0);
  const totalConsentsGoal = kidTiers.reduce((sum, t) => sum + t.consentsTotal, 0);

  return (
    <div className="space-y-8">
      {/* Asset Safety Rule Summary */}
      <section className="bg-white border border-slate-200 rounded-xl p-5 flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div className="space-y-1">
          <div className="text-xs font-medium text-amber-700">Family Sharing Rule</div>
          <div className="text-base font-semibold text-slate-900">
            Private Placeholders Never Leave Your Phone
          </div>
          <div className="text-xs text-slate-500">
            Every model, voice & sound must be Cleared before sharing with family
          </div>
        </div>
        <div className="flex items-center gap-6 font-mono text-xs tabular-nums shrink-0">
          <div>
            <div className="text-emerald-700 font-semibold text-lg">
              {assets.filter((a) => a.status === 'cleared').length}
            </div>
            <div className="text-slate-500">Cleared</div>
          </div>
          <div>
            <div className="text-amber-700 font-semibold text-lg">
              {assets.filter((a) => a.status === 'recording').length}
            </div>
            <div className="text-slate-500">To Record</div>
          </div>
          <div>
            <div className="text-slate-800 font-semibold text-lg">
              {assets.filter((a) => a.status === 'needed').length}
            </div>
            <div className="text-slate-500">Needed</div>
          </div>
          <div>
            <div className="text-rose-700 font-semibold text-lg">
              {assets.filter((a) => a.status === 'private_only').length}
            </div>
            <div className="text-slate-500">Private</div>
          </div>
        </div>
      </section>

      {/* Filter Bar */}
      <section className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
        <div className="flex flex-wrap items-center gap-1 p-1 bg-slate-100 rounded-lg w-fit">
          {(
            [
              { key: 'all', label: 'All' },
              { key: 'needed', label: 'Needed' },
              { key: 'recording', label: 'To Record' },
              { key: 'cleared', label: 'Cleared' },
              { key: 'private_only', label: 'Private Only' },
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

        <label className="block">
          <span className="sr-only">Filter assets by category</span>
          <select
            value={categoryFilter}
            onChange={(e) => setCategoryFilter(e.target.value)}
            className="px-3 py-2 text-xs bg-white border border-slate-200 rounded-lg text-slate-700 focus:outline-none focus:border-amber-600 cursor-pointer"
          >
            {ASSET_CATEGORIES.map((cat) => (
              <option key={cat} value={cat}>
                {cat}
              </option>
            ))}
          </select>
        </label>
      </section>

      {/* Assets Grid */}
      <section aria-label="Needed and cleared assets" className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
        {filtered.map((asset) => {
          const meta = STATUS_META[asset.status];
          return (
            <div
              key={asset.id}
              className="bg-white border border-slate-200 rounded-xl p-5 flex flex-col justify-between gap-4 hover:border-slate-300 transition-colors"
            >
              <div className="space-y-2">
                <div className="flex items-center justify-between gap-2 text-xs">
                  <span className="text-slate-500">{asset.category}</span>
                  <span className={`font-medium ${meta.textClass}`}>{meta.label}</span>
                </div>
                <h3 className="text-base font-semibold text-slate-900">{asset.title}</h3>
                <div className="text-xs text-slate-500">{asset.targetCount}</div>
              </div>

              <div className="flex items-center justify-between pt-3 border-t border-slate-100 gap-2">
                <button
                  type="button"
                  onClick={() => onCycleAssetStatus(asset.id)}
                  className="text-xs font-medium text-slate-600 hover:text-slate-900 whitespace-nowrap cursor-pointer"
                >
                  Update State
                </button>
                <button
                  type="button"
                  onClick={() => setActiveAssetId(asset.id)}
                  className="inline-flex items-center gap-1 text-xs font-medium text-amber-700 hover:text-amber-800 whitespace-nowrap cursor-pointer"
                >
                  Details <ChevronRight className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>
          );
        })}
      </section>

      {/* Kids Cast & Parental Consent + 32-Rak'ah Prayer Recordings */}
      <section className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-stretch">
        <div className="lg:col-span-7 bg-white border border-slate-200 rounded-xl p-6 space-y-5">
          <div className="flex items-center justify-between gap-4">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">Kids Cameo Cast & Consents</h2>
              <p className="text-xs text-slate-500 mt-0.5">
                Pashto voices · English subtitles · Stylized lookalikes
              </p>
            </div>
            <div className="text-xs font-mono text-slate-700 tabular-nums">
              {totalConsentsDone}/{totalConsentsGoal} signed
            </div>
          </div>

          <div className="divide-y divide-slate-100">
            {kidTiers.map((tier) => (
              <div
                key={tier.id}
                className="py-4 first:pt-0 last:pb-0 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
              >
                <div className="space-y-1">
                  <div className="text-sm font-semibold text-slate-900">
                    {tier.tierName} <span className="text-slate-400 font-normal">· {tier.targetCount}</span>
                  </div>
                  <div className="text-xs text-slate-500">{tier.traits.join(' · ')}</div>
                </div>

                <div className="flex items-center gap-2 shrink-0">
                  <button
                    type="button"
                    aria-label={`Decrease signed consents for ${tier.tierName}`}
                    onClick={() => onAdjustConsent(tier.id, -1)}
                    disabled={tier.consentsDone <= 0}
                    className="h-7 w-7 rounded-md border border-slate-200 flex items-center justify-center text-slate-600 hover:bg-slate-50 disabled:opacity-40 cursor-pointer"
                  >
                    <Minus className="h-3.5 w-3.5" />
                  </button>
                  <span className="font-mono text-xs text-slate-800 w-12 text-center tabular-nums">
                    {tier.consentsDone}/{tier.consentsTotal}
                  </span>
                  <button
                    type="button"
                    aria-label={`Increase signed consents for ${tier.tierName}`}
                    onClick={() => onAdjustConsent(tier.id, 1)}
                    disabled={tier.consentsDone >= tier.consentsTotal}
                    className="h-7 w-7 rounded-md border border-slate-200 flex items-center justify-center text-slate-600 hover:bg-slate-50 disabled:opacity-40 cursor-pointer"
                  >
                    <Plus className="h-3.5 w-3.5" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>

        <div className="lg:col-span-5 bg-white border border-slate-200 rounded-xl p-6 space-y-5">
          <div className="flex items-center justify-between gap-4">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">Daily Prayer Reference</h2>
              <p className="text-xs text-slate-500 mt-0.5">
                Owner-confirmed counts saved in code
              </p>
            </div>
            <div className="font-mono text-xs font-semibold text-emerald-700 tabular-nums">
              32 rak’ahs
            </div>
          </div>

          <div className="divide-y divide-slate-100">
            {PRAYER_SCHEDULE.map((prayer) => (
              <div
                key={prayer.name}
                className="py-3 first:pt-0 last:pb-0 flex items-center justify-between gap-3 text-sm"
              >
                <div>
                  <span className="font-medium text-slate-900">{prayer.name}</span>
                  <div className="text-xs text-slate-500">{prayer.breakdown}</div>
                </div>
                <span className="font-mono text-xs font-medium text-slate-700 tabular-nums">
                  {prayer.total}
                </span>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Asset Detail Modal */}
      {activeAsset && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="asset-modal-title"
          className="fixed inset-0 z-50 bg-slate-950/50 flex items-center justify-center p-4"
          onClick={() => setActiveAssetId(null)}
        >
          <div
            className="bg-white border border-slate-200 rounded-2xl max-w-md w-full p-6 space-y-5 shadow-xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <div className="text-xs text-slate-500">
                  {activeAsset.category} · {activeAsset.targetCount}
                </div>
                <h3 id="asset-modal-title" className="text-xl font-semibold text-slate-900 mt-1">
                  {activeAsset.title}
                </h3>
              </div>
              <button
                type="button"
                aria-label="Close asset details"
                onClick={() => setActiveAssetId(null)}
                className="p-1.5 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <p className="text-sm text-slate-600 leading-relaxed">{activeAsset.detail}</p>

            <div className="space-y-2">
              <div className="text-xs font-medium text-slate-500">Set Status</div>
              <div className="grid grid-cols-2 gap-2">
                {(['needed', 'recording', 'cleared', 'private_only'] as const).map((st) => (
                  <button
                    key={st}
                    type="button"
                    onClick={() => onUpdateAssetStatus(activeAsset.id, st)}
                    className={`py-2 px-3 rounded-lg text-xs font-medium border transition-colors cursor-pointer ${
                      activeAsset.status === st
                        ? 'bg-slate-900 text-white border-slate-900'
                        : 'bg-white text-slate-700 border-slate-200 hover:border-slate-300'
                    }`}
                  >
                    {STATUS_META[st].label}
                  </button>
                ))}
              </div>
            </div>

            <div className="flex justify-end pt-2">
              <button
                type="button"
                onClick={() => setActiveAssetId(null)}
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
