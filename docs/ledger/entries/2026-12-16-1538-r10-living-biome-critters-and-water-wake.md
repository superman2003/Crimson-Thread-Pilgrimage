## 2026-12-16：六域惊飞微生灵、阻尼垂吊景物与刃风水花动态（WP-R10-4）

- 对标《空洞骑士：丝之歌》可呼吸的鲜活生态触感，在 `level_scenery.gd` 按区域挂载两套零碰撞、零粒子节点、零 `Polygon2D`、零每帧分配且带 `±240px` 视锥剔除的环境生态层：
  - `godot/scripts/world_ambient_critters.gd`（`WorldAmbientCritters`）：避开首领房与试炼区，在六章安全石台与钟龛檐角确定性栖息 10–18 只手绘水墨剪影小生灵（苔钟庭苔羽蛾、铸雨渠铜星甲虫、盐白书库折页纸蛾、断弦温室荧光粉灵、黑曜巡礼路灰崖雨燕、寂冠核心发条丝蜻）。缓步远行时保持各自栖息习性；玩家高速冲刺/奔跑（`<= 165px`）或挥刃施法（`<= 195px`）时沿三次贝塞尔上升轨迹惊飞消散（`0.85..1.35s`），直至玩家退远超过 `680px` 后才安静归巢。
  - `godot/scripts/world_kinetic_props.gd`（`WorldKineticProps`）：在拱顶下缘与圣所檐底挂载六域垂吊物（青铜苔钟绳、铆铁吊链、黄铜卷灯、垂藤种荚、锻铁风炉、金丝钟摆），以二阶阻尼单摆（`acc = -k * angle - c * omega`）模拟微风轻摆及 `96px` 尾流框内冲刺、疾跑、起跳与挥刃的方向性角冲量。
- 升级 `godot/scripts/planar_water_reflections.gd`：在保留双层平面倒影、主角姿态镜像同步与静止水面契约的前提下，新增固定容量零 GC 水滴飞沫与对称水冠缓冲；浅水近距挥刃或释放技能会劈出顺向双涟漪与 5–8 颗弧线水珠尾流，高速重落（`prev_vy >= 480`）或 43° 斜下劈入水会激起对称 V 字皇冠水花与双重同心冲击涟漪。所有动态严格受 `DECORATIVE_MOTION`、界面遮罩、`ui_input_locked` 与死亡冻结约束，关闭装饰动态时立即清空飞沫与涟漪并归零摆角。
- 新增 `godot/scripts/r10_living_biome_ecology_validation.gd` 与 `.github/contracts/r10-living-biome-ecology.yml`，并通过无头与 OpenGL3 `--verbose` 零泄漏验证及既有水面、装饰动态、无陷阱世界、材质与静态门禁回归。
