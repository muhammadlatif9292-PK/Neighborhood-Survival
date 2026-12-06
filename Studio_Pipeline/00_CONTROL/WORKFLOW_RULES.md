# NEIGHBORHOOD SURVIVAL — STUDIO WORKFLOW RULES

These rules govern every task, AI handoff, code integration, and verification cycle inside `Studio_Pipeline/`.

---

## 1. Core Operating Principles
1. **Inspect Before Acting**: Always verify actual files on `E:\NEIGHBORHOOD_SURVIVAL\`, Git state, Godot logs, and tool availability before recommending or building. Never trust unverified claims in prior chat logs.
2. **Preserve Game Vision & Existing Assets**: Never alter `GAME_BIBLE.md` CONFIRMED items, remove mechanics/animations merely for simplicity, or touch existing files in `Docs/` or `UPLOAD_TO_DRIVE/` without explicit approval.
3. **Single Source of Truth**: All agents read `00_CONTROL/GAME_BIBLE.md` (plus relevant `01_ARCHITECTURE/` files) before producing work.
4. **Separate Evidence Levels Clearly**: Every handoff and record MUST distinguish:
   - `[AI SUGGESTION]` — Unreviewed idea or brainstorm.
   - `[AI RECOMMENDATION]` — Proposed choice with reasoning, not yet audited/approved.
   - `[INDEPENDENTLY REVIEWED]` — Audited by DeepSeek (or second reviewer) against `GAME_BIBLE.md` and technical evidence.
   - `[APPROVED DECISION]` — Logged in `DECISION_LOG.md` with Owner approval.
   - `[IMPLEMENTED CHANGE]` — Written to the local project workspace (untested until run).
   - `[VERIFIED RESULT]` — Executed locally / on Tecno phone with real logs, metrics, or screenshots captured in `04_TESTING/`.
5. **Quota Conservation**: ChatGPT and Claude are on limited free tiers. Never send entire chat logs, large reference dumps, or boilerplate tasks to them. Use concise "sniper" context packages (`HANDOFF_TEMPLATE.md`) and reserve them for high-leverage reasoning, specifications, and critical review.

---

## 2. Task State Machine
Every task lives in its own folder under `02_TASKS/TASK_<ID>_<SLUG>/` and MUST progress through these exact states (never skipping an approval or verification gate):

1. `DISCOVERY` — Local codebase, scenes, assets, hardware, and constraints inspected.
2. `DESIGN_REVIEW` — Major tasks go first to **ChatGPT** for game-level reasoning, trade-offs, and risk review.
3. `SPECIFICATION` — **Claude** produces the strict Technical Brief, exact scope, affected files, and measurable acceptance criteria.
4. `INDEPENDENT_AUDIT` — **DeepSeek** audits the brief/proposal for omissions, contradictions with `GAME_BIBLE.md`, unnecessary AI restrictions, or missing mechanics/assets.
5. `LOCAL_PREFLIGHT` — **Antigravity Hydrogen** checks local Godot files, assets, licenses, dependencies, and toolchain readiness (researching free/CC0 alternatives if anything is missing).
6. `AWAITING_APPROVAL` — Human Owner reviews the audited spec & preflight report and grants explicit authorization to implement.
7. `IMPLEMENTATION` — **Gemini Pro (`Gemini 4 Neon`, High thinking)** generates complete, architecture-compliant GDScript/scene deliverables from the approved spec and exact source files.
8. `LOCAL_TESTING` — **Antigravity Hydrogen** integrates approved deliverables on a clean task branch/backup, runs Godot headless/scene/import/smoke tests, builds APK (or stages cloud build), and logs real outputs in `04_TESTING/`.
9. `INDEPENDENT_VERIFICATION` — Test evidence & diffs checked against acceptance criteria (and reviewed by DeepSeek/Claude when warranted).
10. `AWAITING_ACCEPTANCE` — Owner tests on Tecno Spark (when APK/device test applies) and accepts or rejects.
11. `COMPLETED` — Acceptance criteria met with verified evidence; task archived and `PROJECT_STATE.md` updated.
12. `BLOCKED` — Unresolved technical/design conflict after max 2 review cycles, or missing prerequisite dependency.
13. `NEEDS_HUMAN` — Requires Owner physical action (phone USB connection, recording video/audio, account login, quota reset wait, paid approval, or creative decision on `OPEN` items).

### Gate Prohibitions
- NEVER mark a feature `COMPLETED` just because GDScript parses or Godot launches without errors.
- NEVER integrate unreviewed or partial AI code directly into main project files.
- NEVER allow multiple AIs to edit the same files concurrently.

---

## 3. Multi-AI Disagreement Resolution Protocol
When agents disagree (e.g., ChatGPT vs. Claude vs. DeepSeek):
1. **Isolate**: Document the exact point of conflict in the task folder.
2. **Anchor**: Compare both positions directly against `00_CONTROL/GAME_BIBLE.md`.
3. **Verify**: Gather local technical evidence (Godot tests, hardware specs, file inspections).
4. **Audit**: Request a targeted, minimal-context independent review (typically DeepSeek).
5. **Escalate**: Allow **at most 2 focused review-and-revision cycles**. If still unresolved or involving creative/religious/licensing authority, mark task `BLOCKED` or `NEEDS_HUMAN` and present the crisp decision to the Owner.

---

## 4. Handoff & History Rules
1. **Never Overwrite Historical AI Outputs**: Save every revision as a separate versioned file inside the task folder (`REV1_...`, `REV2_...`) and explicitly mark which revision was accepted in `TASK_CARD.md`.
2. **8-Part Compact Handoff**: Every external handoff MUST use `02_TASKS/HANDOFF_TEMPLATE.md` containing:
   1. Project summary (short)
   2. Relevant approved `GAME_BIBLE.md` items only
   3. Task ID & exact objective
   4. Previous approved decisions relevant to this task
   5. Exact relevant source files / technical facts
   6. Current problems & unresolved questions
   7. Exact expected output format
   8. Restrictions & measurable acceptance criteria
3. **Honest External Automation**: If external browser automation is unavailable, rate-limited, or unauthorized, produce a ready-to-paste markdown handoff file and mark the task `AWAITING_APPROVAL` / `NEEDS_HUMAN`. Never claim a handoff was sent if it was not.
4. **Secrets Hygiene**: NEVER include passwords, API keys, keystore passwords, tokens, or personal credentials in any AI handoff or file.

---

## 5. Technical, Asset & Git Rules
1. **Git Hygiene**: Always check `git status` and preserve unrelated changes before editing game files. Create a task branch (`task/<id>-<slug>`) or clean backup before integrating code.
2. **No Silent Unlicensed Assets in `SHARE`**: Every asset must be logged in `03_ASSETS/ASSET_REGISTER.csv`. `PRIVATE_ONLY` assets stay strictly out of `SHARE` builds and public repos (`BUILD-1`).
3. **No Paid Dependencies Without Approval**: Zero paid APIs, cloud VMs, or store purchases without explicit Owner sign-off.
4. **Quota & Retry Limits**: If any external AI hits a rate limit (like Claude's free window), log the exact reset time, stop retrying that AI, and continue safe local/independent work or wait for `NEEDS_HUMAN`.
