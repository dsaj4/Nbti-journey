# Scene Descriptions: NBTI Journey

<!-- End-of-v0.1.0 scene snapshot. All coordinates reference 1280x720. -->

**Tag:** v0.1.0

## Shared View Contract

- Every primary view fills the same authored `1280x720` safe canvas; `Main` scales it with keep-aspect letter/pillar boxing.
- Primary content never relies on responsive rearrangement, scrolling, hover, color alone, or baked image text.
- Persistent top-right tool area is `112x56` and may contain mute plus pause. Icon buttons are `48x48`, focusable, and have tooltips/accessible names.
- Body text uses `cjk_body_font` at `20-24px`; compact labels never drop below `18px`; letter spacing is `0`.
- Buttons and choice rows keep fixed bounds across normal, focused, selected, disabled, and confirmed states.
- Only one primary view is visible. `PauseOverlay` may appear above it without destroying or changing committed ECS state.

## Scene: Main

- **Type:** application root / UI host
- **Resolution reference:** 1280x720
- **Layout:** full-rect keep-aspect canvas with overlay layer
- **Background:** quiet deep-teal matte visible only outside the virtual canvas
- **Mood:** stable frame around a paper-and-landscape journey

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Letterbox matte | full host window | 100%w x 100%h behind canvas | Solid neutral frame for non-16:9 windows |
| SafeCanvas | center | 1280x720 virtual | Fixed authored coordinate space for all visible views |
| Views | full SafeCanvas | 100% x 100% | Hosts exactly one visible primary view |
| Overlays | full SafeCanvas | 100% x 100% | Hosts pause and restart confirmation above the active view |
| Audio host | non-visual | N/A | Reusable players/buses controlled after first user gesture |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Letterbox matte | procedural | host remainder | Flat `deep_teal`; no gradient/orb/pattern and no crop of SafeCanvas |
| SafeCanvas and containers | procedural | 1280x720 | Anchors remain fixed while host window scales |
| Persistent tools overlay | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 each | Shared named atlas regions remain fixed at top-right on every primary view; icon and visible label describe current state while tooltip/accessibility name describes the toggle action |
| Audio host | not required this tag | non-visual | Audio uses rows in ASSETS.md or M10 procedural fallback; no visual asset |

### Acceptance criteria

- [v0.1.0-M7] At `1440x900` and `1024x768`, the entire 16:9 canvas is visible with even matte bars and no reflow or crop.
- Non-16:9 evidence uses two truthful parts: the runtime root size plus `content_rect_for_viewport`/matte assertions prove host framing, while GodotMaker's required internal `game.screenshot()` proves the scaled 16:9 content is complete. At `1024x768`, that internal content capture is intentionally `1024x576` and excludes the external matte pixels.
- Internal viewport evidence must be named for its captured content size (for example, `scene_TravelNoteView_1024x576_content.png`); it must not be presented as a 1024x768 host-window screenshot or padded/composited with fabricated matte pixels.
- Exactly one of `TitleView`, `PrologueView`, `JourneyMapView`, `GuideEncounterView`, `JudgmentView`, or `TravelNoteView` is visible in any normal screenshot.
- `PauseOverlay` can cover the active view while the view underneath remains frozen and coherent.
- No world-space player, free camera, combat HUD, debug label, or placeholder texture is visible.

### Transitions

- Application boot -> `TitleView`
- Any active view + `Esc` -> `PauseOverlay`
- Session reset -> `TitleView`

## Scene: GameWorld

- **Type:** non-visual ECS schedule host
- **Resolution reference:** N/A
- **Layout:** `Node` child of `Main`
- **Background:** none
- **Mood:** non-visual runtime infrastructure

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| ECS world | non-visual | N/A | Owns one `JourneySession` and immutable content entities |
| System schedule | non-visual | N/A | Runs input, logic, materialization, cleanup phases from STRUCTURE.md |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| ECS world and systems | not required this tag | non-visual | This scene deliberately produces no independent image; visible output is projected into authored Control views |

### Acceptance criteria

- A spawn-state screenshot contains no visual node attributable to `GameWorld`; all visible content belongs to the active Control view.
- [v0.1.0-M2] Runtime logs/tests prove one session entity and content-derived eligibility without a method/scene whitelist.
- Restart replaces session state without duplicating systems or presentation nodes.

### Transitions

- Persistent for the lifetime of `Main`; it changes view state but is never navigated to as a player screen.

