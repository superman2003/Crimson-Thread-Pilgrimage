## 2026-12-20：接入 11 张 P0 遗物底座、归途结、Boss 钟门、可选挑战、路标牌匾、训练实体与掉落晶珠手绘图集（WP-R20-4）

- **统一图集缓存与安全回退辅助模块（`godot/scripts/world_relic_wayfinding_art.gd`）**：
  - 按 `art_requests/missing_art_v1/manifest.json` 精确声明并静态缓存 `A-052`–`A-057` 与 `A-070`–`A-074` 共 11 张 P0 手绘图集及全部 61 个切片的 `cell`/`content`/`pivot`/`labels`；加载前校验 PNG 魔数，隔离无 LFS 沙箱环境下零 Godot 报错并优雅回退原有程序化绘制。
- **归途结丝茧与三阶收集底座（`godot/scripts/world_silk_cocoon_and_relics.gd`）**：
  - 接入 `A-052`（`death_silk_cocoon.png` 4×1 呼吸 3 帧 + `draw_recovery_halo` 解丝破茧帧）、`A-053`（一阶能力织机底座）、`A-054`（二阶容量圣匣笼未领/已领两态）与 `A-055`（三阶遗物展台石柱六境调色融合）；100% 保持 `dy = 40px` 对齐、`z_index` 分层、视口裁剪 `vis_changed` 重绘、低闪 `alpha <= 0.36` 与 `DECORATIVE_MOTION` 冻结契约，全面清除 `antialiased = true`。
- **Boss 战钟门封锁与可选挑战道具（`godot/scripts/world_structural_ink_art.gd`、`godot/scripts/optional_challenges.gd`）**：
  - `draw_boss_gate_ink_details` 接入 `A-056`（`boss_seal_bell_gate.png` 2×1 封锁/开启两态）覆盖全六章 Boss 钟门与章节出口并保留 `biome_pass_records` 诊断与降级回退；`optional_challenges.gd` 接入 `A-057`（`optional_challenge_props.png` 4×1 回响试炼钟、余烬狩猎足迹、信使琉璃瓶、绯线狩猎迹）及 `A-071` 蜡印徽章点缀，保留 R18-5 原语预算、零视口裁剪、减动效稳态 0 重绘与瞬态胜印自清理契约。
- **路标牌匾与 32 枚徽章（`godot/scripts/world_wayfinding.gd`）**：
  - 接入 `A-070`（`wayfinding_mounts.png` 4×1 石碑/壁托/悬灯/立柱支架）与 `A-071`（`wayfinding_emblems_sheet.png` 8×4 全 32 枚区域、方向、门锁与交互徽章，覆盖实体路牌与 `Caption` 胶囊图标）；保留 `Caption` 非相对 `z_index >= 20`、仅 `save_first_bell -48px` 抬升、`_last_state` 状态缓存与零 AA 约束。
- **训练实体与战场实体掉落（`godot/scripts/seal_training_target.gd`、`godot/scripts/tool_training_target.gd`、`godot/scripts/physical_drop_pickup.gd`）**：
  - 分别接入 `A-072`（`seal_training_plinth.png` 4×1 静立/受击回弹/缚丝结盐/重织复位）、`A-073`（`tool_training_marionette.png` 4×1 静立/受诱/绊倒/弹起复原，贴图生效时自动隐藏旧 `ward.svg` 占位并于回退时恢复）与 `A-074`（`physical_drop_pickups.png` 3×1 琥珀松脂珠/甲壳碎晶/青铜音珠）；保留 `collision_mask = 0`、全部受击复位与视口裁剪恢复状态机、`POOL_CAPACITY = 16` 零子节点以及 `has_floor_hint = false` 初始微影契约。
- **专项回归与 CI 合同（`godot/scripts/r20_relics_wayfinding_training_art_validation.gd`、`.github/contracts/r20-relics-wayfinding-training-art.yml`）**：
  - 校验 11 张图集 61 切片非空像素、全部 6 模块状态切换、回退路径、原语预算、无障碍与零泄漏退出；通过 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`audit_particle_budget.py` 及 Headless/OpenGL3 全部新旧回归（含 `r11_cocoon_reliquary_craft`、`r12_traversal_contact_bells`、`r15_wayfinding_clues_craft`、`r15_practice_training_craft`、`r18_sparring_arena_challenges`、`creature_deboil_structural`、`world_wayfinding`）。
