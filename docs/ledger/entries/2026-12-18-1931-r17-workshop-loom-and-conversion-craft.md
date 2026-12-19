## 2026-12-18：织机圣匣构筑对比条、炼金兑换链蓝图、绯线线轴预留标尺与封蜡清单标头（U01 / V04 R17-1）

- 新增 `godot/scripts/workshop_loom_chrome.gd`，以《绯线巡礼》原创锻铜、暗曜石板、绯线与封蜡视觉语言实现四款轻量纯程序化非交互 `Control` 工艺标头（默认 `name` 仅在 `_init()` 中设定、`MOUSE_FILTER_IGNORE`、`FOCUS_NONE`、高度 `42px`、单控件严格 `< 42` 非抗锯齿 GLES3 图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字号、零未译中文及 `decorative_motion.gd` 动效冻结）：
  - `LoadoutReliquaryBanner`：挂载于 `godot/scripts/loadout_restore_dialog.gd`，按 `quote` 实时展示契印切换徽章、八槽位保留/替换/空槽/不可用节点、绯线连缀与生命/绯线容量截断提示。
  - `ConversionBlueprintBanner`：挂载于 `godot/scripts/material_conversion_plan_dialog.gd`，以黄铜坩埚与四阶兑换室蓝图实时映射库存、分帧搜索进度、兑换步数与目标持有率/缺额。
  - `ThreadBobbinGaugeBanner`：挂载于 `godot/scripts/thread_budget_dialog.gd`，以锻铜线轴、八项草案槽点与分段绯线预留标尺实时显示疗伤预留、各动作费用与可用余额/缺口。
  - `BuildReceiptWaxBanner`：挂载于 `godot/scripts/build_receipt_dialog.gd`，以绯红封蜡印章、分桶随包文件核对点阵、字节进度轨、脏工作树标点与短提交号实时呈现随包清单核对状态。
- 四处弹窗均通过 `ResourceLoader.exists("res://scripts/workshop_loom_chrome.gd")` + `load(...)` 延迟加载并带 `null` 安全回退，确保全部 6 项隔离沙箱合同（`run_loadout_restore_contract.py`、`run_material_conversion_plan_contract.py`、`run_material_exchange_maximum_contract.py`、`run_thread_budget_contract.py`、`run_build_receipt_contract.py`、`run_credits_reader_contract.py`）零报错，同时微调内部列表/文本区高度以严格适配 `1280×720` 与 `960×540` 视口。
- 新增 `godot/scripts/r17_workshop_loom_craft_validation.gd` 与 `.github/contracts/r17-workshop-loom-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下通过全部状态矩阵、动效冻结、视口适配、音频零泄漏回收与 10 项静态门禁验收。