## Scene: TitleView

- **Type:** menu
- **Resolution reference:** 1280x720
- **Layout:** edge-anchored title over full-bleed landscape
- **Background:** first-segment mountain travel map, clear rather than dark/blurred
- **Mood:** quiet invitation into a mysterious route

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Mountain landscape | full canvas | 100%w x 100%h | Actual fictional mountain route and distant pass visible in first viewport |
| Title group | left, x=72 y=94 | 520x150 | `NBTI Journey` with Slogan “寻幽探迹，思维奇旅”; no card container |
| Start command | left, x=72 y=548 | 240x56 | Primary “启程” command with stable focus state |
| Mute tool | top-right | 48x48 | Familiar icon with tooltip/accessible label |
| Version mark | bottom-right | <=180x28 | Quiet `v0.1.0` UI text, not marketing copy |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Mountain landscape | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | Strong mountain/pass landmark, text-safe left zone, no fake text/buttons |
| Title, Slogan, commands, version | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | title 48px; Slogan 24px; command 22px | Longest Chinese text fits; title remains game identity rather than oversized hero marketing |
| Start command surface/focus | ui_panel_kit / assets/ui/ui_panel_kit.png | 240x56 | Rectangular paper/ink control, <=6px corners, focused state includes outline |
| Mute tool | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 | Visible icon and label both describe current audible/muted state; tooltip and accessible name describe the toggle action |

### Acceptance criteria

- The first screenshot visibly identifies the product as `NBTI Journey` and shows the confirmed Slogan without placing either in a decorative card.
- The real route landscape and narrow pass are visible rather than hidden behind a dark blur.
- [v0.1.0-M7] “启程” and mute are both keyboard-focusable and have a visible non-color focus state.
- [v0.1.0-M8] Audio is silent before “启程”; activating it is the first permitted audio gesture.
- No registration, settings page, tutorial copy, deck, score, personality language, or Hub link is present.

### Transitions

- Start command -> `PrologueView`
- Mute tool -> remain on `TitleView` with `AudioState.muted` toggled
- `Esc` -> no-op on the pristine title screen

## Scene: PrologueView

- **Type:** cutscene / narrative view
- **Resolution reference:** 1280x720
- **Layout:** centered note surface over visible landscape
- **Background:** same first-segment map with a low-contrast foreground veil
- **Mood:** an unsigned invitation, mysterious but concrete

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Landscape continuation | full canvas | 100%w x 100%h | Maintains spatial continuity from title |
| Old travel note | center, y=72 | 720x430 | One framed paper surface with the unsigned journey premise |
| Narrative body | inside note | 620x270 | Exactly two short text beats; no scrolling or page stack |
| Continue command | center-bottom, y=566 | 220x52 | “查看旅图” after the second beat |
| Progress marks | below note | 72x12 | Two simple ink marks, not a numbered tutorial |
| Persistent tools | top-right | 112x56 | Mute and pause |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Landscape continuation | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | Same crop/alignment as title, with readable note contrast |
| Old travel note | travel_note_frame / assets/ui/travel_note_frame.png | 720x430 NinePatch crop | Paper texture stays subtle and contains no baked writing |
| Narrative/commands/progress labels | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | body 24px; command 22px | Premise fits in two beats with no clipped punctuation |
| Structural progress marks | procedural | two 30x12 marks inside 72x12 | Outline-only means upcoming, outline plus center bar means current, and solid fill means completed; geometry is identical in both beats |
| Continue command/focus | ui_panel_kit / assets/ui/ui_panel_kit.png | 220x52 | Stable selected/focused states |
| Persistent tools | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 each | Match TitleView placement and current-state icon/label semantics |

### Acceptance criteria

- [v0.1.0-M1] The unsigned note includes “归灯古道仍在雾后” and asks what route marker to leave, without introducing more than the confirmed world terms.
- Two manual narrative confirmations are sufficient; no third page, tutorial overlay, or scroll container exists.
- The map remains partly visible so the next section of the journey is visually foreshadowed.
- [v0.1.0-M7] Continue, pause, and mute are operable by mouse, keyboard, and touch with stable focus.

### Transitions

- First confirmation -> second beat within `PrologueView`
- Continue command after second beat -> `JourneyMapView` in guide-selection state
- `Esc` -> `PauseOverlay`

## Scene: JourneyMapView

