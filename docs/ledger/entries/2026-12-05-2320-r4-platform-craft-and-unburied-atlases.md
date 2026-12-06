## 2026-12-05：抢救被活埋手绘平台贴图、双端盖等比防压扁、四层建筑工艺与 GL Compatibility 受光体积材质（WP-R4-1）

- **拯救 206 块被活埋的实心手绘石台与降低厚石墩岩芯阈值（`godot/scripts/flat_map_art.gd`）**：
  - 修复实心石台（`family_variant == 2`）图层倒挂事故：将 `RegionalStoneFace` 退至 `z_index = -5` 并改为 6/8 顶点内缩斜切多边形（消除左右 90° 刀切豆腐块直角）；将 `AuthoredFloor` 与 `AuthoredCeiling` 退至 `z_index = -4` 内缩梯形衬底；将手绘 `_slice` `Sprite2D` 提至 `z_index = -2`，使六大章节 `platform_atlas.png` 手绘雕饰完整呈现在最前表面。
  - 将厚平台深腹岩芯阈值从 `dimensions.y > 140.0` 降至 `dimensions.y >= 64.0`，使 `64~120px` 厚石墩自动铺设带倒角的沉稳体积岩腹。
- **双端盖等比裁切（Split-Cap Anti-Squash）与解锁六章闲置手绘格（`godot/scripts/flat_map_art.gd`）**：
  - 核验全部 6 张 `1536×1024` `platform_atlas.png` 非空像素边界后，将每章 `LEDGE_FAMILIES` 扩容至 `[0, 1, 2, 3, 4, 5, 8, 9, 10]`（9 格），释放钟拱、格栅滴水槽、三联齿轮、叠册书台、哥特牛腿、巨叶花架、战旗石梁与肋骨拱台等闲置手绘格。
  - 彻底消灭 `< 0.50×` 横向条形码压扁与宽台尾段畸变：窄/中平台采用左右双端盖等比裁切拼接，宽台采用双端盖加均分中段等比拼接，确保所有平台切片 `scale.x >= 0.50` 且纵横比稳定落在 `0.85..1.18` 自然区间，同时 100% 保持 `platform_choice()` 确定性签名、`flip_h` 一致性与流式驻留重建零差异。
- **静态缓存六区体积受光着色器（`godot/shaders/platform_craft.gdshader`）**：
  - 纯 GL Compatibility（零屏幕纹理采样）实现平台 `Sprite2D` 顶部 4~7px 冷暖天光边缘高光（Sky-Rim Highlight，保留深墨手绘勾线不被冲白）、中腹微对比笔触锐化、底部约 35% 体积环境光遮蔽压暗（Belly AO）及低频世界坐标明暗微差；按六区 `theme` 静态复用 6 份 `ShaderMaterial`，零每平台材质分配。
- **四层平台建筑工艺与六区单向台镂空底架（`godot/scripts/platform_architectural_craft.gd`、`godot/scripts/flat_map_art.gd`）**：
  - 新增零子节点、零 `Polygon2D` 的自定义 `_draw()` 节点 `PlatformArchitecturalCraft`（`z_index = -1`），按六区绘制可站顶面踩踏微浮雕（碎苔石牙、铆钉湿钢唇、鎏金书脊边、盘根嫩芽、黑曜碎刃、白骨金丝冠沿）、端头包角牛腿收口、拼接缝键石/铁箍以及严格限深（`<= 30px`）的牛腿腋下标志性小垂饰（铜铃栓、滴水阀栓、封印书签丝带、花苞卷须、焦黑铁环、绯红短穗）。
  - 升级 `OneWayLedgeGrammar`（严守 `z_index = -2 < WalkableEdge(-1)`、零子节点、不重绘顶线、`one_way` 平台递归零 `Polygon2D` 及 `glassvine_bridge` `underside_depth < 0.55 * h` 避让 `TreeCrownBranchFlex`），赋予六章截然不同的镂空底架工艺（苔庭铜箍拱肋、铸雨铆接桁架、书库哥特镂空托架、温室有机双藤肋、黑曜锻铁斜撑、王冠镂空骨肋）。
- **门禁回归与新契约（`godot/scripts/world_material_validation.gd`）**：
  - 新增平台 `Sprite2D` 不被石核/石缘埋没 Z 序断言、`scale.x >= 0.50` 与 `0.85..1.18` 纵横比防压扁断言、静态 6 份 `ShaderMaterial` 缓存断言、`PlatformArchitecturalCraft` 零 `Polygon2D` 与垂饰限深断言、`>= 64px` 厚墩斜切岩腹断言及六区 `OneWayLedgeGrammar` 差异化工艺断言；本地实测 `world_material`、`world_rim`、`world_platform_streaming`、`parallax_layout`、`first_court_experience`、`greenhouse_experience`、`rain_foundry_experience`、`silent_crown_experience` 与 Python 导出/台账/合同静态门禁全部 0 失败通过。
