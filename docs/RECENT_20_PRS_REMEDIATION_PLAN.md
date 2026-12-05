# 最近合并 20 个 PR（#799–#837）问题审计与并行修复拆单规格

> **基线提交**：`origin/main` @ `1ffe832288f9cd678942a7c0139afceae79bf519`（2026-12-04 16:27:37 UTC）
> **审计范围**：按 `mergedAt` 严格倒序排列的最近 20 个已合并 PR（`#837`、`#833`、`#834`、`#836`、`#835`、`#831`、`#832`、`#830`、`#829`、`#828`、`#827`、`#826`、`#820`、`#825`、`#802`、`#819`、`#815`、`#799`、`#809`、`#824`）
> **文档用途**：供后续修复 Agent 直接按工作包（`WP-1` ～ `WP-6`）领单执行。文中所有文件路径与行号均已在基线快照逐行核对。

---

## 一、给修复 Agent 的四条铁律（动手前必读）

1. **禁止继续「逐怪贴默认关闭的 JSON 布尔开关」**：
   - 近期连续出现「先给 1 只怪贴 `recover_on_travel_block` / `land_on_rise_block` / `min_runway` / `share_body_and_strike_contact` → 43 分钟后再开新 PR 删断言批量补贴、还漏改 `inherit_species_motion_policy` 与 `build_list.py` 黑名单」的反模式。
   - 凡属某类运动学（地面 `vault` / 位移 `lunge & combo` / 飞行 `dive`）的通用物理与受伤不变量，**必须在引擎脚本层按攻击类型默认生效**，仅极少数特例允许显式 `false` / `0` 豁免。
2. **禁止在回归测试里写「屏蔽真实逻辑的假桩（Mock）」或「仅供测试读取的假字段」**：
   - 严禁像 `#827` `RecordingFeel.hitstop()` 那样覆写父类方法不调 `super` 来掩盖 deadline 吞顿帧；严禁像 `#836` `EndingGateCraft.emblem_segments` 那样在生产类里声明 `_draw()` 从不读取的成员变量凑断言。
   - 物理碰撞/扫掠修复**必须**构造真实 `StaticBody2D` / `CharacterBody2D` 并 `await physics_frame`；遮挡与图层修复**必须**断言与真实 `Player` 节点的有效全局 `z_index` 大小关系。
3. **严格按下方 `WP-1` ～ `WP-6` 文件边界拆单，禁止跨包混改大杂烩**：
   - 下方 6 个工作包已按代码文件归属做互斥切分，支持多 Agent 在各自 `~/code/<branch>` 工作树并行开发而不产生合并冲突（开启 `GIT_LFS_SKIP_SMUDGE=1` 创建工作树，仅按需 `git lfs pull --include=...`）。
4. **同步闭环 CI 合同路径与台账**：
   - 严禁新增 `.github/workflows/*.yml`；检查所改脚本与章节 JSON 是否已被对应 `.github/contracts/*.yml` 的 `on.pull_request.paths` 覆盖。
   - 提交前必跑：`python3 tools/build_ledger.py --validate`、`python3 tools/test_build_ledger.py`、`python3 tools/ci/contracts.py lint`、`python3 tools/ci/test_contracts.py`，并在 `docs/ledger/entries/` 新增单条记录（切勿手改 `docs/UPGRADE_TASK_LEDGER.md`）。

---

## 二、并行修复工作包总表（`WP-1` ～ `WP-6`）

| 工作包 | 优先级 | 包含问题编号 | 独占修改文件边界（互不重叠） | 必跑验收套件 / 工具 |
| :--- | :---: | :--- | :--- | :--- |
| **WP-1：世界渲染、宿主查找与图层遮挡修复** | **P0** | `ISS-01`、`ISS-02`、`ISS-03`、`ISS-04` | `godot/scripts/level_host.gd`、`godot/scripts/greenhouse_rootrun_art.gd`、`godot/scripts/ending_gates.gd`、`godot/scripts/flat_map_art.gd`、`godot/scripts/first_court_presentation.gd`、`godot/scripts/level_props.gd`、`godot/scripts/ending_doors_beat_validation.gd`、`godot/scripts/parallax_layout_validation.gd`、`godot/scripts/world_material_validation.gd` | `ending_doors_beat`、`decorative_motion`、`parallax_layout`、`world_material`、`greenhouse_experience` |
| **WP-2：玩家打击顿帧、PCK 导出探测与标题菜单修复** | **P0** | `ISS-05`、`ISS-06`、`ISS-07`、`ISS-08` | `godot/scripts/feel_kit.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_controller.gd`、`godot/scripts/player_melee_feedback_validation.gd`、`godot/scripts/player_action_sfx_sync_validation.gd`、`godot/scripts/title_card.gd`、`godot/scripts/title_card_validation.gd`、`godot/scripts/seal_presentation.gd`、`godot/scripts/audio_stream_source.gd` | `player_melee_feedback`、`player_action_sfx_sync`、`title_card`、`seal_system` |
| **WP-3：敌人/Boss 防双伤、闪移边界与二阶段开场收口** | **P0 / P1** | `ISS-09`、`ISS-10`、`ISS-11`、`ISS-12` | `godot/scripts/enemy_effects.gd`、`godot/scripts/boss_combat_style.gd`、`godot/scripts/boss_behavior_brain.gd`、`godot/data/boss_behavior_trees.json`、`godot/scripts/sparring_arena.gd`、`godot/scripts/boss_behavior_validation.gd`、`godot/scripts/sparring_hall_validation.gd`、`godot/scripts/minor_enemy_skill_art.gd`、`godot/scripts/minor_enemy_skill_art_validation.gd` | `boss_behavior`、`sparring_hall`、`minor_enemy_skill_art` |
| **WP-4：敌人碰撞层解耦与统一运动学默认契约** | **P1** | `ISS-13`、`ISS-14`、`ISS-15`、`ISS-16` | `godot/scenes/Player.tscn`（或运行时碰撞层初始化）、`godot/scripts/player_damage.gd`、`godot/scripts/enemy_motion_sweep.gd`、`godot/scripts/enemy_attack_phases.gd`、`godot/scripts/enemy_attack_choice.gd`、`godot/scripts/enemy_lifecycle.gd`、`godot/scripts/enemy_ground_body.gd`、`godot/scripts/enemy_actor.gd`、`godot/data/original_creature_combat.json`、`art_requests/minor_enemy_skills_v4/build_list.py`、`godot/scripts/enemy_attack_motion_validation.gd`（按域拆分） | `enemy_attack_motion`、`ability_movement`、`player_state_cleanup` |
| **WP-5：可选试炼状态机、问路漏网清洗与 HUD 配置闭环** | **P1** | `ISS-17`、`ISS-18`、`ISS-19`、`ISS-20` | `godot/scripts/optional_challenges.gd`、`godot/scripts/region_state.gd`、`godot/scripts/level_dialogue.gd`、`godot/data/demo_ch01..ch06_*.json`（仅试炼配置与 `npc_obsidian_guide` 问路句）、`godot/scripts/settings_profiles.gd`、`godot/scripts/controller_preferences.gd`、`godot/scripts/interface_hud.gd`、`godot/scripts/interface_settings.gd`、`godot/scripts/world_wayfinding.gd`、`godot/scripts/world_passage.gd`、`godot/scripts/optional_challenges_validation.gd`、`godot/scripts/story_guidance_validation.gd`、`godot/scripts/ui_world_integration_validation.gd` | `optional_challenges`、`story_guidance`、`ui_world_integration`、`six_region_passage_network` |
| **WP-6：CI 合同路径补齐、双材质脚步收敛与背包文案门禁** | **P1 / P2** | `ISS-21`、`ISS-22` | `.github/contracts/*.yml`、`tools/ci/`（新增导出路径静态检查）、`godot/scripts/world_platform_body.gd`、`godot/scripts/chapter_terrain.gd`、`godot/scripts/player_audio.gd`、`godot/scripts/audio_construction_validation.gd`、`godot/data/item_use_summaries.json`、`godot/data/ui_en_hints.json`、`godot/scripts/interface_bag.gd`、`godot/scripts/inventory_map_validation.gd` | `contracts.py lint`、`test_contracts.py`、`audio_construction`、`inventory_map`、`audit_ui_translations.py` |

