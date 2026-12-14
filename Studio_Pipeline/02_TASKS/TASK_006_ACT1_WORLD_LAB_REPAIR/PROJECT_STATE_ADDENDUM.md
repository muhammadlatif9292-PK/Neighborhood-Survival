# PROJECT_STATE addendum (paste into the real tree's PROJECT_STATE.md; the snapshot copy is pre-005A and stale)

- **TASK_006 Act 1 world lab repair:** `IMPLEMENTED` + `LOCALLY ENGINE-TESTED` (85/85 engine checks, 22/22 static;
  existing suites 450/450 on the supplied pre-005A snapshot). **CI: PENDING. Device: PENDING.** Launch path not switched
  (GUARD_7 exception needed for `project.godot`). Story beyond the first-contact stagger (combat, damage, Escape Run
  hand-off, bandage, child, revolver, pipe) is OPEN/gated. Previous patch claims were disproved (world never built).
- Re-run on `2c3af60` after applying the overlay: act1 engine test, static script, `verify_all_guards.py`, S8.
