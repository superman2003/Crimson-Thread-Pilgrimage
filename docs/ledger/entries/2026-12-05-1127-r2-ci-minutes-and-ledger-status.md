## 2026-12-05：Beehave 发行态去调试指标、CI 耗时表 100% 补齐、失效脚本清理与总账状态行刷新（T03 / V02 / CI 卫生）

- **Beehave 发行构建停用调试指标收集（BL-06）**：
  - `godot/addons/beehave/metrics/beehave_global_metrics.gd`：在 `_enter_tree()`、`_exit_tree()`、`register_tree()`、`unregister_tree()` 守卫 `not OS.is_debug_build()`，发行构建不再向 `Performance` 注册自定义监控器或维护树注册列表。
  - `godot/addons/beehave/nodes/beehave_tree.gd`：在非调试/发行构建（`not OS.is_debug_build()`）下跳过 `SceneTree` `node_added`/`node_removed` 调试钩子、`Performance` 耗时监控、`BeehaveGlobalMetrics` / `BeehaveGlobalDebugger` 注册及 `tick()` 内 `Time.get_ticks_usec()` 与 `blackboard` 调试字段写入；同时将 `_get_global_metrics()` 与 `_get_global_debugger()` 改为 `get_node_or_null` 判空兼容（并保证 `boss_behavior_tree.gd` 退树反注册零空引用）；调试/编辑器/headless 测试态行为完全保留。
- **CI 合同耗时表 100% 覆盖（BL-08）**：
  - 在 `tools/ci/contract_minutes.json` 补齐 `.github/contracts/*.yml` 全部 77 份缺失合同的预估分钟数（参考同类合同已测基准：`reliability-*` 1.0、`upgrade-g-*` 2.9、`fieldwork-i-*` / `advanced-j-*` 3.2、`upgrade-e*` 3.7、`ability-ledges` 10.5、`creature-redraw` 12.0、`player-tool-art` 12.5、`w02-six-region-routes` 14.5 等），总条目 112 → 189（完整覆盖全部 180 份合同并保留 9 份既有 workflow 基准）。
- **清理失效工具脚本与孤儿校验脚本（BL-08）**：
  - 核实全仓零存活引用且实际运行均已失败后，删除 3 份损坏历史工具：`tools/validate_demo_geometry.py`（检查已删平台 `starter_step`）、`tools/validate_itch_enemy_assets.py`（检查已退役 GothicVania 敌人贴图）、`tools/validate_open_asset_policy.py`（检查已删 `const NPC_SPRITES` 段）。
  - 逐一实跑与引用核查 4 份候选孤儿校验脚本后，退役删除 3 份零引用失效/冗余脚本：`godot/scripts/art_direction_validation.gd` 与 `godot/scripts/map_readability_validation.gd`（引用已删 `start_ground` 与旧地图 `ColorRect` 节点，已被 `character_motion_v8` / `world_map` 等现役套件取代）、`godot/scripts/hidden_observation_validation.gd`（其全部检查已完整包含在现役 CI 套件 `hidden_routes_validation.gd` 中）；保留 `godot/scripts/hidden_clue_notes_validation.gd`（被 `godot/scripts/hidden_routes_validation.gd:57` 直接 `preload` 调用，非孤儿）。
- **刷新滞后总账状态行（BL-08）**：
  - 按 `docs/ledger/README.md` 规范刷新 17 份滞后于 `origin/main`（2026-11-26～2026-12-05）的 `docs/ledger/status/*.md`（`V02` 移除过时的“7 段已合并片段登记为待复看例外”并同步 `#709` `LEGACY_ACCENT_SOURCES = {}` 清零事实；同步更新 `A02`、`B03`、`B04`、`C01`、`N05`、`S02`、`S03`、`T02`、`T03`、`T05`、`U03`、`U05`、`U06`、`V01`、`V03`、`W00`），如实保留所有纯真人实机（`T04`）、真机长跑（`W00` 阶段 7）、三端签名公证（`T05`）与纯手绘原画未完项，未触碰 `docs/UPGRADE_TASK_LEDGER.md`。
- **本地验证（Godot 4.6.1 隔离工作树）**：
  - `boss_behavior`：`BOSS_BEHAVIOR checks=1032 failures=0`（0 engine errors）；
  - `tools/check_beehave_cold_import.py`：`BEEHAVE_COLD_IMPORT checks=4 failures=0`；
  - `tools/run_boss_rush_contract.py`：`BOSS_RUSH checks=29 failures=0`；Beehave `custom_monitor` 生命周期探针通过；
  - `tools/ci/contracts.py lint`（`contracts=180 workflows=13 errors=0`）、`tools/ci/test_contracts.py`（18 tests OK）、`tools/build_ledger.py --validate`（`LEDGER_FILES_OK`）、`tools/test_build_ledger.py`（OK）、`tools/audit_ui_translations.py`（`entries=12199 problems=0`）、`tools/audit_export_contents.py`（`presets=3 reachable=521 errors=0`）、`tools/test_regression_runner.py`（39 tests OK）、`npm run test:campaign`（22 项全通过）、`npm run test:ci`、`npm run test:export` 全部 0 失败。
