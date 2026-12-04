## 2026-12-03：弧跃移动全段排除玩家碰撞体，不再卡在玩家身前或头顶

- 修复 `enemy_motion_sweep.gd` 中 `PhysicsShapeQueryParameters2D.exclude` 返回副本导致排除失效的问题，并按完整 `vault` 招式启用玩家碰撞体排除：覆盖普通地面敌人与地面 Boss（`sunken_hammer_smith`、`silent_pilgrim_commander`）的起跳上升、顶点、下落、贴壁下落、收招落位以及 Boss 半空二阶段打断落位（`enemy_actor.gd`）。
- 非弧跃突进（如蜡枪冲锋）保持原有玩家碰撞停止与方向格挡配合，地形扫掠、移动边界与命中窗口不变。
- 新增同步真实物理帧后的玩家碰撞体回归，覆盖普通弧跃上升/下落、Boss 弧跃与换阶段落位、默认突进拦停及非玩家刚体阻挡。
