## 2026-12-19：19 印纹招式踪迹纹章、锻铜黑曜回血预留珐琅槽与手绘羊皮纸地图房间廓线工艺升级（R19-4）

- **19 印纹招式踪迹纹章（`godot/scripts/seal_presentation.gd`）**：
  - 完整保留 `IDS`（19 印纹）、`MAX_EFFECTS = 8`、`MAX_VOICES = 4`、`play_action` 与 `play_hit` 纯音频契约（`active_effect_count() == 0`）、`last_hit_id` / `hit_play_count` 统计、`cue_unblockable` 独立危险警示生成与 `ActionTrace.visual_style = "silk_starburst"` 默认值。
  - 新增覆盖全部 19 印纹与 `silk_starburst`、`bell_ripple`、`salt_prism`、`needle_lance`、`unblockable_warning` 五类视觉风格的原创纹章配置表（`SEAL_HERALDRY`、`style_for_action`、`heraldry_for_action`），全面移除抗锯齿绘制参数，以非对称针眼孔核心、绯线方向性缝针尾饰、锻铜钟纹波弧、结晶盐誓棱面、穿线缝针矛头与致死双冠尖饰强化辨识度，并严格落实 `reduced_flash` 减闪脉动与峰值亮度抑制。
- **锻铜黑曜回血预留珐琅槽（`godot/scripts/heal_reservation_track.gd`）**：
  - 严格保持 `segments(snapshot, extent)` 返回结构与几何契约、`_init()` 坐标 `Vector2(30, 236)` / 尺寸 `Vector2(300, 4)` / `MOUSE_FILTER_IGNORE` 与隐藏状态、以及 `update_snapshot` 的遮罩隐藏与深拷贝隔离。
  - 将 4px 纯色条升级为紧凑型黑曜锻铜凹槽、三段斜面珐琅填色（绯红中断损失 + 纵刻针记、鎏金可退还高亮、铅灰容量溢出斜纹）、段间锻铜菱形铆扣分隔件、左右针眼/矛尖终端饰件与进度小尖标，全面消除抗锯齿参数且零遮挡相邻 HUD 行。
- **手绘羊皮纸地图房间廓线（`godot/scripts/hand_drawn_map_room.gd`）**：
  - 坚守零 `preload` 独立契约，严格保留 `draw_ink`、`detailed`、`seed_value`、`stroke_scale` 与 `contours` 公开属性，全面清除抗锯齿绘制参数。
  - 为 `detailed == true`（真实碰撞廓线）与粗略房间框两种模式同步升级暖色羊皮纸底晕、内收墙体厚度斜影与上缘高光、双笔尖铁胆墨水复描以及四角制图十字准星短刻痕。
- **专项回归与合同（`godot/scripts/r19_seal_hud_cartography_craft_validation.gd`、`.github/contracts/r19-seal-hud-cartography-craft.yml`）**：
  - 覆盖三份脚本静态零 AA / 原创 IP / 零 `preload` 门禁、19 印纹与 5 风格 OpenGL3 实像素绘制、减闪与致死缩放校验、三段珐琅槽与端帽像素校验、地图房间详细/粗略/隐藏零像素校验；通过 Headless 与 OpenGL3 零报错零泄漏回归，以及 `seal_presentation`、`seal_combat`、`player_basic_attack_vfx`、`player_melee_feedback`、`audio_retirement`、`audio_voice_budget`、`heal_resource_readout`、`map_pin_relocation`、隔离合同运行器（`run_heal_hud_contract.py`、`run_map_pin_relocation_contract.py`、`run_map_control_layout_contract.py`）及全部 CI/台账静态门禁。
