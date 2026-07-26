# Gap Plan

## Source Evaluation

- Result: reject
- Iteration: `20260726T033137Z_v0.1.0`
- Source event: `2026-07-26T03:31:37Z`
- Generated at: `2026-07-26T03:40:04Z`

## Critical Issues

### C1. Complete the persistent-tools visual contract for every primary view
- **Source:** evaluation.json
- **Execution:** main-agent-direct
- **Finding:** `[visual-binding] pause_audio_icons is used by TitleView, PrologueView, JourneyMapView, GuideEncounterView, and JudgmentView but its Visual Asset Contract is scoped only to PauseOverlay.`
- **Visual checks:** `TitleView`, `PrologueView`, `JourneyMapView`, `GuideEncounterView`, and `JudgmentView`; captures are the scene and frame paths in `.godotmaker/evaluation.json`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Verify the required persistent tools, readable Chinese, fixed layout, and named atlas-region isolation in each primary view.
- **Acceptance blocker:** Every non-procedural current-tag binding in SCENES.md must have a matching scene-scoped ASSETS.md Visual Asset Contract row with runtime size. The global overlay must be documented once for every view in which it is visible, including TravelNoteView so the contract matches runtime truth.
- **Affected files/systems:** `ASSETS.md`, `SCENES.md`; persistent `pause_audio_icons` contract only.
- **Fix approach:** Add explicit scene coverage for the shared 48x48 persistent pause/audio regions without changing asset files or generating new images. Preserve the existing `region_atlas` requirement and visible-label/accessibility semantics.

### C2. Complete scene-scoped bindings for progress, method, route, and note visuals
- **Source:** evaluation.json
- **Execution:** main-agent-direct
- **Finding:** `[visual-binding] Prologue progress marks, JourneyMap held-method emblems, GuideEncounter selected-route map/ink context, and TravelNote landscape/seal do not have complete scene-matching binding coverage.`
- **Visual checks:** `PrologueView`, `JourneyMapView`, `GuideEncounterView`, and `TravelNoteView`; use their current `captures[]`, latest `vqa_calls[].context`, and `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Verify two structural prologue progress states, 56x56 held-method emblems, route-correct encounter map/ink persistence, and the TravelNote landscape and decision seal.
- **Acceptance blocker:** SCENES.md Asset bindings and ASSETS.md Visual Asset Contract must agree on each visible element, concrete runtime path or procedural ownership, runtime size, and readability role.
- **Affected files/systems:** `ASSETS.md`, `SCENES.md`; no runtime assets or game code.
- **Fix approach:** Add the missing procedural progress/route rows and scene-specific contract rows for JourneyMap emblems, GuideEncounter map context, and TravelNote landscape/seal. Reuse only existing manifest assets.

### C3. Define a settled TravelNote capture boundary for touch completion evidence
- **Source:** evaluation.json
- **Execution:** main-agent-direct with evaluator handoff
- **Finding:** `[TravelNoteView] The touch-only journey screenshot is captured before the note reveal settles, omitting the route motif and safety copy from the visual evidence.`
- **Visual check:** `TravelNoteView`; captures `e2e/screenshots/scene_M7_touch_journey.png`, `e2e/screenshots/scene_TravelNoteView.png`, and `e2e/screenshots/scene_TravelNoteView/frame_000.png` through `frame_002.png`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Verify a completed touch state with every note field, route motif, safety statement, commands, and stable reveal visible.
- **Acceptance blocker:** A touch-only completion capture must be taken only after `TravelNoteView` reports its existing `travel_note_reveal` motion complete, so the evidence shows the same settled player-facing completion state as pointer play.
- **Affected files/systems:** `SCENES.md` evidence contract; existing `TravelNoteView.presentation_motion_completed` and `state.motion.active` runtime interface; Evaluator-owned `e2e/` in the next evaluate pass.
- **Fix approach:** Document the deterministic settled-capture precondition. Do not change normal reveal timing and do not edit `e2e/` during fixgap; the next Evaluator must wait for the existing completion signal/state before taking the touch screenshot.

### C4. Define valid non-16:9 evidence for internal viewport capture
- **Source:** evaluation.json
- **Execution:** main-agent-direct with evaluator handoff
- **Finding:** `[TravelNoteView] The nominal 1024x768 evidence PNG is 1024x576 content only, so the required non-16:9 host framing and matte bars are not visually demonstrated.`
- **Visual check:** `TravelNoteView`; capture `e2e/screenshots/scene_TravelNoteView_1024x768.png`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Verify complete non-16:9 presentation with no crop and a stable one-page result.
- **Acceptance blocker:** The 1024x768 host must retain a centered `Rect2(0, 96, 1024, 576)` authored canvas with matte above and below, while all TravelNote content remains complete. GodotMaker's mandated `game.screenshot()` captures the internal content viewport and therefore cannot include external matte pixels.
- **Affected files/systems:** `SCENES.md`, `ASSETS.md`, existing `JourneyMain.content_rect_for_viewport` diagnostics and `test/test_main.gd`; Evaluator capture naming/context in the next evaluate pass.
- **Fix approach:** Preserve the host behavior and document the valid evidence pair: runtime root size plus deterministic content-rect/matte assertions prove framing, while a clearly named 1024x576 internal capture proves content completeness. Do not fake or compose host pixels.

## Major Issues

### J1. Make the persistent master-audio icon and label express one state
- **Source:** evaluation.json
- **Execution:** worker
- **Finding:** `The persistent master-audio control pairs a current-state label with an action glyph, creating ambiguous audio semantics.`
- **Visual checks:** `TitleView` and `PrologueView`; current captures and `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Verify the top-right master-audio control is readable, fixed, and semantically unambiguous.
- **Acceptance blocker:** The visible icon and visible label must describe the same current mute state; tooltip and accessibility name may continue to describe the action triggered by the toggle.
- **Affected files/systems:** `scripts/ui/main.gd`, `test/test_main.gd`; use existing atlas regions in `scenes/main.tscn`.
- **Fix approach:** Keep `有声`/`已静音` as current-state labels and swap icon selection so the unslashed speaker accompanies audible state and the slashed speaker accompanies muted state. Add exact projection and region tests for both states.