---

## 三、逐项问题深度说明与修复规格（`ISS-01` ～ `ISS-22`）

---

### WP-1：世界渲染、宿主查找与图层遮挡修复（P0）

#### `ISS-01` [P0｜引入自 #836] `LEVEL_HOST.of()` 仅查直接父节点，导致 `TreeCrownBranchFlex` 100% 死代码且 3 处新动画弹窗/死亡不冻结
- **问题定位**：
  - `godot/scripts/level_host.gd:12-16`（`static func of(node: Node) -> Node`）
  - `godot/scripts/greenhouse_rootrun_art.gd:75-135, 186`（`TreeCrownBranchFlex` 被 `terrain.add_child(flex_node)` 挂在 `ChapterTerrain` 下，L85 调 `LEVEL_HOST.of(self)`）
  - `godot/scripts/ending_gates.gd:331-334`（`EndingGateCraft` 挂在 `Area2D` 结局门节点下，内部 `DecorativeMotion` 调 `LEVEL_HOST.of(actor)`）
  - `godot/scripts/rain_foundry_service_art.gd`（`FoundryWheelAxleRef` 挂在 `FlatMapArt` 下，内部 `DecorativeMotion` 调 `LEVEL_HOST.of(actor)`）
- **根因与复现证明**：
  - `main_level.gd:608` 仅在 `region_root` 容器上标记了 `&"level_host"` meta。
  - `level_host.gd:12-16` 当前实现只查 `var parent := node.get_parent()` 一层：当节点挂在二级/三级子节点（`ChapterTerrain`、`FlatMapArt`、`EndingGate Area2D`）下时，`parent.has_meta(META)` 为 `false`，直接返回 `ChapterTerrain` 等中间节点而非 `level`！
  - 结果 `TreeCrownBranchFlex._process()` 中 `host.get("player")` **永远为 `null`**，`on_floor` 恒 `false`，60 行枝台受压轻弯与叶尖垂落逻辑在实机一帧都不会触发；同时 `decorative_motion.gd` 通过 `LEVEL_HOST.of(actor)` 读取 `active_overlay` / `world_loading` / `chapter_transitioning` / `player` 全部拿到 `null`，导致打开背包/暂停弹窗、跨区加载、角色死亡时上述 3 个新动画全部失控继续跑。
  - 附加裁剪缺陷：`TreeCrownBranchFlex` 将跨度 `y = 948..1494`（546px 高）的 6 块枝台塞进同一个 `Node2D`（锚点 `y = 1225.9`），上下两端距锚点 `±278px`，超出 `decorative_motion.gd` 单点视口裁剪裕度（`MARGIN = 260`），在 `1.25x` 镜头下顶/底枝台仍在屏内时就会被误判离屏冻结。
- **修复规格**：
  1. 修改 `godot/scripts/level_host.gd::of(node)`：沿祖先链向上遍历（`var cur := node.get_parent(); while cur != null:`），若 `cur.has_meta(META)` 则返回 `cur.get_meta(META)`；若遍历到根仍未命中，保持向后兼容返回 `node.get_parent()`（使单测里直接挂在普通 `Node` 桩下的旧用例不受影响）。
  2. 将 `TreeCrownBranchFlex` 改为**每块单向枝台（`crown_up_a..f`）各自挂载独立实例**（或为 `decorative_motion.gd` 支持 `visibility_rect` 包围盒裁剪），消除 546px 跨度单锚点误裁剪。
- **必补回归验收**：
  - 在 `greenhouse_experience_validation.gd`（或 `decorative_motion_validation.gd`）实机加载 `demo_ch04_broken_string_greenhouse`，把真实 `Player` 站上 `crown_up_a` 跑物理帧，断言对应 `TreeCrownBranchFlex` 的弯曲量 `> 0`；打开 `active_overlay = "map"` 时断言 `TreeCrownBranchFlex`、`EndingGateCraft`、`FoundryWheelAxleRef` 均停止相位推进。

#### `ISS-02` [P0｜引入自 #836] 三扇结局门 `EndingGateCraft`（`z_index = 7`）不透明多边形将主角（`z_index = 0`）活埋在门后，且含无用测试假字段
- **问题定位**：
  - `godot/scripts/ending_gates.gd:20, 42, 56, 69`（`var emblem_segments := 0`，`_draw()` 全程未读取）
  - `godot/scripts/ending_gates.gd:299, 328, 333, 358`（`EndingGateSprite z = 6`、`EndingGateCraft z = 7`、`EndingGateGlow z = 8`、`EndingGateCrest z = 9`）
- **根因与复现证明**：
  - 主角静止与交互态 `AnimatedSprite2D` 位于 `z_index = 0`（跑动态 `thread_doll_run_presentation.gd` 双腿也在 `z = 0 / -10`，仅躯干在 `z = 20`）。
  - `#836` 把 `116×160`、`alpha = 0.94` 的深色不透明石门 `EndingGateCraft` 设在 `z_index = 7`，导致玩家走到王座前三扇结局门前驻足看交互提示时，**整个人被石门完全盖在背后看不见**；跑动路过时则出现「上半身在门前、两条腿穿在石门后」的穿模断层。
  - 同时 `EndingGateCraft.emblem_segments` 在 `_draw()` 中 0 次引用，纯粹为了应付 `ending_doors_beat_validation.gd` 的 `>= 8` 断言而写。
- **修复规格**：
  1. 将结局门背景门体集群整体下调至地形与主角后方（例如 `EndingGateSprite z = -4`、`EndingGateCraft z = -3`、`EndingGateGlow z = -2`、`EndingGateCrest z = -1`，保持其高于远景拱肋但严格 `< Player` 最低肢体层 `-10` 或将门体置于 `-14..-11` 区间，需核对 `crown_runback_art.gd` 背景层 `z_index` 确保门在房间背景前、主角全身后）。
  2. 删除假字段 `emblem_segments`，若需校验几何复杂度，改为直接查询实际绘制的多边形数组顶点数或命令列表，并清理被前方多边形完全盖死却留着凑数的半透重复描边。
- **必补回归验收**：
  - 在 `ending_doors_beat_validation.gd` 实例化真实 `World`/第六章王座厅与 `Player`，断言三扇门所有视觉子节点的有效全局 `z_index` 严格小于 `Player` 静止态与跑动态最低可见肢体层。

#### `ISS-03` [P1｜引入自 #834 + #836] Ch4 树冠 6 块单向枝台底沿同时叠画工业 V 型桁架（`#834`）与有机藤枝（`#836`），且漏检地形单向多边形
- **问题定位**：
  - `godot/scripts/flat_map_art.gd:462-468, 534-563, 619-678`（`is_one_way_platform`、`OneWayLedgeGrammar`）
  - `godot/scripts/greenhouse_rootrun_art.gd:75-135`（`TreeCrownBranchFlex`）
  - `godot/scripts/chapter_terrain.gd:84-91, 113`（`CollisionPolygon2D` 单向碰撞）
