import React, { useMemo, useState } from 'react';
import { Check, ChevronRight, User, X } from 'lucide-react';
import { HERO_PROFILE, OPENING_SEQUENCE_BEATS } from '../data/gameSeed';
import { getDecisionAnswerLabel, isDecisionResolved } from '../lib/analytics';
import { OpenDecision, OpeningBeat, StoryBeat, StoryBeatStatus } from '../types/game';

interface StoryViewProps {
  storyBeats: StoryBeat[];
  decisions: OpenDecision[];
  onUpdateBeat: (id: string, status: StoryBeatStatus, ownerNote: string) => void;
  onSaveDecision: (id: string, selectedOptionId: string | null, customAnswer: string) => void;
}

const TONE_BAR: Record<StoryBeat['accentTone'], string> = {
  dawn: 'bg-indigo-600',
  morning: 'bg-slate-600',
  noon: 'bg-amber-500',
  afternoon: 'bg-orange-500',
  dusk: 'bg-rose-700',
  night: 'bg-slate-900',
  gold: 'bg-emerald-600',
};

const OPENING_TONE_CLASS: Record<OpeningBeat['stateTone'], string> = {
  built: 'text-emerald-700',
  partial: 'text-amber-700',
  new: 'text-slate-500',
};

export const StoryView: React.FC<StoryViewProps> = ({
  storyBeats,
  decisions,
  onUpdateBeat,
  onSaveDecision,
}) => {
  const [arcMode, setArcMode] = useState<'opening' | 'day'>('opening');
  const [decisionFilter, setDecisionFilter] = useState<'all' | 'open' | 'decided'>('all');

  const [showHeroSheet, setShowHeroSheet] = useState(false);
  const [activeOpeningBeat, setActiveOpeningBeat] = useState<OpeningBeat | null>(null);

  const [activeBeatId, setActiveBeatId] = useState<string | null>(null);
  const [beatNoteDraft, setBeatNoteDraft] = useState('');

  const [activeDecisionId, setActiveDecisionId] = useState<string | null>(null);
  const [draftOptionId, setDraftOptionId] = useState<string | null>(null);
  const [draftCustom, setDraftCustom] = useState('');

  const activeBeat = useMemo(
    () => storyBeats.find((b) => b.id === activeBeatId) ?? null,
    [storyBeats, activeBeatId]
  );

  const activeDecision = useMemo(
    () => decisions.find((d) => d.id === activeDecisionId) ?? null,
    [decisions, activeDecisionId]
  );

  const openCount = decisions.filter((d) => !isDecisionResolved(d)).length;
  const decidedCount = decisions.length - openCount;

  const filteredDecisions = useMemo(() => {
    return decisions.filter((d) => {
      const resolved = isDecisionResolved(d);
      if (decisionFilter === 'open') return !resolved;
      if (decisionFilter === 'decided') return resolved;
      return true;
    });
  }, [decisions, decisionFilter]);

  const openBeatDrawer = (beat: StoryBeat) => {
    setActiveBeatId(beat.id);
    setBeatNoteDraft(beat.ownerNote);
  };

  const openDecisionModal = (dec: OpenDecision) => {
    setActiveDecisionId(dec.id);
    setDraftOptionId(dec.selectedOptionId);
    setDraftCustom(dec.customAnswer);
  };

  const handleSaveDecision = () => {
    if (!activeDecision) return;
    onSaveDecision(activeDecision.id, draftOptionId, draftCustom.trim());
    setActiveDecisionId(null);
  };

  const handleClearDecision = () => {
    if (!activeDecision) return;
    onSaveDecision(activeDecision.id, null, '');
    setDraftOptionId(null);
    setDraftCustom('');
    setActiveDecisionId(null);
  };

  return (
    <div className="space-y-10">
      {/* Compact Hero & Dream-World Identity Strip */}
      <section
        aria-label="Hero profile summary"
        className="bg-white border border-slate-200 rounded-xl p-5 flex flex-col lg:flex-row lg:items-center justify-between gap-5"
      >
        <div className="flex items-start gap-4 min-w-0">
          <div className="h-11 w-11 rounded-xl bg-slate-900 text-amber-400 flex items-center justify-center shrink-0">
            <User className="h-5 w-5" />
          </div>
          <div className="space-y-1 min-w-0">
            <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs">
              <span className="font-medium text-emerald-700">Hero Locked</span>
              <span aria-hidden="true" className="text-slate-300">·</span>
              <span className="text-slate-500">{HERO_PROFILE.age}</span>
              <span aria-hidden="true" className="text-slate-300">·</span>
              <span className="text-slate-500">{HERO_PROFILE.build}</span>
            </div>
            <h2 className="text-lg font-semibold text-slate-900">
              {HERO_PROFILE.name} — Real Room in American/Euro Dream City
            </h2>
            <div className="text-xs text-slate-500">
              Called: {HERO_PROFILE.nicknames.join(' · ')}
            </div>
          </div>
        </div>

        <button
          type="button"
          onClick={() => setShowHeroSheet(true)}
          className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-xs font-medium whitespace-nowrap shrink-0 self-start lg:self-center cursor-pointer"
        >
          Hero Sheet
        </button>
      </section>

      {/* Section 1: Opening Sequence (10 Beats) OR One-Day 5-Prayer Story Arc */}
      <section aria-label="Story sequence timeline" className="space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4">
          <div>
            <h2 className="text-xl font-semibold text-slate-900">
              {arcMode === 'opening' ? 'Merged Opening Sequence' : 'One-Day Story Arc'}
            </h2>
            <p className="text-xs text-slate-500 mt-1">
              {arcMode === 'opening'
                ? '10 connected beats · Bedroom → Fight → ESCAPE → Oil → Steel Pipe'
                : 'Fajr to next Fajr · Tap any chapter to review or add notes'}
            </p>
          </div>

          <div className="flex items-center gap-1 p-1 bg-slate-100 rounded-lg w-fit">
            <button
              type="button"
              onClick={() => setArcMode('opening')}
              className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                arcMode === 'opening'
                  ? 'bg-white text-slate-900 shadow-xs'
                  : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              Opening (10)
            </button>
            <button
              type="button"
              onClick={() => setArcMode('day')}
              className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                arcMode === 'day'
                  ? 'bg-white text-slate-900 shadow-xs'
                  : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              5-Prayer Day (7)
            </button>
          </div>
        </div>

        {arcMode === 'opening' ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5 gap-3.5">
            {OPENING_SEQUENCE_BEATS.map((beat) => (
              <button
                key={beat.step}
                type="button"
                onClick={() => setActiveOpeningBeat(beat)}
                className="text-left bg-white border border-slate-200 rounded-xl p-4 hover:border-amber-500 transition-colors cursor-pointer flex flex-col justify-between gap-3.5 focus-visible:outline-2 focus-visible:outline-amber-600"
              >
                <div className="space-y-2">
                  <div className="flex items-center justify-between gap-2 text-xs">
                    <span className="font-mono font-semibold text-slate-400 tabular-nums">
                      {String(beat.step).padStart(2, '0')}
                    </span>
                    <span className={`font-medium ${OPENING_TONE_CLASS[beat.stateTone]}`}>
                      {beat.stateLabel}
                    </span>
                  </div>
                  <h3 className="text-sm font-semibold text-slate-900 leading-snug">
                    {beat.title}
                  </h3>
                </div>
                <div className="flex items-center justify-between pt-2.5 border-t border-slate-100 text-xs">
                  <span className="text-slate-500 truncate">{beat.playerLearns}</span>
                  <ChevronRight className="h-3.5 w-3.5 text-amber-700 shrink-0" />
                </div>
              </button>
            ))}
          </div>
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
            {storyBeats.map((beat) => (
              <button
                key={beat.id}
                type="button"
                onClick={() => openBeatDrawer(beat)}
                className="text-left bg-white border border-slate-200 rounded-xl overflow-hidden hover:border-amber-500 transition-colors cursor-pointer flex flex-col justify-between focus-visible:outline-2 focus-visible:outline-amber-600"
              >
                <div className={`h-1.5 w-full ${TONE_BAR[beat.accentTone]}`} />
                <div className="p-5 flex-1 flex flex-col justify-between gap-4">
                  <div className="space-y-2">
                    <div className="flex items-center justify-between gap-2 text-xs">
                      <span className="font-medium text-slate-500">{beat.period}</span>
                      <span
                        className={`font-medium ${
                          beat.status === 'decided' ? 'text-emerald-700' : 'text-amber-700'
                        }`}
                      >
                        {beat.status === 'decided' ? 'Decided' : 'Planned'}
                      </span>
                    </div>
                    <h3 className="text-base font-semibold text-slate-900">{beat.shortTitle}</h3>
                  </div>

                  <div className="flex items-center justify-between pt-3 border-t border-slate-100 text-xs">
                    <span className="text-slate-500">{beat.mood}</span>
                    <span className="text-amber-700 font-medium inline-flex items-center gap-0.5">
                      {beat.ownerNote.trim() ? 'Note saved' : 'Inspect'}
                      <ChevronRight className="h-3.5 w-3.5" />
                    </span>
                  </div>
                </div>
              </button>
            ))}
          </div>
        )}
      </section>

      {/* Section 2: Interactive Story Decision Lab */}
      <section aria-label="Open story decisions planner" className="space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <h2 className="text-xl font-semibold text-slate-900">Story Decisions Lab</h2>
            <p className="text-xs text-slate-500 mt-1">
              {decidedCount} locked · {openCount} still open · Saves automatically
            </p>
          </div>

          <div className="flex items-center gap-1 p-1 bg-slate-100 rounded-lg w-fit">
            {(
              [
                { key: 'all', label: `All (${decisions.length})` },
                { key: 'open', label: `Open (${openCount})` },
                { key: 'decided', label: `Decided (${decidedCount})` },
              ] as const
            ).map((tab) => (
              <button
                key={tab.key}
                type="button"
                onClick={() => setDecisionFilter(tab.key)}
                className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                  decisionFilter === tab.key
                    ? 'bg-white text-slate-900 shadow-xs'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                {tab.label}
              </button>
            ))}
          </div>
        </div>

        {filteredDecisions.length === 0 ? (
          <div className="bg-white border border-slate-200 rounded-xl p-10 text-center space-y-3">
            <div className="text-sm font-semibold text-slate-900">
              {decisionFilter === 'open' ? 'All story questions are decided!' : 'No decided questions yet'}
            </div>
            <button
              type="button"
              onClick={() => setDecisionFilter('all')}
              className="px-4 py-2 text-xs font-medium bg-slate-900 text-white rounded-lg hover:bg-slate-800 cursor-pointer"
            >
              Show All
            </button>
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            {filteredDecisions.map((dec) => {
              const resolved = isDecisionResolved(dec);
              const answerLabel = getDecisionAnswerLabel(dec);
              return (
                <div
                  key={dec.id}
                  className="bg-white border border-slate-200 rounded-xl p-5 flex flex-col justify-between gap-4 hover:border-slate-300 transition-colors"
                >
                  <div className="space-y-2">
                    <div className="flex items-center justify-between gap-2 text-xs">
                      <span className="text-slate-500">
                        {dec.code} · {dec.category}
                      </span>
                      <span
                        className={`font-medium ${
                          resolved
                            ? 'text-emerald-700'
                            : dec.parkedForLater
                              ? 'text-slate-500'
                              : 'text-rose-700'
                        }`}
                      >
                        {resolved ? 'Decided' : dec.parkedForLater ? 'Parked' : 'Open'}
                      </span>
                    </div>

                    <h3 className="text-base font-semibold text-slate-900">{dec.title}</h3>

                    <div
                      className={`text-xs truncate ${
                        resolved ? 'text-slate-800 font-medium' : 'text-slate-400'
                      }`}
                    >
                      {dec.parkedForLater && !resolved ? 'Saved for later' : answerLabel}
                    </div>
                  </div>

                  <div className="flex items-center justify-between pt-3 border-t border-slate-100">
                    <span className="text-xs text-slate-500">
                      {dec.options.length} {dec.options.length === 1 ? 'option' : 'ideas ready'}
                    </span>
                    <button
                      type="button"
                      onClick={() => openDecisionModal(dec)}
                      className={`px-3.5 py-1.5 rounded-lg text-xs font-medium whitespace-nowrap transition-colors cursor-pointer ${
                        resolved
                          ? 'bg-slate-100 hover:bg-slate-200 text-slate-800'
                          : dec.parkedForLater
                            ? 'bg-slate-100 hover:bg-slate-200 text-slate-700'
                            : 'bg-amber-600 hover:bg-amber-500 text-white'
                      }`}
                    >
                      {resolved ? 'Edit Choice' : dec.parkedForLater ? 'Explore' : 'Decide'}
                    </button>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </section>

      {/* Hero Profile Slide-Over Drawer */}
      {showHeroSheet && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="hero-drawer-title"
          className="fixed inset-0 z-50 bg-slate-950/45 flex justify-end"
          onClick={() => setShowHeroSheet(false)}
        >
          <div
            className="bg-white w-full max-w-md h-full overflow-y-auto p-6 flex flex-col justify-between border-l border-slate-200 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="space-y-6">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <div className="text-xs text-emerald-700 font-medium">Protagonist Sheet</div>
                  <h3 id="hero-drawer-title" className="text-xl font-semibold text-slate-900 mt-1">
                    {HERO_PROFILE.fullName}
                  </h3>
                  <div className="text-xs text-slate-500 mt-0.5">
                    {HERO_PROFILE.age} · {HERO_PROFILE.build}
                  </div>
                </div>
                <button
                  type="button"
                  aria-label="Close hero sheet"
                  onClick={() => setShowHeroSheet(false)}
                  className="p-2 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>

              <div className="divide-y divide-slate-100 text-sm">
                <div className="py-3 first:pt-0">
                  <div className="text-xs text-slate-500">Appearance</div>
                  <div className="text-slate-900 mt-0.5">{HERO_PROFILE.appearance}</div>
                </div>
                <div className="py-3">
                  <div className="text-xs text-slate-500">Life & Curiosity</div>
                  <div className="text-slate-900 mt-0.5">{HERO_PROFILE.lifeRole}</div>
                </div>
                <div className="py-3">
                  <div className="text-xs text-slate-500">Family Workshop</div>
                  <div className="text-slate-900 mt-0.5">{HERO_PROFILE.familyBackground}</div>
                </div>
                <div className="py-3">
                  <div className="text-xs text-slate-500">Forms of Address (Used Naturally)</div>
                  <div className="text-slate-900 mt-0.5">{HERO_PROFILE.nicknames.join(' · ')}</div>
                </div>
                <div className="py-3">
                  <div className="text-xs text-slate-500">Dream-World Rule</div>
                  <p className="text-slate-700 mt-1 leading-relaxed">{HERO_PROFILE.worldLogic}</p>
                </div>
              </div>

              <div className="space-y-2">
                <div className="text-xs font-semibold text-slate-700">How It Shapes Gameplay</div>
                <ul className="space-y-2 text-sm text-slate-700">
                  {HERO_PROFILE.strengths.map((item, idx) => (
                    <li key={idx} className="leading-relaxed">
                      • {item}
                    </li>
                  ))}
                </ul>
              </div>
            </div>

            <div className="pt-6 border-t border-slate-100 flex justify-end">
              <button
                type="button"
                onClick={() => setShowHeroSheet(false)}
                className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-sm font-medium whitespace-nowrap cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Opening Beat Detail Modal */}
      {activeOpeningBeat && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="opening-beat-title"
          className="fixed inset-0 z-50 bg-slate-950/50 flex items-center justify-center p-4"
          onClick={() => setActiveOpeningBeat(null)}
        >
          <div
            className="bg-white border border-slate-200 rounded-2xl max-w-md w-full p-6 space-y-4 shadow-xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <div className="text-xs text-amber-700 font-medium">
                  Opening Beat {activeOpeningBeat.step} of 10 · {activeOpeningBeat.stateLabel}
                </div>
                <h3 id="opening-beat-title" className="text-xl font-semibold text-slate-900 mt-1">
                  {activeOpeningBeat.title}
                </h3>
              </div>
              <button
                type="button"
                aria-label="Close opening beat detail"
                onClick={() => setActiveOpeningBeat(null)}
                className="p-1.5 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <div className="text-xs font-medium text-slate-500">
              Player Learns: <span className="text-slate-900">{activeOpeningBeat.playerLearns}</span>
            </div>
            <p className="text-sm text-slate-600 leading-relaxed">{activeOpeningBeat.detail}</p>
            <div className="flex justify-end pt-2">
              <button
                type="button"
                onClick={() => setActiveOpeningBeat(null)}
                className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-sm font-medium whitespace-nowrap cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Story Act Slide-Over Drawer */}
      {activeBeat && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="beat-drawer-title"
          className="fixed inset-0 z-50 bg-slate-950/45 flex justify-end"
          onClick={() => setActiveBeatId(null)}
        >
          <div
            className="bg-white w-full max-w-md h-full overflow-y-auto p-6 flex flex-col justify-between border-l border-slate-200 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="space-y-6">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <div className="text-xs text-slate-500">
                    {activeBeat.period} · {activeBeat.mood}
                  </div>
                  <h3 id="beat-drawer-title" className="text-xl font-semibold text-slate-900 mt-1">
                    {activeBeat.shortTitle}
                  </h3>
                </div>
                <button
                  type="button"
                  aria-label="Close chapter details"
                  onClick={() => setActiveBeatId(null)}
                  className="p-2 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>

              <div className="space-y-2">
                <div className="text-xs font-medium text-slate-500">Chapter Status</div>
                <div className="grid grid-cols-2 gap-2">
                  {(['planned', 'decided'] as const).map((status) => (
                    <button
                      key={status}
                      type="button"
                      onClick={() => onUpdateBeat(activeBeat.id, status, beatNoteDraft)}
                      className={`py-2 px-3 rounded-lg text-xs font-medium border transition-colors cursor-pointer ${
                        activeBeat.status === status
                          ? 'bg-slate-900 text-white border-slate-900'
                          : 'bg-white text-slate-700 border-slate-200 hover:border-slate-300'
                      }`}
                    >
                      {status === 'decided' ? 'Decided' : 'Planned'}
                    </button>
                  ))}
                </div>
              </div>

              <div className="space-y-2">
                <div className="text-xs font-medium text-slate-500">Key Places</div>
                <div className="text-sm text-slate-800">{activeBeat.locations.join(' · ')}</div>
              </div>

              <div className="space-y-2.5">
                <div className="text-xs font-medium text-slate-500">What Happens Here</div>
                <ul className="space-y-2 text-sm text-slate-700">
                  {activeBeat.summaryPoints.map((pt, idx) => (
                    <li key={idx} className="leading-relaxed">
                      • {pt}
                    </li>
                  ))}
                </ul>
              </div>

              <div className="space-y-2">
                <label htmlFor="beat-note" className="block text-xs font-medium text-slate-700">
                  Your Story Idea / Note
                </label>
                <textarea
                  id="beat-note"
                  rows={4}
                  value={beatNoteDraft}
                  onChange={(e) => setBeatNoteDraft(e.target.value)}
                  placeholder="Write any scene twist, kid moment, or clue you want here..."
                  className="w-full rounded-lg border border-slate-200 px-3 py-2.5 text-sm text-slate-900 placeholder:text-slate-400 focus:outline-none focus:border-amber-600"
                />
              </div>
            </div>

            <div className="pt-6 border-t border-slate-100 flex items-center justify-end gap-3">
              <button
                type="button"
                onClick={() => setActiveBeatId(null)}
                className="px-4 py-2 rounded-lg text-sm font-medium text-slate-600 hover:text-slate-900 cursor-pointer"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={() => {
                  onUpdateBeat(activeBeat.id, activeBeat.status, beatNoteDraft.trim());
                  setActiveBeatId(null);
                }}
                className="px-4 py-2 rounded-lg bg-amber-600 hover:bg-amber-500 text-white text-sm font-medium whitespace-nowrap cursor-pointer"
              >
                Save Note
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Decision Picker Modal */}
      {activeDecision && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="decision-modal-title"
          className="fixed inset-0 z-50 bg-slate-950/50 flex items-center justify-center p-4"
          onClick={() => setActiveDecisionId(null)}
        >
          <div
            className="bg-white border border-slate-200 rounded-2xl max-w-2xl w-full max-h-[90vh] overflow-y-auto p-6 space-y-6 shadow-2xl"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                <div className="text-xs text-amber-700 font-medium">
                  {activeDecision.code} · {activeDecision.category}
                </div>
                <h3
                  id="decision-modal-title"
                  className="text-xl font-semibold text-slate-900 mt-1"
                >
                  {activeDecision.title}
                </h3>
                <p className="text-sm text-slate-600 mt-1.5 leading-relaxed">
                  {activeDecision.prompt}
                </p>
              </div>
              <button
                type="button"
                aria-label="Close decision modal"
                onClick={() => setActiveDecisionId(null)}
                className="p-2 rounded-lg text-slate-500 hover:text-slate-900 hover:bg-slate-100 cursor-pointer"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            {/* Curated Options */}
            <div className="space-y-3">
              {activeDecision.options.map((opt) => {
                const isSelected = draftOptionId === opt.id && draftCustom.trim() === '';
                return (
                  <button
                    key={opt.id}
                    type="button"
                    onClick={() => {
                      setDraftOptionId(opt.id);
                      setDraftCustom('');
                    }}
                    className={`w-full text-left rounded-xl border p-4 transition-colors cursor-pointer ${
                      isSelected
                        ? 'border-amber-600 bg-amber-50/50'
                        : 'border-slate-200 hover:border-slate-300 bg-white'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-3">
                      <span className="text-sm font-semibold text-slate-900">{opt.label}</span>
                      <span
                        className={`h-5 w-5 rounded-full border flex items-center justify-center shrink-0 ${
                          isSelected
                            ? 'bg-amber-600 border-amber-600 text-white'
                            : 'border-slate-300 text-transparent'
                        }`}
                      >
                        <Check className="h-3 w-3" />
                      </span>
                    </div>
                    <div className="text-xs font-medium text-amber-800 mt-1">
                      {opt.shortPreview}
                    </div>
                    <p className="text-xs text-slate-600 mt-1.5 leading-relaxed">{opt.details}</p>
                  </button>
                );
              })}
            </div>

            {/* Write Your Own Answer */}
            <div className="space-y-2 pt-2 border-t border-slate-100">
              <label
                htmlFor="custom-decision-input"
                className="block text-xs font-medium text-slate-700"
              >
                Or Write Your Own Decision
              </label>
              <input
                id="custom-decision-input"
                type="text"
                value={draftCustom}
                onChange={(e) => {
                  setDraftCustom(e.target.value);
                  if (e.target.value.trim()) setDraftOptionId(null);
                }}
                placeholder="Type your own idea here..."
                className="w-full rounded-lg border border-slate-200 px-3.5 py-2.5 text-sm text-slate-900 placeholder:text-slate-400 focus:outline-none focus:border-amber-600"
              />
            </div>

            <div className="flex flex-wrap items-center justify-between gap-3 pt-2 border-t border-slate-100">
              <button
                type="button"
                onClick={handleClearDecision}
                className="px-3 py-2 rounded-lg text-xs font-medium text-slate-500 hover:text-rose-700 cursor-pointer"
              >
                Reset to Open
              </button>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setActiveDecisionId(null)}
                  className="px-4 py-2 rounded-lg text-sm font-medium text-slate-600 hover:text-slate-900 cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="button"
                  onClick={handleSaveDecision}
                  disabled={!draftOptionId && draftCustom.trim().length === 0}
                  className="px-5 py-2 rounded-lg bg-amber-600 hover:bg-amber-500 disabled:bg-slate-200 disabled:text-slate-400 text-white text-sm font-medium whitespace-nowrap transition-colors cursor-pointer disabled:cursor-not-allowed"
                >
                  Save Choice
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
