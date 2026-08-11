# NBTI Journey - Runtime Structure

<!-- End-of-tag architecture snapshot derived from the finalized PLAN.md. -->

**Tag:** v0.1.0

## Dimension: 2D

The game uses a fixed `1280x720` virtual canvas. Godot `Control` scenes own
layout and presentation; GECS entities own all journey, method, judgment, and
result state. There is no world-space player, movement physics, combat entity,
or free camera in this tag.

## Architecture Decisions

- **ECS is authoritative:** view nodes emit typed intents and render immutable snapshots; no `Control` node is the source of a committed route or judgment.
- **Content is data, relationships are derived:** UTF-8 JSON defines methods, scene requirements, and authored presentation copy. `MethodEligibilitySystem` computes capability coverage and never reads a method/scene whitelist. This implements [v0.1.0-M2] through M01.
- **One session entity:** a single `JourneySession` entity carries the current run. Restart destroys/recreates that entity, so no committed field can leak across runs (M02, M07, M08).
- **Authored UI tree:** views and visual layers are authored in `.tscn`; materialization systems bind data to existing nodes instead of creating/deleting UI during play. Route ink updates one existing `Line2D` (R1).
- **One writer per component:** the ownership table below is normative. Cross-system behavior uses intents or derived snapshots rather than shared writes.
- **Deterministic simulation seams:** every logic system exposes a `simulate_*()` path with no scene-tree dependency for gdUnit coverage and evaluator setup.

## Input Actions

| Action | Keys / source | Runtime intent |
|--------|---------------|----------------|
| `ui_focus_next` | `Tab` | Move focus through the current view in documented order |
| `ui_left`, `ui_right`, `ui_up`, `ui_down` | Arrow keys | Move within route or choice groups |
| `ui_accept` | `Enter`, `Space` | Preselect the focused option or activate the focused command |
| `ui_cancel` | `Esc` | Open/close pause; close confirmation before pause |
| GUI press | Mouse primary / touch tap | Same typed intent as keyboard activation |

No drag gesture or gameplay-specific InputMap action is required. A global
mute icon is focusable and touchable; its activation is handled as a UI command
rather than a hidden keyboard shortcut.

## Component Registry

All component files are pure data (`RefCounted` component classes with typed
fields); they contain no transitions, rendering, file IO, or node access.

### Session Components

| Component | Field | Type | Default | Description |
|-----------|-------|------|---------|-------------|
| `JourneyPhase` | `phase_id` | `StringName` | `&"title"` | Current legal phase in the fixed v0.1.0 transition table |
| `JourneyPhase` | `entered_at_ms` | `int` | `0` | Monotonic phase-entry timestamp for animation/timing only |
| `JourneyIntentQueue` | `items` | `Array[Dictionary]` | `[]` | Typed UI intents consumed once in schedule order |
| `RouteChoice` | `guide_id` | `StringName` | `&""` | Selected guide (`azen` or `liqing`) |
| `RouteChoice` | `route_id` | `StringName` | `&""` | Selected map route |
| `RouteChoice` | `unchosen_guide_id` | `StringName` | `&""` | Deterministic unvisited guide evidence |
| `MethodInventory` | `method_ids` | `Array[StringName]` | `[]` | Zero or one non-consumable method in v0.1.0 |
| `SceneProgress` | `scene_id` | `StringName` | `&""` | Current scene; only `scar_gate` is legal this tag |
| `SceneProgress` | `completed` | `bool` | `false` | True only after final judgment is committed |
| `PauseState` | `paused` | `bool` | `false` | Blocks non-pause intents while an overlay is open |
| `PauseState` | `restart_confirmation_open` | `bool` | `false` | Requires a second explicit command before reset |
| `AudioState` | `muted` | `bool` | `false` | Session-only master mute preference |
| `AudioState` | `user_gesture_received` | `bool` | `false` | Web audio gate opened by the first activation |

### Judgment And Result Components

