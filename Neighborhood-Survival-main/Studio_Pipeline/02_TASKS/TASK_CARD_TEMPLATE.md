# TASK CARD: TASK_<ID> — <Short Title>

- **Task ID**: `TASK_<ID>`
- **Current State**: `DISCOVERY` | `DESIGN_REVIEW` | `SPECIFICATION` | `INDEPENDENT_AUDIT` | `LOCAL_PREFLIGHT` | `AWAITING_APPROVAL` | `IMPLEMENTATION` | `LOCAL_TESTING` | `INDEPENDENT_VERIFICATION` | `AWAITING_ACCEPTANCE` | `COMPLETED` | `BLOCKED` | `NEEDS_HUMAN`
- **Priority / Phase**: `<Phase X / Milestone Y>`
- **Source Revision / Commit**: `<commit hash or UNTRACKED>`
- **Created Date**: `<YYYY-MM-DD>`
- **Last Updated**: `<YYYY-MM-DD>`
- **Owner Approval Required**: `YES / NO` (Approved by: `<Pending / Owner Name + Date>`)

---

## 1. Objective
`<Exact, single-purpose goal of this task and why it matters now.>`

## 2. Scope & Files Affected
- **In Scope**:
  - `<explicit item>`
- **Out of Scope (Strictly Forbidden)**:
  - `<explicit exclusion>`
- **Authorized Files to Create / Modify**:
  - `<exact relative path>`

## 3. Dependencies
- Upstream Tasks: `<None / TASK_XXX>`
- External Tools / Assets: `<Godot 4.3, ADB, etc.>`

## 4. Relevant Game Bible Anchors
- `<List exact IDs from 00_CONTROL/GAME_BIBLE.md, e.g., G3, G5, BUILD-1, BUILD-2, TECH-1>`

## 5. Functional & Visual Acceptance Criteria
- [ ] `<Objective measurable criterion 1>`
- [ ] `<Objective measurable criterion 2>`

## 6. Performance Requirements
- `<Frame rate, memory, draw calls, or N/A>`

## 7. Required Assets & Resources
- `<List exact assets with ASSET_REGISTER.csv IDs and rights_status, or "Built-in Godot primitives only">`

## 8. Risks & Unresolved Questions
- `<List exact unknowns, blockers, or risk IDs>`

## 9. Verification Procedure
1. `<Exact Godot headless/scene checks>`
2. `<Exact Android APK / device test protocol>`
3. `<Evidence saved to 04_TESTING/>`

## 10. Handoff & Revision Ledger
| Rev | Date | Agent | Artifact File | Status / Verdict |
| :--- | :--- | :--- | :--- | :--- |
| `01` | `YYYY-MM-DD` | `<ChatGPT/Claude/DeepSeek/Gemini>` | `HANDOFF_...md` / `RESPONSE_...md` | `<Awaiting / Accepted / Superseded>` |
