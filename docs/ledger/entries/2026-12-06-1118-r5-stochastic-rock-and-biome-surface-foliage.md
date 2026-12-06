## 2026-12-06：非对称域扭曲手绘板岩采样与六章墨线地表生态溢边系统（WP-R5-4 / V03 / W02）

- **三处字节级同步升级 `ROCK_SAMPLE_BEGIN..END` 与洞窟边缘无镜像双相位采样（V03）**：
  - `godot/shaders/world_rock.gdshader`、`godot/shaders/ink_cave_edge.gdshader`、`godot/shaders/passage_support.gdshader`：废除 `rock_stone` 内原奇偶双格镜像折叠（`1.0 - abs(mod(uv, 2.0) - 1.0)`）造成的 `1254px` 罗夏墨迹对称蝴蝶纹，升级为基于双频二维平滑 Value Noise 域扭曲（Domain Warping）的双相位随机平移 + 保顶光微角度旋转（`±8°`，`det = +1` 零翻转）连续 `fract` 权重混合采样，并叠加深石隙墨韵环境光遮蔽（`crevice_ao`）与斜向手绘板岩层理暗脉（`dark_vein` / `broad_bedding`）；三文件 `// ROCK_SAMPLE_BEGIN .. // ROCK_SAMPLE_END` 保持逐字节完全恒等。
  - `godot/shaders/ink_cave_edge.gdshader`：同步以半周期余弦单位分解（`0.5 + 0.5 * cos(f_a * TAU)`）双相位错位采样替代原 `1536px` 水平镜像折叠，适度释放地面手绘石冠起伏（`max(silhouette_relief, 0.26)`）并与岩体深石隙墨色平滑融合。
- **新建六章专属手绘墨线地表生态与石脊溢边批绘系统（W02 / V03）**：
  - `godot/scripts/world_surface_foliage.gd` & `godot/scripts/chapter_terrain.gd`：新增零子节点、零 `Polygon2D`、零碰撞体的视口 `512px` 分桶批绘器 `WorldSurfaceFoliage`（后层 `SurfaceFoliageBack` `z = -1` 置于地形节点尾部自然覆压生硬 `1.4px` `WalkableContour` 直线，完整保留 `WalkableContour` 与 `FIRST_COURT.edge_color` 契约；前层 `SurfaceFoliageFront` `z = 13` 稀疏轻掠角色脚踝），扫描全部非悬桥 `landforms`（含斜坡切向/法线自适应对齐与洞窟实心岩体防埋入检测）及实心石台顶面，确定性生长六章手绘墨线地表生态（苔庭羽状蕨叶/三叶苔草/青苔卵石/铜铃残片/微光小伞菌、铸雨铆钉护板/六角螺母栓/排水格栅齿/破损铜管头/反光积水、书库卷角羊皮页/白蜡烛根/斜生盐晶簇/雕花压顶线脚、温室卷曲藤须/粉钟花苞/落瓣堆/盘根木节、黑曜柱状玄武岩碎齿/倾斜断戟残铁/余烬灰堆/焦黑石桩、王冠象牙细骨棘/银冠骨针/缠绕暗绯丝线）。
  - 严格接入 `DecorativeMotion` `30Hz` 节流与叠层/加载/死亡/减弱动态即刻冻结契约：主角在 `< 56px` 内高速跑过、冲刺或挥刃时，近身草簇、书页、花穗与绯丝顺着移动方向自然压弯并在离开后阻尼回弹。
- **门禁扩充与全套实机回归验证**：
  - `godot/scripts/world_rim_validation.gd`：新增三文件 `ROCK_SAMPLE` 字节恒等与无镜像随机采样契约检查、六章地表生态零 `Polygon2D`/零碰撞体/斜坡法线对齐校验，以及玩家冲刺掠草弹性压弯与 `DecorativeMotion` 地图叠层/减弱动态冻结单元测试。
