# Entry Flow

## Overview

- **Files:** JourneyFlowSystem, RouteInkSystem, GameWorld, Main, TitleView, PrologueView, JourneyMapView, GuideEncounterView, and MethodCardControl.
- **Components read:** journey phase, route choice, method inventory, eligibility state, route ink progress, and audio state.
- **Components written:** queued flow intents, route choice, method inventory, route ink progress, and the accepted user-gesture flag.
- **Dependencies:** M01 capability eligibility, M02 phase ownership, and R1 normalized route geometry.

## Design Decisions

- The playable entry uses exactly two prologue confirmations before the first informed route choice.
- Map preselection is local UI state; only confirmation commits the authored guide, route, alternate guide, and reward method bundle.
- The reward card projects the committed method and guide copy but never fabricates or overrides scene eligibility.
- RouteInkSystem emits one authoritative completion checkpoint, which JourneyFlowSystem consumes on the next normal logic step.
- The accepted title action records the browser-safe audio user gesture without changing the mute preference.

## Implementation Notes

Main projects `title -> prologue_1 -> prologue_2 -> map -> guide_encounter ->
guide_reward -> route_travel -> scar_gate_initial` onto fixed root views. Every
normal phase has exactly one visible view, while route travel reuses the map and
its single Line2D presenter.

## Test Coverage

- **Unit tests:** 20 suites and 153 cumulative cases pass with no errors, failures, skips, flaky cases, or orphan nodes.
- **Runtime checks:** Godot editor import and two-frame headless startup pass in the integrated target repository.
- **E2E-testable interfaces:** real and simulated title, prologue, route selection, guide continuation, reward continuation, and route completion paths share production handlers.

## Discoveries

- A real RouteInkSystem must be registered in GameWorld before travel-note materialization so its checkpoint observes the committed route and preserves the system DAG.

## Gotchas

- Repeated snapshots must not commit map preselection or steal focus.
- Keep guide identity, reward method, and unchosen guide as one validated authored bundle.
- Do not infer scene eligibility from guide reward presentation.

## Open Issues

- M08 owns global focus conventions, pause isolation, restart confirmation, return-title behavior, and mute controls.
