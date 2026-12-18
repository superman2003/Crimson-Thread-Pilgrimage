## 2026-12-16：五大动态空间机关机械蒸汽工艺与钟道铜铃站台精修（WP-R11-5）

- **五大空间动态机关深坞/发条机械工艺精修（`godot/scripts/kinetic_gimmicks.gd`）**：
  - 完整保留 100% 原有碰撞盒、时间周期、托举/摆荡动量、节点组与零陷阱契约（零接触伤害、零 `"hazard"`/`"pogo_surface"` 节点组、零 `GPUParticles2D`/`CPUParticles2D` 节点），为全部 5 类动态机关补齐 `±260px` 视口离屏绘制裁剪与 `DECORATIVE_MOTION` 装饰时钟冻结：
    1. `resonance_bell_gate`：雕花哥特青铜钟轭与多节锻铁吊链、母钟外圈 8 刻度环形余音剩余时间仪表盘（倒计时末段脉冲高亮与前端光标珠），以及音律石门栅条上的波动谐振丝弦与弧形传导音线；
    2. `swinging_bell_platform`：分段锻铁关节链环、雕花青铜踏板端帽与受剑刃劈击时触发的零 GC 金属火星束及定向金色声波弧爆发；
    3. `steam_updraft`：铆接铸铁锅炉喷口格栅与底座护板、`1.4s` 蓄压期平滑填满并在 `2.6s` 喷发期回落的琥珀色压力蓄能槽仪表及压力指针，以及喷发期多层墨线卷云蒸汽团与上升热气流线；
    4. `waterwheel_float_bridge`：双黄铜导向活塞杆与滑动填料套筒、双轮圈水车与连杆曲柄、铆接铜木浮舟船底肋条，以及随升降速度涌动的水线泡沫波纹与水珠溅环；
    5. `flip_plate`：十齿主黄铜擒纵齿轮与七齿反向啮合小齿轮、棘爪联动机构、翻转预警期填满的弹簧棘轮张力弧仪表及微粒金色棘轮火花。
- **锻铜钟道站台拱门、暖光提灯与启程余音精修（`godot/scripts/world_passage.gd`）**：
  - 仅精修挂载于非无缝走廊钟道站台（`z_index = -2`）的 `BellwayStationRig`，完整保留全部 6 条无缝物理通道岩体层级与像素探针（`#997` `889f0a7567`）；
  - 升级双哥特锻铜廊柱、卷草透雕拱肩、尖拱顶饰与右侧卷枝支架悬挂的暖琥珀色站台提灯（经独立 `BellwayLanternDriver` 接入 `DECORATIVE_MOTION` 轻柔摆动，关闭装饰动效时归零垂直静止，同时保持 `BellwayStationRig` 主 `_process` 仅在 `0.52s` 启程余音期运转并在结束后休眠）；
  - 开启态投射多层柔和琥珀暖光晕，锁定态切为暗淡灯芯、重型锻铜静音夹钳与交叉猩红封印绳配蜡印徽章；启程摇铃 `0.52s` 期间迸发四层同心谐振声波环与 12 枚上浮金色铃尘微粒；全部色彩声明为命名 `const` 常量。
- **专项校验与 CI 合同**：
  - 新增 `godot/scripts/r11_kinetic_bellway_craft_validation.gd` 与 `.github/contracts/r11-kinetic-bellway-craft.yml`，通过 Godot 4.6 Headless 与 OpenGL3 `--verbose` 零错误零泄漏校验，同步通过既有 R8 动态机关、纵向/螺旋塔、物理捷径、无缝通道网络与像素探针及无陷阱回归，并全绿通过全部 Python 静态门禁。
