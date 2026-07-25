# Audio And Timing

## Overview

- **Files:** `scripts/audio/audio_director.gd`, `scripts/diagnostics/journey_timing_probe.gd`, `scripts/ui/main.gd`, `scenes/main.tscn`
- **Components read:** the authoritative session snapshot, including phase, route, method inventory, judgment state, pause, mute, and the first user-gesture flag
- **Components written:** `C_AudioState.muted` only through the existing lifecycle path; timing remains diagnostic and writes no gameplay state
- **Dependencies:** `GameWorld`, `JourneyFlowSystem` phase constants, the Master audio bus, and the fixed main-scene projection loop

## Design Decisions

- **Procedural fallback only:** All seven file-backed audio rows remain `deferred` in `ASSETS.md`. M10 creates one ambience stream and six cue classes as deterministic in-memory `AudioStreamWAV` data; it does not fabricate `.ogg` or `.wav` files.
- **Gesture-gated playback:** Audio unlocks only after the authoritative `user_gesture_received` flag is set by the Start command. Muting or opening lifecycle controls on the title screen does not unlock playback.
- **Semantic edges, not frames:** Cues correspond to route commitment, method acquisition, route travel, evidence reveal, initial judgment, final judgment, and travel-note entry. Reprojecting an unchanged snapshot never replays a cue.
- **Session-local idempotency:** A new session `entity_id` clears played-edge keys and per-session counts. Lifetime counts remain available for diagnostics, while title state stops ambience without revoking the browser gesture unlock.
- **Non-blocking budget probe:** Timing begins on entry to `prologue_1`, ends on entry to `travel_note`, and records wall, active, and paused milliseconds. The target is strict active time `< 240000`; the result is never shown as a countdown and never changes completion behavior.

## Runtime Policy

`AudioDirector` generates mono 16-bit PCM at 16 kHz. The ambience is an 8-second low-density loop at `-28 dB`; six short cue streams use distinct envelopes and timbres at `-14 dB`. Pause applies `-12 dB` relative ducking to the captured Master bus volume, mute remains orthogonal, and the original bus state is restored when the director leaves the tree.

`JourneyTimingProbe` uses monotonic tick observations in production and injectable timestamps in tests. Negative injected deltas clamp to zero. Pause accounting applies to the interval following the previously observed pause state, and one completion record is emitted per session.

## Integration Pattern

`JourneyMain.apply_snapshot()` sends the same defensive, authoritative snapshot to both systems on every projection pass. Neither system reads UI labels or private ECS components. Their diagnostic snapshots are exposed through the existing main projection for tests and later evaluation, without adding player-facing controls.

## Test Coverage

- **Focused tests:** `24/24` passed across audio, timing, and main-path integration suites.
- **Integrated tests:** `197/197` passed across 24 suites with zero failures, skips, flaky cases, or orphan nodes.
- **Covered edges:** pre-gesture silence, six cue classes and two judgment stamps, repeated-snapshot deduplication, fresh-session reset, pause ducking, mute independence, defensive snapshots, strict budget boundary, pause exclusion, non-monotonic input, and one-shot completion recording.
- **M11 regression:** `8/8` timing tests and `26/26` focused audio/timing/main tests passed after adding same-entity `travel_note -> title -> prologue_1` reset coverage.

## Gotchas

- Do not infer cue events from animation completion or button callbacks. Audio follows authoritative snapshot edges so keyboard, touch, mouse, and test-driven paths remain equivalent.
- Do not replace deferred audio rows with empty files. A future file-backed implementation must update `ASSETS.md` provenance and preserve the same cue IDs and gesture policy.
- Do not turn the timing probe into a game rule. The `<240000 ms` result is production evidence for pacing, not a loss condition or visible pressure mechanic.
- Treat `title` as a timing lifecycle boundary before idle or terminal-state early returns. This keeps the public snapshot contract restartable even when a caller reuses the same entity id.

## Open Issues

- Browser-specific autoplay behavior and perceptual loudness still require the Evaluator's Web pass on a real output device.
- File-backed authored audio may replace the procedural streams in a later tag, but only with explicit asset provenance and regression coverage for the current semantic contract.
