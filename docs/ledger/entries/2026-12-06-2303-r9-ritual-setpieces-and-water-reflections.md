## 2026-12-06：三大高光仪式演出 Setpieces、浅水实时波纹倒影着色器与物理弹跳锻造火星实装（Wave C R9-3）

- **《丝之歌》风格三大高光仪式演出控制器（`godot/scripts/ritual_setpieces.gd`）**：
  - 全程恪守非阻塞输入铁律（`ui_input_locked` 恒保持 `false`，一旦检测到移动、跳跃、攻击、冲刺或菜单/关闭输入即丝滑收起），严格遵循无障碍 `flash_enabled` 开关与 `test_ui_text_colors.py` 顶层 `const` 调色板规范：
    1. **钟龛安坐推镜与金丝微尘仪式（接入 `godot/scripts/level_activation.gd` 的 `activate_save_point`）**：安坐钟龛时触发柔和 `1.08x` 镜头呼吸推近缓动、三层钟鸣声波涟漪与升腾暖金绯丝微尘环；玩家一旦移动或起跳立即平滑归位 `1.0x` 原生镜头倍率，支持可选 `PlayerAcrobaticsRig.set_shrine_repose` 优雅联动且零改动 `shrine_presentation.gd` 的 `FirstBellWarmth` / `ShrineWarmth` 节点层级；
    2. **织者圣坛式黑底绯红放射剪影觉醒演出（接入 `godot/scripts/main_level.gd` 核心能力拾取与 `godot/scripts/level_build.gd` 新契印修复）**：首次习得巡礼核心能力或重铸新契印时，在高层 `CanvasLayer` 绽放 `1.35s` 黑底绯红 24 针放射丝线轮、织者剪影徽记与铭文卷轴横幅（存档/读档恢复静默建基不误触发，任意移动/跳跃/关闭键提前渐隐，`flash_enabled=false` 自动跳过初帧亮闪）；
    3. **首领登场水墨书法名帖 & 战败反白慢镜遗骸落幕（接入 `godot/scripts/level_boss.gd` 与 `godot/scripts/main_level.gd`）**：首领战封门落锁时展卷 `1.4s` 手绘飞白水墨名帖与朱砂「守门印」；首领被击败瞬间触发黑白反相剪影定格闪光（受 `flash_enabled` 保护）与绯红丝线光束爆裂，并在竞技场地面留下持久静置、零碰撞且不入 `"enemy"`/`"hazard"` 组的首领残壳遗骸 `DefeatedBossHusk` 与袅袅升腾的余魂微光，随区域卸载零泄漏释放。
- **浅水实时波纹倒影着色器与涉水涟漪（`godot/shaders/planar_water.gdshader` & `godot/scripts/planar_water_reflections.gd`）**：
  - 在 `godot/scripts/level_scenery.gd` 的 `background_shade` 末尾单行内联挂载，于第一章「苔钟庭」水窖蓄水池、第二章「铸雨渠」雨渠水道及第五章「黑曜巡礼道」镜池表面生成 GL Compatibility 原生正弦水波折射、岸线边缘柔化高光、主角与钟龛/铜铃/火盆实时对称倒影剪影代理及 24 槽零 GC 涉水涟漪扩散环。
- **锻造火星真实一次地面弹性反弹与色温冷却（`godot/scripts/world_surface_vfx.gd`）**：
  - 为 `copper`、`wet_copper`、`obsidian`、`ember_bridge` 四类材质在落地、滑铲/急停与壁滑迸发的锻造金火及余烬火星增设真实一次地面弹性反弹（1-bounce restitution）与「亮白金 → 炽橙 → 暗红熄灭」连续热力学冷却色温渐变。
- **双语词条、专项契约与回归门禁**：
  - 补充 `godot/data/ui_en_game.json` 末尾演出双语词条，新增 `godot/scripts/ritual_setpieces_water_validation.gd` 与 `.github/contracts/r9-ritual-setpieces-water.yml`，通过 Headless 与 OpenGL3 双模式零泄漏验证及全部既有回归与静态门禁。
