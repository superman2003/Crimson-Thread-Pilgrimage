## 2026-12-18：第 3–6 章九类空间行进机关机械与植物镂雕工艺升级（WP-R17-5）

- **盐白档案库与断弦温室四类机关（`godot/scripts/kinetic_archive_greenhouse.gd`）**：
  - 彻底清理旧注释中的外部参考词与全脚本 GLES3 抗锯齿线框参数，100% 保留 `AnimatableBody2D` / `StaticBody2D` 碰撞层、形状尺寸、组归属（严禁加入 `hazard` 或 `pogo_surface`）、位移速度、开花时序（`0.15s` 展开、`110px` 踏面、`3.5s` 盛开、`0.85s` 凋落预警）与公开接口；在容器 `_process` 与 `_physics_process` 早期同步视口可见性，确保减动效模式下镜头切入非出生房时机关始终可见。
  - `sliding_bookcase` 升级带齿条轨道的黄铜滑轨终端挡块、旋转带轮缘黄铜滑轮、哥特雕花灰木檐口与绯红火漆典籍书脊，并在滑移期间喷射菱形盐晶屑与减闪安全摩擦火星；`counterweight_scale` 升级锻青铜桁架平衡梁、随双盘落差偏转的中央刻度盘指针、紧绷连环锁链节与带浮雕边铆的斜切双铜盘。
  - `bloom_bud_platform` 升级多层绯丝与琥珀叶脉展开花萼花瓣、金色花蕊露珠冠，以及凋落预警窗口内清晰可辨的花瓣上卷与抖动提示；`silk_catapult` 升级雕骨镶铜弦轴桩、拨弦时呈现驻波谐振节点的多股缠绕绯红竖琴弦与减闪安全的瞬态金色共鸣波纹弧。
- **黑曜朝圣道与静默王冠五类机关及尖塔饰层（`godot/scripts/kinetic_obsidian_crown.gd`）**：
  - 全面移除 GLES3 抗锯齿线框参数并保持全部物理刚体与公开接口不变；`SkySpireBackdrop` 在 `DECORATIVE_MOTION.enabled` 早退前先追踪视口位移并刷新可见尖塔拱肋层，静态一次性饰层 `HighCrownBelfryDressing` 永不做视口剔除并升级柱头与钟冠雕饰。
  - `gale_gust_zone` 升级区间边界玄武岩风标图腾（静风期亦常显标界）、随风相平滑缩放的墨灰气流丝带与减闪/减动效安全余烬火星；`funicular_carriage` 升级斜坡齿条铁轨枕木、车底啮合黄铜小齿轮、黑曜青铜护栏立柱与随运动摆动（减动效归零）的琥珀车灯。
  - `clockwork_conveyor` 升级端轮擒纵链轮、上下回程联动黄铜履带板与张紧梁铆钉；`gear_pendulum_perch` 升级枢轴擒纵冠轮与叉瓦、配重铜锤尖饰及水平万向节朝圣踏台；`resonance_phase_bridge` 升级双端音叉共鸣桩、实相银骨谐振镂雕桥面、减闪安全的消逝前钟鸣闪烁提示与虚相半透幽丝交叉格栅。
- **专项回归与合同（`godot/scripts/r17_late_chapter_kinetics_craft_validation.gd`、`.github/contracts/r17-late-chapter-kinetics-craft.yml`）**：
  - 覆盖 9 类机关的物理/时序/非抗锯齿/零外部 IP 静态检查、减动效非出生房镜头移动与 Ch06 2400px 尖塔攀升可见性校验、以及减闪模式渲染；通过 Headless 与 Native OpenGL3（`--verbose` 零报错零泄漏），并回归 `vertical_ch03_ch04_validation.gd`、`spiral_crown_ch05_ch06_validation.gd`、`trap_free_world_validation.gd`、`decorative_motion_validation.gd`、`tools/run_decorative_motion_contract.py` 与全部 10 项静态门禁。
