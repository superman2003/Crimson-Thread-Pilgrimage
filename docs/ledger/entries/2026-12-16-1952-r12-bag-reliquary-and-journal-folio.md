## 2026-12-16：行囊圣物标本台、分类骨针徽记与旅记彩饰卷页工艺（WP-R12-2）

- 新增纯矢量自定义绘制模块 `godot/scripts/bag_journal_chrome.gd`（全部色彩使用顶层命名 `const PAL_*` 调色板常量），在 `BackpackOverlay` 内挂载 `MOUSE_FILTER_IGNORE` 且位于图标与文本层之下的 `BagReliquaryChrome` 与 `JournalFolioChrome`，接入 `interface_bag.gd` 与 `interface_journal.gd`：
  - **巡礼行囊标本台与分类徽记**：为右侧详情井 `Rect2(724, 136, 356, 444)` 增加冷铁与古铜双层哥特圣物框、铆钉角饰、随分类自适应着色的暖琥珀标本台光晕（`织具` 绯丝、`遗物` 古金、`材料` 铜岩、`要物` 象牙封印、`碎钱` 暖琥珀）及骨针菱扣分割线；在 `bag_tabs` 下方渲染追踪全部 6 个分类的锻造骨针底线与分类微徽记；为右上角 `bag_currency` 增添松脂珠与绯丝绳八角框饰。
  - **旅记与图鉴彩饰卷页**：切入「旅记」时显现 `JournalFolioChrome`，在右侧阅读页绘制缝线羊皮卷页边距、哥特羽笔冠饰与非重叠右上角绯金火漆完成印章（区分已完成委托、已击败首领/普通敌人图鉴、已拾得证词与主线/结局完成态），在收藏或书签标记时于左上角垂挂织金绯丝书签带，并在 `journal_filters` 当前筛选按钮下方绘制同步指示条。
  - **行为与无障碍零回归**：100% 保留按钮尺寸位置、`#972`/`#914` 网格方向键预览同步、`#991`/`#992` 材料与碎壳详情折叠、`U06` 中英切换、`N01` 回看来源弹窗与 `reading_scroll` 右摇杆滚动；`DECORATIVE_MOTION.enabled = false` 或面板隐藏时稳态严格零重绘。
- 新增验证脚本 `godot/scripts/r12_bag_journal_craft_validation.gd` 与 CI 合同 `.github/contracts/r12-bag-journal-craft.yml`，本地在 Godot 4.6 无头模式与 OpenGL3 `--verbose` 模式下全部通过且 0 泄漏，同时通过 `inventory_map`、`reading_scroll`、`journal_desk`、`ui_redesign`、`ui_world_integration`、`page_type_scale`、`ui_text_order` 回归与全部 UI/导出/合同/台账 Python 门禁。
