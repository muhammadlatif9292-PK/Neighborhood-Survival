import React, { useEffect, useMemo, useState } from 'react';
import {
  BookOpen,
  Compass,
  FolderCheck,
  LayoutDashboard,
  Layers,
} from 'lucide-react';
import { INITIAL_STUDIO_STATE } from './data/gameSeed';
import {
  computeStudioAnalytics,
  getDecisionAnswerLabel,
  isDecisionResolved,
  nextAssetStatus,
  nextSystemStatus,
} from './lib/analytics';
import {
  AssetRightsStatus,
  GameStudioState,
  NavSection,
  StoryBeatStatus,
  SystemStatus,
} from './types/game';
import { Act1PreviewView } from './components/Act1PreviewView';
import { AssetsView } from './components/AssetsView';
import { ExportModal } from './components/ExportModal';
import { OverviewView } from './components/OverviewView';
import { RoadmapView } from './components/RoadmapView';
import { StoryView } from './components/StoryView';
import { SystemsView } from './components/SystemsView';

const STORAGE_KEY = 'ns_game_studio_state_v3';

const NAV_ITEMS: Array<{
  id: NavSection;
  label: string;
  mobileLabel: string;
  pageTitle: string;
  icon: React.FC<{ className?: string }>;
}> = [
  { id: 'overview', label: 'Overview', mobileLabel: 'Overview', pageTitle: 'Overview & Analytics', icon: LayoutDashboard },
  { id: 'systems', label: 'Built & Left', mobileLabel: 'Built', pageTitle: 'Built vs Missing', icon: Layers },
  { id: 'story', label: 'Story Lab', mobileLabel: 'Story', pageTitle: 'Story & Decisions', icon: BookOpen },
  { id: 'assets', label: 'Assets & Voices', mobileLabel: 'Assets', pageTitle: 'Assets & Recordings', icon: FolderCheck },
  { id: 'roadmap', label: 'Roadmap', mobileLabel: 'Roadmap', pageTitle: 'Phases & Phone Budget', icon: Compass },
];

function loadInitialState(): GameStudioState {
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return INITIAL_STUDIO_STATE;
    const parsed = JSON.parse(raw) as Partial<GameStudioState>;
    if (!parsed || !Array.isArray(parsed.systems) || !Array.isArray(parsed.decisions)) {
      return INITIAL_STUDIO_STATE;
    }
    return {
      ...INITIAL_STUDIO_STATE,
      ...parsed,
    };
  } catch {
    return INITIAL_STUDIO_STATE;
  }
}