- **Type:** gameplay route-selection view with HUD
- **Resolution reference:** 1280x720
- **Layout:** full map with a bottom information band (`70%` map / `30%` UI)
- **Background:** first segment of 隐岑群岭 with three unique landmark nodes and two routes that merge
- **Mood:** exploratory, legible, and quietly consequential

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Map art | full canvas | 1280x720 | Mountain terrain, map paths, 阿岑/砾青 areas, 缺刻关 pass |
| Route ink layer | map region | about 100%w x 70%h | One selected Line2D grows from start through guide to 缺刻关 |
| Player ink point | on active route/node | 29px tall | Abstract current position, not a character sprite |
| 阿岑 node | upper-left map region | 64x64 + label | Name, map-repair identity, 问隙, and one action sentence |
| 砾青 node | lower-left map region | 64x64 + label | Name, rubbing identity, 验痕, and one action sentence |
| 缺刻关 node | right map region | 72x72 + label | Initially not reached; becomes open after either method qualifies |
| Information band | bottom | 100%w x 30%h | Unframed location/choice details and one confirm command |
| Held method slot | bottom-left after encounter | 300x88 | Compact method emblem/title, always visible after acquisition |
| Persistent tools | top-right | 112x56 | Mute and pause |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Map art | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | Three landmarks align with node coordinates and remain clear beneath fog |
| Guide, gate, and current nodes | map_ui_atlas / assets/ui/map_ui_atlas.png | guide 64x64; gate 72x72; ink point 29px | States use silhouette/outline/icon plus text; no baked labels |
| Route ink | procedural | normalized authored Line2D paths | Vermilion/ink line stays attached under keep-aspect scaling; no path is fabricated from image text |
| Information band/buttons | ui_panel_kit / assets/ui/ui_panel_kit.png | full-width band; command 220x52 | Band is not a floating card; control bounds remain stable |
| Method slot emblem | wenxi_emblem / assets/cards/wenxi_emblem.png or yanhen_emblem / assets/cards/yanhen_emblem.png | 56x56 | Shows exactly the acquired method and no inventory count/rarity |
| Labels and descriptions | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | labels >=18px; body 22px | Both choices are informed before confirmation |
| Persistent tools | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 each | Fixed placement with tooltip and focus outline |

### Acceptance criteria

- [v0.1.0-M1] Before route commitment, 阿岑 and 砾青 are simultaneously available and each shows name, identity, method name, and one action description; 缺刻关 is visibly not yet reached.
- Choosing a guide enters preselection first; only the explicit confirm command commits the route.
- After acquisition, exactly one held method is visible and the unchosen guide remains visible as an untraveled route rather than a locked collectible.
- [v0.1.0-M2] After either 问隙 or 验痕, 缺刻关 shows an open state; no screen asks the player to combine cards.
- [v0.1.0-M8] The chosen route ink visibly connects the correct guide route to 缺刻关 and the current node breathes without changing bounds.
- Map and information remain complete at all required viewports; persistent tools do not cover a node or label.

### Transitions

- Confirm 阿岑 -> `GuideEncounterView` configured for 阿岑/问隙
- Confirm 砾青 -> `GuideEncounterView` configured for 砾青/验痕
- After method encounter and route completion, activate 缺刻关 -> `JudgmentView` initial phase
- `Esc` -> `PauseOverlay`

## Scene: GuideEncounterView

