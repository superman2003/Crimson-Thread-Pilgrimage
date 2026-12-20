## 2026-12-20：首批 12 张 P0 世界机关手绘图集（A-001–A-012）正式接入洞穴升降机、六章下劈悬铃与物理捷径门禁（WP-R20-1）

- **专用缓存图集挂载模块（`godot/scripts/world_mechanism_art.gd`）**：
  - 完整登记 `art_requests/missing_art_v1/manifest.json` 中 `A-001`–`A-012` 共 12 张 P0 图集（34 枚切片）的精确 `size`/`grid`/`cell`/`content`/`pivot`/`labels` 规格，提供统一命中/未命中缓存（`tree_exiting` 自动释放零资源残留）、基于 `pivot` 的精确目标矩形映射与隔离沙箱无 LFS 时的安全静默降级，不触碰 `hand_drawn_assets.gd` 或 `world_structural_ink_art.gd`。
- **洞穴升降机六章轿厢、滑轮配重与悬灯（`godot/scripts/cave_lift.gd`）**：
  - 正式挂载 `A-001`（`cave_lift_cab_biomes.png` 6×1 六章轿厢，精确对齐 `132×22` 物理踏板与零新增碰撞体）、`A-002`（`cave_lift_pulley_counterweight.png` 2×1 顶冠滑轮组与铸铁配重块，保留 `pulley_wheel_angle` 旋转与 `top_y + bottom_y - cab_y` 反向配重联动）以及 `A-003`（`cave_lift_lantern.png` 2×1 灭/亮两态阻尼摆动悬灯，完整保留 `DECORATIVE_MOTION` 冻结归零与 0.22s 靠站锁闪）。
  - 贴图缺失时自动回退既有程序化与 `world_structural_ink_art.gd` 绘层，保留全部 `INK_ART` 诊断记录与升降笼呼叫/运行契约，全文件零 `antialiased = true`。
- **六章下劈悬铃三态图集（`godot/scripts/pogo_bell.gd`）**：
  - 正式挂载 `A-004`–`A-009`（`pogo_ch01_bell_clapper.png`～`pogo_ch06_crown_chime.png`，各 3×1 `idle`/`strike`/`settle` 帧，按顶中锚点 `[64, 16]` 居中对齐 `56×56` 无碰撞受击区），完整保留下劈弹跳判定、`PogoBellContainer`、0.65s 谐振摆荡与双层声波环、低闪限幅、`DECORATIVE_MOTION` 冻结及无贴图安全回退，全文件零 `antialiased = true`。
- **物理捷径闸门、放桥与棘轮门拱（`godot/scripts/physical_shortcut_gate.gd`）**：
  - 正式挂载 `A-010`（`shortcut_portcullis.png` 2×1 `closed`/`raised` 显式铁栅门与 0.45s 升栅动画）、`A-011`（`shortcut_drop_bridge.png` 2×1 `raised`/`lowered` 显式放桥及双铰链侧 0.45s 翻落动画）与 `A-012`（`shortcut_ratchet_arch.png` 2×1 `locked`/`released` 旧拉杆旁棘轮配重门拱），100% 保留 `WORLD_SOLID_LAYER = 1` / `MECHANISM_LAYER = 512`、双子节点结构、视口裁剪回视野自动重绘、`DECORATIVE_MOTION` 冻结及 `< 45` 绘制原语预算。
- **专项验收与 CI 合同（`godot/scripts/r20_mechanisms_pogo_shortcuts_art_validation.gd`、`.github/contracts/r20-mechanisms-pogo-shortcuts-art.yml`）**：
  - 覆盖 12 张图集 34 切片非空像素采样与状态差异校验、缓存单次加载校验、六章升降机/悬铃/三类捷径门态切换与强制降级回退、减动效/低闪/视口重绘/物理碰撞与零泄漏校验；本地通过 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`audit_particle_budget.py` 及 `r20`/`r12`/`r13`/`lift_service`/`cave_exploration`/`decorative_motion` 全部回归。
