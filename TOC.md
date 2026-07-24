# Document Index: NBTI Journey

## Cross-Tag (live, accumulating)

- `GDD.md` - confirmed design source and cross-tag intent.
- `ROADMAP.md` - confirmed SemVer release sequence from `v0.1.0` through `v0.5.0`.
- `STYLE.md` - initial visual seed; approved generated references supersede text as primary anchors.
- `ASSETS.md` - accumulating visual/audio asset manifest and runtime visual contract.
- `MEMORY.md` - append-only implementation learning index once the first build records a discovery.
- `memory/` - per-system memory files when created by build/fix stages.

## Current Tag: v0.1.0

- `PLAN.md` - frozen mechanics, playable unit, task IDs, runtime asset assignments, and pending build status.
- `STRUCTURE.md` - end-of-v0.1.0 ECS/UI architecture, ownership, schedule, and build order.
- `SCENES.md` - every end-of-v0.1.0 scene/view, layout, asset binding, acceptance criteria, and transition.
- `project.godot` - Godot 4.7 project settings; fixed 1280x720 keep-aspect non-pixel 2D profile.

## Research And Design Support

- `docs/research/2026-07-22-visual-reference-games.md` - comparative visual reference research and bounded responsibility map.

## Per-Tag Archives (immutable after sealing)

- `docs/tags/v0.1.0/` - created by `/gm-finalize` after acceptance; will contain the frozen v0.1.0 design/build/evaluation record and changelog.
- Future `docs/tags/<Tag>/` directories are created only when their corresponding tag is sealed; archived files must not be edited.

## Runtime And Pipeline Records

- `.godotmaker/stage.jsonl` - append-only stage events for the current tag; only stage helpers modify it.
- `.godotmaker/verify_report.json` - latest verifier report for the current tag.
- `.godotmaker/evaluation.json` - latest evaluator verdict and playable-unit evidence.
- `.godotmaker/final_report.json` - latest tag seal report.
- `.godotmaker/asset-generation/` - prompts, sources, curation reports, manifests, and production-unit reports.
- `.godotmaker/metrics.jsonl` and `.godotmaker/traces/` - accumulating pipeline metrics and delegated-role traces.
- `GAP.md` - temporary evaluator gap plan, present only during `/gm-fixgap`.

## Assets And References

- `references/scene_<SceneName>.png` - approved scene composition references produced by `/gm-asset`; visual intent, not pixel-perfect gates.
- `references/characters/` - canonical guide references.
- `assets/` - accepted runtime visual, font, and audio files listed by exact path in `ASSETS.md`.
- `assets/manifest.json` - optional user-provided asset analysis manifest.

## Tests

- `test/` - gdUnit unit/integration tests written with systems during `/gm-build`.
- `e2e/` - single current end-to-end suite maintained only by `/gm-evaluate` across tags.
