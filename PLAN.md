# Game Plan: NBTI Journey

<!-- Decomposed from confirmed GDD.md and ROADMAP.md by /gm-gdd.
     This root plan is scoped only to the current tag. -->

**Tag:** v0.1.0

## Game Description

`v0.1.0` delivers the first closed judgment journey in the fictional mountain
world of 隐岑群岭. The player reads a short unsigned travel note, chooses to
visit 阿岑 or 砾青, receives one corresponding method card, and follows either
route into the same 缺刻关 scene. There the player makes an initial judgment,
uses the method to reveal one authored observation and question, judges again,
and receives a single-screen travel note that records the actual route and
decisions. The normal first-read path lasts 3-4 minutes and has no score,
failure state, diagnosis, or correct answer.

## Tag Mechanics

- [v0.1.0-M1] **知情选路与方法获得：** 玩家在固定旅图上选择阿岑或砾青；选择分别获得不消耗的“问隙”或“验痕”，两条墨迹路线随后汇入缺刻关。
- [v0.1.0-M2] **能力覆盖派生开启：** 方法和场景使用独立数据定义；仅当一张方法完整覆盖场景任一组要求时才可开启。问隙和验痕必须各自独立开启缺刻关，不得依靠方法/场景 ID 白名单或两张牌合并。
- [v0.1.0-M3] **先判断并落印：** 玩家阅读共同事实后，从“遵从止步、谨慎越关、暂不判断”中预选一项；未选时落印禁用，确认后初始判断在本局保持不变。
- [v0.1.0-M4] **统一方法视角：** 玩家点击唯一已获得且匹配的方法牌，先看到具体匹配理由，再以同一交互模板展开该方法固定的新增观察和关键追问；问隙与验痕只替换内容，不产生专属小游戏或正确答案。
- [v0.1.0-M5] **再次判断与路线证据：** 方法视角后使用与初始判断完全相同的三个行动再次落印；系统以自然句显示保持或调整，并只把最终行动写入路线结果。
- [v0.1.0-M6] **确定性旅途留笺：** 完成再次判断后，在一个无滚动的 `1280 x 720` 画面中显示地点、引路人、方法、匹配理由、初始与最终判断、新增观察、未走引路人及安全说明，并提供重新启程和返回标题。
- [v0.1.0-M7] **可完成的 Web 交互生命周期：** 鼠标、键盘和横屏触控均可走完整流程；`Esc` 菜单可继续、二次确认重新开始或返回标题；主静音可用，刷新/重开从标题开始且不跨会话保存。
- [v0.1.0-M8] **克制的旅途反馈与时长：** 路线墨迹、节点呼吸、卡牌展开/落印、雾光与证据显影、单页揭示及一条环境循环和六类基础音效提供反馈，同时正常首次阅读闭环不超过 4 分钟。

## Playable Unit

- **Player experience:** 从标题点击“启程”，阅读两段短序幕，在旅图知情选择一位引路人，获得一张方法牌，经由可见路线进入缺刻关，完成“初始判断 -> 方法视角 -> 再次判断”，最后读取可回溯本局证据的旅途留笺。
- **Unit outcome:** 玩家提交缺刻关的最终判断并看到完整“缺刻关旅途留笺”；留笺上的“重新启程”能开始新局，“返回标题”能回到入口。
- **Scenes involved:** `Main`, `TitleView`, `PrologueView`, `JourneyMapView`, `GuideEncounterView`, `JudgmentView`, `TravelNoteView`, `PauseOverlay`。