| Component | Field | Type | Default | Description |
|-----------|-------|------|---------|-------------|
| `JudgmentRecord` | `scene_id` | `StringName` | `&""` | Scene whose action set is being used |
| `JudgmentRecord` | `pending_action` | `StringName` | `&""` | Current preselection; never result evidence |
| `JudgmentRecord` | `initial_action` | `StringName` | `&""` | First committed action; immutable until reset |
| `JudgmentRecord` | `method_id` | `StringName` | `&""` | Single used method |
| `JudgmentRecord` | `final_action` | `StringName` | `&""` | Final committed action; immutable until reset |
| `EligibilitySnapshot` | `scene_id` | `StringName` | `&""` | Scene evaluated against the inventory |
| `EligibilitySnapshot` | `eligible_method_ids` | `Array[StringName]` | `[]` | Independently eligible held methods |
| `EligibilitySnapshot` | `reason_copy_keys` | `Dictionary` | `{}` | Eligible method id to authored reason key |
| `LensPresentationState` | `reason_key` | `StringName` | `&""` | Authored reason copy key |
| `LensPresentationState` | `observation_key` | `StringName` | `&""` | Authored observation copy key |
| `LensPresentationState` | `question_key` | `StringName` | `&""` | Authored question copy key |
| `LensPresentationState` | `revealed` | `bool` | `false` | Enables evidence layer and final judgment |
| `RouteInkProgress` | `route_id` | `StringName` | `&""` | Route whose authored curve is active |
| `RouteInkProgress` | `normalized_progress` | `float` | `0.0` | Clamped `0.0..1.0` visible progress |
| `RouteInkProgress` | `complete` | `bool` | `false` | Emits one completion transition |
| `RouteOutcome` | `final_action` | `StringName` | `&""` | Copy of the only routing input |
| `RouteOutcome` | `route_mark_key` | `StringName` | `&""` | Presentation key for the final route mark |
| `TravelNoteSnapshot` | `fields` | `Dictionary` | `{}` | Read-only localized field keys/values derived from run state |

### Content Components

| Component | Field | Type | Default | Description |
|-----------|-------|------|---------|-------------|
| `MethodDefinition` | `method_id` | `StringName` | `&""` | Stable method content id |
| `MethodDefinition` | `capabilities` | `Array[StringName]` | `[]` | Controlled capability set; contains no scene ids |
| `SceneRequirement` | `scene_id` | `StringName` | `&""` | Stable scene content id |
| `SceneRequirement` | `acceptable_requirements` | `Array[Array]` | `[]` | OR-list of AND capability sets; contains no method ids |
| `MethodSceneCopy` | `copy_key` | `StringName` | `&""` | Presentation-only method/scene copy key |
| `MethodSceneCopy` | `method_id` | `StringName` | `&""` | Content lookup dimension, not an eligibility whitelist |
| `MethodSceneCopy` | `scene_id` | `StringName` | `&""` | Content lookup dimension, not an eligibility whitelist |

## Write Ownership

| Component / data | Sole writer | Readers |
|------------------|-------------|---------|
| `JourneyIntentQueue` | `InputIntentRouter` | all logic systems (consume only their intent types) |
| `JourneyPhase`, `RouteChoice`, `MethodInventory`, `SceneProgress`, `PauseState` | `JourneyFlowSystem` | eligibility, judgment, route ink, presentation, timing |
| `AudioState` | `AudioDirector` | presentation and audio buses |
| `EligibilitySnapshot` | `MethodEligibilitySystem` | flow, lens, presentation, travel note |
| `JudgmentRecord` | `JudgmentSystem` | lens, route outcome, travel note, presentation |
| `LensPresentationState` | `MethodLensSystem` | flow and presentation |
| `RouteOutcome` | `RouteOutcomeSystem` | flow, travel note, presentation |
| `RouteInkProgress` | `RouteInkSystem` | `RouteInkPresenter`, flow |
| `TravelNoteSnapshot` | `TravelNoteSystem` | presentation only |
| immutable content definitions | `ContentRepository` during startup | eligibility, lens, presentation |

## System Schedule

### Phase: Input

| Order | System / service | Reads | Writes | Creates Node | Requires Node |
|-------|------------------|-------|--------|--------------|---------------|
| 1 | `InputIntentRouter` | Godot GUI/input events, `PauseState` | `JourneyIntentQueue` | none | active view root |

### Phase: Logic

