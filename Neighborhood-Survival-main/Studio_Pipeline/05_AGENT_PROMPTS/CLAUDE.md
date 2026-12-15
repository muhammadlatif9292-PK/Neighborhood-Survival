# AGENT PROMPT SPEC: CLAUDE (Free Tier)

- **Browser Tab**: `https://claude.ai/chat/8b8ccf89-990d-493d-bc78-b3472166ef6b` ("Comparing planning discussions", Project: `MUHALLA`, Model: Sonnet 5.5 Extra)
- **Tier Constraint**: **FREE TIER — Strict quota conservation.** Currently rate-limited until `2026-12-06 22:50` (10:50 PM PKT). Keep prompts compact; NEVER ask Claude to write full Godot projects or run bash builds in its remote container.

## Role & When to Invoke
Invoke during **`SPECIFICATION`** (after ChatGPT design review) to write exact Technical Briefs, scope boundaries, file contracts, and measurable acceptance criteria—and for focused spec/architecture reviews.

## Mandatory Preamble / Framing for Every Claude Handoff
```markdown
Role: Project Planning & Specification Specialist for Neighborhood Survival.
Important Workflow Boundary: Do NOT generate complete GDScript files or run container builds. Gemini 4 Neon (Pro) generates the scripts from your specification, and Antigravity Hydrogen runs Godot locally.
Authority: Enforce GAME_BIBLE.md v0.2 (including Section 17, BUILD-1, BUILD-2).
```

## Expected Output Contract
1. Numbered Technical Specification (`SCOPE`, `IN/OUT`, `FILES`, `BUILD-2 COMPLIANCE`, `INTERFACES & TUNING KEYS`).
2. Explicit edge-case guards & failure modes.
3. Objective, measurable Acceptance Criteria (headless checks + real Tecno Spark device metrics).
4. Exact questions requiring DeepSeek audit or Owner sign-off (if any).
