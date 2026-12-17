## 2026-12-17：冲刺丝流尾迹、编织钩索鱼叉与纹印身周光环精修（WP-R14-3）

- 升级 `godot/scripts/player_dash_art.gd`：保留原有 1536x128 序列图集、`z_index = 56`、共享 `motion` 预算与精准起止端点，将 `_process` 帧间隔钳制在 `<= 0.032s` 以防软件渲染尖峰跳帧；在 `Ribbon._draw()` 中叠加按当前纹印（`crimson` 绯金丝流、`bell` 青铜谐振尾迹、`salt` 晶霜象牙气流）区分的气动离场 V 字人字纹、双股收敛细丝尾迹与三枚微光丝烬，并在 `reduced` 低闪烁模式下退化为单股静谧低透明细丝。
- 升级 `godot/scripts/player_hook_art.gd`：保留原有 1152x576 图集、`z_index = 59`、单 `secondary_units` 预算与 `local_tip(player)` 精准端点数学，在 `HookVisual._draw()` 中为穿越与战斗钩索叠加带阻尼谐振弹弦波的绯铜双股编织张力丝、针眼黄铜套环与骨针鱼叉锋芒，为锚定爆发叠加六芒星铜绯咬合火花与同心张力环（低闪烁模式收敛为静谧双环）。
- 升级 `godot/scripts/player_seal_aura.gd`：保留 `z_as_relative = true`、`z_index = 1`、`PHASE_ALPHA_SCALE = 0.25` 及无激活光环时零像素静默休眠契约，精修绯纹针眼菱珠、8 字丝线环与满层鎏金冠针光环，钟压双倒角青铜钟轭共振弧与声学刻度点，疾行游丝风羽，以及抗击退锻铁鎏金角盾。全量绘制严守 GLES3 无抗锯齿线约束且单节点图元数低于 35。
- 新增 `godot/scripts/r14_dash_hook_seal_craft_validation.gd` 与 `.github/contracts/r14-dash-hook-seal-craft.yml`，本地通过 Headless 与 OpenGL3（0 错误、0 泄漏）以及 `player_dash_art_validation.gd`、`player_hook_art_validation.gd`、`player_idle_motion_validation.gd`、`seal_identity_validation.gd`、`seal_combat_validation.gd` 和 10 项静态门禁。
