# Route Ink

## Overview

- **Files:** RouteInkSystem, RouteInkPresenter, and their gdUnit coverage.
- **Components read:** C_JourneyPhase and C_RouteChoice.
- **Components written:** C_RouteInkProgress.
- **Dependencies:** M02 route commitment and phase ownership.

## Design Decisions

- Route points are authored in normalized map coordinates and scaled at presentation time.
- Reveal distance is measured along the scaled polyline so progress remains spatially even at different aspect ratios.
- The presenter updates one existing Line2D; it never creates route nodes during play.
- Completion is a one-shot component state, so restart behavior has no hidden system-local residue.

## Implementation Notes

Both routes begin at `(0.43, 0.92)`, pass through their guide node, merge at
`(0.66, 0.60)`, and end at scar gate `(0.82, 0.42)`. M03 owns binding the
presenter and forwarding `route_completed` as the flow checkpoint.

## Test Coverage

- **Unit tests:** test/test_route_ink_system.gd; 6 R1 cases, 30 cumulative.
- **E2E coverage:** evaluator can drive normalized progress and inspect the same Line2D points at each required viewport.

## Discoveries

- Cumulative-length interpolation must happen after map scaling; interpolating normalized distances first produces uneven apparent motion outside 16:9.

## Gotchas

- Do not rebuild Line2D children during reset or progress updates.
- Keep route node coordinates synchronized with the authored JourneyMapView layout.

## Open Issues

- M03 still needs to connect the route presenter and checkpoint to the playable map flow.

## v0.1.0 Fixgap: Canonical Route Prefixes

- `RouteInkPresenter.origin_to_guide_points()` exposes the scaled canonical prefix from the common origin through the committed guide node. Encounter views consume this API instead of copying route coordinates.
- Invalid route IDs and non-positive map bounds return an empty point set, allowing presentation reset to hide stale ink deterministically.
- Independent tests verify both prefixes are exact subsets of the full normalized routes at every supported map size.