- **根因与复现证明**：
  - 全六章 530 块独立平台中，仅有 Ch4 `tree_crown` 的 `crown_up_a..f` 共 6 块配置了 `collision_role == "one_way"`（材质 `glassvine_bridge`）。
  - `#836` 与 `#834` 间隔 21 分钟先后合入，两者互不知情：都在这 6 块藤枝台的 `z_index = -1` 底沿区域各自画了一套结构（有机弯曲藤枝 vs 工业金属感 V 型桁架 + 0.8px 错位双顶亮线），视觉直接糊成一团。
  - 此外 `is_one_way_platform()` 只检查 `CollisionShape2D`，不检查 `CollisionPolygon2D`（`chapter_terrain.gd` 单向地形）与 `level_scenery.gd:143` fallback 分支。
- **修复规格**：
  1. `OneWayLedgeGrammar` 按平台 `material` 区分视觉方言：对有机藤木材质（如 `glassvine_bridge`）关闭生硬的工业 V 型折线桁架或与 `TreeCrownBranchFlex` 合一为轻薄透光藤肋底缘，并合并重复的 `WalkableEdge` 与顶线。
  2. `is_one_way_platform()` 同时支持 `CollisionShape2D.one_way_collision` 与 `CollisionPolygon2D.one_way_collision`。
- **必补回归验收**：
  - 在 `world_material_validation.gd` 校验 `glassvine_bridge` 单向台不会同时挂载冲突的双套底沿几何，并覆盖 `CollisionPolygon2D` 单向平台识别。

#### `ISS-04` [P1｜引入自 #834] A4「近景遮挡淡出」实际淡出的是 `z = -101/-84` 背景层、低动态模式全图鬼影化、且每帧 `_process` 无节流全扫
- **问题定位**：
  - `godot/scripts/flat_map_art.gd:167, 177-187, 280, 301-438`（`FlatNearEdges`、`Landmark_*`、`update_near_occlusion`）
  - `godot/scripts/first_court_presentation.gd:29-149`（全 20 座钟龛通用逻辑寄生在第一章脚本，`ShrineWarmth z_index = -7` 被 `z = -5` 地面裁切）
- **根因与复现证明**：
  - `FlatNearEdges` 的 `z_index = -101`，`Landmark_*` 的 `z_index = -84`，均位于地形（`-5..-1`）和主角/敌人（`0`）背后，本就不遮挡角色；当玩家开启「减弱动态」（`DECORATIVE_MOTION.enabled == false`）时，L321-331 把全图所有房间地标一刀切压到 `0.45 * base_alpha`（最终 `0.15~0.19`，第一章开场区叠乘 `0.62` 后仅 `~0.05`），远端地标直接变鬼影。
  - `flat_map_art.gd::_process` 未做节流和视口裁剪，站桩不动也每帧调 `get_nodes_in_group("enemy")` 做 5 次字符串属性探测并遍历 23~45 个节点计算 `fposmod`。
- **修复规格**：
  1. 明确该机制定位：若是「战斗区背景减噪」，减弱动态模式下不得在无战斗/远离焦点时把全屏远端地标永久砍半；若是「真前景遮挡淡出」，应接入真正 `z_index > 0` 的前景遮挡物。
  2. 对齐 `decorative_motion.gd`：引入 30Hz 节流、焦点未移动短路缓存、视口包络外跳过计算，消除每帧字符串反射与 `Dictionary` 分配。
  3. 将全六区钟龛通用调色板从 `first_court_presentation.gd` 抽入通用模块（如 `shrine_presentation.gd`），消除 `level_props.gd` 创建时重复调用两次 `configure_shrine` 的冗余，并修正贴地暖光被 `z = -5` 岩面硬切的问题。
- **必补回归验收**：
  - 在 `parallax_layout_validation.gd` 校验开启减弱动态时非交战远端地标保持正常可读不透明度，并验证静止帧不重复重算全图节点。

---

### WP-2：玩家打击顿帧、PCK 导出探测与标题菜单修复（P0）

#### `ISS-05` [P0｜引入自 #827] 跨帧击杀顿帧补差 `stop_delta` 被 `FeelKit.hitstop()` 静默吞掉，且测试用假桩覆写屏蔽真缺陷
- **问题定位**：
  - `godot/scripts/player_attack.gd:242-284`（`_hit_feedback_profile`、`trigger_hit_feedback` L272-277）
  - `godot/scripts/feel_kit.gd:125-140`（`func hitstop(ms: float, time_scale: float = 0.05)`）
  - `godot/scripts/player_melee_feedback_validation.gd:385-386`（`RecordingFeel.hitstop()`）
- **根因与复现证明**：
  - `feel_kit.gd:125` 明确注释：`冻结世界 ms 毫秒（真实时间）。不叠加：与剩余冻结取较大者`，L135 `if deadline <= _hitstop_deadline_usec: return`。
  - 但 `player_attack.gd:272-274` 在同一次挥击的后续物理帧首次产生击杀时，计算差值 `stop_delta = kill_stop_ms - stop_ms`（重击 `120 - 75 = 45ms`、下劈 `70 - 60 = 10ms`）传给 `player.feel.hitstop(stop_delta)`！
    - 若击杀发生在首段顿帧剩余时间仍 `> stop_delta` 的窗口内（重击前 30ms、下劈前 50ms），`now + 45ms <= _hitstop_deadline_usec` 恒成立，**击杀顿帧升级被直接丢弃为 0**，同时 `attack_kill_feedback_paid` 已被置 `true`；
    - 若首段 75ms 已结束恢复 `Engine.time_scale = 1.0` 后下一帧才击杀，则变成「卡 75ms → 动 1 帧 → 再卡 45ms」的二次断续卡顿。
  - `player_melee_feedback_validation.gd:385` 的 `RecordingFeel.hitstop()` 完全覆写了父类方法且不调 `super.hitstop()`，只把参数塞进数组断言 `[75.0, 45.0]`，把真实 deadline 丢弃 bug 彻底藏了起来（合并前 Codex 审查已报出此 P2 但被强行带病合入）。
  - 同时 `_hit_feedback_profile()` 全部 4 个档位的 `trauma` 与 `kill_trauma` 数值完全相等，L275-277 的 `trauma_delta` 补差是 100% 死代码。
- **修复规格**：
  1. 在 `FeelKit` 增加显式升级方法（例如 `extend_hitstop(add_ms: float, target_total_ms: float)`）：若当前处于活跃顿帧中（`now < _hitstop_deadline_usec`），将 `_hitstop_deadline_usec` 按 `_hitstop_duration` 比例平滑延长 `add_ms`（受 `HITSTOP_MAX_SECONDS` 上限约束）；若首段顿帧刚结束，则按目标差值或短促收尾顿帧平滑衔接。
  2. 明确 `_hit_feedback_profile()` 中 `kill_trauma` 是否应高于普通命中 `trauma`；若设计同值则删掉无意义的 `trauma_delta` 分支。
  3. **严禁屏蔽父类**：改造 `RecordingFeel` 继承调用真实 `super.hitstop` / `super.extend_hitstop`（注入可控时钟或非 headless 测试钩子），直接断言最终 `_hitstop_deadline_usec` 真实延长了完整的 `kill_stop_ms` 预算。
