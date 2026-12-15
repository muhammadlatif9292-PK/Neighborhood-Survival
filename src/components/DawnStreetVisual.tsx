import React from 'react';
import { Play } from 'lucide-react';

interface DawnStreetVisualProps {
  completionPct: number;
  builtCount: number;
  totalSystems: number;
  openQuestionsCount: number;
  gameTitle: string;
  onPlayAct1: () => void;
  onOpenStory: () => void;
  onOpenSystems: () => void;
}

export const DawnStreetVisual: React.FC<DawnStreetVisualProps> = ({
  completionPct,
  builtCount,
  totalSystems,
  openQuestionsCount,
  gameTitle,
  onPlayAct1,
  onOpenStory,
  onOpenSystems,
}) => {
  return (
    <section
      aria-label="Game status overview banner"
      className="relative overflow-hidden rounded-2xl bg-[#0F172A] text-slate-100 border border-slate-800"
    >
      {/* Atmospheric Dawn-to-Street SVG Backdrop */}
      <svg
        aria-hidden="true"
        viewBox="0 0 1200 320"
        preserveAspectRatio="xMidYMid slice"
        className="absolute inset-0 h-full w-full opacity-90 pointer-events-none"
      >
        <defs>
          <linearGradient id="dawnSky" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stopColor="#0F172A" />
            <stop offset="52%" stopColor="#1E293B" />
            <stop offset="100%" stopColor="#31231A" />
          </linearGradient>
          <radialGradient id="windowWarmth" cx="78%" cy="46%" r="34%">
            <stop offset="0%" stopColor="#F59E0B" stopOpacity="0.28" />
            <stop offset="60%" stopColor="#D97706" stopOpacity="0.08" />
            <stop offset="100%" stopColor="#0F172A" stopOpacity="0" />
          </radialGradient>
          <linearGradient id="mistFade" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#94A3B8" stopOpacity="0" />
            <stop offset="100%" stopColor="#0F172A" stopOpacity="0.92" />
          </linearGradient>
        </defs>
        <rect width="1200" height="320" fill="url(#dawnSky)" />
        <rect width="1200" height="320" fill="url(#windowWarmth)" />

        {/* Subtle 5-Prayer Dawn Arc */}
        <path
          d="M 680 285 Q 920 35 1170 285"
          fill="none"
          stroke="#F59E0B"
          strokeOpacity="0.22"
          strokeWidth="1.5"
          strokeDasharray="4 6"
        />
        <circle cx="742" cy="214" r="3.5" fill="#FBBF24" fillOpacity="0.85" />
        <circle cx="835" cy="148" r="3" fill="#CBD5E1" fillOpacity="0.55" />
        <circle cx="930" cy="128" r="3" fill="#CBD5E1" fillOpacity="0.55" />
        <circle cx="1025" cy="154" r="3" fill="#CBD5E1" fillOpacity="0.55" />
        <circle cx="1108" cy="214" r="3" fill="#FBBF24" fillOpacity="0.7" />

        {/* Distant Brick Town Silhouette */}
        <g fill="#0B1220" opacity="0.92">
          <rect x="650" y="168" width="66" height="152" />
          <rect x="722" y="136" width="84" height="184" />
          <polygon points="722,136 764,108 806,136" />
          <rect x="818" y="158" width="76" height="162" />
          <rect x="904" y="120" width="96" height="200" />
          <rect x="1010" y="148" width="82" height="172" />
          <polygon points="1010,148 1051,116 1092,148" />
          <rect x="1102" y="174" width="70" height="146" />
        </g>

        {/* Warm Lit Corner Home Window (Fajr Contrast) */}
        <g>
          <rect x="936" y="156" width="20" height="28" rx="1.5" fill="#F59E0B" fillOpacity="0.88" />
          <rect x="964" y="156" width="20" height="28" rx="1.5" fill="#F59E0B" fillOpacity="0.45" />
          <rect x="1038" y="182" width="16" height="22" rx="1.5" fill="#FBBF24" fillOpacity="0.6" />
          <rect x="752" y="176" width="14" height="20" rx="1.5" fill="#CBD5E1" fillOpacity="0.16" />
          <rect x="844" y="192" width="14" height="18" rx="1.5" fill="#CBD5E1" fillOpacity="0.14" />
        </g>

        {/* Corner Street Perspective Line */}
        <path
          d="M 540 320 L 820 248 L 1200 264 L 1200 320 Z"
          fill="#1E293B"
          fillOpacity="0.5"
        />
        <rect width="1200" height="110" y="210" fill="url(#mistFade)" />
      </svg>

      {/* Foreground Content */}
      <div className="relative z-10 grid grid-cols-1 lg:grid-cols-12 gap-6 p-6 md:p-8 items-end">
        <div className="lg:col-span-8 space-y-4">
          <div className="flex flex-wrap items-center gap-x-2 gap-y-1 text-xs text-slate-300 tracking-wide">
            <span>3D Survival Horror</span>
            <span aria-hidden="true">·</span>
            <span>Godot 4.3 Android</span>
            <span aria-hidden="true">·</span>
            <span>Companion Studio</span>
          </div>

          <h1 className="text-3xl md:text-4xl font-semibold tracking-tight text-white max-w-2xl">
            {gameTitle}
          </h1>

          <div className="flex flex-wrap items-center gap-3 pt-1">
            <button
              type="button"
              onClick={onPlayAct1}
              className="inline-flex items-center gap-2 px-5 py-2.5 rounded-lg bg-amber-500 hover:bg-amber-400 text-slate-950 text-sm font-bold transition-colors whitespace-nowrap shrink-0 cursor-pointer shadow-md focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-amber-400"
            >
              <Play className="h-4 w-4 fill-current" />
              Play Act 1 3D Preview
            </button>
            <button
              type="button"
              onClick={onOpenStory}
              className="px-4 py-2.5 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-100 text-sm font-medium border border-slate-700 transition-colors whitespace-nowrap shrink-0 cursor-pointer focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-amber-400"
            >
              Decide Story ({openQuestionsCount} Left)
            </button>
            <button
              type="button"
              onClick={onOpenSystems}
              className="px-4 py-2.5 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-100 text-sm font-medium border border-slate-700 transition-colors whitespace-nowrap shrink-0 cursor-pointer focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-slate-400"
            >
              View Built vs Missing
            </button>
          </div>
        </div>

        {/* Crisp Focal Readiness Gauge */}
        <div className="lg:col-span-4 flex lg:justify-end">
          <div className="flex items-center gap-5 bg-slate-900/75 backdrop-blur-sm border border-slate-700/80 rounded-xl px-5 py-4">
            <div className="relative h-16 w-16 shrink-0">
              <svg viewBox="0 0 64 64" className="h-16 w-16 -rotate-90">
                <circle
                  cx="32"
                  cy="32"
                  r="26"
                  fill="none"
                  stroke="#334155"
                  strokeWidth="6"
                />
                <circle
                  cx="32"
                  cy="32"
                  r="26"
                  fill="none"
                  stroke="#F59E0B"
                  strokeWidth="6"
                  strokeLinecap="round"
                  strokeDasharray={`${Math.round((completionPct / 100) * 163.36)} 163.36`}
                />
              </svg>
              <span className="absolute inset-0 flex items-center justify-center font-mono text-sm font-semibold text-white tabular-nums">
                {completionPct}%
              </span>
            </div>
            <div className="space-y-1">
              <div className="text-sm font-semibold text-white">Game Readiness</div>
              <div className="text-xs text-slate-300 font-mono tabular-nums">
                {builtCount} of {totalSystems} areas built
              </div>
              <div className="text-xs text-amber-400">
                Phase 3 · AI Studio + TASK_004
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
};
