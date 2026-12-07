## 2026-12-06：40 种小怪四档阶梯血量、近身后跳反刺、地面主力对空挑斩、天地双槽协同与回响怪延迟残影爆裂（Wave B R7-2 / B01·C01）

- **40 种非 Boss 小怪生态四档阶梯血量（`base_hp`）与测试探针零侵入兼容**：
  - `godot/data/original_creature_combat.json`：在不改动 6 大 Boss 条目的前提下，为全部 40 种常规/精锐小怪按章节生态与体型补齐四档 `"base_hp"`（Ch1 苔钟庭轻型 `3..4`、重装钟卫 `5`；Ch2 铸雨渠 `5..6`；Ch3 盐白书库 / Ch4 断弦温室 `7..10`；Ch5 黑曜巡礼路 / Ch6 寂静王冠及 `echo_*` 回响亚种 `10..15`）。
  - `godot/scripts/enemy_lifecycle.gd` & `godot/scripts/enemy_reactive_tactics.gd`：在 `configure()` 中仅对缺省 `"hp"` 或带章节刷怪点标记（`position` / `ch0*` ID 且携带历史遗留 `"hp": 2`）的非 Boss 刷怪实例升级为物种 `base_hp`（精英怪在此基础上叠乘 `elite.hp_mult`），使六章共 85 处刷怪点 100% 获得阶梯血量并完整展现前摇与交互，同时 100% 保留轻量单测探针显式传入的自定义 `"hp"`。
- **远程/突刺 `min_range` 与 `<78px` 抛物线快撤反刺（`evade_hop -> riposte`）**：
  - `godot/data/original_creature_combat.json` & `godot/scripts/enemy_lifecycle.gd`：为远程投射、扇弹、曲射、激光与长距突刺招式补齐 `"min_range": 95..135` 并在 `inherit_species_motion_policy` 中透传，同时确保每个物种至少保留 1 招近身无死角招式，杜绝贴脸发呆死锁。
  - `godot/scripts/enemy_reactive_tactics.gd` & `godot/scripts/enemy_attack_choice.gd`：当敏捷型地面猎手/远程/长枪兵处于追击态被玩家贴近至 `< 78px` 且 `backstep_cooldown <= 0.0` 时，主动触发 `0.22s` 抛物线微后跳（受 `movement_limits()`、`enemy_motion_sweep.constrain` 实心墙体扫掠与 `chapter_terrain.floor_height` 悬崖落差三重保护，绝不穿墙或掉下平台），落地瞬间刷新 `attack_desire` 进入 `riposte` 窗口优先衔接反刺/射击，并进入 `3.2s` 冷却防止无限风筝；受击、绊倒、死亡或离场重置时立即中止并恢复地面基准高度。
- **地面近战怪斜上对空挑斩、小队天地双槽并发协同与第 6 章 `echo_*` 延迟残影脉冲**：
  - `godot/data/original_creature_combat.json`、`godot/scripts/enemy_attack_choice.gd` & `godot/scripts/enemy_reactive_tactics.gd`：保持全部 40 种小怪既有招式 `id` 不变，扩展主力地面近战招式上向判定框（`larva_snap`、`root_staff`、`book_bite`、`bailiff_cleave`、`vine_bite`、`imp_flurry`、`minor_lances`），并在玩家腾空位于上方 `dy < -58px` 时动态扩展地面反空候选招式的 `vertical_tolerance` 与选招评分权重，有效反制无脑下劈骑脸。
  - `godot/scripts/enemy_attack_choice.gd`：将 `count_other_attackers` 由全员混排上限升级为「地面近战槽（上限 2）+ 空中/远程封位槽（独立上限 1）」天地双槽统计，使地面压制怪出招时飞行/远程同伴可同步发起封位，同时严格保留 `ATTACK_STAGGER_WINDOW = 0.28s` 错峰起手防同帧叠伤。
  - `godot/scripts/enemy_effects.gd` & `godot/scripts/enemy_reactive_tactics.gd`：为第 6 章全部 `echo_*` 回响亚种在攻击释放瞬间原位生成 `0.45s` 预警延迟的苍白回响残影脉冲 `EchoAfterimagePulse`（地面椭圆波纹/空中同心环预警遵循 `combat_visual_policy` 的 `WARNING_Z` / `DANGER_Z` 层级与 UI 暂停冻结，受击中断、死亡或驻留卸载时自动清理）。
- **门禁验证与实机回归**：
  - 新增 `godot/scripts/reactive_enemies_anti_air_validation.gd` 与 `.github/contracts/r7-reactive-enemies.yml`，在本地 Godot 4.6.1 `--headless` 与 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose` 双模式下零泄漏通过 `382` 项专项断言，并通过 `enemy_ai_behavior`、`enemy_tactical_roles`、`enemy_encounter_roles`、`minor_enemy_skill_art`、`enemy_attack_motion`、`enemy_combat_continuity`、`world_enemy_residency`、`all_chapters_demo`、`npm run test:campaign`、`contracts.py lint`、`test_contracts.py` 与 `build_ledger.py --validate`。
