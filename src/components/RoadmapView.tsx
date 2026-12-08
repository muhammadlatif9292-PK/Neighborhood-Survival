import React, { useState } from 'react';
import { Check, ChevronRight, X } from 'lucide-react';
import {
  PHONE_TARGET_SPECS,
  ROADMAP_PHASES,
  TOP_RISKS,
  WORKFLOW_ROLES,
} from '../data/gameSeed';
import { RiskItem, WorkflowRole } from '../types/game';

export const RoadmapView: React.FC = () => {
  const [activeRisk, setActiveRisk] = useState<RiskItem | null>(null);
  const [activeRole, setActiveRole] = useState<WorkflowRole | null>(null);

  return (
    <div className="space-y-8">
      {/* New AI Studio + Claude + GitHub Workflow */}
      <section
        aria-label="Active team and AI Studio workflow"
        className="bg-white border border-slate-200 rounded-xl p-6 space-y-5"
      >
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <h2 className="text-xl font-semibold text-slate-900">How We Build Now</h2>
            <p className="text-xs text-slate-500 mt-1">
              AI Studio Neon + Claude Preflight + Cheap GitHub CI · Tap any role for rules
            </p>
          </div>
          <div className="text-xs font-medium text-amber-700">
            Next: 1-file check → TASK_004 (D1 · D2 · D3)
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-3">
          {WORKFLOW_ROLES.map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => setActiveRole(item)}
              className="text-left rounded-xl border border-slate-200 hover:border-amber-500 bg-white p-4 flex flex-col justify-between gap-3 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-amber-600"
            >
              <div className="space-y-1.5">
                <div className="flex items-center justify-between gap-2 text-xs">
                  <span className="font-mono font-semibold text-slate-400">0{item.step}</span>
                  <ChevronRight className="h-3.5 w-3.5 text-slate-400" />
                </div>
                <div className="text-sm font-semibold text-slate-900">{item.role}</div>
              </div>
              <div className="text-xs text-slate-500">{item.shortJob}</div>
            </button>
          ))}
        </div>
      </section>

      {/* 10-Phase Production Roadmap */}
      <section aria-label="Ten-phase game roadmap" className="bg-white border border-slate-200 rounded-xl p-6 space-y-5">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <h2 className="text-xl font-semibold text-slate-900">10-Phase Game Roadmap</h2>
            <p className="text-xs text-slate-500 mt-1">
              From laptop check to family release · Currently at Phase 3
            </p>
          </div>
          <div className="text-xs font-mono text-slate-600 tabular-nums">
            3 done · 1 active · 6 ahead
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
          {ROADMAP_PHASES.map((item) => (
            <div
              key={item.phase}
              className={`rounded-xl border p-4 flex items-start justify-between gap-4 ${
                item.state === 'active'
                  ? 'border-amber-500 bg-amber-50/40'
                  : 'border-slate-200 bg-white'
              }`}
            >
              <div className="flex items-start gap-3 min-w-0">
                <div
                  className={`h-7 w-7 rounded-lg font-mono text-xs font-semibold flex items-center justify-center shrink-0 ${
                    item.state === 'done'
                      ? 'bg-emerald-600 text-white'
                      : item.state === 'active'
                        ? 'bg-amber-600 text-white'
                        : 'bg-slate-100 text-slate-600'
                  }`}
                >
                  {item.state === 'done' ? <Check className="h-3.5 w-3.5" /> : item.phase}
                </div>
                <div className="min-w-0">
                  <div className="text-sm font-semibold text-slate-900">
                    Phase {item.phase}: {item.title}
                  </div>
                  <div className="text-xs text-slate-500 mt-0.5">{item.exitGoal}</div>
                </div>
              </div>

              <span
                className={`text-xs font-medium shrink-0 ${
                  item.state === 'done'
                    ? 'text-emerald-700'
                    : item.state === 'active'
                      ? 'text-amber-700'
                      : 'text-slate-400'
                }`}
              >
                {item.state === 'done' ? 'Done' : item.state === 'active' ? 'Now' : 'Next'}
              </span>
            </div>
          ))}
        </div>
      </section>

      {/* Phone Budget & Risks Split */}
      <section className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-stretch">
        <div className="lg:col-span-5 bg-white border border-slate-200 rounded-xl p-6 space-y-5">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">Phone Performance Floor</h2>
            <p className="text-xs text-slate-500 mt-0.5">
              Everything must run smoothly on your phone first
            </p>
          </div>

          <div className="divide-y divide-slate-100">
            {PHONE_TARGET_SPECS.map((spec) => (
              <div
                key={spec.label}
                className="py-3 first:pt-0 last:pb-0 flex items-center justify-between gap-4 text-sm"
              >
                <span className="text-slate-500">{spec.label}</span>
                <span className="font-mono text-xs font-medium text-slate-900 tabular-nums text-right">
                  {spec.value}
                </span>
              </div>
            ))}
          </div>
        </div>

        <div className="lg:col-span-7 bg-white border border-slate-200 rounded-xl p-6 space-y-5">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">Biggest Risks to Watch</h2>
            <p className="text-xs text-slate-500 mt-0.5">
              Tap any risk to see how we handle it
            </p>
          </div>

          <div className="divide-y divide-slate-100">
            {TOP_RISKS.map((risk) => (
              <button
                key={risk.id}
                type="button"
                onClick={() => setActiveRisk(risk)}
                className="w-full py-3.5 first:pt-0 last:pb-0 flex items-center justify-between gap-4 text-left hover:bg-slate-50/70 rounded-lg px-2 -mx-2 transition-colors cursor-pointer"
              >
                <div className="min-w-0">
                  <div className="text-sm font-semibold text-slate-900 truncate">{risk.title}</div>
                  <div className="text-xs text-slate-500 mt-0.5">{risk.shortAction}</div>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <span
                    className={`text-xs font-medium ${
                      risk.severity === 'High'
                        ? 'text-rose-700'
                        : risk.severity === 'Medium'
                          ? 'text-amber-700'
                          : 'text-slate-500'
                    }`}
                  >
                    {risk.severity}
                  </span>
                  <ChevronRight className="h-4 w-4 text-slate-400" />
                </div>
              </button>
            ))}
          </div>
        </div>
      </section>

      {/* Workflow Role Guardrail Modal */}
      {activeRole && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="role-modal-title"
          className="fixed inset-0 z-50 bg-slate-950/50 flex items-center justify-center p-4"
          onClick={() => setActiveRole(null)}
        >
          <div
            className="bg-white border border-slate-200 rounded-2xl max-w-md w-full p-6 space-y-4 shadow-xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <div className="text-xs font-medium text-amber-700">
                  Workflow Step {activeRole.step} of 5
                </div>
                <h3 id="role-modal-title" className="text-xl font-semibold text-slate-900 mt-1">
                  {activeRole.role}
                </h3>
              </div>
              <button
                type="button"
                aria-label="Close role details"
                onClick={() => setActiveRole(null)}
                className="p-1.5 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <div className="text-sm font-medium text-slate-900">{activeRole.shortJob}</div>
            <p className="text-sm text-slate-600 leading-relaxed">{activeRole.guardrail}</p>
            <div className="flex justify-end pt-1">
              <button
                type="button"
                onClick={() => setActiveRole(null)}
                className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-sm font-medium whitespace-nowrap cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Risk Detail Modal */}
      {activeRisk && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="risk-modal-title"
          className="fixed inset-0 z-50 bg-slate-950/50 flex items-center justify-center p-4"
          onClick={() => setActiveRisk(null)}
        >
          <div
            className="bg-white border border-slate-200 rounded-2xl max-w-md w-full p-6 space-y-4 shadow-xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <div className="text-xs font-medium text-rose-700">
                  {activeRisk.severity} Priority Risk
                </div>
                <h3 id="risk-modal-title" className="text-xl font-semibold text-slate-900 mt-1">
                  {activeRisk.title}
                </h3>
              </div>
              <button
                type="button"
                aria-label="Close risk detail"
                onClick={() => setActiveRisk(null)}
                className="p-1.5 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="text-sm text-slate-600 leading-relaxed">{activeRisk.detail}</p>
            <div className="p-3.5 rounded-xl bg-slate-50 border border-slate-200/80 text-xs text-slate-800 font-medium">
              Next Step: {activeRisk.shortAction}
            </div>
            <div className="flex justify-end pt-1">
              <button
                type="button"
                onClick={() => setActiveRisk(null)}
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
