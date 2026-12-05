## 2026-12-05：修复世界宿主祖先链查找、树冠枝台按台独立弯曲与三扇结局门层级遮挡（#728 ISS-01 / ISS-02）

针对 `#836` 引入的世界宿主查找边界与第六章结局门渲染层级缺陷完成根治与回归补齐：

1. **世界宿主祖先链查找（`godot/scripts/level_host.gd`，`ISS-01`）**：
   - `LEVEL_HOST.of(node)` 改为沿祖先链（`node.get_parent()` 逐级向上）查找首个携带 `LEVEL_HOST.META`（`&"level_host"`）的容器节点并返回其宿主引用；未命中时回退返回 `node.get_parent()`（同时守卫 `node == null`），完整兼容单测中直接挂在普通桩节点下的旧用例。
   - 一次修复挂在 `ChapterTerrain` 下的 `TreeCrownBranchFlex`、挂在 `Area2D` 下的 `EndingGateCraft` 与挂在 `FlatMapArt` 下的 `FoundryWheelAxleRef` 无法穿透至 `region_root` 宿主导致弹窗/切区/死亡不冻结与读不到 `player` 的系统性缺陷。
2. **断弦温室树冠枝台独立局部挂载（`godot/scripts/greenhouse_rootrun_art.gd`，`ISS-01`）**：
   - 拆除原把跨度 `y = 948..1494`（高 546px）的 6 块枝台塞入单一锚点的 `TreeCrownBranchFlex`，改为对 `crown_up_a..f` 各自挂载独立 `TreeCrownBranchFlex_<id>` 实例（以单块平台中心为局部坐标原点），彻底消除顶/底枝台被 `DecorativeMotion`（`MARGIN = 260`）误判离屏冻结的问题。
   - 使用 `clock.elapsed` 差值驱动平滑弯曲与叶尖下垂（保持帧率无关、零碰撞体变更，严格遵守减弱动态与弹窗/切区/死亡冻结）。
3. **第六章三扇结局门层级下调与真实绘制收敛（`godot/scripts/ending_gates.gd`，`ISS-02`）**：
   - 核查王座厅背景层（`CrownRunbackLandmarks = -82`、`Landmark_silent_throne = -84`）与主角最低肢体层（静止交互态 `AnimatedSprite2D = 0`、`ThreadDollRunPresentation` 远侧跑动腿 `z = -10`），将四层门体视觉节点统一下调至 `[-14, -11]`（`EndingGateSprite = -14`、`EndingGateCraft = -13`、`EndingGateGlow = -12`、`EndingGateCrest = -11`），保留 `Wayfinding` 交互提示于 `z = 20`，确保角色静止交互与跑动经过门前时全身均在门体前方。
   - 删除 `_draw()` 从未读取过的假字段 `emblem_segments`；将 `ending_b` / `ending_c` 的 `_draw()` 收敛为直接消费 `silhouette_polygon` 与 `crown_points` 绘制，并清理 `ending_a` 钟体下被遮挡的冗余门缝/描边与 `ending_b` 断翼顶缘重复描边。
4. **回归验证（Godot 4.6.1 真实引擎实测，0 失败、0 引擎报错）**：
   - `ending_doors_beat`（`ending_doors_beat_validation.gd`）：新增全局有效 `z_index` 层级断言（严格小于 `0` 与 `-10` 且高于 `-82`）、无 `emblem_segments` 断言、真实几何轮廓差异及 `active_overlay = "map"` / 减弱动态冻结断言——**87/87 PASS**。
   - `greenhouse_experience`（`greenhouse_experience_validation.gd`）：新增真实 `Player` 物理帧踩上 `crown_up_a` 与 546px 上方 `crown_up_f` 产生非零弯曲、以及 `active_overlay = "map"` 冻结 `TreeCrownBranchFlex` 与 `FoundryWheelAxleRef` 的实机回归——**202/202 PASS**。
   - `decorative_motion`（`decorative_motion_validation.gd`）：新增多层嵌套 `region_root` 冻结与三处生产装饰节点冻结断言；隔离合同 `tools/run_decorative_motion_contract.py` **51/51 PASS**，全工程直接运行 **59/59 PASS**。
   - 关联回归：`ending_aftermath` **39/39 PASS**、`world_host` **539/539 PASS**；台账与 CI 卫生 `build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py` 全绿。