| Mechanic | Player operation / content | Expected effect | Required visible content | Evidence |
|----------|----------------------------|-----------------|--------------------------|----------|
| [v0.1.0-M1] | 在旅图选择阿岑或砾青并确认相遇 | 记录所选路线和唯一方法；另一条路线作为未走可能保留；缺刻关变为可进入 | 首段旅图、两个引路人节点、路线墨迹、引路人中性/介入姿态、问隙或验痕卡 | E2E 分别走两条路径的截图序列；状态断言只持有对应一张牌 |
| [v0.1.0-M2] | 获得任一方法后进入缺刻关 | 纯能力覆盖计算返回可开启；两条路线都不会卡死 | 方法卡可用状态、缺刻关节点开启状态、进入前的自然语言匹配理由 | 单元测试覆盖问隙/验痕为真、衡途反例为假、空库存为假；E2E 两路线都进入同一场景 |
| [v0.1.0-M3] | 阅读共同事实，预选行动并点击“落印” | 只有明确确认才写入初始判断；确认后进入方法步骤 | 缺刻关全屏风景、共同事实、三个稳定尺寸选项、禁用/焦点/预选/确认状态 | E2E 断言未选择时按钮禁用、确认后记录正确；初始判断截图 |
| [v0.1.0-M4] | 点击方法卡，阅读匹配理由，再点击“展开视角” | 显示该匹配唯一的新增观察和关键追问，并保留共同事实与初始选择 | 方法卡、匹配理由、残碑/路簿/足迹/补刻证据显影、观察和追问文本 | 两方法内容映射单元测试；两条 E2E 截图证明模板相同而内容不同 |
| [v0.1.0-M5] | 从同一组选项再次预选并落印 | 记录最终判断，生成保持/调整自然句和路线落印；不评分 | 同屏事实/初选/观察/追问、三个最终选项、印章与路线反馈 | 参数化测试覆盖 3x3 前后组合；E2E 覆盖保持和调整各一例 |
| [v0.1.0-M6] | 阅读留笺并选择重新启程或返回标题 | 用本局状态确定性生成字段；重启清空状态，返回标题恢复入口 | 两栏单页留笺、路线缩略图、方法印章、未走引路人、安全说明、两个命令按钮 | E2E 字段与实际路径一致；`1280x720` 与非 16:9 截图无滚动/裁切 |
| [v0.1.0-M7] | 用鼠标、键盘或触控操作；按 `Esc` 管理本局和静音 | 焦点顺序与点击语义一致；暂停阻止底层输入；重开需确认；不写存档 | 清晰焦点环、44px 以上触控目标、暂停层、重开确认层、静音图标 | 输入映射单元测试；桌面键盘与横屏触控 E2E；刷新后显示标题 |
| [v0.1.0-M8] | 正常推进整段旅程并观察转场反馈 | 每次状态变化有克制反馈，音频在首次用户手势后启动；流程无倒计时且首次阅读小于 4 分钟 | 路线生长、节点呼吸、卡牌展开/落印、雾光、显影、揭页、环境声与六类音效 | 动效完成信号测试；Web 音频手势测试；计时 E2E 记录启程到留笺小于 240 秒 |

- **Review focus:** 审查运行时是否从 UTF-8 内容数据计算能力覆盖，ECS 是否唯一持有旅程/判断状态，UI 是否只投影和发出意图；重点排除方法/场景白名单、两牌合并、隐藏分数、测试专用跳关、滚动留笺和超出本标签范围的后续场景。

## Risk Tasks

### 1. R1 - 旅图路线墨迹的程序化显现
- **Why isolated:** 墨线需要沿固定曲线从所选引路人节点平滑生长并在不同窗口比例下保持正确位置，属于轻量运行时几何；错误会造成路线穿帮、布局漂移或动态节点数量失控。
- **Approach:** 使用预定义归一化路径点和单个 `Line2D`/曲线呈现器，仅按进度更新已显示段；逻辑层只发布路线与进度，呈现层负责节点，不让 ECS 或物理回调直接操作场景树。
- **Systems:** `RouteInkSystem`（进度与完成状态）、`RouteInkPresenter`（UI 场景投影）。
- **Components:** `RouteChoice`, `RouteInkProgress`, `JourneyPhase`。
- **Verify:**
  - 阿岑与砾青两条路线都从正确节点生长并汇入缺刻关，完成后精确停在目标节点。
  - `1280x720`、`1440x900`、`1024x768` 与横屏触控视口截图中路线不偏离节点，等比留边不裁切。
  - 重启十次后路线呈现节点数量不增长，无残留线段或重复完成信号。
  - `simulate_route_progress()` 单元测试覆盖 `0`、中间值、`1` 和越界夹取。
  - DAG 检查通过，且不在物理回调中直接修改节点树。

## Main Build

### Build Tasks

