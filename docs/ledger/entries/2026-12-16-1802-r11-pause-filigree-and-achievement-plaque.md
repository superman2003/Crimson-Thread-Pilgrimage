## 2026-12-16：锻铁圣匣暂停菜单、火漆成就铭牌与烛光肖像舞台（WP-R11-2）

- 暂停菜单原为平铺遮罩与默认 `PanelContainer`，成就通知为悬浮无边框纯文字 `Label`，NPC 对话框左侧肖像槽与铭文区之间缺少仪式感装帧与分隔层次。
- 在 `pause_menu.gd` 挂载全透传 `PauseVelvetBackdrop`（椭圆暗绒暗角与哥特拱肋丝纹）、`PausePanelChrome`（斜切黑曜底板、冷铁/黄铜双倒角与铆钉包角、标题上下锻造骨针与绯丝冠饰）及 `PauseFocusCursor`（追踪按钮与音量滑条焦点的双侧内指锻造骨针与绯丝结），完整保留 `PauseMenu` 节点结构、治疗引导冻结、`960×600` 紧凑高度约束与隔离契约兼容。
- 在 `achievement_notice.gd` 挂载动态包裹多行与长英文译文边界的 `AchievementPlaque`（斜切黑曜与古铜双边铭牌、左侧浮雕绯金骨针火漆徽印、`0.28s` 轻滑入与金光掠影、末段 `0.45s` 平滑淡出，并在 `DECORATIVE_MOTION.enabled == false` 时立即静止落位），完整保留 `CanvasLayer(55)`、`Text` 包装宽度与标题重入守卫。
- 在 `interface_dialogue.gd` 挂载 `DialoguePortraitFrame`（肖像槽暗金哥特包角花饰、手缝羊皮纸内衬、肖像有贴图时点亮的暖烛光底缘辉光，以及 `dialogue_identity` 与 `dialogue_scroll` 之间的刻铜绯丝结分隔尺），不移动任何按钮或滚动容器坐标，完整保留 `DialogueReadingFocus` 与键盘初始焦点行为。
- 新增 `r11_pause_dialogue_plaque_validation.gd` 与 `.github/contracts/r11-pause-dialogue-plaque.yml`，覆盖 Godot 4.6 Headless、OpenGL3 `--verbose` 零泄漏验证、隔离 `title_card`/`achievements` 契约以及全部对话框/UI 回归与静态规范门禁。
