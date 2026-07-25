# Journey Session

## Overview

- **Files:** session components, JourneySession, JourneySessionFactory, GameWorld, JourneyFlowSystem, and the Main/GameWorld scenes.
- **Components read:** C_JourneyIntentQueue, route, inventory, scene, and eligibility state.
- **Components written:** phase, route choice, method inventory, scene progress, and eligibility state.
- **Dependencies:** M01 ContentRepository and MethodEligibilitySystem.

## Design Decisions

- One JourneySession entity owns every mutable run field.
- UI intents and completion checkpoints are distinct typed events.
- Route commitment validates the two authored guide/reward bundles, while scene access still comes only from M01 capability coverage.
- Restart and return-title replace the entity instead of selectively clearing fields.

## Implementation Notes

JourneyFlowSystem provides a deterministic reducer and a real GECS logic
system. GameWorld processes the named logic group, exposes bounded simulation
helpers, and replaces a session only after the flow emits a reset request.

## Test Coverage

- **Unit tests:** test/test_journey_flow_system.gd and test/test_journey_session_factory.gd; 12 M02 cases, 24 cumulative.
- **E2E coverage:** evaluator can enqueue the same public intents/checkpoints and read get_session_snapshot().

## Discoveries

- The outgoing entity must be renamed before World removal because queue-free is deferred and a same-name replacement would otherwise be auto-renamed.

## Gotchas

- Never call remove_child() before World.remove_entity(); GECS owns entity cleanup.
- Process the logic group explicitly because grouped systems are skipped by an ungrouped World process call.

## Open Issues

- Specialist judgment, lens, outcome, and note systems populate their reserved components in later tasks.
