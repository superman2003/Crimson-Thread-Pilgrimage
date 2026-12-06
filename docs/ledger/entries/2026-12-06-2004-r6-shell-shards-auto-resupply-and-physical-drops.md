## 2026-12-06：通用甲壳碎屑弹药池、钟龛自动补满战具、首领级进攻战具与方向键直发及物理掉落封蜡经济（WP-R6-4 / E02·C03·G01）

- **通用甲壳碎屑池（`shell_shards`）+ 坐钟龛自动补满已装备战具 + 末章跨区材料兑换**：
  - `godot/scripts/level_encounters.gd`、`godot/scripts/level_catalogue.gd`：全 6 章常规敌（`+4`）与精英敌（`+10`）击败时稳定产出通用甲壳碎屑 `inventory_counts["shell_shards"]`（上限 `400`，完全复用顶层存档 `inventory_counts` 白名单并与 `inventory_materials` 同步，零顶层未知键）。
  - `godot/scripts/build_system.gd`、`godot/scripts/build_transactions.gd`、`godot/scripts/level_activation.gd`：在 `activate_save_point()` 安坐钟龛时，若持有甲壳碎屑且已装备战具存在缺口，自动按每发 `3` 枚 `shell_shards` 零松脂补给已装备战具并给出补给提示（存档写入失败严格回滚；既有手动付费 `quote_resupply` / `resupply_tools` 原样保留，100% 兼容既有补给预算与收据合同）。
  - `godot/data/material_exchange.json`、`tools/audit_material_exchange.py`、`tools/test_material_exchange.py`：在保留原有 12 条邻区环路顺序基础上，新增第 5/6 区向中前期的 6 条跨区材料兑换通道（共 18 条，严格满足单次净减材料与碎钱的无套利约束）。
- **首领级进攻战具（`tri_pin` / `spike_sphere`）+ 上下方向键直发槽位 + 交战热路径异步脏存档**：
  - `godot/data/build_catalog.json`、`godot/scripts/player_tool_effect.gd`、`godot/scripts/build_persistence.gd`：新增 `tri_pin`（**三连飞针**，扇形瞬发 3 枚高速穿刺钢针，远距/对空全额首领伤害）与 `spike_sphere`（**棘刺悬球**，投出后半空悬停 `3.5s`，敌人或首领触碰引爆三段全额穿刺伤害），并为旧构筑快照兼容回填 `0` 初始库存。
  - `godot/scripts/level_build.gd`、`godot/scripts/level_world_start.gd`、`godot/scripts/level_overlays.gd`、`godot/scripts/level_ground.gd`：支持 `aim_up + tool_cast` 直发战具槽 `0`、`aim_down + tool_cast` 直发战具槽 `1`（无上下输入保持 `active_tool_slot`）；当房间内存在活跃交战敌人且不在钟龛旁时，`use_tool` 仅标记 `build_tool_save_dirty` 消除按键瞬间同步磁盘 I/O 卡顿，并在安坐钟龛、切房、力竭倒下、跨区与打开构筑/行囊/设置面板时统一落盘。
- **战场物理弹跳珠屑对象池（`physical_drop_pickup.gd`）+ `pilgrim_braid` 磁吸 + 封蜡松脂串（`120 -> 100` 防掉落）**：
  - `godot/scripts/physical_drop_pickup.gd`、`godot/scripts/level_rooms.gd`：构建 16 槽位场景内对象池物理掉落（受 `combat_visual_policy` 层级与次级特效负载约束），带抛物线弹跳、地面摩擦与金属叮当音效；佩戴 `pilgrim_braid`（巡礼辫结）触发 `340px` 大范围加速磁吸飞向主角，切房/安坐/超时自动吸纳结清，保底收益即时入账确保无头回归零丢钱。
  - `godot/scripts/material_exchange.gd`、`godot/scripts/material_exchange_desk.gd`、`godot/scripts/field_transaction.gd`：在钟龛兑换台与工坊工匠旁支持将 `120` 枚散装碎钱封存为死亡绝不掉落的 `sealed_resin_strand`（随时可拆封返还 `100` 枚碎钱，接入 `field_transaction` 原子提交与收支回执）。
- **验证与合同门禁**：
  - 新增 `godot/scripts/shards_economy_validation.gd` 与 `.github/contracts/r6-shards-tools-economy.yml`，本地通过全部交易/补给/收据/存档备份沙盒合同、Godot 4.6.1 回归套件及 CI 合同与台账静态校验。
