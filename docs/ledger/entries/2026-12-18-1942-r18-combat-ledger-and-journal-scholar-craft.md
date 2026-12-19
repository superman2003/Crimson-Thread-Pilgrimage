## 2026-12-18：战记复盘铭牌、旅记查词光学尺、来源回看手抄册头与设置方案游标对照桥（U01 / U05 / U06 R18-2）

- 新增 `godot/scripts/archive_tactics_chrome.gd`，以原创锻铁、黄铜游标、暗羊皮、绯线与青绿釉视觉语言实现四款轻量非交互程序化标头控件（`MOUSE_FILTER_IGNORE`、`FOCUS_NONE`，在 `_init()` 设定默认 `name` 且不在 `_ready()` 覆盖，严格限制单控件 `< 42` 非抗锯齿 GLES3 图元、顶层 `const PAL_*` 色板、`ui_type_scale.gd` 字号、`decorative_motion.gd` 动效冻结，且零新增未译中文字符串）：
  - `CombatTallyPlaqueBanner`（`godot/scripts/combat_desk.gd`，42px）：实时映射已保存战斗观察总数/可见条目、筛选模式徽记、比较联环及所选记录的承伤与格挡/及时格挡节奏双条。
  - `ScholarMagnifierFindBanner`（`godot/scripts/journal_find_dialog.gd`，40px）：黄铜光学透镜与手稿行位标尺，实时区分空查询、命中浏览（当前序号/总命中数与有界采样刻度）、零命中与超限拒绝状态，并同步区分大小写 `Aa` 铜印。
  - `DetachedSourceFolioBanner`（`godot/scripts/journal_source_desk.gd`，40px）：独立回看锁扣徽记、绯线串联来源节点刻度与条目类别纹章，随上一条/下一条/下拉选择器及关闭清空实时联动。
  - `ProfileDiffVernierBanner`（`godot/scripts/settings_comparison_dialog.gd`，42px）：左右方案双印记、比较范围徽记与十段游标差异/相同比例刻度，随方案切换、左右交换、范围筛选、仅看不同项及外部变更失效/重载实时刷新。
- 四处弹窗均通过 `ResourceLoader.exists("res://scripts/archive_tactics_chrome.gd")` 与 `load(...)` 延迟加载并提供空回退，零侵入 `ui.settings` 启动构造预算（`settings_construction_validation.gd`），微调内容区最小高度并在 `journal_find_dialog.gd` / `journal_source_desk.gd` 打开时按视口约束 `min_size` 以完整通过 `1280x720` 与 `960x540` 视口适配。
- 新增 `godot/scripts/r18_archive_tactics_craft_validation.gd` 与 `.github/contracts/r18-archive-tactics-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下验证全部四款标头状态机、动效冻结、视口适配与音频零泄漏回收，并通过 6 项隔离合同与全部 10 项静态门禁。
