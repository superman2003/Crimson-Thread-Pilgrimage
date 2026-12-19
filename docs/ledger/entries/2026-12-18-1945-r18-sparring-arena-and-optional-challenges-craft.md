## 2026-12-18：雕像厅三档陪练台建筑纹章与六区可选试炼钟碑／边界旗标／胜印工艺升级（R18-5）

- **雕像厅三档陪练场工艺与六章建筑纹章（`godot/scripts/sparring_arena.gd`）**：
  - 完整保留 `ORIGIN`、玩家与敌怪出生位、静态地板与边界墙碰撞体、高台与下劈钟坐标、轮次预告与到达保护计时、`story_flags` 三档印章落盘契约以及零新增外部 `preload` 的隔离运行兼容；清除文档注释中的旧外部术语并全面移除 GLES3 抗锯齿线框参数。
  - 在 `_draw()` 与 `SparringPogoNode` 中升级 100% 原创《绯线巡礼》铜钟绯线祭坛建筑舞台：黑曜与锻青铜圆台地板镶嵌与中央罗盘钟纹玫瑰、后排石雕栏杆、东西主边界石柱、匹配六个所属章节（`moss` / `copper` / `salt` / `fiber` / `obsidian` / `crown`）的立柱细节与双侧纹章挂旗、逐档递进的三档试炼火盆与穹顶徽饰（青铜 → 霜银盐 → 鎏金绯红）、高台石饰托座、轮次预告召阵双环，以及遵循 `flash_enabled` 减闪开关与零稳态重绘纪律。
- **六区可选试炼石碑、边界标准旗与蜡金胜印（`godot/scripts/optional_challenges.gd`）**：
  - 完整保留各区可选试炼、追踪狩猎与动态悬赏（易碎信物速递／跨房大狩猎）的全部玩法规则、碰撞体、锁门推入、击退宽限、防刷奖与持久化契约，并全面移除抗锯齿线框参数。
  - 升级 `EchoTrialBellVisual` 为六区配色的锻铜石雕试炼碑与双侧小火盆底座，顶饰镶嵌五类原创试炼浮雕纹（`combat_wave` / `aerial` / `no_heal` / `time_trial` / `precision`），战斗中实时呈现环形进度／宽限计时弧与条件完好／告警／失败视觉提示；新增 `ChallengeLockSealVisual` 绯丝封门印、`ChallengeBoundaryBannersVisual` 紧绷绯丝铜杆边界标准旗及 `ChallengeVictorySealBurst` 蜡金胜印爆裂，并同步润色 `HuntEmberTrackVisual`、`FragileCourierVesselVisual` 与 `GrandHuntCrimsonTrailVisual`。
  - 严格遵守 `DECORATIVE_MOTION.enabled`（静态稳态 0 重绘、带包围盒相机漫游可见性安全、且减少动效下瞬态胜印／失败提示仍正常计时消退并清理）与 `flash_enabled` 减闪门控。
- **专项校验与合同（`godot/scripts/r18_sparring_arena_challenges_validation.gd`、`.github/contracts/r18-sparring-arena-challenges.yml`）**：
  - 覆盖六章主题×三档陪练台绘制、轮次预告召阵环、下劈钟稳态、六区试炼碑×五类浮雕纹、进度／宽限／失败状态环、减少动效稳态 0 重绘与瞬态胜印消退、相机平移可见性、减闪门控及真实 World 试炼全流程；通过 Headless 与原生 OpenGL3 `--verbose` 零报错零泄漏校验，以及既有陪练、可选挑战、动态悬赏、减少动效与全部静态门禁。
