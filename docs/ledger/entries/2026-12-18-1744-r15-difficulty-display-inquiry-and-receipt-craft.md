## 2026-12-18：难度誓印徽章、显示色觉棱镜校准条、追问骨针证言卷标头与钟龛收支蜡印天平（U01 / V04 R15-4）

- 新增 `godot/scripts/sanctum_subdialogs_chrome.gd`，以原创青铜锻纹、暗羊皮、骨针绯线、光学棱镜色标与封蜡天平视觉语言实现四款紧凑型纯程序化 `Control` 标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，严格控制在单控件 `< 50` GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字阶、全局字库解析与 `decorative_motion.gd` 动效冻结）：
  - `DifficultyOathBanner`：挂载于 `godot/scripts/difficulty_dialog.gd` 的 `ensure_window()` 内，按 `MODEL.ORDER` 排布三枚巡礼誓印徽章，实时点亮当前 `model.tier` 并以差异化锻铸纹章区分三档（从容：庇护提灯环；标准：交叉骨针与古铜钟；严苛：荆棘铁冠）。
  - `DisplayCalibrationBanner`：挂载于 `godot/scripts/display_dialog.gd` 的 `ensure_window()` 内，左侧以锻铜光学棱镜槽实时呈现三枚高对比巡礼信号色标（绯红险兆三角、鎏金钟龛菱星、盐青护印环）与色觉模式棱镜角标（`off` / `protan` / `deutan`），右侧联动显示帧率上限刻度与垂直同步节拍摆锤。
  - `InquiryThreadBanner`：挂载于 `godot/scripts/narrative_inquiry_desk.gd` 的 `_ready()` 内，在问题列表态呈现雕纹骨针与绯丝卷首徽记及已记/可问计数，进入逐句追问态切换为绷紧绯红证言丝线与逐句封蜡珠步进条（`line_index + 1` / `lines.size()`）。
  - `ReceiptLedgerBanner`：挂载于 `godot/scripts/transaction_receipt_dialog.gd` 的 `_ready()` 内，绘制钟龛红蜡印、32 槽环形收支计数刻度（`report.rows.size() / 32`）及所选结算条目的支出/收入黄铜天平。
- 四处子弹窗均通过 `ResourceLoader.exists("res://scripts/sanctum_subdialogs_chrome.gd")` 与 `load()` 延迟加载并支持空回退，零新增 `ui.settings` 初始控件，同步微调弹窗首选尺寸与列表/详情区最小高度以通过隔离沙箱合同与 `1280x720` / `960x600` / `960x540` 视口适配。
- 新增 `godot/scripts/r15_sanctum_subdialogs_craft_validation.gd` 与 `.github/contracts/r15-sanctum-subdialogs-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --fixed-fps 60 --verbose`）下验证全部四款横幅渲染差异、图元预算、动效冻结、实机弹窗联动与音频零泄漏回收，并通过全部既有回归与 10 项静态门禁。
