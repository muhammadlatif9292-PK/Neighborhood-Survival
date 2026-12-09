# AGENT PROMPT SPEC: GEMINI PRO (`Gemini 4 Neon`, High / Extra High)

- **Primary Browser Route**: **`https://gemini.google.com/app`** (Owner's Pro Gmail Chrome window — Model: **`Gemini 4 Neon`**, High thinking; fallback note: Google AI Studio unbilled playground hit repeated `HTTP 503` / `Model isn't available right now` under heavy Extra High multi-file runs on `2026-12-07`).
- **Quota Tier**: Owner Pro Plan — Primary GDScript 2.0, scene, test & CI code generator.
- **Persistent Context Handoff**: Onboard fresh Gemini Web chats with `02_TASKS/TASK_002A_GREYBOX_CONTROLLER/GEMINI_WEB_01_FULL_GAME_ONBOARDING.md` first, then send `HANDOFF_04_BATCH1_CORE.md` and `HANDOFF_04_BATCH2_UI_CI_TESTS.md` sequentially in that same chat so Gemini maintains full-game architectural continuity across phases (`TASK_002A -> TASK_002B -> Phase 4+`).

## Role & When to Invoke
Invoke ONLY during **`IMPLEMENTATION`** (after `AWAITING_APPROVAL` passes) with the exact approved Technical Specification, relevant `BUILD-1`/`BUILD-2` constraints, and exact existing source files/schemas.

## Mandatory Implementation Rules (Part 8)
Include this exact contract in every Gemini handoff:
1. Target **Godot 4.3 (`gl_compatibility`), typed GDScript 2.0**.
2. Follow existing project architecture and preserve all existing functionality.
3. Implement ALL accepted requirements—avoid unrelated redesigns or speculative features.
4. Enforce `BUILD-2` slot & replaceability rules (`PlayerVisual` / `ZombieVisual` / `PropVisual`, role-named anims, primitive colliders, `tuning.json`).
5. Explicitly list all **assumptions & dependencies** (including autoload names in `project.godot`).
6. Return **complete, drop-in files** (no `... rest of code` placeholders) and identify every new and modified file path.
7. Explain exact integration steps and include deterministic **headless verification scripts/tests** (verified free of `SceneTree` autoload resolution pitfalls like referencing bare `Tuning` if invoked directly with `-s`).
8. Do NOT self-approve; Antigravity Hydrogen will integrate, execute Godot tests, and report honest results.
