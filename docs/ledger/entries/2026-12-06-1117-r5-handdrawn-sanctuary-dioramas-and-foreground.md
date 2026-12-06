## 2026-12-06：远景去雾消接缝、全游 20 钟龛/25 NPC 手绘建筑剧场与 1.36x/1.52x 柔焦掠屏最前景（WP-R5-3）

- **远景去灰雾、消除平铺网格线与中远景 36 件 `decor_atlas` 语义归位（`godot/scripts/flat_map_art.gd`）**：
  - 修正 `PaintedBackdrop` 的 `scale_value` 与 `origin`，同时覆盖横纵全视口 `parallax_reach`（严格保持 `tile.y >= 960` 且 `scale <= 1.25`），并在内联 Shader 中引入 `0.5 * TEXTURE_PIXEL_SIZE` 半纹素安全钳制、收窄上下边缘暗带至 `0.018`，以深邃对比曲线替代原先冲淡手绘原画的 `0.60` 死灰乘法，彻底根除温室等章节的水平暗色接缝带与糊墙纸雾感。
  - 为六章全部 36 件 `decor_atlas.png` 资产建立天顶悬吊、落地基座与墙面构件三类语义锚定规则，消除 7% 矩形切边水印感并融入章节空气透视剪影色温。
- **20 座钟龛与 25 位 NPC 厚重手绘建筑微缩剧场（`godot/scripts/world_sanctuary_diorama.gd`、`godot/shaders/sanctuary_prop.gdshader`）**：
  - 零新增区域贴图（100% 复用已预热驻留的 `decor_atlas.png`、`platform_atlas.png` 与常驻 `original_interactables/atlas.png`，`ART.textures` 增量为 `0`），在不改动任何 `SavePoint` / `NPC` `Area2D` 子节点与 `Landmark_silent_throne`（`z=-84`）的前提下自动探测支撑台边界与顶棚高度（自动适配圣所扩容坐标）：
    - `SanctuaryBackstage`（`z=-14`）：以 `gate_open` 古藤红结哥特石拱门框套叠六章高清主祭坛、哥特满书大书柜、双铁链大吊钩天车、法兰竖管、绯红战幡与白骨圣座；
    - `SanctuaryFurnishings`（`z=-11`）：按铁匠/学者/园丁/商贩/守望者身份布置滴蜡包铜木箱 `chest_closed`、四烛法典诵经台、暖铜灯木长椅 `rest_root`、花坛与顶部手绘主吊灯 `decor[5]` 及入顶锁链；
    - `SanctuaryCarpets` & `SanctuaryWarmGlow`（`z=-1`）：铺设雕花石阶垫台、垂出石沿 `11.5px` 的绯红鎏金流苏织锦地毯、融蜡暖烛簇及共享静态 `BLEND_MODE_ADD` 柔暖光池。
- **`1.36×` / `1.52×` 巨幅手绘柔焦掠屏最前景（`godot/scripts/world_foreground_occluders.gd`、`godot/shaders/foreground_defocus.gdshader`）**：
  - 以普通 `Node2D` 挂入 `FlatMapArt`（死守直接 `Parallax2D` 子节点数 `== 3`），在视口裁剪下零动态子节点批绘 `z=16`（`1.36×` 跨房门洞 `445~555px` 压黑哥特巨柱/竖管/银骨刺柱 + 厅堂/圣所顶角双大铁钩、悬臂铜钟、残破挂幡、粉花藤幔、骨铃帘）与 `z=19`（`1.52×` 超近景四角柔焦剪影 + 低频散景浮光，严格遵守 `DecorativeMotion` 暂停/叠层冻结契约）；
  - `foreground_defocus.gdshader`（无 `hint_screen_texture`）严格钳制在单件 `region_uv` 内执行 5-tap 圆盘柔焦，压暗为 `8%~13%` 章节深丝绒墨色并勾勒微弱天光轮廓，同时在主角与视口内活跃敌怪周围 `155px` 平滑退让至 `0.18`，绝不遮挡落脚点与战斗预警。
- **回归验证（`godot/scripts/world_streaming_validation.gd`）**：
  - 增补 `FlatMapArt` 直接 `Parallax2D == 3`、全量钟龛/NPC 剧场与最前景遮挡层挂载、`region_texture_held == 3` 及零 `terrain_atlas.png` / `rock_mass_large.png` 驻留校验；通过 Godot 4.6.1 Headless 12 项区域/视差/材质/体验回归套件、Real-GL `combat_visual_budget` 与 Python 静态审计门禁。
