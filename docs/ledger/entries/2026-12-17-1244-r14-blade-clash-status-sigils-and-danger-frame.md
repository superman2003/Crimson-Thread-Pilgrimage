## 2026-12-17：拼刀交锋十字星芒与泛音连环、敌怪六系状态印记及纹章式危险字幕框工艺升级（R14-4）

- **拼刀交锋星芒与材质飞屑（`godot/scripts/combat_blade_clash.gd`）**：
  - 完整保留 `CLASH_ENERGY_GAIN = 12`、地面/空中弹反与托举速度、Boss 破势表、顿帧、镜头微推及材质受击音效路由等全部玩法参数与公开接口；在 `resolve_blade_clash` 中经 `combat_visual_policy.attach_secondary(..., &"motion")` 纳入单节点 `BladeClashFlare`（真实墙钟步进并钳制 `<= 0.032s`，严格遵循 `flash_enabled` 减闪开关且零静态材质泄漏）：在交锋中点绘制非对称锻造针剑 X 型交锋星芒、按连段阶梯（`1` / `2` / `3+`）递增的青铜鎏金泛音共鸣环与火星矢线。
  - 将四类 `body_material` 的 4 枚 `MaterialHitChips`（`EnemyHitChips`）飞屑几何解耦为可辨识的原创切面轮廓：`flesh` 绯红液滴尾弧、`chitin` 弯曲琥珀甲壳碎裂片、`armor` 炽锻钢火星针、`crystal` 双面折射棱形晶屑，并全面移除 GLES3 抗锯齿线框参数。
- **敌怪六系本体状态印记（`godot/scripts/enemy_status_cues.gd`）**：
  - 维持 `CUE_Z_INDEX = 74`、无状态或 `dying` 时 `visible = false` 且 `set_process(false)` 休眠、以及全部公开钩子（`setup` / `reset` / `wake` / `notify_salt_extended` / `notify_salt_consumed` / `has_active_cues`）。
  - 增加视口裁剪、预分配多边形缓冲与单次绘制 `< 40` 非抗锯齿图元预算，将六系状态升级为各具锚点与辨识轮廓的原创工艺印记：头顶折射盐誓菱冠与延誓光环/消耗四散晶屑（`salt_mark_timer`）、中躯紧绷绯金交织缠线与张力结（`snare_timer`）、脚踝低位锻铁棘齿与钉地线桩（`trip_timer`）、头部青铜钟波干扰断弧与噪裂刻痕（`interference_timer`）、随引诱方向摆动的金铃钟摆与同心声波（`lure_timer`）、以及随 `boss_stagger_meter` 临近破势阈值递增亮度的肩部刻槽冠势压力弧（`poise_timer`）。
- **纹章式危险字幕框（`godot/scripts/danger_caption_surface.gd`）**：
  - 保持零外部脚本 `preload` 的独立运行契约、`DangerCaptionPanel` 几何定位与 `z_index = 100`、`MOUSE_FILTER_IGNORE`、复用的 `StyleBoxFlat`（高对比 `a = 0.95` / 半透 `a = 0.72`）及 `subtitle_size` `[17..26]` 兼容；升级锻铜绯红描边与黑曜天鹅绒底衬，并在面板内挂接零输入 `DangerHeraldicTrim` 背景饰层，自绘上下绯铜双线警告饰纹与左右尖拱警示箭头。
- **专项回归与合同（`godot/scripts/r14_clash_status_danger_craft_validation.gd`、`.github/contracts/r14-clash-status-danger-craft.yml`）**：
  - 覆盖连段 `1..3` 拼刀星芒与减闪模式、四类材质飞屑轮廓、六系状态印记及盐记延展/消耗爆裂与视口休眠、危险字幕框对比度与字号切换；通过 Headless 与 OpenGL3 零报错零泄漏校验，以及 `blade_clash_hit_physics_validation.gd`、`danger_captions_validation.gd`、`danger_caption_groups_validation.gd`、`reliability_98fd8e2f_r08_validation.gd`、`enemy_lifecycle_regression_validation.gd` 与全部 10 项静态门禁。