| Task | Game Mechanic Function | Player-Facing Outcome | Affected Systems / Scenes / UI | Integration Point | Verify |
|------|------------------------|-----------------------|--------------------------------|-------------------|--------|
| M01 | 建立方法、场景要求和方法视角的 UTF-8 数据契约，并实现单牌完整能力覆盖 | 问隙或验痕都能独立开启缺刻关并显示具体理由；不足能力不能通过 | `ContentRepository`, `MethodEligibilitySystem`, `MethodDefinition`, `SceneRequirement`, `MethodSceneCopy`; `data/methods.json`, `data/scenes.json`, `data/method_scene_copy.json` | 获牌后刷新旅图节点和方法卡状态；进入缺刻关前提供匹配结果 | 解析/校验测试；能力子集参数化测试；搜索确认定义中无场景白名单/唯一方法 ID |
| M02 | 建立 ECS 旅程状态机和意图队列，串联标题到留笺的合法阶段 | 玩家不能跳过必要步骤，已提交选择在本局不可撤销，重新启程能完整清空 | `JourneyFlowSystem`, `JourneyState`, `JourneyPhase`, `RouteChoice`, `MethodInventory`, `SceneProgress`; `Main`, `GameWorld` | 所有 Control 视图通过意图请求转换，ECS 产生可呈现快照 | 阶段转换表单元测试；非法/重复意图无效；两条完整模拟路径到达 `travel_note` |
| M03 | 实现标题、两段序幕、首段旅图、引路人相遇和方法获得界面 | 第一个有效选择尽早出现；玩家在选择前看见姓名、身份、方法名和动作简介 | `JourneyFlowSystem`, `JourneyMapPresenter`; `TitleView`, `PrologueView`, `JourneyMapView`, `GuideEncounterView`, `MethodCardControl` | “启程”触发音频手势并进入序幕；选路写入 M02 状态后调用 R1 | 叙事确认节拍不超过 4 个；两路线可走；卡牌内容与所选引路人一致；截图无占位图 |
| M04 | 实现缺刻关共同事实、三项行动预选与初始落印 | 玩家可在未受方法影响前作出并确认自然判断 | `JudgmentSystem`, `JudgmentRecord`, `ChoiceCommitControl`; `JudgmentView` initial phase | 缺刻关进入后载入共享事实；确认写入 `initial_action` 并解锁方法步骤 | 未选禁用、预选不提交、落印只提交一次；三行动键鼠/触控测试；720p 文本无溢出 |
| M05 | 实现统一的方法视角和策划冻结的两组缺刻关内容 | 玩家理解“为何可用”并确实看见不同观察/追问，同时不被引向标准答案 | `MethodLensSystem`, `MethodEligibilitySystem`, `LensPresentationState`; `JudgmentView`, `MethodCardControl`, `EvidenceRevealLayer` | 读取 M01 的匹配结果和 copy key；“展开视角”后进入 final judgment phase | 问隙/验痕精确文本测试；布局树与控件类型一致；共同事实、初选、观察和追问同屏可见 |
| M06 | 实现再次判断、保持/调整句和只由最终行动驱动的路线落印 | 玩家能保持、改变或暂缓，三者都正常完成且没有奖励/失败语言 | `JudgmentSystem`, `RouteOutcomeSystem`, `JudgmentRecord`, `RouteOutcome`; `JudgmentView`, `RouteFeedbackOverlay` | 最终落印冻结 `final_action`，触发印章/路线反馈后进入留笺 | 覆盖全部 9 种前后组合；结果不读取方法评分或变化类型；所有最终行动都到达留笺 |
| M07 | 从 ECS 本局快照生成单屏缺刻关旅途留笺 | 留笺逐项对应玩家真实路线和判断，并清楚呈现未走可能与安全边界 | `TravelNoteSystem`, `TravelNoteSnapshot`; `TravelNoteView` | M06 完成后一次性构建只读快照；重启/返回标题委托 M02 清理 | 两路线、多种判断组合字段测试；无滚动容器；按钮行为和安全说明 E2E |
| M08 | 统一鼠标/键盘/触控意图、焦点、暂停、重开确认、返回标题与主静音 | 三种输入方式均可完成；暂停层不会把点击传给底层；音量可立即静音/恢复 | `InputIntentRouter`, `PauseState`, `AudioState`; `PauseOverlay`, `RestartConfirmDialog`, global mute control | 每个视图复用同一意图和焦点约定；`Esc` 只切换暂停；音频总线读取主静音 | Tab/方向键/Enter/Space/Esc 测试；触控目标尺寸检查；暂停输入隔离；重开二次确认 |
| M09 | 将全部当前标签视觉资产、中文排版和克制动效接入七个视图 | 手绘秘境旅图、缺刻关、两位引路人和两张方法卡形成一致且清楚的首版视觉 | `PresentationSystem`, `JourneyMapPresenter`, `EvidenceRevealLayer`, UI theme; all current-tag views | ASSETS.md 资源通过明确路径绑定；程序化雾光、节点呼吸、落印和揭页响应状态信号 | 逐场景截图与参考图 VQA；无丢失纹理/占位块；中文不重叠；动态内容不引发布局跳动 |
| M10 | 接入一条原创循环环境声、六类基础音效和 4 分钟内容预算 | 首次点击启程后才发声，反馈克制，暂停降音量，正常首次阅读闭环不超时 | `AudioDirector`, `JourneyTimingProbe`; all views and pause flow | M03 首次手势解锁音频；阶段事件映射音效；计时探针只记录不显示倒计时 | Web 自动播放规则验证；循环无明显爆音；六事件各触发一次；首次阅读计时小于 240 秒 |

