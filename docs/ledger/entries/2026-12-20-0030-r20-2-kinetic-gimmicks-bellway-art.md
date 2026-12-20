## 2026-12-20：空间动力学机关与钟路站台 13 张 P0 手绘图集（A-013–A-025）运行时接入（WP-R20-2）

- **统一手绘图集缓存与精确切片注册（`godot/scripts/world_gimmick_art.gd`）**：
  - 独立实现 `A-013`–`A-025` 共 13 张手绘图集（含 `resonance_bell_gate`、`swinging_bell_platform`、`foundry_steam_vent`、`foundry_float_pontoon`、`flip_plate`、`archive_sliding_bookcase`、`archive_counterweight_scale`、`greenhouse_bloom_platform`、`greenhouse_silk_catapult`、`obsidian_funicular_carriage`、`crown_clockwork_conveyor_pendulum`、`crown_phase_bridge_gale_vent`、`bellway_station_rig`）的缓存加载与切片注册表，对照 `art_requests/missing_art_v1/manifest.json` 精确覆盖全部 27 项清单切片及 6 项功能子切片（含 `chain_tile`、`rack_rail_tile` 等可平铺片段与自定义三区域 `regions`）。
  - 严禁改动 `hand_drawn_assets.gd`；缺失贴图或未水合 LFS 指针时零报错自动安全回退原程序化绘制，并在 `SceneTree.root.tree_exiting` 自动清空静态缓存实现零泄漏退出。
- **全六章 12 类动态机关手绘主体替换与动态叠加**：
  - `godot/scripts/kinetic_gimmicks.gd`：接入 `A-013`–`A-017`（共鸣母钟与定时声闸、荡摆锤钟平台与平铺锁链、蒸汽上升阀口与卷曲蒸汽云柱、水车浮舟桥、3 态铜铁翻板），完整保留余音环形倒计时仪表、声波环、蒸汽压力槽与气压表针、水车联动与水花泡沫、齿轮棘轮预警火花及 `4.5s / 2.6s+1.4s / 1.2s` 物理节奏。
  - `godot/scripts/kinetic_archive_greenhouse.gd`：接入 `A-018`–`A-021`（轨道滑移书架、天平滑轮横梁与双托盘、4 态含苞→绽放花台、3 态待机/蓄力/弹射丝弓），完整保留顶轨齿条、居中天平表针、盐晶/花粉/谐波微粒与花台 `0.15s / 110px / 3.5s / 0.85s` 精确契约。
  - `godot/scripts/kinetic_obsidian_crown.gd`：接入 `A-022`–`A-024`（斜轨缆车与平铺齿轨、发条传送带与齿轮钟摆栖脚、虚实相位桥实/虚态与黑曜风道口），完整保留驱动齿轮、摇摆琥珀提灯、动态履带、音叉谐振预兆与 `DECORATIVE_MOTION` 冻结 / `reduced_flash` 减闪安全。
- **跨区钟路站台手绘接入与无缝通道隔离（`godot/scripts/world_passage.gd`）**：
  - 仅在 `BellwayStationRig` 中接入 `A-025`（`bellway_station_rig.png`）作为锻铜拱门与站钟主体，保留摇摆暖琥珀提灯、封锁态静音钳与交叉绯红封绳、0.52s 离站钟声波环与金粉粒子，零触碰 6 条无缝物理走廊岩体层与 `#997` 像素探针不变量。
- **专项回归与合同（`godot/scripts/r20_kinetic_gimmicks_bellway_art_validation.gd`、`.github/contracts/r20-kinetic-gimmicks-bellway-art.yml`）**：
  - 验证全部 13 张图集尺寸与 33 处切片非空像素、全部 12 类机关 + 钟路站台多态绘制与安全回退、视口裁剪恢复、`DECORATIVE_MOTION` 冻结、零 `antialiased = true`、零粒子节点及零陷阱组；本地通过 CI 合同与台账静态门禁及 Godot Headless/OpenGL3 全量回归（含 `r11_kinetic_bellway_craft_validation.gd`、`r17_late_chapter_kinetics_craft_validation.gd`、`kinetic_gimmicks_ch01_ch02_validation.gd`）。