export function App() {
  const [state, setState] = useState<GameStudioState>(loadInitialState);
  const [activeNav, setActiveNav] = useState<NavSection>('overview');
  const [showExport, setShowExport] = useState(false);
  const [initialLaunch] = useState<{ open: boolean; autostart: boolean }>(() => {
    if (typeof window === 'undefined') return { open: false, autostart: false };
    const params = new URLSearchParams(window.location.search);
    const autostart = params.get('autostart') === '1';
    const open = autostart || params.get('play') === 'act1';
    return { open, autostart };
  });
  const [showAct1Preview, setShowAct1Preview] = useState(initialLaunch.open);

  useEffect(() => {
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // Ignore storage quota issues in private browsing
    }
  }, [state]);

  const analytics = useMemo(() => computeStudioAnalytics(state), [state]);

  const gameTitle = useMemo(() => {
    const titleDec = state.decisions.find((d) => d.id === 'dec-title');
    if (titleDec && isDecisionResolved(titleDec)) {
      return getDecisionAnswerLabel(titleDec);
    }
    return 'Neighborhood Survival';
  }, [state.decisions]);

  const activeNavMeta = NAV_ITEMS.find((item) => item.id === activeNav) ?? NAV_ITEMS[0];

  const handleTogglePriority = (id: string) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      priorities: prev.priorities.map((p) => (p.id === id ? { ...p, done: !p.done } : p)),
    }));
  };

  const handleCycleSystemStatus = (id: string) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      systems: prev.systems.map((sys) => {
        if (sys.id !== id) return sys;
        const next = nextSystemStatus(sys.status);
        return { ...sys, status: next.status, progress: next.progress };
      }),
    }));
  };

  const handleUpdateSystemStatus = (id: string, status: SystemStatus, progress: number) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      systems: prev.systems.map((sys) =>
        sys.id === id ? { ...sys, status, progress } : sys
      ),
    }));
  };

  const handleUpdateBeat = (id: string, status: StoryBeatStatus, ownerNote: string) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      storyBeats: prev.storyBeats.map((b) =>
        b.id === id ? { ...b, status, ownerNote } : b
      ),
    }));
  };

  const handleSaveDecision = (
    id: string,
    selectedOptionId: string | null,
    customAnswer: string
  ) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      decisions: prev.decisions.map((d) =>
        d.id === id ? { ...d, selectedOptionId, customAnswer } : d
      ),
    }));
  };

  const handleCycleAssetStatus = (id: string) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      assets: prev.assets.map((a) => {
        if (a.id !== id) return a;
        const next = nextAssetStatus(a.status);
        return { ...a, status: next, shareReady: next === 'cleared' };
      }),
    }));
  };

  const handleUpdateAssetStatus = (id: string, status: AssetRightsStatus) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      assets: prev.assets.map((a) =>
        a.id === id ? { ...a, status, shareReady: status === 'cleared' } : a
      ),
    }));
  };

  const handleAdjustConsent = (tierId: string, delta: number) => {
    setState((prev) => ({
      ...prev,
      lastUpdated: new Date().toISOString().slice(0, 10),
      kidTiers: prev.kidTiers.map((t) => {
        if (t.id !== tierId) return t;
        const nextVal = Math.max(0, Math.min(t.consentsTotal, t.consentsDone + delta));
        return { ...t, consentsDone: nextVal };
      }),
    }));
  };

  const handleResetAll = () => {
    setState(INITIAL_STUDIO_STATE);
    try {
      window.localStorage.removeItem(STORAGE_KEY);
    } catch {
      // Ignore storage error
    }
  };

  if (showAct1Preview) {
    return (
      <Act1PreviewView
        autostart={initialLaunch.autostart}
        onExitToStudio={() => setShowAct1Preview(false)}
      />
    );
  }

  return (
    <div className="min-h-screen bg-[#F8FAFC] text-[#0F172A] flex flex-col">
      {/* Strict 3-Zone Top Navigation Bar */}
      <header className="sticky top-0 z-30 bg-white/95 backdrop-blur-xs border-b border-slate-200">
        <div className="max-w-[1380px] mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-8">
          {/* Zone 1: Single text element Brand Wordmark */}
          <button
            type="button"
            onClick={() => setActiveNav('overview')}
            className="font-display text-lg font-bold tracking-tight text-slate-900 whitespace-nowrap shrink-0 cursor-pointer"
          >
            {gameTitle}
          </button>

          {/* Zone 2: 5 Concise Single-Line Navigation Links */}
          <nav
            aria-label="Primary studio navigation"
            className="hidden md:flex items-center gap-6"
          >
            {NAV_ITEMS.map((item) => {
              const isActive = activeNav === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => setActiveNav(item.id)}
                  aria-current={isActive ? 'page' : undefined}
                  className={`py-2 text-sm whitespace-nowrap shrink-0 border-b-2 cursor-pointer ${
                    isActive
                      ? 'font-semibold text-slate-900 border-amber-600'
                      : 'font-medium text-slate-500 border-transparent hover:text-slate-900'
                  }`}
                >
                  {item.label}
                </button>
              );
            })}
          </nav>

          {/* Zone 3: 1 Primary Action */}
          <div className="flex items-center shrink-0">
            <button
              type="button"
              onClick={() => setShowExport(true)}
              className="px-4 py-2 rounded-lg bg-slate-900 hover:bg-slate-800 text-white text-xs font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Export Plan
            </button>
          </div>
        </div>

        {/* Mobile Compact Navigation (All 5 views visible with zero clipping at 390px) */}
        <nav
          aria-label="Mobile studio navigation"
          className="grid grid-cols-5 md:hidden gap-1 px-2 pb-2 border-t border-slate-100 pt-1.5"
        >
          {NAV_ITEMS.map((item) => {
            const isActive = activeNav === item.id;
            const Icon = item.icon;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => setActiveNav(item.id)}
                aria-current={isActive ? 'page' : undefined}
                className={`flex items-center justify-center gap-1 py-1.5 px-1 rounded-lg text-[11px] font-medium whitespace-nowrap transition-colors cursor-pointer ${
                  isActive
                    ? 'bg-slate-900 text-white'
                    : 'text-slate-600 hover:bg-slate-100'
                }`}
              >
                <Icon className="h-3.5 w-3.5 shrink-0 hidden min-[370px]:block" />
                <span>{item.mobileLabel}</span>
              </button>
            );
          })}
        </nav>
      </header>

      {/* Main Content Container */}
      <main className="flex-1 max-w-[1380px] w-full mx-auto px-4 sm:px-6 py-7 sm:py-8">
        {activeNav !== 'overview' && (
          <div className="mb-6 flex flex-wrap items-baseline justify-between gap-2">
            <h1 className="text-2xl sm:text-3xl font-semibold tracking-tight text-slate-900">
              {activeNavMeta.pageTitle}
            </h1>
            <span className="text-xs text-slate-500">
              Separate Companion Preview · Godot Code Untouched
            </span>
          </div>
        )}

        {activeNav === 'overview' && (
          <OverviewView
            analytics={analytics}
            gameTitle={gameTitle}
            priorities={state.priorities}
            onTogglePriority={handleTogglePriority}
            onNavigate={setActiveNav}
            onPlayAct1={() => setShowAct1Preview(true)}
          />
        )}

        {activeNav === 'systems' && (
          <SystemsView
            systems={state.systems}
            onCycleStatus={handleCycleSystemStatus}
            onUpdateStatus={handleUpdateSystemStatus}
          />
        )}

        {activeNav === 'story' && (
          <StoryView
            storyBeats={state.storyBeats}
            decisions={state.decisions}
            onUpdateBeat={handleUpdateBeat}
            onSaveDecision={handleSaveDecision}
          />
        )}

        {activeNav === 'assets' && (
          <AssetsView
            assets={state.assets}
            kidTiers={state.kidTiers}
            onCycleAssetStatus={handleCycleAssetStatus}
            onUpdateAssetStatus={handleUpdateAssetStatus}
            onAdjustConsent={handleAdjustConsent}
          />
        )}

        {activeNav === 'roadmap' && <RoadmapView />}
      </main>

      {/* Quiet Clean Footer */}
      <footer className="border-t border-slate-200/80 bg-white mt-12">
        <div className="max-w-[1380px] mx-auto px-4 sm:px-6 py-4 flex flex-wrap items-center justify-between gap-3 text-xs text-slate-500">
          <span>{gameTitle} · Companion Studio</span>
          <span>Changes save automatically in your browser</span>
        </div>
      </footer>

      {showExport && (
        <ExportModal
          state={state}
          onClose={() => setShowExport(false)}
          onResetAll={handleResetAll}
        />
      )}
    </div>
  );
}

export default App;
