# 无声王冠：让回程灯和王座门在一眼里有不同意义

对应 [#728](https://github.com/superman2003/Crimson-Thread-Pilgrimage/pull/728) 的最终区域样板，基线 `04b25889`，只覆盖王座门前回程灯和门的视线层次。

- 原回程灯在地形夹层里只露一个不醒目的光点。给原 `save_late_runback` 加低矮、偏暖的灯龛和稳定光晕，不改变已有钟龛标记、互动、治疗、保存或声音。
- 原王座门的铜门仍是互动主体。后方添加高而冷的断面门框，与矮灯龛区分，同时不贴新箭头、危险标记或交互热区。两处均绘制在远层、无碰撞。
- 不改变原守卫或攻击窗口。[#719](https://github.com/superman2003/Crimson-Thread-Pilgrimage/pull/719) 的 E14 动作工作是另一条分支，不属于此样板。

## 复验

- 正式世界、Godot 4.6.1，从回程灯前安放后先按互动安坐，再沿地面向右走至 E14 巡逻范围。沿路不用调试无敌、不诱发脚本攻击、不改敌人状态。比较真实保存点、角色伤害与 E14 的前摇、有效和恢复。
- 用同一份 `crown_runback_quality_probe.gd`，两版各用独立用户目录：`godot --path godot --fixed-fps 60 --script res://scripts/crown_runback_quality_probe.gd -- --out=/tmp/crown-base.json`。候选版再以 `--replay=/tmp/crown-base.json` 和新的输出路径重放。
- 两版 246 帧同输入，前 157 帧记录一致，均真实保存为同一 JSON 检查点，E14 前摇、有效、恢复均出现，两版都受普通伤害从 5 降至 4。图形运行在受击后约一帧的时序偏差，不宣称战斗逐帧相同。王冠回归 429 项，钟龛返回 20 项，镜头集成 86 项通过。
- Linux 虚拟桌面验证不代替实体手柄与陌生玩家验收；不包含进门后的 Boss、结局或其它章节。