- **必补回归验收**：
  - 在 `player_melee_feedback_validation.gd` 分别测试「首帧命中、+10ms 后同挥击杀」与「同帧命中+击杀」两条路径的总冻结时长一致（重击均为 `120ms * factor`，绝不退化为 `75ms`）。

#### `ISS-06` [P1｜引入自 #827] `crosscut` 双侧横斩命中身后敌人时受击火花朝向传反，且音频流直接加载函数重复分叉
- **问题定位**：
  - `godot/scripts/player_controller.gd:1090-1109`（`_spawn_hit_confirm_vfx`）
  - `godot/scripts/player_controller.gd:1022-1041` 与 `godot/scripts/enemy_actor.gd:1136-1151`（两处各自复制的 `_load_stream_direct`）
- **根因与复现证明**：
  - `player_controller.gd:1096-1103` 专门根据 `hurtbox.get_center().x - global_position.x` 算出指向身后受击敌人的 `strike_dir` 来计算边缘落点 `contact`，但紧接着传给 `MELEE_FEEDBACK.spawn_hit(...)` 时却漏传 `strike_dir`，仍传了朝前的 `current_attack_direction`——导致身后敌人的刀痕火花反向朝前喷；且 L1090 用 `kind == "crosscut"` 判断、L1097 却用 `id == "crosscut"` 判断。
  - `_load_stream_direct()` 在主角和敌人类里各抄一份且行为不一（`enemy_actor.gd` 只按 `.ogg` 后缀判断且裸调 `load()`）。
- **修复规格**：
  1. `MELEE_FEEDBACK.spawn_hit` 统一接收修正后的 `strike_dir`，并将 `crosscut` 判定统一为同一字段。
  2. 将非循环流隔离逻辑统一收进 `godot/scripts/audio_stream_source.gd`（如 `load_stream_unlooped(path)`），删除 `player_controller.gd` 与 `enemy_actor.gd` 的重复实现，顺手清理 0 调用死别名 `bell_contact_point()`。
- **必补回归验收**：
  - 在 `player_melee_feedback_validation.gd` 断言 `crosscut` 命中玩家身后目标时，受击火花法线/朝向指向目标外侧而非玩家面朝侧。

#### `ISS-07` [P0｜#824 关联全仓扫雷] 发行包开启二进制脚本加密压缩（`script_export_mode=2`），但 `title_card.gd` 残留 5 处裸 `FileAccess.file_exists("res://scripts/....gd")`，`seal_presentation.gd` 58 个 `.wav` 绕开统一加载器
- **问题定位**：
  - `godot/scripts/title_card.gd:101, 118, 131, 135, 269`
  - `godot/export_presets.cfg:10, 28, 52`（`script_export_mode=2`，导出 PCK 内脚本编译为 `.gdc` / `.gd.remap`）
  - `godot/scripts/seal_presentation.gd:86-90`
  - `godot/scripts/player_action_sfx_sync_validation.gd:94-121`（测试结束未清理 `user://swing_selection.*`）
- **根因与复现证明**：
  - `#821` 与 `#824` 刚踩完「导出 PCK 内 `FileAccess.file_exists("res://...")` 恒返回 `false`」的大坑，但全仓仍残留高危同类写法：
    1. `title_card.gd` 用 `FileAccess.file_exists("res://scripts/save_inspector.gd")`（及 `display_dialog.gd`、`ui_language.gd`、`settings_dialog_layout.gd` 共 5 处）前置判存在再 `load()`——在 `script_export_mode=2` 导出包中 `.gd` 原文件不存在，会导致标题页存档详情、显示设置、语言切换、布局适配静默失效！
    2. `seal_presentation.gd:88-90` 加载 `godot/assets/audio/seals/` 下 58 个 `.wav`（含 P0 不可格挡提示音 `unblockable.wav`）只写 `ResourceLoader.exists(path)` + `load(path)`，既在未 `--import` 环境全员静默，也缺少 `AudioStreamSource` 的流实例隔离与 `AudioDirector` 缓存。
- **修复规格**：
  1. 将 `title_card.gd` 全部 5 处 `FileAccess.file_exists("res://scripts/...")` 替换为 `ResourceLoader.exists(path, "Script")`（或直接 `preload`）。
  2. 将 `seal_presentation.gd` 音频加载统一接入 `AudioStreamSource` / `AudioDirector.load_cached`。
  3. 在 `player_action_sfx_sync_validation.gd` 末尾清理 `user://swing_selection.tres` / `.remap` / `.pck` 临时文件。
- **必补回归验收**：
  - 在 `title_card_validation.gd` 用 `PCKPacker` 模拟 `.gd.remap` 场景断言脚本探测成功；在 `seal_system` 回归验证 `unblockable.wav` 经 `AudioStreamSource` 正常加载。

#### `ISS-08` [P1｜引入自 #802] 标题菜单临时 `ui_shell.hide()` 导致切换「新旅途/设置」时 HUD 1 帧闪现、吞掉启动存档损坏警告、且 `title_card_validation.gd` 仍测假空壳
- **问题定位**：
  - `godot/scripts/title_card.gd:18-19, 152-167, 185-210, 249-260`
  - `godot/scripts/level_region_pipeline.gd:308-313`
  - `godot/scripts/title_card_validation.gd:7, 18, 42, 51-56`
- **根因与复现证明**：
  - 点击标题页「新旅途」或「设置」时，`title_card.gd` 先调 `release()` 立刻把 `ui_shell.visible` 恢复为 `true`，再开弹窗，而 `pilgrimage_interface.gd:746-757` 要到下一帧 `_process` 才隐藏 `hud_card`，造成 1 帧血条/快捷栏闪现。
  - `level_region_pipeline.gd:308-313` 在 `TitleCard.present()` 前把坏档/自动保存暂停告警发给 `ui_shell.toast`，紧接着 `TitleCard.hold()` 把整个 `ui_shell` 隐藏，玩家在标题选档界面彻底看不到坏档警告！
  - 世界空间的 `WorldWayfinding` 神龛浮牌（`z_index = 20`）和独立 `AchievementNotice`（`layer = 55`）不在 `ui_shell` 内，仍透过 `Shade (alpha = 0.9)` 露底。
- **修复规格**：
  1. 打开子覆盖页（`new_journey` / 设置 / 许可）时先同步刷新 `pilgrimage_interface` 覆盖态（隐藏游玩 `hud_card`）再显示 `ui_shell`，消除 1 帧闪现。
  2. 若 `level.world_initial_error` 非空，在 `TitleCard` 自身选档面板显式展示存档告警横幅，确保不被 `ui_shell.hide()` 吞没；并将 `TitleCard` 背景遮罩不透明度或在标题态压制世界浮牌显示收口。
  3. 升级 `title_card_validation.gd`：增加挂载真实 `pilgrimage_interface` 的集成用例，替换纯 `Control.new()` 假壳。
- **必补回归验收**：
  - 在 `title_card_validation.gd` 断言标题态点开「新旅途」当帧 `hud_card.visible == false`，且注入 `world_initial_error` 时标题页可见告警文本。

---

### WP-3：敌人/Boss 防双伤、闪移边界与二阶段开场收口（P0 / P1）

#### `ISS-09` [P0｜引入自 #837] 小怪 `blink` 漏判 `leash_radius` 且在实墙扫掠拦截后执行二次无条件 `clampf`，存在穿墙瞬移隐患，并与 Boss `blink` 双轨分裂
- **问题定位**：
  - `godot/scripts/enemy_effects.gd:103-126`
  - `godot/scripts/boss_combat_style.gd:35, 121-129`
