## 2026-12-18：六区手绘地表生态与压顶石、1.36x/1.52x 虚焦前景柱悬与 64 槽材质触地特效工艺升级（R18-3）

- **六区手绘压顶石与地表生态微景批渲染（`godot/scripts/world_surface_foliage.gd`）**：
  - 完整保留 `SurfaceCopingStatic`（`z=-1`）、`SurfaceFoliageBack`（`z=-1`）与 `SurfaceFoliageFront`（绝对 `z=13`）节点名称、零子节点、零 `Polygon2D`、零碰撞及全部公开属性与接口；全量移除抗锯齿线框参数，将全部无贴图图元统一收敛至预分配 `TriBatch` 经单次 `RenderingServer.canvas_item_add_triangle_array()` 提交（每层稳定 `<= 1` 次 GL 绘制调用）。
  - 精修六大区域手绘压顶石檐口（苔藓绒垫与地衣点、铸铁铆钉护板与凝露珠、盐白凹槽檐线与盐霜晶、温室藤蔓嵌槽与琥珀树脂滴、黑曜裂隙余烬纹、静冠镶银红丝嵌线），并丰富至 29 类原创地表生态母题（苔钟蕨类/三叶草/残钟杯/荧光菌露帽、铸雨渠法兰短管/铆钉板/凝露洼、盐白书馆撕角羊皮纸/盐晶棱柱/蜡封卷筒、断弦温室卷曲藤芽/琥珀孢子荚/钟铃花、黑曜朝圣路灰烬冢/灼边祈愿签/断戟残旗、静冠核心银音叉芦苇/绯红丝结饰）。
  - 修复减动模式（`MOTION.enabled == false`）下的跨房可见性刷新与静态零重绘：`_process()` 始终在减动早退前执行 `refresh_view()` 并刷新三层可见视野，同时监听 `NOTIFICATION_VISIBILITY_CHANGED`，确保跨房探索不漏画压顶石与植被，镜头静止时稳态重绘数为 0。
- **1.36x / 1.52x 虚焦前景建筑柱悬与散景光斑工艺（`godot/scripts/world_foreground_occluders.gd`）**：
  - 保持普通 `Node2D` 挂载（绝不使用 `Parallax2D`）、零运行期动态子节点、零 `Polygon2D` 与 `DEFOCUS_SHADER` 全部材质参数及 155px 玩家/激战敌怪透视退让孔径（退至 `0.18`）；将 `ForegroundDoorwayPlane`（`1.36x z=16`）、`ForegroundUltraNearPlane`（`1.52x z=19`）与 `ForegroundBokehPlane` 全部改造为单批 `RenderingServer.canvas_item_add_triangle_array()` 提交。
  - 新增静态挂接的 `ForegroundDoorwayArchPlane`（`z=16`）与 `ForegroundUltraArchPlane`（`z=19`）单批无贴图建筑剪影层，绘制六大区域原创虚焦前景建筑柱与吊悬剪影（雕石钟楼柱与青铜悬炉、铆接工字钢支柱与吊钩滑轮、哥特拱肋柱与卷轴垂幡、交织温室冠枝与孢子提灯、裂面玄武巨石与铁链火盆、镶银静冠飞扶壁与调音垂坠），同步遵循 155px 焦点退让孔径、视口裁剪及减动模式下镜头移动刷新与静止零稳态重绘。
- **64 槽零 GC 材质触地特效与减动/减闪安全收尾（`godot/scripts/world_surface_vfx.gd`）**：
  - 保留 `WorldSurfaceVfx`（`z=34`、`CAPACITY = 64`）、零子节点、全部材质映射与锻炉火星单次弹地冷却梯度；扩展 `stone`/`metal`/`water`/`wood`/`ash`/`bone` 材质别名与 `slash` 事件路由，引入雕刻石/骨/木多面飞屑（`SHAPE_CHIP`）、折射盐晶/琉璃棱屑（`SHAPE_SHARD`）、琥珀花粉与绯丝尘埃团（`SHAPE_POLLEN`）以及双环椭圆水波涟漪（`SHAPE_RIPPLE`），全量改写 `_draw()` 为预分配单批 `RenderingServer.canvas_item_add_triangle_array()`（0 抗锯齿参数、1 次绘制调用）。
  - 严格钳制异常帧间隔 `delta`（拒收非有限值与 `<= 0`、单步上限 `<= 0.1s`），确保在 `DECORATIVE_MOTION.enabled == false` 或 `flash_enabled == false` 下瞬态飞溅、火星与静默印记均平滑衰减至 `active_particle_count() == 0`（零冻结残留）。
- **专项校验与 CI 合同（`godot/scripts/r18_world_foliage_occluders_vfx_validation.gd`、`.github/contracts/r18-world-foliage-occluders-vfx.yml`）**：
  - 通过 Headless 与 Native OpenGL3 `--verbose` 专项校验（零报错、零泄漏，实测真实 GL 绘制调用批合并、减动跨房刷新与静止零重绘、以及 64 槽减动/减闪粒子清零），并通过 `world_rim_validation.gd`、`world_material_validation.gd`、`parallax_layout_validation.gd`、`decorative_motion_validation.gd`、`rain_foundry_experience_validation.gd`、`ritual_setpieces_water_validation.gd`、`tools/run_decorative_motion_contract.py` 及全部 Python 静态门禁。
