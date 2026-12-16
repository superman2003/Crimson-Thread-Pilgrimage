## 2026-12-16：首领架势崩解演出、跨章相变觉醒剧场与哥特铁艺首领血条（R10-3）

- 新增只读观察型首领剧场控制器 `godot/scripts/boss_climax_theater.gd`（零碰撞节点、零粒子节点、纯 `Node2D._draw()`），通过 `godot/scripts/level_boss.gd` 在首领生成及门禁锁闭/解封时幂等挂载，并提供 `attach_to_boss(host, boss_actor, level)` 供独立试炼舞台直接绑定而不改动任何首领 AI 计时器、受击盒、位移、伤害或 `wound_receipt`。
- 实装三段高光剧场演出：（A）架势击破跪地（`trip_timer` 跃升且 `boss_stagger_cooldown > 0`）触发锻造黄铜与绯丝双层冲击环、10 枚三次减速飞散破印碎片、覆盖 `1.85s` 安全处决/缚丝窗口的脉动金象牙跪地光环与余息微雾，以及受 `camera_shake` 与 `flash_enabled` 约束的 `player.feel` 微震；（B）六章首领相变（`1 -> 2` 及 `silent_crown_core` `2 -> 3` 三重奏强化）各自迸发章节专属觉醒波纹；（C）竞技场闸门落锁与击败解封分别呈现金属尘浪绯印与礼仪解封铜丝火花，并在 `flash_enabled == false` 或减动效下严格将峰值透明度钳制在 `<= 0.38` 且在弹窗叠加层或动效关闭时冻结计时。
- 升级 `godot/scripts/pilgrimage_chrome.gd` 的 `_boss_trail()` 与 `_boss_frame()`：打造深曜石内凹斜切底槽与白金至绯红灼伤余晖渐变刀口，以及带左右矛尖花饰翼、铆接角托、顶部高光细线与相变锁扣徽章（未跨阈值金骨封缄、跨阈值裂开双半铜纹）的哥特冷铁古铜双层首领血条框，稳态 `trail_ratio == hp_ratio` 下保持 `has_active_motion() == false` 零空转重绘。
- 新增验证套件 `godot/scripts/r10_boss_climax_theater_validation.gd` 与合同 `.github/contracts/r10-boss-climax-theater.yml`，覆盖无头模式与 OpenGL3 `--verbose` 零泄漏回归验证。
