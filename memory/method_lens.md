# Method Lens

## Overview

- **Files:** MethodLensSystem, MethodCardControl, EvidenceRevealLayer, JudgmentView, and gdUnit coverage.
- **Components read:** C_JourneyPhase, C_JourneyIntentQueue, C_MethodInventory, C_EligibilityState, C_SceneProgress, and C_LensPresentationState.
- **Components written:** C_LensPresentationState and owned queue entries.
- **Dependencies:** M01 content and eligibility contracts, M02 phase ownership, and M04 immutable initial judgment.

## Design Decisions

- MethodLensSystem exclusively consumes `lens_intent` events and preserves foreign events in their original order.
- Activation requires one held method to be independently eligible for the active scene. Presentation copy never grants access.
- Activation stores the exact repository copy keys without revealing evidence. Reveal is a separate idempotent intent and appends its completion checkpoint for the next normal logic step.
- MethodCardControl, EvidenceRevealLayer, and JudgmentView only project immutable snapshots and emit intents; they do not access GameWorld or mutate ECS state.
- 问隙 and 验痕 share one 260x360 card tree and one two-slot evidence tree. Their reason, observation, question, emblem, and evidence pair differ only through repository-backed keys and asset bindings.

## Implementation Notes

JudgmentView preserves the M04 fact and initial-choice geometry, then hides and disables the original choice controls during lens phases. Exact method, scene, and copy-key matching clears partial or stale projections before any reason or evidence becomes visible. The evidence union stays within 420x220 inside the fixed 420x260 reveal layer.

The 20px NotoSansSC observation copy needs a 104px slot for the longest authored three-line string. Label line-count assertions protect this fit without changing the fixed outer band geometry.

## Test Coverage

- **Unit tests:** test/test_method_lens_system.gd, test/test_method_card_control.gd, test/test_evidence_reveal_layer.gd, and test/test_judgment_view.gd.
- **Cumulative result:** 89/89 tests pass across 11 suites, with zero errors, failures, skips, or orphans.
- **E2E surfaces:** activation, reveal, content/layout snapshots, intent signals, both method variants, invalid snapshots, fixed bounds, and production GameWorld handoff paths.

## Gotchas

- Do not combine capabilities across multiple insufficient methods; eligibility remains a per-card coverage check.
- Do not infer lens content from method IDs in UI code. Require the complete repository-authored key set for the active scene.
- Do not collapse activation and reveal into one command. The intermediate reason state is part of the authored interaction.
- Keep initial judgment visible as retained context in lens snapshots, but keep its controls hidden and non-interactive.

## Open Issues

- M06 extends JudgmentView with final preselection, final commit, and route feedback driven only by `final_action`.
