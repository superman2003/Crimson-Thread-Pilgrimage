# 苔钟庭开场质感样板：让人先看见角色、落脚面和钟龛

对应 [双作质感对标](https://github.com/superman2003/Crimson-Thread-Pilgrimage/pull/728) 的第一批生产改动。样板范围是正式互联世界的朝圣断阶、苔落走廊、初鸣钟龛。基线为 `04b25889`。休息仍走原始交互、恢复和保存路径。

## 改了什么

| 时刻 | 处理 | 保留下来的东西 |
| --- | --- | --- |
| 初到朝圣断阶 | 只压这三间房的远景/装饰层对比。让四盏小苔灯在实际平坦地面上给方向，强化原承重面的上缘。远离角色的旧路提示牌降低对比。 | 原画、地形、角色配色、实际碰撞、门与落点位置，以及可回访的侧路。 |
| 走到第一次交锋 | HUD 不再展示空装备槽、满血/满绯线的重复读数和泛用操作提示。保留图符、资源条、受伤/损耗的数字、已配置战具、快捷键与当前绑定的上下文教学。离开样板后恢复原布局。 | 治疗成本和资源状态，快捷按钮的命中区域、焦点和界面入口，地图和问路正文。 |
| 落地和命中 | 用实际滑动碰撞的支撑点固定落地尘；坡面微小接触不发额外尘/声。普通挥击只在既有伤害接受后，将原命中痕迹放到判定相交区域的来向侧。 | 加速度、跳跃时间、普通/重击时间、敌 AI、命中判定、伤害资源、停顿和特效预算。线技、钩索与样板外保留原表现。 |
| 找到并使用初鸣钟龛 | 持续暖光与已有钟龛造型形成远处地标。安坐后从待用变为稳定的亮态，不再闪整个物件或扩张三圈光环。 | 原苔灯、交互范围、缠线声、钟声、恢复及存档。已有继续旅途、地图和手柄入口不移除。 |

## 复验说明

- 对照图使用正式 `World.tscn`、Godot 4.6.1 Compatibility，1280×720、固定同坐标和固定镜头。图册夹具暂停敌我行为、清空临时吐司，适合审查画面层级；不用它冒充真实走路或命中。
- `first_court_experience` 增补了样板区域边界、远景/HUD 恢复、地灯、接地点、命中交叠和钟龛稳态测试。没有重写原手感和路线判定。
- 后续保持评审门槛：目标 Windows 和实体手柄、物理设备实听、陌生玩家首次路线、铸雨渠的第二样板。机器回归通过也不能替代这些项目。不要先把样板参数套到其他六区入口。

## 本轮结果

- Godot 4.6.1 串行两轮资源导入均无错误；正式互联世界图形夹具由基线 220 项增加至 262 项，全通过。抽查了同构图的断阶、首遇和钟龛；房间外 HUD 和背景恢复为原样。
- 在两个隔离的新档上，从正式开场启动，给原版和改版喂完全相同的 370 帧输入。没有传送、改存档或开无敌。两版都经过三间房并按正常交互保存至 `save_first_bell`；记录的每帧位置（0.01 px）、生命、绯线、着地状态、房间与检查点完全一致。改版用另一个 Godot 进程重读存档，在第一钟龛以满血恢复。该次路线没有受伤，不把它当成整场战斗或真人输入体验的证据。
- 接地、动作 VFX、命中反馈、HUD 世界集成、世界联通、战斗和读档七项既有 Godot 回归均通过。图形夹具使用软件 OpenGL 和 Dummy 音频，不能据此判断实体手柄、Windows 帧耗或扬声器混音。

## 本地复验命令

完成运行素材拉取及 Godot 导入后，从仓库根目录执行：

```sh
python3 tools/run_godot_regressions.py --suite first_court_experience --suite grounded_run \
  --suite player_melee_feedback --suite world_integration --suite combat
godot --path godot --rendering-method gl_compatibility --fixed-fps 60 \
  --script res://scripts/first_court_experience_validation.gd -- --capture
```

第二条需图形环境。截图输出至 `artifacts/first_court/`，请用隔离用户数据目录，避免重复运行影响个人存档。

可复现的路线脚本是 `res://scripts/first_court_route_probe.gd`（发布包不含探针）。在基线检出中仅拷入该探针，以隔离的新用户目录运行第一条；在该 PR 检出切换到另一个新用户目录执行第二条。第三条应使用第二条**同一个**目录，但另起进程。以下输出路径用本机绝对路径替换。

```sh
godot --path godot --headless --fixed-fps 60 --script res://scripts/first_court_route_probe.gd -- --probe-out=/tmp/before.json
godot --path godot --headless --fixed-fps 60 --script res://scripts/first_court_route_probe.gd -- --probe-replay=/tmp/before.json --probe-out=/tmp/after.json
godot --path godot --headless --fixed-fps 60 --script res://scripts/first_court_route_probe.gd -- --probe-load
cmp /tmp/before.json /tmp/after.json
```
