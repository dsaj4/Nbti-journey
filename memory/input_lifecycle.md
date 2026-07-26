# Input And Lifecycle

## Overview

- **Files:** `scripts/input/input_intent_router.gd`, `scripts/audio/audio_director.gd`, `scripts/ui/pause_overlay.gd`, `scripts/ui/main.gd`, and their scene/test integrations.
- **Components read:** journey phase, intent queue, pause state, and audio state.
- **Components written:** pause and restart-confirmation state through `JourneyFlowSystem`; mute state through `AudioDirector`.
- **Dependencies:** M02 session lifecycle, M03 root-view projection, and named UI atlas metadata.

## Design Decisions

- `InputIntentRouter` is the sole UI-facing queue ingress and rejects non-lifecycle events while paused.
- Pause and restart confirmation live in ECS; the overlay only projects snapshots and emits lifecycle commands.
- Restart requires an explicit request followed by confirmation. Return-title and confirmed restart replace the session and clear pause and mute state.
- `AudioDirector` exclusively applies session mute and pause ducking to the master bus.
- The overlay captures focus before opening, removes hidden controls from the focus graph, and restores only a still-valid prior owner.

## Implementation Notes

GameWorld uses zero delta while paused so lifecycle intents continue through the normal logic DAG without advancing route ink. Persistent tools hide behind the modal overlay, whose full-canvas veil blocks pointer and touch input. Every atlas-backed icon or surface is bound through its named region rather than displaying a whole sheet.

## Test Coverage

- **Unit tests:** router, audio director, pause overlay, journey flow, session factory, and Main integration.
- **Cumulative result:** 174/174 tests pass across 23 suites with zero errors, failures, skips, flaky cases, or orphan nodes.
- **Runtime checks:** target-repository project checks, Godot import, and two-frame headless startup pass; the authoritative `project.godot` bytes are restored after Godot's automatic rewrite.

## Gotchas

- Do not stop all logic processing while paused; lifecycle commands need a zero-delta path through the authoritative systems.
- Capture focus before the overlay becomes visible and never re-grab it on unchanged snapshots.
- Keep visible mute copy semantically consistent between persistent tools and the pause overlay when M09 polishes presentation.

## Open Issues

- M09 owns the final visible wording and three-viewport placement of persistent pause/audio tools.

## v0.1.0 Fixgap: Screen-Touch Test Boundary

- `JourneyMain.simulate_screen_touch()` is the single evaluator-facing touch seam. Production authorization reads `OS.get_cmdline_user_args()` for `--e2e`; rejected and malformed calls never reach the viewport.
- Accepted calls construct `InputEventScreenTouch` with position, pressed state, index, and window ID, then use `Viewport.push_input()` so `_input`, `gui_input`, button handling, the router, and ECS flow remain the real path.
- Independent verification passed the full `209/209` unit suite. The Evaluator still owns the final title-to-note journey driven only by press/release touch pairs.
