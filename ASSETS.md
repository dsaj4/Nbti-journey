# Assets: NBTI Journey

<!-- Cross-tag accumulating manifest. Every row below is introduced by v0.1.0. -->

## Visual Style Source

`STYLE.md` is the initial text seed. During `/gm-asset`, approved
`references/scene_*.png` and the two character canonical references become the
primary visual anchors. External games remain responsibility references only;
no protected art is copied into the project.

## Gameplay Actor Asset Rows

`v0.1.0` has **no gameplay actor**: the player is an abstract map ink point,
and 阿岑/砾青 are static narrative UI displays. Therefore no
`character_action_source` or `character_frame_output` row is valid for this
tag. Each guide instead has one `character_canonical` reference and two
`character_portrait`-family presentation images derived from that canonical.
Their concrete runtime height is `45% viewport height / 324px`.

## Asset Table

| # | Tag | Name | Type | Size | Generation Params | File Path | Status |
|---|-----|------|------|------|-------------------|-----------|--------|
| 1 | v0.1.0 | journey_map_first_segment | background | 1280x720 | family=background; shape=single_image; scene=journey_map; text_safe=true; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/journey_map_first_segment.json | assets/backgrounds/journey_map_first_segment.png | generated |
| 2 | v0.1.0 | scar_gate_far | background | 1280x720 | family=background; shape=single_image; scene=scar_gate; layer=far; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_far.json | assets/backgrounds/scar_gate_far.png | generated |
| 3 | v0.1.0 | scar_gate_mid | background | 1280x720 RGBA | family=background; shape=single_image; scene=scar_gate; layer=middle; transparent=true; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_mid.json | assets/backgrounds/scar_gate_mid.png | generated |
| 4 | v0.1.0 | scar_gate_foreground | background | 1280x720 RGBA | family=background; shape=single_image; scene=scar_gate; layer=foreground; transparent=true; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_foreground.json | assets/backgrounds/scar_gate_foreground.png | generated |
| 5 | v0.1.0 | azen_canonical | reference | full body, 1024x1536 | family=character_canonical; role=azen; use=static_narrative_guide; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/azen_canonical.json | references/characters/azen_canonical.png | generated |
| 6 | v0.1.0 | azen_neutral | portrait | 720x900 RGBA | family=character_portrait; role=azen; pose=neutral; derived_from=azen_canonical; use=narrative_display; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/azen_neutral.json | assets/characters/azen_neutral.png | generated |
| 7 | v0.1.0 | azen_method | portrait | 720x900 RGBA | family=character_portrait; role=azen; pose=method_intervention; derived_from=azen_canonical; use=narrative_display; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/azen_method.json | assets/characters/azen_method.png | generated |
| 8 | v0.1.0 | liqing_canonical | reference | full body, 1024x1536 | family=character_canonical; role=liqing; use=static_narrative_guide; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/liqing_canonical.json | references/characters/liqing_canonical.png | generated |
| 9 | v0.1.0 | liqing_neutral | portrait | 720x900 RGBA | family=character_portrait; role=liqing; pose=neutral; derived_from=liqing_canonical; use=narrative_display; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/liqing_neutral.json | assets/characters/liqing_neutral.png | generated |
| 10 | v0.1.0 | liqing_method | portrait | 720x900 RGBA | family=character_portrait; role=liqing; pose=method_intervention; derived_from=liqing_canonical; use=narrative_display; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/liqing_method.json | assets/characters/liqing_method.png | generated |
| 11 | v0.1.0 | method_card_frame | ui | 520x720 RGBA | family=card_frame_source; component=shared_method_frame; direct_single=true; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/method_card_frame.json | assets/ui/method_card_frame.png | generated |
| 12 | v0.1.0 | wenxi_emblem | icon | 256x256 RGBA | family=card_component_sheet; component=wenxi_emblem; card=method; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/wenxi_emblem.json | assets/cards/wenxi_emblem.png | generated |
| 13 | v0.1.0 | yanhen_emblem | icon | 256x256 RGBA | family=card_component_sheet; component=yanhen_emblem; card=method; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/yanhen_emblem.json | assets/cards/yanhen_emblem.png | generated |
| 14 | v0.1.0 | scar_gate_stele | prop | 512x512 RGBA | family=scene_prop_set; scene=scar_gate; component=broken_warning_stele; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_stele.json | assets/props/scar_gate_stele.png | generated |
| 15 | v0.1.0 | scar_gate_ledger | prop | 512x512 RGBA | family=scene_prop_set; scene=scar_gate; component=old_route_ledger; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_ledger.json | assets/props/scar_gate_ledger.png | generated |
| 16 | v0.1.0 | scar_gate_footprints | prop | 512x512 RGBA | family=scene_prop_set; scene=scar_gate; component=recent_footprints; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_footprints.json | assets/props/scar_gate_footprints.png | generated |
| 17 | v0.1.0 | scar_gate_recarving | prop | 512x512 RGBA | family=scene_prop_set; scene=scar_gate; component=recarving_texture; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/scar_gate_recarving.json | assets/props/scar_gate_recarving.png | generated |
| 18 | v0.1.0 | map_ui_atlas | ui | 1024x512 RGBA atlas | family=icon_pack; components=guide_nodes,scar_gate_node,current_marker,route_states; text_baked=false; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/map_ui_atlas.json | assets/ui/map_ui_atlas.png | generated |
| 19 | v0.1.0 | ui_panel_kit | ui | 1024x1024 RGBA atlas | family=ui_component_sheet; components=button,panel,focus,selected,disabled,divider; text_baked=false; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/ui_panel_kit.json | assets/ui/ui_panel_kit.png | generated |
| 20 | v0.1.0 | decision_stamp | icon | 256x256 RGBA | family=icon_pack; component=decision_stamp; no_reward_symbol=true; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/decision_stamp.json | assets/ui/decision_stamp.png | generated |
| 21 | v0.1.0 | travel_note_frame | ui | 1120x630 RGBA | family=panel_source; component=travel_note_frame; direct_single=true; text_baked=false; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/travel_note_frame.json | assets/ui/travel_note_frame.png | generated |
| 22 | v0.1.0 | travel_note_route_motif | icon | 600x280 RGBA | family=icon_pack; component=route_motif; scene=scar_gate; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/travel_note_route_motif.json | assets/ui/travel_note_route_motif.png | generated |
| 23 | v0.1.0 | pause_audio_icons | ui | 512x256 RGBA atlas | family=icon_pack; components=pause,continue,restart,title,mute,unmute; text_baked=false; manifest_entry=.godotmaker/asset-generation/work/manifest-entries/pause_audio_icons.json | assets/ui/pause_audio_icons.png | generated |
| 24 | v0.1.0 | cjk_body_font | font | Simplified Chinese OTF/TTF | source=official_OFL_distribution; family=font; generated_image=false; provenance=.godotmaker/asset-generation/reports/font_cjk.provenance.json | assets/fonts/NotoSansSC-Regular.ttf | provided |