### Systems & Components

| System | Components (reads) | Components (writes) | Purpose |
|--------|--------------------|---------------------|---------|
| `ContentRepository` | JSON content files | immutable definitions | 解析并校验方法、场景要求和方法-场景文案，向系统提供稳定 key |
| `MethodEligibilitySystem` | `MethodInventory`, `MethodDefinition`, `SceneRequirement` | `EligibilitySnapshot` | 用单张方法能力完整覆盖任一要求来派生场景开启与匹配理由 key |
| `JourneyFlowSystem` | `JourneyPhase`, queued intents, `RouteChoice`, `SceneProgress` | `JourneyPhase`, `RouteChoice`, `MethodInventory`, `SceneProgress` | 控制合法阶段转换和本局重置，不操作 Control 节点 |
| `RouteInkSystem` | `JourneyPhase`, `RouteChoice`, elapsed time | `RouteInkProgress` | 产生可测试的归一化路线显现进度和完成事件 |
| `JudgmentSystem` | `JourneyPhase`, choice intents, `JudgmentRecord` | `JudgmentRecord`, `JourneyPhase` | 处理预选、初始/最终提交和不可撤销约束 |
| `MethodLensSystem` | `EligibilitySnapshot`, `JudgmentRecord`, lens intent | `LensPresentationState`, `JourneyPhase` | 展开匹配理由、新增观察和关键追问的统一内容模板 |
| `RouteOutcomeSystem` | `JudgmentRecord.final_action` | `RouteOutcome` | 仅按最终行动产生路线证据，不评分或读取方法类型 |
| `TravelNoteSystem` | `RouteChoice`, `MethodInventory`, `EligibilitySnapshot`, `JudgmentRecord`, `RouteOutcome` | `TravelNoteSnapshot` | 确定性组合只读留笺字段 |
| `PresentationSystem` | ECS presentation snapshots | view model / signals | 把 ECS 状态投影给 Control 视图，隔离逻辑与场景树 |

### Components And Data Contracts

| Component / Contract | Key fields | Owner / invariant |
|----------------------|------------|-------------------|
| `JourneyPhase` | `phase_id`, `entered_at_ms` | 仅 `JourneyFlowSystem` 写；阶段必须来自固定转换表 |
| `RouteChoice` | `guide_id`, `route_id`, `unchosen_guide_id` | 一局只提交一次，重新启程时清空 |
| `MethodInventory` | `method_ids` | v0.1.0 恰好 0 或 1 张；方法不消耗 |
| `SceneProgress` | `scene_id`, `completed` | v0.1.0 只允许 `scar_gate` |
| `JudgmentRecord` | `scene_id`, `initial_action`, `method_id`, `final_action` | 初始/最终提交后不可更改；选项来自场景共享行动集 |
| `EligibilitySnapshot` | `scene_id`, `eligible_method_ids`, `reason_copy_keys` | 由能力覆盖派生；不持久化白名单 |
| `LensPresentationState` | `reason_key`, `observation_key`, `question_key`, `revealed` | 文案 key 来自已匹配的 method-scene copy，机械模板不分叉 |
| `RouteInkProgress` | `route_id`, `normalized_progress`, `complete` | 进度夹在 `0..1`，显示层不反写逻辑 |
| `RouteOutcome` | `final_action`, `route_mark_key` | 唯一输入是最终行动 |
| `TravelNoteSnapshot` | route, guide, method, reason, initial/final action, observation, unchosen guide, safety copy | 只读且完全可从本局组件重建 |

