## 2026-12-19：第四至六章 Boss 革新专属危害与预警几何工艺升级（R19-3）

- **第四章断弦花匠母根与孢子爆散工艺（`godot/scripts/boss_overhaul_broken_string_gardener.gd`）**：
  - 完整保留 `WARNING_SECONDS = 0.75`、`ACTIVE_SECONDS = 1.65`、`RETRACT_SECONDS = 0.24`、`PULSE_INTERVAL = 5.4`、`STAND_OFFSET = 260.0`、`MIN_STAND_CLEARANCE = 115.0`、下劈弹跳判定框、`shared_wound_receipt` 及 `_is_reduced_flash()` 减闪开关。
  - 将 `ThornyMotherRoot` 预警与破土主根升级为温室碎石护领、暗土隆起层、扭结铁木树皮棱脊、琥珀树脂脉络与双侧倒钩玻璃藤玫瑰棘刺；将 `MotherRootSporeBurst` 升级为多层植物花萼与断丝花瓣辐射环，并全面移除抗锯齿线框参数。
- **第五章镜面新娘残影与黑曜镜枪工艺（`godot/scripts/boss_overhaul_silent_pilgrim_commander.gd`）**：
  - 完整保留 `CLONE_DELAY_SECONDS = 0.32`、`CLONE_ACTIVE_SECONDS = 0.14`、`CLONE_FADE_SECONDS = 0.16`、交叉钳击判定框、`shared_wound_receipt`、`boss_overhaul_live` 元数据校验与 `_is_reduced_flash()` 减闪开关。
  - 将 `MirrorCloneAfterimage` 及 `MirrorCloneRipple` 升级为多面水银镜池同心涟漪、倒影双侧哥特黑曜石镶银镜框碎刃、渐变尖锐银冰枪月牙刃弧与锻造罗盘星芒枪尖闪耀，并全面移除抗锯齿线框参数。
- **第六章静默王冠核心三阶段坍缩屏障与匙孔交叉光束工艺（`godot/scripts/boss_overhaul_silent_crown_core.gd`）**：
  - 完整保留 `TARGET_SHRINK_RATIO = 0.24`、`MIN_SIDE_SHRINK_RATIO = 0.055`、坍缩边界（`orig_min_x`/`collapsed_min_x`/`collapsed_max_x`/`orig_max_x`）、`ARM_ANGLES = [-0.26, 0.26]`、光束半径与反空判定、三阶段重劈前冲速度、`shared_wound_receipt`、`boss_overhaul_live` 校验及 `_is_reduced_flash()` 减闪开关。
  - 将 `CrownCollapseBarrierSet` 升级为象牙骨与鎏金边界方尖碑尖顶、地面锚定基座与绯红丝线谐振格网；将 `CrownKeyholeCrossBeam` 升级为锻金哥特匙孔徽章盾板、多层音叉谐振双轨光芯与非抗锯齿共鸣领环，并全面移除抗锯齿线框参数。
- **专项回归与合同（`godot/scripts/r19_boss_overhaul_ch04_ch06_craft_validation.gd`、`.github/contracts/r19-boss-overhaul-ch04-ch06-craft.yml`）**：
  - 覆盖五类核心危害/预警节点的预警、生效、消退与减闪模式渲染，通过 Headless 与原生 OpenGL3 零报错零泄漏校验，以及 `boss_ch03_ch04_overhaul_validation.gd`、`boss_ch05_ch06_overhaul_validation.gd`、`boss_stagger_combo_telegraph_validation.gd`、`boss_behavior_validation.gd` 与全部 Python 静态门禁。
