## 2026-12-17：三槽巡礼存档圣匣、钟路回访罗盘标头与鎏金成就印记册（U01 / V04 R14-1）

- 新增 `godot/scripts/journey_reliquary_chrome.gd`，以原创青铜锻纹、暗羊皮、绯线与封蜡视觉语言实现三款紧凑型纯程序化 `Control` 标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，严格限制单控件 `< 60` GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字号及 `decorative_motion.gd` 动效冻结）：
  - `SaveSlotSealBanner`：挂载于 `godot/scripts/save_desk.gd` 主核对窗与三槽总览窗，按实时 `get_save_slots()`、`world_slot`、所选槽位、切换/恢复动作与 `quote.ok` 绘制 `I / II / III` 三枚青铜封蜡匣（当前旅途槽位绯金编冠、有效主档/备份封蜡印、损坏记录裂铁带、空槽凹陷石板，以及恢复模式下备份指向主档的过渡弧桥）。
  - `BellRoadNetworkBanner`：挂载于 `godot/scripts/shrine_return_dialog.gd` 的 `ShrineReturnWindow`，绘制六区钟路拱形节点图，可通达时以鎏金声波弧桥连通当前钟龛与目标站点，受阻时切换为暗铁闭锁横栓。
  - `AchievementTallyBanner`：挂载于 `godot/scripts/achievements_dialog.gd` 的 `AchievementsDesk` 窗口，以纯数字与分段鎏金细丝进度条展示已获/总数成就封蜡徽记，不引入未译中文文本。
- 三处弹窗均采用 `ResourceLoader.exists("res://scripts/journey_reliquary_chrome.gd")` 延迟加载与空回退，确保隔离沙箱合同（`run_achievements_contract.py`、`run_save_backup_difference_contract.py`）零报错，同时完整保留原有节点名、按钮回调、焦点默认与只读预览不变量，并微调内容区最小高度以兼容 `1280x720`、`960x600` 与 `960x540` 视口。
- 新增 `godot/scripts/r14_save_shrine_ledger_craft_validation.gd` 与 `.github/contracts/r14-save-shrine-ledger-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下验证全部三款横幅状态、动效冻结、视口适配与音频零泄漏回收，并通过既有回归与全部 10 项静态门禁。