### Assets Needed

- 一张 `1280x720` 隐岑群岭首段手绘旅图，包含阿岑、砾青、缺刻关三个地标和两条汇合路线；路线墨迹与节点状态由程序化 UI 叠加。
- 缺刻关远景、中景与前景三层 `1280x720` 透明/可叠加画面，以及程序化雾光层。
- 阿岑、砾青各一张角色 canonical 参考（`azen_canonical`、`liqing_canonical`）和两张透明背景静态展示姿态；角色是叙事 UI 展示，不是可操控 gameplay actor。
- 问隙、验痕共享卡框，以及各自图记/小插画；标题、追问、理由和状态为 UI 文本叠加。
- 残碑、路簿、近期足迹、补刻纹理四项透明证据物件，用于方法视角局部显影。
- 群岭节点/焦点状态、印章、暂停/静音图标、羊皮纸按钮与面板的 UI kit；可用 NinePatch/Atlas 处理。
- 单页旅途留笺纸框与路线缩略装饰；所有本局证据字段使用 UI 文本。
- 一套可随 Web 构建分发、覆盖简体中文的 OFL 正文字体 `cjk_body_font`；地点短标题可用同字体加粗，不依赖客户端系统字体。
- 一条原创低密度山地环境循环音频，以及节点、墨迹、卡牌、显影、落印、揭页六类原创短音效。
- **Terrain approach:** 固定 2D 分层 Sprite/TextureRect 构图；无 TileMap、自由移动地形或程序生成地形。

### Runtime Asset Assignments

