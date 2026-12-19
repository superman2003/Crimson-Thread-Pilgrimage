## 2026-12-18：六站巡礼行程链标头、目标追踪黄铜星盘与已补绘目录刻纹索引（U01 / V04 R15-2）

- 新增 `godot/scripts/expedition_goal_chrome.gd`，以原创青铜锻纹、黑曜凹槽、绯线丝路与封蜡印记视觉语言实现三款紧凑型纯程序化 `Control` 标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，严格限制单控件 `< 55` GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字号、全局字体与 `decorative_motion.gd` 动效冻结）：
  - `ItineraryChainBanner`：挂载于 `godot/scripts/expedition_desk.gd` 的 `ExpeditionDeskWindow`，绘制 `I..VI` 六站巡礼路线链与绯线/黄铜连线，按实时 `plan.state` 区分已完成站点（鎏金封蜡印）、当前推进站（绯金罗盘信标）、暂缓站（旧铜空心斜杠环）与空槽（黑曜石凹槽），并在左侧呈现进行中/暂停/已完成/空行程封蜡态。
  - `GoalAstrolabeBanner`：挂载于 `godot/scripts/goal_desk.gd` 的 `GoalDeskWindow`，绘制锻造黄铜星盘弧、三枚置顶追踪槽位宝石、`hud_option` 提灯态，以及主线（冠星）、委托（绯线轴）、契约（铜蜡印）三类目标计数徽章与完成/进行比例条。
  - `AtlasDirectoryBanner`：挂载于 `godot/scripts/map_directory_dialog.gd` 主目录窗，绘制带八类制图微纹（`all`、`room`、`gate`、`shortcut`、`hazard`、`pin`、`clue`、`exit`，高亮当前筛选类别）的刻纹黄铜索引栏与筛选/总数补绘占比标尺。
- 三处弹窗均采用 `ResourceLoader.exists("res://scripts/expedition_goal_chrome.gd")` + `load(...)` 延迟加载并在缺失时安静跳过，保证隔离沙箱合同零依赖报错；同步按横幅高度微调 `catalog`/`itinerary`/`detail`/`list` 最小高度，保持原有节点名、回调、默认焦点、只读预览语义以及 `1280x720` 与 `960x540` 视口适配。
- 新增 `godot/scripts/r15_expedition_goal_atlas_craft_validation.gd` 与 `.github/contracts/r15-expedition-goal-atlas-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --verbose`）下验证全部三款横幅状态、动效冻结、视口适配与音频零泄漏回收，并通过既有行程/目标/目录回归、隔离沙箱合同与全部 10 项静态门禁。
