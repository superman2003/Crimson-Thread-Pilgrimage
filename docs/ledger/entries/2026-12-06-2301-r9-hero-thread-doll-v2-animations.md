## 2026-12-06：手绘墨线丝偶 v2 体操帧烘培器与零侵入兄弟节点动画挂载升级（Wave D R9-1 / A01·C01·W04）

- **手绘墨线丝偶 v2 内存动画帧烘培器（`godot/scripts/hero_acrobatics_cels.gd`）**：
  - 新建按需惰性烘培与缓存的 `HeroAcrobaticsCels`（`384x384` RGBA8 画布，脚底像素支撑基准线 `y ≈ 279`，零非 LFS 二进制体积，并在 `SceneTree.root.tree_exiting` 自动释放静态缓存确保 `--verbose` 零资源残留），精准延续 `thread_doll_v1` 的骨白面具头冠、暖金眼缝、绯红斗篷双飘带、浓墨手绘描边与银亮骨针视觉语言。
  - 完整覆盖 12 组体操状态与过渡动画（每套 `SpriteFrames` 含 56 帧独立 SHA-256 手绘姿势帧，跨三契印合计 76 帧）：`sprint_loop`（8 帧压低身位疾跑循环）、`skid_brake`（4 帧撑针擦火花急刹）与 `skid_backflip`（6 帧团身空中后空翻）、`dive_slash_43`（5 帧 `43°` 斜下挺针突刺）与 `dive_vault_flip`（5 帧命中弹起燕子翻身腾跃）、`harpoon_throw`（4 帧张弓掷针）与 `harpoon_zip`（4 帧沿丝线高速飞掠）、`combo_finisher_3`（6 帧三连第三段旋身满月斩，随 Beast/Crimson、Reaper/Bell、Wanderer/Salt 契印动态切换刀弧与披风张力）、`crest_flourish`（4 帧契印切换丝线旋舞），以及 `shrine_sit_enter`（3 帧）/ `shrine_sit_loop`（4 帧）/ `shrine_sit_stand`（3 帧）钟龛安坐垂眸呼吸与起身姿态。
- **零侵入兄弟节点体操挂载器与主精灵护栏（`godot/scripts/player_acrobatics_rig.gd`、`godot/scripts/player_sprites.gd`、`godot/scripts/player_animation.gd`）**：
  - `PlayerAcrobaticsRig` 作为 `Player` 的直接兄弟子节点挂载（严格保持 `player.sprite.get_child_count() == 0`、`use_layered_idle == false`、`PLAYER_MANIFEST` 与 32 组 v1 原生动画及 `±9°` 空中俯仰不变，并保留 `## Moved out of player_controller.gd` 头部注释契约），首帧前保持 `sprite_frames == null` 零启动开销，并提供 `set_shrine_repose(active: bool)` 与 `play_crest_flourish` 联动接口。
  - 在常规 `idle` / `run` / `jump` / `attack_1` / `attack_2` / `hurt` / `dash` / `heal` / `death` 与普通锚点钩索状态下恒保持主 `sprite.self_modulate.a == 1.0` 与 `sprite.material == flash_material`；仅在新增 v2 体操状态显形接管渲染并实时同步 `hit_flash.gdshader` 的受击闪白（`flash_amount`）、复生显隐（`presentation_alpha`）与动态环境边缘光参数，退出或受击瞬间原子切回主 `sprite`。
- **专项契约与门禁验证**：
  - 新增 `godot/scripts/hero_acrobatics_v2_validation.gd`（Headless 76 项 / OpenGL3 79 项断言零泄漏通过）与 `.github/contracts/r9-hero-acrobatics-v2.yml`，通过 `hero_animation`、`player_idle_motion`、`grounded_run`、`crest_movesets_dive`、`ability_movement`、`settings_remap`、`player_motion_continuity`、`player_state_cleanup` 回归及全部静态门禁。
