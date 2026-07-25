# Memory: NBTI Journey

<!-- Cross-tag accumulating notebook. Append-only across the project lifetime. -->

## System Index

<!-- One entry per implemented system/module, linked to memory/{name}.md. -->

- [content_and_eligibility](memory/content_and_eligibility.md) - UTF-8 content repository and deterministic single-card scene eligibility.
- [journey_session](memory/journey_session.md) - GECS session archetype, legal phase reducer, queue consumption, and reset lifecycle.
- [route_ink](memory/route_ink.md) - Deterministic normalized route geometry, cumulative-length reveal, and reset-stable presentation.
- [judgment](memory/judgment.md) - Judgment intent ownership, immutable commits, checkpoint handoff, and snapshot-only choice presentation.
- [method_lens](memory/method_lens.md) - Eligibility-gated method activation, exact-key lens reveal, and shared method/evidence projection.
- [route_outcome](memory/route_outcome.md) - Final-action-only route materialization, persistent neutral feedback, and explicit completion handoff.
- [travel_note](memory/travel_note.md) - Deterministic session-derived note snapshots and a fixed single-screen projection.
- [entry_flow](memory/entry_flow.md) - Title, two-beat prologue, route selection, guide reward, and route-travel handoff into the shared scene.
- [input_lifecycle](memory/input_lifecycle.md) - Unified UI intent ingress, authoritative pause/reset state, focus restoration, and master audio policy.
- [presentation](memory/presentation.md) - Final asset binding, fixed-canvas Chinese UI projection, restrained transitions, and runtime visual QA findings.
- [audio_and_timing](memory/audio_and_timing.md) - Gesture-gated procedural audio, semantic cue edges, pause/mute policy, and a non-blocking active-time budget probe.

## Discoveries

- 2026-07-24: Godot 4.7 parses the frozen Chinese JSON correctly through FileAccess and JSON; repository getters must return defensive deep copies.
- 2026-07-24: A queued-for-free GECS entity keeps its node name until the frame ends; rename the retiring session before World removal so its replacement retains the stable JourneySession path.

## What Worked

## What Failed

## Engine Quirks

- **Deferred entity deletion and names**: World.remove_entity() queues the old node for deletion. Rename that node first, but let World perform removal; manually detaching it bypasses GECS lifecycle cleanup.

## Workarounds

## Reviewer Triage Log

<!-- REJECT and SKIP findings are recorded here with timestamp, tag, severity,
     rationale, and citation when required. -->

### 2026-07-25T16:54:09Z — v0.1.0 — pause_audio_icons atlas binding
- **Finding:** The `pause_audio_icons` regions are duplicated as hardcoded `Rect2` values rather than read from the authoritative `pause_audio_icons.json`. The coordinates currently match, but runtime bypasses the declared atlas-metadata contract.
- **Severity:** minor
- **Decision:** SKIP
- **Reason:** The current scene and runtime-created unmute icon bind exact named `AtlasTexture` regions whose coordinates match the generated metadata, and tests expose those bindings. Loading immutable atlas JSON at runtime would add scope without changing visible or interactive behavior; retain the drift risk for a later asset-binding automation pass.
- **Citation:** `memory/presentation.md` "Atlas usage" gotcha and `ASSETS.md` row `pause_audio_icons`.

## Component Design Decisions

- **EligibilitySnapshot**: eligibility evaluates each held method independently; presentation copy is looked up only after capability coverage succeeds and can never grant access.

## System Interaction Patterns

- **Typed flow events**: UI requests and specialist-system checkpoints use distinct event kinds. JourneyFlowSystem is the sole writer of phase, route, inventory, and scene progress and consumes each queue entry once.
- **Specialist event ownership**: JudgmentSystem consumes only `judgment_intent`; JourneyFlowSystem consumes only `ui_intent` and `checkpoint`. Every system retains foreign events in their original order.
- **Next-step checkpoint handoff**: A specialist appends its checkpoint after applying domain state. JourneyFlowSystem consumes it on the next normal logic step so committed state is observable before the phase changes.
- **Exact-key UI projection**: Method-card, evidence, and judgment views project lens content only when the complete repository-authored key set matches the active method and scene; partial or stale keys clear the projection.
- **Final-action-only routing**: RouteOutcomeSystem materializes a route mark from `JudgmentRecord.final_action` alone. Keep/change wording is presentation-only and cannot affect route state.
- **Snapshot-persistent feedback**: Route feedback remains visible after its one-shot completion request and hides only when a subsequent ECS snapshot leaves the route-outcome phase.
- **Authoritative alternate-route identity**: Travel-note copy resolves the unchosen guide from `unchosen_guide_id`; it never infers the answer by selecting the only other method definition.
- **Focus-stable snapshot projection**: A valid travel-note snapshot initializes command focus only when the view transitions from invalid to valid, so repeated ECS projection does not steal the player's current focus.
- **Phase-exclusive root views**: Main projects every normal journey phase to exactly one fixed root view. Route choice remains local until confirmation, and guide reward copy is projected from the committed guide/method pair without granting eligibility.
- **Lifecycle input boundary**: InputIntentRouter is the only UI-facing queue ingress. While paused it rejects gameplay events and admits only pause, confirmation, reset, title, and mute lifecycle commands.
- **Pause-aware system stepping**: GameWorld continues zero-delta logic while paused so lifecycle intents remain responsive without advancing route ink or other time-driven presentation state.

## DAG Ordering Issues
