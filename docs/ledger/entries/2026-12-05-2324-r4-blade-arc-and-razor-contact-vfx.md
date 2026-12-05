## 2026-12-05：复活 6 帧手绘针姬普攻弧光、加色针锋拉丝残影与十字锐闪受击瞬态（WP-R4-5 / V04）

- **复活尘封 Row 1 手绘普攻新月弧光与契印加色拉丝（`PlayerBladeArc` + `blade_arc.gdshader`）**：
  - 新建 `godot/shaders/blade_arc.gdshader`（`render_mode blend_add, unshaded;`）与 `godot/scripts/player_blade_arc.gd`，在 `godot/scripts/player_effects.gd` 的 `spawn_attack_vfx(&"attack_1")` 中接线激活。
  - 将 `PlayerBladeArc` 作为 `Player` 下唯一懒挂载常驻复用 `Node2D`（`z_as_relative = false, z_index = 60`），不挂入 `AnimatedSprite2D`（严守 `sprite.get_child_count() == 0`），不分配 `Line2D`，不进入 `ACTION_TRACE_GROUP`、`SECONDARY_GROUP` 或 `CONTACT_GROUP`，且在 `idle` / `settle` / `anticipation` 及遍历重置时立即归零隐藏，确保待机像素零污染。
  - 直接采样 `res://assets/vfx/player_contact/player_contact.png` Row 1（`y = 192`，6 帧 `192×192` 手绘新月弧光），按 `player._attack_size()` 与攻击延伸距离自适应 `116~138px` 弧幅，支持左/右/上劈/下劈及空中斜下突刺任意角度对齐，并随连击奇偶拍交替翻转 `arc_sign`（`+1 / -1` 上撩与下斩交替）；叠加象牙白外刃（`#fffaf0`）向当前契印主色（绯线 `#ff3b56` / 铜钟 `#ffd275` / 盐白 `#dce8ff`）平滑过渡，内弧以预分配缓冲叠绘 `18ms` / `36ms` 双滞后拉丝残影与针尖寒芒星点，于 `0.15s` 内干脆收束；`reduced_flash` 开启时锁定静态 cel 3（`alpha <= 0.40`）并关闭高亮闪白。
- **重铸 `paint_contact` 四层凌厉受击瞬态与 `SkillSlash` 加色核心锋刃（`player_contact_art.gd`）**：
  - 在 100% 保持 `ReceiverContact` / `ContactNick` 的 `length = 11 / 17 / 20`、`z_index = 80`、`age < 0.16`、`CONTACT_GROUP` 预算与锚点方向契约不变的前提下，为 `paint_contact` 挂载共享静态 `BLEND_MODE_ADD` 材质并零数组 GC 叠绘四层瞬态：`0~35ms` 针锋十字闪裂（主光裂 `length * 3.4` 象牙白核 `#fffef2` + 绯红羽边 `#ff3e55`、垂直副芒 `length * 1.6`）、放大至 `length * 2.8`（小怪 `48px` / Boss `56px`）的 Row 2 手绘受击星爆、`0~75%` 寿命沿打击方向微压扁的弹性椭圆空气波纹（半径 `8px -> length * 2.4`，线宽 `2.2px -> 0.5px`）及 4 道解析飞溅针芒火星；`reduced_flash` 分支严格回退为无加色静态 Row 2 cel 3（`alpha <= 0.46`）。
  - 在 `SkillSlash._draw()` 同步叠绘一层加色核心锋刃提亮，严格维持 `secondary_units == 2`、`z_index = 60` 及 `reduced_flash` 下 `region_rect.position.x == 576`、`modulate.a <= 0.35` 契约。
- **验证门禁（Godot 4.6.1 Headless + Real-GL OpenGL3 + Python 静态检查）**：
  - 扩充 `godot/scripts/player_basic_attack_vfx_validation.gd`，覆盖普攻 6 帧 Row 1 弧光推进、`0.15s` 收束、任意斜角对齐、连击奇偶 `arc_sign` 翻转、单节点常驻复用、`reduced_flash` 静态 cel 3 降闪锁与 `idle` 零像素隐藏断言。
  - 本地通过 `player_basic_attack_vfx`、`player_contact_art`（Headless + Real-GL）、`player_melee_feedback`、`seal_combat`（Real-GL）、`player_idle_motion`（Real-GL）、`player_layered_idle`（Real-GL `checks=214`）、`combat_visual_budget`（Real-GL）、`secondary_visual_budget`（Real-GL），以及 `audit_export_contents.py`、`build_ledger.py --validate`、`contracts.py lint` 全部 0 失败。
