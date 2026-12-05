## 2026-12-05：最近合并 20 个 PR（#799–#837）问题审计与并行修复拆单规格（#728、#762）

基于 `origin/main`（`1ffe8322`）对最近合并的 20 个 PR（`#799`–`#837`）开展源码级交叉审计，新增 `docs/RECENT_20_PRS_REMEDIATION_PLAN.md` 供后续多 Agent 并行领单修复，不改动运行时生产代码：

1. **P0 主线实锤缺陷定位与修复规格**：逐行记录 `#836` `LEVEL_HOST.of()` 仅查直接父节点导致 `TreeCrownBranchFlex` 死代码及 3 处动画弹窗不冻结、三扇结局门 `z_index = 7` 不透明门体遮挡 `z_index = 0` 主角；`#827` 跨帧击杀 `stop_delta` 与 `FeelKit.hitstop()` 非叠加截止时间冲突被吞、`RecordingFeel` 假桩覆写屏蔽真缺陷及 `crosscut` 身后火花反向；`#824` 关联扫雷发现 `title_card.gd` 残留 5 处裸 `FileAccess.file_exists("res://scripts/....gd")`（在 `script_export_mode=2` 导出包失效风险）与 `seal_presentation.gd` 58 个 `.wav` 绕过 `AudioStreamSource`；`#837` 单段长位移防双倍扣血漏掉 16 招、漏入 `inherit_species_motion_policy` 继承列表以及小怪 `blink` 实墙扫掠后二次 `clampf` 穿墙隐患。
2. **P1/P2 架构与测试门禁收口清单**：涵盖 `#834` 近景遮挡淡出作用于背景层与 Ch4 单向枝台双套底沿叠画、`#832` Boss 6 二阶段缺一次性招牌开场与远距吞开场及 Boss 4 结阵出墙、`#820/#809/#819/#826` 碰撞层混用与逐怪贴运动开关反模式、`#833/#815` 第 5 章 `npc_obsidian_guide` 问路模板漏洗与试炼上方房间受击跳过击退宽限、`#830/#828` `compact_hud` 漏入配置方案白名单与通道源门牌冻结残亮、`room-camera-stability.yml` 漏监听 Ch3–Ch6 JSON 及 `#835/#831` 双材质接缝采样与章节材料短句补齐。
3. **文件互斥并行拆单**：将全部 22 项具体问题（`ISS-01`–`ISS-22`）按独占修改文件边界切分为 `WP-1` 至 `WP-6` 六个互不冲突的工作包，每项均给出精确文件行号、根因复现证明、代码修改方案与必补真实物理帧/图层回归断言。

本地验证：`python3 tools/build_ledger.py --validate`、`python3 tools/test_build_ledger.py`、`python3 tools/ci/contracts.py lint`、`python3 tools/ci/test_contracts.py` 全部通过。
