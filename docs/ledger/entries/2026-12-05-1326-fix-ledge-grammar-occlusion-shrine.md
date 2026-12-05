## 2026-12-05：单向平台材质方言、近层减噪节流优化与全区钟龛暖光解耦修复（ISS-03 / ISS-04）

针对 #728（A3/A4/C5）评审中发现的两类视觉与性能问题进行定向修复，不改动任何碰撞体尺寸、路线或存档契约：

- **ISS-03 单向平台语法与碰撞检测修复**（`godot/scripts/flat_map_art.gd`、`godot/scripts/world_material_validation.gd`）：
  - `is_one_way_platform()` 同时识别未禁用的 `CollisionShape2D.one_way_collision` 与 `CollisionPolygon2D.one_way_collision`。
  - `OneWayLedgeGrammar` 按材质区分 `organic` / `truss` 视觉方言：对 `glassvine_bridge` 等有机藤木材质关闭工业金属 V 型桁架与铆钉端帽，改为浅层轻薄有机透光底肋（`z_index = -2`，底深严格高于 Ch4 `TreeCrownBranchFlex` 的 `y_base`），彻底消除与树冠藤枝弧的底沿叠画冲突。
  - 移除 `OneWayLedgeGrammar` 在 `y = top + 0.8` 处重复绘制的顶亮线，统一由 `WalkableEdge`（`y = top`，`z_index = -1`）作为唯一可踩顶缘高亮，消除 0.8px 错位双画线。
- **ISS-04 近层背景减噪减弱动态、热路径优化与钟龛暖光解耦/层级修复**（`godot/scripts/flat_map_art.gd`、`godot/scripts/shrine_presentation.gd`、`godot/scripts/first_court_presentation.gd`、`godot/scripts/level_props.gd`、`godot/scripts/parallax_layout_validation.gd`、`godot/scripts/rest_point_safety_validation.gd`）：
  - 修正 `update_near_occlusion` 在无障碍「减弱动态」（`DECORATIVE_MOTION.enabled == false`）下的行为：取消平滑过渡动画并仅对焦点直接重叠邻域做即时静态降噪，远离主角/交战敌的 `Landmark_*` 与 `FlatNearEdges` 保持完整原始 `base_alpha`，不再全图鬼影化。
  - 为 `_process` 与 `update_near_occlusion` 补齐 30Hz 节流、焦点未显著位移且交战状态未变时的静止帧短路、视口外未淡出节点跳过重算，并以按脚本缓存的属性位掩码 + 复用 `PackedVector2Array` 缓冲消除每帧敌人字符串反射与临时 `Dictionary` 分配。
  - 将全六区 20 座钟龛稳态暖光逻辑抽离至独立模块 `godot/scripts/shrine_presentation.gd`（在 `first_court_presentation.gd` 保留向后兼容与稀疏合同安全转发），将 `ShrineWarmth` / `FirstBellWarmth` 的 `z_index` 由 `-7` 调整为 `-1`（位于地面岩层 `-5/-4` 之上、主角 `0` 与钟龛基座 `5..8` 之后，消除贴地暖光下半圈被地面岩体硬切），并在 `level_props.gd` 清除 `make_save_point` + `save_point` 重复调用 `configure_shrine` 与无用亮绿光环初值。

补充 `world_material_validation.gd`、`parallax_layout_validation.gd` 与 `rest_point_safety_validation.gd` 自动化断言，并以本地 Godot 4.6.1 回归套件与台账校验验证通过；上述自动化检查不能替代真机实玩观感验收。
