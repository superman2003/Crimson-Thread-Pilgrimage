## 2026-12-06：非对称无三角手绘板岩采样与六章墨线地表生态溢边系统（WP-R5-4 / V03 / W02）

- **三处字节级同步升级 `ROCK_SAMPLE_BEGIN..END` 与洞窟边缘无镜像无三角采样（V03）**：
  - `godot/shaders/world_rock.gdshader`、`godot/shaders/ink_cave_edge.gdshader`、`godot/shaders/passage_support.gdshader`：废除 `rock_stone` 内原奇偶双格镜像折叠（`1.0 - abs(mod(uv, 2.0) - 1.0)`）造成的 `1254px` 罗夏墨迹对称蝴蝶纹，改用零 `sin`/`cos` 纯代数哈希 `rock_hash2` 为每个网格生成确定性非镜像 UV 平移，配合三角波微幅扭曲与格边窄带 Hermite 双采样混合（`> 77%` 网格内部仅执行单次 `textureLod` 采样，兼顾硬件 GPU 与 CI Mesa `llvmpipe` 软件光栅化极速帧率），叠加基于亮度的深石隙环境光遮蔽（`crevice_ao`）与斜向手绘板岩层理暗脉（`dark_vein`）；三文件 `// ROCK_SAMPLE_BEGIN .. // ROCK_SAMPLE_END` 保持逐字节完全恒等。
  - `godot/shaders/ink_cave_edge.gdshader`：同步以纯代数无三角窄带双格错位采样替代原 `1536px` 水平镜像折叠，适度释放地面手绘石冠起伏（`max(silhouette_relief, 0.26)`）并在 `join_body` 过渡区按需平滑融入岩体采样。
- **新建六章专属手绘墨线地表生态与石脊溢边批绘系统（W02 / V03）**：
  - `godot/scripts/world_surface_foliage.gd` & `godot/scripts/level_scenery.gd`：新增零子节点、零 `Polygon2D`、零碰撞体的视口自适应 `512px` 分桶批绘器 `WorldSurfaceFoliage`，由 `level_scenery.gd:background_shade` 直接挂载于 `LEVEL_HOST.region_parent(level)`（保持 `ChapterTerrain` 直接子节点 100% 仅为 `StaticBody2D` 及流式地形像素一致性契约；后层 `SurfaceFoliageBack` `z = -1` 位于地形节点之后自然覆压 `1.4px` `WalkableContour` 直线并保留 `FIRST_COURT.edge_color` 契约，前层 `SurfaceFoliageFront` `z = 13` 稀疏轻掠角色脚踝），确定性生长六章手绘墨线地表生态（苔庭羽状蕨叶/三叶苔草/青苔卵石/铜铃残片/微光小伞菌、铸雨铆钉护板/六角螺母栓/排水格栅齿/破损铜管头/反光积水、书库卷角羊皮页/白蜡烛根/斜生盐晶簇/雕花压顶线脚、温室卷曲藤须/粉钟花苞/落瓣堆/盘根木节、黑曜柱状玄武岩碎齿/倾斜断戟残铁/余烬灰堆/焦黑石桩、王冠象牙细骨棘/银冠骨针/缠绕暗绯丝线）。
  - 严格接入 `DecorativeMotion` `30Hz` 节流与叠层/加载/死亡/减弱动态即刻冻结契约：主角在 `< 56px` 内高速跑过、冲刺或挥刃时，近身草簇、书页、花穗与绯丝以 `30Hz` 顺着移动方向自然压弯并阻尼回弹；远距静止态微风重绘自动节流至 `12Hz`（纯静态石铁桶零重绘）。
- **门禁扩充与全套实机回归验证**：
  - `godot/scripts/world_rim_validation.gd`：新增三文件 `ROCK_SAMPLE` 字节恒等、零三角函数与无镜像随机采样契约检查、`ChapterTerrain` 纯 `StaticBody2D` 子节点与六章地表生态零 `Polygon2D`/零碰撞体/斜坡法线对齐校验，以及玩家冲刺掠草弹性压弯与 `DecorativeMotion` 地图叠层/减弱动态冻结单元测试。
