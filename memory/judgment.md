# Judgment

## Overview

- **Files:** JudgmentSystem, ChoiceCommitControl, JudgmentView, and gdUnit coverage.
- **Components read:** C_JourneyPhase, C_JourneyIntentQueue, C_SceneProgress, and C_JudgmentRecord.
- **Components written:** C_JudgmentRecord and owned queue entries.
- **Dependencies:** M01 authored actions and M02 journey phases.

## Design Decisions

- JudgmentSystem exclusively consumes `judgment_intent` events and preserves all foreign events in their original order.
- Preselection is replaceable until commit in both judgment phases. Initial and final commits each require an authored action and freeze their respective record field for the session.
- Successful commits append `initial_judgment_committed` or `final_judgment_committed`. JourneyFlowSystem consumes either checkpoint on the next normal logic step.
- ChoiceCommitControl and JudgmentView project immutable snapshots and emit intents; neither owns committed judgment state.
- Initial judgment uses the shared three-action template and an unframed `初次判断` stage label.

## Implementation Notes

JudgmentSystem runs after JourneyFlowSystem. This ordering lets flow process
existing checkpoints first while newly emitted judgment checkpoints remain in
the queue until the following logic step. Initial judgment retains the M04
geometry. Final judgment moves the fixed observation/question band into the
scenic safe area so facts, initial action, lens evidence, and final choices stay
visible without overlap. The view exposes content, layout, and state snapshots
for evaluator use.

## Test Coverage

- **Unit tests:** test/test_judgment_system.gd, test/test_choice_commit_control.gd, and test/test_judgment_view.gd.
- **Cumulative result:** 115/115 tests pass across 13 suites after M06.
- **E2E surfaces:** initial/final preselect and commit, intent signals, content/layout snapshots, all 3x3 action combinations, and GameWorld simulation helpers use production paths.

## Gotchas

- Do not let JourneyFlowSystem consume specialist intents or process a newly appended checkpoint in the same logic pass.
- Do not infer a committed action from UI selection state; only C_JudgmentRecord is authoritative.
- Preserve the fixed stage-label bounds and zero glyph spacing so the label does not overlap heading, facts, or reserved tools.
- Final judgment is valid only after the initial action and method lens are committed; do not accept a final preselection from a partial session.
- v0.1.0 Fixgap: size fixed text panels from real font metrics, never from line counts alone. NotoSansSC @20 lays out at a 33px stride (`get_height(20)` 30 + default `line_spacing` 3); the ui_panel_kit NinePatch border art sits ~16-17px inside the panel rect edge, so centered text blocks need >=18px clearance to the panel edge. `test_authored_text_blocks_keep_panel_edge_safety_insets` locks this per label for both methods — line-count-only checks passed the clipped layout before.

## Open Issues

- M07 consumes the immutable initial/final judgment fields when building the travel-note snapshot.
