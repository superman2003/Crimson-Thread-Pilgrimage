## 2026-12-20：首批 6 张 P1 缺失物品图标、战斗 HUD 锻铜圣匣贴图与通用按钮九宫格接入（WP-R20-5）

- **独立静态缓存加载与隔离沙箱回退层（`godot/scripts/ui_reliquary_art.gd`、`godot/scripts/application_close.gd`）**：
  - 集中管理 `C-003`（`hud_plate_and_panel_9patch.png`）、`C-004`（`hud_health_vessel_states.png`）、`C-005`（`hud_silk_spool_gauge.png`）、`C-006`（`hud_crest_and_tactical_slots.png`）、`C-008`（`pilgrimage_button_9patch.png`）与 `C-035`（`missing_items_and_ui_icons_patch.png`）6 张图集的 `ResourceLoader.exists()` + LFS 指针守卫 + 静态缓存加载，自动挂接 `root.tree_exiting` 并在 `application_close.gd` 释放缓存；在隔离沙箱无水合 LFS 时返回 `null` 优雅回退程序化绘制且不增加任何 `Control` 子节点。
- **`C-035` 缺失物品图标、战具图标与旧第三方 UI 图标替换（`godot/assets/sprites/original_items/manifest.json`、`godot/scripts/interface_hud.gd`、`godot/scripts/interface_build_refresh.gd`、`godot/scripts/main_level.gd`、`godot/scripts/item_art_prewarm_validation.gd`）**：
  - 为 `silent_mark_moss`、`pollen_filter`、`burned_banner_ash`、`final_charm_crimson_loop`、`salt_page_1_3`（含 `salt_page_1..3`）、`greenhouse_song_page`、`seventh_name_parts`（含 `seventh_name_part_1..5`）以及 `tri_pin` / `relic_tool_tri_pin`、`spike_sphere` / `relic_tool_spike_sphere` 配置 `missing_items_and_ui_icons_patch.png` 独立切片，彻底消除 `map_fragment` 通用卷轴回退。
  - 在 HUD 战术卡与构筑面板将 `tri_pin` / `spike_sphere` 图标升级为 `C-035` 原创 `AtlasTexture`（隔离沙箱优雅回退既有 SVG），并将 `main_level.gd` 中 `SPRITES.hud_key` / `hud_heart` / `hud_coin` 的旧 `sprites/ui/kenney/` 路径全部切换为原创手绘图集；同步更新 `item_art_prewarm_validation.gd` 校验全部 7 张物品图集的后台预热零同步解码契约。
- **`C-003`–`C-006` 核心战斗 HUD 锻铜圣匣接入（`godot/scripts/pilgrimage_chrome.gd`、`godot/scripts/hud_spool_chrome.gd`、`godot/scripts/heal_reservation_track.gd`）**：
  - 接入 `C-003` HUD 底板与面板九宫格锻铜边框、`C-004` 四态生命器皿（满血/空壳/低血裂纹/回血镀金闪光）、`C-005` 丝轴线锭/能量槽/缠丝填条/阈值菱扣与回血预留锻铜凹槽底衬、`C-006` 契印圆徽基座与战具/线术四槽边框。
  - 严格保留 `hud_card`（`330×106`）与 `hud_occlusion` 边界/淡化、`card.get_child(0)` 为 `CHROME` 及 `StyleBoxEmpty`、`heal_reservation_track.gd`（`(30, 236)` / `(300, 4)`）不遮挡上方 `HealReservationReadout`、`MOUSE_FILTER_IGNORE`、`DECORATIVE_MOTION` 冻结与零 `antialiased = true`。
- **`C-008` 通用锻铜按钮四态九宫格底框接入（`godot/scripts/interface_theme.gd`、`godot/scripts/pilgrimage_button.gd`）**：
  - 为 `PilgrimageButton` 接入 `pilgrimage_button_9patch.png` 四态（`normal` / `focus` / `pressed` / `disabled`）九宫格 `StyleBoxTexture`（完整保持 `20×8` 内容边距、`focus` 透明覆盖与镂空焦点金框，不遮挡文字且不影响原生对话框 `StyleBoxFlat`、`hud_medallion` 微章与 `inscription_tab` 页签），完整保留触觉音效、焦点滚入、溢出 tooltip 与零 AA 绘制。
- **专项回归与合同（`godot/scripts/r20_icons_and_hud_art_validation.gd`、`.github/contracts/r20-icons-and-hud-art.yml`）**：
  - 覆盖静态零 AA / 无 `sprites/ui/kenney/` / 无硬 `preload` 门禁、6 张 P1 图集尺寸与切片越界校验、`C-035` 全部物品/战具/UI 图标切片与缓存校验、水合与隔离回退双模式 HUD/按钮渲染及像素验收，并补充 CI 合同与台账校验。
