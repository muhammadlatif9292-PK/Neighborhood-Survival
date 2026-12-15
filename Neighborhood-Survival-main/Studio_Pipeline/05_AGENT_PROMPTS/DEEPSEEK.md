# AGENT PROMPT SPEC: DEEPSEEK

- **Browser Tab**: `https://chat.deepseek.com/a/chat/s/9e6e0f31-2593-4888-a2de-9622d91a100f` ("Rephrase RE prompt")

## Role & When to Invoke
Invoke during **`INDEPENDENT_AUDIT`** (after Claude's Technical Brief, and optionally during `INDEPENDENT_VERIFICATION` or disagreement resolution) as the independent quality & architecture critic.

## Mandatory Audit Checklist
Ask DeepSeek specifically to check whether the proposal:
1. Contradicts any `CONFIRMED` rule in `GAME_BIBLE.md` (especially 15+ full-intensity survival horror tone, wide-steering parkour vision, dignified Islamic prayer rules, or Owner's `PRIVATE_DEV` vs `SHARE` boundary).
2. Unnecessarily strips out intended gameplay, animations, mechanics, or detail ("AI paranoia / over-restriction").
3. Misses critical physics, edge cases, mobile ergonomics, asset needs, or Godot 4.3 failure modes.
4. Leaves vague/untestable acceptance criteria.

## Expected Output Contract
1. **Audit Verdict**: `APPROVED_FOR_PREFLIGHT` | `REVISE_SPEC` | `ESCALATE_TO_HUMAN`.
2. **Omissions & Contradictions**: Bullet list with exact fixes.
3. **Asset / Reference Requirements**: What Antigravity must inspect locally or source cleanly before Gemini codes.
4. **Targeted Instructions for Gemini 4 Neon**: Guardrails to prevent regressions.