## Visual Asset Contract

| Tag | Scene / Mechanic | Visible Object | Asset Row / Path | Runtime Size | Visual Role | Readability Requirement | Source |
|-----|------------------|----------------|------------------|--------------|-------------|-------------------------|--------|
| v0.1.0 | Main / all | keep-aspect matte | procedural | fills non-16:9 remainder; 1024x768 host content rect is Rect2(0, 96, 1024, 576) | stable frame | matte must not crop, repeat, or compete with the 1280x720 canvas; host geometry is proved mechanically because internal viewport PNGs intentionally exclude external matte pixels | Godot ColorRect |
| v0.1.0 | TitleView / [v0.1.0-M7] | title and Slogan | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | title 48px; Slogan 24px | game identity | “NBTI Journey” and “寻幽探迹，思维奇旅” readable on first screen | OFL font |
| v0.1.0 | TitleView, PrologueView / [v0.1.0-M1] | mountain map atmosphere | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | scenic entry | title/prologue text-safe regions remain low contrast; mountain identity visible | generated from STYLE + approved scene reference |
| v0.1.0 | PrologueView / [v0.1.0-M1] | old travel-note paper | travel_note_frame / assets/ui/travel_note_frame.png | 720x430 cropped NinePatch region | narrative frame | readable as paper without becoming a nested decorative card | generated panel source |
| v0.1.0 | PrologueView / [v0.1.0-M1] | two structural progress marks | procedural | two 30x12 marks inside a fixed 72x12 group | narrative progress | outline-only/upcoming, outline+bar/current, and solid/completed remain distinguishable without text, color-only state, or layout change | Godot Control draw/style projection |
| v0.1.0 | JourneyMapView / [v0.1.0-M1] | first-segment map | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | route landscape | 阿岑、砾青、缺刻关 landmarks remain distinguishable under UI overlays | generated background |
| v0.1.0 | JourneyMapView / [v0.1.0-M1], [v0.1.0-M2] | guide/location/current-state nodes | map_ui_atlas / assets/ui/map_ui_atlas.png | nodes 64x64; current ink point 4% vh / 29px | map state | every state also has outline/icon/text; atlas contains no baked labels | curated icon pack |
| v0.1.0 | JourneyMapView / [v0.1.0-M1], [v0.1.0-M8] | route ink and node breathing | procedural | full-canvas Line2D; pulse keeps 64x64 bounds | route evidence | routes attach exactly to node centers and never enter fixed text panel | Godot Line2D/Tween |
| v0.1.0 | JourneyMapView / [v0.1.0-M1], [v0.1.0-M2] | held 问隙/验痕 emblem | wenxi_emblem / assets/cards/wenxi_emblem.png; yanhen_emblem / assets/cards/yanhen_emblem.png | 56x56 | acquired method identity | exactly one route-correct emblem appears after acquisition with no rarity, count, merge, or combat framing | card component sheet |
| v0.1.0 | GuideEncounterView / [v0.1.0-M1] | encounter map context | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | spatial continuity | route landmark remains readable behind guide/copy without heavy blur or false branch | generated background |
| v0.1.0 | GuideEncounterView / [v0.1.0-M1], [v0.1.0-M8] | selected origin-to-guide route segment | procedural | canonical normalized Line2D segment inside 1280x720 | committed route evidence | route-correct segment remains unchanged between neutral/method states, stays behind foreground content, and ignores input | Godot Line2D using RouteInkPresenter geometry |
| v0.1.0 | GuideEncounterView / [v0.1.0-M1] | 阿岑 neutral/method poses | azen_neutral / assets/characters/azen_neutral.png; azen_method / assets/characters/azen_method.png | 45% viewport height / 324px tall | static narrative guide | canonical identity stable; silhouette/tool readable; no action-sheet semantics | derived from azen_canonical |
| v0.1.0 | GuideEncounterView / [v0.1.0-M1] | 砾青 neutral/method poses | liqing_neutral / assets/characters/liqing_neutral.png; liqing_method / assets/characters/liqing_method.png | 45% viewport height / 324px tall | static narrative guide | canonical identity stable; silhouette/tool readable; no action-sheet semantics | derived from liqing_canonical |
| v0.1.0 | GuideEncounterView, JudgmentView / [v0.1.0-M2], [v0.1.0-M4] | shared method card frame | method_card_frame / assets/ui/method_card_frame.png | 260x360 | method invocation | no cost, rarity, attack, number badge, or baked text | direct card frame source |
| v0.1.0 | GuideEncounterView, JudgmentView / [v0.1.0-M2], [v0.1.0-M4] | 问隙 emblem | wenxi_emblem / assets/cards/wenxi_emblem.png | 88x88 | method identity | gap/assumption concept legible without looking like a combat skill | card component sheet |
| v0.1.0 | GuideEncounterView, JudgmentView / [v0.1.0-M2], [v0.1.0-M4] | 验痕 emblem | yanhen_emblem / assets/cards/yanhen_emblem.png | 88x88 | method identity | trace/cross-check concept legible without looking like a combat skill | card component sheet |
| v0.1.0 | JudgmentView / [v0.1.0-M3], [v0.1.0-M4], [v0.1.0-M5] | 缺刻关 far/mid/foreground | scar_gate_far / assets/backgrounds/scar_gate_far.png; scar_gate_mid / assets/backgrounds/scar_gate_mid.png; scar_gate_foreground / assets/backgrounds/scar_gate_foreground.png | each 1280x720 | layered judgment landscape | broken stele and narrow pass stay visible; right 45% text-safe region remains readable | coordinated background-map unit |
| v0.1.0 | JudgmentView / [v0.1.0-M8] | fog, inverse light, evidence reveal | procedural | full-canvas overlays; evidence region <=420x260 | restrained feedback | no full-screen flash, blur, or moving contrast behind text | Godot gradients/noise/Tween, not a file asset |
| v0.1.0 | JudgmentView / [v0.1.0-M4] | broken stele and recarving evidence | scar_gate_stele / assets/props/scar_gate_stele.png; scar_gate_recarving / assets/props/scar_gate_recarving.png | combined <=420x260 | 问隙 evidence | missing scope/period marks readable at runtime without pseudo-text | scene prop set derived from scar-gate reference |
| v0.1.0 | JudgmentView / [v0.1.0-M4] | ledger and recent footprints | scar_gate_ledger / assets/props/scar_gate_ledger.png; scar_gate_footprints / assets/props/scar_gate_footprints.png | combined <=420x260 | 验痕 evidence | two evidence types clearly distinct; ledger contains no generated fake writing | scene prop set derived from scar-gate reference |
| v0.1.0 | All interactive views / [v0.1.0-M3] through [v0.1.0-M7] | panels, buttons, focus/selected/disabled states | ui_panel_kit / assets/ui/ui_panel_kit.png | text buttons >=220x52; compact icons 48x48 | interaction hierarchy | stable bounds; every state uses outline/shape/text and not color alone | curated UI component sheet |
| v0.1.0 | All text views / [v0.1.0-M3] through [v0.1.0-M7] | Chinese body/command text | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | body 20-24px; labels >=18px; headings 28-48px | readable localized copy | Web build contains glyphs and does not depend on host fonts; letter spacing 0 | official OFL file |
| v0.1.0 | JudgmentView / [v0.1.0-M5] | decision seal | decision_stamp / assets/ui/decision_stamp.png | 96x96 | committed judgment | reads as a restrained ink seal, not a reward/score badge | icon pack |
| v0.1.0 | TravelNoteView / [v0.1.0-M6] | single-page note frame | travel_note_frame / assets/ui/travel_note_frame.png | 1120x630 | result surface | two-column fields and safety copy fit without scroll or pagination | direct panel source |
| v0.1.0 | TravelNoteView / [v0.1.0-M6] | route motif | travel_note_route_motif / assets/ui/travel_note_route_motif.png | 300x140 | route summary | clearly shows chosen and unchosen branch without implying completion score | icon pack derived from map reference |
| v0.1.0 | TravelNoteView / [v0.1.0-M6] | route landscape | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | reflective completion context | clear route remains visible around the paper edge without blur, crop, or celebratory treatment | generated background |
| v0.1.0 | TravelNoteView / [v0.1.0-M5], [v0.1.0-M6] | header decision seal | decision_stamp / assets/ui/decision_stamp.png | 72x72 | restrained commitment continuity | reads as the same neutral decision mark as JudgmentView, not a reward or score badge | icon pack |
| v0.1.0 | Main persistent overlay on TitleView, PrologueView, JourneyMapView, GuideEncounterView, JudgmentView, TravelNoteView; PauseOverlay / [v0.1.0-M7] | pause and audio commands | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 named atlas regions | lifecycle tools | visible icon and label describe the same current state; tooltip/accessibility name describes the action; every use isolates one named region and never exposes the atlas sheet | curated icon pack |

