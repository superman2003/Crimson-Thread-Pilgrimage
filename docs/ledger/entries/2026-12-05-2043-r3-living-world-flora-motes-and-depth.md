## 2026-12-05：R3-WP4 六区刀风/擦身动态微生态、19 材质地表飞溅涟漪、双层大气浮尘与景深轮廓光（R3-WP4 / V03-Living-World）

- **零侵入只读玩家采样器 + 六区刀风/擦身弹簧微生态（`godot/scripts/world_reactive_flora.gd`、`level_scenery.gd`、`first_court_presentation.gd`、`obsidian_switchback_art.gd`）**：
  - 严守不修改任何 `player_*.gd` 脚本的并行隔离红线：在区域级微生态与地表特效节点中只读采样 `level.player` 的位置、速度、着地态、冲刺、滑墙、折返、步态相位及挥砍有效首帧脉冲，自动避开传送跳变与非活跃预构建容器（`LEVEL_HOST.owns()`）。
  - 在 `LEVEL_HOST.region_parent(level)` 同级独立挂载 `WorldReactiveFoliage`（不触碰任何既有装饰节点子节点数，不占 `SECONDARY_GROUP` 战斗预算）：按六区地形/平台确定性生成苔草与小铜铃穗、垂链滴水丝、悬垂书签与残页簇、荧光孢子茎、残祷旗与烬苇、金红丝幔，以预分配 `PackedFloat32Array` 跑 30Hz 视口裁剪二阶阻尼弹簧；擦身顺摆、挥刀剧烈扫摆并向 `WorldSurfaceVfx` 注入 2~4 枚碎屑。
  - 为 `Landmark_*` 软地标（`bell`/`leaf`/`banner`/`pages`）补打 `landmark_motif` 元数据并仅施加 `±0.035 rad` 阻尼 `skew`（严禁改 `position`/`scale`/`modulate.a`）；为 `PathLamp` 与 `SwitchbackBrazierBack` 增加零新增子节点的刀风焰舌微倾与 `DECORATIVE_MOTION` 归零冻结。
- **19 材质联动 64 槽零 GC 地表接触微特效（`godot/scripts/world_surface_vfx.gd`）**：
  - 单节点 64 槽预分配环形缓冲（`z_index = 34`，独立于 `SECONDARY_GROUP`），复用 `player_audio.gd::footstep_material_key(player)` 与接触面 `footstep_surface` 元数据，覆盖全部 19 种地表材质在落脚、急停折返、起跳、轻/重落地、滑墙与地面冲刺中的差异化飞溅、水纹 `draw_arc` 扁平涟漪、铜火星、盐尘纸屑、荧光孢子露珠、风灰烬星与银骨绯金丝屑，并在低闪光或减少装饰动态模式下自动降级为克制静态落点印记。
- **六区双层大气浮尘、刀风涡流与空气透视薄幕（`godot/scripts/world_atmosphere_motes.gd`、`flat_map_art.gd`）**：
  - 将 `flat_map_art.gd` 背景淡出着色器提升为 `static var backdrop_fade_shader`，消除切区重复 `Shader.new()` GLSL 编译开销；新增独立 `AtmosphericVeil`（`z_index = -96`，作用于 Ch2~Ch6 及 Ch1 非开场房，绝不修改非开场房 `PaintedBackdrop.modulate`）。
  - 在 `FlatMapArt` 下挂载非 `Parallax2D` 单节点 `WorldAtmosphereMotes`（48 颗预分配视口环形取模微粒，中景 `z = -81` + 近景极淡 `z = 11` 且避开主角 110px 焦点圈），呈现六区气候动势、Boss 房 50% 降密及刀风/冲刺局部涡流扰动。
- **Ch2~Ch6 坡道色温顶缘、暗室 opt-in 微轮廓光、`CaveWorld` 清理与 `DECORATIVE_MOTION` 补漏（`chapter_terrain.gd`、`hit_flash.gdshader`、`grounded_run_part.gdshader`、`thread_doll_run_presentation.gd`、`cave_world.gd`、`hidden_route_clue.gd`）**：
  - `chapter_terrain.gd` 完整保留 Ch1 `FIRST_COURT.edge_color` 原值，为 Ch2~Ch6 按主题赋予匹配色温明度的 `WalkableContour` 及暗接触影线（未改动任何岩石 shader）。
  - 在 `hit_flash.gdshader` 与 `grounded_run_part.gdshader` 新增默认严格为 `0.0` 的 `rim_strength` / `rim_color`（同步 `thread_doll_run_presentation.gd`），由活跃区域 `WorldAtmosphereMotes` 仅在真实暗室（`0.24`）或暗调区（`0.12`）按需开启并在离场时归 `0.0`，确保独立 `Player.tscn` 与 46 种敌人受击闪白像素输出 100% 零差异。
  - 移除 `cave_world.gd` 在 `z_index = 12` 覆盖主角前方的遗留亮绿存盘圆斑；将 `hidden_route_clue.gd` 接入 `DECORATIVE_MOTION.new().step(self, delta)`，响应界面/加载/死亡/减少动态冻结并保留静态裂缝可读性。
- **回归验证与门禁（Godot 4.6.1 + Python，全部 `failures=0`、0 引擎报错）**：
  - 在 `decorative_motion_validation.gd` 与 `world_material_validation.gd` 增补刀风微生态、多材质地表涟漪、双层浮尘与 Boss 降密、暗室 `rim_strength` 默认 `0.0` 安全与离场清零、`CaveWorld` 绿斑清除、`backdrop_fade_shader` 静态复用及 `hidden_route_clue` 冻结断言。
  - 全绿实测：`decorative_motion`（全工程 `85/85` + 隔离合同 `51/51`）、`world_material`（`3214/3214`）、`parallax_layout`（`824/824`）、Real-GL `player_idle_motion`（`233/233`）、Real-GL `player_layered_idle`（`214/214`）、`grounded_run`（`20198/20198`）、`player_movement_art`（`97/97`）、Real-GL `enemy_hit_feedback`（`623/623`，46 角色）、`first_court_experience`（`486/486`）、`rain_foundry_experience`（`366/366`）、`salt_archive_experience`（`185/185`）、`greenhouse_experience`（`202/202`）、`obsidian_experience`（`209/209`）、`silent_crown_experience`（`429/429`）、`rest_point_safety`（`points=45 checks=398`）、`ending_doors_beat`（`87/87`）、Real-GL `combat_visual_budget`（`44/44`）+ `secondary_visual_budget`（`52/52`），以及额外回归 `hidden_routes`（`266/266`）与 `world_rim`（`12330/12330`）；Python 门禁 `build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py`、`audit_export_contents.py`、`test_ui_text_colors.py`、`audit_ui_translations.py` 全部通过。
