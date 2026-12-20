## 2026-12-20：成就铭牌、存档锁扣、设置校准器与圣所巡礼子弹窗 8 张 P1 手绘图集接入（WP-R21-5）

- **独立静态缓存与沙箱安全加载层（`godot/scripts/ui_sanctum_desk_art.gd`）**：
  - 集中管理 `C-011`（`achievement_plaque_and_seal.png`，512×256，3 切片）、`C-028`（`save_lockets_and_bellroad_arch.png`，1024×256，4 切片）、`C-029`（`settings_calibrator_and_stick_gauge.png`，768×384，3 切片）、`C-030`（`expedition_itinerary_and_astrolabe.png`，1024×256，2 切片）、`C-031`（`atlas_directory_8_glyphs.png`，512×128，16 切片）、`C-032`（`practice_12course_medallion_rack.png`，1024×192，4 切片）、`C-033`（`difficulty_oath_and_display_prism.png`，1024×256，2 切片）与 `C-034`（`inquiry_folio_and_receipt_header.png`，1024×256，2 切片）共 8 张图集与全部 36 枚 `manifest.json` 精确内容切片。
  - 实现 8 字节 PNG 魔数校验（隔离未水合 Git LFS 指针零报错回退）、`ResourceLoader.load` 与本地未 import 时的 `Image.load_png_from_buffer` 兜底、缺失缓存、`set_fallback_override(bool)` 回退开关及 `root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)` 退出零泄漏清理；所有调用脚本均通过 `ResourceLoader.exists` 延迟加载，完全兼容独立隔离合同沙箱。
- **成就、存档圣匣与钟路拱门接入（`C-011`、`C-028`：`achievement_notice.gd`、`achievements_dialog.gd`、`journey_reliquary_chrome.gd`、`save_desk.gd`、`shrine_return_dialog.gd`）**：
  - `AchievementPlaque` 接入 `C-011` 三宫格横幅与红蜡封章并彻底消除全部 `antialiased = true` 绘制调用；`AchievementsDialog` 与 `AchievementTallyBanner` 接入已解锁/未解锁蜡印与横幅底衬。
  - `SaveSlotSealBanner`、`SaveDesk` 总览与 `BellRoadNetworkBanner`、`ShrineReturnDialog` 站点列表接入 `C-028` 三态存档锁扣与六区钟路拱门，完整保持图元预算 `< 60` 与视口适配。
- **双井设置校准器与摇杆死区仪接入（`C-029`：`settings_calibrator_chrome.gd`、`stick_response_meter.gd`）**：
  - `SettingsCalibratorChrome` 接入锻铜游标轨道底纹、声学音叉徽记与手柄准星徽章，严格保持 0 额外 `Control` 子节点与 `< 65` 图元；`StickResponseMeter` 在不破坏独立沙箱零 `preload` 契约前提下接入轨道底衬与右侧圆形死区表盘（叠加实时 2D 左摇杆原始/预估点位与死区环）。
- **巡礼行程链、星盘、八类目录刻纹、十二课勋章架与四圣所子弹窗接入（`C-030`–`C-034`：`expedition_goal_chrome.gd`、`practice_rack_chrome.gd`、`sanctum_subdialogs_chrome.gd`）**：
  - `ItineraryChainBanner` 与 `GoalAstrolabeBanner` 接入 `C-030` 六站行程链与黄铜星盘；`AtlasDirectoryBanner` 接入 `C-031` 全 8 类常态/高亮目录刻纹；`PracticeMasteryBanner` 接入 `C-032` 三宫格怀表架与三态课程勋章（完整保留邻近灯笼图元增量与停表冻结契约）；`DifficultyOathBanner`、`DisplayCalibrationBanner`、`InquiryThreadBanner` 与 `ReceiptLedgerBanner` 分别接入 `C-033` 三档誓约火漆印/光学棱镜与 `C-034` 骨针线卷页眉/算盘台账花边，严格保持 `< 50` 图元、零汉字符号与零内联颜色字面量。
- **专项验证与 CI 合同（`godot/scripts/r21_reliquary_sanctum_dialogs_art_validation.gd`、`.github/contracts/r21-reliquary-sanctum-dialogs-art.yml`）**：
  - 覆盖 8 图集 36 切片尺寸/非空像素校验、全部模块水合/回退双模式渲染与 OpenGL3 像素差异、隔离合同与全部圣所子弹窗回归门禁。
