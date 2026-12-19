## 2026-12-18：来源卷首钟针饰带、六区心愿蜡牌架、资源炼药天平与设置方案蜡印案头（U01 / V04 R17-3）

- 新增 `godot/scripts/codex_chronicle_chrome.gd`，以《绯线巡礼》原创古铜锻纹、暗羊皮、绯线封蜡与松脂琥珀视觉语言实现四款紧凑型纯程序化 `Control` 标头横幅（42px 高度，均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，默认 `name` 仅在 `_init()` 设定且不于 `_ready()` 覆写，严格保持单控件 `< 50` 个 GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字阶、全局字库解析、零新增未译中文与 `decorative_motion.gd` 动效冻结）：
  - `CreditsMemorialHeader`：延迟挂载于 `godot/scripts/credits_reader.gd` 的 `_build()` 内，以哥特钟针卷首徽记、分类书签槽（全卷 / I–IV）与批量条目刻度实时呈现当前分类、检索状态、筛选/总条目数及所选条目位置。
  - `KnownWishVotiveBanner`：挂载于 `godot/scripts/known_wish_dialog.gd` 的 `_ready()` 内，锻造六区悬吊蜡牌架（I–VI）与绯线进度标尺，按已登记的六区心愿实时区分未登记、待核对、已备齐与已完成状态，并联动显示另留一份出示信物的护印菱标。
  - `ResourceApothecaryBanner`：延迟挂载于 `godot/scripts/resource_purpose_dialog.gd` 的 `ensure_built()` 内，绘制古铜研钵、随缺额/已备齐倾斜的松脂琥珀天平及四枚用途徽章（制作 `craft` / 补给兑换 `exchange` / 校习升级 `upgrade` / 线术仪轨 `quest`），与当前选中资源及只看已备齐筛选实时同步。
  - `ProfileSignetBanner`：延迟挂载于 `godot/scripts/settings_profiles_desk.gd` 的 `_build()` 内（保持 `window.column.get_child(0)` 原有说明标签位置），呈现六枚雕纹蜡印方案槽（I–VI）、当前选中六角印章、应用范围刻度与双印对比及差异条数状态。
- 四处窗口脚本均通过 `ResourceLoader.exists("res://scripts/codex_chronicle_chrome.gd")` 与 `load()` 延迟加载并提供空回退，零新增 `ui.settings` / `ui.bag` 初始控件，并同步微调列表/正文最小高度以确保 `1280×720` 与 `960×540` 视口适配及全部隔离沙箱合同通过。
- 新增 `godot/scripts/r17_codex_chronicle_craft_validation.gd` 与 `.github/contracts/r17-codex-chronicle-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --fixed-fps 60 --verbose`）下验证全部四款横幅渲染差异、图元预算、动效冻结、实机弹窗联动与音频零泄漏回收，并通过全部隔离合同、既有回归与 10 项静态门禁。