| Task / Mechanic | Visible Content | Asset Row / Path | Runtime Size | Verification |
|-----------------|-----------------|------------------|--------------|--------------|
| M03 / [v0.1.0-M1] | 标题与短序幕的山地纸页氛围 | `journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png` + `travel_note_frame / assets/ui/travel_note_frame.png` + UI text | 背景 `1280x720`; 序幕纸页 `720x430` | 标题首屏品牌/Slogan清楚；两段序幕无滚动且总确认节拍不超 2 次 |
| M03 / [v0.1.0-M1] | 可选旅图节点、当前位置与路线状态 | `journey_map_first_segment / assets/backgrounds/journey_map_first_segment.png`; `map_ui_atlas / assets/ui/map_ui_atlas.png`; route ink `procedural` | 背景 `1280x720`; 节点 `64x64`; 墨点 `4% vh / 29px` | 三节点和两条路径在桌面/非16:9截图均可辨，状态不只依赖颜色 |
| M03 / [v0.1.0-M1] | 阿岑中性/方法介入展示 | `azen_neutral / assets/characters/azen_neutral.png`; `azen_method / assets/characters/azen_method.png` | `45% vh / 324px` tall | 两姿态身份一致，透明边缘干净，不遮挡地标或命令按钮 |
| M03 / [v0.1.0-M1] | 砾青中性/方法介入展示 | `liqing_neutral / assets/characters/liqing_neutral.png`; `liqing_method / assets/characters/liqing_method.png` | `45% vh / 324px` tall | 两姿态身份一致，透明边缘干净，不遮挡地标或命令按钮 |
| M01 / [v0.1.0-M2] | 问隙/验痕卡片可用状态及匹配理由 | `method_card_frame / assets/ui/method_card_frame.png`; `wenxi_emblem / assets/cards/wenxi_emblem.png`; `yanhen_emblem / assets/cards/yanhen_emblem.png`; reason `UI text` | 卡片 `260x360`; 图记 `88x88` | 两卡共用布局，理由完整可读，无费用/攻击/稀有度语言 |
| M04 / [v0.1.0-M3] | 缺刻关共同事实与初始行动区 | `scar_gate_far / assets/backgrounds/scar_gate_far.png`; `scar_gate_mid / assets/backgrounds/scar_gate_mid.png`; `scar_gate_foreground / assets/backgrounds/scar_gate_foreground.png`; `ui_panel_kit / assets/ui/ui_panel_kit.png`; choices `UI text` | 分层画面各 `1280x720`; 信息区约 `45%` viewport width; 控件至少 `220x52` | 风景/信息约55:45，三个选项稳定不跳动，未选落印禁用且清楚 |
| M05 / [v0.1.0-M4] | 问隙的残碑适用条件显影 | `scar_gate_stele / assets/props/scar_gate_stele.png`; `scar_gate_recarving / assets/props/scar_gate_recarving.png`; observation/question `UI text` | 证据聚合区不超过 `420x260`; 文字区固定 | 新观察、追问、事实和初选同屏；显影不暗示唯一答案 |
| M05 / [v0.1.0-M4] | 验痕的路簿与近期足迹显影 | `scar_gate_ledger / assets/props/scar_gate_ledger.png`; `scar_gate_footprints / assets/props/scar_gate_footprints.png`; observation/question `UI text` | 证据聚合区不超过 `420x260`; 文字区固定 | 与问隙复用同一控件树，内容和物件清楚不同 |
| M06 / [v0.1.0-M5] | 再次判断、自然句、印章与路线反馈 | `decision_stamp / assets/ui/decision_stamp.png`; route feedback `procedural`; copy `UI text` | 印章 `96x96`; 反馈层 `1280x720` | 9种组合都不改变布局；反馈无分数、星级或胜负色彩 |
| M07 / [v0.1.0-M6] | 单屏两栏缺刻关旅途留笺 | `travel_note_frame / assets/ui/travel_note_frame.png`; `travel_note_route_motif / assets/ui/travel_note_route_motif.png`; fields `UI text` | 框 `1120x630`; 路线装饰 `300x140` | `1280x720` 无 ScrollContainer、分页或裁切；字段对应本局并含安全说明 |
| M08 / [v0.1.0-M7] | 焦点/暂停/重开确认/静音状态 | `ui_panel_kit / assets/ui/ui_panel_kit.png`; `pause_audio_icons / assets/ui/pause_audio_icons.png`; labels `UI text` | 图标按钮 `48x48`; 文本按钮高度至少 `48px`; 对话框 `560x300` | 键盘焦点与触控目标清楚；暂停层覆盖底层；最长中文按钮不溢出 |
| M09 / [v0.1.0-M3], [v0.1.0-M4], [v0.1.0-M5], [v0.1.0-M6], [v0.1.0-M7] | 全流程中文正文与命令文本 | `cjk_body_font / assets/fonts/NotoSansSC-Regular.ttf` + `UI text` | 正文 `20-24px`; 紧凑标签不低于 `18px`; 标题 `32-48px` | Web 构建不依赖系统字体；常用字、最长选项与安全说明完整显示 |
| R1 + M09 / [v0.1.0-M8] | 路线墨迹、节点呼吸、程序化雾光与揭页 | route ink/fog/light/reveal `procedural`; scenic layers and UI rows above | 全视口叠层；雾不侵入文字安全区 | 动效不移动固定布局；无整屏闪烁；3个视口截图和帧序列通过 |
| M10 / [v0.1.0-M8] | 环境循环与六类事件音效 | `mountain_ambience_loop / assets/audio/mountain_ambience_loop.ogg`; `node_select_sfx / assets/audio/node_select_sfx.wav`; `route_ink_sfx / assets/audio/route_ink_sfx.wav`; `method_reveal_sfx / assets/audio/method_reveal_sfx.wav`; `evidence_reveal_sfx / assets/audio/evidence_reveal_sfx.wav`; `decision_stamp_sfx / assets/audio/decision_stamp_sfx.wav`; `note_reveal_sfx / assets/audio/note_reveal_sfx.wav` | loop `60-90s`; SFX `0.2-1.2s` | 原创/程序生成来源记录齐全；首次手势后播放；循环、暂停降音和主静音通过 |

### Verify