- **Type:** cutscene / method acquisition
- **Resolution reference:** 1280x720
- **Layout:** landmark context left, guide center-left, method information right
- **Background:** journey map crop with the selected guide's unique landmark visible
- **Mood:** personal encounter without character-collection framing

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Map context | full canvas | 1280x720 | Dimmed only enough to support copy; selected route remains visible |
| Guide display | left-center | <=324px tall | Neutral pose on arrival, method-intervention pose on acquisition |
| Guide identity | top-left/center | 420x74 | Name and profession in UI text, no portrait card frame |
| Encounter copy | lower-left | 520x150 | Two short beats across encounter and acquisition |
| Method card | right-center | 260x360 | Shared frame with selected emblem, title, key question, and “已获得” seal |
| Continue command | right-bottom | 220x52 | “前往缺刻关” after card acquisition |
| Persistent tools | top-right | 112x56 | Mute and pause outside the card bounds |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Map context | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | Landmark and selected route still readable; no heavy blur |
| Selected route context | procedural | normalized origin-to-guide Line2D segment | Uses the committed route's canonical geometry behind encounter content; remains unchanged between neutral and method states and ignores input |
| 阿岑 poses | azen_neutral / assets/characters/azen_neutral.png; azen_method / assets/characters/azen_method.png | 45% vh / 324px | Static UI display derived from azen_canonical; no combat/action pose |
| 砾青 poses | liqing_neutral / assets/characters/liqing_neutral.png; liqing_method / assets/characters/liqing_method.png | 45% vh / 324px | Static UI display derived from liqing_canonical; no combat/action pose |
| Method frame | method_card_frame / assets/ui/method_card_frame.png | 260x360 | Shared visual structure for both methods; no nested card |
| Selected emblem | wenxi_emblem / assets/cards/wenxi_emblem.png or yanhen_emblem / assets/cards/yanhen_emblem.png | 88x88 | Correct emblem matches route |
| Identity/copy/card text/command | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | body 22px; card title 28px | Text is not baked into art and fits fixed regions |
| Continue/focus | ui_panel_kit / assets/ui/ui_panel_kit.png | 220x52 | Stable command state |
| Persistent tools | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 each | Does not overlap card or guide |

### Acceptance criteria

- [v0.1.0-M1] The route determines exactly one guide, one method, and the matching two poses; no other guide appears as acquired.
- Guide height is at most 324px and the method card is 260x360; neither covers the location landmark or continue command.
- The card communicates an available thinking action, not damage, cost, rarity, inventory count, or power level.
- Encounter plus card acquisition require no more than two manual confirmations.
- [v0.1.0-M8] Card unfolding and one restrained method sound can play, but the final static state contains all required information.

### Transitions

- First confirmation -> switch selected guide from neutral to method pose and reveal card
- Continue command -> `JourneyMapView` with method held and route ink growing toward 缺刻关
- `Esc` -> `PauseOverlay`

## Scene: JudgmentView

- **Type:** gameplay judgment scene with integrated HUD
- **Resolution reference:** 1280x720
- **Layout:** scenic left `55%`, stable information/action region right `45%`
- **Background:** layered 缺刻关: far mountain pass, broken-stone middle layer, foreground ledge, slow procedural fog/light
- **Mood:** uncertain evidence, calm attention, no threat or verdict

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Far/mid/foreground landscape | full canvas behind UI | 1280x720 each | Stone gate, broken warning stele, fog valley, narrow pass |
| Procedural fog/light | scenic region | <=55%w x 100%h | Slow drift and local inverse light outside text safe area |
| Scene heading | right-top | 480x54 | `缺刻关` and short stage label |
| Common facts | right-upper | 500x180 | Shared facts visible in initial and final phases |
| Choice group | right-lower | 500x188 | Same three rows: 遵从止步、谨慎越关、暂不判断 |
| Commit command | right-bottom | 220x52 | “落印”; disabled until a choice is preselected |
| Initial evidence strip | right-middle in later phases | 500x42 | Shows the committed initial action without replacing facts |
| Method card slot | scenic/right boundary | 260x360 when active | Only held method; click reveals concrete reason before lens content |
| Match reason band | right-middle | 500x92 | Full authored reason, displayed before “展开视角” |
| Evidence reveal layer | scenic left | <=420x260 | Method-specific prop pair with local reveal |
| Observation/question band | right-middle | 500x208 | Authored observation and key question, visible with facts and initial action |
| Route feedback/seal | centered overlay after final commit | seal 96x96 | Natural keep/adjust sentence and restrained stamp; no score |
| Persistent tools | top-right edge | 112x56 | Mute and pause outside copy region |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Far layer | scar_gate_far / assets/backgrounds/scar_gate_far.png | 1280x720 | Distant pass and atmospheric depth, no text-like marks |
| Middle layer | scar_gate_mid / assets/backgrounds/scar_gate_mid.png | 1280x720 | Broken stone gate aligns with far/foreground horizons |
| Foreground layer | scar_gate_foreground / assets/backgrounds/scar_gate_foreground.png | 1280x720 | Clear framing edge without covering choices |
| Fog/light | procedural | scenic 55% region | Slow, low-contrast, no bokeh/orb and no movement behind copy |
| Facts, choices, reasons, observations, questions, status | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | body 20-22px; heading 32px | Required copy fits without ScrollContainer or dynamic font scaling |
| Information surfaces, choices, commit/focus | ui_panel_kit / assets/ui/ui_panel_kit.png | choices 500x52; commit 220x52 | Stable states use outline/shape/text; page sections remain unframed |
| Method frame | method_card_frame / assets/ui/method_card_frame.png | 260x360 | Same control and hierarchy for both methods |
| 问隙/验痕 emblem | wenxi_emblem / assets/cards/wenxi_emblem.png or yanhen_emblem / assets/cards/yanhen_emblem.png | 88x88 | Exactly the held method |
| 问隙 evidence | scar_gate_stele / assets/props/scar_gate_stele.png; scar_gate_recarving / assets/props/scar_gate_recarving.png | combined <=420x260 | Makes missing scope/period visible without baked prose |
| 验痕 evidence | scar_gate_ledger / assets/props/scar_gate_ledger.png; scar_gate_footprints / assets/props/scar_gate_footprints.png | combined <=420x260 | Distinguishes record and recent trace without fake writing |
| Final seal | decision_stamp / assets/ui/decision_stamp.png | 96x96 | Restrained commitment mark, not a reward badge |
| Route feedback line | procedural | full overlay path | Driven only by final action and does not resemble score progress |
| Persistent tools | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 each | Fixed outside copy/choice bounds |

