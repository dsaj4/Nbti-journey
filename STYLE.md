# Visual Style Seed: NBTI Journey

<!-- Cross-tag visual seed. Generated references become primary anchors once approved. -->

## Initial Visual Seed

原创非像素 2D 手绘“秘境旅图”：明信片式山地构图、清楚而有轻微起伏的墨线、克制平涂、分层薄雾与局部暖光；神秘唯美但所有地标、方法牌状态和中文判断文本必须一眼可读。

## Style Anchor

- **Landscape responsibility:** 风景效果最接近 `Over the Alps` 所代表的旅行海报/明信片职责：强地标、清楚前中远景、可辨路线和少量叙事细节。只借鉴功能和构图原则，不复制其地点、画面、配色或受保护资产。
- **Line and character responsibility:** 人物与物件使用略带手作起伏的深色轮廓和简洁色块，保持原创比例、服装、道具与面部设计。
- **UI responsibility:** 地图节点、方法牌和状态层级要像成熟卡牌冒险 UI 一样清楚，但不出现攻击、费用、稀有度、伤害或战斗框架。
- **Atmosphere responsibility:** 神秘感来自远山尺度、雾的遮露关系、逆光和一个明确暖色地标，不靠整体压暗、模糊或装饰性光斑。

## Prompt Hints

Original fictional mountain travel postcard, non-pixel 2D hand-painted illustration, clean wavering ink contours, restrained flat color, strong readable landmark, layered distant ridge and valley mist, cool mineral landscape balanced by moss green, vermilion route marks and one warm lantern-gold accent. Quiet mysterious journey, clear foreground silhouettes, generous text-safe negative space, no photorealism and no copied game composition.

For characters and UI assets, preserve the same ink weight and mineral palette. Use transparent isolated presentation poses, readable tool silhouettes, paper texture only at low contrast, and stable rectangular information regions designed around Simplified Chinese copy.

## Palette

| Token | Hex | Use |
|-------|-----|-----|
| `mist_blue` | `#A8C3C7` | Air, distant ridge, inactive route support |
| `deep_teal` | `#244C51` | Primary ink, high-contrast headings, active outlines |
| `moss_green` | `#5F7651` | Vegetation and map depth; secondary rather than dominant |
| `mineral_cyan` | `#4F8990` | Water/stone accents and 验痕 identity |
| `paper_white` | `#F3F0E5` | Text surfaces and note body |
| `charcoal` | `#272D2B` | Body text and icon linework |
| `vermilion` | `#B4493E` | Route ink, seals, confirmed state |
| `lantern_gold` | `#D6A648` | Sparse focal light and 问隙 accent |
| `fog_shadow` | `#667577` | Disabled states with outline/text support |

No screen should read as a single blue-gray, brown, beige, or purple family.
At least one green/mineral region and one restrained warm accent remain visible
in scenic screens. Purple gradients, gradient orbs, bokeh blobs, and neon glow
are outside the direction.

## Composition Rules

- Use a fixed `1280x720` composition and keep-aspect scaling. Critical content stays inside a `48px` outer safe area; non-16:9 space becomes intentional matte, not responsive rearrangement.
- Journey map screens reserve about `70%` for landscape/map and `30%` for route information. Judgment screens reserve about `55%` for the scene and `45%` for facts/actions.
- Every location has one map-to-scene landmark silhouette. For 缺刻关 it is the broken warning stele framed by the narrow pass.
- Scenic output is separable into far, middle, foreground, and procedural weather/light layers. Text-safe areas contain low-frequency texture and no high-contrast prop edges.
- Guides remain at or below `45% viewport height / 324px` and never cover the location landmark, current command, or method title.
- Fixed-format panels, choices, cards, icons, and map nodes have stable dimensions; focus, longer copy, reveal states, and animation never resize the layout.

## UI Rules

