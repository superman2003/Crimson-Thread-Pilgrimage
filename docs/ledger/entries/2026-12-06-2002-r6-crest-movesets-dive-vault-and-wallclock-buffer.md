## 2026-12-06：《丝之歌》级三套契印独立动作模组、43° 四阶段斜下突刺状态机、正面盾防弹刀与 100ms 墙钟输入缓冲（WP-R6-2 / C01·C04）

- **三套契印真·独立动作模组化（`godot/scripts/player_crest_movesets.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_abilities.gd`、`godot/scripts/player_seals.gd`）**：
  - **`crimson`（缝名·猎手型）**：平砍三连第 3 击（`combo_step == 2`）进化为**穿刺突进收针（Needle Lunge Finisher）**，攻击射程与前移中心额外 `×1.28`、赋予向前微突进冲量且命中附带 `+1` 终结增伤（第 1/2 刀帧数与伤害保持原契约不变）；在 `dash_timer > 0` 或 `swift_stepping` 期间按 `attack` 立即截断冲刺转化为高速前突疾刺斩（`crimson_dash_slash`）；空中 `aim_down + 左右` 执行 43° 恒角斜下突刺。
  - **`bell`（司铸·收割者型）**：空中下劈重构为**宽幅垂直钟锤重劈（Reaper Downsmash）**，强制正交 `Vector2.DOWN` 无斜飘、正下方判定宽度 `>= 116px`，命中额外施加 `+0.30` 削韧（`apply_stagger`）；冲刺/疾奔中按 `attack` 挥出**冲刺钟鸣上挑斩（Dash Rising Slash）**并赋予腾空抬升（`vy = minf(vy, -220)`）；缚丝回血完成后开启 `6.0s` **收割缚丝余韵**，期间近战每次命中敌人额外回复 `+4` 绯线（`energy`）。
  - **`salt`（校录·漫游者/学者型）**：平砍三连第 3 击（`combo_step == 2`）向前延展 `>= 140px` 窄束穿透针芒判定（高度收束至 `52px` 贯穿直线多目标）；空中下劈为极速精准正交点刺并保留 `>= 0.215s` 有效窗以兼容 `fragile_gate_crack`；冲刺/疾奔中按 `attack` 瞬发零顿足快刺（**Dash Flash-Jab**）并施加 `salt_mark`；缚丝回血完成瞬间引爆周围 `240px` 内带 `salt_mark` 敌人，造成 `2` 点共鸣伤害与 `1.0s` 定身（`apply_snare`）。
- **43° 斜下突刺四阶段状态机与 `crimson` 下劈探深修复（`godot/scripts/player_crest_movesets.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_abilities.gd`）**：
  - 在朝下攻击尺寸与中心偏移计算中引入 `down_reach := maxf(0.95, reach)`，解除 `crimson`（`reach = 0.80`）的下劈反向惩罚，使脚底有效探深恢复至 `+74.4px`（`>= +74px`），同时保持朝上挥砍原比例缩放。
  - 锁定恒定 **43° 对角单位向量 `(±0.731, 0.682)`** 与恒速对角突刺（`530 px/s`），彻底修复解锁 `thorn_downstrike` 后突变为 66° 直坠的问题（保留 `thorn_downstrike` 破除 `fragile_terrain` 与重落地表现），全程赋予 `0.26s` `enemy_contact_guard_timer` 躯干接触伤护体（同步修复 `player_abilities.gd` 中技能施放将 `enemy_contact_guard_timer` 清零的漏洞，改为 `maxf(..., 0.22)`）；命中敌人、`pogo_bell` 或尖刺瞬间归零下刺锁定，弹起进入后空翻跃升并在 4 帧后开放二段跳、冲刺与再出刀全取消。
- **正面砍盾（`front_guard`）弹刀后坐力与重击第 0 帧挽针前摇音（`godot/scripts/player_attack.gd`）**：
  - 在 `apply_attack_hits` 中识别 `front_guard` 格挡拒绝命中：水平挥砍注入 `-hit_dir * 185 px/s` 弹刀后退速度，朝下劈中保持 `velocity.y > 0.0` 不弹起；启动 `attack_2` 第 0 帧播放轻柔低沉的蓄力挽针前摇音（`player_heavy_windup`），消除 `100ms` 静音空窗。
- **100ms 真实墙钟输入缓冲与轻量探针兼容（`godot/scripts/player_input_buffer.gd`）**：
  - 采用 `Time.get_ticks_usec()` 记录 `100_000 usec`（`100ms`）缓冲截止时间戳并在 `Engine.time_scale < 0.99` 顿帧期跨帧护持，彻底免疫 `Engine.time_scale = 0.05` 吞键；放宽 `skill_1` 在冲刺尾段、空中、挥空后摇与 C01 `attack_cancel_lock` 欠债期的入队缓冲（严守欠债还清后才出招），新增 `heal` 缓冲消费，并对全部读取字段使用安全 `player.get(...)` 判空以兼容轻量探针。
- **门禁验证与合同**：
  - 新增 `godot/scripts/crest_movesets_dive_validation.gd` 与 `.github/contracts/r6-crest-movesets-dive.yml`，本地通过 Godot 4.6.1 Headless 与 OpenGL3 Verbose 双模式全套实测（`crest_movesets_dive`、`melee_recovery`、`fragile_gate_crack`、`player_action_sfx_sync`、`player_action_buffer`、`seal_combat`、`ability_movement`、`player_melee_feedback` 全部 0 失败、0 `ERROR:`、0 退出资源泄漏）及 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`。
