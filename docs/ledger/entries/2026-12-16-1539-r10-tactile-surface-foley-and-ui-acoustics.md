## 2026-12-16：三级速度地表材质共鸣落地、丝袍运动微拟音、契印收招泛音与锻铜界面微声学升级（R10 WP-5）

- **三级落地重量 × 地表材质尾音共鸣与防机关枪循环微变调（`godot/scripts/player_audio.gd`）**：
  - 将 `play_land_sfx` 升级为与视觉落地压缩对齐的三档触觉拟音层级：轻落（`< 620`）在 `land_soft` 之上叠加细腻的地表材质微语层 `Sfx_land_surface_whisper`（`-20..-17 dB`），中落（`620..1050`）叠加清脆地表材质共鸣层 `Sfx_land_surface_resonance`（`-16..-13.5 dB`），重砸（`>= 1050` 或 `thorn_downstrike` 棘线下劈触地）叠加低频踏击与明亮材质余响尾音（`-13..-10.5 dB`），并按接触碰撞体 `footstep_surface`（如 `moss_stone`、`bronze_bridge`、`wet_metal`、`salt_marble`、`crown_bone`）塑造差异化音高与增益包络，错位选取采样变体防止同相梳状滤波。
  - 引入 8 阶低差异 `±3.5%` 循环音高步进（`FOLEY_PITCH_CYCLE`）与互质步长变体轮换，使连续脚步与连续跳跃达到 40 步不重样，同时 100% 保持显式音高（如 `pogo` 半音阶递进）与既有帧零同步契约不变。
- **丝袍披风运动摩擦微拟音与三契印收招泛音层（`godot/scripts/player_audio.gd`）**：
  - 新增 `play_silk_cloth_foley` 与运动态边沿检测：在高速持续奔跑（`hold_sprinting`）、急停反向滑步（`sprint_skid_timer > 0`）、攀缘翻上（`ledge_mantle`）与贴墙摩擦下滑（`wall_sliding`）时叠加按速度缩放的丝袍摩擦微声，严格限定为 P2 声部优先级与单通道节流，满 24 声部时绝不抢占战斗或预警声部。
  - 新增 `play_crest_attack_harmonic` 契印泛音润色：`crimson` 在三段突刺收招与冲刺斩叠加紧绷高 Q 丝针破风哨音，`bell` 在收割下砸与冲刺挑斩叠加温润青铜钟泛音共鸣，`salt` 在 140px 贯通收招与闪刺叠加清冽盐晶鸣响；全部复用既有已就绪音源并通过 `retire_after_playback` 零泄漏退场。
- **锻铜界面微声学接口与视口立体声声像辅助（`godot/scripts/audio_director.gd`、`godot/scripts/pilgrimage_button.gd`）**：
  - 在 `AudioDirector` 新增 `play_ui_cue(kind, volume_offset_db)`，支持 `"focus"`（`>= 45ms` 冷却的 `-19 dB` 锻针微响）、`"press"`（`-13.5 dB` 黄铜锁舌叩击）、`"medallion"`（HUD 快捷章牌温润拨弦音）与 `"cancel"`（柔和退回释锁音），路由至干声 `SFXDry` / `SFX` 链路以 100% 遵循用户 `SFX` / `Master` 音量与静音设置，并在 `release_region_audio()` 中接入 `audio_retirement.gd` 统一排空回收；同时新增 `compute_viewport_pan(world_node, world_pos)` 将偏心交互声像平滑钳制在 `[-0.55, +0.55]`。
  - 在 `PilgrimageButton` 接入 `_ready` 延后武装与面板首帧可见静默守卫，确保界面构建、面板初开与自动化布局首帧 `grab_focus()` 保持零误触静默，仅在真实交互焦点切换与点击时触发微声并自动区分 `hud_medallion` 章牌按钮。
- **专项回归套件与 CI 合同（`godot/scripts/r10_tactile_foley_acoustics_validation.gd`、`.github/contracts/r10-tactile-foley-acoustics.yml`）**：
  - 新增 `r10_tactile_foley_acoustics_validation.gd` 与 `.github/contracts/r10-tactile-foley-acoustics.yml`，覆盖五种跨章地表三档落地共鸣、连续脚步去机关枪化、丝袍运动拟音与三契印泛音 24 声部预算保护、零退役素材引用校验、`PilgrimageButton` 挂载静默/焦点冷却/静音遵循/零节点泄漏排空，以及 `compute_viewport_pan` 边界钳制验证。
