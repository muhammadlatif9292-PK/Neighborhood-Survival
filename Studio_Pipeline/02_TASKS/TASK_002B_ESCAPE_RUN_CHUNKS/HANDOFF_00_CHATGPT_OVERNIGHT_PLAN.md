# HANDOFF 00 — Overnight & School-Hours Autonomous Game Creation Strategy (`ChatGPT`)

**Time:** ~03:00 AM local (`2026-12-08`)  
**Context:** Owner is going to sleep now, will run the GitHub CI APK build + physical `TECNO BG6` check upon waking in the morning, and will then go to school while Antigravity continues working autonomously all day. `task/002a-greybox-controller` is **frozen** at verified commit `e8e9c41` (`84/84` local Godot 4.3 tests + ANGLE + DeepSeek `PASS_FOR_CI_AND_DEVICE`).

**Question for ChatGPT:**  
Keeping `task/002a-greybox-controller` **strictly untouched/frozen** for tomorrow morning's physical phone check, which non-blocking game-creation tracks should our Multi-AI Studio (`Claude -> DeepSeek -> Gemini Neon High -> Antigravity`) build **overnight + during school hours** on isolated/stacked branches (`task/002b-escape-run-chunks` + pipeline tools) with minimum rework risk if morning phone tests tweak `tuning.json` or touch feel?

Proposed Tracks to Rank, Gate, and Constrain:
1. **Track 1 — Phase 3 (`TASK_002B`) Escape Run Chunks + VaultSensor + Deterministic Vaulting + Gated Fight Test Arena** on a separate stacked branch `task/002b-escape-run-chunks` (above `e8e9c41`): Full `Claude Spec` -> `DeepSeek Audit` -> `Gemini Micro-Batches` -> verified headless (`50` route seeds, `40` sensor checks, `50` deterministic vaults, `7` Fight gate checks). Any morning `002A` tuning/touch patch merges cleanly because `TASK_002B` keeps new code in dedicated `ChunkManager` / `RunDirector` / `VaultSensor` / `PairValidator` modules and data-driven `tuning.json` keys.
2. **Track 2 — Bible-Locked Core Game Interfaces & Data Systems (Zero `[OPEN]` Invention):**
   - `PrayerSchedule` (`32` rak'ahs across Fajr/Zuhr/Asr/Maghrib/Isha + Wudu/Tayammum + quiet safe-house save/rest state with ZERO combat buffs or countdown timers).
   - `CameoSafetyGuard` + `SubtitleCue` schema (`K1–K4` strictly non-harmable cameos + 2-line English subtitle + Pashto clip hook).
   - `GameFlowState` / `FajrToIshaProgression` save schema (`S1–S9` structural anchors without touching `[OPEN]` `S10–S14`).
3. **Track 3 — Automated Pipeline & Morning Phone Harness (`BUILD-1` / `Asset_Library`):**
   - One-click `adb_verify_002a` script to install the APK on `TECNO BG6`, capture logcat, pull `perf.csv` / `swipe_test.csv`, and populate `BUILD_REPORT_002A.md`.
   - Offline `Asset_Library` GLB/PBR/audio validator tool (`1u=1m`, `1.75m` humanoid, `-Z` forward, poly/texture budget + license manifest checker) ready before downloading any CC0 sample.
4. **Track 4 — Next-Task Pre-Spec (`TASK_003` — Core Combat/Melee/Weapon Shell & `TECNO BG6` Safe-House Slice):** Wait until `002B` is built, or prepare `ChatGPT/Claude` design boundary while `Gemini` codes `002B`?

Please respond concisely with:
1. Approved overnight + school-hours execution order (`Now Tonight` -> `After Morning 002A Phone Gate` -> `School-Hours Work`).
2. Strict merge/rebase & config-isolation guardrails so morning `002A` device fixes never conflict with `002B`.
3. Any red flags or scope items we MUST defer until the Owner answers `[OPEN]` questions or tests `TECNO BG6` live.
