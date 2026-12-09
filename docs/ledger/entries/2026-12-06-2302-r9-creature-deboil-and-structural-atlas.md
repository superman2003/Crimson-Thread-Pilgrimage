## 2026-12-06：46 物种手绘二拍/三拍关键帧去果冻定格器与六章墨线承重建筑构件、1.55x 视差摆动前景升级（Wave D R9-2 / C01·W01·V02）

- **46 物种传统手绘二拍/三拍关键帧定格去噪器（`godot/scripts/creature_keyframe_deboiler.gd`、`godot/scripts/enemy_actor.gd`）**：
  - 新建 `CreatureKeyframeDeboiler` 并接入 `enemy_actor.gd` 实机步进周期（`prepare_presentation`、`_pose_sprite`、`_set_enemy_animation`、`_physics_process`），在不改动任何 `SpriteFrames` 帧数、帧权重、`speed_scale` 与 `character_loop_entries.json`、且完整保留暂停态与 `set_frame_and_progress(...)` 调用语义的前提下，根除 40 种普通怪物与 6 大首领在 `36–72 Hz` 高频 AI 插帧下的亚像素果冻沸腾蠕动。
  - 巡逻与待机态（`idle` / `walk` / `move` / `backstep`）按物种体型与移动方式采用 `12.0–15.0 Hz` 二拍/三拍阶梯量化采样并对齐手绘原画偶数关键帧；攻击前摇（`windup`）前段快速收蓄、末段 `40%` 锁定极值蓄力关键帧制造鲜明定格张力（`is_anticipation_hold()`），激活期（`active`）首拍零延迟瞬切爆发帧（`is_active_burst_snap()`）再分拍随挥，收招期（`recover`）按 `12.5 Hz` 阻尼阶梯平稳回落，并暴露 `deboil_step_hz`、`is_anticipation_hold()`、`is_active_burst_snap()` 实时诊断接口。
- **六章手绘黑墨承重建筑构件、升降笼与首领钟门纹章刻画（`godot/scripts/world_structural_ink_art.gd`、`godot/scripts/platform_structural_supports.gd`、`godot/scripts/cave_lift.gd`、`godot/scripts/level_props.gd`）**：
  - 新建 `WorldStructuralInkArt` 抑扬笔压黑墨勾线与金属/石材肌理绘制库，为 `platform_structural_supports.gd` 六大生态区的挑台牛腿拱托（`wall_corbel`）、石柱桥墩（`floor_pier`）与吊索挂架（`ceiling_hanger`）注入粗细变化黑墨收边、斜撑锻铁铆钉角板、风化石缝裂纹及垂苔、铜绿、盐晶、盘藤、余烬裂隙、银丝绯结等地域包浆细节。
  - 升级 `cave_lift.gd`（`LiftCabArt` 与井道滑轮配重），刻画顶冠双耳滑轮组、铆接铸铁配重坨、哥特尖拱镂空护栏与暖光风灯墨线结构，严格保持 `132x22` 物理踏板碰撞盒、零子节点与反向配重行程不变；升级 `level_props.gd` 首领钟门（`ChapterBossGateVisual`），绘制铸铜拱框、盘长绯丝封印绳结流苏与双侧镇门石兽/钟杵浮雕纹章。
- **六章 1.48x–1.58x 视差动态微摆前景垂挂层（`godot/scripts/world_foreground_frame.gd`）**：
  - 在 `WorldForegroundFrame`（`z_index = 18`）顶部暗影框基础上新增 `1.48x–1.58x`（中位 `1.55x`）视差前景垂挂物：苔庭古钟绳与断链、雨渠滴水铜灯笼、书库悬垂羊皮卷轴吊篮、温室垂藤花茧、黑曜余烬香炉吊链与王冠银丝钟摆；受 `DECORATIVE_MOTION` 与玩家高速掠过气流脉冲共同驱动柔和阻尼摆动，保持零碰撞体、零粒子预算占用，并在界面叠层打开或 `DECORATIVE_MOTION.enabled == false` 时完全静止归零。
- **专项契约与门禁验证**：
  - 新增 `godot/scripts/creature_deboil_structural_validation.gd` 与 `.github/contracts/r9-creature-deboil-structural.yml`，覆盖 46 物种关键帧抽帧定格曲线、前摇极值定格、六章承重构件墨线渲染、升降笼细节、Boss 门纹章与 `1.55x` 视差垂挂物摆动及 `--rendering-driver opengl3 --verbose` 零泄漏验证，并通过既有动作/世界回归及静态契约/台账/翻译/字体/粒子门禁。
