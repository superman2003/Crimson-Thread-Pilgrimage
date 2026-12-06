## 2026-12-06：长按常态疾奔（364.8 px/s）、急刹转身背跃跳与战斗钩针刺敌腾空（WP-R6-3）

- **长按常态疾奔（Hold-Sprint `1.28x = 364.8 px/s`）与惯性缓冲平滑交接（`godot/scripts/player_controller.gd`、`godot/scripts/player_animation.gd`、`godot/scripts/player_traversal.gd`）**：
  - 在保持普通裸跑 `285.0 px/s`、点按冲刺中性收尾 `<= 0.55x` 及同向点按冲刺收尾 `1.22x~1.25x`（`#868` `swift_stepping`）断言一字不差全绿的前提下，新增 `HOLD_SPRINT_SPEED_MULT = 1.28` 与 `hold_sprinting` 常态疾奔机能：当玩家地面冲刺收尾时持续按住 `dash` 键与同向方向键（或地面跑动中长按 `dash` 跨越冲刺并保持按住），无缝进入并持续维持 `364.8 px/s` 常态疾奔；松开 `dash` 键时无损交接回 `swift_stepping` 与 `0.06s` 释放宽限缓冲窗。
  - 疾奔期间复用分层躯干节点 `grounded_run.body` 微前倾表现，严格保持 `player.sprite` 基准 `sprite_base_scale = (0.66, 0.66)`、`sprite_base_position.y = -58.08` 与零整图旋转。
- **疾奔急刹转身背跃跳（Skid-Backflip）（`godot/scripts/player_controller.gd`）**：
  - 在地面常态疾奔中反向推方向键时立即开启 `0.14s` 急刹窗口（`sprint_skid_timer`）并扬起急刹尘烟；窗口内按下 `jump` 触发灵巧转身背跃弧线跳，水平方向立即赋予新朝向 `speed * 1.18`（`336.3 px/s`）冲量，垂直起跳初速严格受单跳上限 `-710.0` 钳制，满按单跳 60Hz 峰高严格锁在 `[140.5, 142.4]px`（实测 `142.23px`）内绝不顶头越界逃课。
- **战斗钩针刺敌腾空（Combat Needle-Harpoon）与防穿门地形射线门禁（`godot/scripts/player_traversal.gd`、`godot/scripts/grapple_path.gd`）**：
  - 扩展 `try_start_grapple(player)` 双优先级目标选择：第一优先级 100% 维持既有 `grapple_anchor` 解谜铜环扫描（`430px`、零丝耗）不变；第二优先级在前方无可用解谜锚点且 `player.energy >= 12` 时，扫描前方锥角（`dot >= 0.40`、射程 `80..380px`）内可见、存活（`not dying`、`hp > 0`、`world_residency_active`）且 `grapple_path.enemy_clear` 畅通（无实心墙 bit 1 / 岩石阻挡、且线段绝不穿过任何未开启 `locked_gate` 或 `phase_gate`）的 `"enemy"` 节点（完整支持地面怪、高空飞行怪与 Boss）。
  - 锁定敌方目标后扣除 `12` 绯线，牵引全程维持 `>= 0.30s` 接触伤免疫（`enemy_contact_guard_timer`），以 `1050 px/s` 高速拉向目标身前 `36px`；抵达目标（距离 `<= 46px` 或超时/目标失效）瞬间对有效可受击目标造成 `1` 点钩针穿刺伤（`take_hit(1, dir)`），赋予抵达后 `>= 0.18s` 脱离接触伤宽容窗，并立即触发 **Harpoon Vault** 向上高弹跃起（`vy = -560.0, vx = dir * 115.0, jump_apex_eligible = true`），同步刷新 `air_jump_available = true` 与 `dash_cooldown = minf(dash_cooldown, 0.08)`。
- **专项实机物理回归与合同门禁（`godot/scripts/ability_movement_validation.gd`、`.github/contracts/r6-sprint-harpoon.yml`）**：扩充长按 `364.8 px/s` 疾奔巡航与松键交接、`0.14s` 急刹背跃跳与峰高红线、空中钩针刺敌扣丝穿刺弹跃刷新二段跳及实心墙/`locked_gate` 防隔墙逃课实机物理断言，并新增 `r6-sprint-harpoon.yml` 合同通过 Headless / OpenGL3 Verbose 零泄漏与全套路线/镜头/Python 门禁验证。
