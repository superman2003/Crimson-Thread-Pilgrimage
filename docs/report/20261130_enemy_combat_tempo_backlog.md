# 全敌人动作节奏待升级：先把回身、出手和反击窗口做清楚

对应 [#728 对标报告的 B4 敌人预警与转身、C7 首领与关键事件](20261129_game_feel_benchmark.md)。这是**待升级与验收清单**，不是“所有敌人都已复现同一问题”。按正式战斗录像，已复现绯线执剪者二阶段跃转双剪落地后，缄已在背后、Boss 却仍朝旧方向约 69 帧（60 Hz，约 1.15 秒）才回身。空等会像模型没反应，不像重型首领在蓄势或露出破绽。其它敌人按下面的名单和场景逐个测，不能照搬同一个时钟。

## 每个敌人都要过的四个接缝

| 接缝 | 用同输入记录什么 | 修正优先顺序 |
| --- | --- | --- |
| 落地、停步、转身 | 真实落地/停步帧，玩家首次明确换边，脚下重心/可见朝向首帧，直到面向新目标。测近身过人、跨身、边界和反复过中线。飞行用扑空后的减速、折返、悬停替代落地；固定敌人看炮口、目光和射线，不要求挪位。 | 先修落地仍挂空中姿势、无声空等、脚滑、瞬间翻整张图。备战可合理回头；已经承诺方向的攻击不能跟着玩家扭碰撞。 |
| 预警到命中 | 预警第一帧 → 承诺方向 → 首次实际伤害 → 接触结束；按正常跑、扑、跳、闪身和出招时机比，不只比双方移速。测禁用闪光、重叠和开关声音。 | 先让姿态与危险方向对齐，再逐招调节压迫感。重击/蓄力允许慢；敏捷、追击角色要有快招，但不能无预警命中。 |
| 收招到再行动 | 命中或扑空后，记录着地、脚/翼稳住、读回玩家、能受反击、再可出招的时刻。分开“仍有表现且可罚”的收招和无信息的空窗。 | 剪掉空等，不抹掉玩家奖励。避对一次应能反击、离开或在适当窗口治疗。提前回身不等于提前造成伤害。 |
| 角色定位与组合 | 单挑、同类成群、精英带普通怪、窄地/坡面/台边/低光；记录预警是否被盖、同一招是否重复扣伤及受击中下一招是否仍可读。 | 普通近战和快速骚扰先制造短节拍；重型/守门制造换位，飞行改变空地压力，远程迫人移动，召唤/复刻要可区分来源。禁用“全员提速、加血量、加伤害或加特效”来假装更难。 |

每种、每招至少保留「正常靠近」「过身/扑空」「可反击或退出」三条观察；实际被遮挡或发生异常的布置都另行复验。通过要看画面里的可见动作与实际判定同时正确；经过实测无问题的条目也单独标记，不为凑数修改。

## 六位主线 Boss：逐招、逐阶段、逐方向

| Boss | 首批观察，除明确标记外均待测 |
| --- | --- |
| 苔钟守母 `boss_01` | 落地波后的扎稳与回身；绕背是否读得懂下一次威胁；冲向边缘还能否给清晰的反击窗。 |
| 绯线执剪者 `C2_B01` | **已复现**跃转双剪落地后旧朝向拖延。先校准着地、回身与反击间距，再分别比近剪、跨线与结阵，不一刀切提速。 |
| 灰冠螳将 `C3_B01` | 三拍连招逐拍区分真假接触和结束；跨身后检查回剑、下一拍承诺方向及最终可罚窗口。 |
| 铜根主教 `C4_B01` | 根系/空中威胁前摇与主体换位可分辨；远离危险后不会出现空站，也不让远程效果掩掉接地。 |
| 镜池新娘 `C5_B01` | 闪移告知的落点、实际转向和再出手一致；主体与残影读法不混，后撤给明确空档。 |
| 百钥守门人 `C6_B01` | 多阶段的姿态转接、方向承诺、门/轮的危险与主体动作分层；逐阶段保留可罚窗口。 |

另外覆盖试炼、陪练、重战等可玩的变体。共享同一套动画不算变体已验；只要场地、血量、步法、招式或时钟不同，就至少抽取不同的实际遭遇。首领完整验收须录像或日志覆盖进门、各阶段、正常战斗、掉落和离场，不用定位测试替代。

## 普通、精英和复刻敌人：40 种主线类型、85 个配置出场位

类型和数量取游戏正在读取的六区正式 `enemy_spawns`，不是图库里有图即可。下面每个类型都是待走查键，同种在窄地、开阔、群战中的布置仍要抽查；新增敌人或独立变体必须补行。首批顺序：苔钟庭地面/飞行例、铸雨渠水轮骑士和扑击例，再按六区补全；先证实规则有效，再移植到其它类型。

| 区域 | 布置数 | 待走查类型（按运行 ID，含重型、精英和变体） |
| --- | ---: | --- |
| 苔钟庭 | 14 | `moss_larva`、`spore_bellmaker`、`bronze_moth`、`gear_sentinel`、`corridor_heavy`、`bellroot_acolyte` |
| 铸雨渠 | 15 | `pipe_thrower`、`waterwheel_knight`、`rust_diver`、`drain_leech`、`bell_mote`、`valve_crawler`、`rain_censer_mote` |
| 盐白书库 | 14 | `salt_bookmite`、`index_scribe`、`page_duelist`、`wax_lancer`、`erasure_bailiff`、`summoned_page` |
| 断弦温室 | 14 | `vine_crawler`、`root_cage_hunter`、`wax_bee`、`thorn_sentinel`、`pollen_lutist`、`thorn_bloom_mote` |
| 黑曜巡礼道 | 14 | `obsidian_spearman`、`phase_censor`、`pilgrim_chariot`、`silent_bugbler`、`kneeling_crossbowman`、`ash_banner_imp`、`obsidian_bellwheel` |
| 无声王冠 | 14 | `echo_waterwheel_knight`、`echo_moss_larva`、`echo_thorn_sentinel`、`echo_contract_scribe`、`falling_clapper`、`delayed_shadow`、`echo_pilgrim_commander_minor`、`isotope_lumen` |

## 主线地图精英：85 处出场中的 10 个独立验收点

这 10 处已经包含在上面的 85 个主线布置中，不计为额外出场。用 Godot 4.6.1 的生产初始化核对：每个精英都是 4 HP，且各有一个额外的不可格挡招式。带星号的四招不在下方可选遇敌清单中；同种普通怪或可选房间不代替这里的路线和地形。

| 章节、房间与配置坐标 | 出场 ID / 类型 | 精英额外招式（不可格挡） | 当前状态 |
| --- | --- | --- | --- |
| 苔钟庭 · 锈冠前庭 (4240, 3860) | `E13` `corridor_heavy` | 连环震地 `heavy_elite_quake` | 待专门实跑 |
| 苔钟庭 · 齿轮平台 (5010, 3840) | `E14` `gear_sentinel` | 齿轮旋矛 `gear_elite_spin` | 待专门实跑 |
| 铸雨渠 · 水轮竖井 (4900, 4530) | `E11` `waterwheel_knight` | 轮盾滚袭 `wheel_elite_ride` | 原房间复现重复扣血；[修正 #773](https://github.com/superman2003/Crimson-Thread-Pilgrimage/pull/773) 已按同一套输入实跑，尚未合入 |
| 盐白书库 · 盐门步道 (3700, 2708) | `E13` `erasure_bailiff` | 断契回斩 `bailiff_elite_sweep` | 待专门实跑 |
| 盐白书库 · 二层阅览廊／秘阁暗格 (1665, 1678) | `E14` `page_duelist` | ★ 千页连刺 `page_elite_flurry` | 待专门实跑 |
| 断弦温室 · 根须南廊 (2290, 2418) | `E02` `root_cage_hunter` | 根笼囚网 `cage_elite_snare` | 待专门实跑 |
| 黑曜巡礼道 · 山根古道 (1990, 2732) | `E02` `pilgrim_chariot` | ★ 回转战车 `chariot_elite_drift` | 原房间实跑，见到精英招生效；正常闪避与反击，满血首胜 |
| 黑曜巡礼道 · 旗桥 (2110, 686) | `E12` `obsidian_spearman` | 跃空贯地 `obsidian_elite_impale` | 待专门实跑 |
| 无声王冠 · 雨渠回声室 (4780, 1140) | `E01` `echo_waterwheel_knight` | ★ 回响双轮 `echo_wheel_elite` | 待专门实跑 |
| 无声王冠 · 黑曜回声室 (1715, 2212) | `E08` `echo_pilgrim_commander_minor` | ★ 号令枪阵 `minor_elite_rally` | 待专门实跑 |

野战动作矩阵每种敌人只保留一个运行实例；如果选中普通版，会跳过精英专属招式。矩阵通过不能替代这十处的记录。对照时看逐招日志或另外采一条实际精英路线，记录起手、有效段、收招和换边。

[精英独立回归 #772](https://github.com/superman2003/Crimson-Thread-Pilgrimage/pull/772) 已按章节、出场 ID 和专属招式分别验证六区 10 招，本地 102 项通过。在该分支可运行 `python3 tools/run_godot_regressions.py --suite enemy_move_matrix_elite`。它在标准试验场测试，不替代对 10 个原房间的实跑、换边空间或镜头验收。

- 铸雨渠 E11：从正常取得的渡槽钟龛进入实际水轮竖井，旧版同一次滚袭的招式与身体接触分别扣两格。修正候选用同一套输入从四格降为两格，首轮前摇、出手、收招开始仍在同一帧，下一次独立滚袭仍扣两格。此结果只覆盖实际主线 E11，不算下方猎物 `CH02_H1` 已实跑。
- 黑曜巡礼道 E02：从正常取得的温室主教胜利存档进山根古道。先有一次从右侧贴身的打法失败；另一次从左侧在前摇末段撤离，等回转战车与普通冲锋收招后反击。两次精英招都完整出手，用四次反击击倒 4 HP 战车，零受伤、零死亡，取得 8 枚普通掉落和 30 枚精英首胜。失败回合的三次受伤分别发生在不同招式轮次，未验证到水轮同类的同次生效重复扣血，未改战车数值。此结果只覆盖这一原房间，不代表手柄、新玩家或全流程验收。

## 可选挑战：9 场、14 个额外精英出场位

这 14 个出场位来自六区正式配置的 `optional_challenges[*].enemies`，由[可选挑战运行时](../../godot/scripts/optional_challenges.gd)在启动挑战时生成，不包含在上面的 85 个主线出场位中。两份清单合计 99 个出场位，不含另列的六位主线 Boss。相同敌人 ID 类型不代表相同遭遇：精英双怪、猎物血量覆盖和可选 Boss 分开验，不用普通版通过替代。

| 区域与遭遇 | 挑战 / 房间 ID | 精英出场 ID、敌人类型与实战血量 | 推荐对照场景 | 状态 |
| --- | --- | --- | --- | --- |
| 苔钟庭 · 冠隙试炼 | `ch01_crown_nook_trial` / `crown_splinter_nook` | `CH01_N1` `corridor_heavy`（实战 4 HP）；`CH01_N2` `gear_sentinel`（实战 4 HP） | 双精英交错、绕背与出招遮挡；验证不可格挡连环震地 `heavy_elite_quake`、齿轮旋矛 `gear_elite_spin` | 待实跑 |
| 铸雨渠 · 配重试炼 | `ch02_counterweight_trial` / `counterweight_niche` | `CH02_N1` `pipe_thrower`（实战 4 HP）；`CH02_N2` `rust_diver`（实战 4 HP） | 投掷预警与潜跃落地重叠、各自的反击窗 | 待实跑 |
| 铸雨渠 · 渠影追踪 | `ch02_canal_shadow_hunt` / `drowned_archive_pod` | `CH02_H1` `waterwheel_knight`（实战 16 HP，配置 9 HP） | 追踪两条线索后，单独验证 16 HP 骑士的冲锋、回旋刃、换边和精英专属不可格挡轮盾滚袭 `wheel_elite_ride` | 两条线索实跑并入档；猎物未进场 |
| 盐白书库 · 封蜡库余响 | `ch03_wax_optional_boss` / `wax_seal_vault` | `CH03_OB1` `erasure_bailiff`（实战 18 HP，配置 10 HP） | 用普通敌人精英分支生成，单独验证收招、重试和不可格挡断契回斩 `bailiff_elite_sweep` | 实跑首清并入档；主动命中窗口另验 |
| 断弦温室 · 蜂蜡试炼 | `ch04_beeswax_nook_trial` / `beeswax_nook` | `CH04_N1` `thorn_sentinel`（实战 4 HP）；`CH04_N2` `wax_bee`（实战 4 HP） | 地面与空中预警能否分开，扑空后方向是否可读 | 实跑失败后重试首清并入档 |
| 断弦温室 · 根网追踪 | `ch04_root_cage_hunt` / `root_vault` | `CH04_H1` `root_cage_hunter`（实战 16 HP，配置 9 HP） | 确认追踪触发后，验证不可格挡根笼囚网 `cage_elite_snare` 的空隙与近身反击 | 待实跑 |
| 黑曜巡礼道 · 军墓试炼 | `ch05_war_graves_trial` / `war_graves` | `CH05_N1` `obsidian_spearman`（实战 4 HP）；`CH05_N2` `ash_banner_imp`（实战 4 HP） | 近战进逼与灰旗叠加；单独验证不可格挡跃空贯地 `obsidian_elite_impale` | 待实跑 |
| 黑曜巡礼道 · 灰旗追踪 | `ch05_ash_banner_hunt` / `ash_pit` | `CH05_H1` `ash_banner_imp`（实战 16 HP，配置 9 HP） | 使用默认精英配置，无额外专属招；区别于军墓成对遭遇，单独测追击、绕背与收招 | 待实跑 |
| 无声王冠 · 钟舌试炼 | `ch06_bell_tongue_trial` / `bell_tongue_vault` | `CH06_N1` `falling_clapper`（实战 4 HP）；`CH06_N2` `echo_moss_larva`（实战 4 HP） | 坠落与地面扑击重叠时，首伤与危险来源是否可读 | 实跑首清并入档 |

实战血量按[敌人精英初始化](../../godot/scripts/enemy_lifecycle.gd)计算；这批取配置血量（未覆写时默认为 2）× 1.75 并向上取整。已用 Godot 4.6.1 加载正式配置，对全部 14 个敌人执行生产初始化，核对精英身份、血量和额外招式。这仅验证生成属性，不替代进场、受击、反击、重试和奖励的实跑。

`渠影追踪` 的实际线索分别位于 `wish_board_landing` 和 `gauge_gallery`，目标在 `drowned_archive_pod`。测试从正常发现线索开始，记录入场、失败重试与完成奖励；只改有证据的动作，不因精英血量不同就整类提速。上述 9 场是六区数据中这组可选挑战的完整清单；独立陪练或重战仍按上节另验。

### 2026-12-01 可选遭遇实跑

- 从正常取得的盐白存档进封蜡库，按 F 唤出 18 HP 执达官，观察其断契回斩起手并用普通攻击首清；此次未死亡。实得 60 碎钱和一份封蜡账册证据，清关与奖励已落盘；起手被打断，不能拿这次首清当作不可格挡命中窗口的完整验收。
- 蜂蜡试炼第一次败退。用当次死亡后保存的文件重进，正常再敲钟、打倒地面哨卫和飞蜂，取得 30 碎钱和一份蜂蜡余响证据；重试未再次死亡。记录了地面环刺/刺墙以及飞蜂扑击/飞针的动作切换，不等于每一方向的命中都已覆盖。
- 从正常取得的王座前廊存档绕到钟舌库，按 F 启动坠钟与回声苔虫。实际打过震波与潜掘阶段，首清零死亡；实得 30 碎钱和一份钟舌余响证据，重进后仍保留。尚不等于全方向命中或每招都完整执行。
- 铸雨渠沿正常路径在同一份已获得冲刺的存档里取得两条残迹；已进入档案舱上层，未触发猎物战。另有 354 项可选挑战机制回归（定位夹具）通过；它覆盖清关奖励、持久化与禁止重复领取，不能替代进场和实战。

## 怎么关项

- 单条使用「敌人 ID / 区域+房间 / 关键动作 / 旧版落地→可见转向、前摇→首伤、末击→下一可行动 / 修改 / 对照输入和版本 / 回归 / 状态」。状态用：待测、已复现、已修待实玩、技术通过、真人及设备通过；不要用一个总勾覆盖它们。
- 每次只挑同一类有证据的几条改，缩或延每招各自的拍点。录正常速度和慢放同输入 A/B；核心用关闭音效、紧凑画面、减弱闪光再看一次。原来使用的碰撞、窗口或移动若改变，应在差异中列明、用无误判的旧版负例做对照。
- 覆盖旧 [Boss 状态/选招测试](../../godot/scripts/boss_behavior_validation.gd)、[前三区 Boss 命中窗口](../../godot/scripts/boss_move_matrix_validation.gd)、[后三区 Boss 命中窗口](../../godot/scripts/boss_move_matrix_late_validation.gd) 和[小怪动作衔接](../../godot/scripts/enemy_motion_transitions_validation.gd) 相关回归。在仓库根目录运行 `python3 tools/run_godot_regressions.py --suite enemy_motion_transitions --suite enemy_move_matrix --suite enemy_move_matrix_mid --suite enemy_move_matrix_late`，同时检查小怪衔接与六区实际招式窗口；主线 Boss 用 `python3 tools/run_godot_regressions.py --suite boss_behavior --suite boss_move_matrix --suite boss_move_matrix_late` 检查选招、阶段与命中窗口，封蜡库精英另行走查。真人首次识读先看能否说清攻击方向、躲法和反击点；实际设备再测帧节奏、操作与声音，不用云回放替代。无人或无设备时明示未过。
