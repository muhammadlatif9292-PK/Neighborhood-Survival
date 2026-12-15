import React, { useState } from 'react';
import {
  Bar,
  BarChart,
  Cell,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { ArrowRight, Check, X } from 'lucide-react';
import { CORE_MOMENTS, PROTECTED_QUALITIES } from '../data/gameSeed';
import { StudioAnalytics } from '../lib/analytics';
import { CoreMoment, NavSection, PriorityAction } from '../types/game';
import { DawnStreetVisual } from './DawnStreetVisual';

interface OverviewViewProps {
  analytics: StudioAnalytics;
  gameTitle: string;
  priorities: PriorityAction[];
  onTogglePriority: (id: string) => void;
  onNavigate: (view: NavSection) => void;
  onPlayAct1: () => void;
}

export const OverviewView: React.FC<OverviewViewProps> = ({
  analytics,
  gameTitle,
  priorities,
  onTogglePriority,
  onNavigate,
  onPlayAct1,
}) => {
  const [selectedMoment, setSelectedMoment] = useState<CoreMoment | null>(null);

  return (
    <div className="space-y-8">
      {/* Primary Hero Visual & Focal Anchor */}
      <DawnStreetVisual
        completionPct={analytics.overallCompletionPct}
        builtCount={analytics.builtCount}
        totalSystems={analytics.totalSystems}
        openQuestionsCount={analytics.openQuestionsCount}
        gameTitle={gameTitle}
        onPlayAct1={onPlayAct1}
        onOpenStory={() => onNavigate('story')}
        onOpenSystems={() => onNavigate('systems')}
      />

      {/* 4 Clean Single-Elevation Metric Summary Cells */}
      <section aria-label="Project summary metrics" className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <button
          type="button"
          onClick={() => onNavigate('systems')}
          className="text-left bg-white border border-slate-200 rounded-xl p-5 hover:border-slate-300 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-amber-600"
        >
          <div className="text-xs text-slate-500">Built Foundations</div>
          <div className="mt-2 flex items-baseline gap-2">
            <span className="font-mono text-2xl font-semibold text-slate-900 tabular-nums">
              {analytics.builtCount}/{analytics.totalSystems}
            </span>
            <span className="text-xs font-medium text-emerald-700">Ready</span>
          </div>
          <div className="mt-2 text-xs text-slate-500">
            {analytics.missingCount} missing · {analytics.inProgressCount} active
          </div>
        </button>

        <button
          type="button"
          onClick={() => onNavigate('story')}
          className="text-left bg-white border border-slate-200 rounded-xl p-5 hover:border-slate-300 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-amber-600"
        >
          <div className="text-xs text-slate-500">Open Story Choices</div>
          <div className="mt-2 flex items-baseline gap-2">
            <span className="font-mono text-2xl font-semibold text-slate-900 tabular-nums">
              {analytics.openQuestionsCount}
            </span>
            <span
              className={`text-xs font-medium ${
                analytics.openQuestionsCount === 0 ? 'text-emerald-700' : 'text-amber-700'
              }`}
            >
              {analytics.openQuestionsCount === 0 ? 'All locked' : 'Need owner'}
            </span>
          </div>
          <div className="mt-2 text-xs text-slate-500">
            {analytics.decidedQuestionsCount} of {analytics.totalQuestionsCount} decided
          </div>
        </button>

        <button
          type="button"
          onClick={() => onNavigate('assets')}
          className="text-left bg-white border border-slate-200 rounded-xl p-5 hover:border-slate-300 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-amber-600"
        >
          <div className="text-xs text-slate-500">Share-Safe Assets</div>
          <div className="mt-2 flex items-baseline gap-2">
            <span className="font-mono text-2xl font-semibold text-slate-900 tabular-nums">
              {analytics.clearedAssetsCount}/{analytics.totalAssetsCount}
            </span>
            <span className="text-xs font-medium text-amber-700">Cleared</span>
          </div>
          <div className="mt-2 text-xs text-slate-500">
            {analytics.recordingAssetsCount} to record · {analytics.privateOnlyAssetsCount} private
          </div>
        </button>

        <button
          type="button"
          onClick={() => onNavigate('story')}
          className="text-left bg-white border border-slate-200 rounded-xl p-5 hover:border-slate-300 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-amber-600"
        >
          <div className="text-xs text-slate-500">One-Day Story Arc</div>
          <div className="mt-2 flex items-baseline gap-2">
            <span className="font-mono text-2xl font-semibold text-slate-900 tabular-nums">
              {analytics.decidedBeatsCount}/{analytics.totalBeatsCount}
            </span>
            <span className="text-xs font-medium text-slate-600">Acts locked</span>
          </div>
          <div className="mt-2 text-xs text-slate-500">
            5 prayers · 32 rak’ahs saved
          </div>
        </button>
      </section>

      {/* Main Analytics Split: Readiness Chart + Priority Next 4 Moves */}
      <section className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-stretch">
        <div className="lg:col-span-7 bg-white border border-slate-200 rounded-xl p-6 flex flex-col justify-between">
          <div className="flex items-center justify-between gap-4 mb-5">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">Readiness by Game Area</h2>
              <p className="text-xs text-slate-500 mt-0.5">
                Percent built across all 6 core pillars
              </p>
            </div>
            <button
              type="button"
              onClick={() => onNavigate('systems')}
              className="text-xs font-medium text-amber-700 hover:text-amber-800 flex items-center gap-1 whitespace-nowrap shrink-0 cursor-pointer"
            >
              Full List <ArrowRight className="h-3.5 w-3.5" />
            </button>
          </div>

          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart
                data={analytics.categoryBreakdown}
                layout="vertical"
                margin={{ top: 4, right: 20, left: 8, bottom: 4 }}
              >
                <XAxis
                  type="number"
                  domain={[0, 100]}
                  tickFormatter={(v) => `${v}%`}
                  tick={{ fontSize: 11, fill: '#64748B' }}
                  axisLine={false}
                  tickLine={false}
                />
                <YAxis
                  type="category"
                  dataKey="category"
                  width={144}
                  tick={{ fontSize: 12, fill: '#0F172A' }}
                  axisLine={false}
                  tickLine={false}
                />
                <Tooltip
                  cursor={{ fill: '#F1F5F9' }}
                  formatter={(value: number) => [`${value}% ready`, 'Progress']}
                  contentStyle={{
                    borderRadius: '10px',
                    border: '1px solid #E2E8F0',
                    fontSize: '12px',
                    boxShadow: '0 4px 12px rgba(15, 23, 42, 0.06)',
                  }}
                />
                <Bar
                  dataKey="avgProgress"
                  radius={[0, 6, 6, 0]}
                  barSize={18}
                  background={{ fill: '#F1F5F9', radius: 6 }}
                >
                  {analytics.categoryBreakdown.map((entry) => (
                    <Cell
                      key={entry.category}
                      fill={
                        entry.avgProgress >= 75
                          ? '#15803D'
                          : entry.avgProgress >= 30
                            ? '#D97706'
                            : '#CBD5E1'
                      }
                    />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="lg:col-span-5 bg-white border border-slate-200 rounded-xl p-6 flex flex-col justify-between">
          <div className="flex items-center justify-between gap-4 mb-4">
            <div>
              <h2 className="text-lg font-semibold text-slate-900">Next 4 Moves</h2>
              <p className="text-xs text-slate-500 mt-0.5">
                {analytics.prioritiesDoneCount} of {analytics.totalPrioritiesCount} completed
              </p>
            </div>
          </div>

          <div className="divide-y divide-slate-100">
            {priorities.map((step) => (
              <div
                key={step.id}
                className="py-3.5 first:pt-1 last:pb-1 flex items-center justify-between gap-3"
              >
                <div className="flex items-center gap-3 min-w-0">
                  <button
                    type="button"
                    aria-label={`Mark "${step.title}" ${step.done ? 'incomplete' : 'done'}`}
                    onClick={() => onTogglePriority(step.id)}
                    className={`h-6 w-6 rounded-md border flex items-center justify-center shrink-0 transition-colors cursor-pointer ${
                      step.done
                        ? 'bg-emerald-600 border-emerald-600 text-white'
                        : 'border-slate-300 bg-white hover:border-amber-600 text-transparent'
                    }`}
                  >
                    <Check className="h-3.5 w-3.5" />
                  </button>
                  <div className="min-w-0">
                    <div
                      className={`text-sm font-medium truncate ${
                        step.done ? 'line-through text-slate-400' : 'text-slate-900'
                      }`}
                    >
                      {step.stepNumber}. {step.title}
                    </div>
                    <div className="text-xs text-slate-500">{step.shortTag}</div>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => onNavigate(step.targetView)}
                  className="px-3 py-1.5 text-xs font-medium text-slate-700 hover:text-amber-700 hover:bg-slate-50 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                >
                  Open
                </button>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* The 6 Core 30-Second Moments */}
      <section aria-label="Six core gameplay moments" className="space-y-4">
        <div className="flex items-end justify-between gap-4">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">6 Core Gameplay Moments</h2>
            <p className="text-xs text-slate-500 mt-0.5">
              Tap any moment to inspect what feels real today
            </p>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {CORE_MOMENTS.map((moment) => (
            <button
              key={moment.id}
              type="button"
              onClick={() => setSelectedMoment(moment)}
              className="text-left bg-white border border-slate-200 rounded-xl p-5 hover:border-amber-400 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-amber-600"
            >
              <div className="flex items-center justify-between gap-3">
                <span className="text-sm font-semibold text-slate-900">{moment.title}</span>
                <span className="font-mono text-xs font-semibold text-slate-700 tabular-nums">
                  {moment.readiness}%
                </span>
              </div>
              <div className="mt-2 h-1.5 w-full rounded-full bg-slate-100 overflow-hidden">
                <div
                  className={`h-full rounded-full ${
                    moment.readiness >= 65
                      ? 'bg-emerald-600'
                      : moment.readiness >= 25
                        ? 'bg-amber-500'
                        : 'bg-slate-400'
                  }`}
                  style={{ width: `${moment.readiness}%` }}
                />
              </div>
              <div className="mt-2.5 text-xs text-slate-500">{moment.shortState}</div>
            </button>
          ))}
        </div>
      </section>

      {/* Protected Qualities Strip */}
      <section aria-label="Protected game qualities" className="bg-white border border-slate-200 rounded-xl p-6">
        <div className="flex items-center justify-between gap-4 mb-4">
          <h2 className="text-base font-semibold text-slate-900">6 Protected Game Rules</h2>
          <span className="text-xs text-slate-500">Locked in v0.2</span>
        </div>
        <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-4">
          {PROTECTED_QUALITIES.map((item) => (
            <div key={item.id} className="space-y-1">
              <div className="text-sm font-medium text-slate-900">{item.title}</div>
              <div className="text-xs text-slate-500">{item.hint}</div>
            </div>
          ))}
        </div>
      </section>

      {/* Focused Detail Modal for Core Moments */}
      {selectedMoment && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="moment-modal-title"
          className="fixed inset-0 z-50 bg-slate-950/50 flex items-center justify-center p-4"
          onClick={() => setSelectedMoment(null)}
        >
          <div
            className="bg-white border border-slate-200 rounded-2xl max-w-md w-full p-6 space-y-4 shadow-xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <div className="text-xs text-amber-700 font-medium">
                  Core Moment · {selectedMoment.readiness}% Ready
                </div>
                <h3 id="moment-modal-title" className="text-xl font-semibold text-slate-900 mt-1">
                  {selectedMoment.title}
                </h3>
              </div>
              <button
                type="button"
                aria-label="Close moment details"
                onClick={() => setSelectedMoment(null)}
                className="p-1.5 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="text-sm leading-relaxed text-slate-600">{selectedMoment.detail}</p>
            <div className="flex justify-end pt-2">
              <button
                type="button"
                onClick={() => setSelectedMoment(null)}
                className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-sm font-medium whitespace-nowrap cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