## 2D Animation Sources

No sprite-sheet animation source is required in `v0.1.0`. Guides use approved
static narrative display rows. Route ink, node breathing, card unfolding,
local evidence reveal, fog drift, seal, and note reveal are procedural Control
or `Line2D` animation and are verified from frame sequences.

## Visual Curation Records

No source has been generated or curated at GDD completion. `/gm-asset` will
write authoritative curation JSON under
`.godotmaker/asset-generation/curation/`; ASSETS rows remain `MISSING` until a
selected runtime artifact and its manifest entry pass validation.

## Audio

| # | Tag | Name | Type | Duration | File Path | Status |
|---|-----|------|----------|-----------|-----------|--------|
| 1 | v0.1.0 | mountain_ambience_loop | music/ambience | 60-90s seamless loop | assets/audio/mountain_ambience_loop.ogg | deferred |
| 2 | v0.1.0 | node_select_sfx | sfx | 0.2-0.5s | assets/audio/node_select_sfx.wav | deferred |
| 3 | v0.1.0 | route_ink_sfx | sfx | 0.5-1.2s | assets/audio/route_ink_sfx.wav | deferred |
| 4 | v0.1.0 | method_reveal_sfx | sfx | 0.4-0.9s | assets/audio/method_reveal_sfx.wav | deferred |
| 5 | v0.1.0 | evidence_reveal_sfx | sfx | 0.3-0.8s | assets/audio/evidence_reveal_sfx.wav | deferred |
| 6 | v0.1.0 | decision_stamp_sfx | sfx | 0.2-0.5s | assets/audio/decision_stamp_sfx.wav | deferred |
| 7 | v0.1.0 | note_reveal_sfx | sfx | 0.4-1.0s | assets/audio/note_reveal_sfx.wav | deferred |

