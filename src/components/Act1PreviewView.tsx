import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ArrowLeft,
  Crosshair,
  Hand,
  Pause,
  Play,
  RotateCcw,
  Volume2,
  VolumeX,
  Wrench,
} from 'lucide-react';
import {
  Act1State,
  Act1Zone,
  createInitialAct1State,
  enterStreet,
  stepAct1,
  triggerFixRevolver,
  triggerInteract,
  triggerPrimaryAction,
} from '../lib/act1Engine';
import { Act1SceneController } from '../lib/act1Scene3d';
import { act1Audio } from '../lib/act1Audio';

type ShellMode = 'title' | 'playing' | 'paused' | 'gameover';

interface HudSnapshot {
  zone: Act1Zone;
  stage: Act1State['stage'];
  hp: number;
  maxHp: number;
  weapon: Act1State['player']['weapon'];
  ammo: number;
  maxAmmo: number;
  hasMachineOil: boolean;
  escapeAlertActive: boolean;
  objective: string;
  banterText: string;
  interactPrompt: string | null;
  canFixRevolver: boolean;
  zombiesRemaining: number;
  zombiesDefeated: number;
}

function toHudSnapshot(s: Act1State): HudSnapshot {
  return {
    zone: s.zone,
    stage: s.stage,
    hp: Math.round(s.player.hp),
    maxHp: s.player.maxHp,
    weapon: s.player.weapon,
    ammo: s.player.ammo,
    maxAmmo: s.player.maxAmmo,
    hasMachineOil: s.player.hasMachineOil,
    escapeAlertActive: s.player.escapeAlertActive,
    objective: s.objective,
    banterText: s.banterText,
    interactPrompt: s.interactPrompt,
    canFixRevolver: s.canFixRevolver,
    zombiesRemaining: s.zombies.filter((z) => z.state !== 'DEAD').length,
    zombiesDefeated: s.zombiesDefeated,
  };
}

interface Act1PreviewViewProps {
  onExitToStudio: () => void;
  autostart?: boolean;
}

