## 2026-12-18：行程草案羊皮书架、排程交接铜规桥、钟龛补给天平与工匠坩埚清单（U01 / V04 R18-1）

- 新增 `godot/scripts/expedition_market_chrome.gd`，以原创骨卷羊皮、锻铜罗盘、绯线桥拱、琥珀碎钱天平与炼金坩埚工艺语言实现四款轻量非交互程序化标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`、在 `_init()` 设定默认节点名且不在 `_ready()` 覆盖、单控件高度 40–42px 且严格低于 42 个 GLES3 非抗锯齿图元、顶层 `const PAL_*` 色板、`ui_type_scale.gd` 字号、`decorative_motion.gd` 动效冻结单次脏重绘及零未译中文文本）：
  - `DraftParchmentRackBanner`：挂载于 `godot/scripts/expedition_draft_dialog.gd`，以 8 格骨卷书架、所选草案 6 站绯线珠点与有效性火漆印实时反馈保存、载入、删除与选择状态，并在输入变更或重新选择列表项时立即清除过期错误态。
  - `HandoffCompassBridgeBanner`：挂载于 `godot/scripts/itinerary_handoff_dialog.gd`，以锻铜测绘分规与绯线桥拱对比当前行程与候选排程的增补、保留、移除站点数，在确认交接后锁定为已提交态。
  - `ResupplyScaleLedgerBanner`：挂载于 `godot/scripts/resupply_planner.gd`，以钟龛药房双盘黄铜天平、琥珀碎钱预算条、补给份数珠点与已存清单火漆印随数量、预设、排序、保存与读取实时联动。
  - `CraftCartCrucibleBanner`：挂载于 `godot/scripts/craft_cart.gd`，以黄铜坩埚与 8 格分批清单条实时展示已选/可选方案数、碎钱与材料净消耗、可负担性与二次确认预备态。
- 四处弹窗均通过 `ResourceLoader.exists("res://scripts/expedition_market_chrome.gd")` 与 `load(...)` 延迟加载并保留空回退，在挂载横幅时同步收紧内层列表/滚动区最小高度，确保 `1280x720`、`960x600` 与 `960x540` 视口完整适配且五项隔离沙箱合同零报错。
- 新增 `godot/scripts/r18_expedition_market_craft_validation.gd` 与 `.github/contracts/r18-expedition-market-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下验证四款横幅全状态、动效冻结、视口适配与音频零泄漏回收，并通过 5 项隔离合同、`dialog_viewport_fit`、既有回归及全部静态门禁。
