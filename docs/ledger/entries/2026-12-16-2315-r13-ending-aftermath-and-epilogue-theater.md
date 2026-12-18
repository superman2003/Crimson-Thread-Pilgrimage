## 2026-12-16：三结局钟龛余韵雕像与手札终幕剧场雕饰升级（WP-R13-5）

- 升级六城钟龛旁的三结局世界余韵雕像（`godot/scripts/ending_aftermath_scene.gd`），以紧凑非抗锯齿哥特建筑与器物绘制（每类少于 50 图元、零粒子节点、保留 `z_index = -2` 与 `DecorativeMotion` 契约）替换原简笔线段：
  - `bells`（归钟·金）：尖拱钟亭石座与横梁钟轭、带冠环与下唇亮缘的锻铜摆钟与钟舌、多层淡出金色泛音弧及上升钟尘微光。
  - `barrier`（断冠·绯）：猩红缝线铁链束缚且带发光裂隙的静止铁钟、阶梯錾石海堤与铁质拉结扣、海堤足部呼吸起伏的暗潮浪脊与绯光浮沫。
  - `names`（重织·青）：锻铁尖顶观灯宣读架、悬垂青白微光巡夜灯、带黄铜角铆的铭刻石板轮值牌与 6 条铭文名牌（当前轮值行伴提灯光标微粒）。
- 新增 `godot/scripts/ending_theater_chrome.gd` 并接入 `godot/scripts/ending_story_desk.gd`，升级全屏手札尾声与演职员剧场：
  - 升级三结局冠徽（`EndingCrownEmblem`）为多环哥特彩窗与花丝徽章（共鸣钟亭玫瑰窗、猩红缝潮封印、星夜轮值星盘）。
  - 在幕布与手札框挂载非拦截雕饰层（`EpilogueCurtainMotes`、`ManuscriptFolioFiligree`、`CreditsChapterDivider`），提供遵循 `DecorativeMotion` 降动效冻结的宿命微尘、手札双线角花与翻页火漆进度珠、结算栏黄铜火漆徽框及演职员表鎏金章节分隔符；保持全部交互阶段（`preview` / `epilogue` / `credits_roll`）、同档异途瞻仰只读性、焦点契约及 `1280x720` / `960x600` / `960x540` 视口适配不变。
- 新增 `godot/scripts/r13_ending_theater_craft_validation.gd` 与合同 `.github/contracts/r13-ending-theater-craft.yml`，并通过 Headless 与原生 OpenGL3 图形验证、既有结局与致谢回归及 UI 色板/字号/间距/粒子预算检查。