| Order | System | Reads | Writes | Creates Node | Requires Node |
|-------|--------|-------|--------|--------------|---------------|
| 10 | `MethodEligibilitySystem` | inventory, immutable method/scene definitions | `EligibilitySnapshot` | none | none |
| 20 | `JourneyFlowSystem` | phase, intents, eligibility, judgment/lens/outcome completion | phase, route, inventory, scene progress, pause | none | none |
| 30 | `JudgmentSystem` | phase, choice/commit intents, scene action set | `JudgmentRecord` | none | none |
| 40 | `MethodLensSystem` | phase, lens intent, eligibility, authored copy | `LensPresentationState`, used method field via judgment command | none | none |
| 50 | `RouteOutcomeSystem` | committed final action | `RouteOutcome` | none | none |
| 60 | `RouteInkSystem` | phase, route, frame delta | `RouteInkProgress` | none | none |
| 70 | `TravelNoteSystem` | route, inventory, eligibility, judgment, outcome | `TravelNoteSnapshot` | none | none |

The apparent shared update at order 40 is implemented as a typed
`use_method` command consumed by `JudgmentSystem` on the next deterministic
step; `MethodLensSystem` never writes `JudgmentRecord` directly.

### Phase: Materialization

| Order | System / presenter | Reads | Writes | Creates Node | Requires Node |
|-------|--------------------|-------|--------|--------------|---------------|
| 100 | `PresentationSystem` | all presentation snapshots | Control properties/signals only | none | authored views under `Main` |
| 110 | `RouteInkPresenter` | `RouteInkProgress` | existing `Line2D` points/visibility | none | `JourneyMapView/RouteInk` |
| 120 | `AudioDirector` | phase events, audio intents, pause | `AudioState`, AudioServer buses | none | `Main/Audio` |
| 130 | `JourneyTimingProbe` | phase transitions | diagnostic log/metric only | none | none |

### Phase: Cleanup

| Order | System | Reads | Writes | Creates Node | Requires Node |
|-------|--------|-------|--------|--------------|---------------|
| 900 | `IntentCleanupSystem` | consumed intent markers | `JourneyIntentQueue` | none | none |

## Entity Archetypes

### JourneySession

`JourneyPhase`, `JourneyIntentQueue`, `RouteChoice`, `MethodInventory`,
`SceneProgress`, `PauseState`, `AudioState`, `JudgmentRecord`,
`EligibilitySnapshot`, `LensPresentationState`, `RouteInkProgress`,
`RouteOutcome`, `TravelNoteSnapshot`.

- Exactly one exists during a run.
- “重新启程” replaces it with a fresh archetype; “返回标题” replaces it and
  leaves `JourneyPhase.phase_id == &"title"`.
- No serialization to `user://` is permitted in v0.1.0.

### MethodContent

`MethodDefinition` plus localized title/action/guide keys loaded from
`data/methods.json`. One entity each for `wenxi` and `yanhen`.

### SceneContent

`SceneRequirement` plus shared facts/action keys loaded from
`data/scenes.json`. One entity for `scar_gate`.

### MethodScenePresentation

`MethodSceneCopy` loaded from `data/method_scene_copy.json`. Entries provide
reason/observation/question keys only after eligibility succeeds; they cannot
make an ineligible method usable.

## Node Projection

All nodes below are authored once. Component removal hides/resets a view; it
does not free/recreate controls during normal play.

| Projector | Snapshot / event | Existing Node | Parent | Contract |
|-----------|------------------|---------------|--------|----------|
| `PresentationSystem` | `JourneyPhase` | active view `Control` | `Main/SafeCanvas/Views` | Exactly one primary view visible; pause may overlay it |
| `PresentationSystem` | route/method/eligibility | map nodes and `MethodCardControl` | `JourneyMapView`, `GuideEncounterView` | State uses text/icon/outline, not color alone |
| `PresentationSystem` | judgment/lens | fact, choice, evidence, question controls | `JudgmentView` | Initial and final phases reuse the same choice controls |
| `RouteInkPresenter` | `RouteInkProgress` | `Line2D RouteInk` | `JourneyMapView/MapLayer` | Reuses one node and normalized authored path points |
| `PresentationSystem` | `TravelNoteSnapshot` | note field labels | `TravelNoteView` | No `ScrollContainer`; all fields fit one 1280x720 screen |
| `AudioDirector` | phase/feedback events | `AudioStreamPlayer` pool | `Main/Audio` | Starts only after user gesture; pause ducks master bus |

## Scene Tree Contract

