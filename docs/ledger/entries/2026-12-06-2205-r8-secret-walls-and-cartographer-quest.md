## 2026-12-06：三段受击碎裂伪装暗墙、去 46px 剧透光圈与制图师 950px 吟唱纸页寻路升级（Wave C R8-5 / W04·U03·S03）

- **三段受击碎裂伪装暗墙与前景柔和揭幕（`godot/scripts/breakable_secret_wall.gd`、`godot/scripts/level_region_build.gd`）**：
  - 新建 `BreakableSecretWall`（`Area2D`，`collision_layer = 0`，严格不入 `hazard` / `pogo_surface` 组），并在 `level_region_build.gd:spawn_hidden_route_clues` 为全部 8 处计划隐藏入口自动挂载配对的 `SecretWall_<clue_id>`，按 `ch01..ch06` 区域特征渲染苔石（`moss_stone`）、铆钉锈铁板（`rusted_iron`）、盐白书架夹层（`bookshelf_seam`）、盘根树皮（`gnarled_bark`）、黑曜石砖（`obsidian_brick`）与王冠金丝浮雕（`crown_filigree`）伪装墙面及 `ForegroundCurtain` 前景遮罩。
  - 支持玩家普攻挥砍（`attack_hitbox`）、飞针/投射物（`tri_pin` / `hook_throw` / `player_combat_effect`）与绯线技能（`cast_selected_skill`）命中反馈：第 1、2 击触发墙体微震、分层裂纹加深、对应材质碎屑飞溅与闷响回声；第 3 击彻底崩塌破墙、柔和渐隐前景遮罩揭开暗道，并原子写入 `story_flags["secret_wall_broken_" + clue_id] = true` 持久化保存；玩家未挥刀直接挤入时前景伪装半透明让路且不误授破墙标记，100% 兼容既有步行进入回归测试。
- **移除 46px 同心发光大圆环剧透（`godot/scripts/hidden_route_clue.gd`）**：
  - 删除 `hidden_route_clue.gd` 中直白暴露秘密入口的 4 层 `46px` 同心 `draw_circle` 大光圈，重绘为内敛的深色石缝凹槽背衬、细微缝隙微光、错位材质肌理与若有若无的气流微尘，保留观察探索乐趣并完整兼容 `DECORATIVE_MOTION` 与视线遮挡判定。
- **制图师 950px 吟唱声源信标、盐墨纸页路引与底图骨架草稿（`godot/scripts/cartography_runtime.gd`、`godot/scripts/survey_map_knowledge.gd`、`godot/data/cartography_sellers.json`、`godot/data/ui_en_journal.json`）**：
  - 对标《丝之歌》莎克拉寻路体验：未购买当前区域底图时，在制图师所在房间及邻近 `950px` 范围内激活 `CartographerChantBeacon`（三音阶清亮吟唱空间声源与金色声波脉动环、听者侧方向共鸣弧）与 `CartographerPaperTrail`（沿附近可行走平台与连通走廊散落的盐墨纸页与金粉足迹），购得底图瞬间静默信标并收起路引纸页。
  - 在 `cartography_sellers.json` 为六区制图师补齐 `trunk_hint` 主干草稿提示（同步补全 `ui_en_journal.json` 英文译文），在 `survey_map_knowledge.gd` 与 `cartography_runtime.gd` 新增 `trunk_hint`、`chant_proximity`、`sense_cartographer_chant`、`draft_trunk_links` 查询接口及已购羊皮纸底图上的 `SurveyDraftLinks` 手绘通道草稿连线（绝不泄露未发现隐藏房）。
- **专项契约与门禁验证**：
  - 新增 `godot/scripts/secret_walls_cartographer_validation.gd` 与 `.github/contracts/r8-secret-walls-cartographer.yml`，通过专项验证套件、`hidden_routes`、`ch06_hidden_route`、`decorative_motion`、`cartography`、`cartographer_trade`、`survey_map_knowledge`、`world_map`、`map_control_layout`、`trap_free_world` 回归及静态契约/台账/颜色/翻译门禁。