### Acceptance criteria

- [v0.1.0-M3] Initial-phase screenshot shows common facts, exactly three actions, and a disabled “落印” until one row is preselected; preselection changes outline/icon/text without moving rows.
- Initial facts alone are sufficient for a reasonable choice and do not include either method's added observation.
- [v0.1.0-M2] The one held method is enabled because of capability coverage; no second card, merge slot, energy, rarity, or locked-card puzzle appears.
- [v0.1.0-M4] Reason phase shows the exact authored reason before “展开视角”. Lens phase retains facts and initial action while showing exactly one observation and one key question.
- The 问隙 path uses stele/recarving evidence and asks which applicability conditions still hold; the 验痕 path uses ledger/footprints and asks which traces support or weaken the warning.
- Both method paths use the same card, reason, reveal, observation, question, and continue controls in the same positions.
- [v0.1.0-M5] Final phase uses the same three action labels; all three can be committed. Final feedback says “仍选择” or “从…调整为…” without praise, failure, type, or score.
- [v0.1.0-M8] Fog, local evidence reveal, and seal animation are restrained; a frozen final frame remains understandable and text remains unobstructed.
- Every phase fits at target and required non-16:9 viewports without scroll, clipping, or overlapping persistent tools.

### Transitions

- Initial commit -> method-ready phase within `JudgmentView`
- Method card activation -> match-reason phase
- “展开视角” -> lens/final-judgment phase
- Final commit -> short route feedback -> `TravelNoteView`
- `Esc` in any non-transition phase -> `PauseOverlay`

## Scene: TravelNoteView

- **Type:** results / completion view
- **Resolution reference:** 1280x720
- **Layout:** one centered two-column paper surface with commands below/inside safe footer
- **Background:** clear mountain/pass continuation behind a single note frame
- **Mood:** reflective record, not a report card or victory screen

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Landscape | full canvas | 1280x720 | Quiet return to the route with no celebratory effect |
| Travel note frame | center | 1120x630 | One genuine result surface; no pages or nested cards |
| Header | note top | 980x58 | “缺刻关旅途留笺” plus restrained seal |
| Left evidence column | x=118 y=148 | 480x370 | 地点、引路人、方法、匹配理由、未走引路人 |
| Right judgment column | x=638 y=148 | 480x370 | 初始判断、新增观察、最终判断、保持/调整句 |
| Route motif | note lower-left | 300x140 | Chosen route in ink and unchosen branch in quiet outline |
| Safety statement | note footer | 700x36 | “本结果只描述本次虚构旅途，不是诊断、评价或现实建议。” |
| Commands | note bottom-right | 430x52 | “重新启程” and “返回标题” |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Landscape | journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png | 1280x720 | Route context remains visible around note edges, not blurred/dark stock atmosphere |
| Note frame | travel_note_frame / assets/ui/travel_note_frame.png | 1120x630 | One paper frame with quiet texture and two-column safe regions |
| Route motif | travel_note_route_motif / assets/ui/travel_note_route_motif.png | 300x140 | Shows route evidence without completion percentage |
| Header seal | decision_stamp / assets/ui/decision_stamp.png | 72x72 | Same restrained commitment language as judgment scene |
| All evidence/safety/command text | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | body 18-20px; heading 30px; commands 20px | All fields visible in one frame; long reason wraps within fixed column |
| Command surfaces/focus | ui_panel_kit / assets/ui/ui_panel_kit.png | 200x52 each | Stable bounds and clear focus, no reward button styling |
| Persistent tools | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 each | Fixed top-right overlay remains outside note content and uses current-state icon/label semantics |

