# Changelog — v0.1.0

**Released:** 2026-08-11
**Theme:** 缺刻关：首个判断闭环

## Delivered mechanics

- [v0.1.0-M1] 知情选路与方法获得：固定旅图上选择阿岑或砾青，分别获得不消耗的“问隙”或“验痕”，两条墨迹路线汇入同一缺刻关。
- [v0.1.0-M2] 能力覆盖派生开启：方法与场景独立数据定义，单张牌完整覆盖场景要求才可开启；问隙与验痕各自独立开启缺刻关，无 ID 白名单或两牌合并。
- [v0.1.0-M3] 先判断并落印：阅读共同事实后预选三项行动之一；未选时落印禁用，确认后初始判断本局冻结。
- [v0.1.0-M4] 统一方法视角：同一交互模板先显示匹配理由，再展开该方法固定的新增观察与关键追问；只替换内容，不产生专属机制或正确答案。
- [v0.1.0-M5] 再次判断与路线证据：用同一组行动再次落印；自然句显示保持或调整，只把最终行动写入路线结果。
- [v0.1.0-M6] 确定性旅途留笺：单屏无滚动呈现地点、引路人、方法、理由、两次判断、新增观察、未走引路人与安全说明，附重新启程/返回标题。
- [v0.1.0-M7] 可完成的 Web 交互生命周期：鼠标、键盘、横屏触控均可走完全程；Esc 暂停、二次确认重开、主静音；无跨会话存档。
- [v0.1.0-M8] 克制的旅途反馈与时长：路线墨迹、节点呼吸、卡牌展开、雾光、显影、揭页、环境循环与六类音效；正常首次阅读闭环小于 4 分钟。

## Added systems / scenes / assets

- 内容与匹配：`ContentRepository`、`MethodEligibilitySystem`、`MethodDefinition`、`SceneRequirement`、`MethodSceneCopy`；`data/methods.json`、`data/scenes.json`、`data/method_scene_copy.json`。
- ECS：`InputIntentRouter`、`JourneyFlowSystem`、`JudgmentSystem`、`MethodLensSystem`、`RouteOutcomeSystem`、`RouteInkSystem`、`TravelNoteSystem`；13 个纯数据组件（JourneyPhase、JourneyIntentQueue、RouteChoice、MethodInventory、SceneProgress、PauseState、AudioState、JudgmentRecord、LensPresentationState、EligibilitySnapshot、RouteInkProgress、RouteOutcome、TravelNoteSnapshot）。
- 呈现与服务：`JourneyMapPresenter`、`RouteInkPresenter`、`EvidenceRevealLayer`、`AudioDirector`、`JourneyTimingProbe`。
- 场景与控件：`Main`、`TitleView`、`PrologueView`、`JourneyMapView`、`GuideEncounterView`、`JudgmentView`、`TravelNoteView`、`PauseOverlay`；`ChoiceCommitControl`、`MethodCardControl`、`RouteFeedbackOverlay`。
- 资产：旅图/缺刻关背景、两位引路人姿态、方法卡与徽章、证据道具、UI 套件、字体（见 ASSETS.md；音频行为 deferred，运行时走文档化程序化回退）。
- 测试：24 个 gdUnit 套件（214 用例）、10 个 e2e 文件（18 用例）。

## Refactored from prior tags

- 无（首个标签）。

## Known limitations

- HUD `有声` 标签末字形与喇叭图标左缘贴合（修复前即存在，逐字节一致；标签矩形 x112..160 与按钮 x164 无真实重叠，音频状态语义不含混）。
- ASSETS.md 音频行状态为 deferred，本标签以文档化的程序化运行时回退交付环境循环与六类音效。
