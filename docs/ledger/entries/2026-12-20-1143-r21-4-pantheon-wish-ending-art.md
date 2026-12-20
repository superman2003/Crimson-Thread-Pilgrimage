## 2026-12-20：旧敌演武厅、愿板炼金与结局剧场 6 张 P1 手绘图集接入（WP-R21-4）

- **独立静态缓存与零报错回退层（`godot/scripts/ui_pantheon_ritual_art.gd`）**：
  - 集中管理 `C-022`（`boss_statue_altars_6.png`）、`C-023`（`trial_medals_and_oath_bindings.png`）、`C-024`（`midrush_sanctuary_and_arena_arch.png`）、`C-025`（`wishboard_parchment_and_6seals.png`）、`C-026`（`alchemy_brass_balance_tray.png`）与 `C-027`（`ending_theater_rosettes_and_folio.png`）6 张图集共 29 个精确切片，采用 8 字节 PNG 魔数校验、`ResourceLoader.load` 与本地未 import 时 `Image.load_png_from_buffer` 兜底、缺失项缓存、`set_fallback_override(bool)` 及 `tree.root.tree_exiting` 一次性缓存清理；所有调用方通过隔离沙箱安全的延迟加载引用，确保隔离合同与无水合 LFS 场景均零报错优雅回退。
- **旧敌演武厅、万神殿誓约与连战圣所接入（`godot/scripts/pantheon_hall_chrome.gd`、`godot/scripts/boss_rush.gd`、`godot/scripts/sparring_arena.gd`）**：
  - 在 `StatueAltarShowcase` 接入 `C-022` 6 座 Boss 雕像神龛（苔钟守母～百钥守门人）及 `C-023` 试炼空槽/铜/银/金三阶勋章；在 `PantheonBindingPlaque` 接入 `C-023` 针锋/甲壳/绯线/器物四重誓约枷锁与中央勋章；在 `MidRushSanctuaryBackdrop` 与 `MidRushShrineRoom` 接入 `C-024` 圣所拱廊及可读性柔暗幕布；在 `sparring_arena.gd` 接入 `C-024` 演武台柱与绯线旗鼓（右柱采用 Godot 4.6 负宽原地水平翻转），严格保持 `< 70` / `>= 70` 图元预算、`reduced_flash`、`DECORATIVE_MOTION` 与零稳态重绘。
- **愿板挂纸六区火漆与炼金天平托盘接入（`godot/scripts/wishboard_alchemy_chrome.gd`）**：
  - 在 `WishNoticeBackdrop` 与 `WishParchmentHeader` 接入 `C-025` 悬钉羊皮挂纸九宫格边框（保留深羊皮高对比正文底色）与六章地区火漆印（`moss`/`foundry`/`archive`/`greenhouse`/`obsidian`/`crown`），完整区分 `empty`/`available`/`accepted`/`ready`/`claimed` 五态交互视觉。
  - 在 `AlchemyBalanceTray` 接入 `C-026` 随 `current_tilt` 动态倾斜的黄铜天平与松脂丝线托盘，同时保留 5 颗琥珀松脂珠、`120→1→100` 读数与 `< 65` 图元预算。
- **结局剧场三枚彩绘玻璃玫瑰窗与手抄本花边接入（`godot/scripts/ending_theater_chrome.gd`、`godot/scripts/ending_story_desk.gd`）**：
  - 在 `draw_crown_medallion`、`EndingTheaterCurtain`、`ManuscriptFolioFiligree`（`folio_frame`/`page_pips`/`summary_medallions`）与 `CreditsChapterDivider` 接入 `C-027` 三结局彩绘玻璃玫瑰窗（`resound`/`sever`/`rewrite`）及五段式无畸变终局火漆花边分隔条，严守单顶层 `Control`、`MOUSE_FILTER_IGNORE`、`FOCUS_NONE`、1280×720 与 960×540 视口适配及零 `, true)` / 零粒子契约。
- **专项验证与 CI 合同（`godot/scripts/r21_pantheon_wish_ending_art_validation.gd`、`.github/contracts/r21-pantheon-wish-ending-art.yml`）**：
  - 覆盖静态零 AA / 零粒子 / 零硬 `preload` 门禁、6 张图集全部 29 切片尺寸与非空像素核验、Godot 4.6 负宽原地翻转 OpenGL3 像素验证、全接入模块水合与回退双路径渲染验收以及全部既有 R13/R18/连战/演武/结局回归与隔离合同校验。
