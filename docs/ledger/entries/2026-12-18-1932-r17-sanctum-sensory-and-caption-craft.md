## 2026-12-18：感官与无障碍子窗锻铜校准仪、黄铜测距框、声号路由台与黑曜纹章字幕预览（U01 / V04 R17-2）

- 新增 `godot/scripts/sanctum_sensory_chrome.gd`，以原创《绯线巡礼》锻铜、古青铜、暗铁凹槽、黑曜丝绒与绯线金饰语言实现四款 `42px` 非交互程序化横幅（均设为 `MOUSE_FILTER_IGNORE`、`FOCUS_NONE`，默认节点名在 `_init()` 中设定且不在 `_ready()` 覆盖，单控件 `< 60` 个 GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字阶、零未译中文字符及 `decorative_motion.gd` 冻结单次脏重绘语义）：
  - `ControllerComfortBanner`（挂载于 `godot/scripts/controller_comfort_dialog.gd`）：以锻铜摇杆死区环、偏心震动配重声波弧与五段命中停顿摆轮实时对比 `baseline` 与 `candidate` 暂存变化，同时保留首子节点 `intro` 标签不变。
  - `CameraViewfinderBanner`（延迟挂载于 `godot/scripts/camera_observation_dialog.gd` 首次 `open()`）：以光学黄铜测距框与房间取景角标、前瞻矢量与等待时长游标、双侧镜头震动阻尼弹簧实时展示观察模式与距离变化，且不在设置页构建期增加任何 `ui.settings` 控件。
  - `AudioHornRouteBanner`（延迟挂载于 `godot/scripts/audio_output_dialog.gd` 的 `ensure_window()`）：以蚀刻古铜声号共鸣弧、当前与候选项路由节点桥及五态确认印章只读呈现设备路由与保存状态，不修改任何音频路由逻辑且保留首子节点 `explanation` 标签不变。
  - `DangerHeraldicBanner`（延迟挂载于 `godot/scripts/danger_caption_desk.gd` 的 `_build()`）：以黑曜鎏金警示盾徽、1–4 条叠层字幕槽位标牌（`danger_caption_limit`）与高对比度底板实时预览块（`danger_caption_contrast`）呈现候选配置，未确认前不改动实时无障碍偏好。
- 四处子窗均通过 `ResourceLoader.exists("res://scripts/sanctum_sensory_chrome.gd")` + `load(...)` 延迟加载并支持空回退，同时微调内区高度并接入布局适配以确保 `1280x720`、`960x600`（含大字英文）与 `960x540` 视口完整容纳窗口与确认/取消按钮，且保持 `settings_construction` 分帧控件上限不变。
- 新增 `godot/scripts/r17_sanctum_sensory_craft_validation.gd` 与 `.github/contracts/r17-sanctum-sensory-craft.yml`，本地完成 Headless 与原生 OpenGL3（`--verbose`）验证（零报错、零泄漏）、`settings_construction` / `settings_dialog_layout` / `dialog_viewport_fit` / 四项独立沙箱合同与全部 10 项 Python 静态门禁。