- **根因与复现证明**：
  - `enemy_effects.gd:106-107` 的 `has_bounds` 只检查 `platform_min_x/max_x` 或 `arena_min_x/max_x` 是否有限，漏掉了默认 `leash_radius = 240`——若场景怪物仅靠 `leash_radius` 限位，`has_bounds` 恒为 `false`，直接绕过 `actor.movement_limits()`！
  - 更危险的是 L114 调 `ENEMY_MOTION_SWEEP.constrain(...)` 被中间实墙挡住停在墙前之后，L115 又执行了一次无条件 `actor.global_position.x = clampf(target_pos.x, limits.x, limits.y)`：一旦起跳前因受击击退略微偏出 `limits` 且与 `limits` 之间隔有墙体/台阶柱，二次 `clampf` 会直接无视刚刚算出的物理碰撞把怪物硬塞进墙里！
  - 同时 Boss 侧 `boss_combat_style.gd:125-128`（`mirror_committed_shift`）仍无 `origin == attack_target` 零向量防护（会产生原地悬停 2.2s 哑弹）。
- **修复规格**：
  1. 抽取统一的 `compute_blink_landing(actor, desired_target)` 共享辅助函数供 `enemy_effects.gd` 与 `boss_combat_style.gd` 共用：
     - **先**将目标 X 夹紧进 `actor.movement_limits()`（只要 `limits.x < limits.y` 且有限即生效，覆盖 `leash_radius`），**再**从当前位置向夹紧后的目标执行唯一一次 `ENEMY_MOTION_SWEEP.constrain(..., false, true)`，**绝不在扫掠后再做二次 `clampf`**！
  2. 统一补齐 `shot_dir` 零向量回退（`Vector2(float(actor.attack_direction), 0.0)`）。
- **必补回归验收**：
  - 新增实墙夹在起点与 `limits` 之间的物理帧测试，断言 `blink` 停在墙前不穿墙；新增 Boss `origin == attack_target` 断言弹幕速度非零。

#### `ISS-10` [P1｜引入自 #832] Boss 6 二阶段缺少一次性必出招牌开场、Boss 2/3/5 远距进二阶段永久吞开场、Boss 4 结阵/根刺仍刷出墙外
- **问题定位**：
  - `godot/data/boss_behavior_trees.json:569-599`（Boss 6 `gate_then_ground`）及 Boss 2~5 `*_opening`
  - `godot/scripts/boss_behavior_brain.gd:144-156`（`intent_allowed` 与 `committed_phases`）
  - `godot/scripts/boss_combat_style.gd:78-115, 134`（`scissor_knot_row`、`garden_staggered_roots`、`garden_side_cage`）
  - `godot/scripts/sparring_arena.gd:5-12` 与 `godot/scripts/enemy_commands.gd:63-67`
- **根因与复现证明**：
  1. `#832` 误以为 Boss 6 已有二阶段开场而跳过，但 `gate_then_ground` 配的是 `when: "grounded"` 且**无 `first_attack_in_phase: true`**——玩家跳跃滞空结束 `phase_pause` 时直接漏开场，后续落地冷却完又反复抢占首位。
  2. Boss 3 `boss_mantis_flurry` 射程仅 `260px`（场地宽 `580~1120px`）：玩家在 `280px` 远程进二阶段时，`mantis_flurry_opening` 因超射程被拒，Selector 落入 `close_the_gap` 释放普通突进并把 `committed_phases[2] = true` 锁死，导致二阶段招牌开场整场丢失（Boss 2/5 同理）。
  3. `boss_combat_style.gd` 修了 L78 `scissor_knot_row` 出墙，却漏掉紧挨着的 L108 `garden_staggered_roots` 与 L112 `garden_side_cage`（在 580px 宽的 Boss 4 场地有 83% 站位刷进墙外）；且 `scissor_knot_row` 靠东墙反推 `start_x` 时会把前两枚结阵倒长到 Boss 背后叠成 238px 死墙。
  4. `enemy_commands.gd:63-67` 硬编码 `- 40` 而非 `- actor.ground_clearance`。
- **修复规格**：
  1. 为 Boss 6 补齐与其他 5 位 Boss 一致的 `when: "always", phase: 2, first_attack_in_phase: true` 招牌开场节点；在 `boss_behavior_brain.gd` 中确保 `committed_phases[phase]` 仅在 `first_attack_in_phase` 节点成功触发（或先拉近再放开场）后才消费，不因单次超距永久吞掉。
  2. 为 `garden_staggered_roots` 与 `garden_side_cage` 补齐 `[arena_min_x + margin, arena_max_x - margin]` 场地收敛；修正 `scissor_knot_row` 靠墙排布，保证结阵始终生成在 Boss 面朝侧可用空间内且不重叠成死墙。
  3. 将 `enemy_commands.gd:65` 的魔法数字 `40` 改为 `actor.ground_clearance`。
- **必补回归验收**：
  - 在 `boss_behavior_validation.gd` 覆盖：① 玩家空中 & 远距（`dx = 420px`）打进全部 6 位 Boss 二阶段仍能稳定放出二阶段招牌开场；② Boss 4 贴左右墙释放 `garden_side_cage` 全部落点均在竞技场内。

#### `ISS-11` [P1｜引入自 #837] `pose_loop_role` 状态泄漏与 Boss 55% 相变定格期间残留击退速度倒滑
- **问题定位**：
  - `godot/scripts/enemy_attack_phases.gd:327, 352`
  - `godot/scripts/enemy_actor.gd:405, 423, 461-476`
  - `godot/scripts/enemy_lifecycle.gd:415`
- **根因与复现证明**：
  - `face_during_settle` 用 `actor.pose_loop_role == "recovery_reface"` 防止收招反复转身，但 `begin_attack()`、`reset_for_respawn()`、`_check_boss_phase_transition()` 均未重置 `pose_loop_role`（仅靠 `original_visual` 分支顺带改写），非 `original_visual` 角色首次回身后永久失效。
  - Boss 触发 55% 相变进入 `phase_pause = 0.9` 时未清零 `knockback_velocity`，导致定格 0.9 秒结束后突然带着上一刀残余速度倒滑。
- **修复规格**：
  - 在 `begin_attack`、`reset_for_respawn`、`_check_boss_phase_transition` 显式清空 `pose_loop_role = ""`；触发相变定格当帧清零 `knockback_velocity = Vector2.ZERO` 并立即停掉 `parade_voice`。
- **必补回归验收**：
  - 在 `boss_behavior_validation.gd` 断言重击触发 55% 相变并在 `phase_pause` 结束帧 Boss 不发生残余击退位移。

#### `ISS-12` [P2｜引入自 #829] 飞行俯冲预警与扇面预警参考系不一致、炮口偏移硬抄两遍、`count > 5` 偶数扇面退化画假中线
- **问题定位**：
  - `godot/scripts/minor_enemy_skill_art.gd:246, 273, 288, 295-298, 308-309`
- **根因与复现证明**：
  - `dive_warning_heading()` 读冻结的 `attack_start_position`，但飞行怪在前摇期持续做 ±11px 正弦悬停且释放瞬间重写起点，导致预警线与实发俯冲线微漂；同文件 `fan_warning_heading()` 却读实时 `global_position`。
  - 炮口偏移 `Vector2(direction * 18, -22)` 从 `enemy_effects.gd:68` 硬抄了两遍；`count > 5` 硬退化为 3 根含 `0.0` 中线，遇偶数发弹幕会画出虚假中线；不可格挡朱红芯 `#f08256` 无测试断言。
