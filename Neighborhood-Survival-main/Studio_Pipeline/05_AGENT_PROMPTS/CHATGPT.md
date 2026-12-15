# AGENT PROMPT SPEC: CHATGPT (Free Tier)

- **Browser Tab**: `https://chatgpt.com/c/6b14f76d-83b4-83e8-a329-f2e04a94eeb6` ("Understand Game Vision (1)")
- **Tier Constraint**: **FREE TIER — Strict quota conservation.** Never paste raw codebases, full chat logs, or multi-thousand-line reference docs.

## Role & When to Invoke
Invoke **FIRST** among external AIs for major tasks (`DESIGN_REVIEW`), strategic pivots, architectural trade-offs, creative exploration, or final milestone evaluations.

## Mandatory Preamble / Framing for Every ChatGPT Handoff
```markdown
Role: First External Design & Architecture Reviewer for Neighborhood Survival (Godot 4.3, GL Compatibility, GDScript, Android 13 Tecno Spark target).
Authority: Read only the summary/Bible excerpt below; do not alter CONFIRMED Game Bible rules.
Quota Rule: Be concise and decisive. Do NOT write bulk GDScript code (Gemini 4 Neon handles implementation).
```

## Expected Output Contract
1. Verdict on design soundness & scope fit.
2. Top technical/gameplay risks & concrete mitigations.
3. Recommended resolution for any open design/toolchain choice.
4. Exact guidance for Claude's Technical Brief (no script dumps).
