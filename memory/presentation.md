# Presentation

## Overview

- **Files:** `scenes/main.tscn`, `scenes/ui/*.tscn`, `scenes/views/*.tscn`, `scripts/ui/*.gd`, `scripts/presentation/route_ink_presenter.gd`
- **Components read:** journey snapshots projected by `Main`, route ink progress, judgment and travel-note presentation state
- **Components written:** none; presentation emits typed intents and keeps transient visual state only
- **Dependencies:** `GameWorld`, `InputIntentRouter`, content repository copy, final runtime assets declared in `ASSETS.md`

## Design Decisions

- **Fixed authored canvas:** Every view is composed at `1280x720`; Godot `canvas_items` scaling with `keep` aspect preserves layout and uses matte space on non-16:9 windows.
- **Manifest-only visuals:** Runtime scenes bind only final paths from `ASSETS.md`; source generations, curation candidates, prompts, and reference screenshots remain tooling evidence.
- **External generation provenance:** Visual assets use the `gpt-image-2-style-library` external script adapter with model `gpt-image-2`; M09 consumes the accepted outputs without regenerating them.
- **State-driven restraint:** Route ink, node breathing, card/stamp feedback, evidence reveal, fog light, and note reveal animate presentation state without changing ECS outcomes or layout geometry.

## Implementation Notes

`Main` maps each authoritative journey phase to one root view and reapplies a defensive snapshot. Views use fixed regions and the bundled CJK font so dynamic Chinese content cannot move surrounding controls. Visual feedback is local and repeatable, while gameplay choices continue through typed intents into the ECS-owned journey state.

## Test Coverage

- **Unit tests:** M09 focused run passed `79/79`; the integrated suite passed `185/185` across 23 suites, including layout, asset binding, animation lifecycle, and snapshot projection checks.
- **E2E coverage:** Build-stage runtime screenshot sequences cover title, both prologue beats, map, guide, judgment, and travel note; the Evaluator-owned `e2e/` suite remains deferred to the evaluation stage.

## Discoveries

- Godot viewport capture can return the scaled 16:9 content surface rather than surrounding window matte; non-16:9 keep-aspect behavior therefore needs deterministic content-rect assertions in addition to screenshots.
- Long Chinese copy needs explicit text regions and wrapping checks at authored size; nominally visible controls can still hide text when theme contrast or parent clipping is wrong.

## Gotchas

- **Decorative center seams:** Keep paper folds and strong vertical motifs outside body-copy columns; they can remain visually attractive while making text look crossed out.
- **Repeated snapshot projection:** Animations must key off phase or state edges, not every projected frame, otherwise one-shot reveals restart continuously.
- **Atlas usage:** Bind named `AtlasTexture` regions from metadata rather than displaying complete UI atlases.

## Open Issues

- Independent Evaluator screenshots and current-tag E2E scenarios are still required before release verification.
- Audio feedback and the record-only journey timing probe belong to M10 and are intentionally separate from visual presentation.

## v0.1.0 Fixgap: Persistent Visual State

- Prologue progress uses three opaque structural encodings inside the existing fixed rectangles: outline-only for upcoming, outline plus center bar for current, and solid fill for completed. Both beats retain identical geometry.
- Guide encounters now retain the committed origin-to-guide route segment behind guide, copy, card, and commands. The line ignores mouse/focus input and clears on invalid snapshots.
- Worker and independent native VQA both passed the two prologue states and all four guide/phase variants without adding or regenerating assets. The external `gpt-image-2-style-library -> gpt-image-2` provider lock remains authoritative for future visual material.

## v0.1.0 Fixgap: Persistent Audio State Semantics

- Persistent audio labels and icons both describe the current state: the audible label uses the unslashed `unmute` atlas region, while the muted label uses the slashed `mute` region.
- Tooltip and accessibility copy continue to describe the action triggered by the control, keeping visible state and available action unambiguous.
- Exact projection and atlas-region tests protect both states from semantic reversal and whole-sheet leakage without changing toolbar geometry, focus, theme, or lifecycle routing.
- Focused tests passed `15/15`, and native VQA passed both live TitleView states without overlap, clipping, or atlas leakage.

## v0.1.0 Fixgap: Perceptible Scenic Atmosphere

- JudgmentView retains a `7.2s` cycle while fog and inverse-light layers move in opposite directions inside the clipped `704x720` scenic region; the information column never moves.
- Fog drift is bounded to `+/-42px` with `4%-10%` opacity, while inverse light is bounded to `+/-26px` with `3%-8%` opacity. Sine position plus cosine opacity avoids a static-looking first sample without producing a flash.
- Exact half-second samples, extrema, inactive reset, and layout invariance are unit-covered. The focused suite passed `17/17`, the headless build passed, and native four-frame VQA passed.
- No asset was added or regenerated; the external `gpt-image-2-style-library -> generate_image.py -> gpt-image-2` route remains the only future visual-generation path.

## v0.1.0 Fixgap: Perceptible Journey Nodes

- Selectable JourneyMap guide nodes use a `2.4s` sinusoidal opacity cycle with a `0.60` floor so the breathing remains calm but reads at the Evaluator's `0.5s` capture cadence.
- In selection state, apply the motion through both selectable guide icons' `self_modulate`; in route-travel state, project the same restrained cycle through the current-marker icon as required by `SCENES.md` [v0.1.0-M8]. Bounds, labels, information band, commands, and persistent tools remain fixed while route ink advances independently.
- Unit coverage owns exact extrema, half-second samples, cycle wrap, stable targets, repeated-snapshot continuity, and inactive-guide reset behavior. Worker-focused tests passed `6/6`, the headless build passed, and native three-frame VQA passed.
- No asset was added or regenerated; future visual material remains locked to `gpt-image-2-style-library -> generate_image.py -> gpt-image-2`.
- Independent verification passed the focused build/test checks and both selection-state and route-travel VQA. The route marker stayed about `29x29`, and stable information/tool crops had zero changed pixels.
