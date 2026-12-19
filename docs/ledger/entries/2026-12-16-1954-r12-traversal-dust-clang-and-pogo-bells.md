## 2026-12-16：三档落地尘浪、盾弹火花、谐振钟摆下劈钟与磁吸晶珠升级（WP-R12-4）

- 升级 `player_movement_art.gd` 移动触地反馈：保留原有 `paint(...)` 静帧像素与 1 单位 `SECONDARY_GROUP` 预算（零粒子、零额外子节点），在 `MotionVisual._draw()` 与 `SkidDustVisual._draw()` 叠加三档落地压缩烟尘（Tier 1 轻逸尘缕、Tier 2 双层贴地气垫弧与碎石粒、Tier 3 重落与荆棘下刺水平压缩冲击椭圆及卷浪尘柱）、二段跳双翼绯白丝缕、贴墙滑行边缘摩擦火花、蹬墙反弹新月弧，以及急停变向脚跟刮地尘痕（低闪烁模式叠层透明度严格限制 `<= 0.36`）。
- 升级 `player_contact_art.gd` 命中与盾弹层级：在 `Engine.time_scale = 0.05` 顿帧期间保持真实墙钟推进与暂停冻结，强化普通命中方向性双刃裂斩丝线与丝滴微火花、重击与终结技双光环冲击王冠，并新增冷铁护盾弹反双同心圆环与 7 向跳弹火花（`spawn_guard_deflect` / `paint_guard_deflect`），静音下亦可瞬间区分肉质/甲壳命中与盾面弹反。
- 升级 `pogo_bell.gd` 谐振钟摆工艺：保持零碰撞体、`pogo_bell` 分组与 `56×56` 弹跳判定完全不变，新增 `trigger_ring(hit_dir)` 接口与 `0.65s` 衰减 `±14°` 阻尼钟摆摆动、高频振颤铜舌高光、6 粒钟口金尘火花及 2 道同心扩散泛音环，并在 `DECORATIVE_MOTION.enabled = false` 时洁净归位静止。
- 升级 `physical_drop_pickup.gd` 物理掉落观感：严格保持 `POOL_CAPACITY = 16`、弹跳物理与退房自动回收不变，为树脂念珠补齐多切面琥珀绯红高光与贴地微阴影，为甲壳碎片补齐旋转金属切面闪光，并为 `pilgrim_braid` 磁吸锁定时绘制渐细金绯丝线拖尾且在回收时清零复用。
- 新增验证脚本 `r12_traversal_contact_bells_validation.gd` 与 CI 合同 `.github/contracts/r12-traversal-contact-bells.yml`，通过 headless 与 opengl3 零泄漏验证，以及 `ability_movement`、`blade_clash_hit_physics`、`player_melee_feedback`、`player_idle_motion`、`combat_visual_budget`、`shards_economy`、`boss_ch01_ch02_overhaul`、`trap_free_world` 和全部 Python 静态门禁。
