## 2026-12-05：镜头防脱钩、六区门口/升降笼覆盖、9 场可选试炼全回归与动态按键/正典译文收口（WT-02 / BL-05 / UI-05 / UI-06 / BL-04）

围绕二期探索镜头连续性、可选挑战原房回归与章节动态提示/译文收口完成以下改动（不触碰任何碰撞地形尺寸、敌人数值、构筑目录或主工作区）：

1. **[P0 · `WT-02`] 镜头防脱钩与六区门口/升降笼 `visit_rects` 补全**：
   - `godot/scripts/room_camera.gd`：① 连续移动（`delta > 0`）离开 `current` 超过 `EDGE_MARGIN` 且 `candidate` 为空（短走廊/门口/井道缝隙）时，保留最近一次有效 `display_bounds` 并维持 `exploration_room` 锁，避免瞬间脱钩释放到全区 `region_bounds` 及进下房硬切；② 瞬移/重生即时更新（`delta <= 0`）先清空 `current`/`display_bounds` 再按落点匹配房间，避免落在邻房 24px 边缘误沿用旧房锁。
   - `godot/data/demo_ch01..06_*.json`：在不改动 `layout_rect` 与 `visit_rects[0]` 的前提下，为全部六区直连门口缝隙（含全六区 Boss 门前通道 `pre_boss_shrine↔rust_crown_hall`、`forge_shrine↔smith_arena`、`dome_approach↔fracture_dome`、`mirror_approach↔mirror_pool`、`throne_approach↔silent_throne` 等）与六区升降笼井道追加零重叠的桥接 `visit_rects`（共 43 段）。
   - `godot/scripts/room_camera_doorway_validation.gd`：新增短缝锁保留、瞬移边缘落点重置与全六区直连门口/升降笼连续覆盖零脱钩断言；同步 `tools/godot_suite_success_markers.json` 与 `tools/test_regression_runner.py` 至 `checks=265`。
2. **[P1 · `BL-05`] 9 场可选试炼宽限对齐与剩余 4 场原房端到端回归**：
   - `godot/data/demo_ch01..06_*.json`：全部 9 场 `optional_challenges` 统一对齐 `spawn_contact_grace_seconds: 0.2` 与受击防误退参数（`knockback_return_seconds: 0.55`、`knockback_drift_return: true`）。
   - `godot/scripts/optional_challenges_validation.gd`：为 `ch01_crown_nook_trial`、`ch02_counterweight_trial`、`ch05_war_graves_trial`、`ch05_ash_banner_hunt` 补齐原房实跑断言（真实余响钟敲响启动、原房 AI 怪/猎物出招、非致命受击不误退、首清发奖、重载存档不复刷），并补齐全部 9 场出生接触宽限实测、消除冗余同区重载以确保稳定低于 180s CI 预算；同步更新 `docs/report/20261130_enemy_combat_tempo_backlog.md`。
3. **[P1 · `UI-05` / `UI-06` / `BL-04`] 动态冲刺按键、残余模板清理与正典称谓/故事译文收口**：
   - `godot/scripts/authored_control_hints.gd` 补齐 `dash`（默认 `Shift`，兼容 `按 Shift` 与 `Shift 冲刺`）与 `thread_dash` 门控指令；`godot/scripts/level_dialogue.gd` 对全部对话统一走 `authored_control_hints.render()`。
   - `godot/data/world_routes.json` 6 处 `"Shift 冲刺拨开计时栅闩。"` 改为 `"{key:dash} 冲刺拨开计时栅闩。"`；`godot/data/demo_ch05_obsidian_pilgrim_road.json` 清除 `npc_obsidian_guide` 残余升降笼模板、`collectibles[3].note` 改为 `{key:interact}` 并统一两处 `逃旗者` → `逃旗手`；`demo_ch01` / `demo_ch02` 6 处 `盐白档案馆` 统一为 `盐白书库` 并为 CH02 `wish_board_landing` 补齐旧愿板潮损说明。
   - `godot/data/ui_en_story.json` 补齐全部新增/变更中文词条的精准英译（严格对齐 `{key:dash}` / `{key:interact}`），修正 2 处 `"book storage"` → `"Saltwhite Library"`、`"Shard change"` → `"Coins change"` 及 6 处 `钟龛` 残余 `niche` 译文，零跨文件重复键。
   - 在 `godot/scripts/input_prompt_validation.gd` 与 `godot/scripts/story_guidance_validation.gd` 补充动态冲刺改键、旧格式对话渲染、CH05 导览清理与正典称谓回归断言。

本地验证（Godot 4.6.1 Headless + Python + npm 工具链，全部 0 失败 / 0 引擎错误）：`room_camera_stability`（265/0，`--player`）、`camera_focus`（86/0）、`six_region_route_redesign`（6 区 1288/0）、`optional_challenges`（541/0）、`challenge_claim`（24/0）、`story_guidance`（PASS）、`input_prompt`（58/0）、`tests/verify_world_narrative`（29/0）、`tests/verify_narrative_ui`（0 失败）、`world_map`（738/0）、`survey_map_knowledge`（200/0）、`first_court_experience`（485/0）、`rain_foundry_experience`（366/0）、`salt_archive_experience`（185/0）、`greenhouse_experience`（184/0）、`obsidian_experience`（209/0）、`silent_crown_experience`（429/0）、`ch06_workshop_experience`（28/0）、`room_ambience_world`（104/0）；`audit_ui_translations.py`（12211/0）与 `--self-test`、`validate_world_narrative.py`、`test_regression_runner.py`（39 OK）、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`（180/0）、`test_contracts.py`（18 OK）、`npm test` 与 `npm run test:campaign` 全绿。
