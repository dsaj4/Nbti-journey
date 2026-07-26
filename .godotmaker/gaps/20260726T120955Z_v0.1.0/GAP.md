# Gap Plan

## Source Evaluation

- Result: reject
- Iteration: `20260726T120955Z_v0.1.0`
- Source event: `2026-07-26T12:09:55Z`
- Generated at: `2026-07-26T12:12:53Z`

## Critical Issues

### C1. Make selectable JourneyMap guide nodes visibly breathe
- **Source:** evaluation.json
- **Execution:** worker
- **Finding:** `[JourneyMapView] Selectable guide-node breathing is not visually perceptible across three 0.5-second frames; two native VQA calls agree after a region-focused recheck.`
- **Visual check:** `JourneyMapView`; captures `e2e/screenshots/scene_JourneyMapView/frame_000.png` through `frame_002.png`; VQA log `e2e/screenshots/vqa.log`.
- **Latest VQA context:** Re-check whether the Azen and Liqing selectable node icons show restrained but observable opacity breathing at the 0.5-second capture cadence while fixed map and information-panel pixels remain stable.
- **Acceptance blocker:** The selectable guide-node icons must visibly brighten and dim across the required three-frame sequence. Motion remains calm, bounded, and opacity-only (or otherwise layout-neutral); node positions, labels, route geometry, controls, persistent tools, and the information band must not move or lose readability.
- **Affected files/systems:** `scripts/ui/journey_map_view.gd`, `test/test_journey_map_view.gd`; no scene, route, eligibility, content, asset, or E2E changes.
- **Fix approach:** Calibrate the existing procedural breathing range/cycle so the difference is perceptible at 2 FPS without flashing or implying selection. Add exact bounds and half-second sample coverage, then capture a focused three-frame runtime self-check for native VQA.

## Major Issues

None.

## Gameplay Issues

### G1. Preserve perceptible but restrained map-node feedback
- **Source:** evaluation.json
- **Finding:** `Selectable JourneyMapView guide-node breathing is not visually perceptible across the required 0.5-second frame cadence.`
- **Related task:** C1 owns the runtime and test fix.

## Task Status

| # | Task | Source | Status | Notes |
|---|------|--------|--------|-------|
| C1 | Make selectable JourneyMap guide nodes visibly breathe | evaluation | verified | Independent build/test/VQA passed; selection and route-travel motion remain bounded and stable |
| G1 | Preserve perceptible restrained map-node feedback | evaluation | verified | Grouped with C1; independent verifier passed |

## Verification Notes

- Independent verification passed the headless build, focused `6/6` suite, diff check, selection-state three-frame VQA, and route-travel current-marker capture.
- An initial verifier concern that `current_marker` also breathes was withdrawn after contract calibration: `SCENES.md` [v0.1.0-M8] explicitly requires the current node to breathe without changing bounds. Fresh route-travel frames kept the marker at about `29x29` while fixed information and tool regions remained pixel-stable.