```text
Main (Control)
├── GameWorld (Node, ECS schedule host; no visible gameplay nodes)
├── SafeCanvas (Control, 1280x720 keep-aspect canvas)
│   ├── Views (Control)
│   │   ├── TitleView
│   │   ├── PrologueView
│   │   ├── JourneyMapView
│   │   ├── GuideEncounterView
│   │   ├── JudgmentView
│   │   └── TravelNoteView
│   └── Overlays
│       └── PauseOverlay
└── Audio (Node)
```

## File Layout And Task Traceability

| PLAN task | Primary files / ownership | Mechanic evidence |
|-----------|---------------------------|-------------------|
| R1 | `scripts/systems/route_ink_system.gd`, `scripts/presentation/route_ink_presenter.gd`, `test/test_route_ink_system.gd` | [v0.1.0-M1], [v0.1.0-M8] |
| M01 | `data/*.json`, `scripts/content/content_repository.gd`, `scripts/systems/method_eligibility_system.gd`, content/eligibility tests | [v0.1.0-M2], [v0.1.0-M4] |
| M02 | session component files, `scripts/systems/journey_flow_system.gd`, `scripts/ecs/journey_session_factory.gd`, flow tests | [v0.1.0-M1] through [v0.1.0-M7] |
| M03 | `scenes/ui/title_view.tscn`, `prologue_view.tscn`, `journey_map_view.tscn`, `guide_encounter_view.tscn`, presenters | [v0.1.0-M1] |
| M04 | `scripts/systems/judgment_system.gd`, `scenes/ui/judgment_view.tscn`, `choice_commit_control.gd`, tests | [v0.1.0-M3] |
| M05 | `scripts/systems/method_lens_system.gd`, judgment/evidence presenters, tests | [v0.1.0-M4] |
| M06 | `scripts/systems/route_outcome_system.gd`, judgment/route feedback presenters, tests | [v0.1.0-M5] |
| M07 | `scripts/systems/travel_note_system.gd`, `scenes/ui/travel_note_view.tscn`, tests | [v0.1.0-M6] |
| M08 | `scripts/input/input_intent_router.gd`, pause/audio state integration, `scenes/ui/pause_overlay.tscn`, tests | [v0.1.0-M7] |
| M09 | `themes/journey_theme.tres`, all view asset bindings/presenters, screenshot states | [v0.1.0-M1] through [v0.1.0-M8] |
| M10 | `scripts/audio/audio_director.gd`, `scripts/diagnostics/journey_timing_probe.gd`, tests | [v0.1.0-M8] |

## Build Order

1. M01 content schemas/repository and method eligibility tests.
2. M02 component registry, session factory, flow transition tests, and DAG check.
3. R1 route progress simulation and fixed `Line2D` presenter contract.
4. M04-M07 pure judgment, lens, route outcome, and travel-note systems with tests.
5. M03 authored view scenes and state-to-view presentation wiring.
6. M08 shared input/focus/pause/restart/mute behavior.
7. M09 final assets, theme, evidence layers, and restrained motion.
8. M10 Web audio gate and timing probe.
9. Main/GameWorld integration, project import, gdUnit, headless flow simulation,
   and evaluator-owned E2E handoff.

## Project Settings

| Field | v0.1.0 value | Reason |
|-------|--------------|--------|
| `display/window/size/viewport_width` | `1280` | Confirmed non-pixel desktop Web canvas |
| `display/window/size/viewport_height` | `720` | Confirmed 16:9 design reference |
| `display/window/stretch/mode` | `"canvas_items"` | Scale Control UI without pixel-art constraints |
| `display/window/stretch/aspect` | `"keep"` | Preserve layout and add letter/pillar boxing on non-16:9 windows |
| `rendering/renderer/rendering_method` | `"gl_compatibility"` | Web-compatible 2D renderer already scaffolded |
| `application/run/main_scene` | `res://scenes/main.tscn` | Existing path is retained |

## Asset Hints

- Use only exact visual/audio rows declared in `ASSETS.md` and the procedural
  bindings declared in PLAN Runtime Asset Assignments.
- Guide displays are static narrative UI images at `45% viewport height /
  324px`, not gameplay actors; they require canonical consistency but no action
  sheet, collision, or frame animation.
- Scenic layers are full-canvas TextureRects; route ink, fog/light, node pulse,
  and reveal masks are procedural UI output rather than fabricated file paths.
