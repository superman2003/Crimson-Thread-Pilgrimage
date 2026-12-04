## 2026-12-03：地面弧跃招式共享最小助跑距离，不再贴平台边原地起跳

- 将 40 像素最小水平助跑下沉到共享地面 `vault` 招式数据（`drain_leech.leech_leap`、`rust_diver.diver_vault`、`root_cage_hunter.cage_pounce`），并由房间级招式覆盖自动继承；不再靠单个刷怪点硬编码补丁，近身普攻、平台边界与弧跃轨迹保持不变。
- 选招时结合现有 `movement_limits()` 判定朝向余量，同时保持领地内交战与 `leash_attack_margin` 边缘脱战判定自洽。
- Godot 4.6.1 攻击动作、AI 行为与未交战回巡回归全过，覆盖渡槽 E01 东界与内侧双向弧跃、同章 E10 西界、温室 E11/E12 房间继承及显式零助跑豁免。
