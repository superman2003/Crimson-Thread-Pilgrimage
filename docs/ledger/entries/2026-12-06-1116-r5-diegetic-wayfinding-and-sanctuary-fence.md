## 2026-12-06：全游悬浮路牌视觉降噪、黑曜铸铜地碑与敌怪运行时圣所巡逻结界（WP-R5-2 / U01 / A01 / E01）

- **跨区路牌与近距交互提示去噪重铸（`godot/scripts/world_wayfinding.gd` & `godot/scripts/scene_history_prop.gd`）**：
  - 完整保留 `DISTANT_SIGN_ALPHA == 0.63`、`compact_hud` 远距/近距 `self_modulate.a` 契约、`INTERACTION_REACH == 150.0` 及 `nearby` 路由选择语义，所有 `draw_string` 颜色严格引用命名调色板常量。
  - 对 `physical_sign`（跨区石碑/壁挂牌/灯牌）：移除 `-266px` 通天悬空长链、荧光绿底半透明大框与下坠 `+39px` 挂锁，将 `_sign_center()` 下沉至贴地基座与短壁托高度（`stone = -28`、`wall = -36`、`lantern = -44`，配 `16px` 精短铸铁托架），牌面收敛为斜切八角黑曜石底 + 旧古铜细镶边微雕地碑，门锁/能力微章内嵌于碑体右上斜角；实机远距（`>135px`）温润哑光收敛、走近（`<115px`）平滑提亮，无 `player` 的单测夹具维持满亮度。
  - 对非实体门牌交互物（钟龛/NPC/拉杆/试炼钟/证物/结局门）：近距不再绘制半空 `_housing` 背景灯箱，统一由唯一选中的 `Caption` 在 `y = -66` 呈现单行暗丝绒古铜细线胶囊签条（内嵌微雕语义纹章与距离渐显曲线）。
  - 证物交互去重：当父节点为带 `InspectionCaption` 的 `HistoryProp` 时，`Wayfinding/Caption` 自动避让不叠画第二块文本框；同步将 `scene_history_prop.gd` 的 `InspectionCaption` 精修为同款黑曜古铜胶囊细签并收敛对焦角标，保持选中时 `inspection_caption.visible == true` 与子节点索引契约。
- **能力封门提示半径收紧与单屏互斥（`godot/scripts/ability_gate_sign.gd`）**：
  - 将 `NEAR` 由 `180.0` 收紧至 `112.0`（保留 `85.4px / 98.5px` 近距触发契约），远距态由大号亮色圆牌改为嵌于门石的低调暗古铜封印浮雕（`r = 11, alpha = 0.42`）。
  - 新增近距互斥 `is_caption_suppressed()`：当 `host.interaction_target() != null` 时仅微亮门石铜印而不弹出文字胶囊，确保任意时刻同屏绝不出现双提示框互叠。
- **敌怪运行时圣所与 NPC 巡逻结界（`godot/scripts/enemy_placement.gd`）**：
  - 新增 `collect_sanctuary_anchors()` 与 `clip_patrol_bounds_to_sanctuary()`（自动兼容 `world_narrative` 迁徙态 NPC 当前区域坐标，排除首领、试炼敌与工房练习靶，保持离线 T03 搜索预筛等价检验不变）：扫描同层（`|dy| < 110px`）的 `save_points` 与 `npcs`，将地面与飞行敌怪（含 `±100px` 飞行外扩补偿）的平台巡逻区间裁剪在钟龛 `260px` 与 NPC `220px` 结界之外，并对回退落点施加结界避让权重；单测小夹具近距出生点自动安全降级不反转区间、不偏移手填出生坐标。
- **回归验证增补（`godot/scripts/interaction_targeting_validation.gd`）**：
  - 增补贴地黑曜铸铜地碑锚点高度、`HistoryProp` 单签条避让、`AbilityGateSign` `112px` 半径与活跃交互目标互斥、以及地面/飞行敌怪 `260px/220px` 圣所巡逻结界与近距小夹具不反转回归断言。
