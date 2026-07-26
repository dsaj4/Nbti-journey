# Gap Plan

## Source Evaluation

- Result: reject
- Iteration: `20260725T192007Z_v0.1.0`
- Source event: `2026-07-25T19:20:07Z`
- Generated at: `2026-07-25T19:29:10Z`

## Critical Issues

### C1. Expose a bounded real screen-touch injection path for M7
- **Source:** evaluation.json
- **Finding:** `[v0.1.0-M7] The horizontal screen-touch journey is an unproven mandatory input path; godot-e2e 1.3.0 has no screen-touch command and the game exposes no bounded E2E-safe touch injection interface.`
- **Playable-unit row:** `v0.1.0-M7`, test `e2e/test_v0_1_0_M7_input_lifecycle.py`
- **Observed gap:** `godot-e2e 1.3.0 exposes key/action/mouse commands only, so a real InputEventScreenTouch full journey is not proven.`
- **Requested test interface:** `add a bounded debug-safe simulate_screen_touch(x, y, pressed, index=0) interface that constructs InputEventScreenTouch and routes it through normal Godot input handling.`
- **Acceptance blocker:** M7 requires the horizontal journey to remain operable through real `InputEventScreenTouch` events. The helper must use the normal Godot input chain, be callable only when `OS.get_cmdline_user_args()` contains `--e2e`, and reject production use without changing normal gameplay behavior.
- **Affected files/systems:** `scripts/ui/main.gd`, `test/test_main.gd`; main input dispatch and M7 evaluator interface.
- **Fix approach:** Add the narrowly-scoped `simulate_screen_touch(x, y, pressed, index=0)` interface, construct an `InputEventScreenTouch`, and dispatch it through the viewport/input path used at runtime. Unit-test allowed E2E mode, event fields and normal input routing, plus rejection outside E2E mode.

## Major Issues

### J1. Make both PrologueView ink progress marks visually discernible
- **Source:** evaluation.json
- **Finding:** `PrologueView's two required ink progress marks are not visually discernible in either authored beat capture.`
- **Visual check:** `PrologueView` warning; captures `e2e/screenshots/scene_PrologueView.png` and `e2e/screenshots/scene_PrologueView_beat_2.png`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** `Visible state only; verify two short invitation beats, one paper surface, landscape continuity, two ink progress marks, final map command, persistent tools, readable Chinese, and isolated atlas regions.`
- **Acceptance blocker:** SCENES.md requires exactly two compact ink marks with an unambiguous current/completed state on both prologue beats. Both marks must remain readable over the light paper surface without changing the established layout or adding a new visual asset.
- **Affected files/systems:** `scripts/ui/prologue_view.gd`, `test/test_prologue_view.gd`; existing `ProgressMarks/MarkOne/MarkTwo` presentation.
- **Fix approach:** Increase contrast and state differentiation using the existing nodes and theme styling, preserving their fixed bounds and two-beat semantics. Add unit coverage for both beat projections and stable geometry. Capture both states under `reports/fixgap-visual/J1/` and run visual QA.

### J2. Retain the selected route ink in GuideEncounterView
- **Source:** evaluation.json
- **Finding:** `GuideEncounterView does not visibly retain the selected route over its map background as required by the scene contract.`
- **Visual check:** `GuideEncounterView` warning; captures `e2e/screenshots/scene_GuideEncounterView.png`, `e2e/screenshots/scene_GuideEncounterView_method.png`, `e2e/screenshots/scene_GuideEncounterView_liqing.png`, and `e2e/screenshots/scene_GuideEncounterView_liqing_method.png`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** `Visible state only; verify the route-correct guide, matching poses, one shared-layout method card, selected route context, readable Chinese, and isolated atlas regions.`
- **Acceptance blocker:** SCENES.md requires the encounter to preserve the committed route as an ink trace over the map background for both guide variants and both neutral/method states. It must be route-correct, readable, non-interactive, and must not obscure the guide, copy, card, or controls.
- **Affected files/systems:** `scripts/ui/guide_encounter_view.gd`, `scenes/views/guide_encounter_view.tscn`, `test/test_guide_encounter_view.gd`; optionally `scripts/presentation/route_ink_presenter.gd` and `test/test_route_ink_system.gd` only if a shared route-segment API is required.
- **Fix approach:** Reuse the canonical normalized route geometry from `RouteInkPresenter` to render the committed origin-to-guide segment behind encounter content. Avoid duplicated route coordinates and new image assets. Add route-specific projection, reset, layout, and visibility tests. Capture both route variants under `reports/fixgap-visual/J2/` and run visual QA.

## Gameplay Issues

### G1. Prove a complete journey driven by real InputEventScreenTouch events
- **Source:** evaluation.json
- **Finding:** `A complete journey driven by real InputEventScreenTouch events is not yet proven.`
- **Related task:** C1 supplies the bounded normal-input injection seam; the Evaluator owns the subsequent full-journey E2E scenario and must not be replaced by worker-authored `e2e/` code.

## Task Status

| # | Task | Source | Status | Notes |
|---|------|--------|--------|-------|
| C1 | Expose a bounded real screen-touch injection path for M7 | evaluation | verified | Independent build, 209-test suite, static check, source-boundary probe passed |
| J1 | Make both PrologueView ink progress marks visually discernible | evaluation | verified | Independent two-state native VQA passed |
| J2 | Retain the selected route ink in GuideEncounterView | evaluation | verified | Independent four-state native VQA and route-variant probe passed |
| G1 | Prove a complete journey driven by real InputEventScreenTouch events | evaluation | verified | Runtime enabler independently verified; Evaluator owns final full-journey proof |