### J2. Make restrained JudgmentView atmosphere motion visibly perceptible
- **Source:** evaluation.json
- **Execution:** worker
- **Finding:** `JudgmentView atmospheric drift is not perceptible across the supplied four-frame sequence.`
- **Visual check:** `JudgmentView`; captures `e2e/screenshots/scene_JudgmentView_atmosphere/frame_000.png` through `frame_003.png`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Verify calm fog/light drift is visibly present across the frame sequence while fixed text and controls remain stable and readable.
- **Acceptance blocker:** M8 and the JudgmentView scene contract require restrained but observable fog/light feedback. Motion must remain clipped to the scenic region, avoid flashes or moving contrast behind text, and never alter layout.
- **Affected files/systems:** `scripts/ui/judgment_view.gd`, `test/test_judgment_view.gd`; no new assets.
- **Fix approach:** Increase bounded scenic-only offset/opacity modulation just enough to be visually distinguishable at the mandated 0.5-second capture cadence, retain the long cycle and low contrast, and tighten unit bounds around the authored constants.

## Gameplay Issues

### G1. Remove ambiguity from the persistent master-audio control
- **Source:** evaluation.json
- **Finding:** `The top-right master-audio control mixes a current-state label with an action glyph, making its meaning ambiguous.`
- **Related task:** J1 owns the runtime and test fix.

### G2. Preserve perceptible but restrained judgment feedback
- **Source:** evaluation.json
- **Finding:** `The supplied JudgmentView atmosphere frames do not make the intended drift visibly perceptible.`
- **Related task:** J2 owns the runtime and test fix.

### G3. Prove responsive framing without fabricating matte pixels
- **Source:** evaluation.json
- **Finding:** `The 1024x768 host framing and matte bars are not directly shown by the current 1024x576 content-only capture.`
- **Related task:** C4 owns the evidence-contract clarification; the next Evaluator owns fresh `e2e/` evidence.

## Task Status

| # | Task | Source | Status | Notes |
|---|------|--------|--------|-------|
| C1 | Complete persistent-tools visual contract | evaluation | verified | ASSETS/SCENES now cover the shared overlay on every primary view |
| C2 | Complete progress, method, route, and note bindings | evaluation | verified | Scene-scoped file/procedural rows and runtime sizes added |
| C3 | Define settled TravelNote touch capture boundary | evaluation | verified | SCENES requires existing reveal-complete signal/state before capture |
| C4 | Define valid non-16:9 internal-capture evidence | evaluation | verified | Geometry assertions plus honestly named internal content capture |
| J1 | Align master-audio icon and state label | evaluation | verified | Audible and muted states now pair matching labels and glyphs; focused tests and native VQA passed |
| J2 | Make JudgmentView atmosphere perceptible | evaluation | verified | 7.2s scenic-only drift calibrated at 2 FPS; 17/17 focused tests, build, and native VQA passed |
| G1 | Remove persistent audio ambiguity | evaluation | verified | grouped with verified J1 |
| G2 | Preserve perceptible restrained feedback | evaluation | verified | grouped with verified J2 |
| G3 | Prove responsive framing honestly | evaluation | verified | grouped with verified C4; Evaluator owns fresh evidence |
