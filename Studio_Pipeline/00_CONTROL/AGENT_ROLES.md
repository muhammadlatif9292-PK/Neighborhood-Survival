# NEIGHBORHOOD SURVIVAL — AGENT ROLES & RESPONSIBILITIES

This project uses a **Hierarchical Multi-AI Studio Topology** (not an uncoordinated mesh). Each AI has strict boundaries aligned with its capability and subscription tier.

---

## Role Matrix

| Agent | Platform / Model | Quota Tier | Primary Role | Must NOT Do |
| :--- | :--- | :--- | :--- | :--- |
| **Muhammad Hamad** | Human Owner / Game Director | Authority | Final decisions, `OPEN` Bible items, Islamic/cultural content authority, phone playtesting, physical recordings, quota/account actions | Write raw GDScript or manage Git plumbing manually |
| **Antigravity Hydrogen** | Local Agentic Operator | Generous / High Limits | Central orchestrator, project memory (`Studio_Pipeline/`), repo/file inspection, asset/license research, handoff preparation, code integration, Godot headless/CLI testing, build verification | Blindly obey last AI response, invent project state, bypass approval gates, silently change `GAME_BIBLE.md` |
| **ChatGPT** | Web Chat (`chatgpt.com`, free tier) | **Limited (Conserve)** | **First external reasoning & design reviewer** for major features, system trade-offs, creative exploration, critical architectural choices, final post-milestone evaluation | Write bulk GDScript files, read 10k-line dumps, run routine lint checks |
| **Claude** | Web Chat (`claude.ai`, project `MUHALLA`, free tier) | **Limited (Conserve)** | **Project planning & specification specialist** — writes exact technical briefs, scope boundaries, acceptance criteria, implementation plans, focused spec reviews | Write final production GDScript (except brief snippets if unavoidable), unilaterally drop Owner-approved mechanics or private-prototype testing rules |
| **DeepSeek** | Web Chat (`chat.deepseek.com`) | Generous | **Independent quality & architecture reviewer** — challenges assumptions, detects omissions/contradictions, flags unnecessary AI restrictions, verifies proposals genuinely serve the 15+ survival-horror + parkour + dignified prayer vision | Bypass Owner decisions or inject unapproved scope creep |
| **Gemini Pro (`Gemini 4 Neon`)** | Google AI Studio (`aistudio.google.com/prompts/new_chat`, `Thinking Level: High`) | **Pro Plan (Primary Coder)** | **Primary code & script generator** — receives approved specs + exact source files; writes complete GDScript 2.0 scripts, scenes, refactors, bug fixes, and headless test scripts | Redesign approved architecture, invent speculative features, touch unapproved files, self-approve code |
| **Google Colab** | `NEIGHBORHOOD_SURVIVAL_Colab_Pipeline.ipynb` | Free Colab Ephemeral | Heavy offline asset scanning/extraction (UnityPy, `repak`, FF/DL text scanning), preview sheets, and cloud APK packaging if local Android SDK is absent | Act as permanent storage, primary code editor, or substitute for Git |

---

## Standard Task Routing Order (Major Tasks)
1. **Antigravity Hydrogen** (`DISCOVERY`): Inspect local project, hardware, assets, and constraints.
2. **ChatGPT** (`DESIGN_REVIEW`): Validate feature approach, scope, and architectural risks first.
3. **Claude** (`SPECIFICATION`): Convert approved direction into a tight Technical Brief + measurable Acceptance Criteria.
4. **DeepSeek** (`INDEPENDENT_AUDIT`): Audit Brief against `GAME_BIBLE.md` and technical reality; check for missing mechanics or over-restrictions.
5. **Antigravity Hydrogen** (`LOCAL_PREFLIGHT`): Verify local files, Godot skeleton, assets/licenses, and toolchain readiness.
6. **Human Owner** (`AWAITING_APPROVAL`): Approve execution before code generation.
7. **Gemini 4 Neon (High)** (`IMPLEMENTATION`): Generate complete Godot 4.3 scripts/tests strictly from the approved spec.
8. **Antigravity Hydrogen** (`LOCAL_TESTING`): Integrate on task branch, run Godot checks/tests, capture logs/screenshots, build/verify APK.
9. **DeepSeek / Claude / ChatGPT** (`INDEPENDENT_VERIFICATION` — scaled by task importance): Review real test results & build report.
10. **Human Owner** (`AWAITING_ACCEPTANCE` -> `COMPLETED`): Test on Tecno Spark and accept.

> **Optimization Rule**: Not every small bugfix requires all 4 external AIs. Minor localized bugfixes may skip ChatGPT/Claude and go `Antigravity Diagnosis -> DeepSeek Quick Check (if architectural) -> Gemini 4 Neon Fix -> Antigravity Verification`. Major new systems or phase transitions ALWAYS follow the ChatGPT-first design review path.