- Use familiar icons for pause, mute, focus direction, and confirmation; pair unfamiliar route/method symbols with concise visible labels. Icon-only buttons receive tooltips.
- Method cards use one shared `260x360` frame, one emblem, title, action sentence, and state treatment. No number badge, cost corner, rarity gem, attack pose, or collectible shine.
- Individual method cards and the pause modal may be framed; page sections remain unframed. Do not nest cards inside cards.
- Card and panel corner radius is `0-6px`, with hand-inked corners rather than pill shapes. Text commands use rectangular buttons; compact tool commands use icons.
- Selection states combine outline, seal/notch shape, icon, and text. Color is supplemental, never the only signal.
- Focus rings are at least `3px`; icon buttons are `48x48`; text controls are at least `48px` high with clear separation for touch.
- Use the bundled `cjk_body_font` for all Chinese. Body copy is `20-24px`, compact labels at least `18px`, panel headings `28-32px`, and title `44-52px`. Letter spacing is exactly `0`.
- Keep line length around 22-30 Chinese characters. Do not use viewport-width font scaling, all caps, negative tracking, or decorative handwriting for body copy.

## Motion Rules

- Route ink grows once along an authored path; current location breathes gently without changing node bounds.
- Card acquisition unfolds once; use lands one restrained vermilion seal. No combat fly-in, impact shake, damage flash, confetti, or reward burst.
- Fog drifts slowly behind the information safe area. Evidence fades/reveals locally; the screen never flashes or becomes blurrier to signal progress.
- Travel note fields reveal in a short ordered page sequence, but every field settles into one non-scrolling screen.
- Respect a reduced-motion runtime flag if later added; v0.1.0 animations must already remain understandable from their final static frame.

## Asset Rules

- Generated images must depict this original fictional world and use prompts based on the descriptive rules above, not “in the style of” a named living artist or a copied game screenshot.
- Character canonicals lock silhouette, palette, face, clothing, and signature tool before neutral/method presentation poses are generated.
- Guide images are static narrative UI displays, not gameplay sprites; do not create action sheets, walk cycles, collision silhouettes, or combat poses.
- UI text is rendered by Godot, never baked into generated images. Generated map/sign shapes must leave names blank for localized overlay.
- Transparency edges are clean at runtime size. Full-screen backgrounds cannot contain fake buttons, frames, watermarks, logos, or pseudo-text.
- All scene references and runtime assets receive visual QA at target size; a beautiful source that loses landmark or state readability at runtime is rejected.

## Avoid

- Copying any reference game's character, location, card frame, icon, map layout, composition, logo, or protected asset.
- Pixel art, photorealism, glossy 3D, anime key art, painterly blur, dirty sketch noise, heavy vignette, horror darkness, or sepia-only travel nostalgia.
- Purple-on-white product styling, dark-blue monochrome, beige-only parchment, brown/orange dominance, gradient orbs, bokeh decoration, and stock-photo atmosphere.
- Oversized marketing hero typography, decorative card grids, nested panels, excessive rounded pills, or visible instructions describing controls/shortcuts.
- Fog, characters, props, or moving highlights crossing the Chinese text safe area.
- Any visual language suggesting scores, rarity, attacks, victory, failure, diagnosis, personality type, or a correct judgment.

## Reference Notes

- `docs/research/2026-07-22-visual-reference-games.md` records the approved comparative research and each reference's limited responsibility.
- `Over the Alps`: closest landscape-effect reference for postcard framing, landmark clarity, and travel mood.
- `Signs of the Sojourner`: hand-drawn line/flat-color reference responsibility only, not character or card copying.
- `Slay the Spire`: UI hierarchy/readability responsibility only, with all combat language excluded.
- `80 Days`, `Carto`, `A Highland Song`, and `Book of Travels`: secondary references for route memory, map clarity, fog/light, and landscape depth.
- Once `references/scene_*.png` and character canonical files are approved, those visible project images supersede text and external comparisons as the primary anchors.
