## 2026-12-16：雕像殿堂三档祭坛与万神殿束缚／中场钟龛剧场（WP-R13-1）

- 新增可复用哥特／神居仪式控件 `godot/scripts/pantheon_hall_chrome.gd`（`StatueAltarShowcase`、`PantheonBindingPlaque`、`MidRushSanctuaryBackdrop`），严格采用顶层 `PAL_*` 命名色板与 `ui_type_scale.gd` 字号标尺，零粒子节点、零 `antialiased = true` 批绘（单控件图元 `< 70`），并遵循 `decorative_motion.gd` 动效开关。
- `godot/scripts/sparring_desk.gd` 嵌入紧凑版 `StatueAltarShowcase`：左侧按章主题绘制锻石青铜雕像底座与首领冠冕／区域轮战双枪徽，中央展示三档神居印章徽章（标准青铜、进阶双环白银、无瑕炽金冠冕与光芒）并随 `story_flags` 真实印章与当前 `selected_tier` 联动高亮，右侧镌刻基于 `history` 最快通关记录的计时怀表徽记；完整保留 `SparringDesk`、`SparringButton`、`StatueTierSelector`、`PantheonButton` 与 `1280×720` / `960×600` 视口适配。
- `godot/scripts/boss_rush.gd` 在万神殿备战弹窗挂载 `PantheonBindingPlaque`（实时联动四枚铁金锁链束缚徽记 `needle`/`shell`/`silk`/`craft` 的勾选辉光、持久化通关印记与全束缚金冕中徽），并在 `MidRushShrineRoom` 及连战顶部阶段栏集成 `MidRushSanctuaryBackdrop`（悬吊青铜圣钟与哥特尖拱剪影、暖烛光晕、可冻结的浮金尘埃、三破金门—中场钟龛—三待铁门六门进度链），保留 `ContinueRushButton` 焦点及全部原有流程与 `story_flags` 契约。
- 新增 `godot/scripts/r13_pantheon_hall_craft_validation.gd` 与合同 `.github/contracts/r13-pantheon-hall-craft.yml`，并通过全部 Python UI／合同／台账／粒子／体积检查以及 Godot Headless、Native OpenGL3（`--verbose` 零错误零泄漏）与 `sparring_hall` / `boss_rush` / `pantheon_and_dynamic_wishes` / `dialog_viewport_fit` 回归验证。
