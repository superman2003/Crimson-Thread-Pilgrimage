## 2026-12-04：补齐六区核心地标层次与三扇结局门专属王冠轮廓（#728 A1/A5/A6/C5）

在不改动任何碰撞盒、平台尺寸、敌人数值、任务状态或交互判定的前提下，补齐 `#728` 六区拆解表尚未落地的核心地标可读性与三扇结局门专属辨识语法：

1. **Ch2 铸雨渠（`rain_foundry_service_art.gd`）**：在 `wheel_shaft` 与 `spillway_ladder` 远景层补入低对比铁架立柱、斜撑与水位标尺，在 `wheel_shaft` 增加遵守 `DecorativeMotion` 减弱动态开关的动静参照轮轴（固定轴承座与铅垂刻度对照旋转八辐水轮），并为两房横向横梁平台补充湿铁端帽与顶缘高光，使可走横梁与背景铁架分层清晰。
2. **Ch3 盐白书库（`archive_atrium_art.gd`）**：在 `secret_nook` 与 `sealed_stacks` 远景层补入柔和顶点渐隐的盐白微反光藏路锚点与书堆纵深，并为秘阁、二层阅览廊与封存书堆的阅读跳台补齐盐白高光倒角、细黄铜标线与深墨底沿三层边缘语法（保持未授权中庭图块 `atrium_mezz_west` 原样）。
3. **Ch4 断弦温室（`greenhouse_rootrun_art.gd`）**：在 `tree_crown` 远景层补入远近双层玻璃钢框温室穹架，并为 `crown_up_a..f` 六块单向枝台挂接纯装饰性藤枝受压轻弯与叶尖垂落暗示，严格遵守 `DecorativeMotion` 减弱动态冻结规则。
4. **Ch5 黑曜巡礼道（`obsidian_switchback_art.gd`）**：在 `upper_switchback`、`watch_tower`、`mirror_approach` 补齐 8 处落地暖铁火盆与定向余烬微光，在不整体提亮房间的前提下以局部暖光晕与落脚唇缘反光照亮下一落脚段。
5. **Ch6 寂冠心室与三扇结局门（`crown_runback_art.gd`、`ending_gates.gd`、`ending_doors_beat_validation.gd`）**：在 `core_shaft` 与 `crown_ribs` 远景层补入双层尖拱冠肋纵深节奏与绯线中轴；为王座前三扇结局门新增独立 `EndingGateCraft` 王冠工艺轮廓（`ending_a` 重鸣闭合钟冠门、`ending_b` 断冠裂翼破壳门、`ending_c` 绯线改写菱环织机门，去色剪影即可一眼区分），保留 `EndingGateSprite` 原画底框与 `150×150` 交互盒并遵守减弱动态；同步在 `ending_doors_beat_validation.gd` 补强三门独立轮廓、差异化边界与减弱动态回归断言。

本地验证（Godot 4.6.1 无头回归 + Python 工具链，全部 0 失败）：`ending_doors_beat_validation` 65/65、`ending_aftermath_validation` 39/39、`decorative_motion_validation` 43/43、`rain_foundry_experience_validation` 366/366、`salt_archive_experience_validation` 185/185、`greenhouse_experience_validation` 184/184、`obsidian_experience_validation` 209/209、`silent_crown_experience_validation` 429/429、`world_material_validation` 2650/2650、`narrative_closure_validation` 51378/51378，四条路线探针（`archive_atrium` / `greenhouse_south_root` / `obsidian_lower_road` / `crown_runback`）均 `valid=true`，`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py` 全绿。
