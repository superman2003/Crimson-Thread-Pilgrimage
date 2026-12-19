## 2026-12-19：第 1–3 章 Boss 进阶机制专属危险几何与前摇工艺精修（WP-R19-2）

- 升级 `godot/scripts/boss_overhaul_rust_crown_guardian.gd`：完整保留 `CanopySporeShafts` 的 `0.65s` 预警、`0.36s` 爆发、`28px` 半宽判定、共享 `shared_wound_receipt`、`hostile_attack` 组与低闪烁开关，将原矩形与细线替换为穹顶铜钟冠冕共鸣光晕、带双股绯金神圣细丝的槽纹苔金孢子光帘、落地孢子花萼浮雕杯以及明确标注安全通道的地面阶梯标架，移除全部 GLES3 抗锯齿线参。
- 升级 `godot/scripts/boss_overhaul_sunken_hammer_smith.gd`：完整保留 `CrimsonCrossSilkWeb` 的 `0.75s` 绷紧闪白预警、`0.30s` 爆发、`14px` 判定半径、`is_taut_flashing()`、`hits_point()` 与 `shared_wound_receipt` 契约，将纯直线与圆点替换为锻铁楔钉锚板、双股绯红白热谐振丝线、拨弦菱形驻波节点、渐收剪刃斜切倒角多边形与交汇火花熔渣，移除全部 GLES3 抗锯齿线参。
- 升级 `godot/scripts/boss_overhaul_saltwhite_contract_judge.gd`：完整保留 `SaltCrystalStele`、`MantisCrossSlash`、`MantisAfterimage` 与 `SaltShardBurst` 的全部时序、受击盒、反击判定与低闪烁契约，为盐晶契碑补齐多棱面盐石倒角、双阶石座与鎏金契约封印刻纹（受损态含多叉裂纹微光），为十字斩升级鹅毛契刃渐收双斜面与火漆印中心，为残影与碎晶补齐羊皮银面纱折面与旋落双面盐晶折光，移除全部 GLES3 抗锯齿线参。
- 新增 `godot/scripts/r19_boss_overhaul_ch01_ch03_craft_validation.gd` 与 `.github/contracts/r19-boss-overhaul-ch01-ch03-craft.yml`，本地与 CI 均覆盖 Headless 及原生 OpenGL3（0 错误、0 泄漏）以及 Ch01–Ch03 Boss 回归套件与仓库全部静态门禁。
