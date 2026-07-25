# Route Outcome

## Overview

- **Files:** RouteOutcomeSystem, RouteFeedbackOverlay, JudgmentView integration, and gdUnit coverage.
- **Components read:** C_JourneyPhase, C_JourneyIntentQueue, and C_JudgmentRecord.
- **Components written:** C_RouteOutcome and owned queue entries.
- **Dependencies:** M02 phase ownership, M05 revealed lens state, and M06 immutable final judgment.

## Design Decisions

- RouteOutcomeSystem derives the route mark exclusively from `JudgmentRecord.final_action`; it never reads the initial action, method, change type, score, correctness, or diagnosis.
- Each authored final action maps to one stable route-mark key. Materialization is deterministic and idempotent during `route_outcome` only.
- Keep/change language is built by RouteFeedbackOverlay from authored action labels and has no effect on ECS routing.
- Feedback completion is an explicit one-shot intent. The overlay remains visible until JourneyFlowSystem consumes the resulting checkpoint and publishes the next phase snapshot.

## Implementation Notes

The system runs after MethodLensSystem in the real logic DAG. A final judgment
checkpoint advances flow on the next step, then RouteOutcomeSystem materializes
the mark. A later explicit completion intent appends the route-outcome checkpoint
for another next-step handoff. The fixed overlay uses the final decision stamp at
96x96 and has no timer or auto-hide path.

## Test Coverage

- **Unit tests:** test/test_route_outcome_system.gd, test/test_route_feedback_overlay.gd, and integrated judgment/session suites.
- **Cumulative result:** 115/115 tests pass across 13 suites with zero errors, failures, skips, or orphans.
- **E2E surfaces:** all three route marks, both guides, all nine initial/final combinations, explicit completion, persistent visibility, and fixed layout snapshots.

## Gotchas

- Do not add initial-action or method-dependent branching to RouteOutcomeSystem, even for presentation copy.
- Do not hide feedback immediately when completion is requested; wait for the subsequent ECS phase snapshot.
- Keep route feedback neutral: no score, correctness, reward, failure, or diagnostic language.

## Open Issues

- M07 reads the materialized route mark when composing the deterministic travel-note snapshot.
