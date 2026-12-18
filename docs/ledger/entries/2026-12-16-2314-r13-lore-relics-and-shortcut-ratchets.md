## 2026-12-16：旧物铭文底座、捷径棘轮锁扣与暗墙接缝微光打磨（R13-4）

- 升级 `scene_history_prop.gd`：在不改变 `100x80` 碰撞盒、`260x180` 实拍视窗边界、目击者可见性与既有字幕聚焦逻辑的前提下，新增蚀刻铜石基座阴影与双丝纹底板、未读羊皮纸金微光浮尘与已归档铜绿封印切换，以及聚焦时的哥特式四角黄铜卡尺和垂直指示针。
- 升级 `physical_shortcut_gate.gd`：保持 `WORLD_SOLID_LAYER=1` / `MECHANISM_LAYER=512`、`DURATION=0.45`、镜头震动与音效逻辑不变，在 `GateMechanismArt` 中重绘与 `travel`（`0.0 -> 1.0`）直接同步的齿状棘轮与配重链运动、闸门锻铁矛尖与铆钉横箍、吊桥木铁铰链带与张紧悬链，并在到位锁死瞬间绘制零额外节点的机械锁扣火花与石尘。
- 升级 `breakable_secret_wall.gd`：保持非阻塞 `Area2D` 穿过让位、`MAX_HITS=3`、`wall_hit` / `wall_broken` 信号与 `story_flags` 持久化不变，为六章材质档案加入未击碎前可观察的暗风渗光与微尘（禁用装饰动画时静止）、1→2 阶段加深的内腔发光裂脉，以及 3 阶段破墙后的手凿断拱门框收边。
- 三个多实例世界脚本均引入视口裁切、移除全部 `antialiased=true` 绘制调用并将单实例绘制图元严格压缩在 45 个以内，以规避 GLES3 批处理风险；新增专项验证 `r13_relic_shortcut_craft_validation.gd` 与合同 `.github/contracts/r13-relic-shortcut-craft.yml`，本地通过无头与原生 OpenGL3 验证及全套既有旧物/捷径/暗墙回归检查。
