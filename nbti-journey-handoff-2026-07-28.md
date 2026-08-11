# NBTI Journey 项目交接

- **生成时间：** 2026-07-28（Asia/Shanghai）
- **下一任务重点：** 收束 `v0.1.0` 评估矛盾，修复阻塞缺陷，完成 verify/evaluate/accept/finalize；封存后再进入 `v0.2.0`。

## 1. 当前快照

- 仓库：`E:\Project\nbti-journey`
- 分支：`codex/nbti-journey-roadmap`
- HEAD：`68f1e99 chore(verify): v0.1.0`
- GodotMaker 当前角色：`evaluate`
- 当前开发标签：`v0.1.0 缺刻关`
- 下一标签：`v0.2.0 回声渡`
- 发布状态：`v0.1.0` 已具备完整可玩闭环，但尚未获最终接受、封存或发布；`docs\tags\v0.1.0`、`.godotmaker\final_report.json` 和 Git tag 均不存在。
- 权限：本次会话确认文件系统为 unrestricted、网络可用、无需审批；新任务仍应先复核环境。
- 工作树：有 34 个 tracked 文件未提交。不得执行 blanket reset/checkout，也不得假定这些改动都应保留。

## 2. 权威资料入口

不要在交接中重写既有设计，直接读取以下资料：

- 跨标签设计与已确认决策：`E:\Project\nbti-journey\GDD.md`
- 标签路线与 `v0.2.0` 范围：`E:\Project\nbti-journey\ROADMAP.md`
- 当前标签任务和验收合同：`E:\Project\nbti-journey\PLAN.md`
- ECS/UI 架构与写入归属：`E:\Project\nbti-journey\STRUCTURE.md`
- 场景视觉/交互合同：`E:\Project\nbti-journey\SCENES.md`
- 视觉方向与资产合同：`E:\Project\nbti-journey\STYLE.md`、`E:\Project\nbti-journey\ASSETS.md`
- 实现经验与已知陷阱：`E:\Project\nbti-journey\MEMORY.md`、`E:\Project\nbti-journey\memory\`
- 文档索引：`E:\Project\nbti-journey\TOC.md`
- 视觉调研：`E:\Project\nbti-journey\docs\research\2026-07-22-visual-reference-games.md`
- GodotMaker Codex 映射：`E:\Project\nbti-journey\.agents\references\runtime-mapping.md`

不可变设计边界以 `GDD.md` 为准。尤其不要改变：方法牌与场景独立；单张牌完整覆盖能力要求才可开启场景；多张牌可分别开启同一场景；不合牌、不维护方法/场景双向白名单；“警示、证据不足、互斥”等只作为内容构思角度，不拆成独立玩法机制。Slogan 为“寻幽探迹，思维奇旅”，完整旅程典型约 8 分 30 秒、硬上限 10 分钟。

## 3. 已完成状态

- `v0.1.0` 已实现标题、两段序幕、双路线、两位引路人、两张方法牌、同一缺刻关、初始判断、统一方法视角、再次判断、单页留笺、重开/回标题、暂停、静音、键鼠和横屏触控。
- 问隙与验痕各自独立开启缺刻关；匹配来自能力覆盖，不依赖 ID 白名单或两牌合并。
- 两种方法共用机械模板，只替换策划冻结的匹配理由、观察、证据和追问。
- 结果无分数、输赢、正确答案、诊断或倒计时。
- 当前切片正常流程约 3-4 分钟，符合完整产品 10 分钟上限的阶段预算。
- `PLAN.md` 的 `v0.1.0` 任务均已标记 verified；这不等于当前评估已批准或标签已封存。

## 4. 2026-07-28 新鲜验证

在当前未提交工作树上实际运行：

```powershell
python tools\run_verify.py --project-path .
```

结果：构建通过；gdUnit `213/213`；lint/format 通过；静态检查失败 1 项，整体为 `fail`。唯一失败为 `AutomationServer autoload missing in project.godot`。

```powershell
godot-e2e e2e\ -v
```

结果：`18/18` 通过，耗时 60.60 秒；仅有 pytest 插件重写警告。双路线、能力匹配、判断闭环、单页留笺、触控、暂停/静音、刷新重置、非 16:9 几何和场景切换均通过。

```powershell
python tools\check_project.py . --all
```

结果：31 PASS、1 FAIL、1 WARN。FAIL 同上；WARN 为 `.mcp.json` 缺失，当前不阻塞游戏运行。

注意：自动化通过不覆盖最终像素可读性。当前标签仍因下述视觉缺陷不可批准。

## 5. 当前缺陷与风险

### 阻塞 1：JudgmentView 追问字形被裁切

- 证据：`E:\Project\nbti-journey\e2e\screenshots\scene_JudgmentView_final.png`
- 表现：问隙最终追问末行“立？”贴入并被左下文本框底边裁切。
- 布局源：`scenes\views\judgment_view.tscn` 第 238 行附近。`QuestionLabel` 为 `476x72`，位于 `y=102..174`，父框高度 178，底部仅约 4px，且 `clip_text=true`。
- 测试盲区：`test\test_judgment_view.gd` 第 523 行附近只验证控件矩形、line count、minimum size 和互不相交，没有验证实际字体墨迹到边框的安全间距。
- 处理要求：扩大追问的实际垂直安全区或调整上下分配/内边距；保留 720p 固定布局和两种方法文案；增加基于真实字体度量与最小上下 inset 的回归断言，并重新截图 VQA。

### 阻塞 2：评估文件内部矛盾

- `.godotmaker\evaluation.json` 顶层是 `approve`，JourneyMapView 仍保留旧 `fail`，JudgmentView 仍是旧 `pass`，且 critical/gameplay issue 为空。
- `e2e\screenshots\vqa.log` 未写入后续 JourneyMap 呼吸通过复核和 JudgmentView 裁切失败复核。
- 当前文件不能作为最终评估，也不能提交为批准结论。
- 下一次 evaluate 必须重新运行并持久化独立 VQA，不能根据本交接口头补造日志。

### 阻塞 3：AutomationServer 静态合同失败

- `project.godot` 当前为 `AutomationServer="*uid://in1keqegyku1"`。
- Godot 无头启动和 18 条 E2E 均通过，说明这是当前检查器不识别有效 UID 写法的流水线阻塞，不是已复现的运行故障。
- `tools\check_project.py` 当前只接受 `*res://addons/godot_e2e/automation_server.gd` 或无星号路径。
- `v0.1.0` 最小收束方案是恢复检查器合同认可的资源路径；若 Godot 4.7 持续自动改回 UID，后续再单独加 UID 解析/验证能力，不能简单放宽为任意 UID。

