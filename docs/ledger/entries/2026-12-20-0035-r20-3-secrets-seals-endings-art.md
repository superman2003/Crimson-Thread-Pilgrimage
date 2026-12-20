## 2026-12-20：接入 23 张 P0 暗墙、隐藏线索、八能力封印石碑与三结局命运门手绘图集（WP-R20-3）

- **独立手绘图集缓存与切片模块（`godot/scripts/world_secret_seal_art.gd`）**：
  - 按 `art_requests/missing_art_v1/manifest.json` 精确坐标统一登记并缓存 `A-026`–`A-048` 共 23 张手绘图集（52 个 `content` 切片），不改动 `hand_drawn_assets.gd` 或其他工作包脚本。
  - 加载前先校验 8 字节 PNG 文件头，在隔离合同无 LFS 水合或贴图缺失时零报错自动返回空切片并安全回退原有程序化绘制；同时在首次缓存贴图时挂接 `SceneTree.root.tree_exiting` 自动清理静态缓存，确保零资源与实例泄漏。
- **六章四损态可破坏暗墙（`godot/scripts/breakable_secret_wall.gd`）**：
  - 接入 `A-026`–`A-031`（`moss_stone` / `rusted_iron` / `bookshelf_seam` / `gnarled_bark` / `obsidian_brick` / `crown_filigree`）4×1 四档损态图集（`intact` / `cracked` / `broken` / `cleared`），完整支持 `wall_seam` 与 90° 贴合 `floor_seam` 双朝向，并保留微妙缝隙气流与击裂渗光叠加反馈。
  - 100% 保留 `collision_layer = 0` 非阻塞 `Area2D`、`story_flags` 持久化、受击震动与飞屑、`ForegroundVeil` 前景幕帘联动，以及未破 / 减动效 / 已破离屏三条路径的视口裁剪回视野自动重绘与 `< 45` 图元预算。
- **六章隐藏路线暗缝线索（`godot/scripts/hidden_route_clue.gd`）**：
  - 接入 `A-032`–`A-037` 六章暗缝手绘贴片，完整保留零剧透光环（`has_spoiler_glow_rings() == false`、`max_glow_radius() == 0.0`）、`found` 后停更与消退、`<= 14px` 2 枚确定性缝隙微尘、`DECORATIVE_MOTION` 冻结、`upgrade-e07` 变异锚点及全部公开诊断接口。
- **八项永久能力封印石碑（`godot/scripts/ability_gate_sign.gd`）**：
  - 接入 `A-038`–`A-045` 八能力 2×1 封印/解锁双态手绘石碑（含 `double_thread_jump` → `seal_gate_double_jump.png` 映射），严格保留 `NEAR = 112.0`、单提示互斥（`is_caption_suppressed()`）、`_shimmer_clock` 与 `DECORATIVE_MOTION` 冻结、`glyph_geometry` 几何接口与全部能力门行为，并全面清除 `antialiased = true`。
- **无声王冠三大终局命运门（`godot/scripts/ending_gates.gd`）**：
  - 接入 `A-046`–`A-048`（重鸣 / 断冠 / 改写）2×1 封印/共鸣双态手绘巨门，随条件就绪与结局提交实时切换 `inactive`/`ready` 画面；完整保留 4 层深度顺序（`GATE_SPRITE_Z < GATE_CRAFT_Z < GATE_GLOW_Z < GATE_CREST_Z < -10`）、`EndingGateSprite` 既有原始拱门底座契约、零子节点 `EndingGateCraft`、`elapsed` 全冻结契约、门拒取消音与结局提交/回访逻辑，并全面清除 `antialiased = true`。
- **专项验证与 CI 合同（`godot/scripts/r20_secrets_seals_endings_art_validation.gd`、`.github/contracts/r20-secrets-seals-endings-art.yml`）**：
  - 新增 R20-3 专项验证脚本覆盖全部 23 张图集与 52 个非空且像素互异切片、四系统手绘与无贴图回退双路径、三路径视口裁剪、零 `antialiased = true`、零粒子节点及零泄漏检查；本地已通过 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`audit_particle_budget.py` 及 Headless 全套 R20-3 / R12 / R13 / R15 与既有专项回归。
