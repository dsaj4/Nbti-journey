# Content And Eligibility

## Overview

- **Files:** `data/*.json`, `scripts/components/{method_definition,scene_requirement,method_scene_copy,eligibility_snapshot}.gd`, `scripts/content/content_repository.gd`, `scripts/systems/method_eligibility_system.gd`
- **Components read:** `MethodDefinition`, `SceneRequirement`, `MethodSceneCopy`
- **Components written:** `EligibilitySnapshot`
- **Dependencies:** none; M02/M03 consume the repository and eligibility result.

## Design Decisions

- Method and scene data contain no reciprocal eligibility whitelist.
- Each held card is evaluated independently against the scene's OR-list of AND capability sets.
- Method-scene copy is presentation-only and is resolved after eligibility.

## Implementation Notes

`ContentRepository` transactionally validates all three UTF-8 JSON documents,
rejects malformed or duplicate stable keys, and exposes defensive copies.
`MethodEligibilitySystem.simulate_eligibility()` derives eligible method IDs
and reason keys without reading UI nodes or combining card capabilities.

## Test Coverage

- **Unit tests:** `test/test_content_repository.gd` and `test/test_method_eligibility_system.gd`, 12 cases covering parsing, validation, defensive copies, both positive methods, empty/insufficient inventory, no pooling, and presentation-copy isolation.
- **E2E coverage:** pending evaluator integration through the public simulation seam.

## Discoveries

- Godot 4.7 preserves the Chinese content when loaded with `FileAccess.get_as_text()`.

## Gotchas

- Presentation copy must never be treated as permission; capability coverage is the sole eligibility source.

## Open Issues

- Runtime ECS scheduling and view projection are integrated by later build tasks.