### 风险 4：Godot 编辑器自动重写尚未审定

- `project.godot` 删除了 `window/stretch/aspect="keep"`。运行时 `scripts\ui\main.gd::_enter_tree()` 仍设置 `CONTENT_SCALE_ASPECT_KEEP`，当前 1024x768 E2E 也通过，因此尚未复现玩家回归；但这与文档化项目设置发生漂移。
- `scenes\main.tscn` 增加 UID/`unique_id`，并移除 Prologue、JourneyMap、GuideEncounter、TravelNote 的 `visible=false` override。`main.gd::_ready()` 会立即投影为单一可见视图，当前场景切换 E2E 通过；仍需决定是否恢复声明式首帧防线。
- 不要整体撤销该文件。应区分无语义的编辑器元数据和有语义的配置删除，再保留/恢复各自需要的部分。

### 非阻塞：MCP 注册警告

- `.mcp.json` 缺失只产生 WARN；本标签测试、E2E 与运行不依赖 godot-mcp。除非后续流程明确要求 MCP，不要让它抢占发布阻塞修复。

## 6. 未提交工作树归类

- `.godotmaker\current_role`：`verify -> evaluate`，与当前阶段一致。
- `.godotmaker\evaluation.json`：部分更新但不完整，必须先改成真实 `reject`。
- 约 30 张 `e2e\screenshots`：评估/E2E 刷新产物，应在最终 VQA 后统一审定，不要逐张盲目提交。
- `project.godot`、`scenes\main.tscn`：Godot 编辑器重写，含上述语义风险。
- 当前没有 JudgmentView 源码修复；不要误认为裁切已处理。