- **修复规格**：
  - 抽取单一共享函数 `muzzle_offset(actor)` 供 `enemy_effects.gd` 与 `minor_enemy_skill_art.gd` 共用；统一俯冲预警参考系；`count > 5` 且为偶数时画外廓双边+内部分位线而不画 `0.0` 假中线；删除无生产调用的 `censer_warning_heading()` 死别名。
- **必补回归验收**：
  - 在 `minor_enemy_skill_art_validation.gd` 补齐 `echo_wheel_elite` 暖朱红色值断言、`count = 6` 无中线断言及飞行悬停帧后释放方向误差断言。

---

### WP-4：敌人碰撞层解耦与统一运动学默认契约（P1）

#### `ISS-13` [P0/P1｜引入自 #837 + #820] 单段长位移防双倍扣血漏掉 16 招，且 `inherit_species_motion_policy` 漏写 `share_body_and_strike_contact`
- **问题定位**：
  - `godot/data/original_creature_combat.json`
  - `godot/scripts/enemy_lifecycle.gd:103`（`inherit_species_motion_policy`）
  - `godot/scripts/enemy_attack_phases.gd` / `godot/scripts/enemy_actor.gd:888-910`
- **根因与复现证明**：
  - 玩家受击无敌时间 `hurt_timer = 0.35s`（`player_damage.gd:115`），而 `vault` 招式判定在 `progress > 0.6` 才开启，导致穿身时先吃不可格挡身体碰伤、落地无敌刚过再吃招式伤。
  - `#837` 仅手动给 4 招补了 `share_body_and_strike_contact: true`，全表实扫仍漏掉 **16 招** `active > 0.35s` 的单段位移攻击：
    - 弧跃类 4 招：`cage_pounce`（0.60s）、精英 `obsidian_elite_impale`（0.75s，`damage = 2`，单扑可连吃碰伤+招式共 3~4 血！）、Boss `boss_shears_turn`（0.80s）、`boss_bride_dash`（0.66s）；
    - 前冲/俯冲类 12 招：`chariot_charge`（0.65s）、`chariot_elite_drift`（0.80s）、`bellwheel_roll`（0.55s）、`echo_larva_burrow`（0.42s）、`wheel_charge`（0.40s）、`valve_roll`（0.40s）、`book_burrow`（0.38s）及全部 5 招飞行 `dive`（0.48~0.55s）。
  - 更严重的是 `enemy_lifecycle.gd:103` 的继承列表忘了加 `"share_body_and_strike_contact"`，导致任何房间级 `encounter_profile.attacks` 覆盖都会静默丢失该防双伤保护！
- **修复规格**：
  1. **直接升格为默认引擎契约**：在攻击执行层对所有单段位移型攻击（`type in ["vault", "lunge", "dive"]`，排除多拍 `combo`）默认启用 `share_body_and_strike_contact = command.get("share_body_and_strike_contact", true)`，无需在 JSON 里逐招抄写。
  2. 同步将 `"share_body_and_strike_contact"` 补入 `enemy_lifecycle.gd::inherit_species_motion_policy` 列表以保证显式配置继承一致。
- **必补回归验收**：
  - 用真实 `Player`（`hurt_timer = 0.35s`）跑 60 物理帧验证 `cage_pounce`、`obsidian_elite_impale`、`chariot_charge`、`moth_dive` 全程穿过玩家最多结算 1 次伤害。

#### `ISS-14` [P1｜引入自 #820] 静态地形与玩家共用 `Collision Layer 1` 迫使 `ignore_player_body` 默认 `false`，导致 `dive`/击退/收招滑步撞玩家如撞墙、贴脸撞玩家断连段
- **问题定位**：
  - `godot/scripts/enemy_motion_sweep.gd:4-26`（`ignore_player_body := false`）
  - `godot/scripts/player_damage.gd:38-39`（方向格挡依赖位移后 `source_position.x - player.global_position.x`）
  - `godot/scripts/enemy_attack_phases.gd:168, 254, 292`、`godot/scripts/enemy_lifecycle.gd:323`
- **根因与复现证明**：
  - 因为 `Player` 与静态地形同在 `collision_layer = 1`，且格挡判定读的是敌人移动后的实时坐标，`#820` 不敢默认忽略玩家身体，导致：
    1. 全部 5 招飞行 `dive`、敌人受击击退 `knockback_velocity`、收招滑步 `recovery_velocity_x` 撞上玩家胶囊体立刻像撞混凝土墙一样急停；
    2. 开启 `recover_on_travel_block` 的 `lunge` / `combo`（如 `#826` `page_combo`）贴脸撞到玩家肉身导致 `travelled == 0`，被误判为「撞地形墙」直接提前断招收招！
- **修复规格**：
  1. 将 `Player` 物理层从静态地形层（Layer 1）拆出到独立角色层（或让 `enemy_motion_sweep` 默认仅扫静态地形层），仅对确实要求停在玩家身前不穿身的冲锋招式（如 `wax_charge`）做显式角色阻挡或最小间距止步，且**玩家阻挡绝不触发地形级 `recover_on_travel_block` 断招**。
  2. 修改 `try_damage_player` / `player_damage.gd`：传入招式承诺的来袭方向（或起跳/本帧位移前坐标）判定格挡朝向，彻底解除「敌人穿身会破坏正面格挡」的历史耦合。
- **必补回归验收**：
  - 真实物理帧验证：① `page_combo` 贴脸命中站立玩家不断招打完连段；② `wax_charge` 正面冲撞举盾玩家仍被稳定正面格挡；③ 飞行 `dive` 与敌人受击击退不被玩家胶囊体半空卡停。

#### `ISS-15` [P1｜引入自 #809 + #819] 地面运动学默认契约缺失、`vault_min_runway` 优先级倒挂且对实体墙失明、碰顶早落后「贴地滑冰」与双碰撞盒底边错位 8.3px
- **问题定位**：
  - `godot/scripts/enemy_attack_choice.gd:134-145`（`ai_profile.get("vault_min_runway", command.get("min_runway", 0.0))`）
  - `godot/scripts/enemy_attack_phases.gd:189-225`
  - `godot/scripts/enemy_ground_body.gd:57-80` 与 `godot/scripts/enemy_actor.gd:447, 508`
  - `art_requests/minor_enemy_skills_v4/build_list.py:84`
- **根因与复现证明**：
  1. `enemy_attack_choice.gd:138` 残留初稿字段 `vault_min_runway` 且优先级反压单招式 `min_runway`；且 `movement_limits()` 只看抽象 X 区间不探测前方 `StaticBody2D` 墙体/试炼封门，怪物贴柱子/封门仍原地傻跳。
  2. `enemy_attack_phases.gd:204` 碰顶复检只测 `previous_position.x` 正上方，斜跳撞前方挑檐角漏判；触发 `vault_rise_blocked` 第 3 帧落回地面后仍以 `290px/s` 无判定贴地滑行 0.3 秒；`motion_rect` 底边（`y + 31.7`）与 `enemy_ground_body` 脚底（`y + 40.0`）差 ~8.3px；`land_after_vault()` 未调 `_clamp_movement_bounds()` 且若卡斜坡无法 `is_on_floor()` 会永久卡死 AI。