export const Act1PreviewView: React.FC<Act1PreviewViewProps> = ({
  onExitToStudio,
  autostart = false,
}) => {
  const canvasHostRef = useRef<HTMLDivElement | null>(null);
  const sceneRef = useRef<Act1SceneController | null>(null);
  const stateRef = useRef<Act1State>(createInitialAct1State('bedroom'));
  const keysRef = useRef<Set<string>>(new Set());
  const modeRef = useRef<ShellMode>(autostart ? 'playing' : 'title');

  const [mode, setMode] = useState<ShellMode>(autostart ? 'playing' : 'title');
  const [muted, setMuted] = useState(false);
  const [hud, setHud] = useState<HudSnapshot>(() => toHudSnapshot(stateRef.current));

  const setShellMode = useCallback((next: ShellMode) => {
    modeRef.current = next;
    setMode(next);
  }, []);

  const syncHudNow = useCallback(() => {
    setHud(toHudSnapshot(stateRef.current));
  }, []);

  const startGame = useCallback(
    (startZone: Act1Zone = 'bedroom') => {
      act1Audio.unlock();
      stateRef.current = createInitialAct1State(startZone);
      syncHudNow();
      setShellMode('playing');
    },
    [setShellMode, syncHudNow]
  );

  const handlePrimaryAction = useCallback(() => {
    if (modeRef.current !== 'playing') return;
    const events = triggerPrimaryAction(stateRef.current);
    act1Audio.playEvents(events);
    sceneRef.current?.handleEvents(events);
    if (stateRef.current.stage === 'ACT1_CLEARED' || stateRef.current.stage === 'DOWNED') {
      setShellMode('gameover');
    }
    syncHudNow();
  }, [setShellMode, syncHudNow]);

  const handleInteractAction = useCallback(() => {
    if (modeRef.current !== 'playing') return;
    const events = triggerInteract(stateRef.current);
    act1Audio.playEvents(events);
    sceneRef.current?.handleEvents(events);
    syncHudNow();
  }, [syncHudNow]);

  const handleFixRevolver = useCallback(() => {
    if (modeRef.current !== 'playing') return;
    const events = triggerFixRevolver(stateRef.current);
    act1Audio.playEvents(events);
    sceneRef.current?.handleEvents(events);
    syncHudNow();
  }, [syncHudNow]);

  const handleJumpToStreet = useCallback(() => {
    act1Audio.unlock();
    const events = enterStreet(stateRef.current);
    act1Audio.playEvents(events);
    syncHudNow();
    setShellMode('playing');
  }, [setShellMode, syncHudNow]);

  // Mirror shell state to document.body.dataset.state for clean verification & accessibility
  useEffect(() => {
    document.body.dataset.state = mode;
    return () => {
      delete document.body.dataset.state;
    };
  }, [mode]);

  // Mount Three.js scene controller and run frame loop
  useEffect(() => {
    const host = canvasHostRef.current;
    if (!host) return;

    const controller = new Act1SceneController(host);
    sceneRef.current = controller;
    let hudAccum = 0;

    controller.startLoop((dt) => {
      if (modeRef.current === 'playing') {
        const keys = keysRef.current;
        let mx = 0;
        let mz = 0;
        if (keys.has('KeyA') || keys.has('ArrowLeft')) mx -= 1;
        if (keys.has('KeyD') || keys.has('ArrowRight')) mx += 1;
        if (keys.has('KeyW') || keys.has('ArrowUp')) mz -= 1;
        if (keys.has('KeyS') || keys.has('ArrowDown')) mz += 1;

        const events = stepAct1(stateRef.current, { moveX: mx, moveZ: mz }, dt);
        if (events.length > 0) {
          act1Audio.playEvents(events);
          controller.handleEvents(events);
        }

        if (stateRef.current.stage === 'ACT1_CLEARED' || stateRef.current.stage === 'DOWNED') {
          setShellMode('gameover');
          setHud(toHudSnapshot(stateRef.current));
        }

        hudAccum += dt;
        if (hudAccum >= 0.08 || events.length > 0) {
          hudAccum = 0;
          setHud(toHudSnapshot(stateRef.current));
        }
      }

      controller.syncState(stateRef.current, dt);
    });

    return () => {
      controller.dispose();
      sceneRef.current = null;
    };
  }, [setShellMode]);

  // Keyboard bindings
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) {
        e.preventDefault();
      }

      if (modeRef.current === 'title' && (e.code === 'Enter' || e.code === 'Space')) {
        startGame('bedroom');
        return;
      }

      if (e.code === 'Escape' || e.code === 'KeyP') {
        if (modeRef.current === 'playing') {
          setShellMode('paused');
        } else if (modeRef.current === 'paused') {
          setShellMode('playing');
        }
        return;
      }

      if (e.code === 'KeyM') {
        setMuted(act1Audio.toggleMute());
        return;
      }

      if (modeRef.current !== 'playing') return;

      keysRef.current.add(e.code);

      if (!e.repeat) {
        if (e.code === 'Space') handlePrimaryAction();
        if (e.code === 'KeyE') handleInteractAction();
        if (e.code === 'KeyF') handleFixRevolver();
      }
    };

    const onKeyUp = (e: KeyboardEvent) => {
      keysRef.current.delete(e.code);
    };

    const onBlur = () => {
      keysRef.current.clear();
    };

    window.addEventListener('keydown', onKeyDown);
    window.addEventListener('keyup', onKeyUp);
    window.addEventListener('blur', onBlur);
    return () => {
      window.removeEventListener('keydown', onKeyDown);
      window.removeEventListener('keyup', onKeyUp);
      window.removeEventListener('blur', onBlur);
    };
  }, [handleFixRevolver, handleInteractAction, handlePrimaryAction, setShellMode, startGame]);

  const weaponLabel =
    hud.weapon === 'FISTS'
      ? 'FISTS'
      : hud.weapon === 'JAMMED_REVOLVER'
        ? 'RUSTED REVOLVER (JAMMED)'
        : `REVOLVER (${hud.ammo}/${hud.maxAmmo})`;

  const hpPct = Math.max(0, Math.min(100, (hud.hp / hud.maxHp) * 100));

  return (
    <div className="relative w-full h-screen overflow-hidden bg-[#181c22] text-slate-100 select-none">
      {/* Live 3D WebGL Canvas */}
      <div ref={canvasHostRef} className="absolute inset-0 w-full h-full" />

      {/* Top-left compact Studio Exit + Audio/Pause controls (no backdrop-blur over WebGL) */}
      <div className="absolute top-4 left-4 z-20 flex items-center gap-2">
        <button
          type="button"
          onClick={onExitToStudio}
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-[#0f172a]/90 border border-slate-700/80 text-xs font-semibold text-slate-200 hover:bg-slate-800 transition-colors cursor-pointer"
        >
          <ArrowLeft className="w-3.5 h-3.5" />
          Studio
        </button>

        {mode === 'playing' && (
          <>
            <button
              type="button"
              onClick={() => setShellMode('paused')}
              aria-label="Pause"
              className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg bg-[#0f172a]/90 border border-slate-700/80 text-xs font-semibold text-slate-200 hover:bg-slate-800 transition-colors cursor-pointer"
            >
              <Pause className="w-3.5 h-3.5" />
              Pause
            </button>
            <button
              type="button"
              onClick={() => setMuted(act1Audio.toggleMute())}
              aria-label={muted ? 'Unmute audio' : 'Mute audio'}
              className="inline-flex items-center justify-center p-1.5 rounded-lg bg-[#0f172a]/90 border border-slate-700/80 text-slate-200 hover:bg-slate-800 transition-colors cursor-pointer"
            >
              {muted ? <VolumeX className="w-4 h-4" /> : <Volume2 className="w-4 h-4" />}
            </button>
          </>
        )}
      </div>

      {/* PLAYING HUD */}
      {mode === 'playing' && (
        <>
          {/* Status Card (Top-Left below utility strip) */}
          <div className="absolute top-14 left-4 z-10 w-64 rounded-xl bg-[#0f172a]/92 border border-slate-700/85 p-3 shadow-lg">
            <div className="flex items-center justify-between text-xs font-semibold">
              <span className="text-slate-300">HAMAD HP</span>
              <span
                className={
                  hud.hp <= 35 ? 'text-rose-400 font-bold tabular-nums' : 'text-amber-300 tabular-nums'
                }
              >
                {hud.hp} / {hud.maxHp}
              </span>
            </div>
            <div className="mt-1.5 h-2.5 w-full rounded-full bg-slate-800 overflow-hidden">
              <div
                className={`h-full transition-all duration-150 ${
                  hud.hp <= 35 ? 'bg-rose-500' : 'bg-amber-500'
                }`}
                style={{ width: `${hpPct}%` }}
              />
            </div>
            <div className="mt-2.5 flex items-center justify-between text-xs">
              <span className="font-semibold text-slate-100">{weaponLabel}</span>
              {hud.hasMachineOil && (
                <span className="px-1.5 py-0.5 rounded bg-amber-500/25 border border-amber-400/60 text-amber-200 font-semibold text-[11px]">
                  OIL
                </span>
              )}
            </div>
            {hud.zone === 'street' && (
              <div className="mt-1.5 text-[11px] text-slate-400 tabular-nums">
                Infected Left: <strong className="text-slate-200">{hud.zombiesRemaining}</strong>
              </div>
            )}
          </div>

          {/* Objective Banner (Top-Center) */}
          <div className="absolute top-4 left-1/2 -translate-x-1/2 z-10 max-w-xl w-[90%] sm:w-auto px-4 py-2 rounded-xl bg-[#0f172a]/92 border border-slate-700/85 text-center shadow-lg">
            <p className="text-xs sm:text-sm font-medium text-amber-100">{hud.objective}</p>
          </div>

          {/* Screaming ESCAPE! Low-Health Alert */}
          {hud.escapeAlertActive && (
            <div
              role="alert"
              className="absolute top-16 left-1/2 -translate-x-1/2 z-20 px-6 py-2.5 rounded-xl bg-rose-700 border-2 border-rose-300 shadow-2xl animate-pulse"
            >
              <span className="text-base sm:text-lg font-black tracking-wider text-white uppercase">
                !! ESCAPE — HEALTH CRITICAL !!
              </span>
            </div>
          )}

          {/* Quick Jump to Street helper while in Bedroom */}
          {hud.zone === 'bedroom' && (
            <div className="absolute top-4 right-4 z-10">
              <button
                type="button"
                onClick={handleJumpToStreet}
                className="px-3 py-1.5 rounded-lg bg-amber-600 hover:bg-amber-500 text-xs font-semibold text-white shadow cursor-pointer"
              >
                Step Outside Door →
              </button>
            </div>
          )}

          {/* Kid Banter / Narrative Subtitle Strip */}
          {hud.banterText && (
            <div className="absolute bottom-24 left-1/2 -translate-x-1/2 z-10 max-w-lg w-[92%] px-4 py-2.5 rounded-xl bg-[#111827]/94 border border-amber-500/50 text-center shadow-lg">
              <p className="text-xs sm:text-sm text-amber-100 font-medium">{hud.banterText}</p>
            </div>
          )}

          {/* Controls Legend (Bottom-Left) */}
          <div className="hidden md:flex absolute bottom-4 left-4 z-10 items-center gap-3 px-3 py-2 rounded-lg bg-[#0f172a]/88 border border-slate-700/80 text-[11px] text-slate-300">
            <span>
              <strong className="text-amber-300">WASD</strong> Move
            </span>
            <span>
              <strong className="text-amber-300">Space</strong> Strike / Shoot
            </span>
            <span>
              <strong className="text-amber-300">E</strong> Interact
            </span>
            <span>
              <strong className="text-amber-300">F</strong> Fix Oil
            </span>
          </div>

          {/* Mobile & Mouse Action Cluster (Bottom-Right) */}
          <div className="absolute bottom-4 right-4 z-10 flex items-end gap-2.5">
            {hud.canFixRevolver && (
              <button
                type="button"
                onClick={handleFixRevolver}
                className="inline-flex flex-col items-center justify-center w-24 h-20 rounded-xl bg-amber-500 hover:bg-amber-400 text-slate-950 font-extrabold text-xs shadow-lg border-2 border-amber-200 cursor-pointer"
              >
                <Wrench className="w-5 h-5 mb-1" />
                FIX OIL [F]
              </button>
            )}

            {hud.interactPrompt && (
              <button
                type="button"
                onClick={handleInteractAction}
                className="inline-flex flex-col items-center justify-center px-3 min-w-24 h-20 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-bold text-xs shadow-lg border border-emerald-300/70 cursor-pointer"
              >
                <Hand className="w-5 h-5 mb-1" />
                <span className="leading-tight text-center">{hud.interactPrompt}</span>
              </button>
            )}

            {hud.zone === 'street' && (
              <button
                type="button"
                onClick={handlePrimaryAction}
                className={`inline-flex flex-col items-center justify-center w-24 h-20 rounded-xl font-extrabold text-xs shadow-lg border cursor-pointer ${
                  hud.weapon === 'WORKING_REVOLVER'
                    ? 'bg-amber-600 hover:bg-amber-500 text-white border-amber-300'
                    : hud.weapon === 'JAMMED_REVOLVER'
                      ? 'bg-slate-700 hover:bg-slate-600 text-amber-200 border-slate-500'
                      : 'bg-rose-700 hover:bg-rose-600 text-white border-rose-400/70'
                }`}
              >
                <Crosshair className="w-5 h-5 mb-1" />
                {hud.weapon === 'WORKING_REVOLVER'
                  ? 'SHOOT'
                  : hud.weapon === 'JAMMED_REVOLVER'
                    ? 'JAMMED'
                    : 'STRIKE'}
              </button>
            )}
          </div>
        </>
      )}

      {/* TITLE OVERLAY */}
      {mode === 'title' && (
        <div className="absolute inset-0 z-10 flex flex-col items-center justify-center bg-[#0b1017]/68 p-6 text-center">
          <div className="max-w-lg w-full rounded-2xl bg-[#0e1520]/94 border border-slate-700/80 px-7 py-8 shadow-2xl flex flex-col items-center">
            <svg
              width="60"
              height="60"
              viewBox="0 0 64 64"
              fill="none"
              className="mb-4"
              aria-hidden="true"
            >
              <rect width="64" height="64" rx="16" fill="#1e293b" stroke="#f59e0b" strokeWidth="2" />
              <path d="M12 44H52" stroke="#f59e0b" strokeWidth="2.5" strokeLinecap="round" />
              <path d="M22 44V26L32 18L42 26V44" stroke="#fde68a" strokeWidth="2.5" strokeLinejoin="round" />
              <circle cx="32" cy="14" r="4" fill="#f59e0b" />
            </svg>
            <p className="text-xs font-bold tracking-[0.22em] text-amber-400 uppercase">
              Godot 4.3 Prologue · Live 3D Web Preview
            </p>
            <h1 className="mt-2 text-3xl sm:text-4xl font-black tracking-tight text-white">
              NEIGHBORHOOD SURVIVAL
            </h1>
            <p className="mt-3 max-w-md text-sm leading-relaxed text-slate-300">
              Step out of Hamad&apos;s Fajr bedroom into the foggy ruined street. Fight with fists,
              survive the ESCAPE alert, find the jammed revolver, chase the kid for Machine Oil, and
              clear the street.
            </p>
            <div className="mt-6 flex flex-wrap items-center justify-center gap-3">
              <button
                type="button"
                data-start="true"
                onClick={() => startGame('bedroom')}
                className="inline-flex items-center gap-2 px-7 py-3 rounded-xl bg-amber-500 hover:bg-amber-400 text-slate-950 font-black text-sm tracking-wide shadow-xl cursor-pointer transition-colors"
              >
                <Play className="w-4 h-4 fill-current" />
                PLAY ACT 1
              </button>
              <button
                type="button"
                onClick={() => startGame('street')}
                className="inline-flex items-center gap-2 px-5 py-3 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-100 font-semibold text-sm border border-slate-600 cursor-pointer transition-colors"
              >
                Jump Straight to Ruined Street
              </button>
            </div>
            <p className="mt-5 text-xs text-slate-400">
              WASD / Arrow Keys to move · Space to Strike/Shoot · E to Interact · F to Fix with Oil
            </p>
          </div>
        </div>
      )}

      {/* PAUSED MODAL */}
      {mode === 'paused' && (
        <div className="absolute inset-0 z-20 flex items-center justify-center bg-[#0b0f15]/82 p-6">
          <div className="w-full max-w-sm rounded-2xl bg-[#111827] border border-slate-700 p-6 text-center shadow-2xl">
            <h2 className="text-xl font-bold text-white">Paused</h2>
            <p className="mt-1 text-xs text-slate-400">{hud.objective}</p>
            <div className="mt-5 flex flex-col gap-2.5">
              <button
                type="button"
                onClick={() => setShellMode('playing')}
                className="w-full py-2.5 rounded-xl bg-amber-500 hover:bg-amber-400 text-slate-950 font-bold text-sm cursor-pointer"
              >
                Resume
              </button>
              <button
                type="button"
                onClick={() => startGame('street')}
                className="w-full py-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-100 font-semibold text-sm border border-slate-700 cursor-pointer"
              >
                Restart Street Encounter
              </button>
              <button
                type="button"
                onClick={() => startGame('bedroom')}
                className="w-full py-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-100 font-semibold text-sm border border-slate-700 cursor-pointer"
              >
                Restart from Bedroom
              </button>
              <button
                type="button"
                onClick={onExitToStudio}
                className="w-full py-2.5 rounded-xl bg-transparent hover:bg-slate-800/80 text-slate-300 font-medium text-sm cursor-pointer"
              >
                Back to Studio
              </button>
            </div>
          </div>
        </div>
      )}

      {/* GAME OVER / ACT 1 CLEARED MODAL */}
      {mode === 'gameover' && (
        <div className="absolute inset-0 z-20 flex items-center justify-center bg-[#0b0f15]/84 p-6">
          <div className="w-full max-w-md rounded-2xl bg-[#111827] border border-slate-700 p-6 text-center shadow-2xl">
            <p
              className={`text-xs font-bold uppercase tracking-widest ${
                hud.stage === 'ACT1_CLEARED' ? 'text-emerald-400' : 'text-rose-400'
              }`}
            >
              {hud.stage === 'ACT1_CLEARED' ? 'Act 1 Beat Complete' : 'Hamad Downed'}
            </p>
            <h2 className="mt-1.5 text-2xl font-black text-white">
              {hud.stage === 'ACT1_CLEARED' ? 'Ruined Street Cleared!' : 'Overwhelmed in the Fog'}
            </h2>
            <p className="mt-2 text-sm text-slate-300">
              {hud.stage === 'ACT1_CLEARED'
                ? 'Hamad survived the fists ambush, fixed the jammed revolver with the Kid’s Machine Oil, and cleared the first infected wave.'
                : 'Watch the ESCAPE alert at low health, break toward the rusted revolver, and chase the Kid NPC for the Machine Oil.'}
            </p>
            <div className="mt-4 grid grid-cols-2 gap-3 text-xs">
              <div className="rounded-xl bg-slate-900 border border-slate-800 p-3">
                <span className="text-slate-400 block">Infected Defeated</span>
                <span className="text-lg font-bold text-amber-300 tabular-nums">
                  {hud.zombiesDefeated} / 3
                </span>
              </div>
              <div className="rounded-xl bg-slate-900 border border-slate-800 p-3">
                <span className="text-slate-400 block">Remaining HP</span>
                <span className="text-lg font-bold text-white tabular-nums">
                  {hud.hp} / {hud.maxHp}
                </span>
              </div>
            </div>
            <div className="mt-5 flex flex-wrap justify-center gap-2.5">
              <button
                type="button"
                onClick={() => startGame('street')}
                className="inline-flex items-center gap-1.5 px-5 py-2.5 rounded-xl bg-amber-500 hover:bg-amber-400 text-slate-950 font-bold text-sm cursor-pointer"
              >
                <RotateCcw className="w-4 h-4" />
                Play Street Again
              </button>
              <button
                type="button"
                onClick={() => startGame('bedroom')}
                className="inline-flex items-center gap-1.5 px-4 py-2.5 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-100 font-semibold text-sm border border-slate-700 cursor-pointer"
              >
                Replay from Bedroom
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
