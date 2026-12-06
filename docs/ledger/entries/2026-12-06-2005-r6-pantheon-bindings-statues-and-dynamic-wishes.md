## 2026-12-06：万神殿级首领连战（继承构筑 + 真战死判负 + 四大束缚词缀 + 中场钟龛）、三档首领雕像与动态心愿单实机玩法（Wave A / R6-5）

- **万神殿级首领连战（`godot/scripts/boss_rush.gd`）**：
  - **继承玩家真实构筑**：从 `World` 或 `options.build_state` 进入时，完整应用当前存档的契印（`crest_id`）、线技校习分支、战具携带量、被动铭饰与永久成长上限，并在连战关卡间延续生命、绯线与战具消耗；无存档夹具环境保持原有累积常驻能力回退，确保 `run_boss_rush_contract.py` 100% 兼容。
  - **真战死折戟结算**：监听主角战斗死亡（`hp <= 0` / `player_died`），立即终止本次连战并弹出折戟结算窗（记录止步关数与用时，支持一键重开连战或退回钟龛），消除此前 `boss_trial_mode` 无限原地满血复活的不死漏洞。
  - **四大束缚词缀与中场钟龛休整间**：支持勾选 `needle`（针锋束缚：针击与技能伤害锁 1）、`shell`（甲壳束缚：最大生命上限锁 3）、`silk`（绯线束缚：最大绯线上限锁 50）、`craft`（器物束缚：禁用全部战具与被动铭饰）；第 3 关击败后进入独立计时的 `MidRushShrineRoom` 中场钟龛回满生命、绯线与战具，通关后将单束缚与全束缚徽章（`pantheon_binding_*` / `pantheon_all_bindings`）持久化入 `story_flags`（不改动顶层存档结构）。
- **三档首领雕像挑战（`godot/scripts/sparring_arena.gd`、`godot/scripts/sparring_desk.gd`、`godot/data/sparring_bouts.json`）**：
  - 为全部 6 位守门首领复演新增 `attuned`（标准：原数值）、`ascended`（进阶：首领血量 `×1.35`、玩家受击承受双倍 2 血伤害，并挂载六区专属高台与 `pogo_bell` 下劈跳点布局）与 `radiant`（无瑕：首领血量 `×1.35`、受任何未格挡伤害一击必败）三档切换与 `SparringDesk` 万神殿束缚入口，胜利后将 `statue_seal_<bout>_<tier>` 持久化入 `story_flags`。
- **动态心愿单实机委托（`godot/scripts/optional_challenges.gd`、`godot/scripts/field_contracts.gd`、`godot/data/field_contracts.json`、`godot/scripts/wish_topics.gd`）**：
  - 在完整保留 12 份基础巡礼契约向后兼容的前提下，新增两类《丝之歌》式动态委托：`fragile_courier`（易碎信物速递：接单激活 `courier_active` 与随身晶瓶提示，途中受击扣血或启用跨区 `shrine_return` 快速传送即震碎信物需重接，无伤徒步抵达目标房发放赏金并解锁巡礼印结算）与 `grand_hunt`（跨房负伤大狩猎：遭遇房精英生命跌至 `<= 50%` 触发阶段撤离并留下指向巢穴的地面绯红血丝踪迹，追入巢穴讨伐二阶段狂暴形态）。
- **合同门禁与实机回归**：
  - 新增 `godot/scripts/pantheon_and_dynamic_wishes_validation.gd` 与 `.github/contracts/r6-pantheon-and-wishes.yml`，并通过 `run_boss_rush_contract.py`、`run_practice_review_contract.py`、`run_field_contract_browser_contract.py`、`run_known_wish_contract.py`、`run_expedition_draft_contract.py`、`run_expedition_defer_contract.py` 全部沙盒合同及 `world_boss_rush_cache`、`sparring_tool_acceptance`、`sparring_hall`、`field_contracts`、`optional_challenges`、`achievements`、`save_product`、`world_save_candidate` 实机门禁与 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`。