- 两条新局路径分别选择阿岑/问隙和砾青/验痕，都能进入同一个缺刻关并抵达留笺。
- 方法与场景 JSON 不含彼此 ID 白名单；纯能力覆盖单元测试包含两个正例、衡途相关但不足的反例，以及“两张不足不得合并”的契约测试。
- 初始和最终判断都只有三个相同行动；预选与提交分离，所有 9 种前后组合均可完成，不出现分数、类型、正确/错误或胜负状态。
- 问隙和验痕复用完全相同的控件流程，但匹配理由、新增观察、关键追问和显影证据准确区分。
- 留笺完全从本局状态生成，并在 `1280x720`、`1440x900`、`1024x768` 下等比留边、无滚动、无文字重叠或裁切。
- 鼠标、Tab/方向键、Enter/Space、Esc 与横屏触控都能完成核心流程；所有状态具有文字/形状/描边提示而非只靠颜色。
- 暂停阻止底层输入，重新开始二次确认，返回标题清空本局；不存在 `user://` 跨会话存档文件。
- 无缺失纹理、洋红占位、临时图、参考作品受保护资产或不在 ASSETS.md 的运行时资源路径。
- 正常首次阅读从“启程”到留笺小于 240 秒；界面不显示倒计时，也不会超时失败。
- Web 首次用户手势前无音频，之后环境循环和六类音效可触发；主静音、暂停降音和恢复正常。
- DAG 检查通过；所有 ECS System 有 gdUnit 测试，场景树只承载 UI/菜单，ECS 拥有旅程状态；物理回调不直接操作节点树。
- `godot --headless --path . --editor --quit` 导入无错误，项目检查、gdUnit 和当前 `e2e/` 全部通过。

## Task Status

<!-- Build workers update this table. Every v0.1.0 task starts pending. -->

| # | Task | Status | Notes |
|---|------|--------|-------|
| R1 | 旅图路线墨迹的程序化显现 | verified | 30/30 cumulative tests pass; normalized two-route geometry, monotonic reveal, one-shot completion, and reset-stable one-Line2D projection confirmed. |
| M01 | 方法/场景内容契约与能力覆盖匹配 | verified | 12 unit tests pass; independent single-card coverage and no capability pooling confirmed. |
| M02 | ECS 旅程状态机与意图队列 | verified | 24 unit tests pass; both routes reach travel_note, illegal transitions reject, and reset keeps one session/system. |
| M03 | 标题、序幕、旅图、引路人与获牌流程 | verified | 153/153 cumulative tests pass; title-to-scar-gate entry, both guide routes, non-committing preselection, authoritative rewards, audio gesture unlock, and route checkpoint handoff confirmed. |
| M04 | 缺刻关共同事实与初始判断 | verified | 52/52 cumulative tests pass; judgment intent ownership, replaceable preselection, immutable initial commit, next-step checkpoint handoff, and stable 720p projection confirmed. |
| M05 | 统一方法视角与两组固定内容 | verified | 89/89 cumulative tests pass; exact authored copy, two-step activation/reveal, snapshot-only UI projection, and shared fixed method/evidence geometry confirmed for 问隙 and 验痕. |
| M06 | 再次判断、路线结果与落印反馈 | verified | 115/115 cumulative tests pass; all 3x3 judgment combinations, immutable final commit, final-action-only routing, persistent neutral feedback, and fixed non-overlapping final layout confirmed. |
| M07 | 确定性单屏旅途留笺 | verified | 132/132 cumulative tests pass; deterministic route snapshots, authoritative unchosen-guide resolution, fixed 1280x720 no-scroll projection, stable command focus, and restart/title intent handoff confirmed. |
| M08 | 输入、焦点、暂停、重启与主静音 | verified | 174/174 cumulative tests pass in the integrated target; unified routing, paused-input isolation, confirmed resets, focus restoration, session mute, Godot import, and two-frame startup independently confirmed. |
| M09 | 视觉资产、中文排版与克制动效整合 | verified | 79/79 focused and 185/185 cumulative tests pass; all seven views use final manifest assets, fixed Chinese typography, restrained state-driven motion, runtime screenshot VQA, and non-16:9 content-rect layout assertions. |
| M10 | 原创音频整合与 4 分钟内容预算 | verified | 24/24 focused and 197/197 cumulative tests pass; gesture-gated procedural ambience, six semantic cue classes, repeated-snapshot/session deduplication, pause ducking, master mute, and a strict record-only `<240000 ms` active-time probe are integrated through the real main path. |
| M11 | 修复完成态同实体返回标题时的计时重置 | verified | 8/8 timing, 26/26 focused, and 199/199 cumulative tests pass; `title` resets a finished probe before terminal-state guards, and the same entity can start a fresh run with cleared records and one completion signal per run. |
