## 2026-12-20：接入 4 张 P1 契印织机、流派镶槽、行囊标本展台与旅记手札花饰手绘图集（WP-R21-3）

- **独立静态缓存与安全加载层（`godot/scripts/ui_loom_bag_art.gd`）**：
  - 按 `art_requests/missing_art_v1/manifest.json` 精确坐标统一登记并缓存 `C-018`（`crest_loom_mandalas_3.png`，1536×512，3 切片）、`C-019`（`crest_socket_bezels_and_locks.png`，640×256，10 切片 + 重复锁链瓦片）、`C-020`（`bag_specimen_stage_and_signets.png`，512×512，7 切片）与 `C-021`（`journal_folio_decorations.png`，512×512，9 切片）共计 4 张图集 29 个内容切片，不改动 `hand_drawn_assets.gd`、`ui_reliquary_art.gd` 或 `application_close.gd`。
  - 加载前先校验 8 字节 PNG 魔数，支持 `ResourceLoader.load` 与本地未 import PNG 的 `Image.load_png_from_buffer` 兜底，缓存缺失路径并在隔离无 LFS 沙箱中零报错回退程序化绘制；提供 `set_fallback_override(bool)` 与 `tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)` 自动释放缓存，同时封装旋转/锁链平铺 `draw_set_transform` 复原与 `reduced_flash` 辅助查询。
- **契印织机曼陀罗与四流派镶槽/寒铁锁链挂锁（`godot/scripts/crest_loom_chrome.gd`）**：
  - 接入 `C-018` 三座手绘曼陀罗（`crimson` / `bronze` 司铸 / `salt`）至中央织机盘与右侧迷你契印枢轴，中央镂空心室保持低干扰深色凹槽以确保 `ui.build_art` 纹章高对比可读；切契过渡旋转与辉光严格遵守 `DECORATIVE_MOTION` 与 `reduced_flash`，且绘制后立即恢复 `draw_set_transform`。
  - 接入 `C-019` 四流派空槽/激活态镂空镶槽（`arch` / `diamond` / `octagon` / `circle` 及 `_lit` 态）至星座轨槽、`ui.build_emblem` 徽章外框与槽位肩徽，并接入 `chain` 锁链瓦片与 `padlock` 锻铁挂锁至锁定槽位及微锁节点；保留零额外 `Control` 子节点、`MOUSE_FILTER_IGNORE` + `FOCUS_NONE` 与既有 `get_loom_state()` 契约，全面清除 `antialiased = true`。
- **巡礼行囊丝绒标本展台与旅记手札花饰（`godot/scripts/bag_journal_chrome.gd`）**：
  - 在 `BagReliquaryChrome` 接入 `C-020` 丝绒标本展台（`stage`）、三段式拉伸货币绯绳框（`counter`）及全部 5 枚分类印签（`all` / `relic` / `material` / `tool` / `quest`）至右侧展台肩徽与页签导轨，完整保留 5 类标本色调、原布局边界与无遮挡对比度。
  - 在 `JournalFolioChrome` 接入 `C-021` 四角巴洛克花饰（`top_left` / `top_right` / `bottom_left` / `bottom_right`，原生朝向零翻转）、羽笔墨瓶页眉与横杆分割线（`quill`）、三枚红蜡完结印（`testimony` / `quest` / `guardian`）以及随动效轻摆且严格复原变换的红绸书签带（`bookmark`）；显式强制 `MOUSE_FILTER_IGNORE` + `FOCUS_NONE`、零额外子节点、`DECORATIVE_MOTION` 冻结与 `reduced_flash` 降闪，全面清除 `antialiased = true`。
- **专项验证与 CI 合同（`godot/scripts/r21_crest_bag_journal_art_validation.gd`、`.github/contracts/r21-crest-bag-journal-art.yml`）**：
  - 新增 R21-3 专项验证覆盖静态零 AA / 零粒子 / 零硬 `preload` 门禁、4 张图集全部 29 切片尺寸/非空/像素互异/镶槽中心镂空检查、LFS 指针零报错拒绝、构筑/行囊/旅记水合与回退双模式渲染（含 OpenGL3 像素采样与双态像素差异校验）及退出零泄漏检查，并与 `r12_crest_loom_craft`、`r12_bag_journal_craft`、`build_slots_ui`、`journal_desk`、`inventory_map` 全套回归一同纳入 CI 合同。
