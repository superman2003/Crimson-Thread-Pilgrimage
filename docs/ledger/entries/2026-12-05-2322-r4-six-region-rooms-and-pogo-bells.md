## 2026-12-05：六章双轨跑酷箱庭重排、去机械之字梯、厚石墩锚定与零伤害悬空下劈交互件 pogo_bells（WP-R4-3）

- **零伤害悬空下劈交互件 `pogo_bells` 与同步/异步零冲突挂载**：
  - `godot/scripts/pogo_bell.gd`（新建）& `godot/scripts/level_props.gd`：死守无陷阱世界铁律（六章 `hazards` 保持严格 `[]`、不入 `"hazard"` 或 `"pogo_surface"` 组、零碰撞体、零接触伤害、下劈不产出丝能防刷回血），新增独立 `"pogo_bell"` 交互组与区域容器 `"PogoBells"`（`process_physics_priority = 10` 自包含下劈检测并置位 `player.attack_pogo_paid = true`）；手绘实现六章主题悬吊造型（Ch1 青铜断钟舌 `bell_clapper`、Ch2 蒸汽铜阀灯 `valve_lantern`、Ch3 羊皮金页提灯 `archive_censer`、Ch4 绯蕊弹力棘花苞 `thorn_bud`、Ch5 黑曜余烬吊盆 `ember_brazier`、Ch6 白骨银冠风铃 `crown_chime`）及受 `DecorativeMotion` 管控的物理钟摆摇曳与回响光环；在 `level_props.gd:save_point` 首行（`should_defer` 前）幂等挂载全六章共 33 枚跳点，确保常规加载与后台分帧预构建（`world_staged_build`）树签名 100% 一致。
  - `godot/scripts/trap_free_world_validation.gd`：补齐六章 `Main.tscn` 与实机 `World.tscn` 下对全部 33 枚 `pogo_bells` 零陷阱归属、零碰撞体、重叠零接触伤害、上方无实心顶头遮挡（`>=144px` 净空）及实机下劈弹起刷新空中跳且零丝能产出的回归断言；同步合入三期 `141.4px` 单跳峰高收紧与 `chapter_terrain` 底面几何，校准各章双轨梁与跳点起跳/反弹净空。
- **Priority 1 — Ch01 苔钟庭五大核心房群双轨与厚石墩重塑（`demo_ch01_moss_bell_court.json`）**：
  - `entry_bell` + `moss_descent`：`pilgrim_stair_ledge` 向下加厚为 `76px` 古钟石台，架设 3 段 `one_way` 青铜钟梁（`eb_canopy_beam_a/b`、`md_loft_bough`）与 2 枚断钟舌跳点（`bell_eb_clapper`、`bell_md_clapper`），兑现开局断钟舌下劈连跃教学承诺且 100% 保留底部平走保底路线；
  - `hub_gallery`：1500px 中庭回廊架设 3 段错落 `one_way` 钟廊横梁（`hg_rafter_w/c/e`）与 2 枚吊钟跳点；
  - `moth_roost`：`mo_a/b/c` 保持顶面 `y` 不变向下加厚至 `84~88px` 石钟墩（兼顾 `>=64px` 深岩体体积与 `<=90px` `enemy_placement` 敌怪支撑台契约），上方增设 `mo_perch_w/e` 与双悬灯跳点；
  - `rust_approach`：架设连通 `gear_terrace` 且避让重怪 `E13` 生成净空的高空 `one_way` 齿轮栈桥 `ra_gantry_w/mid/e` 与香炉跳点 `bell_ra_censer`；
  - `broken_branch_altar`：`ba_pedestal` 向下加厚 `h:26 -> 88` 坐实 `ba_floor`，两侧增设 `ba_bough_w/e` 根架。
- **Priority 2 — Ch02～Ch06 重点平廊双轨化与无锁机械梯井去脚本化**：
  - `demo_ch02_rain_foundry_canal.json`：增设渡槽与水表回廊高空管桥猫道（`rd_overhead_beam`、`sl_overhead_beam`、`gg_pipe_catwalk_c/e`）及 8 枚阀灯跳点；将 `standpipe_shaft`（`sp01..sp20`，保留 `sp21..22` 契约段）与 `rain_curtain_gallery`（`rc01..rc09`，底端 `rc01` 避让 `tide_listening_cell` 出井跳线）重塑为“错宽单向猫道 + `66~78px` 厚检修石室台 + 井中连弹阀灯”四拍韵律；
  - `demo_ch03_saltwhite_archive.json`：在 `white_spine_hall`（`wsh_loft_a/b/c`）与 `inverse_page_gallery`（`inv_loft_a/b/c`，避让飞行怪 `E08` 悬停包络）架设羊皮书阁高路与 4 枚金页提灯跳点；
  - `demo_ch04_broken_string_greenhouse.json`：将 3780px 单层 `south_rootrun` 重塑为藤蔓空中高速路——8 段起伏 `one_way` `glassvine_bridge`（`sr_canopy_a..h`）串联 7 朵绯蕊棘花弹苞 `bud_sr_1..7`；
  - `demo_ch05_obsidian_pilgrim_road.json`：`base_road` 增设 4 段 `one_way` 余烬栈桥 `br_trestle_a..d` 与火盆跳点；`funicular_shaft` `shaft_bridge_f1..f8` 重塑为 3 座交错厚石站台（`68~84px`）+ 5 段错宽单向跳板 + 井中火盆；
  - `demo_ch06_silent_crown_core.json`：`echo_string` 3 块薄板向下加厚成 `80~88px` 纪念碑骨台；`ring_east` 与 `echo_rain` 架设虚空骨梁高路（`re_rafter_a/b`、`er_loft_a`）与 4 枚冠铃跳点；重塑 `crown_ribs` `rib_r1..r5` 宽厚韵律（保留 `rib_r6..r7` 不动）。
- **本地实测门禁（Python / Node / Godot 4.6.1，全部 0 失败 / 0 引擎报错）**：
  - Python & Node：`audit_platform_geometry`（1722 checks, 0 errors）、`audit_ability_ledges`（places=11, 0 errors）、`audit_map_uniqueness`（652 checks, 0 errors, 0 warnings）、`audit_stranding`（100 sets, 0 stranded）、`audit_shortcut_bypass`（256 subsets, 0 bypasses）、`test_trap_free_world`（7 tests OK）、`npm run test:map-quality`（PASS）、`npm run test:campaign`（PASS）、`audit_export_contents`（524 reachable, 0 errors）、`build_ledger.py --validate`（`LEDGER_FILES_OK`）、`ci/contracts.py lint`（180 contracts, 0 errors）；
  - Godot 4.6.1：`trap_free_world`（365/365 PASS）、`six_region_route_redesign`（1213/1213 PASS）、`ability_ledges`（59/59 PASS）、`rest_point_safety`（398/398 PASS）、`shrine_exit_routes`（34/34 PASS）、`world_route_walk`（26/26 PASS）、`first_court_experience`（486/486 PASS）、`rain_foundry_experience`（366/366 PASS）、`salt_archive_experience`（185/185 PASS）、`greenhouse_experience`（202/202 PASS）、`obsidian_experience`（209/209 PASS）、`silent_crown_experience`（429/429 PASS）、`all_chapters_demo`（6/6 PASS）、`world_material`（3702/3702 PASS）、`world_staged_build`（198/198 PASS）。