## 7. 推荐执行顺序

1. **完成当前 evaluate 事实记录。** 重跑 JourneyMap 与 JudgmentView 的独立 VQA并追加 `vqa.log`；将 JourneyMap 改为 `pass`、JudgmentView 改为 `fail`，顶层设为 `reject`，同步 phase4、gameplay 和 critical issue；追加 evaluate 事件并提交 `chore(evaluate): v0.1.0`。
2. **进入 fixgap。** 修复 JudgmentView 字形安全区并补充字体度量测试；恢复可识别的 AutomationServer 配置；逐项审定 `project.godot` 与 `main.tscn` 的语义漂移，禁止 blanket revert。
3. **重新 verify。** 至少执行 headless build、`run_verify.py`、`godot-e2e e2e\ -v`；预期 213 单测、18 E2E、静态检查全部通过（`.mcp.json` WARN 可单独保留）。
4. **重新 evaluate。** 对受影响 JudgmentView、Main、非 16:9 framing 和首帧单视图做新截图/VQA；确认评估 JSON 各层状态一致后才可 `approve`。
5. **用户 accept 后 finalize。** 生成 `docs\tags\v0.1.0` 与 final report，封存当前标签。未获接受前不要启动 `v0.2.0` 实现。
6. **进入 `v0.2.0 回声渡`。** 直接按 `ROADMAP.md` 开展新一轮 GDD/计划/资产/构建流程，复用现有统一判断模板和能力覆盖模型。

## 8. 改进方向

- **排版门禁：** 对所有固定中文文本框增加字体墨迹尺寸、行高和上下安全 inset 断言；截图 VQA继续作为像素层最终门禁，不能只依赖 line count。
- **配置稳定性：** 将“编辑器可合法重写但流水线不识别”的 UID 情况纳入后续工具改进；语义设置仍需明确、可检查、可复现。
- **评估一致性：** 评估生成流程应在写入顶层结果前校验所有 scene result、critical issue 与 phase4 verdict，拒绝产生 `approve + fail` 的组合。
- **证据管理：** 只提交与本次评估一致的最终截图和 VQA日志，减少重复运行造成的大量二进制漂移。
- **`v0.2.0` 设计：** 优先新增衡川/衡途/回声渡内容和多场景旅图投影，尽量复用现有 ECS 与 UI 模板；“一牌开启两景”必须由能力覆盖自然派生，不增加白名单或方法专属小游戏。
- **时间预算：** 后续每个标签都保留自动计时；完整产品以典型约 8 分 30 秒、硬上限 10 分钟为合同，不显示倒计时、不因超时判负。

## 9. Suggested skills

- `windows-cn-agent-ops`：每次 Windows 命令、中文路径/编码或 PowerShell 故障前后使用。
- GodotMaker：先读 `.agents\references\runtime-mapping.md`，再按顺序执行 `/gm-evaluate`、`/gm-fixgap`、`/gm-verify`、`/gm-evaluate`、`/gm-finalize`；不要手工绕过 role lock 或编辑 `stage.jsonl`。
- `diagnose`：仅在机械验证或 E2E 出现新的难复现回归时使用。
- `brainstorming`：进入 `v0.2.0` 新内容与新场景创作前使用。
- `gpt-image-2-style-library`：仅用于新视觉资产；必须走外部 `scripts/generate_image.py -> gpt-image-2` 路线。拒绝 `prompt_only`、失败、缺元数据、缺输出或拉伸素材，不得改用直接内置 imagegen 代替既定管线。

## 10. 接手禁区

- 不把当前 `.godotmaker\evaluation.json` 的 `approve` 当作有效结论。
- 不在封存 `v0.1.0` 前提前开发 `v0.2.0`。
- 不回退或覆盖来源未审定的工作树改动；先读 diff、按语义处理。
- 不手工编辑 `.godotmaker\stage.jsonl`，不绕过 GodotMaker role lock。
- 不修改 `docs\tags\` 历史归档或 `references\scene_*.png` 视觉基准。
- 不为警示、证据不足、互斥等内容角度新增独立玩法机制。
- 不为方法与场景建立 ID 白名单，不允许两张不足方法合并解锁。

