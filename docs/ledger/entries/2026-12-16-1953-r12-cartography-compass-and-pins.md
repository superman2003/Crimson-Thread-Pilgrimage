## 2026-12-16：制图界面钟骨罗盘徽章、归途结丝茧信标与镌刻地标微章（WP-R12-3）

- 新增 `godot/scripts/map_marker_craft.gd`，在 `SurveyMapView` 内挂载单个持久化 `MOUSE_FILTER_IGNORE` 自定义绘制层 `MapMarkerCraftOverlay`，于静止帧与视图重绘间保持 0 新增子节点、不修改 `map_draw_root` 既有标签坐标或 `map_pin_layout_checks` 排版边界，所有色值均使用顶层命名常量。
- 实现三类制图工艺表现：
  - **钟骨罗盘实时定位徽章**：仅在已装备钟骨罗盘或开启导航辅助并渲染位置标记时显示，绘制纸面墨影、铸铜骨质四向星盘表圈、绯丝中心宝石、随角色朝向翻转的指针及 `30Hz` 呼吸金光定位环（`DECORATIVE_MOTION.enabled = false` 或地图隐藏时静止且 0 主动重绘）。
  - **归途结丝茧信标**：在 `death_recovery_map.gd` 保留既有文字、坐标与回收契约的同时同步落点元数据，于未取回的归途结坐标绘制悬垂于双微丝刻度间的绯金织丝茧徽与琥珀金扩散定位波纹，取回后即刻清除。
  - **镌刻地标与玩家图钉微章**：在已补绘区域与世界总览上按严格地图知识门控与筛选模式绘制钟龛铜钟拱、工匠锤针徽、制图师罗盘卷轴、锁闭铁栅/已通双箭门径与三类玩家图钉（目标/留意/回访）金属蜡封钉头，不泄露未购底图或未补绘房间。
- 新增验证脚本 `godot/scripts/r12_map_compass_pins_validation.gd` 与合同 `.github/contracts/r12-map-compass-pins.yml`，通过 Godot 4.6 无头与 OpenGL3 零泄漏校验、既有地图与图钉回归套件以及 Python 静态与契约检查。
