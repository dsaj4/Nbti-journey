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
- 2026-07-28: Godot 4.7 editor saves rewrite `res://` autoloads to `uid://` form and drop `window/stretch/aspect` plus instance-node `visible = false` overrides; restore the semantic lines only (keep UID/`unique_id` churn) and never open the editor afterward — headless `--quit`/gdUnit/E2E runs do not rewrite `project.godot`.
- 2026-07-28: Label text blocks measure `line_count * (font.get_height(size) + line_spacing)` (default spacing 3); the ui_panel_kit NinePatch inner border line sits ~16-17px inside the rect edge, so text panels gate at >=18px block-to-edge clearance.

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

### 2026-07-26T02:27:36Z - v0.1.0 - touch authorization regression coverage
- **Finding:** Both authorization cases override the production predicate with hard-coded results. The rejection test remains green if the real `OS.get_cmdline_user_args().has("--e2e")` guard is weakened. Add exact and near-miss argument coverage through a pure predicate or a subprocess launched with and without `--e2e`.
- **Severity:** minor
- **Decision:** SKIP
- **Reason:** C1 intentionally keeps the production guard as one direct OS-argument check and independently verifies its exact source shape. The next Evaluator round launches through godot-e2e with real `--e2e` arguments and will exercise the enabled production predicate; adding a second parsing abstraction now would only support this unit test.
- **Citation:** `GAP.md` C1/G1 and `memory/input_lifecycle.md` "v0.1.0 Fixgap: Screen-Touch Test Boundary".

### 2026-07-26T02:27:36Z - v0.1.0 - progress-mark rendered regression coverage
- **Finding:** The progress-mark regression test asserts self-reported shape names and alpha, but never observes the draw signal or rendered output. Removing the draw connection or style-box calls would leave it green. Add a small rendered-pixel/mask comparison between both beats or equivalent observable draw coverage.
- **Severity:** minor
- **Decision:** SKIP
- **Reason:** J1 already has worker and independent runtime-native VQA over both live rendered beats, while unit tests own deterministic geometry and state semantics. A pixel-mask unit assertion would duplicate the visual gate and couple tests to anti-aliasing details.
- **Citation:** `GAP.md` J1 and `memory/presentation.md` "v0.1.0 Fixgap: Persistent Visual State".

### 2026-07-26T02:27:36Z - v0.1.0 - guide-route predicate isolation coverage
- **Finding:** The invalid-pairing test changes both `route_id` and `method_ids`, so it cannot independently catch removal of known route/guide consistency or one-method validation. Add one invalid snapshot per predicate; also cover a same-instance switch between both valid routes.
- **Severity:** minor
- **Decision:** SKIP
- **Reason:** J2's shipped behavior is already covered across both committed routes, encounter/reward phases, unknown phases/routes, invalid clearing, canonical geometry, and independent four-state VQA. Same-session route switching is not a legal journey transition, so the suggested cases are useful future hardening rather than a current behavior gap.
- **Citation:** `GAP.md` J2 and `memory/route_ink.md` "v0.1.0 Fixgap: Canonical Route Prefixes".

### 2026-07-26T11:27:40Z - v0.1.0 - persistent-tools focus entry
- **Finding:** Persistent pause/audio buttons become focusable but no control receives initial focus or focus after tools are restored. Keyboard and assistive-technology users can have no active entry point to reach the mute action. The tests assert `FOCUS_ALL` but do not exercise a focus owner.
- **Severity:** major
- **Decision:** REJECT
- **Reason:** Focus ownership belongs to the active primary view, not the persistent toolbar. `TitleView` defers focus to Start on activation, while `PauseOverlay` captures and restores the exact valid prior owner; the M7 E2E path asserts initial title focus and keyboard traversal through the pause controls.
- **Citation:** `MEMORY.md` System Index entry `input_lifecycle`, linked `memory/input_lifecycle.md` Design Decisions (capture focus before opening and restore only a valid prior owner).

### 2026-07-26T13:05:34Z - v0.1.0 - JourneyMap active-motion unit observation
- **Finding:** Active-state tests assert reported `motion.opacity` and targets, but directly inspect guide `self_modulate.a` only after inactive reset; `CurrentMarker` alpha and `is_processing()` are not asserted, so a projection or scheduling regression could evade the focused unit suite.
- **Severity:** minor
- **Decision:** SKIP
- **Reason:** The gap is valid hardening, but this fixgap round already observed the real selection icons and route-travel current marker through independent runtime captures and native VQA, including stable bounds and fixed UI crops. Adding another implementation-coupled projection assertion would duplicate the current visual gate without changing shipped behavior.
- **Citation:** `GAP.md` C1/G1 Verification Notes and `memory/presentation.md` "v0.1.0 Fixgap: Perceptible Journey Nodes".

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
