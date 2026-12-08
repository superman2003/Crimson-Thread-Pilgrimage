## 2026-12-06：通用非伤害动态空间机关框架与第一章「苔钟庭」、第二章「铸雨渠」高低支线实装（Wave C R8-2 / W01·W02）

- **通用非伤害动态空间机关框架（`godot/scripts/kinetic_gimmicks.gd` & `godot/scripts/level_scenery.gd`）**：
  - 对标《丝之歌》深坞（Deep Docks）与骸底镇（Bone Bottom）物理交互密度，构建六章主题配色自适应、手绘墨线结构与真实物理承载兼具的 100% 无陷阱空间位移机关模块（零接触/挤压伤害、零 `hazards`/`traps` 配置、零 `"hazard"`/`"pogo_surface"` 节点组，并支持 W00 跨区隐藏预载容器 `collision_layer` 隔离）：
    1. `resonance_bell_gate`（共振母钟与限时音律石门）：挥针敲击青铜母钟迸发金色声波扩散环，远端音律石栅门滑升开启 `4.5s`，末段伴随倒计时余音微颤，且若玩家立于门框内则无伤暂缓落锁防卡死；
    2. `swinging_bell_platform`（受击摆荡钟锤平台）：`AnimatableBody2D` 平稳水平踏板配下悬青铜钟锤，平时保持微幅钟摆，受玩家挥针敲击沿挥砍方向大幅弧线摆荡并传递起跳动量，助玩家借力跃上高台；
    3. `steam_updraft`（雨铸间歇蒸汽上升气流井）：严格按 `2.6s 开启 / 1.4s 蓄压` 周期运作，蓄压末段仪表颤动冒出白雾预兆，喷发期托举进入气流或张开披风滑翔的玩家稳定升空并刷新空中二段跳；
    4. `waterwheel_float_bridge`（水车联动升降浮桥）：背景旋转水轮曲柄连杆驱动铆接铜木浮桥平稳正弦升降，无滑移承载玩家上下通行；
    5. `flip_plate`（定时齿轮翻转踏板）：翻转前发出棘轮咔哒高频抖动预警（预警期保持实体站立），随后翻转开启 `1.2s` 再自动复位。
  - 在 `godot/scripts/level_scenery.gd` 的 `background_shade(level)` 内单行内联挂载 `preload("res://scripts/kinetic_gimmicks.gd").attach(region_host, level.config, theme_id)`，零改动顶层 `const` 与 `hazard()`。
- **第一章「苔钟庭」与第二章「铸雨渠」动态机关与高空/侧翼探索回路实装**：
  - `godot/data/demo_ch01_moss_bell_court.json`：在不改动任何既有平台、地面、门洞、拉杆、钟龛与 NPC 坐标的前提下，于中央钟庭高空梁架、齿轮平台与水窖环廊增设 6 处动态机关（`ch01_belfry_resonance_gate`、`ch01_hub_swing_bell`、`ch01_rafter_flip_plate`、`ch01_gear_terrace_flip`、`ch01_hub_updraft`、`ch01_cistern_float_bridge`）、3 处单向高空落脚台（`kg_ch01_belfry_alcove`、`kg_ch01_belfry_west_perch`、`kg_ch01_gear_loft`）及可选探索奖励 `col_kinetic_belfry_chitin`。
  - `godot/data/demo_ch02_rain_foundry_canal.json`：在阀顶眺台、泵房中庭竖井与钩环回廊挑高空腔增设 6 处动态机关（`ch02_valve_steam_updraft`、`ch02_atrium_steam_updraft`、`ch02_foundry_float_bridge`、`ch02_foundry_swing_bell`、`ch02_foundry_resonance_gate`、`ch02_valve_flip_plate`）、2 处铆接铜梁高台（`kg_ch02_steam_loft`、`kg_ch02_foundry_cache_ledge`）及可选探索奖励 `col_kinetic_foundry_chitin`，并同步更新 `godot/data/completion_totals.json`（仅 Ch01/Ch02 拾取项）与 `godot/data/ui_en_hints.json` 末尾双语文案。
- **门禁验证与回归保护**：
  - 新增 `godot/scripts/kinetic_gimmicks_ch01_ch02_validation.gd` 与 `.github/contracts/r8-kinetic-ch01-ch02.yml`，通过 Headless 与 OpenGL3 双模式实机验证，并保持 `trap_free_world`、`first_court_experience`、`rain_foundry_experience`、`room_camera_stability`、`six_region_route_redesign` 及静态门禁全绿。