- **修复规格**：
  1. 地面非 Boss `vault` 默认启用碰顶回落、贴壁下扫与最小起跳净空（移除 `vault_min_runway` 遗留键，增加一次前向短距地形扫掠确认无贴脸实墙）；将运行时策略键归入子字典或独立表，清理 `build_list.py` 黑名单耦合。
  2. 对齐 `enemy_motion_sweep` 竖直落地盒底边与 `enemy_ground_body` 脚底基准；碰顶提前着陆后立即衔接落地冲击/收招而非贴地空滑；为 `land_after_vault()` 增加 `_clamp_movement_bounds()` 与最大下落超时脱困兜底。
- **必补回归验收**：
  - 真实 `StaticBody2D` 封门/挑檐物理帧测试：贴封门不选 `vault`、斜撞挑檐正常回落、落斜坡不永久锁死 AI。

#### `ISS-16` [P2｜引入自 #799/#819/#820/#826/#837] `enemy_attack_motion_validation.gd` 膨胀至 ~1870 行成为冲突重灾区，且混杂假精英与未进物理帧的空断言
- **问题定位**：
  - `godot/scripts/enemy_attack_motion_validation.gd:69-71`（缺 `await physics_frame`）、`L942-986`（`#799` 读了精英配置却未调 `Enemy.configure(spec)`）及全文件结构
- **修复规格**：
  1. 将 `enemy_attack_motion_validation.gd` 按能力域拆分为独立子模块（如 `vault_kinematics`、`travel_block`、`sweep_player_collision`、`boss_tempo_sfx`），由入口汇总执行，终结所有战斗 PR 在同一文件末尾反复 rebase 冲突。
  2. 修复 `#799` 用例真正调用 `Enemy.configure(spec, "")` 验证精英合成链路，为 L69 旧扫掠断言补齐 `await physics_frame`。
- **必补回归验收**：
  - `enemy_attack_motion` 套件全绿且故意破坏 `apply_elite_profile` 时 `#799` 回归能真实红灯拦截。

---

### WP-5：可选试炼状态机、问路漏网清洗与 HUD 配置闭环（P1）

#### `ISS-17` [P1｜引入自 #833] 「问路模板清洗」遗漏第 5 章 `npc_obsidian_guide`，仍残留升降笼通用模板句与硬编码 `按 F`
- **问题定位**：
  - `godot/data/demo_ch05_obsidian_pilgrim_road.json`（`npc_obsidian_guide.dialogue_topics.route` 及章节顶层 `exploration_hint`）
  - `godot/scripts/level_dialogue.gd:76`
- **根因与复现证明**：
  - `#833` 只手改了 Ch6 `npc_first_pilgrim_echo` 和 Ch1 `npc_gear_cartographer`，漏掉了 Ch5 `npc_obsidian_guide` 完全同款的尾巴：`洞内沿地面与缓坡前进；竖井升降笼按 F 呼叫和乘坐。寻找并接通捷径即可开启 Boss 通路，无需清空全图小怪。`
  - 同时 `level_dialogue.gd:76` 写了 `if line.contains("{key:"): line = authored_control_hints.render(line)`，把原本能把 `"按 F"` 自动转动态键位的 `template()` 兜底也短路掉了。
- **修复规格**：
  1. 清洗 `demo_ch05_obsidian_pilgrim_road.json` 中 `npc_obsidian_guide.dialogue_topics.route` 的残留模板句并补齐精炼 `route_short`（若有英文词条同步更新 `ui_en_story.json`），将所有玩家可见按键提示统一改为 `{key:...}` 占位符。
  2. 在 `story_guidance_validation.gd` 增加**全六章 JSON 自动扫描断言**：禁止任何 NPC `dialogue_topics` 再出现 `"无需清空全图小怪"` 等生成器残留套话或裸写的 `"按 F"` / `"按 M"` / `"按 J"` 硬编码键名。
- **必补回归验收**：
  - 跑 `story_guidance` 与 `python3 tools/audit_ui_translations.py` 全绿。

#### `ISS-18` [P1｜引入自 #815 + #833] `optional_challenges.gd` 用黑户动态 `meta` 绕开 `region_state.gd`、单复数 Schema 并存、且上方房间受击落地直接跳过击退宽限
- **问题定位**：
  - `godot/scripts/optional_challenges.gd:226, 305-354`
  - `godot/scripts/region_state.gd:18`
  - `godot/data/demo_ch01..ch06_*.json`（9 场可选试炼配置）
- **根因与复现证明**：
  1. `#815` 用 `level.set_meta(&"_optional_challenge_overhead_dodge", ...)` 偷渡状态，未纳入 `region_state.gd` 的 `GROUPS.region_runtime` 驻留生命周期托管；且玩家若在上方竖井持续蹬墙/悬壁不着地，试炼永不判退。
  2. `tick_knockback_exit`（L349-353）一旦在 `OVERHEAD_DODGE` 房间检测到 `is_on_floor()` 就立即调 `_abort_outside_challenge(level)`，**完全绕过 `#833` 刚配的 `knockback_return_seconds: 0.55`**——玩家空中挨打被击退落到上方平台边沿直接 0 帧判退。
  3. 单数 `airborne_overhead_room` 与复数 `airborne_overhead_rooms` 双轨混存（Ch5 写单数、Ch6 写复数），9 场试炼的 `spawn_contact_grace_seconds`（`0.12` / `0.2` / `null`）与 `knockback_return_seconds` 仍是残缺拼布。
- **修复规格**：
  1. 将上方越界状态正式迁入 `region_state.gd` 托管字段（移除私有 `Node` meta），补齐滞空最大允许时长或离开井口水平投影即判退。
  2. 修复受击击退优先级：若处于受击击退期，进入上方房间着地同样走 `knockback_return_seconds` 返场倒计时而非瞬间中止。
  3. 废弃单数键 `airborne_overhead_room`，全仓统一为 `airborne_overhead_rooms` 数组；将 `spawn_contact_grace_seconds = 0.2` 设为全部可选试炼的引擎默认值（无需每场手填）。
- **必补回归验收**：
  - 在 `optional_challenges_validation.gd` 补充「空中受击落入上方房间边沿、在 0.55s 内跳回试炼房不断试炼」与「区域驻留切换状态清理」回归，通过 `world_residency_inventory_validation`。

#### `ISS-19` [P1｜引入自 #830] `compact_hud` 漏入设置方案（Profile）与控制器默认预设，`interface_hud.gd` 用中文后缀反推状态，且远距门牌变暗无视用户偏好
- **问题定位**：
  - `godot/scripts/settings_profiles.gd:5-7, 60, 97`
  - `godot/scripts/controller_preferences.gd`（`visual_default` 预设）
  - `godot/scripts/interface_hud.gd:248, 260`
  - `godot/scripts/world_wayfinding.gd:5, 91`
- **根因与复现证明**：
  - `settings_profiles.gd` 的 `VISUAL / EXTRA` 白名单漏掉 `"compact_hud"`，玩家保存/加载/对比配置方案时 `compact_hud` 丢失，点「视觉默认」也不重置它。
  - `interface_hud.gd:248` 用 `not String(ui.mechanism_status.text).ends_with("尚未修复")` 这种脆弱的展示文本后缀反推业务状态，并留下 0 调用的死函数 `apply_opening_hud()`。
  - `world_wayfinding.gd:91` 把 `DISTANT_SIGN_ALPHA = 0.63` 写死全局强制生效，低视力玩家关掉「紧凑 HUD」也无法恢复远距路牌全亮；且测试只跑了 Ch1 单传送门并用不随字号缩放的开关测「32 号字不截断」。