Audio should be original and programmatically authored where possible. It has
no visual generation unit; `/gm-asset` may only mark a row `provided` when the
matching file exists, otherwise the stage records it as `deferred` and M10 must
retain a clearly documented procedural runtime fallback before v0.1.0 can be
accepted.

## Budget Tracking

| Asset / unit | Tag | Tool | Cost | Notes |
|--------------|-----|------|------|-------|
| All v0.1.0 visual units | v0.1.0 | external:gpt-image-2-style-library / gpt-image-2 | $0.00 | Generated through `.godotmaker/asset-generation/tools/generate_landscape.py`; provider metadata and claim reports are authoritative |
| Font | v0.1.0 | official OFL distribution | $0.00 | Preserve license text with the file |
| Audio | v0.1.0 | programmatic/original | $0.00 | No external stock dependency planned |
| **Total** | - | | **$0.00** | |

## Post-Processing Notes

- Background unit: keep the three 缺刻关 layers pixel-aligned at `1280x720`; mid/foreground exports require clean transparency and a shared horizon.
- Character bundles: approve each canonical first, then generate both display poses from that canonical; reject identity, costume, tool, or palette drift.
- Card/UI/icon units: extract selected components, remove pseudo-text, verify transparency, and test at runtime size before status becomes `generated`.
- Scene prop set: ledger/stele may show marks and texture but must not contain generated legible writing; actual facts are Godot UI text.
- Font: acquire only from an official OFL source, retain its license, and verify common Simplified Chinese glyphs in the Web export.
- Every accepted asset must have a validated manifest entry and must match the exact runtime path above; source sheets and scene references are not substitutes for runtime outputs.
