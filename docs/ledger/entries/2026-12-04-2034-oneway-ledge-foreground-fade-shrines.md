## 2026-12-04：单向踏板视觉语法、近层前景局部淡出与全区 20 处钟龛稳态暖光（#728 A3/A4/C5）

将 #728 对标清单中原本仅限局部样板的 A3、A4、C5 三项可读性规则泛化至全六区，不改动任何碰撞盒尺寸、关卡路线、存档协议或文本配置：

- **A3 单向踏板视觉语法**（`godot/scripts/flat_map_art.gd`）：`add_platform_visual` 自动检测碰撞体 `one_way_collision`；对单向可上穿踏板（含 Ch4 树冠枝台 `crown_up_a..f` 及全六区任意单向架台）改用轻薄顶面切片并省略实心底岩/顶沿，自动挂载 `OneWayLedgeGrammar` 绘制透空底沿、内收托架端帽与高对比可踩亮顶缘，使单向踏板与实心岩体一眼区分，同时严格保留原碰撞盒尺寸。
- **A4 近层前景遮挡局部淡出**（`godot/scripts/flat_map_art.gd`）：为 `FlatNearEdges` 近景视差装饰与各房 `Landmark_*` 装饰登记基础透明度；主角靠近或交战激活敌（含前摇/出手/收招/首领）重叠时仅局部平滑回退透明度，离开或脱战后平滑恢复，弹窗/加载/死亡时冻结；关闭装饰动态（无障碍「减弱动态」）时直接落定为低扰动静稳透明度，消除移动驱动的动态淡入淡出。
- **C5 全 20 处钟龛稳态暖光推广**（`godot/scripts/first_court_presentation.gd`、`godot/scripts/level_props.gd`）：将原本仅 `save_first_bell`（1/20）独享的未安坐低亮安静引导与已安坐稳态暖光按六区主题色温调和推广至全六区全部 20 处 `save_points`（保留 `save_first_bell` 的 `FirstBellWarmth` 契约与预取切换区域后的主题重同步），全面移除激活前后的整节点透明度闪烁与扩散环脉冲。

补充 `world_material_validation.gd`（六区实测与合成单向/实心对照）、`parallax_layout_validation.gd`（六区近景局部淡出、交战敌触发、脱离恢复、弹窗冻结与减弱动态静稳态）与 `rest_point_safety_validation.gd`（全六区 20 处钟龛稳态暖光、色温区分与无闪烁激活）自动化回归；上述检查不能替代真机/真人盲看验收。