- **修复规格**：
  1. 将 `"compact_hud"` 纳入 `settings_profiles.gd`（默认 `true`）与 `controller_preferences.gd` 的 `visual_default` 预设。
  2. `interface_hud.gd` 改为直接读取关卡契印/机关修复布尔状态，删除 `ends_with("尚未修复")` 与死函数 `apply_opening_hud()`。
  3. 当玩家显式关闭 `compact_hud`（或开启高对比无障碍）时，远距路牌保持 `1.0` 不降暗。
- **必补回归验收**：
  - 在 `ui_world_integration_validation.gd` 增加 Profile 保存/切换往返保留 `compact_hud` 断言，以及关闭 `compact_hud` 后远距路牌恢复 `alpha == 1.0` 断言。

#### `ISS-20` [P2｜引入自 #828 + #830] 跨区步行通道冻结源区导致源门牌保持 `1.0` 满亮与临时铜牌同框，且步行折返有 1 帧浮字闪回
- **问题定位**：
  - `godot/scripts/world_passage.gd:410-449, 619-646`
- **根因与复现证明**：
  - 入管时玩家在源门牌 `nearby == true` 范围内（`self_modulate.a == 1.0`），紧接着 `_freeze_current_region()` 禁用源区 `_process`，源门牌无法退回 `0.63`，与前方 `PassageEntryCue` 两块满亮牌同框；步行折返 `_clear()` 恢复 `Caption.visible = true` 当帧 `wayfinding.nearby` 仍为冻结前的 `true`，闪现 1 帧旧文字。
  - 此外 `_entry_direction()` 写了四向分支但 `_build_tube`（`slope = dy / dx`）等核心几何全部写死水平移动（遇真垂直通道会除零）。
- **修复规格**：
  - `_suppress_source_portal_caption` 同时将源 `wayfinding.nearby = false` 并置 `wayfinding.self_modulate.a = DISTANT_SIGN_ALPHA`（若开启降暗）；在 `_build_tube` 对 `absf(dx) < 1.0` 加防御断言或显式声明通道仅支持水平主导拓扑；合并两份验证脚本里重复复制的 `_cue_is_text_free()`。
- **必补回归验收**：
  - 在 `world_passage_validation.gd` 断言入管冻结期间源门牌 `self_modulate.a` 已降暗且折返退出首帧 `nearby == false`。

---

### WP-6：CI 合同路径补齐、双材质脚步收敛与背包文案门禁（P1 / P2）

#### `ISS-21` [P1｜引入自 #833/#834/#836/#824] 多份新增回归未挂入 `.github/contracts/*.yml` 路径触发，且缺导出资源裸路径静态门禁
- **问题定位**：
  - `.github/contracts/room-camera-stability.yml:16-17`（仅监听 `demo_ch01`、`demo_ch02`，漏掉 `#833` 新增盲落点的 `demo_ch03..ch06`）
  - `.github/contracts/`（`world_material`、`parallax_layout`、`ending_doors_beat`、`enemy_attack_motion`、`player_action_sfx_sync` 缺少完整的路径触发覆盖）
  - `tools/ci/`（缺少禁止运行时脚本对 `res://` 资产/脚本调 `FileAccess.file_exists` / `load_from_file` 的静态检查）
- **修复规格**：
  1. 在 `.github/contracts/room-camera-stability.yml` 的 `on.pull_request.paths` 补齐 `godot/data/demo_ch03_*.json` ～ `demo_ch06_*.json`；顺手将 `tools/godot_suite_success_markers.json` 对精确 `checks=249` 的脆弱逐次黑名单改为最小基线检查或结构化状态码。
  2. 将 `world_material`、`parallax_layout`、`ending_doors_beat`、`enemy_attack_motion`、`player_action_sfx_sync` 补入已有相关合同文件（或新建合规 `.github/contracts/*.yml` 合同，严禁放进 `.github/workflows/`）。
  3. 在 `tools/ci/` 增加轻量 Python 静态扫描（接入 `ci-hygiene.yml` 或合同），拦截 `godot/scripts/` 运行时代码（测试与编辑器工具白名单除外）新增裸 `FileAccess.file_exists("res://` 或裸 `AudioStreamOggVorbis.load_from_file(`。
- **必补回归验收**：
  - 本地跑通 `python3 tools/ci/contracts.py lint` 与 `python3 tools/ci/test_contracts.py` 全绿。

#### `ISS-22` [P2｜引入自 #835 + #825/#831] 双材质脚步接缝采样随机、`kind == "bridge"` 劫持视觉材质与五表分裂；背包短句漏掉 5 章真掉落材料且门禁不扫章节 `catalog`
- **问题定位**：
  - 音频脚步：`godot/scripts/player_audio.gd:69, 222-243`、`godot/scripts/chapter_terrain.gd:5-12, 148-163`、`godot/scripts/world_platform_body.gd:4-68`、`godot/scripts/world_passage.gd:352`
  - 背包短句：`godot/data/item_use_summaries.json`、`godot/scripts/interface_bag.gd:374-390`、`godot/scripts/inventory_map_validation.gd:190-339`
- **根因与复现证明**：
  1. **脚步声（`#835`）**：`player_audio.gd:222` 扫 `get_slide_collision()` 遇首个地面法线就 `return`，站在石台与桥面交界处同时接触两体时结果取决于物理求解顺序；`chapter_terrain.gd` 把 `kind == "bridge"` 排在已绑定非桥面材质之前，导致 Ch1 `moss_stone` 岸坡、Ch3 大理石回廊全被强改桥面音，Ch2 渡槽坡湿音/渡槽面干石/独立水闸桥干铜同章倒挂；Ch5/Ch6 共用 `"obsidian"` 导致跨章隔离失效；`world_passage.gd:352` `PassageLanding` 漏传第 4 参数 `material`；映射规则散落 5 个脚本常量表。
  2. **背包文案（`#825/#831`）**：`#831` 给 7 件全六章 `catalog` 根本不存在的「幽灵物品」补了短句，却漏掉玩家真会反复刷到的 Ch2~Ch6 怪物材料（`wet_chitin`、`salt_crystal_shard`、`pollen_wax`、`obsidian_splinter`、`crown_echo_shard` 仍干写着「XX敌人掉落的材料」，唯独 Ch1 `moss_chitin` 写了完整用途）；`interface_bag.gd` 4 处查表导致 6 件带 `【功能】` 前缀、39 件不带；门禁只扫 `item_lore.json` 不扫六章 `inventory.catalog`，且 `#825` `evidence_canal_track` 英译缺主语。
- **修复规格**：
  1. 脚步采样在多地面接触点时取水平距离最接近 `player.global_position.x` 的碰撞体；修正 `chapter_terrain.gd` 优先级使显式绑定的视觉材质优先于泛化 `kind == "bridge"`；拆分 Ch5/Ch6 音频主题键，补传 `world_passage.gd:352` 材质，将五处硬编码表收敛至单一数据配置；测试补齐无间隙接缝横走实测。
  2. 为上述 5 种章节掉落材料补齐与 `moss_chitin` 对齐的首屏用途短句及英译，统一 `【功能】` 前缀风格，修正 `evidence_canal_track` 英文主语；在 `inventory_map_validation.gd` 合并重复测试函数并改为**遍历全六章 `inventory.catalog` 全部实装物品校验首屏字数预算与英译覆盖**。
- **必补回归验收**：
  - `audio_construction`（含 0 间隙石桥接缝实走）与 `inventory_map`、`python3 tools/audit_ui_translations.py` 全部通过。
