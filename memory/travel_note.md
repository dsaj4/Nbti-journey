# Travel Note

## Overview

- **Files:** `scripts/systems/travel_note_system.gd`, `scripts/ui/travel_note_view.gd`, `scenes/views/travel_note_view.tscn`
- **Components read:** `C_JourneyPhase`, `C_RouteChoice`, `C_MethodInventory`, `C_EligibilityState`, `C_JudgmentRecord`, `C_RouteOutcome`
- **Components written:** `C_TravelNoteSnapshot`
- **Dependencies:** Runs after `RouteOutcomeSystem` in the `logic` group.

## Design Decisions

- **Session state is authoritative:** Every visible field is derived from immutable route, eligibility, judgment, and route-outcome state plus repository-authored content.
- **Alternate identity is explicit:** The unchosen guide is resolved by `unchosen_guide_id`, not by assuming exactly two method definitions exist.
- **Projection stays passive:** `TravelNoteView` accepts a snapshot and emits typed restart or return-title intents; it does not read ECS state or mutate the session.
- **One settled page:** The view uses a fixed `1280x720` canvas and one `1120x630` note surface without scrolling, pagination, clipping, or dynamic font scaling.

## Implementation Notes

`TravelNoteSystem` materializes fields only in the `travel_note` phase after validating the selected guide, method, eligibility copy keys, both judgments, and final route mark. Invalid or partial state clears stale fields. The view validates the complete field contract before showing content and initializes focus only on an invalid-to-valid transition, preserving user-selected focus across repeated ECS snapshots.

## Test Coverage

- **Unit tests:** `test/test_travel_note_system.gd` has 9 cases covering both routes, neutral summary text, authoritative alternate-guide resolution, deterministic defensive snapshots, invalid-state clearing, queue ownership, real DAG integration, and reset behavior.
- **View tests:** `test/test_travel_note_view.gd` has 8 cases covering fixed geometry, exact field projection, command intents, invalid snapshots, focus stability, longest-copy fit, resource bindings, and ownership boundaries.
- **Cumulative regression:** 132/132 gdUnit cases pass across 15 suites.
- **E2E coverage:** Deferred to the Evaluator-owned `e2e/` suite after the full playable flow is integrated.

## Discoveries

- Reapplying the same valid snapshot every frame can steal focus unless initialization is gated on the validity transition.
- Resolving an alternate guide by scanning for the only other method breaks as soon as unrelated methods are added.

## Gotchas

- **Do not infer the unchosen guide:** Resolve the authoritative route ID and reject missing or self-referential IDs.
- **Keep field copies defensive:** Both system getters and view snapshots return deep copies so callers cannot mutate ECS-owned state.
- **Update DAG assertions together:** Adding a logic system changes historical system-count and ordering tests across multiple suites.

## Open Issues

- Full runtime screenshot comparison and end-to-end command behavior remain part of M09 and the Evaluator stage.
