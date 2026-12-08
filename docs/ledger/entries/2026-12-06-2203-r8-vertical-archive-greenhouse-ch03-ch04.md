## 2026-12-06：第 3 章「三层挑高藏书塔廊」与第 4 章「巨树冠层竖井及动态生态机关」丝之歌级纵向扩建（Wave C R8-3）

- **Ch03/Ch04 专属非伤害纵向与生态交互机关模块（`godot/scripts/kinetic_archive_greenhouse.gd`）**：
  - 仅在 `salt_archive` 与 `string_greenhouse` 主题激活，读取 `config.get("archive_greenhouse_gimmicks", [])` 并在 `godot/scripts/level_scenery.gd:background_cave_surface` 末尾以单行内联 `preload(...).attach(...)` 零冲突挂载（严守无陷阱铁律，零 `"hazard"` / `"pogo_surface"` 分组、零接触伤害、零越界粒子预算）：
  - `"sliding_bookcase"`（Ch03 盐白书库）：带黄铜导轨与旋转滑轮的巨型藏书架（`AnimatableBody2D`），受玩家侧向挥针敲击后沿导轨平滑滑移到位，伴随滑轮摩擦咬合音效与程序化盐尘微粒，化作可攀登书阶并揭开上层塔道。
  - `"counterweight_scale"`（Ch03 盐白书库）：双盘黄铜配重天平升降台，玩家站上一侧托盘时该盘下沉、对侧托盘按绳索守恒同步抬升，并在离盘起跳瞬间保留短暂驻停窗口以支撑纵向接力攀爬。
  - `"bloom_bud_platform"`（Ch04 断弦温室）：闭合绯丝花苞，受玩家挥针、下劈或飞针（`hook_throw` / `player_combat_effect`）命中后经 `0.15s` 舒展绽放为直径 `110px` 的宽大花瓣落脚台并维持 `3.5s`，启用单向 `CollisionShape2D` 承载站立与起跳，且在凋谢前 `0.85s` 呈现清晰微颤与花粉飘散提示。
  - `"silk_catapult"`（Ch04 断弦温室）：绷紧的巨型琴弦弹射索，玩家接触或挥砍拨弦时触发竖琴泛音与声波弧线，将玩家向高空树冠竖井强力托举弹射并刷新空中二段跳。
- **Ch03 上层藏书塔廊 & Ch04 巨树冠层竖井高空扩展（100% 保留既有坐标）**：
  - `godot/data/demo_ch03_saltwhite_archive.json`：在完全不改动任何既有平台、地面、门洞、NPC、钟龛与首领坐标的前提下，于中庭书塔与反页廊上方高空挖掘并建造「上层藏书塔廊（`upper_archive_tiers`）」与「天顶藏书灯阁（`archive_spire_lantern`）」，将可攀登塔顶拉升至 `y = 246`（总纵向跨度达 `2502px`），配置 2 座滑轨藏书架、2 组双盘配重天平、4 枚高空黄铜 `grapple_anchor` 吊环与塔顶盐晶碎片收集品。
  - `godot/data/demo_ch04_broken_string_greenhouse.json`：在树冠步道与树冠之心上方高空挖掘并建造「巨树冠层竖井（`canopy_shaft`）」与「树冠日光花穹（`crown_sun_belfry`）」，将母株可探索冠顶拉升至 `y = 198`（总纵向跨度达 `2288px`），配置 2 道巨型琴弦弹射索、4 株绯丝绽放花苞、4 枚高空树冠铜环与冠顶花粉蜂蜡收集品。
  - 同步更新 `godot/data/completion_totals.json`（仅 Ch03/Ch04 区块）与 `godot/data/ui_en_story.json` 英文译文。
- **门禁验证与实机回归**：
  - 新增 `godot/scripts/vertical_ch03_ch04_validation.gd` 与 `.github/contracts/r8-vertical-ch03-ch04.yml`，通过 Headless 与 OpenGL3 双模式专项验证、`trap_free_world_validation`、`salt_archive_experience_validation`、`greenhouse_experience_validation`、`room_camera_stability_validation`、`six_region_route_redesign_validation` 及全套静态与合同门禁。
