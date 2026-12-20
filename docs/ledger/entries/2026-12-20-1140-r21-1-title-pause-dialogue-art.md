## 2026-12-20：6 张 P1 标题幕框、横幅血条、暂停圣匣、对话肖像与危险预警手绘图集接入（WP-R21-1）

- **独立安全加载与多段拉伸渲染层（`godot/scripts/ui_title_menu_art.gd`）**：
  - 集中管理 `C-001`（`title_theater_frame_layers.png`）、`C-002`（`title_crest_divider_cursor.png`）、`C-007`（`banners_and_boss_bar_frame.png`）、`C-009`（`pause_reliquary_frame.png`）、`C-010`（`dialogue_portrait_and_nameplate.png`）与 `C-012`（`danger_warning_banner.png`）6 张 P1 手绘图集及其全部 13 个精准内容切片。
  - 加载前严格校验 8 字节 PNG 魔数，防止隔离无 LFS 沙箱将 Git LFS 指针传入 `ResourceLoader` 报 `ERROR`；支持导入态 `.ctex`（`ResourceLoader.load`）与未导入本地 PNG（`Image.load_png_from_buffer`）双路径兜底、缺失缓存、`set_fallback_override(bool)` 回退切换以及 `tree.root.tree_exiting` 自动清理缓存（零退出泄漏）。
  - 所有消费脚本采用隔离沙箱安全的 `ResourceLoader.exists(..., "Script")` 延迟查询，无静态 `preload(ui_title_menu_art.gd)` 且不向 `static var` 缓存 `GDScript` 资源，确保所有隔离合同工程零报错通过。
- **`C-001`、`C-002` 标题剧场幕框、纹章、分隔线与选定光标（`godot/scripts/title_card.gd`）**：
  - 在 `TitleTheaterBackdrop` 挂载镂空哥特圣所幕框（保留柔和绒面暗角、8 根上缘绯丝与 22 颗 30Hz 钟尘/绯烬粒子及 `DECORATIVE_MOTION` 冻结）；在 `TitleCrestEmblem`、`TitleDividerRule`（5 段水平拉伸保真红宝石中徽）与 `TitleFocusCursor`（按针尖与斜角精确对齐的左右双骨针）接入 `C-002` 三切片，零额外 `Control` 子节点。
- **`C-007` 区域横幅、Boss 血条、胜匾与战前墨书（`godot/scripts/pilgrimage_chrome.gd`、`godot/scripts/ritual_setpieces.gd`）**：
  - 仅更新 `pilgrimage_chrome.gd` 的 `area_banner`（保真等比绘框 + 羽化暗墨文字托底保对比度）、`boss_trail`（暗化绯绒底槽 + 灼痕余烬渐变）、`boss_frame`（四向拆框保留中央 `344×7` 血条完全镂空并叠加实时封/裂阶段吊坠）与 `win_banner`（顶部骨针胜匾加冕），完整保留 `#1054` 的 `UI_RELIQUARY_ART` 全部逻辑。
  - 在 `ritual_setpieces.gd` 的 `BossCalligraphyLayer` 随卷轴展开叠加 `C-007` 上缘铜饰与底部胜匾纹饰，不遮挡标题、副标题与朱红守门印。
- **`C-009` 暂停圣匣主框与骨针光标（`godot/scripts/pause_menu.gd`）**：
  - 在 `PausePanelChrome` 采用保角保顶饰分片方案挂载 `C-009:frame`（四角哥特尖顶、顶部圆形红蜡封与底部铜饰均无拉伸变形，黑曜丝绒底衬保障高对比度，960×600 紧凑布局 `<= 556px` 零回归）；在 `PauseFocusCursor` 挂载 `C-009:cursor` 并严格遵循 Godot 4.6 负宽原地翻转铁律渲染右侧镜像骨针。
- **`C-010` 烛光对话肖像画框、名牌条与分隔线（`godot/scripts/interface_dialogue.gd`）**：
  - 在 `DialoguePortraitFrame` 挂载透明镂空中心九宫格肖像框 + 底部未拉伸烛火台、随 `dialogue_name` 宽度联动的 5 段保真锻铜名牌条，以及位于身份行与正文滚动区之间的 5 段锻铜绯结分隔线，完整保留烛火微光呼吸、`DECORATIVE_MOTION` 冻结与 `DialogueReadingFocus`。
- **`C-012` 危险预警横幅外框（`godot/scripts/danger_caption_surface.gd`）**：
  - 在 `DangerHeraldicTrim` 保持零外部 `preload` 并通过 5×3 保角分片挂载 `C-012` 棘铁绯丝横幅，兼容高对比（0.95）与半透明（0.72）两档无障碍设置及 `StyleBoxFlat` 复用缓存。
- **专项验证与 CI 合同（`godot/scripts/r21_title_pause_dialogue_art_validation.gd`、`.github/contracts/r21-title-pause-dialogue-art.yml`）**：
  - 覆盖静态零 AA / 零粒子 / 无硬 `preload` 门禁、6 图集 13 切片边界与像素非空校验、水合/回退双模式及 Boss 血条镂空与光标原地翻转像素验证，并补充完整既有回归与隔离合同验收。
