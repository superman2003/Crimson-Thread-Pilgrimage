## 2026-12-05：R4 全图平台 100% 物理承重锚定、六区去绿苔岩壁、竖直封门/裂纹易碎地与滑轮配重升降笼精装（WP-R4-2）

- **全图独立平台 100% 物理承重锚定系统（`PlatformStructuralSupports`）**：
  - 新建 `godot/scripts/platform_structural_supports.gd`（`z_index = -7`，带 256px 视口量子裁剪与跨进场静态几何缓存，零碰撞体），在 `godot/scripts/level_region_build.gd:finish_region_geometry()` 统一挂载至 `LEVEL_HOST.region_parent(level)`，100% 兼容同步/异步分帧构建（`world_staged_build`）与平台流式驻留（`world_platform_streaming`）。
  - 复用 `cave_rim_geometry.gd` 512px 空间网格对 `cave_world.solid_rects`、`terrain` 地面与下层平台确定性探测，将全部独立可站踏板分为四类六区专属承重语法：近侧壁 `<= 190px` 45° 重型牛腿斜撑（雕石拱托、铆接工字三角撑、哥特飞扶壁托臂、斜生盘根拱腋、锻铁尖刺托架、弯骨拱肋）、近地面/下层厚台 `<= 280px` 带柱础与柱头的双立柱石墩/栈桥排架、近穹顶 `<= 380px` 双股吊链/绞股藤索/黄铜悬杆/绯丝骨链、高空竖井心 `> 380px` 向上渐隐入顶雾悬索（alpha `0.78 -> 0.0`）配后壁暗影拱托，彻底消灭悬空反重力板。
- **六区岩壁去绿苔材质转译、竖直岩壁收口与地形底裙羽化**：
  - `godot/scripts/world_rock_material.gd`、`godot/shaders/world_rock.gdshader`、`godot/shaders/ink_cave_edge.gdshader`：严格保持 `// ROCK_SAMPLE_BEGIN .. // ROCK_SAMPLE_END` 采样块一字节不变且保留 `INK_ROCK`、`TINTS[theme]` 与原生 `tile_size`，在 `ROCK_SAMPLE_END` 之后新增纯算术哈希无超越函数的 `biome_noise()`、`uniform int biome_mode` 与 `remap_biome_stone()`（消除软件 GL 光栅化下的高频 `sin`/`pow` 瓶颈与透明边缘冗余采样），将共享底图烤死的绿苔通道平滑转译为铸雨青铜铁锈与竖雨湿光、盐白书库象牙石灰岩结晶、温室腐殖树皮与鲜苔、黑曜冷灰玄武与暗烬细脉、无声王冠骨瓷冷蓝暗脉，并在 `join_body` 处保持本体与边缘色值无缝衔接。
  - 新建 `godot/scripts/cave_vertical_wall_dressing.gd`（`z_index = 13`，带 256px 视口量子裁剪与静态边缘缓存），提取 `cave_world.solid_rects` 暴露在空气侧的垂直切边，绘制六区块石叠涩、铆接护板、壁龛线脚、缠壁藤根、柱状玄武岩棱与浮雕骨柱及转角压石，在不触碰 `VisibleRockMass` 几何与 `rim_descriptors` 的前提下消除 `CaveWorld(12)` 90° 刀切竖边。
  - `godot/scripts/chapter_terrain.gd`：新增带 256px 视口量子裁剪的 `Node2D` 子层 `TerrainUnderskirt`（`z_index = -6`，零 `Polygon2D` 子节点，仅在绑定 `region_id` 的关卡实例挂载以保持独立流式物理夹具纯净，完整保留 `CONTOUR_COLORS` / `FIRST_COURT.edge_color` 与 `WalkableContour`），羽化消除 `landforms` 底缘（`y + depth`）硬切直线。
- **竖直能力封门、裂纹易碎地与六区滑轮配重升降笼精装**：
  - `godot/scripts/level_region_build.gd:region_gate()`：对竖直能力封门（`rect.size.y > rect.size.x * 1.4`）隐藏被横向压扁的横桥贴图，挂载 `GateArchitecturalArt` 按 7 类能力绘制专属竖直封门建筑结构并与 `AbilityGateSign` 层级对齐；对 `thorn_downstrike` 易碎地板挂载 `FragileFloorCracks`（`position = Vector2.ZERO, z_index = 2`），绘制贯穿发光裂隙、塌陷松动石块与底部悬垂碎屑，随受击震颤实时加深裂纹并精准归位。
  - `godot/scripts/cave_lift.gd`：100% 保留 `MovingBasket` `132×22` 碰撞体与全部呼叫/载具/受阻/快召逻辑，升级为六区精工升降轿厢（`LiftCabArt` 顶冠吊梁、提灯、双侧雕花护栏与铆接踏板底座）、顶梁双定滑轮组、绷紧双钢索/链条、随轿厢反向升降的铸铁配重块（`counterweight_y()`）、坑底缓冲底座与停靠指示铃柱。
  - `godot/scripts/fragile_gate_crack_validation.gd`：补充 `PlatformStructuralSupports`、`CaveVerticalWallDressing`、`TerrainUnderskirt`、竖直封门 `GateArchitecturalArt`、易碎地 `FragileFloorCracks` 裂纹分级与震颤归位、以及升降笼配重反向联动断言。
