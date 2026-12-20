## 2026-12-20：羊皮堪舆地图、罗盘与图钉 5 张 P1 手绘图集运行时接入（WP-R21-2）

- **安全图集缓存与隔离回退层（`godot/scripts/ui_cartography_art.gd`）**：
  - 统一管理 `C-013`（`cartography_frame_and_compass_rose.png`，1024×512）、`C-014`（`map_room_parchment_tiles.png`，512×256）、`C-015`（`map_compass_and_cocoon_beacon.png`，256×128）、`C-016`（`map_markers_and_pins_sheet.png`，512×128）与 `C-017`（`map_route_arrow_and_gate_seal.png`，256×64）5 张图集共 32 个切片。
  - 引入 8 字节 PNG 魔数校验（`0x89 50 4E 47 0D 0A 1A 0A`）、`ResourceLoader.load` + 本地未 import 时的 `Image.load_png_from_buffer` 兜底、缺失项空值缓存、`set_fallback_override(bool)` 回退切换开关，以及 `tree.root.tree_exiting` 单次自动清缓存，确保 OpenGL3 `--verbose` 退出零 `Leaked instance` 与零 `resources still in use`。
  - 所有既有脚本均采用无静态资源泄漏的 `ResourceLoader.exists` 延迟加载辅助，避免隔离沙箱合同（如 `run_map_pin_relocation_contract.py`）出现 `preload` 缺失报错。
- **卷轴外框、八向罗盘与六章羊皮纸房间拼块接入（`godot/scripts/survey_map_surface.gd`、`godot/scripts/hand_drawn_map_room.gd`、`godot/scripts/cartography_runtime.gd`）**：
  - 接入 `C-013` 卷轴外框（五段横向拼装保真顶部蜡封与底端铜饰、中心全透明不遮挡房间）与角隅八向黄铜罗盘玫瑰（沿用兄弟去重逻辑，世界图六区不重复叠加）。
  - 接入 `C-014` 8 枚房间拼块与六章低明度矿彩 `modulate` 融合，区分未探索（`hatched`）、已探索（`explored`）、已发现隐藏室（`dashed` 复古赭金质感）与当前所在房间四角鎏金包角（`current_nw`/`ne`/`sw`/`se`），确保 `#dfcfb0` 羊皮墨线与房间标记高对比度；同时为制图师纸页引路（`CartographerPaperTrail`）接入 `C-014` 羊皮纸片，保持 `hand_drawn_map_room.gd` 零 `preload` 与零 AA 契约。
- **钟骨罗盘、归途结丝茧信标、16 枚地点徽章/图钉与跨区路线导向接入（`godot/scripts/map_marker_craft.gd`、`godot/scripts/death_recovery_map.gd`、`godot/scripts/map_player_pins.gd`、`godot/scripts/atlas_route_cue.gd`）**：
  - 接入 `C-015` 玩家钟骨罗盘（严格遵循 Godot 4.6 负宽原地水平翻转实现左右朝向切换）与归途结丝茧信标，同步在 `death_recovery_map.gd` 为归途结按钮、定位操作与地图标记挂载 `C-015` 丝茧图标及元数据。
  - 接入 `C-016` 全部 8 枚地点微徽章（钟龛/工匠/制图师/行商旧路/首领门/捷径齿轮/封印蜡锁/危险秘眼）与 4 类图钉常态/高亮态（在 `map_player_pins.gd` 维护统一映射，`MapMarkerCraftOverlay` 跟随图钉列表选中态切换高亮切片），严格维持 `MOUSE_FILTER_IGNORE`、`FOCUS_NONE`、零新增 `Control` 子节点、`DECORATIVE_MOTION` 冻结与 `reduced_flash` 安全衰减。
  - 接入 `C-017` 黄铜指南箭头（`arrow`）、虚线导引节点（`node`）及双杠锁封（`locked`）/ 能力封印（`ability`）菱印，旋转后均复位 `draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)`，保留 `< 20` 零 AA 原语预算与完整回退路径。
- **专项验证与 CI 合同（`godot/scripts/r21_cartography_map_art_validation.gd`、`.github/contracts/r21-cartography-map-art.yml`）**：
  - 覆盖静态卫生、5 张图集 32 切片尺寸与非空像素校验、水合/回退双模式 OpenGL3 像素验收、Godot 4.6 原地翻转校验、六章配色与高对比度校验、实时世界图/区域图联动与零泄漏退出，并纳入既有地图回归矩阵与隔离合同校验。