### Acceptance criteria

- [v0.1.0-M6] One screenshot shows location, selected guide, used method, exact match reason, initial action, final action, added observation, unchosen guide, and the full safety statement.
- Values match the route and judgments actually taken; no generic placeholder, random prose, personality label, score, rarity, “best”, win, or loss appears.
- The note is exactly one `1120x630` surface with no `ScrollContainer`, pagination, disclosure, or overflow at all required viewports.
- [v0.1.0-M5] The keep/adjust sentence reflects only the two committed actions and does not evaluate either choice.
- [v0.1.0-M8] Fields may reveal in order, but the settled frame contains every item and no celebratory particles/confetti.
- Any completion screenshot used as settled visual evidence, including the touch-only path, waits until `presentation_motion_completed("travel_note_reveal")` or the equivalent public projection reports `state.motion.active == false`; reaching the `travel_note` phase alone is not a settled capture boundary.
- At a `1024x768` host size, runtime geometry proves `Rect2(0, 96, 1024, 576)` content plus even matte bars, and the separately named `1024x576` internal capture proves that every note field remains complete without crop.
- Both completion commands are visible, focusable, and do not shift when the method/reason string changes.

### Transitions

- “重新启程” -> fresh `PrologueView` session after reset
- “返回标题” -> fresh `TitleView` session after reset
- `Esc` -> `PauseOverlay`

## Scene: PauseOverlay

- **Type:** modal overlay
- **Resolution reference:** 1280x720
- **Layout:** centered compact modal over a non-interactive dim layer
- **Background:** active view remains visible beneath a neutral translucent veil
- **Mood:** quiet interruption, no loss of journey context

### Elements

| Element | Position | Size | Description |
|---------|----------|------|-------------|
| Input-blocking veil | full canvas | 1280x720 | Captures all pointer/touch input before it reaches active view |
| Pause modal | center | 560x300 | One framed modal, never nested in another card |
| Continue command | modal top | 360x52 | Returns to the unchanged view |
| Restart command | modal middle | 360x52 | Opens inline confirmation state |
| Return-title command | modal lower | 360x52 | Clears session and returns to title |
| Mute command | modal footer | 48x48 icon + label | Toggles session master mute |
| Restart confirmation | same modal | 480x180 content region | Explicit question with “取消” and “确认重新开始” |

### Asset bindings

| Element | Asset Row / Path | Runtime Size | Visual Contract |
|---------|------------------|--------------|-----------------|
| Input-blocking veil | procedural | 1280x720 | Neutral translucent charcoal, no blur, gradient, or decorative glow |
| Modal, commands, confirmation states | ui_panel_kit / assets/ui/ui_panel_kit.png | modal 560x300; rows 360x52 | <=6px corners; fixed bounds; confirmation replaces content rather than nesting a second card |
| Pause/mute/command icons | pause_audio_icons / assets/ui/pause_audio_icons.png | 48x48 | Familiar symbols with visible labels/accessible names |
| Labels and warning | UI text + cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf | body 20-22px | Long “确认重新开始” fits and warning states that current route will be cleared |

### Acceptance criteria

- [v0.1.0-M7] Overlay visibly blocks the full active view; clicking/tapping beneath it cannot alter route, choice, or judgment.
- Continue closes the overlay and restores the exact prior state and focus owner.
- Restart never resets on its first activation; an explicit confirmation state with cancel and confirm is visible.
- Return-title and confirmed restart clear committed session state; no cross-session save/continue command exists.
- Mute state is visibly distinct and audio is ducked while paused, then restored according to mute state.
- Modal and confirmation fit in one `560x300` region without nested cards, clipped text, or layout shift.

### Transitions

- Continue / `Esc` -> close overlay and return to the same active view
- Restart -> confirmation state within `PauseOverlay`
- Cancel confirmation -> normal pause state
- Confirm restart -> fresh `PrologueView`
- Return title -> fresh `TitleView`
