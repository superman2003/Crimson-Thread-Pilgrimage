## 2026-12-16：悬丝绯金归途结与三阶遗物织台（WP-R11-1）

- 新增 `godot/scripts/world_silk_cocoon_and_relics.gd`，为 `DeathRecoveryKnot` 与场景拾取物提供零碰撞、零粒子节点、零帧内堆分配的自定义 `_draw()` 工艺表现，并接入 `godot/scripts/level_ground.gd` 与 `godot/scripts/level_props.gd`。
- 归途结（`DeathRecoveryKnot`）保留原有节点名、`CircleShape2D(54.0)`、元数据、路标及原子找回事务语义，挂载 `SilkCocoonVisual`：含地面锚点与对角绷紧绯红/古金锚丝、向上悬丝、双层织茧与交叉绯线缠带、随缓存碎钱量柔和缩放的琥珀松脂内芯呼吸光及 5 枚绕行松脂微尘；`DeathCacheRecoveryHalo` 升级为 8 股退卷丝带与 10 粒飞散松脂液滴，在 `reduced_flash` 下严格限幅 `alpha <= 0.38`。全部静态/浮动节律受 `DECORATIVE_MOTION` 与 `active_overlay` / `world_loading` / `chapter_transitioning` / `ui_input_locked` / 死亡冻结治理。
- 场景拾取物保留原有 `CircleShape2D(18)`、单 `Sprite2D` 32px 贴图缩放、`manual_pickup`、`world_pickup_leases` 与 `metsys_bridge` 语义，在其后方挂载视口 ±200px 裁剪的 `CollectibleReliquaryVisual` 并为图标提供 ±2.5px 轻柔浮动（关闭装饰动效时归零复位），按类别呈现三阶台座：Tier A 永久织线能力锻铜绯丝织台与双反向旋转针印光环、Tier B 心结/纺锤容量碎片 45° 旋转黄铜冷银镂空圣匣、Tier C 证词/钥匙与六区遗物的六大生态雕刻石铁台座及浮尘微光。
- 新增 `godot/scripts/r11_cocoon_reliquary_craft_validation.gd` 与 CI 合同 `.github/contracts/r11-cocoon-reliquary-craft.yml`，验证 Headless 与 OpenGL3 `--verbose` 零报错零泄漏及归途结、拾取、装饰动效和无陷阱全回归通过。
