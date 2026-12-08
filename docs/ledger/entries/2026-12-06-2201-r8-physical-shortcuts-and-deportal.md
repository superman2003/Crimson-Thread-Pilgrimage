## 2026-12-06：真实物理捷径门闩与断绳吊桥、第 6 条跨区实体补给索廊及钟道铜铃站台网络（Wave C R8-1 / W00·W02·A01·V03）

- **真实物理捷径铁栅门与断绳落桥（`godot/scripts/physical_shortcut_gate.gd`、`godot/scripts/level_props.gd`、`godot/scripts/level_activation.gd`）**：
  - 新增 `PhysicalShortcutGate`（`AnimatableBody2D`），支持 `portcullis`（铸铁齿条啮合齿轮、配重铁锤锁链与 `0.45s` 升门缓动）与 `drop_bridge`（铰接铜木桥面、断绳回弹与 `0.45s` 落桥承载）两种实体门闩机构，并在 `level_props.gd:lever()`、`level_activation.gd:open_shortcut()` / `open_all_shortcuts()` 自动挂载与开闭同步。
  - 显式配置 `"gate_rect"` / `"gate_kind"` 的拉杆生成 `WORLD_SOLID_LAYER = 1` 真实碰撞门体/桥体（`portcullis` 开启前物理阻挡通行、开启后移除碰撞升起；`drop_bridge` 开启前竖起悬空、断绳后落平接通深渊地面）；既有六章拉杆在旁侧拱门挂载独立 `MECHANISM_LAYER` 实体门栓机构，配合机械咬合音效、受 `camera_shake` 约束的轻微镜头震颤（camera nudge）、`opened_shortcuts` 存档恢复及区域/世界地图 `⊣ → ⇆` 状态联动，且 100% 保持全部既有走图证书与无陷阱合同畅通。
- **第 6 条跨区物理贯通走廊与钟道铜铃站台（`godot/data/world_passages.json`、`godot/scripts/world_passage.gd`、`tools/validate_world_passages.py`）**：
  - 核查全图跨区端口坡度与跨度后，将坡度平缓可双向步行的黑曜营地↔铸雨渠连接口（`upgrade_obsidian_rain_return_a` ↔ `upgrade_obsidian_rain_return_b`，`obsidian_rain_supply_conduit`，坡度 `0.097 < 1.0`、跨度 `17211px`）升级注册进 `world_passages.json` 与 `STAGED_PASSAGES` 后台预构筑管线，并在抵达终点时原子提交远侧门闩 `world_shortcut_obsidian_rain_service`；同步更新 `world_passage_network_validation.gd`、`world_route_manifest_walk_helper.gd`、`godot_suite_success_markers.json` 及像素探针合同计数（`5 → 6` 条通道、`15 → 18` 探针）。
  - 在 `world_passage.gd` 中新增 `BellwayStationRig`（钟道铜铃站台），为非实体走廊类的跨区远距路线与升降索道/沉睡钟站点统一绘制双轨青铜钟架、悬吊铜铃拉绳、封锁止音栓与站台铭牌，并在发车交互时触发 `0.52s` 三重金色声波环、钟舌摆荡与钟鸣反馈；新增英文词条写入 `godot/data/ui_en_game.json`。
- **门禁验证**：
  - 新增 `godot/scripts/physical_shortcuts_deportal_validation.gd` 与 `.github/contracts/r8-physical-shortcuts.yml`，本地通过该专项验证及 `world_passage_network_validation.gd`、`world_route_walk_validation.gd`、`validate_passage_network_pixels.gd`、`chapter_route_regression_validation.gd`、`shrine_exit_routes_validation.gd`、`trap_free_world_validation.gd`、`six_region_route_redesign_validation.gd` 与全套 Python / CI 合同静态检查。
