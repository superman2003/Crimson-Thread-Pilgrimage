# 升级任务台账：以可玩验收为完成标准

> 本文件由 `tools/build_ledger.py` 生成，请勿直接修改。新增记录：在 `docs/ledger/entries/` 新建 `YYYY-MM-DD-HHMM-主题.md`；更新状态：改 `docs/ledger/status/<编号>.md`。说明见 [docs/ledger/README.md](ledger/README.md)。

## 任务状态（46 项）

| 编号 | 当前证据 / 状态 | 下一验收交付 |
|---|---|---|
| W00 | 持久宿主/固定坐标/首区目标区分帧已有证据；#87玩法计划分帧已入main；#88路线清单worker交接与五通道/事务整合；到达时可见岩体几何按地区保存并拆成两个构建作业，最慢构建作业中位 25→12ms（`world_rim`，11-13）；敌人生成按区只解析一次平台，ch01 尖峰 52→约15ms（#670，11-15）；共享洞口与邻区驻留阶段 0–6（126 字段盘点、阶段 1 容器、阶段 2 区域状态、阶段 3 隐藏构建、阶段 4–5 五通道无遮罩交接、阶段 6 洞口保留来路画面）均已落地；离区贴图与帧缓存驱逐实现六区遍历有界驻留（`world_residency_inventory`，11-26 `G-01`）；切房路线查询消除 293 KB 深拷贝（11-26 `G-13`）；全跨区步行通路泛化入场方向指示与远距门牌降权（12-04 `#728 C1/C2`） | 阶段 7 共享物理洞口与相邻区域驻留真机长跑验收、真实 GPU 显存／帧时间与长期稳定性（T04） |
| W01 | 有分叉与成对入口原型；第二新档按 C1→C2→C3→C5→C4→C6 的另一顺序以正常输入推进到王冠区，取得王冠共鸣并回访 R 工房（T04，11-06）；捷径与能力门全图审计证明 256 种能力组合下无绕门（W05） | 两种顺序完整通关（最终 Boss 与结局）；第一顺序后三地区的真实按键连续路线 |
| W02 | 六区原有房间均已有独立镜头与遭遇子项（第五区 #53、第六区与20工房镜头 10-15、第六区遭遇 10-18）；20工房均为专属布局，每间除证物记录与碎钱外再给一片永久容量碎片（12 间心结碎片、8 间纺锤碎片，四片成一件，11-09）；铸雨渠上闸口至渡槽钟龛重排主路、检修井踏板与短槽回攀（326 项）。六区主路、支路与回程再重排，涉及 107 个平台，单向踏板无站立空间 8→0。后续修正前两章钟龛分岔与低顶通路，原生与无头走测各通过 79 项（11-22） | 所有地区的完整用途与奖励循环、挑战分布、工房逐间复核和带伤害自然游玩验收 |
| W03 | 20 工房原型（16 回访＋4 练习）；正常取得突进→静靴回访与独立读档回放（20261024）；工房入口按 F 可选中（`interaction_reach`） | 其余能力取得点到回访目标的连续路线（T04） |
| W04 | 八处入口观察需可见且视线未被真实或未驻留地形挡住；150ms 复查预算，成功保存后独立横幅保留观察文字（[11-02 报告](report/20261102_w04_visible_clue_observation.md)）；按能力取得顺序，100 种可取得的能力组合下，每个能到的房间都能回到钟龛（`audit_stranding`）；钟髓密室左右两侧加了同样需要棘线下劈的门，无能力时四面封闭、取得后可走出（`marrow_cell_entry`） | 可选奖励与自然发现体验（T04） |
| W05 | 远侧捷径与升降原型；已知钟路回访只列实际安坐过的钟龛（20261027），快速旅行不能绕过能力门；`audit_shortcut_bypass` 证明 256 种能力组合下 12 条捷径都不绕能力门，并给出各捷径节省的房间步数 | 通勤实际秒数实测、升降设施实机手感（T04） |
| A01 | 八能力运行时原型；能力分类与旅记查阅（20261026 报告）；能力门现场图标与靠近显示所需能力名（`ability_gate_signs`）；可破地面受普通攻击会开裂（`fragile_gate_crack`）；门与传送门依赖永久能力；钟壳格挡不是必经钥匙；新增 11 处工房外用途：双线跃 3 处奖励、回声钩索 1 处吊龛与 2 条索道、王冠共鸣 2 处封板与 3 口回程旧钟；旧钟共鸣后永久开路并各给一份旧事记录，保留六份主线证词与结局条件；静态能力组合/困死审计、真实输入与拾取/动作/存档测试由 `ability-ledges` 合同覆盖；两套生成器重跑一致 | 启用与取消、碰撞逐项人工实机验收；门牌美术统一（V01）；新增路线的自然探索与手感纳入 T04，不以局部夹具代替完整通关 |
| A02 | 输入缓冲、观察/Boss锁、前四地区房间镜头及普通跳Y稳定/竖井落点视野已有定向证据；第六区 15 间主房与工房的镜头切换、第五区抵达镜头保持由 `ch06_workshop_experience`／`obsidian_experience` 验证；切房查询已消除 293 KB 路由深拷贝（11-26 `G-13`）；盲落点镜头预览（`#728 B6`）已推广至全六区高落差井口与盲落出口（11-30／12-04）；人工体验待验收 | 第五区与全区逐房构图、直连门口与升降笼井道平滑衔接、能力组合与真实移动落点人工验收（T04） |
| C01 | 动作缓存/敌人生命周期及克制普攻接受命中反馈有定向证据；关卡地刺及其反弹面已撤除，普通战斗命中继续回归；普攻与掷钩收招可被跳跃／冲刺取消，欠下的收招还清前不能再出手；线术保留完整收招；掷钩与普攻共用输入缓冲；技能收势末段冲刺与平 A 命中后线术输入不丢失（12-01／12-03）；近战单挥顿帧去重、全招式来刃交集火花落点与战斗钩索精确触点（11-30／12-04 `#728 B3/B5`）；飞行俯冲与多束扇面小怪前摇方向预警泛化（12-04 `#728 B4`）；全地面前冲／弧跃碰边受阻即收招与同招单次受击回执收口（12-04） | 收招与缓冲参数及整体战斗手感（T04） |
| C02 | 三契印各自疗伤方式（快缝可空中／承力缝回两格半损／校录缝低耗），打断按比例退还，`seal_identity` 实测；开伤害下六位 Boss 两阶段的真实恢复窗口内三种疗伤都能完成（`boss_heal_windows`(_late)：快缝 88%、承力缝 74%、校录缝 71%；93 次真实受击打断的绯线结算全部符合契印规则） | 盐白契约判官突进下承力缝约半数被打断，是否需要更长空档由人工试玩判断（T04） |
| C03 | 冷却改为收势锁（0.5–1.0 秒，控制 2 秒），绯线为主要限制；`validate_thread_skills` 与 `seal_combat` 实时连放验证；`combat_input_events` 键鼠/手柄真实事件逐动作施放、松键与受击打断、重映射 | 人工手感与不同手柄型号映射 |
| C04 | 六个线术各有两个互斥校习方向，练熟后在工匠处选择，可付全价改选；方向改变实际招式参数 | 实机手感与方向取舍是否均衡（T04） |
| E01 | 三契印攻击、疗伤与机制均由目录驱动且互不相同；切换中途结算、无残留由 `seal_identity` 验证 | 实际打法差异及切换无残留（自动检查已有，真实流程与人工验收未做） |
| E02 | 四件主战具有真实练习与适合遭遇；钟龛补给支持按旅途显式记住／读取顺序与份数，读取按当前缺额重报价格，不自动购买或追加新解锁战具（[11-02 报告](report/20261102_e02_saved_resupply_plans.md)） | 自然游玩的补给节奏、实体手柄与价格取舍（T04） |
| E03 | 三契印全部合法铭饰组合已枚举审计（回能、疗伤、倍率边界）；练针架回能不可带走 | 实机构筑手感与收益取舍（T04） |
| E04 | 地区材料用于校习方向；工匠用挑战证据作图样制作四件战具扩容（各 +1）与三件槽位零件：行旅承力扣（第三行旅槽，需雨铸匠修好铜徽章）、战斗承力扣（第三战斗铭饰槽，织线学徒，图样渠影爪痕）、线技绕轴（第二线技槽，蜂蜡商人，图样蜂蜡余响）；旧存档按“零件规则版本”保留已有槽位；拒绝与存档失败均不改状态，`artisan_crafts` 验证 | 实机价格与回访引导（T04） |
| E05 | 手柄恢复条件与资源预览（20261020）；八套方案与旧名称恢复（20261024）；恢复前核对窗口默认聚焦取消，列出契印/四类槽/属性差异与应用后生命绯线（20261026）；钟龛恢复方案先报价碎钱花费，并说明不补满生命、绯线与战具次数 | 实体手柄操作手感（T04） |
| B01 | 伏击／报警／护卫／支援职责落到行为（视线遮挡、追击脱战、守点、领地内搜索）；现身、报警、支援各有专属声音，现身与报警有画面标记，现身后 0.35 秒停顿；蛰伏与守点不触发战斗音乐 | 专属动作帧（需美术）；自然遭遇中的可读性、优先击杀判断与难度（T04） |
| B02 | 六区领地、交谈/歇脚位置和收招已调整；六区 45 个钟龛／NPC 点位停留无接战无掉血（`rest_point_safety`）；六位 Boss 两阶段均有 ≥1.15 秒治疗空档、近战收招 ≥0.65 秒 | 全区逐房危险编排与真实反击手感（T04） |
| B03 | 六位 Boss 24 招逐招开伤害验证（站位命中、预警、真实按键躲避、格挡/不可挡、死亡后满血重来），修复光束被玩家身体截断；`boss_move_matrix`(_late)；击败六位守门者后标题卡开放首领连战，按固定配备连打六关并计时、记本机最佳（`boss_rush`，11-13）；六位 Boss 落地／重击／突刺／低掠收招回身、结阵单次受伤回执与场内边界、镜池新娘闪移防挡路及相变音效收口，前五位 Boss 补齐二阶段高优先招牌开场，并新增钟龛实战陪练场（`sparring_arena`，11-30～12-04 `#762`）；`boss_behavior` 覆盖全六位 Boss 决策与节奏回归 | 人工试玩招式节奏、读招难度、首领连战／陪练场体验与重试挫败感（T04） |
| B04 | 挑战房五处、追踪狩猎三处、可选首领一处已落地：离房即中止，首清一次性给碎钱／材料／证据，不可刷；五件证据现为工匠改制与承力扣的图样（不消耗）；另有 10 只精英首胜奖励（30 碎钱＋2 材料）；渠影爪痕、蜂蜡余响、灰旗爪痕、钟舌余响也已成为工匠图样（20261020），经济审计强制九件挑战证据均有成长用途；12-02～12-04 补齐试炼开战后收起余响钟重复提示、六章可选试炼出生接触宽限（0.2s）、跳高顶室防误退（`airborne_overhead_rooms`）与敞口受击滑出限时返回保护（`#728/#762`） | 实机手感与奖励节奏（T04／B03） |
| G01 | `audit_economy` 已在 CI 强制地图价格、材料产地、补给成本与收支比例；地图按到达顺序定价，技能强化提高后期消费 | 实际游玩收入曲线记录（T04） |
| G02 | 归途结、二次死亡、Boss 场外找回已审计；击败三位守门者后钟龛可召回（六成）；遗留物只记录在永久地面，升降篮、可破地面与能力门不作为找回点（`death_cache_placement`）；野外死亡不再隔空开启首领，三次死亡两次找回的实际输入回放与旧结替换已验证（20261023） | Boss 自然重试成本；后期地区遗留物的可达性（T04） |
| N01 | `narrative_closure` 枚举 6 份证词全部 720 种获得顺序：每种顺序下旅记综述只引用已见证词，集齐后都能开改写结局（CI：narrative-return-journey）；六区战后辨认按已确认人物追问展开；世界辞记八概念／十四层解释按独立证物展开并可回看出处；六份证词具备实物出处、事实／推断边界与持有门控对读，64 种组合及正式旅记已覆盖 | 两种探索顺序下的自然理解与主线因果体验（T04） |
| N02 | 旅记“人物”只收已完成交谈的重逢记录（20261026）；任务追踪内已询问心愿交付清单（20261029）；迁移落点仍可按 F 选中（`interaction_reach`）；二十五位已认识人物的当前可追问去处与展开提醒已接入；已确认人物追问补充姓名及原物出处回看；五条委托的十三步按正式进度展示当前联系人、实际房间与原因；囚徒／逃旗手的回访去处跟随保存后的迁移，区分待领奖励与重逢（[报告](report/20261104_n02_quest_contacts.md)）；结局后回访总览可直接回看原委托（[来源回看](report/20261104_n01_journal_sources.md)） | 迁移时机与台词同步的实机验收；自然跨区回访理解、实体交互与奖励节奏（T04） |
| N03 | 11 段主角短回应、八项永久能力短自述，旅记“自述”可回看，均不弹窗、不打断探索（20261020／20261024／20261027）；新增十二则“观察遗迹之后”短自述，按六处实物观察与六份真实持有证词组合门控，4096 种组合和正式旅记／观察保存通过（[报告](report/20261104_n03_observed_echoes.md)）；自述已能原位回看实际引用的已知原文 | 语言边界人工审读；自然探索中的表达时机、克制与陌生玩家理解（T04） |
| N04 | 六区设施／证词痕迹已实体化并可观察记录（[183 项与分类组合](report/20261020_n04_scene_history.md)） | T04 自然抵达、发现与理解；V01 整体美术统一 |
| N05 | 三结局与六区钟龛变化已有；新增五条已完成支线 × 三结局的十五段一次性重逢，完整阅读／保存后记录个人手势与人物回忆，不重复付奖励（[报告](report/20261104_n05_personal_codas.md)）；已知委托的结局后可选回访总览已接入（[报告](report/20261104_n05_return_journal.md)）；CH06 双愿板（`quest_tongue_pain_done`／`quest_echo_perfect_done`）已接入真实闭环，结局三门升级为原创手绘拱门与专属王冠轮廓（11-26 `G-08`/`G-09`、12-04 `#728 A6`）；尾声摘要、结局结算语完整换行与重读结局出口阅读时长已补齐（11-26 `G-06`、12-02／12-03） | 自然回访的文字／演出理解（T04）与大范围环境美术仍待验收 |
| U01 | 已有UI改版；页面对话框在 17／26 号字下都在 1280×720 屏内，且正文跟随阅读字号（`dialog_viewport_fit`）；四个主页面、旅记视图与钟龛装备面板的可见文字统一为九档字号，旅记正文跟随阅读字号（`ui_type_scale`），文字不超出控件（`page_type_scale`）；World HUD 改用同一字号表加房间名、横幅两档（25／30），满血时隐藏治疗提示行（`page_type_scale` 的 HUD 项）；对话框、手柄舒适度、旅途台、地图图钉与读取画面的字号也并入字号表，运行时脚本里写死的字号由 `test_ui_type_scale.py` 守住（`test:campaign`）；窗口与页面容器间距并入四档间距表（8／10／12／16），由 `test_ui_spacing_scale.py` 守住；文字颜色引用命名常量，由 `test_ui_text_colors.py` 守住（含可识别文字控件的整体染色） | 实机观感 |
| U02 | 工匠旁打开强化页；校习详情对比两个方向的实际数值；四个主页面与全部对话框可只用十字键走遍（`dialog_dpad_focus`）；只读长文可用手柄右摇杆滚动（`reading_scroll`）；锁住的装备槽可用手柄选中，提示与详情里写明解锁条件（契印机制委托／工匠承力扣）；手柄 B 可退出对话框、下拉菜单与改键捕获，不连带关闭页面（`loadout_gamepad_restore`） | 实体手柄手感（T04） |
| U03 | HUD 显示契印机制、线术就绪／冷却／缺线、战具次数与用尽、治疗状态；绯线条标出治疗阈值与当前线术费用；玩家、敌人或敌方攻击在 HUD 后方时该组淡到 30%；常驻战术栏取消空槽占位（11-30）；标题页期间隐藏游玩 HUD（12-03）；全六区默认启用紧凑常驻 HUD（满血／满绯线隐去重复数字、未修复契印槽静默、非焦点右下快捷栏降透明度），并在设置页提供持久化 `compact_hud` 开关（12-04 `#728 C1`） | 淡出取值、紧凑 HUD 信息密度与混战危险信息优先的实机验收（T04） |
| U04 | 固定坐标手绘地图、补绘、动态门/捷径、配件与密集图钉布局已有；目录支持作者层位；层位/区域/类型/搜索筛选可整组框取，逐项复核已知身份，部分补绘不扩展未知几何，原生输入与 World 只读边界已覆盖 | 自然获取/补绘与层位理解、跨区导航阅读体验、不同字号和实体手柄整体体验（T04） |
| U05 | #159 长字幕续读；#166 六类旅记、40 种小怪／6 位 Boss 击败记录、按身份恢复选择与环境见闻分类已入 main；手柄右摇杆滚动当前阅读区（`reading_scroll`）；派生记录来源窗口保留原文筛选／滚动，逐次核对已知来源（[报告](report/20261104_n01_journal_sources.md)）；行囊换物与返回保留物件焦点、支持方向键横向预览与心愿交付清晰预览（11-30／12-03）；全套六份证词、九份试炼证据及剩余 19 件长文物品首屏均已收口为一句用途／来源摘要，完整三段原文保留于详情展开（12-04 `#728 C3`） | 自然阅读理解、不同字号与实体手柄长文体验（T04） |
| U06 | 可调震动、字幕、闪光、镜头与 17 个动作改键已有验证；探索原稿、物品功能说明及已知能力门操作提示跟随实时键盘／手柄绑定，未取得能力不提前显示操作（[11-02 报告](report/20261102_u06_authored_control_hints.md)）；地图、行囊、设置、构筑四个界面键也可重映射（`settings_remap` 验证），只有 Esc 与 F9 作为保留键；设置页可切换全屏、垂直同步、帧率上限与持久化 `compact_hud` 紧凑 HUD（`display_settings`，11-13／12-04）；旅途难度三档（从容／标准／严苛，只改受击扣格与安全时间，`difficulty_tiers`）；中英切换覆盖剧情、旅记和动态提示并同步 OS 窗口标题，英文反义／术语漂移守卫由 `audit_ui_translations.py` 强制检查（11-18／11-26 `G-11`）；新增 `Esc` 暂停菜单与手柄 `Start` 设置入口、关窗自动存盘及设置页方向键防误触（11-26 `G-04`/`G-07`）；「关闭闪光」模式下保留敌人轮廓与定格前摇预警（11-30／12-04） | 实体手柄手感、掌机软键盘／海外首启语言提示与剩余页面提示（T04） |
| V01 | 主角／六区素材；关卡环境陷阱已撤除，旧贴图与生成入口退役；真实 World／六章无陷阱与实际素材依赖检查见 `artifacts/trap_free_world_v1`；结局三门升级为原创手绘拱门与专属王冠轮廓（11-26 `G-09`、12-04 `#728 A6`）；全六区推广单向踏板视觉语法（`OneWayLedgeGrammar`）、20 处钟龛按区色温稳态暖光与核心地标层次（12-04 `#728 A1/A3/A5/C5`）；导出包已排除 ~682 MiB 历史废弃图集（11-26 `G-02`） | 六章逐房自然游玩验收，持续核对手绘画风、角色比例与剩余手绘机关替换（T04） |
| V02 | 主角独特帧 154；25 位 NPC 已有 409 帧原画接入待机／招呼／发声／聆听与固定窗口头像，声音专项 251 项、动作专项 245 项通过；洋葱皮出图与邻帧面积 1.5 倍门槛持续生效；苔铃幼虫新增转身／急停各 6 张原画，原生衔接 64 项、46 角色核心 41489 项及受击 611 项通过，10892 帧引用无比例异常（11-10）；46 种怪物逐帧身体大小校正，含固定怪物落脚支点与贴图指纹检查（11-11）；57 段重画片段改按原片段身体面积对齐（原先偏大，中位 1.16 倍），偏离 4% 拒绝打包（11-12）；7 种飞行角色 12 段重画循环的翅膀由着色器绕翅根摆动（`enemy_wing_flap`）；重绘打包拒绝轮廓模糊（半透明边超原片段 2.5 倍）与丢失强调色（低于 55%）的片段，原 7 段强调色例外已于 #709 重绘清零（`LEGACY_ACCENT_SOURCES = {}`）；首轮怪物重绘清单 261/261 段完成、3626 张原画，63 处原大小异常与 222 处变化端点衔接通过（11-15）；71 个角色按上一姿势接续循环，2 个敌人及 3 位 NPC 补画共 17 张（11-18）；普通地面敌人与主角共用地面移动（11-22）；主角上升／下落剪影与陡坡支撑脚分化、全 46 敌人地面前冲／弧跃落地回身及闪移衔接已落地（11-28～12-04） | 其余 45 个角色转身／急停等纯手绘动作帧与三契印／B01 专属帧（见 `docs/report/20261126_art_production_backlog.md`）、NPC 其余交互、逐帧与自然连续观感、全路线和结局验收（T04） |
| V03 | 岩壁密度/接缝已修复；普通岩台按地区岩台组和作者朝向变化，岩体去掉镜像万花筒（仍有较弱对称团）；远景在所有支持视口下不露出镜像拼接，中远景装饰按地区随机散布、全区不重复（`parallax_layout`）；六区代表房质感样板已泛化至全区：近层前景与房间地标在主角／交战敌靠近时局部平滑淡出且在减弱动态下定格低扰动静稳态（`parallax_layout` 覆盖，12-04 `#728 A4`），并补齐六区核心远景地标（铸雨渠铁架与动静参照水轮、盐白书库藏路微反光、断弦温室双层穹架与垂藤等，11-30～12-04 `#728 A1/A5`） | 岩体去对称精修（纯美术）、正常房间前中后景层次、远景放大观感与实机协调性／帧时间验收（T04） |
| V04 | 危险/前摇绝对层级；命中装饰 12 名额；全屏单层 50ms/200ms 与透明度预算；39 张/288 格攻击特效已分批接入，最后四件战具 28 格含阶段、接地与安全尾帧，盐雾透明度 45%（[报告](report/20261020_v04_player_tool_art.md)）；敌人贴墙射击时弹体在墙面爆开、光束不越墙（`enemy_projectile_launch`，33 条射击／光束命令）；运行时没有预算外的粒子节点，新增粒子须走 `attach_secondary`（`audit_particle_budget`） | 真实混战遮挡/舒适度与长期性能验收 |
| S01 | 跨区回访续播、World 释放音频前保存探索曲进度（20261020）；乐句叠加与遭遇切换不重启（20261027） | 主题动机与转场人工试听 |
| S02 | 真实播放器声部预算（20261020）；跑步脚步声与画面落脚同拍（20261103）；重击、二段跳、钟壳格挡、疗伤完成／打断、灯影相位进入的声音与动作同帧，疗伤引导循环正好覆盖整段引导（`player_action_sfx_sync`）；音效清单 `asset_ready` 与运行时引用一致，由 `test:campaign` 校验，被取代的素材标 `retired` 且运行时不得引用；迟影回声一击、断弦温室下劈碎地、巡礼指挥官冲锋前摇各叠章节音，冲锋步伐随前摇结束即停（`region_beat_layers`）；最终 Boss 倒下时结局门现形和声只响一次，重访恢复门时不响（`ending_doors_beat`）；无声王冠五间回声室首次到访各响一次钟声短句；25 位 NPC 各六段原创虫语，共 150 段可重建短句，实际混音、动作联动及退出清理通过 251 项专项（11-10）；CH04 未实现花粉风文案已收敛清理（11-26 `G-08`）；发行包恢复普攻三音轮换（12-04），战斗空钩回收音与全六区 373 块平台／桥台双材质脚步声泛化已落地（12-04 `#728 B5/B7`） | 各角色动作音效个性与新声音的实机听感、叠音限流（T04） |
| S03 | 敌人与 NPC 声音地标各有独立遮挡低通；房型混响基准、六区参数及交接已验证；六区 13 处稀疏环境声采用固定来源、900px 距离衰减与移动遮挡，World 启动/异步到达及退出已覆盖；六区 24 房间按通风／遮蔽以 0.6 秒切换连续底声，私有总线保持用户音量与同一播放，239／实际 World 104、切区／取消／释放与三项反向已覆盖；局部环境音探测复用双模式音频源并修复发行包 PCK `.remap` 模式下六章局部环境音恢复（12-03，`audio_construction` 覆盖） | 其余房间专属来源与底声处理、自然跨区混响与耳机/扬声器实听（T04） |
| T01 | 能力练习房；旅记“手册”四篇操作与资源说明，可回看、不打断探索（20261024） | 陌生玩家理解记录（T04） |
| T02 | 多槽、`.bak` 与恢复前另存已有；损坏存档提示备份情况并经设置恢复；本版本构筑读不了时按剧情重建（原存档另存，更新版本的构筑仍暂停保存）；区域不在路线中时从起点继续；`.previous` 不再被覆盖；构筑存档新增 `crafted` 并对旧存档补承力扣；修复换到无可用战具的契印后存档读不回；`save_recovery` 在正式 World 验证；游戏内分页浏览旧旅途并只读核对归档，坏条目单独隔离（`journey_archive_browser`，[报告](report/20261026_t02_archive_browser.md)）；存档槽显示完成度与游玩时长，时长记在存档旁、不改存档格式（`journey_progress`，11-13）；Windows 主档覆盖失败自动由校验 `.bak` 回滚（`install_failure_rollback`，11-26 `G-05`）；标题页 1–3 槽切换与关窗自动存盘已接入（11-26 `G-04`/`G-06`）；存档数值边界防篡改与夜间长跑门禁已落地（11-26 `G-19`） | 损坏提示与恢复入口的实机理解（T04） |
| T03 | 既有 30 分钟生命周期、岩体索引和按需界面改进保留；收集物与背包图集进入双所有者后台队列，新专项 243 项，同机初庭背包最重项 33.64–36.03ms→0.46–0.61ms；设置页拆为五组构建，最大组新增 26 个控件，主线组合约 4–6ms；来源存档备份单线程准备、相同文件复用，111 项专项；长跑进程采样改用引擎自报 PID；音频准备分三作业并统一退场，233 项覆盖取消／宿主退出；引擎默认主题字体换成全局字体后，切区到达最慢界面重建作业中位 41→17ms（11-13）；管道隐藏构建的地图系统、行囊、界面收尾拆成小作业，单批最长 17–46→13–15ms（11-16）；离区角色／特效贴图缓存驱逐（`evict_unused_region_assets`，11-26 `G-01`）、`JourneyWorkbench` 按需惰性加载（11-26 `G-12`）、293 KB 路由清单零深拷贝（11-26 `G-13`）、14 份 CI `lfs: true` 全量拉取清零（11-26 `G-18`）、Beehave 发行构建停用调试指标收集与 `contract_minutes.json` 100% 覆盖 180 份合同（12-05） | 岩体、音频组合最终验收、真实 GPU 显存与自然帧时间、整合长跑及发布包退出边界（T04） |
| T04 | 第二新档已从原J前钟龛字节正常返程取得王冠共鸣，实际付费R接通工房、取得奖励与独立恢复通过；正式零死，校准与反向失败保留（[11-06共鸣报告](report/20261106_t04_crown_resonance_return.md)）；原西环校准1次死亡仍保留；尚未完成六区全流程 | 最终Boss与结局；当前版本完整双顺序、不同构筑与陌生玩家记录 |
| T05 | 已有 Windows/Linux 打包、ZIP 校验、独立启动和读档写回门禁保留；发布引擎／模板增加官方 SHA512 校验重试与完整安装回执，17 项 HTTP／TLS／归档测试及摘要反向验证通过；入口场景与许可文件由 `build_release` 校验，说明里的键位与游戏默认绑定一致（`test_player_guide_bindings`）；玩家启动时先显示标题卡（继续旅途／新旅途／1–3 槽切换／设置与语言快捷入口／退出），期间世界暂停且隐藏游玩 HUD（`title_card`，11-13／11-26 `G-06`／12-03）；macOS 候选包（通用架构，未公证；已补齐 `Contents/Resources/legal/` 许可、ad-hoc `codesign` 与导出／存档合同烟测，11-15／11-26 `G-03`）；三端导出包已排除 ~682 MiB 废弃图集与 MetSys 编辑器插件（`audit_export_contents.py`，11-26 `G-02`）；设置 `config/version="1.0.0"` 与文件日志默认开启（11-26 `G-16`）；修复发行包 PCK `.remap` 六章局部环境音与普攻三音轮换（12-03／12-04）；CI 官方 action 升至 Node 24（11-15） | 最终三平台候选包的人工实机验收与签名公证（三平台候选包由 CI 自动重建）；结局说明待三结局人工验收后补写 |

## 2026-12-20：接入 11 张 P0 遗物底座、归途结、Boss 钟门、可选挑战、路标牌匾、训练实体与掉落晶珠手绘图集（WP-R20-4）

- **统一图集缓存与安全回退辅助模块（`godot/scripts/world_relic_wayfinding_art.gd`）**：
  - 按 `art_requests/missing_art_v1/manifest.json` 精确声明并静态缓存 `A-052`–`A-057` 与 `A-070`–`A-074` 共 11 张 P0 手绘图集及全部 61 个切片的 `cell`/`content`/`pivot`/`labels`；加载前校验 PNG 魔数，隔离无 LFS 沙箱环境下零 Godot 报错并优雅回退原有程序化绘制。
- **归途结丝茧与三阶收集底座（`godot/scripts/world_silk_cocoon_and_relics.gd`）**：
  - 接入 `A-052`（`death_silk_cocoon.png` 4×1 呼吸 3 帧 + `draw_recovery_halo` 解丝破茧帧）、`A-053`（一阶能力织机底座）、`A-054`（二阶容量圣匣笼未领/已领两态）与 `A-055`（三阶遗物展台石柱六境调色融合）；100% 保持 `dy = 40px` 对齐、`z_index` 分层、视口裁剪 `vis_changed` 重绘、低闪 `alpha <= 0.36` 与 `DECORATIVE_MOTION` 冻结契约，全面清除 `antialiased = true`。
- **Boss 战钟门封锁与可选挑战道具（`godot/scripts/world_structural_ink_art.gd`、`godot/scripts/optional_challenges.gd`）**：
  - `draw_boss_gate_ink_details` 接入 `A-056`（`boss_seal_bell_gate.png` 2×1 封锁/开启两态）覆盖全六章 Boss 钟门与章节出口并保留 `biome_pass_records` 诊断与降级回退；`optional_challenges.gd` 接入 `A-057`（`optional_challenge_props.png` 4×1 回响试炼钟、余烬狩猎足迹、信使琉璃瓶、绯线狩猎迹）及 `A-071` 蜡印徽章点缀，保留 R18-5 原语预算、零视口裁剪、减动效稳态 0 重绘与瞬态胜印自清理契约。
- **路标牌匾与 32 枚徽章（`godot/scripts/world_wayfinding.gd`）**：
  - 接入 `A-070`（`wayfinding_mounts.png` 4×1 石碑/壁托/悬灯/立柱支架）与 `A-071`（`wayfinding_emblems_sheet.png` 8×4 全 32 枚区域、方向、门锁与交互徽章，覆盖实体路牌与 `Caption` 胶囊图标）；保留 `Caption` 非相对 `z_index >= 20`、仅 `save_first_bell -48px` 抬升、`_last_state` 状态缓存与零 AA 约束。
- **训练实体与战场实体掉落（`godot/scripts/seal_training_target.gd`、`godot/scripts/tool_training_target.gd`、`godot/scripts/physical_drop_pickup.gd`）**：
  - 分别接入 `A-072`（`seal_training_plinth.png` 4×1 静立/受击回弹/缚丝结盐/重织复位）、`A-073`（`tool_training_marionette.png` 4×1 静立/受诱/绊倒/弹起复原，贴图生效时自动隐藏旧 `ward.svg` 占位并于回退时恢复）与 `A-074`（`physical_drop_pickups.png` 3×1 琥珀松脂珠/甲壳碎晶/青铜音珠）；保留 `collision_mask = 0`、全部受击复位与视口裁剪恢复状态机、`POOL_CAPACITY = 16` 零子节点以及 `has_floor_hint = false` 初始微影契约。
- **专项回归与 CI 合同（`godot/scripts/r20_relics_wayfinding_training_art_validation.gd`、`.github/contracts/r20-relics-wayfinding-training-art.yml`）**：
  - 校验 11 张图集 61 切片非空像素、全部 6 模块状态切换、回退路径、原语预算、无障碍与零泄漏退出；通过 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`audit_particle_budget.py` 及 Headless/OpenGL3 全部新旧回归（含 `r11_cocoon_reliquary_craft`、`r12_traversal_contact_bells`、`r15_wayfinding_clues_craft`、`r15_practice_training_craft`、`r18_sparring_arena_challenges`、`creature_deboil_structural`、`world_wayfinding`）。

## 2026-12-20：接入 23 张 P0 暗墙、隐藏线索、八能力封印石碑与三结局命运门手绘图集（WP-R20-3）

- **独立手绘图集缓存与切片模块（`godot/scripts/world_secret_seal_art.gd`）**：
  - 按 `art_requests/missing_art_v1/manifest.json` 精确坐标统一登记并缓存 `A-026`–`A-048` 共 23 张手绘图集（52 个 `content` 切片），不改动 `hand_drawn_assets.gd` 或其他工作包脚本。
  - 加载前先校验 8 字节 PNG 文件头，在隔离合同无 LFS 水合或贴图缺失时零报错自动返回空切片并安全回退原有程序化绘制；同时在首次缓存贴图时挂接 `SceneTree.root.tree_exiting` 自动清理静态缓存，确保零资源与实例泄漏。
- **六章四损态可破坏暗墙（`godot/scripts/breakable_secret_wall.gd`）**：
  - 接入 `A-026`–`A-031`（`moss_stone` / `rusted_iron` / `bookshelf_seam` / `gnarled_bark` / `obsidian_brick` / `crown_filigree`）4×1 四档损态图集（`intact` / `cracked` / `broken` / `cleared`），完整支持 `wall_seam` 与 90° 贴合 `floor_seam` 双朝向，并保留微妙缝隙气流与击裂渗光叠加反馈。
  - 100% 保留 `collision_layer = 0` 非阻塞 `Area2D`、`story_flags` 持久化、受击震动与飞屑、`ForegroundVeil` 前景幕帘联动，以及未破 / 减动效 / 已破离屏三条路径的视口裁剪回视野自动重绘与 `< 45` 图元预算。
- **六章隐藏路线暗缝线索（`godot/scripts/hidden_route_clue.gd`）**：
  - 接入 `A-032`–`A-037` 六章暗缝手绘贴片，完整保留零剧透光环（`has_spoiler_glow_rings() == false`、`max_glow_radius() == 0.0`）、`found` 后停更与消退、`<= 14px` 2 枚确定性缝隙微尘、`DECORATIVE_MOTION` 冻结、`upgrade-e07` 变异锚点及全部公开诊断接口。
- **八项永久能力封印石碑（`godot/scripts/ability_gate_sign.gd`）**：
  - 接入 `A-038`–`A-045` 八能力 2×1 封印/解锁双态手绘石碑（含 `double_thread_jump` → `seal_gate_double_jump.png` 映射），严格保留 `NEAR = 112.0`、单提示互斥（`is_caption_suppressed()`）、`_shimmer_clock` 与 `DECORATIVE_MOTION` 冻结、`glyph_geometry` 几何接口与全部能力门行为，并全面清除 `antialiased = true`。
- **无声王冠三大终局命运门（`godot/scripts/ending_gates.gd`）**：
  - 接入 `A-046`–`A-048`（重鸣 / 断冠 / 改写）2×1 封印/共鸣双态手绘巨门，随条件就绪与结局提交实时切换 `inactive`/`ready` 画面；完整保留 4 层深度顺序（`GATE_SPRITE_Z < GATE_CRAFT_Z < GATE_GLOW_Z < GATE_CREST_Z < -10`）、`EndingGateSprite` 既有原始拱门底座契约、零子节点 `EndingGateCraft`、`elapsed` 全冻结契约、门拒取消音与结局提交/回访逻辑，并全面清除 `antialiased = true`。
- **专项验证与 CI 合同（`godot/scripts/r20_secrets_seals_endings_art_validation.gd`、`.github/contracts/r20-secrets-seals-endings-art.yml`）**：
  - 新增 R20-3 专项验证脚本覆盖全部 23 张图集与 52 个非空且像素互异切片、四系统手绘与无贴图回退双路径、三路径视口裁剪、零 `antialiased = true`、零粒子节点及零泄漏检查；本地已通过 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`audit_particle_budget.py` 及 Headless 全套 R20-3 / R12 / R13 / R15 与既有专项回归。

## 2026-12-20：空间动力学机关与钟路站台 13 张 P0 手绘图集（A-013–A-025）运行时接入（WP-R20-2）

- **统一手绘图集缓存与精确切片注册（`godot/scripts/world_gimmick_art.gd`）**：
  - 独立实现 `A-013`–`A-025` 共 13 张手绘图集（含 `resonance_bell_gate`、`swinging_bell_platform`、`foundry_steam_vent`、`foundry_float_pontoon`、`flip_plate`、`archive_sliding_bookcase`、`archive_counterweight_scale`、`greenhouse_bloom_platform`、`greenhouse_silk_catapult`、`obsidian_funicular_carriage`、`crown_clockwork_conveyor_pendulum`、`crown_phase_bridge_gale_vent`、`bellway_station_rig`）的缓存加载与切片注册表，对照 `art_requests/missing_art_v1/manifest.json` 精确覆盖全部 27 项清单切片及 6 项功能子切片（含 `chain_tile`、`rack_rail_tile` 等可平铺片段与自定义三区域 `regions`）。
  - 严禁改动 `hand_drawn_assets.gd`；缺失贴图或未水合 LFS 指针时零报错自动安全回退原程序化绘制，并在 `SceneTree.root.tree_exiting` 自动清空静态缓存实现零泄漏退出。
- **全六章 12 类动态机关手绘主体替换与动态叠加**：
  - `godot/scripts/kinetic_gimmicks.gd`：接入 `A-013`–`A-017`（共鸣母钟与定时声闸、荡摆锤钟平台与平铺锁链、蒸汽上升阀口与卷曲蒸汽云柱、水车浮舟桥、3 态铜铁翻板），完整保留余音环形倒计时仪表、声波环、蒸汽压力槽与气压表针、水车联动与水花泡沫、齿轮棘轮预警火花及 `4.5s / 2.6s+1.4s / 1.2s` 物理节奏。
  - `godot/scripts/kinetic_archive_greenhouse.gd`：接入 `A-018`–`A-021`（轨道滑移书架、天平滑轮横梁与双托盘、4 态含苞→绽放花台、3 态待机/蓄力/弹射丝弓），完整保留顶轨齿条、居中天平表针、盐晶/花粉/谐波微粒与花台 `0.15s / 110px / 3.5s / 0.85s` 精确契约。
  - `godot/scripts/kinetic_obsidian_crown.gd`：接入 `A-022`–`A-024`（斜轨缆车与平铺齿轨、发条传送带与齿轮钟摆栖脚、虚实相位桥实/虚态与黑曜风道口），完整保留驱动齿轮、摇摆琥珀提灯、动态履带、音叉谐振预兆与 `DECORATIVE_MOTION` 冻结 / `reduced_flash` 减闪安全。
- **跨区钟路站台手绘接入与无缝通道隔离（`godot/scripts/world_passage.gd`）**：
  - 仅在 `BellwayStationRig` 中接入 `A-025`（`bellway_station_rig.png`）作为锻铜拱门与站钟主体，保留摇摆暖琥珀提灯、封锁态静音钳与交叉绯红封绳、0.52s 离站钟声波环与金粉粒子，零触碰 6 条无缝物理走廊岩体层与 `#997` 像素探针不变量。
- **专项回归与合同（`godot/scripts/r20_kinetic_gimmicks_bellway_art_validation.gd`、`.github/contracts/r20-kinetic-gimmicks-bellway-art.yml`）**：
  - 验证全部 13 张图集尺寸与 33 处切片非空像素、全部 12 类机关 + 钟路站台多态绘制与安全回退、视口裁剪恢复、`DECORATIVE_MOTION` 冻结、零 `antialiased = true`、零粒子节点及零陷阱组；本地通过 CI 合同与台账静态门禁及 Godot Headless/OpenGL3 全量回归（含 `r11_kinetic_bellway_craft_validation.gd`、`r17_late_chapter_kinetics_craft_validation.gd`、`kinetic_gimmicks_ch01_ch02_validation.gd`）。

## 2026-12-20：首批 6 张 P1 缺失物品图标、战斗 HUD 锻铜圣匣贴图与通用按钮九宫格接入（WP-R20-5）

- **独立静态缓存加载与隔离沙箱回退层（`godot/scripts/ui_reliquary_art.gd`、`godot/scripts/application_close.gd`）**：
  - 集中管理 `C-003`（`hud_plate_and_panel_9patch.png`）、`C-004`（`hud_health_vessel_states.png`）、`C-005`（`hud_silk_spool_gauge.png`）、`C-006`（`hud_crest_and_tactical_slots.png`）、`C-008`（`pilgrimage_button_9patch.png`）与 `C-035`（`missing_items_and_ui_icons_patch.png`）6 张图集的 `ResourceLoader.exists()` + LFS 指针守卫 + 静态缓存加载，自动挂接 `root.tree_exiting` 并在 `application_close.gd` 释放缓存；在隔离沙箱无水合 LFS 时返回 `null` 优雅回退程序化绘制且不增加任何 `Control` 子节点。
- **`C-035` 缺失物品图标、战具图标与旧第三方 UI 图标替换（`godot/assets/sprites/original_items/manifest.json`、`godot/scripts/interface_hud.gd`、`godot/scripts/interface_build_refresh.gd`、`godot/scripts/main_level.gd`、`godot/scripts/item_art_prewarm_validation.gd`）**：
  - 为 `silent_mark_moss`、`pollen_filter`、`burned_banner_ash`、`final_charm_crimson_loop`、`salt_page_1_3`（含 `salt_page_1..3`）、`greenhouse_song_page`、`seventh_name_parts`（含 `seventh_name_part_1..5`）以及 `tri_pin` / `relic_tool_tri_pin`、`spike_sphere` / `relic_tool_spike_sphere` 配置 `missing_items_and_ui_icons_patch.png` 独立切片，彻底消除 `map_fragment` 通用卷轴回退。
  - 在 HUD 战术卡与构筑面板将 `tri_pin` / `spike_sphere` 图标升级为 `C-035` 原创 `AtlasTexture`（隔离沙箱优雅回退既有 SVG），并将 `main_level.gd` 中 `SPRITES.hud_key` / `hud_heart` / `hud_coin` 的旧 `sprites/ui/kenney/` 路径全部切换为原创手绘图集；同步更新 `item_art_prewarm_validation.gd` 校验全部 7 张物品图集的后台预热零同步解码契约。
- **`C-003`–`C-006` 核心战斗 HUD 锻铜圣匣接入（`godot/scripts/pilgrimage_chrome.gd`、`godot/scripts/hud_spool_chrome.gd`、`godot/scripts/heal_reservation_track.gd`）**：
  - 接入 `C-003` HUD 底板与面板九宫格锻铜边框、`C-004` 四态生命器皿（满血/空壳/低血裂纹/回血镀金闪光）、`C-005` 丝轴线锭/能量槽/缠丝填条/阈值菱扣与回血预留锻铜凹槽底衬、`C-006` 契印圆徽基座与战具/线术四槽边框。
  - 严格保留 `hud_card`（`330×106`）与 `hud_occlusion` 边界/淡化、`card.get_child(0)` 为 `CHROME` 及 `StyleBoxEmpty`、`heal_reservation_track.gd`（`(30, 236)` / `(300, 4)`）不遮挡上方 `HealReservationReadout`、`MOUSE_FILTER_IGNORE`、`DECORATIVE_MOTION` 冻结与零 `antialiased = true`。
- **`C-008` 通用锻铜按钮四态九宫格底框接入（`godot/scripts/interface_theme.gd`、`godot/scripts/pilgrimage_button.gd`）**：
  - 为 `PilgrimageButton` 接入 `pilgrimage_button_9patch.png` 四态（`normal` / `focus` / `pressed` / `disabled`）九宫格 `StyleBoxTexture`（完整保持 `20×8` 内容边距、`focus` 透明覆盖与镂空焦点金框，不遮挡文字且不影响原生对话框 `StyleBoxFlat`、`hud_medallion` 微章与 `inscription_tab` 页签），完整保留触觉音效、焦点滚入、溢出 tooltip 与零 AA 绘制。
- **专项回归与合同（`godot/scripts/r20_icons_and_hud_art_validation.gd`、`.github/contracts/r20-icons-and-hud-art.yml`）**：
  - 覆盖静态零 AA / 无 `sprites/ui/kenney/` / 无硬 `preload` 门禁、6 张 P1 图集尺寸与切片越界校验、`C-035` 全部物品/战具/UI 图标切片与缓存校验、水合与隔离回退双模式 HUD/按钮渲染及像素验收，并补充 CI 合同与台账校验。

## 2026-12-20：首批 12 张 P0 世界机关手绘图集（A-001–A-012）正式接入洞穴升降机、六章下劈悬铃与物理捷径门禁（WP-R20-1）

- **专用缓存图集挂载模块（`godot/scripts/world_mechanism_art.gd`）**：
  - 完整登记 `art_requests/missing_art_v1/manifest.json` 中 `A-001`–`A-012` 共 12 张 P0 图集（34 枚切片）的精确 `size`/`grid`/`cell`/`content`/`pivot`/`labels` 规格，提供统一命中/未命中缓存（`tree_exiting` 自动释放零资源残留）、基于 `pivot` 的精确目标矩形映射与隔离沙箱无 LFS 时的安全静默降级，不触碰 `hand_drawn_assets.gd` 或 `world_structural_ink_art.gd`。
- **洞穴升降机六章轿厢、滑轮配重与悬灯（`godot/scripts/cave_lift.gd`）**：
  - 正式挂载 `A-001`（`cave_lift_cab_biomes.png` 6×1 六章轿厢，精确对齐 `132×22` 物理踏板与零新增碰撞体）、`A-002`（`cave_lift_pulley_counterweight.png` 2×1 顶冠滑轮组与铸铁配重块，保留 `pulley_wheel_angle` 旋转与 `top_y + bottom_y - cab_y` 反向配重联动）以及 `A-003`（`cave_lift_lantern.png` 2×1 灭/亮两态阻尼摆动悬灯，完整保留 `DECORATIVE_MOTION` 冻结归零与 0.22s 靠站锁闪）。
  - 贴图缺失时自动回退既有程序化与 `world_structural_ink_art.gd` 绘层，保留全部 `INK_ART` 诊断记录与升降笼呼叫/运行契约，全文件零 `antialiased = true`。
- **六章下劈悬铃三态图集（`godot/scripts/pogo_bell.gd`）**：
  - 正式挂载 `A-004`–`A-009`（`pogo_ch01_bell_clapper.png`～`pogo_ch06_crown_chime.png`，各 3×1 `idle`/`strike`/`settle` 帧，按顶中锚点 `[64, 16]` 居中对齐 `56×56` 无碰撞受击区），完整保留下劈弹跳判定、`PogoBellContainer`、0.65s 谐振摆荡与双层声波环、低闪限幅、`DECORATIVE_MOTION` 冻结及无贴图安全回退，全文件零 `antialiased = true`。
- **物理捷径闸门、放桥与棘轮门拱（`godot/scripts/physical_shortcut_gate.gd`）**：
  - 正式挂载 `A-010`（`shortcut_portcullis.png` 2×1 `closed`/`raised` 显式铁栅门与 0.45s 升栅动画）、`A-011`（`shortcut_drop_bridge.png` 2×1 `raised`/`lowered` 显式放桥及双铰链侧 0.45s 翻落动画）与 `A-012`（`shortcut_ratchet_arch.png` 2×1 `locked`/`released` 旧拉杆旁棘轮配重门拱），100% 保留 `WORLD_SOLID_LAYER = 1` / `MECHANISM_LAYER = 512`、双子节点结构、视口裁剪回视野自动重绘、`DECORATIVE_MOTION` 冻结及 `< 45` 绘制原语预算。
- **专项验收与 CI 合同（`godot/scripts/r20_mechanisms_pogo_shortcuts_art_validation.gd`、`.github/contracts/r20-mechanisms-pogo-shortcuts-art.yml`）**：
  - 覆盖 12 张图集 34 切片非空像素采样与状态差异校验、缓存单次加载校验、六章升降机/悬铃/三类捷径门态切换与强制降级回退、减动效/低闪/视口重绘/物理碰撞与零泄漏校验；本地通过 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`audit_particle_budget.py` 及 `r20`/`r12`/`r13`/`lift_service`/`cave_exploration`/`decorative_motion` 全部回归。

## 2026-12-19：六境敌怪击破切面飞屑、回响残影印记脉冲与第一章首庭圣路提灯工艺升级（R19-5）

- **六境材质击破飞屑、Boss 三拍共鸣环与危险签名饰带（`godot/scripts/enemy_effects.gd`）**：
  - 完整保留全部投射物/波浪/地面池/喷发/光束派生、远程炮口偏移（`ranged_muzzle_offset`）、`cancel_attack_effects`、`cancel_unarmed_attack_effects`、减闪（`reduced_flash`）与次级视觉预算管理；彻底移除全部抗锯齿绘制参数（零 `true` AA）。
  - 将 `EnemyDeathBurst` 与 `spawn_stationary_hit_chips` 升级为六境原创切面轮廓（`death_moss` 苔石缺口鳞片、`death_copper` 锻铜斜角片、`death_salt` 盐晶棱柱、`death_fiber` 锯齿织丝花瓣、`death_obsidian` 熔裂黑曜玻璃刺片、`death_silent` 象牙瓷拱冠残片），每枚飞屑均配有高光切面与墨线倒角，并将丝线碎屑升级为带流金结点的解缕绯丝波带。
  - 将 Boss 死亡三拍（`[0.0, 0.30, 0.62]`、`0.96s`）升级为墨线衬底 + 绯红与鎏金双层共鸣冲击波环、四段流金谐振断弧及沿波前散裂的丝结火星（减闪模式自动收敛结点密度）；为 `add_attack_type_signature` 与 `original_attack_arc` 增添非抗锯齿深墨衬底饰带，保留全部攻击类型签名几何与 5 点 `shockwave` 判别特征。
- **回响残影朝圣剪影、符文罗盘与淡金共鸣花瓣（`godot/scripts/enemy_reactive_tactics.gd`）**：
  - 完整保留全部反应战术时序（`evade_hop` / `riposte` / 防空判定 / 双槽协同）、回响 `0.45s` 延时、`40px` 半径与伤害判定、`cancel_echo_pulses`、`WARNING_Z -> DANGER_Z` 分层与减闪适配，全面移除抗锯齿绘制参数。
  - 将 `EchoAfterimagePulse._draw()` 升级为兜帽朝圣者残影与斜持针枪轴心（含鎏金护手），地面模式绘出向心收束符文罗盘椭圆与八方位刻度，空中模式绘出同心符文罗盘环，并在引爆窗口展开淡金/苍白尖拱共鸣爆裂花瓣。
- **第一章首庭苔钟庭院锻铁铜绿路灯（`godot/scripts/first_court_presentation.gd`）**：
  - 保持零新增 `preload`（完全兼容独立 `run_map_pin_relocation_contract.py`）、`OpeningRouteLamps` / `BrambleLamp_*` 命名、`z_index = -3`、单 `Sprite2D` 暖光子节点（`get_child_count() == 1`）以及全部圣坛温暖接口（`configure_shrine` / `shrine_warmth_node` / `set_shrine_lit`）。
  - 将 `PathLamp._draw()` 升级为苔石雕座、凹槽铜绿立柱与卷草托架、铆钉六角锻铁灯笼（双层暖色玻璃切面）、响应剑风摆动的分层余烬灯芯与尖顶锻铁顶环（零 `true` AA）；在 `DECORATIVE_MOTION.enabled == false` 下单次归零结算后实现零稳态重绘。
- **专项回归与合同（`godot/scripts/r19_enemy_bursts_first_court_craft_validation.gd`、`.github/contracts/r19-enemy-bursts-first-court-craft.yml`）**：
  - 覆盖六境材质切面飞屑、固定敌怪受击飞屑、Boss 三拍共鸣环与减闪收敛、非抗锯齿签名饰带、地/空回响残影脉冲与取消语义、首庭路灯工艺与低动效零稳态重绘；通过 Headless 与 OpenGL3 零报错零泄漏校验，以及首庭/圣坛/材质/技能美术/反应敌怪/低动效独立合同与全部静态门禁。

## 2026-12-19：19 印纹招式踪迹纹章、锻铜黑曜回血预留珐琅槽与手绘羊皮纸地图房间廓线工艺升级（R19-4）

- **19 印纹招式踪迹纹章（`godot/scripts/seal_presentation.gd`）**：
  - 完整保留 `IDS`（19 印纹）、`MAX_EFFECTS = 8`、`MAX_VOICES = 4`、`play_action` 与 `play_hit` 纯音频契约（`active_effect_count() == 0`）、`last_hit_id` / `hit_play_count` 统计、`cue_unblockable` 独立危险警示生成与 `ActionTrace.visual_style = "silk_starburst"` 默认值。
  - 新增覆盖全部 19 印纹与 `silk_starburst`、`bell_ripple`、`salt_prism`、`needle_lance`、`unblockable_warning` 五类视觉风格的原创纹章配置表（`SEAL_HERALDRY`、`style_for_action`、`heraldry_for_action`），全面移除抗锯齿绘制参数，以非对称针眼孔核心、绯线方向性缝针尾饰、锻铜钟纹波弧、结晶盐誓棱面、穿线缝针矛头与致死双冠尖饰强化辨识度，并严格落实 `reduced_flash` 减闪脉动与峰值亮度抑制。
- **锻铜黑曜回血预留珐琅槽（`godot/scripts/heal_reservation_track.gd`）**：
  - 严格保持 `segments(snapshot, extent)` 返回结构与几何契约、`_init()` 坐标 `Vector2(30, 236)` / 尺寸 `Vector2(300, 4)` / `MOUSE_FILTER_IGNORE` 与隐藏状态、以及 `update_snapshot` 的遮罩隐藏与深拷贝隔离。
  - 将 4px 纯色条升级为紧凑型黑曜锻铜凹槽、三段斜面珐琅填色（绯红中断损失 + 纵刻针记、鎏金可退还高亮、铅灰容量溢出斜纹）、段间锻铜菱形铆扣分隔件、左右针眼/矛尖终端饰件与进度小尖标，全面消除抗锯齿参数且零遮挡相邻 HUD 行。
- **手绘羊皮纸地图房间廓线（`godot/scripts/hand_drawn_map_room.gd`）**：
  - 坚守零 `preload` 独立契约，严格保留 `draw_ink`、`detailed`、`seed_value`、`stroke_scale` 与 `contours` 公开属性，全面清除抗锯齿绘制参数。
  - 为 `detailed == true`（真实碰撞廓线）与粗略房间框两种模式同步升级暖色羊皮纸底晕、内收墙体厚度斜影与上缘高光、双笔尖铁胆墨水复描以及四角制图十字准星短刻痕。
- **专项回归与合同（`godot/scripts/r19_seal_hud_cartography_craft_validation.gd`、`.github/contracts/r19-seal-hud-cartography-craft.yml`）**：
  - 覆盖三份脚本静态零 AA / 原创 IP / 零 `preload` 门禁、19 印纹与 5 风格 OpenGL3 实像素绘制、减闪与致死缩放校验、三段珐琅槽与端帽像素校验、地图房间详细/粗略/隐藏零像素校验；通过 Headless 与 OpenGL3 零报错零泄漏回归，以及 `seal_presentation`、`seal_combat`、`player_basic_attack_vfx`、`player_melee_feedback`、`audio_retirement`、`audio_voice_budget`、`heal_resource_readout`、`map_pin_relocation`、隔离合同运行器（`run_heal_hud_contract.py`、`run_map_pin_relocation_contract.py`、`run_map_control_layout_contract.py`）及全部 CI/台账静态门禁。

## 2026-12-19：第四至六章 Boss 革新专属危害与预警几何工艺升级（R19-3）

- **第四章断弦花匠母根与孢子爆散工艺（`godot/scripts/boss_overhaul_broken_string_gardener.gd`）**：
  - 完整保留 `WARNING_SECONDS = 0.75`、`ACTIVE_SECONDS = 1.65`、`RETRACT_SECONDS = 0.24`、`PULSE_INTERVAL = 5.4`、`STAND_OFFSET = 260.0`、`MIN_STAND_CLEARANCE = 115.0`、下劈弹跳判定框、`shared_wound_receipt` 及 `_is_reduced_flash()` 减闪开关。
  - 将 `ThornyMotherRoot` 预警与破土主根升级为温室碎石护领、暗土隆起层、扭结铁木树皮棱脊、琥珀树脂脉络与双侧倒钩玻璃藤玫瑰棘刺；将 `MotherRootSporeBurst` 升级为多层植物花萼与断丝花瓣辐射环，并全面移除抗锯齿线框参数。
- **第五章镜面新娘残影与黑曜镜枪工艺（`godot/scripts/boss_overhaul_silent_pilgrim_commander.gd`）**：
  - 完整保留 `CLONE_DELAY_SECONDS = 0.32`、`CLONE_ACTIVE_SECONDS = 0.14`、`CLONE_FADE_SECONDS = 0.16`、交叉钳击判定框、`shared_wound_receipt`、`boss_overhaul_live` 元数据校验与 `_is_reduced_flash()` 减闪开关。
  - 将 `MirrorCloneAfterimage` 及 `MirrorCloneRipple` 升级为多面水银镜池同心涟漪、倒影双侧哥特黑曜石镶银镜框碎刃、渐变尖锐银冰枪月牙刃弧与锻造罗盘星芒枪尖闪耀，并全面移除抗锯齿线框参数。
- **第六章静默王冠核心三阶段坍缩屏障与匙孔交叉光束工艺（`godot/scripts/boss_overhaul_silent_crown_core.gd`）**：
  - 完整保留 `TARGET_SHRINK_RATIO = 0.24`、`MIN_SIDE_SHRINK_RATIO = 0.055`、坍缩边界（`orig_min_x`/`collapsed_min_x`/`collapsed_max_x`/`orig_max_x`）、`ARM_ANGLES = [-0.26, 0.26]`、光束半径与反空判定、三阶段重劈前冲速度、`shared_wound_receipt`、`boss_overhaul_live` 校验及 `_is_reduced_flash()` 减闪开关。
  - 将 `CrownCollapseBarrierSet` 升级为象牙骨与鎏金边界方尖碑尖顶、地面锚定基座与绯红丝线谐振格网；将 `CrownKeyholeCrossBeam` 升级为锻金哥特匙孔徽章盾板、多层音叉谐振双轨光芯与非抗锯齿共鸣领环，并全面移除抗锯齿线框参数。
- **专项回归与合同（`godot/scripts/r19_boss_overhaul_ch04_ch06_craft_validation.gd`、`.github/contracts/r19-boss-overhaul-ch04-ch06-craft.yml`）**：
  - 覆盖五类核心危害/预警节点的预警、生效、消退与减闪模式渲染，通过 Headless 与原生 OpenGL3 零报错零泄漏校验，以及 `boss_ch03_ch04_overhaul_validation.gd`、`boss_ch05_ch06_overhaul_validation.gd`、`boss_stagger_combo_telegraph_validation.gd`、`boss_behavior_validation.gd` 与全部 Python 静态门禁。

## 2026-12-19：第 1–3 章 Boss 进阶机制专属危险几何与前摇工艺精修（WP-R19-2）

- 升级 `godot/scripts/boss_overhaul_rust_crown_guardian.gd`：完整保留 `CanopySporeShafts` 的 `0.65s` 预警、`0.36s` 爆发、`28px` 半宽判定、共享 `shared_wound_receipt`、`hostile_attack` 组与低闪烁开关，将原矩形与细线替换为穹顶铜钟冠冕共鸣光晕、带双股绯金神圣细丝的槽纹苔金孢子光帘、落地孢子花萼浮雕杯以及明确标注安全通道的地面阶梯标架，移除全部 GLES3 抗锯齿线参。
- 升级 `godot/scripts/boss_overhaul_sunken_hammer_smith.gd`：完整保留 `CrimsonCrossSilkWeb` 的 `0.75s` 绷紧闪白预警、`0.30s` 爆发、`14px` 判定半径、`is_taut_flashing()`、`hits_point()` 与 `shared_wound_receipt` 契约，将纯直线与圆点替换为锻铁楔钉锚板、双股绯红白热谐振丝线、拨弦菱形驻波节点、渐收剪刃斜切倒角多边形与交汇火花熔渣，移除全部 GLES3 抗锯齿线参。
- 升级 `godot/scripts/boss_overhaul_saltwhite_contract_judge.gd`：完整保留 `SaltCrystalStele`、`MantisCrossSlash`、`MantisAfterimage` 与 `SaltShardBurst` 的全部时序、受击盒、反击判定与低闪烁契约，为盐晶契碑补齐多棱面盐石倒角、双阶石座与鎏金契约封印刻纹（受损态含多叉裂纹微光），为十字斩升级鹅毛契刃渐收双斜面与火漆印中心，为残影与碎晶补齐羊皮银面纱折面与旋落双面盐晶折光，移除全部 GLES3 抗锯齿线参。
- 新增 `godot/scripts/r19_boss_overhaul_ch01_ch03_craft_validation.gd` 与 `.github/contracts/r19-boss-overhaul-ch01-ch03-craft.yml`，本地与 CI 均覆盖 Headless 及原生 OpenGL3（0 错误、0 泄漏）以及 Ch01–Ch03 Boss 回归套件与仓库全部静态门禁。

## 2026-12-19：五套圣所子弹窗与旧旅途归档浏览器锻铜火漆头饰工艺（WP-R19-1）

- 新增 `godot/scripts/sanctum_transfer_chrome.gd`，提供五套纯程序化 GLES3 无抗锯齿、顶层 `PAL_*` 配色、`ui_type_scale` 字阶、遵循 `decorative_motion` 冻结且静止零重绘（`< 60` 图元/控件）的原创头饰横幅：`ProfileCipherWaxSealBanner`（黄铜密码筒与导出/导入火漆就绪印章）、`JourneyChronicleFolioBanner`（缝线羊皮旧旅途页码点与核对铜扣）、`LoadoutSignetAnvilBanner`（锻铜方案铭印与重命名/复制线轴桥接）、`BatchReadBookmarkClaspBanner`（铜扣丝带书签束与未读火漆计章）以及 `WishVotivePactBanner`（刻纹誓愿蜡牌与绯线双环结）。
- 以 `ResourceLoader.exists("res://scripts/sanctum_transfer_chrome.gd")` + `load(...)` 空值回退方式安全接入 `godot/scripts/settings_profile_transfer_dialog.gd`、`godot/scripts/journey_history_browser.gd`、`godot/scripts/loadout_manager.gd`、`godot/scripts/journal_batch_read.gd` 与 `godot/scripts/wish_confirmation.gd`，确保独立合同沙箱零依赖断裂；补齐父/根视口自适应尺寸约束（适配 `1280×720` 与 `960×540`），清理分享码弹窗过期错误状态，并完整保留 `upgrade_e04_loadout_review` 变异目标、`journal_batch_read` 的 `dialog_text`/`get_label()` 契约及 `wish_confirmation.description` 属性契约。
- 新增 `godot/scripts/r19_sanctum_transfer_dialogs_validation.gd` 与 `.github/contracts/r19-sanctum-transfer-dialogs.yml`，本地完成无头与原生 OpenGL3 验证、`upgrade_e04_loadout_review.gd`、`dialog_viewport_fit_validation.gd`、`settings_construction_validation.gd`、`loadout_workbench_validation.gd`、`build_slots_ui_validation.gd`、`wish_reward_atomic_validation.gd`、三项独立合同运行器（`run_journal_batch_read_contract.py`、`run_journey_comparison_contract.py`、`run_reliability_98fd8e2f_r07.py`）及全部 Python 静态门禁检查。

## 2026-12-18：雕像厅三档陪练台建筑纹章与六区可选试炼钟碑／边界旗标／胜印工艺升级（R18-5）

- **雕像厅三档陪练场工艺与六章建筑纹章（`godot/scripts/sparring_arena.gd`）**：
  - 完整保留 `ORIGIN`、玩家与敌怪出生位、静态地板与边界墙碰撞体、高台与下劈钟坐标、轮次预告与到达保护计时、`story_flags` 三档印章落盘契约以及零新增外部 `preload` 的隔离运行兼容；清除文档注释中的旧外部术语并全面移除 GLES3 抗锯齿线框参数。
  - 在 `_draw()` 与 `SparringPogoNode` 中升级 100% 原创《绯线巡礼》铜钟绯线祭坛建筑舞台：黑曜与锻青铜圆台地板镶嵌与中央罗盘钟纹玫瑰、后排石雕栏杆、东西主边界石柱、匹配六个所属章节（`moss` / `copper` / `salt` / `fiber` / `obsidian` / `crown`）的立柱细节与双侧纹章挂旗、逐档递进的三档试炼火盆与穹顶徽饰（青铜 → 霜银盐 → 鎏金绯红）、高台石饰托座、轮次预告召阵双环，以及遵循 `flash_enabled` 减闪开关与零稳态重绘纪律。
- **六区可选试炼石碑、边界标准旗与蜡金胜印（`godot/scripts/optional_challenges.gd`）**：
  - 完整保留各区可选试炼、追踪狩猎与动态悬赏（易碎信物速递／跨房大狩猎）的全部玩法规则、碰撞体、锁门推入、击退宽限、防刷奖与持久化契约，并全面移除抗锯齿线框参数。
  - 升级 `EchoTrialBellVisual` 为六区配色的锻铜石雕试炼碑与双侧小火盆底座，顶饰镶嵌五类原创试炼浮雕纹（`combat_wave` / `aerial` / `no_heal` / `time_trial` / `precision`），战斗中实时呈现环形进度／宽限计时弧与条件完好／告警／失败视觉提示；新增 `ChallengeLockSealVisual` 绯丝封门印、`ChallengeBoundaryBannersVisual` 紧绷绯丝铜杆边界标准旗及 `ChallengeVictorySealBurst` 蜡金胜印爆裂，并同步润色 `HuntEmberTrackVisual`、`FragileCourierVesselVisual` 与 `GrandHuntCrimsonTrailVisual`。
  - 严格遵守 `DECORATIVE_MOTION.enabled`（静态稳态 0 重绘、带包围盒相机漫游可见性安全、且减少动效下瞬态胜印／失败提示仍正常计时消退并清理）与 `flash_enabled` 减闪门控。
- **专项校验与合同（`godot/scripts/r18_sparring_arena_challenges_validation.gd`、`.github/contracts/r18-sparring-arena-challenges.yml`）**：
  - 覆盖六章主题×三档陪练台绘制、轮次预告召阵环、下劈钟稳态、六区试炼碑×五类浮雕纹、进度／宽限／失败状态环、减少动效稳态 0 重绘与瞬态胜印消退、相机平移可见性、减闪门控及真实 World 试炼全流程；通过 Headless 与原生 OpenGL3 `--verbose` 零报错零泄漏校验，以及既有陪练、可选挑战、动态悬赏、减少动效与全部静态门禁。

## 2026-12-18：第二至六章地标建筑陈设与材质精修（WP-R18-4）

- 升级 `godot/scripts/rain_foundry_service_art.gd`（Ch02 雨铸渠道）：保留既有 `FoundryServiceBackground`（`z_index = -83`）、`FoundryWheelAxleRef`（`z_index = -82`）与 `FoundryServiceTreads`（`z_index = -1`）节点结构、四段地形表面与零碰撞契约；为上层水泵压力表增补阶梯黄铜表圈、六枚表圈螺栓、主副双级压力刻度、红区告警弧、铆接盘绕波登管与法兰截止阀，为暗槽渡槽增补铆接悬架托架与垂滴高光水珠，为 `wheel_shaft` / `spillway_ladder` 桁架增补锻铁三角角撑与轴承盖，并在 `WheelAxleReference` 增补分体轴承盖、油杯、轮辐 T 形角撑与随轮轴同步旋转的键槽黄铜键；全量移除抗锯齿线绘制参数并确保减弱动效冻结时稳态重绘为 0。
- 升级 `godot/scripts/archive_atrium_art.gd`（Ch03 盐白档案馆）：保留 `ArchiveAtriumDepth`、`ArchiveSaltReflectionAnchors` 与 `ArchiveAtriumBinding` 既有层级及未授权平台零挂载契约；在中庭双立柱凹槽增补哥特石拱花窗拱肩与圆窗浮雕，为 `atrium_shelf_a..e` 增补烫金皮面典籍书脊浮雕与锻铜 L 形书档扣，为 `atrium_f2_landing` / `atrium_f3_landing` 增补倒角石质阅读台托座线脚，并在 `secret_nook` / `sealed_stacks` 反射锚点细化多面盐晶棱镜微光（无剧透图标或假落脚台）；全量静态无视口裁切且零抗锯齿绘制。
- 升级 `godot/scripts/greenhouse_rootrun_art.gd`（Ch04 断弦温室）：保留 `SouthRootBeds`、`SouthRootCanopyBreak`、`TreeCrownGlasshouseDepth` 与 6 枚 `TreeCrownBranchFlex_crown_up_a..f` 独立载荷弯曲节点及平台下缘净空契约；为 `terrain_garden_floor_0_0` 根床增补盘错铁木树皮纹脊与琥珀树脂微光结节，为东侧破顶天窗增补维多利亚锻铁花格窗棂、碎玻璃棱片与裂窗露珠高光，为 `tree_crown` 钢拱增补铆钉列、花格拱肩环与叶节芽点细节；严守 `MOTION.enabled == false` 零稳态重绘冻结。
- 升级 `godot/scripts/obsidian_switchback_art.gd`（Ch05 黑曜巡礼道）：保留 `SwitchbackBasaltFaces`（含 18px 薄玄武岩深度）、`SwitchbackDistantButtress`、`SwitchbackBrazierBack`（风动响应与零子项）、`SwitchbackBrazierRimLight` 与 `SwitchbackTreadTies`（精确 2 枚非抗锯齿 `Line2D`）契约；为玄武岩柱面增补风蚀六角节理与裂隙高光，为西侧远景扶壁增补哥特垛口尖塔与箭窗微光，为三座区域火盆增补锻铁三足、竖肋火笼、炽热炭床与阶缘火光倒角（不抬高房间整体亮度，减弱动效归零且稳态 0 重绘）。
- 升级 `godot/scripts/crown_runback_art.gd`（Ch06 无声王冠）：保留 `CrownRunbackLandmarks`（`z_index = -82`、零子项与精确两处 `anchors` 坐标）；为 `core_shaft` 与 `crown_ribs` 增补白骨鎏金哥特三层廊拱花格、圆花窗与肋拱撑杆，为 `save_late_runback` 增补锻铜圣所灯笼笼格与绯红灯芯，为首领门拱增补仪式音叉门楣浮雕与同心声纹弧；全量静态无裁切、零抗锯齿与零竞品 IP 术语。
- 新增 `godot/scripts/r18_chapter_setpiece_architecture_validation.gd` 与 `.github/contracts/r18-chapter-setpiece-architecture.yml`，本地通过 Headless 与 Native OpenGL3 `--verbose`（Ch02–Ch06 零错误零泄漏）、`rain_foundry_experience`、`salt_archive_experience`、`greenhouse_experience`、`obsidian_experience`、`silent_crown_experience`、`vertical_ch03_ch04`、`spiral_crown_ch05_ch06`、`ch06_hidden_route`、`world_material`、`decorative_motion`、`run_decorative_motion_contract.py` 及全部 Python 静态门禁。

## 2026-12-18：六区手绘地表生态与压顶石、1.36x/1.52x 虚焦前景柱悬与 64 槽材质触地特效工艺升级（R18-3）

- **六区手绘压顶石与地表生态微景批渲染（`godot/scripts/world_surface_foliage.gd`）**：
  - 完整保留 `SurfaceCopingStatic`（`z=-1`）、`SurfaceFoliageBack`（`z=-1`）与 `SurfaceFoliageFront`（绝对 `z=13`）节点名称、零子节点、零 `Polygon2D`、零碰撞及全部公开属性与接口；全量移除抗锯齿线框参数，将全部无贴图图元统一收敛至预分配 `TriBatch` 经单次 `RenderingServer.canvas_item_add_triangle_array()` 提交（每层稳定 `<= 1` 次 GL 绘制调用）。
  - 精修六大区域手绘压顶石檐口（苔藓绒垫与地衣点、铸铁铆钉护板与凝露珠、盐白凹槽檐线与盐霜晶、温室藤蔓嵌槽与琥珀树脂滴、黑曜裂隙余烬纹、静冠镶银红丝嵌线），并丰富至 29 类原创地表生态母题（苔钟蕨类/三叶草/残钟杯/荧光菌露帽、铸雨渠法兰短管/铆钉板/凝露洼、盐白书馆撕角羊皮纸/盐晶棱柱/蜡封卷筒、断弦温室卷曲藤芽/琥珀孢子荚/钟铃花、黑曜朝圣路灰烬冢/灼边祈愿签/断戟残旗、静冠核心银音叉芦苇/绯红丝结饰）。
  - 修复减动模式（`MOTION.enabled == false`）下的跨房可见性刷新与静态零重绘：`_process()` 始终在减动早退前执行 `refresh_view()` 并刷新三层可见视野，同时监听 `NOTIFICATION_VISIBILITY_CHANGED`，确保跨房探索不漏画压顶石与植被，镜头静止时稳态重绘数为 0。
- **1.36x / 1.52x 虚焦前景建筑柱悬与散景光斑工艺（`godot/scripts/world_foreground_occluders.gd`）**：
  - 保持普通 `Node2D` 挂载（绝不使用 `Parallax2D`）、零运行期动态子节点、零 `Polygon2D` 与 `DEFOCUS_SHADER` 全部材质参数及 155px 玩家/激战敌怪透视退让孔径（退至 `0.18`）；将 `ForegroundDoorwayPlane`（`1.36x z=16`）、`ForegroundUltraNearPlane`（`1.52x z=19`）与 `ForegroundBokehPlane` 全部改造为单批 `RenderingServer.canvas_item_add_triangle_array()` 提交。
  - 新增静态挂接的 `ForegroundDoorwayArchPlane`（`z=16`）与 `ForegroundUltraArchPlane`（`z=19`）单批无贴图建筑剪影层，绘制六大区域原创虚焦前景建筑柱与吊悬剪影（雕石钟楼柱与青铜悬炉、铆接工字钢支柱与吊钩滑轮、哥特拱肋柱与卷轴垂幡、交织温室冠枝与孢子提灯、裂面玄武巨石与铁链火盆、镶银静冠飞扶壁与调音垂坠），同步遵循 155px 焦点退让孔径、视口裁剪及减动模式下镜头移动刷新与静止零稳态重绘。
- **64 槽零 GC 材质触地特效与减动/减闪安全收尾（`godot/scripts/world_surface_vfx.gd`）**：
  - 保留 `WorldSurfaceVfx`（`z=34`、`CAPACITY = 64`）、零子节点、全部材质映射与锻炉火星单次弹地冷却梯度；扩展 `stone`/`metal`/`water`/`wood`/`ash`/`bone` 材质别名与 `slash` 事件路由，引入雕刻石/骨/木多面飞屑（`SHAPE_CHIP`）、折射盐晶/琉璃棱屑（`SHAPE_SHARD`）、琥珀花粉与绯丝尘埃团（`SHAPE_POLLEN`）以及双环椭圆水波涟漪（`SHAPE_RIPPLE`），全量改写 `_draw()` 为预分配单批 `RenderingServer.canvas_item_add_triangle_array()`（0 抗锯齿参数、1 次绘制调用）。
  - 严格钳制异常帧间隔 `delta`（拒收非有限值与 `<= 0`、单步上限 `<= 0.1s`），确保在 `DECORATIVE_MOTION.enabled == false` 或 `flash_enabled == false` 下瞬态飞溅、火星与静默印记均平滑衰减至 `active_particle_count() == 0`（零冻结残留）。
- **专项校验与 CI 合同（`godot/scripts/r18_world_foliage_occluders_vfx_validation.gd`、`.github/contracts/r18-world-foliage-occluders-vfx.yml`）**：
  - 通过 Headless 与 Native OpenGL3 `--verbose` 专项校验（零报错、零泄漏，实测真实 GL 绘制调用批合并、减动跨房刷新与静止零重绘、以及 64 槽减动/减闪粒子清零），并通过 `world_rim_validation.gd`、`world_material_validation.gd`、`parallax_layout_validation.gd`、`decorative_motion_validation.gd`、`rain_foundry_experience_validation.gd`、`ritual_setpieces_water_validation.gd`、`tools/run_decorative_motion_contract.py` 及全部 Python 静态门禁。

## 2026-12-18：战记复盘铭牌、旅记查词光学尺、来源回看手抄册头与设置方案游标对照桥（U01 / U05 / U06 R18-2）

- 新增 `godot/scripts/archive_tactics_chrome.gd`，以原创锻铁、黄铜游标、暗羊皮、绯线与青绿釉视觉语言实现四款轻量非交互程序化标头控件（`MOUSE_FILTER_IGNORE`、`FOCUS_NONE`，在 `_init()` 设定默认 `name` 且不在 `_ready()` 覆盖，严格限制单控件 `< 42` 非抗锯齿 GLES3 图元、顶层 `const PAL_*` 色板、`ui_type_scale.gd` 字号、`decorative_motion.gd` 动效冻结，且零新增未译中文字符串）：
  - `CombatTallyPlaqueBanner`（`godot/scripts/combat_desk.gd`，42px）：实时映射已保存战斗观察总数/可见条目、筛选模式徽记、比较联环及所选记录的承伤与格挡/及时格挡节奏双条。
  - `ScholarMagnifierFindBanner`（`godot/scripts/journal_find_dialog.gd`，40px）：黄铜光学透镜与手稿行位标尺，实时区分空查询、命中浏览（当前序号/总命中数与有界采样刻度）、零命中与超限拒绝状态，并同步区分大小写 `Aa` 铜印。
  - `DetachedSourceFolioBanner`（`godot/scripts/journal_source_desk.gd`，40px）：独立回看锁扣徽记、绯线串联来源节点刻度与条目类别纹章，随上一条/下一条/下拉选择器及关闭清空实时联动。
  - `ProfileDiffVernierBanner`（`godot/scripts/settings_comparison_dialog.gd`，42px）：左右方案双印记、比较范围徽记与十段游标差异/相同比例刻度，随方案切换、左右交换、范围筛选、仅看不同项及外部变更失效/重载实时刷新。
- 四处弹窗均通过 `ResourceLoader.exists("res://scripts/archive_tactics_chrome.gd")` 与 `load(...)` 延迟加载并提供空回退，零侵入 `ui.settings` 启动构造预算（`settings_construction_validation.gd`），微调内容区最小高度并在 `journal_find_dialog.gd` / `journal_source_desk.gd` 打开时按视口约束 `min_size` 以完整通过 `1280x720` 与 `960x540` 视口适配。
- 新增 `godot/scripts/r18_archive_tactics_craft_validation.gd` 与 `.github/contracts/r18-archive-tactics-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下验证全部四款标头状态机、动效冻结、视口适配与音频零泄漏回收，并通过 6 项隔离合同与全部 10 项静态门禁。

## 2026-12-18：行程草案羊皮书架、排程交接铜规桥、钟龛补给天平与工匠坩埚清单（U01 / V04 R18-1）

- 新增 `godot/scripts/expedition_market_chrome.gd`，以原创骨卷羊皮、锻铜罗盘、绯线桥拱、琥珀碎钱天平与炼金坩埚工艺语言实现四款轻量非交互程序化标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`、在 `_init()` 设定默认节点名且不在 `_ready()` 覆盖、单控件高度 40–42px 且严格低于 42 个 GLES3 非抗锯齿图元、顶层 `const PAL_*` 色板、`ui_type_scale.gd` 字号、`decorative_motion.gd` 动效冻结单次脏重绘及零未译中文文本）：
  - `DraftParchmentRackBanner`：挂载于 `godot/scripts/expedition_draft_dialog.gd`，以 8 格骨卷书架、所选草案 6 站绯线珠点与有效性火漆印实时反馈保存、载入、删除与选择状态，并在输入变更或重新选择列表项时立即清除过期错误态。
  - `HandoffCompassBridgeBanner`：挂载于 `godot/scripts/itinerary_handoff_dialog.gd`，以锻铜测绘分规与绯线桥拱对比当前行程与候选排程的增补、保留、移除站点数，在确认交接后锁定为已提交态。
  - `ResupplyScaleLedgerBanner`：挂载于 `godot/scripts/resupply_planner.gd`，以钟龛药房双盘黄铜天平、琥珀碎钱预算条、补给份数珠点与已存清单火漆印随数量、预设、排序、保存与读取实时联动。
  - `CraftCartCrucibleBanner`：挂载于 `godot/scripts/craft_cart.gd`，以黄铜坩埚与 8 格分批清单条实时展示已选/可选方案数、碎钱与材料净消耗、可负担性与二次确认预备态。
- 四处弹窗均通过 `ResourceLoader.exists("res://scripts/expedition_market_chrome.gd")` 与 `load(...)` 延迟加载并保留空回退，在挂载横幅时同步收紧内层列表/滚动区最小高度，确保 `1280x720`、`960x600` 与 `960x540` 视口完整适配且五项隔离沙箱合同零报错。
- 新增 `godot/scripts/r18_expedition_market_craft_validation.gd` 与 `.github/contracts/r18-expedition-market-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下验证四款横幅全状态、动效冻结、视口适配与音频零泄漏回收，并通过 5 项隔离合同、`dialog_viewport_fit`、既有回归及全部静态门禁。

## 2026-12-18：第 3–6 章九类空间行进机关机械与植物镂雕工艺升级（WP-R17-5）

- **盐白档案库与断弦温室四类机关（`godot/scripts/kinetic_archive_greenhouse.gd`）**：
  - 彻底清理旧注释中的外部参考词与全脚本 GLES3 抗锯齿线框参数，100% 保留 `AnimatableBody2D` / `StaticBody2D` 碰撞层、形状尺寸、组归属（严禁加入 `hazard` 或 `pogo_surface`）、位移速度、开花时序（`0.15s` 展开、`110px` 踏面、`3.5s` 盛开、`0.85s` 凋落预警）与公开接口；在容器 `_process` 与 `_physics_process` 早期同步视口可见性，确保减动效模式下镜头切入非出生房时机关始终可见。
  - `sliding_bookcase` 升级带齿条轨道的黄铜滑轨终端挡块、旋转带轮缘黄铜滑轮、哥特雕花灰木檐口与绯红火漆典籍书脊，并在滑移期间喷射菱形盐晶屑与减闪安全摩擦火星；`counterweight_scale` 升级锻青铜桁架平衡梁、随双盘落差偏转的中央刻度盘指针、紧绷连环锁链节与带浮雕边铆的斜切双铜盘。
  - `bloom_bud_platform` 升级多层绯丝与琥珀叶脉展开花萼花瓣、金色花蕊露珠冠，以及凋落预警窗口内清晰可辨的花瓣上卷与抖动提示；`silk_catapult` 升级雕骨镶铜弦轴桩、拨弦时呈现驻波谐振节点的多股缠绕绯红竖琴弦与减闪安全的瞬态金色共鸣波纹弧。
- **黑曜朝圣道与静默王冠五类机关及尖塔饰层（`godot/scripts/kinetic_obsidian_crown.gd`）**：
  - 全面移除 GLES3 抗锯齿线框参数并保持全部物理刚体与公开接口不变；`SkySpireBackdrop` 在 `DECORATIVE_MOTION.enabled` 早退前先追踪视口位移并刷新可见尖塔拱肋层，静态一次性饰层 `HighCrownBelfryDressing` 永不做视口剔除并升级柱头与钟冠雕饰。
  - `gale_gust_zone` 升级区间边界玄武岩风标图腾（静风期亦常显标界）、随风相平滑缩放的墨灰气流丝带与减闪/减动效安全余烬火星；`funicular_carriage` 升级斜坡齿条铁轨枕木、车底啮合黄铜小齿轮、黑曜青铜护栏立柱与随运动摆动（减动效归零）的琥珀车灯。
  - `clockwork_conveyor` 升级端轮擒纵链轮、上下回程联动黄铜履带板与张紧梁铆钉；`gear_pendulum_perch` 升级枢轴擒纵冠轮与叉瓦、配重铜锤尖饰及水平万向节朝圣踏台；`resonance_phase_bridge` 升级双端音叉共鸣桩、实相银骨谐振镂雕桥面、减闪安全的消逝前钟鸣闪烁提示与虚相半透幽丝交叉格栅。
- **专项回归与合同（`godot/scripts/r17_late_chapter_kinetics_craft_validation.gd`、`.github/contracts/r17-late-chapter-kinetics-craft.yml`）**：
  - 覆盖 9 类机关的物理/时序/非抗锯齿/零外部 IP 静态检查、减动效非出生房镜头移动与 Ch06 2400px 尖塔攀升可见性校验、以及减闪模式渲染；通过 Headless 与 Native OpenGL3（`--verbose` 零报错零泄漏），并回归 `vertical_ch03_ch04_validation.gd`、`spiral_crown_ch05_ch06_validation.gd`、`trap_free_world_validation.gd`、`decorative_motion_validation.gd`、`tools/run_decorative_motion_contract.py` 与全部 10 项静态门禁。

## 2026-12-18：六域合批平台支撑柱廊、竖向岩壁角石壁柱与钟龛静憩仪式精修（WP-R17-4）

- 升级 `godot/scripts/platform_structural_supports.gd`：保持 `z_index = -7`、零子节点、零碰撞体、100% 独立平台锚固与 `world_structural_ink_art.gd` 诊断统计兼容；彻底移除全部 `antialiased = true` 与逐帧视口裁剪 `_process()`，将六大巡礼域（苔钟庭雕钟柱头与阶梯石座/垂苔托架、沉雨铜渠铆接角板/交叉斜撑工字钢与管道卡箍、盐白书塔哥特肋拱飞扶壁与盐晶柱头、断弦花穹编织铁木根拱与暖琥珀树脂节、黑曜古道倒角六棱玄武岩柱与锻铁箍环、无声王冠骨金镶嵌尖拱柱廊）连同手绘黑墨轮廓与锻造铆钉统一编译为 `RenderingServer.canvas_item_add_triangle_array()` 静态合批，每域仅需 1 个 GL Draw Call 即可全图常驻显示。
- 升级 `godot/scripts/cave_vertical_wall_dressing.gd`：保持 `z_index = 13`、零子节点、零碰撞体及 `VisibleRockMass`/`rim_descriptors` 零改动；移除逐帧视口裁剪并将六域竖向岩壁精修（苔钟庭倒角块石角石与灰缝凹口、沉雨铜渠铆接钢板与双螺栓、盐白书塔哥特书龛壁柱、断弦花穹苍老根皮脉络与琥珀节点、黑曜古道碎裂黑曜石棱楔、无声王冠骨银尖肋）合批为单次 `RenderingServer.canvas_item_add_triangle_array()` 绘制，离线离场房间在关闭装饰动效时仍完整着装。
- 升级 `godot/scripts/ritual_setpieces.gd`：彻底清理注释中遗留的外部竞品措辞并替换为《绯线巡礼》原创仪式语境，移除全文件所有 `antialiased = true` 绘制调用；精修钟龛静憩（暖金圣堂光晕、雕铜钟纹细饰、双谐波脂金共鸣环、记忆回声丝缕与曳尾绯丝微尘）、织坛觉醒卷轴饰件与守门印流苏、败落首领残壳微光回声丝；修复首领败北瞬态丝束收束与装饰动效开关切换/相机位移时的重绘刷新，完整保留 1.08× 呼吸拉近及移动瞬时回正、降低动效冻结语义与 `flash_enabled` 闪光防护。
- 新增 `godot/scripts/r17_world_supports_walls_ritual_validation.gd` 与 `.github/contracts/r17-world-supports-walls-ritual.yml`，本地通过 Headless 与 Native OpenGL3（0 错误、0 泄漏、六域支撑与岩壁单节点实测 GL Draw Call `<= 4`）以及 `ritual_setpieces_water_validation.gd`、`world_material_validation.gd`、`parallax_layout_validation.gd`、`decorative_motion_validation.gd`、`first_court_experience_validation.gd`、`creature_deboil_structural_validation.gd`、`tools/run_decorative_motion_contract.py` 和全部静态门禁。

## 2026-12-18：来源卷首钟针饰带、六区心愿蜡牌架、资源炼药天平与设置方案蜡印案头（U01 / V04 R17-3）

- 新增 `godot/scripts/codex_chronicle_chrome.gd`，以《绯线巡礼》原创古铜锻纹、暗羊皮、绯线封蜡与松脂琥珀视觉语言实现四款紧凑型纯程序化 `Control` 标头横幅（42px 高度，均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，默认 `name` 仅在 `_init()` 设定且不于 `_ready()` 覆写，严格保持单控件 `< 50` 个 GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字阶、全局字库解析、零新增未译中文与 `decorative_motion.gd` 动效冻结）：
  - `CreditsMemorialHeader`：延迟挂载于 `godot/scripts/credits_reader.gd` 的 `_build()` 内，以哥特钟针卷首徽记、分类书签槽（全卷 / I–IV）与批量条目刻度实时呈现当前分类、检索状态、筛选/总条目数及所选条目位置。
  - `KnownWishVotiveBanner`：挂载于 `godot/scripts/known_wish_dialog.gd` 的 `_ready()` 内，锻造六区悬吊蜡牌架（I–VI）与绯线进度标尺，按已登记的六区心愿实时区分未登记、待核对、已备齐与已完成状态，并联动显示另留一份出示信物的护印菱标。
  - `ResourceApothecaryBanner`：延迟挂载于 `godot/scripts/resource_purpose_dialog.gd` 的 `ensure_built()` 内，绘制古铜研钵、随缺额/已备齐倾斜的松脂琥珀天平及四枚用途徽章（制作 `craft` / 补给兑换 `exchange` / 校习升级 `upgrade` / 线术仪轨 `quest`），与当前选中资源及只看已备齐筛选实时同步。
  - `ProfileSignetBanner`：延迟挂载于 `godot/scripts/settings_profiles_desk.gd` 的 `_build()` 内（保持 `window.column.get_child(0)` 原有说明标签位置），呈现六枚雕纹蜡印方案槽（I–VI）、当前选中六角印章、应用范围刻度与双印对比及差异条数状态。
- 四处窗口脚本均通过 `ResourceLoader.exists("res://scripts/codex_chronicle_chrome.gd")` 与 `load()` 延迟加载并提供空回退，零新增 `ui.settings` / `ui.bag` 初始控件，并同步微调列表/正文最小高度以确保 `1280×720` 与 `960×540` 视口适配及全部隔离沙箱合同通过。
- 新增 `godot/scripts/r17_codex_chronicle_craft_validation.gd` 与 `.github/contracts/r17-codex-chronicle-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --fixed-fps 60 --verbose`）下验证全部四款横幅渲染差异、图元预算、动效冻结、实机弹窗联动与音频零泄漏回收，并通过全部隔离合同、既有回归与 10 项静态门禁。

## 2026-12-18：感官与无障碍子窗锻铜校准仪、黄铜测距框、声号路由台与黑曜纹章字幕预览（U01 / V04 R17-2）

- 新增 `godot/scripts/sanctum_sensory_chrome.gd`，以原创《绯线巡礼》锻铜、古青铜、暗铁凹槽、黑曜丝绒与绯线金饰语言实现四款 `42px` 非交互程序化横幅（均设为 `MOUSE_FILTER_IGNORE`、`FOCUS_NONE`，默认节点名在 `_init()` 中设定且不在 `_ready()` 覆盖，单控件 `< 60` 个 GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字阶、零未译中文字符及 `decorative_motion.gd` 冻结单次脏重绘语义）：
  - `ControllerComfortBanner`（挂载于 `godot/scripts/controller_comfort_dialog.gd`）：以锻铜摇杆死区环、偏心震动配重声波弧与五段命中停顿摆轮实时对比 `baseline` 与 `candidate` 暂存变化，同时保留首子节点 `intro` 标签不变。
  - `CameraViewfinderBanner`（延迟挂载于 `godot/scripts/camera_observation_dialog.gd` 首次 `open()`）：以光学黄铜测距框与房间取景角标、前瞻矢量与等待时长游标、双侧镜头震动阻尼弹簧实时展示观察模式与距离变化，且不在设置页构建期增加任何 `ui.settings` 控件。
  - `AudioHornRouteBanner`（延迟挂载于 `godot/scripts/audio_output_dialog.gd` 的 `ensure_window()`）：以蚀刻古铜声号共鸣弧、当前与候选项路由节点桥及五态确认印章只读呈现设备路由与保存状态，不修改任何音频路由逻辑且保留首子节点 `explanation` 标签不变。
  - `DangerHeraldicBanner`（延迟挂载于 `godot/scripts/danger_caption_desk.gd` 的 `_build()`）：以黑曜鎏金警示盾徽、1–3 条叠层字幕槽位标牌（`danger_caption_limit`）与高对比度底板实时预览块（`danger_caption_contrast`）呈现候选配置，未确认前不改动实时无障碍偏好。
- 四处子窗均通过 `ResourceLoader.exists("res://scripts/sanctum_sensory_chrome.gd")` + `load(...)` 延迟加载并支持空回退，同时微调内区高度并接入布局适配以确保 `1280x720`、`960x600`（含大字英文）与 `960x540` 视口完整容纳窗口与确认/取消按钮，且保持 `settings_construction` 分帧控件上限不变。
- 新增 `godot/scripts/r17_sanctum_sensory_craft_validation.gd` 与 `.github/contracts/r17-sanctum-sensory-craft.yml`，本地完成 Headless 与原生 OpenGL3（`--verbose`）验证（零报错、零泄漏）、`settings_construction` / `settings_dialog_layout` / `dialog_viewport_fit` / 四项独立沙箱合同与全部 10 项 Python 静态门禁。

## 2026-12-18：织机圣匣构筑对比条、炼金兑换链蓝图、绯线线轴预留标尺与封蜡清单标头（U01 / V04 R17-1）

- 新增 `godot/scripts/workshop_loom_chrome.gd`，以《绯线巡礼》原创锻铜、暗曜石板、绯线与封蜡视觉语言实现四款轻量纯程序化非交互 `Control` 工艺标头（默认 `name` 仅在 `_init()` 中设定、`MOUSE_FILTER_IGNORE`、`FOCUS_NONE`、高度 `42px`、单控件严格 `< 42` 非抗锯齿 GLES3 图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字号、零未译中文及 `decorative_motion.gd` 动效冻结）：
  - `LoadoutReliquaryBanner`：挂载于 `godot/scripts/loadout_restore_dialog.gd`，按 `quote` 实时展示契印切换徽章、八槽位保留/替换/空槽/不可用节点、绯线连缀与生命/绯线容量截断提示。
  - `ConversionBlueprintBanner`：挂载于 `godot/scripts/material_conversion_plan_dialog.gd`，以黄铜坩埚与四阶兑换室蓝图实时映射库存、分帧搜索进度、兑换步数与目标持有率/缺额。
  - `ThreadBobbinGaugeBanner`：挂载于 `godot/scripts/thread_budget_dialog.gd`，以锻铜线轴、八项草案槽点与分段绯线预留标尺实时显示疗伤预留、各动作费用与可用余额/缺口。
  - `BuildReceiptWaxBanner`：挂载于 `godot/scripts/build_receipt_dialog.gd`，以绯红封蜡印章、分桶随包文件核对点阵、字节进度轨、脏工作树标点与短提交号实时呈现随包清单核对状态。
- 四处弹窗均通过 `ResourceLoader.exists("res://scripts/workshop_loom_chrome.gd")` + `load(...)` 延迟加载并带 `null` 安全回退，确保全部 6 项隔离沙箱合同（`run_loadout_restore_contract.py`、`run_material_conversion_plan_contract.py`、`run_material_exchange_maximum_contract.py`、`run_thread_budget_contract.py`、`run_build_receipt_contract.py`、`run_credits_reader_contract.py`）零报错，同时微调内部列表/文本区高度以严格适配 `1280×720` 与 `960×540` 视口。
- 新增 `godot/scripts/r17_workshop_loom_craft_validation.gd` 与 `.github/contracts/r17-workshop-loom-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下通过全部状态矩阵、动效冻结、视口适配、音频零泄漏回收与 10 项静态门禁验收。

## 2026-12-18：补齐《绯线巡礼》手绘美术图集（#1035 素材交付）

按 [#1035 的美术清单](https://github.com/superman2003/Crimson-Thread-Pilgrimage/blob/f222bcab357460dbeafa35f9caf7fbda9a6c64af/docs/MISSING_ART_ASSETS_MANIFEST.md) 制作原创图集。成品按清单路径放在 `godot/assets/`，配套 Godot 4.6.1 导入文件。切片坐标、锚点和 SHA-256 见 `art_requests/missing_art_v1/manifest.json`。本次交付限于素材，游戏脚本、碰撞和交互逻辑保持原状。

- P0 世界交互机关 59 项、P1 界面与图标 35 项、P2 场景与叙事 57 项、P3 前景与特效 22 项。共 173 项，交付 178 张 RGBA8 PNG、752 个切片，图像合计 28.18 MiB。全部成品图走 Git LFS。
- `D-003` 采用清单建议的六张 1024×512 图集，每项线术一张。两行分别是 A、B 分支，各有四帧。按清单的 `id` 查找需求，按 `key` 区分文件。全套图集包含 27 个可重复取样的区域，位于 `tiles` 字段。
- 以独立 Godot 4.6.1 项目按相同资源路径导入 178 张纹理，核验尺寸、透明度与 mipmap，并通过 `AtlasTexture` 读取 752 个切片。另校验了透明留白、越界、重叠、重复文件与 SHA-256。游戏内挂载、九宫格拉伸与实际战斗节奏仍需对应功能分支联调。

## 2026-12-18：全量缺失美术素材与程序化线条/几何替代替换清单（GPT 批量生成版，V01 / V03 / V04 R15-6）

- 新增独立美术生产清单文档 `docs/MISSING_ART_ASSETS_MANIFEST.md`，面向 GPT 批量生成 2D 精灵、圣匣 UI 框体、世界交互机关、场景生态与战斗序列特效，零改动游戏运行时代码与台账汇总文件（仅新增本清单与本条台账记录）。
- 基于自动化全量代码审计，对 `origin/main` 全部 `461` 份运行时脚本（检出 `115` 份含 `_draw()` / `Line2D` / `Polygon2D` / `StyleBoxFlat` / `Image.create` 程序化绘图脚本，`godot/scenes/*.tscn` 为 `0` 处内嵌几何占位）以及 `R10–R15` 共 `31` 条分支（`18` 份新增纯程序化模块与 `30+` 份增强脚本）完成逐项排查，并与 `godot/assets/` 现有光栅资产（主角缠线小偶 32 状态 172 帧、6 位 Boss、47 种原创生物目录、25 位 NPC、基础 `original_interactables`/`original_items`/`flat_maps`/基础 VFX 图集）逐一比对去重。
- 清单按《绯线巡礼》五材质体系（绯线、古青铜、盐白晶岩、琥珀松脂、黑曜玄武岩）与六章色板给出可直接复制的中英双语母版前缀 Prompt、技术交付红线及 Godot 4.6 `.import`/挂载回填指南，并逐项拆分 **173 项独立可直出素材条目**（零笼统合并，含落盘路径、尺寸帧数锚点、色值与单品 GPT Prompt）：
  - **门类 A（81 项：59 项 P0 + 22 项 P2）**：涵盖升降轿厢/滑轮/悬灯、6 章下劈悬铃、物理捷径铁栅/放桥/棘轮拱、五大章节全套空间动力学机关与钟路站点、6 章 4 损态可破坏暗墙与 6 章隐蔽缝隙线索、8 能力封印石碑、3 座终局命运冠门与 3 座战后钟龛纪念碑、归途结丝茧与三阶收集圣台、Boss 封印钟门、可选试炼实体、全部 12 件场景叙事遗物、3 种路标支架与 7 区徽记、线术练针桩与战具发条木偶靶、实体掉落物、6 章穹顶悬挂摆件及 6 章生态小生物。
  - **门类 B（43 项：35 项 P2 + 8 项 P3）**：涵盖休息钟龛织毯/蜡烛/香炉/暖光灯晕、6 章平台台沿线脚与拱心石、6 章承重拱托柱廊、6 章竖直岩壁切面镶边、全部 25 种地表生态植被与构件图集、6 章弹性摇曳植丛与落瓣、6 章视差前景剪影画框、6 章天象微粒与体积光束/散景/接触软影，以及 6 章特色房间线稿建筑专景。
  - **门类 C（35 项：35 项 P1）**：涵盖标题剧场幕框与主徽标、战斗 HUD 锻铜底板/生命器皿/绯线丝轴/契印槽/Boss 血条、通用九宫格按钮、暂停圣匣与对话烛光画框、成就铭牌与危险预警横幅、羊皮堪舆地图与罗盘图钉路线箭、三大契印织机曼陀罗与四流派镶槽锁链、行囊标本台与旅记花边、演武厅 6 座 Boss 雕像与三阶勋章/四重枷锁、愿板通告卡/六区火漆与炼金天平、结局彩玻玫瑰窗、三槽存档锁扣与钟路归返拱门、双井设置校准器与摇杆游标仪、R15 巡礼行程链/目标星盘/目录八类索引/12 课练针勋章架/四圣所子弹窗，以及补齐 `hand_drawn_assets.gd` 回退的 7 件叙事物品、2 件新战具与 6 枚旧第三方占位图标。
  - **门类 D（14 项：14 项 P3）**：涵盖主角胸结绯丝带条带、三契印新月刀光拖影、六大线术 × 12 分支专属序列、6 战具（含纯程序化 `tri_pin`/`spike_sphere`）、身法动效与突进/钩索、命中星芒/拼刀钟环与 4 材质受击碎屑、契印常驻环光/疗伤/格挡/受击层、Boss 失衡破防与 6 位 Boss 转阶段爆发、10 类精英怪绯焰光环与余烬消散、敌方预警与光束端盖、6 类敌体状态符印，以及水面飞溅水花柱与涟漪序列。
- 已通过全量静态验证：`tools/build_ledger.py --validate`、`tools/test_build_ledger.py`、`tools/ci/contracts.py lint`、`tools/ci/test_contracts.py`、`tools/ci/check_binary_budget.py`，并经脚本核验 173 项条目编号连续、分类汇总零偏差、零竞品敏感词、工作树仅含两份新增文档。

## 2026-12-18：六区体积散景光斑与受击日冕、前景悬垂剪影工艺与四层平台建筑托座（WP-R15-5）

- 升级 `godot/scripts/world_lighting_atmosphere.gd`：严格保留 `FAR_MOTES_Z=-81`、`MID_RAYS_Z=-6`、`FORE_GLOW_Z=14`、`FORE_KISS_RATIO=0.22`、`HIT_FLASH_SLOTS=8`、`HIT_FLASH_DURATION=0.09`、`HIT_FLASH_RADIUS=96.0`、`CaveSight` 暗室抑制、`DECORATIVE_MOTION` 冻结与 `flash_enabled` 减闪门控，并修复减闪开启时立即清空残余受击闪光槽位；为双深度散景光点新增穿过丁达尔光束时的六区几何闪耀（苔钟窟金铃花粉环、铸雨渠青琥珀蒸汽光斑、盐白书库菱形盐晶切面、断弦温室双环荧光孢子、黑曜巡礼道斜飞余烬火星、无声王冠银针星芒），并为 8 槽受击瞬时加光升级象牙金高光内核与柔和十字镜头星芒（全脚本零 GLES3 抗锯齿线调用、严格视口裁剪）。
- 升级 `godot/scripts/world_foreground_frame.gd`：严格保持纯 `Node2D` 节点结构（零 `CanvasLayer` / `Parallax2D`）、`FOREGROUND_Z=18`、`VIGNETTE_Z=24`、`EDGE_RETREAT_DISTANCE_PX=135.0`、`CORE_BASE_ALPHA=0.90`、`CORE_RETREAT_ALPHA=0.20`、`PENDANT_PARALLAX_BANDS` 1.48x–1.58x 与 `DECORATIVE_MOTION` 冻结归零规范，清理首部旧注释用语并消除全部 GLES3 抗锯齿线调用；深化六大生态上下前景建筑剪影与摇曳悬垂挂饰工艺（苔钟窟悬垂铜铃与蕨叶、铸雨渠铆接链钩与管阀手轮、盐白书库火漆卷轴飘带与哥特花窗尖瓣、断弦温室荆棘荚果藤须、黑曜巡礼道玄武岩棱锥与铁火盆、无声王冠骨银尖窗饰顶）。
- 升级 `godot/scripts/platform_architectural_craft.gd`：保持零子节点、零 `Polygon2D`、`CRAFT_STYLES`/`PALETTES` 完整键集及严格托座下方悬垂净空边界（`max_pendant_drop <= 27.5px`，绝不侵入下层通道与 `TreeCrownBranchFlex`），彻底移除全脚本所有 GLES3 抗锯齿线段/折线/圆弧调用；升级四层建筑工艺为双倒角拼缝拱心石与凹雕浮钉、双层檐下阴角阴影线脚，并细化六生态踏面与托座细节（苔钟窟小菇帽与刻钟缺口、铸雨渠角撑板与六角螺栓头、盐白书库浮雕书扣、断弦温室节结琥珀花苞、黑曜巡礼道棱柱防滑齿、无声王冠嵌金尖拱肋）。
- 新增 `godot/scripts/r15_lighting_foreground_arch_craft_validation.gd` 与 `.github/contracts/r15-lighting-foreground-arch-craft.yml`：覆盖 Headless（222/0）与 Native OpenGL3 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose`（222/0、0 错误、0 泄漏、音频干净回收），并通过 `parallax_layout_validation.gd`（6 区 932/0）、`world_material_validation.gd`（6 区 9472/0）、`decorative_motion_validation.gd`（98/0）、`first_court_experience_validation.gd`（502/0）、`creature_deboil_structural_validation.gd`（109/0）及全部 10 项 Python 静态门禁。

## 2026-12-18：难度誓印徽章、显示色觉棱镜校准条、追问骨针证言卷标头与钟龛收支蜡印天平（U01 / V04 R15-4）

- 新增 `godot/scripts/sanctum_subdialogs_chrome.gd`，以原创青铜锻纹、暗羊皮、骨针绯线、光学棱镜色标与封蜡天平视觉语言实现四款紧凑型纯程序化 `Control` 标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，严格控制在单控件 `< 50` GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字阶、全局字库解析与 `decorative_motion.gd` 动效冻结）：
  - `DifficultyOathBanner`：挂载于 `godot/scripts/difficulty_dialog.gd` 的 `ensure_window()` 内，按 `MODEL.ORDER` 排布三枚巡礼誓印徽章，实时点亮当前 `model.tier` 并以差异化锻铸纹章区分三档（从容：庇护提灯环；标准：交叉骨针与古铜钟；严苛：荆棘铁冠）。
  - `DisplayCalibrationBanner`：挂载于 `godot/scripts/display_dialog.gd` 的 `ensure_window()` 内，左侧以锻铜光学棱镜槽实时呈现三枚高对比巡礼信号色标（绯红险兆三角、鎏金钟龛菱星、盐青护印环）与色觉模式棱镜角标（`off` / `protan` / `deutan`），右侧联动显示帧率上限刻度与垂直同步节拍摆锤。
  - `InquiryThreadBanner`：挂载于 `godot/scripts/narrative_inquiry_desk.gd` 的 `_ready()` 内，在问题列表态呈现雕纹骨针与绯丝卷首徽记及已记/可问计数，进入逐句追问态切换为绷紧绯红证言丝线与逐句封蜡珠步进条（`line_index + 1` / `lines.size()`）。
  - `ReceiptLedgerBanner`：挂载于 `godot/scripts/transaction_receipt_dialog.gd` 的 `_ready()` 内，绘制钟龛红蜡印、32 槽环形收支计数刻度（`report.rows.size() / 32`）及所选结算条目的支出/收入黄铜天平。
- 四处子弹窗均通过 `ResourceLoader.exists("res://scripts/sanctum_subdialogs_chrome.gd")` 与 `load()` 延迟加载并支持空回退，零新增 `ui.settings` 初始控件，同步微调弹窗首选尺寸与列表/详情区最小高度以通过隔离沙箱合同与 `1280x720` / `960x600` / `960x540` 视口适配。
- 新增 `godot/scripts/r15_sanctum_subdialogs_craft_validation.gd` 与 `.github/contracts/r15-sanctum-subdialogs-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --fixed-fps 60 --verbose`）下验证全部四款横幅渲染差异、图元预算、动效冻结、实机弹窗联动与音频零泄漏回收，并通过全部既有回归与 10 项静态门禁。

## 2026-12-18：十二课程试炼徽章架、练针架共鸣基座与守钟摆针、战具机偶提线工艺（WP-R15-3）

- 新增 `godot/scripts/practice_rack_chrome.gd` 并升级 `godot/scripts/practice_desk.gd`：在 `practice_desk.gd` 中通过 `ResourceLoader.exists("res://scripts/practice_rack_chrome.gd")` 与 `load(...)` 懒加载并保留 `null` 降级，确保独立合同沙盒 `tools/run_practice_review_contract.py` 零缺失报错；在 `PracticeDeskWindow` 内挂载 44px 紧凑高度且 `MOUSE_FILTER_IGNORE` / `FOCUS_NONE` 的 `PracticeMasteryBanner`（同步平衡列表与详情最小高度），呈现 12 枚锻铜绯丝试炼徽章（已开放且完成金印、已开放未完成锻铜环、未开放凹嵌冷铁且不泄露未获能力名称，并高亮当前选中课程）、贴近真实练习架 520px 范围时点亮琥珀火光的庇护灯徽，以及受 `decorative_motion.gd` 30Hz 门控的训练计时表盘脉冲。
- 升级 `godot/scripts/seal_training_target.gd`：严格保持 `collision_mask = 0`、`seal_training_target` 元数据、`take_hit` / `report_skill_contact` / `_report_guard_practice` / `_refresh_practice_caption` 与 `training_reset` / `guard_practice_clock` 判定和时机完全不变；为 `_draw()` 增加视口裁剪与 `< 35` 非抗锯齿图元绘制——补全锻铁箍木基座与同心靶环、状态响应颈环辉光（`snare_timer` 绯琥珀束丝环、`salt_mark_timer` 淡盐晶菱面、`training_reset` 绯线重织进度弧），并将 `seal_training_ward` 升级为 `0.0 -> 1.5s` 锻铜摆锤蓄势弧与 `> 1.5s` 指向性鎏金守钟破针矛徽与双折翼。
- 升级 `godot/scripts/tool_training_target.gd`：严格保持 `collision_mask = 0`、`tool_training_target` 元数据、完整 `super._physics_process(delta)` 敌人 AI 委派、零伤害与 `training_reset = 1.5s` 击倒复位机制不变；新增视口裁剪与 `< 30` 非抗锯齿图元 `_draw()`，绘制铸铜发条弹簧底座、站立态战具状态微标识，以及击倒复位期（`hp <= 0` / `training_reset > 0`）旋转上链黄铜擒纵轮弧与上方紧绷拉起机偶的绯线提线横杆。
- 新增 `godot/scripts/r15_practice_training_craft_validation.gd` 与 `.github/contracts/r15-practice-training-craft.yml`：覆盖 Headless 与 Native OpenGL3 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose`（`checks=67 failures=0`，0 错误、0 泄漏、音频干净回收），并通过 `practice_curriculum_validation.gd`（22/0）、`practice_coach_validation.gd`（30/0）、`practice_review_validation.gd` 及独立沙盒 `run_practice_review_contract.py`（19/0）、`tool_practice_validation.gd`（OpenGL3 `--fixed-fps 60` 98/0）、`skill_branches_validation.gd`（40/0）、`dialog_viewport_fit_validation.gd`（253/0、42 弹窗）及全部 10 项 Python 静态门禁。

## 2026-12-18：六站巡礼行程链标头、目标追踪黄铜星盘与已补绘目录刻纹索引（U01 / V04 R15-2）

- 新增 `godot/scripts/expedition_goal_chrome.gd`，以原创青铜锻纹、黑曜凹槽、绯线丝路与封蜡印记视觉语言实现三款紧凑型纯程序化 `Control` 标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，严格限制单控件 `< 55` GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字号、全局字体与 `decorative_motion.gd` 动效冻结）：
  - `ItineraryChainBanner`：挂载于 `godot/scripts/expedition_desk.gd` 的 `ExpeditionDeskWindow`，绘制 `I..VI` 六站巡礼路线链与绯线/黄铜连线，按实时 `plan.state` 区分已完成站点（鎏金封蜡印）、当前推进站（绯金罗盘信标）、暂缓站（旧铜空心斜杠环）与空槽（黑曜石凹槽），并在左侧呈现进行中/暂停/已完成/空行程封蜡态。
  - `GoalAstrolabeBanner`：挂载于 `godot/scripts/goal_desk.gd` 的 `GoalDeskWindow`，绘制锻造黄铜星盘弧、三枚置顶追踪槽位宝石、`hud_option` 提灯态，以及主线（冠星）、委托（绯线轴）、契约（铜蜡印）三类目标计数徽章与完成/进行比例条。
  - `AtlasDirectoryBanner`：挂载于 `godot/scripts/map_directory_dialog.gd` 主目录窗，绘制带八类制图微纹（`all`、`room`、`gate`、`shortcut`、`hazard`、`pin`、`clue`、`exit`，高亮当前筛选类别）的刻纹黄铜索引栏与筛选/总数补绘占比标尺。
- 三处弹窗均采用 `ResourceLoader.exists("res://scripts/expedition_goal_chrome.gd")` + `load(...)` 延迟加载并在缺失时安静跳过，保证隔离沙箱合同零依赖报错；同步按横幅高度微调 `catalog`/`itinerary`/`detail`/`list` 最小高度，保持原有节点名、回调、默认焦点、只读预览语义以及 `1280x720` 与 `960x540` 视口适配。
- 新增 `godot/scripts/r15_expedition_goal_atlas_craft_validation.gd` 与 `.github/contracts/r15-expedition-goal-atlas-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --verbose`）下验证全部三款横幅状态、动效冻结、视口适配与音频零泄漏回收，并通过既有行程/目标/目录回归、隔离沙箱合同与全部 10 项静态门禁。

## 2026-12-18：六区玄石铜导览铭牌、伪装暗缝微砌与图册铜针路标工艺精修（WP-R15-1）

- 精修 `godot/scripts/world_wayfinding.gd`：完整保留 `caption_for`、`region_symbol`、`configure_portal`、`Caption` 层级（`z_index >= 20`、`not z_as_relative`、仅 `save_first_bell` 保留 `-48.0` 抬升）与全部交互/门禁不变量，清除全部 GLES3 `antialiased = true` 折线/弧线调用；升级石座（阶梯玄武岩底座 + 倒角玄石牌 + 四角铜铆钉）、壁架（锻铁悬臂 + 卷草斜撑 + 悬链环）、提灯（锻铜庇护灯笼 + 琥珀暖芯 + 底部铜矛尖）三种物理支架与六区手锻浮雕徽记、锻铜方向箭头、未开锁门闩铁横栓徽章，以及 `Caption` 丝绒胶囊双层铜丝角括饰。
- 精修 `godot/scripts/hidden_route_clue.gd`：完整保留 `z_index = 3`、零剧透光环（`has_spoiler_glow_rings() == false`、`max_glow_radius() == 0.0`）、`found` 降亮停更与 `DECORATIVE_MOTION` 冻结，清除全部 `antialiased = true` 绘制；为六章材质暗缝（`moss` / `steam` / `paper` / `root` / `ash` / `thread`）补充沿主裂缝分布的倒角石屑/铁片/纸边/树皮/黑曜石碎棱与内凹灰缝暗影深度，并在未发现状态下提供 2 颗确定性缝隙微尘（距裂缝严格 `<= 14px`）。
- 精修 `godot/scripts/atlas_route_cue.gd`：完整保留 `start`/`finish`/`forward`/`reverse`/`tint`、`state(a, b)`、`configure(...)` 与 `arrow_tip(...)` 接口，清除全部 `antialiased = true` 绘制，在严格 `< 20` 个非抗锯齿图元预算内实现图册锻铜罗盘箭头（含羽尾横槽与双面铜光斜棱）、通行虚铜导引脊线，以及双向闭锁时的锻铁双栓菱形门封。
- 新增 `godot/scripts/r15_wayfinding_clues_craft_validation.gd` 与 `.github/contracts/r15-wayfinding-clues-craft.yml`，在 Headless 与原生 OpenGL3（`--disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose`）双环境下完成零报错、零资源泄漏验收，并复验 `world_wayfinding_validation.gd`、`hidden_routes_validation.gd`、`ch06_hidden_route_validation.gd` 及全部 10 项 Python 静态门禁。

## 2026-12-17：钟龛烛火香篆精雕、双段暖光过渡与六生态剑风微植被（WP-R14-5）

- 升级 `godot/scripts/world_sanctuary_diorama.gd`：在不新增 `ART.textures` 且不改动 `Area2D` 子节点结构、保留全部六区 `THEME_PALETTES` 键与视口裁剪的前提下，深化 20 处休息钟龛与 25 处 NPC 居所布景——为织毯增加金线菱格编织纹样与四角结穗流苏，为蜡烛丛加入锻铜烛盘、柱身流蜡垂滴与外层琥珀晕/中层暖金/内层象牙烛芯三层泪滴火苗，为点亮钟龛新增受 `decorative_motion.gd` 冻结约束的 30Hz 袅袅升腾线香烟丝，并为悬灯链顶与龛壁补全锻铁/青铜小钟托架；全脚本消除 GLES3 `antialiased=true` 线段与圆弧绘制。
- 升级 `godot/scripts/shrine_presentation.gd`：严格保持 `FirstBellWarmth` / `ShrineWarmth` 单一 `Sprite2D` 子节点与 `z_index = -1` 契约，将 `warm_light_texture()` 升级为 256×256 七段三次平滑径向梯度（暖金象牙中心核经琥珀中段漫射平滑羽化至边缘零硬边），点亮与未点亮状态在亮度与扩散半径上形成更温润的画意层次，并同步通知同级 `WorldSanctuaryDiorama` 切换钟龛香炉点亮态。
- 升级 `godot/scripts/world_reactive_flora.gd`：保持 30Hz 预分配 `PackedFloat32Array` SoA 零帧分配架构、`VIEWPORT_MARGIN = 180.0`、`MAX_CLUSTERS = 220`、`MAX_LANDMARK_SKEW = 0.035` 与 `decorative_motion.gd` 冻结归零规范，全面强化六大生态模式（苔钟窟铜铃草与露珠节、雨铸渠锻铁链环与冷凝水珠、盐白书库火漆书签绶带、断弦温室荧光花粉囊、黑曜朝圣道焦边祈祷小幡、无声冠冕银丝调音芦苇），新增 24 槽预分配 `PackedFloat32Array` 环形缓冲以在剑风斩击或高速冲刺脉冲时飞散生态花瓣/孢子/盐屑/余烬，全脚本移除 `antialiased=true`。
- 新增 `godot/scripts/r14_sanctuary_flora_craft_validation.gd` 与 `.github/contracts/r14-sanctuary-flora-craft.yml`：覆盖 Headless 与 Native OpenGL3 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose`（305 项全通过、0 错误、0 泄漏、音频干净回收），并通过 `decorative_motion_validation.gd`（98/0）、`shrine_exit_probe_validation.gd`（8/0）、`rest_point_safety_validation.gd`（20 处钟龛 45 处安全点 398/0）、`first_court_experience_validation.gd`（502/0）、`world_material_validation.gd`（6 章 9476/0）及全部 10 项 Python 静态门禁。

## 2026-12-17：拼刀交锋十字星芒与泛音连环、敌怪六系状态印记及纹章式危险字幕框工艺升级（R14-4）

- **拼刀交锋星芒与材质飞屑（`godot/scripts/combat_blade_clash.gd`）**：
  - 完整保留 `CLASH_ENERGY_GAIN = 12`、地面/空中弹反与托举速度、Boss 破势表、顿帧、镜头微推及材质受击音效路由等全部玩法参数与公开接口；在 `resolve_blade_clash` 中经 `combat_visual_policy.attach_secondary(..., &"motion")` 纳入单节点 `BladeClashFlare`（真实墙钟步进并钳制 `<= 0.032s`，严格遵循 `flash_enabled` 减闪开关且零静态材质泄漏）：在交锋中点绘制非对称锻造针剑 X 型交锋星芒、按连段阶梯（`1` / `2` / `3+`）递增的青铜鎏金泛音共鸣环与火星矢线。
  - 将四类 `body_material` 的 4 枚 `MaterialHitChips`（`EnemyHitChips`）飞屑几何解耦为可辨识的原创切面轮廓：`flesh` 绯红液滴尾弧、`chitin` 弯曲琥珀甲壳碎裂片、`armor` 炽锻钢火星针、`crystal` 双面折射棱形晶屑，并全面移除 GLES3 抗锯齿线框参数。
- **敌怪六系本体状态印记（`godot/scripts/enemy_status_cues.gd`）**：
  - 维持 `CUE_Z_INDEX = 74`、无状态或 `dying` 时 `visible = false` 且 `set_process(false)` 休眠、以及全部公开钩子（`setup` / `reset` / `wake` / `notify_salt_extended` / `notify_salt_consumed` / `has_active_cues`）。
  - 增加视口裁剪、预分配多边形缓冲与单次绘制 `< 40` 非抗锯齿图元预算，将六系状态升级为各具锚点与辨识轮廓的原创工艺印记：头顶折射盐誓菱冠与延誓光环/消耗四散晶屑（`salt_mark_timer`）、中躯紧绷绯金交织缠线与张力结（`snare_timer`）、脚踝低位锻铁棘齿与钉地线桩（`trip_timer`）、头部青铜钟波干扰断弧与噪裂刻痕（`interference_timer`）、随引诱方向摆动的金铃钟摆与同心声波（`lure_timer`）、以及随 `boss_stagger_meter` 临近破势阈值递增亮度的肩部刻槽冠势压力弧（`poise_timer`）。
- **纹章式危险字幕框（`godot/scripts/danger_caption_surface.gd`）**：
  - 保持零外部脚本 `preload` 的独立运行契约、`DangerCaptionPanel` 几何定位与 `z_index = 100`、`MOUSE_FILTER_IGNORE`、复用的 `StyleBoxFlat`（高对比 `a = 0.95` / 半透 `a = 0.72`）及 `subtitle_size` `[17..26]` 兼容；升级锻铜绯红描边与黑曜天鹅绒底衬，并在面板内挂接零输入 `DangerHeraldicTrim` 背景饰层，自绘上下绯铜双线警告饰纹与左右尖拱警示箭头。
- **专项回归与合同（`godot/scripts/r14_clash_status_danger_craft_validation.gd`、`.github/contracts/r14-clash-status-danger-craft.yml`）**：
  - 覆盖连段 `1..3` 拼刀星芒与减闪模式、四类材质飞屑轮廓、六系状态印记及盐记延展/消耗爆裂与视口休眠、危险字幕框对比度与字号切换；通过 Headless 与 OpenGL3 零报错零泄漏校验，以及 `blade_clash_hit_physics_validation.gd`、`danger_captions_validation.gd`、`danger_caption_groups_validation.gd`、`reliability_98fd8e2f_r08_validation.gd`、`enemy_lifecycle_regression_validation.gd` 与全部 10 项静态门禁。

## 2026-12-17：冲刺丝流尾迹、编织钩索鱼叉与纹印身周光环精修（WP-R14-3）

- 升级 `godot/scripts/player_dash_art.gd`：保留原有 1536x128 序列图集、`z_index = 56`、共享 `motion` 预算与精准起止端点，将 `_process` 帧间隔钳制在 `<= 0.032s` 以防软件渲染尖峰跳帧；在 `Ribbon._draw()` 中叠加按当前纹印（`crimson` 绯金丝流、`bell` 青铜谐振尾迹、`salt` 晶霜象牙气流）区分的气动离场 V 字人字纹、双股收敛细丝尾迹与三枚微光丝烬，并在 `reduced` 低闪烁模式下退化为单股静谧低透明细丝。
- 升级 `godot/scripts/player_hook_art.gd`：保留原有 1152x576 图集、`z_index = 59`、单 `secondary_units` 预算与 `local_tip(player)` 精准端点数学，在 `HookVisual._draw()` 中为穿越与战斗钩索叠加带阻尼谐振弹弦波的绯铜双股编织张力丝、针眼黄铜套环与骨针鱼叉锋芒，为锚定爆发叠加六芒星铜绯咬合火花与同心张力环（低闪烁模式收敛为静谧双环）。
- 升级 `godot/scripts/player_seal_aura.gd`：保留 `z_as_relative = true`、`z_index = 1`、`PHASE_ALPHA_SCALE = 0.25` 及无激活光环时零像素静默休眠契约，精修绯纹针眼菱珠、8 字丝线环与满层鎏金冠针光环，钟压双倒角青铜钟轭共振弧与声学刻度点，疾行游丝风羽，以及抗击退锻铁鎏金角盾。全量绘制严守 GLES3 无抗锯齿线约束且单节点图元数低于 35。
- 新增 `godot/scripts/r14_dash_hook_seal_craft_validation.gd` 与 `.github/contracts/r14-dash-hook-seal-craft.yml`，本地通过 Headless 与 OpenGL3（0 错误、0 泄漏）以及 `player_dash_art_validation.gd`、`player_hook_art_validation.gd`、`player_idle_motion_validation.gd`、`seal_identity_validation.gd`、`seal_combat_validation.gd` 和 10 项静态门禁。

## 2026-12-17：设置与无障碍双井锻铜雕饰与手柄死区游标校准仪（R14-2）

- 新增 `godot/scripts/settings_calibrator_chrome.gd` 并在 `godot/scripts/interface_settings.gd` 的 `begin_settings` 中挂载单个 `SettingsSanctumFiligree` 非交互叶节点，为声音井（`22,98,458x280`）与阅读/画面/手柄井（`500,98,487x280`）补齐双线锻铜框、角扣、中央纵脊与 `y=380` 锻铜分隔线；在声音区加入蚀刻音叉徽记、四条音量滑条背后的分贝刻度、当前选中行金针游标及实时三段共鸣柱，在右侧五条无障碍滑条背后加入黄铜游标刻度与右缘指针。严格保持同步与分帧构建树结构一致、每步新增控件 `<= 32`、不改动任何既有控件位置与焦点链，并遵循 `decorative_motion` 静止冻结与 GLES3 无抗锯齿线、`<= 45` 图元预算。
- 升级 `godot/scripts/stick_response_meter.gd` 为独立无外部 `preload` 的锻铁凹槽黄铜游标死区校准仪：保留 `axes`、`threshold`、`NAMES`、`response(value, deadzone)` 与 `update_sample(values, deadzone)` 全部签名与数值算法，用琥珀铜斜线死区夹窗、黄铜阈值夹爪、中心零位准星、上排象牙白原始轴菱标与下排鎏金预估输出菱标及绯金张力连线替换原始灰线圆点，所有文本配色均来自顶层 `PAL_*` 常量并采用 `14` 号字阶。
- 新增 `godot/scripts/r14_settings_calibrator_craft_validation.gd` 与 `.github/contracts/r14-settings-calibrator-craft.yml`，本地完成无头与原生 OpenGL3 验证、`settings_construction_validation.gd`、`controller_comfort_validation.gd`、`settings_remap_validation.gd`、`settings_dialog_layout_validation.gd`、`input_settings_regression_validation.gd`、`dialog_viewport_fit_validation.gd`、`run_reliability_98fd8e2f_r04.py` 及全部 Python 静态门禁检查。

## 2026-12-17：三槽巡礼存档圣匣、钟路回访罗盘标头与鎏金成就印记册（U01 / V04 R14-1）

- 新增 `godot/scripts/journey_reliquary_chrome.gd`，以原创青铜锻纹、暗羊皮、绯线与封蜡视觉语言实现三款紧凑型纯程序化 `Control` 标头横幅（均设为 `MOUSE_FILTER_IGNORE` 与 `FOCUS_NONE`，严格限制单控件 `< 60` GLES3 非抗锯齿图元、顶层 `const PAL_*` 命名色板、`ui_type_scale.gd` 字号及 `decorative_motion.gd` 动效冻结）：
  - `SaveSlotSealBanner`：挂载于 `godot/scripts/save_desk.gd` 主核对窗与三槽总览窗，按实时 `get_save_slots()`、`world_slot`、所选槽位、切换/恢复动作与 `quote.ok` 绘制 `I / II / III` 三枚青铜封蜡匣（当前旅途槽位绯金编冠、有效主档/备份封蜡印、损坏记录裂铁带、空槽凹陷石板，以及恢复模式下备份指向主档的过渡弧桥）。
  - `BellRoadNetworkBanner`：挂载于 `godot/scripts/shrine_return_dialog.gd` 的 `ShrineReturnWindow`，绘制六区钟路拱形节点图，可通达时以鎏金声波弧桥连通当前钟龛与目标站点，受阻时切换为暗铁闭锁横栓。
  - `AchievementTallyBanner`：挂载于 `godot/scripts/achievements_dialog.gd` 的 `AchievementsDesk` 窗口，以纯数字与分段鎏金细丝进度条展示已获/总数成就封蜡徽记，不引入未译中文文本。
- 三处弹窗均采用 `ResourceLoader.exists("res://scripts/journey_reliquary_chrome.gd")` 延迟加载与空回退，确保隔离沙箱合同（`run_achievements_contract.py`、`run_save_backup_difference_contract.py`）零报错，同时完整保留原有节点名、按钮回调、焦点默认与只读预览不变量，并微调内容区最小高度以兼容 `1280x720`、`960x600` 与 `960x540` 视口。
- 新增 `godot/scripts/r14_save_shrine_ledger_craft_validation.gd` 与 `.github/contracts/r14-save-shrine-ledger-craft.yml`，在 Headless 与原生 OpenGL3（`--verbose`）下验证全部三款横幅状态、动效冻结、视口适配与音频零泄漏回收，并通过既有回归与全部 10 项静态门禁。

## 2026-12-16：三结局钟龛余韵雕像与手札终幕剧场雕饰升级（WP-R13-5）

- 升级六城钟龛旁的三结局世界余韵雕像（`godot/scripts/ending_aftermath_scene.gd`），以紧凑非抗锯齿哥特建筑与器物绘制（每类少于 50 图元、零粒子节点、保留 `z_index = -2` 与 `DecorativeMotion` 契约）替换原简笔线段：
  - `bells`（归钟·金）：尖拱钟亭石座与横梁钟轭、带冠环与下唇亮缘的锻铜摆钟与钟舌、多层淡出金色泛音弧及上升钟尘微光。
  - `barrier`（断冠·绯）：猩红缝线铁链束缚且带发光裂隙的静止铁钟、阶梯錾石海堤与铁质拉结扣、海堤足部呼吸起伏的暗潮浪脊与绯光浮沫。
  - `names`（重织·青）：锻铁尖顶观灯宣读架、悬垂青白微光巡夜灯、带黄铜角铆的铭刻石板轮值牌与 6 条铭文名牌（当前轮值行伴提灯光标微粒）。
- 新增 `godot/scripts/ending_theater_chrome.gd` 并接入 `godot/scripts/ending_story_desk.gd`，升级全屏手札尾声与演职员剧场：
  - 升级三结局冠徽（`EndingCrownEmblem`）为多环哥特彩窗与花丝徽章（共鸣钟亭玫瑰窗、猩红缝潮封印、星夜轮值星盘）。
  - 在幕布与手札框挂载非拦截雕饰层（`EpilogueCurtainMotes`、`ManuscriptFolioFiligree`、`CreditsChapterDivider`），提供遵循 `DecorativeMotion` 降动效冻结的宿命微尘、手札双线角花与翻页火漆进度珠、结算栏黄铜火漆徽框及演职员表鎏金章节分隔符；保持全部交互阶段（`preview` / `epilogue` / `credits_roll`）、同档异途瞻仰只读性、焦点契约及 `1280x720` / `960x600` / `960x540` 视口适配不变。
- 新增 `godot/scripts/r13_ending_theater_craft_validation.gd` 与合同 `.github/contracts/r13-ending-theater-craft.yml`，并通过 Headless 与原生 OpenGL3 图形验证、既有结局与致谢回归及 UI 色板/字号/间距/粒子预算检查。

## 2026-12-16：旧物铭文底座、捷径棘轮锁扣与暗墙接缝微光打磨（R13-4）

- 升级 `scene_history_prop.gd`：在不改变 `100x80` 碰撞盒、`260x180` 实拍视窗边界、目击者可见性与既有字幕聚焦逻辑的前提下，新增蚀刻铜石基座阴影与双丝纹底板、未读羊皮纸金微光浮尘与已归档铜绿封印切换，以及聚焦时的哥特式四角黄铜卡尺和垂直指示针。
- 升级 `physical_shortcut_gate.gd`：保持 `WORLD_SOLID_LAYER=1` / `MECHANISM_LAYER=512`、`DURATION=0.45`、镜头震动与音效逻辑不变，在 `GateMechanismArt` 中重绘与 `travel`（`0.0 -> 1.0`）直接同步的齿状棘轮与配重链运动、闸门锻铁矛尖与铆钉横箍、吊桥木铁铰链带与张紧悬链，并在到位锁死瞬间绘制零额外节点的机械锁扣火花与石尘。
- 升级 `breakable_secret_wall.gd`：保持非阻塞 `Area2D` 穿过让位、`MAX_HITS=3`、`wall_hit` / `wall_broken` 信号与 `story_flags` 持久化不变，为六章材质档案加入未击碎前可观察的暗风渗光与微尘（禁用装饰动画时静止）、1→2 阶段加深的内腔发光裂脉，以及 3 阶段破墙后的手凿断拱门框收边。
- 三个多实例世界脚本均引入视口裁切、移除全部 `antialiased=true` 绘制调用并将单实例绘制图元严格压缩在 45 个以内，以规避 GLES3 批处理风险；新增专项验证 `r13_relic_shortcut_craft_validation.gd` 与合同 `.github/contracts/r13-relic-shortcut-craft.yml`，本地通过无头与原生 OpenGL3 验证及全套既有旧物/捷径/暗墙回归检查。

## 2026-12-16：HUD 契印徽框与绯线轴头锻纹，及缚疗/钟御/受创工艺表现（WP-R13-3）

- 新增独立覆盖层脚本 `godot/scripts/hud_spool_chrome.gd` 并在 `godot/scripts/interface_hud.gd` 挂载，不改动 `pilgrimage_chrome.gd`：`HudSpoolFiligree` 以 `MOUSE_FILTER_IGNORE` 贴合 `ui.hud_card`（330×106），为 `ui.hud_crest` 锻造三契印纹章框（`crimson` 针冠织带、`bell` 青铜共鸣轭、`salt` 晶盐誓菱），并在达到治疗阈值时柔光提示；在 `ui.thread_bar` 端头补全微型黄铜绕线轴头与紧绷丝帽，充能绕卷并随 `decorative_motion.gd` 开关干净冻结。`TacticalSlotFiligree` 贴合各战术槽卡片四角，区分就绪、冷却、耗尽/不足/休眠状态，保持原有 `96×78` 尺寸、`position.x == 28` 排列、`StyleBoxEmpty` 与 HUD 遮挡淡化不变。
- 升级三组战斗状态单节点绘制：`player_heal_art.gd` 在原有图集帧上下叠加按契印着色的双螺旋缚丝茧、聚拢缝针、完工金白十字芒与中断崩丝碎片，并限制 `_process` 帧步进上限为 `0.032s`；`player_guard_art.gd` 叠加严格面向前侧半球（小于 180°）的锻造青铜半盾弧、声纹肋与符文缺口，区分冷铜格挡波纹与完美钟御金芒过音弧；`player_hurt_art.gd` 叠加受击定向瓷面碎屑与崩断绯丝反冲、贴合真实死亡计时的上扬解织丝缕，以及随复生揭示计时聚拢的织机金绯丝线。三者均保留既有单节点计数、绝对层级、低闪光首帧限幅与退场节奏。
- 新增验证脚本 `godot/scripts/r13_hud_spool_bind_craft_validation.gd` 与合同 `.github/contracts/r13-hud-spool-bind-craft.yml`，本地通过 Headless 与原生 OpenGL3（0 报错、0 泄漏）以及 `player_heal_art`、`player_guard_art`、`player_guard_art_capture`、`player_hurt_art`、`player_idle_motion`、`decorative_motion`、`ui_world_integration`（含 HUD 遮挡与备战校验）及全部 Python 规范检查。

## 2026-12-16：六区巡礼契约羊皮纸告示框与巡礼药房黄铜天平工艺（WP-R13-2）

- 新增程序化工艺组件 `godot/scripts/wishboard_alchemy_chrome.gd`（`WishParchmentHeader`、`WishNoticeBackdrop` 与 `AlchemyBalanceTray`），严守 `ui_type_scale.gd` 字号、`ui_spacing_scale.gd` 间距、顶层 `const PAL_*` 文本色板、零粒子节点及 GLES3 安全约束（零 `antialiased = true`、单控件图元 `< 65`），并遵循 `decorative_motion.gd` 减动效冻结规则。
- 在 `godot/scripts/field_contract_desk.gd` 保持 `detail: RichTextLabel` 文本内容、节点引用与 `575x275` 尺寸完全兼容的前提下，为契约详情列包覆钟镇风格暗羊皮纸钉板告示框：四角铸铜钉帽、双线墨边、六区纹章水印、步骤完成度蜡珠与右下角五态火漆印章（`claimed` 绯金巡礼蜡印、`ready` 脉动金蜡印、`accepted` 绯丝钉线、`available` 未封铜环、`empty` 素卷）。
- 在 `godot/scripts/material_exchange_desk.gd` 新增紧凑型 `AlchemyBalanceTray`（`880x96`），左侧绘制响应 `quote.ok` 与 `amount.value`（`1..10`）平滑或确定性倾斜的黄铜药房天平（左盘 `3×本区材料 + 8松脂` 砝码，右盘 `1×目标材料` 遗物坩埚），右侧绘制同步实时松脂串持有量与碎钱余额的琥珀色 `封蜡松脂串`（`120→1→100`）蜡线串珠徽章；完整保留既有节点名、按钮文案、二次确认流程与 `1280x720` / `960x600` 视口适配。
- 新增验证脚本 `godot/scripts/r13_wishboard_alchemy_craft_validation.gd` 与合同 `.github/contracts/r13-wishboard-alchemy-craft.yml`，在 Headless 与 Native OpenGL3（`--disable-render-loop --verbose`）双环境下验证全部契约状态、六区纹章、减动效冻结、天平倾角与松脂串封拆同步、既有回归及零泄漏退出。

## 2026-12-16：雕像殿堂三档祭坛与万神殿束缚／中场钟龛剧场（WP-R13-1）

- 新增可复用哥特／神居仪式控件 `godot/scripts/pantheon_hall_chrome.gd`（`StatueAltarShowcase`、`PantheonBindingPlaque`、`MidRushSanctuaryBackdrop`），严格采用顶层 `PAL_*` 命名色板与 `ui_type_scale.gd` 字号标尺，零粒子节点、零 `antialiased = true` 批绘（单控件图元 `< 70`），并遵循 `decorative_motion.gd` 动效开关。
- `godot/scripts/sparring_desk.gd` 嵌入紧凑版 `StatueAltarShowcase`：左侧按章主题绘制锻石青铜雕像底座与首领冠冕／区域轮战双枪徽，中央展示三档神居印章徽章（标准青铜、进阶双环白银、无瑕炽金冠冕与光芒）并随 `story_flags` 真实印章与当前 `selected_tier` 联动高亮，右侧镌刻基于 `history` 最快通关记录的计时怀表徽记；完整保留 `SparringDesk`、`SparringButton`、`StatueTierSelector`、`PantheonButton` 与 `1280×720` / `960×600` 视口适配。
- `godot/scripts/boss_rush.gd` 在万神殿备战弹窗挂载 `PantheonBindingPlaque`（实时联动四枚铁金锁链束缚徽记 `needle`/`shell`/`silk`/`craft` 的勾选辉光、持久化通关印记与全束缚金冕中徽），并在 `MidRushShrineRoom` 及连战顶部阶段栏集成 `MidRushSanctuaryBackdrop`（悬吊青铜圣钟与哥特尖拱剪影、暖烛光晕、可冻结的浮金尘埃、三破金门—中场钟龛—三待铁门六门进度链），保留 `ContinueRushButton` 焦点及全部原有流程与 `story_flags` 契约。
- 新增 `godot/scripts/r13_pantheon_hall_craft_validation.gd` 与合同 `.github/contracts/r13-pantheon-hall-craft.yml`，并通过全部 Python UI／合同／台账／粒子／体积检查以及 Godot Headless、Native OpenGL3（`--verbose` 零错误零泄漏）与 `sparring_hall` / `boss_rush` / `pantheon_and_dynamic_wishes` / `dialog_viewport_fit` 回归验证。

## 2026-12-16：抬升 GLES3 二维实例缓冲上限防 16384 越界崩溃

- 根因：上游 Godot 4.6.1 GLES3 2D 渲染路径（`drivers/gles3/rasterizer_canvas_gles3.cpp` L663/L1336/L1553，见 `godotengine/godot#117602`）在单帧累计 2D `InstanceData` 恰好触及默认 `item_buffer_size=16384` 并发生批次切块（rollover）时，会在 `core/templates/cowdata.h:193` 抛出 `Index p_index = 1 is out of bounds (size() = 1)` 致命越界错误并触发 SIGILL。
- 修复：在 `godot/project.godot` 的 `[rendering]` 下显式设置 `gl_compatibility/item_buffer_size=65536`，将单帧 2D 实例缓冲上限由 16384 提升至 65536，避免密集 2D 场景叠加机关与氛围层时触发该上游切块崩溃。
- 验证：在 Godot 4.6 中通过 `run_godot_import.py --recovery-mode` 双轮导入，并在 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy` 下验证 `rendering/gl_compatibility/item_buffer_size == 65536` 且 `Main.tscn` 第一章渲染 0 错误、0 泄漏；`build_ledger.py --validate`、`contracts.py lint`、`test_contracts.py` 与 `audit_export_contents.py` 全部通过。

## 2026-12-16：六区升降笼机械工艺、八项能力古铜浮雕与三结局巨门纹章（WP-R12-5 / A01 / N05）

- 升级 `godot/scripts/cave_lift.gd`：在不改动 `MovingBasket` 的 `132×22` 物理甲板碰撞盒、乘员清障与召回逻辑且不增加任何碰撞体的前提下，为六区升降笼补全顶置旋转主冠滑轮、底坑张紧导向轮（按 `basket.position.y / radius` 确定性旋转）、井道反向铸铁配重块（严格按 `top_y + bottom_y - basket.position.y` 运行）、随行微微摆动并在运行中暖光增强的轿厢提灯（停靠后平滑阻尼归竖，`DECORATIVE_MOTION.enabled = false` 时锁定 `0.0`），以及抵达上下站时持续 `0.22s` 的甲板靴黄铜锁扣闪光与微尘。
- 升级 `godot/scripts/ability_gate_sign.gd`：完整保留 `NEAR = 112.0` 近距半径、`is_caption_suppressed()` 单提示互斥与命名文本色板，将门面徽记升级为八角古铜浮雕徽章，并在近距唤醒柔和的内圈鎏金微光；为 8 项核心能力（`thread_dash`、`silk_wall_grip`、`echo_hook`、`double_thread_jump`、`thorn_downstrike`、`lantern_phase`、`crown_resonance`、`bell_guard`）分别绘制可辨识的专属浮雕纹样。
- 升级 `godot/scripts/ending_gates.gd`：在严格保留既有 4 层深度顺序、`EndingGateCraft.elapsed` 冻结策略（界面覆盖层、区域加载、角色死亡与减弱动效均冻结）与类/节点命名的前提下，深化无声王冠三扇结局巨门的哥特石刻、门槛光柱与纹章拱顶拱心石——`ending_a` 青铜钟楼共鸣拱与金色谐振光环、`ending_b` 黑曜绯红断裂剪刃拱与崩断绯线余烬火花、`ending_c` 象牙绯红织机玫瑰拱与攀升交织挂毯丝线。
- 新增 `godot/scripts/r12_lifts_seals_endings_validation.gd` 与 `.github/contracts/r12-lifts-seals-endings.yml`，并在本地通过 Godot 4.6 无头与 OpenGL3 专项验证、`lift_service` / `ability_gate_signs` / `world_wayfinding`（含 `interaction_targeting`） / `ending_doors_beat` / `ending_aftermath` / `decorative_motion` 既有回归，以及全部 Python 静态审计门禁。

## 2026-12-16：三档落地尘浪、盾弹火花、谐振钟摆下劈钟与磁吸晶珠升级（WP-R12-4）

- 升级 `player_movement_art.gd` 移动触地反馈：保留原有 `paint(...)` 静帧像素与 1 单位 `SECONDARY_GROUP` 预算（零粒子、零额外子节点），在 `MotionVisual._draw()` 与 `SkidDustVisual._draw()` 叠加三档落地压缩烟尘（Tier 1 轻逸尘缕、Tier 2 双层贴地气垫弧与碎石粒、Tier 3 重落与荆棘下刺水平压缩冲击椭圆及卷浪尘柱）、二段跳双翼绯白丝缕、贴墙滑行边缘摩擦火花、蹬墙反弹新月弧，以及急停变向脚跟刮地尘痕（低闪烁模式叠层透明度严格限制 `<= 0.36`）。
- 升级 `player_contact_art.gd` 命中与盾弹层级：在 `Engine.time_scale = 0.05` 顿帧期间保持真实墙钟推进与暂停冻结，强化普通命中方向性双刃裂斩丝线与丝滴微火花、重击与终结技双光环冲击王冠，并新增冷铁护盾弹反双同心圆环与 7 向跳弹火花（`spawn_guard_deflect` / `paint_guard_deflect`），静音下亦可瞬间区分肉质/甲壳命中与盾面弹反。
- 升级 `pogo_bell.gd` 谐振钟摆工艺：保持零碰撞体、`pogo_bell` 分组与 `56×56` 弹跳判定完全不变，新增 `trigger_ring(hit_dir)` 接口与 `0.65s` 衰减 `±14°` 阻尼钟摆摆动、高频振颤铜舌高光、6 粒钟口金尘火花及 2 道同心扩散泛音环，并在 `DECORATIVE_MOTION.enabled = false` 时洁净归位静止。
- 升级 `physical_drop_pickup.gd` 物理掉落观感：严格保持 `POOL_CAPACITY = 16`、弹跳物理与退房自动回收不变，为树脂念珠补齐多切面琥珀绯红高光与贴地微阴影，为甲壳碎片补齐旋转金属切面闪光，并为 `pilgrim_braid` 磁吸锁定时绘制渐细金绯丝线拖尾且在回收时清零复用。
- 新增验证脚本 `r12_traversal_contact_bells_validation.gd` 与 CI 合同 `.github/contracts/r12-traversal-contact-bells.yml`，通过 headless 与 opengl3 零泄漏验证，以及 `ability_movement`、`blade_clash_hit_physics`、`player_melee_feedback`、`player_idle_motion`、`combat_visual_budget`、`shards_economy`、`boss_ch01_ch02_overhaul`、`trap_free_world` 和全部 Python 静态门禁。

## 2026-12-16：制图界面钟骨罗盘徽章、归途结丝茧信标与镌刻地标微章（WP-R12-3）

- 新增 `godot/scripts/map_marker_craft.gd`，在 `SurveyMapView` 内挂载单个持久化 `MOUSE_FILTER_IGNORE` 自定义绘制层 `MapMarkerCraftOverlay`，于静止帧与视图重绘间保持 0 新增子节点、不修改 `map_draw_root` 既有标签坐标或 `map_pin_layout_checks` 排版边界，所有色值均使用顶层命名常量。
- 实现三类制图工艺表现：
  - **钟骨罗盘实时定位徽章**：仅在已装备钟骨罗盘或开启导航辅助并渲染位置标记时显示，绘制纸面墨影、铸铜骨质四向星盘表圈、绯丝中心宝石、随角色朝向翻转的指针及 `30Hz` 呼吸金光定位环（`DECORATIVE_MOTION.enabled = false` 或地图隐藏时静止且 0 主动重绘）。
  - **归途结丝茧信标**：在 `death_recovery_map.gd` 保留既有文字、坐标与回收契约的同时同步落点元数据，于未取回的归途结坐标绘制悬垂于双微丝刻度间的绯金织丝茧徽与琥珀金扩散定位波纹，取回后即刻清除。
  - **镌刻地标与玩家图钉微章**：在已补绘区域与世界总览上按严格地图知识门控与筛选模式绘制钟龛铜钟拱、工匠锤针徽、制图师罗盘卷轴、锁闭铁栅/已通双箭门径与三类玩家图钉（目标/留意/回访）金属蜡封钉头，不泄露未购底图或未补绘房间。
- 新增验证脚本 `godot/scripts/r12_map_compass_pins_validation.gd` 与合同 `.github/contracts/r12-map-compass-pins.yml`，通过 Godot 4.6 无头与 OpenGL3 零泄漏校验、既有地图与图钉回归套件以及 Python 静态与契约检查。

## 2026-12-16：行囊圣物标本台、分类骨针徽记与旅记彩饰卷页工艺（WP-R12-2）

- 新增纯矢量自定义绘制模块 `godot/scripts/bag_journal_chrome.gd`（全部色彩使用顶层命名 `const PAL_*` 调色板常量），在 `BackpackOverlay` 内挂载 `MOUSE_FILTER_IGNORE` 且位于图标与文本层之下的 `BagReliquaryChrome` 与 `JournalFolioChrome`，接入 `interface_bag.gd` 与 `interface_journal.gd`：
  - **巡礼行囊标本台与分类徽记**：为右侧详情井 `Rect2(724, 136, 356, 444)` 增加冷铁与古铜双层哥特圣物框、铆钉角饰、随分类自适应着色的暖琥珀标本台光晕（`织具` 绯丝、`遗物` 古金、`材料` 铜岩、`要物` 象牙封印、`碎钱` 暖琥珀）及骨针菱扣分割线；在 `bag_tabs` 下方渲染追踪全部 6 个分类的锻造骨针底线与分类微徽记；为右上角 `bag_currency` 增添松脂珠与绯丝绳八角框饰。
  - **旅记与图鉴彩饰卷页**：切入「旅记」时显现 `JournalFolioChrome`，在右侧阅读页绘制缝线羊皮卷页边距、哥特羽笔冠饰与非重叠右上角绯金火漆完成印章（区分已完成委托、已击败首领/普通敌人图鉴、已拾得证词与主线/结局完成态），在收藏或书签标记时于左上角垂挂织金绯丝书签带，并在 `journal_filters` 当前筛选按钮下方绘制同步指示条。
  - **行为与无障碍零回归**：100% 保留按钮尺寸位置、`#972`/`#914` 网格方向键预览同步、`#991`/`#992` 材料与碎壳详情折叠、`U06` 中英切换、`N01` 回看来源弹窗与 `reading_scroll` 右摇杆滚动；`DECORATIVE_MOTION.enabled = false` 或面板隐藏时稳态严格零重绘。
- 新增验证脚本 `godot/scripts/r12_bag_journal_craft_validation.gd` 与 CI 合同 `.github/contracts/r12-bag-journal-craft.yml`，本地在 Godot 4.6 无头模式与 OpenGL3 `--verbose` 模式下全部通过且 0 泄漏，同时通过 `inventory_map`、`reading_scroll`、`journal_desk`、`ui_redesign`、`ui_world_integration`、`page_type_scale`、`ui_text_order` 回归与全部 UI/导出/合同/台账 Python 门禁。

## 2026-12-16：契印织机盘、四家族锻铸槽框与冷铁锁链覆层（WP-R12-1）

- 新增纯矢量程序化织机工艺模块 `godot/scripts/crest_loom_chrome.gd`，在 `BuildOverlay` 内无侵入挂载两层 `MOUSE_FILTER_IGNORE` / `FOCUS_NONE` 绘制层：`CrestLoomStage`（置于 `ui.build_art` 与 `ui.build_slot_buttons` 后方）与 `CrestSocketOverlay`（置于槽位与标签上方），通过 `interface_build_panel.gd` 挂载、`interface_build_refresh.gd` 随刷新与契印预览实时同步。
- 契印页为三枚契印提供独立纹章织机曼陀罗：`crimson`（缝名契印：冷铁同心环、8 道张紧绯线、双交叉骨针与暖绯核心晕光）、`bell`（司铸契印：磨砂青铜玫瑰轮、铆接承力尖拱与谐振钟舌花丝）、`salt`（校录契印：银白象牙星盘刻度环、六角盐晶刻面与账录刻度线），并以四家族星环节点和张紧绯线导体接入中央契印徽章。
- 四类装备槽位提供独立锻铸槽框（线技绯铁尖拱、战具 45° 黄铜菱领、战斗铭饰红钢八角框、行旅铭饰琥珀星盘环），已装备槽连接发光张紧绯线导体，空槽显示暗铁导槽，未解锁槽在 `CrestSocketOverlay` 叠加冷铁挂锁与交叉铁链且不阻断手柄 D-pad 焦点（保留 U02 锁槽聚焦与解锁提示）；顶部活动页签附带锻骨针与绯丝结指示器。巡行只读视图与工匠强化视图自动隐藏，`DECORATIVE_MOTION.enabled = false` 与空闲稳态保持 0 额外重绘。
- 新增验证脚本 `godot/scripts/r12_crest_loom_craft_validation.gd` 与合同 `.github/contracts/r12-crest-loom-craft.yml`。实测 `r12_crest_loom_craft_validation.gd` 在 headless 与 OpenGL3 `--disable-render-loop --fixed-fps 60 --verbose` 下均 77/77 通过（0 错误、0 泄漏、`AUDIO_RETIREMENT pending=0`）；既有套件 `loadout_gamepad_restore`（28/0）、`seal_identity`（11402/0）、`ui_world_integration`（0 失败）、`ui_redesign`（100/0）、`page_type_scale`（35/0）、`dialog_dpad_focus`（152/0）、`build_slots_ui`（70/0）、`seal_ui`（33/0）、`ui_build_accessibility`（0 失败）、`equipment_catalog_filter`（71/0）以及全部 Python 静态门禁（`test_ui_text_colors`、`test_ui_type_scale`、`test_ui_spacing_scale`、`audit_ui_translations`、`audit_export_contents`、`audit_unreferenced_code` 0/0、`build_ledger --validate`、`contracts.py lint`、`test_contracts.py`）全部通过。

## 2026-12-16：五大动态空间机关机械蒸汽工艺与钟道铜铃站台精修（WP-R11-5）

- **五大空间动态机关深坞/发条机械工艺精修（`godot/scripts/kinetic_gimmicks.gd`）**：
  - 完整保留 100% 原有碰撞盒、时间周期、托举/摆荡动量、节点组与零陷阱契约（零接触伤害、零 `"hazard"`/`"pogo_surface"` 节点组、零 `GPUParticles2D`/`CPUParticles2D` 节点），为全部 5 类动态机关补齐 `±260px` 视口离屏绘制裁剪与 `DECORATIVE_MOTION` 装饰时钟冻结：
    1. `resonance_bell_gate`：雕花哥特青铜钟轭与多节锻铁吊链、母钟外圈 8 刻度环形余音剩余时间仪表盘（倒计时末段脉冲高亮与前端光标珠），以及音律石门栅条上的波动谐振丝弦与弧形传导音线；
    2. `swinging_bell_platform`：分段锻铁关节链环、雕花青铜踏板端帽与受剑刃劈击时触发的零 GC 金属火星束及定向金色声波弧爆发；
    3. `steam_updraft`：铆接铸铁锅炉喷口格栅与底座护板、`1.4s` 蓄压期平滑填满并在 `2.6s` 喷发期回落的琥珀色压力蓄能槽仪表及压力指针，以及喷发期多层墨线卷云蒸汽团与上升热气流线；
    4. `waterwheel_float_bridge`：双黄铜导向活塞杆与滑动填料套筒、双轮圈水车与连杆曲柄、铆接铜木浮舟船底肋条，以及随升降速度涌动的水线泡沫波纹与水珠溅环；
    5. `flip_plate`：十齿主黄铜擒纵齿轮与七齿反向啮合小齿轮、棘爪联动机构、翻转预警期填满的弹簧棘轮张力弧仪表及微粒金色棘轮火花。
- **锻铜钟道站台拱门、暖光提灯与启程余音精修（`godot/scripts/world_passage.gd`）**：
  - 仅精修挂载于非无缝走廊钟道站台（`z_index = -2`）的 `BellwayStationRig`，完整保留全部 6 条无缝物理通道岩体层级与像素探针（`#997` `889f0a7567`）；
  - 升级双哥特锻铜廊柱、卷草透雕拱肩、尖拱顶饰与右侧卷枝支架悬挂的暖琥珀色站台提灯（经独立 `BellwayLanternDriver` 接入 `DECORATIVE_MOTION` 轻柔摆动，关闭装饰动效时归零垂直静止，同时保持 `BellwayStationRig` 主 `_process` 仅在 `0.52s` 启程余音期运转并在结束后休眠）；
  - 开启态投射多层柔和琥珀暖光晕，锁定态切为暗淡灯芯、重型锻铜静音夹钳与交叉猩红封印绳配蜡印徽章；启程摇铃 `0.52s` 期间迸发四层同心谐振声波环与 12 枚上浮金色铃尘微粒；全部色彩声明为命名 `const` 常量。
- **专项校验与 CI 合同**：
  - 新增 `godot/scripts/r11_kinetic_bellway_craft_validation.gd` 与 `.github/contracts/r11-kinetic-bellway-craft.yml`，通过 Godot 4.6 Headless 与 OpenGL3 `--verbose` 零错误零泄漏校验，同步通过既有 R8 动态机关、纵向/螺旋塔、物理捷径、无缝通道网络与像素探针及无陷阱回归，并全绿通过全部 Python 静态门禁。

## 2026-12-16：六区差异化手绘地域天气现象与台沿裁剪双层本影接触影（WP-R11-4）

- 此前六个章节虽有 `WorldAtmosphereMotes` 飘浮粒子，但多个章节退化为同质圆点或简单线段，未充分回应 A6「每区可一眼辨认的地域生态现象」；同时角色或敌人立于平台悬崖边缘时，`WorldContactShadows` 的固定宽度投影会悬空探出台沿，且落地与微起跳缺少紧致内层本影与柔和外层半影的层次对比。
- 升级 `godot/scripts/world_atmosphere_motes.gd`：保持 48 槽位零 GC SoA 数组、零粒子节点、`z=-81`/`z=11` 双层视差、Boss 房密度减半、暗房轮廓光与 `DECORATIVE_MOTION` 全冻结规则不变，新增 `_angle`/`_spin`/`_stretch` 与预分配几何缓冲，使六区各自呈现高辨识度手绘矢量天气（苔钟庭热升发光苔孢子与钟尘光环、铸雨渠斜刺银青雨针与卷升锻汽、盐白书库 3D 透视翻卷羊皮纸屑与四角盐晶星芒、断弦温室摇曳花瓣与金琥珀花粉簇、黑曜朝圣道疾风斜掠炭火余烬与冷却灰片、静默王冠上浮金色谐丝与六芒冷星尘），并在玩家高速奔跑/冲刺经过前景尘埃时叠加零分配尾流扰动（减弱动态或暂停时完全冻结）。
- 升级 `godot/scripts/world_contact_shadows.gd`：新增静态预烘焙双层阴影贴图（外层柔和半影 `shadow_texture` + 内层紧致深色本影 `umbra_texture`），落地与 `drop_distance < 18px` 时在脚底呈现紧致内层本影并响应 `land_timer` 压扁加深及坡面倾角，起跳升高后外层半影自然扩散柔化并在超过最大落差后归零；新增沿地面切线的快速左右探针与四步二分台沿裁剪，将主角、敌人与 NPC 投影严格收敛到实体支撑面内，消除悬崖边悬空阴影，同时保持 `Player.sprite` 与 `EnemyActor` 节点树零新增子节点。
- 新增验证脚本 `godot/scripts/r11_biome_weather_shadows_validation.gd` 与合同 `.github/contracts/r11-biome-weather-shadows.yml`，在 Godot 4.6 Headless 与 OpenGL3 `--verbose` 下通过专项验证（0 报错、0 泄漏），并回归通过 `decorative_motion_validation.gd`、`world_material_validation.gd`、`parallax_layout_validation.gd`、`trap_free_world_validation.gd` 及全部 Python 静态门禁。

## 2026-12-16：六章精英红线余烬威压光环、敌方弹幕拖尾与射线冠层（WP-R11-3）

- 新增零分配 `EnemyEliteAura`（`godot/scripts/enemy_elite_aura.gd`），并通过 `level_residents.gd` 在预制与直接生成两条路径自动挂载到六章全部 10 名精英敌人（作为 `EnemyActor` 同级底层子节点，零碰撞体、零粒子节点，不触碰 `EnemyActor.sprite` 材质/缩放/调制，亦不占用 `SECONDARY_GROUP` 命中火花预算）：包含脚底暗绯赤金威压纹环（高空飞行精英自动切换为背部光晕）、6 缕零 GC 缓升红线余烬丝缕与躯干后上方锯齿荆冠徽记，在 `windup`/`active` 阶段增强威压并在 `dying`/`hp<=0` 时平滑消散，完整遵守 `flash_enabled == false`（alpha `<= 0.35`）、`DECORATIVE_MOTION` 冻结、视口裁剪与 `world_residency_active()` 休眠约束。
- 升级 `godot/scripts/enemy_attack_effect.gd` 的 `_draw()` 与物理步进，为 `projectile` 与 `wave` 增加 7 槽位零 GC 环形轨迹缓冲，绘制双色渐细刀锋拖尾缎带与弹头微光，并在 `blockable == false` 时附加暗绯锯齿内环以强化不可格挡识别；为武装后的 `beam` 叠加外层大气光晕、中层预警能鞘与象牙白炽热细芯，并在触墙截断（`length < beam_max_length - 2.0`）处渲染贴壁终结星芒与回弹火花，同时 100% 保留既有碰撞箱、伤痕回执、返回速度和静态像素契约，且在低闪模式下收敛光晕强度。
- 新增验证脚本 `godot/scripts/r11_elite_projectile_craft_validation.gd` 与 CI 合同 `.github/contracts/r11-elite-projectile-craft.yml`，经 Godot 4.6 Headless 与 OpenGL3 `--verbose` 零报错零泄漏验证，并回归通过既有精英动作矩阵、弹道发射、战斗视觉预算、普通敌/Boss 技能美术、特效生命周期、帧校正与受击反馈及全部 Python 静态门禁。

## 2026-12-16：锻铁圣匣暂停菜单、火漆成就铭牌与烛光肖像舞台（WP-R11-2）

- 暂停菜单原为平铺遮罩与默认 `PanelContainer`，成就通知为悬浮无边框纯文字 `Label`，NPC 对话框左侧肖像槽与铭文区之间缺少仪式感装帧与分隔层次。
- 在 `pause_menu.gd` 挂载全透传 `PauseVelvetBackdrop`（椭圆暗绒暗角与哥特拱肋丝纹）、`PausePanelChrome`（斜切黑曜底板、冷铁/黄铜双倒角与铆钉包角、标题上下锻造骨针与绯丝冠饰）及 `PauseFocusCursor`（追踪按钮与音量滑条焦点的双侧内指锻造骨针与绯丝结），完整保留 `PauseMenu` 节点结构、治疗引导冻结、`960×600` 紧凑高度约束与隔离契约兼容。
- 在 `achievement_notice.gd` 挂载动态包裹多行与长英文译文边界的 `AchievementPlaque`（斜切黑曜与古铜双边铭牌、左侧浮雕绯金骨针火漆徽印、`0.28s` 轻滑入与金光掠影、末段 `0.45s` 平滑淡出，并在 `DECORATIVE_MOTION.enabled == false` 时立即静止落位），完整保留 `CanvasLayer(55)`、`Text` 包装宽度与标题重入守卫。
- 在 `interface_dialogue.gd` 挂载 `DialoguePortraitFrame`（肖像槽暗金哥特包角花饰、手缝羊皮纸内衬、肖像有贴图时点亮的暖烛光底缘辉光，以及 `dialogue_identity` 与 `dialogue_scroll` 之间的刻铜绯丝结分隔尺），不移动任何按钮或滚动容器坐标，完整保留 `DialogueReadingFocus` 与键盘初始焦点行为。
- 新增 `r11_pause_dialogue_plaque_validation.gd` 与 `.github/contracts/r11-pause-dialogue-plaque.yml`，覆盖 Godot 4.6 Headless、OpenGL3 `--verbose` 零泄漏验证、隔离 `title_card`/`achievements` 契约以及全部对话框/UI 回归与静态规范门禁。

## 2026-12-16：悬丝绯金归途结与三阶遗物织台（WP-R11-1）

- 新增 `godot/scripts/world_silk_cocoon_and_relics.gd`，为 `DeathRecoveryKnot` 与场景拾取物提供零碰撞、零粒子节点、零帧内堆分配的自定义 `_draw()` 工艺表现，并接入 `godot/scripts/level_ground.gd` 与 `godot/scripts/level_props.gd`。
- 归途结（`DeathRecoveryKnot`）保留原有节点名、`CircleShape2D(54.0)`、元数据、路标及原子找回事务语义，挂载 `SilkCocoonVisual`：含地面锚点与对角绷紧绯红/古金锚丝、向上悬丝、双层织茧与交叉绯线缠带、随缓存碎钱量柔和缩放的琥珀松脂内芯呼吸光及 5 枚绕行松脂微尘；`DeathCacheRecoveryHalo` 升级为 8 股退卷丝带与 10 粒飞散松脂液滴，在 `reduced_flash` 下严格限幅 `alpha <= 0.38`。全部静态/浮动节律受 `DECORATIVE_MOTION` 与 `active_overlay` / `world_loading` / `chapter_transitioning` / `ui_input_locked` / 死亡冻结治理。
- 场景拾取物保留原有 `CircleShape2D(18)`、单 `Sprite2D` 32px 贴图缩放、`manual_pickup`、`world_pickup_leases` 与 `metsys_bridge` 语义，在其后方挂载视口 ±200px 裁剪的 `CollectibleReliquaryVisual` 并为图标提供 ±2.5px 轻柔浮动（关闭装饰动效时归零复位），按类别呈现三阶台座：Tier A 永久织线能力锻铜绯丝织台与双反向旋转针印光环、Tier B 心结/纺锤容量碎片 45° 旋转黄铜冷银镂空圣匣、Tier C 证词/钥匙与六区遗物的六大生态雕刻石铁台座及浮尘微光。
- 新增 `godot/scripts/r11_cocoon_reliquary_craft_validation.gd` 与 CI 合同 `.github/contracts/r11-cocoon-reliquary-craft.yml`，验证 Headless 与 OpenGL3 `--verbose` 零报错零泄漏及归途结、拾取、装饰动效和无陷阱全回归通过。

## 2026-12-16：三级速度地表材质共鸣落地、丝袍运动微拟音、契印收招泛音与锻铜界面微声学升级（R10 WP-5）

- **三级落地重量 × 地表材质尾音共鸣与防机关枪循环微变调（`godot/scripts/player_audio.gd`）**：
  - 将 `play_land_sfx` 升级为与视觉落地压缩对齐的三档触觉拟音层级：轻落（`< 620`）在 `land_soft` 之上叠加细腻的地表材质微语层 `Sfx_land_surface_whisper`（`-20..-17 dB`），中落（`620..1050`）叠加清脆地表材质共鸣层 `Sfx_land_surface_resonance`（`-16..-13.5 dB`），重砸（`>= 1050` 或 `thorn_downstrike` 棘线下劈触地）叠加低频踏击与明亮材质余响尾音（`-13..-10.5 dB`），并按接触碰撞体 `footstep_surface`（如 `moss_stone`、`bronze_bridge`、`wet_metal`、`salt_marble`、`crown_bone`）塑造差异化音高与增益包络，错位选取采样变体防止同相梳状滤波。
  - 引入 8 阶低差异 `±3.5%` 循环音高步进（`FOLEY_PITCH_CYCLE`）与互质步长变体轮换，使连续脚步与连续跳跃达到 40 步不重样，同时 100% 保持显式音高（如 `pogo` 半音阶递进）与既有帧零同步契约不变。
- **丝袍披风运动摩擦微拟音与三契印收招泛音层（`godot/scripts/player_audio.gd`）**：
  - 新增 `play_silk_cloth_foley` 与运动态边沿检测：在高速持续奔跑（`hold_sprinting`）、急停反向滑步（`sprint_skid_timer > 0`）、攀缘翻上（`ledge_mantle`）与贴墙摩擦下滑（`wall_sliding`）时叠加按速度缩放的丝袍摩擦微声，严格限定为 P2 声部优先级与单通道节流，满 24 声部时绝不抢占战斗或预警声部。
  - 新增 `play_crest_attack_harmonic` 契印泛音润色：`crimson` 在三段突刺收招与冲刺斩叠加紧绷高 Q 丝针破风哨音，`bell` 在收割下砸与冲刺挑斩叠加温润青铜钟泛音共鸣，`salt` 在 140px 贯通收招与闪刺叠加清冽盐晶鸣响；全部复用既有已就绪音源并通过 `retire_after_playback` 零泄漏退场。
- **锻铜界面微声学接口与视口立体声声像辅助（`godot/scripts/audio_director.gd`、`godot/scripts/pilgrimage_button.gd`）**：
  - 在 `AudioDirector` 新增 `play_ui_cue(kind, volume_offset_db)`，支持 `"focus"`（`>= 45ms` 冷却的 `-19 dB` 锻针微响）、`"press"`（`-13.5 dB` 黄铜锁舌叩击）、`"medallion"`（HUD 快捷章牌温润拨弦音）与 `"cancel"`（柔和退回释锁音），路由至干声 `SFXDry` / `SFX` 链路以 100% 遵循用户 `SFX` / `Master` 音量与静音设置，并在 `release_region_audio()` 中接入 `audio_retirement.gd` 统一排空回收；同时新增 `compute_viewport_pan(world_node, world_pos)` 将偏心交互声像平滑钳制在 `[-0.55, +0.55]`。
  - 在 `PilgrimageButton` 接入 `_ready` 延后武装与面板首帧可见静默守卫，确保界面构建、面板初开与自动化布局首帧 `grab_focus()` 保持零误触静默，仅在真实交互焦点切换与点击时触发微声并自动区分 `hud_medallion` 章牌按钮。
- **专项回归套件与 CI 合同（`godot/scripts/r10_tactile_foley_acoustics_validation.gd`、`.github/contracts/r10-tactile-foley-acoustics.yml`）**：
  - 新增 `r10_tactile_foley_acoustics_validation.gd` 与 `.github/contracts/r10-tactile-foley-acoustics.yml`，覆盖五种跨章地表三档落地共鸣、连续脚步去机关枪化、丝袍运动拟音与三契印泛音 24 声部预算保护、零退役素材引用校验、`PilgrimageButton` 挂载静默/焦点冷却/静音遵循/零节点泄漏排空，以及 `compute_viewport_pan` 边界钳制验证。

## 2026-12-16：六域惊飞微生灵、阻尼垂吊景物与刃风水花动态（WP-R10-4）

- 对标《空洞骑士：丝之歌》可呼吸的鲜活生态触感，在 `level_scenery.gd` 按区域挂载两套零碰撞、零粒子节点、零 `Polygon2D`、零每帧分配且带 `±240px` 视锥剔除的环境生态层：
  - `godot/scripts/world_ambient_critters.gd`（`WorldAmbientCritters`）：避开首领房与试炼区，在六章安全石台与钟龛檐角确定性栖息 10–18 只手绘水墨剪影小生灵（苔钟庭苔羽蛾、铸雨渠铜星甲虫、盐白书库折页纸蛾、断弦温室荧光粉灵、黑曜巡礼路灰崖雨燕、寂冠核心发条丝蜻）。缓步远行时保持各自栖息习性；玩家高速冲刺/奔跑（`<= 165px`）或挥刃施法（`<= 195px`）时沿三次贝塞尔上升轨迹惊飞消散（`0.85..1.35s`），直至玩家退远超过 `680px` 后才安静归巢。
  - `godot/scripts/world_kinetic_props.gd`（`WorldKineticProps`）：在拱顶下缘与圣所檐底挂载六域垂吊物（青铜苔钟绳、铆铁吊链、黄铜卷灯、垂藤种荚、锻铁风炉、金丝钟摆），以二阶阻尼单摆（`acc = -k * angle - c * omega`）模拟微风轻摆及 `96px` 尾流框内冲刺、疾跑、起跳与挥刃的方向性角冲量。
- 升级 `godot/scripts/planar_water_reflections.gd`：在保留双层平面倒影、主角姿态镜像同步与静止水面契约的前提下，新增固定容量零 GC 水滴飞沫与对称水冠缓冲；浅水近距挥刃或释放技能会劈出顺向双涟漪与 5–8 颗弧线水珠尾流，高速重落（`prev_vy >= 480`）或 43° 斜下劈入水会激起对称 V 字皇冠水花与双重同心冲击涟漪。所有动态严格受 `DECORATIVE_MOTION`、界面遮罩、`ui_input_locked` 与死亡冻结约束，关闭装饰动态时立即清空飞沫与涟漪并归零摆角。
- 新增 `godot/scripts/r10_living_biome_ecology_validation.gd` 与 `.github/contracts/r10-living-biome-ecology.yml`，并通过无头与 OpenGL3 `--verbose` 零泄漏验证及既有水面、装饰动态、无陷阱世界、材质与静态门禁回归。

## 2026-12-16：首领架势崩解演出、跨章相变觉醒剧场与哥特铁艺首领血条（R10-3）

- 新增只读观察型首领剧场控制器 `godot/scripts/boss_climax_theater.gd`（零碰撞节点、零粒子节点、纯 `Node2D._draw()`），通过 `godot/scripts/level_boss.gd` 在首领生成及门禁锁闭/解封时幂等挂载，并提供 `attach_to_boss(host, boss_actor, level)` 供独立试炼舞台直接绑定而不改动任何首领 AI 计时器、受击盒、位移、伤害或 `wound_receipt`。
- 实装三段高光剧场演出：（A）架势击破跪地（`trip_timer` 跃升且 `boss_stagger_cooldown > 0`）触发锻造黄铜与绯丝双层冲击环、10 枚三次减速飞散破印碎片、覆盖 `1.85s` 安全处决/缚丝窗口的脉动金象牙跪地光环与余息微雾，以及受 `camera_shake` 与 `flash_enabled` 约束的 `player.feel` 微震；（B）六章首领相变（`1 -> 2` 及 `silent_crown_core` `2 -> 3` 三重奏强化）各自迸发章节专属觉醒波纹；（C）竞技场闸门落锁与击败解封分别呈现金属尘浪绯印与礼仪解封铜丝火花，并在 `flash_enabled == false` 或减动效下严格将峰值透明度钳制在 `<= 0.38` 且在弹窗叠加层或动效关闭时冻结计时。
- 升级 `godot/scripts/pilgrimage_chrome.gd` 的 `_boss_trail()` 与 `_boss_frame()`：打造深曜石内凹斜切底槽与白金至绯红灼伤余晖渐变刀口，以及带左右矛尖花饰翼、铆接角托、顶部高光细线与相变锁扣徽章（未跨阈值金骨封缄、跨阈值裂开双半铜纹）的哥特冷铁古铜双层首领血条框，稳态 `trail_ratio == hp_ratio` 下保持 `has_active_motion() == false` 零空转重绘。
- 新增验证套件 `godot/scripts/r10_boss_climax_theater_validation.gd` 与合同 `.github/contracts/r10-boss-climax-theater.yml`，覆盖无头模式与 OpenGL3 `--verbose` 零泄漏回归验证。

## 2026-12-16：主角零分配 Verlet 胸结绯线飘带与三契印终结弧、线技校习丝缕及战具金工叠层（V04 / C03 / C04）

- 新增 `godot/scripts/player_silk_ribbon.gd`（`PlayerSilkRibbon`）：直接挂载于 `Player` 下（`Player.sprite` 子节点数保持为 `0`，不改动主精灵变换、材质或透明度，零 `Line2D` 与零粒子节点），在世界空间以预分配 `PackedVector2Array` 模拟 7 节点胸结主绯线与 5 节点织布短尾；支持待机垂落、364.8 px/s 疾奔拉直增亮、冲刺/43°斜刺/贴墙滑/急停后空翻流向、缝补疗伤向胸结收拢为 8 字编织环并在完成时外弹、战斗针叉/钩索紧绷高频震颤牵引线与抵达跃升环，并随 `crimson`/`bell`/`salt` 切换配色，遵循减弱闪光（`alpha <= 0.40`）、`ui_input_locked`、`DECORATIVE_MOTION.enabled` 与死亡隐藏约束。
- 扩展 `godot/scripts/player_blade_arc.gd` 与 `godot/scripts/player_effects.gd`：在完整保留 `attack_1` 原有 6 帧刀弧契约的基础上，为重击 `attack_2`（`1.22x` 宽幅新月与加厚双尾丝带）以及 R6-2 三契印标志招式（缝名三段突刺终结与冲刺斩的细长矛锋汇聚双绯线与针尖星芒、司铸收割下砸与冲刺升斩的宽幅鎏金双弧及同心铜震波、校录三段与冲刺闪刺的 `148px` 银白穿刺窄束与轴向六角盐晶折射面）提供专属程序化+着色器刀弧。
- 升级 `godot/scripts/player_skill_art.gd` 与 `godot/scripts/player_tool_art.gd`：在不增加子节点、粒子节点或 `SECONDARY_GROUP` 预算槽位且完整保留原图逐像素校验的前提下，为 `needle`、`shockwave`、`snare` 按 C04 校习分支（基础/`a`/`b`）绘制差异化丝缕几何叠层，并为全部战具（`shard`、`mine`、`fog`、`lure`、`tri_pin`、`spike_sphere`）补充金属高光菱芒、引线与落地稳固细节。
- 新增 `godot/scripts/r10_silk_ribbon_crest_vfx_validation.gd` 与 `.github/contracts/r10-silk-ribbon-crest-vfx.yml`，通过 headless 与 OpenGL3 `--verbose` 零泄漏验证及既有战斗视觉回归。

## 2026-12-16：标题圣所剧场与手绘羊皮卷测绘地图（WP-R10-1 / U01·U04·T05）

- **标题圣所剧场（`godot/scripts/title_card.gd`）**：将 `TitleCard` 升级为对标《空洞骑士：丝之歌》的沉浸式圣所剧场，同时 100% 保留原有节点命名、按钮键值、焦点链路、`SettingsReturnWatcher` 与非 2D 最小夹具回退契约。在实时 2D 圣所世界上采用深黑曜石半透帷幕 `Shade`（`alpha = 0.72`）透出背后微光，并在 `Shade` 与 `CenterContainer` 之间挂载 `MOUSE_FILTER_IGNORE` 的自定义绘制层 `TitleTheaterBackdrop`（四层椭圆天鹅绒边缘暗角、两侧哥特尖拱肋骨剪影、上隅悬垂绯丝线缕，以及零 GC 定长 22 粒 30Hz 浮游金钟尘与绯丝余烬，`DECORATIVE_MOTION.enabled == false` 时完全静止冻结且零动态重绘）；在 `Heading`（`绯线巡礼`）上下对称增设锻铁黄铜骨针绯丝线轴纹章 `TitleCrestEmblem`（`>= 360×64`）与镌刻黄铜分界线 `TitleDividerRule`；新增不改动容器间距尺度的 `TitleFocusCursor` 双内指骨针绯丝结焦点游标。
- **手绘羊皮卷测绘地图（`godot/scripts/survey_map_surface.gd`）**：在完整保留 `base_rooms`、`charted_rooms`、`terrain`、`base_edges`、`charted_edges`、`prepare()`、`boundaries(...)` 公开接口与零子控件预算的前提下，于 `prepare()` 预计算全部笔触几何：未踏勘底图房间（`base_rooms` / `base_edges`）绘制暗石板羊皮底洗、自动扣除已补绘分段的 `45°` 建筑师交叉排线与炭笔虚线草稿框；已补绘房间（`charted_rooms` / `charted_edges`）绘制外侧浮雕投影、暖羊皮内发光、双线书法墨边（外侧浓墨晕边 + 内侧暖骨金细线内嵌）以及水平与垂直边界交汇处的 `3px` 建筑衬线角标与铆点；实心岩体切块（`terrain`）保持深苔炭岩填充并仅为厚岩体预计算严格内缩的岩层刻线（细薄平台保持 0 周界描边与 0 排线，杜绝平台变小梯子）；在有效地图画布角落绘制低透明度八向罗盘玫瑰与比例尺纹章水印（纯矢量无文字字面量，多层叠放自动去重）。
- **专项合同与验证（`godot/scripts/r10_title_map_craft_validation.gd`、`.github/contracts/r10-title-map-craft.yml`）**：新增 `r10_title_map_craft_validation.gd` 与 `r10-title-map-craft.yml` 合同，在 Headless 与 OpenGL3 `--verbose`（零报错、零实例/资源泄漏）下通过全部专项断言，并通过 `title_card`（含最小隔离合同）、`world_map`、`cartography`、`map_control_layout`、`page_type_scale`、`ui_redesign` 回归以及 `test_ui_text_colors.py`、`test_ui_type_scale.py`、`test_ui_spacing_scale.py`、`audit_ui_translations.py`、`audit_export_contents.py`、`audit_unreferenced_code.py`、`build_ledger.py --validate`、`contracts.py lint`。

## 2026-12-16：钟摆吊架两侧乘员的上行与下行

- 第二章从回声出水口首次上行，靠东站会被未开的钩索门夹在笼内。无法移回中央，跳跃、冲刺、重复呼叫均未脱困。西沿上行正常，但在原地请求下行时，乘员被上站单向板托住，向中央移步才能下行。
- 钩索门向东移 50 像素。上站西侧的单向板保留 51 像素宽，整体西移 34 像素并接回实心台面。保留取得回声钩索前的门禁与原有升降速度。
- Godot 4.6.1 Linux 图形导出版使用同一份击败绯线执剪者、尚未取得钩索的存档副本，实测靠东上行、西沿下行再上行。步行进入车间，取得回声钩索后到暗室取第三枚工牌，再折返乘笼到底站。将第四章已有的两侧往返回归扩展到第二章钟摆吊架。原版西侧下行和东侧上行分别失败，最终六章共 201 项通过。

## 2026-12-15：湿墙试炼间的水轮骑士贴边退步朝向

- 由听潮隐龛爬回湿墙试炼间，诱使 E14 冲向东沿后穿到西侧，贴近普攻接穿刺。玩家保持在西边，骑士受击后退路已到尽头，仍试图向东翻面。诊断中可见 x1310 附近不到 0.02 像素的往复，多次方向请求可能落在同一屏幕刷新内。
- 仅此点位启用已有的退步保持瞄准设置。移动范围、招式时机、伤害和巡逻行为均不改。解决朝向问题，不调整碰撞体的亚像素位移。
- 同一份听潮存档在 Godot 4.6.1 Linux 图形导出版复走，在第九级起跳接近、换侧、向东普攻接穿刺。候选受击后仍面向西边的玩家，实际穿到另一边可以重新转身。巡逻和接触站位有小幅差别。另测两侧顶到活动边界后的朝向和换边，旧数据 4 项失败，候选动作切换 144 项通过。

## 2026-12-15：水幕暗渠给两处折返跳留出起跳位置

- 从听潮隐龛往上，在第二和第六级东沿向右跳，头部会碰到隔层厚台的底面，落回前一级。原版第六级一次跳成功时角色已经跑出踏板。上层同样的问题还会放大从井口掉下来的重爬成本。
- 将两块起跳板的右沿延至 x1360，隔层平台保留顶面位置、宽度与实体碰撞，厚度减至 20 像素。隐藏入口、通道高度、攀壁和跳跃参数未改。曾试过缩短上层台面，发现去第九级的起跳点变窄，已放弃。
- Godot 4.6.1 Linux 原生图形导出版从同一份听潮存档分别恢复，沿水幕用普通方向与跳跃键攀到第九级，再跃至湿墙间。第六级站偏左仍会碰顶，向右靠到板沿即可。新增两条连续折返回归，包含对齐、起跳与后两级落地检查。六区路线 1293 项、铸雨渠体验 366 项及相关回归通过。

## 2026-12-15：钟冠悬廊落回钟庭时看清两段落点

- 从悬廊低台向东走落，停在顶阁下方的岩沿。原版角色在画面下方，镜头仍停在顶阁。补齐西侧范围后再试，偏东落回钟庭上层时，房名已变，镜头却仍受折梯下沿限制，站立点被裁掉。
- 将顶阁和钟庭之间的缺口归入钟骨折梯，折梯主触发区下沿与下站的其他触发区对齐到 y2076，给钟庭上层实地留出切换余量。房间数量、地图布局、地形、升降笼和镜头缓动不变。
- Godot 4.6.1 Linux 图形导出版从同一份隐苔存档出发，在低台向东约 1337 ms，停在岩沿，再向东约 589 ms 落到钟庭。修复后停在两处都能看到脚下，东西折返也能保持入镜。旧版未识别中途岩沿，第一版在后段三个偏东落点未能交接，最终第一章体验 493 项通过。

## 2026-12-15：东庭露台与铜蛾栖廊之间的坡脚净空

- 清掉东庭露台哨卫后，在信号台下向东走到坡脚会被卡住。从铜蛾栖廊往西下坡也回不来。原版两条步行回归分别停在 x4888.905 和 x4897.003，和实机落点一致。
- 将连接两块实心地面的坡脚东移 26 像素，坡顶和支台不动，保留原起跳位置。早先试过西移支台，原单跳检查出现碰头，已放弃。
- Godot 4.6.1 Linux 图形导出版从相同初鸣钟龛存档出发，走环庭回廊、清场，向东走上坡再向西走下，单跳信号台后再向东、向西折返。旧的单跳检查和原有攻击规则不变。房间重建 65 项、六区路线 1278 项、第一章体验 487 项、钟龛出口 34 项及相关回归通过。

## 2026-12-15：驻足敌人脱离警戒时保留朝向

- 第一章半钟平台从顶阁暗格向西越过孢铃匠。留在它西边，退至平台边再向东靠近。孢子扇射收招后，角色仍在西侧，原地的孢铃匠却向东翻面，准备下一轮攻击时再翻回西面。
- 归位逻辑在出生点附近强制面东。驻足敌人已经在原地，现保留最后一次瞄准方向，下一次取得目标时仍能转向。保留原有归位坐标、移动敌人的行为、警戒距离和攻击时序。
- Godot 4.6.1 Linux 图形导出版使用同一份隐苔存档副本。按相同顺序从顶阁暗格冲到西侧、退到平台边再靠近，修复后不再无故转向东侧。再从身边冲向东侧，敌人转身向东发射孢子。另检查了下层同类的起手、受击与恢复。
- 在原有连续性回归中检查八种驻足敌人面向两侧时的归位，覆盖收招交接和正常物理步。旧版有 16 项西向失败，修复后 286 项通过。另复核飞行归位、脱战、搜索朝向与移动攻击。

## 2026-12-15：排水钟管西行时保持角色可见

- 从第二章上闸口沿路牌进入排水钟管，走到西侧石墙中间，角色完全被遮住。再向西会重新出现，折返东走也会消失。通道虽排在来源区后绘制，岩体和墙边饰的层级仍高于通道与角色。
- 只在冻结来源区时把这两层退到通道地面后方，保留原有间距。折返或取消时还原原值。目的区使用自己的正常层级。未改物理、通道长度和存档。
- Godot 4.6.1 Linux 图形导出版使用同一份上闸口存档副本核对。两向停在墙前均能看到角色，Esc 取消恢复原场景，再次进入可步行至初鸣钟龛并返回上闸口。其余通道的层级由网络回归检查覆盖，六条通道共 12 个入口在旧版失败，候选通过 387 项检查。

## 2026-12-15：水窖环廊西侧落脚后镜头跟随

- 第一章从中央钟庭井口下落，在根须竖井第二级踏板向西走下，停在水窖西侧回程踏板。旧版仍显示根须竖井，人物和踏板完全在画面下方，持续静止也不恢复。向东走到下一级才重新入镜。
- 在环廊原有触发区西侧补齐至升梯井边缘的空白带。地形、地图图块、镜头缓动和其他房间不变。
- Godot 4.6.1 Linux 原生导出版用初鸣钟龛的同档副本对照。第二级向西按 A 约 666 毫秒并停住，候选显示水窖环廊和落点，向东下一级再向西跳回仍可见。新增西踏板左、中、右落点与旧锁过渡检查，旧数据 5 项失败，候选第一章体验 496 项通过。

## 2026-12-15：锈冠前庭精英重卫近身后撤不再背对玩家

- 第一章从殿前苔灯往西，越过齿轮平台，从东侧接近 E13 并以 J 接 L。玩家一直在右侧，重卫从受击转为退步时却向左翻面，12 个物理步后又翻回，期间位移不足 1 像素。
- 仅为锈冠前庭 E13 启用已有的地面退步瞄准规则。保留退步距离、巡逻回位和攻击朝向。未修改水窖 E09、试炼与狩猎的重卫配置。
- Godot 4.6.1 Linux 原生导出版，同一实玩存档副本和近身按键，候选受击后仍面向玩家。另用只读记录副本确认向西退步时精灵仍朝东，后续震地照常起手。水窖 E09 复测了滚撞、收招、换边与受击恢复。
- 双向回归在旧配置下各失败一项。候选动作过渡 146 项、攻击动作 1,068 项和精英招式 102 项通过。

## 2026-12-15：初鸣钟龛与周围平台减少屏外植被绘制

- 在第一章初鸣钟龛附近观察幼虫时，整幅画面更新慢。软件渲染路径给视野外扩 384 像素再按 512 像素对齐，三层绘制还会整列取出左右边缘的植被。
- 沿用硬件路径的 112 像素外扩和 128 像素对齐，对地表压边、静态和动态植被同时检查横纵位置，保留枝叶伸出中心的余量。未改变密度、风摆参数、碰撞或敌人时序。
- Godot 4.6.1 Linux 导出版，X11、llvmpipe、960 × 540，同一实玩存档在初鸣钟龛站定，各取连续 30 个每秒帧率读数，中位数由 12.5 到 18。向西、向东折返再跳跃的同一组键鼠操作中，检查了镜头边缘与落点。数据仅代表该软件渲染环境，不能据此判断单个敌人的动作是否稳定。
- 地表回归检查两种绘制路径的边缘余量、缓存范围、细微移动复用和跨房刷新。旧版软件路径的缓存范围检查失败，候选六区地表检查通过 10,124 项。

## 2026-12-15：打通中央钟庭西岸坡下的地面通路

- 从初鸣钟龛东行，越过升梯井口，在中央钟庭击败幼虫后按住 D。角色停在 hw01 西沿。经坡顶绕到东岸再向西跳回，按住 A 也被挡。坡下仅有 80 像素，角色碰撞体高 84 像素。
- 将首段斜坡及对应 hw01、hw02 的厚度从 28 像素调至 20 像素，坡下净空增至 88 像素。保留实心底面、上层坡面、平台位置和敌人配置。
- Godot 4.6.1 Linux 原生导出版同档复测双向步行，并跳上 hw01、沿坡走到 hw02 后原路下行。六区路线新增双向贴地行走和实体底面检查，旧地形东行停在 x=2712.994，候选通过 1,279 项检查。

## 2026-12-15：行囊里的甲壳碎屑先显示用途

- 第一章从朝圣断阶东行，击败苔落走廊的幼虫，拾取 6 枚甲壳碎屑，在初鸣钟龛安坐。原版打开行囊并按 W 选中碎屑，右侧直接显示 47 字说明，没有详情按钮。
- 补上中英文用途。首屏保留图标、数量和补给用途，每发消耗 3 枚与持有上限 400 可在详情中查看。未改动焦点、方向键、掉落或消耗规则。
- Godot 4.6.1 Linux 原生导出版在隔离 X11 窗口读取同档副本，复测选择、展开、收起、切换和重开。新增的行囊回归在旧数据上报 5 项失败，补齐数据后通过，覆盖英文详情和收起后的摘要。

## 2026-12-14：行囊材料详情保留用途

- 材料和松脂碎片展开详情后，先显示简短用途，再显示原有来源或背景。去掉与用途完全重复的功能行，无独立详情时隐藏展开按钮。其他类别保留原有显示逻辑。
- 行囊回归覆盖中英文详情、展开与收起、切换、缺少用途或描述、功能行去重及六章物品目录。将详情预期值辅助函数放在卡片断言之后，避免与方向键换行回归争用同一插入位置。
- 使用 Godot 4.6.1 无窗口模式验证材料详情与键盘导航的组合，未额外进行手柄或图形录屏验收。

## 2026-12-14：中央钟庭下坡净空

- 第一章从 hw02 下到 hw01 时，角色可能擦到上层石坡的侧角。将 terrain_court_station_ramp 厚度由 30 调至 22 像素，保持坡面、落脚宽度和实体底面，统一 hw03、hw04 的厚度描述。
- 在六区路线回归中补两个容易触发顶碰或侧碰的起点，按住左键下坡，检查全程不撞墙、不顶头并抵达 hw01。保留原来的上行、往返和向上碰撞检查。
- Godot 4.6.1 固定 60 帧复核 25 个临界起点、25 个常规起点及反向登坡，另检查实体底面。未修改角色移动参数。

## 2026-12-12：第五章黑钟近身退步保留朝向

- 仅让第五章营地出口的黑钟守敌使用现有「后退仍朝向目标」配置。保留后退距离、速度、滚撞选招、命中和正常转身；不混入钟涟收招高度修复。
- Godot 4.7.2 Linux 同一真实存档、同一只 E07：原版原生精灵一帧反向再转回；候选在相同 0.164 像素后退时全程朝玩家，之后钟涟仍正常起手和收招。原录像为 30 fps，不能保证单帧在视频可见，依据为原生角色逐帧朝向记录。
- 朝向回归 137/137，原版加相同测试 135/137；第五章体验 209/209。仅覆盖这一摆位的退步，不代表所有敌人无抽搐。

## 2026-12-12：第五章黑钟钟涟收招保留平台支撑

- 只处理地面敌人收招结束的同帧归位：带实体地面体的敌人不硬写出生坐标，由正常物理处理支撑和落下。不改朝向、伤害、出招时序或滚撞动作。
- 原生 Godot 4.7.2 Linux 同真档、同敌人、同 0.16 像素站位偏差：原版钟涟收招在一帧内从 y1838 跳到 y2032，候选保持 y1838。随后可正常回巡、重新索敌并右向滚撞，实机躲过该轮，下一招仍会起手。
- 敌招回归候选 1005/1005，原版加相同测试 1002/1005；实际移除支撑仍会下落，双向滚撞回归通过。飞行回返 118/118。未将独立的一帧翻面并入本修改。

## 2026-12-12：第一章学徒问路首屏精简

- 首屏只告诉玩家怎样去钟庭与钟塔；原路线全文仍在「详细路线」。不改剧情、NPC 互动、存档、焦点顺序或其他对话。
- 960×600 原生 Linux Godot 4.7.2 同一真实存档：中文首屏 39→15 字，英文 2→1 行。两种语言都能展开旧原文、收起和切换心愿；中文实机还验过纯键盘开合。候选存档未变。
- 剧情指引回归 1380 项通过；英文翻译审计 12503 条无问题。不代表所有对话或背包都验收完成。

## 2026-12-12：第四章花种落刺同轮伤害

- 仅让荆花飞灵的「花种落刺」两簇共享一次伤害。仍保留错峰、范围、击退和首次伤害；独立飞针和下一轮仍可伤人。不改全局受伤保护。
- 原生 Linux Godot 4.7.2 键盘，同一真实蜂蜡暗屋存档：主线西簇击退后在同一右墙碰上东簇，生命 7→6→5；候选同机制复现，第二簇仍覆盖角色、无敌已经结束，生命保持 6。两次瞄点相差 19 像素，不是逐帧相同。另验东簇首伤、两簇中缝与下一发飞针。
- 敌人连续性交互回归 254/254；同一测试在未修改主线上 252/254，两项失败均为同轮第二簇再次伤害。仅验这招，不代表整章敌人动作通过。

## 2026-12-12：短程地面巡逻的停步张望

- 第二章 E10 排水蛭在玩家位于足下、不可见时结束搜索，正常停步张望刚转向，下一物理帧却又被玩家坐标拉回。两次实机都有一帧反向后又转回来。录像帧率可能跳过其中一帧。
- 只让处于原地停看、因巡逻距离很短而采用此动作的普通地面巡逻单位保留自己的张望方向。真正看见玩家时仍立即转向，并可正常出招。不改走动、停留时长、出招和伤害。
- 原生 Linux 图形键盘，同一个实得铸雨祭灯存档，两版同站位同停看时长：原版一帧翻面；候选保持停看完整时长再正常回身。玩家跳入视线后可立即转向索敌，真实西向咬击仍扣一格。此轮原生只覆盖 E10。
- 4.6.1 定向回归 667/667，四个适用摆位双向覆盖；原版加同一测试有八处预期失败。额外敌人行为、脱战回位、动作转换检查通过。

- 合并更新后重新对照：保留新主线房间的突进滑行检测，4.6.1 重新验证同一组回归，结果未变。

## 2026-12-12：蜂蜡暗屋前景树皮遮挡角色

- 根须南廊接近蜂蜡暗屋时，低处地面会使角色头部进入树皮前景，但原先的脚下和中部采样点都在遮幅外，前景没有退淡。本次只在蜂蜡暗屋保留原探测之外，增加角色实际碰撞轮廓和前景相交的退隐条件。离开后恢复，不改变碰撞、隐藏房间触发、破坏条件或敌人。
- Linux Godot 4.7.2 图形键盘、真实蜂蜡暗灯存档，在相同站位对照：修复版能看清角色头部，离开恢复遮挡，暗墙未被击破。两版花蕊针均照常命中，未改判定，也未把针在原版归作不可见。
- 官方 Godot 4.6.1 固定 60 帧暗墙和地图回归：原版加新测试仅头部重叠检查失败，修复版 102/102。脱离后恢复和隐藏状态不变均检查。

## 2026-12-12：升降笼下行受阻提示

- 第六章冠肋升降笼从东沿下行，角色会踩到踏面并暂停。原提示让玩家清空笼顶，跟实际恢复方式不符。改为「下行受阻，移到笼中央再试」，并补上英文；上行提示、碰撞、计时和运动不变。
- 原生 Linux Godot 4.7.2 图形键盘，同一个真实苔庭回声暗灯存档：原版和候选均在 y1062 附近停住，走回笼中央再按 F 均能满血继续到底。修复版显示了正确提示。没有把这个结果当作边缘无停靠下行通过。
- 独立候选升降笼本地回归 25/25，英文翻译审计零缺项；另与 #978 合用的本地回归 30/30，叠加内容不在本 PR。未做英文实机画面验收。
- 增加 34×84 乘客与单向踏板的下行碰撞回归，检查停靠位置、两处回中提示、重新启动和到站清理，并验证上行仍提示清空笼顶。

## 2026-12-12：第四章根须南廊回程凹槽

- 蜂蜡暗屋西侧是双向的通路。原版普通步行会掉进 48 像素宽、32 像素深的凹槽，两边都卡住，需要单独跳出。它不是永久卡死，东侧原有 78 像素阶差也本来就需要跳。
- 只为第四章补齐凹槽底部上方两格岩层，同步洞穴生成规则和正在使用的碰撞、轮廓数据。不改变上方台阶、敌人或存档，也没有全量重新生成地图。
- Linux Godot 4.7.2 图形键盘，同一个真实蜂蜡暗灯存档：原版双向步行受阻；修复版普通步行双向通过原槽，东侧仍用正常单跳上原来的台阶并抵达灯座，全程满血。敌战并未纳入本轮。
- 固定 60 帧的温室本地回归原版和修复版均 208/208；当前地图几何、唯一性与 8 个审计单测通过。自动测试与实机分开记录。

## 2026-12-12：绯线爆裂收招后的普攻输入边界

- 固定 60 Hz 时，六次四舍五入的 16,667 微秒累计为 100,002 微秒。原版在技能结束后的首个合法出招帧，先清除本应属于窗口边缘的已排队普攻。只对常速绯线爆裂收招、且仍在现有输入窗口内的普攻保留到首个合法采样。没有提前取消技能，也没有延长全局缓冲。
- Linux Godot 4.7.2 原生键盘，同一个真实第五章镜池前灯存档：原版与候选均在收招约剩 93 毫秒时收到按键。原版没有普攻，候选在能出招时接上一击并保留朝向；约 110 毫秒的过早输入仍会过期。另有候选实际技能命中后的普攻衔接样本，未据此断定普攻也命中敌人。
- Godot 4.6.1 固定 60 Hz 自动回归：原版加新测试只失败一项，候选 123/123。检查了正常收招时长、朝向、早按过期及长按不重复出招。自动验证与实机分开记录。

## 2026-12-12：对话正文滚动区的键盘焦点提示

- 第一章织线学徒对话里，方向键可将焦点移到可滚动正文，但原版画面不显示此时的焦点。保留现有阅读、滚动、选项顺序与剧情，不改变打开对话时的初始光标。
- 正文获焦时，在其左边显示 3 像素金线，移开焦点即隐藏。不增加文字，不接收鼠标事件。测试增加可见、文本区不重叠、不截获指针和离焦隐藏的断言。
- 原生 Linux Godot 4.7.2 图形键盘，同一个真实初鸣苔灯存档，1280×720 原版与修复版的键盘焦点路径和问路、心愿结果一致；只有修复版正文获焦时出现左线。另在 960×600 与 #937 初始焦点候选组合复测，通过；该候选不包含在本 PR。
- 官方 Godot 4.6.1 本地 ui_world_integration 与 ui_redesign（98/98）通过。自动测试不计为实机覆盖。

## 2026-12-12：铜翼俯冲收招接触不再重复扣血（ISS-13 俯冲落点）

- 第一章环庭回廊 E03 实机复现：同一轮铜翼俯冲先命中，玩家被击退后继续靠近，36 个物理帧后刚进收招的身体碰撞又扣一格。两次伤害分别来自招式判定与普通身体接触，不是撒粉或下一轮攻击。
- 只在铜蛾当前这次俯冲已经结算、仍处于该招收招时沿用同一份命中记录。不更改朝向、动作、伤害数值或收招长度。尚未结算的首次接触、其他招式、下一轮与普通巡逻接触不受影响。
- 敌人动作回归增加上述边界对照。原版加回归时仅已结算的收招接触失败，修正后 979 项通过。相同存档与键盘路线复测：首次俯冲命中照常扣一格，收招时无受伤保护并连续重叠 31 个物理帧未再扣血，后续身体接触和新一轮俯冲仍能造成伤害。
- 补测俯冲未命中、在收招中首次扣血、脱离至双方保护结束再碰身的路径。首次有效扣血写入本轮序号，被拒绝的接触不消耗机会。

## 2026-12-12：钟骨升降笼西沿上行防卡死

- 原版 main `3902b1ac`：从真实初鸣苔灯存档正常来到下站，站在 x4238.411 按 F，由 y2031.925 升到 y1107.758 后卡在 `cave_dock_1` 下方；移动、冲刺和重按 F 均没有解卡。
- 只为第一章钟骨笼配置西侧上笼范围。人贴西沿时先提示「向右站到笼中心」，不启动危险的载人行程；上升时对偏西乘员提前探测上方障碍。保留空笼呼叫、中心乘坐、原有碰撞保护和钟髓密室能力门，不改地图几何。
- Linux Godot 4.7.2 图形键鼠复测：同源真实存档在 x4238.032 按 F 后停在 y2031.991 并显示提示；向右走到 x4297.479 再按 F，升到 y909.968，生命保持 6。原作者在 PR 正文补充了居中下行、上行中向西移动受阻、回中后继续上行及再次下行的实机记录。
- Godot 4.6.1 本地回归：lift_service 30/30、marrow_cell_entry 26/26、first_court_experience 486/486。自动回归不替代实机。
- 保留 x4259 的可用起步位置，补测左右阈值、途中向西移动时的提前停靠、回中恢复和居中下行。

## 2026-12-12：冠肋升降笼东侧上行净空

- 最新 main 实机：笼中央可从 y1496 到 y700 并下返。在东侧 x2196.51 乘笼，上行到 y1211.76 撞到冠肋踏板 `rib_r4` 下沿停住。最靠西实际可站的 x2057.03 能上到顶，不改西侧。
- 保留踏板 y1062 高度和 x2206–2370 上表面。最初的 22 像素单向部分窄于玩家，未通过站立净空检查；最终用 40 像素单向承托和 124 像素实心主体。未改升降笼行程、速度、乘员碰撞保护或敌人。
- Linux Godot 4.7.2 图形实机，同一个已正常取得的苔庭回声暗灯存档、普通键鼠：最终版从东侧 x2200.85 由 y1496 升到 y700，生命保持 6。两个宽度方案的实机录像分别留存。最终版地图几何、地图唯一性、审计测试、lift service 25/25 及 silent crown experience 429/429 均通过本地检查。未将自动测试视为实机覆盖。

## 2026-12-12：钟摆吊架给西侧乘员留出上行净空

- 旧版站在笼中心可往返。站在西侧 x6423.7 从下层上行，角色头顶碰到 `pw_floor` 下沿，升降笼在 y1961 附近停住并提示通道受阻。
- 保留上层踏板的顶面、高度和横向范围，只把临笼的 51 像素改成单向承托。未改升降笼速度、乘员碰撞保护、门或敌人。
- Linux Godot 4.7.2 实机，同一周目存档、普通键鼠：候选从 x6427.9 和 x6414.3 两个西侧点均能上到 y1840，生命未减少。上层可向西走离并走回笼中，正中能下到底部 y3780。另跑了 lift service 25/25 和 CH02 demo 回归。

## 2026-12-12：第三章中庭升降笼西侧避让

- 北京时间 03:21，基于 `3902b1acda6e1b71cdced9951e9f91f171112680`，用 Linux 图形 Godot 4.7.2、未修改的实机存档和正常键鼠复现。站正中上行正常。站西沿约 x3455 时，角色撞到书架底面卡在 y1730；在更靠内约 x3480 时，角色撞到上层落台底面卡在 y1511。后者左右移动、跳跃、再次按 F 仍无法脱离。
- 只把升降井西侧书架和其上方两块重叠落台的碰撞改为单向。保留位置、顶面落脚、地图资源、笼速和交互。实机用修版从约 x3455 和 x3476 两次上行，均到 y1400 并站在原顶面；第一趟满血。居中下行到 y2130，乘坐过程中未受伤；上层敌人造成的掉血和乘笼分开记录。
- 本地 `lift_service` 25/25、`salt_archive_experience` 185/185。原生游戏测试与回归分开记录；该轮未签收右沿起乘、第三章首领或全图其他路线。

### 北京时间 03:48 补验：东沿

- 同一最新 main 的普通键鼠实机，从底部定住 x3578（6 HP）再按 F，角色卡在反页廊实体底面 y1510.49。已提交的仅西沿修版亦可从 x3581 复现；左右、跳跃、再按 F 未脱困。初次未稳住而滑离笼沿的样本单独排除。
- 只将反页廊笼口正上方 x3580–3636 的 56 像素碰撞改为单向，保留廊面高度、原桥体美术、东侧实体碰撞、E07 与原交互。修版 x3583 从 y2130 升至 y1400，再原位返回 y2130，双程均站在笼底且满血。
- 最终数据复跑本地 `lift_service` 25/25、`salt_archive_experience` 185/185。不把用例与乘笼原生实测混算，也不代表第三章首领或全图已通过。

## 2026-12-12：盐白书库运书支线改为主动进入

- 北京时间 02:53，基于 `3902b1acda6e1b71cdced9951e9f91f171112680`。实机新旅程在第三章取得双线跃后，沿烛台夹层主路向东步行，原版自动进入旧军用运书廊，打断去中庭书塔的路线；Esc 能返回夹层。
- 仅把书库侧入口设为按交互键进入。保持黑曜侧返回、双线跃门槛、两端坐标和通路碰撞不变。补回归，要求朝通路方向走不启动转场、HUD 仍在，按交互键能进入。
- 云端 Linux 图形 Godot 4.7.2，正常键鼠与未修改的实机档：修版从夹层 x2326 直接步行越过入口至中庭 x2474，未进入支线；折返按 F 后实际步行穿过通道，正常抵达第五章，随后按 F 实际走回第三章。两端到达均为 6/6 生命，能力保留。未宣称其他路线、平台或首领通过。
- 本地 `world_passage_network` 354/354、六条通路往返通过，通路清单校验 0 错误。回归与实机分开记录。

## 2026-12-11：立管井升降笼井顶码头避让（第二章原生验收）

- 北京时间 23:20，基于 `3902b1acda6e1b71cdced9951e9f91f171112680`。在云端 Linux 图形 Godot 4.7.2，从未修改的实机存档用正常键鼠走渡槽、泵房、西井。原版在立管井升降笼右沿（约 x923.5）按 F，上行时撞到上码头底面，角色卡在 y1650.5；左右、跳跃和再按 F 均不能脱离。
- 只把第二章上码头 `cave_dock_1` 改为单向碰撞。保留平台位置、顶面落脚、升降笼速度及其他关卡。用同一存档跑到笼右沿重验（约 x910.1，角色碰撞盒仍与码头水平重叠）：上行到 y1540，保持 5 格血，走出笼、跳过检修口、按 F 点亮立管苔灯，回满 6 格。完全退出后重新进入，角色从立管苔灯旁恢复。纯攀壁路线不在此项放行。
- 本地回归：`lift_service` 25/25；`rain_foundry_experience` 366/366。两者和图形实机验收分别记录。

## 2026-12-11：背包方向键按物品在网格中的位置移动

- 原版物品区按下方向键会按清单顺序跳到同一行的下一件，与六列布局方向不符。物品区现在交给原生界面按四方向移动，右侧预览同步更新。保留 W/S 逐项浏览、旅记原有顺序、重绑背包键和物品详情。
- 同一未修改的铸雨渠存档、Linux 图形实机键鼠：从首格松脂碎片按下方向键，原版选中右邻绯线爆裂，修复版选中同列下一行的回声钩索；上键回首格。左右键、W/S 和详情展开收起仍可用。
- Godot 4.6.1 背包回归新增两条纵向与一条顺序浏览断言，修复版 1125 项通过；主线对照只失败两条新增纵向断言。
- 只为本次方向键事件抑制一次顺序轮询，避免在包外松键后遗留禁用状态。合入逻辑键与物理键不同或缺失时的预览检查，并补按住下键关包、松开后重开再按 S 和 W 的回归。

## 2026-12-11：第一章齿轮平台给实心主路留足净空

- 原版上层齿架的底边距连续地面仅 76 像素，比角色 84 像素的碰撞体矮。从东西两侧原生行走都被同一平台的侧壁挡下。
- 仅把西侧上层齿架抬高 28 像素，净空变为 104；保留实心地面、上层跳跃支路、敌人和道具位置。
- 真实殿前钟龛存档、正常键盘击败守卫后，两向贴地走完，保持 6 格血；另按原路跃上两块上层平台。第一章回归加角色全身净空断言：主线仅新增断言失败，候选 487 项通过。

## 2026-12-11：第一章根须库房补齐回程实心石阶

- 泄洪道通往根须库房的原路可下不可上：回程到达下层石阶后，和上岸落脚点相差 172 像素；首次旅程的普通跳跃在岸壁前够不到上沿。
- 加一块与井岸相接的实心矮阶，把回程拆成约 76 和 96 像素两跳，保留下降开口。王冠共鸣门、敌人、道具和技能不动。
- 同一实战存档对比（仅已解锁冲刺），Linux 原生键盘验证可下到库房底部、用单段跳原路满血返回泄洪道。Godot 4.6.1 实际渲染下的第一章路线验收新增对应往返断言。

## 2026-12-11：苔脉迷园幼虫不再贴边原地反复蓄扑

- 第一章迷园 E11 的蜷壳扑身从平台西沿朝外施放时，会反复完整蓄力，却在第一步被边缘截停。仅该布置使用至少 12 像素的可移动距离才开始扑击。保留可移动方向的扑击、近身抬头咬击、速度、判定、收招和伤害；教学 E01 不变。
- 从同一真实初鸣苔灯存档在 Linux 图形版对比。主线朝外至少三轮蓄扑，敌人横坐标未移动；候选贴西沿观察 461 个物理帧没有再次蓄扑。东侧仍出现两次有效扑击，保留实际位移、伤害，收招仍正常。这不解决其他敌人或普通碰身叠伤。
- Godot 4.6.1 与 4.7.2 敌招专项各 981 项通过，覆盖两侧零跑道限制、有效方向、近身咬击和教学敌例外。

## 2026-12-11：擦除执吏两式近身斩击同轮只扣一次

- 第三章盐陷池精英 E13 原生对比：主线的断页大刀、未改断契回斩的对照各出现一次挥刀中起手碰身、刀刃、收招碰身分别扣两格，玩家从满血直接倒地。两招改为每次挥刀共用一次受伤记录，保留原先的身体伤害、有效刀刃伤害、格挡属性及下一次出招；独立光束和其他敌招不变。
- 同一真实索道厅盐灯存档、Linux 键鼠实测：候选两招各只扣两格，玩家能越过执吏；之后的新挥刀和独立光束仍能命中。没有改伤害数值、碰撞体、动作时长或存档。此对比只覆盖第三章 E13 的相应近身情形。
- Godot 4.6.1 与 4.7.2 敌招专项各 993 项通过，覆盖首个有效碰撞、拒绝不占记录、下一招、新旧判定顺序及普通巡逻触碰仍有效。
- 对普通 E11 和精英 E13 的断页大刀补上真玩家格挡回归。格挡刀刃未造成伤害，保护结束后首次碰身仍可扣血。其余突进类招式的格挡结算不变。

## 2026-12-11：西环廊错开重叠的两块石阶

- 旧版西环中段两块台阶边缘齐平，重叠处头顶到右侧落脚面只剩 78 像素，角色高 84 像素。缩短上层石阶右端 50 像素，留出起跳开口；高度、左右路线、敌人位置和其他台阶不改。
- 同一实战钟龛存档、Linux 键鼠实机：旧版顶到上层再撞下一阶侧面；候选版连续落上西环前四阶，包括受影响段的上下邻接。未宣称整条西环或敌人全部通过。

## 2026-12-11：地图筛选与地图说明保持间距（UI-03）

- Godot 4.7.2 英文小窗下，地图筛选器曾被最长选项撑到地图说明按钮上。固定收合后的筛选控件宽度；菜单展开仍显示原有四项。
- 同一实战存档、Linux 960×600 实机复测：筛选箭头与地图说明分开，成功选择钟龛筛选，并独立打开地图说明。控件专项覆盖中文、英文与四种选择，4.7.2 旧版英文重叠、新版无重叠；4.6.1 两版均无重叠。
- 扩充英文小窗的既有地图检查，逐个核对筛选选择与地图说明按钮的边界。未更动地图内容、碰撞、标记规则、文案或存档。

## 2026-12-11：敌人旅记首屏先看应对（G-05）

- 先呈现应对思路，习性、观察信号和复盘问题保留在下方。已击败才显示、搜索与阅读状态不变；不改敌人招式或图鉴正文。
- Godot 4.7.2 Linux 键鼠、1280×720、同一实战存档对照：回声荆棘哨卫和微光异体中文版旧版需翻页，新版首屏可读；英文 Lumen Variant 首屏完整显示，复盘仍可翻页查看。
- 敌人笔记专项 647 项通过。沿用旧版内容指纹，重排不重置已读；真正改文案仍会重新标成未读。实机在旧版标记微光异体为已读，同一存档及阅读记录重开候选版后首屏提示可读，且「仅未读」正确排除该条。
- 行囊旅记标签、敌人分类角标和「仅未读」共用原文指纹；同一真实旧记录切换已读/未读，总角标与敌人角标分别在 75/35 和 76/36 间同步变化。

## 2026-12-11：普通荆棘哨卫一圈飞针不重复扣血

- 第四章裂纹穹顶门前，真实存档标准难度实机。原版 `3902b1ac` 的 E14 在第 2256、2285 帧被同一圈的向东、向西飞针各扣 1；第二枚并不是下一轮。另有单独的身体碰撞，不混算。
- 只为普通荆棘哨卫的 `thorn_ring` 开启已有单次受伤记录，六枚飞针、第一下伤害与击退、根墙及下一圈照旧。第六章回声变体的既有策略不变。
- 候选原生键盘复验第 1167 帧第一枚 3→2；第 1212–1223 帧同圈向西飞针与角色实际相交，受击冷却为 0，仍保持 2。专项新增断言原版 977/978、候选 978/978。

## 2026-12-11：百钥守门人同一趟飞钥不重复扣血

- `3902b1ac` 标准难度键盘实机，从正常取得的王座门前存档开战。同一轮四枚回旋钥在第 2643、2670 帧各扣 1；第二枚的回程逻辑虽已开始，命中时仍向外飞行（水平速度约 -105 px/s）。同一轮另一枚已实际向内折返，之后仍可格挡。
- 仅对百钥守门人的回旋钥阵给去程和回程分别共用一次受伤记录；飞钥真正反向才切到回程。保留四枚飞钥、转向、速度、单次伤害、斩回和下轮出招，不更改其他扇弹。
- 同存档候选实机中，去程和回程仍能各扣 1。专项回归中，原版两处失败集中在同趟叠伤；候选 981/981。战斗其余招式与三阶段不以此项作通过。

## 2026-12-11：钟舌试炼期间避免旧王钟舌打断交互（实机验收）

- 钟舌试炼开启后，被击退到西侧时，旧王钟舌和常明灯都在 F 的交互范围内。原来更近的旧王钟舌会抢到交互并打开对话，中断正在进行的战斗。
- 只在钟舌试炼进行中从候选里移除旧王钟舌。提示与真正执行的 F 共用同一选择；其他试炼、非战斗对话和常明灯规则不变。
- 用同一实际取得的第六章存档在图形窗口以键盘对照；试炼外仍能打开旧王钟舌的对话，试炼中同一位置不会弹对话，仍能使用常明灯。此记录不包含钟舌试炼首清。

## 2026-12-11：第四章西辐桥三号踏板留出落脚净空（实机验收）

- 在根库至西侧辐桥的上跳路线上，二号踏板右边缘至三号踏板左边缘原仅 30 px，窄于主角 34 px 的实体碰撞体。实机复现第二跳同时撞三号踏板底面和二号踏板侧壁，角色掉进下方夹角。
- 只把三号实心踏板向东移 30 px，开口由 30 px 增至 60 px。踏板高度、厚度、碰撞属性、敌人、伤害、奖励与存档规则均不改。
- 同一正常取得的根库存档用键盘实机复跑。修订后从根库依次落在 A、B、C 和西侧石台；反向从石台回到 C、B、A 和根库地面，返程此段生命保持 5。西侧残迹与根库到树心钟龛的后续路段不属于本条验收。

## 2026-12-11：成就列表简化为名称和当前目标

- 标题与设置共用同一种成就列表：圆点区分已解锁状态，详情只显示选中项，目标文字自动换行。
- 未解锁项可用键盘或鼠标查看解锁条件，不依赖悬停提示；未改动成就判定和保存。

## 2026-12-11：返回标题后不再恢复旧成就提示

- 成功从暂停菜单返回标题时清除当前游玩的临时成就提示。成就记录、标题成就列表与普通继续旅途不受影响。
- 补充标题合同：保存失败保留提示，成功返回时移除提示。
- 为通知增加展示序号，区分旧横幅与本次保存新解锁的成就。新提示交给标题页显示并随该页清理。覆盖新建通知、复用旧通知和失败保存。
- 标题独立合同显式复制成就通知脚本，检出清单同步覆盖夹具依赖。修改通知或暂停菜单时也会触发该合同。

## 2026-12-10：工匠强化清单恢复滚动（U02 构筑界面）

- 第一章织线学徒的强化页包含 29 项，原版打开后滚动条消失，鼠标只能看到前五项。列表重新生成后延后更新滚动区尺寸，不改配方、价格、校习资格或存档。
- 用真实练习档买下「绯线穿刺·远刺」并冷读档；修复后同档用滚轮翻到该项，确认显示为当前方向。
- 技能分支专项覆盖滚动范围与屏外配方，旧实现新增两项失败。

## 2026-12-10：钟舌试炼落钟「钟浪斜射」同轮伤害

- Linux / Godot 4.7.2 图形版，用同一个实得冠下存档与普通键盘进入钟舌试炼。基线 `3902b1ac` 站定时，同次三发斜射的一枚弹先打到 5→3，击退后同轮另一枚又打到 3→1。两个飞弹分别消失，且两次伤害均来自飞弹，而非幼体碰撞。
- 只为落钟的钟浪斜射启用已有的同轮有效伤害记录；保留三发弹道、首次伤害、格挡及下一轮。相同风向、站位与初始飞弹速度后，候选第一发仍 5→3，第二颗到达同一位置但不再结算飞弹伤害。随后另一敌人的身体碰撞仍造成 3→1。没有把该次尝试记成试炼首清。
- 专项敌招断言：原版 978/979（预期同轮后续弹失败），候选 979/979。覆盖三发、不同弹道、格挡属性、拒绝接触不消耗首击、同轮去重及下一轮独立伤害。普通落钟也使用该招，当前实机只覆盖试炼落钟。

## 2026-12-10：英文危险字幕设置改用简短标签

- 把容易被理解为播放次数的提示改为「Maximum lines (1–3)」，并统一使用「danger captions」表述。
- 用真实第二章存档在 960×600 英文界面验证设置文案。仅改两条译文，不改显示条数、优先级或敌人前摇反馈。
- 英文条数标签保留 1–3 的范围及不可格挡与首领攻击优先的说明，维持单行布局。

## 2026-12-10：藤蔓爬虫的同轮根刺不再连扣

- 保留藤蔓爬虫三段根刺的位置、间隔、预警、击退和首段伤害，同一轮三个落点共用一次有效伤害记录；藤口咬、其他敌人的根刺及下一轮施法不变。
- 在第四章树冠西道的 E09 实机对照同一轮落点，确认一次击退不会被同轮后续落点接力扣血。战斗连续性回归检查左右三段预警和独立施法。

## 2026-12-10：旅记分类完整显示并收紧搜索栏

- 英文行囊的材料、要物和旅记标签按实际文字长度留宽；旅记二级分类按标题分配空间，把未读数移到悬停提示，主标签及结果行仍能看到未读统计。
- 缩短搜索提示和英文筛选开关，避免搜索工具越过左栏；保留跨记录检索、页内查找与原有键盘操作。
- 同一实得终章存档在 Linux Godot 图形版对照；小窗原版截字，候选完整显示分类和搜索提示。新增中英文页签宽度、左栏边界与计数可读性回归。

## 2026-12-10：黑曜旧道精英战车灰钉同轮只伤一次（第五章 E02）

- 黑曜旧道精英战车 E02 的灰钉，同轮三片仍各自预警并保留碰撞；首次命中保持两格伤害和击退，被推入同轮相邻灰钉不再重复扣血。新一轮仍可命中。保留起手、间距和不可格挡，不改两种冲锋，也不改镜池前普通战车 E13。
- 基于最新主线 `3902b1ac`。同一正常获得的下段营地存档，Godot 4.7.2 Linux 图形版实测：主线被同一轮灰钉从 6 格扣到 2 格，两次命中间隔 29 个物理帧。候选在相邻站位保留首击两格与击退，落进同轮相邻灰钉后未再扣血，之后独立的冲锋仍扣两格。
- Godot 4.6.1 敌人动作专项通过 983 项；新增旧道灰钉检查覆盖三片、两格伤害、不可格挡、遭拒接触、同轮去重和下一轮独立命中。

## 2026-12-09：根须影管只提示一次通行条件

- 在温室根库实机按 F，旧提示连续两次说需要灯影相位。保留通行条件，补一句前往黑曜营地的建议；不改门槛、出口或地图。
- 生成源、运行配置与英文提示对齐。验收中文实机提示与英文短句，保持领取能力及通路判定原样。

## 2026-12-09：U01/U06 对话框几何回归不再逐帧绘制

- 只调整 `dialog_viewport_fit` 在软件 OpenGL 模式下的测试启动参数。保留真实 X11/GL 后端和现有 180 秒预算，关闭逐帧自动绘制；实际检查的是字体尺寸、Control 边界和对话框按钮，没有读取像素。
- 不改游戏代码、字体或任何断言。仍执行 1280×720 两档阅读字号和 960×600 英文界面的完整检查，实际像素与实机试玩链路不变。

## 2026-12-09：旅记翻页键处理逻辑按键

- Linux 实机收到的 PageDown 和 End 逻辑键正确，但系统提供的物理键值指向其它按键，原处理丢掉了这两次翻页。
- 旅记翻页优先认逻辑翻页键，保留物理键和手柄路径；补回归验证两种不一致的按键事件。

## 2026-12-09：结局查看完整许可后返回致谢

- 结局致谢打开完整许可后，关闭阅读器回到原来的致谢画面，保留滚动位置和键盘焦点，不落入设置页。
- 打开路径限于结局致谢；标题、设置直接打开来源的返回方式和结局记录不变。新增结局回归覆盖。

## 2026-12-09：东藤壁升降笼边缘净空

- 第四章东藤壁的短踏台向西平移 38 像素，高度、宽度和连接顺序不变。踏台改为从下方可穿过、从上方可落脚，防止平移后挡住第九段藤台的普通跳跃。玩家贴升降笼左沿时不再与踏台重叠；真实障碍仍会截停升降笼。
- 洞道回归覆盖笼底左右边缘上、下行，保留已有的居中乘坐与洞道通行检查。
- 温室回归从第九段藤台原起跳点出发，普通跳跃落在第十段藤台，再跳到上层踏实处；落点从实际关卡配置读取。

## 2026-12-09：荆针守卫的一道根墙只结算一次有效伤害（第四巡礼域实机）

- 温室顶穹门口的 E14 一道根墙放出三段。最新主线实机中，首段把未输入方向的玩家依次击退进另外两段，生命同轮从 4 掉到 1；之后一轮独立飞针才造成死亡。
- 根墙封路沿用现有的同轮一次受伤机制。保留三段、位置、分段预警、伤害、首击击退、不可格挡和下一次释放的伤害；不改独立的荆针轮射，也不改其他物种招式。
- 云端原生实机候选仍能被首段击退，三段时间和位置不变，整轮只从 6 掉到 5；飞针仍能伤人。敌招回归 980 项通过，去掉这一行的负对照仅在同轮重复受伤检查失败。
- 与飞针同轮限伤合用时，改验根墙、飞针可以各自首次扣血，同一圈的其他飞针不能再扣。

## 2026-12-09：拆分下层跨章步行回归，保留全部双向覆盖（实机验收配套）

- 下层三条通路原在同一进程执行，镜池封门候选的两处 GitHub 检查都曾卡在 180 秒。本机用与 CI 同版的 Godot 4.6.1 对照，原主线和候选在诊断窗口内都走完六次穿越，分别耗时 208 秒与 199 秒。
- 在原有合同和默认回归分别运行两个任务：苔钟庭↔铸雨渠、铸雨渠↔盐白书库合计四次；盐白书库↔黑曜巡礼道另跑两次。共用原断言和真实软件 GL，固定 60 Hz，各任务沿用 180 秒默认上限，不修改玩法、存档或跨章加载。
- 增加守门测试，确保新任务不会漏挂、任何一向没走完都不算通过。原有默认套件保留原顺序。

## 2026-12-09：钟龛安坐合同隔离原生体术节点（R9-3 回归修复）

- 玩家初始化现会挂载正式的体术节点。旧合同再加同名替身时，仪式仍找到正式节点；移除替身后又不是真正的无体术场景，导致两条断言在主线和镜池封门候选上同样失败。
- 保留主线的真实体术联动、移动取消、无节点安坐与跳跃取消断言。无节点测试结束后重新创建体术节点，并检查父节点、场景树归属和缓存。水面合同同时核对动作倒影的取帧与回退。
- 在主线用实机键盘于第一章初鸣钟龛和第四章下环钟龛复测：按 F 恢复生命并坐下，镜头平滑推进，移动后恢复原倍率；第四章在镜池封门候选上同样通过。

## 2026-12-09：同章传送预检不再绘制遮罩后的旧场景

- 第六章王冠共鸣工房进出时，画面已被不透明加载页盖住，原区域仍持续绘制，低帧率下拉长了分帧预检。
- 仅同一区域路径的前台预检临时隐藏原区域画面，预检结束前恢复原可见状态；不跳过校验，也不更改输入冻结、传送位置、存档提交或跨区加载。
- Godot 4.7.2 Linux，1280×720 软件渲染，使用同一份实机存档和正常键盘输入：主线进、回、再进分别约 15.75、16.29、14.73 秒；候选约 6.09、5.32、5.70 秒。取消预检后留在原地，存档字节不变，恢复后可正常传送。

## 2026-12-09：镜池战斗期间封住右侧落差

- 第五章镜池新娘开战后，镜头和左门都锁在上层，但角色在右缘挨打或继续移动仍能掉到下层。实机复现角色离开镜头、Boss 血条和左门继续存在；二段跳能回场，但回场时仍可能挨打。
- 仅在镜池战斗期间给右侧落差加实体封门，死亡或战斗结束时随左门解除。右边仍能承受原有攻击和扣血，不更改 Boss 招式、伤害、普通地形或战后的缆降路线。
- Godot 4.7.2 Linux 键盘同存档对照：主线可从右缘掉到下层；候选的实际碰撞在落差前拦住跳跃、走路及命中击退，角色留在镜头里。第五章体验回归 214 项通过，覆盖重复开战、解封和死亡重试。
- 右门引用与左门同属当前区域，驻留区域切换时一起保存、恢复和清空，避免把上一场战斗的门留给下一张地图。

## 2026-12-09：键盘打开对话先选中继续交谈（对话 UI）

- 新开对话时焦点落在第一项正文操作，同一角色切换台词保留当前选项。原有返回、路线、心愿、读档续读、文字和音频规则保持不变。
- Godot 4.7.2 Linux 960×600，用同一真实树心存档找断弦歌者。主线按 F 后焦点落在右上返回，按方向键 → 不进选项，回车关闭对话；候选先选继续交谈，按方向键 → 选中问路，回车显示路线，Esc 仍可正常退出。
- UI 改版专项新增首次对话焦点和同一角色刷新保留焦点两项，台账格式自测通过。

## 2026-12-09：首领入场名帖不再叠放通用标题（演出与 HUD）

- 实际播放水墨名帖的首领只展示这一张入场名帖，隐藏通用入场标题且淡出后不补播。保留血条、乐章、封门提示和原有水墨演出；未播放水墨演出时仍用通用标题。
- Godot 4.7.2，Linux 1280×720，同一真实镜池存档正常入场：主线同时显示中部通用标题和水墨名帖，候选删去中部重复标题，仍显示封门和血条；名帖消退后无补播。未更改战斗、剧情和其他章节演出。
- UI 世界集成专项覆盖仅通用标题、名帖优先、保留血条及淡出不补播。

## 2026-12-09：镜池前巡礼战车灰钉不再把玩家二次击伤（第五章 E13）

- 仅镜池前普通巡礼战车 E13 的灰钉阵启用同轮一次伤害：首次命中和击退保留，被击入同轮另一片灰钉不再扣血。保留三片预警、间距、持续时间、不可格挡和后续轮次伤害；不改冲锋，也不改黑曜旧道精英战车 E02。
- 基于最新 `main` `3902b1ac`，Godot 4.7.2 Linux 图形版从同一原生镜池前暖灯存档入场。主线两次站定被同轮灰钉扣两格，间隔约 29 个物理帧；候选站定吃首击后仍被推入相邻灰钉，伤害无敌结束后不再扣血，下一轮仍可命中。两侧落点略有差异，按同轮接触记录区分。
- 敌人动作专项 981/981，新增检查覆盖预警、不可格挡、被拒绝的接触不消耗伤害名额、同轮相邻灰钉不重复扣血及下一轮伤害独立。
- 保留普通荆棘哨卫的环射回归与 E13 灰钉回归，分别检查同轮、拒伤和下一次释放。

## 2026-12-09：水面倒影跟随主角实际动作与朝向

- 优先取当前正在绘制的动作帧。冲刺和急停不再倒映已经隐藏的旧跑步帧，急停也保留该动作自己的朝向。
- 普通动作继续取原有帧；缺失动画时才使用剪影和身体朝向。水面范围、亮度、交互和碰撞不变。
- 镜池原房实测切换，并对照当帧仅更换倒影时的像素差。

## 2026-12-09：预生成角色动作帧，减少第一次冲刺和斜劈的停顿

- 全部 12 个新增动作使用预生成帧；公共帧跨纹章复用，纹章特有的终结和亮相分别保留三套配色。
- 只在某个动作首次使用时加载它，避免按键后现场描画整段。保留动画节拍、锚点和玩法判定。资源异常时退到普通角色绘制，不隐藏角色。
- 用独立游戏包逐像素核对 76 帧、16 份资源、动作计时和复用。
- 预生成资源目录和两个生成、校验脚本纳入已有体术合同。每次相关变更都对照离线绘制函数检查 16 份资源的 76 帧。

## 2026-12-09：水面波纹跟随可见水池，静止模式不留亮圈

- 镜池和泵渠的水面由区域节点管理。装饰计时按各块水池的实际范围判断，不再因管理节点远离镜头就停住可见波纹。
- 关闭装饰动态时清除原有涟漪，也不再生成跳跃和落地的装饰涟漪；重新开启后恢复。角色倒影、交互和碰撞保留。
- 水面回归覆盖可见水池与镜外原点、开启和关闭、两层着色器、跳跃及站定时的倒影。

## 2026-12-09：黑曜旧道战车只为够得到的冲锋蓄力

- 黑曜旧道精英战车 E02 的西侧移动区受低栈桥限制。出招前用目标所在一侧、实际移动边界和原有攻击宽度判断能否够到，避免把一次完整的预警用在打不到人的空冲上。
- 弹性保留近身贴边命中和可触及的普通冲锋；已承诺的攻击、伤害、格挡规则与收招都不变。该选择只影响旧道 E02，不改变其他战车与地形。
- 复验覆盖西侧能否命中的相邻站位，以及东侧旧朝向不应妨碍向目标冲锋。

## 2026-12-09：根库猎手贴身退步时保持朝向

- 第四章根库 E12 在窄台阶下方接近时，旧版在一次不足 1 像素的退步中突然背身又转回来。仅此处的猎手在战斗拉开间距时继续看向玩家；巡逻、归位、扑刺锁向、落地后转向、位移和命中不变。
- Godot 4.7.2 Linux 原房实机对照保留同样的退步、起手、右扑与贴身伤害，消除短暂反向；西侧实机左扑与归位正常。动作衔接 122、攻击位移 959、搜寻朝向 633 项通过。

## 2026-12-09：花粉乐手同轮扇弹不再连扣两格

- 断弦辐桥 E13 实机从两侧复现：四发弦音花粉先击退玩家，随后同一轮里的后续弹再次扣血。该招沿用现有的一轮一次有效伤害机制；保留四发、散射、速度、方向、减速、警告和格挡，不改变独立的错位花粉圈。
- 云端 Linux Godot 图形版候选实测：首发仍扣一格并击退，同批余弹存在时没有再扣血；之后另一轮扇弹仍能命中。这次不把其他乐手位置或花粉圈算作通过。
- 敌招专项 965 项通过，新增覆盖四发和格挡属性、未造成伤害的接触不消耗本轮伤害额度、同轮不重复、下一轮仍有效。

## 2026-12-09：断弦温室：树心根笼猎手近身会先预警再出招

- 树心 E11 夹在暖灯与断弦歌者的护区之间，实际移动区只有 32 像素，小于长扑刺所需的 40 像素。该点位改用原地根爪横扫：约半秒预警，1.20 秒收招。贴身不再直接扣血，已预警的横扫仍真实结算伤害。
- 保留投网的远距离条件、1.10 秒收招、已发出投网的正常结算，以及原有护区和开场冷却。根库 E12 与其他根笼猎手的原扑刺不变。
- 温室回归覆盖树心原房内的步行接近、提示、实际命中和完整收招；保留原有房间、休息点及物种扑刺回归。

## 2026-12-08：手柄 B 恢复暂停不再误冲刺或取消治疗

- 区分关闭暂停的那次输入和恢复后的下一次独立按键。保留原本的治疗耗费、取消规则、单按冲刺和暂停组合键。
- Godot 4.6.1 普通治疗对照：旧版 B 恢复首个物理帧打断已扣费的治疗，Esc 正常。新版 B 恢复后治疗继续；再次主动冲刺仍可取消。先前没有治疗时，B 恢复也不会再启动冲刺。
- 原输入缓冲合同加入真实 Player、暂停菜单与事件队列回归。
- 补验自定义键位：先移开行囊的 Start，再将治疗绑到 Start。用 Start 退出暂停只恢复旅途，不启动治疗、不预扣绯线；松开后主动再按 Start，治疗仍正常触发。沿用同一事件判定，不延迟正常输入。
- 同一帧若另有独立键盘治疗输入，仍只支付一次正常治疗费用。

## 2026-12-08：雨铸工坊碎钱不足提示实机复核（实机验收 #920）

同一真档余额 41 时，配方所需货币是碎钱，旧界面误写松脂碎片。统一缺钱提示并保留英文文案；原生界面对照通过，制造专项回归 100/100。

## 2026-12-08：温室藤壁升降笼净空复验（实机验收 #912）

只收窄升降笼横向碰撞到 x5638–5674。原生键鼠验证乘笼上下、东侧 x5698 通行和两处上层跳转；不改关卡其他升降装置。

## 2026-12-08：战具满携带量补给提示实机复核（实机验收 #921）

已有 3/3 碎片时，未解锁的其他工具不应引出余额不足文案。真档使用一枚后购买一枚，余额 21→17、苔壳 3→2、携带量 2/3→3/3；冷读保留。

## 2026-12-08：花粉池同一次施放重复伤害复验（实机验收 #913）

踏入第一次花粉池伤害与击退保留；硬直结束时再进入同一次施放的另一处不重复扣血或击退。原生对照和组合回归 965/965；不改变不同施放之间的独立伤害。

## 2026-12-08：旧补给索廊入口提示实机复核（实机验收 #927）

同一主线存档通过原生键鼠走通双向索廊；中途折返不解锁，到达对岸才开闩。地图目录两端改为「靠近入口后互动」，保留步行入口的原提示。目录回归 76/76；未改跑图、碰撞、奖励或存档规则。

## 2026-12-08：黑曜古道制图师的纸页落在公开步道

- 只给黑曜古道制图师新增六个地面路引。纸页沿既有基道、旗台、峡谷门铺向卖家，标记朝下一个可走的落脚点；另五位卖家保持原策略。
- 不改地形、购买价格、吟唱范围、地图权限或暗道显隐。买下底图后原有的纸页与吟唱仍收起。
- 640×360 和 960×540 安静度检查：主音量关闭、低动效下，三个实际落脚点对照都有前方纸页。50 枚购买和重启复验通过；暗墙与制图合同 91 项通过。

## 2026-12-08：暗墙只响应实际飞针命中

- 三连飞针沿真实飞行路径检测暗墙，不再用武器节点与暗墙的扩大邻域计击。飞针在墙内出发时要飞向并穿过裂缝；背射、擦边未到、被实体墙拦住或提前耗尽穿透均不计。每枚针在同一堵墙只计一次；不重新定义三枚真实命中如何累计。
- CH01 顶阁原房用普通战具输入复验背射不会碎墙或污染存档，正射仍可击中；三次挥砍仍按三段开裂并在重启后保留。制图师纸页和其他攻击通道不变。
- 暗墙和制图 97 项、投射物命中 30 项通过；实体遮挡和穿透终止纳入原专项合同。

## 2026-12-08：铸雨渠水蛭退回本岸观察位

- 仅 E01 采用渠边观察位。侦测到越过本岸末端的玩家后，水蛭使用原来的地面运动退回观察位，再面朝对岸；有短时追踪记忆时，对岸原地跳跃不会把它拉回岸边。玩家踏回本岸时恢复原先索敌；未改攻击、招式时间、地形或巡逻边界。
- Godot 4.6.1 Linux 原房对照：旧版对岸停在 x1100，新版 79 个物理帧后停在 x1025。对岸原地跳跃无空招、无转向往返；常规跳回本岸后重新出招。近身吸血咬与同种 E10 的命中和伤害保持原样。
- 领地与观察位 33 项通过，并接入铸雨渠专项合同；另四套战斗回归（AI、攻击位移、连续性、搜寻朝向）通过。

## 2026-12-08：平滑王冠圣塔两层之间的镜头交接（#728）

- 齿轮回廊和下层正厅交接时，镜头边界相差 680 游戏像素，实测第一帧跳 85。只给这一对相邻镜头区加垂直边界速率上限；进房前不扩大视野，其他镜头区、落脚平台和首领封门都不改。
- 连续实测落下、原地跳回、再落下，并用相邻平台做反例。新增回归覆盖区域切换、边界步进、可落脚与不掉血。不以跳转到静态测试点取代连续过缝。

## 2026-12-08：回声荆棘哨卫同一圈飞针只造成一次受击

- 第六章西环实机，从正常取得的下环灯存档进入黑曜回声室。原版 `007ecc43` 的 E12 同批 10 枚飞针把玩家击退进同一轮的另一枚；29 个物理帧内，生命先 3→2，再 2→1。后来的独立落阵和副统攻击不是这两次飞针。
- 只给 `echo_thorn_double` 同批飞针使用已有的单次受伤记录。保留 10 枚的飞行、第一下伤害与击退、下一轮攻击和别的招式。
- 最新 `9f016b3e` 候选图形键盘实机：第 2 轮 n5239 放出，n5243 第一枚照常扣 1 并击退；n5310 同批另一枚从角色中心 12.36 px 处穿过，已超过受击冷却，生命仍为 2。之后的死亡由另一个敌招造成。新 main 原版实机已核对首发与十枚；旧版两次扣血及新候选同批第二枚实际穿过为两条独立实机记录。相同专项基线 926/927（第二枚可再扣），候选 927/927。

## 2026-12-08：修正回声荆棘哨卫的荆针旅记提示（第六章实机验收）

- 最新 `007ecc43` 实机，从正常取得的下环灯存档翻过西环廊到营地，从东面接近 E12。该哨卫的荆针在一次施法的同一帧发出一圈共 10 枚；同帧近身脉冲不是第二圈飞针。随后观测到的落阵和长枪脉冲属于 E08 副统，不是同一施法的后续环。
- 旅记不再让玩家等不存在的第二圈，改为躲荆针、走根刺空隙，复盘和英文同步。不改攻击、判定、伤害、动画或地图。微光异体另由 #908 处理。

## 2026-12-08：修正微光异体环弹的旅记提示（第六章实机验收）

- 用未修改的下环灯存档在图形版本 `007ecc43` 跑到回环西廊，实际触发 E13 的光核环弹。完整的一次出手放出 7 枚，实机没有斩回；该招的 `blockable=false` 也让弹体明确跳过刀反分支。
- 使用另一个正常取得、已经解锁敌人条目的王座前廊存档打开旅记，旧条目明写“弹体可斩回”。将习性、应对说明和复盘改为躲环弹并离开聚光预警，补上英文对应。候选在游戏里重开同一个条目确认显示，未更改碰撞、伤害、出招或反射规则。
- 回声荆棘哨卫是另一个待实机复核的条目，本次不改。

## 2026-12-08：百钥守门人飞钥回程不再原地拖行（第六章实机回归）

- 基线 `007ecc43`，真实王座门前存档、图形实机普通键盘。四枚飞钥出手速度 225 px/s；多轮的未反弹飞钥调头后降到 3–6 px/s，有飞钥在回程拖行超过 100 个物理步。去程与回程各自的命中不当成同一个方向重复扣血。
- 只让百钥守门人这套未被反弹的飞钥用发射速度作为加速回程目标，并在回到施放者身边时收回。保留原去程、开始转向的时点、弹数和伤害；其他飞弹和被反弹的分支不改。
- 候选同一真实存档图形实机复测：原样飞出四枚；首轮留场的三枚回程都恢复到 225 px/s，在发射后约 1.76–1.81 秒抵达施放者身边并收回。敌招回归基线 901/904，候选 904/904；新增测试覆盖调头后速度、回程位移与回收。本首领三阶段尚未打完。

## 2026-12-08：审灯兵三刃同轮连扣修复（第五章上山实机回归）

- 基线 `007ecc43` 的第五章 E09，用真实营地灯影沿上山路靠近。三枚飞弹同一次发射，第一枚 6→5，34 个物理步后同轮另一枚 5→4。
- 只让「审灯三刃」同轮的飞弹共享一次实际伤害。保留三枚的弹道、首击、下一轮飞弹及独立的「侧移弯刃」。美术委托生成只排除新增的结算字段，产出不变。
- 候选图形实机：用真实镜池前灯从塔东侧折返，另一方向的同招发出三枚，首击 4→3；保护结束后，另外两枚都穿过命中范围（最近 26.34／31.75 px），未再次扣血或击退。独立侧移飞弹仍可命中。本轮没有完成第五章首领或全路线验收。
- 同一敌招回归基线 906/907（预期：同轮第二次扣血），候选 907/907；美术简报检查通过，40 个物种、90 个招式。

## 2026-12-08：黑钟轮滚撞不再穿过巡礼营地石台（R8 第五章实机回归）

- 基线 `007ecc43`，从真实营地灯影存档用普通键盘跨向东台。E07 黑钟轮开滚时，横向仅走 5 px，却在一个物理步从 y1838 直接跳到 y2032；此处横向仍在 y1878 的实心平台范围上。滚撞之后它留在下层。
- 只给这只黑钟轮的「黑钟滚撞」保留碰撞移动已得到的高度。它的活动范围全在平平台上；不能再用不含独立平台的地貌高度表把它强制吸附到下层。不改攻击时序、伤害、击退、双向钟涟或其他单位。
- 同一真实存档图形实机复测：钟轮从 x948.6 滚到 x900，全程保持 y1838，原地收招；玩家被滚撞照常扣 1 并被向左击退。原版双向物理回归 902/904，修复后 904/904；这是滚撞高度回归，不是营地出口或完整第五章验收。

## 2026-12-08：镜池新娘镜像侧刺同轮连扣修复（R7-5 实机回归）

- 基线 `007ecc43`。用真实取得的镜池前灯存档（未修改）在 Linux Godot 4.7.2 图形窗口实机复现：门内靠西时，同次侧刺先由闪移落地碰撞扣血（6→5），隔 29 个物理步又被同招飞弹扣血（5→4），第二次击退反向。
- 同轮镜像侧刺共用一次伤害记录，覆盖落地碰撞、飞弹与二阶段起点残像。保留闪移、飞弹与残像、伤害值、各自提示及其他招式；新的独立侧刺不沿用旧轮记录。
- 候选实机：落地扣 1，受击保护结束后飞弹仍经过命中范围，但不再扣血或击退；接下来的独立侧刺仅由飞弹命中，正常扣 1。另验门锁挡住地面和空中返回，死亡后解除。完整二阶段实战尚未验收。
- 同一回归合同基线 62/68，候选 68/68；另通过 Boss 行为 1186/1186、Boss 身份 338/338、敌招动作 899/899，以及图形闪移插值 53/53。

## 2026-12-08：雨香落弹同轮单次伤害（实机验收 第二章）

- 在最新 main 用未改的实得渡槽灯存档走到 E05。一次四弹的同一轮有两颗分开命中，4→3→2，第二次击退方向还翻转；两份伤害都来自落弹，不是香灰落圈。
- 只为雨香落弹启用同轮伤害收据。四枚弹道、重力、首击伤害与 0.55 秒减速保留；独立香灰落圈照常可命中，后续落弹轮次仍可各扣一次。
- 候选版实机首击 5→4 后保留减速。受击保护结束，另一弹接近玩家中心约 6.7 px，经过后仍 4 血；落圈单独实机命中。
- 动作回归覆盖四弹、首击减速、同轮不再伤害或重置减速、后续落弹及独立落圈。美术清单排除纯运行时字段，现有清单未变。

## 2026-12-08：无声号手散弹同轮单次扣血（实机验收 第五章）

- 在 main `007ecc434bd59229ee27efaee9583a2b194127ce` 用同一实得营地存档进入第五章 E03。站定时无声号阵同轮两颗弹分别扣血，3→2→1；首次击退后撞入第二颗。
- 仅无声号阵启用同轮有效伤害收据，保留五弹散射、首次命中与下一轮攻击。号口震波仍发出东西各一波，不使用散弹收据。
- 候选实机：同轮 2→1，受击保护归零后同轮另一颗仍进入碰撞距离但未再扣；之后号口震波与不同轮散弹各自正常命中。
- 动作回归覆盖五弹发射、无效接触、同轮后续弹、独立下一轮以及未改变的双向震波。其它号手点位未逐个实机验证。

## 2026-12-08：蜡蜂双针同轮单次扣血（实机验收 第四章）

- 最新 main `007ecc434bd59229ee27efaee9583a2b194127ce`，用同一个实得蜂蜡存档在 Godot 4.7.2 图形版走到东藤壁 E06。站定不按方向键，一轮两根针在不同帧命中，5→4→3；首击击退后撞入另一根。
- 只给蜡蜂「双针连射」启用同轮伤害收据；两针动画、散射、首次真实伤害及下一轮独立命中保留，不改俯冲或其他敌招。
- 候选在同一平台实机：一轮首次扣血 6→5；受击保护结束后，另一针仍在玩家命中范围内但不再扣血。其他放置点未逐个实测。
- 回归覆盖两根不同弹道、无效接触不抢占收据、同轮不再扣及下一轮可以扣血。基线新增断言按预期失败一项。

## 2026-12-08：铜根主教单轮藤种只扣一次血（R7-4 实机回归）

- 第四章实得穹顶存档，Linux / Godot 4.7.2 图形版、普通键盘。原版一轮同时发射五颗藤种；玩家未按方向键时，第一颗命中后的击退接着吃到同轮另外两颗，4→3→2→1。移动组同样出现三次独立命中。五颗弹体各有自己的实例，不是同一颗重复结算。
- 仅为铜根主教「藤种布道」启用一次释放共享一次有效扣血。五颗弹体、扇形轨迹、伤害值、首个有效命中和下一轮独立伤害不变；无效接触不消耗本轮扣血。
- 实机静止组在候选版两轮均只扣一点；移动组首颗仍命中，验证中未再出现同轮连扣。首领战身份回归新增延后兄弟弹、下一轮、轨迹和无效接触断言，原版 345 项中 2 项按预期失败，候选 345 项通过。
- 这是单招修复。第四章二阶段母根已实机见到并成功造成伤害；母根初升和通关仍未验，不能视为整场或全游戏通过。

## 2026-12-07：易碎速递只在钟路成功抵达时结算碎瓶（#728 动态心愿）

- 碎裂状态随实际跨区钟路的成功抵达和目的地存档一起发布。确认前、取消、报价变更或原地存档失败时不提前消耗信物；无伤徒步和原有受伤碎裂保持不变。
- 保留原碎钱、赏金、巡礼印和取消预检规则。契约与钟路 UI 的打包版对照覆盖起运、跨区确认、到站、取消和冷启动。

## 2026-12-07：苔钟守母与百钥守门人的封门锚到入口地面（#728 Boss 体验）

- 两个原房的封门碰撞原先选中了同横坐标的上层平台，开战提示有了，实际可以向左跳出或被击退出战斗区。为原房分别指定入口封门矩形，保留门的横坐标、高度、宽度和原有开战、胜利与重开流程。
- 在原阵容测试中对真实生成的封门做横向碰撞查询，并保留镜池新娘正常生成的未改动封门作对照。不改铸雨渠的独立修复、Boss 招式、血量、掉落或百钥守门人的末段缩场。

## 2026-12-07：自定义攻击特效不再中断 HUD 遮挡计算（#728 U03）

- 合并后的战斗分支已兼容缺失类型；HUD 仅用有效字符串判断光束，其他特效继续按半径算遮挡，避免数字等误填类型在比较时抛异常。
- 在原 HUD 验证场景覆盖仅通过组注册的特效、数字类型和标准光束。被遮住的工具卡淡出并正常恢复，其余组和光束覆盖全长不变。

## 2026-12-07：百钥守门人乐章与实际相位同步（#728 Boss 体验）

- 最终 Boss 的 HUD 标题和音乐轮询读取同一实际相位，血条刻度使用战斗配置中的 0.66/0.33。保留音乐进场段和原有淡入淡出，不改招式、血量、缩场或奖励规则。
- 验收覆盖 125、83、82、42、41 HP。在原房从 84 用普通攻击打到 83 时仍是第一阶段，不提前亮起第二乐章或切换到第二首。实际跨到 82/41 后才切换对应乐章。

## 2026-12-07：铸雨渠首领封门落回锻炉地面（R7-3 C02）

- 原逻辑在门洞的同一横坐标取到远处上层的地面，封门碰撞体中心在 y=1282，和首领战地面 y=3820 不在一层。开战后玩家可以在尚未受击时直接往左走出竞技场。
- 仅为铸雨渠主线首领指定现有的 `lock_rect` 配置；保留 x、宽度、高度和开关门流程，不改变首领动作、伤害、地形或其他关卡。
- 同一实得锻炉档、Linux Godot 图形模式、开战后相同左移按键：原版无伤越过到 x≈5167，候选在门内 x≈5271 停住；随后受击也未穿过门。CH02 回归增加开战后的真实碰撞体覆盖门洞检查。

## 2026-12-07：终结推镜不再被顿帧切换提前清空（#728 战斗反馈）

- Godot 在物理前采样时间比例；终结命中在物理中把时间比例改成 0.06，首个画面回调仍可能带着旧比例计算的 1/60 s。定向推镜不再用当前比例反算这段时间，改用 FeelKit 单调时钟归零；保留原来的峰值、平方衰减和关闭震屏行为。不改顿帧、震屏噪声、伤害、掉落或输入。
- 同一 Godot 4.6.1 终结测试中，原版首帧推镜归零；候选还剩 0.243333 s、方向偏移 6.13 px，200 ms 顿帧结束后仍有 60 ms，并在 260 ms 到期清零。专项 197 项通过。这不等同于实际设备性能或全线 Boss 验收。

## 2026-12-07：修复巡逻地面敌人在攻击余量边缘反复掉头（实机验收）

- 玩家只在领地外的攻击余量内时，普通地面巡逻敌人仍能照常出招；如果暂时不能出招，就停步，不再追过去耗掉跃击所需的助跑空间。玩家回到领地内后照常追击。未改伤害、攻击范围、冷却和离地动作，也不改飞行、守卫或 Boss 行为。
- Godot 4.7.2 / Linux 键盘。用同一个实得档从初鸣钟龛进铸雨渠，在渡槽闸口站定，不攻击或治疗。main `f5e6559` 的 E01 渠虫跃击落空收招后、下次蓄力前，反复在前进与返巢间切换并翻面 8 次；候选只在返巢和重新朝向玩家时各翻一次，没有反复掉头。朝内走近时两边的吸血咬都命中一次，生命均由 5 降到 4。候选没有来回折返，站定时下次落空的跃击间隔约从 4.2 秒缩到 3.2 秒；冷却数据未改。此处仅覆盖第二章 E01 西侧及领地内命中。
- 地面攻击余量补充双向回归，同一断言在 main 两处失败、候选 209 项通过。现有战斗连续性、遭遇职责、战术职责、搜寻朝向、返巢回归通过。

## 2026-12-07：修复出领地追踪期间的返巢掉头（实机验收）

- 已经追踪过玩家的敌人因玩家出领地而开始返巢后，不会只因为自身移动跨过警戒距离就立即切回搜寻。玩家重新进入允许交战的领地，或追踪记忆消失时，仍按原规则继续。未见过目标的巡逻、可达的出界攻击余量和越界归位不变。
- Godot 4.7.2 / Linux 键盘，用同一炉前苔灯存档对比 `cc1e06e` 和候选（提交基线更新为仅改生成台账的 `f5e6559`）：第二章 E11 两次西向飞刃都命中一次，玩家生命均由 5 降至 3、停在同一位置。之后原版在 142 个追踪帧内反复切换返巢与搜寻，逻辑翻向 9 次、显示翻面 7 次；候选连续返巢，逻辑翻向 0 次、显示翻面 1 次。
- Godot 五套回归通过（返巢 24、AI 201、搜寻朝向 633、悬停返航 118、战斗连续性 225）。此处仅验证当前点位与相关共用逻辑，不代表全敌人实机验收完成。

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

## 2026-12-06：46 物种手绘二拍/三拍关键帧去果冻定格器与六章墨线承重建筑构件、1.55x 视差摆动前景升级（Wave D R9-2 / C01·W01·V02）

- **46 物种传统手绘二拍/三拍关键帧定格去噪器（`godot/scripts/creature_keyframe_deboiler.gd`、`godot/scripts/enemy_actor.gd`）**：
  - 新建 `CreatureKeyframeDeboiler` 并接入 `enemy_actor.gd` 实机步进周期（`prepare_presentation`、`_pose_sprite`、`_set_enemy_animation`、`_physics_process`），在不改动任何 `SpriteFrames` 帧数、帧权重、`speed_scale` 与 `character_loop_entries.json`、且完整保留暂停态与 `set_frame_and_progress(...)` 调用语义的前提下，根除 40 种普通怪物与 6 大首领在 `36–72 Hz` 高频 AI 插帧下的亚像素果冻沸腾蠕动。
  - 巡逻与待机态（`idle` / `walk` / `move` / `backstep`）按物种体型与移动方式采用 `12.0–15.0 Hz` 二拍/三拍阶梯量化采样并对齐手绘原画偶数关键帧；攻击前摇（`windup`）前段快速收蓄、末段 `40%` 锁定极值蓄力关键帧制造鲜明定格张力（`is_anticipation_hold()`），激活期（`active`）首拍零延迟瞬切爆发帧（`is_active_burst_snap()`）再分拍随挥，收招期（`recover`）按 `12.5 Hz` 阻尼阶梯平稳回落，并暴露 `deboil_step_hz`、`is_anticipation_hold()`、`is_active_burst_snap()` 实时诊断接口。
- **六章手绘黑墨承重建筑构件、升降笼与首领钟门纹章刻画（`godot/scripts/world_structural_ink_art.gd`、`godot/scripts/platform_structural_supports.gd`、`godot/scripts/cave_lift.gd`、`godot/scripts/level_props.gd`）**：
  - 新建 `WorldStructuralInkArt` 抑扬笔压黑墨勾线与金属/石材肌理绘制库，为 `platform_structural_supports.gd` 六大生态区的挑台牛腿拱托（`wall_corbel`）、石柱桥墩（`floor_pier`）与吊索挂架（`ceiling_hanger`）注入粗细变化黑墨收边、斜撑锻铁铆钉角板、风化石缝裂纹及垂苔、铜绿、盐晶、盘藤、余烬裂隙、银丝绯结等地域包浆细节。
  - 升级 `cave_lift.gd`（`LiftCabArt` 与井道滑轮配重），刻画顶冠双耳滑轮组、铆接铸铁配重坨、哥特尖拱镂空护栏与暖光风灯墨线结构，严格保持 `132x22` 物理踏板碰撞盒、零子节点与反向配重行程不变；升级 `level_props.gd` 首领钟门（`ChapterBossGateVisual`），绘制铸铜拱框、盘长绯丝封印绳结流苏与双侧镇门石兽/钟杵浮雕纹章。
- **六章 1.48x–1.58x 视差动态微摆前景垂挂层（`godot/scripts/world_foreground_frame.gd`）**：
  - 在 `WorldForegroundFrame`（`z_index = 18`）顶部暗影框基础上新增 `1.48x–1.58x`（中位 `1.55x`）视差前景垂挂物：苔庭古钟绳与断链、雨渠滴水铜灯笼、书库悬垂羊皮卷轴吊篮、温室垂藤花茧、黑曜余烬香炉吊链与王冠银丝钟摆；受 `DECORATIVE_MOTION` 与玩家高速掠过气流脉冲共同驱动柔和阻尼摆动，保持零碰撞体、零粒子预算占用，并在界面叠层打开或 `DECORATIVE_MOTION.enabled == false` 时完全静止归零。
- **专项契约与门禁验证**：
  - 新增 `godot/scripts/creature_deboil_structural_validation.gd` 与 `.github/contracts/r9-creature-deboil-structural.yml`，覆盖 46 物种关键帧抽帧定格曲线、前摇极值定格、六章承重构件墨线渲染、升降笼细节、Boss 门纹章与 `1.55x` 视差垂挂物摆动及 `--rendering-driver opengl3 --verbose` 零泄漏验证，并通过既有动作/世界回归及静态契约/台账/翻译/字体/粒子门禁。

## 2026-12-06：手绘墨线丝偶 v2 体操帧烘培器与零侵入兄弟节点动画挂载升级（Wave D R9-1 / A01·C01·W04）

- **手绘墨线丝偶 v2 内存动画帧烘培器（`godot/scripts/hero_acrobatics_cels.gd`）**：
  - 新建按需惰性烘培与缓存的 `HeroAcrobaticsCels`（`384x384` RGBA8 画布，脚底像素支撑基准线 `y ≈ 279`，零非 LFS 二进制体积，并在 `SceneTree.root.tree_exiting` 自动释放静态缓存确保 `--verbose` 零资源残留），精准延续 `thread_doll_v1` 的骨白面具头冠、暖金眼缝、绯红斗篷双飘带、浓墨手绘描边与银亮骨针视觉语言。
  - 完整覆盖 12 组体操状态与过渡动画（每套 `SpriteFrames` 含 56 帧独立 SHA-256 手绘姿势帧，跨三契印合计 76 帧）：`sprint_loop`（8 帧压低身位疾跑循环）、`skid_brake`（4 帧撑针擦火花急刹）与 `skid_backflip`（6 帧团身空中后空翻）、`dive_slash_43`（5 帧 `43°` 斜下挺针突刺）与 `dive_vault_flip`（5 帧命中弹起燕子翻身腾跃）、`harpoon_throw`（4 帧张弓掷针）与 `harpoon_zip`（4 帧沿丝线高速飞掠）、`combo_finisher_3`（6 帧三连第三段旋身满月斩，随 Beast/Crimson、Reaper/Bell、Wanderer/Salt 契印动态切换刀弧与披风张力）、`crest_flourish`（4 帧契印切换丝线旋舞），以及 `shrine_sit_enter`（3 帧）/ `shrine_sit_loop`（4 帧）/ `shrine_sit_stand`（3 帧）钟龛安坐垂眸呼吸与起身姿态。
- **零侵入兄弟节点体操挂载器与主精灵护栏（`godot/scripts/player_acrobatics_rig.gd`、`godot/scripts/player_sprites.gd`、`godot/scripts/player_animation.gd`）**：
  - `PlayerAcrobaticsRig` 作为 `Player` 的直接兄弟子节点挂载（严格保持 `player.sprite.get_child_count() == 0`、`use_layered_idle == false`、`PLAYER_MANIFEST` 与 32 组 v1 原生动画及 `±9°` 空中俯仰不变，并保留 `## Moved out of player_controller.gd` 头部注释契约），首帧前保持 `sprite_frames == null` 零启动开销，并提供 `set_shrine_repose(active: bool)` 与 `play_crest_flourish` 联动接口。
  - 在常规 `idle` / `run` / `jump` / `attack_1` / `attack_2` / `hurt` / `dash` / `heal` / `death` 与普通锚点钩索状态下恒保持主 `sprite.self_modulate.a == 1.0` 与 `sprite.material == flash_material`；仅在新增 v2 体操状态显形接管渲染并实时同步 `hit_flash.gdshader` 的受击闪白（`flash_amount`）、复生显隐（`presentation_alpha`）与动态环境边缘光参数，退出或受击瞬间原子切回主 `sprite`。
- **专项契约与门禁验证**：
  - 新增 `godot/scripts/hero_acrobatics_v2_validation.gd`（Headless 76 项 / OpenGL3 79 项断言零泄漏通过）与 `.github/contracts/r9-hero-acrobatics-v2.yml`，通过 `hero_animation`、`player_idle_motion`、`grounded_run`、`crest_movesets_dive`、`ability_movement`、`settings_remap`、`player_motion_continuity`、`player_state_cleanup` 回归及全部静态门禁。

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

## 2026-12-06：第五章黑曜朝圣风脊斜轨缆车与第六章 2400px+ 螺旋发条圣塔登顶扩建（Wave C R8-4）

- **Ch05/Ch06 专属非伤害性风力与发条动态机关模块（`godot/scripts/kinetic_obsidian_crown.gd`）**：
  - 新建 `godot/scripts/kinetic_obsidian_crown.gd`，并在 `godot/scripts/level_scenery.gd` 的 `background_cave(level)` 内以单行内联 `preload("res://scripts/kinetic_obsidian_crown.gd").attach(...)` 零冲突挂载；模块读取 `obsidian_crown_gimmicks` 与 `spiral_crown_spire`，严格遵守无陷阱世界合同（零伤害、不加入 `hazard` 或 `pogo_surface` 组）。
  - 实现五类区域专属动态传输机关：Ch05 山脊阵风带 `gale_gust_zone`（墨色风流与余烬粒子，顺风助推跳跃/冲刺/飞针携行距离，逆风提供抗风张力且对站立静止玩家零推落）、Ch05 黑曜斜坡齿轨缆车 `funicular_carriage`（`AnimatableBody2D`，支持登车自动发车或挥针敲击发车杆沿斜轨往返攀升）、Ch06 精密啮合齿轮传送履带 `clockwork_conveyor`（旋转铜齿动画，叠加水平传输速度与起跳惯性）、Ch06 巨型钟摆配重站台 `gear_pendulum_perch`（沿圆弧平稳摆动的黄铜落脚台）、Ch06 圣所钟拍音律相位桥 `resonance_phase_bridge`（实态、消散预警脉冲、虚影与重凝预兆周期切换）。
- **第五章「黑曜朝圣路」高空朝圣风脊钩锁链与斜轨缆车支线（`godot/data/demo_ch05_obsidian_pilgrim_road.json`）**：
  - 在完整保留既有 14 间主房间与全部原始道路坐标的前提下，于旗桥、瞭望塔与镜池前庭上方高空开辟黑曜风脊走廊，铺设 8 枚无遮挡黑曜铜环 `grapple_anchor`（`ch05_ridge_hook_01..08`）、3 段顺/逆风 `gale_gust_zone`、东西双侧斜轨 `funicular_carriage` 攀升支线、独立高空镜头区 `upgrade_ch05_wind_ridge_crest` 及风脊顶探索收集品 `col_ch05_wind_ridge_crest`。
- **第六章「无声王冠核心」2484px/2600px 螺旋发条圣塔（Spiral Crown Spire，`godot/data/demo_ch06_silent_crown_core.json`）**：
  - 在 100% 保留既有 15 间主房间与全部走廊/王冠前厅原始 `(x, y)` 坐标的前提下，自王冠前厅天窗向上方负 Y 高空（`y = 584` 至 `y = -1900`，新增圣塔平台跨度 `2484px`、自前厅地面起算 `2600px >= 2400px`）建造四层多折返螺旋发条圣塔，串联 3 条 `clockwork_conveyor`、3 座 `gear_pendulum_perch`、4 座 `resonance_phase_bridge`、6 枚高空 `grapple_anchor`（`ch06_spire_hook_01..06`）、4 段负 Y 叠层平滑镜头区以及塔顶「观冠圣坛（High Crown Belfry）」与登顶收集品 `col_ch06_high_crown_belfry`，并同步更新 `completion_totals.json` 与 `ui_translations.json`。
- **专项契约与全量回归验证**：
  - 新增 `godot/scripts/spiral_crown_ch05_ch06_validation.gd`（99 项断言）与 `.github/contracts/r8-spiral-ch05-ch06.yml`，本地通过 Godot 4.6.1 专项验证及 `trap_free_world`、`obsidian_experience`、`silent_crown_experience`、`ch06_hidden_route`、`room_camera_stability`、`six_region_route_redesign` 回归与全部 Python 静态/CI 合同/台账门禁。

## 2026-12-06：第 3 章「三层挑高藏书塔廊」与第 4 章「巨树冠层竖井及动态生态机关」丝之歌级纵向扩建（Wave C R8-3）

- **Ch03/Ch04 专属非伤害纵向与生态交互机关模块（`godot/scripts/kinetic_archive_greenhouse.gd`）**：
  - 仅在 `salt_archive` 与 `string_greenhouse` 主题激活，读取 `config.get("archive_greenhouse_gimmicks", [])` 并在 `godot/scripts/level_scenery.gd:background_cave_surface` 末尾以单行内联 `preload(...).attach(...)` 零冲突挂载（严守无陷阱铁律，零 `"hazard"` / `"pogo_surface"` 分组、零接触伤害、零越界粒子预算）：
  - `"sliding_bookcase"`（Ch03 盐白书库）：带黄铜导轨与旋转滑轮的巨型藏书架（`AnimatableBody2D`），受玩家侧向挥针敲击后沿导轨平滑滑移到位，伴随滑轮摩擦咬合音效与程序化盐尘微粒，化作可攀登书阶并揭开上层塔道。
  - `"counterweight_scale"`（Ch03 盐白书库）：双盘黄铜配重天平升降台，玩家站上一侧托盘时该盘下沉、对侧托盘按绳索守恒同步抬升，并在离盘起跳瞬间保留短暂驻停窗口以支撑纵向接力攀爬。
  - `"bloom_bud_platform"`（Ch04 断弦温室）：闭合绯丝花苞，受玩家挥针、下劈或飞针（`hook_throw` / `player_combat_effect`）命中后经 `0.15s` 舒展绽放为直径 `110px` 的宽大花瓣落脚台并维持 `3.5s`，启用单向 `CollisionShape2D` 承载站立与起跳，且在凋谢前 `0.85s` 呈现清晰微颤与花粉飘散提示。
  - `"silk_catapult"`（Ch04 断弦温室）：绷紧的巨型琴弦弹射索，玩家接触或挥砍拨弦时触发竖琴泛音与声波弧线，将玩家向高空树冠竖井强力托举弹射并刷新空中二段跳。
- **Ch03 上层藏书塔廊 & Ch04 巨树冠层竖井高空扩展（100% 保留既有坐标）**：
  - `godot/data/demo_ch03_saltwhite_archive.json`：在完全不改动任何既有平台、地面、门洞、NPC、钟龛与首领坐标的前提下，于中庭书塔与反页廊上方高空挖掘并建造「上层藏书塔廊（`upper_archive_tiers`）」与「天顶藏书灯阁（`archive_spire_lantern`）」，将可攀登塔顶拉升至 `y = 246`（总纵向跨度达 `2502px`），配置 2 座滑轨藏书架、2 组双盘配重天平、4 枚高空黄铜 `grapple_anchor` 吊环与塔顶盐晶碎片收集品。
  - `godot/data/demo_ch04_broken_string_greenhouse.json`：在树冠步道与树冠之心上方高空挖掘并建造「巨树冠层竖井（`canopy_shaft`）」与「树冠日光花穹（`crown_sun_belfry`）」，将母株可探索冠顶拉升至 `y = 198`（总纵向跨度达 `2288px`），配置 2 道巨型琴弦弹射索、4 株绯丝绽放花苞、4 枚高空树冠铜环与冠顶花粉蜂蜡收集品。
  - 同步更新 `godot/data/completion_totals.json`（仅 Ch03/Ch04 区块）与 `godot/data/ui_en_story.json` 英文译文。
- **门禁验证与实机回归**：
  - 新增 `godot/scripts/vertical_ch03_ch04_validation.gd` 与 `.github/contracts/r8-vertical-ch03-ch04.yml`，通过 Headless 与 OpenGL3 双模式专项验证、`trap_free_world_validation`、`salt_archive_experience_validation`、`greenhouse_experience_validation`、`room_camera_stability_validation`、`six_region_route_redesign_validation` 及全套静态与合同门禁。

## 2026-12-06：通用非伤害动态空间机关框架与第一章「苔钟庭」、第二章「铸雨渠」高低支线实装（Wave C R8-2 / W01·W02）

- **通用非伤害动态空间机关框架（`godot/scripts/kinetic_gimmicks.gd` & `godot/scripts/level_scenery.gd`）**：
  - 对标《丝之歌》深坞（Deep Docks）与骸底镇（Bone Bottom）物理交互密度，构建六章主题配色自适应、手绘墨线结构与真实物理承载兼具的 100% 无陷阱空间位移机关模块（零接触/挤压伤害、零 `hazards`/`traps` 配置、零 `"hazard"`/`"pogo_surface"` 节点组，并支持 W00 跨区隐藏预载容器 `collision_layer` 隔离）：
    1. `resonance_bell_gate`（共振母钟与限时音律石门）：挥针敲击青铜母钟迸发金色声波扩散环，远端音律石栅门滑升开启 `4.5s`，末段伴随倒计时余音微颤，且若玩家立于门框内则无伤暂缓落锁防卡死；
    2. `swinging_bell_platform`（受击摆荡钟锤平台）：`AnimatableBody2D` 平稳水平踏板配下悬青铜钟锤，平时保持微幅钟摆，受玩家挥针敲击沿挥砍方向大幅弧线摆荡并传递起跳动量，助玩家借力跃上高台；
    3. `steam_updraft`（雨铸间歇蒸汽上升气流井）：严格按 `2.6s 开启 / 1.4s 蓄压` 周期运作，蓄压末段仪表颤动冒出白雾预兆，喷发期托举进入气流或张开披风滑翔的玩家稳定升空并刷新空中二段跳；
    4. `waterwheel_float_bridge`（水车联动升降浮桥）：背景旋转水轮曲柄连杆驱动铆接铜木浮桥平稳正弦升降，无滑移承载玩家上下通行；
    5. `flip_plate`（定时齿轮翻转踏板）：翻转前发出棘轮咔哒高频抖动预警（预警期保持实体站立），随后翻转开启 `1.2s` 再自动复位。
  - 在 `godot/scripts/level_scenery.gd` 的 `background_shade(level)` 内单行内联挂载 `preload("res://scripts/kinetic_gimmicks.gd").attach(region_host, level.config, theme_id)`，零改动顶层 `const` 与 `hazard()`。
- **第一章「苔钟庭」与第二章「铸雨渠」动态机关与高空/侧翼探索回路实装**：
  - `godot/data/demo_ch01_moss_bell_court.json`：在不改动任何既有平台、地面、门洞、拉杆、钟龛与 NPC 坐标的前提下，于中央钟庭高空梁架、齿轮平台与水窖环廊增设 6 处动态机关（`ch01_belfry_resonance_gate`、`ch01_hub_swing_bell`、`ch01_rafter_flip_plate`、`ch01_gear_terrace_flip`、`ch01_hub_updraft`、`ch01_cistern_float_bridge`）、3 处单向高空落脚台（`kg_ch01_belfry_alcove`、`kg_ch01_belfry_west_perch`、`kg_ch01_gear_loft`）及可选探索奖励 `col_kinetic_belfry_chitin`。
  - `godot/data/demo_ch02_rain_foundry_canal.json`：在阀顶眺台、泵房中庭竖井与钩环回廊挑高空腔增设 6 处动态机关（`ch02_valve_steam_updraft`、`ch02_atrium_steam_updraft`、`ch02_foundry_float_bridge`、`ch02_foundry_swing_bell`、`ch02_foundry_resonance_gate`、`ch02_valve_flip_plate`）、2 处铆接铜梁高台（`kg_ch02_steam_loft`、`kg_ch02_foundry_cache_ledge`）及可选探索奖励 `col_kinetic_foundry_chitin`，并同步更新 `godot/data/completion_totals.json`（仅 Ch01/Ch02 拾取项）与 `godot/data/ui_en_hints.json` 末尾双语文案。
- **门禁验证与回归保护**：
  - 新增 `godot/scripts/kinetic_gimmicks_ch01_ch02_validation.gd` 与 `.github/contracts/r8-kinetic-ch01-ch02.yml`，通过 Headless 与 OpenGL3 双模式实机验证，并保持 `trap_free_world`、`first_court_experience`、`rain_foundry_experience`、`room_camera_stability`、`six_region_route_redesign` 及静态门禁全绿。

## 2026-12-06：真实物理捷径门闩与断绳吊桥、第 6 条跨区实体补给索廊及钟道铜铃站台网络（Wave C R8-1 / W00·W02·A01·V03）

- **真实物理捷径铁栅门与断绳落桥（`godot/scripts/physical_shortcut_gate.gd`、`godot/scripts/level_props.gd`、`godot/scripts/level_activation.gd`）**：
  - 新增 `PhysicalShortcutGate`（`AnimatableBody2D`），支持 `portcullis`（铸铁齿条啮合齿轮、配重铁锤锁链与 `0.45s` 升门缓动）与 `drop_bridge`（铰接铜木桥面、断绳回弹与 `0.45s` 落桥承载）两种实体门闩机构，并在 `level_props.gd:lever()`、`level_activation.gd:open_shortcut()` / `open_all_shortcuts()` 自动挂载与开闭同步。
  - 显式配置 `"gate_rect"` / `"gate_kind"` 的拉杆生成 `WORLD_SOLID_LAYER = 1` 真实碰撞门体/桥体（`portcullis` 开启前物理阻挡通行、开启后移除碰撞升起；`drop_bridge` 开启前竖起悬空、断绳后落平接通深渊地面）；既有六章拉杆在旁侧拱门挂载独立 `MECHANISM_LAYER` 实体门栓机构，配合机械咬合音效、受 `camera_shake` 约束的轻微镜头震颤（camera nudge）、`opened_shortcuts` 存档恢复及区域/世界地图 `⊣ → ⇆` 状态联动，且 100% 保持全部既有走图证书与无陷阱合同畅通。
- **第 6 条跨区物理贯通走廊与钟道铜铃站台（`godot/data/world_passages.json`、`godot/scripts/world_passage.gd`、`tools/validate_world_passages.py`）**：
  - 核查全图跨区端口坡度与跨度后，将坡度平缓可双向步行的黑曜营地↔铸雨渠连接口（`upgrade_obsidian_rain_return_a` ↔ `upgrade_obsidian_rain_return_b`，`obsidian_rain_supply_conduit`，坡度 `0.097 < 1.0`、跨度 `17211px`）升级注册进 `world_passages.json` 与 `STAGED_PASSAGES` 后台预构筑管线，并在抵达终点时原子提交远侧门闩 `world_shortcut_obsidian_rain_service`；同步更新 `world_passage_network_validation.gd`、`world_route_manifest_walk_helper.gd`、`godot_suite_success_markers.json` 及像素探针合同计数（`5 → 6` 条通道、`15 → 18` 探针）。
  - 在 `world_passage.gd` 中新增 `BellwayStationRig`（钟道铜铃站台），为非实体走廊类的跨区远距路线与升降索道/沉睡钟站点统一绘制双轨青铜钟架、悬吊铜铃拉绳、封锁止音栓与站台铭牌，并在发车交互时触发 `0.52s` 三重金色声波环、钟舌摆荡与钟鸣反馈；新增英文词条写入 `godot/data/ui_en_game.json`。
- **门禁验证**：
  - 新增 `godot/scripts/physical_shortcuts_deportal_validation.gd` 与 `.github/contracts/r8-physical-shortcuts.yml`，本地通过该专项验证及 `world_passage_network_validation.gd`、`world_route_walk_validation.gd`、`validate_passage_network_pixels.gd`、`chapter_route_regression_validation.gd`、`shrine_exit_routes_validation.gd`、`trap_free_world_validation.gd`、`six_region_route_redesign_validation.gd` 与全套 Python / CI 合同静态检查。

## 2026-12-06：第五章「镜池新娘」双影延迟夹击与第六章「百钥王冠」真三阶段缩台决战重塑（Wave B R7-5 / B02·B03·S02）

- **第五章首领「镜池新娘（`silent_pilgrim_commander`）」88 HP、对空截击与 `0.32s` 双影残像夹击**：
  - `godot/data/demo_ch05_obsidian_pilgrim_road.json`、`godot/data/boss_combat_styles.json`、`godot/data/boss_behavior_trees.json`：将镜池新娘地图血量由 `22` 提升至 `88 HP`，为二阶段掠水长突 `boss_bride_dash` 配置 `damage: 2, telegraph_tier: "lethal"`；补齐 `"when": "airborne"` 对空瞬移截击分支 `sky_mirror_intercept`，并以 `"chain_cancel_ratio": 0.28` 编排「承诺瞬移 `boss_bride_mirror` → 镜杖弧扫 `boss_bride_crescent`」与「月镜掠袭 `boss_bride_dash` → 镜池迟影 `boss_bride_pools`」，100% 保持二阶段开场招 `bride_dash_opening -> boss_bride_dash` 与 `BossCommittedArrival` 落点契约零回归。
  - 新增 `godot/scripts/boss_overhaul_silent_pilgrim_commander.gd`（与 `boss_combat_style.gd` 及 `BossOverhaulController` 双重幂等挂载）：在挥斩与二阶段突袭/闪移原位留下一尊 `0.32s` 延迟挥砍的银白水镜分身残像 `MirrorBrideAfterimage`，二阶段自动朝内侧交叉包夹形成本体与镜影夹击，与母招双向共享 `wound_receipt` 防止单次受击叠伤，严格遵循 `combat_visual_policy` 危险层级，并在相变、失衡、重置与离场时立即销毁。
- **第六章终局首领「百钥守门人 / 百钥王冠（`silent_crown_core`）」125 HP、真三阶段 `<33% HP` 外侧缩台 24% 与高空锁孔光束**：
  - `godot/data/demo_ch06_silent_crown_core.json`、`godot/data/boss_combat_styles.json`、`godot/data/boss_behavior_trees.json`：将终局首领地图血量由 `28` 提升至 `125 HP`；在 `silent_crown_core.profile` 配置 `"phase_threshold": 0.66, "phase_three_threshold": 0.33, "phase_three_name": "第三乐章"`，使一/二/三战斗阶段与 HUD 双刻度（`2/3`、`1/3`）及 `FINAL_BOSS_MOVEMENTS` 三乐章音频无缝同步；为 `boss_key_cleave` 与 `boss_key_gate` 配置 `damage: 2, telegraph_tier: "lethal"`，补齐 `"when": "airborne"` 对空分支 `crown_air_judgement`，并新增 `"phase": 3` 狂暴三连段 `crown_collapse_trilogy`（`chain_cancel_ratio: 0.25` 串联 `boss_key_gate -> boss_key_rings -> boss_key_cleave`，收尾留出 `>=1.20s` 有效 `settle` 皇家喘息惩罚窗）。
  - 新增 `godot/scripts/boss_overhaul_silent_crown_core.gd`：监控生命值 `<= 33%` 触发终局外侧塌陷演出，将竞技场外侧安全收缩 `24%`（完整包纳 `boss_gate` 安全入口、`STAND=260` 战斗回血核与首领原位，将外侧边缘玩家温和推回安全台并渲染碎金裂纹边界光障 `CrownCollapseBarrierSet`，首领重置/击败时 100% 复原 `[3310, 3910]` 场地边界）；三阶段同步附加高空锁孔交叉光束 `CrownKeyholeCrossBeam` 压制高空滞留且不干扰地面 `STAND=260` 回血窗，保持裸探针下 `boss_key_gate` 双垂直光门几何 100% 不变。
- **专项契约与门禁验证**：
  - 新增 `godot/scripts/boss_ch05_ch06_overhaul_validation.gd` 与 `.github/contracts/r7-boss-ch05-ch06.yml`，在 Godot 4.6.1 Headless 与 OpenGL3 `--verbose` 双模式下通过新增专项套件及 `boss_combat_identity`、`boss_behavior`、`boss_move_matrix_late`、`boss_heal_windows_late`、`ui_world_integration`、`silent_crown_experience`、`ai_music_pack`、`npm run test:campaign`、`contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate` 全套门禁。

## 2026-12-06：第 3 章「灰冠螳将（74 HP，蕾丝级快剑防反）」与第 4 章「断弦主教（78 HP，双侧花架台与荆棘母根分场）」首领战丝之歌级重塑（Wave B R7-4 / B03·C02）

- **第 3 章首领「灰冠螳将（`saltwhite_contract_judge`）」74 HP 快剑连段、对空落刃与防反十字追斩**：
  - `godot/data/demo_ch03_saltwhite_archive.json`：将契约法庭首领刷怪血量从 `22` 提升至 `74 HP`。
  - `godot/data/boss_combat_styles.json` & `godot/data/boss_behavior_trees.json`：保留全部 4 项核心招式 ID 与既有帧期/朝向契约，为冠刃下劈 `boss_mantis_overhead` 配置 `damage: 2, telegraph_tier: "lethal"` 重危分层并拓宽对空拦截高度；压缩冗余空转步态，新增 `"when": "airborne"` 高速跃起落刃对空分支 `aerial_crown_drop`，并通过 `"chain_cancel_ratio": 0.26` 串联「长距突刺 `boss_mantis_lunge` → 跳越对空落刃 `boss_mantis_overhead` / 近身三拍狂斩 `boss_mantis_flurry`」，完结保留清晰 `1.15s` 收刀惩罚窗。
  - 新增 `godot/scripts/boss_overhaul_saltwhite_contract_judge.gd`：支持由 `BossOverhaulController` 与场景监控双重幂等挂载；在远离 `STAND=260` 的竞技场两侧翼布置可被玩家或首领剑气击碎并迸射盐晶飞屑的盐晶碑柱（近身震碎对首领附加破势冲击）；二阶段当 `boss_mantis_guard` 正面格挡触发反击时，附加受地形约束的残影瞬步与可格挡十字剑气追斩 `MantisCrossSlash`，重置/退场零残留。
- **第 4 章首领「断弦主教（`broken_string_gardener`）」78 HP 双侧花架台、空间压迫连段与二阶段带刺母根分场**：
  - `godot/data/demo_ch04_broken_string_greenhouse.json`：将裂纹穹顶首领刷怪血量从 `22` 提升至 `78 HP`，并在竞技场两侧对称增设离地 `110px` 的单向短花架平台 `dome_trellis_west` / `dome_trellis_east`（精确避开 `STAND=260`、`boss_gate` 及全部地面采样点）。
  - `godot/data/boss_combat_styles.json` & `godot/data/boss_behavior_trees.json`：为根杖重击 `boss_bishop_staff` 配置 `damage: 2, telegraph_tier: "lethal"`，新增对空分支 `canopy_seed_barrage`，并以 `"chain_cancel_ratio": 0.28` 编排「根笼封位 `boss_bishop_cage` → 五连藤种 `boss_bishop_seeds`」与「交错地根 `boss_bishop_roots` → 重杖砸地 `boss_bishop_staff`」连段。
  - 新增 `godot/scripts/boss_overhaul_broken_string_gardener.gd` 并联动 `godot/scripts/boss_combat_style.gd`：二阶段在场地中央分界带（避开 `STAND=260` 回血位）间歇催生带 `0.75s` 地面裂隙预警的带刺母根 `ThornyMotherRoot`，支持玩家借两侧 `110px` 花架台、二段跳或直接下劈弹跳（`pogo_bell`）跨区换边。
- **门禁验证与实机回归**：
  - 新增 `godot/scripts/boss_ch03_ch04_overhaul_validation.gd` 与 `.github/contracts/r7-boss-ch03-ch04.yml`，通过 Headless 与 OpenGL3 双模式验证及 `boss_combat_identity`、`boss_behavior`、`boss_move_matrix`、`boss_move_matrix_late`、`boss_heal_windows`、`boss_heal_windows_late`、`npm run test:campaign`、`contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate` 全套门禁。

## 2026-12-06：第一章首领「苔钟守母」与第二章首领「绯线执剪者」丝之歌级连段树、2 血重招、对空封锁与专属场地机关重塑（Wave B R7-3 / B03·C02）

- **第一章首领「苔钟守母」（`rust_crown_guardian`，`22 -> 48 HP`）重塑与顶棚三悬钟谐振机关**：
  - `godot/data/demo_ch01_moss_bell_court.json` & `godot/data/demo_ch01_boss_trial.json`：将苔钟守母生命值提升至 `48 HP`，并在锈冠殿与独立试炼房高处布置 3 口可下劈借力弹跃的青铜顶棚悬钟（`pogo_bell`，保持试炼房 `platform_total <= 4` 与全图零陷阱契约）。
  - `godot/data/boss_combat_styles.json`、`godot/data/boss_behavior_trees.json`、`godot/scripts/boss_combat_style.gd` & `godot/scripts/boss_overhaul_rust_crown_guardian.gd`：将「钟冠重压 `boss_moss_stamp`」升级为 `damage: 2, telegraph_tier: "lethal"` 重危招式（二阶段释放双层交错地浪），使用 `chain_cancel_ratio: 0.28` 编排「苔镰横扫 `boss_moss_scythe` -> 钟冠重压 `boss_moss_stamp`」与「根冠苏醒 `boss_moss_roots` -> 迫近横扫 `boss_moss_scythe`」紧凑二连击并在收尾留足 `0.90~0.96s` `settle` 喘息回血窗；重踏落地瞬间震响顶棚 3 口青铜悬钟，延迟 `0.65s` 垂落带地面收敛预警的垂直孢子光柱（共享 `wound_receipt` 防多段叠伤，留出安全站位间隙且不阻塞 `STAND=260` 缚丝回血窗）。
- **第二章首领「绯线执剪者」（`sunken_hammer_smith`，`26 -> 62 HP`）重塑、对空斜裁与二阶段交叉绯丝网**：
  - `godot/data/demo_ch02_rain_foundry_canal.json`：将绯线执剪者生命值提升至 `62 HP`。
  - `godot/data/boss_combat_styles.json`、`godot/data/boss_behavior_trees.json`、`godot/scripts/boss_combat_style.gd` & `godot/scripts/boss_overhaul_sunken_hammer_smith.gd`：补齐 `"when": "airborne"` 对空分支 `scissor_air_denial` 并在玩家滞空悬停时将 `boss_shears_thread` 动态上仰为斜上对空裁切光束（地面施放保持水平可跳越轨迹不变）；将「跃转双剪 `boss_shears_turn`」升级为 `damage: 2, telegraph_tier: "lethal"` 重危招式，并用 `chain_cancel_ratio: 0.28` 编排「合剪夹击 `boss_shears_close` -> 跃转双剪 `boss_shears_turn`」高速猎手连段与「断线结阵 `boss_shears_knots` -> 绯线封路 `boss_shears_thread`」封路连段；二阶段施放线结或裁切时在竞技场拉出带 `0.75s` 绷紧闪白预警的延迟爆裂四股交叉绯丝网（遵循 `combat_visual_policy`，共享 `wound_receipt`，随首领重置/失衡/相变/战败立即清理）。
- **门禁验证与回归保护**：
  - 新增 `godot/scripts/boss_ch01_ch02_overhaul_validation.gd` 与 `.github/contracts/r7-boss-ch01-ch02.yml`，通过 Headless 与 OpenGL3 双模式实机验证，并保持 `boss_combat_identity`、`boss_behavior`、`boss_move_matrix`、`boss_heal_windows`、`boss_trial`、`trap_free_world`、`npm run test:campaign`、`contracts.py lint`、`test_contracts.py` 与 `build_ledger.py --validate` 全绿。

## 2026-12-06：40 种小怪四档阶梯血量、近身后跳反刺、地面主力对空挑斩、天地双槽协同与回响怪延迟残影爆裂（Wave B R7-2 / B01·C01）

- **40 种非 Boss 小怪生态四档阶梯血量（`base_hp`）与测试探针零侵入兼容**：
  - `godot/data/original_creature_combat.json`：在不改动 6 大 Boss 条目的前提下，为全部 40 种常规/精锐小怪按章节生态与体型补齐四档 `"base_hp"`（Ch1 苔钟庭轻型 `3..4`、重装钟卫 `5`；Ch2 铸雨渠 `5..6`；Ch3 盐白书库 / Ch4 断弦温室 `7..10`；Ch5 黑曜巡礼路 / Ch6 寂静王冠及 `echo_*` 回响亚种 `10..15`）。
  - `godot/scripts/enemy_lifecycle.gd` & `godot/scripts/enemy_reactive_tactics.gd`：在 `configure()` 中仅对缺省 `"hp"` 或带章节刷怪点标记（`position` / `ch0*` ID 且携带历史遗留 `"hp": 2`）的非 Boss 刷怪实例升级为物种 `base_hp`（精英怪在此基础上叠乘 `elite.hp_mult`），使六章共 85 处刷怪点 100% 获得阶梯血量并完整展现前摇与交互，同时 100% 保留轻量单测探针显式传入的自定义 `"hp"`。
- **远程/突刺 `min_range` 与 `<78px` 抛物线快撤反刺（`evade_hop -> riposte`）**：
  - `godot/data/original_creature_combat.json` & `godot/scripts/enemy_lifecycle.gd`：为远程投射、扇弹、曲射、激光与长距突刺招式补齐 `"min_range": 95..135` 并在 `inherit_species_motion_policy` 中透传，同时确保每个物种至少保留 1 招近身无死角招式，杜绝贴脸发呆死锁。
  - `godot/scripts/enemy_reactive_tactics.gd` & `godot/scripts/enemy_attack_choice.gd`：当敏捷型地面猎手/远程/长枪兵处于追击态被玩家贴近至 `< 78px` 且 `backstep_cooldown <= 0.0` 时，主动触发 `0.22s` 抛物线微后跳（受 `movement_limits()`、`enemy_motion_sweep.constrain` 实心墙体扫掠与 `chapter_terrain.floor_height` 悬崖落差三重保护，绝不穿墙或掉下平台），落地瞬间刷新 `attack_desire` 进入 `riposte` 窗口优先衔接反刺/射击，并进入 `3.2s` 冷却防止无限风筝；受击、绊倒、死亡或离场重置时立即中止并恢复地面基准高度。
- **地面近战怪斜上对空挑斩、小队天地双槽并发协同与第 6 章 `echo_*` 延迟残影脉冲**：
  - `godot/data/original_creature_combat.json`、`godot/scripts/enemy_attack_choice.gd` & `godot/scripts/enemy_reactive_tactics.gd`：保持全部 40 种小怪既有招式 `id` 不变，扩展主力地面近战招式上向判定框（`larva_snap`、`root_staff`、`book_bite`、`bailiff_cleave`、`vine_bite`、`imp_flurry`、`minor_lances`），并在玩家腾空位于上方 `dy < -58px` 时动态扩展地面反空候选招式的 `vertical_tolerance` 与选招评分权重，有效反制无脑下劈骑脸。
  - `godot/scripts/enemy_attack_choice.gd`：将 `count_other_attackers` 由全员混排上限升级为「地面近战槽（上限 2）+ 空中/远程封位槽（独立上限 1）」天地双槽统计，使地面压制怪出招时飞行/远程同伴可同步发起封位，同时严格保留 `ATTACK_STAGGER_WINDOW = 0.28s` 错峰起手防同帧叠伤。
  - `godot/scripts/enemy_effects.gd` & `godot/scripts/enemy_reactive_tactics.gd`：为第 6 章全部 `echo_*` 回响亚种在攻击释放瞬间原位生成 `0.45s` 预警延迟的苍白回响残影脉冲 `EchoAfterimagePulse`（地面椭圆波纹/空中同心环预警遵循 `combat_visual_policy` 的 `WARNING_Z` / `DANGER_Z` 层级与 UI 暂停冻结，受击中断、死亡或驻留卸载时自动清理）。
- **门禁验证与实机回归**：
  - 新增 `godot/scripts/reactive_enemies_anti_air_validation.gd` 与 `.github/contracts/r7-reactive-enemies.yml`，在本地 Godot 4.6.1 `--headless` 与 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose` 双模式下零泄漏通过 `382` 项专项断言，并通过 `enemy_ai_behavior`、`enemy_tactical_roles`、`enemy_encounter_roles`、`minor_enemy_skill_art`、`enemy_attack_motion`、`enemy_combat_continuity`、`world_enemy_residency`、`all_chapters_demo`、`npm run test:campaign`、`contracts.py lint`、`test_contracts.py` 与 `build_ledger.py --validate`。

## 2026-12-06：全契印通用连击失衡破防（1.85s 跪地免触碰伤）、1/2 血重击分层与刀锋闪芒预警、行为树 `chain_cancel_ratio` 无缝连段框架及首领动态挂载钩子（Wave B R7-1 / B02·C01·S02）

- **全流派共享 Boss 连击失衡破防与 1.85s 跪地贴身免伤窗**：
  - 在 `godot/scripts/combat_blade_clash.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_abilities.gd`、`godot/scripts/player_seals.gd`、`godot/scripts/player_tool_effect.gd` 与 `godot/scripts/enemy_actor.gd` 中打通 `crimson` / `bell` / `salt` 全契印破势注入表：普通针击命中 Boss 注入 `+0.085`（单次 `take_hit` 不超过 `0.09`，确保单击不打断 Boss 蓄力前摇）、`bell` 宽幅重劈保留 `+0.135` 基础优势并叠加钟压破势、三连第 3 击/冲刺斩/钩针刺敌注入 `+0.15`、空中下劈弹跳注入 `+0.14`、线技/进攻战具与盐记共鸣引爆注入 `+0.22`（扇形三针与刺球多段共享单发收据防异常叠满）、主动挥砍拼刀与精准 `bell_guard` 反震注入 `+0.45` / `+0.55`。
  - `godot/scripts/enemy_actor.gd`：Boss 破防跪地喘息 `BOSS_STAGGER_DURATION` 提升至 `1.85s`，并在 `is_boss and trip_timer > 0.0` 期间豁免被动躯干接触伤害（`_on_body_entered`），支持玩家贴身缚丝回血或打满惩罚连段；新增 `> 4.2s` 未受击/未受破势时的 `0.18/s` 平滑破势衰减。
- **1 血 / 2 血重击分层与暗红丝焰星芒 / 白金刃口闪芒预警**：
  - `godot/scripts/enemy_audio.gd` & `godot/scripts/enemy_attack_phases.gd` & `godot/scripts/enemy_actor.gd`：支持攻击字典 `"damage": 2`（含突进/跃击共享躯干命中路径）与 `"telegraph_tier": "lethal"`，当显式标记 `"lethal"` 或 Boss 招式 `damage >= 2` 时前摇激活 `boss_windup_lethal.ogg` 重危预警音。
  - `godot/scripts/seal_presentation.gd` & `godot/scripts/enemy_attack_phases.gd`：重构 `ActionTrace._draw()` 为贴合武器/胸前朝向的暗红鎏金丝焰十字星芒（100% 保持 `UnblockablePresentation` 节点名、`minf(1.25, windup)` 时长与清理契约不变）；为 `is_boss and blockable` 近战前摇挂载归属 `combat_visual_policy` 次级预算的白金刃口闪芒 `BossWeaponGlint`，随出招/打断/死亡/重置即时清理零泄漏。
- **行为树 `chain_cancel_ratio` 无缝连段、`air_heal` 对空惩罚、三阶段相变与动态模块挂载钩子**：
  - `godot/scripts/boss_behavior_action.gd`、`godot/scripts/boss_behavior_brain.gd`、`godot/scripts/boss_behavior_condition.gd` & `godot/scripts/enemy_attack_phases.gd`：仅当步骤显式配置 `0.0 < chain_cancel_ratio < 1.0` 时在 `recover * chain_cancel_ratio` 处提前收束当前叶节点并无缝衔接序列下一招（未配置叶节点 100% 保留完整 `recover`）；新增 `when == "air_heal"` 识别空中悬停缚丝与高空回血；支持 `battle_phase == 3` 分支解锁与各阶段独立 `first_attack_in_phase` 一次性开场招保护。
  - `godot/scripts/enemy_actor.gd`：扩展 `_check_boss_phase_transition()` 支持 `phase_three_threshold` 与 `phase_three_name` 三阶段相变；新增幂等 `BossOverhaulController` 动态模块钩子（自动检测 `res://scripts/boss_overhaul_<kind>.gd` 并转发 `setup` / `on_attack_started` / `on_phase_changed` / `on_hit_taken` / `on_reset`）。
- **门禁验证**：
  - 新增 `godot/scripts/boss_stagger_combo_telegraph_validation.gd` 与 `.github/contracts/r7-boss-stagger-combo.yml`，本地通过该套件及 `boss_behavior_validation.gd`、`blade_clash_hit_physics_validation.gd`、`crest_movesets_dive_validation.gd`、`seal_combat_validation.gd`、`boss_combat_identity_validation.gd`、`contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`、`test_ui_text_colors.py`。

## 2026-12-06：万神殿级首领连战（继承构筑 + 真战死判负 + 四大束缚词缀 + 中场钟龛）、三档首领雕像与动态心愿单实机玩法（Wave A / R6-5）

- **万神殿级首领连战（`godot/scripts/boss_rush.gd`）**：
  - **继承玩家真实构筑**：从 `World` 或 `options.build_state` 进入时，完整应用当前存档的契印（`crest_id`）、线技校习分支、战具携带量、被动铭饰与永久成长上限，并在连战关卡间延续生命、绯线与战具消耗；无存档夹具环境保持原有累积常驻能力回退，确保 `run_boss_rush_contract.py` 100% 兼容。
  - **真战死折戟结算**：监听主角战斗死亡（`hp <= 0` / `player_died`），立即终止本次连战并弹出折戟结算窗（记录止步关数与用时，支持一键重开连战或退回钟龛），消除此前 `boss_trial_mode` 无限原地满血复活的不死漏洞。
  - **四大束缚词缀与中场钟龛休整间**：支持勾选 `needle`（针锋束缚：针击与技能伤害锁 1）、`shell`（甲壳束缚：最大生命上限锁 3）、`silk`（绯线束缚：最大绯线上限锁 50）、`craft`（器物束缚：禁用全部战具与被动铭饰）；第 3 关击败后进入独立计时的 `MidRushShrineRoom` 中场钟龛回满生命、绯线与战具，通关后将单束缚与全束缚徽章（`pantheon_binding_*` / `pantheon_all_bindings`）持久化入 `story_flags`（不改动顶层存档结构）。
- **三档首领雕像挑战（`godot/scripts/sparring_arena.gd`、`godot/scripts/sparring_desk.gd`、`godot/data/sparring_bouts.json`）**：
  - 为全部 6 位守门首领复演新增 `attuned`（标准：原数值）、`ascended`（进阶：首领血量 `×1.35`、玩家受击承受双倍 2 血伤害，并挂载六区专属高台与 `pogo_bell` 下劈跳点布局）与 `radiant`（无瑕：首领血量 `×1.35`、受任何未格挡伤害一击必败）三档切换与 `SparringDesk` 万神殿束缚入口，胜利后将 `statue_seal_<bout>_<tier>` 持久化入 `story_flags`。
- **动态心愿单实机委托（`godot/scripts/optional_challenges.gd`、`godot/scripts/field_contracts.gd`、`godot/data/field_contracts.json`、`godot/scripts/wish_topics.gd`）**：
  - 在完整保留 12 份基础巡礼契约向后兼容的前提下，新增两类《丝之歌》式动态委托：`fragile_courier`（易碎信物速递：接单激活 `courier_active` 与随身晶瓶提示，途中受击扣血或启用跨区 `shrine_return` 快速传送即震碎信物需重接，无伤徒步抵达目标房发放赏金并解锁巡礼印结算）与 `grand_hunt`（跨房负伤大狩猎：遭遇房精英生命跌至 `<= 50%` 触发阶段撤离并留下指向巢穴的地面绯红血丝踪迹，追入巢穴讨伐二阶段狂暴形态）。
- **合同门禁与实机回归**：
  - 新增 `godot/scripts/pantheon_and_dynamic_wishes_validation.gd` 与 `.github/contracts/r6-pantheon-and-wishes.yml`，并通过 `run_boss_rush_contract.py`、`run_practice_review_contract.py`、`run_field_contract_browser_contract.py`、`run_known_wish_contract.py`、`run_expedition_draft_contract.py`、`run_expedition_defer_contract.py` 全部沙盒合同及 `world_boss_rush_cache`、`sparring_tool_acceptance`、`sparring_hall`、`field_contracts`、`optional_challenges`、`achievements`、`save_product`、`world_save_candidate` 实机门禁与 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`。

## 2026-12-06：通用甲壳碎屑弹药池、钟龛自动补满战具、首领级进攻战具与方向键直发及物理掉落封蜡经济（WP-R6-4 / E02·C03·G01）

- **通用甲壳碎屑池（`shell_shards`）+ 坐钟龛自动补满已装备战具 + 末章跨区材料兑换**：
  - `godot/scripts/level_encounters.gd`、`godot/scripts/level_catalogue.gd`：全 6 章常规敌（`+4`）与精英敌（`+10`）击败时稳定产出通用甲壳碎屑 `inventory_counts["shell_shards"]`（上限 `400`，完全复用顶层存档 `inventory_counts` 白名单并与 `inventory_materials` 同步，零顶层未知键）。
  - `godot/scripts/build_system.gd`、`godot/scripts/build_transactions.gd`、`godot/scripts/level_activation.gd`：在 `activate_save_point()` 安坐钟龛时，若持有甲壳碎屑且已装备战具存在缺口，自动按每发 `3` 枚 `shell_shards` 零松脂补给已装备战具并给出补给提示（存档写入失败严格回滚；既有手动付费 `quote_resupply` / `resupply_tools` 原样保留，100% 兼容既有补给预算与收据合同）。
  - `godot/data/material_exchange.json`、`tools/audit_material_exchange.py`、`tools/test_material_exchange.py`：在保留原有 12 条邻区环路顺序基础上，新增第 5/6 区向中前期的 6 条跨区材料兑换通道（共 18 条，严格满足单次净减材料与碎钱的无套利约束）。
- **首领级进攻战具（`tri_pin` / `spike_sphere`）+ 上下方向键直发槽位 + 交战热路径异步脏存档**：
  - `godot/data/build_catalog.json`、`godot/scripts/player_tool_effect.gd`、`godot/scripts/build_persistence.gd`：新增 `tri_pin`（**三连飞针**，扇形瞬发 3 枚高速穿刺钢针，远距/对空全额首领伤害）与 `spike_sphere`（**棘刺悬球**，投出后半空悬停 `3.5s`，敌人或首领触碰引爆三段全额穿刺伤害），并为旧构筑快照兼容回填 `0` 初始库存。
  - `godot/scripts/level_build.gd`、`godot/scripts/level_world_start.gd`、`godot/scripts/level_overlays.gd`、`godot/scripts/level_ground.gd`：支持 `aim_up + tool_cast` 直发战具槽 `0`、`aim_down + tool_cast` 直发战具槽 `1`（无上下输入保持 `active_tool_slot`）；当房间内存在活跃交战敌人且不在钟龛旁时，`use_tool` 仅标记 `build_tool_save_dirty` 消除按键瞬间同步磁盘 I/O 卡顿，并在安坐钟龛、切房、力竭倒下、跨区与打开构筑/行囊/设置面板时统一落盘。
- **战场物理弹跳珠屑对象池（`physical_drop_pickup.gd`）+ `pilgrim_braid` 磁吸 + 封蜡松脂串（`120 -> 100` 防掉落）**：
  - `godot/scripts/physical_drop_pickup.gd`、`godot/scripts/level_rooms.gd`：构建 16 槽位场景内对象池物理掉落（受 `combat_visual_policy` 层级与次级特效负载约束），带抛物线弹跳、地面摩擦与金属叮当音效；佩戴 `pilgrim_braid`（巡礼辫结）触发 `340px` 大范围加速磁吸飞向主角，切房/安坐/超时自动吸纳结清，保底收益即时入账确保无头回归零丢钱。
  - `godot/scripts/material_exchange.gd`、`godot/scripts/material_exchange_desk.gd`、`godot/scripts/field_transaction.gd`：在钟龛兑换台与工坊工匠旁支持将 `120` 枚散装碎钱封存为死亡绝不掉落的 `sealed_resin_strand`（随时可拆封返还 `100` 枚碎钱，接入 `field_transaction` 原子提交与收支回执）。
- **验证与合同门禁**：
  - 新增 `godot/scripts/shards_economy_validation.gd` 与 `.github/contracts/r6-shards-tools-economy.yml`，本地通过全部交易/补给/收据/存档备份沙盒合同、Godot 4.6.1 回归套件及 CI 合同与台账静态校验。

## 2026-12-06：长按常态疾奔（364.8 px/s）、急刹转身背跃跳与战斗钩针刺敌腾空（WP-R6-3）

- **长按常态疾奔（Hold-Sprint `1.28x = 364.8 px/s`）与惯性缓冲平滑交接（`godot/scripts/player_controller.gd`、`godot/scripts/player_animation.gd`、`godot/scripts/player_traversal.gd`）**：
  - 在保持普通裸跑 `285.0 px/s`、点按冲刺中性收尾 `<= 0.55x` 及同向点按冲刺收尾 `1.22x~1.25x`（`#868` `swift_stepping`）断言一字不差全绿的前提下，新增 `HOLD_SPRINT_SPEED_MULT = 1.28` 与 `hold_sprinting` 常态疾奔机能：当玩家地面冲刺收尾时持续按住 `dash` 键与同向方向键（或地面跑动中长按 `dash` 跨越冲刺并保持按住），无缝进入并持续维持 `364.8 px/s` 常态疾奔；松开 `dash` 键时无损交接回 `swift_stepping` 与 `0.06s` 释放宽限缓冲窗。
  - 疾奔期间复用分层躯干节点 `grounded_run.body` 微前倾表现，严格保持 `player.sprite` 基准 `sprite_base_scale = (0.66, 0.66)`、`sprite_base_position.y = -58.08` 与零整图旋转。
- **疾奔急刹转身背跃跳（Skid-Backflip）（`godot/scripts/player_controller.gd`）**：
  - 在地面常态疾奔中反向推方向键时立即开启 `0.14s` 急刹窗口（`sprint_skid_timer`）并扬起急刹尘烟；窗口内按下 `jump` 触发灵巧转身背跃弧线跳，水平方向立即赋予新朝向 `speed * 1.18`（`336.3 px/s`）冲量，垂直起跳初速严格受单跳上限 `-710.0` 钳制，满按单跳 60Hz 峰高严格锁在 `[140.5, 142.4]px`（实测 `142.23px`）内绝不顶头越界逃课。
- **战斗钩针刺敌腾空（Combat Needle-Harpoon）与防穿门地形射线门禁（`godot/scripts/player_traversal.gd`、`godot/scripts/grapple_path.gd`）**：
  - 扩展 `try_start_grapple(player)` 双优先级目标选择：第一优先级 100% 维持既有 `grapple_anchor` 解谜铜环扫描（`430px`、零丝耗）不变；第二优先级在前方无可用解谜锚点且 `player.energy >= 12` 时，扫描前方锥角（`dot >= 0.40`、射程 `80..380px`）内可见、存活（`not dying`、`hp > 0`、`world_residency_active`）且 `grapple_path.enemy_clear` 畅通（无实心墙 bit 1 / 岩石阻挡、且线段绝不穿过任何未开启 `locked_gate` 或 `phase_gate`）的 `"enemy"` 节点（完整支持地面怪、高空飞行怪与 Boss）。
  - 锁定敌方目标后扣除 `12` 绯线，牵引全程维持 `>= 0.30s` 接触伤免疫（`enemy_contact_guard_timer`），以 `1050 px/s` 高速拉向目标身前 `36px`；抵达目标（距离 `<= 46px` 或超时/目标失效）瞬间对有效可受击目标造成 `1` 点钩针穿刺伤（`take_hit(1, dir)`），赋予抵达后 `>= 0.18s` 脱离接触伤宽容窗，并立即触发 **Harpoon Vault** 向上高弹跃起（`vy = -560.0, vx = dir * 115.0, jump_apex_eligible = true`），同步刷新 `air_jump_available = true` 与 `dash_cooldown = minf(dash_cooldown, 0.08)`。
- **专项实机物理回归与合同门禁（`godot/scripts/ability_movement_validation.gd`、`.github/contracts/r6-sprint-harpoon.yml`）**：扩充长按 `364.8 px/s` 疾奔巡航与松键交接、`0.14s` 急刹背跃跳与峰高红线、空中钩针刺敌扣丝穿刺弹跃刷新二段跳及实心墙/`locked_gate` 防隔墙逃课实机物理断言，并新增 `r6-sprint-harpoon.yml` 合同通过 Headless / OpenGL3 Verbose 零泄漏与全套路线/镜头/Python 门禁验证。

## 2026-12-06：《丝之歌》级三套契印独立动作模组、43° 四阶段斜下突刺状态机、正面盾防弹刀与 100ms 墙钟输入缓冲（WP-R6-2 / C01·C04）

- **三套契印真·独立动作模组化（`godot/scripts/player_crest_movesets.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_abilities.gd`、`godot/scripts/player_seals.gd`）**：
  - **`crimson`（缝名·猎手型）**：平砍三连第 3 击（`combo_step == 2`）进化为**穿刺突进收针（Needle Lunge Finisher）**，攻击射程与前移中心额外 `×1.28`、赋予向前微突进冲量且命中附带 `+1` 终结增伤（第 1/2 刀帧数与伤害保持原契约不变）；在 `dash_timer > 0` 或 `swift_stepping` 期间按 `attack` 立即截断冲刺转化为高速前突疾刺斩（`crimson_dash_slash`）；空中 `aim_down + 左右` 执行 43° 恒角斜下突刺。
  - **`bell`（司铸·收割者型）**：空中下劈重构为**宽幅垂直钟锤重劈（Reaper Downsmash）**，强制正交 `Vector2.DOWN` 无斜飘、正下方判定宽度 `>= 116px`，命中额外施加 `+0.30` 削韧（`apply_stagger`）；冲刺/疾奔中按 `attack` 挥出**冲刺钟鸣上挑斩（Dash Rising Slash）**并赋予腾空抬升（`vy = minf(vy, -220)`）；缚丝回血完成后开启 `6.0s` **收割缚丝余韵**，期间近战每次命中敌人额外回复 `+4` 绯线（`energy`）。
  - **`salt`（校录·漫游者/学者型）**：平砍三连第 3 击（`combo_step == 2`）向前延展 `>= 140px` 窄束穿透针芒判定（高度收束至 `52px` 贯穿直线多目标）；空中下劈为极速精准正交点刺并保留 `>= 0.215s` 有效窗以兼容 `fragile_gate_crack`；冲刺/疾奔中按 `attack` 瞬发零顿足快刺（**Dash Flash-Jab**）并施加 `salt_mark`；缚丝回血完成瞬间引爆周围 `240px` 内带 `salt_mark` 敌人，造成 `2` 点共鸣伤害与 `1.0s` 定身（`apply_snare`）。
- **43° 斜下突刺四阶段状态机与 `crimson` 下劈探深修复（`godot/scripts/player_crest_movesets.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_abilities.gd`）**：
  - 在朝下攻击尺寸与中心偏移计算中引入 `down_reach := maxf(0.95, reach)`，解除 `crimson`（`reach = 0.80`）的下劈反向惩罚，使脚底有效探深恢复至 `+74.4px`（`>= +74px`），同时保持朝上挥砍原比例缩放。
  - 锁定恒定 **43° 对角单位向量 `(±0.731, 0.682)`** 与恒速对角突刺（`530 px/s`），彻底修复解锁 `thorn_downstrike` 后突变为 66° 直坠的问题（保留 `thorn_downstrike` 破除 `fragile_terrain` 与重落地表现），全程赋予 `0.26s` `enemy_contact_guard_timer` 躯干接触伤护体（同步修复 `player_abilities.gd` 中技能施放将 `enemy_contact_guard_timer` 清零的漏洞，改为 `maxf(..., 0.22)`）；命中敌人、`pogo_bell` 或尖刺瞬间归零下刺锁定，弹起进入后空翻跃升并在 4 帧后开放二段跳、冲刺与再出刀全取消。
- **正面砍盾（`front_guard`）弹刀后坐力与重击第 0 帧挽针前摇音（`godot/scripts/player_attack.gd`）**：
  - 在 `apply_attack_hits` 中识别 `front_guard` 格挡拒绝命中：水平挥砍注入 `-hit_dir * 185 px/s` 弹刀后退速度，朝下劈中保持 `velocity.y > 0.0` 不弹起；启动 `attack_2` 第 0 帧播放轻柔低沉的蓄力挽针前摇音（`player_heavy_windup`），消除 `100ms` 静音空窗。
- **100ms 真实墙钟输入缓冲与轻量探针兼容（`godot/scripts/player_input_buffer.gd`）**：
  - 采用 `Time.get_ticks_usec()` 记录 `100_000 usec`（`100ms`）缓冲截止时间戳并在 `Engine.time_scale < 0.99` 顿帧期跨帧护持，彻底免疫 `Engine.time_scale = 0.05` 吞键；放宽 `skill_1` 在冲刺尾段、空中、挥空后摇与 C01 `attack_cancel_lock` 欠债期的入队缓冲（严守欠债还清后才出招），新增 `heal` 缓冲消费，并对全部读取字段使用安全 `player.get(...)` 判空以兼容轻量探针。
- **门禁验证与合同**：
  - 新增 `godot/scripts/crest_movesets_dive_validation.gd` 与 `.github/contracts/r6-crest-movesets-dive.yml`，本地通过 Godot 4.6.1 Headless 与 OpenGL3 Verbose 双模式全套实测（`crest_movesets_dive`、`melee_recovery`、`fragile_gate_crack`、`player_action_sfx_sync`、`player_action_buffer`、`seal_combat`、`ability_movement`、`player_melee_feedback` 全部 0 失败、0 `ERROR:`、0 退出资源泄漏）及 `contracts.py lint`、`test_contracts.py`、`build_ledger.py --validate`。

## 2026-12-06：《丝之歌》级双向主动挥砍拼刀、60Hz 墙钟受击微颤、46 物种受击帧解封与四档重量材质解耦（Wave A R6-1 / C01·B01·S02）

- **双向主动挥砍拼刀（Blade Clash Parry）与精准格挡反震升级**：
  - 新增 `godot/scripts/combat_blade_clash.gd`，联动 `godot/scripts/enemy_actor.gd`（玩家先结算 `take_hit`）与 `godot/scripts/enemy_attack_phases.gd`（敌人先结算 `try_damage_player`）双向拦截可格挡主动近战挥砍（`type in ["melee", "lunge", "combo", "vault", "dive", "retreat"]`，严格排除 `"guard"` 以 100% 保持 `front_guard` 盾防行为不变）：当双方有效锋刃框相交时按 `attack_execution_serial`（及 `combo` 分拍）触发拼刀化解，双方均零扣血；赋予玩家 `>=0.18s` 接触免伤保护、`+12` 绯丝回复（受 `max_energy` 封顶）、地面 `-dir * 210 px/s` 微弹退，空中/下劈拼刀给予 `vy = -420 px/s` 托举并刷新 `air_jump_available = true` 与 `dash_cooldown <= 0.08s`；轻/中型怪中断当前招式进入 `0.28s` 弹开硬直（`280 px/s`），重型怪与 Boss 不硬中断招式而累积 `apply_stagger(0.45)` 破势值；在 `player.feel != null` 守卫下触发 `feel.hitstop(80.0, 0.04)`、镜头微推、交点象牙白/鎏金双十字大火花 `BladeClashSpark` 以及 `1.8s` 内按 `+2` 半音阶爬升的清脆金铁交鸣音。
  - 升级 `godot/scripts/player_damage.gd` 中 `bell_guard` 精准格挡：成功精准格挡近战攻击时，对攻击方敌人施加 `-attack_dir * 240 px/s` 反震击退与 `apply_stagger(0.55)` 破势冲击。
- **卡肉期 60Hz 真实墙钟受击微颤（Hit-Shake）与瞬态刀弧/火花墙钟推进**：
  - `godot/scripts/enemy_actor.gd` & `godot/scripts/enemy_lifecycle.gd`：受击瞬间记录 `Time.get_ticks_usec()` 真实墙钟起点并按需开启 `set_process(true)`（微颤与挤压结束后立即关闭 `set_process(false)` 保持零常驻开销），无视 `Engine.time_scale = 0.05` 顿帧缩放驱动 `60Hz` 交替阻尼方波微颤 `±(6.0 / 4.5 / 3.0 / 2.2)px` 叠加至 `sprite.position`。
  - `godot/scripts/player_contact_art.gd` & `godot/scripts/player_blade_arc.gd`：前 `35ms` 增强十字锐闪，受击火花按真实墙钟推进生命周期，并在进入命中顿帧首帧将 `PlayerBladeArc` 推至高光 `cel 2`，彻底消除卡肉时刀弧停在半途的迟滞感。
- **全 46 物种手绘 `hurt` 受击帧解封、四档重量分层与物种材质声画解耦**：
  - `godot/scripts/enemy_actor.gd`：解封 `original_visual` 手绘生物的非霸体 `hurt` 受击姿态，配合 `frame_fit` 脚底锚点与 `80ms` 瞬态受击挤压 `Vector2(0.91, 1.09) -> Vector2.ONE`（固定炮台 `stationary` 保持刚体底座不变）。
  - `godot/data/original_creature_combat.json`、`godot/scripts/enemy_commands.gd`、`godot/scripts/level_residents.gd`：为全部 46 种原创生物补齐四档 `weight_class`（`light 390` / `medium 290` / `heavy 85` 轻霸体 / `colossus 0`）与四类 `body_material`（`flesh` / `chitin` / `armor` / `crystal`）；飞行怪受上下劈附加衰减垂直冲量且不破坏悬停回归，6 大 `colossus` Boss 常规受击 `0px` 纹丝不动、仅在 `apply_stagger` 破防瞬间滑退 `~28px`；受击/死亡音效优先按物种 `body_material` 路由并迸射 4 颗受 `combat_visual_policy` 预算管控的材质飞屑 `EnemyHitChips`。
- **门禁验证与实机回归**：
  - 新增 `godot/scripts/blade_clash_hit_physics_validation.gd` 与 `.github/contracts/r6-blade-clash-hit-physics.yml`，并在本地 Godot 4.6.1 `--headless` 与 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy --verbose` 双模式下通过新增套件及 `melee_recovery`、`enemy_lifecycle_regression`、`enemy_atlas_integrity`、`enemy_hit_feedback`、`enemy_frame_fit`、`expanded_character_motion`、`player_melee_feedback`、`player_basic_attack_vfx`、`combat_visual_budget`、`seal_combat` 全套门禁与 `contracts.py lint` / `test_contracts.py` / `build_ledger.py --validate` / `check_binary_budget.py`。

## 2026-12-06：《丝之歌》级精锻寒铁绯丝线轴纹章、尖拱/黄铜菱形战具镶座与极简呼吸微章 HUD 重铸（WP-R5-6 / U01·U03）

- **左上角：双层八角铆钉寒铁契印护符座 + 旋转缠绕绯丝线轴鼓轮（Silk Spool）+ 浮雕骨针面具与捻丝导槽**：
  - `godot/scripts/pilgrimage_chrome.gd`、`godot/scripts/interface_hud.gd`、`godot/scripts/pilgrimage_interface.gd`：重铸 `kind = "hud"` 为包覆 `hud_crest` 的双层八角铆钉寒铁银环护符底座、顶部与侧翼哥特尖刺、右向延伸的骨针挂架横梁，以及下方联动 `energy / max_energy` 缠绕 `0..6` 圈绯丝的**旋转精雕丝轴鼓轮（Silk Spool）**与黄铜导线眼（丝量增减时触发 `0.24s` 阻尼转轮动画，满血满丝稳态与减动效模式下严格 `has_active_motion() == false`、零额外重绘）。
  - `kind = "health"` 为每枚生命骨针面具叠绘挂钩、立体投影、象牙斜切浮雕受光面、寒铁针眼镶圈与绯丝穿引高光暗影；`kind = "thresholds"` 与透明底 `thread_bar` 共同构成双层银铁导槽包裹的多股捻合绯丝亮芯与金属菱扣阈值刻度，`healing_status` 去除深灰底框改为无框精刻提示。
- **左下角：拔除直角深灰 `StyleBoxFlat`，重铸哥特尖拱丝印座 & 45° 精锻黄铜菱形机械镶座 + 跑动隐退微字**：
  - `godot/scripts/interface_hud.gd` & `godot/scripts/pilgrimage_chrome.gd`：将 `tactical_cards[0..3]` 的 `"panel"` 统一覆写并保持为全透明 `StyleBoxEmpty`，按槽位在 `kind = "tactical"` 中分化绘制手作金属镶座——主动丝技槽（`0..1`）为**哥特尖拱寒铁丝环纹章座**，战具槽（`2..3`）为 **45° 精锻黄铜菱形机械镶座（Rhombus Socket）**，激活且就绪时点亮双圈鎏金刻线与四向针芒，键位/余量嵌于右下斜切黄铜小铭牌，名称居中浮于柔和羽化暗影带之上。
  - `tutorial_hint` 严格保持 `.visible` 与文本契约不变，在离开首庭前 3 个教学房后，于跑动、挥砍或交战期间通过 `modulate.a` 平滑退隐至 `0.12`，静立休憩时回升至 `0.48` 温润微字。
- **右下角：拔除 4 枚巨型灰框工程按钮，化为《丝之歌》式 12px 极简呼吸金属微章**：
  - `godot/scripts/pilgrimage_button.gd` & `godot/scripts/interface_hud.gd`：为 `quick_actions` 4 枚按钮启用 `hud_medallion` 模式（`TYPE.CAPTION = 12px`、全透明 `StyleBoxFlat`、左侧 12px 精雕菱形微章——骨针印/行囊扣/罗盘星/调音钟 + 纤细暗金微章托线），严格保留 `self_modulate.a` 紧凑契约（`0.70 / 1.0`）不变，在跑动与战斗中将 `quick_actions.modulate.a` 平滑呼吸收敛至 `0.26`，靠近钟龛/工匠休憩、悬停聚焦或刚关闭面板时平滑浮现至 `0.88`。
- **门禁验证与实机回归**：
  - `godot/scripts/ui_world_integration_validation.gd`：增补 `r5_filigree_spool_sockets_and_medallions` 校验丝轴缠丝圈数与稳态零重绘、`tactical_cards` 全透明 `StyleBoxEmpty` 去灰框与槽位就绪态、`tutorial_hint` 跑动 `0.12` / 静立 `0.48` 呼吸退隐，以及 `quick_actions` 12px 微章在跑动 `0.26` 与钟龛休憩 `0.88` 间的平滑切换。
  - 本地通过 `test_ui_text_colors.py`、`test_ui_type_scale.py`、`test_ui_spacing_scale.py`、`audit_ui_translations.py`、`check_font_coverage.py`、`audit_export_contents.py`、`build_ledger.py --validate` 全部静态门禁及 Godot 4.6.1 `ui_world_integration`、`ui_redesign`、`page_type_scale`、`ui_text_order`、`input_prompt`、`first_court_experience`、`run_heal_hud_contract.py` 实机套件（`0` 报错）。

## 2026-12-06：六章胶片级 S-Curve 2D 调色与柔光辉映及角色/NPC/敌怪环境色温与近光源暖金轮廓光（WP-R5-5 / V01 / V04）

- **会话常驻 2D 胶片级后期调色与 Layer 0 柔光辉映（`godot/scripts/world_cinema_grade.gd`、`godot/scripts/main_level.gd`、`godot/scripts/world_region_loader.gd`、`godot/scripts/loader_region_state.gd`、`godot/scripts/loader_budgeted_prepare.gd`、`godot/scripts/world_passage.gd`、`godot/scripts/world_residency_inventory_validation.gd`）**：
  - 新增 `WorldCinemaGrade`（`extends WorldEnvironment`），仅在 `world_mode == true` 下挂载为 `PilgrimageWorld` 会话级常驻子节点，登记于 `world_region_loader.gd::SESSION_FIELDS` 并在 `loader_region_state.gd`、`loader_budgeted_prepare.gd::evict_budgeted` 与 `world_passage.gd::_freeze_current_region` 中与 `world_passage` 对齐豁免（保持 `region_state.gd` 97 项区域字段硬锁零改动，同步/异步切区、隐藏预建切换及管道终端取消回滚均不卸载、不污染 `LEVEL_HOST.META` 也不干扰通道隔离恢复）。
  - 采用 `Environment.BG_CANVAS` + `background_canvas_max_layer = 0`（不启用 `use_hdr_2d`，保持 `RGBA8` 回读契约），仅作用于世界层（Layer 0），确保 `ui_canvas`（Layer 1）与 `ColourAssist`（Layer 120）零串色；当 `host`、`region_root`、世界层画布隐藏或 `ui_canvas` 被重挂载到外部隔离 `SubViewport`（如 `validate_region_commit_pixels` 与设置页纯色采图夹具）时立即置 `environment = null` 零污染；暂停态测试夹具切区时确定性立即切换目标章预设，实机游玩在目标区域发布完成后以 `1.2s` 平滑插值；自动检测 `llvmpipe`/`softpipe`/`lavapipe` 软件光栅化器并关闭多遍高斯 `glow_enabled`（保留轻量 1D S-Curve LUT，硬件 GPU 完整开启柔光）；`reduced_flash` 无障碍模式下自动关闭 `glow_bloom` 并将 `glow_intensity` 收敛至 `<= 0.18`。
  - 为苔钟圣庭、铸雨渠、盐白圣所、断弦温室、黑曜朝圣道、无声王冠六章定制程序化 `256×1` `GradientTexture1D` 胶片 S-Curve 色彩分级 LUT（压深发灰暗部为丝绒深色暗阶、拉开中调层次并赋予暖金/铜蒸/羊皮/幽翠/烬紫/冷月高光柔肩）与多级柔和 `GLOW_BLEND_MODE_SCREEN` 微光外溢。
- **主角、视口内 NPC 与 46 种敌怪动态环境色温融入 + 近光源方向性暖金轮廓光（`godot/shaders/hit_flash.gdshader`、`godot/shaders/grounded_run_part.gdshader`、`godot/scripts/thread_doll_run_presentation.gd`、`godot/scripts/world_atmosphere_motes.gd`）**：
  - 在 `hit_flash.gdshader` 与 `grounded_run_part.gdshader` 中融合 `tunic_hem_mask` / `part_uv_owned` / `rim_uv_owned` 边界保护并新增默认严格数学恒等的 `ambient_tint = vec4(1.0)`、`rim_strength = 0.0`、`rim_color`、`rim_dir`、`foot_shade = 0.0` 参数（默认态与透明/隐藏源像素零额外纹理读取短路，开启轮廓光时最多采样 2 次受保护邻域 alpha；独立单测夹具与跑步烘焙帧零误差，`flash_amount == 1.0` 仍 100% 输出纯白受击闪光，同步更新 `grounded_run_v1/build_receipt.json` 规范化源码摘要），并在 `thread_doll_run_presentation.gd` 中同步上下半身与双脚部件材质及脚踝旋转方向；在 `world_atmosphere_motes.gd` 中保持单体 `Main.tscn` 暗室/暗调章节轮廓光契约不变，在 `World.tscn` 下将主角轮廓光控制权无缝交予 `WorldCinemaGrade`（含暗室 `>= 0.24` 轮廓光保底）。
  - 轮廓透明边缘采样严格钳制于 `frame_region` 图集帧框内防止邻帧渗边，并按 `flip_h` 自动镜像水平受光方向；`WorldCinemaGrade` 按区域缓存钟龛（已点亮暖金 `r=360px` / 未点亮暗铜 `r=260px`）、`OpeningRouteLamps` 路灯（`r=210px`）、`SwitchbackBrazierBack` 火盆（`r=280px`）与跨章裂隙门（`r=240px`）光源锚点，以 `30Hz` 仅更新主角及视口内可见 NPC（`FriendlyFamilySprite` 懒挂独立 `ShaderMaterial` 并同步 `AtlasTexture.region`）与敌怪的环境色温融合、脚底接地微暗影及朝向光源一侧的暖金/绯光/裂隙青轮廓高光。
- **本地门禁与实机验证（Godot 4.6.1 Headless + Real-GL `opengl3` + Python 静态检查全绿）**：
  - Headless 回归套件通过（`suites=8 failures=0`）：`world_passage`（`131 checks` PASS）、`world_residency_inventory`（`checks=754 failures=0`）、`world_staged_build`（`checks=198 failures=0`）、`world_streaming`（`3231 checks` PASS）、`world_material`（`regions=6 checks=3261 failures=0`）、`world_neighbor_gameplay_live`（`checks=52 failures=0`）、`melee_recovery`（`checks=73` PASS）、`grounded_run`（`checks=20200 failures=0`）。
  - Real-GL (`opengl3`) 严苛像素锁与实机套件通过：`validate_region_commit_pixels`（`probes=10 failures=0`）、`validate_neighbor_gameplay_pixels`（`probes=6 failures=0`）、`player_idle_motion`（`checks=233 failures=0`）、`player_layered_idle`（`checks=214 failures=0`）、`enemy_hit_feedback`（`checks=623 failures=0 characters=46`）。
  - Python 静态门禁通过：`audit_export_contents.py`（`reachable=529 errors=0`）、`build_ledger.py --validate`（`LEDGER_FILES_OK`）、`contracts.py lint`（`errors=0`）、`test_contracts.py`（`OK`）。

## 2026-12-06：非对称无三角手绘板岩采样与六章墨线地表生态溢边系统（WP-R5-4 / V03 / W02）

- **三处字节级同步升级 `ROCK_SAMPLE_BEGIN..END` 与洞窟边缘无镜像无三角采样（V03）**：
  - `godot/shaders/world_rock.gdshader`、`godot/shaders/ink_cave_edge.gdshader`、`godot/shaders/passage_support.gdshader`：废除 `rock_stone` 内原奇偶双格镜像折叠（`1.0 - abs(mod(uv, 2.0) - 1.0)`）造成的 `1254px` 罗夏墨迹对称蝴蝶纹，改用零 `sin`/`cos` 纯代数哈希 `rock_hash2` 为每个网格生成确定性非镜像 UV 平移，配合三角波微幅扭曲与格边窄带 Hermite 双采样混合（`> 77%` 网格内部仅执行单次 `textureLod` 采样，兼顾硬件 GPU 与 CI Mesa `llvmpipe` 软件光栅化极速帧率），叠加基于亮度的深石隙环境光遮蔽（`crevice_ao`）与斜向手绘板岩层理暗脉（`dark_vein`）；三文件 `// ROCK_SAMPLE_BEGIN .. // ROCK_SAMPLE_END` 保持逐字节完全恒等。
  - `godot/shaders/ink_cave_edge.gdshader`：同步以纯代数无三角窄带双格错位采样替代原 `1536px` 水平镜像折叠，适度释放地面手绘石冠起伏（`max(silhouette_relief, 0.26)`）并在 `join_body` 过渡区按需平滑融入岩体采样。
- **新建六章专属手绘墨线地表生态与石脊溢边批绘系统（W02 / V03）**：
  - `godot/scripts/world_surface_foliage.gd` & `godot/scripts/level_scenery.gd`：新增零子节点、零 `Polygon2D`、零碰撞体的视口自适应 `512px` 分桶批绘器 `WorldSurfaceFoliage`，由 `level_scenery.gd:background_shade` 直接挂载于 `LEVEL_HOST.region_parent(level)`（保持 `ChapterTerrain` 直接子节点 100% 仅为 `StaticBody2D` 及流式地形像素一致性契约；后层 `SurfaceFoliageBack` `z = -1` 位于地形节点之后自然覆压 `1.4px` `WalkableContour` 直线并保留 `FIRST_COURT.edge_color` 契约，前层 `SurfaceFoliageFront` `z = 13` 稀疏轻掠角色脚踝），确定性生长六章手绘墨线地表生态（苔庭羽状蕨叶/三叶苔草/青苔卵石/铜铃残片/微光小伞菌、铸雨铆钉护板/六角螺母栓/排水格栅齿/破损铜管头/反光积水、书库卷角羊皮页/白蜡烛根/斜生盐晶簇/雕花压顶线脚、温室卷曲藤须/粉钟花苞/落瓣堆/盘根木节、黑曜柱状玄武岩碎齿/倾斜断戟残铁/余烬灰堆/焦黑石桩、王冠象牙细骨棘/银冠骨针/缠绕暗绯丝线）。
  - 严格接入 `DecorativeMotion` `30Hz` 节流与叠层/加载/死亡/减弱动态即刻冻结契约：主角在 `< 56px` 内高速跑过、冲刺或挥刃时，近身草簇、书页、花穗与绯丝以 `30Hz` 顺着移动方向自然压弯并阻尼回弹；远距静止态微风重绘自动节流至 `12Hz`（纯静态石铁桶零重绘）。
- **门禁扩充与全套实机回归验证**：
  - `godot/scripts/world_rim_validation.gd`：新增三文件 `ROCK_SAMPLE` 字节恒等、零三角函数与无镜像随机采样契约检查、`ChapterTerrain` 纯 `StaticBody2D` 子节点与六章地表生态零 `Polygon2D`/零碰撞体/斜坡法线对齐校验，以及玩家冲刺掠草弹性压弯与 `DecorativeMotion` 地图叠层/减弱动态冻结单元测试。

## 2026-12-06：远景去雾消接缝、全游 20 钟龛/25 NPC 手绘建筑剧场与 1.36x/1.52x 柔焦掠屏最前景（WP-R5-3）

- **远景去灰雾、消除平铺网格线与中远景 36 件 `decor_atlas` 语义归位（`godot/scripts/flat_map_art.gd`）**：
  - 修正 `PaintedBackdrop` 的 `scale_value` 与 `origin`，同时覆盖横纵全视口 `parallax_reach`（严格保持 `tile.y >= 960` 且 `scale <= 1.25`），并在内联 Shader 中引入 `0.5 * TEXTURE_PIXEL_SIZE` 半纹素安全钳制、收窄上下边缘暗带至 `0.018`，以深邃对比曲线替代原先冲淡手绘原画的 `0.60` 死灰乘法，彻底根除温室等章节的水平暗色接缝带与糊墙纸雾感。
  - 为六章全部 36 件 `decor_atlas.png` 资产建立天顶悬吊、落地基座与墙面构件三类语义锚定规则，消除 7% 矩形切边水印感并融入章节空气透视剪影色温。
- **20 座钟龛与 25 位 NPC 厚重手绘建筑微缩剧场（`godot/scripts/world_sanctuary_diorama.gd`、`godot/shaders/sanctuary_prop.gdshader`）**：
  - 零新增区域贴图（100% 复用已预热驻留的 `decor_atlas.png`、`platform_atlas.png` 与常驻 `original_interactables/atlas.png`，`ART.textures` 增量为 `0`），在不改动任何 `SavePoint` / `NPC` `Area2D` 子节点与 `Landmark_silent_throne`（`z=-84`）的前提下自动探测支撑台边界与顶棚高度（自动适配圣所扩容坐标）：
    - `SanctuaryBackstage`（`z=-14`）：以 `gate_open` 古藤红结哥特石拱门框套叠六章高清主祭坛、哥特满书大书柜、双铁链大吊钩天车、法兰竖管、绯红战幡与白骨圣座；
    - `SanctuaryFurnishings`（`z=-11`）：按铁匠/学者/园丁/商贩/守望者身份布置滴蜡包铜木箱 `chest_closed`、四烛法典诵经台、暖铜灯木长椅 `rest_root`、花坛与顶部手绘主吊灯 `decor[5]` 及入顶锁链；
    - `SanctuaryCarpets` & `SanctuaryWarmGlow`（`z=-1`）：铺设雕花石阶垫台、垂出石沿 `11.5px` 的绯红鎏金流苏织锦地毯、融蜡暖烛簇及共享静态 `BLEND_MODE_ADD` 柔暖光池。
- **`1.36×` / `1.52×` 巨幅手绘柔焦掠屏最前景（`godot/scripts/world_foreground_occluders.gd`、`godot/shaders/foreground_defocus.gdshader`）**：
  - 以普通 `Node2D` 挂入 `FlatMapArt`（死守直接 `Parallax2D` 子节点数 `== 3`），在视口裁剪下零动态子节点批绘 `z=16`（`1.36×` 跨房门洞 `445~555px` 压黑哥特巨柱/竖管/银骨刺柱 + 厅堂/圣所顶角双大铁钩、悬臂铜钟、残破挂幡、粉花藤幔、骨铃帘）与 `z=19`（`1.52×` 超近景四角柔焦剪影 + 低频散景浮光，严格遵守 `DecorativeMotion` 暂停/叠层冻结契约）；
  - `foreground_defocus.gdshader`（无 `hint_screen_texture`）严格钳制在单件 `region_uv` 内执行 5-tap 圆盘柔焦，压暗为 `8%~13%` 章节深丝绒墨色并勾勒微弱天光轮廓，同时在主角与视口内活跃敌怪周围 `155px` 平滑退让至 `0.18`，绝不遮挡落脚点与战斗预警。
- **回归验证（`godot/scripts/world_streaming_validation.gd`）**：
  - 增补 `FlatMapArt` 直接 `Parallax2D == 3`、全量钟龛/NPC 剧场与最前景遮挡层挂载、`region_texture_held == 3` 及零 `terrain_atlas.png` / `rock_mass_large.png` 驻留校验；通过 Godot 4.6.1 Headless 12 项区域/视差/材质/体验回归套件、Real-GL `combat_visual_budget` 与 Python 静态审计门禁。

## 2026-12-06：全游悬浮路牌视觉降噪、黑曜铸铜地碑与敌怪运行时圣所巡逻结界（WP-R5-2 / U01 / A01 / E01）

- **跨区路牌与近距交互提示去噪重铸（`godot/scripts/world_wayfinding.gd` & `godot/scripts/scene_history_prop.gd`）**：
  - 完整保留 `DISTANT_SIGN_ALPHA == 0.63`、`compact_hud` 远距/近距 `self_modulate.a` 契约、`INTERACTION_REACH == 150.0` 及 `nearby` 路由选择语义，所有 `draw_string` 颜色严格引用命名调色板常量。
  - 对 `physical_sign`（跨区石碑/壁挂牌/灯牌）：移除 `-266px` 通天悬空长链、荧光绿底半透明大框与下坠 `+39px` 挂锁，将 `_sign_center()` 下沉至贴地基座与短壁托高度（`stone = -28`、`wall = -36`、`lantern = -44`，配 `16px` 精短铸铁托架），牌面收敛为斜切八角黑曜石底 + 旧古铜细镶边微雕地碑，门锁/能力微章内嵌于碑体右上斜角；实机远距（`>135px`）温润哑光收敛、走近（`<115px`）平滑提亮，无 `player` 的单测夹具维持满亮度。
  - 对非实体门牌交互物（钟龛/NPC/拉杆/试炼钟/证物/结局门）：近距不再绘制半空 `_housing` 背景灯箱，统一由唯一选中的 `Caption` 在 `y = -66` 呈现单行暗丝绒古铜细线胶囊签条（内嵌微雕语义纹章与距离渐显曲线）。
  - 证物交互去重：当父节点为带 `InspectionCaption` 的 `HistoryProp` 时，`Wayfinding/Caption` 自动避让不叠画第二块文本框；同步将 `scene_history_prop.gd` 的 `InspectionCaption` 精修为同款黑曜古铜胶囊细签并收敛对焦角标，保持选中时 `inspection_caption.visible == true` 与子节点索引契约。
- **能力封门提示半径收紧与单屏互斥（`godot/scripts/ability_gate_sign.gd`）**：
  - 将 `NEAR` 由 `180.0` 收紧至 `112.0`（保留 `85.4px / 98.5px` 近距触发契约），远距态由大号亮色圆牌改为嵌于门石的低调暗古铜封印浮雕（`r = 11, alpha = 0.42`）。
  - 新增近距互斥 `is_caption_suppressed()`：当 `host.interaction_target() != null` 时仅微亮门石铜印而不弹出文字胶囊，确保任意时刻同屏绝不出现双提示框互叠。
- **敌怪运行时圣所与 NPC 巡逻结界（`godot/scripts/enemy_placement.gd`）**：
  - 新增 `collect_sanctuary_anchors()` 与 `clip_patrol_bounds_to_sanctuary()`（自动兼容 `world_narrative` 迁徙态 NPC 当前区域坐标，排除首领、试炼敌与工房练习靶，保持离线 T03 搜索预筛等价检验不变）：扫描同层（`|dy| < 110px`）的 `save_points` 与 `npcs`，将地面与飞行敌怪（含 `±100px` 飞行外扩补偿）的平台巡逻区间裁剪在钟龛 `260px` 与 NPC `220px` 结界之外，并对回退落点施加结界避让权重；单测小夹具近距出生点自动安全降级不反转区间、不偏移手填出生坐标。
- **回归验证增补（`godot/scripts/interaction_targeting_validation.gd`）**：
  - 增补贴地黑曜铸铜地碑锚点高度、`HistoryProp` 单签条避让、`AbilityGateSign` `112px` 半径与活跃交互目标互斥、以及地面/飞行敌怪 `260px/220px` 圣所巡逻结界与近距小夹具不反转回归断言。

## 2026-12-05：大黄蜂级凌厉攻移手感重塑——解放挥砍移速、24px 杂技台沿翻越、Swift-Step 疾奔远跳与快针斜冲下劈（WP-R4-6）

- **分层解放挥砍移速与锐化主角加减速变向曲线（`godot/scripts/player_controller.gd`、`godot/scripts/character_ground_motion.gd`）**：
  - 移除 `attack_timer > 0` 期间一刀切 `0.45x` 的全局强刹锁：空中普攻 `attack_1` 保持 `1.00x` 全速空中控向并完整继承 Swift-Step 远跳的 `1.22x` 水平惯性，空中重挥 `attack_2` 维持 `0.82x`；地面跑动普攻 `attack_1` 保持 `0.88x`（`250.8 px/s > 142.5`），彻底修复连续跑砍第 2 刀跌破 `run_attack` 速度阈值退回立定挥砍的断档问题；松开方向键挥砍时干脆收步并在台沿无支撑处自动止步防坠崖；地面 `attack_2` 维持 `0.55x`，主动丝技与 `hook_throw` 严守原 `0.45x` 位移契约。
  - 在 `character_ground_motion.gd` 保留敌怪与旧契约共用的 `GRAVITY = 1850.0`、`ACCELERATION = 9.5` 与 `approach_speed` 不变；合入三期 `#856` 后以其已上线的主角曲线（地面 `ACCEL 11.5 / DECEL 9.6 / TURN 16.5`，空中 `10.5 / 9.8 / 13.5` 与顶点 `1.12x`）为唯一基线，R4 的 `PLAYER_*_START / STOP` 仅作同值别名（满足 `TURN > START > STOP` 偏序），挥砍、疾奔与斜冲分支统一走 `approach_player_speed`，六区路线 `six_region_route_redesign` 零擦阶回归。
- **`4..24px` 零逃课杂技台沿自动翻越（Ledge Mantle）与翻台跳（Vault-Hop）（`godot/scripts/world_platform_body.gd`、`godot/scripts/player_traversal.gd`）**：
  - 在 `world_platform_body.gd` 对 `collision_role in ["wall", "ungrippable_wall", "ceiling"]` 写入 `ledge_mantle_disabled = true`，与 `one_way`、`phase_gate`、能力封门及 `wall_sliding` 状态共同构成防逃课门禁隔离带，确保单跳峰值高度（`130.3px`）与全图能力门禁、爬墙工坊 100% 零逃课。
  - 在 `player_traversal.gd` 实现 `try_ledge_mantle` 与 `update_ledge_mantle`：当主角在空中（`velocity.y >= -220.0`）朝合法实心台沿推方向键、脚底低于台顶 `4.0..24.0px` 且目标站位 `(x + dir * 14, ledge_top_y)` 通过完整碰撞盒 L 形扫掠与形状净空校验时，触发 `0.095s` 丝滑弧线翻越上台；翻越窗口内按 `jump` 立即衔接轻盈向前的 Vault-Hop 翻台跳。
- **冲刺无缝转 `1.22x` 疾奔（Swift-Step）、惯性远跳与地面冲刺尾段纵跃（`godot/scripts/player_controller.gd`、`godot/scripts/player_animation.gd`）**：
  - 当 `thread_dash` 解锁且冲刺收尾持续按住同向方向键并在地面（或 `0.10s` 着地宽限内触地）时，无缝进入 `1.22x`（`347.7 px/s`）`swift_stepping` 疾奔（不按冲刺裸跑严格保持 `285.0 px/s`，中性松键冲刺退出严格 `<= 0.55x`）；疾奔期间仅绕髋关节旋转分层节点 `grounded_run.body` 微前倾 `7.5°`，不触碰 `player.sprite` 变换与落地像素锁。
  - 从 `swift_stepping` 起跳或在地面冲刺最后 `0.05s` 按跳取消冲刺尾段（Dash-Jump）时，垂直起跳初速严格保持 `-710.0`（零增垂直跳高），赋予并全程保持 `1.22x` 水平远跳动量（跨距提升约 `+22%`）；同步将 `dash_cooldown_time` 微缩至 `0.48s`。
- **同帧跳砍修复、`0.28s` 快针三连、三大取消窗、斜下突刺下劈、`"pogo_bell"` 合流与受击早立回（`godot/scripts/player_attack.gd`、`godot/scripts/player_input_buffer.gd`、`godot/scripts/player_controller.gd`）**：
  - 修复同帧 `Jump + Attack` 在 `move_and_slide()` 前误读旧 `is_on_floor() == true` 吞掉空中 `thorn_downstrike` 的隐性缺陷；将普攻 `attack_1` 提速至 `0.28s`（`windup = 0.035s, active = 0.125s, recovery = 0.120s`，保留 `hook_throw = 0.42s` 与 `action_buffer_time = 0.10s` 不变），新增 `combo_step (0/1/2)` 连斩半音阶音高爬升（伤害不变）。
  - 在严守 C01 `attack_cancel_lock` 攻速锁的前提下打通三大取消窗：无缓存指令时后摇反方向立即转身取消、普攻真命中敌怪后 `windup + active * 0.65` 提前开放 `dash`/`bell_guard` Hit-Confirm 撤步取消、`attack_pogo_paid` 成立时立即开放 `dash`/`jump` 取消且不提前清零 `attack_timer` 保留单挥双杀；普通受击保持 `hurt_timer = 0.35s` 无敌契约不变，在最后 `0.15s` 提前向移动/跳/冲/普攻开放无敌立回（主动丝技与战具仍严守 `hurt_timer <= 0`）。
  - 新增空中 `aim_down + move_left/right` 斜下突刺下劈（`Vector2(sign * 0.55, 0.835).normalized()`，单按 `aim_down` 保持正交 `Vector2.DOWN`，有效帧首帧赋予 `>= 1.15x` 斜冲动量并将判定中心前移 `+24px`），并在 `try_hazard_pogo` 后新增 `try_bell_pogo` 原生支持 `"pogo_bell"` 悬空钟舌/花苞零丝能弹跳。
- **合入 `origin/main`（三期 `#856`/`#857`）冲突消解与轻量探针安全读取（`godot/scripts/player_input_buffer.gd`、`godot/scripts/player_attack.gd`、`godot/scripts/player_animation.gd`、`godot/scripts/player_traversal.gd`）**：
  - 守住三期铁律：初始待机同步不覆盖 manifest `sprite_base_scale = (0.66, 0.66)` / `sprite_base_position.y = -58.08`；60Hz 满按单跳峰高 `142.24px`（`[140.5, 142.4]`）；空中缚丝起手抹平上升速度且回血不追加 `extend_hitstop`；平砍反冲保留 `guard_timer` / `wall_jump_lock` / `ui_input_locked` 守卫与 `200 px/s` 后退上限（翻越期间同样丢弃）；`ability_movement_validation.gd` 与 `melee_recovery_validation.gd` 末尾统一 `RETIREMENT.retire_tree(root)` + 流缓存追踪清理 + 释放 `root` 子节点 + `await RETIREMENT.drain(self)`。
  - 冲刺尾速改由三期 `was_dashing` 收尾统一裁定（同向疾奔 `min(1.25x, 1.22x)`，中性 `0.55x`）；台沿翻越复用三期 `_is_excluded_gate_or_fragile` 门禁并在翻越期间暂停顶头/冲刺台阶修正与墙郊狼计时。
  - `play_attack_swing_sfx`、`can_cancel_attack_for`、`cancel_attack_recovery`、`start_dash`、`can_start_action`、`start_attack` 等辅助函数对 `combo_step`、`last_attack_pitch_mult`、`attack_hit_confirmed`、`ledge_mantle_timer`、`EARLY_HURT_RECOVERY_TIME` 等 R4 新字段一律 `player.get(...)` / `in` 判空回退，修复 `player_action_sfx_sync` 中 `SwingSelectionProbe`（纯 `Node` 替身）触发的 `Invalid access to property 'combo_step'` 脚本崩溃。
- **专项回归与全量门禁验证（`godot/scripts/ability_movement_validation.gd`、`godot/scripts/melee_recovery_validation.gd`）**：补充 R4 挥砍移速解放、连续 `run_attack`、台沿防坠、Ledge Mantle / Vault-Hop 与门禁防逃课、Swift-Step 疾奔远跳与冲刺尾段纵跃、同帧跳砍修复、`0.28s` 三连快针、三大取消窗、斜下突刺下劈 + `"pogo_bell"` 及受击无敌早立回实机物理断言，并跑通全部 20 项 Godot Headless / Real-GL / `--software-gl` 套件与 Python 静态审计门禁。

## 2026-12-05：复活 6 帧手绘针姬普攻弧光、加色针锋拉丝残影与十字锐闪受击瞬态（WP-R4-5 / V04）

- **复活尘封 Row 1 手绘普攻新月弧光与契印加色拉丝（`PlayerBladeArc` + `blade_arc.gdshader`）**：
  - 新建 `godot/shaders/blade_arc.gdshader`（`render_mode blend_add, unshaded;`）与 `godot/scripts/player_blade_arc.gd`，在 `godot/scripts/player_effects.gd` 的 `spawn_attack_vfx(&"attack_1")` 中接线激活。
  - 将 `PlayerBladeArc` 作为 `Player` 下唯一懒挂载常驻复用 `Node2D`（`z_as_relative = false, z_index = 60`），不挂入 `AnimatedSprite2D`（严守 `sprite.get_child_count() == 0`），不分配 `Line2D`，不进入 `ACTION_TRACE_GROUP`、`SECONDARY_GROUP` 或 `CONTACT_GROUP`，且在 `idle` / `settle` / `anticipation` 及遍历重置时立即归零隐藏，确保待机像素零污染。
  - 直接采样 `res://assets/vfx/player_contact/player_contact.png` Row 1（`y = 192`，6 帧 `192×192` 手绘新月弧光），按 `player._attack_size()` 与攻击延伸距离自适应 `116~138px` 弧幅，支持左/右/上劈/下劈及空中斜下突刺任意角度对齐，并随连击奇偶拍交替翻转 `arc_sign`（`+1 / -1` 上撩与下斩交替）；叠加象牙白外刃（`#fffaf0`）向当前契印主色（绯线 `#ff3b56` / 铜钟 `#ffd275` / 盐白 `#dce8ff`）平滑过渡，内弧以预分配缓冲叠绘 `18ms` / `36ms` 双滞后拉丝残影与针尖寒芒星点，于 `0.15s` 内干脆收束；`reduced_flash` 开启时锁定静态 cel 3（`alpha <= 0.40`）并关闭高亮闪白。
- **重铸 `paint_contact` 四层凌厉受击瞬态与 `SkillSlash` 加色核心锋刃（`player_contact_art.gd`）**：
  - 在 100% 保持 `ReceiverContact` / `ContactNick` 的 `length = 11 / 17 / 20`、`z_index = 80`、`age < 0.16`、`CONTACT_GROUP` 预算与锚点方向契约不变的前提下，为 `paint_contact` 挂载共享静态 `BLEND_MODE_ADD` 材质并零数组 GC 叠绘四层瞬态：`0~35ms` 针锋十字闪裂（主光裂 `length * 3.4` 象牙白核 `#fffef2` + 绯红羽边 `#ff3e55`、垂直副芒 `length * 1.6`）、放大至 `length * 2.8`（小怪 `48px` / Boss `56px`）的 Row 2 手绘受击星爆、`0~75%` 寿命沿打击方向微压扁的弹性椭圆空气波纹（半径 `8px -> length * 2.4`，线宽 `2.2px -> 0.5px`）及 4 道解析飞溅针芒火星；`reduced_flash` 分支严格回退为无加色静态 Row 2 cel 3（`alpha <= 0.46`）。
  - 在 `SkillSlash._draw()` 同步叠绘一层加色核心锋刃提亮，兼容三期强化重斩（`cleave` / `bell_pressure` `1.12x~1.22x` 暖金缩放）与 `crosscut` 对称前后双斩镜像，严格维持 `secondary_units == 2`、`z_index = 60` 及 `reduced_flash` 下 `region_rect.position.x == 576`、`modulate.a <= 0.35` 契约。
- **验证门禁（Godot 4.6.1 Headless + Real-GL OpenGL3 + Python 静态检查）**：
  - 扩充 `godot/scripts/player_basic_attack_vfx_validation.gd`，覆盖普攻 6 帧 Row 1 弧光推进、`0.15s` 收束、任意斜角对齐、连击奇偶 `arc_sign` 翻转、单节点常驻复用、`reduced_flash` 静态 cel 3 降闪锁、`idle` 零像素隐藏断言，以及退出前 `audio_retirement` 音频排空与静态材质缓存释放（OpenGL3 Verbose 0 资源/实例泄漏）。
  - 本地通过 `player_basic_attack_vfx`、`player_contact_art`（Headless + Real-GL）、`player_melee_feedback`、`seal_combat`（Real-GL）、`melee_recovery`、`player_action_sfx_sync`、`combat`、`player_idle_motion`（Real-GL）、`player_layered_idle`（Real-GL `checks=214`）、`combat_visual_budget`（Real-GL）、`secondary_visual_budget`（Real-GL），以及 `audit_export_contents.py`、`build_ledger.py --validate`、`contracts.py lint` 全部 0 失败。

## 2026-12-05：前景视差纯黑剪影画框、解析丝绒暗角、六章斜射体积光柱、加色通透光晕与动态脚底接触投影（WP-R4-4 光影与构图纵深升级）

- **前景纯黑视差剪影画框与丝绒舞台暗角（`godot/scripts/world_foreground_frame.gd`、`godot/shaders/stage_vignette.gdshader`）**：在 `level_scenery.gd::background_shade()` 中为 `region_parent` 挂载非 `CanvasLayer`、非 `Parallax2D` 的普通 `Node2D` 前景构图节点 `WorldForegroundFrame`（保持 `FlatNearEdges` 与隐藏分帧构建契约零回归）：
  - 在 `z_index = 18`（绝对 Z，低于 `z=20` 交互提示与 `z=100/110` 危险预警）按相机世界视口批绘六章主题纯黑视差剪影（顶边 `1.28x`、底边 `1.34x` 水平视差），采用 `#05070a`（`a=0.90`）深墨内核与 `#080c12`（`a->0.0`）外沿双层羽化消除生硬剪纸边；当角色距屏幕顶/底边缘小于 `135px` 时，该侧剪影透明度平滑退让至 `0.20`，保障低位落脚点与顶边跳跃视野清晰；
  - 在子层 `StageVignette`（`z_index = 24`）使用无 `hint_screen_texture` 的纯解析着色器绘制四角丝绒舞台暗角，保持屏幕中心 `62%` 区域完全透明（`a=0.0`），四角柔和过渡至各章极暗丝绒色偏（`0.37~0.44`），并在降闪模式与无相机单测下安全自适应。
- **六章斜射体积光柱、双层柔焦浮尘与受击瞬态环境光池（`godot/scripts/world_lighting_atmosphere.gd`、`godot/shaders/volumetric_god_ray.gdshader`）**：
  - 按 `map_rooms[*].layout_rect` 确定性生成每房 `1~3` 道视口裁剪斜射体积光柱（`render_mode blend_add, unshaded`）：中景主光柱位于 `z_index = -6`（穿行于背景前、平台与角色后），前景穿光轻吻雾带位于 `z_index = 14`（`22%` 强度包裹穿过光束的角色），配置苔庭翡翠暖金（`+18°`）、铸雨冷青雨雾对撞炉火橙（`-14°`）、盐白高窗象牙书尘（`+22°`）、温室翠金透叶光（`+15°`）、黑曜风切赤烬裂隙（`-24°`）与王冠冷月银白顶光（`+6°`）六套色温；
  - 集成双层 `32x32` 径向柔焦加色微尘光斑（远景 `z=-81`、近景 `z=14`）、环境点光池（钟龛与黑曜火盆暖晕）及 8 槽预分配零 GC 战斗受击瞬态光池（只读观察 `combat_contact_decoration` 命中点绽放 `90ms`、`96px` 半径加色柔闪，不占用二级/接触预算组）；全量动态相位统一受 `DecorativeMotion` 暂停/Overlay/读盘/死亡/低动效零漂移冻结管控，并在 `CaveSight` 暗房开启时自动将天光束衰减为 `0`。
- **存量光源升级通透加色混合（`godot/scripts/shrine_presentation.gd`、`godot/scripts/first_court_presentation.gd`）**：为全六章 20 座钟龛的 `ShrineWarmth` / `FirstBellWarmth` 与开局路线 4 盏 `PathLamp` 的唯一 `Sprite2D` 子节点挂载共享静态 `CanvasItemMaterial`（`BLEND_MODE_ADD`），在严格保持节点名、`z_index`、子节点数（`PathLamp.get_child_count() == 1`）与落座前后亮度递进契约的同时，消除暗石底上的 Alpha 脏灰混色。
- **零侵入动态脚底接触投影与门禁扩展（`godot/scripts/world_contact_shadows.gd`、`godot/scripts/level_scenery.gd`、`godot/scripts/parallax_layout_validation.gd`）**：不在 `Player.tscn` 或 `EnemyActor` 内挂子节点（保护 `160x160` 静立像素锁与独立受击舞台），统一在世界层 `z_index = -1` 批绘 `64x32` 柔边深墨接触椭圆影；主角着地贴合 `get_floor_normal()` 坡度，腾空通过 `220px` 向下射线定位下方落台并随高度平滑缩小淡出，同时对视口内敌怪/首领/NPC 按体型与悬空高度安全绘制地面接触投影；在 `parallax_layout_validation.gd` 增补六章前景画框视差比、贴边退让、体积光冻结与接触影高度衰减回归断言。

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

## 2026-12-05：R4 全图平台 100% 物理承重锚定、六区去绿苔岩壁、竖直封门/裂纹易碎地与滑轮配重升降笼精装（WP-R4-2）

- **全图独立平台 100% 物理承重锚定系统（`PlatformStructuralSupports`）**：
  - 新建 `godot/scripts/platform_structural_supports.gd`（`z_index = -7`，带 256px 视口量子裁剪与跨进场静态几何缓存，零碰撞体），在 `godot/scripts/level_region_build.gd:finish_region_geometry()` 统一挂载至 `LEVEL_HOST.region_parent(level)`，100% 兼容同步/异步分帧构建（`world_staged_build`）与平台流式驻留（`world_platform_streaming`）。
  - 复用 `cave_rim_geometry.gd` 512px 空间网格对 `cave_world.solid_rects`、`terrain` 地面与下层平台确定性探测，将全部独立可站踏板分为四类六区专属承重语法：近侧壁 `<= 190px` 45° 重型牛腿斜撑（雕石拱托、铆接工字三角撑、哥特飞扶壁托臂、斜生盘根拱腋、锻铁尖刺托架、弯骨拱肋）、近地面/下层厚台 `<= 280px` 带柱础与柱头的双立柱石墩/栈桥排架、近穹顶 `<= 380px` 双股吊链/绞股藤索/黄铜悬杆/绯丝骨链、高空竖井心 `> 380px` 向上渐隐入顶雾悬索（alpha `0.78 -> 0.0`）配后壁暗影拱托，彻底消灭悬空反重力板。
- **六区岩壁去绿苔材质转译、竖直岩壁收口与地形底裙羽化**：
  - `godot/scripts/world_rock_material.gd`、`godot/shaders/world_rock.gdshader`、`godot/shaders/ink_cave_edge.gdshader`：严格保持 `// ROCK_SAMPLE_BEGIN .. // ROCK_SAMPLE_END` 采样块一字节不变且保留 `INK_ROCK`、`TINTS[theme]` 与原生 `tile_size`，在 `ROCK_SAMPLE_END` 之后新增纯算术哈希无超越函数的 `biome_noise()`、`uniform int biome_mode` 与 `remap_biome_stone()`（消除软件 GL 光栅化下的高频 `sin`/`pow` 瓶颈与透明边缘冗余采样），将共享底图烤死的绿苔通道平滑转译为铸雨青铜铁锈与竖雨湿光、盐白书库象牙石灰岩结晶、温室腐殖树皮与鲜苔、黑曜冷灰玄武与暗烬细脉、无声王冠骨瓷冷蓝暗脉，并在 `join_body` 处保持本体与边缘色值无缝衔接。
  - 新建 `godot/scripts/cave_vertical_wall_dressing.gd`（`z_index = 13`，带 256px 视口量子裁剪与静态边缘缓存），提取 `cave_world.solid_rects` 暴露在空气侧的垂直切边，绘制六区块石叠涩、铆接护板、壁龛线脚、缠壁藤根、柱状玄武岩棱与浮雕骨柱及转角压石，在不触碰 `VisibleRockMass` 几何与 `rim_descriptors` 的前提下消除 `CaveWorld(12)` 90° 刀切竖边。
  - `godot/scripts/chapter_terrain.gd`：新增带 256px 视口量子裁剪的 `Node2D` 子层 `TerrainUnderskirt`（`z_index = -6`，零 `Polygon2D` 子节点，仅在绑定 `region_id` 的关卡实例挂载以保持独立流式物理夹具纯净，完整保留 `CONTOUR_COLORS` / `FIRST_COURT.edge_color` 与 `WalkableContour`），羽化消除 `landforms` 底缘（`y + depth`）硬切直线。
- **竖直能力封门、裂纹易碎地与六区滑轮配重升降笼精装**：
  - `godot/scripts/level_region_build.gd:region_gate()`：对竖直能力封门（`rect.size.y > rect.size.x * 1.4`）隐藏被横向压扁的横桥贴图，挂载 `GateArchitecturalArt` 按 7 类能力绘制专属竖直封门建筑结构并与 `AbilityGateSign` 层级对齐；对 `thorn_downstrike` 易碎地板挂载 `FragileFloorCracks`（`position = Vector2.ZERO, z_index = 2`），绘制贯穿发光裂隙、塌陷松动石块与底部悬垂碎屑，随受击震颤实时加深裂纹并精准归位。
  - `godot/scripts/cave_lift.gd`：100% 保留 `MovingBasket` `132×22` 碰撞体与全部呼叫/载具/受阻/快召逻辑，升级为六区精工升降轿厢（`LiftCabArt` 顶冠吊梁、提灯、双侧雕花护栏与铆接踏板底座）、顶梁双定滑轮组、绷紧双钢索/链条、随轿厢反向升降的铸铁配重块（`counterweight_y()`）、坑底缓冲底座与停靠指示铃柱。
  - `godot/scripts/fragile_gate_crack_validation.gd`：补充 `PlatformStructuralSupports`、`CaveVerticalWallDressing`、`TerrainUnderskirt`、竖直封门 `GateArchitecturalArt`、易碎地 `FragileFloorCracks` 裂纹分级与震颤归位、以及升降笼配重反向联动断言。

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

## 2026-12-05：首领技能图集预热零卡顿、手柄一键暂停/音控闭环、原创章节首领门与回响试炼钟、存档区域白名单防篡改与卫生收口（WP-7 / G-01 / G-03 / G-04 / G-07 / G-08 / G-09 / G-11 / G-17 / G-19）

- **首领技能图集异步预热与渲染热路径零分配（G-01）**：
  - `godot/scripts/hand_drawn_assets.gd` & `godot/scripts/character_art_warm_job.gd` & `godot/scripts/boss_skill_art.gd`：新增 `boss_skill_texture_path()` 将当前区域首领对应的 `res://assets/vfx/boss_skills/manifest.json` 技能图集纳入入区异步预热队列与 2 区保留 LRU 淘汰（`res://assets/vfx/boss_skills/`），`boss_skill_art.gd:texture_for()` 改为复用 `hand_drawn_assets.texture()` 与共享 `manifest()` 缓存，彻底清零首领首招与转阶段主线程同步解码卡顿（`character_art_prewarm` 实测 `sync_loads=0`）。
  - `godot/scripts/boss_skill_art.gd` & `godot/scripts/minor_enemy_skill_art.gd`：在 `SkillVisual` 内按物理帧与 `SceneTree` 实例号缓存 `reduced_flash` 无障碍标志与 `WeakRef` 玩家引用（并在 `SupportRelease._process` 缓存玩家引用），消灭每帧每特效反复遍历 `"player"` 组。
  - `godot/scripts/player_effects.gd` & `godot/scripts/cave_lift.gd`：静态缓存冲刺残影 `CanvasItemMaterial`（`BLEND_MODE_ADD`）与 `GlobalTypeface.otf` 字体引用，消除热路径重复分配与重复加载。
- **手柄直达暂停/声音控制闭环与设置页工作台收敛（G-04 / G-07）**：
  - `godot/scripts/input_prompt_bindings.gd` & `godot/scripts/interface_settings.gd` & `godot/scripts/main_level.gd`：完整守恒默认手柄键位契约（`START=inventory / BACK=interact / R3=map / L3=build_menu`）与 `main_level.gd` 97 项区域成员变量守恒（零增删 `var`，临时状态存 `set_meta("gamepad_chord_frame")`）；采用零战斗污染的 `L3+Start`（及未绑定 `JOY_BUTTON_MISC1` 分享键）直达 `PauseMenu`、`R3+Start` 直达声音设置页（双向按键顺序容错并阻止穿透行囊/地图/构筑），支持探索战斗态活跃手柄断连自动弹出 `PauseMenu`，并在 `PauseMenu.hold()` / `release()` / `_mark_closed()` 清空修饰键缓存及在 `PauseMenu._input()` 监听暂停态松键事件（实机 `is_joy_button_held` 直读硬件态防陈旧锁死），手柄模式下 `audio_settings` 提示显示 `"手柄 R3+Start"`；修复 `main_level.gd` 设置页 `focused == null` 时按 WASD 误改音量滑条的问题，改为仅当焦点落在音频滑条行控件上才允许方向微调并同步切换滑条焦点。
  - `godot/scripts/pause_menu.gd` & `tools/run_title_card_contract.py`：在不破坏最小 mock 宿主与既有按键契约的前提下，新增快捷跳转行（行囊/地图/构筑）与紧凑双列 `GridContainer(columns=2)` 四通道音量滑条（串联纵向焦点邻接以支持手柄十字键上下逐项调节，暂停期间即时落盘同步，960×600 展开保存失败提示与放弃按钮时总高严格 `<= 556px` 零裁切），同步补齐 `tools/run_title_card_contract.py` 隔离合同 `DEPS`（`ui_spacing_scale.gd`、`input_prompt_bindings.gd`）。
  - `godot/journey/workbench.gd` & `godot/scripts/interface_settings.gd`：将 `JourneyWorkbenchEntry`（保留节点名与译文键 `"旅途工作台"`）从设置页顶部显眼位置收敛至底部次级入口 `(810, 573, 162×30)`，同步收紧底行三存档槽/备份恢复/旧旅途按钮布局并严格遵守 `UI_TEXT_COLORS`、`ui_type_scale`、`ui_spacing_scale` 及 960×600 英文零裁切契约。
- **原创六章首领封门、9 处回响试炼钟与 6 处猎手余烬残迹、出口光晕动态合规（G-09 / M5）**：
  - `godot/scripts/level_props.gd` & `godot/scripts/main_level.gd`：彻底移除运行时对旧 `gothicvania/demo/boss_gate.png` 的引用，新增匹配六章色温与徽章雕刻的 `ChapterBossGateVisual`（含封闭铁栅首领门与敞开门框出口两态，跨区预制体领用时自动同步当前章节主题，运行期关闭 `DECORATIVE_MOTION` 时触发静态重绘复位 `shimmer`），并将 `ChapterExitGlow` 无限循环 `Tween` 替换为遵循 `DECORATIVE_MOTION.new().step(self, delta)` 的 `ChapterExitGlow` 节点（关闭装饰动态时稳定保持静态柔和光晕不闪烁）。
  - `godot/scripts/optional_challenges.gd`：彻底移除 9 处挑战钟与 6 处追踪残迹对 `lever_closed/open` 拉杆贴图的复用，新增程序化青铜悬钟 `EchoTrialBellVisual`（未敲/待领/已清三态分明、敲击阻尼微摆遵循 `DECORATIVE_MOTION`）与猎手余烬残迹 `HuntEmberTrackVisual`（未循余烬呼吸/已循系结两态分明）。
- **存档防篡改加固（严守 T02 已移除区域平滑回退契约）与数据/译文/仓库卫生收口（G-03 / G-08 / G-11 / G-17 / G-19）**：
  - `godot/scripts/world_coordinates.gd` & `godot/scripts/world_state.gd`：严格校验 `ALLOWED_TOP_KEYS` 顶层键白名单、`_valid_region_id` 字符集/长度/防路径遍历、`death_cache` 字段结构与上限、`world_location` 精确 3 键及非路由区域禁止伪造非空 `world_location`，同时完整保留 T02 已下架历史区域（如 `demo_ch09_removed_region`）回退巡礼起点并退还不可达归途结碎钱的原契约。
  - 仓库与数据卫生：`git rm tmp_check_contracts.mjs`；保持 `godot/assets/NOTICE.md` 与 `godot/data/credits/` 最新开源署名字节级一致；将 `campaign_chapters.json`、`audio_visual_manifest.json`、`item_lore.json` 中未实装的“花粉风”穿帮描述对齐温室孢子雾环境（保留 `pollen_filter` ID 与目录完整性）；清理 `ui_en_story.json` 与 `ui_en_hints.json` 中残留的 `boss_down_ch02` / `after_boss` / `west_gate` / `Automatically Generated Gray Box` / `Ash Box` / `— Demo` 机翻与代码标识符串并补齐新增译文。
- **验证补强与本地实测门禁（Godot 4.6.1 + Python/Node，全部 `failures=0`、0 引擎报错）**：
  - 扩展 `character_art_prewarm_validation.gd`（首领技能图集异步预热、零同步加载与 2 区 LRU 淘汰）、`save_recovery_validation.gd`（伪造 `current_region` / `death_cache` / 顶层键拦截）与 `optional_challenges_validation.gd`（章节首领门、回响试炼钟、猎手余烬残迹新视觉与 `ChapterExitGlow` 装饰动态冻结）。
  - Godot 4.6.1 回归全绿：`character_art_prewarm`（`755/755`, `sync_loads=0`）、`boss_skill_art`（`818/818`）、`minor_enemy_skill_art`（`5917/5917`）、`world_residency_inventory`（`754/754`，97 字段守恒）、`world_coordinates`（`885/885`）、`world_state`（PASS）、`save_product`（`45/45`）、`save_recovery`（`83/83`）、`world_save_backup`（`125/125`）、`world_save_candidate`（`107/107`）、`optional_challenges`（`584/584`）、`decorative_motion`（`59/59`）、`lift_service`（`25/25`）、`controller_comfort`（`32/32`）、`settings_remap`（`26/26`）、`input_prompt`（`58/58`）、`dialog_dpad_focus`（`152/152`）、`dialog_viewport_fit`（`248/248`）、`settings_construction`（`164/164`）、`pilgrimage_review_regression`（`133/133`）、`input_settings_regression`（`85/85`）、`inventory_map`（PASS）、`title_card`（`70/70`）、`itinerary_handoff`（`34/34`）、`itinerary_handoff_world`（`25/25`）、`loadout_workbench`（`41/41`）、`all_chapters_demo`（6/6 PASS）、`tests/verify_world_narrative`（`29/29`）、`tests/verify_narrative_ui`（0 失败）。
  - Python / Node 门禁全绿：`test_ui_text_colors.py`（`literal=0`）、`test_ui_type_scale.py`（`off_scale=0`）、`test_ui_spacing_scale.py`（`off_scale=0`）、`audit_ui_translations.py`（`entries=12277 problems=0`）、`validate_world_narrative.py`（PASS）、`audit_export_contents.py`（`reachable=523 errors=0`）、`build_ledger.py --validate`（`LEDGER_FILES_OK`）、`test_build_ledger.py`（OK）、`ci/contracts.py lint`（`errors=0`）、`ci/test_contracts.py`（OK）、`npm test`（OK）、`npm run test:campaign`（OK）。

## 2026-12-05：活态骨针/绯线轴微动效、无遮挡大区雕刻横幅、首领三乐章血条与全屏手札结局剧场（WP-6 / G-06）

- **活态骨针血格与绯线轴微动效 + HUD 图标缓存**：
  - `godot/scripts/pilgrimage_chrome.gd` & `godot/scripts/pilgrimage_interface.gd`：为骨针血格与绯线轴接入 `DecorativeMotion` 与 30Hz 节流重绘（满血满线探索常态与减动效模式下严格零额外重绘）；失血 `0.28s` 对刚失去骨针绘制受击微颤与绯丝裂纹，回血 `0.35s` 对新亮骨针绘制 `BONE -> GOLD` 涟漪，`HP == 1` 时最后一枚骨针 `1.3Hz` 柔和脉动；绯线跨过 `heal_lit` / `skill_lit` 阈值触发 `0.40s` 金红星芒闪耀，仅在受伤且够治疗（`hp < max_hp and heal_lit`）时呈现克制呼吸微光；碎钱增减带 `0.22s` 滚字过渡与亮闪并定格原格式文本。
  - `godot/scripts/interface_hud.gd`：新增 `_seal_icon_cache` 与 `seal_icon_texture()` 缓存契印、技能、战具 SVG 图标，消除战中切换同步 `load()`。
- **无遮挡大区雕刻横幅（Area Title Banner）与顶部多横幅避让**：
  - `godot/scripts/interface_hud.gd`、`godot/scripts/pilgrimage_interface.gd`、`godot/scripts/level_catalogue.gd`：顶部居中（`y = 112`、`MOUSE_FILTER_IGNORE`）新增无遮挡 `AreaBanner`（`TYPE.BANNER = 30` 主区名 + `TYPE.CAPTION = 12` 六区副题 + 铜线双菱饰纹），在 `TitleCard` 打开或世界加载期间暂缓不抢跑，在 `boss_trial_mode` / `BossRush` 下自动跳过（不遮挡连战计时），在 `BossIntroBanner` 或 `DangerCaptionPanel` 显现时自动收起/退让；关标题或跨区到达后以 `0.45s 淡入 -> 2.4s 停留 -> 0.8s 淡出` 呈现（减动效模式下纯淡入淡出无位移）；通用 `toast` 动态避让所有可见顶部横幅（`AreaBanner`、`BossIntroBanner`、`win_label`、`DangerCaptionPanel`、`BossRush`），960×600 与英文零裁切。
- **首领登场名牌、雕刻血条延迟尾迹与终 Boss 三乐章对齐**：
  - `godot/scripts/pilgrimage_chrome.gd`、`godot/scripts/interface_hud.gd`、`godot/scripts/pilgrimage_interface.gd`、`godot/data/ui_en_game.json`：Boss 进战触发 `2.2s` 非阻塞雕刻名牌亮相；为 `boss_bar` 套上铜线刻框、`350ms` 平滑滞后追赶的 `GOLD` 扣血尾迹条与相变刻痕（常规优先读取 `actor.ai_profile.get("phase_threshold", 0.55)`，`silent_crown_core` 为 `66% / 33%`）；修复终 Boss `silent_crown_core` 乐章文案按 `2/3`、`1/3` 血量准确切换 `"第一乐章"` / `"第二乐章"` / `"第三乐章"`，同步补齐 `ui_en_game.json` 英译。
- **全屏手札结局剧场、剧场内滚屏演职员表、同档多结局瞻仰与 `win_label` 防过期（闭环 G-06）**：
  - `godot/scripts/ending_story_desk.gd`：保持 `EndingStoryDesk` 节点名与全部既有对外接口（`open()`、`phase`、`pages`、`get_ok_button()`、`get_cancel_button()`、`reader`、`credits_button`）及各阶段主动触发 `dialog_reading_adapter` 960×600 英文 +26px 零溢出重排；将全屏暗幕手札剧场背衬层（`EndingTheaterBackdrop` + `EndingTheaterCurtain`）挂载于主视口宿主后方铺满全屏（关闭剧场后严格停帧零重绘），新增结构化通关完成度/用时/守门者面板（替代 ASCII `──────────`）及剧场内平滑自动滚屏演职员卷轴（支持细粒度滚轮/右摇杆/十字键回看并暂缓 `1.5s` 自动滚屏，减动效滚底同样切换 `"回到六城"`，英文不重复主标题）。
  - `godot/scripts/ending_gates.gd`：新增 `can_revisit_alternate_ending()` 与 `eligible_alternate_endings()`，支持同档留于/重返无声王座时体验其余已满足解锁条件的结局门尾声剧场，严格保留首次通关正典 `ending_chosen` 与既有世界后果不变。
  - `godot/scripts/level_hud_build.gd` & `godot/scripts/level_hud.gd`：为 `win_label` 新增柔和暗衬条与上下细铜线（不改变 `win_label.get_rect()` 与原文），并在 `tick_win_label` 于 `not active_overlay.is_empty()` 期间冻结 `win_display_age` 计时且压零文本透明度消除遮罩阴影鬼影，确保关闭结局剧场后完整呈现并优雅淡出。
- **本地验证（Godot 4.6.1 隔离工作树，全部 `failures=0`、0 引擎报错）**：
  - 扩充 `godot/scripts/ui_world_integration_validation.gd` 与 `godot/scripts/ending_doors_beat_validation.gd`，新增骨针/绯线微动效与满血满线零空闲重绘、图标缓存、大区雕刻横幅与多横幅防叠撞、Boss 登场名牌/滞后尾迹/`phase_threshold`/`silent_crown_core` 三乐章、主视口 `EndingTheaterBackdrop` 与零空转 `Curtain`、960×600 英文 +26px 三态重排、滚屏演职员表手动回看与减动效切换、同档多结局无损瞻仰及 `win_label` 遮挡计时冻结与防鬼影回归。
  - 必跑 Godot 套件全绿：`ending_doors_beat`（`checks=126`）、`ui_world_integration`（`failures=0`，含 `combat_hud_readiness`）、`boss_rush`（`checks=139`）、`credits_world`（`checks=26`）、`dialog_viewport_fit`（`checks=248 dialogs=42`）、`dialog_dpad_focus`（`checks=152 dialogs=21`）、`ui_redesign`（`checks=98`）、`ending_aftermath`（`checks=39`）、`narrative_return_runtime`（`checks=268`）、`narrative_closure`（`checks=51378 orders=720`）。
  - 额外回归套件全绿：`narrative_closure`（`checks=51378 orders=720`）、`ending_aftermath`（`checks=39`）、`narrative_return_runtime`（`checks=268` 等 8 套件全绿）、`decorative_motion`（`checks=51`）、`salt_archive_experience`。
  - 全部 Python/Node 静态与卫生门禁全绿：`test_ui_text_colors.py`（`literal=0`）、`test_ui_type_scale.py`（`off_scale=0`）、`test_ui_spacing_scale.py`（`off_scale=0`）、`audit_ui_translations.py`（`entries=12311 problems=0`）、`audit_export_contents.py`（`presets=3 reachable=523 errors=0`）、`build_ledger.py --validate`（`LEDGER_FILES_OK`）、`test_build_ledger.py`、`contracts.py lint`（`contracts=180 workflows=13 errors=0`）、`test_contracts.py`、`npm run test:campaign`。

## 2026-12-05：拟音微变调防疲劳、三级落地材质叠层、碎钱连拾半音阶、归途结声画仪式与首领混音导演升级（R3 WP-5）

- **高频动作拟音自然微抖动与三级落地材质重踏叠层（`godot/scripts/player_audio.gd`）**：
  - 将 `±4%`（`0.96..1.04`）自然微变调扩展覆盖至 `jump`、`double_jump`、`dash`、`land_soft`、`land_hard`、`hook`、`hook_latch`、`skill`、`guard_block`、`hurt` 与既有 `wall_jump`；仅在调用方传入默认音高 `pitch_scale == 1.0` 时施加微抖动，100% 守恒 `pogo` 半音阶递进与显式音高调用。
  - 升级 `play_land_sfx(player, fall_speed)`：`<620` 连续映射 `land_soft`（`-10.5..-8.5 dB`）；`620..1050` 连续映射 `land_hard`（`-8.5..-6.5 dB`）并叠加当前地表材质轻踏层（`-16.0 dB, pitch 0.90`）；`>=1050` 高处重砸以 `land_hard`（`-5.5 dB, pitch 0.86`）叠加地表材质重踏层（`-11.5 dB, pitch 0.78`，叠乘章节材质基准音高如黑曜 `0.82`）。新增材质叠层严格经 `AudioDirector.reserve_voice("player_land_surface")` + `retire_after_playback = true` 管理，零静态 `AudioStream` 缓存。
- **`level_audio.gd` 音高/声部优先级透传、默认缓存加载与碎钱连拾半音阶递进（`godot/scripts/level_audio.gd`、`godot/scripts/level_pickups.gd`）**：
  - 为 `level_audio.gd:play_sfx` 与 `play_sfx_random` 增加向后兼容默认参数 `pitch_scale: float = 1.0` 与 `voice_priority: int = 1`，为 `boss_ch*` 键路由 `SFXEnemy` 子总线，并将 `cue_path` 加载由 `ResourceLoader.CACHE_MODE_IGNORE` 切换为默认缓存加载（`.tres` 走 `ResourceLoader.load`，音频文件走 `AudioDirector.load_cached`，不在脚本静态持有流引用，确保场景退出 `AUDIO_RETIREMENT pending=0`）。
  - 在 `level_pickups.gd` 基于 `level` 元数据（`coin_pickup_chain` / `coin_pickup_last_ms`，零改动 `main_level.gd` 成员表）实现 1.2s 连拾窗口半音阶递进（Clink Cascade）：仅当碎钱音效实际跨越 40ms 节流窗并获声部预算放行时按 `pow(2.0, float(coin_chain) / 12.0)` 逐枚升半音（封顶 `+6` 半音、超时归零），同步驱动 `pickup_coins_1/2` 与 `pickup` 同频升调，并保留 `level._play_sfx` 子类覆写口兼容性。
- **归途结回收声画仪式感（`godot/scripts/level_ground.gd`）**：
  - `recover_death_cache` 持久化成功后播放双层回收共鸣音（`ui_pickup_key_item` `-7.5 dB` + `pickup_coins_2` `-9.0 dB, pitch 1.12`），调用 `level._spawn_pickup_effect(knot_position)`，并在原位通过 `VISUAL_POLICY.attach_secondary(..., &"environment", level)` 生成 `0.42s` 自销毁的纯 `_draw()` 绯金收丝光环 `DeathCacheRecoveryHalo`（遵循 `flash_enabled` 降闪设置、零静态资源泄漏）。
- **首领进出战混音导演与低血心音平滑淡出（`godot/scripts/audio_director.gd`、`godot/scripts/audio_music.gd`、`godot/scripts/level_boss.gd`、`godot/scripts/level_encounters.gd`、`godot/scripts/level_audio.gd`）**：
  - 移除 `level_boss.gd:spawn_boss` 中紧随 `start_boss_music` 之后的 `level.duck_bgm(-6.0, 1.5)`，彻底消除 Boss 新曲入场被 `BGM` 父总线自闷 1.5s 的缺陷；在 `set_boss_arena_locked(level, true)` 落闸瞬间以最高声部优先级 P0（`voice_priority = 0`）同步触发对应章节 `boss_chNN_roar`（`SFXEnemy` 总线 `-4.0 dB`）并置位 `boss.engage_announced = true`（兼容 `boss_trial_mode` 先锁门后延迟重生首领防重复吼叫）。
  - 在 `audio_music.gd::stop_boss_music(director, resume_delay_s := 0.0)` 原生支持可选陨落屏息延迟（`TWEEN_PAUSE_STOP` 并统一挂载于 `director.explore_tween`，速杀 `<0.6s` 先对齐 `EXPLORE_DB` 暂停态，后续任何进出 `transit`/战斗/钟龛/切区调用 `kill_explore_tween` 自动取消防二次抽泵），由 `level_encounters.gd:stop_boss_music_on_defeat` 在非 `boss_trial_mode` 下传入 `1.8s`，并在 `reset_encounters_after_player_death` 重生复位时确保 `explore_player.stream_paused` 被立即恢复不静音。
  - 在 `level_audio.gd` 将脱离低血时 `LowHpHeartbeat` 的硬停升级为 `0.25s` 平滑淡出后停止，重入低血与区域音频释放清理（`cancel_pending_sfx` / `release_region_audio`）时显式杀掉淡出 tween 并复位基准音量。
- **回归验证扩充与本地实测门禁（Godot 4.6.1 + Python，全部 0 失败 / 0 引擎报错 / `AUDIO_RETIREMENT pending=0`）**：
  - `player_action_sfx_sync_validation.gd` 增补 11 项高频动作微变调、`pogo` 显式音高守恒及三级落地材质叠层断言；`music_layer_transition_validation.gd` 增补 `.tres` 缓存加载、碎钱半音阶递进与 `<40ms` 节流防虚涨及 `_play_sfx` 兼容、归途结回收声画与降闪、Boss 入场不自踩 `BGM` + P0 落闸咆哮抢占 + `1.8s` 陨落余韵（含 `<0.6s` 速杀对齐、暂停冻结、`1.8s` 窗内死亡重生不静音、`1.8s` 窗内切状态自动取消不抽泵与 `boss_trial_mode` 速切）、低血心音 `0.25s` 淡出与区域释放清理断言。
  - Godot 回归套件：`player_action_sfx_sync`（`checks=64`）、`music_layer_transition`（全量 `checks=371 failures=0`；隔离 CI `run_music_layer_contract.py` `checks=367 failures=0` + `ai_music_pack` `checks=200 failures=0`）、`audio_retirement`（`failures=0`）、`audio_construction`（`checks=1125 failures=0`）、`spatial_ambience`（`checks=165 failures=0`）、`spatial_ambience_world`（`checks=21 failures=0`）、`death_recovery_map`（`checks=73 failures=0`）、`death_cache_placement`（`checks=9 failures=0`）、`world_death_cache_flush`（`checks=35 failures=0`）、`return_knot_transaction`（`checks=26 failures=0`）、`boss_rush`（CI `checks=40 failures=0` + 全六关 `checks=139 failures=0`）、`boss_trial`（PASS）、`g02_respawn`（`failures=0 deaths=4`）、`all_chapters_demo`（`chapters=6 complete=true`）。
  - Python 卫生门禁：`build_ledger.py --validate`（`LEDGER_FILES_OK`）、`test_build_ledger.py`（OK）、`contracts.py lint`（`errors=0`）、`test_contracts.py`（20 tests OK）、`audit_export_contents.py`（`errors=0`）、`test_ui_text_colors.py`（`PASS literal=0`）、`audit_ui_translations.py`（`problems=0`）。

## 2026-12-05：R3-WP4 六区刀风/擦身动态微生态、19 材质地表飞溅涟漪、双层大气浮尘与景深轮廓光（R3-WP4 / V03-Living-World）

- **零侵入只读玩家采样器 + 六区刀风/擦身弹簧微生态（`godot/scripts/world_reactive_flora.gd`、`level_scenery.gd`、`first_court_presentation.gd`、`obsidian_switchback_art.gd`、`tools/run_map_pin_relocation_contract.py`）**：
  - 严守不修改任何 `player_*.gd` 脚本的并行隔离红线：在区域级微生态与地表特效节点中以 60Hz `_physics_process` 锁步只读采样 `level.player` 的位置、速度、着地态、冲刺、滑墙、折返、步态相位及挥砍有效首帧脉冲，补齐 `player.ui_input_locked` 守卫，自动避开传送跳变与非活跃预构建容器（`LEVEL_HOST.owns()`）。
  - 在 `LEVEL_HOST.region_parent(level)` 同级独立挂载 `WorldReactiveFoliage`（不触碰任何既有装饰节点子节点数，不占 `SECONDARY_GROUP` 战斗预算）：先收集全章地形与平台全部候选生成点，再保留悬垂链/滴水丝配额按确定性步长全章均匀抽稀至 `MAX_CLUSTERS = 220`；以预分配 `PackedFloat32Array` 跑 30Hz 视口裁剪二阶阻尼弹簧，离屏簇跳过正弦微风强迫力并临界阻尼归零休眠；`DECORATIVE_MOTION.enabled = false` 下随视口换房动态更新静态零偏角可见簇。
  - 为 `Landmark_*` 软地标（`bell`/`leaf`/`banner`/`pages`）补打 `landmark_motif` 元数据并仅施加 `±0.035 rad` 阻尼 `skew`（严禁改 `position`/`scale`/`modulate.a`）；为 `PathLamp` 与 `SwitchbackBrazierBack` 增加零新增子节点的刀风焰舌微倾与 `DECORATIVE_MOTION` 归零冻结，并在 `run_map_pin_relocation_contract.py` 闭合 `decorative_motion.gd` 隔离脚本列表。
- **19 材质联动 64 槽零 GC 地表接触微特效（`godot/scripts/world_surface_vfx.gd`）**：
  - 单节点 64 槽预分配环形缓冲（`z_index = 34`，独立于 `SECONDARY_GROUP`），复用 `player_audio.gd::footstep_material_key(player)`、缓存起跳前落地材质并直读滑墙接触碰撞体 `footstep_surface` 元数据，覆盖全部 19 种地表材质在落脚、急停折返、起跳、轻/重落地、滑墙与地面冲刺中的差异化飞溅、涟漪与碎屑；关闭 `DECORATIVE_MOTION` 时即时清除在飞非印记粒子并降级为克制静态落点印记。
- **六区双层大气浮尘、刀风涡流与空气透视薄幕（`godot/scripts/world_atmosphere_motes.gd`、`flat_map_art.gd`）**：
  - 将 `flat_map_art.gd` 背景淡出着色器提升为 `static var backdrop_fade_shader`，消除切区重复 `Shader.new()` GLSL 编译开销；新增独立 `AtmosphericVeil`（`z_index = -96`，作用于 Ch2~Ch6 及 Ch1 非开场房，绝不修改非开场房 `PaintedBackdrop.modulate`）。
  - 在 `FlatMapArt` 下挂载非 `Parallax2D` 单节点 `WorldAtmosphereMotes`（48 颗预分配视口环形取模微粒，中景 `z = -81` + 近景极淡 `z = 11` 且避开主角 110px 焦点圈），呈现六区气候动势、Boss 房 50% 降密及刀风/冲刺局部涡流扰动；关闭 `DECORATIVE_MOTION` 时显式隐藏中景与 `z = 11` 前景层并在重开时恢复。
- **Ch2~Ch6 坡道色温顶缘、暗室 opt-in 微轮廓光、`CaveWorld` 清理与 `DECORATIVE_MOTION` 补漏（`chapter_terrain.gd`、`hit_flash.gdshader`、`grounded_run_part.gdshader`、`thread_doll_run_presentation.gd`、`cave_world.gd`、`hidden_route_clue.gd`）**：
  - `chapter_terrain.gd` 完整保留 Ch1 `FIRST_COURT.edge_color` 原值，为 Ch2~Ch6 按主题赋予匹配色温明度的 `WalkableContour` 及暗接触影线（未改动任何岩石 shader）。
  - 在 `hit_flash.gdshader`（带 `frame_region` 图集帧边界保护防渗边）与 `grounded_run_part.gdshader`（带分件区域边界、`tunic_hem_mask` 同步与衣摆/肢体接缝衰减）新增默认严格为 `0.0` 的 `rim_strength` / `rim_color`（同步 `thread_doll_run_presentation.gd`），由活跃区域 `WorldAtmosphereMotes` 仅在真实暗室（`0.24`）或暗调区（`0.12`）按需开启并在离场时归 `0.0`，确保独立 `Player.tscn` 与 46 种敌人受击闪白像素输出 100% 零差异。
  - 移除 `cave_world.gd` 在 `z_index = 12` 覆盖主角前方的遗留亮绿存盘圆斑；将 `hidden_route_clue.gd` 接入 `DECORATIVE_MOTION.new().step(self, delta)` 并在开关切换时即时重绘，响应界面/加载/死亡/减少动态冻结并保留静态裂缝可读性。
- **回归验证与门禁（Godot 4.6.1 + Python，全部 `failures=0`、0 引擎报错）**：
  - 在 `decorative_motion_validation.gd` 与 `world_material_validation.gd` 增补实机 `Player.tscn` 跑/跳/挥砍/贴墙滑行采样、中途切换 `DECORATIVE_MOTION` 跨房视口平移、离屏弹簧休眠、全章两半区植被与雨渠垂链分布、`player.ui_input_locked` 冻结、暗室 `rim_strength` 默认 `0.0` 安全与离场清零、`CaveWorld` 绿斑清除及 `backdrop_fade_shader` 静态复用断言。
  - 全绿实测：`decorative_motion`（全工程 `98/98` + 隔离合同 `51/51`）、隔离合同 `map_pin_relocation`（`28/28`）、`world_material`（`3221/3221`）、`parallax_layout`（`824/824`）、Real-GL `player_idle_motion`（`233/233`）、`grounded_run`（`20198/20198`）、Real-GL `enemy_hit_feedback`（`623/623`，46 角色）、`first_court_experience`（`486/486`）、`rain_foundry_experience`（`366/366`）、`hidden_routes`（`266/266`）；Python 门禁 `audit_ui_translations.py`、`test_ui_text_colors.py`、`check_font_coverage.py`、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py`、`audit_export_contents.py` 全部通过。

## 2026-12-05：全物种死亡溶解与受击物理修复、敌怪状态印记、多怪错峰/防屏外狙击与首领二阶段升挡（WP-3）

- **全 46 物种死亡溶解修复、1.4× 致命滑行、六区材质碎屑与打击反馈**：
  - 在 `godot/scripts/enemy_actor.gd`、`godot/scripts/enemy_lifecycle.gd` 与 `godot/scripts/enemy_presentation.gd` 同步驱动 `hit_flash.gdshader` 的 `presentation_alpha` 统一变量（修复全部 46 物种死亡淡出不透明与 `book_burrow`/`echo_larva_burrow` 潜地前摇 `0.24` 半透明失效），并在死亡前 4 物理帧内保持 `presentation_alpha >= 0.92`、非致命受击不改 `sprite.position/scale`、`reset_for_respawn` 完整复原 `presentation_alpha = 1.0` 与霸体计时；
  - `begin_death_dissolve` 保留非 `stationary` 敌怪的 `1.4×` 致命击退速度，在后续溶解物理帧经 `enemy_motion_sweep.constrain(..., false, true)` 与边界裁剪阻尼安全滑行（非飞行怪若存在 `chapter_terrain.floor_height` 且高度差 `<= 24px` 则柔和贴合上下坡面，不悬空、不被上坡瞬停、不坠崖、不延迟 `died` 信号），同时将溶解与 Boss 震屏脉冲 Tween 统一纳入 `_combat_tween()`（暂停与覆盖层/陪练场结算锁定期自动冻结，玩家重生/遭遇重置时经 `enemy_dying` 与宿主复位即时回收并清理次级特效）；
  - 在 `godot/scripts/enemy_effects.gd` 新增单节点自绘 `EnemyDeathBurst`（六区材质色板喷溅 6–10 枚甲壳碎屑/丝絮，Boss 叠加 0.0s / 0.30s / 0.62s 三拍绯金丝环、`lifetime = 0.96s` 完整覆盖第 3 环且 Boss 溶解时长 `>= 0.98s`，配合 `FeelKit.add_trauma` 脉冲）及 8 种 `stationary` 敌怪受击外侧微碎屑 `EnemyHitChips`，均归入 `SECONDARY_GROUP` `&"motion"`（严禁占 `CONTACT_GROUP`）并遵循 `flash_enabled`；
  - 在 `godot/scripts/enemy_actor.gd` 为 Boss `apply_stagger` 补 `85ms` 顿帧 + `0.26×` 震屏、Boss 转阶段补 `75ms` 顿帧 + `0.32×` 震屏、`front_guard` 弹刀分支补 `32ms` 顿帧 + `0.10×` 震屏，为受击音加入 `0.94..1.06` 微变调（致命 `hit_kill` 固定 `0.95` 厚重音高）。
- **敌怪本体状态印记（`godot/scripts/enemy_status_cues.gd`）**：
  - 新建常驻零 GC 自绘节点 `EnemyStatusCues`（`z_index = 74 < CONTACT_Z`，由 `enemy_actor.gd` 静态 `preload`），无激活状态或 `dying` 时隐藏、0 像素绘制且休眠 `set_process(false)`（状态施加时即时唤醒），激活时区分绘制旋转盐印（含延长态/引爆残闪）、双交叉绯金缚丝结、盐雾盲化微环、诱铃声波弧与 `poise_timer > 0` 霸体肩闪，服从 `flash_enabled`、`combat_visuals_paused` 与 `reset_for_respawn`。
- **多怪错峰、飞行微错位与屏外远程门控**：
  - 在 `godot/scripts/enemy_attack_choice.gd` 与 `godot/scripts/enemy_attack_phases.gd` 新增 `0.28s` 同场起手错峰门控并彻底解耦 `staggered` 与 `waiting_for_turn`（`waiting_for_turn` 仅由人数满员 `over_cap` 决定并在 `candidates.is_empty()` 早退前及 `reset_for_respawn()` 刷新清零，确保 `ash_banner_imp`/`gear_sentinel` 等 `160px` 短手普通怪与双精英错峰结束后主动追近出招、绝不卡死在 `164px` 绕圈环，同时完整保留单精英对双普通怪的插队优先权）；
  - 在 `godot/scripts/enemy_engagement.gd::ally_queue_offset()` 补齐 `flight` 敌怪防重叠微幅错位；
  - 在 `godot/scripts/enemy_attack_phases.gd::try_start_attack()` 对非 Boss 远程招式（`projectile`/`fan`/`mortar`/`beam`/`pool`/`rootline`/`wave`）增加活跃 `Camera2D` 可视世界矩形 + `64px` 容差检查（无活跃相机时默认放行）。
- **首领二阶段节奏升挡（零改招式原值）**：
  - 在 `godot/scripts/boss_behavior_brain.gd`、`godot/scripts/boss_behavior_action.gd` 与 `godot/scripts/enemy_actor.gd` 仅当 `is_boss and battle_phase >= 2` 时启用二阶段升挡：中性站桩步骤（`guard`/`approach`/`backstep`/`settle`）时长 `× 0.78`、移速 `× 1.14`、技能冷却衰减 `× 1.15`、第 4/6 章 Boss 反应节拍 `× 0.85`，未改任何 Boss JSON 招式参数。
- **10 招长收招 `face_after_plant`、全前摇不可格挡提示与延迟陷阱倒计时环**：
  - 在 `godot/scripts/enemy_lifecycle.gd::inherit_species_motion_policy()` 与 `art_requests/minor_enemy_skills_v4/build_list.py` 补齐 `face_after_plant` 继承与白名单，并在 `godot/data/original_creature_combat.json` 为 `chariot_charge`、`heavy_roll`、`chariot_elite_drift`、`wax_charge`、`minor_lances`、`wheel_elite_ride`、`book_burrow`、`larva_curl`、`gear_elite_spin`、`page_elite_flurry` 配置 `0.32–0.36s` `face_after_plant`（保留 `>= 0.45s` 反击窗、未改 `wheel_charge`）；
  - `enemy_attack_phases.gd` 与 `enemy_effects.gd` 将 `UnblockablePresentation` 持续时长对齐 `minf(1.25, windup)` 并绑定清理 Tween 于提示节点，打断/破防/死亡/重生时彻底回收且零悬空 Lambda；
  - `godot/scripts/enemy_attack_effect.gd::_draw()` 为 `pool`/`eruption` 的 `age < arm_delay` 补极细内收倒计时环与跨 `arm_delay` 瞬态亮环。
- **验证与门禁（Godot 4.6.1 + Python，全部 `failures=0`、0 引擎错误）**：
  - 扩充 `enemy_lifecycle_regression_validation.gd`（`91/91`）与 `boss_behavior_validation.gd`（`1163/1163`）；
  - 全部 19 项必跑套件 + 像素回归全绿：Real-GL `enemy_hit_feedback`（`623/623`，46 角色）、Real-GL `combat_visual_budget`（`52/52` + `44/44`）、Real-GL & Headless `player_contact_art`（`178/178`）、Real-GL `world_neighbor_gameplay_live`（`54/54`；Headless `52/52`）、Real-GL `enemy_effect_lifetime`（`300/375/609/441/46`）、`boss_combat_identity`（`338/338`）、`boss_move_matrix`（`115/115`）、`boss_move_matrix_late`（`114/114`）、`boss_heal_windows`（`62/62`）、`boss_heal_windows_late`（`62/62`）、`enemy_attack_motion`（`899/899`）、`enemy_ai_behavior`（`201/201`）、`enemy_encounter_roles`（`19/19`）、`enemy_move_matrix`（`183/183`）、`enemy_move_matrix_late`（`231/231`）、`enemy_motion_transitions`（`112/112`）、`enemy_combat_continuity`（`225/225`）、`sparring_hall`（`166/166`）；
  - Python 门禁全绿：`build_list.py --check`、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py`、`audit_export_contents.py`、`test_ui_text_colors.py`、`audit_ui_translations.py`。

## 2026-12-05：R3 战斗打击确认层级、水平后坐、空中悬丝治疗与契印本体灵光（R3 WP-2）

- **`FeelKit` 定向冲击推镜与多级命中确认张力（Hit-Confirm Hierarchy）**：
  - `godot/scripts/feel_kit.gd`：新增 `add_kick(direction, pixels, decay_s = 0.09)`，将定向冲击脉冲叠加至 `_camera.offset`（绝不修改 `camera.zoom`）并在 `_clear_camera_shake()` 与 `camera_shake <= 0.0` 时即时归零；同步在 `melee_rumble_profile` 增补受 `RUMBLE_MAX_SECONDS = 0.09` 约束的 `&"boss_kill"` 重震与 `&"heal"` 轻震档位。
  - `godot/scripts/player_attack.gd` & `godot/scripts/player_tool_effect.gd`：保留普通非精英非 Boss 目标原有顿帧与 trauma 数值不变（通用拒伤仍保持 0 hitstop / 0 rumble / 0 energy）；为 `boss_kill` 升级至 `extend_hitstop(200ms, 0.06)` + `add_trauma(0.42)` + `7px`（`decay_s = 0.26s` 跨越 200ms 冻结窗保留出帧余韵）定向推镜 + 受 `FLASH_MAX_ALPHA = 0.12` / `50ms` / `200ms` 预算与 `flash_enabled` 约束的 2 帧暖金白闪 + 重震；`elite_kill` 增加 `+35ms` 顿帧、`+0.08` trauma 与 `5.5px` 推镜；强化线技（`empowered`）与满钟压 `attack_2` 增加 `+15ms` 顿帧、`+0.06` trauma 与 `5px` 推镜；将 `player_tool_effect.gd` 同帧 AoE 击杀升级路径从 `feel.hitstop(stop_delta)` 修复为 `feel.extend_hitstop(stop_delta)`，消除同帧先打残再击杀吞掉击杀顿帧的问题；为司铸 `attack_2` 增加挥空刃风与命中重击音分层（挥空压低 `"skill"` 至 `-19 dB` 空气余量并补刃风，实际命中叠加 `-6 dB` 完整重击音，同时守住 `player_action_sfx_sync` S02 有效帧同步契约）。
- **下一物理帧有界水平普攻微后坐（零触碰 `player_controller.gd`）**：
  - `godot/scripts/player_attack.gd` & `godot/scripts/player_abilities.gd`：仅当普通水平挥砍（`active_skill.is_empty()`、`attack_1` / `attack_2`、`absf(dir.x) > 0.5`）命中非练习靶实体敌怪时写入 `pending_hit_recoil_x`（`attack_1: -dir * 110`、`attack_2: -dir * 135`，按住追击方向折半 `0.5×`）与 `combat_effect_generation` 世代令牌；在下一物理帧 `update_attack()` 入口（重力之后、`move_and_slide()` 之前）消费并按退速上限（`RECOIL_BACKSPEED_CAP = 200 px/s`，满速拉打绝不突破跑速叠至 `-420 px/s`）钳制写入 `velocity.x`；进入 `bell_guard`、蹬墙跳 `wall_jump_lock`、受伤、冲刺、钩索、治疗、死亡或打开任何 `ui_input_locked` 覆盖层时立即作废清除待发后坐 meta（关菜单绝无延迟突兀后撤），100% 守住 `player_contact_art` 命中当帧火花锚点精度与 `seal_combat` 线技零位移契约。
- **缝名契印空中悬丝治疗（Aerial Silk Bind）零负向升力与无冻结收束反馈**：
  - `godot/scripts/player_abilities.gd` & `godot/scripts/player_attack.gd`：缝名契印（`heal_airborne`）空中启动治疗时压制初速至 `clampf(vy * 0.15, 0.0, 28.0)`（严格锁死下限 `>= 0.0` 零向上升力，杜绝起跳治疗飞升逃课），引导期间每帧将空中垂直速度钳制在 `[0.0, 36.0]`，完成或打断第 0 帧立即恢复 `1.0x` 正常重力；治疗完成不施加全局 hitstop 冻结（确保 Boss 战回血完毕第 0 帧冲刺/闪避手感丝滑），保留 `bind_tighten` 音效 + `add_trauma(0.14 / 0.10)` + `0.07` 暖白微闪 + 轻手柄震动；主动移动/跳/冲打断补 `add_trauma(0.08)` 崩线顿挫并严守 `#844` 覆盖层冻结与 C02 退费结算契约。
  - `godot/scripts/player_heal_art.gd`：非低闪模式下随引导进度将透明度由 `0.48 -> 0.76`、尺寸由 `1.08 -> 0.94` 平滑收紧；`flash_enabled = false` 严格锁定首帧 `frame = 2, opacity <= 0.34` 与终态 `frame = 3, opacity <= 0.4`。
- **主角契印本体灵光（`PlayerSealAura`）、`SkillSlash` 强化与双斩对齐、投罐落地/空爆反馈**：
  - 新建 `godot/scripts/player_seal_aura.gd` 并由 `godot/scripts/player_seals.gd` 静态 `preload` 及缓存节点引用（消除 60Hz `NodePath` 查树与双次重复 `sync_state()`）：单个零 GC `_draw()` `Node2D`（相对层级 `z_as_relative = true, z_index = 1`，位于洞窟遮罩 `z=12` / 跨区通道提示 `z=20` / 视野迷雾 `z=40` 之下，直接挂于 `player` 而非 `AnimatedSprite2D`，无 `Line2D`、不占 `ACTION_TRACE_GROUP`/`SECONDARY_GROUP`，空状态 `set_process(false)` 休眠且零绘制像素以保 `player_idle_motion` 像素级 0 差异），呈现司名 1~3 颗绕身绯金丝珠与 `2->3` 满层闭合丝环+轻清响、疾行脚踝风线、司铸 1~2 道肩侧铜钟共鸣弧与 `1->2` 满层亮金、抗击退足底稳态弧，完整遵守 `phase_active` 灯影相位降透、`respawn_reveal_timer` / `presentation_alpha` 渐显隐藏、`ui_input_locked` 冻结旋转与停止重绘、`flash_enabled` 减闪、死亡隐藏与重生/换印清零。
  - `godot/scripts/player_contact_art.gd`：保持单 `SkillSlash` 节点 + `secondary_units == 2` + `z_index == 60` 与低闪首帧契约；强化 `cleave` / 满钟压 `attack_2` 按射程放大至 `1.22×` 并微染绯金；`crosscut` 在 `SkillSlash._draw()` 内补绘对称后斩镜像。
  - `godot/scripts/player_tool_effect.gd`：`shard` 落地播轻铜磕音，空爆（`targets.is_empty()`）同样触发 `_seal_hit("shard", global_position)` + `add_trauma(0.10)`（零回能、不改像素与 `0.35s` 引信）；`cleave`/`shockwave` 有效帧起手叠加 `add_trauma(0.06)`。
- **验证增补与实测结果（Godot 4.6.1 Real OpenGL3 + Headless & Python，全部 0 失败 / 0 脚本报错 / `AUDIO_RETIREMENT pending=0`）**：
  - 在 `godot/scripts/player_melee_feedback_validation.gd` 与 `godot/scripts/seal_combat_validation.gd` 增补 `FeelKit.add_kick`、Boss 斩杀 `0.26s` 跨冻结推镜、精英斩杀与强化升档、AoE 同帧 `extend_hitstop`、实机 `_physics_process` + `move_and_slide` 下的实体敌怪水平后坐与 `bell_guard` / `wall_jump_lock` / `ui_input_locked` 取消及拉打退速上限、起跳上升段 `vy = -710` 与下落段空中悬丝治疗零升力滞空及治疗完成零顿帧即时恢复重力、`#844` 覆盖层冻结与 C02 50% 退费联动、`PlayerSealAura` 相对层级/引用缓存/灯影相位降透/重生渐显/`ui_input_locked` 冻结零重绘/低闪/死亡清零、`SkillSlash` 强化缩放与 `crosscut` 前后双斩、以及 `shard` 空爆测试。
  - 实测 Real OpenGL3 与 Headless 套件全绿：Real-GL `seal_combat`（245/245 + `player_skill_art` 254/254）、Real-GL & Headless `player_melee_feedback`（194/194）、Real-GL `tool_practice`、Real-GL `player_guard_art`、Real-GL `player_heal_art`、Real-GL `player_contact_art`、Real-GL `combat_visual_budget`、Real-GL `player_idle_motion`、`combat_resource_cycle`、`seal_presentation`、`seal_identity`、`melee_recovery`、`player_action_sfx_sync`、`reliability_hitstop_clock`、`audio_retirement`、`player_action_buffer`。
  - Python 卫生门禁全绿：`audit_ui_translations.py`、`test_ui_text_colors.py`、`check_font_coverage.py`、`audit_export_contents.py`、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py`。

## 2026-12-05：针姬灵巧移动底盘、边缘容错、三级落地重量与动态双焦运镜（R3 / WP-1）

- **非对称跳跃弧线、顶点悬停与空中悬丝治疗零升力收敛（`godot/scripts/player_controller.gd`）**：保持共享常量 `GROUND_MOTION.GRAVITY := 1850.0` 原样不动，新增导出调参 `apex_velocity_threshold := 120.0`、`apex_gravity_mult := 0.55`、`fall_gravity_mult := 1.25`、`apex_air_accel_mult := 1.12` 与 `wall_coyote_time := 0.09`；当 `heal_timer > 0.0 and _heal_airborne()` 时施加零升力微重力 `velocity.y = clampf(maxf(0.0, velocity.y) + gravity * 0.05 * delta, 0.0, 36.0)`（起跳瞬间发动治疗立即截断负向速度，零继续爬升）；普通/二段/蹬墙跳与下劈 `pogo`（`jump_apex_eligible` 显式门控，平走跌落台沿按住跳键不误触发）在顶点窗 `velocity.y ∈ (-25.0, 120.0)` 施加 `0.55×` 重力与 `1.12×` 空中水平加速，配合起跳帧中点步长补偿将 60Hz 单跳峰高严格锁在 `142.17 px`（30/60/120Hz 漂移 `0.17 px < 2.5 px`，100% 守住 Ch01 `144 px` 台阶净空）；下落速度超过 `260 px/s` 后平滑渐进过渡至 `1.25×` 重力，兼顾短距初落体曲线与高处干脆下坠（深井无 `<3600` 终端速度封顶）。
- **分离式地面/空中/折返曲线、上身前倾与滑步微尘（`godot/scripts/character_ground_motion.gd`、`godot/scripts/player_animation.gd`、`godot/scripts/player_movement_art.gd`）**：保留 `GROUND_MOTION.ACCELERATION := 9.5` 与 `approach_speed()` 原样守卫敌怪运动学，新增 `approach_player_speed()` 分离地面起跑 `11.5` / 松键自然滑停 `9.6`（兼容全图斜坡停驻契约） / 180° 折返 `16.5` / 空中加速 `10.5`（顶点 `×1.12`） / 空中收束 `9.8` / 空中反向 `13.5`；`run` 态严禁旋转 `player.sprite`，仅以 `RUN_GAIT.HIP` 为枢轴对 `grounded_run.body` 施加克制 `±4°` 加速前倾与急停后仰，并引入足心法线射线采样消除陡坡盒角法线抖动；高速折返与 `turn` 触发时生成受 `POLICY.attach_secondary(..., &"motion", player)` 与 `flash_enabled` 约束的 `PlayerSkidDust`。
- **帧率无关边缘容错、陷阱/隐藏房安全守卫与丝线机动链（`godot/scripts/player_traversal.gd`、`godot/scripts/player_controller.gd`）**：在 `move_and_slide()` 前调用 `PLAYER_TRAVERSAL.apply_corner_correction()`，起跳顶头单侧滑让（`MAX = 8px`、步进 `2px`）与冲刺台沿抬脚（固定 `12px` 水平探距、`MAX = 4px`、步进 `2px`）统一排除 `phase_gate` / `fragile_terrain` / `locked_gate`，并通过 `PhysicsShapeQueryParameters2D` + `PhysicsPointQueryParameters2D`（`collide_with_areas = true`）与隐藏房边界校验拒绝任何推入伤害 `Area2D` 或隐藏房/传送门触发器的位移；新增 `wall_coyote_timer`（`0.09s`，严禁对 `ungrippable_wall` 置位）与 `wall_jump_lock` 渐进转向释放；`Echo-Hook` 正常到点保留水平速度、微弹翻越并刷新空中二段跳与冲刺冷却；`Thread-Dash` 尾速按同向 `1.25×` / 松键反向 `0.55×` 收束，地面起冲离台结束补 `coyote_timer >= 0.06s`。
- **三级脚底锚定落地重量与精灵基准初始化保护（`godot/scripts/player_controller.gd`、`godot/scripts/player_animation.gd`、`godot/scripts/player_movement_art.gd`、`godot/scripts/player_traversal.gd`）**：引入 `sprite_base_initialized` 守卫，确保 `load_sprite_frames()` 加载的 `scale = 0.66` 与脚底基准 `(0, -58.08)` 不被初始化期间的 `_play(&"idle")` 覆盖；分三档零硬直落地反馈——Tier 1（`<620`）轻压 `(1.06, 0.94)` `0.09s` + `88px` 轻尘、Tier 2（`620..1050`）`(1.12, 0.88)` `0.12s` + `128px` 重尘、Tier 3（`>=1050` 或棘线下劈触地）`(1.20, 0.80)` `0.16s` 弹性回弹 + `156px / 0.28s` 重尘 + `FeelKit` `trauma(0.16)` 与合法 `&"down_attack"` 下劈触地脉冲；`_reset_traversal_state()` 完整复位全部状态。
- **激活 `camera_lookahead` 水平平滑前瞻与限速抗抽动 Boss 双焦构图（`godot/scripts/camera_focus.gd`、`godot/scripts/player_traversal.gd`）**：激活 `position_smoothing_enabled = false` 下的 `follow_look_x` 滞回前瞻（同向 `0.14s` 或 `32px` 后平滑推出，步行上限 `15.5 * strength` px、冲刺峰值 `34.0 * strength` px，`strength == 0` 与重生瞬时归零）；在 `boss_arena` 锁内将 `follow_look_x` 衰减至 `0.45×`（组合前瞻上限 `104 * strength` px），并对 `22%` 权重的活跃 `boss_actor` 双焦偏移（`±96px` / `±36px`，零修改 `camera.zoom`）施加 `260 px/s` 最大步速限幅，消除 Boss 跨场瞬移时的单帧抽镜。
- **验证补强与实测门禁（Godot 4.6.1 + Python，全部 `failures=0`、0 引擎报错）**：在 `ability_movement_validation.gd` 与 `camera_focus_validation.gd` 补齐精灵基准 `0.66 / -58.08` 存活、60Hz 单跳峰高 `[140.5, 142.4]px` 与 30/60/120Hz 漂移 `<2.5px`、`vy = -710` 空中治疗零升力、台沿走落不误触发顶点滞空与下劈 `pogo` 顶点滞空、角落滑让与冲刺抬脚对伤害 `Area2D`/隐藏房/`locked_gate`/`fragile_terrain` 的安全拦截、真实 `World` Boss 跨场瞬移双焦步速限幅断言，以及 `ability_movement_validation.gd` 退出前 `audio_retirement.retire_tree(root)` + `AudioDirector` 静态流缓存清空与 `drain()` 排空守卫（消除非 headless 软件 GL 下残留 `player_jump_air.tres` 子资源报错）；全量跑通 `player_idle_motion`、`six_region_route_redesign`、`rain_foundry_experience`、`ending_aftermath`、`room_camera_stability`、`grounded_run`、`ability_movement`、`camera_focus`、`spike_pogo` 及全部 Python 卫生与台账门禁。

## 2026-12-05：CI 合同路径门禁补齐、双材质脚步声接缝与跨章隔离收敛、背包短句全目录门禁（ISS-21 / ISS-22）

- **CI 合同触发路径补齐与导出资源裸路径静态门禁（ISS-21）**：
  - `.github/contracts/room-camera-stability.yml`：在 `on.pull_request.paths` 补齐 `godot/data/demo_ch03_saltwhite_archive.json`、`demo_ch04_broken_string_greenhouse.json`、`demo_ch05_obsidian_pilgrim_road.json`、`demo_ch06_silent_crown_core.json`，确保 Ch3～Ch6 盲落点改动稳定触发相机回归合同。
  - 扩充既有合同的 `paths` 与 `--suite`（不新增 `.github/workflows/` 或额外合同分片）：将 `world_material` 与 `parallax_layout` 挂入 `.github/contracts/w02-six-region-routes.yml`；将 `ending_doors_beat` 及背包短句数据/校验路径挂入 `.github/contracts/narrative-return-journey.yml`；将 `enemy_attack_motion`（含 `enemy_attack_motion*.gd` 与 `original_creature_combat.json`）挂入 `.github/contracts/enemy-motion-transitions.yml`；将 `player_action_sfx_sync` 与音频流/脚步路径挂入 `.github/contracts/motion-melee-feedback.yml`；并在 `.github/contracts/world-catalog-preparation.yml` 补齐 `audio_stream_source.gd`、`player_audio.gd`、`chapter_terrain.gd`、`world_platform_body.gd` 触发路径。
  - `tools/ci/contracts.py` & `tools/ci/test_contracts.py`：在 `lint()` 新增 `lint_runtime_resource_paths()` 静态检查，禁止 `godot/scripts/` 运行时脚本（排除 `*_validation.gd`、`*_preview.gd`、`capture_*.gd` 等非运行时脚本，保留受控封装 `audio_stream_source.gd <= 1`、`hand_drawn_assets.gd <= 1` 与并行迁移中的只减不增豁免 `title_card.gd <= 5`）新增裸 `FileAccess.file_exists("res://` 或裸 `AudioStreamOggVorbis.load_from_file(`；同步补充单测覆盖静态规则、Ch3～Ch6 相机路径选择与 5 个专项 `--suite` 合同挂载。
- **双材质脚步声 0 间隙接缝收敛、地形视觉材质优先级与 Ch5/Ch6 隔离（ISS-22A）**：
  - `godot/scripts/player_audio.gd`：拆分 `FOOTSTEP_SURFACE_BY_ART_THEME` 与 `FOOTSTEP_THEME_BY_ART_THEME`，通过宿主 `_art_theme_id()` 与 `footstep_surface_map()` 将 Ch5（`obsidian_pilgrim`：`obsidian_basalt` / `ember_bridge`）与 Ch6（`silent_crown`：`crown_bone` / `void_bridge`）彻底解耦，消除共用 `"obsidian"` 导致的跨章表面标签串扰；修正 `footstep_material_key()`，在存在多个合格地面滑动接触点时按 `absf(contact.get_position().x - player.global_position.x)` 取最靠近角色脚底中心的碰撞体，并在盒体角点偏移或 `floor_snap_length` 零滑碰行走帧上优先以脚底中心短距射线（`_foot_center_floor_collider`）采样脚下真实支撑体（保留悬空边缘 `test_move` 回退与空中默认材质回退），彻底消除 0 间隙双材质接缝反复横跳。
  - `godot/scripts/chapter_terrain.gd`：修正 `_resolve_footstep_surface()` 优先级，让已通过关联平台显式绑定视觉材质（如 `moss_stone`、`salt_marble`、`greenhouse_loam`、`obsidian_basalt`）的地形优先尊重真实视觉材质，不再被泛化 `kind == "bridge"` 强行覆盖为桥面音效。
  - `godot/scripts/audio_construction_validation.gd`：升级 `six_region_footstep_surfaces()`，新增六区 0 间隙紧邻石台/桥面往返连续横走（`Input.action_press("move_right"/"move_left")`）单调切换与 ±1px 脚底中心精度断言、关联地面视觉材质不被 `kind == "bridge"` 劫持断言，以及 Ch5/Ch6 同 `"obsidian"` 主题下 `ember_bridge` / `void_bridge` 互不串扰断言。
- **背包 Ch2～Ch6 掉落材料首屏短句、前缀风格统一与全六章目录门禁（ISS-22B）**：
  - `godot/data/item_use_summaries.json` & `godot/data/ui_en_hints.json`：为其余 5 章高频敌人掉落材料（`wet_chitin`、`salt_crystal_shard`、`pollen_wax`、`obsidian_splinter`、`crown_echo_shard`）补齐与 Ch1 `moss_chitin` 对齐的首屏用途短句及对应英文译文；修正 `evidence_canal_track` 英文译文缺主语问题；补齐去掉 `【功能】` 前缀后的 5 条功能短句与前缀字面量英译（保留既有 `【功能】` 全文条目供 `item_lore.json` 与展开详情复用）。
  - `godot/scripts/interface_bag.gd`：`short_item_use()` 统一剥离 `【功能】` 前缀，使所有物品首屏短句展示风格一致且不改动展开后的完整铭文与功能说明。
  - `godot/scripts/inventory_map_validation.gd`：合并去重 `#825`/`#831` 重复逻辑为 `_compact_bag_copy_and_full_catalog_gate()`，补齐 headless 视口最小尺寸守卫，并新增覆盖全部六章 `demo_ch01..ch06_*.json` 的 `inventory.catalog` 全量 75 条实装物品首屏单行长度预算（`<= 40` 字）、无 `【功能】` 前缀、非空英文译文与详情展开/收起一致性门禁。
- **本地实测门禁（Godot 4.6.1 + Python，全部 0 失败 / 0 引擎报错）**：
  - `python tools/ci/contracts.py lint`：`CI_LINT contracts=180 workflows=13 errors=0`；`python tools/ci/test_contracts.py`：20 tests OK（Windows 跳过 6 项 POSIX 专测）；
  - `python tools/audit_ui_translations.py`：`UI_TRANSLATIONS entries=12210 problems=0`（`--self-test` OK）；
  - `tools/run_godot_regressions.py`（Godot 4.6.1）：`audio_construction` **1125/1125 PASS**、`inventory_map` **1116/1116 PASS**、`player_action_sfx_sync` **48/48 PASS**；
  - `python tools/build_ledger.py --validate`（`LEDGER_FILES_OK`）、`python tools/test_build_ledger.py`（OK）。

## 2026-12-05：可选试炼状态机收敛、第5章问路清洗、紧凑 HUD 配置闭环与跨区通道接缝修复（ISS-17 / ISS-18 / ISS-19 / ISS-20）

- **第 5 章问路模板漏网清洗与全六章禁词门禁（ISS-17）**：
  - `godot/data/demo_ch05_obsidian_pilgrim_road.json` & `godot/data/ui_en_story.json`：清除 `npc_obsidian_guide.dialogue_topics.route` 末尾残留的升降笼模板套话与硬编码 `按 F`（保留精炼 `route_short`），将顶层 `exploration_hint` 的 `按 F` 升级为 `{key:interact}` 动态占位符并补齐对应英译词条。
  - `godot/scripts/level_dialogue.gd`：解除 `show_dialogue()` 中 `if line.contains("{key:")` 短路，统一走 `authored_control_hints.render(line)`，使未手写 `{key:}` 占位符的旧版按键提示也能随键位重绑实时渲染。
  - `godot/scripts/story_guidance_validation.gd`：新增全六章 JSON 自动扫描门禁，断言所有 NPC 对话/话题均不含 `"无需清空全图小怪"` / `"竖井升降笼"` / `"洞内沿地面与缓坡前进"` 残留套话或裸写硬编码按键（如 `"按 F"` / `"按 M"`），并补充第 5 章 `npc_obsidian_guide` 路由展开/收起及无 `{key:}` 旧句动态重绑回归。
- **可选试炼越界状态机重构（ISS-18）**：
  - `godot/scripts/main_level.gd`、`godot/scripts/region_state.gd`、`godot/scripts/world_residency_inventory_validation.gd`、`godot/scripts/optional_challenges.gd`：将 `_optional_challenge_overhead_dodge` 从动态 `Node` meta 正式收编为 `GROUPS.region_runtime` 托管字段 `challenge_overhead_dodge: Dictionary = {}`（同步更新区域字段清单数 `96 -> 97`）；补齐上方房间长期滞空/蹬墙超时（`OVERHEAD_DODGE_MAX_SECONDS = 2.0`）与水平越出试炼房井口（`OVERHEAD_HORIZONTAL_MARGIN = 32.0`）判退。
  - 修复上方允许房间与击退宽限的状态机冲突：当玩家处于受击击退期进入上方允许房间并落到边沿时，统一转入 `knockback_return_seconds` 返场倒计时，不再于 `tick_knockback_exit` 中 0 帧误退。
  - 下线单数旧键 `airborne_overhead_room`，将第 5 章 `ch05_ash_banner_hunt` 统一迁移为数组 `airborne_overhead_rooms: ["funicular_shaft"]`；引擎层将 `DEFAULT_SPAWN_CONTACT_GRACE_SECONDS = 0.2` 设为全部 9 场可选试炼默认兜底（显式配置可覆盖）。
  - `godot/scripts/optional_challenges_validation.gd`：新增受击击退落入 `core_shaft` 边沿在宽限内返场不误退及超时退出、水平越井与长期滞空超时退出、无黑户 meta、废弃单数键拒收与未显式配置试炼默认出生接触宽限回归。
- **紧凑 HUD 设置闭环与远距门牌偏好联动（ISS-19）**：
  - `godot/scripts/controller_preferences.gd` & `godot/scripts/settings_profiles.gd`：将 `"compact_hud"`（默认 `true`，标签 `"紧凑 HUD"`）纳入 `DEFAULTS`、`LABELS`、`visual_default` 预设与 `VISUAL` 方案字段，补全命名方案保存/加载/比较/应用闭环。
  - `godot/scripts/interface_hud.gd`：`apply_compact_hud()` 改为读取真实契印修复布尔状态（不再用 `ends_with("尚未修复")` 文本后缀反推），并删除 0 调用死函数 `apply_opening_hud()`。
  - `godot/scripts/world_wayfinding.gd`：新增 `distant_sign_alpha()`，当玩家关闭 `compact_hud` 偏好时远距实体路牌保持 `1.0` 清晰不透明度，仅在开启紧凑 HUD 时降暗至 `0.63`。
  - `godot/scripts/ui_world_integration_validation.gd`：新增契印布尔状态可见性（反证后缀无关）、`apply_opening_hud` 已移除、`visual_default` 预设重置、Profile 落盘重载/比较/应用保留 `compact_hud` 及开关 `compact_hud` 后远距路牌 `alpha == 1.0 / 0.63` 切换回归。
- **跨区通道冻结残亮、折返闪字、除零防护与落地台材质透传（ISS-20）**：
  - `godot/scripts/world_passage.gd`：`_freeze_current_region()` 冻结源区前先执行 `_suppress_source_portal_caption()`，同步清零源 `wayfinding.nearby` / `key_hint` / `interaction_caption` 并按 `distant_sign_alpha()` 降暗源牌，消除通道口双满亮铜牌同框及步行折返退出首帧旧浮字闪回；`_build_tube()` 对 `absf(dx) < 1.0` 增加安全除零保护；`_build_landing_support()` 向 `PLATFORM_BODY.create(...)` 透传平台 `material` 第 4 参数；抽取共享 `is_text_free_cue()` 去重 `world_passage_validation.gd` 与 `world_passage_network_validation.gd` 重复辅助函数并补齐冻结降暗、折返首帧 `nearby == false`、近垂直 `_build_tube` 有限几何与 `PassageLanding` 材质透传回归。
- **本地验证（已无损 rebase 至 `origin/main` `9f0e8c72d8`，Godot 4.6.1 隔离工作树，0 失败 / 0 引擎报错）**：
  - 必跑 7 套件（`GODOT_REGRESSIONS suites=7 failures=0`）：`optional_challenges`（`checks=568 failures=0`）、`story_guidance`（`chapters=6 arrows=0 npc_story=true dialogue_panel=true`）、`ui_world_integration`（`PASS failures=0`）、`settings_profiles`（`checks=162 failures=0`）、`world_residency_inventory`（`checks=754 failures=0`）、`world_passage`（`131 checks`）、`world_passage_network`（`checks=275 failures=0 physical_roundtrips=5`）。
  - 额外关联套件：`controller_comfort`（`32/32`）、`world_wayfinding`（`84/84` + `INTERACTION_TARGETING 40/40`）、`obsidian_experience`（`209/209`）、`settings_construction`（`164/164`）、`settings_comparison`（`30/30`）、`settings_comparison_world`（`23/23`）。
  - 翻译、导出、配色与台账/CI 门禁：`tools/audit_ui_translations.py`（`entries=12259 problems=0`）、`tools/audit_export_contents.py`（`presets=3 reachable=522 dynamic_loaders=0 errors=0`）、`tools/test_ui_text_colors.py`（`literal=0 exemptions=1 unused=0`）、`tools/build_ledger.py --validate`（`LEDGER_FILES_OK`）、`tools/test_build_ledger.py`（OK）、`tools/ci/contracts.py lint`（`contracts=180 workflows=13 errors=0`）、`tools/ci/test_contracts.py`（`18 tests OK`）。

## 2026-12-05：敌人碰撞契约解耦、防双伤默认化与地面运动学统一（WP-4 / ISS-11、ISS-13、ISS-14、ISS-15、ISS-16）

- **单段位移防双伤默认不变量与策略继承补齐（`ISS-13`）**：在 `godot/scripts/enemy_actor.gd::shares_body_and_strike_contact()` 为全部单段移动攻击（`type in ["vault", "lunge", "dive"]`，排除多拍 `combo`）默认启用身体与招式共享受伤回执（显式 `share_body_and_strike_contact: false` 可覆写），一次根治 `cage_pounce`、`obsidian_elite_impale`、2 招 Boss `vault`、`chariot_charge`、`bellwheel_roll` 与 5 招 `dive` 等全部 16+ 招双倍扣血漏洞；在 `godot/scripts/enemy_lifecycle.gd::inherit_species_motion_policy()` 补齐 `share_body_and_strike_contact` 继承并允许 `min_runway >= 0`（显式 `0` 覆写可继承）。
- **静态地形与玩家碰撞解耦及方向格挡稳定化（`ISS-14`）**：在 `godot/scripts/player_damage.gd::take_damage()` 与 `godot/scripts/enemy_attack_phases.gd`、`godot/scripts/enemy_actor.gd` 间通过瞬时元数据（`INCOMING_DIRECTION_META` / `GUARD_SOURCE_META`）仅向正面格挡判定传递来袭方向与本帧位移前/起跳源坐标，同时保持 `source_position` 恒为敌人真实碰撞位置 `actor.global_position`（避免越身跃击把未举盾玩家反向拉回起跳点，兼顾正面举盾稳定格挡、背击破防与真实物理击退方向），并记录格挡成功回执；在 `enemy_attack_phases.gd` 与 `enemy_lifecycle.gd` 中令飞行 `dive`、受击击退 `knockback_velocity`、收招滑步 `recovery_velocity_x` 调用 `enemy_motion_sweep.gd::constrain(..., false, true)` 忽略玩家胶囊体（仅被真实静态地形阻挡），保留 `constrain` 3/4/5 参数签名兼容；对保留不穿玩家的地面 `lunge`/`combo`，在触发 `recover_on_travel_block` 前以忽略玩家的纯地形复扫区分「真实静墙/边界阻挡」与「贴脸命中玩家身体」，避免贴脸打玩家时误断连段。
- **地面运动学默认契约、实墙盲区、碰顶早落与 8.3px 脚底对齐（`ISS-15`）**：在 `godot/scripts/enemy_attack_choice.gd` 移除优先级倒挂的 `vault_min_runway` 旧键，非 Boss 地面 `vault` 默认启用 `min_runway = 40.0`（支持单招式显式 `min_runway: 0` 覆写），并在 `attack_can_reach_target()` 增加轻量前向短距静态地形射线探测（`enemy_motion_sweep.gd::has_static_terrain_ray_hit`），贴近实墙或试炼封门时不原地傻跳；在 `godot/scripts/enemy_attack_phases.gd` 将非 Boss 地面 `vault` 默认 `land_on_rise_block = true`，上升碰顶复检测目标水平包络以捕获斜跳撞挑檐角，触发 `vault_rise_blocked` 早落后立即收束水平冲速消除贴地滑冰，并通过 `constrain_box` + `_vault_landing_box` 对齐 `vault` 竖直落地盒底边与 `enemy_ground_body.feet_offset` 消除 ~8.3px 交接台阶；在 `godot/scripts/enemy_ground_body.gd::land_after_vault()` 补 `_clamp_movement_bounds()` 与卡陡坡停滞/总时超时保护防止 AI 永锁。
- **状态复位与 Boss 55% 相变清场（`ISS-11`）**：在 `begin_attack`、`reset_for_respawn`、`_check_boss_phase_transition` 与 `react_to_hit` / `update_recover` 显式清零 `pose_loop_role`；`_check_boss_phase_transition` 触发 `phase_pause` 当帧立即清零 `knockback_velocity = 0.0` 并调用 `_stop_parade_layer()` 停止 `parade_voice`。
- **验证脚本按能力域拆分、修复 `#799` 假精英单测与真实物理回归（`ISS-16`）**：将原 ~1870 行 `enemy_attack_motion_validation.gd` 拆分为 `enemy_attack_motion_fixture.gd`、`enemy_attack_motion_travel_checks.gd`、`enemy_attack_motion_vault_checks.gd`、`enemy_attack_motion_flight_boss_checks.gd`、`enemy_attack_motion_physics_checks.gd` 5 个子模块并由 `enemy_attack_motion_validation.gd` 汇总输出原 `ENEMY_ATTACK_MOTION` 标记；修复 `_check_crown_nook_roll_recovery` 真正走 `Enemy.configure(spec, "")` 校验精英配置合成；为 L69 旧扫掠用例补齐 `await physics_frame`；新增 `StaticBody2D` + 真实 `Player.tscn` + `await physics_frame` 回归覆盖 `ISS-11` / `ISS-13` / `ISS-14` / `ISS-15`。
- **本地实测门禁（Godot 4.6.1 + Python，全部 `failures=0`）**：`world_neighbor_gameplay_live` 52/52、`enemy_attack_motion` 899/899、`damage_receipt` 18/18、`enemy_combat_continuity` 225/225、`enemy_motion_transitions` 112/112、`boss_behavior` 1071/1071、`ability_movement` 0 failures；邻近回归 `enemy_lifecycle_regression` 31/31、`player_upgrade_regression` 52/52、`enemy_ai_behavior` 201/201、`player_melee_feedback` 128/128、`boss_combat_identity` 338/338 全绿；`audit_export_contents.py`（`EXPORT_AUDIT_PASS`）、`build_ledger.py --validate`、`test_build_ledger.py`、`build_list.py --check`、`contracts.py lint`、`test_contracts.py` 全部通过。

## 2026-12-05：Boss 二阶段开场、竞技场边界、闪移统一与小怪预警精修（#762 / #728 B4 / ISS-09 / ISS-10 / ISS-12）

- **闪移落点统一与防穿墙 / 防零向量哑弹（ISS-09）**：新增共享辅助脚本 `godot/scripts/enemy_blink_landing.gd`，统一收敛 `godot/scripts/enemy_effects.gd`（小怪 `blink`）与 `godot/scripts/boss_combat_style.gd`（Boss `blink_destination` / `mirror_committed_shift`）的闪移落点、单次地形扫掠与起射保护——先读取 `actor.movement_limits()` 有限边界（天然涵盖 `arena`、`platform` 与默认 `leash_radius`）夹紧期望 X，再执行唯一一次 `enemy_motion_sweep.gd::constrain(..., false, true)` 严禁在被实墙拦下后做二次无条件 `clampf` 穿墙；同步在双方统一 `is_zero_approx(aim_dx)` 转向保护与 `origin == attack_target` 零向量弹道回退，并为 `godot/scripts/interpolation_arrival_validation.gd` 的非 Boss 跨屏插值夹具显式放开 `leash_radius` 以专注校验长距插值语义。
- **全六位 Boss 二阶段招牌开场、竞技场边界与地面净空收敛（ISS-10）**：
  - `godot/data/boss_behavior_trees.json`：为第 6 章 Boss `silent_crown_core` 补齐位于首位的二阶段一次性必出招牌开场 `crown_gate_opening`（`when: "always", phase: 2, first_attack_in_phase: true, opening: ["boss_key_gate"]`），并将普通地面连招分支 `gate_then_ground` 移至 `keys_cover_escape` 之后，消除玩家滞空跳过开场或落地反复抢首位的问题。
  - `godot/scripts/boss_behavior_brain.gd`：新增 `_phase_opener_moves` / `_is_phase_opener_branch` / `_needs_approach_for_phase_opener`，仅在真正释放二阶段 `first_attack_in_phase` 招牌开场招式时才写入 `committed_phases[phase] = true`；远距进二阶段（如 Boss 3 `dx = 420px` 或 Boss 2 `dx = 520px` / Boss 5 `dx = 560px`）时，先由拉近招式或平滑 `approach` 缩短至射程内，不再永久吞掉二阶段招牌开场，同时保持冷却门禁与一次消费契约。
  - `godot/scripts/boss_combat_style.gd`：复用 `_arena_hazard_bounds` 统一场域边界，升级 `_fit_side_cage` 在保留 `shared_wound_receipt` 与交错节律的前提下沿开阔侧压缩布阵（守住 125px 中心安全出口，杜绝贴墙叠圈与中近墙回退破口）；修正 Boss 2 `scissor_knot_row` 靠墙排布，仅在 Boss 身前按非重叠命中净距（`>= 2 * (radius + 23)`）安放可容纳的结阵，彻底避免靠东/西墙反推长到 Boss 背后或三圆重叠成死墙。
  - `godot/scripts/enemy_commands.gd`：将地面地形落位硬编码 `40` 替换为 `float(actor.ground_clearance)`。
- **小怪俯冲/扇面预警参考系与偶数扇面精修（ISS-12）**：在 `godot/scripts/minor_enemy_skill_art.gd` 抽取 `RANGED_MUZZLE_OFFSET` / `ranged_muzzle_offset()` 供 `enemy_effects.gd` 与扇面预警共用；`dive_warning_heading()` 改读实时 `actor.global_position` 消除飞行正弦悬停漂移；`fan_warning_angles()` 在 `count > 5` 且偶数时输出不含 `0.0` 假中线的对称分位角；抽取 `_fan_spread()` 与 `fan_warning_color()` 补齐 `_draw_fan_warning` 的 `is_finite(spread)` 保护，并清理零生产调用的 `censer_warning_heading()`。
- **回归与验证（Godot 4.6.1 + Python，全部 0 失败、0 引擎报错）**：在 `boss_behavior_validation.gd` 补齐实墙阻隔防穿墙、纯 `leash_radius` 限位、双端零向量弹道回退、全 6 位 Boss 滞空与远距进二阶段开场及 Boss 4/Boss 2 贴墙边界回归；在 `sparring_hall_validation.gd` 补齐自定义 `ground_clearance` 落位校验与跨平台/无头截图安全守卫；在 `minor_enemy_skill_art_validation.gd` 补齐共享炮口偏移、飞行悬停实时俯冲向量、`echo_wheel_elite` 暖朱红 `#f08256` 色值、`count = 6` 无 `0.0` 假中线与 `NAN` spread 回归。实测全绿：`boss_behavior` 1133/1133、`boss_combat_identity` 338/338、`sparring_hall` 166/166（无头与实机 GL 双通）、`sparring_tool_acceptance` 7/7、`minor_enemy_skill_art` 5917/5917、`interpolation_arrival`（实机 GL 240fps）41/41；`audit_export_contents.py`（`reachable=523 errors=0`）、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py` 全绿。

## 2026-12-05：修复标题菜单叠层闪现与坏档告警、PCK 二进制脚本探测及契印音效统一加载（ISS-07 / ISS-08）

- **PCK 二进制脚本探测与契印音效统一加载（ISS-07）**：
  - `godot/scripts/title_card.gd`：将 5 处裸 `FileAccess.file_exists("res://scripts/...")`（`save_inspector.gd`、`display_dialog.gd` ×2、`ui_language.gd`、`settings_dialog_layout.gd`）统一替换为 `ResourceLoader.exists("res://scripts/...", "Script")`，同时兼容 `script_export_mode=2` 导出 PCK 内的 `.gdc`/`.gd.remap` 二进制脚本及 `tools/run_title_card_contract.py` 最小隔离工程下的安全跳过。
  - `godot/scripts/audio_stream_source.gd`：完善 `.wav` 统一加载链路——已导入/PCK 环境优先走 `ResourceLoader.load(path, "AudioStream")` 并 `.duplicate()` 隔离实例以防循环标记串扰；未导入源码环境直接解析标准 RIFF/WAVE PCM（8-bit 无符号转有符号与 16-bit 小端单/双声道）并在非 PCM WAV 上回退 `AudioStreamWAV.load_from_file(path)`、对损坏文件静默返回 `null`。
  - `godot/scripts/seal_presentation.gd`：将 58 个契印提示音（19 契印 × `prepare`/`active`/`hit` + `unblockable.wav`）从裸 `ResourceLoader.exists` + `load` 旁路改为统一经 `AudioStreamSource.load_stream(path)` 加载，保持节点本地 `_streams` 生命周期与退休清理语义不变。
  - `godot/scripts/player_action_sfx_sync_validation.gd`：在 `_swing_source_selection()` 结束及早退路径释放打包器句柄并清理 `user://swing_selection.tres` / `user://swing_selection.remap` / `user://swing_selection.pck` 临时文件，补断言确认零残留。
- **标题菜单 0 帧 HUD 闪现、坏档告警直显与不透明遮罩（ISS-08）**：
  - `godot/scripts/title_card.gd`：
    - 新增 `_suppress_gameplay_hud()` 与 `_sync_shell_overlay_state()`，并为 `release(suppress_gameplay_hud)` 增加压隐开关；从标题页点击「新旅途」、「设置」、「来源与许可」或坏档槽位回退设置时，在恢复 `ui_shell.visible` 之前同步压隐 `hud_card` 及周边游玩 HUD 控件并抬起 `modal_shade`，消除等待下一帧 `_process` 造成的 1 帧血条/绯线闪现。
    - 读取 `world.get("world_initial_error")`，非空时在标题面板主标题下方显式渲染高对比度告警横幅（`InitialErrorBanner` / `InitialErrorLabel`），文本色优先复用 `ui_shell.IVORY` 并以命名调色板常量 `WARNING_IVORY` 兜底（零字面文本色，通过 `test_ui_text_colors.py`），避免 `ui_shell.hide()` 吞掉启动坏档与暂停自动保存告警。
    - 将标题背景 `Shade` 透明度由 `0.9` 调整为 `1.0`（完全不透明），阻断底层世界神龛交互浮牌透底。
- **回归测试补强与本地 Godot 4.6.1 实测门禁**：
  - `godot/scripts/title_card_validation.gd`：新增带 `hud_card` 及 `visibility_changed` 同步探针的真实风格 `UiShell` 夹具，断言「新旅途」/「设置」/「来源与许可」切换当帧 `hud_card.visible == false`（0 帧闪现）；注入 `world_initial_error` 断言标题页告警可见且文本一致；校验不透明 `Shade`；打包并挂载仅含 `.remap` 的迷你 PCK 端到端验证 `ResourceLoader.exists(..., "Script")` 探测及 `save_inspector.gd.remap` 区域名解析（测后清理临时文件）。
  - `godot/scripts/seal_presentation_validation.gd`：新增全部 58 个契印 WAV（含 `unblockable.wav`）经 `AudioStreamSource` 加载、循环标记实例隔离、未导入原始 PCM WAV / 8-bit 转换 / 损坏文件优雅回退，以及仅含 `.remap` 的 PCK WAV 隔离加载断言（测后清理临时文件）。
  - **本地实测全部通过（0 失败、0 引擎报错，已 rebase 至最新主线 `9f0e8c72d8`）**：
    - `tools/test_ui_text_colors.py`：`UI_TEXT_COLORS PASS literal=0 exemptions=1 unused=0`；
    - `tools/run_title_card_contract.py`（最小隔离工程）：`TITLE_CARD checks=68 failures=0`（完整工程 `title_card_validation.gd`：`TITLE_CARD checks=70 failures=0`）；
    - `seal_presentation`：`SEAL_PRESENTATION_VALIDATION: 250 checks, 0 failures`；
    - `seal_system`：`SEAL SYSTEM PASS: 16 checks`；
    - `player_action_sfx_sync`：`PLAYER_ACTION_SFX_SYNC_PASS checks=51`；
    - 额外交叉回归：`achievements`（`53 checks, 0 failures`）、`tools/run_boss_rush_contract.py`（`BOSS_RUSH checks=40 failures=0`）；
    - 规则与元数据检查：`tools/build_ledger.py --validate`（`LEDGER_FILES_OK`）、`tools/test_build_ledger.py`（OK）、`tools/audit_ui_translations.py`（`entries=12258 problems=0`）、`tools/audit_export_contents.py`（`presets=3 reachable=522 errors=0`）、`tools/ci/contracts.py lint`（`contracts=180 workflows=13 errors=0`）、`tools/ci/test_contracts.py`（18 tests OK）。

## 2026-12-05：修复跨帧击杀顿帧升级被吞与双侧横斩受击火花方向（#728 B3 / ISS-05 / ISS-06）

- **跨帧击杀平滑延长顿帧与死代码清理（ISS-05）**：在 `godot/scripts/feel_kit.gd` 新增 `extend_hitstop(add_ms, time_scale)`，当同挥首段顿帧仍在生效时直接在现有 `_hitstop_deadline_usec` 上平滑追加 `add_ms * _hitstop_duration`（受单次剩余上限 `HITSTOP_MAX_SECONDS * _hitstop_duration` 约束，同步更新 `_hitstop_remaining`；若首段顿帧已结束则以 `add_ms` 触发补充顿帧，并遵守暂停 / `hitstop_duration <= 0` / 非法入参防护），同时提供 `_clock_usec_override` 与 `_allow_headless_effects` 测试边界以在 headless 环境下运行真实 deadline 计算；在 `godot/scripts/player_attack.gd` 将跨帧击杀升级改调 `extend_hitstop(stop_delta)`，并清理 `_hit_feedback_profile()` 中与 `trauma` 完全同值的 `kill_trauma` 及不可达 `trauma_delta` 死分支。
- **双侧横斩受击火花朝向与口径统一（ISS-06）**：在 `godot/scripts/player_controller.gd::_spawn_hit_confirm_vfx` 统一 `crosscut` 识别口径（同时兼容 `kind == "crosscut"` 与 `id == "crosscut"`），并将按受击目标相对玩家位置算出的向外 `strike_dir` 传入 `MELEE_FEEDBACK.spawn_hit(...)`，修复命中身后敌人时受击火花刀痕反向朝前的缺陷；删除 `godot/scripts/player_melee_feedback.gd` 中无生产调用的旧别名 `bell_contact_point()` 并同步单测改调 `melee_contact_point()`。
- **真实时钟与双侧火花回归验证（Godot 4.6.1 + Python，全部 `failures=0`）**：升级 `godot/scripts/player_melee_feedback_validation.gd` 的 `RecordingFeel`，调用父类 `super.hitstop()` / `super.extend_hitstop()` 真实执行 `FeelKit` 时钟与 `Engine.time_scale` 恢复逻辑，新增重击首帧 75ms +10ms 跨帧击杀精确延长至 120ms、下劈 40ms +5ms 延长至 50ms、首段结束后补充顿帧、250ms 上限与边界防护，以及 `crosscut` 正反向同时命中身前/身后目标火花严格反向朝外与纯 `kind` 识别断言。实测通过：`player_melee_feedback`（146/146，含 `--device-selection-only` 16/16 与零音频泄漏）、`player_basic_attack_vfx`（2055/2055）、`player_attack_window`（35/35）、`melee_recovery`（70/70）、`player_state_cleanup`（13/13）、`reliability_hitstop_clock`（14/14）、`player_action_sfx_sync`（48/48）、`damage_receipt`（18/18）、`spike_pogo`（29/29）、`ui_build_accessibility`（含 `feel_accessibility` 17/17），以及 `build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py`。未作实体手柄手感或真人盲听评估。

## 2026-12-05：单向平台材质方言、近层减噪节流优化与全区钟龛暖光解耦修复（ISS-03 / ISS-04）

针对 #728（A3/A4/C5）评审中发现的两类视觉与性能问题进行定向修复，不改动任何碰撞体尺寸、路线或存档契约：

- **ISS-03 单向平台语法与碰撞检测修复**（`godot/scripts/flat_map_art.gd`、`godot/scripts/world_material_validation.gd`）：
  - `is_one_way_platform()` 同时识别未禁用的 `CollisionShape2D.one_way_collision` 与 `CollisionPolygon2D.one_way_collision`。
  - `OneWayLedgeGrammar` 按材质区分 `organic` / `truss` 视觉方言：对 `glassvine_bridge` 等有机藤木材质关闭工业金属 V 型桁架与铆钉端帽，改为浅层轻薄有机透光底肋（`z_index = -2`，底深严格高于 Ch4 `TreeCrownBranchFlex` 的 `y_base`），彻底消除与树冠藤枝弧的底沿叠画冲突。
  - 移除 `OneWayLedgeGrammar` 在 `y = top + 0.8` 处重复绘制的顶亮线，统一由 `WalkableEdge`（`y = top`，`z_index = -1`）作为唯一可踩顶缘高亮，消除 0.8px 错位双画线。
- **ISS-04 近层背景减噪减弱动态、热路径优化与钟龛暖光解耦/层级修复**（`godot/scripts/flat_map_art.gd`、`godot/scripts/shrine_presentation.gd`、`godot/scripts/first_court_presentation.gd`、`godot/scripts/level_props.gd`、`godot/scripts/parallax_layout_validation.gd`、`godot/scripts/rest_point_safety_validation.gd`）：
  - 修正 `update_near_occlusion` 在无障碍「减弱动态」（`DECORATIVE_MOTION.enabled == false`）下的行为：取消平滑过渡动画并仅对焦点直接重叠邻域做即时静态降噪，远离主角/交战敌的 `Landmark_*` 与 `FlatNearEdges` 保持完整原始 `base_alpha`，不再全图鬼影化。
  - 为 `_process` 与 `update_near_occlusion` 补齐 30Hz 节流、焦点未显著位移且交战状态未变时的静止帧短路、视口外未淡出节点跳过重算，并以按脚本缓存的属性位掩码 + 复用 `PackedVector2Array` 缓冲消除每帧敌人字符串反射与临时 `Dictionary` 分配。
  - 将全六区 20 座钟龛稳态暖光逻辑抽离至独立模块 `godot/scripts/shrine_presentation.gd`（在 `first_court_presentation.gd` 保留向后兼容与稀疏合同安全转发），将 `ShrineWarmth` / `FirstBellWarmth` 的 `z_index` 由 `-7` 调整为 `-1`（位于地面岩层 `-5/-4` 之上、主角 `0` 与钟龛基座 `5..8` 之后，消除贴地暖光下半圈被地面岩体硬切），并在 `level_props.gd` 清除 `make_save_point` + `save_point` 重复调用 `configure_shrine` 与无用亮绿光环初值。

补充 `world_material_validation.gd`、`parallax_layout_validation.gd` 与 `rest_point_safety_validation.gd` 自动化断言，并以本地 Godot 4.6.1 回归套件与台账校验验证通过；上述自动化检查不能替代真机实玩观感验收。

## 2026-12-05：修复世界宿主祖先链查找、树冠枝台按台独立弯曲与三扇结局门层级遮挡（#728 ISS-01 / ISS-02）

针对 `#836` 引入的世界宿主查找边界与第六章结局门渲染层级缺陷完成根治与回归补齐：

1. **世界宿主祖先链查找（`godot/scripts/level_host.gd`，`ISS-01`）**：
   - `LEVEL_HOST.of(node)` 改为沿祖先链（`node.get_parent()` 逐级向上）查找首个携带 `LEVEL_HOST.META`（`&"level_host"`）的容器节点并返回其宿主引用；未命中时回退返回 `node.get_parent()`（同时守卫 `node == null`），完整兼容单测中直接挂在普通桩节点下的旧用例。
   - 一次修复挂在 `ChapterTerrain` 下的 `TreeCrownBranchFlex`、挂在 `Area2D` 下的 `EndingGateCraft` 与挂在 `FlatMapArt` 下的 `FoundryWheelAxleRef` 无法穿透至 `region_root` 宿主导致弹窗/切区/死亡不冻结与读不到 `player` 的系统性缺陷。
2. **断弦温室树冠枝台独立局部挂载（`godot/scripts/greenhouse_rootrun_art.gd`，`ISS-01`）**：
   - 拆除原把跨度 `y = 948..1494`（高 546px）的 6 块枝台塞入单一锚点的 `TreeCrownBranchFlex`，改为对 `crown_up_a..f` 各自挂载独立 `TreeCrownBranchFlex_<id>` 实例（以单块平台中心为局部坐标原点），彻底消除顶/底枝台被 `DecorativeMotion`（`MARGIN = 260`）误判离屏冻结的问题。
   - 使用 `clock.elapsed` 差值驱动平滑弯曲与叶尖下垂（保持帧率无关、零碰撞体变更，严格遵守减弱动态与弹窗/切区/死亡冻结）。
3. **第六章三扇结局门层级下调与真实绘制收敛（`godot/scripts/ending_gates.gd`，`ISS-02`）**：
   - 核查王座厅背景层（`CrownRunbackLandmarks = -82`、`Landmark_silent_throne = -84`）与主角最低肢体层（静止交互态 `AnimatedSprite2D = 0`、`ThreadDollRunPresentation` 远侧跑动腿 `z = -10`），将四层门体视觉节点统一下调至 `[-14, -11]`（`EndingGateSprite = -14`、`EndingGateCraft = -13`、`EndingGateGlow = -12`、`EndingGateCrest = -11`），保留 `Wayfinding` 交互提示于 `z = 20`，确保角色静止交互与跑动经过门前时全身均在门体前方。
   - 删除 `_draw()` 从未读取过的假字段 `emblem_segments`；将 `ending_b` / `ending_c` 的 `_draw()` 收敛为直接消费 `silhouette_polygon` 与 `crown_points` 绘制，并清理 `ending_a` 钟体下被遮挡的冗余门缝/描边与 `ending_b` 断翼顶缘重复描边。
4. **回归验证（Godot 4.6.1 真实引擎实测，0 失败、0 引擎报错）**：
   - `ending_doors_beat`（`ending_doors_beat_validation.gd`）：新增全局有效 `z_index` 层级断言（严格小于 `0` 与 `-10` 且高于 `-82`）、无 `emblem_segments` 断言、真实几何轮廓差异及 `active_overlay = "map"` / 减弱动态冻结断言——**87/87 PASS**。
   - `greenhouse_experience`（`greenhouse_experience_validation.gd`）：新增真实 `Player` 物理帧踩上 `crown_up_a` 与 546px 上方 `crown_up_f` 产生非零弯曲、以及 `active_overlay = "map"` 冻结 `TreeCrownBranchFlex` 与 `FoundryWheelAxleRef` 的实机回归——**202/202 PASS**。
   - `decorative_motion`（`decorative_motion_validation.gd`）：新增多层嵌套 `region_root` 冻结与三处生产装饰节点冻结断言；隔离合同 `tools/run_decorative_motion_contract.py` **51/51 PASS**，全工程直接运行 **59/59 PASS**。
   - 关联回归：`ending_aftermath` **39/39 PASS**、`world_host` **539/539 PASS**；台账与 CI 卫生 `build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py` 全绿。

## 2026-12-05：UI 焦点闭环、Esc 逐层退出、960×600 与英文防溢出、构筑去重徽标及 HUD 热路径优化（UI-01~UI-04 / WT-05 / BL-07 / #74）

在严格遵循既有多语词表与零并发文件边界的前提下，完成二期 UI 焦点路由、键盘/手柄导航、小屏与英文适配、构筑信息去重与轻量徽标，以及热路径降载与复活预热改造：

1. **[P0 · UI-01] 地图房间边缘焦点解锁、单行图例精简与在图标记筛选（`map_room_navigation.gd`、`world_atlas.gd`、`map_control_layout.gd`、`map_overlay.gd`、`survey_map_view.gd`）**：房间导航仅在存在真实方向邻居（`next != null`）时消费 `accept_event()`，边缘房间方向放行至 Godot 原生焦点路由以退回工具栏/顶栏；精简全境视图单行图例避免英文与手柄键名截断，并在地图工具栏新增 4 态在图标记筛选开关（全部 / 钟龛 / 捷径 / 图钉）；`survey_map_view.gd` 除 `WASD` 外同步响应重映射的 `move_left`/`move_right`/`aim_up`/`aim_down` 平移地图。
2. **[P0 · UI-02] Esc 逐层退出与行囊键鼠/手柄导航修复（`main_level.gd`、`godot/journey/workbench.gd`、`interface_settings.gd`、`pilgrimage_interface.gd`）**：当 `LineEdit`/`TextEdit` 搜索或方案命名框持有焦点时，首次 `Esc`/`ui_cancel` 仅执行 `release_focus()` 并将焦点交回当前页主控/列表，二次按键再关闭整页或工作台；`select_after_horizontal_focus` 兼容 `InputEventJoypadButton` 十字键实时同步右侧详情预览，且纵向 `KEY_UP`/`KEY_DOWN` 步进仅在焦点位于 `bag_grid`（或无焦点）时拦截，不再劫持顶栏分类标签与工具按钮的原生纵向焦点移动。
3. **[P0 · UI-03] 960×600 / 英文 / 大字号弹窗钳制与主界面零碰撞（`dialog_reading_adapter.gd`、`interface_settings.gd`、`interface_build_panel.gd`、`field_contract_desk.gd`、`map_player_pins_runtime.gd`、`map_overlay.gd`、`interface_dialogue.gd`、`interface_hud.gd`、`pilgrimage_button.gd`）**：弹窗阅读适配器记录原始 `preferred_min_size`，按视口预算同步钳制 `host.min_size` 与 `host.size`（含宽标签自动换行与并排 `HBoxContainer` 滚区协同缩放），监听 `viewport.size_changed`，并将纳管范围扩展至 `level` 下对话框（覆盖 `MapPurchaseDialog`、`DeathRecallDialog`、`EndingStoryDesk` 等）；消除设置页 `NPC声音地标` 与 `手柄校准 / 舒适预设` 的 3px 纵向硬重叠；加固构筑页插画说明换行与底部动态键位提示、`FieldContractButton`、图钉工具栏、地图页头、对话选项及 HUD 胶囊的英文防溢出裁切；`PilgrimageButton._refresh_overflow_hint()` 改为测量 `atr(text)` 并响应 `NOTIFICATION_TRANSLATION_CHANGED`。
4. **[P1 · UI-04] 构筑详情去重守卫与轻量进度徽标（`interface_build_refresh.gd`、`field_contract_desk.gd`、`interface_bag.gd`）**：对构筑详情的 `description`/`risk`/`synergy`/`unlock_hint`/`source` 增加规范化同文去重守卫（技能风险段缺失独立文案时自动回退至 `cancel_rules` 并合并重名小标题），杜绝同段连印；为材料/碎钱/前置均已满足的立即可制配方补金色高亮与 `★` 标识，并在 `强化` Tab、契约按钮、`旅记` Tab 及 10 个旅记子筛选补轻量 `(%d)` 数字徽标，同时为可交付心愿的要物格补金色边框与 `★` 徽标（复用既有翻译键，`audit_ui_translations.py` 0 问题）。
5. **[P1 · #74 项 6/9 + WT-05 + BL-07] 热路径降载、UI 轻音效、复活预热与软键盘（`build_system.gd`、`pilgrimage_interface.gd`、`level_overlays.gd`、`main_level.gd`、`map_player_pins_runtime.gd`）**：`BuildSystem` 维护单调 `state_revision` 与 O(1) `hud_state_signature()`，替换 HUD 每帧整树 `hash(build_system.state)` 及 0.4s `JSON.stringify`；HUD `_process` 改为脏标记与按键文案缓存并节流钉选扫描；在支持软键盘平台为 `register_text_entry_window` 及搜索框自动挂接 `virtual_keyboard_show()`/`virtual_keyboard_hide()`；为界面开合、战中切线技/战具、构筑切页与图钉操作补轻量 UI 总线音效；`main_level.gd` 在复活 `spawn_normal_enemies(self)` 后立刻调用 `world_gameplay_residency.warm_enemy_arrival(self, player.global_position)` 消除首帧全区敌人同时激活尖峰。

本地验证（Godot 4.6.1 Headless + 实机 GL + Python，全部 0 失败 / 0 引擎报错）：
- 必跑 14 项：`upgrade_g03_room_navigation`(10/0)、`dialog_dpad_focus`(152/0，含真实房间边缘退回工具栏回归)、`map_control_layout`(710/0，含在图标记 4 态筛选)、`dialog_viewport_fit`(248/0，42 弹窗含 `960×600`+英文+`atr`+关键页面零碰撞+`level` 对话框)、`ui_world_integration`(含 `combat_hud_readiness`，PASS/0)、`inventory_map`(实机 1280×720 GL + headless 均 PASS，含手柄十字键预览/顶栏 `KEY_DOWN`/可交心愿徽标)、`build_slots_ui`(68/0，含详情去重/可制 `★`/徽标/`state_revision`)、`world_map` & `map_player_pins`(含 `survey_navigation_validation` 重映射平移，742/0 与 177/0)、`map_pin_relocation`(28/0)、`ui_build_accessibility`(PASS/0)、`artisan_crafts`(98/0)、`field_contracts`(33/0)、`journal_query`(68/0)。
- 交叉回归：`ui_redesign`(98/0)、`settings_remap`(26/0)、`controller_comfort`(32/0)、`loadout_gamepad_restore`(28/0)、`settings_profiles`(162/0)、`survey_map_knowledge`(200/0)、`reading_scroll`(26/0)、`seal_ui`(33/0)、`journal_desk`(48/0)、`page_type_scale`(35/0)、`ui_text_order`(18/0)、`input_prompt`(53/0)、`skill_branches`(38/0)、`loadout_workbench`(41/0)、`world_enemy_residency`(PASS)、`g02_respawn`(0 失败 / 4 次复活)。
- Python 卫生：`audit_ui_translations.py`(12199 条目 `problems=0`)、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`(180 合同 13 工作流 `errors=0`)、`test_contracts.py`(18 OK)。

## 2026-12-05：镜头防脱钩、六区门口/升降笼覆盖、9 场可选试炼全回归与动态按键/正典译文收口（WT-02 / BL-05 / UI-05 / UI-06 / BL-04）

围绕二期探索镜头连续性、可选挑战原房回归与章节动态提示/译文收口完成以下改动（不触碰任何碰撞地形尺寸、敌人数值、构筑目录或主工作区）：

1. **[P0 · `WT-02`] 镜头防脱钩与六区门口/升降笼 `visit_rects` 补全**：
   - `godot/scripts/room_camera.gd`：① 连续移动（`delta > 0`）离开 `current` 超过 `EDGE_MARGIN` 且 `candidate` 为空（短走廊/门口/井道缝隙）时，保留最近一次有效 `display_bounds` 并维持 `exploration_room` 锁，避免瞬间脱钩释放到全区 `region_bounds` 及进下房硬切；② 瞬移/重生即时更新（`delta <= 0`）先清空 `current`/`display_bounds` 再按落点匹配房间，避免落在邻房 24px 边缘误沿用旧房锁。
   - `godot/data/demo_ch01..06_*.json`：在不改动 `layout_rect` 与 `visit_rects[0]` 的前提下，为全部六区直连门口缝隙（含全六区 Boss 门前通道 `pre_boss_shrine↔rust_crown_hall`、`forge_shrine↔smith_arena`、`dome_approach↔fracture_dome`、`mirror_approach↔mirror_pool`、`throne_approach↔silent_throne` 等）与六区升降笼井道追加零重叠的桥接 `visit_rects`（共 43 段）。
   - `godot/scripts/room_camera_doorway_validation.gd`：新增短缝锁保留、瞬移边缘落点重置与全六区直连门口/升降笼连续覆盖零脱钩断言；同步 `tools/godot_suite_success_markers.json` 与 `tools/test_regression_runner.py` 至 `checks=265`。
2. **[P1 · `BL-05`] 9 场可选试炼宽限对齐与剩余 4 场原房端到端回归**：
   - `godot/data/demo_ch01..06_*.json`：全部 9 场 `optional_challenges` 统一对齐 `spawn_contact_grace_seconds: 0.2` 与受击防误退参数（`knockback_return_seconds: 0.55`、`knockback_drift_return: true`）。
   - `godot/scripts/optional_challenges_validation.gd`：为 `ch01_crown_nook_trial`、`ch02_counterweight_trial`、`ch05_war_graves_trial`、`ch05_ash_banner_hunt` 补齐原房实跑断言（真实余响钟敲响启动、原房 AI 怪/猎物出招、非致命受击不误退、首清发奖、重载存档不复刷），并补齐全部 9 场出生接触宽限实测、消除冗余同区重载以确保稳定低于 180s CI 预算；同步更新 `docs/report/20261130_enemy_combat_tempo_backlog.md`。
3. **[P1 · `UI-05` / `UI-06` / `BL-04`] 动态冲刺按键、残余模板清理与正典称谓/故事译文收口**：
   - `godot/scripts/authored_control_hints.gd` 补齐 `dash`（默认 `Shift`，兼容 `按 Shift` 与 `Shift 冲刺`）与 `thread_dash` 门控指令；`godot/scripts/level_dialogue.gd` 对全部对话统一走 `authored_control_hints.render()`。
   - `godot/data/world_routes.json` 6 处 `"Shift 冲刺拨开计时栅闩。"` 改为 `"{key:dash} 冲刺拨开计时栅闩。"`；`godot/data/demo_ch05_obsidian_pilgrim_road.json` 清除 `npc_obsidian_guide` 残余升降笼模板、`collectibles[3].note` 改为 `{key:interact}` 并统一两处 `逃旗者` → `逃旗手`；`demo_ch01` / `demo_ch02` 6 处 `盐白档案馆` 统一为 `盐白书库` 并为 CH02 `wish_board_landing` 补齐旧愿板潮损说明。
   - `godot/data/ui_en_story.json` 补齐全部新增/变更中文词条的精准英译（严格对齐 `{key:dash}` / `{key:interact}`），修正 2 处 `"book storage"` → `"Saltwhite Library"`、`"Shard change"` → `"Coins change"` 及 6 处 `钟龛` 残余 `niche` 译文，零跨文件重复键。
   - 在 `godot/scripts/input_prompt_validation.gd` 与 `godot/scripts/story_guidance_validation.gd` 补充动态冲刺改键、旧格式对话渲染、CH05 导览清理与正典称谓回归断言。

本地验证（Godot 4.6.1 Headless + Python + npm 工具链，全部 0 失败 / 0 引擎错误）：`room_camera_stability`（265/0，`--player`）、`camera_focus`（86/0）、`six_region_route_redesign`（6 区 1288/0）、`optional_challenges`（541/0）、`challenge_claim`（24/0）、`story_guidance`（PASS）、`input_prompt`（58/0）、`tests/verify_world_narrative`（29/0）、`tests/verify_narrative_ui`（0 失败）、`world_map`（738/0）、`survey_map_knowledge`（200/0）、`first_court_experience`（485/0）、`rain_foundry_experience`（366/0）、`salt_archive_experience`（185/0）、`greenhouse_experience`（184/0）、`obsidian_experience`（209/0）、`silent_crown_experience`（429/0）、`ch06_workshop_experience`（28/0）、`room_ambience_world`（104/0）；`audit_ui_translations.py`（12211/0）与 `--self-test`、`validate_world_narrative.py`、`test_regression_runner.py`（39 OK）、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`（180/0）、`test_contracts.py`（18 OK）、`npm test` 与 `npm run test:campaign` 全绿。

## 2026-12-05：主角战斗手感、铜铃格挡弹反、非暂停冻结、下劈弹跳与契印命中反馈升级（C01 / C02 / C03 / BL-03 / WT-01 / WT-04）

- **铜铃格挡（`bell_guard`）输入缓冲、后摇取消、防悬空锁死与完美弹反手感**：在 `godot/scripts/player_input_buffer.gd`、`godot/scripts/player_controller.gd` 与 `godot/scripts/player_abilities.gd` 为 `bell_guard` 增设输入缓冲（含 `_just_resumed_from_pause()` 暂停恢复边沿过滤），允许取消普攻/钩索后摇并保留欠付 `attack_cancel_lock` 节拍，禁止格挡期内地面/空中起跳导致悬空水平锁死（保留 `player_guard_art_validation.gd:122` 贴墙蹬墙跳转向契约）；在 `godot/scripts/player_damage.gd` 为完美弹反补 55ms 顿帧、0.18 轻震屏（遵守无障碍系数）与手柄震动，并区分铜铃格挡（`guard_grace_cancelable = true`）与线技护盾 `ward`（`false`），允许铜铃弹反后的 `guard_contact_grace` 由主动反击/冲刺/跳跃提前解除保护锁（兼容 `player_action_buffer_validation.gd:329` 与 `player_state_cleanup_validation.gd:68-81` 契约）。
- **非暂停覆盖层冻结治疗与相位（`BL-03`）**：在 `player_controller.gd`（`ui_input_locked` setter 与 `_tick_ui_locked_state`）和 `player_abilities.gd`（`set_heal_audio_paused`）于行囊/地图/构筑/设置等 `ui_input_locked` 期间冻结 `heal_timer`、相位状态与耗能并暂停 `bind_channel_audio`/`heal_voice`（保留 `heal_reserved_cost`），关闭界面后继续引导；仅受击/死亡/主动操作/换构筑才 `_interrupt_heal()`；同步更新 `first_court_experience_validation.gd:209-217` 契约。
- **棘线下劈（`thorn_downstrike`）与 pogo 弹跳手感**：在 `godot/scripts/player_attack.gd` 与 `godot/scripts/player_traversal.gd` 将 `760 px/s` 下坠加速延至 active 首帧触发，在 `apply_downslash_bounce` 清除 `traversal_downstrike_active = false` 并刷新 `air_jump_available = true`，保存并先 `kill()` 上一次 `pogo_squash_tween` 防连弹叠加抢写；同步 `player_ability_art_validation.gd:35` 与 `player_upgrade_regression_validation.gd:181` 契约。
- **上下劈契印距离、`cleave` 偏移对齐、18 份 `seals/*_hit.wav` 激活与战具/共鸣反馈**：在 `player_attack.gd` 将上下劈尺寸与中心偏移按 `attack_reach_mult` 同步缩放、`bell_pressure` 改为单挥收招统一清零使多目标共享增伤与失衡；在 `player_abilities.gd` 为 `cleave` 及前向线技重算 `attack_forward_offset = attack_range * 0.5` 并锁定 `thread_burst` 水平朝向，修复 `try_heal` 无效 `"heal"` 键为 `player._crest()`；在 `godot/scripts/seal_presentation.gd`、`player_attack.gd`、`player_abilities.gd`、`player_damage.gd` 与 `godot/scripts/player_tool_effect.gd` 全面接入 `seal_presentation.play_hit()`（激活 18 份 `*_hit.wav`），为战具与 `crown_resonance` 补分级轻顿帧/震屏/手柄震动/命中确认 VFX/`combat_observed`，修复 `player_tool_effect.gd` 致死命中跳过 `report_skill_contact`。
- **弹幕格反升级、空中二段跳缓冲与战具可取消后摇**：在 `godot/scripts/enemy_attack_effect.gd` 与 `player_controller.gd` 将弹幕格反升级为按 `current_attack_direction` 判方向扇区（支持上/下劈反孢子种子）、清零重力并续 1.2s 寿命，补清脆弹反音 + 35ms 顿帧 + 0.10 轻震屏 + 闪点 VFX，反射弹判伤改为 `get_hurtbox_rect()` 消除穿过 Boss 躯干漏判；在 `player_controller.gd` 开放冲刺/攻击末帧空中二段跳消费 `jump_buffer_timer`；将战具投掷拆分为 `0.10s` 前摇 + `0.18s` 可跳/冲刺/格挡取消后摇。
- **复活/休整清零、幽灵节点过滤与相位穿门补发（`WT-04`）**：在 `player_damage.gd` 统一清零 `hard_respawn` 与 `restore_at_save_point` 的临时战斗状态、计时器、契印叠层、后效增益与闪白（`hard_respawn` 同步清空 `build_system.cooldowns`，`restore_at_save_point` 保留 `build_system.cooldowns` 遵守 `seal_acceptance_validation.gd:93` 与 `build_transaction_runtime_validation.gd:43` 钟龛休整不刷线技冷却契约）；在 `player_attack.gd`、`player_abilities.gd`、`player_tool_effect.gd`、`player_traversal.gd` 与 `enemy_attack_effect.gd` 群组遍历补 `is_visible_in_tree()` 防打中隐藏退场树；在 `player_traversal.gd::update_phase()` 持续期内进入邻近 `phase_gate` `action_range` 时按门去重补发 `ability_action("lantern_phase", ...)`。
- **回归与验证（Godot 4.6.1 Headless + 实机 OpenGL3 + Python，全部 `failures=0` / 0 引擎报错）**：`player_action_buffer`（100/0，实机 GL + headless `AUDIO_RETIREMENT pending=0`）、`player_state_cleanup`（18/0）、`combat_resource_cycle`（154/0，`AUDIO_RETIREMENT pending=0`）、`player_projectile_contact`（30/0）、`seal_combat`（实机 GL 207/0 + `PLAYER_SKILL_ART_VALIDATION` 254/0）、`seal_presentation`（177/0）、`melee_recovery`（实机 GL + headless 73/0，`AUDIO_RETIREMENT pending=0`）、`spike_pogo`（29/0）、`player_melee_feedback`（128/0，实机 GL + headless `AUDIO_RETIREMENT pending=0`）、`player_ability_art`（147/0）、`player_upgrade_regression`（52/0）、`player_guard_art`（119/0，实机 GL + headless `AUDIO_RETIREMENT pending=0`）、`player_action_sfx_sync`（48/0）、`first_court_experience`（`--fixed-fps 60` 470/0）；附加合同交叉验证 `enemy_effect_lifetime`（实机 GL 46/0 + 四族艺术 1725/0）、`tool_practice`（实机 GL 98/0 + `PLAYER_TOOL_ART` 312/0）、`room_camera_stability`（实机 GL `--player` 249/0）、`beam_channel`（11/0）、`upgrade_e06_projectile_sweep`（实机 GL 12/0）、`run_heal_refund_contract`（C02 781/0）、`run_heal_hud_contract`（U03 136/0）、`build_transaction_runtime`（47 PASS）、`seal_identity`（11402/0）、`combat_ledger`（40/0）、`player_heal_art`（95/0）、`player_basic_attack_vfx`（2055/0）、`enemy_lifecycle_regression`（31/0）；Python 检查 `build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`（180/0）、`test_contracts.py`（18 OK）、`audit_ui_translations.py`（12199/0）全绿。

## 2026-12-05：二期音频配乐无缝过渡、升降笼手感音效、交互缓存与能力门回溯指引（S02 / W02 / WT-03 / WT-04）

- **范围：** 收口二期审计 `#74`（项 4/5/6/9/10b）、`#75`（`WT-03`、`WT-04`）与 `#72`（`BL-04` 蹬墙跳音色分化），仅改动允许的 13 份运行脚本与 7 份验证脚本，零新增 `.ogg`/`.wav` 二进制素材，零未注册中文可见文案。
- **暂停防泄漏与配乐无缝过渡：**
  - `audio_ambience.gd` 为 `oneshot_timer`/`anvil_timer` 显式设置 `PROCESS_MODE_PAUSABLE`；`ambient_soundscape.gd::allowed()` 与 `audio_game_state.gd::process()` 增加 `get_tree().paused` 守卫，杜绝暂停/标题页期间泄漏环境或远砧单次音；`audio_music.gd` 与 `audio_game_state.gd` 为游戏时钟型 tween（终幕 Boss 8s 进场、相变交叉淡化、离战/进战淡化、低血量扫频、死亡 1.6s 低通恢复）显式配置 `Tween.TWEEN_PAUSE_STOP`。
  - `audio_music.gd` 将 `finish_crown_entrance`/`set_boss_phase` 升级为双轨平滑交叉淡化（`0.45s`，立即可见新乐章 `boss_player.stream` 并安全回收退场声部）；`enter_combat` 离战淡出期重入战改为从当前 `volume_db` 平滑淡回（`0.35s`）；`start_boss_music`/`stop_boss_music` 与 `audio_game_state.gd::on_player_death` 统一复位战斗层与 Boss 阶段/音轨，避免重开试炼残留 2/3 阶段配乐。
- **关键音效补齐、蹬墙跳差异化与安全生命周期：**
  - `level_boss.gd::set_boss_arena_locked` 接入既有机械落闸/锁舌音效；`level_build.gd` 为构筑面板开关、装备/配置变更及战中切换补齐 `UI` 总线轻量音效，`on_gate_struck` 追踪并先 `kill()` 前序抖动 tween（补 `has_meta` 守卫），`on_ability_action` 补节点在树与有限坐标守卫。
  - `player_audio.gd` 为 0.15s 雨铸运河贴墙滴水回调补 `is_inside_tree()`、`not is_queued_for_deletion()`、`footstep_material == "copper"` 守卫与 `create_timer(0.15, false)` 暂停冻结；为 `wall_jump` 合成清脆程序化踢墙短音（`135ms` 16-bit PCM，仅缓存原始字节数组、单次 `AudioStreamWAV` 随节点即刻退场，保留 `_load_sfx_stream("wall_jump")` 既有契约且零新增 LFS 体积）。
- **升降笼手感音效与交互缓存降载（`WT-03` + `#74` 项 9）：**
  - `cave_lift.gd` 放宽 `riding` 横向容差至实际可站宽度（`±82px`）并按帧位移缩放纵向容差；空笼无人召回提速 `1.6×`（载人行程与 ETA 保持原速）；接入启动/到站/受阻音效；`_refresh_prompts()` 改状态脏检查与键位缓存，停止 60Hz 重复扫 `InputMap` 与覆写标签。
  - `level_interaction.gd` 将交互类型表提为 `const` 字典，按帧与场景状态缓存 `nearest_interactable` 结果供 `world_wayfinding.gd`、`scene_history_prop.gd` 与 `cave_lift.gd` 复用；乘梯或在升降笼操作口更近时优先升降笼并互斥隐藏附近拉杆/NPC 冲突的 `F` 提示；`world_wayfinding.gd` 与 `scene_history_prop.gd` 同步改脏标记刷新。
- **能力门回溯指引（`WT-04`）：**
  - `ability_gate_sign.gd` 与 `level_region_build.gd` 补齐 `bell_guard` 专属钟壳图标并透传 `requires_action`；玩家已获该能力时切换高亮青绿配色（`READY_TINT`）并显示动态按键施放提示（复用意译词条与实时改键），不再误报琥珀色“需要 · XXX”；同步扩充 `ability_gate_signs_validation.gd` 覆盖 `World.tscn` 全 8 项能力与 28 扇动作门。
- **验证：** Godot 4.6.1 本地实跑全部 0 失败、0 引擎错误：`spatial_ambience_world`（21/0）、`spatial_ambience`（165/0）、`music_layer_transition`（340/0，含 `audio_user_volume` 37/0、`audio_voice_budget` 46、`audio_bus_topology` 21/0）、`audio_retirement`（含 `music_phrase_resume`、`player_audio_retirement` 14、`failures=0`）、`audio_landmarks`（39/0）、`ai_music_pack`（200/0）、`audio_construction`（1062/0）、`player_action_sfx_sync`（48/0）、`lift_service`（25/0）、`world_wayfinding`（84/0，含 `interaction_targeting` 40/0）、`world_route_access`（638/0）、`ability_gate_signs`（Main 16 门/7 能力 + World 46 门/8 能力/28 动作门，313/0）、`scene_history`（195/0）、`rain_foundry_experience`（366/0）、`ability_routes_world`（83/0）、`cave_exploration`（6 章 180/0）、`ui_build_accessibility`、`boss_trial`、`fragile_gate_crack`（14/0）及 `build_transaction_runtime`；Python 检查 `audit_ui_translations.py`（12199/0）、`build_ledger.py --validate`、`contracts.py lint`（180/0）、`test_contracts.py`（18 OK）全绿。未做真机扬声器/手柄实听实测。

## 2026-12-05：导出包 `.gdc` 兼容、macOS 锁回收、工作台原子事务、濒死退出防写与标题/暂停返回收口（T02、U06、G-05、G-06、G-07）

- **导出包 `.gdc` 兼容（`title_card.gd`）**：将 `title_card.gd` 全部 5 处 `FileAccess.file_exists("res://scripts/*.gd")` 替换为 `ResourceLoader.exists("res://scripts/...")`，消除全平台 `script_export_mode=2` 导出 PCK 后标题页槽位区域名退化为「旧旅途区域」、成就窗跳过响应式布局及回退语言切换失效；在 `title_card_validation.gd` 增加静态守卫禁止对 `res://scripts/*.gd` 使用 `FileAccess.file_exists`。
- **macOS 崩溃后设置与音量锁回收（`preference_file_transaction.gd`、`audio_volume_preferences.gd`）**：修复 `_owner_running(pid)` 在非 Linux/Windows（含 macOS）恒返回 `true` 导致的永久 `ERR_BUSY` 死锁，统一在非 Linux 平台调用 `OS.is_process_running(pid)` 并新增 `STALE_LOCK_SECONDS = 60` 过期锁兜底回收；在 `settings_persistence_validation.gd` 与 `audio_volume_preferences_validation.gd` 补齐 macOS 死进程与过期锁回收回归（同时守住未过期活锁 fail-closed）。
- **16 类 `journey_desk_store` 原子事务与 Windows `.bak` 安全替换**：`journey_desk_store.gd` 迁移至 `preference_file_transaction.gd` 原子事务（每路径目录锁 + 唯一临时文件 + 回读完整性校验 + Windows 无覆写替换与失败回滚 + 启动/读前 `.preference-backup` 自动恢复）；加固 `world_state.gd::_install_backup_file` 与 `world_save_backup_job.gd::_rename_backup`，安装 `.bak` 前先将旧 `.bak` 移至同目录唯一暂存名，安装失败时回滚旧 `.bak` 再清理 `pending`，杜绝旧备份与新备份双失。
- **濒死强退/暂停退出防写 `hp=0` 与新旅途竞态/按档工作台归档**：`application_close.gd` 与 `pause_menu.gd` 在 `player.hp <= 0` 或 `death_timer > 0` 时改为同步落盘单次原子重生安全快照（结算未记账的死亡归途结并写入 `hp = max_hp`、`energy = 0`、`entry = active_spawn`），杜绝写入 `hp=0`、污染 `.bak` 或同帧强退绕过掉钱；`world_save_backup_job.gd` 新增不关闭工作者的 `drain()`，`level_journey_data.gd::preserve_previous_journey` 先等待后台备份线程结束再在 `WORLD_STATE_SCRIPT._file_write_mutex` 内一并归档并清理主档、`.bak`、该槽 `user://journey_desks/*_<sha256(save_path)>.json` 及 `user://journal_marks_<sha256(save_path)>.cfg`（保留其他槽与全局安装级记录）；`world_state.gd::_restore_backup_locked` 复用 `_normalize_loaded_data()` 对整型计数做与 `read()` 一致的 `TYPE_INT` 规范化。
- **标题页/暂停菜单退回上一层、拍照窗主题与非中文首启提示**：`title_card.gd` 新增 `SettingsReturnWatcher` 供标题页与 `pause_menu.gd` 共用，从标题页或暂停菜单打开设置/来源与许可后关闭弹窗时平滑退回原标题页或暂停界面并重新暂停（切往其他覆盖层或换槽时自动解除）；`godot/journey/photo/session.gd` 为拍照控制 `Window` 挂载 `ui_shell.theme`；`title_card.gd` 对未保存语言选择的非中文 `OS.get_locale()` 首启系统提供醒目的 `English (EN)` 高亮按钮与纯英文首启提示（严格守住 `display_settings_validation.gd` 不擅改默认保存语言的契约）。
- **本地验证（Godot 4.6.1 + Python，全部 `failures=0` / 0 引擎错误）**：`title_card`（55/55）、`settings_persistence`（64/64）、`audio_volume_preferences`（`AUDIO_USER_VOLUME` 37/37 + `AUDIO_VOLUME_SAVE` 104/104）、`save_recovery`（74/74）、`world_save_backup`（125/125）、`world_death_cache_flush`（35/35）、`application_close`（12/12，守住 `checks=12` 标记）、`save_backup_difference`（21/21）、`difficulty_tiers`（23/23）、`display_settings`（75/75）、`world_resume_regression`（40/40）、`save_desk`（29/29）、`save_product`（45/45）、`reliability_r01`（26/26）、`journey/tests/photo`（17/17）、`achievements`（53/53）、`audio_output`（48/48）、`decorative_motion`（43/43）、`journal_marks`（38/38）、`journey_progress`（16/16）、`settings_dialog_layout`（20/20）、`credits_world`（26/26）、`upgrade_e09_save_writers`（9/9）、`boss_rush`（29/29）、`itinerary_handoff`（34/34）；`audit_ui_translations.py`（12199/0）、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`（180/0）、`test_contracts.py`（18 OK）。

## 2026-12-05：二期英文严重错译清洗、术语表统一、构筑目录去重与静靴/正典收口（UI-04 / UI-06 / BL-04）

- 严重错译与核心术语表统一（`godot/data/ui_en_game.json`、`godot/data/ui_en_hints.json`、`godot/data/ui_en_journal.json`、`godot/scripts/wish_reward_atomic_validation.gd`）：
  - 清洗严重错译：修复 `ui_en_game.json` 中 `"%s · 已访%d间 · %s · 钟龛%d次"` 将房间数与钟龛误译为 `Visited %d times / Gatewardens %d times` 的错误（改为 `Visited %d rooms / Shrines %d times`），同时清洗全部 26 处将 `钟龛` 错译为 `The niche` / `Bell shrine niche` / `Bell shrine Chamber` / `crypts` / `chapel` 的条目（保留真正对应 `守门者` 的 `Gatewarden`）；修复陪练场 `"independent dungeons"` → `"standalone session using your current loadout"`、`"companion training"` → `"sparring"`；修复 `"战具携带量无效"` 机翻病句、`"铭饰边际贡献"` 错译 `"Decorative marginal contribution"` → `"Charm marginal contribution"`、紧凑 HUD 提示 `"crest slots"` → `"seal slots"`，以及 `购买份数` `"未选战具"` 误翻 `"selected"`、`"图钉"` 误翻 `peg`、`Polline` / `Jumpes` / `Missed Packs` / `Monotonous Clock` / `Startlag` / `selected reproduction` 等机翻病句；删除未闭合垃圾词条 `"按 {key:"`。
  - 统一核心英文术语：`碎钱` 统一为 `Coins`（清洗 `ui_en_game.json`、`ui_en_hints.json` 中的 `Resin Shards` 混用并同步更新 `wish_reward_atomic_validation.gd:171` 断言）；`线技`/`线术` 统一清洗 `Line Technique` / `Line Art` / `activity line skill` 为 `Thread Skill(s)`；`战具` 统一清洗 `Weapon` / `Combat equipment` / `Gear` / `activity equipment` 为 `Tool(s)`；`铭饰` 统一为 `Charm(s)`、`契印` 统一为 `Seal(s)`；并将 `UI-03` 过长英文标签 `六区巡礼契约`、`标记当前位置`、`绯线` 精炼为 `Pilgrimage Contracts`、`Mark Here`、`Thread` 以避免窄控件溢出。
- 构筑目录去重与去元词（`godot/data/build_catalog.json`、`godot/data/ui_en_hints.json`）：
  - 拆分全部 6 个线技（`cleave`..`crosscut`）原本三连重复的 `description` / `risk` / `synergy`，全部 12 枚铭饰（`reflux`..`watchmans_knot`）原本重复的 `description` / `risk`，全部 4 件战具重复的 `description` / `risk`，以及 3 枚契印重复的 `description` / `mechanism` 与 `unlock_hint` / `source`；清洗 `snare`、`mine`、`lure` 中元词 `Boss`（改为 `首领`），并在 `ui_en_hints.json` 按既定专名（`Namestitch Seal`、`Bellfounder's Seal`、`Archivist's Seal`、`Thread Momentum`、`Tripwire Spikes`、`Artisan's Spool`、`Clapper Tuning Weight`、`Moss Shell`、`Flower Wax` 等）补齐全部对应英译且零跨文件重复键。
- 静靴去陷阱穿帮与 `棘线下劈` 正典统一（`godot/data/item_lore.json`、`godot/scripts/field_guide.gd`、`godot/data/permanent_ability_roles.json`）：
  - 修订 `item_lore.json:165` `quiet_sole` 文案去除已撤除机制“陷阱”（改为贴合廊下巡夜哨影感知的潜行叙事），同步替换 `ui_en_hints.json` 英译；将 `field_guide.gd:40` 与 `permanent_ability_roles.json:75` 的旧称 `荆棘下劈` 统一为正典 `棘线下劈`（复用 `ui_en_hints.json` 既有词条并清理 `ui_en_journal.json` 失效旧键）。
- 翻译守门加固（`tools/audit_ui_translations.py`）：
  - 新增源文/译文未闭合占位符检查（拦截 `{key:` 等残缺花括号词条，同时仅对 `.gd` 源码字符串拼接片段放行防误报），扩充反回流规则拦截 `钟龛`→`Gatewarden`、`碎钱`→`Resin Shards`、`Decorative marginal contribution`、`independent dungeons`、`Weapon slots`、`Line Technique`、`activity line skill/equipment slots`、`Bell shrine Chamber`、`crest slots` 与重复词机翻病句，更新 `SEMANTIC_GUARDS['线技费用倍率']` 为 `Thread Skill Cost Multiplier` 并在 `--self-test` 补齐正反单测。
- 验证：`audit_ui_translations.py --self-test` 与全量审计（12246 entries, 0 problems）、`validate_world_narrative.py`、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`（180 contracts, 0 errors）、`test_contracts.py`（18 OK）、`display_settings`（76/0 + `LANGUAGE_RESTART`）、`permanent_ability_roles`（552/0 + `WORLD_READING_SESSION` 355/0 + `BUILD_SLOTS_UI_VALIDATION` 65/0）、`UPGRADE_G04`（43/0）、`ui_text_order`（18/0）、`tests/verify_world_narrative`（29/0）、`tests/verify_narrative_ui`（0 failures）、`trap_free_world`（229/0）、`wish_reward_atomic`（53/0）、`death_recovery_map`（70/0）、`quiet_sole_traps`（40/0）、`inventory_map`（GL PASS）、`journal_desk`（48/0）、`ui_world_integration`、`ui_redesign`（98/0）、`build_system`（112）、`build_slots`（49）、`seal_system`（16）、`seal_ui`（33/0）、`seal_identity`（11402/0）、`field_contracts`（33/0）全绿。

## 2026-12-05：最近合并 20 个 PR（#799–#837）问题审计与并行修复拆单规格（#728、#762）

基于 `origin/main`（`1ffe8322`）对最近合并的 20 个 PR（`#799`–`#837`）开展源码级交叉审计，新增 `docs/RECENT_20_PRS_REMEDIATION_PLAN.md` 供后续多 Agent 并行领单修复，不改动运行时生产代码：

1. **P0 主线实锤缺陷定位与修复规格**：逐行记录 `#836` `LEVEL_HOST.of()` 仅查直接父节点导致 `TreeCrownBranchFlex` 死代码及 3 处动画弹窗不冻结、三扇结局门 `z_index = 7` 不透明门体遮挡 `z_index = 0` 主角；`#827` 跨帧击杀 `stop_delta` 与 `FeelKit.hitstop()` 非叠加截止时间冲突被吞、`RecordingFeel` 假桩覆写屏蔽真缺陷及 `crosscut` 身后火花反向；`#824` 关联扫雷发现 `title_card.gd` 残留 5 处裸 `FileAccess.file_exists("res://scripts/....gd")`（在 `script_export_mode=2` 导出包失效风险）与 `seal_presentation.gd` 58 个 `.wav` 绕过 `AudioStreamSource`；`#837` 单段长位移防双倍扣血漏掉 16 招、漏入 `inherit_species_motion_policy` 继承列表以及小怪 `blink` 实墙扫掠后二次 `clampf` 穿墙隐患。
2. **P1/P2 架构与测试门禁收口清单**：涵盖 `#834` 近景遮挡淡出作用于背景层与 Ch4 单向枝台双套底沿叠画、`#832` Boss 6 二阶段缺一次性招牌开场与远距吞开场及 Boss 4 结阵出墙、`#820/#809/#819/#826` 碰撞层混用与逐怪贴运动开关反模式、`#833/#815` 第 5 章 `npc_obsidian_guide` 问路模板漏洗与试炼上方房间受击跳过击退宽限、`#830/#828` `compact_hud` 漏入配置方案白名单与通道源门牌冻结残亮、`room-camera-stability.yml` 漏监听 Ch3–Ch6 JSON 及 `#835/#831` 双材质接缝采样与章节材料短句补齐。
3. **文件互斥并行拆单**：将全部 22 项具体问题（`ISS-01`–`ISS-22`）按独占修改文件边界切分为 `WP-1` 至 `WP-6` 六个互不冲突的工作包，每项均给出精确文件行号、根因复现证明、代码修改方案与必补真实物理帧/图层回归断言。

本地验证：`python3 tools/build_ledger.py --validate`、`python3 tools/test_build_ledger.py`、`python3 tools/ci/contracts.py lint`、`python3 tools/ci/test_contracts.py` 全部通过。

## 2026-12-05：Boss 战深度、二阶段保护、失衡反击与实战陪练 12 场升级（B03、#762）

- **灰冠螳将 `boss_mantis_flurry` 第 2/3 拍 180° 翻向预警**：在 `godot/scripts/boss_skill_art.gd` 为 `SkillVisual` 增加 `combo_subbeat` 子拍预警模式（`state == "active"` 且处于非接触 `windup` 子拍时按 `[start, end]` 进度渲染翻转后方向的 `warning` 帧并尊重降闪设置）；在 `godot/scripts/enemy_attack_phases.gd::update_authored_combo` 的 `prepare1`/`prepare2` 切拍瞬间派生新方向子拍预警并播短促翻向预备音（`prep_*` + 升调 `boss_windup_light`）。
- **终极 Boss `silent_crown_core` 无条件二阶段开场与 `boss_key_rings` 节奏收紧**：在 `godot/data/boss_behavior_trees.json` 新增高优先 `crown_gate_opening`（`when: "always", phase: 2, first_attack_in_phase: true`, `boss_key_gate`），修复空中打进 55% 血线跳过二阶段招牌招的问题，并将 `gate_then_ground`/`royal_advance` 的 `settle` 由 `0.5s` 压至 `0.3s`；在 `godot/data/boss_combat_styles.json` 为 `boss_key_rings` 增补 `face_after_plant: 0.32` 并将 `recover` 由 `1.4s` 收紧至 `1.2s`（保留 `boss_key_return` 不回身契约并守住司铸 `1.15s` 治疗窗）。
- **Boss 二阶段 0.9s 转阶段保护与免碰伤**：在 `godot/scripts/enemy_actor.gd::_check_boss_phase_transition()` 清除残余 `vault_needs_ground_landing`/`vault_rise_blocked`/`knockback_velocity`/`snare_timer`/`trip_timer`/`boss_stagger_meter` 并触发遵守无障碍 `camera_shake` 系数的轻震屏；`phase_pause > 0` 期间 `take_hit()` 拒伤并播重甲弹开提示音，`_on_body_entered()` 屏蔽被动碰伤。
- **Boss 地面模式限界、累计失衡、架刃反击与节点/Tween 健壮性**：在 `godot/scripts/boss_combat_style.gd` 将 `[arena_min_x+r, arena_max_x-r]` 限界、防堆叠最小间距与 `shared_wound_receipt` 泛化到 `garden_staggered_roots`、`garden_side_cage`（优先保留中央安全出口）及 `mirror_position_echo`；在 `enemy_actor.gd` / `enemy_lifecycle.gd` 为 Boss 增加带 `6.0s` 冷却上限的累计失衡槽（阈值 `1.0s` 触发 `0.52s` 踉跄，不破坏霸体与防无限连控）；`saltwhite_contract_judge` `front_guard` 挡刀时触发金属弹刀音、`GuardDeflectSpark`（不入 `CONTACT_GROUP`）并将 `windup` `state_timer` 压缩至 `<= 0.08s` 立即反斩；`enemy_actor.gd::world_residency_active()` 增补 `is_inside_tree() and is_visible_in_tree()` 拦截退场幽灵节点；`enemy_attack_phases.gd` 将不可格挡前摇 `seal_presentation.gd` 改为 `const preload`、节点命名 `UnblockablePresentation`、清理走 `actor._combat_tween()` 并在 `enemy_lifecycle.gd::reset_for_respawn` 统一回收。
- **实战陪练场（`sparring_arena.gd`）体验修复与全 12 场回归**：`begin()` 同步继承 `level.player` 的 `difficulty_damage_bonus`、`difficulty_mercy`、`footstep_material` 与 `accessibility` 独立副本；波次切换增加 `0.6s` 地面落点预告、`_plan_wave_xs()` 确保避开玩家当前 `x` 至少 `220px` 并付与 `0.35s` `arrival_guard_timer`；新增轻量 `_toast()` 承接 Boss 二阶段播报；顶栏增显 Boss 名/HP/阶段与当前线技/战具余量/契印层数（复用已有词条，零未译中文）；`finish()`/`close()` 彻底取消活跃敌我弹幕/预警与 `FeelKit` 顿帧/震动。
- **本地验证全绿（Godot 4.6.1 含实机 OpenGL + Python，全部 `failures=0`）**：`boss_behavior`（1071/0）、`boss_skill_art` 实机 GL（818/0）、`boss_combat_identity`（338/0）、`boss_move_matrix`（115/0）、`boss_move_matrix_late`（114/0）、`boss_heal_windows`（62/0）、`boss_heal_windows_late`（62/0）、`enemy_attack_motion`（833/0）、`sparring_hall` 实机 GL（165/0，覆盖全 12 场 `field_01..06` 与 `boss_01..06`）、`sparring_tool_acceptance`（7/0）、`pilgrimage_review_regression`（133/0）、`enemy_hit_feedback` 实机 GL（623/0）、`enemy_lifecycle_regression`（31/0）、`seal_combat` 实机 GL（195/0 + 254/0）、`melee_recovery`（70/0）、`player_contact_art` 实机 GL（178/0）、`world_enemy_residency`（PASS）；`audit_ui_translations.py`（12199/0）、`build_ledger.py --validate`、`contracts.py lint`（180/0）、`test_contracts.py`（18 OK）。

## 2026-12-05：Beehave 发行态去调试指标、CI 耗时表 100% 补齐、失效脚本清理与总账状态行刷新（T03 / V02 / CI 卫生）

- **Beehave 发行构建停用调试指标收集（BL-06）**：
  - `godot/addons/beehave/metrics/beehave_global_metrics.gd`：在 `_enter_tree()`、`_exit_tree()`、`register_tree()`、`unregister_tree()` 守卫 `not OS.is_debug_build()`，发行构建不再向 `Performance` 注册自定义监控器或维护树注册列表。
  - `godot/addons/beehave/nodes/beehave_tree.gd`：在非调试/发行构建（`not OS.is_debug_build()`）下跳过 `SceneTree` `node_added`/`node_removed` 调试钩子、`Performance` 耗时监控、`BeehaveGlobalMetrics` / `BeehaveGlobalDebugger` 注册及 `tick()` 内 `Time.get_ticks_usec()` 与 `blackboard` 调试字段写入；同时将 `_get_global_metrics()` 与 `_get_global_debugger()` 改为 `get_node_or_null` 判空兼容（并保证 `boss_behavior_tree.gd` 退树反注册零空引用）；调试/编辑器/headless 测试态行为完全保留。
- **CI 合同耗时表 100% 覆盖（BL-08）**：
  - 在 `tools/ci/contract_minutes.json` 补齐 `.github/contracts/*.yml` 全部 77 份缺失合同的预估分钟数（参考同类合同已测基准：`reliability-*` 1.0、`upgrade-g-*` 2.9、`fieldwork-i-*` / `advanced-j-*` 3.2、`upgrade-e*` 3.7、`ability-ledges` 10.5、`creature-redraw` 12.0、`player-tool-art` 12.5、`w02-six-region-routes` 14.5 等），总条目 112 → 189（完整覆盖全部 180 份合同并保留 9 份既有 workflow 基准）。
- **清理失效工具脚本与孤儿校验脚本（BL-08）**：
  - 核实全仓零存活引用且实际运行均已失败后，删除 3 份损坏历史工具：`tools/validate_demo_geometry.py`（检查已删平台 `starter_step`）、`tools/validate_itch_enemy_assets.py`（检查已退役 GothicVania 敌人贴图）、`tools/validate_open_asset_policy.py`（检查已删 `const NPC_SPRITES` 段）。
  - 逐一实跑与引用核查 4 份候选孤儿校验脚本后，退役删除 3 份零引用失效/冗余脚本：`godot/scripts/art_direction_validation.gd` 与 `godot/scripts/map_readability_validation.gd`（引用已删 `start_ground` 与旧地图 `ColorRect` 节点，已被 `character_motion_v8` / `world_map` 等现役套件取代）、`godot/scripts/hidden_observation_validation.gd`（其全部检查已完整包含在现役 CI 套件 `hidden_routes_validation.gd` 中）；保留 `godot/scripts/hidden_clue_notes_validation.gd`（被 `godot/scripts/hidden_routes_validation.gd:57` 直接 `preload` 调用，非孤儿）。
- **刷新滞后总账状态行（BL-08）**：
  - 按 `docs/ledger/README.md` 规范刷新 17 份滞后于 `origin/main`（2026-11-26～2026-12-05）的 `docs/ledger/status/*.md`（`V02` 移除过时的“7 段已合并片段登记为待复看例外”并同步 `#709` `LEGACY_ACCENT_SOURCES = {}` 清零事实；同步更新 `A02`、`B03`、`B04`、`C01`、`N05`、`S02`、`S03`、`T02`、`T03`、`T05`、`U03`、`U05`、`U06`、`V01`、`V03`、`W00`），如实保留所有纯真人实机（`T04`）、真机长跑（`W00` 阶段 7）、三端签名公证（`T05`）与纯手绘原画未完项，未触碰 `docs/UPGRADE_TASK_LEDGER.md`。
- **本地验证（Godot 4.6.1 隔离工作树）**：
  - `boss_behavior`：`BOSS_BEHAVIOR checks=1032 failures=0`（0 engine errors）；
  - `tools/check_beehave_cold_import.py`：`BEEHAVE_COLD_IMPORT checks=4 failures=0`；
  - `tools/run_boss_rush_contract.py`：`BOSS_RUSH checks=29 failures=0`；Beehave `custom_monitor` 生命周期探针通过；
  - `tools/ci/contracts.py lint`（`contracts=180 workflows=13 errors=0`）、`tools/ci/test_contracts.py`（18 tests OK）、`tools/build_ledger.py --validate`（`LEDGER_FILES_OK`）、`tools/test_build_ledger.py`（OK）、`tools/audit_ui_translations.py`（`entries=12199 problems=0`）、`tools/audit_export_contents.py`（`presets=3 reachable=521 errors=0`）、`tools/test_regression_runner.py`（39 tests OK）、`npm run test:campaign`（22 项全通过）、`npm run test:ci`、`npm run test:export` 全部 0 失败。

## 2026-12-05：首领连战累积能力与收尾拍、流式退场安全、坠渊回台沿与常驻热路径优化（B03、G02、W00）

- **首领连战累积能力、胜利收尾拍与真 6 关回归**：在 `godot/scripts/boss_rush.gd` 按 6 关进度为 `boss_trial_mode` 注入累积永久能力集（第 1 关 `thread_dash`、第 2 关起含 `silk_wall_grip`、第 3 关起含 `bell_guard`、第 4 关起含 `thorn_downstrike` 与 `double_thread_jump`、第 5 关起含 `lantern_phase` 与 `echo_hook`、第 6 关补齐 `crown_resonance`，不改动独立单章契约）；击杀后立即停表记分段并保留 `0.8s` 胜利收尾拍再切换下一关，同时在 `_swap()` 清理 `FeelKit` 顿帧/震动/震屏。在 `godot/scripts/level_encounters.gd` 守卫 `boss_trial_mode` 跳过 `_spawn_ending_gates`，并在试炼死亡重置中改为先 `_set_boss_arena_locked(true)` 推入安全位再 `reset_camera_after_arrival()` 与 `stop_boss_music()` 重置 Boss 音轨。在 `godot/scripts/boss_rush_validation.gd` 补齐真实 6 关 `Main.tscn` 连战安全位、累积能力、55% 二阶段切换、死亡重置与胜利收尾拍验证（兼容独立 `run_boss_rush_contract.py` 轻量项目）。
- **取消预加载立即摘离 SceneTree 与世代号防 1 帧拒入**：在 `godot/scripts/loader_staging.gd` 为 staging 引入世代号并在 `cancel()` 中同步恢复主世界状态、O(1) 摘离 `RegionRetiring`（先取 `tree` 再 `remove_child(root)`）并立即唤醒旧协程退场使 `loader.phase` 同帧回到 `idle`，彻底根绝退场树幽灵敌人/脆弱门泄漏进实时战斗与取消后 1 帧拒入窗口；清理 `godot/scripts/world_passage.gd` 死代码 `_save_after_unwind`。
- **非致命坠渊回归 `last_safe_ground` 与零碎钱死亡保护旧归途结**：在 `godot/scripts/level_player_frame.gd` 为非致命 `void_respawn` 优先复位至有效的 `last_safe_ground`（校验 finite、非零、高于 `fall_y - 40`）并同步预热常驻/地形/洞岩/平台/镜头，无有效点再退回 `active_spawn`（致命坠落保持回钟龛落归途结）；在 `godot/scripts/level_ground.gd` 保护 `record_death_cache` 于 `lost <= 0`（持有 `<= 1` 碎钱）时不以 `currency: 0` 覆写已有未取回的归途结、不误弹「一半碎钱留在归途结」。
- **死亡复活常驻预热、退出战乐与过关开路音效**：在 `godot/scripts/level_encounters.gd` 的 `on_player_respawned()` 补调 `world_gameplay_residency.warm_arrival()`，在普通战斗死亡重置补调 `audio_director.exit_combat()` 避免战乐滞留阻塞钟龛安魂曲，并在 `open_post_boss_route()` 实际开启 Boss 战后阻挡时补播 `door_open` 音效；在 `godot/scripts/level_residents.gd` 的 `spawn_normal_enemies()` 同步补调 `warm_enemy_arrival()` 立即挂起视窗外敌人。
- **常驻热路径消除每帧 `story_flags` 深拷贝与死元数据微作业**：在 `godot/scripts/world_gameplay_residency.gd` 缓存 `cartography_sellers.json` 并按 NPC 实际依赖旗标快照按需刷新位置（在 `level_residents.gd` 同步加无 `world_states` 快速路径），消除每渲染帧深拷贝 `story_flags`；在 `godot/scripts/level_region_pipeline.gd` 移除每区 7 个无业务读取的 `data/chapters/*.json` 与 `audio_visual_manifest.json` 准备微作业（同步在 `publish_region` 守卫 `not level.boss_trial_mode` 不误生结局门），并在 `godot/scripts/level_demo_state.gd` 改为诊断静态懒读，同步更新 `world_prepare_budget_validation.gd` 与 `world_neighbor_gameplay_validation.gd` 契约。
- **回归验证（Godot 4.6.1 Headless + 实机 OpenGL3 + Python，全部 `failures=0` / 0 引擎报错）**：
  - 必跑套件：`boss_rush`（独立合同 `40/0`；全工程真 6 关 Headless `139/0` 与实机 GL `139/0`、`AUDIO_RETIREMENT pending=0 observed=32 retired=74`）、`boss_trial`（PASS）、`world_boss_rush_cache`（`6/0`）、`world_staged_build`（`198/0`）、`world_passage`（`126/0`）、`world_enemy_residency`（`57/0`）、`world_interaction_residency`（`148/0`）、`world_prepare_budget`（`142/0`）、`world_neighbor_gameplay`（`10252/0`）、`g02_respawn`（`failures=0 deaths=4`）、`death_recovery_map`（`72/0`）。
  - 关联套件：`all_chapters_demo`（6 章全通）、`chapter_registry`（PASS）、`demo`（PASS）、`ch02_demo`（PASS）、`ending_doors_beat`（`65/0`）、`shrine_return_world`（`20/0`）、`death_cache_placement`（`9/0`）、`world_death_cache_flush`（`27/0`）、`upgrade_integration`（`30/0`）、`world_gameplay_plan`（`1312/0`）、`world_residency_inventory`（`750/0`）、`world_streaming`（`3231/0`）、`world_async_loading`（PASS）、`world_platform_streaming`（`15835/0`）、`world_interaction_safety`（`25/0`）、`world_integration`（`67/0`）、`world_resume_regression`（`40/0`）、`player_state_cleanup`（`13/0`）、`audio_retirement`（PASS）。
  - Python 门禁：`build_ledger.py --validate`（`LEDGER_FILES_OK`）、`test_build_ledger.py`（OK）、`contracts.py lint`（`180 contracts, 0 errors`）、`test_contracts.py`（`18 OK`）、`test_world_passages.py`（`7 OK`）、`audit_ui_translations.py`（`12199 entries, problems=0`）、`check_binary_budget.py`（`0 errors`）。

## 2026-12-04：补齐六区核心地标层次与三扇结局门专属王冠轮廓（#728 A1/A5/A6/C5）

在不改动任何碰撞盒、平台尺寸、敌人数值、任务状态或交互判定的前提下，补齐 `#728` 六区拆解表尚未落地的核心地标可读性与三扇结局门专属辨识语法：

1. **Ch2 铸雨渠（`rain_foundry_service_art.gd`）**：在 `wheel_shaft` 与 `spillway_ladder` 远景层补入低对比铁架立柱、斜撑与水位标尺，在 `wheel_shaft` 增加遵守 `DecorativeMotion` 减弱动态开关的动静参照轮轴（固定轴承座与铅垂刻度对照旋转八辐水轮），并为两房横向横梁平台补充湿铁端帽与顶缘高光，使可走横梁与背景铁架分层清晰。
2. **Ch3 盐白书库（`archive_atrium_art.gd`）**：在 `secret_nook` 与 `sealed_stacks` 远景层补入柔和顶点渐隐的盐白微反光藏路锚点与书堆纵深，并为秘阁、二层阅览廊与封存书堆的阅读跳台补齐盐白高光倒角、细黄铜标线与深墨底沿三层边缘语法（保持未授权中庭图块 `atrium_mezz_west` 原样）。
3. **Ch4 断弦温室（`greenhouse_rootrun_art.gd`）**：在 `tree_crown` 远景层补入远近双层玻璃钢框温室穹架，并为 `crown_up_a..f` 六块单向枝台挂接纯装饰性藤枝受压轻弯与叶尖垂落暗示，严格遵守 `DecorativeMotion` 减弱动态冻结规则。
4. **Ch5 黑曜巡礼道（`obsidian_switchback_art.gd`）**：在 `upper_switchback`、`watch_tower`、`mirror_approach` 补齐 8 处落地暖铁火盆与定向余烬微光，在不整体提亮房间的前提下以局部暖光晕与落脚唇缘反光照亮下一落脚段。
5. **Ch6 寂冠心室与三扇结局门（`crown_runback_art.gd`、`ending_gates.gd`、`ending_doors_beat_validation.gd`）**：在 `core_shaft` 与 `crown_ribs` 远景层补入双层尖拱冠肋纵深节奏与绯线中轴；为王座前三扇结局门新增独立 `EndingGateCraft` 王冠工艺轮廓（`ending_a` 重鸣闭合钟冠门、`ending_b` 断冠裂翼破壳门、`ending_c` 绯线改写菱环织机门，去色剪影即可一眼区分），保留 `EndingGateSprite` 原画底框与 `150×150` 交互盒并遵守减弱动态；同步在 `ending_doors_beat_validation.gd` 补强三门独立轮廓、差异化边界与减弱动态回归断言。

本地验证（Godot 4.6.1 无头回归 + Python 工具链，全部 0 失败）：`ending_doors_beat_validation` 65/65、`ending_aftermath_validation` 39/39、`decorative_motion_validation` 43/43、`rain_foundry_experience_validation` 366/366、`salt_archive_experience_validation` 185/185、`greenhouse_experience_validation` 184/184、`obsidian_experience_validation` 209/209、`silent_crown_experience_validation` 429/429、`world_material_validation` 2650/2650、`narrative_closure_validation` 51378/51378，四条路线探针（`archive_atrium` / `greenhouse_south_root` / `obsidian_lower_road` / `crown_runback`）均 `valid=true`，`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py` 全绿。

## 2026-12-04：全敌人与 Boss 动作节奏、单次受击回执、小怪闪移与相变音效收口（#728、#762）

- **全地面前冲/连段贴边受阻即收招**：在 `godot/data/original_creature_combat.json` 为剩余 6 招地面前冲/连段（`valve_crawler.valve_roll`、`salt_bookmite.book_burrow`、`page_duelist.page_elite_flurry`、`obsidian_bellwheel.bellwheel_roll`、`ash_banner_imp.imp_flurry`、`echo_pilgrim_commander_minor.minor_lances`）开启 `recover_on_travel_block: true`（保留 `imp_retreat` 靠墙反击窗口不变），碰边首帧零位移即入原收招，保留最后有效位移命中。
- **地面弧跃策略与房间继承补齐**：为 `rust_diver.diver_vault` 补 `land_on_rise_block: true`；为 `drain_leech.leech_leap` 补 `land_on_rise_block: true`、`face_after_landing: 0.25`、`face_after_landing_min_dx: 14`；为 `root_cage_hunter.cage_pounce` 补 `face_after_landing: 0.25`；为精英 `obsidian_spearman.obsidian_elite_impale` 补 `min_runway: 40`、`land_on_rise_block: true`。在 `enemy_lifecycle.gd::inherit_species_motion_policy` 扩展继承 `face_after_landing`、`face_after_landing_min_dx` 与 `shallow_underside_release`（不覆盖显式房间覆写或跨招式继承），同步在 `art_requests/minor_enemy_skills_v4/build_list.py` 忽略 `face_after_landing_min_dx` 并清理 `requests.json` 中 `diver_vault` 遗留的 2 行元数据（零原画与提示词变动）。
- **单段长位移防双倍扣血**：为 `active > 0.35s` 的 4 招单段冲锋/弧跃（`diver_vault`、`leech_leap`、`heavy_roll`、`wax_charge`）开启 `share_body_and_strike_contact: true`，单次出招内身体接触与招式打击共享一次有效受伤回执（多拍 `combo` 保留逐拍命中）。
- **小怪闪移（`censor_blink` / `shadow_blink`）防截断、防越界、防背射**：在 `enemy_effects.gd` 对 `blink` 的 `constrain()` 传 `ignore_player_body = true`（保留实墙阻挡），水平限位改为 `actor.movement_limits()` 防止 Ch6 `E07` 闪出领地脱战，落地后按承诺 `actor.attack_target.x` 同步更新 `attack_direction` 与 `direction`，消除前摇换边后弹道从身前反穿自身。
- **飞行俯冲收招回身、数据驱动 Boss 收招回身与同帧相变音效**：为 `bronze_moth`（`moth_dive: 0.32`）、`summoned_page`（`page_skim: 0.29`）、`wax_bee`（`bee_dive: 0.32`）、`falling_clapper`（`clapper_fall: 0.35` 且补 `shallow_underside_release: true`）补齐 `recovery_face_moves`；将 `enemy_attack_phases.gd::face_during_settle` 去除 5 招硬编码改为数据驱动，并在 `boss_combat_styles.json` 仅为前 3 位 Boss 的 4 招（`boss_moss_roots`、`boss_shears_knots`、`boss_mantis_overhead`、`boss_mantis_flurry`）补 `face_after_plant: 0.32`（严守后 3 位 Boss 既有契约）；在 `enemy_actor.gd` 将 `boss_phase_shift_played` 与 `ch06_beat_crown_resonance` 迁入 `_check_boss_phase_transition()`，与 55% 二阶段定格同帧触发。
- **回归与验证（Godot 4.6.1 + Python，全部 `failures=0`）**：`enemy_attack_motion_validation.gd` 778/778（更新 E14/E11 契约并新增 6 招受阻、弧跃策略、4 招单次回执、闪移三项修复、飞行回身、Boss 数据驱动回身与 55% 同帧相变音回归）、`enemy_ai_behavior_validation.gd` (`--fixed-fps 60`) 201/201、`boss_behavior_validation.gd` 963/963、`boss_combat_identity_validation.gd` 337/337、`enemy_combat_continuity_validation.gd` 225/225、`region_beat_layers_validation.gd` 16/16、`enemy_lifecycle_regression_validation.gd` 31/31、`enemy_tactical_roles_validation.gd` 311/311、`enemy_effect_lifetime_validation.gd`（实机 GL）46/46、`enemy_move_matrix_validation.gd` 183/183、`enemy_move_matrix_mid_validation.gd` 173/173、`enemy_move_matrix_late_validation.gd` 231/231、`enemy_move_matrix_elite_validation.gd` 102/102、`boss_move_matrix_validation.gd` 115/115、`boss_move_matrix_late_validation.gd` 113/113；`build_list.py --check`、`build_ledger.py --validate`、`test_build_ledger.py`、`contracts.py lint`、`test_contracts.py` 全绿。

## 2026-12-04：B7 六区地面与桥台双材质脚步声泛化（#728）

- **范围：** `#728 B7`（续 `2026-11-30` 铸雨渠石台/湿格栅分化）。解除 `chapter_terrain.gd` 与 `player_audio.gd` 仅限第二章 `copper`/`rain_stone` 才读取地面 `footstep_surface` 的硬编码限制；在 `world_platform_body.gd` 建立受控白名单材质映射并在 `level_scenery.gd::platform()`（含 `world_prefetch` 预热体领用）与 `chapter_terrain.gd` 透传全六区既有地形与 373 块独立平台/桥台的 `footstep_surface` 元数据。
- **声音映射（零新增二进制音频，复用既有 6 套脚步资产）：** 按章节主题域受控解析，防止跨章表面标签覆盖他章主题或空中继承脚下表面——一章苔钟庭 `moss_stone`（`moss`）vs `bronze_bridge`（`copper`）；二章铸雨渠 `wet_metal`/湿格栅（`wet`）vs `rain_stone`/`sluice_bridge`（`copper`）；三章盐白书库 `salt_marble`（`salt`）vs `vellum_bridge`（`fiber`）；四章断弦温室 `greenhouse_loam`（`fiber`）vs `glassvine_bridge`（`glass`）；五章黑曜巡礼道 `obsidian_basalt`（`obsidian`）vs `ember_bridge`（`fiber`）；六章寂冠心室 `crown_bone`（`obsidian`）vs `void_bridge`（`glass`）。不改动脚步节奏、音量、变调范围、声部预算、混音或碰撞体。
- **验证：** 在 `audio_construction_validation.gd` 补齐六区地形与独立/预热领用桥台的 `footstep_surface` 透传、白名单拒绝、接地采样、实播 `SfxStep` 资产族切换、跨章隔离、空中回退与声音回收断言。Godot 4.6.1 本地实跑 `audio_construction`（1062/1062）、`player_action_sfx_sync`（40/40）、`audio_retirement`（`failures=0`）、`player_motion_continuity`（1328/1328）、`world_neighbor_entities`（1120/1120）、`world_material`（2580/2580）及六区体验与平台流式套件全绿；`build_ledger.py --validate`、`contracts.py lint`、`test_contracts.py` 均 0 错误。未做真机扬声器盲听评估。

## 2026-12-04：六章可选试炼防误退、盲落点镜头预览与问路模板清洗（#728/#762）

- 可选试炼防误退与敲钟保护：`optional_challenges.gd` 支持 `airborne_overhead_rooms` 数组并向后兼容 `airborne_overhead_room`；为 `ch06_bell_tongue_trial` 配 `["core_shaft", "ring_west"]`、`spawn_contact_grace_seconds: 0.2` 与东侧敞口 `knockback_return_seconds: 0.55` / `knockback_drift_return: true`，为 `ch05_ash_banner_hunt` 补 `airborne_overhead_room: "funicular_shaft"` 与 `0.2s` 出生接触宽限，为 `ch05_war_graves_trial`、`ch01_crown_nook_trial` 补 `0.2s` 出生接触宽限，为 `ch04_beeswax_nook_trial` 补 `knockback_return_seconds: 0.55` + `knockback_drift_return: true`、`ch04_root_cage_hunt` 补 `knockback_drift_return: true`。
- 第一章与第二章刷怪/试炼几何修补：将第一章 `ba12` 展宽至 `95px`（`[3580, 998, 95, 24]`）消除 `E04`（孢钟匠）因平台窄于 `86px` 被静默挪位的问题；为第二章 `ch02_counterweight_trial` 内 `CH02_N1`（管炮投掷手）配置局部 `encounter_profile` 紧凑迫击炮弹道（`gravity: 960, projectile_speed: 35`，不动全局物种表），消除向东三弹全坠渊与向西全撞门的问题。
- 六区垂直盲落点镜头预览：对照各区房间几何与 `room-camera-doorways` 规则，在六章 `map_rooms` 补齐 21 处垂直盲落口 `camera_drop_preview`（Ch1 7 处、Ch2 4 处、Ch3 2 处、Ch4 3 处、Ch5 2 处、Ch6 3 处），并在 `room_camera_doorway_validation.gd` 新增全六区远距不变、落口缓动露台、事件锁优先、回退复原与落台交接回归断言。
- 问路模板与动态键位清洗：清洗第六章 `npc_first_pilgrim_echo.dialogue_topics.route` 末尾残余的升降笼模板句并补齐精炼 `route_short`；将第一章 `npc_gear_cartographer` 文本中的硬编码 `"M 打开地图"` 改为动态占位符 `"按 {key:map} 打开地图"`，在 `level_dialogue.gd` 接入包含 `{key:` 时的 `authored_control_hints.render()` 渲染，同步更新 `godot/data/ui_en_story.json` 英文词条并在 `story_guidance_validation.gd` 补齐动态重绑、英文译文与 `route_short` 展开/收起回归。

## 2026-12-04：修复 Boss 二阶段招牌开场、结阵/绯线边界、镜影闪移与陪练场落地（#762）

- 修复陪练场 `boss_06` `boss_key_gate`（`crown_gate_corridor`）漏 `+ 40` 导致的 45 px 悬空空打，并在 `sparring_arena.gd` 挂载轻量 `chapter_terrain`（`floor_height` 返回 `ORIGIN.y`），使陪练场中玩家起跳瞬间触发的 Boss 与小怪地面技能准确接地生成；同步修复 `C5_B01` `boss_bride_mirror` 两处 `constrain()` 传入 `ignore_player_body = true`（保留实心墙体阻挡），防止玩家挡路截断 `BossCommittedArrival`。
- 参照 `boss_01` `root_crown_opening`（#783），在 `boss_behavior_trees.json` 为 Boss 2～5（`sunken_hammer_smith` / `saltwhite_contract_judge` / `broken_string_gardener` / `silent_pilgrim_commander`）补齐高优先 `phase: 2, first_attack_in_phase: true` 招牌开场分支（`boss_shears_turn`、`boss_mantis_flurry`、`boss_bishop_cage`、`boss_bride_dash`；核实 `C6_B01` 已有 `gate_then_ground` 无需重复）。
- 修复 `C2_B01` `boss_shears_knots` 三枚结阵按 `[arena_min_x + radius, arena_max_x - radius]` 约束且靠墙不叠点，保留开阔位原间距与 `shared_wound_receipt`；将 `boss_shears_thread`（`scissor_crosscut`）仰角由 `-0.1` 收小至 `-0.02`，使其在 `cut_escape_lane`（`dx > 225`）全射程实际封住站立退路并保持可跳过。
- 本地 Godot 4.6.1 全量通过：`boss_behavior`（1032/1032）、`sparring_hall`（74/74，含 `boss_06` 站立命中与 `boss_04`/`boss_05`/`field_06` 空中触发接地）、`boss_move_matrix`（115/115）、`boss_move_matrix_late`（113/113）、`boss_combat_identity`（337/337）、`boss_skill_art`（813/813）、`boss_heal_windows`（62/62）、`boss_heal_windows_late`（62/62）、`boss_trial`、`sparring_tool_acceptance`（4/4）；`build_ledger.py --validate`、`contracts.py lint`（180/13, 0 errors）与 `test_contracts.py` 全绿。

## 2026-12-04：背包剩余 19 件三段长文物品首屏短句收口（#728 C3）

- 核对 `godot/data/item_lore.json` 全量 32 件三段长文物品，扣除 `item_lore.function` 已覆盖的 6 件与既有摘要已覆盖的 `currency` 及 6 份证词后，在 `godot/data/item_use_summaries.json` 补齐剩余全部 19 件物品（6 枚 `silent_mark_*` 失声印记及 `moss_chitin`、`crown_splinter`、`pollen_filter`、`burned_banner_ash`、`final_charm_crimson_loop`、`contract_original_fragment`、`salt_page_1_3`、`living_cover_vein`、`greenhouse_song_page`、`worker_badge`、`silent_order`、`seventh_name_parts`、`redline_gate_token`）的一句话首屏用途/来源摘要，严格依据 `build_catalog.json`、`material_exchange.json`、`world_narrative.json` 与六章真实交互编写，不编造未实现机制，完整三段原文均保留在「详情」展开中。
- 在 `godot/data/ui_en_hints.json` 同步补齐全部 19 条新增中文首屏短句的英文翻译，器物名、工匠名、Boss 名与区域名与现有英文词表完全一致，且无重复键值或禁译词。
- 在 `godot/scripts/inventory_map_validation.gd` 新增 `_compact_remaining_lore_cards` 回归验证，覆盖全部 19 件新增物品及 `item_lore.json` 全量 32 件三段长文物品的首屏短句、完整详情展开/收起、跨卡片复位、`item_use_summaries`/`item_lore.function` 100% 覆盖断言及英文词表非空校验。

## 2026-12-04：全六区默认紧凑常驻 HUD、偏好开关与远距门牌降权（#728 C1）

- 将原本仅限第一章开场三房的紧凑 HUD 减噪规则推广为全六区默认行为：满血／满绯线时隐藏重复数字读数、受伤或消耗绯线时即时浮现；未修复契印槽静默不常驻灰字；非悬停、非焦点且非最近使用的右下快捷栏降至 `0.70` 透明度，点击或关闭对应页面后短时保持高亮再回退；完整保留第一章开场三房原有的 `tutorial_hint` 教学接力节奏。
- 在设置界面「阅读、画面与手柄」栏新增持久化开关 `compact_hud`（「紧凑 HUD」，默认开启；关闭后全流程恢复完整数字读数、完整常驻状态与完整快捷栏透明度），通过既有 `settings_persistence.gd` 原子写入 `pilgrimage_accessibility.cfg` 并拒绝非布尔损坏值；补齐 `godot/data/ui_en_game.json` 英文标签与悬浮提示，重排右侧 5 项开关为双行 `TYPE.CONTROL` 布局以保证中／英文及 960×600、32 号阅读字号下无截断、无重叠。
- 在 `world_wayfinding.gd` 将非近距物理门牌降权（远距 `0.63` 透明、靠近恢复 `1.0` 完整显影，独立标题层不变）推广为全六区通用行为。
- 本地 Godot 4.6.1 隔离用户目录验证全绿：`settings_construction`（164 项）、`world_wayfinding`（80 项，含 `interaction_targeting` 36 项）、`page_type_scale`（35 项，全页零截断）、`ui_build_accessibility`（含 `feel_accessibility` 17 项）、`ui_world_integration`（含 960×600／英文／32 号字号开关布局、配置持久化与远距门牌降权）、`first_court_experience`（322 项，`--fixed-fps 60`），以及 `settings_persistence`、`input_settings_regression`、`ui_redesign`、`settings_remap`、`ui_text_order`、`settings_profiles`、`controller_comfort`、`audio_landmarks`、`combat_resource_cycle`、`display_settings`；`tools/audit_ui_translations.py`（0 问题）、`tools/build_ledger.py --validate`、`tools/ci/contracts.py lint`、`tools/ci/test_contracts.py` 均通过。未做真机视觉盲测。

## 2026-12-04：单向踏板视觉语法、近层前景局部淡出与全区 20 处钟龛稳态暖光（#728 A3/A4/C5）

将 #728 对标清单中原本仅限局部样板的 A3、A4、C5 三项可读性规则泛化至全六区，不改动任何碰撞盒尺寸、关卡路线、存档协议或文本配置：

- **A3 单向踏板视觉语法**（`godot/scripts/flat_map_art.gd`）：`add_platform_visual` 自动检测碰撞体 `one_way_collision`；对单向可上穿踏板（含 Ch4 树冠枝台 `crown_up_a..f` 及全六区任意单向架台）改用轻薄顶面切片并省略实心底岩/顶沿，自动挂载 `OneWayLedgeGrammar` 绘制透空底沿、内收托架端帽与高对比可踩亮顶缘，使单向踏板与实心岩体一眼区分，同时严格保留原碰撞盒尺寸。
- **A4 近层前景遮挡局部淡出**（`godot/scripts/flat_map_art.gd`）：为 `FlatNearEdges` 近景视差装饰与各房 `Landmark_*` 装饰登记基础透明度；主角靠近或交战激活敌（含前摇/出手/收招/首领）重叠时仅局部平滑回退透明度，离开或脱战后平滑恢复，弹窗/加载/死亡时冻结；关闭装饰动态（无障碍「减弱动态」）时直接落定为低扰动静稳透明度，消除移动驱动的动态淡入淡出。
- **C5 全 20 处钟龛稳态暖光推广**（`godot/scripts/first_court_presentation.gd`、`godot/scripts/level_props.gd`）：将原本仅 `save_first_bell`（1/20）独享的未安坐低亮安静引导与已安坐稳态暖光按六区主题色温调和推广至全六区全部 20 处 `save_points`（保留 `save_first_bell` 的 `FirstBellWarmth` 契约与预取切换区域后的主题重同步），全面移除激活前后的整节点透明度闪烁与扩散环脉冲。

补充 `world_material_validation.gd`（六区实测与合成单向/实心对照）、`parallax_layout_validation.gd`（六区近景局部淡出、交战敌触发、脱离恢复、弹窗冻结与减弱动态静稳态）与 `rest_point_safety_validation.gd`（全六区 20 处钟龛稳态暖光、色温区分与无闪烁激活）自动化回归；上述检查不能替代真机/真人盲看验收。

## 2026-12-04：飞行俯冲与多束扇面小怪前摇方向预警泛化（#728 B4）

- 将 `godot/scripts/minor_enemy_skill_art.gd` 中原仅硬编码于 `moth_dive` 的俯冲承诺方向定位（`dive_warning_heading` / `source_warning_placement`）泛化至全部 5 招飞行 `dive`（`moth_dive`、`mote_peck`、`page_skim`、`bee_dive`、`clapper_fall`）：保留原画锋芒与贴身尺度，前摇时随锁定目标轴向旋转并贴近起手侧，即便预判目标跨过当前朝向也不再误指，退化零向量时回退原局部位姿。
- 将原仅硬编码于 `censer_rain` 的炮口分束短线预警（`fan_warning_heading` / `fan_warning_angles` / `_draw_fan_warning`，保留 `censer_warning_heading` 向后兼容）泛化至全部 12 招多束 `fan` 与带 `spread` 多发投射（`bell_spores`、`moth_dust`、`censer_rain`、`index_pages`、`bee_stingers`、`pollen_arcs`、`censor_fan`、`bugle_volley`、`crossbow_burst`、`echo_wheel_elite`、`echo_scribe_pages`、`clapper_wave`）：按真实发射角 `(i/(count-1)-0.5)*spread` 在炮口附近绘制暗底+亮芯两遍克制短线，偶数弹幕不画虚假中线，前摇即可读出来袭角度与安全空隙；不可格挡精英双轮改用暖朱红描芯以区分危级。
- 严格遵守单层危险绘制预算（`POLICY.WARNING_Z`，不新增节点、不占用接触/次级装饰额度）与「关闭闪光」无障碍模式（稳态透明度、定格预警帧、无全屏闪白），在释放、受击、绊倒、重生、退场时立即干净清理；不改动 `original_creature_combat.json` 与任何战斗时钟、伤害或碰撞判定。
- 本地 Godot 4.6.1 实机 GL 验证全绿：`minor_enemy_skill_art`（5,851 项，含全部 5 招俯冲、12 招分束扇面发射角逐束对齐及关闭闪光/受击/绊倒清理）、`combat_visual_budget`（44 项 + `secondary_visual_budget` 52 项）、`enemy_visibility`（638 项）、`enemy_effect_lifetime`（46 项）、`enemy_lifecycle_regression`（31 项）、`enemy_tactical_roles`（311 项）、`enemy_ai_behavior`（201 项）、`boss_skill_art`（813 项）、`enemy_hit_feedback`（623 项）均 `failures=0`；`build_minor_enemy_skill_art.py --check`、`build_ledger.py --validate`、`contracts.py lint`、`test_contracts.py` 全通过。

## 2026-12-04：全跨区步行通路泛化入场方向指示与门牌隐藏（#728 C2、续 #814）

- 去除 `godot/scripts/world_passage.gd` 中仅限 `moss_rain_drainpipe`（`DRAINPIPE`）的硬编码门牌冻结隐藏与方向铜牌限制。所有跨区步行通路冻结源区时统一隐藏源入口 `source_portal_id/Wayfinding/Caption` 浮字，取消或折返退回源区时完整恢复原门牌可见性与中/英文译文状态；全部入口（覆盖 `moss_rain_pipe`、`rain_archive_riser`、`upgrade_archive_obsidian_branch_b`、`upgrade_greenhouse_crown_branch_b` 全部 4 处 `interact_to_enter: true` 入口及双向通行口）入场后按真实四向步行方向（左/右/上/下）在通道内显示无文字方向铜牌（目标区徽记 + 朝向箭头，沿坡道对齐），向前走过 `CUE_CLEAR_DISTANCE`（96 px）即隐，抵达目标区或取消退回即彻底清除。不改变通行条件、路线、物理、存档或出入口位置。
- 补齐 `world_passage_validation.gd` 与 `world_passage_network_validation.gd` 对全部 5 条跨区通路（10 处入口、含全部 4 处 `interact_to_enter` 入口）的门牌隐藏、方向与徽记一致性、无文字校验、中英文取消还原、折返还原、离开清除与四向逻辑断言。Godot 4.6.1 本地验证：`world_passage` 124 项通过、`world_passage_network` 275 项通过（5 组往返 `failures=0`）、`world_wayfinding` 80 项通过、`world_staged_build` 168 项通过、`tools/test_world_passages.py` 7 项通过、`tools/build_ledger.py --validate` 与 `tools/ci/contracts.py lint` / `test_contracts.py` 全通过。未做实体手柄或真机视觉评估。

## 2026-12-04：近战单挥打击去重、全招式来刃交集落点与战斗空钩回收音（#728 B3/B5）

- **多目标单挥打击反馈去重与击杀升级差值**：为单次挥砍增加 `attack_primary_feedback_paid` 与 `attack_kill_feedback_paid` 状态并在 `apply_attack_hits` 聚合当帧命中的击杀结果；同一挥扫中多名敌人时仅消费一次主停顿、镜头抖动与手柄震动，若同挥后续帧出现首个击杀则仅补足击杀停顿差值与一次击杀闪帧，不双倍叠加停顿、震屏或震动，保留每名目标原有伤害与回能。
- **全近战招式来刃交集落点泛化**：将 `player_melee_feedback.gd` 中的 `bell_contact_point` 泛化为支持横/纵双向的 `melee_contact_point`（保留 `bell_contact_point` 兼容别名），并在 `player_controller.gd::_spawn_hit_confirm_vfx` 中覆盖全部横/纵普攻（`attack_1`）、各契印重击（`attack_2`）、近战线技（`cleave`/`thrust`/`crosscut`，双侧横斩按相对玩家方向取各自来刃侧）与战斗钩击，无交集时仍回落原有偏移；同步将 `player_contact_art_validation.gd` 的来刃落点校验扩展至全部契印。
- **战斗空钩回收音与发行包 `.remap` 直读兜底**：在 `player_attack.gd::update_attack` 接通已声明的 `hook_reel_played` 与 `hook_reel`（`-8 dB`），仅当战斗 `hook_throw` 有效窗口结束且未挂中目标时播放一次回收音；将 `player_controller.gd::_load_stream_direct` 改走 `audio_stream_source.gd` 并隔离循环标记，兼容导出包仅含 `.remap` 资源的场景。
- **本地验证（Godot 4.6.1 headless + CI 回归与规则检查，全部 0 失败）**：`player_melee_feedback` 119 项（含设备选择 16 项、零退出资源泄漏）、`player_action_sfx_sync` 48 项、`player_contact_art` 178 项、`player_hook_art` 93 项、`player_attack_window` 35 项，另通过 `damage_receipt`（18）、`melee_recovery`（70）、`player_action_buffer`（79）、`combat`、`ui_build_accessibility`（含 `feel_accessibility` 17）、`spike_pogo`（29）、`combat_resource_cycle`（146）、`player_state_cleanup`（13）以及 `build_ledger.py --validate`、`contracts.py lint`、`test_contracts.py`。未作实体手柄手感或真人盲听评估。

## 2026-12-04：书页决斗者双段追刺碰边即收招（#728、#762）

- 只给共享的 `page_combo` 启用现有受阻收招规则。E04 的 1.15 秒收招与 1.6 秒开场冷却不变；虚晃退刺和精英连段不变。
- Linux 标准难度从同一正常游玩存档用键盘走通下层蜡台至东侧蜡台。原版 E04 在左界停住后仍有 19 个攻击帧，额外命中一次；新版第一帧位移为零即进入原 1.15 秒收招，正常行进命中保留，随后回巡。
- Godot 4.6.1 动作回归全过，新增 E04、E07、E14 双侧受阻、最后有效命中、未受阻连击及招式对照。此次实机只验 E04 左侧。

## 2026-12-04：全套六份证词与九份试炼证据背包首屏统一改为短句（UI 试玩验收）

- 六份证词（`testimony_01`～`testimony_06`）首屏统一先交代各自出处；九份支线试炼证据（`evidence_*`）首屏统一直接说明对应工匠、可制作/改制的器物及证据不消耗。
- 完整三段证词与挑战描述均完整保留在「详情」，收起即恢复短句，同时在 `ui_en_hints.json` 补齐全部 15 条英文短句翻译，不改任务、配方、存档或持有数量。
- 背包与地图回归覆盖全部 6 份证词与 9 份试炼证据的首屏摘要、完整原文、展开/收起切换、跨卡片复位与英文词表完整性。

## 2026-12-04：发行包恢复普攻三音轮换（#728、续 #821）

- 主线 Linux PCK 中三个普攻 OGG 只有导入版本；旧版四次按键均播放同一个备用音。普攻选音改用现有的双模式音频探测，仍按原顺序轮换，文件真缺失时才用备用音。不改音频素材、音量、变调范围、伤害、出招或回收时间。
- 同样四次普攻输入在重导出的 Linux PCK 中按 1 → 2 → 3 → 1 开始播放。现有动作音效 CI 加入 raw-only、remap-only 与缺失混合用例，Godot 4.6.1 本地 40 项通过，把判断改回旧实现时精确失败一项。未做实体设备听感评估。

## 2026-12-04：蜡枪兵受阻即收招，静止不叠蜡（敌人动作验收）
- 只给蜡枪兵的熔蜡冲枪启用已有受阻收招规则，不改各摆放点、不改挑枪截空。受阻帧仍执行实际接触判定，但不生成新蜡池；最后一帧有位移时仍可按节奏留下蜡。
- Godot 4.6.1 的动作专项 158 项、AI 行为 201 项、战斗衔接 225 项通过。专项覆盖蜡计时恰好到点的左右边界、最后仍在移动的一帧和重复命中保护。
- 同一索引厅真实存档实机对照：旧版向东在 x5030 原地生成三滩蜡；候选向东首次停止即进入原 0.95 秒收招，保留伤害与正面格挡，静止不落蜡；向西实冲至 x4965 后第一帧受阻收招。中庭摆放点尚待另一次实机复验。

## 2026-12-04：断弦温室树冠回程枝台恢复单向碰撞（T04、#728）

同一正常游玩所得的树心存档、同样的第一根枝台起跳输入，主线 Linux 打包版从正下方双线跃会顶到实心枝台，只能先到西侧、腾出高度再横移。原关卡已把这段设计为单向攀升，但六块返程枝台都被配成实心。仅将六块枝台改为从下可穿、从上承重。不改平台尺寸、跳跃参数、主线路径、钟门或存档。

640×360 打包版对照：候选版的原起跳输入落在第一枝台，随后用正常输入逐一落在六块枝台并抵达树冠，6 点生命、零受伤、零死亡。补充运行时碰撞检查；不代替新玩家或实体手柄验收。

## 2026-12-03：弧跃移动全段排除玩家碰撞体，不再卡在玩家身前或头顶

- 修复 `enemy_motion_sweep.gd` 中 `PhysicsShapeQueryParameters2D.exclude` 返回副本导致排除失效的问题，并按完整 `vault` 招式启用玩家碰撞体排除：覆盖普通地面敌人与地面 Boss（`sunken_hammer_smith`、`silent_pilgrim_commander`）的起跳上升、顶点、下落、贴壁下落、收招落位以及 Boss 半空二阶段打断落位（`enemy_actor.gd`）。
- 非弧跃突进（如蜡枪冲锋）保持原有玩家碰撞停止与方向格挡配合，地形扫掠、移动边界与命中窗口不变。
- 新增同步真实物理帧后的玩家碰撞体回归，覆盖普通弧跃上升/下落、Boss 弧跃与换阶段落位、默认突进拦停及非玩家刚体阻挡。

## 2026-12-03：地面弧跃招式共享最小助跑距离，不再贴平台边原地起跳

- 将 40 像素最小水平助跑下沉到共享地面 `vault` 招式数据（`drain_leech.leech_leap`、`rust_diver.diver_vault`、`root_cage_hunter.cage_pounce`），并由房间级招式覆盖自动继承；不再靠单个刷怪点硬编码补丁，近身普攻、平台边界与弧跃轨迹保持不变。
- 选招时结合现有 `movement_limits()` 判定朝向余量，同时保持领地内交战与 `leash_attack_margin` 边缘脱战判定自洽。
- Godot 4.6.1 攻击动作、AI 行为与未交战回巡回归全过，覆盖渡槽 E01 东界与内侧双向弧跃、同章 E10 西界、温室 E11/E12 房间继承及显式零助跑豁免。

## 2026-12-03：发行包恢复六章局部环境音

- 局部环境音探测复用 AudioStreamSource，同时支持未导入源码中的原始 OGG 和 PCK 中的导入资源。不改底噪、音量、间隔、触发距离、避让、跳跃音或钟龛提示。
- 同一铸雨渠旅途拿到渡槽检查点后，Linux 4.6.1 原版实走到泵房并录满 125 秒：底噪仍有声，但旧发行包六章局部音效探测都为零。首版修复的实际 PCK 对照每章都能探测到 8 项。
- 新用例并入 CI 已运行的 audio_construction。真实微型 PCK 分别给出只有 .remap 的 OGG 和没有导入缓存的原始 OGG；明确验证两种布置后再调用生产探测。任一单模式实现缺失都会触发回归。这不代替主观混音或整体验收。

## 2026-12-03：苔虫蜷扑与黑曜枪兵直刺受阻后及时收招

- 复用 #789 的招式级规则，只给蜷扑和直刺启用。保留已经移动的末步和受阻当帧的实际命中，正常移动和未配置的咬击、上挑不变。
- Linux 原生键盘实测：第一章 E11、第五章 E06 在西侧止步后不再原地播放余下推进；贴边仍可正常扣血。新档第一章 E01 保留教学蜷扑的慢前摇、有效推进、命中和原收招。
- Godot 4.6.1 动作回归 140/140；旧版加同一测试仅三项缺少继承/配置失败。左右边界共享规则由回归覆盖；本次实机对照仅为西侧。

## 2026-12-03：领地外不抢巡逻或回巢朝向

- 玩家在敌人领地外时，读取玩家指令仍以实际目标方向计算，但不提前改敌人朝向；巡逻、回巢或搜寻各自决定朝向。进入领地后的原有攻击判定与流程不变。
- 回声书记官 E06 同一正常获得的存档、同一段岩沿实机复测。原版卡在回巢并反复写入两个朝向；#813 可恢复行走但局部仍每帧两次翻转。候选 760 个站定逻辑帧中仅有三次自然掉头，未成对翻转；走进领地后书页和刻印仍释放并能命中。
- 叠在 #781 上；在已接入 CI 的敌人搜寻回归中补双侧巡逻/回巢和指令方向，不改变招式、距离或掉落。原分支用同一回归多出两项预期失败，候选通过。

## 2026-12-03：封蜡库断契回斩的蓄力与出刀分开读

- 仅修改断契回斩的蓄力表现：压低旧刀弧，在真实判定左右边缘标出短刻线。出刀和收招画面、攻击范围、伤害与时机不变。
- 从同一真实盐白书库存档以输入回放复验 640×360：预警第 815 帧、出刀第 875 帧、收招第 894 帧；第 920 帧反击命中，主角保持 5 HP，敌人 18→17。对照采样的出刀与收招图像像素一致。
- Godot 4.6.1：小怪招式美术 5272 项、攻击动作 74 项、10 个精英招式矩阵 102 项均通过。

## 2026-12-03：敌人的搜索朝向与飞行返航按行为统一处理

- 能搜索的普通移动敌人丢失视线时保持搜索朝向；重新侦测到玩家，在选择攻击前对准。落地后退、驻守和固定敌人仍走原行为。
- 普通飞行怪到家只在水平方向收敛，保留朝向和自然悬停；不使用物种白名单或刷怪点例外。未交战不误返航、长招收势仍能返航由基础 PR #813 提供。
- 三套回归已纳入 Godot 默认 CI：双侧搜寻和重新瞄准、全飞行目录到家、未交战巡逻与越界回巢。复测为 Linux 测试场，不代替全章实机。

## 2026-12-03：钟舌试炼不会因原地二段跳而误退

- 仅给钟舌试炼指定上方井口。腾空经过上方区域后落回试炼库，保留同一批敌人与西侧封门；真正在井内落地或进入其他区域才退场，不改变奖励。
- Linux 原生键盘从同一真实未通关存档对比：旧版跳入井口立即取消试炼；候选跳入井口再回到库区，两只敌人与封门都保持。另一次确实落到井内平台，照常退出。
- 在实际房间地形补回归，核对腾空保留、回落、实际离场和无奖励。

- 回归补充：井口腾空期间结算，之后落地不会退出已结束的试炼或清掉普通敌人。Godot 4.6.1 定向用例旧提交 12/13，修复后 13/13。

## 2026-12-03：排水钟管入场后提示步行方向（T04、#728）

640×360 的 Linux 候选包复现：初鸣钟龛按 F 进排水钟管后，旧「F · 通行」浮字留在冻结的场景里，但连接段须继续步行，容易误认加载卡住。仅替换这条双向连接的入场提示：用现有铜牌图标显示目的地与步行方向，无文字覆盖层，走开后撤下；原互动提示在取消回到原房间后恢复。不改变通行规则、路线、物理、存档和出入口位置。

同一通道合约补测双向方向、停步时保留、移动后撤下、取消和真实步行抵达。方向牌不依赖当前语言和输入设备；这不替代实体手柄或新玩家试玩。

## 2026-12-03：水轮骑士推进撞停后收招

- 水轮骑士的轮盾推进与精英轮盾滚袭，在整个招式层启用已有的撞停收招判断。无位移的一帧仍正常判定接触，随后进入既有收招；返轮刃和可继续位移的推进不改。
- 第二章渠影追踪同一真实存档：两版右侧都停在 x≈3523.2，目标 x≈3630.9。旧版轮盾推进在原地走完约 31 个活动帧，改后第一个零位移活动帧进入收招，仍实际扣玩家 1 点生命。精英滚袭旧样本 43 个活动帧，改后移动到同一边缘后第 9 个活动帧收招，当段仍能命中。
- Godot 4.6.1 攻击运动 110/110、动作过渡 112/112，美术请求生成无变化。此验证还不代表渠影追踪首通或所有水轮骑士点位已过。

## 2026-12-03：根笼扑刺贴壁后的落地

- 根笼扑刺过顶后，如果侧壁挡住斜向下落，单独扫掠剩余的向下位移。攻击收招或被打断时仍在空中，则沿已有地面碰撞缓落，避免直接吸附到地面。只影响已启用该机制的普通跃击，原招式判定窗口和收招计时不变。
- 第四章根网追踪同一真实存档、同一西侧区域复测：旧轨迹收招一帧下坠约 76 像素，修正样本连续下落、每帧最多 8 像素后站稳；无遮挡的原弧线仍能命中玩家。不同样本的起跳横坐标略有差异，未据此判定试炼首通或全敌人通过。
- Godot 4.6.1：攻击动作 106/106、动作过渡 112/112、支线挑战 380/380。新增两侧贴壁、真实高低落点及被打断后落地的验证。

## 2026-12-03：手动重读结局出口给足完整阅读时间（#728）

- 从实际通关后的「重鸣」存档走到东侧出口：上一次相同文字还在淡出时再次按 F，旧版沿用原计时，文字刚显示就消失。
- 只在出口收到玩家明确的交互输入时重新计时并恢复完整不透明度；走入区域自动提示、普通章节出口和全局同文案防刷屏逻辑不变。
- 单独复测同文案重读、正常淡出与隐藏，确认只重显现有结局，不覆盖选项、不改写存档或路线状态。

## 2026-12-03：结局结算语完整显示

- 结局结算语在现有 1280×720 逻辑 HUD 中居中换行，保留原有文案、出场时长和淡出，也不拦截鼠标操作。
- 在三条结局的完整原文上回归文字换行、可见行数与边界；不改确认、尾声或存档事务。

## 2026-12-03：根笼扑刺上升碰顶后落地

- 普通敌人的跃击命令可选择在上升碰顶后回落。独立检查竖直方向，避免把侧壁或横向领地限制当成碰顶。仍按原定阶段与窗口结算，当前仅根笼扑刺启用，不改变 Boss 或其他跃击。
- 第四章同一真实存档，先清附近普通猎手。东侧同坐标扑刺旧版升约 6 像素后悬到收招；改版第 3 个活动帧已落回起跳高度，之后原有效窗口仍能命中。西向另测从 x2553 跃向 x2427、达到原始 100 像素顶点并收招；后半段碰地形不在这次上升修复范围内。
- Godot 4.6.1 攻击动作 78 项、动作过渡 112 项通过，包含碰顶、仅横向限位、原命中时间与单次伤害。根网追踪首次通关另验。

## 2026-12-03：根网追踪开场接触

- 为根网追踪复用 #801 的刷怪接触机制，给新生猎物 0.20 秒接触冷却。不改攻击、位移、玩家免伤、场地、退出或奖励。
- 同一真实 Linux 原生存档，先清除附近的普通猎手。旧版站定只按 F，新的猎物仍在巡逻、没有起手，角色便掉 2 点生命；改版在同一近身范围敲钟、向右跳过猎物前不立即扣血。此后猎物的右向笼网及精英根索均走完蓄势、出招和收招，正常招式仍能伤害角色。未签收首次全清。
- 用配重/根网共用的回归场景检查接触冷却自然到期、正常接触仍扣血，健康离开后不发奖。

## 2026-12-03：心愿交付预览

- 第一眼显示交付或出示什么、回礼是什么，以及本次实际变化的生命/绯线容量与碎钱；不列没有变化的项目。保留确认即存档、不恢复当前生命或绯线的提醒。剧情台词、交付条件、奖励计划和写盘事务不变。
- 同一真实第四章 Linux 原生存档，蜜岚预览从六行变四行：花粉蜡 × 1、心结 × 1、生命上限 6 → 7，以及确认说明。取消后花粉蜡 11、心结 1、未交付；重新打开并确认后原生写盘为花粉蜡 10、心结 2、完成标记为真，当前生命与绯线仍为 6/100。
- Godot 4.6.1 心愿事务回归 48 项通过，含取消、改动重确认、失败不扣道具、重试仅交付一次。

## 2026-12-03：行囊方向键预览

- 常规行囊中，左右键按原来的界面布局换到物品时，选中框、图标和简要说明一起更新。只更新当前与上一张物品卡，不重建卡片格，不改变上下选物、物品标记或旅记输入。
- Linux Godot 4.7.2 原生键盘，同一真实存档：旧版从松脂碎片按右到绯线爆裂只移动焦点，右栏还显示松脂碎片；改版同一次按键刷新标题、图标与用途。按左切回、S 向后切、Tab 关闭后再打开保留选中都已复测。
- 库存/地图回归新增真实输入事件的左右切换断言，约束详情与焦点一致且切换时保留原卡片节点。没有改变被动重建时恢复焦点的规则。

## 2026-12-03：配重试炼受击出界

- 仅为第二章配重试炼启用现有的 0.55 秒回场计时与击退惯性判定。伤害、敌方招式、边界、主动离场与奖励规则不变；复用封蜡库的实现。
- 原生 Linux 键盘，同一真实流程存档：旧版受击横越东边界即退场。仅保护受击硬直时，一次回跳能回来，但硬直结束后被残余横向速度推过边界仍会退出。
- 启用惯性后，第二次独立原生复测在未输入方向、硬直为零且仍向外滑行时越界，试炼未重置。按左回到边界内，原有两名敌人继续收招；随后往下越过另一条边界仍正常离场。另一回合未回场，原敌人照常完成收招，随后角色死亡重置。未把这些用例当成首通。
- Godot 4.6.1 可选挑战回归 407 项通过，涵盖硬直/残余击退回场、主动离开、超时、守势与其他试炼回归。

## 2026-12-03：一次 Esc 只退出通路

- 步行通路处理的关闭键不会同时被主场景当成打开暂停，会在松开后恢复正常暂停输入。死亡、坠落和往回走仍走原本的退回逻辑。
- Linux 实机同一根库通路对照：原版按一次 Esc 退回时同时弹出暂停；修复后第一按只退出并恢复 HUD，松开后再按才暂停。定向回归 25/25。

## 2026-12-03：平 A 命中后的线术输入不丢失

- 地面横斩确实造成伤害后，收招前按 L 可以记住一次线术输入；收招完整结束才释放。空挥、受伤打断、技能冷却和输入缓冲关闭不走这条路径。
- Linux 原生键盘用同一份游戏存档对照，第一章实战确认命中后按一次 L，原版没起线术，候选收招后只起一次。Godot 4.6.1 输入回归 71/71，覆盖命中停顿下的短帧和空挥对照。

## 2026-12-03：标题页隐藏游玩界面

- 标题菜单只保留场景背景，隐藏背后的生命、资源、区域提示和游玩按键。继续旅途、关闭标题或打开标题工具前恢复原先的界面可见状态，不改变存档。
- Linux 原生键盘用同一份断弦温室真实存档对照：改前提示叠在标题后，改后标题无游玩提示，继续后 HUD 正常出现。Godot 4.6.1 标题回归 41/41。

## 2026-12-03：配重试炼敲钟时刷怪不再立刻扣血

- 配重试炼新增 0.12 秒的初生接触缓冲，只覆盖这场试炼新出现敌人的身体接触，不延迟出招，也不让玩家对其他敌人或攻击无敌。
- Linux 原生键盘，从同一真实存档在潜水员出现点附近站定，只按 F。旧版潜水员刚出现、两敌都还没起手，玩家掉 2 点血；新版没有立刻扣血，后续两只敌人的真实出招仍能命中。
- 在包含此前试炼测试修正的主线上，Godot 4.6.1 可选挑战回归 387 项全部通过。验证初生保护自然到期、普通接触仍扣血、退出清场且不发奖。本次没有签收试炼首清。

## 2026-12-03：第二章水轮骑士在警戒边缘不再频繁掉头

- 不让未进入追踪的敌人被领地外的玩家触发回巢。保留正在追踪后的回巢、敌人越出自身领地后的归位以及原有攻击条件。
- 第二章 E11 实机观察到巡逻和回巢相互打断，敌人在几像素内连续反向。以同一真实存档在近似同一点以原生键盘对照复测。
- Godot 4.6.1 敌人行为回归：旧版 193 项中新增断言复现失败，候选 193 项全过。

- 审查回归：普通敌人已锁定玩家时，出招到收势只暂停原记忆计时，不刷新视线或最后位置。钟壳滚撞左、右两侧退界均在收招后正常归位；敌人行为 201/201、战斗连续性 221/221、攻击运动 74/74。

## 2026-12-03：跨章节存档回归的总时限与实际工作量一致

- 同一 Linux 软件渲染环境、原主线和升降笼分支都在原有 45 秒总时限内超时，且都只走到同一项检查进度。换用 120 秒总时限后，分支同一套 67 项断言全通过。原有每次传送的就绪检查、NPC 窗口检查和全部断言不变。
- 超时现在报告最后一项检查，帮助定位停在哪里。不改升降笼、存档、跨章加载或任何生产玩法。

## 2026-12-03：封蜡库受击后的被动滑行也能触发返回

- 封蜡库额外识别实际受击后、短暂未受输入控制的剩余位移。必须继续沿真实击退方向移动，读取实际位移而不是仅看无敌时间。恢复操作后走、跳、冲刺或牵引不算被动滑行；格挡不产生资格。其他试炼没有启用这个补充规则。
- Linux 原生键盘、同一已取得的存档，首领向右横扫击中后两边都仅剩 1 点生命，出界帧都没有方向或跳跃输入。旧版硬直先结束就立即退场；新版实机跑回去，原首领完成收招并继续下一招。
- Godot 4.6.1 可选挑战回归 397 项通过，覆盖无输入的惯性返回、主动离开及时退场、不重复发奖。不影响碰撞、击退速度、受击硬直或首清条件。

## 2026-12-03：封蜡库受击出界时可短暂返回

- 只给封蜡库余响启用已有的受击出界返回规则：玩家仍处于受击硬直时被击出房界，保留硬直剩余时间，结束后再给 0.55 秒返回。不改战斗伤害、移动、房间边界或首清奖励。
- 同一真实存档在 Linux 原生键盘复测：旧版非致死击退出东侧即结束战斗；新版保留原首领，实测硬直结束后跑回房内，首领继续同一场战斗。留在外面太久仍会退出。
- 固定 Godot 4.6.1 的可选挑战回归 385 项通过，覆盖受击后返回、正常自行离开和未通关不发奖励。该改动只覆盖仍处于受击硬直的越界；硬直结束后的滑行和首清不是这次签收范围。

## 2026-12-02：冠隙试炼 CH01_N1 钟壳滚撞回归

- 动作修复由 #789 统一从招式数据生效。这个 PR 移除旧的单刷怪点配置，仅保留该遭遇的回归。
- 同一精英的两侧撞停均保留最后移动命中并完整收招，不重复扣血。
- Godot 4.6.1 攻击运动回归 110/110。

## 2026-12-02：苔钟庭升降笼上层接平半钟平台

- 苔钟庭升降笼上站比半钟平台低 88 像素，旧布局跳向左侧会被顶阁踏板挡回笼内。把上站接平半钟平台，同时抬高顶阁踏板保留站立净空，不改下站、升降逻辑或顶阁奖励。
- 从同一真实存档在 Linux 原生键盘实测：原版到上站仍落回笼内；新版乘笼到顶后可不跳直接走到左侧实心平台，走过去时满生命。随后的孢铃敌人仍能照常命中。
- Godot 4.6.1 回归：六章洞穴 180 项、六区路线 1294 项、隐藏路线 266 项均通过，覆盖无跳跃双向跨接、顶阁普通跳跃路径和线索。这里不宣称完整顶阁奖励或全游戏实机验收通过。

## 2026-12-02：钟舌试炼 CH06_N2 潜扑回归

- 动作修复由 #789 统一从招式数据生效。这个 PR 移除旧的单刷怪点配置，仅保留该遭遇的回归。
- 最后实际位移仍可命中，东侧撞停后的收招不重复扣血，相同边界不提前打断未配置的其他招式。
- Godot 4.6.1 攻击运动回归 110/110。

## 2026-12-02：钟舌试炼的落钟能真正落向玩家

- 将钟舌试炼内 CH06_N1 的悬停高度调整到房间留出的空间。只改这一只落钟，不改其它落钟、钟浪、伤害、收招或奖励。
- Linux 原生键盘从同一真实存档进入：旧版完整落锤的 29 帧均卡在上方，候选落向房内，实际移动约 162 像素并下降约 97 像素，随后照常收招。左侧与全挑战胜利不在本次实机签收范围。
- 回归在真实钟舌库地形中等待落钟出招，并检查释放后的有效位移，防止重新卡回原地。

## 2026-12-02：苔钟庭 E09 钟廊重卫滚撞回归

- 动作修复由 #789 统一从招式数据生效。这个 PR 移除旧的单刷怪点配置，仅保留该遭遇的回归。
- 两侧最后实际位移仍命中一次，第一帧完全受阻时进入完整 1.1 秒收招，不重复扣血。
- Godot 4.6.1 攻击运动回归 115/115。

## 2026-12-02：蜂蜡试炼的巡逻回归

- 返航和悬停由 #781、#792 的共用逻辑处理。这里不再为 CH04_N2 增加单点配置，仅保留房间实地站位对应的回归。
- Linux 原生键盘从同一份游戏存档进入试炼。在旧抖动点附近等候时，蜡蜂连续 93 个采样帧无反向且仍然巡逻；近身仍可触发俯冲。没有把这一段算作试炼通关。
- Godot 4.6.1 战斗连续性回归 217/217。

## 2026-12-02：可选试炼落地验收以碰撞体脚点为准

- 军墓试炼长枪兵出招时，角色锚点能高于真实落脚点。原检查从角色锚点向下发射射线，会把已经踩在军墓地板上的长枪兵误判为悬空。
- 验收仍要求真实地形命中；有独立地面碰撞体时从它的脚点检查，其他地面敌人保持原有检查。不改地图、敌人、出招或奖励。
- Godot 4.6.1 完整可选试炼回归 377/377；这是验收脚本修复，不替代军墓实机试玩。

## 2026-12-02：断弦温室花灵返航和悬停回归

- 返航通用实现由 #781 统一维护，本 PR 不再修改任何飞行逻辑或单刷怪点配置。
- 回归使用实际第四章 E05 配置，联合跑返航及悬停更新。左右到家均保留朝向、没有位置跳变，到家后仍持续上下悬停。
- 先前 Linux 实机记录：花灵完整出针后返航到 x4470，仍保持平滑悬停。此次重推新增的是自动回归。

## 2026-12-02：黑曜枪兵跃空贯地落地后回应绕背（#728 / #762）

- 实际军墓 N1 和旗桥 E12，两处都完成了跃空贯地。旧版在玩家已绕背、脚踏地且视线和活动范围正常时，枪兵仍面向出招方向，直到 60 帧收势结束才转向。
- 只给该招启用落地后 0.32 秒的现有转向条件。两处实战都在约 0.35 秒的采样看到转向，原招的锁定朝向、位移、伤害和 1 秒反击时间不变；其余枪兵动作不改。
- 60 Hz 原生回归覆盖明显背后、过近和同侧三种场景；验证不提早开始下一招、不增加收势命中。军墓在击败旗兵后静待枪兵完整展示；旗桥独立用实战走路和跳跃复验。

## 2026-12-02：试炼开战后收起重复的余响钟交互提示（#728 / #762）

- 黑曜军墓原房中，F 敲钟启动双敌试炼后，「查看挑战」的大色块仍在两只敌人的出招区域上方出现，与双重前摇争夺注意；此时重复敲钟不会再次开战。
- 只暂停当前试炼对应余响钟的浮动图标、绑定键与文案。余响钟实体、输入目标选择及交互行为不变；其它钟、安坐点和出口不受此规则影响。试炼退出、完成后恢复原有提示。
- 加入原生引导回归，对照待开战、进行中、其它试炼、战后四种状态；实际黑曜军墓使用原存档及正常 F 验证。

## 2026-12-02：推进招式受阻后转入收招

- 统一在招式数据上配置推进受阻后的收招行为，不再按刷怪点设置不同类型的开关。齿轮旋矛、战车冲锋和漂移、重型滚撞及回声幼兽长扑使用同一种判定。
- 保留真正移动过的攻击和已移动段的扫掠；完全停住时仍先按实际位置结算本帧接触，视线和单次命中规则照常。然后进入原有收招，不再持续在原地空转。
- Linux 实机第五章战车：漂移在最后一次微小位移后，第一帧完全停住即收招；贴边起手冲锋实际扣血一次后立即进入原收招。另以 Godot 4.6.1 回归左右边界、短帧、非布尔配置和交替连段。

## 2026-12-02：王冠号令枪阵在断台边补足向上预警（#728 / #762）

- 用真实取得的王冠下环存档，走黑曜回声室原路触发 E08。旧版六处伏枪只露出贴地小印记；后几处跨过断台，印记看着像悬空碎屑，却会在原高度向上击中。
- 保留原图层、印记与升起特效。只给号令枪阵的未生效印记添加细枪尖轮廓，按每支枪自己的生效时间渐亮；不把空中枪位吸附到下层地面，也不修改六个位置、预警顺序、命中范围、伤害或反击时机。
- 同一存档和同一操作脚本的新旧实录，六个预警位置和生效帧一致，原伤害仍能命中。另一轮实战先站两印之间，再跳过后续三枪，相同五格生命躲过首轮枪阵并反击命中。40 种小怪、90 个招式的 5,272 项回归通过。

## 2026-12-02：镜池新娘低掠落地后回应绕背（#728 B4）

- 从实际到达的镜池前灯影进钟门，二阶段用双线跃让低掠从身下掠过。玩家在新娘背后且视线通畅，旧版直至 1.08 秒收招完才转向。
- 只给低掠添加落地后 0.32 秒的转身条件，沿用既有落地收势逻辑。玩家需要确实在背后；出手朝向、前摇、掠行、命中、伤害与整个 1.08 秒反击窗口不变，其余招式不变。
- 实际存档的旧／改两轮复测均重现绕背。固定 60 Hz 的相同输入检查逐帧对照了位移、判定、伤害和阶段长度：第 21 帧只转一次，余下 44 帧仍可反击；正面或离得太近不转身。原生行为回归 938 项通过。

## 2026-12-02：王冠最后出口复述已选择的结局（#728）

- 从真实通关存档重进王座。已确认「重鸣」或「绯线改写」，读完三页尾声后到东侧出口按 F，旧文案仍显示英文调试前缀和「绯线真结局等待选择」。
- 只改互联世界的出口提示：未选择时指向王座前的三道门，不替玩家选择；选择后采用原有结局正文并提示该结局已记录。沿用已有的旧档结局解析；不写存档、不消耗证词、不改开放条件、尾声或其他章节出入口。
- 用三个独立的已选择存档冷启动，重读尾声、验证其他门仍不能覆盖结局，再从实地东侧阶梯到出口。自动验证覆盖未选择、三条选择、旧档单一/冲突标记、非互联模式回退与只读状态。

## 2026-12-02：铜根主教收招后重新面向玩家（#728）

- 在同一份正常游戏输入路线的候选版存档内，绕到铜根主教背后，实测循地根刺和根杖敲击都保持旧朝向直至收招结束。出招、有效帧和地刺警示本身没有被修改。
- 只给这两招加收招后的重新面向：落定 0.32 秒、玩家在旧朝向背后至少 60 像素且可见时，最多转身一次。保留原攻击方向、已出现的地刺位置、完整惩罚窗口和冷却；藤种与根笼保持原样。
- 60 Hz 行为回归覆盖有效帧锁定、一次转身、朝向翻转后的收招动画、完整收招时长，以及不挪动已生成的四道根刺。

## 2026-12-02：修复盐白书库天顶盐灯前的夹头台阶（#728）

- 在正常获得双线跃的同一份新档中，从倒页长廊跑到天顶上行口，角色头部撞上第二阶底面时，身体同时撞上第一阶侧面；旧开口只有 16 像素，窄于 34 像素的角色碰撞体。
- 第二阶右端缩短 29 像素，开口增至 45 像素。保留两个台阶的高度、实体底面、左侧支撑和角色跳跃参数，不改存档、能力或敌人。
- 新增从第一阶下方的实际洞壁落脚点起跳的碰撞回归，保留原有第二阶起跳、上层连跳和盐灯接近检查。

## 2026-12-02：苔钟守母转阶段优先亮出根阵（#728）

- 同一份正常打开守母门的存档连续复现：贴在普攻距离，守母过半血提示「根冠苏醒」，之后仍连用同一横扫，约 9 秒无伤结束全战，看不到二阶段的地面换位考验。
- 守母二阶段的第一招优先选择现有的「根冠苏醒」，仍需通过视线、距离、冷却和动作可用性判断。第一招一旦发出，回到原来的招式选择；不增加血量、接触伤害或免伤，不改根阵原有提示、判定、速度和收招。
- 同样的站位打法实测不再无伤，留在原位会被实体根阵命中；看到前摇拉开可避开首轮根阵。回归覆盖半血换招、单次选择、冷却、预警和六首领行为。
- 修复复盘：只在真正开始一招时记录本场对应阶段已出招；暂时失去目标不会重置阶段开场资格，真正重生则会重置。新增同一只守母一阶段实际起手、半血转阶段、升高脱战、返场再次出招和重生后的用例。

## 2026-12-01：飞行俯冲从实际悬停位置发出

- 飞行俯冲仍沿前摇锁定的目标释放，起点改为释放时的实际悬停位置；不在通用逻辑里按物种分支。
- 仅对显式配置的招式允许已有浅重叠从平台底面向下脱离。深度最多 12px，实际本帧方向投影的横向脱离距离最多 36px；保留 Godot 实体扫掠和其他地形的阻挡，不允许从外进入实心。
- 回归走完整的招式阶段、运动扫掠、关卡碰撞和真实平台体。覆盖深嵌、浅角横移、向上撞台、第二个实体阻挡及五种飞行俯冲的起点与锁定目标。

## 2026-12-01：保留技能收势末段按下的冲刺

- 技能结束前的短窗口内，松手后的冲刺输入在解除动作锁的首帧执行一次，保留按下时的方向。不会提前打断技能，不等待无关冷却，也不改变普攻取消规则。
- 「快架」成功挡住攻击时，冲刺还需等短暂格挡接触保护结束；不延长普通受击硬直的缓冲。Linux 实机验证劈斩收势，控制器回归另覆盖快架挡击后按下、松手和反向输入。

## 2026-12-01：打通苔钟庭与铸雨渠两处证词入口

- 保留苔钟庭水井附近两侧地形，断开挡住下落口的连续碰撞；缩短铸雨渠溢流庭下层平台，留出进入沉没档案舱的 90 像素开口。
- Linux 实机以正常输入验证两处能进入、拾取证词并离开。重跑对应地图生成入口，确认苔钟庭井口和铸雨渠平台不会复原成挡路状态。没有替换相邻碰撞、改动支线奖励或变更结局条件。
- 井口西侧实心落脚面延长 30 像素，仍留 110 像素的下落口。两岸先到边缘，再用一次普通跳跨过去；不需要冲刺或双线跃。六区路线回归覆盖双向过井及原有无冲刺回初鸣苔灯路线，Godot 4.6.1 共 1300 项通过。
- 原生键盘从正常取得的迷园苔灯存档到井口，不掉血完成双向跨越；另一路落井后正常取得证词，激活根须沉睡钟并乘回程返回初鸣苔灯，存档保留证词。

## 2026-12-01：苔钟庭精英连环震地的尾波不再和首波重叠（#728 B4）

- 从正常取得的初鸣钟龛经旧院进入锈冠前庭。E13 连环震地在同一帧释放三道等伤害地波，两道往左以 210 像素／秒完全重合；同一场战斗的两轮实测都复现了。
- 只给这招配置尾波速度差。向两侧的首波保持原来的 210，后续左侧波为 150。保留三道波、起点、发射时机、每道伤害和前后摇。不改方向与首波抵达时机，也不扩大最大速度。沿用现有地波执行和表现。
- 原房间候选同一存档与路线策略复测，出现两道首波与一条较慢尾波，正常取得首胜、零死亡；左右首波不变。更新自动生成的素材清单中相应的玩法参考，不改提示词或图集。

## 2026-12-01：回响双轮按原定角度分开（#728 B4）

- 从正常取得的黑曜新娘胜利存档沿索道进入无声王冠。原雨渠回声室 E01 的回响双轮确实生成两颗会折返的轮弹，但两颗出生点、方向和速度向量都相同；配置已有 0.35 弧度的散布，普通投射物路径没有读取它。
- 保留投射物类型和回返；只让配置了散布角的多发普通投射物以锁定方向为中心展开。当前战斗数据里触发此条件的只有回响双轮，不改前摇、生效时长、收招、弹速、弹数或伤害。
- 使用真实招式数据测试左右朝向、两颗弹的展开角、速度和回返属性。旧版两条朝向检查失败，候选 41 项通过。

## 2026-12-01：同一次轮盾滚袭只记一次受伤（#728 B4）

- 用正常取得的渡槽钟龛存档进水轮竖井。在一次精英水轮骑士的轮盾滚袭内，实测先由招式判定扣两格，再由同一敌人的碰撞体扣两格。前后有两次已接收的伤害回执，非下一招、非地形伤害。
- 只给这招启用同次攻击共用一次已生效的碰撞伤害。不改每次命中的伤害、招式前摇、滚动速度、判定范围或收招时长。招式和身体无论谁先击中，只记首个生效的伤；被拒绝的接触不计，下一次滚袭和攻击以外的普通身体碰撞仍独立。
- 在现有敌人动作回归增加真实招式数据的双向触发、拒绝后重试和收招期碰撞检查。标准测试不能代替其他场地里的整体战斗验收。

## 2026-12-01：给主线精英的专属招式加独立回归（#728 B4 / #762）

- 普通敌人矩阵按种类取一个代表，可能抽到普通版而略过精英招式。新增独立矩阵，按章节与生产生成点 ID 锁定六区的 10 个精英及各自唯一的专属招式。将现有敌人移入标准试验场，不改生产 AI、动作、数值或站位。
- 复用原有实伤、前摇警示、站位与实际回避输入检查，静止可避的根笼用陷阱启动后实测踏入伤害。预期生成点或招式缺失会直接失败，不借普通敌人矩阵凑数。
- 单跑：`python3 tools/run_godot_regressions.py --suite enemy_move_matrix_elite`。随原集成回归分片运行。这里只证明标准场地中的招式行为，不替代原房间里的空间、镜头、转身手感或自然交战验收。

## 2026-12-01：阀顶跳台雨香落弹预警显示真实散射方向（#728 B4 / #762）

- 用实际获得的渡槽钟龛存档，经泵房踏板、水表回廊走跳到 E05。成对普通按键跨过雨香蛾。实跑的第二次落弹中，施法姿态和旧蓄势图形在左，预判弹道却全部向右下；四枚初速的横分量实际是 +151.2、+125.2、+93.5、+57.6 px/s。
- 保留原蓄势图。在炮口附近用三道短线表明锁定扇面的边缘与中心，不铺满屏幕，也不把受地形、重力影响的实际落点画成承诺。线条在释放时结束，减少闪光设置下不靠动画脉冲。只改「雨香落弹」，不改「香灰落圈」。
- 前摇末段（第 378 帧）同世界画面只有这块预警发生像素变化；两版第 381 帧同位置、玩家同血量、同炮口与相同四枚初速发射。释放后的自由输入采样存在一步时序差，不宣称全斗逐帧相同。小怪招式美术测试 5,272 项通过，定向用例在旧版复现左右各一次无提示。

## 2026-12-01：铃蛾扑击收势朝回玩家（#728 B4 / #762）

- 从实际取得的渡槽钟龛存档用普通走、跳落到水表回廊 E04。沿修过的泵房踏板东侧落下，同输入观察首个扑击。两版同在第 216 采样帧结束有效动作；锁定方向向右，缄在左。可见回身从收势第 42 帧提前至第 19 帧（0.70 → 0.32 秒），两版仍第 42 帧才结束收势，下一次缓追钟珠预警同在第 263 帧。
- 冻结截图在收势第 30 帧显示实际朝向区别；双方位置、高度、玩家 5 HP、锁定方向与时钟相同。只改铃蛾扑击后的视线，不改扑击、伤害、升回高度、正常反击窗，或缓追钟珠。滑动尚未收住、没有明确过中心线或被墙挡住时不翻面。
- 小怪招式回归 51 项通过，原逻辑用同一新增用例复现两处回身断言失败。只关本次回廊扑击的问题；未声明同区域所有小怪或此类全部布置已验。

## 2026-12-01：百钥重劈后的扎稳回身（#728 B4 / C7）

- 由实际获得的王座前存档正常继续，过门卫、按 F 开战，再用双跳绕过第一次重劈。两版在相同 Boss 坐标、相同玩家高度和剩余生命进入收势，锁定朝向都向左，此时玩家已在它右侧约 131–133 px。原版直至收势结束才回头（66 个采样帧），新版第 21 帧已经朝向玩家（约 1.10 秒 → 0.35 秒，受同一段实跑里的短暂打击停顿影响）。两版均第 66 个采样帧才结束该次收势，下一次前摇都在第 128 帧才开始。
- 仅在「百钥重劈」完成判伤并收住武器后，切至既有扎稳姿势。0.98 秒前摇、原攻击方向、0.30 秒攻击段、命中窗口、1.04 秒完整反击窗与其后冷却不变。测试二次换边也不会让已经打完的一招来回翻面。
- 回旋钥阵的钥匙会折返到 Boss 位置。本次保留其施法方向、发射点、轨迹与收势；冠门和轮波也未调整。
- 首领行为测试 928 项通过，旧版用同一测试复现迟转。这里验收重劈及反击窗口，不代表整个最终战通关或所有敌人已经验收。

## 2026-12-01：灰冠螳将完成直刺后转入朝敌的收势（#728 B4 / C7）

- 从实际获得的盐白索引存档走到契约法庭，普通跳跃绕过灰冠螳将。对比首个直刺，两个版本进入收势时有相同的 Boss 位置、速度、生命和玩家相对位置；原版等 50 个物理帧才回身，新版第 19 帧已朝玩家进入现有扎稳姿势（约 0.83 秒到 0.32 秒）。两个版本均到第 50 帧才结束收招。
- 只调整「灰冠长突」收势，不改 0.58 秒前摇、有效段、冲刺速度、击中方向、刹停位移、冷却或 0.82 秒反击时间。新姿势首帧残余滑动不足 1.2 px/s，画面仍保留启动与刹停。
- 首领行为验证 922 项通过；旧版加同一检查复现迟转。局部首领动作有实跑，不等于整场通关或其它招式均已验证。

## 2026-12-01：苔钟守母重压发波后回身（#728 B4 / C7）

- 从真实捷径拉杆和实跑得来的首领前存档进门，用普通跳跃、二段跳和冲刺绕过苔钟守母。原版发波进入收招后第 61 个物理帧才换向；新版第 25 帧换向（实跑约 1.02 秒 → 0.42 秒，包含受击停顿）。对应回身画面已核对，玩家在另一侧，本体进入已有的扎稳姿态。
- 只改「钟冠重压」发波后的视觉回身。保留 0.86 秒前摇、0.30 秒出手、0.95 秒收招和反击时间。两道发出去的波保持左右 ±190 px/s，既定出招方向和两版实跑中收招后第 11 帧的命中不变；新头部朝向不代表伤害已结束。
- 首领行为回归新版 917 项通过，加同断言旧版复现一处不回身。只证明这个动作改善，不等于首领战已完整通关。

## 2026-12-01：铜翼蛾在翼粉发出后主动回身（#728 B4）

- 从真实初鸣钟坛存档用普通按键走到环庭回廊 E03，再以走位越过铜翼蛾。旧版要等收招结束才转：进入收招后的 31 个物理帧；新版第 15 帧已经回身（约 0.52 秒 → 0.25 秒）。两次是同策略而非逐帧同输入。截图证明本体朝向已改，已离体的三发翼粉仍走原方向。对照回身前后一帧，三发速度分量完全不变，位移继续符合原有速度。
- 只改飞行种铜翼蛾的扇射收招，一次视觉回身，不改半秒收招、反击时间、命中、俯冲、锁向或下一招。实际越过中线至少 52 像素且可见才会回身。
- 敌方攻击移动验证 43/43；生成的美术请求原样通过一致性检查。其它飞行种和首领不在本次范围。

## 2026-12-01：苔钟庭第一只幼虫，攻击预警不再被碰伤抢先（#728 B4）

- 从正常开局用同一控制策略走到 E01。双方位置、预警和生命在首次重叠前一致。旧版主角在蜷壳扑身亮出预警后第 13 个物理帧、仍有 0.53 秒才出招时先掉 1 HP；修改后同一帧仍是 5 HP，站在攻击侧直到招式实际发动仍会被打中。咬击同样保留实际伤害。
- 只对苔钟庭教学遭遇 E01 取消被动贴身扣血。其它敌人和同种的其它布置仍有原接触规则；原出招方向、前摇、收招、攻击矩形和伤害不变。按布置 ID 匹配，避免地图工具复制怪物模板时把例外复制给其它敌人。
- 专项验收检查旧版能复现前摇时贴身扣血、新版只接受已出招的判定，并检查复制配置后其它布置仍有被动接触伤害。

## 2026-11-30：雨铸渠锈枪跃刺落地回身（#728 B4 / 全敌战斗节奏）

- 从实际雨铸渠渡槽存档用普通输入走到下层的锈枪潜卫 E07，在两次跃刺里分别绕到左右两侧。两版每次落点高度相同、回身时生命相同。旧版均在落地后第 51 帧才转，新版均在第 16 帧已转（约 0.85 秒 → 0.27 秒）。不将这个局部结果算成所有小怪验完。
- 只让这一招在落地约四分之一秒之后、目标越过中线至少 14 像素且可见时回身一次。原 0.85 秒可罚窗口、跃刺锁向、移动、预警、命中和下一招冷却不变。第二章 Boss 的 52 像素阈值不变。
- 敌方攻击移动回归 39 项全过；旧版带新断言有两项未通过。覆盖落地缓冲、近中线、同侧、已提交的出招锁向、收招内不追加判定或翻面、恢复结束一次。

## 2026-11-30：跃转双剪落地后及时重新对敌（#728 B4 / C7）

- 普通难度，从同一实际炉前检查点按键复跑。二阶段跃转双剪第 599 帧落地，玩家已在另一侧。原版直到落地后第 69 帧才回身（约 1.15 秒），其中长期朝着旧侧。新版先扎稳再回身，在第 21 帧（约 0.35 秒）进入朝对手的现有收势动作；落地后的总收势从配置 1.12 秒减到 0.82 秒，仍可反击，不会在回身时伤人。
- 只改这一个招式。前摇 0.76 秒、有效段 0.8 秒、出招方向、落点、伤害范围、光效和其它敌人不变；近中线不追着翻面。输入对照到回身前的 25 个采样状态一致，二阶段正常战斗、奖励和盐白书库出口在两版均通过。
- Boss 行为回归 912 项全过（旧版加新断言有两项失败），该 Boss 四招的伤害、闪避/格挡矩阵 43 项全过。不等同于把全部敌人动画重做或真人/实体设备试玩。

## 2026-11-30：全敌人动作节奏待升级清单（#728 B4 / C7）

- [待升级清单](../../report/20261130_enemy_combat_tempo_backlog.md) 把落地/停步后回身、预警到命中、收招空窗和反击机会列入六位首领、40 种普通/精英及复刻敌人，并纳入试炼、陪练和重战变体。
- 已复现的执剪者落地迟转，与其他待逐一复核的情况分开标记。本 PR 只改计划与台账，不改任何战斗参数，不宣称已验收。

## 2026-11-30：断线结阵同一轮只结算一次受伤（#728 B4 / C7）

- 从实际取得的炉前钟龛和水轮存档读档，按 F 安坐，正常开门进入绯线执剪者战。普通难度下先碰到首领身体扣 1 格；随后首轮「断线结阵」在第 92 帧命中。自第一枚线结受击起松开所有输入，旧版仍被击退推入另外两枚，同一阵共扣 3 格，最后只剩 1/5。
- 三枚线结共享这一轮的伤害结算，仍各自显示和碰撞检查。相同入场按键、落点和时序下，第一枚线结仍在第 92 帧扣 1 格，余下两枚不再把同一次击退继续扣血。保留预警、三个位置、半径、生效时长、初次击退与其它招式。下一轮独立判定；未真正受伤的拒绝判定不消耗机会。
- 加进现有 Boss 战斗辨识回归，覆盖预警不伤人、三枚共用、下次独立、拒绝不消耗、非本招的独立陷阱仍各结算。该实测是已取得检查点后的可复现输入，不等同于整场首领、实体手柄或新玩家验收。

## 2026-11-30：让紧凑 HUD 的英文设置提示完整显示（#728 C1）

- 960×600 英文实机渲染中，默认 `V Settings` 需要 83 个布局像素，原按钮文字区只有 80，显示成截断的提示。仅把设置提示增加 12 像素并将行整体向左等距避让，右边距、行高和 8 像素按钮间隔不变。
- 以游戏实际字体、输入标签、界面翻译和两种语言验证四个默认入口完整可见且不重叠。长自定义绑定保留原有省略和完整悬浮提示；不修改键位、战斗卡、资源或设置界面行为。

## 2026-11-30：修正雨铸场泵房上层检修踏板的净空（#728 A3 / B2）

- 从正常游玩存档进入泵房，落上检修踏板后，向西会撞到愿板平台底沿，向东会撞到岩体，两侧持续给方向都原地不动；居中跳回去可以脱困，并非永久卡死。
- 仅把中间踏板 `pt01` 下移 44 像素，保持宽度、材质与左右静态碰撞不变。增加实际角色落地、左右步行离开和从下层跳回愿板平台的回归覆盖。不涉及掉落、敌人、能力或全图跳跃参数。

## 2026-11-30：提高盐白书库中庭主角轮廓辨识度（#728 A1，#758）

- 中庭同帧隐藏和恢复角色的灰阶对照发现，第一块远景凹槽附近轮廓偏弱；加重遮色的试验被舍弃。将该凹槽遮色透明度从 0.34 降到 0.14，另一侧、角色、平台、碰撞和镜头均不动。
- 640×360 的 6 个共用轮廓样本，灰阶边缘差中位值均上升，静止样本 14.7→20.5。329 个相同输入／状态下 10 次落地均在镜头内，盐白书库专项 181 项通过。仅是定位样本，不是完整区域或新玩家验收。

## 2026-11-30：移开苔降道返访门和初鸣钟龛的遮挡提示（#728 A4，#757）

- 只抬高这两处提示字牌，保留原门闩状态、图标、按键、交互区域和文字，不改其它提示的位置。
- 固定场景分层复查：返访门 4 个样本在中文 1280×720 和英文 1000×480 都不再遮挡，开场 468 帧的可观察玩法状态一致；同一钟龛存档原地起跳的 55 帧位置、血量和文字一致，8 个抽样中原本遮挡的 4 个全部归零。Wayfinding 72 项、First Court 294 项通过。仅验收这两处，继续排查其余房间。

- 同一批次另复现王冠前厅的冠脊索道返程字幕遮住起跳角色。只抬高这一块提示，保留灯影相位门闩、原交互点、键位和文字。干净导入后，中文 1280×720、英文 1000×480 各 10 帧的四层对照中，原有的 8 帧遮挡均降为 0；各 46 帧角色位置、血量、落地状态及提示文字相同。已验证提示不出屏，旧稿和未测试场景不在本次验收内。

## 2026-11-30：区分主角上升与下落的剪影（#728 A2，#756）

- 将非攻击空中姿态的倾角与垂直速度关联：过最高点回正、左右镜像、最大 9 度。保留原动画、碰撞、输入和音效；不调整空中攻击、贴墙、钩索、起跳或落地。
- 原画布归一的上升末帧与下落首帧遮罩重合度为 0.888；同一段开场 468 帧的坐标、生命、能量、房间和篝火记录一致。角色动画 630 项、移动连续性 1328 项、动作缓冲 42 项、音效同步 35 项通过；旧实现有 6 个新增断言失败。后续继续验其它姿态和新玩家可读性。

## 2026-11-30：铸雨渠泵房西岸的脚步声与栈道分开

- 接续 #728 B7 的入口样板。只给泵房西岸现有地形碰撞体补石面标记，沿用项目里较短的石面步声；检修缝、格栅和未标注地面继续用原有湿声。
- 本次不改地形几何、脚步节奏、音量、音频资源与水轮机关。对照从正常取得的铸雨渠存档出发，走到泵房西岸，观察实际播放的声音资源以及进房、跑动与落地位置。

## 2026-11-30：精简实战陪练确认弹窗（U06 界面子项）

用场次名作标题，正文只问是否暂停旅途并开始陪练。按钮明确为「取消」「开始陪练」，保留默认聚焦取消和入场前校验，不更改陪练机制。

Linux 桌面以真实第二章 Boss 胜利存档验证取消、入场和返回，往返前后主线存档逐字节一致；英文界面验证标题、正文和标签。固定文案按原文匹配，仓库翻译检查 12,138 条、0 个问题。

## 2026-11-30：返回世界总览时记住已知房间

- 对应 #728 C3 地图焦点补验。原生打开世界总览，已购铸雨渠图上聚焦渡槽钟龛并缩放。退出地图再重进总览，原版记住倍率和偏移却丢掉房间与邻室说明。
- 用地区和房间 ID 记当前可见的总览焦点，重新绘制时只在当前地图真的仍显示该房间才恢复；未购或未显示的内容不揭开，普通退出后首次打开仍落区域图。不添加地图标记、不写存档、不改缩放或调查规则。
- 原生 1000×480 用真实 Esc / M / Tab 切换复验，已购真实存档。初始焦点和缩放由测试定位，复开没有硬塞回焦点。新旧都保留 1.5× 和 (-210,-130) 的原视图，新版还保留渡槽钟龛与邻室说明。

## 2026-11-30：钟门合上后不再提示入场

- 对应 #728 C7。苔钟守母实机第一击前摇与落地波期间，玩家还站在钟门旁，原版持续显示「F · 踏入钟门」，与中间「战斗开始」矛盾，也占前摇旁的视线。
- 在已封场且首领战进行中，复用原交互选择规则移除这个不能再入场的对象；误按也不刷无交互对象的长提示，不重启已有首领或封场。未进入、失败后重试和通关后的出口行为保持不变。未改招式、危险判定、角色强度、镜头或奖励。
- 已有实玩档副本，在真实世界明确定位到原拉杆和门前，按正常交互后用真实动作战斗。两版第一招到受击、恢复、最后击败和奖励均已观察；结算得 30 碎钱与王冠裂片，确实能从原出口继续到铸雨渠。本轮没有把定位夹具当成新档首领全路线、陌生玩家或硬件验证。

## 2026-11-30：归途结报告说明需要主动找回

- 对应 #728 C6。用迷园苔灯独立实玩档，从台座跳过矮凳去断枝祭坛，被活敌打倒，8 枚变为随身 4、归途结 4。复活后暂停/恢复没改变位置或碎钱；应用地图报告未泄露未补绘房间。从原路线走到结上，碎钱仍为 4；按重绑的 E（现场「找回」提示）后才恢复为 8，独立进程读回 8 且结已清空。
- 旧报告误写成碰触便能收回，现在中英都明确靠近后按「找回」显示的键。不硬编码某个设备的按键，也不改损失、死亡、重试、地图隐私、回收碰撞或流程。
- 实测 1000×480：原报告有正文滚动区，返回按钮可见并聚焦，未补绘定位仍禁用；Esc 先退报告、再退地图。不因假定裁切改动窗口。回放出发点来自已赚存档，非陌生玩家或实体手柄验证。

## 2026-11-30：水轮机关把「捷径已通」留在设备上

- 对应 #728 C5。铸雨渠水轮竖井原有拉杆、按键提示和接通消息；实机关闭可选提示与声音后，站在操作位时身体正好遮住变化很小的拉杆。短消息淡出后，远离浮牌难辨当前开关。
- 在现有水轮捷径控制器旁加一只连到原拉杆底座的铜质离合盘。未开时显示纵向止挡，接通后横向开口和箭头保留；正常播放一次短转动，关闭装饰动态时直接切到静止状态。读档从实际捷径标志读状态，不重播。保留已有按键、操作范围、碰撞、进度条件、镜头、奖励、声音和普通拉杆。
- 采用独立的真实渡槽存档，从泵房绕过承重格栅、经过暗渠、活敌和水轮，未传送、未关伤害，两版都用 F 接通捷径并解锁锻工门。另用明确标记的近机位夹具核对静止设定、离开提示范围及独立进程读回。

## 2026-11-30：钟龛教学区分安坐恢复和付费补给

- 对应 #728 C4 的休息节奏。苔钟庭除了 #748 验过的上层首龛，本轮在新档保留伤害走了另一条路线：先受苔虫击退，再走西侧单向裂口，经苔脉门厅、缠根迷径与垂藤井到迷园苔灯。未传送、未从上层抄回、未强制玩家休息。
- 迷园安坐用原交互生效：生命 4→5，绯线 75→100；战具余量保持 2，独立进程从同一检查点与物资恢复。旧首课却声称安坐会补满战具。更正为就近用当前按键打开构筑并付费补给。英中均沿用实时按键，地形、经济、休息、战斗和声音行为不变。
- 同一实机输入在两版重跑到迷园安坐，保留状态。真实 1000×480 小窗另复核靠近台座、落地、保存确认；正常素材与提示分层，不以录像替代陌生玩家试玩。

## 2026-11-30：行囊换物与返回保留物件焦点

- 对应 #728 C3 的行囊导航。原版选中物件后会重建格子，旧按钮失去焦点；键盘继续选物时焦点为空，退出再打开会跳到页首的其他按钮。
- 首次打开行囊落在当前选中物件。换物的同时恢复对应新格子上的真实 GUI 焦点；被动刷新保留正在浏览的格子，不触发选中。关闭重开记住物件焦点；玩家若主动聚焦设置、返回等操作，则仍尊重其焦点。不改物品、装备、地图和音量的逻辑。
- 原生世界以真实鼠标事件、键盘和注入的标准手柄事件验证。中文 1280×720、英文 1152×720（16:10、32 号字幕设定），从打开、切换、关闭重开到确认。额外长列表夹具跨到末行时仍可看到焦点；未作实体手柄硬件结论。#724 行囊摘要样板属于另一项变更，合用验证不重复重写。

## 2026-11-30：首段教学按路段接棒，门边只留可操作提示

- 对应 #728 C2。原版开场把远处路线说明、三键常驻条和近门提示一起给玩家；同一趟新档经过可用索道时，又用「按 E 通过旧通路」覆盖教学。走过首战直至钟龛，移动、跳跃和挥刃三个情境教学没有按次出现；与 #730 的开场样板本地叠加时，移动提示出现，但之后仍被索道提示盖住。
- 苔钟庭首段的新旅途让手边动作优先：移动 → 到断阶前提示跳跃 → 进入苔落走廊提示挥刃 → 离开走廊交回场景提示。只回收自己仍在屏上的上一步提示，不抢占保存失败、掉落、地图和门闩原因。该路段不再同时摆出三键常驻条；其他房间保留快捷参考。
- 按键通行的门牌已经含实际键位和目的地，不再附送同义 toast。步行通道指示、明确的锁门原因、钟龛的恢复与落档反馈继续存在。关闭探索提示只停止可选教学，不消耗尚未显示的课程，也不隐藏必要的交互反馈。
- 实际 Godot 世界新档重复跑 468 帧到初鸣苔灯并安坐，保留既有移动、落点、生命、绯线与检查点状态。重绑 J 与 E，另在 1000×480、英文、32 号字幕设定重跑；关提示后实际碰到盐风归庭索道并请求开门，仍收到「门闩在另一侧」。
- 不动地形、敌人、伤害、进度条件、地图所有权及购买路径。路段回放是固定输入，不代表已经做过陌生玩家或实体手柄试玩。

## 2026-11-30：C1 常驻战术栏取消空槽占位

- **范围：** #728 C1，把 #730 开场隐藏空槽的规则用于常驻栏。保留槽位、已装备休眠或用尽状态、数值与操作；遮挡逻辑只计算真实可见卡片。
- **验证：** 铸雨渠真实输入 1280×720、1000×480，行囊退回、缺绯线与治疗通道对照，界面集成及地图行囊回归通过。详见 [C1：常驻战术栏](../../report/20261130_c1_occupied_tactical_hud.md)。
- **边界：** 不替代陌生玩家和实体手柄验收。

## 2026-11-30：B7 铸雨渠两段石台与湿格栅脚步区分

- **范围：** #728 B7，只在铸雨渠入口及渡槽石台标记真实碰撞地面并选用既有石面脚步；格栅和其他地面保留既有章节脚步。
- **验收：** 原生 60 Hz 实机同样移动比较 174 个状态、26 次脚步触发尝试；原有泵房空间一次声确认能自然播出，不额外改混音。详见 [B7：铸雨渠脚步](../../report/20261130_b7_rain_footsteps.md)。
- **边界：** 当前仅验证该段和既有声音规则，物理设备及盲听不由本项替代。

## 2026-11-30：战斗钩索在实际扣住的点结束

- 对应 #728 B5。原来钩住敌人后，钩头与索仍伸到敌人另一侧；现在用同一个已成立的接触点画钩头、索和原扣住火花。空钩和地形钩环保持原样。
- 不改射程、伤害、绯线、动作窗、音效或危险提示层。见 [B5 战斗钩索回执](../../report/20261130_b5_combat_hook_tip.md)。

## 2026-11-30：B6 两处出口提早展示落点

- **范围：** #728 B6，苔钟庭钟骨站厅到后门升梯井、铸雨渠检修缝到泵房。只调整取景下界，保留房间、碰撞、输入、HUD 与事件镜头锁。
- **验收：** 60 Hz 实机同输入对照，升梯井顶平台着地前 16 帧可见，雨渠泵房落点在走落时入画，原交界单帧镜头跳变下降。取景稳定性 97 项，恢复旧逻辑击中四条新断言。详见 [B6：落点镜头](../../report/20261130_b6_camera_landing_preview.md)。
- **边界：** 不代表完成 #728，不代替真机帧时间及新玩家试玩。

## 2026-11-30：铜蛾的俯冲预警指向承诺方向

- 对应 #728 B4。苔钟庭铜蛾在提前量锁定到另一侧时，不再让翼尖形预警跟着旧朝向误指；保留原画、颜色、节奏和单一预警。
- 不改飞行、转身、受力、攻击选择、判定、范围或伤害。见 [B4 铜蛾预警回执](../../report/20261130_b4_bronze_moth_warning.md)。

## 2026-11-30：让司铸重击火花落在来刃一侧

- 对应 #728 B3。遇到铸雨渠水轮骑士时，横向重击标记曾随敌人外壳中心出现在头盔附近。现在只重定位原有标记，让它指向来刃一侧；不提高闪光亮度，不叠新特效。
- 不改伤害判定、挥击时机、能量、停顿、受伤保护、音效、钩索、下劈或普通攻击。详情见 [B3 司铸接触回执](../../report/20261130_b3_bell_contact.md)。

## 2026-11-30：关闪光后保留敌人轮廓

- 对应 #728 B3。实机在「受击闪光」和镜头震动关闭时，发现普通命中和击杀仍把苔钟庭敌人全身刷白。现在敌人局部着色也遵循同一开关，保留原来的接触标记、音效和退场。
- 本次不更改伤害、动作窗口、能量、停顿、震屏、击退、死亡或反馈事件数量，也不重复 #730 的开场接触点优化。
- 验证与边界见 [B3 减闪光局部回执](../../report/20261130_b3_enemy_reduced_flash.md)。

## 2026-11-30：落地反馈固定在实际接触处（#728 B2）

- 跑动落地后留住着地点，动平台局部附着；保留落地、下劈和输入的原有规则。
- [实机复核与改动边界](../../report/20261130_landing_ground_contact.md)。

## 2026-11-30：朝圣断阶陡坡跑步支撑脚（#728 B1）

- 真实坡面支撑脚贴地修正，保留速度、急停、反向、输入与碰撞。较小的旧比例仍保留原固定骨长安全限制。
- [朝圣断阶复核与改动边界](../../report/20261130_moss_slope_running_contact.md)。

## 2026-11-30：无声王冠回程灯与王座门层次样板（V02 / V03 / C01 回归）

- 暖而矮的灯龛、冷而高的王座门轮廓分别贴合原检查点与门锚点，只改两处背景；不替代交互提示，不增加碰撞或改变守卫。
- [真输入与复验说明](../../report/20261130_crown_runback_door_landmarks.md)，保留独立的守卫动作 PR 和硬件验收边界。

## 2026-11-30：首次打开地图时直接给出世界总览入口（#728 C2 / C3）

- 未购地区图在原提示旁提供可点、可聚焦的总览动作，保留改键、区域图优先和未知地图信息限制。
- [实机复核与验收边界](../../report/20261130_first_map_discovery.md)。

## 2026-11-30：黑曜巡礼道下段砌道质感样板（V02 / V03）

- 西向两段真实承重岩面保留原顶线，改以风蚀深切面和暗接缝读出玄武岩质感。原有红布踏板和远层破墩区分中途落脚与西向转折。
- 不增设存档点、玩法、镜头或碰撞。[场景与复测](../../report/20261130_obsidian_switchback.md)。

## 2026-11-30：断弦温室根须南廊质感样板（V02 / V03）

- 三处土层、根丝基于原承重面，东端柔和的顶棚缺口提供空间辨识，不全廊加亮、不添加交互或危险标记。
- 同输入走过正式根须南廊，另查区域镜头、地形流式碰撞及六区路线。无改动碰撞、战斗、声音或存档逻辑。
- [场景与复测说明](../../report/20261130_greenhouse_rootrun_beds.md)。

## 2026-11-30：盐白书库中庭书塔垂直可读性样板（V02 / V03）

- 降低攀登线后方两处局部彩绘的竞争，不动周边壁画。窄书脊踏板和两处石制落脚台用不同的边缘语言，装饰只挂在实际承重平台。
- 正式世界同输入验证由下层到高层原十处落脚；独立检查 16:9 与 4:3 图形画面中角色和脚下是否可见。不改镜头、碰撞、房间或战斗。
- [实装与复测边界](../../report/20261130_archive_atrium_reading_climb.md)。真人寻路、手柄/便携设备和剩余区域另行验收。

## 2026-11-30：铸雨渠检修缝至泵房质感样板（V02 / V03 / C01 回归）

- 检修缝的远层局部压暗，四条真实承重面的湿铁上沿与铆脚更清楚；泵房上层用锈铜压力表和管路做定位，保留下方的水轮、既有房间与碰撞。
- 正式世界以实际输入从渡槽钟龛通过检修缝进到泵房。另在原场地实测 E06 水轮骑士的返轮刃与冲锋；本批不改敌人动作或攻防。
- [验收与局限](../../report/20261130_rain_foundry_service_pump.md)。后续仍需独立迁移其他区域、实机硬件及真人可读性验收。

## 2026-11-30：掠风起跳与初鸣钟龛短确认（S02 / S03 音频呈现）

- 普通起跳与离边缓冲采用用户选定的 B「清脆掠风」，原创、不带音高的 79 ms 气流，保留原 -6 dB、声部限频与触发；二段、墙跳、落地与战斗音保持。原素材仍用于墙跳。
- 初鸣钟龛安坐只播一次 194 ms 低调的石座落定声，不叠原缠线与三音长钟；触发音量由 -6 dB 降到 -13 dB。保留环境、摇篮曲、其它钟龛、恢复与存档路径。
- 源候选与游戏音源的 Ogg 包逐个相同。Godot 4.6.1 正式 World，同输入 370 帧，三次普通起跳各响一次、安坐声部约 12 帧回收；位置、血量、资源及检查点与原版一致。不是外放或陌生玩家验收。

## 2026-11-30：苔钟庭开场质感样板（V02 / V03 / U01 / S02 / T04 实装验证）

- 正式互联世界前三房增强角色与地面优先级，减少空槽与重复提示；保留原碰撞、输入、伤害、行动窗口和其它房间的呈现。
- 实际接地点驱动落地，普通命中标记沿用原反馈事件；初鸣钟龛以稳态亮度表示已安坐，原声音、保存和恢复不变。
- [验证记录](../../report/20261130_first_court_quality_slice.md)：4.6.1 图形夹具 262 项通过；370 帧同输入原版与改版运动和存档状态一致，改版另起进程读回。七个 Godot 回归通过。T04 真人/实体硬件和铸雨渠扩样仍未结项。

## 2026-11-29：保留王冠实机与尾声的历史试玩报告（T04 子项）

从 #718 单独保留 2026-11-28 的 Linux 王冠实战及结局分档记录，明确自然试玩、补证词功能档及尚未验收的范围。现行尾声代码已由 #713 合入，本提交仅保留记录，不修改游戏行为或测试。

## 2026-11-29：双作质感对标与苔钟庭样板方案（V02 / V03 / U01 / S02 / T04 设计审查）

- [逐项对标报告](../../report/20261129_game_feel_benchmark.md)审看《空洞骑士》《丝之歌》的官方实机画面，对照《绯线巡礼》正式图册、片段、开场试玩记录和基线实现，列出视觉层级、接地与命中、声音、HUD、引导及六区差异的具体改法。
- 建议先用苔钟庭开场至初鸣钟龛做同输入样板，再在铸雨渠检修缝至泵房复验；明确隔离存档、带真实音轨、键鼠/手柄、盲看与回归的验收方法。
- 只提交审查与实施建议，不改代码、资源或任务状态。没有将公开预告、Dummy 音频或基线自动化结果当作正式手感验收。

## 2026-11-29：弦室回声室返程改为按键确认（T04 子项）

从弦室回声室的存档继续时，向左沿主路走不会误进断弦温室的返程隧道。唯独王冠侧口改为按互动键，温室去程、两端落点和通道均保留。地图生成器保留此设置，联通验证覆盖步行不触发和双向实地通行。

## 2026-11-29：半沉工头问路改成一条可执行提示（T04 子项）

铸雨渠·淤金库的半沉工头保留初次见面的台词和心愿，把简介缩成一句，首次谈话第二句与「问问道路」统一说明往右到水轮竖井拉杆、打开泄洪栈梯；英文本采用地图原有译名。地图、机关、战斗与任务状态没有改动。

## 2026-11-29：黑曜哨站返程改为按键确认（T04 子项）

黑曜哨站靠近引路人的旧军用运书廊返程口不再因步行而触发。沿坡步行可找引路人，返程需使用互动键；盐白书库前往黑曜的入口、通道本身及两端落点不变。通道联通验证增加「步行不误入且 HUD 保持可见」回归断言。

地图生成器在返程端保留互动设置；合同测试覆盖重新生成两次的字节稳定性，以及去程保持原触发方式。

## 2026-11-29：实机试玩整改：行囊、问路与敌人动作（T04 子项）

- 行囊先显示用途，保留可展开原文；黑曜引路人先给简要路线，完整路线仍可打开。对话装得下一屏时不显示翻页与阅读进度。
- 第六章荆针守卫贴身方向更稳定；「间隔根刺」从最后一张出招画面接入收剑，再接回站姿，伤害、地刺及硬直时间不变。
- 第四章根笼猎手扑至平台边缘时不再在每个物理帧翻向。树心猎手实机对比同一次出招中翻面次数从 7 次变为 0 次，根库短收招版本也已复验。攻防数值、移动边界和收招时间不变。
- Godot 4.6.1，Linux、键鼠、从容难度；验证了行囊详情与问路简版/详版切换、两种扑刺收招。未验 Windows、手柄或从头打完终章。

- 行囊首屏把资源用途、任务追踪与战斗复盘收进「更多」；阅读位置只在旅记的「更多」中出现。实机验证工具仍可打开、旅记正文不受影响、关闭后重开默认折叠。

- 「间隔根刺」的收招独立选用现有画格，保留共享收招和原画清单原样；回归验证起止画格、地刺以外的普通收招及收招时限。

- 审查修订：空分类清理行囊详情状态和按钮宽度；简版问路和用途从数据读取；荆针守卫独立收招绑定动画清单版本，贴脸朝向修订按定点敌分类。边界限位及根笼扑击回归已拆到 #720。

## 2026-11-28：铸雨渠「下班钟」切片策划（W02 / N01 / U01 设计原型）

- 对照现有铸雨渠、NPC、尾声和场景史，设计一段可选的地形叙事、11 秒实时回响和四组双语对白；保留原工牌、证词、支线与出口规则。
- 附独立 Godot 矢量动效原型，供评审播放、跳过和切换对白；未接入正式关卡、存档、正式素材或发布。任务状态不变，正式人工验收仍开放。

- 扩展为[六城剧情演出总案](../../design/SIX_CITY_CINEMATICS.md)，明确短回响、三条结局演出及路线验收；仍只更新设计，不改变正式游戏或验收状态。

## 2026-11-28：铸雨渠水轮骑士停步与转身（E 动作表现子项）

普通水轮骑士补停步和转身各六张动作帧，修复亚像素最后一步提前丢失停步判定。生产关卡同输入回放中两种过渡各触发三次，位移、伤害和出招时钟不变。[回放与回归记录](../../report/20261128_rain_waterwheel_gait.md)。

修正 CI：把此前提交的停步与转身图集登记为可复现的动作输入，重新生成帧测量和循环衔接清单；保留原图集与旧动作。

## 2026-11-28：铸雨渠水轮骑士冲锋朝向（B01 / V02 子项）

修复地盘边缘裁剪导致冲锋精灵单帧反向。边界、伤害、时序不变，巡逻仍可折返。前后逐帧对比和回归见[遭遇记录](../../report/20261128_rain_knight_committed_facing.md)。

审查后：通用限位只管位置；仅巡逻决策做边界折返。回归覆盖水轮冲锋、根笼猎手扑击与收招、受击击退以及飞行追击；攻击距离、时钟和边界保持。

## 2026-11-28：铜蛾与钟蛾近距悬停（B01 / V02 子项）

只改善选定飞行敌的小退表现，不动位移、选招和攻防数值。苔钟庭与铸雨渠实际场景回放、边界及回归记录见[悬停验证](../../report/20261128_aerial_combat_hover.md)。

审查后：移除两只怪的逐物种开关，统一普通飞行敌的近距后撤悬停；后撤位移不改，逻辑与视觉都面向玩家。依赖 #720 的纯位置限位，11 种飞行敌统一回归。

## 2026-11-28：王座前廊守门行为与动作衔接（B01 / V02 子项）

前廊守卫短步守门、站住接敌、脱战平稳归位；不更改盾反、轮波的攻击规则。回声水轮骑士追加独立转身和停步画格；旧攻击与核心素材不改。实机与回归边界见[试玩记录](../../report/20261128_crown_guard_motion.md)。

审查回归：守门前进遵循平台边界；两套手绘过渡由共享重绘流程注册，重新生成帧适配和循环衔接，不再额外叠加清单。

## 2026-11-28：行程交接夹具等待实际功能装载（CI）

实机合约打开旅途工作台后，等待行程功能完成后台装载；超过 15 秒显式失败并释放世界，不再因直接读取缺失键而挂到总超时。Godot 4.6.1 真实 World 夹具 25 项通过，生产功能不变。

## 2026-11-28：开场实际键鼠试玩与加载提示修正（T04 子项）

新档伤害开启，实测苔落走廊受伤、耗绯线疗伤、战斗掉落、未购图时禁用定位、初鸣钟龛保存和独立进程读档。修复新档加载误用回退文案，中英文分别看到生效；不改变进度和转场规则。范围、已知问题及剩余整体验收见[试玩记录](../../report/20261128_t04_opening_desktop_playtest.md)。

## 2026-11-27：修复工具链可移植性、导出包冗余素材、许可声明与 CI 卫生问题

- **目标**：清理全仓库工具脚本中的本机绝对路径与 UTF-8 BOM 缺陷，加速导出审查并排除未引用冗余素材，补齐第三方许可声明与 macOS 玩家指南，收紧 CI 权限/超时并为 `push: main` 合约补齐路径过滤以降低无效 runner 消耗。
- **关键改动**：
  - **音频构建工具可移植性**：`tools/generate_music_pack.py`、`tools/generate_ambience_pack.py`、`tools/generate_sfx_pack.py` 移除硬编码桌面 `ffmpeg.exe` 路径，改为按 `CTP_FFMPEG` 环境变量与 `PATH` 解析并在缺失时给出明确报错。
  - **Python 源码编码卫生**：去除 `tools/build_boss05_directional_assets.py` 与 `tools/validate_boss05_directional_assets.py` 的 UTF-8 BOM，并在 `tools/audit_python_text_encoding.py` 中新增 BOM 禁止校验。
  - **地图蓝图校验可移植性**：将 `artifacts/map_blueprints/silksong_scale/map_blueprint_index.json` 中的个人绝对路径替换为仓库相对路径并补齐 6 张房间细节图册条目；`tools/validate_silksong_scale_map_blueprints.py` 支持相对路径解析并兼容现行蓝图结构。
  - **导出审查提速与打包瘦身**：`tools/audit_export_contents.py` 预编译联合 `class_name` 正则与 `filter_matches()` 缓存正则，并扩展 `DYNAMIC` 检测至 `journey/`；`tools/build_release.py` 复用 `export_presets.cfg` 公共排除规则避免 staging 复制与导入已排除文件；`godot/export_presets.cfg` 三平台排除已实测未被引用的 7 个 NPC 旧 `motion_expanded.png`（15.91 MiB）、`bronze_moth/motion_v8_01.png`（0.70 MiB）、`assets/sprites/demo/*` 与非运行期 `*_generation.json`/`generation_manifest.json`（合计瘦身约 22.3 MiB）。
  - **第三方许可与玩家指南同步**：修正 `THIRD_PARTY_NOTICES.md` 与 `godot/assets/NOTICE.md` 中失效路径并补齐 Kenney 音频包、Beehave/MetroidvaniaSystem/Godot Platformer 2D、Noto Serif CJK、ElevenLabs 音乐与战斗音效、印记与虫语语音条目；运行 `tools/build_credits_catalog.py` 同步 `godot/data/credits/`；在 `docs/RELEASE_PLAYER_GUIDE.md` 补充实验性 macOS 通用包说明与存档路径。
  - **CI 卫生与成本优化**：扩展 `tools/ci/contracts.py` 的 `godot_installer()` 检测并在 `tools/ci/workflow_allowlist.json` 登记 `ledger-u06-build-shortcut.yml`；将 `.github/workflows/ledger.yml` 的 `contents: write` 收紧至 `render` 任务并补充 `timeout-minutes`；修复 `ledger-u06-audio-volume-save.yml` 在 Ubuntu/Windows 矩阵的 Python 命令并补齐 `push.paths`；为 58 份带 `push` 的合同镜像 `pull_request.paths`，并为 10 份 `reliability-98fd8e2f-r01..r10.yml` 合同补充 `timeout-minutes: 10`。
- **验证**：本地通过 `contracts.py lint`、`test_contracts.py`、`audit_python_text_encoding.py`（含 `--self-test`）、`test_export_audit.py`、`audit_export_contents.py`、`test_release_builder.py`、`test_build_macos_candidate.py`、`test_credits_catalog.py`、`build_credits_catalog.py --check`、`test_lfs_cache_workflows.py`、`test_integration_workflow.py`、`test_build_shortcut_runner.py`、`validate_silksong_scale_map_blueprints.py`、`build_ledger.py --validate`、`test_build_ledger.py` 与 `build_release.py --check`。

发布门复验：Kenney 插件示例主题、场景及其未用贴图一并从三端暂存／导出排除，只保留运行时用到的 `Symbols/Save.png` 及其导入配置。按真实文件树测试三个预设及发行暂存，不压低导出审计。行程交接夹具的后台加载等待另开提交。

推送筛选留在合同调度器统一处理：未显式设置时继承 PR 筛选，保留显式覆盖、空列表与全量重跑规则。去掉 58 处重复的筛选列表，所有既有合同的有效筛选未变。

## 2026-11-27：优化 60Hz 运行期性能热点与旅途工作台手柄焦点/右摇杆滚动

- **目标**：消除深度审计定位的 60Hz 整棵 `story_flags` 深拷贝、HUD 战术卡与置顶条每帧清空回写导致的中文字形重排、发行版每帧同步磁盘 `stat()`、Boss AI 单帧多次重复射线扫描与离屏高频重绘，并补齐旅途工作台的手柄初始聚焦与右摇杆滚动支持。
- **改动**：
  - **NPC 世界态零冗余深拷贝**：在 `godot/scripts/world_narrative.gd` 的 `npc_world_state()` 中先检查 `world_states` 非空再调用 `_effective_flags()`，消除闲置游玩时 240–300 次/秒的全量 `story_flags` 深拷贝。
  - **HUD 与字幕零每帧重排/主题抖动**：在 `godot/scripts/interface_hud.gd`、`pilgrimage_interface.gd`、`heal_resource_readout.gd`、`danger_caption_groups.gd`、`danger_captions.gd` 中改为先算局部值再按需更新文本/提示/颜色覆写/元数据，并在关闭危险字幕时跳过 60Hz `enemy` 群组扫描。
  - **发行版零 60Hz 磁盘 `stat()` 与空数组排序清理**：在 `godot/scripts/world_routes.gd` 与 `world_prefetch.gd` 中对 `standalone` 发行版跳过 `res://` 的 `FileAccess.get_modified_time()` 轮询，去除同帧重复 `gameplay.synchronize()`；在 `world_gameplay_residency.gd` 与 `world_platform_residency.gd` 中跳过长度 ≤1 数组的 `sort_custom()` 闭包分配。
  - **Boss AI、房间查表与暗室/暗道绘制优化**：在 `godot/scripts/boss_behavior_brain.gd` 缓存单物理帧 LOS 与 `eligible_commands()`/`overdue_command()` 结果；在 `godot/scripts/map_overlay.gd` 为 `map_room_by_id()` 建 O(1) 字典索引；在 `godot/scripts/cave_world.gd` 复用单份 `PhysicsRayQueryParameters2D`；在 `godot/scripts/hidden_route_clue.gd` 常量化材质表并剔除离屏重绘。
  - **旅途工作台优化与手柄可达**：在 `godot/journey/workbench.gd` 用原始 `attached_save_path` 替换 10Hz `sha256_text()`、打开工作台时为当前侧栏模块按钮设置初始焦点；在 `godot/scripts/reading_scroll.gd` 将 `JourneyWorkbenchWindow` 纳入右摇杆滚动目标。
- **验证**：本地执行 `audit_ui_translations.py`、`test_ui_text_colors.py`、`audit_export_contents.py`、`build_ledger.py --validate`、`npm run test:campaign` 均通过。

CI 复验：更新负对照替换点，禁用重构后的材质分支，保留真实 GL 正向检查和语义失效验证。

补齐前台预热之后的玩法预热租约：发行包内不可变的 res:// 不再每帧查时间戳，开发态和可写资源仍复核，租约代际、入口及数据同一性条件不变。

## 2026-11-27：修复试招场首领埋地与纯手柄软锁、战斗防御/无敌帧/坠落缺陷、支线/结局门漏洞与英文译文精校

- **目标**：修复深度审计发现的试招场（`SparringArena`）6 首领埋地无法移动与纯手柄退场软锁、守钟架势（`ward`）格挡后硬直锁死、8 个挑战精英未生效、残余地面/光束特效在无敌帧被永久消耗、致命坠落双死与先写 `hp=0`、第五章逃旗手心愿永久失败、第六章愿板结局后锁死/1 像素逃课、结局窗重复按钮以及多处英文模式漏中与机翻问题。
- **改动**：
  - **试招场与战斗系统**：
    - `godot/scripts/sparring_arena.gd`：按 `-actor.ground_clearance` 修正敌人与 6 位首领出生高度（解除地板碰撞体嵌死）；保存 `leave_button` 并在战后聚焦，补充手柄 `Start`/`Back`（战后含 `B`）退场、退出抑制同帧误开暂停菜单及 `FeelKit` 相机注册与恢复；在 `sparring_policy.gd` 与 `material_exchange.gd` 缓存静态 JSON 数据。
    - `godot/scripts/player_damage.gd`、`player_controller.gd`、`player_input_buffer.gd`：`ward` 防御技能成功格挡时将 `attack_timer` 缩至恢复帧以允许反击；记录 `_last_hurt_frame` 区分真实受伤与血上限变更；抑制暂停恢复同物理帧的 `jump`/`dash` 输入泄漏。
    - `godot/scripts/enemy_lifecycle.gd`：为章节中标注 `elite: true` 但未在物种表定义 `elite` 子表的 8 名挑战敌人提供默认精英倍率（`hp_mult=1.75`、`damage_bonus=1`）。
    - `godot/scripts/enemy_attack_effect.gd`：封装 `_apply_player_contact()`，玩家仅因无敌帧免疫时不永久消耗 `hit_player` 或提前销毁投射物。
    - `godot/scripts/level_player_frame.gd`：世界模式致命坠落走标准死亡流程，避免在钟龛二次死亡与提前写入 `hp=0` 存档；非致命坠落同步更新房间访问。
    - `godot/scripts/level_boss.gd`：首领试炼开场提示改用动态首领名称，不再硬编码 `"苔钟守母已苏醒"`。
  - **支线、结局与英文精校**：
    - `godot/scripts/wish_topics.gd`：允许 `reward` 为空字符串，使第五章 `npc_deserter_flagbearer`（“逃旗手的心愿”）在世界模式可正常报价与交付。
    - `godot/data/world_narrative.json`、`level_world_travel.gd`：为 `npc_crown_tongue.tongue_pain` 补齐 `"continues_after_ending": true` 防止结局后永久错过，并在对话存盘后播报愿板碎钱到账。
    - `godot/scripts/level_rooms.gd`、`level_hud.gd`、`loader_region_state.gd`：修复第六章无伤回声室竞态、神龛换构筑误判受伤、跨区残留元数据及进门退回 1 像素逃课问题。
    - `godot/scripts/ending_story_desk.gd`、`ending_gates.gd`：隐藏尾声末页重复取消按钮、重看尾声默认聚焦“下一幕”、拆分结局结语与多条件门拒绝提示以消除英文模式漏中。
    - `godot/data/ui_en_game.json`、`ui_en_story.json`、`tools/audit_ui_translations.py`：修正全角空格/引号、`unfounded testimonies`、`continuous battle`、`Full armor`、`Rosin`、`Hidden Moss Court Echo Lamp` 等译文并加固审计守卫。
- **验证**：本地执行 `audit_ui_translations.py --self-test`、`audit_ui_translations.py`、`test_ui_text_colors.py`、`display_settings_validation.gd`、`audit_export_contents.py`、`build_ledger.py --validate`、`npm run test:campaign` 均通过。

CI 复验：区分实际伤害、旧式接触回调及免疫拒绝。格挡后的短保护窗口仍拦截同一波命中，普通免疫不提前消耗危险物；只有实际伤害才施加缠绕。 格挡保护标记也在计时到期、钟龛恢复和死亡重生时显式清理。

E06 专项复验：测试靶实际扣除生命以验证伤害回执，逐次断言投射物命中。Godot 正向 12 项通过，保留的圆形扫掠负对照仍失败 4 项；未改生产伤害规则。

尾声焦点沿用已选分支默认「下一幕」，最后一幕隐藏取消前接管焦点，保留来源与许可及中英文总结。补真实开窗、翻页与复开回归。

王冠无伤回声记录必须从已知入口穿到不同出口，房中载入后直接离开不会补记。增加无入口、原路退出、受伤和正常穿越的回归。

## 2026-11-27：修复暂停菜单/首领连战软锁、标题页选槽与退出存盘完整性及显存/音频生命周期缺陷

- **目标**：修复深度审计发现的暂停菜单同帧重开、长按 Esc 退出首领连战永久暂停软锁、重复写档覆毁 `.bak` 前置备份、标题页槽位时长与切槽缺陷、首领连战退出丢失 2/3 号槽位、异步退场竞态及未使用贴图/缓存驻留问题。
- **改动**：
  - **暂停菜单与首领连战防软锁**：在 `godot/scripts/pause_menu.gd` 增加 `holding_pause`、`_exit_tree()` 兜底释放暂停、`closed_frame`/`pause_suppress_frame` 同帧防重开与输入清零、`JOY_BUTTON_START` 关闭支持及 `bgm_player` 暂停保活；在 `godot/scripts/main_level.gd` 阻止同帧重开与首领连战期间弹出暂停菜单；在 `godot/scripts/boss_rush.gd` 退出时强制清除暂停、保留并返回原 `world_slot`/`world_save_path`、为结算窗挂载 `dialog_focus_bridge` 并聚焦确认按钮、切换与退出时回收未使用角色贴图。
  - **存档与退出完整性**：在 `godot/scripts/world_state.gd` 先判断 `unchanged` 再决定是否覆写 `.bak`，保护有效前置备份；在 `godot/scripts/application_close.gd` 新增 `request_close(skip_save)` 并跳过 `TitleCard` 在场时的退出存盘，杜绝退出双写档、“不保存直接退出”仍写盘及标题页退出误建 1 号空槽；在 `godot/scripts/level_save_slots.gd`、`level_world_travel.gd`、`journey_progress.gd`、`level_journey_data.gd` 修复 `restore_save_backup` 未记 `last_slot`、`select_save_slot` 缺空指针守卫与启动选槽误写 1 号槽、坏格式游玩时长被覆写为 0 以及 `new_journey_dialog` 默认聚焦破坏性确认键问题。
  - **标题页显示与语言引导**：在 `godot/scripts/title_card.gd` 修复 `_slot_summary` 读取 `play_seconds` 与紧凑两行格式（不再恒显 `0:00` 或 3 行溢出/英文漏中），中文态语言按钮增加 `/ EN` 提示，保持 `bgm_player` 在标题页持续播放；在 `godot/scripts/audio_game_state.gd` 暂停时冻结音频状态轮询。
  - **异步退场与显存/缓存回收**：在 `godot/scripts/world_passage.gd`、`level_travel_async.gd`、`loader_transitions.gd`、`loader_staging.gd`、`loader_startup.gd`、`world_region_loader.gd` 修复 `_exit_tree()` 期间未守卫的 `await` 唤醒、回滚失败误恢复 `process_mode`、启动与取消预建后释放 `region_texture_hold` 并补齐手柄 B 取消切区；移除 `godot/scripts/chapter_terrain.gd` 未使用的 `terrain_atlas.png` 加载并避免空数组排序；清理 `hand_drawn_assets.gd` `texture_failures`、为 `world_atlas.gd`/`world_rock_material.gd` 增加安全解析与 `clear_caches()`，并在 `level_activation.gd` 切章前释放旧场景音频。
- **验证**：本地执行 `title_card_validation.gd`、`boss_rush_validation.gd`、`audit_ui_translations.py`、`test_ui_text_colors.py`、`audit_export_contents.py`、`build_ledger.py --validate`、`npm run test:campaign` 均通过。

CI 复验：补齐首领连战、标题页和成就隔离工程的脚本依赖。切区不再预热仅供内容审计的旧地形图集；运行时仍要求复用实际渲染材质。
后续集成复验：六区运行时的岩体使用共享墨绘材质，不预热按区的旧岩体贴图。保留背景、平台和装饰三个真实区域资源，并分别核对建区复用、两邻区缓存和旧请求退场。云机定向运行 `world_async_loading` 479 项、`world_streaming` 3218 项均通过。

连战在目的场景正式发布后才释放旧角色贴图；连战退回异步世界也保留新目的区域，不依赖结果窗是否已关闭。标题语言切换的双语文案正式登记。

首领连战的计时、记录和返回继续跑轻量隔离合约；真实 Main/World 发布和贴图回收单独注册到已导入完整游戏的集成回归。两套检查各自必须输出完整通过标记。

## 2026-11-26：汇总全项目待手绘美术绘制总清单（V02 / V01 / V03 / B01 子项）

- **目标**：依据当前 `origin/main` 实测清单与运行时源码，将全项目尚待美术手绘/重绘的全部工作项统一收敛为一份面向画师与美术管线 Agent 可直接拆批排期、按脚本验收的总清单，避免散落在多份历史报告与状态表之中。
- **交付物**：
  - `docs/report/20261126_art_production_backlog.md`：按 `P0`–`P3` 拆分为 9 个工作包（`ART-01`–`ART-09`），覆盖 7 段强调色丢失豁免项清零、主角三契印（缝名／司铸／校录）专属普攻/下劈/疗伤动作、B01 战术职责（4 种伏击／3 种报警／1 种支援／4 种守点）专属动作、7 种短受击与 8 种短死亡段补帧、核心交互物件与 7 枚能力门牌手绘替换、45 种怪物按运动类型（6 Boss／20 地面／11 飞行／8 驻足）分批转身急停表、25 位 NPC 交互动作拓展表、六区 `flat_maps` 岩体去对称与场景层次修订，以及统一的画风/面积/轮廓/LFS 与自动化验收命令。
  - `docs/report/20261126_art_production_backlog.json`：同名机器可读 JSON 清单，记录全部角色 `kind`、中文名、章节、运动类型、`canvas` 尺寸、`display_height`、战术职责、豁免源图 SHA-256 与工作包映射，供外部排期或自动化出图脚本直接消费。
- **边界说明**：本 PR 仅新增美术需求盘点文档与台账记录，不修改游戏运行脚本、不提交二进制素材，也不宣称相关美术条目已完成。
- **验证**：`python3 tools/build_ledger.py --validate` 与 JSON/字段一致性校验通过。

## 2026-11-26：完成 WS-4 / WS-5 切房零深拷贝优化、发布元数据与日志、仓库清理、CI LFS 降本及存档防篡改加固（G-13 / G-16 / G-17 / G-18 / G-19）

- **目标**：关闭 1.0 审计中性能热点（G-13）、打包元数据与文件日志（G-16）、仓库临时/损坏死脚本清理（G-17）、CI 全量 LFS 与分片冗余及 ObjectDB 泄漏（G-18）、存档输入边界防篡改与夜间长跑（G-19）五项工程与质量缺口。
- **改动**：
  - **G-13 消除 293 KB 路由清单深拷贝**：在 `godot/scripts/world_routes.gd` 新增按需读取接口 `cached_region_list()` 与零深拷贝查询 `has_hidden_room()`；更新 `godot/scripts/level_region_build.gd` 全部 4 处热点（`spawn_seal_practice_targets`、`spawn_tool_practice_targets`、`spawn_hidden_route_clues`、`is_hidden_room`），进房与建区不再重复深拷贝完整 `world_routes.json`。
  - **G-16 打包元数据、文件日志与受控打包输入**：在 `godot/project.godot` 补齐 `config/version="1.0.0"`、将 `config/features` 与 `gl_compatibility` 对齐为 `"GL Compatibility"` 并开启 `[debug] file_logging/enable_file_logging=true`；更新 `godot/export_presets.cfg`（Windows 开启 `application/modify_resources=true` 与 `1.0.0.0` 产品/版本信息，macOS 升级至 `1.0.0`）；在 `tools/build_release.py` 中优先按 `git ls-files` 收集受版本控制的运行期文件（保留非 git 临时目录回退），防止未追踪本地杂文件误打入候选包。
  - **G-17 仓库与工具卫生**：移除误追踪的根目录临时脚本 `tmp_check_contracts.mjs` 与零引用失效脚本 `tools/capture_combat_pose_review.py`。
  - **G-18 CI LFS 降本、分片去重与 ObjectDB 零泄漏**：将剩余 14 份 `.github/contracts/*.yml` 合同全部从 `lfs: true` 改为按需 `git lfs pull --include='godot/assets/**'`（全仓 0 份 `lfs: true` 合同）；让 `.github/actions/hydrate-lfs/action.yml` 兼容 Windows/macOS/Linux Python 路径并在 `.github/workflows/release-candidate.yml` 三端接入缓存复用的 `hydrate-lfs`；在 `.github/workflows/godot-integration.yml` 为 JS/Python 检查与 MetSys 冷启动检查补充 `matrix.shard == 1` 守卫避免 3 倍重复执行；在 `godot/scripts/boss_trial_validation.gd` 退出前正确回收音频并 `await process_frame`，消除退出时 ObjectDB 泄漏警告。
  - **G-19 存档篡改边界校验与夜间长跑**：在 `godot/scripts/world_state.gd::_valid_data()` 增加 `hp`（`0..100` 整数）、`energy`（`0..1000` 整数）、`currency`（`0..9999999`）及合法区域标识符 `_valid_region_id()` 校验（同时保持对已移除但格式合法区域的回退兼容），在 `save_recovery_validation.gd` 新增 6 项 `tampered_bounds` 回归用例；为 `.github/workflows/runtime-lifecycle-soak.yml` 新增每日定时 `schedule`（北京时间 03:00）300 秒长跑。
- **验证**：
  - CI 与工具单测：`tools/ci/contracts.py lint`、`tools/test_integration_workflow.py`、`tools/test_lfs_cache_workflows.py`、`tools/test_release_builder.py`、`tools/test_build_macos_candidate.py`、`tools/test_export_audit.py`、`tools/audit_export_contents.py`、`tools/build_ledger.py --validate`、`tools/test_build_ledger.py`、`npm test`、`npm run test:campaign` 全部通过。
  - Godot 回归套件：`boss_trial`、`save_recovery`、`save_product`、`world_state`、`world_streaming`、`world_neighbor_gameplay`、`world_prepare_budget`、`world_residency_inventory`、`hidden_routes` 全部通过（0 失败、0 ObjectDB 泄漏）。

## 2026-11-26：完成 WS-3 世界内容收敛、结局门原创美术升级与英文译文精校守卫（G-08 / G-09 / G-11）

- **目标**：关闭 1.0 审计中内容穿帮（G-08）、结局三门旧占位图（G-09）与英文机翻硬伤/术语分裂/硬编码中文标题（G-11）三项体验缺口。
- **改动**：
  - **G-08 世界内容一致性与 CH06 愿板闭环**：
    - 移除 `demo_ch02..06_*.json`、`world_routes.json`、`progression_plan.json` 中的玩家可见“试玩章”字样；修正 CH04↔CH05 传送门与 CH02 炉底重复的“铸渣滑道”命名（改为“断根栈道”）；清理 CH01 悬空的 `npc_bellway_weaver` 引用，将 CH01/CH02 封存钟骨站与废弃滑道文案收敛为“已停运/已塌封”遗迹口径，并同步 `tools/handcraft_ch01_*` / `handcraft_ch02_*` 生成脚本；清理 CH04 剧情与 Boss 提示中未实现的“花粉风/花粉过滤器”穿帮描述。
    - 为 CH06 两条原不可完成愿板接入真实逻辑：在 `world_narrative.json` 为 `npc_crown_tongue` 新增 `tongue_pain` 证词状态置位 `quest_tongue_pain_done`（+200 碎钱）；在 `level_hud.gd` 与 `level_rooms.gd` 新增 CH06 五间回声室无伤通过追踪置位 `quest_echo_perfect_done`。
    - 在 `tools/validate_world_narrative.py` 新增内容防回归断言（零“试玩章”、零 `npc_bellway_weaver`、所有 `wish_board` 的 `target_flag` 必须有运行期置位方）。
  - **G-09 结局三门原创美术升级**：
    - `godot/scripts/ending_gates.gd` 改为调用 `_apply_original_prop` 使用原创手绘拱门图集 `original_interactables/atlas.png`（不再直接加载旧 `gothicvania/demo/boss_gate.png`），并为重鸣 / 断冠 / 绯线改写三扇门分别绘制独立徽纹（`EndingGateCrest`）与光环轮廓；`level_props.gd` 同步优先使用原创图集，避免冗余加载旧占位图。
  - **G-11 英文精校、术语统一、动态窗口标题与审计守卫**：
    - 精校 `ui_en_{hints,journal,story,game}.json` 中所有反义/机翻条目（4 处 `Invincible group`、“不推定为空槽”反义译文、13 处钟误译为 `clock`、`Candle Caster`/`spork master`、`bell fingers`、`Slow subtitles for large characters`、全角中文标点），移除被正则抓取的 `"长按 E(?![A-Za-z0-9_])"` 脏键（同步拆分 `authored_control_hints.gd:15`），并全表统一 `Rain Foundry`、`Saltwhite`、`Bell Shrine`、`Tool slot`、`charm`、`Matriarch` 核心术语。
    - 在 `ui_language.gd::apply()` 接入 `DisplayServer.window_set_title()` 动态切换中/英 OS 窗口标题；修复 `journey/fieldwork/vector.gd` SVG 报告 `<title>` 英文翻译键；更新 `main_level.gd` 过时的旧版英文兜底操作说明。
    - 在 `tools/audit_ui_translations.py` 新增语义反义、机翻黑名单、全角标点与术语漂移守卫及 `--self-test` 覆盖；在 `ending_aftermath_validation.gd` 新增结局门原创图集与 CH06 双愿板闭环断言。
- **验证**：
  - `python tools/audit_ui_translations.py --self-test`、`python tools/audit_ui_translations.py`（`entries=12104 problems=0`）、`npm test`、`npm run test:campaign`、`npm run test:trap-free`、`npm run test:runtime-assets`、`python tools/build_ledger.py --validate` 全部通过。
  - Godot 回归套件：`ending_aftermath`、`narrative_closure`、`map_directory`、`world_integration`、`world_passage`、`ch02_demo`、`all_chapters_demo`、`ch06_hidden_route_validation.gd`、`display_settings_validation.gd` 全部通过。

## 2026-11-26：补齐 WS-2 暂停菜单、手柄设置入口、标题/结局体验与工作台按需惰性化（G-04 / G-06 / G-07 / G-12）

- **目标**：关闭 1.0 玩家体验与运行态性能四项核心缺口：缺乏暂停菜单/手柄设置入口/关窗自动存盘（G-04）、标题页与结局体验粗糙（G-06）、设置页方向键误触音量/多手柄连战退出缺失（G-07）、`JourneyWorkbench` 后台常驻开销（G-12）。
- **改动**：
  - **G-04 暂停菜单与纯手柄闭环**：新增 `godot/scripts/pause_menu.gd`（`CanvasLayer` `layer=59`、`PROCESS_MODE_ALWAYS`，暂停 `SceneTree` 同时保持音乐播放且不触发 `ui_input_locked`，避免中断治疗引导），提供继续、设置、新旅途、保存并返回标题、保存并退出；在 `main_level.gd` 接入 `Esc` 呼出暂停菜单；在 `interface_bag.gd` 顶栏新增“设置 / 暂停菜单”按钮（手柄 `Start` 可达），在 `interface_settings.gd` 新增“新旅途 / 暂停退出”，并更新 `pilgrimage_interface.gd` 手柄快捷提示与布局宽度；在 `application_close.gd` 关窗前自动落盘活动世界存档与旅途计时。
  - **G-06 标题页、上次槽位与结局收束**：在 `title_card.gd` 增加存档槽 1–3 切换栏（显示地区/时长/状态）、底栏快捷入口（设置/语言/来源与许可）、主题化成就弹窗与平滑关闭；在 `level_save_slots.gd` / `level_world_start.gd` 记录并恢复玩家在界面显式切换的上次存档槽（无头模式与命令行 `--save-slot=` 不受影响）；在 `ending_story_desk.gd` 终幕尾页追加旅途摘要（完成度、游玩时长、守门者计数）与“来源与许可”按钮；在 `level_hud.gd` / `main_level.gd` 为 `win_label` 增加 5 秒后渐隐收起，不再永久遮挡画面。
  - **G-07 交互细节与多手柄修复**：在 `main_level.gd` 限定设置页 WASD/摇杆仅在焦点为空或位于音量滑条时调音量；在 `boss_rush.gd` 轮询全部 `Input.get_connected_joypads()` 并新增独立的 `QuitHint` 长按退出提示；在 `pilgrimage_interface.gd` 将 `tutorial_hints` 默认值统一为 `true`。
  - **G-12 `JourneyWorkbench` 惰性初始化与退出休眠**：在 `godot/journey/workbench.gd` 新增 `activated` 与 `background_recording`（默认 `false`，工作台顶栏提供“探索时后台记录”显式开关），启动及常规探索零模块加载、零 10 Hz 深拷贝采样、零附带磁盘写入，关闭工作台且无录制会话时自动停止轮询。
  - **双语与测试**：在 `godot/data/ui_en_game.json` 补齐 14 条新增 UI 英文译文；在 `godot/scripts/title_card_validation.gd` 增加暂停菜单不打断治疗与 `win_label` 自动渐隐回归验证。
- **验证**：
  - `npm test`、`npm run test:campaign`（`UI_TRANSLATIONS entries=12094 problems=0`、`EXPORT_AUDIT_PASS`）、`tools/build_ledger.py --validate`。
  - Godot 回归套件：`save_desk`、`settings_construction`、`settings_remap`、`input_prompt`、`ui_world_integration`、`first_court_experience`、`application_close`、`title_card_validation.gd`、`boss_rush_validation.gd`、`narrative_closure_validation.gd`、`journey/tests/world.gd`、`journey/tests/i_live_world.gd` 全部通过（0 失败）。

## 2026-11-26：修复 WS-1 离区贴图缓存驱逐、导出瘦身、开源合规与存档原子回滚（G-01 / G-02 / G-03 / G-05）

- **目标**：关闭 1.0 上线审计中的四项阻断/高危缺口：跨区切换角色图集静态缓存只增不减（G-01）、导包携带 ~682 MiB 废弃素材与 MetSys 编辑器插件（G-02）、字体/第三方署名冲突与 macOS 候选包合规缺口（G-03）、Windows 原子覆盖失败回滚（G-05）。
- **改动**：
  - **G-01 离区图集驱逐与缓存统计口径校正**：在 `godot/scripts/hand_drawn_assets.gd` 新增 `collect_region_assets` / `evict_unused_region_assets` / `cache_stats` / `clear_caches`；在 `loader_region_state.gd` / `loader_transitions.gd` / `loader_staging.gd` 发布新区域后保留当前区、预构建区与预取区贴图并驱逐已离开区域的生物/NPC/技能特效图集与帧缓存；在 `application_close.gd` 退出时清空静态缓存；`cache_stats()` 明确区分未压缩 RGBA8 像素尺寸估算（`estimated_rgba_bytes = w * h * 4`）与 `RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED`（headless Dummy 渲染器下为 0，真实 GPU 显存占用需在实体渲染后端验证）；扩展 `world_residency_inventory_validation.gd` 拆解 `AtlasTexture` 与 `AnimatedSprite2D` 并验证六区遍历后缓存贴图数与未压缩估算字节数有界。
  - **G-02 导出瘦身与审计扩展**：清理 `godot/scripts/main_level.gd` 与 `godot/data/demo_ch*.json` 中残留的旧版图集路径；三端 `godot/export_presets.cfg` 与 `tools/build_release.py` 同步排除废弃生物图集、历史生成目录、旧第三方图集与 MetSys 编辑器/未用主题资源；扩展 `tools/audit_export_contents.py` 覆盖 `addons/MetroidvaniaSystem` 脚本/场景并拦截废弃素材进入导出包。
  - **G-03 许可合规与 macOS 对齐**：统一 `THIRD_PARTY_NOTICES.md`、`godot/assets/NOTICE.md` 并以字节精确模式重建 `godot/data/credits/`；`tools/build_release.py` 自动收录 `OFL-NotoSerifCJK.txt` 并在烟测中隔离 `HOME`；`tools/build_macos_candidate.py` 补齐 `Contents/Resources/legal/` 许可文件、引擎许可证、ad-hoc `codesign`、`ditto` 归档与 `smoke_package` / `smoke_save_contract` 校验；`.github/workflows/release-candidate.yml` macOS 任务同步运行导出与存档合同测试。
  - **G-05 Windows 覆盖失败回滚**：在 `godot/scripts/world_state.gd` 的 `_write_candidate_locked` 中新增 `_rollback_primary_from_backup()`，当主档替换失败且主档丢失或受损时自动由已校验的 `.bak` 还原；在 `godot/scripts/save_recovery_validation.gd` 增加 `install_failure_rollback` 回归测试。
- **验证**：
  - Python & npm：`audit_export_contents.py`、`test_export_audit.py`、`build_credits_catalog.py --check`、`test_credits_catalog.py`、`test_release_builder.py`、`test_build_macos_candidate.py`、`test_release_save_contract.py`、`build_release.py --check`、`npm test`、`npm run test:campaign`、`npm run test:runtime-assets`、`tools/ci/contracts.py lint` 全部通过。
  - Godot 回归套件：`world_residency_inventory`、`world_staged_build`、`world_streaming`、`world_passage`、`save_recovery`、`character_art_prewarm`、`audio_retirement`、`application_close`、`boss_behavior` 全部通过（0 失败）。

## 2026-11-26 12:55 (北京时间) — 全项目 v1.0 发布差距与欠缺审查报告

- 新增 [20261126_v1_project_gap_audit.md](../report/20261126_v1_project_gap_audit.md)，围绕显存与发行包体/许可合规、玩家主循环与手柄体验、未完结世界内容与占位美术/英文精修、架构性能与真机验收、以及发行工程/仓库治理/CI 降本五大工作流（`WS-1`–`WS-5`，共 `G-01`–`G-19` 19 项已核实条目）给出具体源码位置、量化证据、修复方案与验收标准，便于后续拆分指派专项推进。
- 验证：`python tools/build_ledger.py --validate`、`python tools/test_build_ledger.py`、`python tools/ci/contracts.py lint` 均通过。

## 2026-11-26 11:45 (北京时间) — 清理未被引用的历史诊断日志与归档

- 清理 `artifacts/` 下 2,012 个未被引用的历史诊断日志与压缩归档（释放约 163.26 MiB），完整保留 43 个受 CI/验证脚本保护的目录及所有保留 JSON 报告/清单引用的日志路径。
- 验证：`verify_crown_return_proofs.py`、`test_verify_second_order_crown.py`、`contracts.py lint`、`build_ledger.py --validate`、`npm test`、`npm run test:campaign` 均通过，且保留 `artifacts/**/*.json` 断链为 0。

## 2026-11-26：CI 预算对齐、发布版免伤加固与产物清理工具（T03 子项）

将 `material-conversion-plan-wip.yml` 整理为 `material-conversion-plan.yml`，清理该工作流与 `settings-dialog-layout.yml` 的过期 WIP 分支监听，并将两者的冷资源导入超时统一对齐到 900 秒、任务上限调整为 30 分钟，修复近期 `main` 推送的冷导入超时失败。

`player_damage.gd` 限制 `debug_invulnerable` 仅在 Godot debug/editor 构建生效，防止发布版误启用。新增 `tools/ci/prune_unreferenced_artifact_logs.py` 及专项单元测试，在清理未引用诊断日志时一并保护 CI/验证脚本目录、文档路径前缀、`artifacts/**/*.json` 证据引用和动态路径模板，并显式使用 UTF-8 解码。

## 2026-11-25：修复实机与全仓审查发现的游戏、世界加载、本地化与工具缺陷（跨任务缺陷修复）

建立跨章节的缺陷修复 PR，覆盖以下已核实并附带回归验证的缺陷：

- **玩家与战斗系统**：修复冲刺/技能取消后的无敌与碰撞残留、`shockwave` 钟压叠加覆盖分支 B `0.4s` 硬直、`cleave` 误继承上下瞄准方向、`try_resonance` 误继承 `attack_2` 伤害、Boss 试炼重置与半血转阶段时 `vault` 滞空悬停、敌人攻击/追踪弹地形检测未排除全部 `"player"` 分组节点、盐雾遗漏 `"mortar"` 类型、小怪 `"blink"` 未经地形扫描防穿墙，以及模拟训练场治疗回血被误计入受击次数。
- **世界切换、异步加载与存档安全**：修复分段预加载取消时异步卸载覆盖玩家后续 `world_state`/`build_system` 状态、预加载期间子 `AudioDirector` 抢占全局单例及退场误静音源区域音频、`world_region_loader` 空闲时残留 `process_frame` 监听、`manifest_refresh_running` 竞态与取消检查、`config_read_job` 重复预取、`level_region_build` 误调私有 `_data()`；修复 `level_journey_data` 删除主存档先于归档 `.bak` 备份的顺序风险、`F9` 新旅途快捷键在打开其他界面时穿透触发，以及 `settings_profiles_desk` 应用旧版设置方案未传递补全后快照。
- **本地化与文本**：全面修复 `godot/data/ui_en_game.json`（`milestones/model.gd` 38 条）与 `godot/data/ui_en_story.json`（`demo_ch01`/`demo_ch02`/`demo_ch05`/`world_routes` 及残留条目共 90 条）整批错位/残缺的英文译文，并在 `tools/audit_ui_translations.py` 增补语义回归守卫。
- **工具与 CI 健壮性**：修复 `tools/godot_suite_success_markers.json` 重复 `"achievements"` 键、补齐 Windows Python 文本 UTF-8 编码审计、修复 `tools/ci/contracts.py` 无 `--include` 的 `hydrate_runtime_assets.py` 默认全仓拉取 LFS 问题及 Windows 8.3 短路径兼容（同步更新 `map-group-framing.yml` / `spatial-ambience.yml` 显式 `--include`）、修复 `validate_demo_geometry.py` / `validate_generated_godot_runtime.py` 解析 `GROUND_MOTION.GRAVITY`，并使 `test_contracts.py` 与 `test_credits_catalog.py` 在 Windows 无符号链接权限环境下正确跳过 POSIX 专属测试。

## 2026-11-24：六章普通踏台使用实体碰撞（W02 / W04 子项）

六章的 261 块普通单向地形逐块处理。257 块改为实体，4 块与相邻落点整合。当前关卡配置用显式碰撞角色决定实体踏台。能力壁龛和工房里明确设计为从下方进入的设施继续使用各自的机制。未标记碰撞角色的踏台默认使用实体碰撞。

苔钟庭水窖、铸雨渠立管、盐白书库中庭、断弦温室藤架、黑曜观测塔和王冠前庭重新安排起跳口与落点。石台下方留出站立空间，连续踏台错位，供玩家绕过踏台边缘再落在顶面。水窖深廊新增开放的侧跳回程，冲刺门移到沉钟基座入口并继续保护能量纺锤。

铸雨渠的渡槽接上回程缓坡，高位水塔从渡槽侧跳进入。盐白书库岔口采用交互进入，方便取得丝壁攀附后沿渡槽回访水塔。断弦温室收窄藤台，为升降笼腾出上行空间。

正式 World 场景的路线回归逐段验证踏台侧跳、钟庭双向通行和水窖至第一个钟龛的回程，并检查普通实体踏台下方的向上碰撞。

## 2026-11-23：更新 README 正式关卡实机图（T05 子项）

以 Godot 4.6.1 在 1280 × 720 的 SubViewport 中截取 23 张正式 `World.tscn` 画面。首页更新缄的外观、常用界面和六区起点入口，加入中央钟庭、铸雨渠检修缝和水窖回程的取景。六章布局、40 种小怪和 6 位首领的素材图按当前配置及图集重绘。

[实机图册与复现命令](../../gallery/20261123_current_world.md)

## 2026-11-23：中央钟庭与检修缝采用实体坡道（W02 子项）

中央钟庭旧版的铜踏台使用单向碰撞，长石台的底面会在普通跳跃约 68 像素处挡住角色。钟庭底部至升降笼改成实体石坡、停步平台和侧跳，环庭回廊的东向通路仍可步行。铸雨渠把检修缝与泵房之间的交错踏台改成上下两段实体坡，回程在坡顶侧跳。水窖返程栅桥仍按其通行方向设计。

正式 World 场景回归验证了钟庭上攀及原路返回、铸雨渠往返，以及实体坡道由下往上的物理碰撞。两处主路线会在检测到顶撞时失败，六区路线回归共 173 项通过。能力壁龛审计与六区站立净空检查同时通过。

钟庭第一处起跳降矮 12 像素，落台加宽 22 像素。试玩拓扑检查把连续可步行坡面计入连通性，实机回归使用角色的贴地距离检查坡脚碰撞。门牌回归在固定位置测量显示距离。

## 2026-11-23：水窖与早期落差路线的实机回程（W04 子项）

水窖环廊东端的缺口会把未取得绯线冲刺的玩家送到门背后。改为从上方可站稳、从下方可跳穿的铜栅桥。门背面两级踏板和返程箭头引向环廊，西侧来路仍用绯线冲刺门通往纺锤。假苔穴到暗河走道以连续缓坡接通，环廊西端可分三级回到上层。后门升梯井两段受顶板限制的跳跃移到开阔一侧，下方加宽为可停步的平台。

铸雨渠检修缝与泵房间使用约百像素高差的落点，普通走跳可双向走通。听潮暗室加宽回程踏台。验收在正式 World 场景里用连续输入检查门前、门后和落差两端，并实际拾取纺锤。六区路线回归通过 144 项，旧卡点到初鸣钟龛亦用启用伤害的独立存档跑通，生命从 5 降至 4。

[《丝之歌》官方实机参考](https://store.steampowered.com/app/1030300/Hollow_Knight_Silksong/)

## 2026-11-23：六区路线与跨区战斗回归修复（W02 子项）

苔钟庭单向斜坡沿实际坡面取样。黑曜巡礼道的隐蔽避难点重新录制了跳上墓地台阶、再落向旗桥的无技能路线。六区路线验证沿用 Godot 物理与输入，仅关闭这套测试的自动绘制。地图楼层独立测试同步打包地形着色器。

跨区实战按距离与出招窗口发出普通攻击。固定 60 FPS 的原生 OpenGL 验证通过 54 项，玩家受伤一次后以两次普通攻击击败渠虫，奖励发放 8 枚。六章路线 270 项、六区路线 79 项、避难点出口 34 项、地图楼层 345 项通过。

军墓试炼的旗手明确落在军墓主平台。出口台阶移位后，自动选点曾把它放到下层，与枪手的高度差超出支援范围。正式关卡的可选挑战回归校验两名敌人的出生平台、旗手引导和回血结算。

## 2026-11-22：普通地面敌人与主角共用地面移动（V02 子项）

普通地面敌人的 AI 为巡逻、追击、后撤、调查和回位给出目标速度与刹车点。主角与地面敌人共用加减速、重力和斜坡贴地参数，由 `CharacterBody2D.move_and_slide()` 结算地面与墙体碰撞。巡逻会在转向点前刹车，走路帧由每个物理帧的实际位移推进。伤害区域继续独立结算，招式拥有自己的起手和位移。

Godot 4.6.1 的斜坡、墙体、追进与后撤回归通过。在 Windows 原生 OpenGL 下，用正常输入走过苔钟庭与雨铸渠的双向通道。换区复用的渠虫在接战前记录到 116 帧实际贴地行走，玩家受伤后击败敌人，8 枚掉落只发放一次并写入存档。跨区回归 54 项和战术职责回归 294 项通过。

## 2026-11-22：前两章钟龛分岔和低顶通路（W02）

- 苔钟庭从初鸣钟龛到中央钟庭增加连续缓坡，两个方向都可用普通步行通过。靠升梯井的一段采用单向斜台，从下方仍能跳到原上行踏板。初鸣钟龛的排水钟管改用互动键选择入口，继续走会沿窄苔缝进入中央钟庭。试音模放到学徒与钟龛之间，进管时能直接选中钟管。
- 铸雨渠把渡槽钟龛和检修缝接成连续坡面，去泵房或从缝内折返都可以步行。两处低顶的上缘接回洞壁，下沿与角色通行空间保持对应。钟管图标、现场引导和已知地点目录同步说明新的入口操作。
- Windows Godot 4.6.1 原生 OpenGL 和无头走测均通过 79 项，包含两段连续双向步行和升梯井穿过斜台的单跳。五条实体通道的双向回归通过 160 项，前段加载回退通过 134 项，开启伤害的苔钟庭至铸雨渠往返通过 50 项，场景考据通过 195 项。
- 另跑了开启伤害的新档长回放，实际取得丝壁攀附并进入盐白书库。回放在书库取得双线跃后的回程未完成，故本次留待后续验收。

## 2026-11-22：六区主路、支路与回程重排（W02）

按《丝之歌》公开实机中的落点可读性处理六区，把下一级踏台、休息处或回程口纳入可见的行进方向。六区改动 97 个已有平台并新增 10 个落点，房间、钟龛、能力门和跨区入口沿用原有记录。

- 苔钟庭以两截缓坡接通苔落走廊与初鸣钟龛之间的断台，重排中央钟庭上升路线和升梯井踏板。半钟平台至顶阁暗格可以从侧台分两跳上去。
- 铸雨渠分开检修入口、泵房下行和立管上行。低处水槽有回攀踏台，立管顶部保留实心靠墙台面并加可从下方穿过的栅桥。
- 盐白书库重排中庭书塔的折返读台，高层落台可从下方穿过。天顶盐桥接上滑页井的入口，往下加一级停脚梁。
- 断弦温室把南廊重塑为长短交替的根坡与平段，东藤壁调整第一组交错落脚，树心回升踏台避开上方树冠。
- 黑曜巡礼路在下段砌道补可停脚的回程踏板，重排瞭望塔、军墓和缆降的落点。军墓证物挪到新踏板能站稳的位置，缆降最末新增偏离敌人出生区的缓冲台。
- 无声王冠在东冠肩断口加短落台，调整冠肋与前厅升降台的交会，核心竖井改成五个错开的中途落点，再落到钟舌库。

站立净空审计使用玩家的 34 × 84 碰撞体核对岩体、实心台面和地形斜面，保留单向地形可以穿过的判定。六区原本有 8 块单向踏板没有完整站位，本次全部消除。新增专项在正式 World 中对 16 段路线用普通移动与单跳输入完成 74 项检查，Windows 原生 OpenGL 和无头各通过一轮。用于检验几何的局部走测关闭了伤害。五条实体通道双向、六章流程回归和旧存档恢复也分别通过，完整带伤害的自然通关与人工手感继续验收。

[六区同机位原生画面对照](../../../artifacts/world_material/w02-six-region-before-after.jpg) · [《丝之歌》官方实机参考](https://store.steampowered.com/app/1030300/Hollow_Knight_Silksong/)

## 2026-11-22：铸雨渠上闸口至渡槽钟龛重做（W02）

从《丝之歌》官方发售预告的悬空平台和商店实机图里的苔地落差，提取三项布局做法。让起跳点与下一落台同屏，把休息和观察安排在较宽的地面，用地标区分登高支路和通行主路。铸雨渠以水槽、闸台和钟龛来组织自己的路线。[Team Cherry 官方预告与实机截图](https://store.steampowered.com/app/1030300/Hollow_Knight_Silksong/)

- 上闸口到渡槽闸口改成入口宽台、薄栅桥和临水落脚台。高位水塔移走埋在主路下的旧踏板，沿检修井重排六级踏板。塔顶心结位于可从栅桥跳上的观察台，持有丝壁攀附后可从下层门进入检修井。
- 渡槽东端留出约 100 像素的短槽。对岸从起跳点可见，槽底设有可以跳出的检修踏台。雨栅长堤的童子、攀附遗物和通往干燥夹层的踏板沿路错开。夹层的锈工牌可从长堤两跳取得。
- 闸锁台阶用缓坡串起宽台，炮手落在独立的平整段。钟龛前留有停步空间。水轮、闸具和钟龛分别标出不同的路段。[原生画面的改版前后对照](../../../artifacts/rain_foundry/aqueduct-before-after.webp)
- Godot 4.6.1 原生 OpenGL 与无头均通过铸雨渠专项 326 项，含双向过槽、失足恢复、普通跳逐级上塔、正式拾取和钟龛休息。几何走测使用真实移动输入和伤害屏蔽，原有遭遇另有带伤害检查。六区洞穴路通过 78 次双向穿行检查，章节通关、跨区路线与地图回归均通过。

## 2026-11-22：已补绘的跨区出口可搜索和定位（U04）

玩家打开地图的「已知地点目录」，可按「跨区出口」查询出发房间、目的地区域和当前方向的通行条件。「在地图中查看此处」会框取实际入口并加上描边。目录使用现有地图的补绘分段、通行判定和英文翻译。五条步行通道的十个管口及八个跨区互动入口均覆盖。

Windows 原生 OpenGL 与无头目录验证覆盖正反向能力差异、远端门闩、部分补绘、英文检索、到达图面位置及存档不写入边界。

## 2026-11-18：敌方行为回归清理与世界地图绘制

- 世界地图为旧路线提示按区域和房间预建索引，避免在每个已绘制房间上重新扫描全部路线。六章世界地图、地图目录、分组框选、玩家图钉和地图知识的原生 OpenGL 回归通过。
- 敌方 AI 行为验证在退出前回收场景和音频资源，消除 Godot 对象泄漏告警；敌人动作衔接、战斗连续性、战术角色、AI 行为、攻击动作、受击反馈和战斗动作绘制回归均通过。
- 工作台功能脚本继续在低优先级后台任务预热；测试运行器兼容 Windows 的 CRLF 输出与隔离用户目录。十个工作台功能的无头回归、核心与照片 OpenGL 回归通过。
- 验证：CI 合同 lint 通过；合同单测在当前 Windows 环境受符号链接权限和路径大小写行为限制，未通过。
- CI 修复：地图重绘状态随区域 UI 一起切换，地图布局测试读取正式章节数据，命中停顿独立测试带上控制器偏好脚本。三项回归及分阶段切区、世界地图回归均在 Godot 4.6.1 通过。

## 2026-11-18：游戏内中英文切换覆盖剧情、旅记和动态提示（U06）

从「设置与无障碍 → 显示 → 语言」选择 English 后，当前画面的 NPC 名称、对话、剧情抉择、尾声、旅记正文、铭文和操作提示会随之切换。游戏启动时读取本机的语言偏好。中文原稿继续用于对话进度和阅读指纹，既有存档中的旧版追问也有英文。

旅记可按当前显示的语言搜索，切换语言保留选中条目、已读和收藏。逐字对话按显示语言计算阅读进度。动态提示保留实际按键、数量、百分比和富文本格式，自绘路牌、闸门与工作台图例重新绘制。

Godot 4.6.1 已验证在原对话和旅记页中往返切换、重启恢复、按键重映射及数值提示。真实 World 场景覆盖 HUD、背包、地图、设置和六个构筑分页，13 个画面共采集 936 项可见文字及悬停提示。另检查了 577 篇后期旅记的英文标题与正文，以及旧存档中的追问。翻译审计检查了 12,049 条词条的覆盖、占位符及换行。部分辅助工具说明采用本地模型辅助翻译，仍可做英文编辑复核。

CI 修复：Godot 已处于英文区域设置时，安装译文也会通知已打开的控件刷新。固定使用英文区域设置的对话、富文本旅记与重启回归通过。

## 2026-11-18：编辑器首局、命中停顿和开图（W00、V02、T02 子项）

- Godot 4.6.1 原生 OpenGL 新档实测，世界首次发布时，旅途工作台在同一帧同步加载 30 个脚本，加载累计 2,061 毫秒，单个最慢 180 毫秒。现在五个实时记录模块从第一次采样开始工作，其余脚本在准备区域时由低优先级线程陆续载入。相同机器两次冷启动，到标题出现时 30 个模块均已就绪，主线程安装耗时分别为 9.6 和 9.3 毫秒。实际编辑器工程的默认主场景关闭检查确认回收了资源，错误和警告均为零。
- 启动时显示标题的存档槽等玩家选择开始或继续才写入初始检查点。以相同用户目录依次运行真实标题的退出、开始和重启，按钮分别显示“开始旅途”“开始旅途”“继续旅途”。
- 战斗命中停顿可在手柄校准与舒适设置中调节。默认使用原时长的一半，普通近战命中请求折合 22.5 毫秒，玩家普通受击 55 毫秒。零值关闭全局减速，100% 恢复原调校。
- 出生点锁着的返程索道不再消耗首次通行教学。路牌区分查看门闩、查看通行条件与实际通行。开局提示说明先打开区域图，再在图内切换世界图。离开另一件互动对象不再关闭当前人物的对话。
- 首次查看没有已购地图的世界图时，从战役总表和路线清单绘制区域名与连接信息。含图钉的存档、已补绘区域及世界图上的点击选点仍会读取所需区域。六章胜利横幅显示实际首领与入袋奖励，第二章对应“铁匠誓牌”，后续路线提示直接使用章末指引。
- 旧路线悬停提示原先逐房间遍历整张图的路线节点；现在按区域和房间一次建立索引，避免重复扫描。此前原生 OpenGL 剖析记录世界图绘制约 118 毫秒；优化后世界图 699 项、地图目录 32 项、分组框选 73 项、玩家图钉 163 项、地图知识 200 项回归均通过。

## 2026-11-18：世界地图保留房间焦点，主档缺失时保护备份（T02 子项）

- 地图打开时按位置、探索进度、导航辅助和视图尺寸等实际变化刷新。键盘或手柄选中的房间可以持续获得焦点，玩家位置或地图知识改变时仍会更新。在 Godot 4.6.1 中对六章已补绘的世界地图连续执行 30 次静止画面的帧更新，地图根节点新增子控件从 8,220 个降到 0 个。
- 主档缺失而备份仍在时，启动会提示备份进度并暂停自动写盘。测试槽的主档移除后，旧逻辑会在再次保存时把包含 173 碎钱和其他区域首领进度的唯一备份覆盖为初始旅途。合入主线 #687 后沿用其备份归档与恢复实现，并在存档槽选择界面提示先恢复。已从设置验证可找回原进度。主动开启新旅途时会将仅存的旧记录另存归档。
- 回归覆盖实际世界场景的地图焦点、导航定位、三个存档槽的切换与恢复、连续自动保存以及主动重开。
- 第二至六章的章节资料对齐实战首领名称，第三章战役总表同步为「灰冠螳将」。第六章区域名「无声王冠」和首领名「百钥守门人」分别沿用实战数据。六章战役检查会核对总表、详细资料与实际战斗配置。

## 2026-11-18：怪物出招、受击与 NPC 对话的动作衔接（V02 子项）

检查活动图层时，46 种敌人与 25 位 NPC 的 11,292 个原有帧引用均符合各角色的固定画布。部分原画在相同画布上的落脚点不同，收招回待机和问候转说话也会从相差较大的姿势起播。

- 进入待机、走路或说话循环时，根据刚刚显示的原画选起始帧。构建时按固定画布上的颜色、透明度及已生效的逐帧体量校正比对，运行时只查帧号。重复请求同一循环会继续当前进度。单次攻击仍从起手帧播放，受击白闪叠在命中当时的姿势上。
- 5 个角色共补画 17 张。苔钟守母「钟冠重压」和黑曜枪兵「抬枪封空」各替换前摇尾段 4 张，首个有效帧与伤害窗口沿用原配置。守门朝圣者问候从 2 张增至 5 张，仍为 0.25 秒。残弦歌者和盐白馆员的待机分别从 4 张增至 8 张和 6 张，两者均为 0.8 秒一圈，并按实际靴子修正了对话中的水平位置。
- 苔钟守母前摇尾段至出手的最大单帧躯干横移从 36.64 降到 8.37 个世界像素。残弦歌者从任一说话帧切回待机首帧时，靴子最大横移从 23.66 降到 0.45 个世界像素。盐白馆员原生 OpenGL 采样中，连续三帧的脚底最大横移从 14 降到 0.5 个屏幕像素。
- 敌人出招和击退的短距离碰撞查询先用线段包围框排除远处的地形、岩块和平台，再计算实际交点。Godot 4.6.1、RTX 5060、第一章 World 场景中，对同一只苔铃幼虫附近重复 150 次四像素位移检测，单次中位耗时从 2.74 降到 0.62 毫秒。这是碰撞查询的耗时，两次采样范围均限于同一处战斗地形。

原生 OpenGL 验证覆盖全部 71 个角色的活动清单与动作入口、114 条敌方指令的各阶段时钟、46 种敌人的实际受击白闪、25 位 NPC 的正常问候与对话，以及六章碰撞一致性。当前名册共 11,301 个活动帧引用。

## 2026-11-18：切区前保住本区进度，恢复备份时保留原档路径（T02 存档与恢复）

- 实体通道入口、普通传送和同步换区都会核对出发存档。写盘失败时，玩家留在来源区域，可以保着刚取得的碎钱和物品重试。受保护的旧档或损坏存档仍可用完整的内存检查点旅行。
- 旅途计时器跟随存档会话，穿过通道和普通换区后继续累计。同一槽重新开始旅途时从零计时。
- 恢复备份先核对主档副本，再尝试替换。在 Windows 上替换操作移除目标后失败时，会用已核对的副本还原主档。重启发现只有备份时会提示恢复；此时主动重开，会先把仅存的备份归档为上一段旅途。全局快照持有自己的嵌套数据，避免调用方随后修改已捕获的进度。
- 回归覆盖写入失败及重试、通道交接后的计时、同槽重开、损坏主档的内存进度、恢复替换失败和嵌套快照的独立性。

## 2026-11-16：修复升降笼改造后的密室落脚与回程通道（W02）

- 恢复苔钟庭钟髓密室侧门前 y=1280 的 `ba09`，标为支线落脚台；主线仍乘升降笼，其他已拆的中间跳台不恢复。`ba11` 位置过高，不能替代密室入口的落脚台，同步更正本次改造记录。
- 铸雨渠 `cave_link_10` 先在 y=3780 延伸至新升降笼右侧，再以原坡度下降到 y=3820；笼底停靠时与通道齐平，角色从右向左返回不再撞上笼底侧面。
- 使用 Godot 4.6.1 本地通过 8 个现有套件：`marrow_cell_entry`（26 项）、`cave_route_walk`（78 次双向行走）、`cave_exploration`（六章 178 项，包含新升降笼上下行）、`lift_service`、`rain_foundry_experience`、`demo`、`ability_movement`、`trap_free_world`。
- `npm run test:campaign`、困死审计（100 种可收集能力组合，0 处困死）、捷径绕门审计（256 种能力组合，0 处绕门）、活动章节平台几何审计（1446 项）、合同 lint（177 份合同、13 个 workflow）通过。
- 本机 Windows 执行 `tools/ci/test_contracts.py` 遇到临时目录短路径与符号链接权限限制；合同执行器未改动，其 Linux 自测由 PR 的 Ubuntu CI 复核。

## 2026-11-16：W02——两条长跳台梯改为升降笼

W02 的“拆掉长跳台链”。按用户选择，两条竖直的交替小平台梯改为乘升降笼。

- **苔钟庭“钟骨折梯”**（主线必经，原 12 块平台，高约 1030 像素）：
  - 房间旁原本就有一台升降笼连着梯底 `ba01` 和梯顶 `ba12`，这次去掉中间的 `ba02`–`ba08` 和 `ba10`。
  - 保留 `ba11`，并保留标为支线的 `ba09`：钟髓密室侧门（需要棘线下劈，W04）实际需要的是 y=1280 的 `ba09`，不能用 y=1092 的 `ba11` 替代。
  - 原来站在 `ba07` 上的定点敌人挪到梯顶西端。
  - 删去这段跑酷段落，主线路线表和上层环路表同步去掉这些平台。
- **铸雨渠“钟摆吊架”**（支线，原 20 块平台，高约 1790 像素）：
  - 去掉全部 20 块吊架平台。
  - 新加一台升降笼 `ch02_pendulum_lift`，位于 x=6470，底端接回声出水口的地面（y=3780），顶端接钟摆车间的地面（y=1840）。
  - `cave_link_10` 的下坡移到笼底右侧：先保持 y=3780 的平地，再下降到 y=3820，避免返程被笼底侧面挡住。
- **房间说明**：两个房间的目标、提示、危险改成简短的升降笼说明；房间连通图里这两条连接的动作从“攀爬”改为“升降笼”。
- **验证**：
  - `cave_exploration` 改为按配置台数检查升降笼，并逐台实测：站上笼子、升到顶层、全程不进岩体、能叫回底层。
  - 困死审计 100 种能力组合 0 处困死；捷径绕门审计、平台几何审计、战役测试通过。
  - Godot 套件本地通过：升降笼探索、铸雨渠体验、升降服务、死亡回收落点、各章演示、第二章演示、路线行走、世界集成、敌人驻留、无陷阱世界、下半路线清单行走、能力移动、地图目录、世界地图。
- **生成器未同步**：`handcraft_ch01/ch02_boxgarden.mjs` 的输出早已不是当前数据（世界宽度 7660 对 8780，后续工具又加工过），它的自检只按跳跃判断可达、不认升降笼，这次没有改它。`validate_level_pacing.py`、`validate_demo_geometry.py` 在未改动的 main 上同样失败，CI 不跑，与这次无关。
- **CI 修复**：`demo` 套件按跳跃物理检查主线平台都能到达，原先不认升降笼，梯底到梯顶就成了断路。现在把每台升降笼的底层和顶层都当成可站立的笼底，并互相连通（乘坐一次），按实际规则检查。无陷阱世界合约的 10 个套件本地通过。

## 2026-11-16：T03——设置页、按键重映射和行囊面板再细拆

接着拆隐藏构建里 10–15ms 的界面作业。全部保持原有构建顺序，`settings_construction` 核对的控件结构和每个作业新增的控件数都仍然通过。

- **设置页**：
  - “阅读、画面与手柄”一组拆成两步，以相机观察对话框为界。
  - 按键重映射的按钮分成前后两半，各一步。
  - 收尾拆成按钮、两步对话框安装（音频输出与显示、难度与成就）、刷新四步。
  - 直接调用 `_build_settings` 时仍按同样顺序一次建完。
- **行囊面板**：面板与分类、列表与旅记筛选分开，加上前一次的旅记工具和详情区，共四步。
- **结果**（无头环境，单次测量，同一作业的耗时每次波动较大）：设置页各步不再进入最慢的前几名，只有安装相机观察对话框的那一步还要 9–13ms。现在偶尔冒头的是个别敌人第一次生成（最多 26ms）和练习桌安装（一次 24ms）。
- **检查**：设置页构建、隐藏构建、输入设置、手柄舒适度四个套件本地通过。

## 2026-11-16：T03——走到通道终点时的交接分到几帧里做

通道交接（W00 阶段 3–5）原来在不让帧的一步里做完：放上目的区、回放地图、出生定位、到达预热、绑定音频和工作台、发布。这一步 16–50ms，玩家走到终点时会卡一下。

- **分解**：`world_staged_build` 新增交接各步的耗时。最重的是地图回放（MetSys 重新配置，2.5–16.7ms）、发布（含写存档，4–7.5ms）、平台预热（1.4–9.6ms）、出生定位（2–5.5ms）。
- **改法**：
  - 只有字段切换和容器启用这一步不让帧，其余各步在宿主停用时按 2ms 预算逐帧执行，最后再发布。
  - MetSys 配置拆成 6 段（重置、房间格、主路线、特殊通道、墙、边界统计），回放时可以跨帧。直接配置时仍一次做完，顺序不变。
- **结果**（无头环境，六条换区方向）：交接分 4–6 帧完成，每帧最长 3–10ms（原来一步 16–60ms）；不让帧的切换 1.6–3.1ms；发布 5–13ms 仍是一步。
- **检查**：隐藏构建、通道网络、换区、世界集成、世界地图、购图、读档恢复、存档状态、地图目录、死亡回收地图本地通过；`test:runner` 通过（含 MetSys 探针契约）。

## 2026-11-16：T03——拆开隐藏构建里最重的界面作业

W00 阶段 3–5 之后，目的区在玩家走管道时构建。以前藏在加载遮罩后面的单个作业，现在会变成走路时的掉帧，所以把最重的几个拆开。

- **测量方式**：`world_staged_build` 新增每个构建作业的最长耗时（`build_operation_usec`），每条换区方向列出最慢的 8 个作业。
- **拆开的三处**：
  - **地图系统**（`_setup_cartography`，12–29ms）：原来是购图、死亡回收、图钉、地图目录、地图控件布局、钟龛回程、死亡回收地图 7 个子系统依次初始化，现在每个子系统一个作业，顺序不变。
  - **行囊**（`_build_bag`，19–28ms）：拆成三段：面板与分类、旅记工具与物品格、详情区与对话框。直接调用 `_build_bag()` 的地方仍一次建完。
  - **界面收尾**（`finish_bind`，14–40ms）：
    - 10 个功能桌（目标、远征、练习、设置档、战斗、委托、对练、材料兑换、危险提示、制作人员）改为各自单独的收尾作业，排在原位置之后。直接调用 `finish_bind()` 的地方仍当场装好。
    - 收尾时为手柄导航查找对话框，查找范围从整个宿主改为当前区域加宿主下的零散节点。隐藏构建时不会再把另一个驻留区域扫一遍。
- **结果**（无头环境，六条换区方向）：单批作业最长从 17–46ms 降到 13–15ms。仅有一次冷缓存时的洞穴岩体计算是 42ms。现在最慢的是行囊面板、设置页各步和构筑面板，每个约 10–15ms。
- **顺序**：界面作业的最后一步 `_complete_hud` 负责开放输入、绑定旅途工作台，所以界面仍是全部建完才接收输入，设置页里的控件顺序也与直接调用时相同。
- **附带**：收尾作业计时的键名支持整数参数（地图子系统按“方法:序号”记），功能桌按序号分开记。
- **检查**：隐藏构建、换区、设置页构建、手柄对话框导航、界面文字顺序、输入设置、目标桌等 26 个套件本地通过；音量存档与房间混响契约、`test:ci`、`test:export`、`test:runner` 通过。
- **CI 修复**：剧情和状态类套件用的终点夹具（`world_passage_terminal_fixture.gd`）会激活通道后直接把玩家放到终点，跳过了隐藏构建赖以完成的那段路程；CI 的软件渲染较慢，等目的区建完超过了夹具的 15 秒时限（`world_integration` 偶发失败，阶段 4、5 合并后就存在）。夹具现在先取消隐藏构建、等加载器空闲，再走原来的终点加载。

## 2026-11-16：W00 阶段 6——走进管道口时，来时的房间留在画面里

以前一进管道口，源区就整个消失，只剩管道本身。现在源区只停用玩法，地形、场景和 NPC 保持可见。玩家走进管道时，仍能看到身后的房间，管道从房间延伸出去。

- **隐藏的只有**：HUD 和对话等界面图层、敌人、敌我双方的攻击特效（定格后看起来像卡住了）。
- **绘制顺序**：管道画在源区上面、玩家下面，房间的岩壁不会盖住管道入口那一段。
- **恢复**：回头、按 Esc 或死亡时，每个节点恢复原来的运行模式和可见状态。
- **回退路径保留**：终点的整区加载没有删除，路线清单过期、校验失败或构建出错时仍会用到。
- **验证**：`world_passage` 新增两组检查。一组在管道里：源区地形可见但已停用，敌人全部隐藏，管道排在源区和玩家之间。另一组在回头后：每个敌人的可见状态与进管道前完全一致，房间恢复运行。通道网络、路线清单集成、预检预算三个套件通过。
- **还要人看**：管道口的实际观感需要人工验收；CI 的通道像素检查会保存入口、中段、出口的截图。

## 2026-11-16：W00 阶段 5——五条实体通道都不再出现加载遮罩

接阶段 4 的钟管试点，其余四条通道（运书泵廊、旧军用运书廊、冠脊石道、根须影管）同样改为边走边建、终点交接。能力门仍在通道入口检查。

- **结果**（无头环境，`world_passage_network` 真实输入走完全程）：五条通道、来回十个方向都走了隐藏构建交接，加载遮罩 0 帧，终点等待 0 帧。最短的冠脊石道约 7670 像素。
- **验证**：`world_passage_network` 的“确实交接、遮罩 0 帧”检查从钟管扩大到全部五条。`world_route_manifest_integration` 里根须影管“回头后再次进入”的夹具改为先等被取消的构建收尾（新增检查：不超过 3 帧），随后测终点令牌的那段显式关闭隐藏构建。
- **本地回归**：通道网络、通道、预检预算、路线指引、路线行走、上下半路线清单行走、路线清单集成、世界集成通过。
- **仍使用整区加载的情况**：路线清单过期、目的区校验失败或构建出错时，终点退回整区加载；快速旅行、读档、复活和钟龛回程本来就不走通道。

## 2026-11-15：W00 阶段 4——排水钟管走到终点直接交接，不再出现加载遮罩

接阶段 3 的隐藏构建。现在走排水钟管（苔钟庭 ↔ 铸雨渠）时，目的区在玩家走管道的同时建好，走到终点直接交接，全程不出现加载遮罩。其余四条通道暂时保持原样（阶段 5 推广）。

- **通道**：
  - 进管道时开始隐藏构建。
  - 走到终点：目的区已建好就交接；还没建好就在终点等，并记录等待帧数；构建失败就退回原来的整区加载。
  - 交接时玩家位置和回程出生点都取终点坐标，存档语义与原来相同。
  - 中途回头、按 Esc 或死亡都会取消构建；回程存档等取消收尾后再写，避免收尾恢复的快照盖掉它。
  - 新增开关 `staging_enabled`，供测试终点回退路径的夹具关闭隐藏构建。
- **加载器**：交接时可以传入实际到达点；交接期间宿主停用，结束后恢复。
- **验证**：
  - `world_passage_network`：钟管来回两个方向都检查确实走了隐藏构建交接、加载遮罩 0 帧。实测终点等待也是 0 帧。
  - `world_passage`：那两次行走会在进管道后让路线清单过期，检查此时正确退回终点加载；“终点加载中途取消”的夹具显式关闭隐藏构建，继续覆盖回退路径。
- 测量来自无头环境；真实帧时间以真机为准。

## 2026-11-15：W00 阶段 3——隐藏着构建目的区，再一步交接

源区保持驻留时，在后台把目的区完整建好，然后让它接管。按方案，这是“走管道时不出现加载遮罩”的前提。这次只提供加载器的能力和验证，玩家实际走的通道还没接上（阶段 4）。

- **新增 `loader_staging.gd`**：隐藏构建、取消、交接三个入口。
  - **构建**：目的区用普通的准备、构建、收尾作业，建进第二个停用、隐藏的容器。每批作业开始前，把宿主上会随换区重置的 126 个字段切到目的区，让帧前切回源区。
  - **推迟到交接**：9 个会动玩家、声音或共享地图的作业，以及房间混响。另外 MetSys 地图桥在构建期间只记录调用、交接时回放；旅途工作台的入口在交接时才绑定。
  - **取消**：丢弃第二个容器并分帧释放，源区不需要恢复。
  - **交接**：分帧卸载源区，再在一步里换上目的区。
- **附带改动**：
  - `LEVEL_HOST.owns` 只认当前容器。正在隐藏构建的目的区不属于当前区域，卸载时也跳过它。
  - `DangerCaptions` 挂进区域容器。
  - `region_state.gd` 新增 `travel_fields()`。
- **新验证 `world_staged_build`（120 项，0 失败；六条换区方向）**：
  - 源区在每一帧都不变；取消后完全复原。
  - 目的区构建期间一直隐藏、停用。
  - 交接后的区域、界面和地图与普通换区逐项一致。
- **测量**（无头环境）：隐藏构建墙钟 7–18 秒；单批作业最长 17–46ms；交接一步 16–50ms；两区同时驻留时节点峰值约 1900–2550 个。
- **方案调整**：阶段 4 先改为走到终点时交接（构建已在管道里完成），存档语义不变；把卸载提前到中点留作后续优化。

## 2026-11-15：串行导入素材，规避CI冷导入堆损坏（T03 CI稳定性）

PR663的Godot integration regressions运行43710191132中，runtime(1)在资源导入97%、最后进度标签NotoSansSC.ttf附近，以SIGABRT／exit=-6退出，原始日志为“double free or corruption (fasttop)”，没有Godot脚本错误。该分片后续全部运行回归成功，另两分片、视觉、原生合同和三平台发布构建均成功；此前的LFS拉取问题已由35b6535e6修复，不重复归因于素材缺失。

在project.godot设置editor/import/use_multiple_threads=false，采用Godot4.6.1支持的串行资源导入路径，规避并发导入风险。这是针对引擎导入阶段的防护；现有日志没有符号化堆栈，不能断言具体字体或分配器调用就是根因。保留run_godot_import.py原有两遍导入、非零退出、ERROR／SCRIPT ERROR与超时拒绝，不新增重试、忽略失败或修改workflow。

依据：[4.6.1导入实现](https://github.com/godotengine/godot/blob/4.6.1-stable/editor/file_system/editor_file_system.cpp)、[ProjectSettings说明](https://github.com/godotengine/godot/blob/4.6.1-stable/doc/classes/ProjectSettings.xml)及[上游并发导入问题](https://github.com/godotengine/godot/issues/109374)。Windows Godot4.6.1以三张正式图集和两套实际字体作隔离冷、暖两遍导入，均通过；原生探针确认串行设置已生效。这是设置生效与代表性导入验证，不冒充原Linux崩溃复现；完整项目结果由本次CI确认。

集成workflow6项与LFS workflow5项、合同lint和台账格式通过。本地import工具的11项Unix进程夹具在Windows按既有条件跳过；合同工具16项中5项受Windows符号链接权限限制，未计为通过，LinuxCI继续执行完整检查。

5568c93e3的完整工程CI中，visual两遍串行导入于589秒成功，runtime(1)也通过导入；runtime(2)恰在600秒处被超时终止。依据本次实测，将集成workflow的runtime／visual两处导入预算从600调至900秒，与已有共享合同的900秒预算一致；保留每遍有限超时和严格退出／日志检查。其他运行回归及整项任务时限保持原值。

同轮Windows发布任务也明确在import.log阶段超时600秒，未到达导出／启动验收。发布工具新增独立的--import-timeout，默认900秒，原--timeout默认600秒仍控制导出和玩家验证；macOS导入预算原本即为900秒。新增回归验证默认及自定义导入预算不会传给导出，并拒绝无穷、非数或非正的两类超时参数。

## 2026-11-15：W00 阶段 2——区域状态模块，并修正后续做法

- **新增 `region_state.gd`**：列出属于“一个驻留区域”的 94 个宿主字段（区域节点 17、区域运行状态 38、界面 33、音频 6），提供取出、放回、清空、切换四个操作。字段分组清单从只供验证用的 `world_host_fields_checks.gd` 搬到这里，原文件删除。
- **换区重置**：区域那一组字段改由这个模块清空，其余字段照旧用反射重置，结果与原来完全一样。
- **验证**：`world_residency_inventory` 现在 741 项通过。新增检查：取出后清空，这组字段等于脚本默认值，8 个进度值不受影响；放回后每个字段恢复原样。
- **修正方案文档的后半部分**，依据是阶段 0、1 的实测：
  - 字段不搬进新对象，留在宿主上整体切换（引用约 7000 处，逐个改名改动面太大）。
  - 界面和音频跟着区域切换，在玩家走管道时提前建好，不改成会话级。
  - 目的区直接在本地坐标里隐藏着构建，不做整体原点平移。
  - 取消“邻区外壳”阶段。
  - 后续阶段改为：隐藏构建 → 管道内交接（钟管试点）→ 推广到其余四条 → 洞口连续与收尾 → 真机验收。
- **检查**：改动脚本 `--check-only` 通过；导出审计通过（新模块被加载器引用，随发行包导出）。

## 2026-11-15：W00 阶段 1c——区域节点挂进常驻容器

接 1a、1b。关卡宿主启动时创建一个常驻的 `Region` 容器（Node2D，位置为零），区域拥有的节点改挂在它下面。

- **改动**：
  - `main_level` 在 `_ready` 里创建容器，并用元数据标记它属于哪个宿主。
  - 关卡构建代码里 36 处 `level.add_child(...)` 改为 `LEVEL_HOST.region_parent(level).add_child(...)`，分布在地形、场景、道具、居民、守门者、音频、HUD、购图、结局门、可选挑战等脚本里。
  - 驻留代码释放平台和居民时，改为从节点的实际父节点上摘除。
  - 过通道的冻结改为逐个冻结容器里的节点。
- **没有挪的**：玩家、通道，以及宿主不是关卡的那些调用（对话框、地图绘制根、战斗视觉、敌人音效）保持原样。少数仍直接挂在宿主下的节点（如成就提示、MetSys 桥）在卸载时照旧被释放。
- **过通道的冻结为什么不改成冻容器**：容器常驻。到达成功后旧代码只清空冻结记录、不恢复，因为以前被冻的节点会随卸载一起释放。如果冻的是容器，到达的新区域会一直停用且不可见。
- **绘制顺序变化**：容器排在玩家之前，同一层级的区域节点现在始终画在玩家下面。以前只有首次加载如此，换区之后相反。
- **验证侧**：监听“宿主有新子节点”的两处（界面文字顺序验证、钟龛出口探针）同时监听容器。
- **新增检查**：`world_passage` 在到达后检查容器仍然可见、未停用，目的区节点都在容器里，且除按距离挂起的敌人外没有节点停用；`world_residency_inventory` 检查每区节点都在容器里、直接挂在宿主下的零散节点不超过 8 个。
- **检查**：改动脚本 `--check-only` 通过；16 个重点套件（换区、通道、驻留、流式、地图、界面顺序、战斗连续性等）本地通过；`test:ci`、`test:export`、`test:campaign`、`test:runner` 和房间混响契约通过。全量回归以本次 CI 为准。

## 2026-11-15：W00 阶段 1b——验证与工具改走 level_host（行为不变）

接 1a。验证、回放和工具脚本里原先直接在关卡宿主上按名字取节点、遍历子节点，或用父节点判断归属；这次全部改走 `level_host.gd`，为 1c 把区域节点挪进 `RegionRoot` 做准备。

- **范围**：123 个文件，308 处，由脚本一次改写。
- **改写方式**：
  - `get_node_or_null`、`get_node` 改为 `LEVEL_HOST.find`；`has_node` 改为 `LEVEL_HOST.find(...) != null`。
  - `get_children`、`get_child_count`、`get_child` 改为 `LEVEL_HOST.children`。
  - `x.get_parent() == 宿主` 改为 `LEVEL_HOST.owns`。
- **为什么不改变行为**：这些辅助函数对不是关卡宿主的对象（对话框、提示框之类）会退回原来的写法；容器也还是空的。
- **契约**：会把验证脚本复制到临时工程的三个契约（成就、危险提示 r08、视觉归属）的复制清单补上了 `level_host.gd`。
- **检查**：
  - 改写过的脚本全部 `--check-only` 通过。去掉了 4 个子类里与父类重复的常量。
  - 上面三个契约分别通过 49、7、27 项。
  - `test:ci`、`test:runner`、`test:campaign`、`test:export` 通过。
  - 受影响的 77 个 Godot 套件以本次 CI 为准。

## 2026-11-15：一次补完剩余38段，首轮怪物重绘清单全部完成（V02 素材重绘）

相位审查者1段、棘花微光5段、雨香炉微光4段、回响契约书记4段、同位素辉光6段、黑曜铃轮2段、坠铃虫4段、延迟之影5段、回响朝圣指挥官7段，共38段、425张原画一次交付。13段完整重画24帧，其余25段覆盖清单标记和相邻帧，保留原画布、帧数、帧率、循环和战斗时钟。所有新姿势由内置image_gen绘制；源图只使用整张统一比例和支点裁切打包，无逐帧变换、复制姿势或程序补画。

首轮局部替换仍跳变的12段改为完整重绘，使用冻结关键姿态约束连续动作。延迟之影收招再次依据实际attack23／walk0补画首尾；整体注册共同验证保留邻帧和实际阶段切换。63处清单标记的原大小异常修复，38段内部连续性及222处变化端点的生产衔接全部通过。拒收整图仅提交缩略图、指纹和实际提示词收据；混合源图逐片段登记选中格。正式源图和较大图集走Git LFS，既有合同仅按需要拉取。

原始透明源图、实际提示词、输入参考配方和指纹在art_requests/creature_redraw_v1/；前后逐帧图、半速动画、修复、边界与完成证明在artifacts/creature_redraw_batch37/。1367张保留帧的像素和位置一致，32份冻结参考配方精确重建；完整片段最大邻帧变化0.4985，变化端点的最大衔接变化0.485511。Godot4.6.1定向无头回放6863项通过，9角色、896张旧姿势扩展为1792帧，零引擎错误；输入指纹和范围写入native.json，完整项目和真实GL仍由CI验收。

全量生产边界守卫617项通过。棘花普通蓄力、回响书记普通蓄力、回响指挥官普通及旗帜蓄力的frame0与进入循环保持原像素和位置，旧入口数值单列于unchanged_entries.json；不将其计为本批修复。新增受限的“保留入口、核对变化边界”模式，先验证partial原画记录、frame0与冻结基线完全一致、出口或目标入口确有重绘，才能避免扩展到未改动的旧入口；完整重画和改动入口继续检查所有循环打断。16项边界单测覆盖伪造保留入口、完整重绘绕过和误跳过出口等反例。

累计完成261/261段、3626张原画，待处理片段为0；224张步态返工另计。7段历史强调色复看、45个角色的转身／急停及NPC其他交互等维持各自后续范围。同步更新V02状态、绘制说明及美术缺口报告，不修改生成台账总表。

## 2026-11-15：W00 阶段 1a——取关卡宿主改走统一入口（行为不变）

阶段 1 要把区域节点挪进 `RegionRoot` 容器。挪之前，先把默认“父节点就是关卡宿主”的代码全部改走新脚本 `level_host.gd`。容器暂时为空，所以这一步不改变任何行为。

- **三类写法，37 个生产脚本**：
  - **把父节点当关卡调用**：敌人、敌人攻击、守门者风格、装饰动作、场景旧物、纹章训练靶。原先写成 `get_parent().has_method(...)`，节点挪走后会悄悄跳过碰撞和岩体检测而不报错，改为 `LEVEL_HOST.of(node)`。
  - **用父节点判断归属**：拾取物、隐藏线索、居民、购图、危险提示、结局门、到达时的敌人检查，改为 `LEVEL_HOST.owns(level, node)`。
  - **在宿主上找区域节点或遍历子节点**：购图、死亡回收、结局书桌、遭遇、浮层、居民、旅行、可选挑战、钟龛网络、驻留、杠杆、交互、卸载、运行探针，改为 `LEVEL_HOST.find` 和 `LEVEL_HOST.children`。
- `main_level` 新增 `region_root`（会话字段，换区时不重置）、`world_node()` 和 `world_children()`，留给 1b 迁移验证代码时使用。
- 方案文档把阶段 1 拆成 1a、1b、1c，并写明实际改动面。
- **检查**：所有改动脚本及其子类 `--check-only` 通过；复制脚本的三个契约（装饰动作、图钉迁移、危险提示）通过；20 个受影响的 Godot 套件结果见 PR。

## 2026-11-15：W00 阶段 0——宿主字段与驻留规模盘点

按 [`docs/W00_SEAMLESS_RESIDENCY_PLAN.md`](../../W00_SEAMLESS_RESIDENCY_PLAN.md) 的阶段 0 执行，不改游戏行为。

- **分组清单**：`godot/scripts/world_host_fields_checks.gd` 列出每次换区都会重置的 126 个宿主变量，分为七组：区域节点 17、区域运行状态 38、界面 33、音频 6、进度 14、静态数据 3、换区控制 15。
- **新验证** `world_residency_inventory`（651 项）：
  - 清单必须与宿主变量完全一致，宿主增减变量时失败。
  - 换区后，树根和玩家下面都没有多出节点。
  - 敌人和守门者都挂在区域拥有的节点下。
  - 界面每次换区都会被重建；8 个进度值换区前后不变。
- **规模**（无头环境）：
  - 每区有 837–1214 个区域节点、125–203 个碰撞形状，贴图约 47–48 MB。
  - 通道口 2560×1800 窗口内的碰撞形状有 10–102 个，占本区的 8%–65%。
- **对方案的修正**：
  - 界面、音频、进度三组（53 个字段）应提升为会话级，不搬进 `RegionState`。
  - 外壳不能用固定窗口，要按开口所在房间来取，并对每个出口设上限。
- 同步修正方案和上一条台账里的字段数：原先写的 144 是用文本匹配数出来的；实际是 148 个脚本变量，其中会重置的是 126 个。

## 2026-11-15：阀门爬虫、棘卫与静默号手九段动作补绘（V02 素材重绘）

完成阀门爬虫普通攻击／蓄力及排气蓄力、棘卫普通与荆棘环蓄力、回响棘卫蓄力及双击、静默号手普通攻击及号声收招，共9段、38张局部原画。四张原始透明PNG均由内置image_gen依据冻结姿态绘制，原图、实际提示词、参考配方与指纹保存在art_requests/creature_redraw_v1/；每张图只使用统一比例和支点裁切打包，无程序补画或逐帧移动／缩放。

12处原大小异常全部低于8%门槛，38张新画的最大校正偏差5.6%。完整片段最大邻帧变化0.4481，主体面积中位比0.986–1.013；716张保留帧像素和位置一致，原帧数、帧率、循环及画布一致。变化的端点为阀门爬虫attack23与静默号手bugle_pulse_recover23，实际接回收招、待机和走路的3对生产衔接最大变化0.429769，已纳入既有生产边界审计。

Godot4.6.1隔离项目使用字节一致的生产脚本、四个完整角色目录和所需依赖运行既有character_motion_v8专项：2897项通过，4角色、377张旧姿势扩展为754帧，零引擎错误。它验证生产载入、画布与战斗时钟；完整项目和真实GL验收由CI执行。逐帧前后图、半速动画、修复与边界证明见artifacts/creature_redraw_batch36/。

本地重绘守卫34项、衔接单测10项、校正表单测3项、158段292处大小修复、395对生产衔接、46角色校正表新鲜度、10892帧比例、运行素材依赖、合同lint与台账格式通过。合同工具16项自测有5项受Windows符号链接权限限制，未计为通过，Linux结果以CI为准。

累计完成223/261段、3201张原画，剩38段、9个角色；步态返工224张另计。同步更新绘制说明、V02状态与美术缺口清单；转身／急停、其他NPC交互及场景层次仍按原清单继续补充。

## 2026-11-15：W00 共享洞口与邻区驻留的分阶段方案

只写方案，不改代码。见 [`docs/W00_SEAMLESS_RESIDENCY_PLAN.md`](../../W00_SEAMLESS_RESIDENCY_PLAN.md)。

- **现状**：宿主本身代表“当前区”，148 个脚本变量里除 22 个会话字段外，其余 126 个每次换区都会重置。区域节点直接挂在宿主下，使用本地坐标。过通道时冻结源区，走到终点再整区加载。
- **建议的做法**：
  - 当前区保持在本地原点，邻区按原点差平移后放置，越过交接线时整体平移一次原点。
  - 区域变量逐组搬进 `RegionState`。
  - 邻区只驻留开口附近的只读外壳（碰撞、平台、画面）。
  - 目的区在玩家走管道时构建进一个停用的第二容器，到管道中点再交接。
- **八个阶段**：盘点与量尺 → 区域容器 → 区域状态对象 → 邻区外壳 → 边走边构建 → 交接与原点平移（在排水钟管试点）→ 推广到其余四条通道 → 收尾与 Windows 真机长跑。每阶段一个 PR；前五个阶段都保留整区加载作为回退。
- 状态行同时补记了 #670（敌人生成按区缓存平台）。

## 2026-11-15：删去 148 个只在内部使用的转发方法（T03 代码整理）

拆分时，七个大脚本为每个搬走的方法保留了一行转发，共 935 个（按 main 上当时的状态统计）。这次删掉其中 148 个，调用处改为直接调用新脚本：在原脚本里写成 `新脚本.方法(self, …)`，在被转发到的新脚本里写成 `方法(参数, …)`。

| 原脚本 | 行数 |
|---|---|
| `main_level.gd` | 2509 → 2372 |
| `enemy_actor.gd` | 1213 → 1071 |
| `player_controller.gd` | 1268 → 1204 |
| `pilgrimage_interface.gd` | 997 → 939 |
| `audio_director.gd` | 965 → 922 |
| `build_system.gd` | 706 → 691 |
| `world_region_loader.gd` | 339 → 326 |

新工具 `tools/inline_forwarders.py` 只删同时满足以下条件的转发方法；其余的照旧保留：
- 不是公开方法（以下划线开头），也没有被任何验证子类重写。
- 项目里其他任何文件都没有提到这个名字（验证、工具、场景、数据）。
- 每一处使用都是直接调用：不以字符串形式出现（`callv`、`has_method`），不当作 Callable 引用，也不在别的实例上调用（如 `candidate._x()`）。
- 所有调用都在原脚本，或者就在它转发去的那个新脚本里，所以不会新增 preload，也就不会形成 preload 循环。
- 新脚本的函数签名保留了调用方依赖的默认值；新脚本里没有和目标函数同名的局部变量。

检查：所有改动脚本 `godot --check-only` 无错误；删掉的名字在全项目没有残留引用；`npm run test:ci`、`test:runner`、`test:campaign`、`test:export` 通过；复制脚本的 8 个契约通过。

## 2026-11-15：macOS 候选包改为正式门禁；CI 的 GitHub action 升到 Node 24 版本（T05）

- 发布候选工作流在每次合并进 main 后都会重建 Windows、Linux、macOS 三个候选包。合并 #665 后的那次三平台全部通过，并上传了三份候选包。
- macOS 任务最近 12 次完成的运行全部通过（另有 1 次被取消），去掉 `continue-on-error`，改为正式门禁。
- 所有工作流、复合 action 和契约里的官方 action 各自升到第一个默认运行 Node 24 的大版本，消除 Node 20 弃用警告：
  - `checkout` v4 → v5
  - `upload-artifact` v4 → v6
  - `setup-python` v5 → v6
  - `download-artifact` v4 → v7（这里按名称下载，不受 v5 的按 ID 路径变化影响）
  - `cache`／`cache/save`／`cache/restore` v4 → v5
- 这些版本都要求 runner 不低于 2.327.1；本仓库只用 GitHub 托管的 runner。本地契约模拟器只认 action 的名字，不看版本号。

## 2026-11-15：敌人落点查询共用平台缓存，ch01/ch02 生成敌人的尖峰降到约 15ms（T03）

逐项计时换区构建作业后发现，最重的尖峰是生成敌人（`_enemy`）：ch01 52.5ms、ch02 81.9ms，其他四区约 10–16ms。新建敌人本身不慢，慢在找落点。

ch01、ch02 分别有 145、174 块平台，而一个敌人的落点要扫全部平台十来遍：找出生点、每个候选位置检查有没有空位（最多 8 个候选）、找脚下平台、算巡逻范围。每遍都要重新读平台字典，并经由关卡把矩形重新解析一次。

- `enemy_placement.gd` 新增 `platform_entries`：每份平台列表只解析一次，存成编号、矩形、能否站敌人、是否已被地形取代四项，挂在关卡上。平台列表换成另一份，或者长度变了（验证会往里追加挡板），就重建。
- 找出生点、备用落点、空位检查、巡逻范围、脚下平台、行走障碍这六处遍历都改读缓存，遍历顺序和取舍规则不变。验证子类重写的空位检查和找落点函数仍经由关卡调用。
- 同机两次测量：生成敌人的最大单次作业 ch01 52.5 → 15.8／14.3ms；ch02 已不是本区最重的作业（81.9ms → 全区最重作业 23.4／15.7ms）。本机测量有波动。
- 出生点搜索的对照验证（以优化前冻结的原算法为准，含 e04 用例）1406 项全部一致；`world_async_loading`、`chapter_route_regression`、`world_enemy_residency`、`all_chapters_demo`、`enemy_tactical_roles`、`pilgrimage_merge_regression` 通过。

## 2026-11-15：本机 ch03 换区回滚查清，套件运行前提醒未导入的素材（T03）

本机 `world_async_loading`、`room_ambience_world`、`interaction_reach` 三项一直在进盐白书库时回滚（“已返回来路”），CI 上却通过。逐个打点后查到原因：角色贴图预热报 `Texture resource does not exist: …/wax_lancer/motion_redraw_01.png`。文件其实在，只是本机从没导入过（缺 `.png.import`），所以运行时读不到，整次换区因此回滚。CI 每次都会先导入，不受影响。重新运行 `tools/run_godot_import.py` 后，三项在本机全部通过。

- `run_godot_regressions.py` 开跑前扫描 `godot/` 下从未导入的图片、音频和字体，发现就打印警告，并提示先运行导入脚本。跳过带 `.gdignore` 的目录和隐藏目录。只警告、不中止。
- `test_regression_runner.py` 增加对应单元测试。

## 2026-11-15：全章节验证脚本拆分（T03 代码整理）

`all_chapters_demo_validation.gd` 1013 → 448 行。章节差异、视觉与首领清单检查搬到 `chapter_uniqueness_checks.gd`，房间、落点、地面、出口与多层布局检查搬到 `chapter_route_checks.gd`。原脚本保留同名转发方法和每章主流程 `_validate_chapter`。

拆分前后各跑一次 `all_chapters_demo`：2190 条检查结果逐行相同，无失败。

`world_second_order_playback.gd`（969 行）不拆：`verify_second_order_crown.py` 会冻结它的源码快照，用来核对既有证据。

## 2026-11-15：六个 Python 生成工具和两个箱庭地图脚本按职责拆成模块（T03 代码整理）

素材与地图生成工具里最大的六个拆成主流程加若干模块。函数原样搬走，原文件用 `from 模块 import (…)` 显式导回，所以命名空间和导入它们的脚本都不变。

| 工具 | 行数 | 新模块 |
|---|---|---|
| `build_small_enemy_runtime_assets.py` | 2182 → 533 | `small_enemy_frames`、`small_enemy_poses`、`small_enemy_reviews` |
| `generate_music_pack.py` | 1800 → 317 | `music_dsp`、`music_region_tracks`、`music_story_tracks` |
| `generate_ambience_pack.py` | 1597 → 365 | `ambience_dsp`、`ambience_beds`、`ambience_cues` |
| `build_silksong_scale_map_blueprints.py` | 1355 → 601 | `blueprint_rendering`、`blueprint_data` |
| `generate_sfx_pack.py` | 1088 → 279 | `sfx_dsp`、`sfx_recipes` |
| `blueprint_to_godot_runtime.py` | 1006 → 311 | `blueprint_runtime_parts` |

- 新工具 `tools/split_python_module.py`：给定函数名，把它们连同依赖到的顶层函数、类、常量和所用的导入一起搬走；读 `globals()`、用 `global` 的定义或被保留名依赖的定义会直接报错。
- 核对：分别加载拆分前后的模块，逐个比较原模块里的每个名字。454 个函数的字节码或语法树一致，常量值一致：`PACK` 里的函数引用按名字比较；`CHAPTERS` 里由 `__file__` 推出的路径按所在目录比较。
- 箱庭地图脚本：`handcraft_ch01_boxgarden.mjs` 1130 → 692 行，`handcraft_ch02_boxgarden.mjs` 1072 → 875 行。两章相同的路线节奏／尺寸记号函数合并为 `boxgarden_uniqueness.mjs`；第一章的房间表、NPC 剧情与低语，以及第二章的房间表，各自成数据模块。拆分前后各跑一次 `--write`，两章生成的地图 JSON 和日志逐字节相同。`npm run check` 同时检查新模块；铸匠、水车两个路线契约把新模块列入源文件清单。

## 2026-11-15：七个运行时脚本继续拆分，区域加载协程也搬出（T03 代码整理，拆分第八步）

接第七步，再拆出 17 个脚本，行为不变。原脚本保留同名一行转发方法。

| 原脚本 | 第七步后 → 现在（行） | 新脚本 |
|---|---|---|
| `world_region_loader.gd` | 1845 → 339 | `loader_startup`、`loader_startup_support`、`loader_region_state`、`loader_budgeted_prepare`、`loader_transitions` |
| `build_system.gd` | 1214 → 706 | `build_loadouts`、`build_transactions`、`build_persistence` |
| `pilgrimage_interface.gd` | 1625 → 997 | `interface_hud`、`interface_bag`、`interface_theme` |
| `audio_director.gd` | 1188 → 965 | `audio_game_state` |
| `enemy_actor.gd` | 1602 → 1213 | `enemy_lifecycle`、`enemy_commands` |
| `player_controller.gd` | 1548 → 1268 | `player_damage`、`player_input_buffer` |
| `main_level.gd` | 2519 → 2509 | `level_travel_async` |

- **协程也能搬了**：区域加载的协程（启动、预检、按帧预算准备、换区、关闭）搬到静态函数里，转发方法用 `await` 等它结束，调用方等待与否的行为都不变。仍然留下的只有调用 `super` 的方法。
- 新脚本里的函数签名去掉默认值：转发方法总会传齐所有实参，而默认值可能引用成员（如 `global_position`、`IVORY`），静态函数里取不到。
- 拆分工具新增 `--param-type`（`build_system`、`world_region_loader` 继承 RefCounted）和 `--coroutines`；参数名与局部变量重名时直接报错；`for x: T in` 的循环变量也算局部变量；Control 自带的属性和方法补进已知列表。
- 把脚本复制进临时工程的四个构筑契约（旅途对照、材料兑换上限、R07、补给预算）补上新的构筑脚本。

## 2026-11-14：水轮骑士与跪姿弩手九段局部动作重绘（V02 素材重绘）

完成水轮骑士普通蓄力／收招、回响水轮骑士普通攻击／收招及水轮波／精英收招、跪姿弩手普通蓄力／收招及低姿蓄力，共9段、33张选中原画。内置image_gen沿用冻结姿态、原角色配色和装备绘制，选中原始透明PNG、实际提示词、参考配方及指纹保存在art_requests/creature_redraw_v1/。每张源图共享整图比例和支点，无程序补画、复制姿势或逐帧移动／缩放。

11处原大小异常全部低于8%门槛，最大剩余校正偏差6.0%；完整片段最大邻帧变化0.4690，主体面积中位比0.979–1.024。699张保留帧像素和位置相同，原帧数、时钟与画布一致。唯一变化的动作端点为水轮骑士windup23，实际接回attack0及任意待机／移动入口25对均通过，另两角色50对入口一起记录于boundaries.json，合计最大变化0.430328。

弩手首版低姿蓄力第18帧复测仍需1.091缩放，拒收该三帧片段；通过image_gen返工身体质量后为1.060。首图其他六张继续沿用，混合图接受／拒收格及修正参考链单独登记。前后逐帧图、半速动画、修复及边界证明见artifacts/creature_redraw_batch35/。

累计完成214/261段、3163张原画，剩47段、13个角色；另计步态返工224张。同步更新缺口报告与绘制说明。合同lint和台账格式、原画重建、修复与比例审计按本批实际检查结果记录；Windows合同工具自测受本地临时目录别名和符号链接权限限制，Linux结果以CI为准。

## 2026-11-14：main_level.gd 拆到 2519 行（T03 代码整理，拆分第七步）

接第六步，把 `main_level.gd` 余下的职责搬到 22 个新脚本，行为不变：5634 → 2519 行。拆分开始前它有 8632 行。

- 世界：`level_world_start`（开局与续玩、存档、首次旅途提示）、`level_world_travel`（指路、传送门、切区、区域补间与延迟调用、对话提交）、`level_region_pipeline`（区域准备与完成作业、发布、恢复构筑）、`level_region_build`（按配置搭区域、练习靶、历史物件、隐藏路线线索、生成玩家）、`level_journey_data`（新旅途与 JSON 读取）。
- 查询：`level_catalogue`（主题、物品、NPC、章节、近道、加物品和货币）、`level_rooms`（房间归属与到访）、`level_route_state`（拉杆近道、房间边界、开路）。
- 玩法：`level_boss`、`level_pickups`、`level_interaction`、`level_activation`、`level_dialogue`、`level_encounters`、`level_residents`、`level_ground`、`level_player_frame`、`level_build`、`level_save_slots`。
- 界面：`level_hud_build`、`level_hud`；验证读取的状态快照和调试捷径：`level_demo_state`。
- 留在原处：`_ready`、`_process`、`_physics_process`、`_exit_tree`、章节混响、协程 `_travel_world_async`、全部常量和成员变量，以及每个搬出方法的一行转发。
- 读源码的检查同步：`validate_generated_godot_runtime.py` 连同拆出脚本一起检查运行时约定；`test_player_guide_bindings.py` 从 `level_build.gd` 读构筑按键；`test_ui_type_scale.py` 的世界内字号豁免移到 `level_region_build.gd`。
- 拆分工具：只有声明位置（`var x: T`、`->`、`as`、`is`）的常量才当作类型复制，`if 条件:level.常量` 这种紧凑写法不再误判。

## 2026-11-14：五个大脚本按职责拆分（T03 代码整理，拆分第六步）

把剩下最大的五个运行时脚本按职责拆到 28 个新脚本里，行为不变。原脚本保留同名的一行转发方法，调用方、信号连接和验证子类都不用改。

| 原脚本 | 拆分前 → 后（行） | 新脚本 |
|---|---|---|
| `main_level.gd` | 6436 → 5634 | `level_audio`（音频总线、背景乐、低血心跳、音效）、`level_overlays`（背包页、设置页、关闭所有页面）、`level_scenery`（背景层、平台外观）、`level_props`（收集物、拉杆、首领门、出口、存档点、NPC 的布置） |
| `enemy_actor.gd` | 3399 → 1602 | `enemy_boss_tactics`、`enemy_presentation`、`enemy_audio`、`enemy_effects`、`enemy_engagement`、`enemy_attack_choice`、`enemy_attack_phases` |
| `player_controller.gd` | 2756 → 1548 | `player_seals`、`player_audio`、`player_effects`、`player_traversal`、`player_attack`、`player_animation`、`player_abilities`、`player_sprites` |
| `pilgrimage_interface.gd` | 3269 → 1625 | `interface_settings`、`interface_build_panel`、`interface_build_refresh`、`interface_journal`、`interface_dialogue` |
| `audio_director.gd` | 1730 → 1188 | `audio_music`、`audio_ambience`、`audio_user_mix`、`audio_npc_voices` |

- 留在原处的：章节混响（混响契约直接从 `main_level.gd` 抽取这两个函数）、设置页按键表（间距检查按函数名豁免）、`_audio_save_feedback`（音量保存契约直接抽取）、所有静态函数、含 `await` 或 `super` 的方法。
- 会读源码文本的检查改为同时读取拆出的脚本：`chinese_story_validation`、`settings_remap_validation`、`audio_bus_topology_validation`、`audit_economy.py`、`test_player_guide_bindings.py`。
- 把脚本复制进临时工程的四个音频契约补上新的音频脚本；各契约的触发路径在原脚本旁补上它拆出的脚本。
- `tools/extract_level_methods.py` 改为通用：可指定源文件（`--source`）和参数名（`--param`）；顶层常量不再被并进前一个函数；按源方法的返回类型补回显式类型；被用作类型的 preload 常量复制到新脚本；协程和调用 `super` 的方法自动留在原处。

## 2026-11-14：待美术与待新机制清单

整理代码已就绪、只差素材或只差一个尚不存在的机制的事项，见 [报告](../../report/20261114_art_and_mechanism_backlog.md)：

- 美术：怪物重画剩 56 段／1344 帧（16 个角色）；7 段已合并片段强调色丢失待复看；45 个角色的转身／急停片段；NPC 其余交互动作（动作清单未定）；伏击／报警／支援专属动作帧；7 枚手绘能力门牌；岩体对称团与普通房间景深层次；其余房间的专属环境声。
- 新机制：断弦温室花粉风（声音已备好）；按生产／居住用途重排房间（W02）。

核对时发现 S02 状态行“钟道启程／到站仍等机制”已过时：钟道出发、到站与行进音都已接线，状态行已更正。

## 2026-11-14：界面英文词条第二批（U06）

英文词条从 43 条增至 136 条，覆盖设置页、地图页、旅记、存档台、行程、补给、制作、对比、陪练、心愿板、难度与首领连战等界面的固定按钮和窗口标题。

- 只收独立显示、不含数字或拼接的固定文字；带数字或名称拼出来的文字、提示条、旅记与剧情正文仍是中文。
- 翻译审计现在也读取 `godot/journey/` 下的脚本（旅途工作台的按钮写在那里）。
- 在真实画面里切到英文，逐个测量设置页与地图页按钮的译文宽度：地图页「复位」译成 Reset View 会撑出按钮，已改为 Reset；其余都在按钮内。

未验证：其他窗口（旅记、存档台、行程等）在英文下的排版没有逐个截图，英文措辞需要人工审读。

## 2026-11-14：结局门与敌人落点代码搬出 main_level.gd，并修正拆分后的方法重写（T03 代码整理）

大文件拆分第五步。

- 结局门 6 个函数（布置、尚缺条件、选择结局、结局后余波）搬到 `ending_gates.gd`；敌人落点 7 个函数（平台上的安全位置、受阻时的备用位置、巡逻范围）搬到 `enemy_placement.gd`。`main_level.gd` 6817 → 6437 行，五步累计从 8632 行减 25%。
- **修正前几步的一个缺陷**：搬出去的函数互相调用时直接调用新脚本里的静态函数，绕过了关卡上的同名方法。正式游戏没有关卡子类，不受影响；但有验证脚本继承关卡并重写了其中几个方法（出生点搜索、心愿板刷新、挑战清场），它们的重写因此失效。本地 `pilgrimage_merge_regression` 当场失败。现在五个新脚本内部的相互调用都改回经由关卡调用，子类重写重新生效；搬移工具也改成默认这样生成。
- 因经由关卡调用而失去自动类型推断的声明，按关卡方法的返回类型补回显式类型。

验证见 PR。`interaction_reach` 本机在拆分开始之前的提交上就失败（盐白书库切区回滚），与本次无关。

## 2026-11-14：成就列表的游戏内入口（T05）

此前成就列表只能在启动标题卡里查看。

- 设置页「按键重映射」标题右侧、「难度」左边新增「成就」按钮，打开与标题卡相同的列表（已达成 ● ／未达成 ○ 置灰），随设置页关闭。
- 列表由 `achievements.gd` 的同一个函数填充，两处显示不会走样。
- 手柄十字键在这一行按 成就 → 难度 → 显示 → 恢复默认按键 串联。
- 英文词条补上「成就 → Achievements」。

验证：`achievements_validation` 新增 5 项设置页检查（共 49 项）；`title_card`、`boss_rush` 合同与 `dialog_dpad_focus`、`difficulty_tiers` 等设置页套件通过。

## 2026-11-14：可选挑战代码搬出 main_level.gd（T03 代码整理）

大文件拆分第四步。19 个函数从 `main_level.gd` 搬到 `optional_challenges.gd`：挑战龛与狩猎踪迹的生成和触发、开战与封场、离房中止、清场判定、首清奖励。`main_level.gd` 7157 → 6817 行，四步累计从 8632 行减 21%。

- 行为不变：函数体原样搬移，经由传入的 `level` 访问关卡成员；奖励写入仍走关卡原有的进度与存档流程。
- `main_level.gd` 保留 15 个仍被别处调用的同名转发方法，4 个只在这组内部使用的不再保留。精英首胜奖励留在原处：经济审计按文件内容核对它的数额。
- 10 处失去自动类型推断的声明补回了显式类型。搬移脚本原先漏认 `var x:=`（冒号前后无空格）的写法，已修正。

验证见 PR。

## 2026-11-14：心愿与对话取词代码搬出 main_level.gd（T03 代码整理）

大文件拆分第三步。15 个函数从 `main_level.gd` 搬到 `wish_topics.gd`：心愿板（条目、建页、刷新、领奖）、向 NPC 询问或交付心愿（可否交付、对话候选、交付计划、报价、执行）、以及 NPC 当前该说哪几句的判定。`main_level.gd` 7408 → 7157 行，三步累计从 8632 行减 17%。

- 行为不变：函数体原样搬移，经由传入的 `level` 访问关卡成员；交付心愿时的存档写入仍走关卡原有的检查点流程。
- `main_level.gd` 保留 12 个仍被别处调用的同名转发方法，3 个只在这组内部互相调用的不再保留。
- 因经由 `level` 访问而失去自动类型推断的 12 处声明，按原函数签名补回了显式类型。

验证见 PR。

## 2026-11-14：复用 CI 素材对象缓存（CI LFS 流量）

免费LFS下载额度耗尽后，检查发现集成测试的3个运行分片及1个视觉任务直接拉取相同素材；合同缓存只在主线保存，失败或重跑PR容易重复下载。新增共用的选定路径恢复步骤，接入集成、合同、设置窗、材料转换及生命周期检查。缓存键按当前选定LFS对象的完整SHA256集合生成，忽略文件名、顺序及工作区已展开标记；兼容恢复既有lfs-v1缓存。每次仍按当前提交执行严格素材恢复，在成功恢复后立即保存对象，使后续原生测试失败不会丢掉下载结果。缓存只含.git/lfs/objects，PR缓存保留平台自身的merge-ref隔离。

设置窗及材料转换的纯静态任务取消全量LFS下载；原生任务明确只取godot/**并先恢复缓存。没有新增workflow、跳过原生检查或改弱失败门槛。新增真实小型Git LFS仓库的离线测试：远端不可达时缓存对象仍能展开为完整字节，展开前后缓存键相同；另覆盖对象变更、重复对象、文件重命名、选择路径与工作流恢复顺序。首次缺失对象仍需正常下载，此改动不会重置账号额度或改变付款预算。

本地缓存行为、工作流保护、原集成工作流及有界下载测试通过；合同lint通过。合同单元测试16项中11项通过，5项受Windows创建符号链接权限限制（WinError 1314），保留原始失败记录并交由Linux CI复核。

首轮Linux CI hygiene、视觉及生命周期检查通过；两个稀疏检出任务卡在git-lfs遍历并触发原15分钟任务超时。后续改为先按路径选择索引，再检查所选文件的属性及指针；两个任务改为普通Git指针检出，LFS仍仅取godot/**，避免git-lfs恢复阶段按需下载范围外的Git对象。真实运行素材4689个对象的索引算法与原算法得到完全相同缓存键；离线用例补充缺失的范围外Git blob及被LFS属性覆盖的历史普通Git文件，确认不会读取范围外对象，也不会误认历史文件为指针。没有增加任务超时或减少测试。

## 2026-11-14：地图页代码搬出 main_level.gd（T03 代码整理）

大文件拆分第二步。地图页的 15 个函数（建页、重画房间与路线、图钉、通路标记、开合）从 `main_level.gd` 搬到 `map_overlay.gd`，`main_level.gd` 7800 → 7408 行。

- 行为不变：函数体原样搬移，只把对关卡成员的访问改成经由传入的 `level`。
- `main_level.gd` 里保留 6 个仍被别处调用的同名转发方法（建页、重画、开合、坐标换算、图钉、按 id 取房间），其他代码和验证脚本按原名调用不受影响；另外 9 个只在地图页内部互相调用的不再保留。
- 搬移由脚本机械完成并检查：函数体里每个标识符要么是局部变量、要么是关卡成员、要么是引擎内置，没有剩下无法归类的名字；因经由 `level` 访问而失去自动类型推断的 21 处声明，按原函数签名补回了显式类型。

验证见 PR。按同样做法可以继续搬心愿对话、可选挑战等函数组。

## 2026-11-14：相位审查者两段局部动作重绘（V02 素材重绘）

完成相位审查者普通攻击1–3帧、瞬移释放19–21帧，共2段、6张选中原画，覆盖标记帧及邻帧。两处原大小异常修复为校正1.000，完整片段最大邻帧变化0.4439，主体面积中位比0.984–1.000。186张保留帧的像素、位置、帧数、时钟和画布不变，所有动作入口和出口均属于保留帧，生产边界不变。

两段选中画面来自同一内置image_gen原始透明PNG，与全部13格参考共同确定整图缩放及注册。混合源图中7张蓄力候选不接受：循环入口最大变化0.594916，统一整图支点的最优结果0.547115仍超既有0.5门槛。单独补画入口的候选又与保留邻帧跳变0.6089；完整蓄力及雨香炉微光候选存在非透明背景，均未登记为完成。失败候选仅保存缩略图、实际提示词、参考指纹和收据，不提交原始草稿。原画像素由模型绘制，无程序补画或逐帧移动／缩放。

原始选中图、实际提示词、冻结参考与指纹保存在art_requests/creature_redraw_v1/；对照图、半速动画、修复及端点证明见artifacts/creature_redraw_batch34/。提交前复核原画重建、校正表、体量、合同与台账，原生检查以CI为准。累计完成205/261段、3130张原画，剩余56段；步态返工224张另计。相位审查者蓄力和雨香炉微光四段继续保持pending。

## 2026-11-14：main_level.gd 删除 832 行无引用代码（T03 代码整理）

`main_level.gd` 有 8632 行，是多个会话同时改动时最容易冲突的文件。拆分前先清点，发现其中 41 个函数和 6 张常量表在整个 `godot/` 与 `tools/` 里没有任何引用（包括按名字调用的字符串）。

- 删除内容主要是早期第三方素材主题的遗留：苔藓／工业／墓园／Kenney 四套平台与背景画法及其贴图表，还有只被它们用到的辅助函数，以及几个无人调用的调试函数。六个正式地区只用原创画法。
- 文件 8632 → 7800 行，纯删除，没有新增或改动任何一行。
- 新增 `tools/audit_unreferenced_code.py`：列出某个脚本里无人提及的函数与常量；判定以标识符是否出现为准（字符串里出现也算在用），引擎回调始终保留，删除后会连带复查。
- 同一工具查了 `enemy_actor.gd`、`pilgrimage_interface.gd`、`player_controller.gd`、`world_region_loader.gd`、`audio_director.gd`、`build_system.gd`，无引用代码都不超过 6 行，没有动。

验证：19 个套件通过（六章非世界模式、首领试炼、无陷阱、世界路线／流送／异步加载／存档恢复／远景／工房回访等），`test:campaign` 全部校验、导出审计与运行时素材依赖检查通过。把仍在使用的代码按职责拆到独立脚本是下一步，另行提交。

## 2026-11-14：管道投手与花粉琴师七段动作重绘（V02 素材重绘）

管道投手重绘普通攻击、普通收招和迫击收招共10张；花粉琴师重绘普通蓄力、攻击、收招及花粉斑点共19张。本批7段、29张，覆盖清单标记及邻帧，花粉斑点额外纳入原第18帧并连为连续7张，消除旧姿态夹在新邻帧之间的跳变。源图由内置image_gen生成，保留选中原始透明PNG、实际提示词、冻结参考和指纹；不合格候选仅留缩略图和收据，混合原图明确接受／拒收范围。

8个原大小异常修复，校正偏差最多6.6%；353张保留帧像素、位置及原帧数、时钟、画布一致。完整片段最大邻帧变化0.4877，主体面积中位比0.988–1.040（按真实像素判定在4%以内）。修复工具先将3.98%四舍五入成4.0%再比较导致的误拒收，增加3.99%／4.01%及含端点的边界回归，保留原4%门槛。

花粉琴师蓄力末三帧重新画出前倾降琴姿态，实际windup23→attack0按固定画布量测低于0.5；一张原图的六张选中帧共同上移3像素注册，内部与实际出口最大0.487667，无逐帧移动或缩放。新增该出口回归。其他动作首尾保留原像素和位置，原有walk6→windup0的0.508673边界未改变，明确保存在boundaries.json，不将它计为本批通过的新增边界。

对照图、半速动画、修复与边界指标见artifacts/creature_redraw_batch33/。提交前复核全部登记原画、校正表、比例、合同和台账；Windows合同工具运行测试受符号链接权限限制，Linux及原生播放以CI为准。累计完成203/261段、3124张原画，剩余58段；步态返工224张另计。

## 2026-11-14：蜡枪兵与锈潜者九段动作重绘（V02 素材重绘）

完成蜡枪兵普通蓄力／攻击／收招与举枪蓄力／释放／收招六段完整24帧，共144张；锈潜者普通蓄力、溅水蓄力和释放各重画3张标记帧及邻帧，共9张。本批合计9段、153张选中原画。刀尖越界、边缘残留与动作接缝不合格候选由内置image_gen补画，正式原始PNG、实际提示词、冻结参考和指纹保留，拒收图仅提交缩略图与收据。

完整动作最大邻帧变化0.4900以内（锈潜者0.4866）；蜡枪兵主体面积中位比0.997–1.001，锈潜者0.999–1.009。12个原标记大小异常全部修复，对应校正偏差最多4.3%。223张保留帧像素、位置及原帧数、时钟和画布一致。每张源图共同注册到原落脚支点；双端边界共同选择一处整图水平支点，没有逐帧移动、逐帧调大小或程序补画。

蜡枪兵加入54处固定画布生产边界，覆盖任意待机／行走帧进入两段蓄力、实际攻击／各自收招及收招回待机，最大未四舍五入值0.499973，严格低于既定0.5门槛。锈潜者全部动作首尾属于保留帧，原边界不变。全体367处衔接通过，逐帧前后图、半速动画与完整指标见artifacts/creature_redraw_batch32/。

新增源图按主线画风守卫复核，保留既有金褐、绯红与铜绿标记及清晰边缘；提交前复核全部原画重建、校正表、比例、合同和台账，原生与Linux检查以新CI为准。有效清单累计完成196/261段、3095张原画，剩余65段继续分批；既有步态返工224张另计。

## 2026-11-13：召唤书页画风重绘后移除临时豁免（V02 素材重绘）

第三十一批修复提交已重绘召唤书页普通蓄力，恢复干净纸边和既有绯红／褐色细节。删除此前仅供旧源图过渡的 `PENDING_STYLE_REDRAW` 登记与绕过分支，所有重新登记原图均执行完整画风门槛。

将“待重画原图必须被豁免”的自测替换为实际新原图回归：新源图指纹不同于旧图，按既有面积统一注册后，以未豁免的原画门槛检查边缘和强调色，再完整重建核验。保持原有七条历史强调色登记及其固定源图指纹。

新原画已通过完整画风、大小和54处动作衔接；本次复核32项原画工具测试、全部登记重建、313处衔接、合同lint和台账。完整原生与Linux检查由本次CI核验。

## 2026-11-13：音效清单把两条被取代的命中音标为退役（S02）

`player_attack_hit_light`／`player_attack_hit_heavy` 自 07-26 起被按敌人材质分级的命中音取代，但清单里仍标着“有素材未接线”，每次盘点都被当成待办；备注里“仍加载在敌人音效表里”也已不符合代码（运行时已无任何引用）。

- 清单校验新增 `retired` 状态：必须写退役原因、不得再带接线字段、运行时代码不得再引用该文件。
- 两条命中音改为 `retired`。清单里真正“有素材未接线”的只剩断弦温室第 2 拍（等花粉风机制）。

验证：`validate_audio_visual_manifest.py` 通过（wired 164、asset_ready 1、retired 2）。

## 2026-11-13：实验性 macOS 候选包（T05）

此前导出预设只有 Windows 与 Linux。

- 新增 macOS 导出预设，打包内容与 Linux 相同。架构为通用（Intel 与 Apple 芯片都原生运行）：官方模板只提供通用二进制。通用导出要求开启 ETC2/ASTC 贴图导入，这个项目设置只在构建用的临时副本里打开，不改仓库里的 `project.godot`，Windows／Linux 的导入不受影响。
- `tools/build_macos_candidate.py` 在 macOS 上导出应用、检查应用包结构，再只凭导出的压缩包启动两次（首次与续玩），确认写出旅途存档。
- 发布流程里新增一个允许失败的 `macos` 任务跑这个脚本；Windows／Linux 的候选包门禁没有改动。
- 应用只有引擎内置的临时签名，未公证：下载后首次打开会被系统拦下，需要玩家在“隐私与安全性”里放行。正式分发需要 Apple 开发者证书。

验证：`test_build_macos_candidate.py` 6 项（应用包结构判定、预设与 Linux 打包内容一致、架构与贴图格式匹配）与导出审计（3 个预设）在本机通过。**导出与启动本身没有在本机跑过**（本机不是 macOS，也没有导出模板），是否可用以这个 PR 的 `macos` 任务结果为准。Steam Deck 没有单独处理：它运行的就是 Linux 包。

## 2026-11-13：界面语言机制与首批英文词条（U06）

此前游戏没有任何翻译机制，文字全部写死为简体中文。

- 「显示」窗口新增「语言」：简体中文／English，按本机保存。
- 机制：译文目录 `godot/data/ui_translations.json` 以中文原文为键。选择英文时把目录装入引擎，凡文字与某条原文完全相同的控件自动显示译文；控件自身的文字不改，切回中文即卸下目录。
- 中文是默认，且不跟随操作系统语言：目前译文只覆盖一部分，必须由玩家主动选择。选中文时不安装任何目录，画面与原来完全一致。
- 首批 42 条：标题卡、设置页标题与按钮、显示窗口、行囊与构筑页的固定按钮。
- **没有覆盖**：带数字或名称拼出来的文字（如存档槽、滑块读数、按键提示）、提示条、旅记与全部剧情文本，这些在英文下仍是中文。
- `tools/audit_ui_translations.py`（已进 `test:campaign`）检查每条原文仍出现在脚本里、译文不为空、不含占位符、不超过 32 个字符。

验证：`display_settings_validation` 中 11 项语言检查（默认不装目录、选英文后匹配的控件变英文、组合文字不变、重启恢复、切回卸载）；真实 World 截图确认设置页的效果并据此缩短了一条压到邻近按钮的译文。英文措辞与英文下的整体排版需要人工审读。

## 2026-11-13：首领连战与计时（B03）

此前通关后没有额外内容，也没有计时。

- 标题卡新增「首领连战」，本机达成“六门皆启”成就（击败全部六位守门者）后出现。
- 六位守门者按地区顺序连打。每关复用已有的首领试炼模式：直接在该区守门者门前开始，使用该区固定配备，所以每次条件相同、成绩可比。
- 屏幕上方显示「第几关 / 总数 · 用时」。只在守门者站上场后计时，加载下一关和暂停不计；阵亡后本关重置，计时继续。
- 全部击败后显示总用时，快于本机最佳时记为新纪录；长按 Esc（或手柄 Back）1.2 秒可退出，不记成绩。结束后回到原旅途。
- 最佳纪录按本机保存，不进存档。

验证：`boss_rush_validation`（独立原生工程，28 项：六关都有守门者与落点、解锁条件、换关、三种不计时情形、纪录保留与替换、退出不记录）由 `.github/contracts/boss-rush.yml` 运行；真实 World 起步用两关真实守门者跑通“开战—击败—换关—结算—回到旅途”。连战中不沿用旅途里的构筑，难度与节奏是否合适需要人工试玩。

审查复核：原实现即使最佳纪录文件写入失败仍显示“新纪录”，返回值也把未持久化成绩视为最佳。新增写入失败的两项复现后，只有实际写入成功才标记新纪录；失败时显示未能保存并保留上一最佳。Godot4.6.1连战28项、标题卡与成就合同通过。

## 2026-11-13：成就十二项（T05）

此前没有成就。

- 十二项成就：首项／全部永久能力、首位／全部守门者、到访一半／全部房间、取得一半可拾取物、三种结局各一项与同一旅途集齐三种、完成度 100%。
- 判定直接读旅途存档数据，不往存档里加任何字段；本机曾达成过哪些另存一份小记录，开始新旅途后保留。
- 每次存档成功后判定，新达成的在屏幕右上用独立的短提示条显示 4 秒，不占用原有的提示行。
- 标题卡新增「成就」，列出全部十二项与是否达成；打开列表时世界仍保持暂停。
- 记录没存成功时不提示，下次存档再判定，避免“提示了却没记上”；记录损坏时保留原文件不覆盖。

验证：`achievements_validation`（独立原生工程，44 项）由 `.github/contracts/achievements.yml` 运行；`title_card_validation` 随按钮变化更新。目前只能在标题卡查看列表，游戏内尚无入口；成就名与条件是否合适需要人工审读。

## 2026-11-13：色觉辅助——红色弱／绿色弱校色滤镜（U06）

此前没有色觉辅助。「显示」窗口新增「色觉辅助」：关闭／红色弱／绿色弱。

- 开启后全屏校色（含界面）：把这类色觉分不开的红绿差异移到蓝色与亮度通道。
- 关闭时场景树里不存在滤镜节点，画面与开销和原来完全一样。
- 与其他显示选项一起按本机保存；此前的三字段记录照常读取，视为关闭。
- 没有做蓝色弱：按常用公式实测会降低而不是提高蓝黄区分度，没有可靠方案前不提供。

验证：`colour_assist_validation` 在真实渲染下截图比较（13 项：两档都把等亮度红绿色块在蓝色通道拉开 0.10 以上、关闭后画面逐像素还原），与 `display_settings_validation`（51 项）一起由 `.github/contracts/display-settings.yml` 在 xvfb 下运行。滤镜对实际色觉障碍玩家是否好用需要真人确认。

## 2026-11-13：召唤书页蓄力段登记为待重画，恢复重绘合同（V02 素材重绘）

第二十九批（#636）在画风门槛（#638）合并前 8 分钟先行合并，其中召唤书页普通蓄力段过不了门槛（半透明边是原片段的 3.03 倍，强调色只剩 50%）。结果 main 上的 `creature-redraw` 合同对所有触发它的 PR 都失败。

处理：把这一段按源图指纹登记为“待重画”，打包时照常报出问题但不拦截；换任何新源图都会重新受完整检查。重画后应删除这条登记。

没有退回原画：原来的蓄力首帧与已重画的待机／行走接不上（轮廓变化 0.59–0.68，超过 0.5 门槛），退回会让 24 处衔接检查失败。两种状态都需要重画这一段才能真正解决。

验证：`test_creature_redraw_art.py` 32 项、`creature_redraw_art.py --all --check` 43 个角色、`audit_creature_redraw_handoffs.py` 260 处衔接通过。

## 2026-11-13：铃根侍僧五段动作完整重绘（V02 素材重绘）

完成普通蓄力／攻击，以及根铃波蓄力／释放／收招，五段各完整重绘 24 帧，共 120 张选中原画。局部替换与保留邻帧无法平滑连接，改为完整片段；跨格钩肢、非透明背景及收招末态不合格候选由内置 image_gen 重画。普通攻击原图采用六列四行宽格，为完整钩肢保留空间；收招末段按既有待机屈膝姿态绘制。

原始选中 PNG、实际提示词、冻结参考及指纹保留，被拒原图仅提交缩略图与收据。每张源图共同缩放、共同注册，以既有地面支点290落脚；波动蓄力与收招按既有循环躯干支点校准整张图的水平位置，没有逐帧移动／缩放或程序补画。68 张保留帧像素及位置一致，原帧数、时钟、画布与节点参数保持一致。

完整动作最大邻帧变化 0.3502，主体面积中位比 0.998–1.002；4 个原大小异常全部修复，对应校正值为1.0。新增53对生产边界，覆盖全部待机／行走帧进入两段蓄力、实际释放与各自收招、根铃收招回待机和普通攻击回原收招；最大变化约0.4922，低于统一0.5阈值。逐帧对照、半速动画、指纹与修复报告见 artifacts/creature_redraw_batch31/。

提交前复核全部原画重建、校正表、比例、合同及台账，原生播放以新CI为准。有效清单累计完成187/261段、2942张原画，剩余74段继续分批；既有步态返工224张另计。

CI 画风复核：主线新增守卫检测到三段根铃波动作的原有金褐／叶脉强调色丢失（原画强调色占比约13.7–14.7%，第一版仅6.3–7.5%）。通过内置 image_gen 复绘色彩，原始参考与首轮过浓候选均以缩略图和收据保留，最终恢复克制的灰绿叶片与既有金褐细节。新版31项原画工具测试与画风守卫通过，三段强调色约19.2–20.5%，半透明边缘占比未放大；全部313处生产边界通过，本角色最大0.4907，四个标记大小异常保持校正1.0。仅更新选中原画、来源记录、重建图集与预览；完整CI以修复后的提交为准。

## 2026-11-13：旅途难度三档——从容／标准／严苛（U06）

此前没有面向玩家的难度选项。

设置页「显示」左侧新增「难度」按钮。生命是五格整数，按比例缩放伤害做不到，所以三档只改整格数与受击后的安全时间，不改敌人行为：

- 从容：两格及以上的重击少扣一格；受击后多 0.9 秒不再受伤（不延长硬直）。
- 标准：原本的设计，默认。
- 严苛：每次受击多扣一格。

难度按旅途记在存档旁，不改存档文件，也不随设置方案转移；每个存档槽各自独立，游玩中可随时更换。

同一行现在有难度／显示／恢复默认按键三个按钮，引擎自动选邻居会跳过中间的按钮，已显式串联左右邻居（`dialog_dpad_focus` 覆盖）。

验证：`difficulty_tiers`（真实 World 与正式玩家，23 项：三档下轻击／重击实际扣格、安全时间内第二击无效、记录按旅途保存、按钮不与其他控件重叠）由 `.github/contracts/difficulty-tiers.yml` 运行。各档的实际手感与数值是否合适需要人工试玩。

审查复核：已有空payload原先被当作从未设置而允许覆盖，新增两项失败复现后改为保持只读；无效记录仍按标准运行，玩家临时选择照常说明保存失败。合并显示设置修复，保留实际窗口初始状态与逐项应用，41项显示合同继续通过。难度的真实World回归扩展至23项，默认标准的玩家清理回归随本次CI核验。

## 2026-11-13：存档槽显示完成度与游玩时长（T02）

此前存档槽只显示到过几个地区和碎钱数，看不出旅途走了多远、玩了多久。

- 存档槽按钮改为「槽 1 · 42% · 3:25」（完成度 · 小时:分钟）；地区数与碎钱移到悬停说明。
- 完成度是四项比例的平均：永久能力 8 项、守门者 6 位、房间 160 间、可拾取物 104 处。只有全部找齐才显示 100%，差一处是 99%。
- 房间与拾取物清单由 `tools/build_completion_totals.py` 从六区数据和路线叠加层生成（`godot/data/completion_totals.json`）；`test:campaign` 检查它没有过期，改地图数据后需重跑。
- 游玩时长记在存档旁的独立小记录里，随存档成功时写入；不改存档文件本身，旧版本仍能逐字节读取。同槽开始新旅途时从零重计，标题卡暂停期间不计时。

验证：`journey_progress_validation`（独立原生工程，16 项）由 `.github/contracts/journey-progress.yml` 运行；真实 World 探测确认计时、随存档写入和槽位文字。恢复备份不会带回备份当时的时长（时长记录不随备份），这是已知取舍。

## 2026-11-13：启动标题卡——继续旅途／新旅途／退出（T05）

此前启动游戏直接进入世界，没有标题画面。

世界首个地区加载完成后，在画面上盖一层标题卡：继续旅途、新旅途、退出；首次启动没有旧旅途时只有开始旅途和退出。

- 标题卡显示期间世界暂停，敌人碰不到还没按键的玩家；音乐继续。
- 新旅途走原有的 F9 确认窗口与旧旅途备份，取消即回到当前旅途。
- 每次运行只显示一次，开始新旅途后不再弹出。
- 入口场景仍是 `World.tscn`。无头运行、带 `--script`／`--new-game`／`--save-slot=`／`--quit-after`／`--skip-title` 启动，以及由验证脚本自行实例化的世界都不显示，现有套件与发布冒烟测试不受影响。

验证：`title_card_validation`（独立原生工程，21 项）由 `.github/contracts/title-card.yml` 运行；真实 World 带画面探测确认暂停期间玩家不动、不掉血，继续后恢复。键盘与手柄的实机选择手感、标题期间音乐是否正常需要人工确认。

## 2026-11-13：显示设置——全屏、垂直同步、帧率上限（U06）

此前游戏没有任何显示选项，窗口固定按启动时的样子运行。

设置页「按键重映射」标题右侧新增「显示」按钮，打开小窗口：全屏开关、垂直同步开关、帧率上限（不限／30／60／120／144）。改动立即生效并保存。

- 选择按本机保存，不进旅途存档，也不随设置方案或分享码转移。
- 从未改过设置时启动不动窗口；最大化的窗口在“全屏关闭”时保持最大化。
- 记录损坏或取值越界时忽略并保留原文件，不覆盖。
- 保存失败时改动仍生效，并在窗口内提示。

验证：`display_settings_validation`（独立原生工程，41 项：取值校验、启动恢复、失败保存、窗口随设置页关闭）由 `.github/contracts/display-settings.yml` 运行。真实全屏切换和不同显示器上的表现需要人工在实机上确认。

审查回归：首次以全屏启动时，原实现仍把全屏值视为默认关闭，修改帧率会意外退出全屏；现从实际窗口及可表示的同步／帧率读取初始值，单项修改只应用该项。已有空 payload 视为损坏记录并保持只读，避免当成首次安装后覆盖。新增四项失败复现及当前引擎选项、单项应用与非有限帧率测试，Godot 4.6.1 的 41 项原生合同通过；真实显示器表现仍需人工确认。

## 2026-11-13：重绘打包新增画风门槛（V02 素材重绘）

起因：第二十九批（#636）召唤书页的普通蓄力段红色尾羽和翅面纹样消失、翅后缘成片模糊，但现有检查只量轮廓，全部通过。

`tools/creature_redraw_art.py` 打包前把新画的帧与被替换的原片段比较两项，不合格即拒绝打包：

- 半透明边：半透明像素与实体像素之比超过原片段 2.5 倍判为轮廓模糊。已合并的 173 段最高 2.08 倍，#636 蓄力段 3.03 倍。
- 强调色：高饱和像素占比低于原片段 55% 判为丢失纹样（原片段占比不足 5% 的角色不判）。#636 蓄力段为 50%。

已合并片段里有 7 段低于强调色门槛，按源图指纹登记为历史例外，重画时重新受检，需人工复看：铜蛾 `moth_dust`（23%）／`moth_dust_windup`／`moth_dust_recover`／`windup`、廊道重卫 `heavy_stamp`、索引抄写员 `attack`、盐白契约判官 `windup`。例外不豁免轮廓模糊。

平均色差试过，区分不出问题片段（重绘普遍比原片段亮，已合并片段色差最高 64，问题片段只有 27），没有采用。

验证：`test_creature_redraw_art.py` 31 项（新增 6 项）、`creature_redraw_art.py --all --check` 全部 43 个角色通过；把 #636 的召唤书页登记放进来时按预期拒绝。清单与贴图没有改动。

## 2026-11-13：抹除执达员三段动作按帧重绘（V02 素材重绘）

完成抹除执达员普通攻击、抹除释放和精英横扫收招，按标记帧及邻帧重画 25 张。原始选中 PNG、实际提示词与冻结参考指纹保留；刀尖与靴底越界、局部体量不合格的候选由内置 image_gen 重画。第二版原图只接受抹除释放及精英收招，普通攻击另由后续原图替换，逐段范围记录在拒收收据中。所有新姿势由图像模型绘制。

完整动作最大邻帧变化 0.4683，主体面积中位比 0.978–1.009；6 个原大小异常已修复，对应校正偏差最多 6.5%。241 张保留帧的像素、位置以及原帧数、时钟、画布一致。全部动作的首尾帧均属于保留帧，生产切换边界没有变化；证明见本批 boundaries.json 与 repairs.json。

两张选中原图分别共同缩放与注册，落脚支点取各整图绘制的中位靴底线，统一对齐既有落脚点238；没有逐帧移动、逐帧调整大小或程序补画。逐帧前后图、半速动画与完整指标见 artifacts/creature_redraw_batch30/。提交前复核全部原画重建、校正表、比例、合同及台账，原生播放以新 CI 为准。

有效清单累计完成 182/261 段、2822 张原画，剩余 79 段继续分批；既有步态返工 224 张另计。

## 2026-11-13：召唤书页六段攻击动作完整重绘（V02 素材重绘）

完成召唤书页普通蓄力／攻击／收招与环绕蓄力／释放／收招，6 段各完整重绘 24 帧，共 144 张选中原画。原图、实际提示词、冻结参考及其指纹保留；起始姿态、体量、画布越界、透明背景和跨动作衔接不合格的候选拒收，仅保存缩略图和收据。最终绘制均来自内置 image_gen。

完整动作最大邻帧变化 0.3781，主体面积中位比 0.996–1.003；22 个原标记大小异常已修复，对应校正偏差最多 5.0%。46 张未替换帧的像素和位置一致，保留帧数、时钟、画布、节点比例与偏移。每张源图共同缩放、共同注册；普通蓄力以蜡封／躯干支点对齐飞行入口，整图统一注册到 (166,85)，没有逐帧移动或程序补画。

新增 54 对固定画布生产边界，覆盖全部待机／行走帧进入两段蓄力、实际攻击与收招、收招回待机，最大变化 0.4670，低于统一 0.5 阈值；全体已登记 260 对边界通过。逐帧对照、半速动画、保留帧与大小修复记录见 artifacts/creature_redraw_batch29/。完整原画重建、比例、合同与台账在本批提交前复核，原生播放以新 CI 为准。

有效清单累计完成 179/261 段、2797 张原画，剩余 82 段继续分批；既有步态返工 224 张另计。

后续画风复核：新版守卫发现普通蓄力软边占比0.268（原画0.088）和强调色0.079（原画0.158）。通过内置image_gen重新绘制干净纸边与既有绯红／褐色细节，随后补画第一帧体量；没有脚本改像素。最终软边约0.203、强调色约0.172，均通过既定守卫；单张源图共同注册以接回原循环，54对边界最大约0.4956，大小异常偏差最多6.7%。原输入、指纹、冻结参考与拒收缩略图保留，完整复核随第三十一批修复提交执行。

## 2026-11-13：第二十八批书页决斗者与铃铛微灵五段动作重绘（V02 素材重绘）

完成书页决斗者普通攻击／蓄力与精英连击、铃铛微灵寻敌蓄力／普通收招，共 5 段、101 张新原画。四段完整重绘 24 帧，精英连击按清单重画末尾 5 帧并保留前 19 帧。局部衔接、越界及跨动作入口不合格的候选通过内置 image_gen 重画；原始选中透明 PNG、实际提示词、冻结参考与指纹、拒收收据和缩略图保留。各源图统一比例、统一注册，没有程序补画或逐帧位移／缩放。

完整片段最大邻帧变化 0.4685，主体面积比 0.974–1.001；2 个原标记大小异常全部修复，对应校正值为 1.0。349 张保留帧像素与位置相同，原时钟、帧数、画布和节点参数一致。逐帧对照、半速动画及修复报告见 artifacts/creature_redraw_batch28/。

加入本批 54 对固定画布生产边界，包含全部待机／行走帧进入新蓄力、实际攻击与收招、收招回待机。书页决斗者最大 0.4649，铃铛微灵最大 0.4754，均低于既有 0.5 阈值。引用已发布提交冻结入口参考，并按 LF 字节保存配方指纹；预览图作为真实普通 Git 图片提交。

25 项原画工具测试、10 项衔接／打包／预览回归、全部登记原画重建、46 个角色校正表、尺寸修复、10,892 帧比例、206 对跨动作边界、410 张 Git 索引预览图片、合同 lint 与台账校验通过；原生播放以本次 CI 为准。合同工具自测 11 项通过、5 项因本机 Windows 符号链接权限限制报错，Linux 全套由 CI 核验。

有效清单累计完成 173/261 段、当前 2653 张原画，剩余 88 段继续分批。步态返工 224 张另计。

## 2026-11-13：三能力的工房外探索用途与旧钟回程（A01）

补齐共 11 处普通世界内的可选用途。双线跃有盐白书塔孤架、中央钟庭壁龛和黑曜旗桥壁龛 3 处；回声钩索有铸雨渠泵房吊龛、盐白封存书堆至白书脊的运书索道、温室树冠东道至西门的藤架索道 3 处；王冠共鸣有泵房和书塔底封板，以及苔钟庭根须库房、盐白码头、黑曜无声门的沉睡钟，共 5 处。三口钟分别接回初鸣钟龛前的苔落走廊、天顶盐桥钟龛和巡礼营地，激活时各给一份可在行囊查阅的旧事记录，不计入六份主线证词，不增加结局条件。

索道必须实际钩住铜环，旧钟必须在附近施展王冠共鸣；仅持有能力不会开放入口。两端通路共用永久门闩，同时保留永久能力要求。动作解锁、记录和门闩一同进入原有世界存档，重入区域不重发记录。生成器 `build_ability_places.py` / `build_ability_routes.py` 统一维护地点、配对通路、线索及记录目录；`build_world_upgrade.py` 重建工房后自动恢复这些内容，`--check` 与字节级重跑检查防止生成数据漂移。

泵房吊龛采用侧边空竖井，钩环的射线不再穿过单向平台；拉拽结束立即侧移即可落架。三处跳跃奖励同时考虑 84px 玩家身体与半径 18 的拾取圈，并在真实输入测试中检查单跳不能提前拾取、双跳能够落架并拾取。钟板测试经过生产动作处理函数，验证范围、永久能力、实际共鸣和持久开启。

验证范围：`audit_ability_ledges` 覆盖 11 处，`audit_shortcut_bypass` 覆盖 256 种能力组合，`audit_stranding` 覆盖可收集能力集合；路线/经济/剧情/工房检查纳入 `test:campaign`。`ability_ledges` 与 `ability_routes` 使用真实玩家输入和物理夹具，覆盖奖励、门闩、记录去重与磁盘往返；`ability_routes_world` 使用生产 World 加载器、动作、双向通行及重新读档，起点按已声明的局部坐标设置并移除敌人。三者均不能代替陌生玩家的自然探索、实战或完整通关验收。专项写在 `.github/contracts/ability-ledges.yml`，未新增 workflow，未提交素材或导入缓存。

本地 Godot 4.6.1：三个专项分别 47 / 78 / 74 项通过；既有 `ability_movement`、`pickup_ledger`（174 项）、`grapple_path`（13 项）、`world_route_access`（633 项）通过。合入 #629 的邻台单跳冲刺提前拾取修复，保留 y=1772 的起跳面覆写、y=1560 的孤架及 y=1490 的盐晶，并用真实空中冲刺断言不能提前领取。壁龛侧板标为不可贴墙，原有石墙仍可贴墙、滑降和蹬跳；真实碰撞对照及 `world_platform_streaming`（18828 项）通过。高架测试观察真实速度、在顶点附近进行第二次起跳，避免冷启动时多个物理步跨越固定等待帧数。`test:campaign`、台账校验、合同 lint 与两生成器字节级重跑通过；合同工具单测在 Windows 为 11 项通过、5 项因缺少创建符号链接权限失败，Linux 全套由既有 CI 执行。

CI 复核修复：组合生成器显式传递 `routes_path` 与 `data_root`，临时目录重建不会再落回仓库默认文件。工房布局的 30 项合同检查通过；其中隔离重建断言把默认能力数据路径替换为不可读写的哨兵路径，私有副本连续两次重建仍须逐字节相等。命令行对真实叠加层连续重建也保持零差异。

隐藏入口回归：移除会遮挡暗渠“水声变空”线索的封板位置，把该壁龛移到泵房西侧检修踏板；暗渠原有线索、地形与奖励保持原样。审计加入所有既有入口线索的观察身体范围和视线检查，覆盖新平台、壁龛与动作封板，并用旧坐标反向验证会被审计拒绝。专项合同同时运行 `hidden_routes`；本地真实 World 隐藏路线 266 项与能力地点 47 项均通过，避免新增平台遮挡旧观察点。

合并复核保留 #629 的敌人活动边界、最强纹章弹跳、E06 东侧托板坐标及休息点安全检查。真实 Player / EnemyActor 复现了泵房 E12 浮游敌人的踩踏＋冲刺：没有钩索仍能拾取吊龛湿壳。吊龛现增加由实际回声钩索动作开启的奖励封匣，铜环射线和爬升路线保持畅通，持有能力本身不会开匣；不移动敌人。新增原生断言验证真实命中、弹跳和冲刺确实发生，但封匣阻止提前拾取，实际钩索随后开匣并正常领取。固定布局与生成器同步维护封匣，静态审计验证拾取圈完整封闭、钩索射线畅通及动作触发距离。

闭合壁龛的敌人审计同时计算从侧壁下方进入的上升时间，并计入即时完整冲刺和宽裕的向下攻击接触范围；封顶阻止的高处下落与侧壁阻止的远处弹跳不误报。原盐白开放高架仍检查完整敌人位移与纹章包络。新增真实 World 回归检查持有钩索仍封闭、实际输入开匣、生产检查点写盘与重启后保持开启。高架原生 59 项、路线动作 78 项及静态路线／经济／困死／工房检查通过，完整世界、NPC 安全与 Linux 合同以本次新 CI 为准。

Godot 4.6.1 复核：六个专项分别 59／78／83／266／164／96 项通过，无引擎错误；同版本旧布局阳性对照仍可通过真实敌人弹跳和冲刺提前拾取，新封匣阻止该路径且实际钩索仍能开匣领取。十二项静态／工具检查及完整生成器逐字节重建一致。合同工具自测本机 11 项通过、5 项受 Windows 创建符号链接权限限制，Linux 全套仍由新 CI 核验。

## 2026-11-13：到达时洞穴岩体不再独占一帧（W00）

W00 剩余项里的“落点几何准备和复杂单项”。

- **测量**：无头环境六区连续传送两轮（12 次到达），构建阶段最慢的单个作业几乎每次都是洞穴岩体，15–55ms，中位 25ms。分段计时显示其中碰撞与视野只占 2–8ms，大头是“可见岩体”的几何计算（外露边缘、岩体修边、边缘分块），10–30ms，随岩块数量增长（苔钟庭 282 块最重）。
- **原因**：这份几何只取决于地区的岩块数据，但地区每次到达都整个重建，所以每次重访都重算一遍，而且全部压在一个作业里。
- **修复**：
  - 几何结果按岩块内容保存，重访直接复用（只读共享，最多保留 24 份）。
  - 首次计算拆成两个相邻的构建作业（先算外露边缘，再算修边与分块），分到两帧。
- **结果**（同一探针、同一机器）：最慢构建作业中位 25ms → 12ms，洞穴岩体多数时候不再是最慢项（换成敌人生成）。
- **验证**：`world_rim` 新增检查，共 12048 项通过：只做前半时标记为未完成；同样的岩块第二次构建复用同一份结果且与首次一致；平移后的岩块不会错用别人的结果、仍与全量扫描一致；六区到达时可见岩体都已完成；第二个作业紧跟在洞穴作业之后。
- **还剩**：共享物理洞口、相邻完整区域驻留、真实帧时间与长期稳定性没有动；数字来自无头环境。

审查后补充：缓存命中必须比对完整岩块列表，并保留一份列表副本；原先 hash、数量与第一块相同仍可能是不同几何。Godot 4.6 已复现两组同 hash 的岩块，补入首次、另一组及返回首组的回归。洞穴指标 background_cave_usec 保持两段作业合计，另记 edges／surface 分项，防止拆分后低报耗时；增加 110＋170＝280 的计时回归及其他作业隔离检查。完整 world_rim 项数以本次 CI 为准。

## 2026-11-13：第二十七批百钥守门人四段动作重绘（V02 素材重绘）

完成百钥守门人（silent_crown_core）重击、阶段释放、阶段蓄力与普通蓄力，全部完整重绘 24 帧，共 96 张新原画。局部蓄力的保留邻帧接缝不合格，改为整段重画；阶段释放首版披风贴边，通过 image_gen 统一增加格内留白。选中的原始透明 PNG、实际提示词、冻结参考与指纹、拒收收据及缩略图保留。全部新姿势来自内置 image_gen，整张源图统一面积注册，没有程序补画或逐帧缩放、位移。

完整片段最大邻帧变化 0.3074，主体面积比 0.997–1.002；4 个原标记大小异常全部修复，新校正偏差最多 3.2%。326 张保留帧像素与位置相同，原时钟、帧数、画布和节点参数一致。逐帧对照、半速动画及修复报告见 artifacts/creature_redraw_batch27/。

24 项原画工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 与台账格式通过。合同工具自测的 Windows 短路径与符号链接权限限制仍由 Linux CI 核验。

有效清单累计完成 168/261 段、当前 2552 张原画，剩余 93 段继续分批。步态返工 224 张另计，当前无暂缓项。

审查返工：原阶段蓄力起手站姿过高，接全部 32 张行走帧时跳变 0.580–0.610；按冻结的生产衔接参考，用内置 image_gen 重绘完整 24 帧，改为低身前倾起手。原候选仅保留收据和缩略图。普通蓄力、阶段蓄力和阶段释放各源图统一注册后，普通蓄力→攻击 0.4701、阶段蓄力→释放 0.4665、阶段释放→原过渡 0.4715；行走任意帧→阶段蓄力为 0.3428–0.4322。没有逐帧位移、缩放或程序补画。

把上述衔接、重击→原收招、全部行走与待机帧进入两种蓄力的 100 对生产边界加入现有跨动作合同，最大变化 0.4964，统一使用既有 0.5 阈值。新预览、校正表、尺寸修复及保留 326 帧复核通过，清单仍为本批 4 段、96 张，替换候选不重复计数。

二轮审查：运行时优先选择 `phase_recover`，此前误把未播放的 `phase_bridge` 当成收招目标。已按实际收招重新统一注册源图，阶段释放末尾→`phase_recover` 首帧为 0.4628，阶段蓄力→释放为 0.4455、普通蓄力→攻击为 0.4624；全部 100 对边界仍通过。审计现在拒绝用共享桥段替代已存在的专属收招，并自动检查全部待机／行走入口。冻结参考改用可从 GitHub 读取的原提交并精确记录 LF 指纹。

## 2026-11-13：切区时界面重建的单帧耗时减半（T03）

- **测量**：无头环境在六区之间连续传送两轮（12 次到达），记录到达提交阶段最慢的单个作业。每次都要重建整套界面，最慢的总是界面作业（地图系统、对话、行囊、构筑页），12 次全部超过 29ms，中位 41ms。
- **原因**：控件本身很便宜（0.4ms 一个）。慢在文字排版：控件带着中文进入场景树、还没解析到根主题时，会先用引擎默认主题的字体排一次；那套字体没有中文字形，每次都去搜系统字体，一个标签 5–9ms。对话阅读器的 4 个控件就占掉 25–35ms。全局字体本身不允许系统后备，所以走到它就快。
- **修复**：`global_typography.gd` 在安装根主题的同时，把引擎默认主题的字体也换成全局字体。没有用项目设置 `theme/custom_font`，因为全新检出、导入之前加载它会失败（字体工具一直刻意避开）。`tools/apply_global_font.py` 的模板同步。
- **结果**（同一探针、同一机器）：最慢作业中位 41ms → 17ms；超过 20ms 的到达由 12/12 降到 3/12。只改运行时后备字体（`ThemeDB.fallback_font`）没有效果，已排除。
- **验证**：`global_font` 新增两项（引擎默认主题用全局字体；带空主题的独立窗口里的标签仍是全局字体）。
- **还剩**：行囊页 12–25ms、HUD 收尾 9–15ms、地图系统偶发 35–40ms；数字来自无头环境，真实显卡下的帧时间仍需实机验收。

## 2026-11-13：第二十六批灰旗小鬼五段动作重绘（V02 素材重绘）

完成灰旗小鬼攻击、普通蓄力／收招和后撤蓄力／后撤，全部采用完整 24 帧，共 120 张新原画。局部替换的体量与邻帧衔接不合格，改为完整重绘；旗杆旋转跳变、旗布错误变为披肩及画布越界的候选拒收，实际提示词、原始选中透明 PNG、冻结参考与指纹、拒收收据及缩略图保留。全部新姿势来自内置 image_gen，没有程序补画或逐帧缩放、位移。

完整片段最大邻帧变化 0.4886，主体面积比 0.998–1.003；7 个原标记大小异常全部修复，新校正偏差最多 3.4%。60 张保留帧像素与位置相同，原时钟、帧数、画布和节点参数一致。逐帧对照、半速动画及修复报告见 artifacts/creature_redraw_batch26/。

24 项原画工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 与台账格式通过。合同工具自测的 Windows 短路径与符号链接权限限制仍由 Linux CI 核验。

有效清单累计完成 164/261 段、当前 2456 张原画，剩余 97 段继续分批。步态返工 224 张另计，当前无暂缓项。

审查返工：后撤末尾原先站直，接旧蹲身收招时跳变 0.7589；按冻结的前后生产帧参考，用内置 image_gen 重绘整段后撤，末尾保持蹲身，旧候选仅保留收据和缩略图。各源图统一注册后，普通蓄力→攻击、攻击→收招、后撤蓄力→后撤、后撤→原收招分别为 0.4721、0.4728、0.4799、0.4817，均低于既有 0.5 阈值；每张源图只用一次固定平移和统一面积比例，没有逐帧修正。衔接参考配方与指纹入库，新增跨动作固定画布审计接入现有 creature-redraw 合同。

10 张 JPG/WebP 原来虽然退出 LFS，Git 索引中仍是指针；重新规范化写入真实图像。新增检查直接解码 Git 索引里的普通预览 blob，400 张验证通过，避免工作区已水合图片掩盖问题。6 项衔接／指针回归和原画工具新增的参考指纹回归通过。清单交付仍为本批 5 段、120 张，替换候选不重复计数。

二轮审查：修复共享打包器在当前行已有图片、下一张较高图片触发换页时裁掉当前行的问题，恢复普通收招第 5–8 帧。新增同一行高低图片换页复现与逐张打包像素／边界校验，重绘图集全量扫描无越界。合同补入 `.gitattributes` 触发路径。参考配方改用远端可读取提交，逐个核对原图 blob，并以 LF 精确记录指纹。

从待机／行走进入后撤蓄力仍存在起手跳变，按固定生产参考再次完整重绘后撤蓄力，旧候选仅留收据。52 对生产边界（含全部待机／行走帧进入两种蓄力）最大变化 0.4989；审计自动补入所有蓄力入口，不能再漏查。全部原画仍用整张源图统一注册，交付计数不变。

## 2026-11-12：界面文字颜色不再写死色值（U01）

- 盘点运行时脚本里写死色值的文字颜色，剩 9 处，都在地图相关界面：危险图钉、遗留物“归途结”、未接通的捷径、玩家图钉三种类别、图钉状态行、旧章节图正文。它们现在都取自 `survey_map_surface.gd` 的命名常量（`HAZARD`、`REMNANT`、`CLOSED`、`PIN_KINDS`、`ACCENT`、`LEGACY_INK`）。色值不变，只有旧章节图的小标签由 `b5a17c` 并入几乎相同的 `GOLD`（`bda176`）。
- 新守卫 `tools/test_ui_text_colors.py`（接入 `test:campaign`）：运行时脚本的文字颜色只能引用命名常量；旧章节图用颜色区分当前／已到访／未到访房间名，作为唯一例外列出原因。守卫按整个调用读取（跨行也查），同时覆盖 `font_color` 与富文本正文的 `default_color`，识别带 `#` 的色值；例外只豁免那一处表达式，不豁免整个文件。
- 合并主线时保留 #620 的四档间距表、筛选宽度修复和间距守卫；实机观感仍待验收。
- 审查后守卫范围扩到旅途工作台（`godot/journey`），那里的轨迹叠层文字色也改为命名常量；注释里的代码不再误报；对显式文字类型、文字控件构造器和 `_label` 返回的接收者，`modulate`／`self_modulate` 也进入守卫；Sprite2D 的染色独立处理。

补充验证：真实 HUD `hearts` 声明为 Label，注入字面色后守卫准确失败；原命名色恢复后通过。多行染色、文字控件构造器、函数参数与 Sprite2D 对照均覆盖。新增检查还发现锁定槽按钮的整体染色，改为同值命名常量，保持原透明度与颜色。

二轮审查：守卫补入 draw_string／draw_multiline_string／draw_char、自绘文字，扩展 LineEdit／TextEdit／ItemList／Tree 等文本控件；按所有导出预设的共同排除项筛选运行时脚本，覆盖 playback／helper／checks 和明确排除文件。追踪当前函数及成员变量的直接赋值与容器初始化，命名常量作为调色板边界，避免 colors[key] 隐藏字面色值。将本次发现的 68 处用法迁为命名常量，保留原色值；里程碑类别字典改为明确的 CATEGORY_COLORS 常量。自绘、输入控件、别名／容器、跨函数隔离、排除范围正反例通过，完整原生结果待本次 CI。

## 2026-11-12：状态行刷新（W02／E01）

对照近期条目核对了久未更新的状态行，两行与现状不符：

- **W02**：证据栏补上 11-09 起 20 间工房各给一片永久容量碎片。下一步不变，只注明奖励这一小部分已补；按用途设计房间与灾变、挑战分布、拆掉复制工房和长跳台链仍未做（见完成清单 W02）。
- **E01**：下一步不变，只注明“切换无残留”的自动检查已有（`seal_identity`），真实流程与人工验收仍未做。

W00、W03、T01、G01、C04、N04 在状态行之后没有新的台账条目，这次未改（没有逐项对照代码）。

## 2026-11-12：钟髓密室两侧加棘线下劈门（W04）

11-09 已获准封住钟髓密室（苔钟庭）的侧面开口。

- **原状**：从钟骨折梯的踏板向右跳就能进密室，“劈开脆钟地板”形同虚设；密室里还有钟壳格挡的工房入口，等于不带棘线下劈也能到。这次用射线扫描真实碰撞，发现右侧同样敞开，直通升降笼竖井（11-07 的审计只查到左侧）。
- **现在**：左右两侧各立一道与地板同样条件的门（`gate_marrow_side`、`gate_marrow_lift`，需要棘线下劈）。没有棘线下劈时密室四面封闭；取得后地板与两道侧门一起打开，可以走回折梯，不会被困。本区的能力门都是“取得能力即开”，侧门沿用同一规则，没有新增机制。
- **连带影响**：密室内“钟髓封蜡室”工房（钟壳格挡的回访目标之一）现在也要先有棘线下劈才能到。
- **顺带修复**：主角顶着墙角跑动时，脚下法线会斜到 45°，跑步腿部骨架够不到落脚点，调试构建每帧报脚本错误。坡度现在钳在骨架验证过的 ±0.3 以内。
- **审查后补上**：
  - 工房传送口离折梯踏板的直线距离不到 150px，原先隔着墙按 F 就能进工房，回程会把人送进封闭的密室。现在只要通往传送口所在房间的能力门还立着，传送口就要求与主角之间没有遮挡才能使用。
  - 钟壳格挡工房能从相邻工房敞开的边缘走到，它的回程传送口落点在密室里。现在凡是通往“只能经能力门进入、且门还立着”的房间的传送口一律不可用，门开后恢复。
  - 左侧门右移 12px，不再压住折梯的主路踏板（关卡生成器的自检因此失败过）。
  - 密室的房间范围改为正好从左侧门到右侧门（x 3972–4220，上沿 1026）：两道侧门整个落在房间内，地图会给它们画能力门标记；墙外的折梯踏板和升降笼竖井不再算在密室里，在墙外试门不会把密室记成已到访。
  - `tools/handcraft_ch01_boxgarden.mjs` 同步加入两道门和折梯↔密室的能力门连接。
- **验证**：新套件 `marrow_cell_entry`（正式 World、真实按键，26 项）：无能力时从折梯踏板走、跳都进不去，从升降笼竖井一侧推也进不去，站在密室里向左向右走跳都出不去，隔墙选不中传送口、站在密室里能选中；取得能力后三道门消失，从踏板跳进密室、再走回折梯。`audit_stranding`（100 种能力组合 0 处被困）、`audit_shortcut_bypass`、`validate_world_routes` 通过。

## 2026-11-12：无声王冠五间回声室首次到访各响一次钟声（S02）

- 清单里第六区第 1 拍（`echo_room_open`，低频钟声短句）有素材但一直没有触发点。现在第一次走进雨渠、弦室、黑曜、盐白、苔庭五间回声室时各响一次；到访记录随存档保存，重访不再响；其他房间和其他地区不响。
- `ending_doors_beat` 套件新增回声室检查：逐房走遍第六区，五间回声室各响一次、其余房间不响、重访不响。
- 清单该条改为 `wired`。盘点报告里列的另外三条不需要接线：普攻轻击／重击命中音早在 07-26 被敌人材质分级命中音取代（清单里已注明）；断弦温室第 2 拍是花粉风，要等花粉风机制。

## 2026-11-12：第二十五批根笼猎手七段动作重绘（V02 素材重绘）

完成根笼猎手七段攻击、扑击、蓄力及收招，共 126 张新原画。普通攻击、扑击、普通收招和两段蓄力各完整重绘 24 帧；精英缠笼释放与收招各覆盖清单标记帧及邻帧三张。背景残留、刀爪跨格、局部体量／接缝、举爪越界及跨行跳变的候选逐次拒收或复核，保留实际提示词、原始选中 PNG、冻结参考、指纹和收据／缩略图。部分接受的混合原图明确列出接受与拒收范围。

普通蓄力选回连续性合格的早期原画，同一源图全部 24 帧共同下移 4 像素注册到冻结画布，原始 PNG 不变，没有逐帧位移或缩放。该源图在默认格心注册时的越界收据补记重新接受的原因；后续两版候选因边界或跨行跳变拒收。每张源图仍统一中位面积缩放，时钟、运行画布与节点参数保留。

完整片段最大邻帧变化 0.4739，主体面积比 0.997–1.000；6 个原标记大小异常全部修复，新校正偏差最多 7.8%。142 张保留帧像素与位置一致，前后逐帧图、半速动画、完整指标与修复报告见 artifacts/creature_redraw_batch25/。

24 项原画工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 与台账格式通过。合同工具自测的 Windows 短路径和符号链接权限限制仍由 Linux CI 核验。

有效清单累计完成 159/261 段、当前 2336 张原画，剩余 102 段继续分批。步态返工 224 张另计，当前无历史暂缓项。

## 2026-11-12：手柄 B 能退出对话框、下拉菜单和改键捕获（U02／E05）

修复写于 11-02，一直停在本地分支没有推送；这次搬到当前 main 上重新验证。

- Godot 的确认框只在键盘触发 `ui_cancel` 时关闭，手柄 B 关不掉任何对话框。对话框焦点桥现在在手柄 B 按下时执行该对话框自己的取消，与 Esc 一致。
- 手柄 B 加入 `ui_cancel`，下拉菜单可用 B 关闭；对话框与下拉菜单都登记为模态窗口，B 只关它们，不连带关闭背后的页面。
- 设置页改键捕获可用手柄 B 取消，绑定不变；提示写“Esc／手柄 B 取消”。
- 新套件 `loadout_gamepad_restore`：正式 World 里只用真实手柄事件保存方案、改装备、打开恢复核对、B 退出、再确认恢复。

详见 [报告](report/20261102_u02_gamepad_back_dialogs.md)。实体手柄手感仍待 T04。

## 2026-11-12：双线跃在工房外有了第一处可选高架（A01）

双线跃原先只守自己的两间工房，在正常房间里没有用处。新增 `world_routes.json` 的 `ability_ledges` 清单：在盐白档案馆中庭书塔西侧二层（`f2_gap_ledge`）上方 212 像素处加一层单向孤架，架上放 5 份盐晶，作为可选探索奖励；房间说明补一句“单跳够不着”的提示。不改主线、不加必经门。

新增 `tools/audit_ability_ledges.py`（并入 `test:campaign`），按玩家真实起跳数值（单跳约 136、二段跳约 250 像素）留足余量，逐处证明：底板单跳不够、二段跳够得着；全区其他可站立表面单跳加冲刺都够不着；附近没有能贴墙蹬上去的高墙、没有钩环；起跳竖井和架上头顶没有实体；奖励落在架上。用同一审计扫描六区全部房间，只有这一处在现有几何下没有绕过路线，其余候选都会被旁边的台阶、墙或坡面绕过，需要改动周边几何才能再加。

新增 Godot 套件 `ability_ledges`：按数据坐标重建底板和孤架，用真实跳跃输入验证未取得双线跃时落回底板、取得后落到架上，并补单跳不得拾取、双线跃落架且拾取的断言；后续补入邻台冲刺回归，现为十四项，由合同 CI 核验。`audit_stranding`、`audit_shortcut_bypass`、`audit_economy`（收入 2840）、`validate_world_routes`、`validate_world_upgrade` 及 `ability_movement`、`salt_archive_experience`、`pickup_ledger`、`world_route_access` 通过。

审查复现：原坐标下单跳虽落不上架子，84px 身体与半径18的拾取圈仍重叠，盐晶可被提前拿走。孤架上移12px到1594，奖励上移到1524（架上70px），静态审计加入身体与拾取半径的余量；Godot4.6 最小物理复现原版单跳拾取得到、修正版单跳拾取不到、二段跳可拾取并落架。新增 .github/contracts/ability-ledges.yml 将新套件及能力移动、拾取回归接入 Linux CI，保持既有检查。

CI 复核：新增专项同时登记到运行器的合同套件分类，并验证合同确实执行该套件、由验证脚本变更触发。原先缺登记使 38 项运行器自测失败，后续依赖安装未执行又触发 numpy 缺失；补齐后本地自测通过（6 项执行、32 项因平台跳过），Linux 全套待 CI。合并最新主线时保留手柄取消套件与 A01 已实施用途，完整原生与集成 CI 仍以本次提交为准。

邻台绕过复核：底板上提 10px 到 y=1772，高架改到 y=1560（高差 212px），盐晶改到 y=1490。保留原奖励离地 25–70px 和二段跳可靠度余量，不放宽既有支撑检查。审计从每一处可站表面计算含身体、拾取半径和冲刺的接触包络；旧位置在 mezz_gallery_floor 的反向案例准确失败，新位置通过。原生专项按生产规则应用平台覆写，并加入相邻阅览廊的真实单跳＋空中冲刺，要求确实冲刺且拾取失败；完整原生结果待本次 CI。

Godot 4.6 最小碰撞探针复现原版邻台冲刺可拾取；修正版单跳及邻台冲刺均不可拾取，二段跳可拾取并落到孤架。实际 Player 的九项原生断言以本次 CI 为准。生成器文本复现通过（仅归一化宿主换行）。

敌人弹跳绕过复核：新审计能在旧位置准确指出 E06。按敌人完整移动／受击位移边界及最强流派 1.2 倍反弹计算接触包络，将同一书廊的誊写者移到 x=2000，限制位移半径 24px；保留高度、数量、血量、伤害及奖励几何。新审计逐个检查区域内的敌人，旧位置反例、新位置正例通过。Godot 4.6 最小物理探针从旧最右边界可拾取，新最右边界不可拾取；生成器复现及路线、升级、困死、捷径、经济、合同 lint 和台账校验通过。原生套件新增真实 EnemyActor 被玩家下劈命中、最强反弹倍率、真实空中冲刺及不能拾取的断言，共十三项，以本次 Linux CI 为准。

CI 复核并修正：此前将 E06 移到书廊西侧会使它攻击安静读者，盐白体验与休息点安全回归准确失败；敌人现改放书塔东侧既有 atrium_shelf_c 托板（3140,1672），恢复原位移半径 90，保留其余战斗属性。原生测试按真实支撑面和最接近奖励的位移边界起跳，朝奖励冲刺；用覆盖真实攻击收势的多次新按键，避免早按在受击停顿中失效，仍断言确有冲刺。专项合同加入盐白体验和休息点安全，十四项高架断言及 NPC 安全以新 CI 为准。最小物理探针复现旧位置弹跳可拾取、新东侧边界朝奖励冲刺不可拾取；静态敌人包络、路线与升级检查通过。

## 2026-11-12：待升级点盘点（A01／W04 状态行更新）

对照 main 上的 46 项状态表、近期条目、开放 PR、本地分支和音效清单盘点剩余工作，写成 [报告](report/20261112_pending_upgrade_points.md)。只做核对，没有改游戏，也没有重跑测试。

- 可以直接推进或正在审查的 8 项：A01 能力用途、W04 钟髓密室封口（两项 11-09 已获准，未动工）、U02 手柄 B 关闭对话框（修复停在本地分支未推送）、过时状态行、S02 回声室钟声（原列四条，审查后更正：两条命中音已被取代、一条等花粉风机制）、U01 间距统一（#620 审查中）、T03 剩余尖峰、W00 流式加载。
- 进行中：V02 怪物动作重画（261 段，已合并到第 23 批；第 24 批 #622 在审）。
- 等素材或机制：B01 专属动作帧、S02／S03 场景音、V01 门牌、V03 景深层次。
- 只能由人验收：T04 完整通关、手感与难度、实体手柄、试听、叙事理解、T05 两平台实际新 CI 与最终候选包。

状态表 A01、W04 两行的“待定”改为“已获准、待实施”。

审查补正步态状态：#603–#605 的 11 段返工已交付；29 段地面走路的通用守卫复核全部通过，逐段报告与登记进度已在正文链接，不能再列为“尚未复核”。

审查补正验收清单：报告第四节改为按任务逐项列出，46 项状态表里需要人来验收的“下一步”都在其中。

## 2026-11-12：第二十四批镜池新娘十段动作重绘（V02 素材重绘）

完成镜池新娘（silent_pilgrim_commander）十段普通／重击／施法／阶段动作及蓄力、收招，共 93 张新原画。普通攻击和重击各完整重绘 24 帧，其余八段覆盖清单标记帧及邻帧。非透明背景、刀尖跨格、脚部越出冻结画布、局部体量／衔接和完整重击收尾披风尺寸超限均拒收，通过 image_gen 重画。选中原始透明 PNG、实际提示词、冻结参考及指纹和逐次拒收缩略图／收据保留；部分接受的混合原图逐段列出接受与拒收范围。

完整片段最大邻帧变化 0.492，主体面积比 0.980–1.018；22 个原标记大小异常全部修复，新校正偏差最多 7.5%。327 张保留帧像素、位置和所有动作时钟、运行画布一致，同一原图统一中位面积注册，没有逐帧缩放或代码补帧。

前后逐帧图、半速动画、完整片段指标和尺寸修复报告见 artifacts/creature_redraw_batch24/。24 项原画工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 和台账格式通过。合同工具自测在 Windows 因 8.3 临时短路径与符号链接权限出现环境错误，原生检查由 PR 的 Linux CI 继续核验。

有效清单累计完成 152/261 段、当前 2210 张原画，剩余 109 段继续分批。步态返工 224 张另计，当前无历史暂缓项。

## 2026-11-12：窗口与页面容器间距并入统一间距表（U01）

字号与颜色已统一，容器间距仍各写各的：对话框列、工具行、筛选条与网格散落 6、8、9、10、12、14、16 七种数值。

新增 `godot/scripts/ui_spacing_scale.gd`，定四档：8（同一行内的按钮与输入框）、10（列表行、筛选条、网格格子）、12（对话框内的分块）、16（部件少而大的对话框分节）。不在表内的 6 处改到最近档：旅记查找框列、旅途台列、旅记筛选条、行囊网格横向 9→10；构筑方案管理与追问台 14→12。

新增 `tools/test_ui_spacing_scale.py`，扫描随游戏发布的脚本里写死的 `separation`／`h_separation`／`v_separation`，不在间距表内即失败，并入 `test:campaign`。设置页改键网格（横 6、纵 1）为在一页放下 17 个动作而压紧，登记为例外并写明原因。故意改出 11 的反向检查会报错；字号检查 `test_ui_type_scale.py` 仍通过。

导出检查发现间距表没有运行时引用，补为上述六处布局直接引用 SPACING.ROW／BLOCK 常量，使间距表随实际使用它的页面一起可达，保持四档数值与既有导出检查。

审查后补充：筛选条的宽度预算与实际间距共同引用 SPACING.ROW；间距守卫递归扫描所有导出运行脚本（包括 journey，排除各导出预设均不发布的文件），密集例外限定到设置页改键函数的 remap_grid 两个具体调用，其他页面或容器仍失败。多行调用、其他容器误用例外和 journey 非法间距均有反向断言。隔离原生合同同时已补入间距表依赖。

## 2026-11-12：第二十三批断弦园丁六段动作重绘（V02 素材重绘）

完成断弦园丁普通／重击／阶段蓄力、重击、普通收招和阶段动作，共六段 109 张新原画。四段完整重绘 24 帧，另两段覆盖标记帧及邻帧。局部候选与保留帧衔接超限、举杖或脚部越出冻结画布、背景与空格残留、完整阶段动作跨行跳变均拒收，通过 image_gen 补画连续姿态、透明背景和留白。保留选中原始 PNG、实际提示词、冻结参考、输入输出指纹、逐次拒收缩略图和收据；混合板明确记录普通／阶段蓄力接受、重击及其蓄力拒收后改用完整原画。

完整片段最大邻帧变化 0.4799，主体面积比 0.977–1.000；原先 14 个大小异常全部修复，新校正偏差最多 5.1%。311 张保留帧像素、位置和全部动作时钟、运行画布核对一致，同一原图使用统一中位面积注册，没有逐帧缩放或代码补帧。

前后逐帧图、半速动画、完整片段指标和尺寸修复报告见 artifacts/creature_redraw_batch23/。24 项工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 和台账验证通过。

有效清单累计完成 142/261 段、当前 2117 张原画，剩余 119 段继续分批。步态返工 224 张另计，当前无历史暂缓项。

## 2026-11-12：第二十二批黑曜枪兵八段动作重绘（V02 素材重绘）

完成黑曜枪兵精英穿刺及其蓄力／收招、举枪及其收招、普通攻击／蓄力／收招，共八段 154 张新原画。六段完整重绘 24 帧，举枪收招和普通收招覆盖十张标记帧及邻帧。收招首版枪尖越出冻结画布、局部攻击体量与邻帧衔接超限、完整攻击末段未画出下压跟进及改稿枪尖越界均拒收，通过 image_gen 重新绘制。实际选中原始 PNG、提示词、冻结参考、输入输出指纹及拒收收据保留；混合原图分别记录两段接受、一段拒收。

完整片段最大邻帧变化 0.4676，主体面积比 0.996–1.001；原先 17 个大小异常全部修复，新校正偏差最多 4.7%。114 张保留帧逐像素和位置一致，所有动作时钟、运行画布与已交付走路保持一致。同一原图统一中位面积注册，没有逐帧缩放或代码补帧。

前后逐帧图、半速动画、完整片段指标和尺寸修复报告见 artifacts/creature_redraw_batch22/。24 项工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 和台账验证通过。

有效清单累计完成 136/261 段、当前 2008 张原画，剩余 125 段继续分批。步态返工 224 张另计，当前无历史暂缓项。

## 2026-11-12：行囊页脚与世界总览图例跟随改键（U06）

逐个核对界面里写死的按键名，剩两处没有跟随改键：

- 行囊页脚写死“W/S 查看 · Esc 返回”，而列表实际用可改键的“向上／向下”动作翻动；改键后提示仍是 W/S。
- 世界总览图例写死“Tab 区域地图 · M / Esc 返回”，区域地图的同一行早已按当前绑定显示，两张图不一致。

两处都改为读取当前绑定，行囊页脚在改键完成时一并刷新。地图平移的 WASD 是固定键，提示保持不变。

`settings_remap` 新增三项：世界总览图例写出改后的行囊键与地图键；行囊页脚默认以 W 开头，把“向上”改到 N 后以 N 开头。共 26 项通过；`world_map`、`death_recovery_map`、`map_group_framing`、`dialog_dpad_focus` 通过。

## 2026-11-12：第二十一批廊道重卫五段动作重绘（V02 素材重绘）

完成廊道重卫精英震地蓄力／释放、踏击蓄力／释放及普通蓄力，五段均完整重绘 24 帧，共 120 张新原画。首两版蓄力重复生成钟头或钟锤未连接手臂，视觉拒收后从冻结原姿态单格重新绘制；震地首版钟沿距格边仅 4px，拒收后通过 image_gen 补足透明留白。采用单钟锤前持、屈膝抬脚、落脚及压锤连续动作，原始透明 PNG、实际提示词、参考重建方法和指纹、拒收收据保留。

完整片段最大邻帧变化 0.2797，主体面积比 0.998–1.002；原先 9 个大小异常全部修复，新校正均为 1.000。152 张保留帧像素与位置、所有动作时钟和画布核对一致。源图仅统一整张注册比例，没有逐帧缩放或补帧。

前后逐帧图、半速动画、完整片段指标和尺寸修复报告见 artifacts/creature_redraw_batch21/。24 项工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸修复复核、10,892 帧比例审计、合同 lint 和台账验证通过。

有效清单累计完成 128/261 段、当前 1854 张原画，剩余 133 段继续分批。步态返工的 224 张另计，当前无历史暂缓项。

## 2026-11-12：构筑页与地图页的页尾说明不再压住边框角饰（U01）

实机截图：构筑页左下的“确认键执行 · Esc 返回”和地图页左下两行（图钉提示、返回／世界总览按键）印在页面边框的红线角饰和下边线上，字被线穿过。

两处都向右移出角饰范围并上移到边线之上：地图页的位置由 `map_control_layout.gd` 的 `STATUS`／`LEGEND` 决定（原先在别处又把宽度改回 965，已删掉那两行），构筑页是固定标签。文字内容、字号不变。

`map_control_layout` 新增检查：两行页尾文字的左边界不小于 150、下边界不越过边线。真实渲染截图确认两页文字完整可读；`map_control_layout` 647 项、`shrine_return` 336 项、`build_slots_ui`、`page_type_scale`、`dialog_dpad_focus`、`map_player_pins`、`map_directory`、`test_ui_type_scale.py` 通过。

## 2026-11-12：第二十批锈冠守卫三段动作重绘（V02 素材重绘）

按清单完成锈冠守卫重击、阶段蓄力和阶段释放，三段均采用完整 24 帧重绘，共 72 张新原画。保留叶片背甲、锈铜冠与双镰造型，将旧版突然伏低或起身改为连续的抬镰、屈膝、俯身、挥击及复位。三张源图首版均通过，原始透明 PNG、实际提示词、冻结参考和输入输出 SHA256 保留。

完整片段最大邻帧变化 0.4444，主体面积比 1.000–1.001；原先 9 个大小异常全部修复，新校正均为 1.000。348 张保留帧的像素、位置及所有动作时钟、画布核对一致；原图按统一中位面积注册，没有逐帧调大小。

前后逐帧图、半速动画、完整片段指标及尺寸修复报告见 artifacts/creature_redraw_batch20/。24 项工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸修复复核、10,892 帧比例审计、合同 lint 和台账验证通过。

有效清单累计完成 123/261 段、当前 1734 张原画，剩余 138 段继续分批。步态返工 224 张另计，当前无历史暂缓项。

## 2026-11-12：第十九批青铜蛾与蜡蜂十一段动作重绘（V02 素材重绘）

完成青铜蛾五段、蜡蜂六段攻击、特殊动作及蓄力／收招，共 195 张新原画。青铜蛾五段与蜡蜂普通收招、毒针蓄力均完整重绘 24 帧；另四段覆盖标记帧及邻帧。普通攻击跨行衔接超限的两版、蜡蜂局部蓄力体量偏差 5.9% 的候选均拒收，再通过内置 image_gen 重画。选中原始 PNG、实际提示词、冻结参考、输入输出指纹及拒收收据保留。

完整片段最大邻帧变化 0.4822，主体面积比 0.993–1.002；原先 26 个大小异常全部修复，新校正偏差最多 5.7%。同一源图共享统一面积注册比例，189 张保留帧像素和位置、原动作时钟及画布核对一致。沿用既有翼根摆翼表现，原画保持胸部与翼根锚点。

前后逐帧图、半速动画、完整片段指标及尺寸修复报告见 artifacts/creature_redraw_batch19/。24 项工具守卫、全部登记原画重建、46 角色校正表新鲜度、原标记尺寸复核、10,892 帧比例审计、合同 lint 与台账验证通过。

有效清单累计完成 120/261 段、当前 1662 张原画，剩余 141 段继续分批。步态返工的 224 张另计，通用守卫当前无历史暂缓项。

## 2026-11-12：构筑页不再显示内部代号（U02）

实机截图巡查：不在钟龛时打开构筑页，两个按钮写的是“切换技能 · 当前 cleave”“切换战具 · 当前 shard”，把目录里的内部代号直接给了玩家。改为显示目录名称（绯线穿刺、铜铃投罐），没有装备或目录缺名时写“未配置”。

`build_slots_ui` 新增两项：旅途中的构筑页写出已装备技能与战具的名称，且不出现目录代号。

巡查中看到但未改：构筑页与地图页左下角的操作说明小字压在边框的红线角饰上（地图页两行文字由别处重新排版，单改坐标无效），留待单独处理。

## 2026-11-12：第十八批盐白契约判官八段动作重绘（V02 素材重绘）

完成盐白契约判官重击、普通攻击、阶段动作、施法、两段收招及两段蓄力，共 8 段、170 张新原画。七段使用完整 24 帧重绘，阶段蓄力局部覆盖清单标记及邻帧。局部候选的体量、邻帧衔接和窄高姿态越出原扁宽画布均拒收，通过内置 image_gen 另画紧凑弯身的连贯动作；两张非透明背景候选另经 image_gen 重画透明输出。

全部原始透明 PNG、实际提示词、输入输出指纹、冻结参考与拒收缩略图／收据保留。混合原图仅阶段蓄力通过，其他片段已由完整新原画替换；支持参考使用已验收施法原图，参考链明确记录。所有源图只统一身体面积注册，保留原帧数、帧率、循环、画布、待机／走路及其他未替换帧的像素与位置。

完整动作最大邻帧变化 0.4485、体量比 0.999–1.001。原先 11 个大小异常全部消除，新校正偏差最多 5.6%。逐帧前后图、半速动画、完整动作指标及修复报告见 artifacts/creature_redraw_batch18/。

24 项工具守卫、全部登记重建、46 角色校正表新鲜度、44 段共 99 个尺寸异常修复复核、10,892 帧比例审计、合同 lint 及台账格式通过。有效清单累计完成 109/261 段、当前 1467 张原画，余 152 段继续分批；步态返工 224 张另计，通用守卫无暂缓项。

## 2026-11-12：第十七批索引书记六段动作重绘（V02 素材重绘）

完成索引书记普通攻击、普通蓄力／收招、索引印记及其蓄力／收招六段，共 97 张新原画。原蓄力反复抬笔／落笔，改为完整 24 帧连续动作；两段局部收招体量或邻帧衔接仍不合格，也改为完整 24 帧。举笔越界、格边不透明的候选均拒收，通过内置 image_gen 再画；原始透明 PNG、实际提示词、输入输出指纹、冻结参考与拒收收据保留。

完整片段最大邻帧变化 0.4935，体量比 0.997–1.000；原先 16 个大小异常全部修复，新校正偏差最多 6.6%。统一源图面积注册，原时钟、画布、已交付待机／走路及其他保留帧逐像素、位置核对一致。部分接受的混合参考板分别记录保留与拒收片段。

前后逐帧图、半速动画、完整片段指标及修复报告见 artifacts/creature_redraw_batch17/。24 项工具守卫、全体登记重建、46 角色校正表新鲜度、36 段共 88 个尺寸异常修复复核、10,892 帧比例审计、合同 lint 与台账格式验证通过。

有效清单累计完成 101/261 段、当前 1297 张原画，剩余 160 段继续分批。步态返工 224 张另计，通用守卫没有历史暂缓项。

## 2026-11-12：第十六批孢铃匠四段动作重绘（V02 素材重绘）

按有效清单及相邻帧，重画孢铃匠特殊蓄力、特殊收招、普通攻击与普通蓄力，共 4 段 42 张。首版特殊蓄力突然伏低、普通蓄力抬钟硬切均拒收，使用内置 image_gen 另画站立及举钟中间姿态后通过。原始透明图、实际提示词、输入输出指纹、冻结参考配方及拒收收据保留。

完整片段最大邻帧变化 0.4917，体量比 0.984–1.029；原先 13 个大小异常全部修复，新校正偏差不超过 8.0%。每张源图保持统一身体面积注册比例，保留帧逐像素、位置核对一致，原帧数、帧率、循环、画布及已交付待机／移动继承。

逐帧前后图、半速动画与修复报告位于 artifacts/creature_redraw_batch16/。24 项工具守卫、全体登记原画重建、46 角色校正表新鲜度、30 段共 72 个尺寸异常修复、10,892 帧比例审计、合同 lint 与台账格式验证通过。

有效清单累计 95/261 段、当前 1200 张原画，剩余 166 段继续分批。步态返工 224 张另计，通用守卫无历史暂缓项。

## 2026-11-12：第十五批沉锤匠九段动作重绘（V02 素材重绘）

按有效清单完成沉锤匠重击、普通攻击、阶段动作、施法、蓄力及收招，共 9 段、138 张新原画。混合参考板的局部重击、普通蓄力、阶段蓄力与普通攻击仍有体量或邻帧跳变，拒收后改为四段完整 24 帧重绘。其余五段按清单及邻帧局部交付；全部原帧数、帧率、循环与画布保持。

内置 image_gen 原始透明 PNG、实际提示词、输入输出指纹、可重建冻结参考和拒收缩略图／收据均保留。同一原图仍只作统一身体面积注册，不生成姿势或逐帧调大小。完整动作最大邻帧变化 0.4882、体量比 0.998–1.014；原先 21 个尺寸异常帧全部消除，新校正偏差最多 3.3%。其他保留帧逐帧核对像素及位置一致。

前后逐帧图、半速动画、完整片段指标及修复报告在 artifacts/creature_redraw_batch15/。24 项工具守卫、全体原画重建核对、46 角色校正表新鲜度、26 段共 59 个尺寸异常修复复核、10,892 帧比例审计、合同 lint 和台账格式验证通过。

累计交付 91/261 段、当前 1158 张原画，余 170 段继续分批。步态返工 224 张另计，通用步态守卫当前没有历史暂缓项。

## 2026-11-12：通路提示不再被角色挡住；清掉英文后备文字（U01／W02）

六区实机截图巡查发现两处：

- 通路招牌靠近后出现的“F · 通行：……”文字和招牌画在同一层（在角色后面），玩家或 NPC 站在招牌前时文字被挡掉一半（盐白书库盐晶门厅、黑曜哨站、王冠前厅都能看到）。招牌仍在角色后面，按键和文字改画到钟龛、人物提示所在的前景层。
- 没写 `label` 的拾取物（三至六区 7 件可选收集品）拾取时横幅显示英文“Collected.”；区域出口、存档点、拉杆、结局门、人物与首领名等 13 处后备文字也是英文。全部改为中文，`chinese_story` 新增检查：`main_level.gd` 里的横幅与名称后备文字不得以英文开头。

验证：`world_wayfinding`（新增招牌文字层级检查）、`chinese_story`、`interaction_reach`、`ending_doors_beat`、`world_interaction_residency` 通过。

## 2026-11-12：走路片段“腿在动”打包守卫（V02）

`tools/creature_redraw_art.py` 对地面角色的走路片段新增下限：轮廓下方 35% 的相邻帧变化均值 ≥ 0.15，低于即拒绝打包，提示按迈步姿势重画。飞行与悬浮角色不适用。

守卫加入前已合并、低于下限的 11 段（排水蛭、苔铃幼虫、锈冠守卫、朝圣战车、回响幼虫、无声王冠核心 0.043–0.079；藤蔓爬虫、盐白契约判官、抹除执达员、廊道重卫、锈潜者 0.115–0.147）记在 `art_requests/creature_redraw_v1/stride_pending.json`，暂时放行。测试要求名单里的片段确实仍低于下限：重画通过后不删条目会失败，名单只能变短。

审查后将豁免绑定固定的 11 段及原 source SHA256，拒绝新增／改绑／重复名单项；新原画不能继承同角色的旧豁免。

工具测试 9 → 15 项；全部登记构建复核通过，图集与清单文件未改。出图要求见 `docs/research/20261112_redraw_walk_stride_request.md`。

## 2026-11-12：第十四批三种爬虫攻击动作局部重绘（V02 素材重绘）

按清单帧号及相邻帧，重画回响幼虫 5 段 32 张、藤蔓爬虫 4 段 25 张、排水蛭 3 段 30 张，共 12 段 87 张原画。使用内置 image_gen，保存原始透明 PNG、实际提示词、输入输出指纹与可重建参考配方。同一原图只使用统一身体面积注册比例，所有保留帧逐帧像素及位置一致，原帧数、帧率、循环与画布继承。

排水蛭前三版完整片段邻帧跳变超限，均拒收并保存缩略图、提示词和参考链。第四版由图像模型重画渐进姿态，完整动作最大邻帧变化 0.4861，体量比 0.984–1.022。其余两种最大邻帧变化 0.4162；本批原先 27 个尺寸异常帧重新量测后全部消除。

逐帧前后图、半速并排动画、完整片段指标和逐帧修复报告位于 artifacts/creature_redraw_batch14/。24 项工具守卫、全体原画重建核对、46 角色校正表新鲜度、17 段共 38 个大小修复帧复核、10,892 帧比例审计、合同 lint 及台账格式验证通过。

有效清单累计完成 82/261 段、当前 1020 张原画，余 179 段继续分批；#601 步态返工 224 张另计，通用步态守卫当前没有历史暂缓项。

## 2026-11-12：重画走路循环迈步量测与出图清单（V02）

量了 main 上 27 段地面角色重画走路循环的腿部轮廓变化。6 段低于 0.08（排水蛭、苔铃幼虫、锈冠守卫、朝圣战车、回响幼虫、无声王冠核心，共 128 张），画面上是一张静止图在平移；另有 5 段在 0.08–0.15，步幅偏小。清单、量法与出图要求见 `docs/research/20261112_redraw_walk_stride_request.md`。

这部分需要重新出图，程序无法补。建议走路片段增加“腿部变化 ≥ 0.15”的打包守卫。

## 2026-11-12：飞行角色翅膀按翅根摆动（V02）

重画后的悬浮／飞行循环大小稳定，但翅膀几乎不动（相邻帧轮廓变化只有原画的 12–39%），看起来像一张静止图在平移。蜡蜂、铃光虫、雨香炉微光、青铜蛾、召唤纸页、棘花微光、同位素辉光共 7 种 12 段，在角色着色器里让翅膀绕翅根摆动：翅根不动、越靠翅尖摆幅越大并略微滞后，下拍时翅面略收短。不改原画、不需出图；参数在 `godot/data/creature_wing_flap.json`（翅根、扇形范围、摆幅、每秒次数）。

没有登记的片段（前摇、攻击、收招、受击仍有原画翅膀姿势）和其他角色照原样绘制；摆动跟随游戏时间，顿帧时一起停。新专项 `enemy_wing_flap`：真实渲染下 12 段翅膀都在动、不画出原帧范围、不取到相邻帧、左右翻转一致、受击白闪覆盖移动后的翅膀，共 248 项；随 `creature-frame-fit`／`creature-redraw` 合同运行。

待人工看：各角色摆幅与频率的观感；坠铃虫及第九批新重画的移动片段合并后补登记。

## 2026-11-12：第十三批补齐五段步态复看（V02 素材重绘）

复看并重画藤蔓爬虫 16 帧、盐白契约判官 32 帧、抹除执达员 16 帧、廊道重卫 16 帧、锈潜者 16 帧，共 96 张替换原画。使用内置 image_gen，保留原始透明 PNG、实际提示词与输入输出指纹；廊道重卫首版步幅不足，拒收后再次绘制并保留缩略图和参考链收据。

腿部变化分别为 0.2251／0.2456／0.1842／0.2017／0.1866；最大轮廓面积比 1.100、接缝 0.1929、体量比 0.998–1.002。原时钟、画布保持，其他动作逐帧像素与位置一致。全部帧前后图、半速动画与核对数量位于 artifacts/creature_redraw_batch13/。

按 #602 的同一算法额外复测全部 29 段地面走路，未四舍五入的最小腿部变化 0.15126，全部达到 0.15。#601 的 6 段必改及 5 段复看共交付 224 张替换原画；通用守卫整合时可删除全部历史暂缓项。原 261 段清单仍完成 70 段、当前 933 张原画，后续继续处理 191 段动作。

同步已合并的通用步态守卫与局部重绘工具，共 24 项测试；已交付步态移出历史原图暂缓名单，本阶段余 0 条。保留飞翼专项、局部参考配方触发、修复复核与未四舍五入门槛。

## 2026-11-12：第十二批补齐六段必改步态（V02 素材重绘）

按 #601 返工锈冠守卫 32 帧、朝圣战车 16 帧、无声王冠核心 32 帧走路，共 80 张替换原画。内置 image_gen 原始透明 PNG、实际提示词、输入参考链与指纹均保留。步幅不足、披风面积漂移、格界贴边的候选拒收，只提交缩略图、收据与参考链的实际提示词。

腿部变化分别为 0.2290／0.1551／0.1744，轮廓面积最大比 1.097、首尾接缝最大 0.1602、体量比 1.000–1.002。原帧数、帧率、循环、画布保持；其他动作逐帧像素及位置与前批交付一致，报告记录核对数量。全部生产图集和逐帧校正表重新生成并复核。

前后全部帧对照、半速并排动画与指标见 artifacts/creature_redraw_batch12/。#601 必改六段累计完成 128 张替换原画，另外五段继续复看；原 261 段清单仍为 70 段、933 张当前原画，返工不重复增加计数。

同步已合并的通用步态守卫与局部重绘工具，共 24 项测试；已交付步态移出历史原图暂缓名单，本阶段余 5 条。保留飞翼专项、局部参考配方触发、修复复核与未四舍五入门槛。

## 2026-11-12：第十一批返工三种幼虫走路步态（V02 素材重绘）

按 #601 新清单，使用内置 image_gen 重画苔铃幼虫、排水蛭和回响幼虫的完整 16 帧走路，共 48 张替换原画；保存原始透明 PNG、实际提示词和指纹。苔铃幼虫首版腿部变化 0.131 未达到 0.15 门槛，拒收后另行绘制，缩略图和收据保留。

三种腿部变化从上一版的 0.0462／0.0433／0.0754 提升为 0.2156／0.1970／0.1956；完整轮廓面积最大比 1.107、首尾接缝最大 0.203、体量比 0.996–0.998。保留原帧数、帧率、循环、运行画布和其他已画动作。

对明确完成步态复审的登记启用下方 35% 固定区域的相邻轮廓变化守卫（下限 0.15），新增静止脚拒收和交替迈步检测测试，共 24 项。量测报告、前后逐帧图与半速动画位于 artifacts/creature_redraw_batch11/。新增步态清单 6 段必须返工中完成 3 段，另 5 段待复看；48 张替换原画不重复增加原 261 段清单的交付计数。

同步已合并的通用步态守卫与局部重绘工具，共 24 项测试；已交付步态移出历史原图暂缓名单，本阶段余 8 条。保留飞翼专项、局部参考配方触发、修复复核与未四舍五入门槛。

## 2026-11-12：清单第十批苔铃幼虫攻击帧重绘（V02 素材重绘）

按清单具体帧号，重画苔铃幼虫的撕咬、撕咬蓄力、撕咬收招、普通攻击、普通蓄力 5 段中的 29 张原画，包含标记帧及邻帧。内置 image_gen 原始 PNG、实际提示词、输入输出指纹、冻结参考姿态与校正支点均保留，可从配方精确重建参考图。

接入 #598 的面积注册：同一参考板对应的原帧中位身体面积决定整张图的统一比例，完整片段体量误差保持 4% 以内。增加局部登记、完整清单覆盖守卫、共享原图统一比例、保留帧与时钟检查。所有标记大小异常帧必须在新的生产图集重测后低于阈值；本批原先 11 帧异常全部消除，新校正偏差最多 5.5%。完整动作最大邻帧变化 0.4275，所有保留帧逐项等同基线，帧数、帧率与循环保持一致。附逐帧前后图、半速动画与逐帧修复报告。

24 项登记与原画守卫、全体登记构建复核、46 角色校正表新鲜度、尺寸修复复核、比例审计、合同 lint 与台账格式通过。累计 70/261 段、933 张，余 191 段继续分批。

整合 main 的历史原图绑定步态守卫与飞翼专项合同，保留局部参考配方触发、尺寸修复复核及全部已接收原画；门槛按未四舍五入值判断。

## 2026-11-12：重画片段与原动作身体大小对齐（V02）

已合并的 57 段重画（待机／移动）按高度对齐原画，同样高度下翅膀、披风、武器更宽，身体面积比被替换的原片段大：41 段地面与 16 段飞行片段中位数约 1.16 倍，最大 1.52 倍（召唤纸页移动）。没重画的前摇、攻击、受击仍是原大小，切换动作时角色忽大忽小。

`tools/creature_redraw_art.py` 改为按被替换片段的中位身体面积定整张图比例，仍是整张统一缩放，不逐帧调整、不改原画；重建全部 57 段，面积比 0.997–1.005。新增守卫：面积比偏离 4% 以上拒绝打包；工具测试 9 项。46 角色逐帧校正表随图集重算。

验证：登记构建复核、校正表新鲜度、比例一致性审计、原生动作与受击专项通过。之后各批重画自动按同一规则对齐。

## 2026-11-12：清单第九批补齐待机与移动（V02 素材重绘）

索引书记、灰旗小鬼移动／待机，盐白裁判待机，以及棘花微光、同位素辉光、坠铃虫飞行移动，共 8 段、112 张。内置 image_gen 绘制原始 PNG、实际提示词、输入输出指纹留档，沿用整张统一缩放、地面落脚或格内悬浮注册，保留原帧数、帧率、循环和画布。

全部原画唯一，最大面积比例 1.105、循环接缝 0.1515、轮廓变化／平移 2px 比 1.211。重测六个角色校正表，附逐帧图、半速前后动画和指标。全体登记构建复核、6 项守卫、46 角色校正表新鲜度、比例审计、合同 lint 和台账格式通过。

有效清单累计完成 65/261 段、904 张，覆盖全部标记待机／移动片段及 60 段整段重绘建议。其余 196 段攻击、蓄力、收招等继续按标出的具体帧号重绘与复核。

## 2026-11-12：清单第八批八种悬浮角色待机（V02 素材重绘）

蜡蜂、铃光虫、青铜蛾、雨香炉微光、同位素辉光、召唤纸页、延迟之影和棘花微光各 8 张待机，共 64 张，保留已经交付的移动及其他生产动作。内置 image_gen 原始图、实际提示词与指纹保留，只作整张统一缩放和格内坐标注册，继承原帧数、帧率、循环、画布及节点参数。

铃光虫首版背景被透明边缘守卫拒收，通过 image_gen 再次重绘为干净透明版本；拒收缩略图、指纹及编辑输入链均可复核。8 段最大面积比例 1.04、接缝 0.0782、轮廓变化／平移 2px 比 1.298，所有原画唯一。

全部登记构建复核、6 项守卫、46 角色校正表新鲜度、比例审计、合同 lint 和台账格式通过，附逐帧对比与半速动画。有效清单累计完成 57/261 段、792 张，余 204 段继续分批。

## 2026-11-12：清单第七批八种角色飞行重绘（V02 素材重绘）

青铜蛾、铃光虫、蜡蜂、相位审查者、召唤纸页、回响契约书记、雨香炉微光和延迟之影各 16 张飞行原画，共 128 张。内置 image_gen 原始 PNG、实际提示词与指纹保留；原帧数、帧率、循环、画布和节点参数继承。

新增按格内坐标注册悬浮角色，保留原画的垂直位移与翼部变化；所有片段仅整张统一缩放。增加半透明背景边缘守卫及实际回归，登记守卫共 6 项。铃光虫雾状背景、蜡蜂与延迟之影面积漂移、召唤纸页越出画布的首版均拒收重画并保存缩略图／收据。

最大面积比例 1.099、接缝 0.1903、轮廓变化／平移比 1.406，所有原画唯一。全部登记构建复核、校正表新鲜度、比例审计、6 项守卫、合同 lint 及台账格式检查通过，附逐帧图与半速对比动画。有效清单累计 49/261 段、728 张，剩余 212 段继续分批。

## 2026-11-11：清单第六批地面角色移动与待机重绘（V02 素材重绘）

回响幼虫、黑曜铃轮移动各 16 张，以及铃根侍僧、回响幼虫、朝圣战车、回响棘卫、阀门爬虫待机各 8 张，共 7 段 72 张。实际内置 image_gen 原始 PNG、提示词与指纹可复核，整张统一缩放、注册、打包，原帧数、帧率、循环和生产画布保留；已有重绘片段继续继承。

最大面积比例 1.049、首尾接缝 0.1065、轮廓变化／平移 2px 比 1.205，所有选中原画唯一。重测六个角色的校正表，附逐帧前后图、半速动画和指标。

全体登记构建复核、登记守卫、46 角色校正表新鲜度、比例审计、合同 lint 和台账格式验证通过。有效清单累计完成 41/261 段、600 张，剩余 220 段继续分批。

## 2026-11-11：清单第五批八种角色移动重绘（V02 素材重绘）

管道投手、花粉琴师、铃根侍僧、跪姿弩手、朝圣战车、静默号手、回响棘卫、阀门爬虫各重画 16 张移动原画，共 128 张。保持持管、抱琴、低姿持弩、多足爬行等各自形态，所有素材由内置 image_gen 绘制并保存实际原始 PNG、提示词和指纹。整张统一注册与打包；生产帧数、循环、画布、帧率及节点参数保留。

8 段均为唯一原画，最大首尾接缝 0.1241，面积比例最高 1.104，轮廓变化／平移 2px 比最高 1.747。新增生产图层与重新测量的校正表，附逐帧前后图和半速动画。

全体登记构建复核、46 角色校正表新鲜度、比例审计、登记守卫、合同 lint 与台账格式检查通过。有效清单累计 34/261 段、528 张，剩余 227 段继续分批。

## 2026-11-11：V02 怪物重绘第四批：八段待机

- 重绘苔铃幼虫、根笼猎手、孢铃匠、锈潜者、藤蔓爬虫、齿轮哨卫、排水蛭、抹除执达员各 8 张待机，共 64 张；继承已经交付的走路及所有生产动作。
- 保留实际 image_gen 原始 PNG、提示词、SHA256 和完整逐帧登记；统一整张缩放与落脚注册，原帧数、帧率、循环和画布保留。
- 复核唯一原画、轮廓连续性、面积漂移和循环接缝；重测角色校正表，附逐帧前后图与半速动画。
- 261 项有效清单累计 26 段、400 张，尚余 235 段；逐项记录见 progress.json。

## 2026-11-11：清单第三批八种地面角色移动重绘（V02 素材重绘）

水轮骑士、盐书螨、藤蔓爬虫、黑曜枪兵、廊道重甲、齿轮哨卫、排水蛭、抹除执达员，各 16 张走路／爬行原画，共 128 张。内置 image_gen 生成，原始 PNG、实际提示词和指纹保留。全部登记片段可从选中原始图重复裁切、统一注册、打包；帧数、循环、时长和固定 rig 不变，校正表重新测量。

增加循环接缝 0.25 门槛，黑曜枪兵两版接缝 0.3083／0.2559 拒收，第三版降为 0.1658；拒收只保存缩略图与收据。本批最大接缝 0.2051，面积比例不超过 1.082，轮廓变化／平移比不超过 1.838；每段 16 张像素均唯一。另增加登记目录缺失、重复片段与帧数篡改的失败回归，避免部分检出时零交付被误报通过。

本地：3 项登记回归、全体登记素材构建复核、46 角色校正表新鲜度、10892 帧比例审计和合同 lint 通过。附逐帧图和半速前后动画；原生完整运行由 CI 覆盖。新增 progress.json 固定 #588 修订的 261 项清单，以角色／片段名记录；累计 18 项、336 张，剩余 243 项。

## 2026-11-11：清单第二批八种怪物走路整段重画（V02 素材重绘）

盐白裁判、静冠核心、孢铃匠、根笼猎手、苔铃幼虫、蜡枪兵、纸页决斗者、锈潜者，共 8 段、160 张新的逐帧原画。使用内置 image_gen，实际提示词、原始透明 PNG 与 SHA256 入库；纸页决斗者第一版面积比例 1.157 超过 1.15 门槛被拒，保留缩略图／收据，重新出图后为 1.105。帧数、帧率、循环、画布与偏移不变，旧生产图层保留，新图层只替换登记片段。苔铃幼虫继承已有转身／急停图层。

本批轮廓变化／平移 2px 比值为 0.828–1.866（均低于 3）；每个片段像素均唯一，最大相邻轮廓变化低于 0.5，面积比例不超过 1.15。原始生成图可重复裁切及打包，8 种角色校正表按新图集重测。合同校验所有登记交付；过渡首帧回归使用实例私有的非单位缩放探针，不再要求正式走路原画必须有大小错误。

附 artifacts/creature_redraw_batch02/ 逐帧前后图、半速并排动画和指标。本批本地构建／复核、比例审计、校正表新鲜度与合同 lint 通过；真实运行由原生 CI 覆盖。累计 10/284 段、208 张，其余 274 段待逐项重绘及人工复核。

## 2026-11-11：逐帧大小校正的集成与审查修复（V02 审查）

合入苔铃幼虫转身／急停图层后解决运行时冲突并重新测量该角色。专项从全量 DEFAULT_SUITES 移到路径过滤的 creature-frame-fit 合同；输入指纹同时覆盖实际图集内容，固定不动的 stationary 怪物改为脚底支点，其余既有缩放测量保持不变。统一工具与运行时的图层优先级，并验证翻转和过渡完成后刷新支点。

本地：图层顺序、原位改图检测、固定支点 3 项、自测、46 角色新鲜度、回归运行器（Windows 可运行项）及合同 lint 通过。合同解析／选择／仓库 6 项通过；依赖 shell／符号链接权限的项由 Linux CI 运行，本机无符号链接权限。运行时真实 GL 由新增合同覆盖。

## 2026-11-11：重画清单首批锈冠守卫待机与走路（V02 素材重绘）

对应重画清单第 1、3 项，内置 image_gen 新绘待机 16 张、走路 32 张，原始生成图、实际提示词、输入／输出 SHA256 均保留；贴边首版拒收，只提交缩略图与收据。新增可重复裁切、整张统一注册和打包工具，明确登记两个替换片段，保留旧画及全部动作帧数／时长／画布／偏移。运行时、身体校正与素材审计使用相同的重绘图层优先级，校正表按新图集重新测量。

本地：48 张独特图像、待机与走路平均轮廓变化分别从 0.276／0.316 降至 0.0492／0.0548；闭环接缝 0.0694／0.0985；整段轮廓变化与平移 2px 比值 0.701／0.780，低于清单门槛。全体 10892 帧比例审计零异常；构建复核、46 角色校正表新鲜度、图层顺序测试、回归运行器与合同 lint 通过。新增路径过滤合同覆盖 v8、v7、扩展动作、身体校正、移动过渡及受击的原生运行。

本批仅完成 2/284 段；其余 282 段仍待按清单逐项重绘和人工复核。

## 2026-11-11：怪物动作重画清单（V02）

此前没有一份“哪些帧需要重画”的具体清单，只有动作有无的盘点和整段的顺滑度统计。

- `tools/build_creature_redraw_list.py`（只出报告，不影响游戏和 CI）：按游戏实际读取的图层逐片段标出三类问题。大小：身体比前后帧大或小 8% 以上的帧（取自 `frame_fit.json`）；跳帧：相邻两帧一半以上轮廓被替换的位置；整段重画：待机、走路的轮廓平均变化达到整体平移 2px 的 3 倍以上。
- 首版共标记 284 段。审查后按原画角色实际配置与阶段路由，排除不播放的受击及旧 charge／travel 循环；当前 46 种怪物共标记 261 段，大小不一致 392 帧，跳帧 347 处，待机／走路整段重画 60 段。清单见 `docs/research/20261111_creature_redraw_list.md` 和同名 `.json`，优先 24 段附逐帧图。轮廓指标明确为 shader 校正前的原画空间，可能与大小标记重复，不代表最终游戏画面。
- 排序是估算：六章生成点数量（章节越早越靠前，Boss 按 6 个小怪计）× 片段出现频率 × 问题多少，不是实际游玩统计。跳帧阈值与 `audit_animation_smoothness.py` 相同，会把本来就大幅度的挥击也算进去，重画前要人工看一眼对照图。

集成 #586 与 #587 后重新生成，苔铃幼虫对应实际使用的过渡图层。工具同时核验清单／图集指纹与帧数；输出目录仅清理登记且仍匹配已知角色片段的自有文件，保留其他 JPEG，并支持仓库外路径。7 项安全／新鲜度／路由／动态数量回归和纯 Python 合同已加入。

## 2026-11-11：怪物动作逐帧身体大小校正（V02 动作卡顿）

怪物动作看起来卡顿的一个直接原因是相邻两帧的身体大小不一样：帧是逐张生成的，同一个身体在相邻帧之间忽大忽小，最多相差约 15%；v8 补帧又按两端帧的面积定大小，把这种跳动原样带了进去。画布、脚底位置和帧率此前都已对齐，问题只在身体大小。

- `tools/build_creature_frame_fit.py`：把每帧的轮廓叠到前后帧上，找出重合最好的缩放比，按动画片段联立求出每帧的身体大小，只校正相对片段缓慢趋势的跳动（立起、蜷缩这类持续几帧的姿势变化保留），校正幅度限制在 0.87–1.15，小于 2.5% 的不动。结果写入每种怪物目录下的 `frame_fit.json`（46 个文件共约 200 KB），不改任何原画、图集和清单。
- 46 种怪物（含 6 个 Boss）实际播放的 10,026 帧里，4,497 帧得到校正，其中 1,127 帧超过 6%。抽 4 种怪物校正后重新测量：超过 6% 的从 102 帧降到 5 帧，超过 2.5% 的从 422 帧降到 76 帧。
- 姿势差别很大的帧（长矛从竖举挥到平举这类）轮廓重合度低，量出来的大小不可靠：与相邻帧重合度 0.5 以下不校正，0.7 以上才允许校正到上限，中间按比例放开。触到上限的帧因此从 49 帧降到 14 帧，逐一看过的都是明显画大或画小的帧。
- 运行时在 `hit_flash.gdshader` 的顶点阶段按帧缩放，地面怪物以脚底为支点，飞行怪物以身体中心为支点；节点自身的缩放和位置不变，受击不缩放等既有检查照常通过。`frame_fit.json` 只在与当前读取的图层清单同名时生效，换了图层会自动停用。
- 新增 Godot 专项 `enemy_frame_fit`（433 项：46 种怪物的表与实际动画一致、朝向翻转时支点镜像、受击后校正保留；真实 GL 下 8 种地面怪物的画面高度按校正值变化、脚底行不动）。`motion-scale-consistency` 工作流加入工具自测和 `--check`（原画清单变了而没重新测量就失败）。
- 本地真实 GL 回归：`enemy_frame_fit`、`enemy_hit_feedback` 611 项、`expanded_character_motion` 15,252 项、`character_motion_v8` 40,803 项、`combat_motion_v7` 18,610 项、`boss_behavior` 918 项、`enemy_combat_continuity` 145 项、`enemy_hurtbox_fit` 1,297 项通过。
- 没有解决的部分：每帧线条和细节都是重新画的（相邻帧轮廓变化中位数仍约 0.3，整体平移 2px 只有 0.09），这只能靠重画；校正是按轮廓估的，所以对姿势差别大的帧少校正或不校正。怪物贴图没有 mipmap 这一点用采样模拟核对过：在 720p 和 1080p 的实际绘制比例下，加 mipmap 与现在的误差差不多，不是卡顿来源，没有改。抽查 8 个 NPC 的 96 帧只有 1 帧超过 6%，NPC 没有这个问题。实际观感仍需人工在游戏里确认。

对照图（`.jpg` 上排校正前、下排校正后；`.webp` 是半速播放的左右对比动画）：`artifacts/creature_frame_fit_20261111/`。

## 2026-11-10：苔铃幼虫转身与急停原画样板（V02 动作补全）

新增 `moss_larva` 转身、急停各 6 张实际绘制原画，保留 332×241 固定画布及原有缩放、偏移；新扩展完整引用既有核心动作。生产实例衔接上一刻可见姿势，完成转身后切换朝向；急停由实际位移停止触发，攻击、相变、死亡保持优先级，受击闪白与击退不改变角色尺寸。

两版定位标记不合格的急停候选拒收，保留缩略图与收据；选中原始生成图、实际提示词、输入哈希及 12 张注册原画可从头校验。继续使用原有洋葱皮、颜色、脚底位置及 1.5 倍邻帧面积门槛，未放宽门槛。

本地真实 GL 动作专项 64 项、截图验收 76 项通过；46 个角色核心动作 41489 项、AI 42 项、战斗衔接 145 项、受击反馈 611 项通过；10892 个帧引用比例异常为零；40 种小怪、6 位 Boss、25 位 NPC 共 4120 个生产依赖闭包资源无缺失。原画构建 5 项和洋葱皮 13 项测试通过。合同 lint 通过；Windows 本地合同解析/选择/仓库 10 项通过，6 项 shell/符号链接执行测试交 Linux CI 验证，本机缺少创建符号链接权限。

这是 1/46 角色的移动衔接样板，其他角色及 NPC 其余交互、攻击节奏、探索回报、全路线和结局、性能场景检查、54 处历史备用生成地图恢复点碰撞仍按队列逐项推进。关卡陷阱保持移除，玩家战具保留。

## 2026-11-10：撤除六章关卡陷阱并核对实际素材依赖（V01 C01）

- 清空六章 44 处手工陷阱与生成配置 140 处陷阱，当前 Soulbox 蓝图及规格镜像同步清空；运行工厂、画面、接触伤害和地刺反弹入口退役，地图与素材生成器不再恢复旧陷阱。
- 删除两套旧目录中 16 张陷阱 PNG 及导入描述共 32 个文件，包括用户截图对应的紫色地刺。地图文案同步更新。玩家战具与角色攻击沿用原机制。
- 静靴与防潮线结保留物品、任务、存档身份和互斥组关系，改为装备时提高 5% 地面移动速度；配装预览与说明同步更新。
- 核对 40 种小怪、6 位章节 Boss、25 位 NPC 的实际原画选择、攻击阶段、图集裁切和逻辑画布，资源闭包检查具体路径与 LFS 加载；动态模板单列。旧敌人核对器默认改为当前生产路径，历史布局检查保留为 `--legacy`。
- 新增陷阱无生成、地图再生成和依赖缺失反例测试及共享 CI 合同。最终检查与来源指纹见 `artifacts/trap_free_world_v1/validation/summary.json`；实际 GL 截图与方法边界见同目录 README。未将程序检查及入口截图表述为自然通关或帧率证明。
- 全量 CI 发现归途结旧断言仍排斥已退役陷阱地面，改为验证该处永久地面可记录安全点；原 9 项真实物理支撑检查保留，并加入撤陷阱专项，避免旧危险区逻辑回流。

## 2026-11-10：CI 合同整合与安全工作树清理（T05）

将已合并的动作补帧、受击反馈和工匠零件规则整合进 CI 合同分支，保留移动后的动作专项入口及其新增检查。

修复可选清理工具把含未跟踪新文件的工作树判为可删的问题：检查全部未跟踪文件，去掉强制删除，删除时再次由 Git 检查，关闭但未合并的 PR 与无法确认是否已推送的提交均保留。无法查询 Git 进程时保留临时包和锁。

六项真实临时 Git 仓库回归覆盖未跟踪源文件、检查后新建文件、未合并分支、无上游的本地提交及正常清理；不对用户工作树执行清理。

## 2026-11-10：CI 合并为共享合同运行器，加防膨胀门槛（T05 CI）

一次普通推送原本触发 49 个 workflow、55 个任务，合计约 279 分钟机时，其中 172 个 workflow 各自下载 Godot、拉 LFS、导入项目。主回归分片中只要前面一步失败，后面的 Godot 套件就被跳过，问题要修一层才冒一层。

- 165 个专项 workflow 原样移到 `.github/contracts/`，改由 `contracts.yml` 按各自原有的路径过滤挑选。用 4 个历史 PR 的改动文件核对，挑选结果和当时实际触发的完全一致。每个分片只装一次 Godot、拉一次 LFS（另有 main 上保存的缓存）、导入一次项目；同一分片里重复的 `npm test` 等命令只跑一次；单份合同失败不中断其他合同，最后统一汇总。
- 主回归各测试步骤加 `if: !cancelled()`，前一步失败后仍继续执行，一次推送暴露全部问题；其余 PR workflow 均配置新推送取消旧运行。
- 新增 `ci-hygiene.yml`：禁止新增自行安装 Godot 的 workflow（应写成合同）；PR 新增的非 LFS 二进制文件单个不超过 8 MiB、合计不超过 60 MiB，超出需维护者加 `large-assets` 标签。规则写入 `AGENTS.md` / `CLAUDE.md`。
- 本地清理：删除中断 fetch 残留的约 3.5 GB 临时包和 11 个已合并的工作树，磁盘剩余从 5 GB 增至 35 GB；新增 `tools/prune_local_worktrees.py`（默认只列出）。

## 2026-11-10：NPC 交谈状态、动态头像与原创虫语（V02／S02）

25 位 NPC 的已有 400 帧原画接入待机／招呼／发声／聆听；对话头像跟随同一原画，以固定裁切窗口显示动作。真实声音结束后停止交谈动作，玩家可安静阅读；身体根变换与头像尺寸不随状态改变。

原创虫语“绯鸣”采用用户选择的口语式含混呢喃，25 套角色音色各六段短句，共 150 段可重建 PCM WAV；制作输入与逐段 SHA-256 入库。继续使用 SFXWorld 总线、音效音量和全局声部预算；重复回调不重播，快速跳句、换人、关闭、角色卸载均清理对应发声，旧章节分支也接入声音，史迹阅读保持静默。

原生专项 251 项、原有 NPC 专项 244 项、五套相关原生回归、五项声音离线测试及 `npm test` 通过。实际混音、三位角色的三个状态截图与试听见[报告](../report/20261110_npc_conversation_voices.md)。本次复用既有原画，不声称新增手绘动作，也不替代自然交谈、主观实听和完整流程验收。

CI 兼容修正：界面宿主缺少音频导演／玩家时安全跳过依赖，虫语脚本仅在交谈时加载，保持独立音频组件可隔离运行。阅读会话 355 项、音量保存 99 项、房间混响 182 项、调度隔离 11 项及 NPC 声音 251 项复核通过。

## 2026-11-10：洋葱皮补帧流程与生成补帧比例门槛（V02 全动作比例一致性）

#580 的 v8 补帧按两端剪影高度猜缩放，伏低、蓄力帧被放大，倒地帧中间站起的那帧被缩小：有 222 帧的主体面积超出相邻帧的 0.67–1.5 倍。

- `tools/motion_onion.py`：按角色固定倍率出洋葱皮画布（前后姿势按运行时位置摆放，加地面线和四角定位标记）。生成图靠定位标记映射回运行时坐标，不再估算缩放；逐帧检查面积、着地、站位、颜色、越界和照抄，不合格只重画那几帧；构建 `motion_onion_manifest.json`（插入或替换 v8 中间帧），并输出翻页预览。
- `tools/audit_motion_scale_consistency.py`：生成补帧层的比例门槛，用 #580 的蜡蜂 v8 数据试跑，196 帧拦下 16 帧；main 现有层 0 拦截，26 处离群只报告。
- 运行时优先读取 `motion_onion_manifest.json`；新增 CI `motion-scale-consistency`。本次只交付流程，没有新出图，实际补帧仍需 image_gen 生成并经人工翻页验收。

审查修正：替换 v8 中间帧时，按对称透明留白换算画布坐标，保持左右朝向的位置；保留的原姿势若不匹配出图参照则拒绝构建。两项回归已先复现问题再验证修复，流程测试现为 13 项。上文的 222／16 处统计属于旧版 `dba405b4`；#580 的 `3aab2894` 经新门槛检查为 10,878 帧、0 处失败。

## 2026-11-10：战斗铭饰槽与线技槽也改由工匠制作（E04）

按 11-09 用户确认的设计调整，沿用“行旅承力扣”的做法：

- 三枚契印的第三个战斗铭饰槽现在需要“战斗承力扣”。由织线学徒制作，图样为渠影爪痕，材料是湿锈甲片 ×3。
- 三枚契印的第二个线技槽现在需要“线技绕轴”。由蜂蜡商人制作，图样为蜂蜡余响，材料是花粉蜂蜡 ×3。
- 两个槽原来只要修好契印机制就开，现在机制和零件都要有。两件零件只收材料、不收碎钱（经济审计不变：收入 2840，支出 1880）。工匠页面不再显示“制作费用：0 碎钱”。
- 存档兼容：构筑存档新增 `part_rules` 字段（当前为 2）。
  - 没有这个字段的旧存档，只要修好过任一契印机制，就自动获得两件零件，原有槽位和里面的装备不受影响。
  - 按新规则建立的存档不会白拿零件；未知的规则版本会被拒绝读取。
- 测试：
  - `artisan_crafts` 新增 6 项零件规则与迁移检查；
  - `seal_ui`、`seal_acceptance`、`build_system`、`seal_combat`、`seal_system`、`equipment_catalog_filter` 的测试数据按“已制作零件”补齐；
  - 上述套件，以及 `build_slots_ui`、`combat_input_events`、`skill_branches`、`save_recovery`、`combat_resource_cycle`、`seal_identity`、`craft_cart`、`pickup_ledger`、`ui_build_accessibility`、`audit_economy` 通过。

## 2026-11-09：工房加入永久成长奖励

按 11-09 用户确认的设计调整：20 个能力工房原来只给一条证物记录和 50–75 碎钱，现在每间再加一片永久容量碎片。

- 下劈、钟壳格挡、灯影相位、王冠共鸣这四种能力各有 3 间工房，共 12 间给“心结碎片”。四片编成一个心结，最大生命 +1，共 +3。
- 冲刺、攀壁、回声钩索、双线跃这四种能力各有 2 间工房，共 8 间给“纺锤碎片”。四段合成一个能量纺锤，绯线上限 +20，共 +40。
- 碎片放在领奖台上原来两件奖励的正中间，碎钱奖励保留，经济审计不变。旧存档里已领过奖的工房回访时，碎片仍在原地可以拾取。
- 规则：`build_catalog.json` 的永久成长项支持 `per`，`build_system.sync_progress` 只按凑齐的整套计入。拾取时提示进度（“心结碎片 2 / 4”），集满时提示“心结编成 · 最大生命 +1”。
- 生成器 `tools/build_world_upgrade.py` 重新生成 `world_routes.json`，两次生成结果逐字节一致。校验：
  - `validate_world_upgrade`、`workshop_layout_contract` 改为每间三件奖励、恰好一片碎片；
  - `permanent_capacity` 改为碎片按整套计入。
- 测试：`world_upgrade`（609 项）、`validate_world_upgrade`（11647 项）、`test_workshop_layout_contract`、`validate_world_routes`、`permanent_capacity`（含世界拾取与重启）、`ch06_workshop_experience`、`artisan_growth` 通过。

## 2026-11-09：窗口文字颜色并入界面主色（U01）

- 地图页标题与说明、巡礼愿板标题与正文、剧情横幅原来各自写死了接近但不相同的颜色（`e8ddc3`、`bda176`、`(0.86, 0.90, 0.84)` 等），统一改用界面的主色常量 `IVORY`／`GOLD`。
- 地图上表示状态的颜色保留不变：当前房间、已到访、未到访，以及危险图钉、遗留物标记，这些颜色本身承载信息。
- 旧版地图里当前房间的名称字号 13→14，并入字号表。
- 测试：`ui_world_integration`、`world_map`、`cartography`、`page_type_scale` 通过。

## 2026-11-09：#570 新动作去掉标签小字与连带的缩小（V02）

- 根因：`tools/build_combat_motion_v7.py` 的 `extract()` 会把参考图上每个小连通块都并到最近的身体里。生成图里模型照画的“PAIR n / phase / gap”标签小字因此被当成身体的一部分，导致：
  - 标签进了运行时图集，在画面上就是 Boss 和小怪脚下闪过的一行灰字；
  - 量出的身高把文字那一行也算进去，按身高缩放校准时整帧被缩小一圈，播放时一闪一闪地变小。
- 修复：只把身体包围框外 16 像素以内的小块并入身体。完全位于身体上方或下方、高 9 像素以内、面积 150 以内的字形小块，也视为标签丢弃。
  - 全部 46 种敌人逐个比对，只有标签和极小的碎点被丢弃，没有身体部件受影响。
- 用修好的工具重建了 9 种敌人的 v7 图集与清单：苔钟幼虫、水轮骑士、绯线执剪者、微光异体、回声荆棘哨卫、雨香灰灵、页刃斗士、蜡蜂、百钥守门人。两个 Boss 的行为动作清单也同步重建。
  - 其余 37 种只是 PNG 重新压缩、像素完全相同，已还原，不进提交。
  - `build_combat_motion_v7.py --check`、`build_boss_behavior_motion.py --check` 通过。
- 动作审查工具复测：
  - 带标签的帧 30 → 0；
  - 缩放跳变帧 40 → 27，剩下的多为起手下蹲等正常姿势；
  - 跳帧的动画段 95 → 84。

## 2026-11-09：自动弹出文字精简第三批（U01）

- 拾取剧情物品时的横幅由“拾获「X」——一整句铭文”改为“拾获「X」”。铭文本来就是行囊里该物品的描述，不再在画面上重复。
- 发现隐藏线索时不再同时弹出提示条和横幅两份同样的句子，只保留横幅：附近机关的提示条不会盖掉它。写入失败时仍用提示条说明。
- 追踪狩猎的两条提示缩短：
  - “X · 残迹齐了，去敲响猎物的余响钟。”→“X · 残迹已齐 · 去敲余响钟”；
  - “X · 猎物尚未显形，先循着渠影残迹。”→“X · 猎物未显形 · 先找残迹”。
- 路牌、互动提示（如“F · 通行：地名”）和能力门牌本来就是短标签，未改。
- 测试：`hidden_routes`（含隐藏线索与隐藏观察）、`ending_aftermath`、`optional_challenges` 通过。

## 2026-11-09：#570 合并后动作复测（V02）

- 审查工具改为和运行时一样，优先读取 `boss_behavior_manifest.json` 与 `combat_motion_v7_manifest.json`，整段播放的招式不再计入循环。复测结果：
  - 低于 8fps 的攻击阶段从 74 降为 0；
  - 2 帧循环从 94 降为 0；
  - 相邻帧轮廓“沸腾”基本未变。
- 新增“帧缺陷”检查，在新素材里发现两类问题：
  - 5 种敌人 12 段动画共 30 帧画进了参考图上的“PAIR / phase / gap”标签文字；
  - 40 帧缩放跳变，集中在下标 1、4、7、10。
- 报告新增“#570 合并后复测”一节，附示意图和修复建议；报告里的敌人名称改用游戏内正式名。

## 2026-11-09：页面常驻文字精简第二批（U01）

接续 11-07 第一批，处理行囊、设置、构筑、旅记页面上一直显示的说明句。规则不变：页面上只留短标签，解释放到悬停提示里。

| 位置 | 改前 | 改后 |
|---|---|---|
| 行囊底部提示 | W/S 查看 · 点击分类与物品 · Esc 返回 | W/S 查看 · Esc 返回 |
| 设置·改键标题 | 按键重映射 · 选择动作后按键、按钮或推动扳机 | 按键重映射（原说明移入悬停提示） |
| 设置·改键状态 | Esc 取消重映射；方向键 / 手柄十字键选择，确认键操作。 | 确认键改键 · Esc 取消 |
| 构筑底部提示 | 点击 / 确认键执行 · 方向键 / 手柄十字键选择 · Esc 返回 | 确认键执行 · Esc 返回 |
| 构筑·钟龛外标题 | 巡行配置 · 碎钱 N · 钟龛可调整四类装备并查看补给报价 | 巡行配置 · 碎钱 N |
| 构筑·钟龛外说明 | 离开钟龛时，行装只允许切换……蜂蜡商人。（两句） | 在钟龛调整装备；校习找织线学徒、雨铸匠或蜂蜡商人。 |
| 构筑·工匠标题 | 工匠 · 碎钱 N · 此处校习技能、改制战具；装备调整请回钟龛 | 工匠 · 碎钱 N · 校习技能 · 改制战具 |
| 构筑·战具说明 | 钟龛补给需碎钱与材料，可先查看报价；换装与恢复构筑不会补充次数。 | 补给需碎钱与材料；换装不会补充次数。 |
| 构筑·补给预览 | 补给预览 · 确认前不会扣除任何货币 | 补给预览 · 确认前不扣费 |
| 旅记默认说明 | 按分类查看主线、委托、证词、已击败敌人与结局；只显示旅途中已知的内容。 | 选择分类查看已知记录。 |
| 旅记计数 | 已知记录 N / M · 本分类未读 K · 阅读标记不推进任务 | 已知 N / M · 未读 K（完整含义移入悬停提示） |

测试：`artisan_crafts`、`build_slots_ui`、`input_settings_regression`、`settings_remap`、`page_type_scale`、`ui_text_order`、`ui_world_integration`、`journal_find`、`build_shortcut` 合约通过。

游玩中常弹出的提示条也缩短（存档写入失败等错误提示需要说明恢复方法，保留原文）：

| 情境 | 改前 | 改后 |
|---|---|---|
| 坠落回钟龛 | 坠落损失一格生命，绯线带你回到钟龛。能量保持当前值。 | 坠落 · 生命 -1 |
| 复生 | 绯线牵你回到了上一处钟龛。 | 回到钟龛 |
| 倒下留结 | 碎钱的一半留在归途结；再次倒下会替换旧结，能力与装备保留。 | 一半碎钱留在归途结 |
| 收回归途结 | 归途结已收回，遗留碎钱回到行囊。／钟声把归途结引了回来：收回N枚碎钱。 | 归途结已收回／归途结已引回 · 收回 N 碎钱 |
| 捷径接通 | 捷径已通（a/b）。钟门前可以先在钟龛休息。 | 捷径已通 · a/b |
| 捷径缺路标 | Shortcut needs N route marks. You have M.（英文） | 捷径需要 N 枚路标 · 现有 M |
| 钟门未开 | 钟门未应。先探索洞道并接通捷径拉杆。等 3 句 | 钟门未应 · 先接通捷径拉杆 等 |
| 清场 | 本区敌群已清，钟门前的道路开启。 | 本区敌群已清 · 钟门道路开启 |
| 守门者 | 守门者陨落。结局之门显现，按 F 抉择。／击败本章守门者后，前路才会开启。 | 守门者陨落 · 结局之门显现／需先击败守门者 |
| 试炼 | 离开试炼，余响钟复位；随时可以回来再敲。／归途重新开始，敌群与守门者已经归位。 | 离开试炼／重新开始 · 敌群已归位 |
| 练习 | 已练熟「X」：可找工匠选择校习方向。／课程完成。记录已保存，可在训练课程查看。 | 已练熟「X」· 找工匠选方向／课程完成 |

追加测试：`death_cache_placement`、`death_recovery_map`、`world_death_cache_flush`、`practice_curriculum`、`practice_coach`、`skill_branches`、`boss_trial`、`ending_doors_beat`、`first_court_experience`、`world_interaction_residency` 通过。

## 2026-11-09：CI 下载 Godot 改走带 token 的 API（T05）

- 11-08 到 11-09 期间，GitHub Releases 下载间歇性返回 504。GitHub 状态页的说明是：匿名访问激增导致超时。CI 用匿名 curl 下载，多个 PR 的 runtime、visual、desktop 等检查都在第一步失败。只把重试加长到约 2 分钟并不够，这个 PR 自己的检查就仍然失败。
- 170 个 workflow 的 Godot 下载改为先用 `gh release download`（带 `github.token`，走 API，不算匿名访问）。失败时退回原来的 curl，并把 curl 的重试加长到 `--retry 8 --retry-delay 15 --retry-all-errors`，原来没有重试的 10 处也一并加上。下载地址、校验值和后续步骤都不变，保留各文件原有换行。
- 发布构建用的 `tools/download_godot_release.py`：
  - 在提供 `GH_TOKEN` 时，第一次尝试同样走 `gh release download`；
  - 下载结果仍按官方 SHA512 校验，不符就退回原来的带重试 HTTP 下载；
  - `release-candidate.yml` 为这一步传入 token；
  - 新增 3 个单元测试。

## 2026-11-09：其余窗口字号并入字号表（U01）

- 不在字号表里的窗口字号改到最近的一档：
  - NPC 对话的说话人名 26→23（DISPLAY），按键提示 13→12；
  - 对话翻页按钮 13→14；
  - 手柄舒适度图例 13→12、模式按钮 13→14；
  - 旅途台结果按钮 15→14；
  - 委托板正文 13→14；
  - 地图图钉标记 19→18；
  - 区域读取提示 22→21。
- 章节通关横幅保留 30 号，作为字号表里的 `BANNER` 一档。
- 新增 `tools/test_ui_type_scale.py`，接入 `test:campaign`：扫描运行时脚本里写死的字号，不在字号表内即失败。画在世界里的文字（练习靶与战具说明、升降篮提示）列为例外并写明原因。
- `journey_window_layout` 的按钮基准字号检查同步改为 14。

## 2026-11-09：HUD 字号并入统一字号表（U01）

- World HUD 的文字改用 `ui_type_scale.gd` 的字号档，不再各写各的数字：
  - 战术卡名称、数量和底部操作提示由 11／13 号统一为 12 号（CAPTION）；
  - 绯线数值、契印状态、治疗提示、追踪目标和治疗结算行由 13 号改为 14 号（CONTROL）；
  - 生命数、Boss 名、页面快捷按钮 17 号，交互提示 18 号，货币 21 号，都对应已有档位；
  - 房间名保留 25 号，作为 HUD 专属一档（`HUD_PLACE`），只用于 HUD。
- 满血时隐藏左上角的治疗提示行（原来一直显示“生命已满”）。需要治疗、正在治疗、冷却、缺绯线时照常显示。
- `page_type_scale` 新增 HUD 检查：把提示、获得物、Boss 名、追踪目标、操作提示都填上常见最长文字，检查 HUD 文字都在字号表内、单行文字不超出控件，以及治疗行满血时隐藏、受伤时显示。`combat_resource_cycle` 的满血检查同步改为“治疗行隐藏”。

## 2026-11-08：主角与敌人动作流畅度调查（V02）

- 新增调查报告 `docs/report/20261108_v02_animation_smoothness.md`，对照《丝之歌》分析“动作不顺”的三层原因：
  - 物理 60 帧但未开物理插值，高刷新率屏幕上整体发抖；
  - 敌人阶段动画被均匀拉伸：恢复阶段中位数 8fps、最低 3.2fps（含关卡遭遇覆盖的时长），96 个蓄力/飞行循环中 94 个只有 2 帧；
  - 生成素材相邻帧轮廓整体重画：待机帧间变化是平移 2px 的 3 倍，504 段中 107 段有跳帧。
- 方案按成本分三级：P0 不画图（物理插值、关键姿势停顿、2 帧循环改为停住加抖动、走路随速度），P1 程序动画（挤压拉伸、拖影、二级动作、转身），P2 美术按时序表和一致性标准重出。
- 新增 `tools/audit_animation_smoothness.py`，按 `enemy_actor` 的选帧和拉伸规则复现上述指标，约 10 秒，可作为后续改动的对照基线；逐帧排列图在 `artifacts/animation_smoothness_20261108/`。
- 本次只有报告和工具，不改游戏行为。

## 2026-11-07：README 换上当前实机截图（T05）

- 首页“当前版本实机画面”换成 2026-11-07 重新截取的一组：在 main 加上文字精简第一批（#565）后，Godot 4.6.1 / `World.tscn`，1280 × 720。共 20 张：HUD、行囊、旅记、六个构筑分页、区域与世界地图、设定、练习工房、线技施放，以及六区起点各一张。图集页写明了与 10-15 那组相比的变化和复现命令；10-15 那组移进历史折叠区。
- `capture_readme_current.gd` 适配当前接口：
  - 构筑目录条目的 `unlock_flag` 改用 `get` 读取，并单独设置契印机制；
  - 自己等待 World 首次发布（软件 GL 要超过 15 秒）；
  - 改在固定 1280 × 720 的 SubViewport 渲染，本机窗口被限制到 1213px 宽时也不会缩放截图；
  - 新增六区起点截图。
- 怪物、Boss 与六章地图总览用 `render_current_gallery.py` 按当前数据重新渲染，已移出历史区，表中地区名改为现名（盐白书库、黑曜巡礼道），“实机”一列链接到新的六区截图。
- 进度图按完成清单重新生成（仍是 46 项都未最终验收，只更新了源文件校验和）。顶部补一段说明：剩下的主要是人工实机试玩、美术和设计决定。
- “常用验证”去掉两个已失效、也没接进 CI 的脚本：`validate_open_asset_policy.py`、`validate_itch_enemy_assets.py`。它们仍在要求已被替换的旧素材。
- 发布说明里手柄扳机的叫法改为游戏内一致的 L2 / R2，`test_player_guide_bindings` 同步调整。

## 2026-11-07：画面文字精简第一批（U01）

用户反馈游戏里的文字提示太多，“跟看小说一样”。这批先处理截图里最显眼的几处：画面上只留短标签，说明移到悬停提示或旅记手册。

- **练习工房**：
  - 六个技能练习台和四个战具练习傀儡的说明，从 24–67 字缩为“练习 · 名称”。
  - 进度行从“本次练习 n / m；独立有效施放，同次多段只计一次。”缩为“n / m”，另几种状态也各压到几个字。
  - 两个傀儡只隔 65–95px，原来两段说明叠成一团。现在各自居中在自己头上：技能练习在上，战具练习在下，互不遮挡。
  - 用法细节原本就在旅记的装备札记里。工房引导文字由 `build_world_upgrade.py` 重新生成，`test_workshop_layout_contract` 通过。
- **战具遭遇提示**：四条从 28–46 字缩为 10–12 字，例如“两敌并排，一罐炸两只”。
- **地图**：
  - 底栏只留图例和两个常用键。平移、缩放、返回等操作移到底栏的悬停提示里，并去掉末尾重复的“右键标记 · 上方按钮支持手柄”。
  - 图钉状态行默认只写“右键标记图钉”。
  - 顶部房间说明缩为“选择房间查看邻室”。
- **构筑页**：“分阶段训练课程”按钮原来压在摘要行文字上，已移到这一行右端，摘要行收窄到 860px。
- **验证**：通过 `practice_coach`、`cartography`、`world_map`、`page_type_scale`、`map_player_pins`、`build_slots_ui`、`world_upgrade`、`survey_map_knowledge`、`map_control_layout`、`practice_review`、`practice_curriculum`、`map_directory`、`map_group_framing`、`map_floor_labels`，以及 `npm test`、`npm run test:campaign`。新截图确认练习说明不再重叠，构筑页摘要行也不再被按钮遮住。

## 2026-11-07：T02 状态行补记已完成的旧旅途浏览（T02）

- T02 的下一交付仍列着“游戏内浏览旧旅途”。这项已在 10 月 26 日完成并合入，10 月 28 日又做了加固：设置里可以分页浏览旧旅途，只读核对归档内容，坏条目单独隔离，重开后会拒绝旧回调的结果。这部分由 `ledger-t02-archives` 工作流里的 `tools/run_journey_archive_contract.py` 在隔离项目中验证（`journey_archive_browser` 140 项、`world_reading_session` 355 项），在当前 main 上复跑通过。
- 已把它移到“当前证据”，下一交付只保留需要实机理解的损坏提示与恢复入口（T04）。

## 2026-11-07：任何能到的房间都能回到钟龛（W04）

- **审计**：新增 `tools/audit_stranding.py`，已接进 `npm run test:campaign`。它复用 `audit_shortcut_bypass` 的全世界房间图（区域连接、单向落差、能力门、拉杆捷径、世界传送口、工房奖励）。
  - **模型**：只持有能力组合 T 的玩家，所走的路线不能经过 T 以外能力的拾取房间，否则他已经捡起了那个能力。
  - **检查**：对每种能按某个顺序取得的 T（共 100 种），以及这样能到达的每个房间，要求从该房间出发（沿途可以捡起找到的能力）能回到某个钟龛。
  - 自检覆盖：单向坑底出口要靠未取得的能力时判为被困；出口能力就在坑里时不算被困；拾取房间挡在坑前时不算被困；坑里有拉杆能打开出路时不算被困。
- **发现并修正**：图里苔钟庭的钟髓密室（`bell_marrow_cell`）只有一条入口，就是从半钟平台用棘线下劈击穿地板，没有出口。所以即使八种能力全有，进去也出不来（96 种组合被判被困）。用正式关卡物理实测：
  - 不带任何能力，从坑底按左加跳就能走回钟楼攀道（`bell_ascent`）；
  - 在下劈地板完好时，从钟楼攀道的台阶向右也能直接走进密室。
  
  两个房间的范围本来就有重叠，图里漏了这条连接。已在 `demo_ch01_moss_bell_court.json` 补上 `bell_ascent ↔ bell_marrow_cell` 双向通路，之后审计结果为 0 处被困。`validate_world_routes`、`audit_shortcut_bypass`（256 种组合 0 次绕门）、章节校验照常通过。
- **排除的疑点**：黑曜巡礼道的缆降索道（`cable_descent` 往下到 `silent_gate`）是单向的：每层平台落差约 295px，而跳跃加二段跳理论上最高约 250px，确实爬不回去；`silent_gate` 唯一出口要灯影相位。不过所有通往索道的路都要经过灯影相位的拾取房间 `pilgrim_camp`，还要先通过本区守门者的门，所以不会出现“没有灯影相位就下了索道”的情况。
- **待定（交给设计）**：钟髓密室的侧面开口让“下劈击穿地板”不再是进入密室的唯一方式，这道能力门形同捷径。要么接受它只是从上方下来的捷径，要么封住侧面；但封住侧面就必须另开出口，否则坑底会真的变成死路。

## 2026-11-07：疗伤引导声正好覆盖整段引导（S02）

- **问题**：疗伤引导一直只用 `player_heal.ogg`，长 0.95 秒。三种契印的疗伤时长是 0.55／0.9／1.15 秒：承力缝最后 0.2 秒没有声音，快缝的引导声又比疗伤本身多响 0.4 秒。清单里早已生成的无缝循环 `player_bind_channel`（纺轮声、音高缓升）一直标为待接线。
- **修改**：疗伤开始时，在原有起手声下面加一层 `bind_channel` 循环（-12 dB），音高随引导进度从 0.92 升到 1.12。疗伤完成或被打断时立即停止。和蹬墙滑行循环一样，用常驻播放器加声部准入，区域回收后会重新载入音频流。清单该条目改为 `wired`。
- **验证**：`player_action_sfx_sync` 新增 4 项（共 28 项）：
  - 引导开始时循环在响；
  - 引导到一半时音高已经上升；
  - 疗伤完成时停止；
  - 被打断时停止。

  分别去掉完成时和打断时的停止逻辑，各有 1 项失败。`audio_retirement`（含玩家循环声回收）、`seal_identity`、`combat_resource_cycle`、`player_heal_art`、`melee_recovery` 照常通过。

## 2026-11-07：迟影回声、温室碎地与军阵冲锋接上章节音（S02）

- **迟影**：清单里 ch03 第 1 拍“迟影复写玩家动作”（玻璃摩擦与低音翻页）一直没接。迟影这种敌人实际放在无声王冠（ch06），它的 `shadow_echo` 正是复写动作的回声一击。现在这一招出手时叠上这段声音，瞬移 `shadow_blink` 照旧只有普通攻击声。按敌人种类判定，和盐白契约判官倒下时的章节音一样。
- **断弦温室碎地**：ch04 第 3 拍“断弦平台断裂”（断弦拨片与石屑落地）对应断弦温室里唯一一处棘线下劈可破地面（第三座下劈工房）。现在在断弦温室主题下击碎这类地面时，在碎裂声上叠这一层；其他区域和其他能力门不叠。做法和 ch04 下劈反弹叠木质裂声一致。
- **军阵冲锋**：ch05 第 3 拍“军阵冲锋”（低频步伐循环与旗杆震动）接在巡礼指挥官的冲锋（`vault`）前摇上。这是循环音，前摇转入出招、被打断或指挥官倒下时都由 `_stop_parade_layer` 立即停掉，不会一直响下去。指挥官的普通斩击不叠。
- **清单**：三条改为 `wired` 并写明出处；清单校验在改清单之前就报出了第一处不一致。
- **验证**：新套件 `region_beat_layers` 用真实敌人和正式关卡，探针只记录声音请求：
  - 迟影两招里只有回声一击叠声；
  - 断弦温室里下劈碎地叠 1 层、冲刺门不叠；苔钟庭两种门都不叠；
  - 指挥官冲锋前摇时步伐在响、出招即停，被打断后也不残留，普通斩击不叠。

  16 项全部通过。去掉迟影和碎地的接线后有 2 项失败；分别去掉出招时和打断时的停止逻辑，各有 1 项失败。`fragile_gate_crack`、`minor_enemy_skill_art` 照常通过。
- **未接**：花粉风、回声室展开、钟道启程／到站仍没有对应机制。

## 2026-11-07：结局门现形时响起结局门和声（S02）

- **问题**：清单里 ch06 第 3 拍“结局门”（钟声／断弦／绯线和声）早已生成，却一直没有触发点。最终 Boss 倒下后，三扇结局门是无声出现的。
- **修改**：`main_level._spawn_ending_gates(announce)` 在最终 Boss 倒下这条路径上传入 `true`，三扇门现形时播放一次这段和声。重访已完成的区域时，门照旧无声恢复。清单中该条目改为 `wired`，`implemented_in` 写明出处。上一批加的清单校验在改清单之前就报出了这处不一致。
- **验证**：新套件 `ending_doors_beat` 用正式 ch06 关卡，把关卡脚本换成只记录声音请求的探针子类，检查：
  - 最终 Boss 倒下前没有门，也没有和声；
  - 倒下后出现 3 扇门，和声响 1 次；
  - 再次触发倒下或生成请求，不会重播；
  - 重访恢复门时不响。

  7 项全部通过；去掉 `true` 后有 2 项失败。`ending_aftermath`、`narrative_closure` 照常通过。
- **旁注**：`audio_visual_validation.gd` 不在 CI 套件列表里，在 main 上也会在“start platform exists”处报错并卡住，是一个失效的旧套件，这次没有改它。

## 2026-11-07：锁住的装备槽写明怎么解锁（U02）

- **问题**：构筑页里，三枚契印各有 5 个槽位要求该契印的“契印机制”已唤醒（`requires_mechanism`）。比如开局就有的缝名契印，它的第二个战具槽、第二个技能槽等，要等“带回名字”委托完成才打开。槽位锁住时，提示只写“此槽位尚未解锁”，详情面板只写“该槽位尚未解锁，无法装备”，只有承力扣槽会说明要找工匠。玩家看不出这些槽要怎样才能打开。
- **修改**：`pilgrimage_interface._slot_unlock_hints` 统一给出锁住槽位的条件：
  - 缺少契印机制时，写“需要唤醒「契印名」的契印机制：该契印的来源说明”；
  - 缺少承力扣时，照旧写需要哪位工匠制作哪件部件。
  槽位按钮的提示和详情面板都用它。
- **验证**：`build_slots_ui` 新增三项检查：机制锁的提示写明条件、已开放的槽位不带条件、详情面板列出目标槽位的条件。回到修改前的界面代码，有 2 项失败。`ui_build_accessibility`、`build_slots`、`seal_ui` 照常通过。
- **手柄**：锁住的槽位按钮原先是禁用状态，手柄聚焦不到，也就看不到提示。现在改为可聚焦、可选中，画面上半透明并带 🔒。选中后详情面板列出解锁条件；这时目录里所有条目都不可装备，清空按钮也保持禁用，所以仍然装不进东西。`build_slots_ui` 检查了这一点。开启“仅可装入此槽”筛选后选中锁住的槽位，空结果提示下方仍会列出解锁条件；`seal_ui` 原先用“未禁用”判断槽位已解锁，改为看有没有 🔒。`dialog_dpad_focus`、`ui_build_accessibility`、`build_slots`、`ui_world_integration` 通过。

## 2026-11-07：发布包说明的键位与游戏默认绑定一致（T05）

- **问题**：发布包里的 `README.md` 由 `docs/RELEASE_PLAYER_GUIDE.md` 复制而来，它的“操作和设置”和游戏默认键位对不上。疗伤（H／鼠标右键）、冲刺（Shift）、上下瞄准（W／S）、行囊（Tab／I）、关闭界面（Esc），以及取得能力后的 Q／E／R 都没写；手柄一个键也没列。
- **修改**：重写这一段，列出全部默认键盘、鼠标和手柄绑定（含左摇杆移动／瞄准），并写明：
  - 疗伤会被哪些操作打断，快缝契印可以在空中疗伤；
  - 冲刺和钩索要取得对应能力后才能用。
- **守门**：新增 `tools/test_player_guide_bindings.py`，已接进 `npm run test:export`。它从注册默认键位的脚本里读出 22 个动作的 30 个键盘／鼠标绑定和 21 个手柄绑定（含摇杆），要求每个键都写在说明里命名该动作的分句中（按 ，；。（） 切分）。同一行里互换两个键也会失败，拉丁字母键按整词匹配，“E”不会误配“Esc”。改了默认键却没改说明就会失败；新增了带默认键的动作但测试不认识，也会失败。用旧说明运行，有 27 项失败。

## 2026-11-07：粒子节点须走战斗视觉预算（V04）

- **核对**：V04 的下一交付列着“其它粒子预算”。核对后，游戏运行时的脚本和场景里没有任何 `GPUParticles2D`／`CPUParticles2D` 节点，全部特效都是经 `combat_visual_policy.attach_secondary` 记账的 Node2D 装饰（总量 24、动作／状态／环境分项限额）。所以眼下不存在预算外的粒子。
- **守门**：新增 `tools/audit_particle_budget.py`，已接进 `npm run test:campaign`。它扫描 `godot/` 下全部运行时文件（脚本、场景、旅途功能、插件），只豁免 `*_validation.gd` 和 `godot/tests/`；场景文件不论叫什么名字都不豁免。规则：
  - 场景里不允许放粒子节点；
  - 脚本只能用 `var 名 := XParticles2D.new()` 构造粒子，注释、字符串和类型标注不算构造；
  - 这个变量必须交给 `attach_secondary` 记账；
  - 必须显式设置 `名.amount`，且不超过 24。预算按节点计 1 个单位，不看发射量，所以另加这条上限。

  自检覆盖了上面每一种情形。

## 2026-11-07：开伤害验证 Boss 战中的疗伤窗口（C02）

- **做法**：新套件 `boss_heal_windows`（前三区）和 `boss_heal_windows_late`（后三区），在正式 Boss 场地里让 Boss 按自己的 AI 正常进攻，伤害开启。玩家站在场地正面 260px 处，只要 Boss 不在出招判定中、它的攻击物离玩家都超过 300px，就开始疗伤；疗伤时挨打就按契印规则打断。每位 Boss 的两个阶段、每种契印各跑 30 秒。只有生命真的回升才计为完成，并核对回复量等于契印的回复量。
- **结果**（六位 Boss、两阶段合计）：

  | 契印 | 疗伤时长 | 完成／开始 | 完成率 |
  |---|---|---|---|
  | 快缝 | 0.55s | 149／169 | 88% |
  | 校录缝 | 0.9s | 110／155 | 71% |
  | 承力缝 | 1.15s | 94／127 | 74% |

  每位 Boss 每个阶段，三种契印都至少完成了两次疗伤，回复量全部正确。另外有 93 次疗伤被真实受击打断，每次都核对了结算：留下的绯线等于“满值 − 契印损失（费用×损失比例）＋受击回能”，预留也已清空，全部正确。
- **断言**：每个组合至少完成 1 次；每种契印总完成率不低于一半；每次打断的结算都正确；每半段至少发生一次打断。
- **反向验证**：
  - 疗伤时长乘 3 后，有 11 项失败；
  - 把退款改成全额退还后，打断结算检查在多位 Boss 上失败。
- **过程中排除的误判**：
  - 收招一开始就疗伤，会被 Boss 刚射出、还在飞的扇形弹、地波和根刺打中（苔钟庭守门者、断弦园丁）。真实玩家会等弹幕过去，所以改为看玩家附近有没有攻击物。
  - 归位会把玩家放到地面上方 30px。如果同一帧就开始疗伤，玩家随即下落，需要落地的两种疗伤会因离地而中断。所以归位后等 12 帧，玩家落地后才开始疗伤。
  - 30 秒结束时仍在进行的那次疗伤不计入“开始”；剩余时间不够完成时也不再起手。
  - 归位只在 Boss 两招之间进行，不在前摇已锁定目标后进行，免得远程攻击打向旧位置。
  - 受击硬直与疗伤冷却保持正式规则，不再人为清零。
- **给人工试玩的观察**：盐白契约判官的突刺会在 0.5 秒内冲过 300px。照上面的策略，它两个阶段的承力缝疗伤只有约一半（23／43）能完成，快缝约四分之三（37／49）。是否给它留更长的空档，交给 T04 判断。

## 2026-11-07：敌人贴墙射击不再穿墙（V04）

- **问题**：敌人射击的发射口在身体原点前方 18px（瞬移后为 20px），而普通敌人身体只有 35px 宽，碰撞体还常按画面偏向一侧（偏移 12–20px）。敌人贴着墙、面朝墙射击时，弹体或光束起点就在墙里。逐帧的射线检测会忽略起点所在的形状，于是弹体穿墙飞走，光束也照到墙另一边。用独立实验确认过：弹体起点在 24px 厚墙内时，三发都飞到了墙后 420px 以外。
- **修复**：弹体和光束记录发射者碰撞体的中心（`enemy_actor.body_center()`），生成时先从这里向发射口做一次射线。被地形挡住时，起点移回墙面：弹体在第一帧就在墙面爆开（会变成毒池的照常变成毒池），光束长度为 0，不造成伤害。没有被挡住时，行为和原来完全一样。玩家战具早已用同样的放置射线（`player_controller` 的 `placement_ray`），这次是给敌人补上。
- **验证**：新套件 `enemy_projectile_launch` 用 `original_creature_combat.json` 里全部 33 条射击、扇射、环射、抛射、瞬移射击和光束命令，让真实敌人贴墙、朝两个方向各射一次：
  - 66 次发射全部被挡在墙面；
  - 33 条命令在空旷处照常飞出墙的位置；
  - 136 项检查全部通过；去掉锚点后有 67 项失败。
- **测试夹具**：`minor_enemy_skill_art`、`boss_skill_art`、`beam_art` 会在离敌人几百像素远的地方调用 `_effect`，假岩石对任何射线都报告命中。这些夹具改为让假墙只挡指定发射口出发的射线，或让敌人站在发射口处。原有断言一项没改，在真实 GL 下全部通过。

## 2026-11-07：音效清单与实际接线对齐，灯影相位进入有声（S02）

- **灯影相位**：此前进入相位没有任何声音。现在各区进入相位时播放已有的灯芯吸入声（清单 ch05 第 1 拍），按住期间不重播，再次进入再播。
- **盐白书库完美格挡**：在盐白书库（盐质脚步）完美格挡时，在格挡声上叠一层钟壳回流声（清单 ch03 第 2 拍）。迟格挡和其他地区不叠。
- **清单校正**：`godot/data/audio_visual_manifest.json` 中有 17 条标为 `asset_ready`（待接线），实际早已接入：能力解锁、钥匙物品、证词集齐、钟壳破门、三结局全曲、钟道站厅循环，以及 ch02／ch03／ch04／ch05／ch06 的 7 段章节音。这些条目改为 `wired` 并写明 `implemented_in`。钟道启程／到站两段只登记在 `STINGER_TRACKS`，还没有调用方，标为 `reserved_in`。
- **校验**：`tools/validate_audio_visual_manifest.py` 新增两条规则：
  - `asset_ready` 文件若已被运行时脚本或场景引用就报错；
  - `implemented_in`／`reserved_in` 指向的函数或常量必须在脚本里存在（现有 192 条全部可解析）。
  这个校验原先没有接进任何 CI，现在加进 `npm run test:campaign`。
- **验证**：`player_action_sfx_sync` 24 项通过；去掉两处新接线后有 4 项失败。用旧清单运行校验，会在 `ui_ability_unlock` 处报错。
- **仍未接线的 11 条**：钟道启程／到站（尚无钟道乘坐流程）、普攻命中轻／重两档（已由敌人材质分档取代）、疗伤四段循环，以及花粉风、断弦平台、军阵冲锋、回声室展开、结局门、盐白迟影复写这 6 段，都还没有对应的游戏机制。

## 2026-11-06：台账状态表 W01、G02、U02、U06、B04、E03 六行按现有证据更新

逐行核对时发现，这六行的“当前证据”还停在早期描述：

- **W01** 仍写“有分叉与成对入口原型”。实际上，第二新档已按另一顺序（C1→C2→C3→C5→C4→C6）以正常输入推进到王冠区，并取得王冠共鸣（#545、#546），捷径审计（W05）也已证明 256 种能力组合下都不绕能力门。
- **U06** 的下一交付写“界面键（地图、行囊、设置）仍为保留键”。实际上这几个界面键和构筑键都已加入可重映射列表，`settings_remap` 也验证过；只有 Esc 与 F9 仍作为保留键，以免玩家把自己锁在界面外。
- **G02** 的下一交付写“遗留物可达、二次死亡与 Boss 重试”。其中遗留物只落在永久地面（`death_cache_placement`），以及野外死亡与二次死亡的实际回放（20261023），都早已有证据。

- **U02** 的下一交付仍列着“只读正文的手柄滚动”，这项已由 #491（右摇杆滚动长文，`reading_scroll`）完成。
- **B04** 的下一交付写“其余四件证据的成长用途”。实际上 20261020 已把这四件也接入工匠制作，经济审计强制九件挑战证据都有成长用途。
- **E03** 的下一交付写“互斥叠加、回能漏洞检查”。当前证据里已列出三契印全部合法铭饰组合的枚举审计（回能、疗伤、倍率边界），这一项已经覆盖。

本条只修改文档。

## 2026-11-06：四个主页面统一字号，地图图钉下拉不再截断（U01 子项）

逐个打开行囊、构筑、地图、设置四个主页面实测：页面上可见文字用了 11–23 共 10 种字号，其中 13 与 15 两档没有固定用途。次级功能按钮在行囊／构筑是 14、在地图是 13、在设置是 14 或 15；提示文字有 11、12、13、15 四种。另外，地图工具栏的图钉下拉框默认文字“图钉 0 / 12 · 请选择”比控件宽，尾部被截掉。

新增 `ui_type_scale.gd`，按用途规定九档字号：面包屑 11、提示与角标 12、次级操作 14、正文 16、主操作 17、页标题 18、分节 20、阅读基准 21、地区与物品名 23。四个页面上原来 13／15 的 26 个控件，行囊旅记视图里 17 个 13 号控件（分类筛选、仅未读／仅收藏、排序、本条查找、标记按钮），以及钟龛工作台装备面板的 6 个 13 号控件（搜索、仅可装入此槽、卸下、补给报价／确认／优先），都改为引用这些常量（按钮→14，提示与角标→12，物品分类计数行→16）。图钉下拉框改为 14 号后能完整显示。

新套件 `page_type_scale` 检查四个页面、行囊旅记视图和钟龛装备面板的可见文字只使用这九档字号，且单行文字不超出所在控件；在原代码上报告 48 处字号不符和 1 处截断；`pilgrimage_interface.gd` 中已没有 13 号字。

同时，行囊的物品／旅记正文原先固定 17 号，不跟随设置里的阅读字号。现在按与对话框相同的比例缩放：默认 21 档时仍是 17，最小 17 档时为 14，最大 26 档时为 21。

## 2026-11-06：二十四房间环境底声过渡（S03 子项）

六区各两处通风／两处遮蔽，共 24 个明确房间；连续底声以 0.6 秒过渡至 -6dB／3200Hz 遮蔽处理，回到通风或未配置房间时恢复并旁路。私有总线送回原用户 Ambience，保持同一播放、不改音乐／提示／稀疏点声；正式房间回调、切区、取消及退出负责所有权回收。新专项 239／实际六区 World 104 在 GL 和无头通过，三项反向准确失败 18／12／14 项、零脚本错误。九套 GL、三套无头及三份隔离目录工具保留；与 #541 的独立组合 GL 239／104／233 通过且源码前后一致。台账按子项推进，默认 217→219 套；完整失败和边界见[报告](../../report/20261106_s03_room_ambience.md)。其余房间、自然流程及实听、S03／T03／T04／T05 最终项继续 OPEN，发布头 CI 另核。

## 2026-11-06：分帧音频准备支持取消与宿主退出（T03 子项）

续修 #541 并同步已含 #550／#547／#549 的主线。统一音频退场覆盖定时器、动画、外部探索播放器及弱播放观察，旧导演拒绝迟到播放；前台切区沿用首启自有帧唤醒，在宿主退出时展开等待栈并释放令牌。新专项 233 项；两组独立反向准确失败 3／38 项、零脚本错误，严格资源导入两轮及工具／npm／章节检查通过。续播仍验证原乐句时间，并由新准备接手；六区空间声、设置分帧与来源备份保留。组合结果、失败日志与限制见[报告](../../report/20261106_t03_audio_preparation_retirement.md)。自然帧时间、整合长跑、发布包退出与 T03／T04／T05 最终验收保持 OPEN，远端新头另核。

本轮最终九套软件 GL、退休／宿主／首启三套无头均通过；短探针引擎完成 3 轮／21 次切区，但外部 PID 驻留采样门禁因容器命名空间拒绝，未计组合通过，完整原记录见本轮报告。

## 2026-11-06：物品预热 World 夹具增加可观察的音频退场边界（T03 子项）

#547 的后台资源门禁在物品预热 243 项通过后实际因 ObjectDB 退出 warning 拒绝，旧失败保留。此为 #542 已记录过的同类间歇边界，本机原实现一次 verbose 对照未复现，不将重跑通过当修复或宣称唯一根因已定位。

夹具在 World 仍在树内时记录并停止实际播放器，释放场景和音频缓存后有界等待弱播放/流引用退出，再增加退休断言。verbose 专项保留实例身份；严格资源 guard 不变。受控保留一个真实 Ogg playback 时，新门禁准确因 playback/stream 各 1 残留而失败，恢复原字节后再验。生产预热算法、游戏音频与资源预算不改，默认套数保持；结果与完整日志见[本批报告补充](../../report/20261106_s03_spatial_ambience.md)。历史退出问题、T03／T04／T05 最终项继续 OPEN。

## 2026-11-06：已知层位与目录筛选结果可整组框取地图（U04 子项）

目录新增「框取当前筛选」：本区使用区域图，跨区使用世界图；只按已购/已补绘条目的当前锚点计算视野，部分补绘长井不读取未知完整几何。运行时逐项复核身份，组内任一地点失效则整组拒绝；保留 1–4 倍缩放和相机记忆，清除旧平移输入，不移动角色或写进度。

新增专项覆盖原生手柄/键盘确认、正式 World 按钮入口、跨区投影、失效拒绝、存档暂停写入和关闭/释放边界；两项反向与原目录/地图/层位回归原文随报告。默认此基线 213→214；最终 CI 按当前提交另记。自然购图/补绘、层位理解与实体手柄导航仍待验收，U04／T03／T04／T05 继续 OPEN。见[报告](../../report/20261106_u04_map_group_framing.md)。

## 2026-11-06：稀疏环境声具有固定场景来源与岩体遮挡（S03 子项）

六区 13 处作者声源接入原稀疏环境声：每区普通房与 Boss 场地各一处，雨渠另有炉区远砧。距来源 900px 内才申请实际 2D 播放；岩体遮挡减 12dB 并经独立 2400Hz 低通回到原 Ambience，移动时保持同一播放。原声资产及调度间隔保留，连续区域底声仍为弥散背景。

每区最多两声部、100ms 最多两条物理射线，背景退让危险、对话、战斗、安坐、菜单、死亡与切区。正式 World 初庭启动和异步到雨渠检查宿主/Player 绑定、旧导演释放、目的地远砧与不写进度；组件专项 165 项，World 16 项，相关地标 39 项与准备 174 项按渲染后端单列，正反证据见报告。同步已合入设置/下载的 main 后，默认回归 213→215；三份隔离工具补齐新增依赖，GL 六套与 Dummy 三套复验，最终 CI 按提交头另记。

该集成夹具有定位和暂停，不计自然通关或实听。其它房间专属声源、弥散底声室内/室外处理、自然跨区混响、耳机/扬声器听感、整合长跑及发布包仍待验收，S03／T03／T04／T05 继续 OPEN。见[报告](../../report/20261106_s03_spatial_ambience.md)与[原始日志](../../../artifacts/spatial_ambience_v20/verification.json)。

## 2026-11-06：第二顺序实际取得王冠共鸣与 R 工房回访（T04／A01 子项）

从原J前钟龛字节正常返程，经六名归位守卫、升降笼和前厅身体拾物实际取得共鸣，再回隐藏钟龛保存；钱包193→241，精英与隐藏奖励不重发。新PID进入原工房，先实际撞到仍关闭的门，再一次R使绯线100→80并永久接通；正常跳台取得手册与75碎钱，钱包316，出工房后F呼叫归位的升降笼返回钟龛。正式两段57步4042个回放物理推进帧，1伤害／1正常疗伤／零死；前后独立恢复与四次正式引擎运行零错误／警告，10,326份输入逐次前后一致。

178份归档及完整原A–J链核验通过，六次校准完整保留（四失败／两通过、零死）；临时将R改为普攻的真实反向运行准确因未扣能／未开门失败，正常脚本恢复后再执行正式链。三组错误来源在启动引擎前拒绝；npm／campaign、依赖验证器12项正反检查、台账与工作流解析通过。生产地形、战斗、能力、主角素材及默认212套未改，本地未全跑回归或导出发行包，远端最终头CI另记。

本批未执行最终首领／结局，也未在当前版本重走完整A–J或进行人工手感／实听验收，T03／T04／T05保持OPEN。见[报告与实机画面](report/20261106_t04_crown_resonance_return.md)。

## 2026-11-06：第二顺序王冠购图、西环与前钟龛续链（T04 子项）

沿第二新档 C1→C2→C3→C5→C4→C6 的原 G 钟龛字节，在同一冻结实现上以三个新原生 PID 正常 Input 完成购图55、西环六敌／隐藏奖励、双向升降笼／第六证言、归位迟影与门前守卫／前钟龛。48步3139固定物理帧，3次伤害、2次正常疗伤、零死；钱包154→99→177→193、库存和原构筑逐项对账。第四新 PID完整恢复前钟龛，正式五次引擎运行零错误／警告，10,323份输入逐次前后一致。

347份本批归档连同原 A–G 证据通过独立核验；三组错误前置／篡改字节／错误证明均在引擎启动前拒绝。18次校准全部保存，15次失败中包含上层返程1次死亡，未计入正式通过链。新增精确 PR 头归档核验工作流；npm与campaign通过。生产代码／素材／地形／能力和默认212套未改，本地未全跑默认回归或导出发行包，远端最终头CI另记。

本次未在当前版本重走 A–G，更不等于六区通关；王冠共鸣、最终Boss、结局、不同构筑与陌生玩家仍待验收。T03／T04／T05保持OPEN。见[报告与实机报价](report/20261106_t04_second_order_crown_continuation.md)。

## 2026-11-05：T05 HTTPS 读取中断重试边界

- 审阅指出响应读取时直接 SSLEOFError 未覆盖；仅将该暂时断连加入原有有界重试，直接／包装的证书验证错误仍立即拒绝。17 项工具检查通过；去掉该处理时两项 EOF 检查报错，原 SHA 恢复后通过。
- 原 fedccd2d 两平台实际发布包通过，新 TLS 头另等 CI；不将旧头结果替代新头验证。T05 最终人工验收继续 OPEN。[报告](../../report/20261105_t05_verified_engine_downloads.md)。

## 2026-11-05：T03 真实引擎 PID 与冻结组合长跑

- 长跑工具改采引擎自报 PID，并与最终指标核对，拒绝启动器内存冒充；Windows 超时结束本次启动树。18 项工具检查、真实父子进程正反验证及完整三轮错误 PID 反向通过。
- 主线＋独立工具短探针通过；设置／音频／来源备份组合冻结 9,934 份输入完成 1,843.836 秒测量，35 轮／245 次切区／35 次死亡／735 次 UI 开关，最终零孤立节点、零剩余声部、零 ERROR／warning。静态内存净增 2,774,979 字节、斜率 95,216.485 字节／分钟，既定上限保持。
- 最大帧间隔 1,825.181ms，不能认作稳定 FPS；该压力夹具不替代自然路线／经济／陌生玩家或实听。原偶发退出失败保留，根因仍待定位。T03／T04／T05 继续 OPEN。[报告](../../report/20261105_t03_engine_process_observation.md)。

## 2026-11-05：T05 发布引擎与模板校验下载重试

- 两平台实际发布任务遇到 HTTP 504；安装改用有界重试、独占暂存、同版本官方 SHA512 和精确 ZIP 成员，两个归档完成后才发布 GODOT，版本及既有发布包启动／读写门禁保留。
- 14 项真实本地 HTTP／归档测试通过；既有发布测试 23 项判定通过（Windows 链接夹具跳过 1 项）。取消摘要检查时准确失败，源码恢复后正向通过。两平台实际新 CI 待完成，不以伪二进制夹具冒充发布包。
- T05 最终候选与人工实机验收继续 OPEN。[报告](../../report/20261105_t05_verified_engine_downloads.md)。

## 2026-11-05：T03 来源备份准备与相同存档文件复用

- 基于含 #539 的 main `9ed0d619`，每个加载器至多一个来源备份工作线程，普通到达和回滚逐帧等候，宿主退出 join；目标存档仍在原发布边界保存。已验证相同独立备份与相同主文件复用，版本／迁移／字段验证器保留，写入证明不升级 reader lease。
- 新专项 Windows 原生 111 项覆盖真实并发、复制损坏、前后来源变化、输入隔离、取消及任务运行中退出；链接／硬链接真实夹具交给 POSIX CI。三项反向各失败 2 项、无 SCRIPT ERROR，并按原 SHA 恢复。
- 未改六区夹具交替前→后两轮：发布 CPU 中位数 20.350→16.620ms、17.964→10.219ms；第一轮两区变慢，所有样本保留。不作每次切区改善、总加载提速或自然 FPS 结论。
- 同步前的单次 115.885ms 尖峰不作消除结论。T03、当前组合自然帧时间、整合长跑、T04／T05 与发布包退出继续 OPEN。[报告](../../report/20261105_t03_save_backup_preparation.md)。

## 2026-11-05：T03 音频准备拆成三个预算作业

- 基于 main `35987a41`，初始化、探索音乐与环境床分别进入既有队列；同步入口保留，预算和取消批次规则保留。
- 新专项原生 108 项；六章逐项最多一条解码流，三个实际取消阶段分别观察 0／1／2 条流并确认回滚及弱引用释放。恢复单任务的反向实验准确失败 12 项，无 SCRIPT ERROR，恢复正式 SHA 后通过。
- 未改六区 504 项夹具，前后各一次新进程：原音频单项 11.758–15.924ms→拆分后最大组 5.307–7.284ms。仅为 CPU 作业观测，不作整帧或总加载提速结论。
- 303 个原音频文件 SHA 与 main 一致；主角、NPC 动作与主界面代码保留。默认 211→212，进入现有目录／启动 CI。
- 五套正式原生及专项无头通过。额外误选的未注册旧音画辅助脚本因主线也缺失的旧贴图／节点而失败超时，原始失败保留且不计通过，详见报告。
- T03、其余尖峰、自然帧时间、整合长跑和发布包退出继续 OPEN。[报告](../../report/20261105_t03_audio_construction.md)。

## 2026-11-05：设置页按五组分帧构建（T03 子项）

原设置页单项加入 82 个 Control，现按原顺序拆为五个可调度组，最大组新增 26 个；原 88 行构造语句与顺序保留，直接同步入口继续可用。现有每批操作数／时间预算及完成前输入闸保持。

隔离六区夹具的设置单项 10.08–12.42ms → 最大组 3.72–5.38ms；同步 main 35987a41 后复测 3.95–5.98ms。仅为 CPU 作业取样，不作总加载或自然 FPS 结论。1280×720 页面前后与主线组合的像素／完整树一致。

89 项新专项、七套原生及无头通过，覆盖实际到达半成品取消／回滚、逐项输入隔离、声音与输入控制及存档原字节保留；恢复单任务时准确失败一项，恢复源 SHA 后再通过。npm、campaign、双轮导入通过，默认回归 211→212，发布头 Linux CI 另记。

其余构建／音频／发布尖峰、自然帧时间、整合长跑及 T03／T04／T05 最终项继续 OPEN。见[报告与实机页面](../../report/20261105_t03_settings_construction.md)。

## 2026-11-05：收集物与背包物品图集进入后台预热（T03 子项）

目的地收集物、正数量库存及碎钱图标纳入现有逐项扫描／双资源所有者队列，同图集去重；零数量库存不额外获取图集。物品描述与旧回退规则共用解析入口，原六张图集和清单字节不变。

同机原生 GL、未改六区 504 项夹具，每版各两遍：初庭背包最重项 33.64–36.03ms → 0.46–0.61ms，提交最大 CPU 批次 34.52–36.05ms → 10.63–12.25ms；黑曜最重构建项 31.70–36.27ms（收集物）→ 6.86–10.26ms（岩体）。首区预热等待约 32–33ms → 133–134ms，逐帧让出，不计总加载提速或自然 FPS。

新专项 243 项及五套原生通过，实际 World 核对异地物品预热、背包绑定和库存保留。临时关闭物品扫描时失败 29 项并出现六次同步解码；恢复源 SHA 后通过。无头专项、资源竞争／退出、npm、campaign 与最终双轮导入通过。现已同步含 NPC 问候的 main 35987a41，五套原生重新通过；目录夹具补齐空库存字段后，保留原时序断言，原生／无头各 177 项通过。两个新增专项均保留，默认回归 211→212，发布头 Linux CI 另记。

岩体、设置、音频与发布阶段及自然整合帧时间仍待验收；T03／T04／T05 继续 OPEN。见[报告](../../report/20261105_t03_item_art_prewarm.md)。

## 2026-11-05：25 位 NPC 的靠近问候与交谈衔接（V02 子项）

最新 main 已接收主角后续改动，本 PR 同步后聚焦 NPC 差量，主角资产／控制器与 31 条动画记录不变。跨区检查从信号总数改为严格核对主交互和问候回调的目标、方法、绑定区域及总数；额外监听和错误区域反向均被拒绝。

将原来未接入实际交互的 50 个既有问候姿势用于 25 位 NPC：真实 Player 进入原交互区域时问候一次，单实例 8 秒冷却；交谈接续当前问候并转说话循环，换台词／主题不重置，关闭、换人或读史迹时回待机。文字立即显示。原 50 份清单及 50 张图集原字节保留，新增画稿数为零。

五套原生 GL 验证通过：新专项 244 项、角色动作 6230 项、六章剧情引导与预热零同步 miss。全部 25 位的两格问候实际播放，守门朝圣者处验证真实物理接近及正常对话入口；单点为落地／定位夹具。另经两区正常受伤／战斗／管道往返、安坐与自然步行接近织线学徒，原生完整 52 项通过，无头 50 项通过；仅初始检查点使用夹具，不替代六区自然通关。测试窗口在 deferred 入口设为不可抢焦点，截图后按键对齐输入轮询；生产移动与预算不变。关闭问候时准确失败 60 项，恢复源 SHA 后重新通过。三套相关无头回归、npm test、campaign、双轮导入及两套导出预设通过，发布头 Linux CI 另记；上一头实际跨区 49 项通过后被过时的 48 项完成标记误判，两个 GPU workflow 与契约测试已同步至 52 项。

默认回归 210→211；NPC 其余交互、自然流程、V02 与 T03／T04／T05 最终项仍 OPEN。见[报告与实机画面](../../report/20261105_npc_dialogue_motion_v10.md)。

## 2026-11-05：整身待机、六格重击与原稿身形纠正（V02 子项）

正式接入 8 格完整身体待机与 6 格重击，独特运行时帧 148→154；另 140 个绑定 PNG／29 条动画记录不变，220 个旧 PNG 原字节保留。待机退出固定身体／独立衣摆组合，实际可见循环由旧衣摆 0.7 秒改为整身 1.6 秒；重击实际 0.48 秒及伤害阶段保留。

用户指出中途新稿显矮、显胖，原因是过度压短躯干和腿而保留较大的头肩宽度。该候选已撤回，正式待机选第一张瘦长稿，重击重新以原站姿绘制。原身形参考及哈希固化；被撤回稿、实际提示词仍归档，不能作为后续身形依据。全部正向验证已针对纠正后的源图重做，没有沿用紧凑稿通过结果。

修正版 12 套原生与 7 套相关无头回归通过；新专项 233 项／96 组完整区域像素对照零误差，待机双靴漂移不超过 0.193px、重击首尾 1.046px。恢复分层叠画／错误宽跨步首尾时分别准确失败 114／4 项。源图、重建、完整角色检查、双轮导入及两套导出预设通过；攻击线条与陷阱圆圈保持移除。声音套件退出仍有 ObjectDB warning，不作零泄漏结论。192 帧实机固定时钟对照已留存。

V02、NPC／其余角色、全动作比例一致性、自然连续观感、完整流程及 T03／T04／T05 最终项继续 OPEN。发布头 CI 与发行包按实际结果另记。见[报告与对照图](../../report/20261105_hero_motion_v9.md)。

## 2026-11-05：逐招矩阵套件退出前让章节声音退场（T03 子项）

`enemy_move_matrix`／`_late` 合入集成后，在 CI 上多次于退出时报“1 resources still in use”，而全部检查通过；本地复现不出来。

原因：这两个逐招矩阵基础套件（小怪、Boss；`_mid`／`_late` 继承同一实现）释放章节场景时，没有先让其中仍在播放的声音退场。headless 的快速帧不是真实的混音时间，慢机器上音频播放会在退出时仍持有音频资源。

修复：按其他 World 套件的既定做法：

- 每个章节场景释放前先 `audio_retirement.retire_tree`；
- 退出前等 `drain` 确认音频释放完，再清空静态音频缓存。

只清缓存的第一版修复无效，已被这一版取代。本地软件 GL 实测：每轮跟踪 177 个声音、主动退场 46 个，退出前 2ms 内全部释放；五个矩阵套件全部通过。

## 2026-11-05：九类能力动作新绘与攻击线条清理（V02／V04 子项）

九张选定源图、46 个新绘姿势替换格挡／疗伤／钩索／贴墙／相位／共鸣／投射／控制／防御起手的旧 36 格，正式独特帧 138→148，九入口原时长和循环设置保留，另 102 帧及 22 条动画不改。防御第二格按用户反馈重画，剑柄移到额头前上方并分开手肘，原稿与提示词保存。删除普攻程序刀带、重击折线回退、技能阶段附加线条与共鸣／相位重复圆圈，并清理缚线陷阱素材外的圆圈、取消像素测试对圆圈区域的跳过，保留角色动作、已有命中／技能素材、声音及危险提示。原生显卡八套与最终 12 套相关无头回归通过；2055 项攻击去线、342 项动画、190 项实际按键命中、原绑定反向 63 失败留证。同步最新主线时保留声音同帧与破地面反馈改动并复验；准确发布头 CI 另核。V02、V04 与流程／自然观感验收继续 OPEN。见[报告](report/20261105_hero_motion_v8.md)与 `artifacts/hero_motion_v8/`。

## 2026-11-05：主角五类动作统一，28 个新绘姿势（V02 子项）

以正式 v4 跑步为参考，四张选定源图的新起跳 4／落地 4／冲刺 6／受击 6／死亡 8 已接入，替换旧 20 个姿势；独特运行时帧 130→138，两个短动作别名不重复计数。七个入口的原播放时长、控制器和碰撞／伤害／存档不变，原 PNG 保留；逐张源图、实际提示词、哈希、切格、固定缩放和注册可重建。足底校正为正式地面 280 行。最终 12 套相关回归、真实 GPU 动画 195／连续性 1192／预热零同步 miss、完整角色素材检查和两轮 recovery-mode 导入通过，旧清单反向检查 36 项失败，双向原时钟 216 帧取样已存。Windows 打包路径改为正斜杠，npm Python 默认 UTF-8；本地完整默认集和准确发布头 CI 未据此冒称通过。待机、其他人物动作与自然观感继续 OPEN。[报告与对比](report/20261105_hero_motion_v7.md)。

## 2026-11-05：台账改为每个 PR 一个独立文件

以前每个 PR 都往 `docs/UPGRADE_TASK_LEDGER.md` 顶部加一条记录，合进一个 PR，其余 PR 就全部冲突，必须重新同步、重跑整套 CI。现在台账拆成 `docs/ledger/` 下的源文件：每条记录一个 `entries/YYYY-MM-DD-HHMM-主题.md`，状态表每个任务一个 `status/<编号>.md`，由 `tools/build_ledger.py` 生成台账（状态表移到最前面）。

- PR 上，`.github/workflows/ledger.yml` 检查条目格式，并拒绝直接修改生成文件；
- 合入 main 后，同一工作流自动重新生成台账并提交。

迁移了原有 133 条记录和 46 行状态，迁移前后逐行对照内容不缺；原来 3 处日期倒序已按日期排正。自测 `test_build_ledger` 已加入 `npm run test:runner`。用法见 `docs/ledger/README.md`。

## 2026-11-04：已认识人物的当前可追问线索（N02／U05）

二十五位人物按已确认交谈与当前材料生成可选回访页，区分新问题和已有基础回答的展开；只显示正式解析器当前允许、尚未保存的现行问题。房间符合嵌套区域规则并跟随囚徒／逃旗手的已保存迁移，来源回看实际相识交谈。完整确认新追问后撤下对应提醒，不新增任务门槛。见[本批报告](report/20261104_n02_known_inquiry_contacts.md)。

## 2026-11-04：人物追问的说话者与实物来源（N02／U05）

当前及归档 213 条追问、426 个已发表版本保留原有记忆身份，补上正式对话者姓名；已听过的回答可原位回看该版本引用的观察／独立证词。原件不再持有或观察撤销时撤销相应入口，保留原话；不把技能、委托或结局旗标当作新证词。见[本批报告](report/20261104_n02_inquiry_sources.md)。

## 2026-11-04：六区战后人物辨认与已听原话（N01／N02）

六张辨认笔记要求真实战胜标记与九条已确认追问，分别说明守母与追加条款、湛与执剪者、素与总官、徽与园主、留名与召回、总轨与空名。来源只回看实际听过的基础或展开版本，既不自动补听，也不因材料不再持有而抹去人物记忆。正式窗口覆盖离开／保存失败／重试与 JSON 恢复。见[本批报告](report/20261104_n01_guardian_identities.md)。

## 2026-11-04：亲手取证后逐层展开的世界辞记（N01／U05）

八个概念、十四层解释接入正式旅记手册：献心、名字、改约、留音、点名、锁门、守潮代价和巡礼见证。只按真实持有的独立证词展开；新增证物更新同一条目的理解和未读身份，未知概念与后续解释保持隐藏。每页可回看对应原始证物，不增加委托／结局门槛。接续已发布的 CI 输入同步与下载恢复修复。见[本批报告](report/20261104_n01_known_world_terms.md)。

## 2026-11-04：派生旅记回看已知原文（N01／N03／U05）

十二条遗迹自述可原位回看各自实际引用的设施／证词原文，原始证词的已解锁对读可回看真实持有的另一份证物，结局回访指南可回看已接受的原委托；独立窗口保留原分类、筛选与阅读位置，来源每次重新核对。窗口沿用字号与模态输入保护，切换存档／会话或撤销条件时失效；不改变显式已读、收藏与世界进度。见[本批报告](report/20261104_n01_journal_sources.md)。

## 2026-11-04：结局后已知委托的可选回访（N02／N05）

旅记手册新增只读回访总览：五条已知委托分别提供三结局下的未完成／重逢语境，共三十段；区分继续约定、待领原报酬、确认近况、新重逢就绪与已确认。沿用正式任务目标、结局归一化与保存后的 NPC 驻点，不列出未接委托，不改变结局或增加主线条件。见[本批报告](report/20261104_n05_return_journal.md)。

## 2026-11-04：五条支线在三种结局后的专属重逢（N05）

织线学徒、根笼囚徒、蜂蜡商人、灯影修女和逃旗手各有重鸣／断冠／改写三种结局下的两句后续。须先完成原委托、领取原奖励并保存必要迁移，才会在主动交谈时出现；读完并保存后记录一次短手势，之后回到普通结局回应。新增十五段，保留原十六段主角回应与全部旧人物回忆；阅读不新增奖励。见[本批报告](report/20261104_n05_personal_codas.md)。

## 2026-11-04：六份证词的实物出处与推断边界（N01／N04 子项）

证词旅记新增实物出处、可确认痕迹、能够支持的判断与尚不能断言的内容；八条对读说明只在实际持有全部相关证词后出现。六份来源与正式房间／收集物逐一校验，不新增真结局条件，也不因阅读发放证词或奖励。所有 64 种持有组合及正式旅记入口纳入既有叙事回归。见[报告](report/20261104_n01_testimony_sources.md)。

## 2026-11-04：隐藏房间叠一层黑潮低鸣（W04／S03 子项）

八条隐藏路线的隐藏房间原来在声音上和普通房间一样，专门生成的 `hidden_black_tide_drone` 一直没有调用。现在进入路线数据 `hidden_route_plan` 列出的隐藏房间时，在 Ambience 总线上淡入这层低鸣，离开或切换区域时淡出，停留期间不会重新开始。新套件 `hidden_drone` 共 14 项检查。报告：`docs/report/20261104_s03_hidden_drone.md`。

## 2026-11-04：台账状态表四行按现有证据更新（A01／A02／E05／N01）

逐行核对时发现，这四行的“当前证据”还停在早期描述，实际代码与测试已经走得更远：

- N01：`narrative_closure` 已遍历六份证词的 720 种取得顺序；
- E05：钟龛恢复方案在执行前会先报价；
- A02：第六区的镜头由 `ch06_workshop_experience` 覆盖；
- A01：用房间图核对，门与传送门只以永久能力为条件，钟壳格挡不是必经钥匙。

同时记下一个设计观察：双线跃、王冠共鸣、回声钩索在工房之外几乎不守任何路线，探索用途偏少。本条只修改文档，不改代码。

## 2026-11-04：普通一击敲到可破地面会开裂（A01／S02 子项）

三处棘线下劈工房的出口地面，原来在学会下劈前被普攻敲到毫无反应。现在每一挥播一次开裂声（启用早已生成却未接的 `player_downstrike_crack`），地面画面轻颤，碰撞不动，不弹文字；棘线下劈照常击碎地面，不再叠开裂声。新套件 `fragile_gate_crack` 在 World 工房里用真实按键验证，共 14 项。另外确认三处工房顶板都在地面上方 150px，下劈不会因起手过高而砸不开。报告：`docs/report/20261104_a01_fragile_gate_crack.md`。

## 2026-11-04：所有页面对话框都跟随阅读字号（U01／U05 子项）

设置里的阅读字号（17–26）原本只对旅途工作台和两个设置表单生效。在 World 中逐个打开四个页面的全部对话框实测，有 10 个（资源用途核对、多件制作清单、地图说明、已知地点目录、钟龛回访、归途结、前瞻／观察、存档槽、浏览旧旅途、危险字幕辅助）在 17 和 26 号下正文完全一样。新增 `DialogReadingAdapter`：原地缩放对话框文字，不移动节点也不改滚动区尺寸，免得丢焦点、选区和手柄焦点桥的滚动位置。字号放大后对话框超出屏幕时，从可滚动部件让出高度。`dialog_viewport_fit` 新增“26 号正文大于 17 号”检查，21 个对话框全部通过，去掉适配器则有 10 个失败。报告：`docs/report/20261104_u01_dialog_reading_size.md`。

## 2026-11-04：重击、二段跳、格挡与疗伤的声音落在动作那一帧（S02 子项）

钟纹重击原来在按键当帧就放打击音，比判定和刀光早约 0.1 秒，现在移到判定帧。二段跳、钟壳格挡（普通／完美）、疗伤完成、疗伤被打断这几种声音早已生成但一直没接（清单还写着“机制未实现”），现在各在对应帧播放；疗伤被打断时当帧切掉原本会继续响完的引导声。新套件 `player_action_sfx_sync` 17 项检查，改动前的代码失败 8 项。报告：`docs/report/20261104_s02_action_sfx_sync.md`。

## 2026-11-04：十二条捷径在任何能力组合下都不绕过能力门（W05 子项）

新工具 `audit_shortcut_bypass` 把六区房间连接、68 个传送门（能力、单向闩、开闩侧）、拉杆位置和 20 处工房奖励连成一张图，对 8 种能力的全部 256 种组合比较“捷径全关”与“到达开启侧即打开”的可达房间：绕门 0 处，12 条捷径都能打开，开启后两端从 4–16 步（三条原本走不回）缩为 1 步。自测植入“拉杆在下落坑里”“开闩门通往回声钩索房”两种绕门必须报错，已进 `test:campaign`。报告：`docs/report/20261104_w05_shortcut_bypass.md`。

## 2026-11-03：六区所有钟龛与 NPC 都是安静的停留点（B02 子项）

此前只证明了无声王冠三处钟龛与铸雨渠工头旁安全。新套件 `rest_point_safety` 在正式 World 里对六区 45 个钟龛／NPC 点位逐个到达预热、让附近敌人正常运行 1.5 秒，要求无接战、无掉血；全部通过，把玩家放到敌人身旁时准确报错。报告：`docs/report/20261103_b02_rest_point_safety.md`。

## 2026-11-03：小怪受击框贴合画面上的身体（C01 子项）

40 种小怪的受击框宽度写死 48px，而画面身体宽 70–190px：渠底蛭只有 25% 的身体能被打到，蜡蜂的受击框一半飘在身体外。现在按待机动画平均不透明轮廓拟合（宽取 62%、不小于原 48px，中心对齐身体），Boss、显式受击框、接触伤害与突进地形扫掠（新 `get_motion_rect()` 保留原尺寸）不变。身体可被打到比例最低 25%→41%，受击框落在身体上最低 46%→93%。新套件 `enemy_hurtbox_fit`，修改前 17 项失败。报告：`docs/report/20261103_c01_hurtbox_fit.md`。

## 2026-11-03：脚步声与画面上的落脚同拍（S02 子项）

主角跑步画面每 47.5px 落一次脚（95px 一个周期、两次落脚），脚步声却另按 88px 计步：每周期只响约一声且持续漂移。现在跑步相位跨过左右落脚姿态时才响，删除独立步距。`player_motion_continuity` 新增“声音次数等于落脚次数、每声都在落脚后”检查，改动前准确失败。报告：`docs/report/20261103_s02_footstep_contacts.md`。

## 2026-11-03：能力门在现场写明需要哪种能力（A01 子项）

16 道能力门原本全是同一种青铜桥／水闸材质和颜色，现场看不出要哪种能力，只能查地图。现在每道门在视线高度挂一枚琥珀色圆牌，按能力画不同的单笔画图标（冲刺、爬墙、二段跳、下劈、灯相位、冠鸣、回响钩），玩家 180px 内才显示“需要 · 能力名”；开门时圆牌随墙移除。新套件 `ability_gate_signs` 验证六区 14 道关闭的门都有对应图标与名称、远近显示正确、开门后消失。报告：`docs/report/20261103_a01_ability_gate_signs.md`。

## 2026-11-03：按 F 永远选不中的互动物件与 NPC 迁移落点（W02／B04／N02 子项）

逐个检查 World 六区的按 F 互动物件后发现：盐白档案馆的工房传送口与 NPC 逃亡书记坐标完全相同，按 F 永远是和书记说话，工房进不去；无声王冠的钟舌试炼挑战龛被左侧钟龛和右侧 5px 处的环境痕迹夹住，没有任何站位能选中，试炼开不了。两处传送口（含苔钟庭一处仅隔 10px 的）挪到平台端头、环境痕迹挪开 80px。黑曜巡礼道逃兵旗手的营地迁移落点也被环境痕迹挡得只剩 5px，改到营地空处（N02）。新套件 `interaction_reach` 沿每个物件脚下地面逐 5px 摆放玩家，用正式选择规则要求至少 20px 可选中站位，并对每条带坐标的 NPC 迁移状态复查；原数据准确失败三项，修复后 106 个物件与 2 条迁移通过。报告：`docs/report/20261103_u02_interaction_overlap.md`。

## 2026-11-03：陷阱画满真正伤人的宽度（V01 子项）；Boss 治疗与反击窗口实测（B02）

44 个地形陷阱的贴图只有中间一小块不透明图案，原画法下可见部分只占伤害宽度的 25%–65%（尖刺只画了四分之一，孢子箱飘在伤害框外）。现在裁出图案沿伤害宽度平铺（坠钟锤单个放大），底边落在陷阱地面，伤害范围不变。新套件 `hazard_readability` 要求每个陷阱可见覆盖 ≥85%，修改前 44 个全部失败、修改后最低 90%。同批实测：六位 Boss 两个阶段都有多次 ≥1.15 秒的治疗空档，近战招收招 ≥0.65 秒留有反击窗口。报告：`docs/report/20261103_v01_hazard_readability.md`。

## 2026-11-03：五位 NPC 不再被平台横穿身体（V01 子项）

按 NPC 绘制范围与实心平台重叠计算，苔钟庭 3 位、铸雨渠 2 位 NPC 头顶 66–110px 处横着一块台子（玩家在那里也站不下）。五位都挪到同一地面的开阔处，`all_chapters_demo` 新增六区“NPC 站立身形不与平台相交”检查（旧坐标准确失败 5 处）。报告：`docs/report/20261103_v01_npc_ledge_clearance.md`。

## 2026-11-03：远景不再露出镜像拼接轴，中远景装饰不再按 2560px 周期重复（V03 子项）

远景画由一张原画和一张水平翻转的副本拼接，接缝处是一条对称轴；在正式 World 中把镜头扫过每区整个可达范围实测：16:9 下苔钟庭、盐白书库、断弦温室在地区最右端能看到这条轴（各 22/231 帧），21:9（64:27）超宽屏下六区 52%–62% 的画面都能看到。中远景与近景两层装饰各是 4 个等距摆件、2560×1440 周期，而一区能看到的范围宽约 3500px，同一排摆件会转回来。现在按地区大小和所有支持的视口（16:9、64:27、16:10、4:3）算出远景实际可见范围，放进不翻转的那张原画里（不够宽时原画放大 8%–18%），翻转副本只给更宽的屏幕兜底；装饰按“每 1280×720 一个”的原密度随机散布，周期大于全区可见范围，按地区与图层播种、重建不变，相邻格不用同一种摆件。装饰图集里有几格原画被格边切断，摆件边缘加 7% 淡出。新套件 `parallax_layout`（686 项）逐帧对照引擎实际偏移（误差 < 0.002px），三种视口六区远景 0 帧露出拼接。见[报告](report/20261103_v03_parallax_layout.md)。

## 2026-11-02：六位 Boss 的 24 招逐招开伤害验证，修复光束被玩家身体挡住（B03 子项）

新套件 `boss_move_matrix`／`boss_move_matrix_late` 在六区正式 Boss 场地用正式玩家（不无敌，HP 下降是唯一证据）逐招取样：五个站位是否被打中、起手≥0.55 秒且有预警、从最近受击点用真实移动／跳跃／冲刺按键至少一种能完全躲开、可格挡招被定时钟挡挡下而不可格挡招穿透、死亡后原 Boss 回收门锁打开且下次满血一阶段；另从数据核对六套招式组合两两不同。取样中发现“绯线封路”和“冠门封线”两招光束在任何位置都打不到人：光束检测墙体的射线把同在碰撞层 1 的玩家身体当成了墙，长度被截在玩家中心之前。现在光束与地面波的墙体射线排除玩家刚体，另外三招小怪光束同样受益；`beam_channel` 新增层 1 玩家碰撞体用例（去掉修复时准确失败）。“交错根笼”是唯一站定不受伤的牢笼招，生效后迈步即受伤。两套 227 项检查通过；招式节奏与读招难度仍需人工试玩。报告：`docs/report/20261102_b03_boss_move_matrix.md`。

## 2026-11-02：玩家站在敌人与诱铃之间时诱铃不再被玩家身体挡住（B01／E02 子项）

逐条检查地形层射线后发现，回响诱铃的可见判定和被诱导前进的探测射线没有像敌人视线那样排除玩家刚体：把诱铃丢到自己身后引敌人走过时，玩家身体会让敌人无视诱铃，或在玩家身前停下。两条射线现在排除玩家（复用 #502 的 `player_bodies()`），地形照常遮挡。`seal_combat` 新增正式玩家站在中间的用例，去掉修复时准确失败。报告：`docs/report/20261102_b01_lure_through_player.md`。

## 2026-11-02：六区 40 种小怪的 84 招逐招开伤害验证（C01／B01 子项）

接续 B03 的 Boss 招式矩阵：新套件 `enemy_move_matrix`／`_mid`／`_late` 把各区实际刷出的每种小怪移到该区 Boss 场地平地上（飞行敌人悬停），用正式玩家逐招取样站位命中、起手≥0.25 秒且有预警、真实按键躲避、定时钟挡与不可挡、牢笼型招生效后迈步受伤。84 招全部真实扣血且可躲，35 招可挡、44 招穿透；去掉 B03 的光束修复时 `pipe_backblast`／`valve_vent` 准确失败。观察：起手即后撤能躲开 84 招中的 79 招（Boss 24 招中 19 招），多数敌人对一直后退的玩家没有惩罚，留给人工平衡判断。583 项检查通过。报告：`docs/report/20261102_c01_enemy_move_matrix.md`。

## 2026-11-02：敌人巡逻范围不再逐步全图扫描（T03 子项）

传送／读档构建阶段每个敌人 30–80ms，几乎都花在巡逻范围：从出生点每 8–18px 走一步，每步都扫描全区平台、岩体与地形。现在行走前只筛一次与整段扫掠范围相交的障碍，每步只测这些，左右边界与原算法完全相同。六区夹具：单个敌人最慢 126→10ms，苔钟庭 168 次合计 3.4 秒 → 0.2 秒。原函数冻结进出生点等价测试，六区全部敌人、固定夹具与 24 组随机布局上 333 处巡逻范围一致（共 1406 项）；扫掠缩小 20px 的反向检查 32 处不一致。两种练习靶的说明标签改为先入树再设文字（约 20→5–9ms）。见[报告](report/20261102_t03_enemy_patrol_bounds.md)。

## 2026-11-02：键鼠与手柄的每个战斗动作都从真实输入事件走到游戏状态（C03／U06 子项）

新套件 `combat_input_events` 在正式 World 宿主用 `Input.parse_input_event` 送入物理按键、鼠标左键、手柄按键、LT/RT 扳机与左摇杆事件，逐一确认普攻、掷钩、跳跃、冲刺、线术、钟挡、治疗、灯相位、冠鸣、使用战具、切换技能／战具、左右移动 13 个动作在两种设备上都真实改变玩家或构筑状态；另验证松开 E 结束灯相位、受击打断手柄开始的治疗，以及经设置捕获把普攻从 J 改到 U 后 U 生效、J 失效、手柄 X 保留。32 个用例 66 项检查通过，未发现绑定错误，作为回归网。报告：`docs/report/20261102_c03_combat_input_events.md`。

## 2026-11-02：HUD 战斗栏不再每帧重建整份构筑快照（T03 子项）

`pilgrimage_interface._refresh_combat_status` 每帧调用 `get_snapshot()` 深拷贝全部构筑目录，单次 4.3–5.5ms，占整个 HUD 刷新的大半。现在以构筑系统实例加 `state` 内容哈希为键缓存快照，状态不变就复用；冷却秒数本来直接读 `cooldowns`，仍逐帧更新。HUD `_process` 5.3–5.9ms→1.1–1.3ms，章节场景无头每帧约 12ms→9.4ms。`seal_ui` 新增：状态不变时文字不变、正式 `refund_tool` 改库存后立即显示新数。报告：`docs/report/20261102_t03_hud_frame_cost.md`。

## 2026-11-02：CI 上接近限时的流式套件给足超时（T03 子项）

当天 runtime 分片 4 次失败都是流式套件超时、套件本身无失败项。按通过运行的日志实测，`world_route_walk` 175 秒、`world_passage` 167 秒、`world_async_loading` 141 秒、`world_neighbor_gameplay_live` 130 秒，默认限时 180 秒；本机新旧 main 耗时相同，不是代码变慢。四个套件限时改为实测的约两倍（300–360 秒），运行器单测新增“超时表只含默认套件且不少于实测两倍”。见[报告](report/20261102_t03_ci_streaming_timeouts.md)。

## 2026-11-02：NPC 声音地标的遮挡音色（S03 子项）

NPC 提示音此前隔墙只降音量。现在受遮挡时经过独立的 2400Hz 低通，再送回 SFXWorld；穿过墙后恢复原路由，沿用已有空间刷新预算，不重启播放。敌人危险提示、用户静音与声部限额保留。Godot 4.6.1 滤波专项 701 项、实际 NPC 播放入口 39 项（无头及 NVIDIA GL）、相关音频／敌人回归与两轮资源导入通过；旧入口和始终滤波两组反向检查各失败 2 项。原生检查使用 Dummy 音频驱动，耳机／扬声器实听、环境床与 Boss 场地声遮挡、S03 整体验收仍 OPEN。见[本批报告](report/20261102_s03_npc_landmark_occlusion.md)。

## 2026-11-02：到达提交阶段不再为很少打开的窗口排版（T03 子项）

传送／读档到达时每次重建界面，行囊页 `_build_bag` 单个任务 104–140ms：资源用途核对、本条查找两个很少打开的窗口每次都完整排版，旅记工具条先设文字再入树；设置页里的声音输出设备窗口另占约 20ms。现在这三个窗口保留节点与入口，内容在第一次打开时才建；工具条先入树再设文字。真实 GL 六区传送两遍：提交阶段最大单帧 104–140ms → 32–87ms，行囊页 19–40ms。`ui_text_order` 9→17 项（换回旧文件 6 项失败），打开这些窗口的十余套既有回归通过。苔钟庭首次进入的 `append_inventory_item`、设置页其余控件与制图初始化仍有 30–80ms 的任务。见[报告](report/20261102_t03_arrival_commit_stalls.md)。

## 2026-11-02：传送与读档时两个最大的构建任务（T03 子项）

传送、快速旅行和读档不经过边界预读，构建阶段在主线程同步解码目标地区的远景与装饰大图（`_background_art` 100–146ms）；岩体外露边和修剪是全量 n² 扫描（`_background_cave`，苔钟庭最高 268ms）。现在构建前在工作线程读入并持有目标主题的五张大图，岩体几何改为 512px 网格只取附近岩体，片段与顺序与原算法逐字相同。真实 GL 六区传送两遍：最慢构建任务 102–268ms → 24–109ms，两个任务分别降到 2–11ms 与 14–49ms。`world_rim` 新增与原算法逐字比对（六区＋随机岩体）共 10170 项，两种反向改坏均失败；`world_async_loading` 504 项。加载器改为按阶段记录最大单批：现在最大一帧在到达提交阶段（95–306ms），敌人生成、练习靶与收集物仍有 30–110ms 的构建任务，待后续批次。见[报告](report/20261102_t03_teleport_build_stalls.md)。

## 2026-11-01：六位 Boss 动作补帧与主线衔接（V02 子项）

交付 48 张源图／288 个新姿势；286 个接入主线图集（262 个当前动作、24 个备用普攻），铜根主教两张向蹲姿过渡的画稿仅保留源图。保留主线桥接、站姿直接回待机、原有收招窗口及既有颜色校准，重新校准新帧。验证与边界见[本批报告](report/20261101_boss_motion_v6.md)。

## 2026-11-01：手柄右摇杆可以滚动长文（U05 子项）

旅记正文、物品说明、工作台详情和来源与许可等长文原本只能用鼠标或键盘翻页，手柄看不到可视区以外的内容。现在打开任意界面或对话框时，右摇杆（游戏中未使用）上下滚动当前阅读区：优先最内层对话框（含挂在关卡下的），焦点所在的可滚动区域（含原生列表）优先，否则滚动面积最大的正文；按推杆幅度变速，不足一像素累积，沿用手柄死区，滚到文末停住。新默认套件 `reading_scroll` 24 项，去掉滚动调用的反向检查 5 项失败。实体手柄的速度与手感待 T04。见[报告](report/20261101_u05_stick_reading_scroll.md)。

## 2026-11-01：手柄十字键能走遍所有对话框（U02／U06 子项）

在真实 World 里对四个主页面和 21 个对话框只用十字键做焦点搜索，发现：Godot 只在同一个顶层控件里找邻居，对话框按钮行和正文互不相通。打开在“取消”上的对话框（危险字幕、手柄校准、主动观察、存档槽、旧旅途、陪练、钟龛回访等）按十字键进不了选项，多数工作台窗口也走不到自己的“返回”按钮。此外，滚动列表裁切项、禁用按钮死胡同和设置页几何误选也会让控件到不了。新增通用对话框焦点桥：对话框显示或焦点移动时只补缺失链接，作者写的邻居优先，安全的默认焦点不变；另外补了两处显式配对。新默认套件 `dialog_dpad_focus` 122 项（含真实手柄事件、关卡节点下的对话框、裁切列表随焦点滚动），桥接不生效时 21 项失败。只读正文、LineEdit 左右键与实体手柄手感不在本批。见[报告](report/20261101_u02_dialog_dpad_focus.md)。

## 2026-11-01：同材质平台不再一模一样，岩体去掉镜像万花筒（V03 子项）

普通岩台原本全部落到同一切片、同一朝向，关卡数据里作者写的整块 `flip_h` 也没有生效；大块岩体的两格镜像平铺在折叠轴交叉处出现四向对称花纹。现在每个地区按图集手工挑出一组可互换的岩台切片，按平台 id 选择切片和朝向（作者朝向优先，重建后外观不变，仍然一块平台只用一种切片；桥与首领地面不翻转）；岩体改为两层错位镜像按低频噪声混合，再加连续扭曲，不引入新接缝。洞穴边缘、通道壁柱与岩体共用逐字相同的采样代码。`world_material` 2825→2832 项，用旧选择逻辑的反向检查 492 项失败；GPU 岩体探针 12→20 项，真实墨岩折叠交叉处的镜像差异从 0 升到 0.057；其余五组 GPU 像素探针通过，真实 GL 前后对比图已存。各房间切片是否协调、低端显卡的帧时间待 T04。见[报告](report/20261101_v03_repetition.md)。

## 2026-11-01：掷钩键也有输入缓冲（C01 子项）

普攻与冲刺有 0.10 秒动作缓冲，掷钩却只在按下那一帧判断，挥针收招、冲刺末尾或欠收势期间提前按就被吞掉。现在掷钩并入同一缓冲（优先级冲刺 > 普攻 > 掷钩），最新指令替换、只执行一次、过期作废、欠账长于缓冲时等到还清（冲刺取消收招后在冲刺中按下也一样）；执行时仍先尝试钩索牵引。`player_action_buffer` 32→42 项，用旧控制器的反向检查 6 项失败，`melee_recovery` 70 项通过。远程压制强度待 T04。见[报告](report/20261101_c01_hook_buffer.md)。

## 2026-11-01：对话框都在一屏之内（U01／U06 子项）

在最小 17 和最大 26 号阅读字号下，逐个打开四个页面的全部对话框，检查窗口与按钮的位置：“浏览旧旅途”第一次打开时高 1414px，约两屏高，“返回设置”在屏幕外，与字号无关。原因是自动换行的说明文字没有宽度，按每行一个字撑高了窗口。指定宽度后窗口为 900×620；其余 20 个对话框都在屏内。新默认套件 `dialog_viewport_fit` 110 项，用旧文件的反向检查 1 项失败。见[报告](report/20261101_u01_dialog_viewport_fit.md)。

## 2026-11-01：掷钩收招也可取消，欠下的收招照样要还（C01 子项）

掷钩（0.42 秒）原整段锁死跳跃与冲刺，与普攻规则不一致。现在掷钩与普攻同规则：起手和判定帧照常承诺，收招可被跳跃、蹬墙跳、二段跳或冲刺打断，剩余收招记入同一把收势锁，还清前不能再挥针、掷钩或施放线术，所以“掷钩→取消→下一击”不快于原 0.42 秒；线术仍保留完整收招。`melee_recovery` 56→70 项（真实输入），移出可取消列表的反向检查 7 项失败。掷钩键无输入缓冲、远程压制强度与整体手感待 T04。见[报告](report/20261101_c01_hook_recovery_cancel.md)。

## 2026-10-27：世界观与剧情十批追问升级

重设计寻找阿禾的主线、人物动机、主角亲历手记与三结局回访；合并重复追问，当前 85 组、343 句回答，旧 128 组快照仅恢复已确认的历史旅记。停止以行数配额作为叙事质量指标。来源检查、主线/结局数据校验、导出审计及 Godot 4.6 隔离夹具 1078 项通过；4.6.1 完整世界 CI、自然游玩、实体手柄与最终环境演出分别验收。#405 → #415 的顺序与验证边界见[本轮明细](UPGRADE_NARRATIVE_TEN_BATCHES_20261027.md)。

## 2026-10-27：房型混响基准与跨区交接（S03 子项）

重复读取章节不再把房型 wet 偏移当作新基准。共享效果器按导演持有临时混响，接手时取消旧淡化，旧区域退出不覆盖新区域；Main 安装新地区参数时明确结束旧房型调整，最后持有者退出恢复原始 wet。保留原房型偏移、0.6 秒过渡、音量/静音与六区空间参数。Godot 4.6.1 实际效果器与 Main 方法受控夹具 145 项、原音量 37 项共 182 项通过；旧导演与缺少 Main 交接的反向检查分别失败 56／26 项，5 个运行器测试方法通过。耳机/扬声器实听与自然全流程仍 OPEN。见[报告](report/20261027_s03_room_reverb_handoff.md)。

## 2026-10-25：再追加五批游玩进度事务

在#242—#251后再新增五个完整PR：归途结领取/召回复核、真实独立施放训练与进度、挑战胜利待领取与重启重试、制图师三商品核价/保存、永久拾取与来源台账同档提交。补齐挑战钟/残迹/失败拾取物的实际交互动作，保留并行叙事UI审查修正。五批逐项PR、报告、输入SHA、正反例与已知边界见[追加五批台账](UPGRADE_FIVE_BATCHES_20261025.md)。本地相关GL与npm/campaign通过，远端CI以当前PR头为准；46项最终游戏验收仍OPEN。

## 2026-10-25：冲突修复后的十批完整升级

前置#241已解决冲突并合入；后续新增十个独立PR，按相关功能、状态边界和回归成批交付。包括按需补给、方案管理、旅记工作台、手柄校准、已知地图目录、声音地标、心愿交付预览、整单制作、存档核对与实体升降安全。各批PR、报告、输入SHA和正反例见[十批台账](UPGRADE_BATCHES_20261025.md)。保留并行审查的默认死区0.2及菜单输入隔离修正；已有八批与前置进度图#228不计入本轮十批。46项最终游戏验收保持OPEN。

## 2026-10-24：地形挡住时敌人声音变闷，危险提示仍清晰（S03 子项）

敌人音效原只按距离衰减，隔整面岩壁与同屋一样响。现在播放时沿 AI 同一条视线射线（含岩体与流式碰撞段）检查到最近玩家：被挡住时普通音效降 10 dB，前摇、Boss 吼声／转阶段、击杀确认等声部优先级 0 的危险与确认提示只降 4 dB；距离衰减、总线与声部抢占不变。`enemy_tactical_roles` 新增 7 项走真实播放路径（286→293），两组反向检查分别 2／1 项失败。取值与听感待人工验收。见[报告](report/20261024_s03_enemy_occlusion.md)。

## 2026-10-24：后续八批升级（串接 PR）

按台账新增改键退路、八套构筑管理、多层邻室提示、图钉查看、旅记阅读书签、可回看手册、已获能力短自述，以及编辑器冷/暖/提前退出生命周期与CI发布门。各批实现、输入SHA、正反向回归及PR链接见[八批台账](UPGRADE_BATCHES_20261024.md)。前置进度图#228、导出审计#229不计入八批；46项最终验收仍OPEN，组件检查不替代自然流程和人工体验。

## 2026-10-24：战斗内容在 HUD 后方时 HUD 让开（U03 子项）

左上生命／绯线卡组与左下技能／战具卡组原为不透明固定卡片，镜头靠边时可完全挡住玩家、敌人与敌方弹道。新增 `hud_occlusion.gd`：玩家、驻留敌人受击框与其存活攻击效果（光束按全长）在屏幕上与某组重叠时，该组约 0.1 秒淡到 30%，离开后恢复；两组独立判断，只改透明度。正式 World `ui_world_integration` 新增 12 项（按实际镜头反算位置，含已释放效果被跳过），三组反向检查分别 3／1／1 项失败，原生 GL 前后对照截图。淡出取值与混战观感待 T04。见[报告](report/20261024_u03_hud_occlusion.md)。

## 2026-10-24：绯线条标出治疗阈值与当前线术费用（U03 子项）

HUD 绯线条原只有填充和数字，治疗与线术是否够用要看下方治疗行和技能卡。现在条上叠加刻度：治疗费用处一道刻痕、当前激活线术费用处一枚菱形，绯线够时点亮、不够时暗铜；费用随契印、铭饰与校习方向变化，空槽或休眠不画。每帧读取与治疗门槛、技能卡相同的实际数值。`ui_world_integration` 新增 10 项（正式 World），两组反向检查分别 6／2 项失败，原生 GL 截图两张。醒目程度待 T04；危险优先与战斗遮挡仍 OPEN。见[报告](report/20261024_u03_thread_thresholds.md)。

## 2026-10-24：导出审计覆盖预设与运行时资源（T05 子项）

旧工具会让空／缺字段预设与运行时 JSON／着色器误排除静默通过；现在坏配置明确失败，全部显式可达资源检查排除，过滤匹配对齐 Godot 的大小写、res:// 前缀、空格与通配规则。17 个测试方法、10 组同输入新旧对照、两平台 93 脚本场景／3,730 引用资源及完整 npm／campaign 通过。本批未构建新包或做玩法／实机验收，全部 46 项最终验收保持 OPEN。见[报告](report/20261024_t05_export_audit_coverage.md)。

## 2026-10-24：普攻收招可取消、欠下的收招仍要还（C01 子项）

原先整次挥针期间跳跃与冲刺全部锁死。现在起手与判定帧仍不能取消；判定帧结束后，普攻收招可被跳跃、蹬墙跳、二段跳或冲刺立即打断，跳过的收招记为欠账，还清前不能再挥针、掷钩或施放线术（期间普攻停在缓冲，HUD 显示“收势”），所以连挥节奏不会快于不取消。掷钩与线术保留完整收招。欠账长于输入缓冲时缓冲延长到还清，不吞刀。`melee_recovery` 35→56 项（真实输入）；关闭取消、不记欠账（节奏 0.300s＜0.340s）、判定帧可取消、不延长缓冲四组反向检查分别 7／4／8／1 项失败。手感与参数待 T04。见[报告](report/20261024_c01_recovery_cancel.md)。

## 2026-10-24：伏击、报警与支援的可读提示（B01 子项）

伏击者从蛰伏现身时播放撕丛断线声、头顶红色爆线，并原地停 0.35 秒面向玩家后才行动；报警者呼叫时两记降 B 铜铃叠短号、两道金色圆环；灰旗支援起手即有专属引导声。三个声音由 `generate_sfx_pack.py` 新配方合成（新增 `--only`，未重编其余 47 个），清单登记为 wired。另修复 AudioDirector 把蛰伏 `lurk`／守点 `hold_post`／回岗当作交战：区域里有驻留护卫或伏击者时战斗音乐一直不退、并提前播放警觉声；敌人新增 `combat_engaged()`。`enemy_tactical_roles` 264→286 项，两组反向检查各 2 项失败，原生 GL 画面已存。专属动作帧需美术，听感与 T04 自然可读性仍 OPEN。见[报告](report/20261024_b01_role_cues.md)。

## 2026-10-24：实际窗口关闭的音频与加载任务收尾（T03／T05 子项）

同最终新World探针向自有PID窗口发送真实WM_CLOSE，旧自动退出实际留下12个Ogg实例（exit0仍有ObjectDB warning）。新增每树唯一关闭所有者：树内捕获声音、释放真实拥有者、结束缓存寿命并有界等弱引用退役。ready、暂停重复关闭、启动reader/人物素材任务仍pending时重复关闭三组原生均零ERROR/warning；旧安装反向仍被拒绝。最终9124项输入书签一致，8项直接发布输入raw字节一致；5套CPU及两道完整npm门通过。Windows回归隔离同时设置APPDATA，历史不完整书签保留且单列。46项最终验收保持OPEN，未合并main。见[报告](report/20261024_t03_window_close.md)。

随后在外部已发表整合头44ffc125另验9166项不变输入：quiet/legacy/wish/capacity与退出5套CPU、两道npm门及三种原生窗口退出均零ERROR/warning，8项直接输入与该树原字节一致；缓存来历与新旧证据范围另列，未冒称包含后发PR222或最终发行验收。

补齐默认入口漏测：早先夹具在树初始化后加载World，首次即时加关闭节点会在真正项目入口报root busy；普通整合外部207f延迟安装与同idle去重。no-script真实项目反向3 ERROR/1 warning、正向零ERROR/warning，3播放/6播放器pending0；7项发布输入与9167书签核对。44标准CPU三名fixed-clock列表缺陷单列，未把实际默认时钟回填为固定60。原/新边界与失败保留在同报告。

## 2026-10-24：真正突进取得与原静靴回访（W03／A01／T04 子项）

从原主教297种子实际跨C4→C5原运书线→C3夹层→C1，67步伤害开启输入取得真正thread_dash、观察实际动作/位移/自然冷却、穿原能力门自动收静靴×1并回灯。原生五PID全部零ERROR/warning，1扣血/0治疗/0死，精确保留329钱包、23种物品与原构筑；九类错误证明拒绝。静靴原陷阱判定功能尚未接入，奖励价值/其它回访与46项最终验收保持OPEN。见[报告](report/20261024_w03_earned_dash_return.md)。

## 2026-10-23：黑曜绞盘、军墓回环与镜前存档（W01／W02／W05／A01／U04／T04 子项）

从正常营地287钱包存档以84步实际输入开灰坑绞盘、免费轴梯物理回营地、登塔对话修女、旗桥军墓F收第五证言、实际回营地并抵镜前F安坐；5扣血／4耗能治疗／0死，无生产几何或参数改动。原生GL新PID精确保留389钱包、24种物品、19补绘及全部构筑／故事／捷径；九类错证明拒绝。首领解锁但未战，镜前正常seed已归档，下一批真实Boss死亡重试／四招胜利继续；46项保持OPEN。见[报告](report/20261023_t04_obsidian_tower.md)。

## 2026-10-23：黑曜下路净空、免费轴梯与正常营地读档（W01／W02／W05／A01／C01／U04／T04 子项）

修复两段下路坡道被洞窟bulk填回、550px上层砌道厚度堵住下路、免费轴梯实心码头封顶；位置／战斗参数不变。普通步行／单跳夹具同脚本旧数据失败、修复通过，六章旧新生成隔离对照仅C5变化。36步开启伤害从正常297存档实际离开C4、付50购图、走免费路线并营地安坐，3扣血／4疗伤／0死；新PID精确保留287钱包、23种物品、12补绘与构筑，六类错误证明被拒绝。正式GL双进程零ERROR／退出warning；组件回归与历史失败详见报告。正常存档未获突进，已纠正#196相关说明；46项最终清单继续OPEN。见[本批报告](report/20261023_w02_obsidian_camp.md)。

## 2026-10-23：野外死亡不会隔空开启首领（G02／T04 子项）

正常西路死亡揭示复活下一帧会远程开启已解锁首领，改为World仍需钟门F；非World及试炼重试保留。新增默认World回归与同最终旧条件4项反向失败；五PID伤害开启实际输入完成三死、两次返程F找回，259→130→259→130→65→130，旧129结被65替换。库存／构筑／补绘精确不变，七类错证明拒绝。Boss自然重试成本仍待验，46项保持OPEN。见[报告](report/20261023_g02_earned_death.md)。

## 2026-10-23：温室西侧辐条实际物理回环（W01／W02／W05／T04 子项）

从正常根牢存档以 30 步伤害开启 Input 实际走完树心—根牢—西侧辐条—入口底层—原路回树心安坐，0 扣血／疗伤／死亡。无生产几何缺陷，未改地形或战斗参数；已有 west_spoke 补绘不作回环证据。新进程精确保留 259 碎钱、20 种物品及数量、16 补绘与完整构筑；六类错证明准确拒绝。失败诊断保留，46 项最终清单继续开放。见[本批报告](report/20261023_t04_greenhouse_west.md)。

## 2026-10-22：树冠回程桥与铜根主教实战（W01／W02／W05／B03／C01／U04／T04 子项）

树冠最后回程藤板嵌入实心桥，现将西端原位改为单向玻璃藤、东侧土路独立生成；175 项普通跳回归旧数据失败、修复及重建场景通过。27 步开启伤害实际续跑从 #194 正常存档回升树冠、开启完整 22 HP 铜根主教，四招均实际出招，战后返回安坐；3 次扣血、1 次疗伤、0 死亡。新进程精确保留 297 碎钱、21 种物品、17 条补绘与胜利；六类错误证明被拒绝。已同步支援敌人 main，六套 GL 与静态检查通过，组件退出 warning 保留。西侧完整回环、后两区和六区最终验收继续 OPEN。见[本批报告](report/20261022_w02_crown_bishop.md)。

## 2026-10-22：灰旗支援、军墓治疗与休眠取消（B01 子项）

灰旗小鬼新增支援职责：看见玩家时，为同一遭遇内 260px 内的受伤同伴引导 0.9 秒、回复 1 HP，8 秒冷却；受击、绊倒、干扰、诱饵、遮挡、脱战与休眠均可取消，不能治疗自身、其他支援者或 Boss。沿用军墓原有长枪兵＋灰旗组合，正式 World 自动 AI 治疗与非奖励结算已验证，并保存原生 GL 画面。264 项职责回归、10 套相关 GL、两种反向检查、双轮导入及静态检查通过；已有组件退出 warning 保留。专属动画／声音、自然流程可读性与难度继续 OPEN，46 项最终清单不关闭。见[本批报告与画面](report/20261022_b01_support_enemy.md)。

## 2026-10-22：根牢台阶通道、下劈实战与拉杆回程（W01／W02／W05／A01／C01／U04／T04 子项）

根牢台阶与树心墙仅留 30px，角色宽 34px，普通下行被卡住；台阶右端缩短 40px 后留 70px 通道，170 项普通双向路线回归通过，相同最终夹具在旧尺寸失败、重新生成场景通过。10 步开启伤害实际续跑正常下劈击败守卫、开拉杆并返回安坐，0 扣血／疗伤／死亡；独立进程精确保留 243 碎钱、20 种物品、16 条补绘与拉杆，六类错误证明被拒绝。相关回归及静态检查通过，两条组件退出 warning 保留。温室首领与六区最终验收仍 OPEN。见[本批报告](report/20261022_w02_greenhouse_vault.md)。

## 2026-10-22：温室免费藤架出口、树心能力与连续读档（W01／W02／W05／A01／U04／T04 子项）

免费藤梯出口被藤架与生成码头的实心底面封住，现原位改为玻璃藤单向桥并同步生成器；相同最终普通跳夹具旧数据失败、修复后 161 项通过，六章生成对照仅预期码头两字段不同。从 #192 正常战后存档以 65 步开启伤害的实际输入购图、走免费藤梯、取得下劈／证言并安坐树心，9 次扣血、4 次疗伤、0 死亡；新进程精确保留 235 碎钱、20 种物品与 15 条补绘，六类错误证明被拒绝。四套相关 GL 与静态检查通过，洞窟退出 warning 保留。根牢、首领与六区最终验收继续 OPEN。见[本批报告](report/20261022_w02_greenhouse_trellis.md)。

## 2026-10-22：灰冠螳将、实际格挡与战后重启（B03／A01／W05／T04 子项）

从 #191 正常赚取的索引存档，用 9 步开启伤害的实际输入击败完整 22 HP 灰冠螳将，四种招式均实际出招，完美格挡 1 次，2 次扣血、0 次疗伤、0 死亡，并返回原钟龛。已同步 main 的文字排序／归途结修复，新进程精确恢复 186 碎钱、17 种物品数量、13 条补绘与实际胜利；六类错误读档证明被拒绝。四套相关 GL 和静态检查通过，组件退出 warning 保留。生产 Boss／玩家参数不变，六区、多构筑与人工验收仍 OPEN。见[本批报告](report/20261022_t04_salt_judge.md)。

## 2026-10-22：索引钟龛起跳净空与下层书库回程（W01／W02／W05／A01／T04 子项）

天顶续跑后发现索引钟龛与上方落脚板仅留 82px，小于角色 84px 高度；板底收薄 8px 后净空 90px，普通跳可抵达原位钟龛。164 项局部回归、最终旧数据反向失败、三套相关 GL 与静态检查通过；六章路线退出 warning 保留。22 步开启伤害实际续跑正常收取证词、钟壳格挡、开拉杆并返回安坐，3 次扣血、1 次疗伤、0 死亡；独立进程恢复 156 碎钱、16 种物品精确数量与 12 条补绘，五类错误证明被拒绝。灰冠螳将与六区最终验收仍 OPEN。见[本批报告](report/20261022_w02_salt_index_clearance.md)。

## 2026-10-22：盐白书库天顶盐桥与正常登顶续跑（W01／W02／U04／T04 子项）

天顶楼梯上方的生成地形把悬桥连成 104px 实心封板，实际输入与普通跳夹具均被挡住；现保留桥位，改用可从下方穿过的已有薄纸桥，东侧石台独立生成。同步新 main 的伏击／报警／守点行为后，48 步开启伤害续跑从 #183 已赚取存档正常购图、登顶、补绘 8 条笔记并实际安坐；2 次扣血、2 次耗能疗伤、0 死亡，新进程精确读档通过。160 项局部检查、六套相关原生 GL、四类重启反向证明及静态检查通过；三套夹具退出 warning 保留。六区、书库 Boss 与人工验收仍 OPEN。见[本批报告](report/20261022_w02_salt_crest.md)。

## 2026-10-21：区域切换时界面重建不再单帧卡顿（T03 子项）

逐步计时发现切区尖峰来自每次重建界面外壳：设置、行囊、构筑页各 105–260ms 一步。原因是控件在加入场景树前排版文字（每个约 4ms，与字体无关），且 1–2MB 标题图随旧界面释放后每次重新解码。`_label`/`_button` 改为入树后再设文字，标题图共享缓存，开关、地图商人/召回对话框与图钉工具栏同样调整；提交阶段最慢批次由 130–260ms 降到 19–37ms。新增不依赖计时的默认套件 `ui_text_order` 9 项，十余套界面回归通过；地形构建阶段的大批次另列。见[报告](report/20261021_t03_ui_rebuild_stall.md)。

## 2026-10-21：归途结只落在永久地面（G02 子项）

死亡掉落的归途结取最后安全地面；原先站在升降笼、脆地或能力门上也会记录，笼子开走或门开启后归途结可能悬空。现只在脚下是永久 `StaticBody2D` 时更新（排除 `AnimatableBody2D` 升降笼、`fragile_terrain`、`phase_gate` 与锁门），危险区规则、Boss 场外检查点与二次死亡替换保留。新增默认套件 `death_cache_placement` 9 项（真实升降笼与 MainLevel 生成的门），退回原逻辑失败 5 项；相关存档与区域套件通过。见[报告](report/20261021_g02_return_knot_placement.md)。

## 2026-10-21：下劈可在地刺上反弹（C01 子项）

下劈原先只能弹敌人，落到地刺上只会受伤。`MainLevel._hazard` 现把静态地刺标为可反弹表面（孢子烛台、钟舌、塌陷苔地不标）；下劈攻击框碰到地刺且中间无地形时，沿用敌人命中的反弹，不回绯线、不顿帧，并给 0.12 秒地刺接触宽限。新增默认套件 `spike_pogo` 14 项（真实输入与生产地刺），拿掉反弹或宽限各自失败；近战恢复、战斗与两区体验套件通过。见[报告](report/20261021_c01_spike_pogo.md)。

## 2026-10-21：敌人职责落到行为——伏击、报警与守点（B01 子项）

46 种敌人新增 `tactical_role`（巡逻、伏击、护卫、远程、空中、报警、Boss），生成器同步。伏击者原地蛰伏、玩家进入 150px 才现身，脱战回原位；报警者首次发现玩家时通知 420px 内空闲同伴，同伴只搜索到自己领地边缘且需亲眼看到才进战；护卫失去目标后回岗。护卫守点不巡逻。三处离入口不足 200px 的伏击点及铸雨渠抵达后首战 E01 改为巡逻。新增默认套件 `enemy_tactical_roles` 184 项，拿掉任一新行为都会失败；相关敌人与区域套件、npm、campaign 通过。实战可读性与难度待 T04。见[报告](report/20261021_b01_enemy_tactical_roles.md)。

## 2026-10-21：按真实运行时引用审计发布包内容（T05 子项）

新增 `tools/audit_export_contents.py`：从主场景与自动加载跟随 `res://` 路径和 `class_name`，逐预设要求运行时文件不被排除、开发用脚本/场景必须排除、引用文件存在、不出现动态拼接的脚本路径。当前 main 有 14 个回放、夹具、探针、验证辅助与样张文件原会打进两个桌面包，`exclude_filter` 已补齐，审计通过（81 个运行时文件保留）。负面单测覆盖四类错误，`npm test` 与发布候选工作流均运行审计。见[报告](report/20261021_t05_export_audit.md)。

## 2026-10-21：Boss 消散后的 HUD 与钩索实际续跑（U03／B03／T04 子项）

HUD 原先在有效性检查前把已释放 Boss 引用赋给 Node，战后每帧报错并中断旅记刷新；现先验证引用。既有 UI 整合增加 5 项正常消散检查，恢复旧代码会失败。开启伤害的 31 步实际续跑从 #182 已赚取炉前存档击败 26 HP 执剪者，四招均实际出招，取得誓牌／钩索／工牌并双向通过能力门；2 次扣血、2 次耗能疗伤、0 死亡。新进程保留 124 碎钱和全部数量；错钱包、小数数量和缺失 PID 均被拒绝。最终完整双进程零 ERROR／warning；两套组件退出警告保留。六区、其余 Boss 与人工验收继续 OPEN。见[本批报告](report/20261021_u03_boss_hud_retirement.md)。

## 2026-10-21：水轮回程栈桥通道（W01／W02／T04 子项）

旧生成地形把栈桥下方封成 104px 实心板，真实 Player 普通跳和二段跳都会撞顶；栈桥现为可从下方穿过的金属格栅，两侧实体地形分开生成，两份生成脚本同步。294 项局部检查与五套相关原生 GL 通过；恢复旧数据会触发跳跃失败。正式 World 从 #180 已赚取存档完成 51 步输入续跑，打开水轮捷径、返回泵房、抵达炉前钟龛，4 次扣血、4 次耗能疗伤、0 死亡；不写位置或授予物品。章节路线夹具退出的 1 条 ObjectDB warning 保留。六区、多构筑、Boss 和人工验收继续 OPEN。见[本批报告](report/20261021_w02_spillway_bridge.md)。

## 2026-10-21：投罐落地预警与实际爆炸遮挡（E02／T04 子项）

正常投掷原先在落地预警结束前被 1 秒寿命回收；现在有效落地后完成原 0.35 秒预警，空中超时／行程限制仍生效。爆炸遮挡从碰撞前的空中点起算，修复墙面漏挡与 World 地面零距离误挡。既有 seal_combat 保留 138 项并增加 56 项，最终 194 项和六套相关 GL 通过；真实输入从 #180 已赚取渡槽存档走到溢流庭，投罐 3→2、地面敌人 2→0、碎钱 24→32，0 死亡。旧实现 13 条预期失败，只保留寿命修复时相同 World 路线仍失败。构筑事务夹具的退出 warning 保留；六区与人工验收继续 OPEN。见[本批报告](report/20261021_e02_pot_landing_fuse.md)。

## 2026-10-21：正常收入购图、补绘与完整进程重启（T04 子项）

修复同帧起跳误入自动管道，以及商店 Tab 焦点被背包快捷键抢走／关闭后回放按住 F9 的问题。新档开启伤害：能力与证词回访后以沿路 48 碎钱支付渠图 30＋绘针 10，继续到钟龛补绘 7 条笔记并打开无定位地图；42 步、4 次扣血、4 次耗能疗伤、0 死亡。完整退出后用另一 Godot 进程读档，钱包 24、全部物品／地图／补绘／捷径恢复；8682 份源冻结一致，两个进程零 ERROR／泄漏警告。错误预期钱包与小数材料数均被拒绝。六区、多顺序、多契印及人工验收仍待完成，不关闭 T04。见[本批报告](report/20261021_t04_cartography_journey.md)。

## 2026-10-21：headless 下后台纹理加载就地执行，消除 Dummy 渲染器 RID 竞争（T03 子项）

导出包 headless 启动检查偶发 `Initializing already initialized RID`：Godot 4.6.1 Dummy 渲染器的纹理 RID 表不是线程安全的，后台纹理任务与主线程同时建纹理会损坏它。`BackgroundResourceJob` 与 `PlayerArtWarmJob` 在 headless 时改为调用方就地加载并按原所有者约定交出结果，GL 下仍走后台线程。新增默认套件 `background_texture_contention`：去掉修复时 headless 4/4 失败，修复后 headless 5/5、真实 GL 2/2 通过；相关预热、退出与启动预算套件两种渲染器均通过。见[报告](report/20261021_t03_headless_texture_race.md)。

## 2026-10-21：密集图钉纸内布局与真实落点引线（U04 子项）

六区 639 组合法密集图钉基线中，实际字体有 128 组文字框出界；现在按真实尺寸排布并限制在地图纸内，超距号码以细引线指向原投影点。区域／总览与普通／旧大编号共 2,556 组、最终四套原生 GL 断言通过，两种反向检查会拒绝；退出警告仍保留。#166 的旅记分类与敌人记录已回填，46 项最终验收不关闭。见[本批报告与真实画面](report/20261021_u04_pin_boundaries.md)。

## 2026-10-21：烛台落点与开启伤害的三地区回环（T04 子项）

书库烛台伤害区原本超出平台右沿 20px；移入平台内部并把二段跳拾取放到左侧安全边缘。新档、伤害开启的真实输入回放已完成苔钟庭—铸雨渠—盐白书库—苔钟庭：取得攀墙/二段跳、回访证词、双向捷径与重建 World 读档，26 步、3 次扣血、2 次耗能疗伤、0 死亡，8679 份源前后一致，退出零 ERROR/泄漏警告。购图扩展尚未通过，不算六区自然流程或人工验收，不关闭 T04。见[报告与重放方法](report/20261021_t04_candle_route.md)。

## 2026-10-21：固定地图控件复用 HUD 字体，缩放内容保留共享 MSDF（T03 子项）

地图标题、图钉工具栏与长提示原先也生成缩放字形缓存，首次图钉控件约 109ms。现在只给实际缩放内容使用 MSDF，固定控件沿用 HUD 字体：同脚本图钉约 109→6.8ms、面板 68.6→10.9ms，控件与显示时机不变。六套初轮断言通过并保留旧退出警告；复验时 main 复验图钉 150／六区异步切换 492 项退出零警告。全段短测仍出现约 185ms 构建尖峰，未证明整体最大帧改善，T03 不关闭。见[报告与真实 GL 对照](report/20261021_t03_map_font_scope.md)。

## 2026-10-20：敌人落点搜索先排除无法胜出的候选（T03 子项）

铸雨渠 E04 的备用落点搜索反复检查已不可能胜出的点。沿用候选、评分、同分顺序和全部净空规则，只先比较评分再决定是否查几何；同脚本完整生成约 226ms→7.3ms，查询 1371→44，落点/支撑/移动边界相同。新增旧算法对照 737 项、五套实机断言、反向退化验证、双轮导入及静态检查通过；死亡夹具退出警告保留。固定预热 QA 组合最大采样帧 223→154ms，不等于单独 main 或最终目标帧率。详见[本批报告](report/20261020_t03_enemy_spawn_pruning.md)，T03 继续开放。

## 2026-10-20：启动期预读主角图片（T03 子项）

132 张身体/分层待机图片在独立后台任务预读，与原启动准备重叠，Player 接管后释放临时引用，可选待机缺失保持回退。同脚本隔离短测的首次主角提交 1.345 秒→4.4ms，最大采样帧间隔 1.352 秒→223ms；World 场景初载约 1.1 秒仍在。最终预热与启动预算断言通过，实际源项目以原 60 FPS／1200 帧首启及恢复写回通过、退出零警告；局部预算/恢复夹具的退出警告仍保留。未验收最终发布包、长跑整合或自然流程，不关闭 T03。见[本批报告与证据边界](report/20261020_t03_player_art_prewarm.md)。

## 2026-10-20：固定组合三十分钟生命周期复验通过（T03 子项）

9476eea9 在两轮热身后实测 1822.659 秒，301 次切区／43 次死亡、903 次界面开关，8672 份源前后一致；退出零 ERROR／warning／泄漏，最终孤立节点和声部为 0，静态内存净增长约 2.93 MiB，在原预设上限内。旧 b04a1b09 的失败记录保留。该组合不含后续 #171，最大帧间隔 1.4295 秒、隔离帧率和最终发布包仍待验收，不关闭 T03。见[完整报告与来源](report/20261020_t03_runtime_soak.md)。

## 2026-10-20：后台资源读取的明确所有权（T03 子项）

独立 4.6.1 空项目中，内建异步资源接口 100 次读取留下 100 个零引用对象；显式 Thread 读取与回收没有泄漏。角色图集和邻区纹理预取改为持有后台任务，保留原并发／帧预算／代际检查；程序纹理不进入导入图片通道。最终图集预热 833／组合 834 项退出零泄漏，组合短测 21 次切区通过。固定新源码已启动 30 分钟复验，T03 尚未关闭；旧 30 分钟失败记录不撤销。见[本批报告](report/20261020_t03_background_resource_ownership.md)。

## 2026-10-20：移动、技能与机关的瞬态装饰预算（V04 子项）

临时残影、疗伤／技能附加线和拾取／开路光圈共用 24 个 CanvasItem 单位，移动 12／状态 12／环境 8；实际伤害、动作与抓钩连接线保持完整。整组准入、创建者退出与跨区清理、嵌套低层级已接入；新增 50 项与扩展后的 44 项真实 GL 像素／预算检查通过，旧生成路径 10 项失败。十套最终相关 GL 及两张受控 World 取景见[本批报告](report/20261020_v04_secondary_effect_budget.md)。自然混战、舒适度与帧时间仍待验收。

## 2026-10-20：持续完成清单

逐项范围与最终证据统一记录在 [46 项升级完成清单](UPGRADE_COMPLETION_CHECKLIST.md)。近期 #154–164 分别补充战具源图、全局动作预算、音乐续播、空间接敌音、构筑预览、字幕续读、界面改键、HUD 可用状态、旧旅途浏览、主角短回应和真实音频预算；它们已经完成的子项不再作为未开发项重复安排。旧汇总表保留历史，不以“46 减去 PR 数”计算剩余工作。

## 2026-10-20：六区长时压力与持久角色音频清理（T03，长跑终态失败）

新增真实 World 生命周期 runner：两轮六区热身后计时，逐轮采集内存、纹理、节点/资源、孤立节点、声部和书签，并验证旧敌人引用与最终音频清理。发现并修复跨区时角色短音效节点每轮多八个及滑墙声音无法再次播放。定向回归通过；固定 b04a1b09 的长跑已完成：热身后测量 1815 秒、280 次切区和 40 次死亡，同位置节点均为 1234，最终音频与孤立节点已清理；退出仍有 15 个零引用 RefCounted 泄漏实例，长时验收失败，不关闭 T03。详见[报告](report/20261020_t03_runtime_soak.md)与[运行协议](RUNTIME_SOAK.md)。

## 2026-10-20：修复正式 World 跨区音乐进度丢失（S01）

长时压力准备发现 MainLevel 的音频清理顺序让 Director 无法读取离开前的播放位置。现先捕获乐句、再释放播放器，真实 World 新增回归在修复前两项失败、修复后六套通过；独立 Director 测试不再代替正式宿主边界。实听与长期稳定仍待验收，见[报告](report/20261020_s01_world_music_retirement.md)。

## 2026-10-20：改键覆盖全部操作与恢复默认按键（U06）

设置页的字幕、震动、闪光、镜头等项都已生效，改键的保存、冲突检测和保留键也已完整，实测改键在重启后保留。缺的是覆盖面和退路：原来只有 9 个动作能改，左右移动、上下以及四个永久能力（回声钩索、钟壳格挡、灯影相位、王冠共鸣）都不能改；改乱了也没有恢复默认的办法。现在 17 个动作都能在设置页改键，规则沿用原有的冲突与保留键检查（冲突时写明撞上的动作）；新增“恢复默认按键”，一键恢复游戏自带绑定并保存，其他设置不变，默认值在本次运行第一次读取设置前记录。改键区改为 4 列，提示与存档槽保持原位。新增 `settings_remap` 套件（14 项，默认 CI，通过真实设置页改键、重启、恢复默认，并检查控件不重叠、不出面板）；14 套输入与界面回归通过。见[本批报告](report/20261020_u06_settings_remap.md)。

## 2026-10-20：终局后果——结局改变六区钟龛，主线条件进旅记（N05）

结局门、证词条件、带回滚的选择和 25 位人物的结局后对话都已存在，但结局数据里的后果标记从没被游戏读取：选完结局，六区看起来和之前一样；主线进度要到打倒无声王冠才在旅记出现。现在六区各一处不隐藏的钟龛（初鸣苔灯、立管苔灯、天顶盐灯、树心暖灯、营地灯影、六印前廊灯）在选定结局后出现对应变化：重鸣是摆动的小钟和声波，断冠是挡潮板和水线，改写是轮流亮名的轮值牌，颜色与结局门一致；18 段提示与说明写明各结局在各区留下了什么。在结局门选择的同一刻六印前廊就出现变化；走近时剧情横幅显示一次（普通提示会被钟龛提示立刻盖掉），画在路标后面，读档后由结局选择自动重现。旅记第一条为主线：守门者与证词计数（不列未到达的区域名）、王冠、结局与下一步；已选结局列出各地变化，未看过的提示去哪里看。叙事数据校验新增六区、可见钟龛与三结局齐全检查。新增 `ending_aftermath` 套件（31 项，默认 CI，用真实结局门选择并逐区验证场景立在可站立地面上）；23 套剧情、旅记、存档与区域回归通过。见[本批报告](report/20261020_n05_ending_aftermath.md)。

## 2026-10-20：存档损坏、版本迁移与构筑按剧情重建（T02）

在正式 World 里逐一加载“现在读不了”的存档：主存档损坏、备份完好时，以前只说“无法读取”并以空白进度开局，现在开局提示会说明找到的备份有几区、多少碎钱，以及去设置里“恢复当前槽备份”；恢复后进度全部回来，损坏原件逐字节另存。构筑里有本版本不认识的条目（如改名的铭饰）时，以前整段旅途暂停自动保存、恢复备份也没用，现在先把原存档另存，再从剧情标记和遗物重新推出解锁，把仍认识的契印、装备、校习方向、战具次数和合法方案逐项带回，提示列出丢掉的条目，自动保存照常；更新版本游戏写的构筑仍按原约定暂停保存、原样保留。存档所在区域已不在路线中时，以前停在只能“重试加载”的启动错误页、永远进不去，现在保留全部进度从巡礼起点继续，留在该区域的归途结碎钱退回。第二次开始新旅途不再覆盖上一次的 `.previous`。新增 `save_recovery` 套件（34 项，默认 CI），退回源码改动后有 16 项失败；29 套受影响回归通过。见[本批报告](report/20261020_t02_save_recovery.md)。

## 2026-10-20：#144 同步角色 v5 与地图分段主分支

合并 main `418321cd`，保留 V04 危险层级/闪光预算、角色 v5 收招过渡和地图大房间分段。台账、套件完成标记与数量冲突均合并保留，默认共 124 套；最新验证见[本批报告](report/20261020_v04_combat_visual_budget.md)的同步记录。

## 2026-10-20：危险优先与全屏反馈预算（V04 子项）

飞弹/光束/地面危害/攻击线改用绝对危险层，前摇提示置于其上，避免玩家刀光与命中装饰遮住危险。敌人火花与玩家小切口共享 12 个纯装饰名额，满额不影响伤害与危险物生成。全屏反馈共用单层，限制透明度、最长 50ms、重触发间隔 200ms；受击可替换提亮但不延长截止时间。关闭闪光或换镜头立即清理。新增默认 CI `combat_visual_budget` 32 项通过，10 套相关真实 GL、双轮导入与 npm/campaign 通过；旧层级变异 6 项失败、恢复后通过。原 main 的 Ogg 退出警告保持待办。最终测试记录与未完成范围见[本批报告](report/20261020_v04_combat_visual_budget.md)。特效源图接入、其它粒子预算与自然流程保持待验收。

## 2026-10-19：工匠改制——战具扩容与行旅承力扣（E04，含 B04 奖励用途）

E04 的另一半：工匠用挑战证据作图样（只给工匠看、不收走）、碎钱和地区材料，解锁战具容量与槽位。四件战具各有一项改制，携带上限 +1，各由一位工匠按手艺制作：投罐找织线学徒（冠隙余响）、绊线钉找雨铸匠（配重余响）、盐雾瓶找蜂蜡商人（封蜡账册）、诱铃找雨铸匠（根网爪痕，需从温室回访铸雨渠）；材料就是该战具的补给材料，改制后新容量为空，在钟龛按原价补给。三枚契印的第三个行旅铭饰槽改为“该契印机制已修复＋行旅承力扣”：承力扣由雨铸匠在修好铜徽章（NPC 修复分支）后制作，图样为军墓灯影，费用含第五区此前无用的黑曜碎片。工匠页列出制作者、图样状态、上限变化与费用；找错工匠、缺修复、缺图样、钱料不足或存档失败时都不改构筑和钱包。存档新增 `crafted`，旧存档有任何已修复机制即补承力扣，原来开着的槽仍开、原来关着的仍关，不送改制。另修一处读档错误：换到没有可用战具的契印（如只带投罐换司铸）后存档会在下次启动时被整份拒绝并暂停自动保存，交易回滚也会因此失败。经济审计计入改制消费（1010→1450，占收入 51%，收入仍为消费 1.96 倍）并检查图样来源、材料产地与补给上限。工匠页先列出当前工匠自己的改制。新增 `artisan_crafts` 套件（46 项，默认 CI）；本机完整 123 套中 118 套无头通过，3 套需真实显示的在真实 GL 下通过，`world_passage` 与 `world_neighbor_gameplay_live` 在未改动的 main 上同样失败。实机价格与回访引导（T04）待验收；第六区材料仍无用途。见[本批报告](report/20261019_e04_artisan_crafts.md)。

## 2026-10-19：角色动作 v5 出图接入运行时

#138 的 32 张源图（67 格）接进游戏。新工具 `tools/build_character_motion_v5.py` 把源图登记进 13 个角色的 `motion_generation.json`，像素仍由打包器打进 `motion_runtime.png`，源图字节不改、不插帧。铜根主教、苔钟守母、灰冠螳将、绯线执剪者的二阶段出招换成各自 4 格（此前与普通攻击像素完全相同）；6 个 Boss 共 22 招重击/施法/二阶段攻击的收招先播 2 格过渡 `<动画>_bridge` 再接通用收招（铜根主教 heavy、phase 两招的过渡已站直，用 `_settle` 直接接待机）；ash_banner_imp 前摇、出招第 1 格、收招过渡，echo_contract_scribe 出招第 4 格，wax_lancer 收招过渡，以及 5 张裁边单帧（含 2 个 NPC）全部替换。比例按配对姿势面积对齐，每张源图另做一次饱和度与 RGB 色彩校正（打包器新增 `grade`）。`enemy_actor.gd` 的收招沿用前摇的“一次性前段 + 后续”机制，收招总长不变。`expanded_character_motion` 新增 22 招过渡检查，`test:character-motion` 新增登记 `--check` 与“二阶段出招不再重复攻击帧”检查。静音巡礼统帅过渡帧头部比例、色彩局部差异与连续播放手感仍待目检（OPEN）。见[本批报告](report/20261019_character_motion_v5_runtime.md)。

## 2026-10-19：隐藏路线场景线索与真实出口重放

六区八处隐藏房间已有漏光裂缝、首次靠近提示和发现后变暗的存档状态；补足四处可选材料奖励。安全出口以新版 #119 的连续行走／跳跃证书为准，并禁止途中拾取永久能力，八条路线进入默认 `shrine_exit_routes` CI。与重建后的工匠、成长和战具练习分支联合验证。线索引导的人工体验仍待验收。

## 2026-10-19：大房间分段记录（U04）

超过 1.5 个屏幕宽或高的房间改为按屏幕大小分段记录：走过哪段，旅途笔记就只记哪段（`<房间>@<段号>`），安坐钟龛用盐墨绘针补绘后，区域地图与世界总览只画已补绘的段落，地形轮廓按段裁切；公开房间未走过的部分保持底图色，隐藏房间不泄露整体尺寸。房间内的钟龛／旧路标记、已见障碍和玩家图钉也只在已补绘的段落出现。六区共约二十间大房间受影响（如钟梯井分 4 段、苔钟庭中庭 2×3 段、南根道 3 段）。旧存档里整间已补绘的房间保持整间；所有段落补齐后合为一整间。新增默认 CI 套件 `survey_room_segments` 27 项（分段规则、记录与补绘、旧存档兼容、格式错误的存档只读不修复，以及真实 World 中钟梯井逐段补绘、图钉与标记限制）；`cartography`、`survey_map_knowledge`、`map_player_pins`、`world_map`、`inventory_map` 与 `npm test` 通过。楼层仍待先定义（OPEN）。见[本批报告](report/20261019_u04_room_segments.md)。

## 2026-10-19：隐藏钟龛出口重新审计

移除横向瞬移采样，只有真实行走／跳跃产生的新落点才能扩展；成功路线必须从钟龛完整重放，报告记录输入与落点。封闭高墙反例接入回归，拒绝原先假通过的路径。八座钟龛的结果以重新生成的带 `replay_verified` 报告为准。

## 2026-10-19：线术校习方向（C04，含 E04 材料用途与 U02 工匠页）

修订方案 C04 要求线术成长靠练习与取舍改变打法，而不是给每个技能复制一份金币升级菜单。原来六个技能都是同一个两级菜单：每级伤害 +1、距离加一点。现在每个技能有两个互斥的校习方向，各是一种取舍：例如绯线穿刺的“远刺”（远一肩、起手慢）和“连刺”（起手收势都快、每刺少 1 伤害），回声针的“远针”和“重针”，钟鸣震波的“远波”和“震晕”（让敌人踉跄）。在练针架上用该技能命中三次（守钟架势为挡住三次）后才能选方向；普攻不算。方向在织线学徒、雨铸匠或蜂蜡商人处购买，花碎钱和该技能地区的材料（每次 2 份，与战具补给争用），之后可付全价改选另一方向。工匠旁的构筑页只打开强化页（原来工匠旁打不开这一页，而钟龛处又不能购买，界面上永远买不成），详情列出两个方向的实际数值变化。线术验证器对十二个方向逐一检查 C03 的耗能、冷却与控制间隔规则。存档字段不变：`skill_levels` 的 1／2 改为表示所选方向。新增 `skill_branches` 套件（37 项）。工匠解锁工具或槽位（E04 的另一半）仍由人物修复链提供；实机手感（T04）待验收。见[本批报告](report/20261019_c04_skill_branches.md)。

## 2026-10-18：精英首胜奖励（B04 子项）

10 只精英（血量 ×1.75、伤害 +1、多一招专属攻击）原本和普通小怪一样只给 8 碎钱和 1 份材料。现在每只精英第一次被击败时，额外给 30 碎钱和 2 份地区材料；首胜记录在剧情标记里，精英复活后不能反复刷。经济审计计入这笔收入：与主线挑战奖励合计收入 2840；六技能二档校习改为 90 碎钱，总一次性消费 1020，占比 35.9%。`silent_crown_experience` 用正式 World 检查首胜、存档、复活后无额外奖励、普通敌人无奖励；另有 5 套战斗与地区回归通过。挑战房与可选 Boss 沿用主线已实现的首清奖励，挑战敌人不领取普通精英首胜奖励。见[本批报告](report/20261018_elite_rewards.md)。

## 2026-10-18：战具练习傀儡与适合遭遇（E02）

修订方案第二批要求初级战具各有练习，并至少有一个适合使用的真实遭遇。四件主战具各在取得地区的检修工房前室放一具练习傀儡，与技能练针架并列。傀儡运行正常敌人 AI，但没有伤害、击倒后复位、不算击杀也不掉战利品，所以战具能真正作用在它身上：绊线钉傀儡会走向玩家，踩中就被绊倒；盐雾瓶傀儡每隔几秒射出无害的练习光束，被雾罩住后不再出手；回响诱铃傀儡会跟着玩家走，铃响后转身去查看落点；铜铃投罐傀儡原地不动，用来练投点。练习房内使用战具不消耗次数，次数为零也能练，带不走任何东西。每件战具指定一处取得之后可去的遭遇房（苔钟庭水窖环廊、铸雨渠立管井口、盐白书库封存书堆、断弦温室根须南廊）：构筑页写明练习地点与适合遭遇，带着该战具第一次进房时提示一次。另修两处原有问题：死亡重置会删掉练针架且不再生成；练针架被敌人 AI 当作“已在前面的同伴”，附近的敌人会停在它身后。新增 `tool_practice` 套件（95 项）。实机补给节奏（T04）仍待验收。见[本批报告](report/20261018_e02_tool_practice.md)。

## 2026-10-18：可选挑战——挑战房、追踪狩猎与可选首领（B04）

修订方案 B04 要求可选挑战可绕开、可回访，奖励与难度匹配。六区共九处余响钟挑战：挑战房五处（冠裂隙暗格、配重暗格、蜂蜡暗屋、巡礼军墓、钟舌库，各两只精英）、追踪狩猎三处（渠影、根网、灰旗：两道残迹齐了才能敲钟）、可选首领一处（封蜡库）。敲钟后封住一侧入口；从另一侧离开挑战房即中止本次试炼，封门打开、敌人撤走，之后随时可再敲。挑战敌人不计入地区清敌，也不掉普通碎钱和材料，击杀不回充绯线，只在首清时一次性给奖励：挑战房 30、追踪狩猎 40、可选首领 60 碎钱，另给本区材料与一件证据物；清场标记写入存档，不能刷。奖励不再重复发放人物已传授或开局自带的铭饰。经济审计计入挑战收入 330：收入 2540，一次性消费占比 35.4%。`optional_challenges` 套件（350 项）在正式 World 里用真实受击打死每只挑战敌人，并检查它们都生成在挑战房内（修正了第一章一只精英因站点越出平台而被放到 2400 像素下另一个房间的问题）。实机手感与多种构筑可解（T04／B03）仍待验收。见[本批报告](report/20261018_b04_optional_challenges.md)。

## 2026-10-18：死亡与找回审计，新增后期远程找回（G02）

审计现有规则：死亡时身上碎钱的一半留在最后站稳处的归途结；二次死亡替换旧结；Boss 战中死亡的归途结放在场外检查点，所以重试不额外损失；进入新地区时安全地面会重置，归途结不会出现在墙里。缺少的只有方案说的后期远程找回。新增钟龛召回：击败三位地区守门者之后，安坐时询问是否召回归途结，召回只收回六成，亲自去取仍可全数收回；不会自动发生（复活不触发，默认焦点在“亲自去取”）。`world_death_cache_flush` 在真实死亡与复活流程之后新增 12 项检查（共 27 项）；另有 16 套存档／战斗／界面回归通过。见[本批报告](report/20261018_death_recovery.md)。

## 2026-10-18：盐墨绘针与钟骨罗盘（U04／E03 子项）

修订方案设计的两件地图工具此前都没有实现：钟龛安坐总会自动补绘，地图上也总显示玩家位置。现在钟龛补绘需要盐墨绘针，没有时笔记会保留，钟龛提示会说明原因；六区地图商人在玩家拥有绘针之前都出售（10 碎钱），已有地图的旧存档在读档时自动获得绘针。新增行旅铭饰钟骨罗盘（15 碎钱，由地图商人出售）：装备后区域地图和世界总览显示位置，不装时图例写“无罗盘·看地标”；设置新增默认关闭的“导航辅助”开关，可代替罗盘。`cartography` 和 `world_map` 新增绘针、罗盘、导航辅助、商店购买与旧存档兼容的检查；依赖安坐补绘的四处夹具先授予绘针；23 套地图／界面／构筑回归和两项真实 GL 像素检查通过，并附实拍。见[本批报告](report/20261018_survey_tools.md)。

## 2026-10-18：线术技能以绯线与动作节奏为主要限制（C03）

线术冷却原为 1.8–6 秒，是技能自身动作的 3–7 倍，真正限制施放的是冷却而不是绯线。现在伤害技能的冷却约等于自身动作长度（0.5–1.0 秒，只作收势锁），守钟架势 1.0 秒；控制类的盐印缚线保留 2 秒，长于 1.4 秒的效果，不能连锁定身。施放总次数由绯线决定：满条可放 2–5 次。没有技能能回本。新增 `validate_thread_skills.py`（npm test，用 main 上的数值运行会失败）；`seal_combat` 用真实计时把六个技能各自连放到绯线耗尽，检查扣费、不能重放、满条次数和耗尽后不扣费；另有 11 套契印／战斗回归通过。实际战斗难度（T04/B03）仍待验收。见[本批报告](report/20261018_thread_skill_limits.md)。

## 2026-10-18：经济审计——碎钱、地区材料与消费（G01）

新增 `tools/audit_economy.py`（接入 test:campaign），从数据重新计算一次性收入与消费。改动前：一次性收入 2210（首清击杀 680、Boss 180、工房 1140、任务 210），一次性消费只有 660（地图 120、技能强化 540），占 30%，后期碎钱大量堆积；地图一律 20，是方案指出的临时值。战具材料没有断供：每种战具都在其材料掉落的同一地区取得。地图价改为按到达顺序 20／30／40／45／50／55，每张都不超过该区首清击杀收入的一半，即使带着 0 碎钱进区也买得起；技能强化改为 40／70，每级加价由配方数据决定。一次性消费变为 900（41%），收入仍是消费的 2.5 倍。CI 强制四条不变量：地图价格、材料产地、补给成本、收支比例；用 main 上的数据运行会失败。12 套相关回归通过。实际收入曲线（T04）、死亡损失（G02）、材料的更多用途（E04）仍待验收。见[本批报告](report/20261018_economy_audit.md)。

## 2026-10-18：地图上的捷径状态与总览图钉防重叠（U04 子项）

六区的拉杆捷径此前在区域地图与世界总览上都不显示。现在拉杆所在房间补绘后会标出捷径：未接通为 `⊣`（提示拉杆位置和两端房间），接通后为 `⇆`；世界总览读各区存档里的接通状态，图例加入说明。世界总览上投影到几乎同一点的图钉，按标签实际字宽排成一排展开，单独的图钉仍在精确位置。“楼层”在数据中没有定义（`depth` 是路线顺序），本批不凭猜测实现，需要先在数据里标出叠放的房间。`survey_map_knowledge` 31 项（新增捷径与防重叠的规则检查和正式 World 检查）、`map_player_pins` 改为按锚点断言，另有 7 套地图与界面回归通过；附真实 GL 实拍。见[本批报告](report/20261018_map_dynamic_doors.md)。

## 2026-10-18：三契印的疗伤方式、切换残留与铭饰叠加审计（E01／C02／E03）

三契印原本疗伤完全相同（60 绯线／1 格／0.8 秒）。现在缝名为快缝（60／1 格／0.55 秒，唯一可以空中缝补），司铸为承力缝（80／2 格／1.15 秒，须落地，被打断只损失一半），校录为校录缝（50／1 格／0.9 秒，须落地，抵消它较慢的回能）。结束效果、铜背扣加成和 HUD 中断损失都按契印计算。修补练针架回能漏洞：练习得来、尚未花掉的绯线在离开练针架后扣回。契印目录校验原本在 main 上已失败，现改为付费补给与疗伤身份规则并接入 test:campaign。新增 `seal_identity` 1084 项（默认 CI）：真实输入完成三种疗伤与空中快缝，打断按比例退还，切换无残留，枚举三契印全部合法铭饰组合检查回能与疗伤边界，练针架绯线不能带走。22 套契印／战斗／构筑回归通过。数值手感、契印专属动作（V02）、线术冷却（C03）仍待验收。见[本批报告](report/20261018_seal_identity.md)。

## 2026-10-18：无声王冠休整点安全、门前守卫与西环遭遇（W02／B02 第六区）

第六区 15 间原有房间与 20 间工房的镜头已在 10-15 批次接入，本批补上遭遇编排。正式 World 检查发现：精英水轮骑士 E14 距 Boss 前回跑灯仅 40 像素，每次重试都从灯下开打；仇恨 440 的固定棘哨 E12 能在苔庭隐藏灯下射到玩家；光核贴着六印守望者；迟影占着钟舌库的 NPC 与灯。另外，第二区渠虫 E10 距半沉工头仅 80 像素。E14 改为门前普通守卫（领地 60，收招 1.15／1.1 秒），精英标记移给雨渠回声池的 E01；迟影与光核移到原本空着的西环之字台，棘哨进黑曜回声营，苔虫进盐白回声阁；第二区 E10 移到栈梯脚下，第二区 E14 的坐标改为引擎实际采用的位置。新增 `silent_crown_experience` 420 项（默认 CI）：数据层按实际交战条件证明没有敌人够得到任何 NPC／灯，正式 World 在 7 个休整点等待不被攻击，每只在场敌人的实际出生点与数据一致，移位敌人在新平台仍会开打，门前守卫保留两招并留出治疗窗口。T04 自然通关、Boss 重试成本、W00c、T03 仍待验收。见[本批报告](report/20261018_silent_crown_experience.md)。

## 2026-10-18：小怪专属攻击动作接入运行时（82 张源图、760 格）

#107 的出图说明对应的 82 张源图（含 10-18 重画的 8 张）此前只上传、未接入运行时，游戏里小怪仍共用一套攻击动作。新增 `tools/build_creature_attack_motion.py`：按写说明时的同一份格子规划，把每张源图登记成 `<id>_windup`/`<id>`/`<id>_recover`/`<id>_charge`/`<id>_travel`，沿用招式的补循环登记为通用 `charge`/`travel`。每张源图的比例按配对姿势的 alpha 面积对齐现有待机姿势或被接续的姿势，水平锚点取 alpha 质量中位数并对齐现有姿势；源图字节不改，不做插帧。打包器支持 incoming 源图，循环动画标为 loop，运行时图集改为紧凑货架排列：46 种怪物合计约 577→473 MB，姿势 1628→2388，6 个 Boss 每帧像素不变。40 种小怪的 40 个新招和 10 个精英招全部播放自己的动作；`expanded_character_motion` 4845 项（新增逐招选图检查）、22 套敌人/区域/战斗回归、本机真实显示下的 `enemy_atlas_integrity`、`test:character-motion`、`test:boss-assets`、`npm test` 均通过；另有 24 张真实 GL 实拍截图。pilgrim_chariot 车轮比例偏大、部分循环与被接续姿势不完全衔接，仍待实机目检（OPEN）。见[本批报告](report/20261018_creature_attack_runtime.md)。

## 2026-10-17：普通敌人 AI 升级（应对选招、预判、轮流进攻、受击反应、巡逻）

修复选招加分查的 `aoe`/`shockwave` 在普通怪数据中不存在、导致应对规则基本失效的问题，改为按招式类型归入对空/反制/惩罚/拉近/范围角色，结合玩家当前动作加分，重复递减扣分并按分数加权随机（出生点 id 做种子）。飞弹、扇射、瞬移、俯冲、弧跃在前摇开始时按玩家速度做有上限的部分预判并锁定。同时进攻的普通敌人最多 2 只，其余在攻击范围外游走；同侧同伴错开。失去视线后搜索最后位置 2.4 秒；只在察觉范围内转向玩家，修复巡逻抖动。连续受击获得有冷却的韧性并立刻反击，近战型连续挨打会后跳，精英出招不被打断。巡逻在边界停顿张望，地盘小于巡逻距离的守门怪原地站岗。精英接上已有出场仪式。新增 `enemy_ai_behavior`（默认集合 114 套），21 套敌人/区域/战斗回归通过；`world_neighbor_gameplay_live` 改动前后同样失败，待 CI。见[本批报告](report/20261017_enemy_ai_upgrade.md)。

## 2026-10-17：小怪专属攻击动作与精英怪（引擎与出图清单，素材待生成）

40 种小怪每种 2 招共 80 招，此前全部共用同一套 `attack` 前摇/出招/收招。引擎改为按招式 id 查找专属动画（`<id>_windup`、`<id>`、`<id>_recover`），没有时退回原有 `attack`；前摇超过约 0.54 秒时，一次性前摇后接 `_charge` 两格蓄力循环，会位移的出招接 `_travel` 两格突进循环，受击/死亡/换阶段会取消待切换的循环。新增精英怪：10 个物种在 `original_creature_combat.json` 写入 `elite`（血量 ×1.75 进位、全部招式伤害 +1、体型 ×1.12、额外一招专属攻击），六区各标 1–2 只 `elite: true`，共 10 只；第 5 区 Boss 门前守门战车 E13、第 2 区 E14 与第 4 区 E12 属于 NPC/休息点附近“保留原有两招”的既有回归契约，保持普通，改标同区同种的另一只（第 2 区 E11、第 4 区 E02、第 5 区 E02）。每种小怪一份出图说明见 `art_requests/creature_attacks_v1/`（共 760 格：普通招式 532、精英 150、现有动作补循环 78）。`expanded_character_motion` 3318 项（新增专属动画选择、循环切换与取消、精英数值）、obsidian_experience 及其余 12 套敌人/区域回归通过；`world_neighbor_gameplay` 在本机改动前后都于第 29 落点触及 180 秒上限且 0 失败，`enemy_atlas_integrity` 需真实显示，均待 CI。素材到位前游戏表现不变（精英数值除外）。

## 2026-10-17：主角方向普攻、跑攻、空中循环与独立技能/战具动作接入

基于 #102 源素材接入 58 帧。地面普攻 `attack_1` 换成 6 帧水平斩，取代原先整个伤害窗口停在剑尖朝右上那一帧的 v3 上撩；新增地面上劈、地面轻下劈、空中上劈，空中水平斩与空中下劈换成 6 帧；新增 6 帧跑攻（奔跑中水平出刀时锁定）；上升/下落循环各 2 帧；重斩、剑波、战具改用独立画稿。6 帧攻击按前摇/有效/收招各两帧推进；上下攻起手时锁定地面或空中画稿。刀光改读打包时实测的剑身锚点。攻击判定、时长、移动不变。npm/角色素材/英雄 v3 校验、CI 同参数两轮导入及 15 套无头回归 0 失败；`player_layered_idle` 需真实 GL，待 CI 复核。待机披风过渡等待目检，空中向左攻击与 G 组转身/切换过渡暂不接入，待机及其余 v3 动作的画风差异继续 OPEN。见[本批报告](report/20261017_hero_supplement_runtime.md)。

## 2026-10-16：角色素材优先，首批两怪攻击裁帧恢复

沿最新#99 `9e33deb0`，修gear_sentinel/page_duelist共4个现有攻击姿态的裁边/串帧，原atlas、身体脚底/握持注册、左右朝向与战斗时序不变；新增绘制0，不能算全动作补帧完成。17项可逆原像素重建（含无Git历史）与实际GL48状态/8播放通过；未改20帧左右40次framebuffer完全相等。原110回归保留、新专用真实绘制门禁加入为111；最终runner3315通过。warm双导入已过但冷导入诊断失败保留，准确新head全CI另核。

71正式怪物/Boss/NPC的逐动作基线清单已记录；全角色素材第一，技能特效/怪物受击反馈第二，其余新功能后排，CI与已知缺陷持续修复。主角待机/呼吸/跑攻、敌NPC缺帧与状态衔接仍OPEN；本批只关闭4帧裁边，不把动画预览当真实60FPS或自然通关。详见 `docs/report/20261016_enemy_attack_atlas_integrity.md` 与 `artifacts/enemy_atlas_integrity/final-chain-verification.json`。

## 2026-10-16：#99 启动读取/目录合并重叠修复（本地通过，Windows新头待验）

初始JSON读取与既有私有路线复制重叠；同一reader仅预读紧邻下一目录，利用当前目录最后合并yield等待，保持原序优先级、stamp/代际租约、全部取消边界及清理自己票据。未引入#62 metadata或当前区域inventory复用。4.6.1严格双导入、目录177/首区469专项、57工具单测及真实Linux导出包原120帧首启/恢复/备份写回均通过；475源冻结一致，游戏检查无ERROR/ObjectDB。一份独立轻量采样恢复仍观测122帧，保留调度波动风险，不称保证全机器窗口；Windows及新head完整CI尚待验证。所有原8操作/名义2ms/512及64边/120帧/180秒门禁不变。来源：`artifacts/death_respawn_presentation/startup_overlap_verification.json`。

## 2026-10-16：全角色逐动作素材覆盖后续计划（OPEN，2026-10-16）

关键帧/动作衔接升级范围包括主角、逐种普通怪物、各 Boss 和逐个 NPC。执行前登记“角色 × 实际动作状态 × 当前选帧/独特素材 × 缺失过渡 × 验收状态”，先区分素材姿态跳变、播放节奏与真实渲染性能；不得仅凭掉帧观感断言缺帧。怪物/Boss检查移动、攻击前摇/有效/收招、技能、受击/死亡及状态交界；NPC检查其实际存在的待机、移动、对话/交互，不为无此状态的角色增加玩法要求。按角色家族使用独占素材目录分批补绘，统一身份、比例、接触锚点和画风，不机械统一帧数、不把别名或复制帧计为新绘。当前只读覆盖盘点已启动，新增怪物/NPC验收素材仍为0；此处是后续计划，不属于#99死亡呈现或启动修复已完成范围。

## 2026-10-16 14:45：#99 精确发布头 CI 终态与保留阻塞

#99 `e3e7d0a6c243ce45b9f9aae19aecc084e596d112`（tree `0b2296b7`；同树 testmerge `af153265`）13 workflow 中12成功、1失败，15 job 中14成功、Windows恢复1失败。完整110套、8项GPU与exact-head20套动作均通过，分别保留48/3/5条未归因ObjectDB warning，无engine ERROR。Windows首启通过，恢复未在原headless120帧内完成World发布/备份写回；Linux首启/恢复通过，四verbose零ERROR/ObjectDB/资源泄漏错误。尚不能将失败归因为死亡呈现改动，不降低120帧或180秒门禁，不以Linux绿灯替代Windows。准确日志与run链接见 `artifacts/death_respawn_presentation/published_e3e7_ci.json`。

清晰检查视角11.73秒实录已补充：原四帧/原时序、真实钟龛复活和恢复移动攻击；固定检查镜头并隐藏遮挡HUD，脚本取景/致命受击，静音、无插帧/变速。实际FPS中位23，显现仅两次绘制，不算完整顺滑或自然通关验收。待机坏接点、呼吸、跑攻全套真绘素材和长期稳定仍OPEN。本段是精确e3e发布头结果，不覆盖后续待修新头。

## 2026-10-16：死亡末帧保持与钟龛复活显现子项

保留原 0.9 秒死亡和原复活结算，修非循环阵亡重播及同帧复活被 death 覆盖；末段 0.16 秒淡出、钟龛处 0.18 秒显现，不增加免伤或输入延迟。原四帧素材未替换。显式 4.6.1 严格双导入和 11 套受影响真实 GL 通过，包含 1128 动作时序、212 完整像素及保留原断言的 17 项 World 复活；三处退出 ObjectDB warning 未归因。正式提交基于最新#98 `2a6fc492`，默认110套。最终组合动作1128/待机212完整像素/World复活17三套真实GL均通过且零ERROR/ObjectDB；两轮编辑器导入后bus重序列化已留证并恢复原字节，最终游戏检查前后231项冻结一致。原11套按旧基线保留，新head完整/双平台CI另核。低帧且 HUD 遮挡的普通 World 实录仅作行为证据，完整视觉顺畅、通道死亡取消边界与待机/跑攻新素材继续 OPEN。见[完整范围、失败保留与验证](report/20261016_death_respawn_presentation.md)。

## 2026-10-16：#98 串接最新 #95→#96→#97 依赖链（当前本地结论）

原 #98 `9ceabd98` 先合准确 #97 `bdb8a778`，生成实测检查点 `5ddb8871`（tree `8d95300d`），再合最终 #97 `effc0d80`（tree `5a7761bf`；#96 `8ce445a7` → #95 `ae9e249b` → main `2d60b550`）。初轮五处文档/runner、末轮三处台账冲突均保留双方并集。默认 **110 套** = 原 104 与上游 109 的精确并集；22 个 workflow、全部原完成标记、180 秒上限、绘制模式与独立 runtime/visual CI 保留。原十套 checkpoint/map workflow 原字节保留，其余均与最终 #97 一致。

图钉 model/runtime/validation、三个 UID、现代 viewport 与 Main 八个 blob 均为原 #98 字节，相对最终 #97 的生产差量仍恰为这八个文件；Main 仅原四行 hookup。全部上游生产、数据、素材与发布工具继承。最终合并相对实测 `5ddb8871` 的整个 godot 仅未在本轮执行的 `world_catalog_background_validation.gd` 新增 42 行；全部实际游戏代码/资产和三套已跑测试、runner/marker 均逐字节相同。577 项初轮冻结清单中仅该目录验证改变，不能将全部 577 项宣称为最终同哈希。

实测发生在 `5ddb8871`：显式 **Godot 4.6.1.14d19694e**、严格180秒双导入 **14.131 秒**通过；真实 llvmpipe GL 三套共 **90.758 秒**，图钉 **127**、世界地图 **671**、私有候选 **103** 项，退出0且完成标记齐。接受轮577项源码/配置/数据/runner以及bus哈希前后不变，零 ERROR/SCRIPT ERROR、零 ObjectDB warning；三条 V-Sync 不支持 warning 原样留存。初轮导入虽退出0/无引擎错误，bus自动重序列化触发冻结检查，已保留初轮日志/差量，仅恢复bus原字节后用同参数本地缓存复验。最终合并按上述源等价复用三套运行，不冒称在最后提交上再次执行。

npm test、campaign、29项runner、11项import runner、11项GPU runner、5项workflow与23项release-builder静态检查通过。5,156个水合LFS资源逐项OID/size复核，0缺失/不符；两张待机PNG原hash保留。新目录81项的真实GL来源是上游 #96 `8ce445a7`，其测试文件与本树相同，本worker未重跑。旧图钉截图仍属原批，不充作本轮新截图。历史ObjectDB退出warning未因此宣称根治，长期资源稳定仍OPEN。

本worker未推送/合并远端PR，未全跑110套、八组像素或Windows/Linux发行包；旧#98的12 workflow/14 job绿灯只属旧头，最终准确head CI需另核。U04动态图层/楼层、总览图钉重叠、自然六区体验、#64出发事务与W00b2b整包仍OPEN。当前来源、全部原始日志及源等价证明见 `artifacts/map_pins_current_chain/verification.json`；旧批证据保留在后文及原目录。

## 2026-10-16：U04 玩家地图图钉独立整合

依赖 #97 私有 checkpoint `e7a37100`，续接原 #67 `5cf73035`。已知且补绘的区域支持当前位置/右键标记、类型/编号列表及删除，最多12枚；跨区域/重启持久，隐藏区域不泄露，存档失败不先修改图钉和旧 checkpoint。保留现代键盘/摇杆平移、肩键缩放、复位/失焦和断连规则。默认104套；原48条断言保留，显式4.6.1双导入、6套受影响GL和真实region/world截图通过，55条输入样本含两视图30/60/120Hz。冷导入首轮180秒超时原记录保留，同参数缓存重跑通过。最近图钉标签总览重叠、动态图层/楼层与全U04自然体验仍OPEN。远端新head CI另核，不沿用前置或旧分支绿灯。详见[本批报告](report/20261016_modern_map_pins.md)。

## 2026-10-16：#97 同步目录恢复调度修复依赖（最新状态）

以已发布 #97 `bdb8a778`（tree `3a74b453`）为第一父，合入 #96 `8ce445a7`（tree `867cd9f4`，包含 #95 `ae9e249b`）。本地旧 `fa376c8` 与已发布头完全同树，先 same-tree soft 对齐，再仅合并此次依赖。三份台账取双方并集；相对 `bdb8a778` 的整个 godot 仅 `world_catalog_background_validation.gd` 新增 42 行，原 71 项保留并扩至 81 项。全部生产源码、数据、素材、109 套集合、runner、22 个 workflow、严格 marker/error、180 秒与绘制模式逐字节不变。

原 `bdb8a778` 同生产代码的 4.6.1 严格双导入与候选 103／保存 37／真实构筑事务 30 项证据按原来源复用，候选退出原有 1 条 ObjectDB warning 继续保留。本次没有启动 Godot 或 GL，也没有重跑三保存组合或全 109 套。新增目录 81 项真实 GL 通过来源是 #96 的 `8ce445a7` 组合：显式 4.6.1、exit 0、零 ERROR、零 ObjectDB warning；仅验证其源码与本次索引完全相同，不冒称 #97 新组合已执行。此次静态复核 29 项 runner 和 5 项 workflow 单测通过。

#97 新 head 的完整／像素／桌面 CI 待发布后按准确 head 另核，旧头绿灯不转记。#95 原 120 帧 Linux 发行包通过及 Windows 新 head 待终态按上游报告单独记账；此前 Windows 资源泄漏与后续恢复写回窗口问题不能混为一项。来源与等价证据见 [本次来源与等价证明](../artifacts/modern_private_checkpoint/catalog_scheduler_sync_verification.json)。#64 出发事务、U04、W00b2b 整包、待机坏接点／完整呼吸／跨动作视觉连续性、自然六区流程及长期资源稳定继续 OPEN。

## 2026-10-16：#97 串接最新 #95→#96 依赖链

从本地 main 同步检查点 `948579eb` 再合入已发布 #96 `7ef90d17`（包含 #95 `2bf90970` 与 main `2d60b550`），本批改为沿最新 PR 链尖端推进。五处文档/runner 冲突取并集，最终默认 **109 套**（#96 的 108 套加私有候选）；22 个 workflow 文件、全部严格标记、180 秒套件上限、绘制模式及 runtime/visual CI 分工保留。目录/首区后台准备、发布工具、Player/动作/镜头/待机和所有数据/资产与 #96 逐字节一致；Main 仅保留原私有保存 flag 与 `_save_world` 差量，WorldState/候选验证与原 #97 一致。

最终组合 npm/campaign、29 项 runner、11 项 import runner、11 项 GPU runner、5 项 workflow 和 23 项 release-builder 静态测试通过。显式 **Godot 4.6.1.14d19694e** 严格双导入复验通过（11.679 秒）；三套受影响真实 GL 通过（合计 36.140 秒）：私有候选 **103**、保存 **37**、真实构筑事务 **30** 项。候选退出有 **1 条 ObjectDB warning**，原因未归属；没有 ERROR/SCRIPT ERROR，不据此宣布长期资源稳定。

首次双导入也无引擎错误，但 Godot 自动重序列化 bus 默认字段/UID，被源码冻结检查拦下。已仅恢复该文件的索引原字节，再完成上述双导入与三套 GL；接受轮全部源码及 bus 哈希前后一致，初轮日志保留。中间 107 套组合未跑 GL；本地未全跑 109 套、八组像素或桌面发行版，远端新 head CI 待发布后另核。完整来源、成功标记、哈希与限制见 `artifacts/modern_private_checkpoint/chain_sync_verification.json`。#64 出发事务、U04、待机坏接点/完整呼吸/跨动作视觉连续性及自然六区通关继续 OPEN。

## 2026-10-16：#97 同步动作、镜头与分层待机主干

在维护者合入 #94 后，将 main `2d60b550` 同步至私有 checkpoint 分支 `e7a37100`。五处文档/runner 冲突取并集，默认集合为 **107 套**：原 103 套全部保留，补入动作连续性、近战反馈、分层待机与房间镜头四套；严格完成标记、180 秒上限及绘制模式不变。21 个 workflow 文件保留双方并集，主集成 runtime/visual 分工与八条像素命令保持 main 原样，新增 5 项 workflow 自测通过。

保存/Main/候选验证与原 #97 完全一致；Player、镜头、反馈、分层待机、loader、全部世界数据及素材与新 main 一致。Main 相对新 main 仅保留原私有保存 flag 与 `_save_world` 改动，两张待机 PNG 原始字节未改。npm/campaign、28 项 runner、11 项 import runner、11 项 GPU runner 与 5 项 workflow 静态测试通过。此 107 套中间组合未执行 GL，随后仅验证串接 #96 的最终 109 套组合，见上节；原 #97 的 103 套/像素/桌面绿灯只属于原头，不转记为此次通过。

本次只解同步冲突；#64 出发事务、U04、待机坏接点 **2→4、6→7、7→1**、完整呼吸及跨动作视觉连续性继续 **OPEN**。来源及新组合验证独立记录在 `artifacts/modern_private_checkpoint/motion_main_sync_verification.json`。

## 2026-10-16：发布前同步最新工坊主干

本私有 checkpoint 批在正式提交前同步 main `07ae21d4`（维护者合入 #91）。原保存/Main/loader/Player 源码与前版 `81f0bdd8` 完全一致，工坊路线数据与新 main 一致；三份进度记录取并集，默认 103 套，npm/campaign 与 23 项 runner 单测通过。同步树新增 5 套受影响 GL 全通过：候选 103、保存 37、真实构筑事务 30、两组工房 450/411（19 房/19 次读盘重启）；显式 4.6.1 严格双导入通过，无引擎错误或 ObjectDB 警告。两组工房分别 116.011/86.381 秒，原 180 秒不变；新 head CI 待终态，原 28 套仍单独标原基线。范围不扩大至 #64 出发事务或 U04。

## 2026-10-16：私有 checkpoint 候选现代主线整合

从 main `1806e0cf` 独立接回原 #65。完整区域/全局候选先私有合成和验证，磁盘写成功后再发布；失败保留保存原语边界的旧 checkpoint 与深层所有权，现代叙事/补给/死亡规则保留。#64 出发事务和 U04 图钉未在本批实现。

28 个不同受影响 GL suites 已通过：系统 4.6.3 候选及 19 组合，显式目标 4.6.1 再验候选及原 8 叙事；版本分别记账，3 套 ObjectDB 警告保留。npm/campaign、两版本严格双导入及 20 runner 单测通过；远端新 commit CI 另核。完整范围见[报告](report/20261016_modern_private_checkpoint.md)。不勾选 W00b2b、U04 或自然通关整包。

## 2026-10-16：续接 #95 恢复调度修复，首区生产代码保持不变

合入 #95 `ae9e249b`。上游回移的三段manifest/catalog调度本就来自本分支，合并后全部生产源码仍与 `7ef90d17` 字节一致；仅目录验证保留原71项并纳入新增10项。三份进度文档取双方并集，默认108套、全部workflow/发布工具/门禁不改。新增81项在本首区worker组合以4.6.1严格真实GL一次通过，无ERROR或ObjectDB warning；旧7ef同生产代码双平台原120帧首启/恢复/备份写回通过，完整108套按各head另记。新head远端CI将重触发，未以旧全套绿灯替代；见[本次来源与专项](../artifacts/modern_startup_integration/catalog_scheduler_sync_verification.json)。

## 2026-10-16：#95 恢复写回窗口的启动调度修复

新main组合2bf90970的Windows在原120帧内未完成恢复写回；首启成功、Linux成功，两份Windows日志无资源ERROR，区别于已修令牌泄漏。冻结4.6.1诊断为122/124帧就绪；仅回移#96已用的manifest/catalog预算合批和移除重复空等，观测为115/104帧，保留512/64粒度、8操作/2ms准入及最终取消窗口。目录原71检查保留新增10；严格双导入、受影响GL与原120帧Linux导出结果按[冻结证据](../artifacts/modern_catalog_integration/resume_frame_budget_verification.json)记录，新head Windows/完整CI另核，不降低门禁。默认107套与原视觉/长期稳定OPEN不变。[原因和边界](report/20261016_catalog_resume_frame_budget.md)。

## 2026-10-16：接回 #95 的新 main 依赖

基于已修复真实首启窗口的 `568a25f4`，合入 #95 `2bf90970` 与 main `2d60b550` 的动作/镜头/待机。五处文档/runner冲突取并集，默认108套，独立runtime/visual与桌面工作流保持。四个首启修复脚本逐字保持568a；Main/Player与新main逐字一致。29 runner、5 workflow、23 release单测通过；同源JS/数据沿用#95新组合npm/campaign结果。新组合严格双导入及startup393/startup budget/分层idle200三套真实GL全通过，startup budget一条ObjectDB warning未归因，其余无该警告、全部无ERROR；新head完整与双平台CI仍需终态。568a旧base的双平台实际通过单独保留，不当作此组合通过。原120帧、180秒、8操作/2ms准入与全部故障/取消守卫不变。

## 2026-10-16：#96 真实首启窗口修复

两平台 `0ea29655` 桌面首启失败已定位：968 个串行步骤按 8 步/帧至少 121 帧。将完整校验移入同一 reader 的独占数据快照任务，并去除重复空等待；原 120 帧/180 秒、512/64 边粒度、8 操作/2ms 准入及租约/取消/退出守卫不变。六套严格 GL 通过，官方 Linux 实际导出包首启/恢复/备份写回全过；两套测试夹具 ObjectDB warning 未归因，真实玩家日志无 ERROR/ObjectDB。新 head 干净 Linux/Windows 与完整 CI 待验，W00b2b整包仍OPEN。[完整根因与证据](report/20261016_modern_startup_integration.md)。


2026-10-16 依赖同步：#95已推进到`8d0a73ae`并纳入main `07ae21d4`工坊。本#96保留首区worker/validator/专项原字节，合入全部工坊路线与门禁，四处文档/计数冲突取并集，默认104套。npm/campaign与24项runner通过；冲突修复先推，新组合本地GL及远端新head CI继续验收，旧848c/旧base结果不代替新组合。原180秒、绘制模式和断言保持。[同步证据](../artifacts/modern_startup_integration/workshop_base_sync_verification.json)。

## 2026-10-16：W00b2b首区配置后台准备现代整合

依赖#95目录批，续接原#61 startup worker，不带#62。首区/恢复配置复用唯一reader，默认出生点与存档入口语义保留，完整租约核对后发布；补外来票据归属与首帧前/manifest等待取消恢复。16套同运行时组合及最终223项专项真实GL通过，原89循环检查/180秒保留，默认101套。六套ObjectDB警告未归因；深拷贝/复杂单项、76落点性能和W00b2b整包仍OPEN。见[本批报告](report/20261016_modern_startup_integration.md)。

## 2026-10-16：同步已合入 main 的 #94 动作/镜头/待机

维护者将 #94 合入 `main 2d60b550`（与已验 `51ff9e98` 同树），本分支保留目录 reader 与 Windows 退出清理，纳入全部动作/镜头/分层待机及独立 runtime/visual CI。五处冲突仅在三份进度文档、默认集合和计数测试；取双方并集后默认107套。目录 loader/reader/专项与 `ccc0d23d` 原字节相同，Main/Player/待机与新main原字节相同。29 runner、5 workflow完整性、npm/campaign通过。冲突修复先交付，受影响新组合本地GL及新head完整CI继续验证；旧ccc全绿只归属旧main组合，不替代本次。原120帧、180秒、严格ERROR/marker与所有视觉OPEN保持。


2026-10-16 主线同步：维护者已将#91工坊合入main `07ae21d4`。本次保留#95目录worker源码原字节及新主线全部工坊路线/验证；四处台账/计数冲突取并集，默认103套。npm/campaign与24项runner单测通过。冲突修复先提交，新组合本地GL仍排队、远端CI按新head触发并跟进；旧defb的100套绿灯不套新组合。详见[同步证据](../artifacts/modern_catalog_integration/workshop_main_sync_verification.json)。既有180秒、绘制模式与全部断言保持。

## 2026-10-16：W00b2b物品目录后台准备现代整合

承接#60目录worker差量到main `1806e0cf`，保留路线/五通道/事务/planner。唯一reader异步读取，最多64键分步合并，完整租约通过才发布；补外来完成票据等待和二次回滚失效恢复。14套组合及修竞态后的catalog71项真实GL通过，原50项/180秒保留，默认100套；prepare/async各1条ObjectDB警告仍未归因。目录复制/复杂单项、76落点性能与W00b2b整包仍OPEN，见[本批报告](report/20261016_modern_catalog_integration.md)。

## 2026-10-16：#94 同步十九工房 main 与分层待机依赖

基于正式 #94 `aa02c4af` 同步 main `07ae21d4`，六处文档/runner 冲突取双方并集。保留十九间工房及十九次读盘重启契约、固定身体/七披风区域、动作/近战/镜头功能与所有 workflow，默认集合为 **106 套**（含四套叙事）。生产函数与来源逐项哈希核对一致，两张 PNG 原始字节未改；npm、campaign、28 项 runner 与 30 项工房布局静态测试通过。新组合严格导入及本地 GL 尚未执行，完整新 head CI 待发布后核验，旧 102/103 套绿灯不转记为新组合通过。坏接点 **2→4、6→7、7→1**、完整呼吸及跨动作视觉连续性继续 **OPEN**；既有历史文字不表示本次已消除这些缺陷。见[同步证据与最小门禁](report/20261016_motion_idle_main_sync.md)。

## 2026-10-16：固定足底的分层待机披风子项

基于#92 `5f4fd13b`，以一张固定身体/双脚/持剑图和七个真实披风区域替换待机呈现；不改原状态、移动、判定、存档或镜头。严格真实GL遮罩/受击/恢复200项和八套组合通过；真实Player双向静止/披风循环接受，新旧跑攻落地画风切换未接受。新增默认103套契约。完整待机呼吸、跑步补帧、跨动作美术与用户视觉验收仍OPEN，不将7个披风区域计为7张全身帧。组合验证及边界见[本批报告](report/20261016_layered_idle_presentation.md)。

2026-10-16：镜头分支同步#90 `0cdd867f`，保留main `c6dce193`治疗与#88路线成果，默认102套；镜头生产算法与78项真实Player门禁未改，组合结果另记，新head CI另核。

## 2026-10-16：A02普通跳跃镜头稳定子项

基于#90 `cfdd983f`：地面世界Y基线抵消普通跳跃，横向跟随/房门边界缓动保留；二段跳/长井超出安全带后继续纵向跟随，不全局锁Y。初轮五套真实GL通过；发布前补长坠落→墙滑/空停负例并修可回收预测，78项与镜头/能力复验通过。普通跳高142.241px时实际画面Y变化0，长落差脚下最小可视余量182.861px。新增默认真实Player门禁，原180秒不改，集合101套；本地未全101重跑。跨区到达有意重置、所有房间人工体验及A02整包仍待验收，待机素材视觉缺陷继续OPEN。见[镜头报告](report/20261016_room_camera_stability.md)。


2026-10-16：本动作/反馈分支同步#88新head `7c638832` 与main `c6dce193` 治疗/HUD成果，保留自身移动/近战/震动设置。默认101套；待机视觉仍OPEN，新组合验证与旧cfdd983全绿证据分开记录。

#90基线同步：当前依赖#88 head `611b68a5`，动作/近战/设置源码保持字节一致，仅合并双方runner/文档；默认100套。待机视觉循环仍OPEN，#88本地76落点性能门禁也仍OPEN，分别跟踪，不冒称已完成。

2026-10-16：#88已由维护者合入main `1806e0cf`，#91同步完整路线worker/缓存代际与五通道成果，保留19房/重启专项。六处文档/门禁冲突取双方并集，默认102套；严格双导入、npm/campaign/23项运行器及五套新组合通过，保留原180秒和绘制模式。19房19次读盘重启完整覆盖；第一组一条ObjectDB warning未归因，历史76落点性能OPEN仍在，新head CI另核。

2026-10-16 再次同步：维护者已合入#89，main为`c6dce193`。#91保留原独立交付并纳入治疗/实时HUD成果，双方默认项和固定时钟取并集，共99套；生产源码按来源逐字节核对，组合验证与旧head证据分开记录。原验收边界不提升，后续CI以新head为准。

## 2026-10-16 专属工房现代主线整合

独立整合#84/#85的19间专属工房，保留CH05及五通道/#83叙事；已接入main 54863ec7的邻区planner。原b8d6698基线11套相关真实GL有效通过，19张到达图已核对；合并后planner1217项/原20房548项的双套GL与npm/campaign/runner均通过，旧11套另按原base留证。原20房/32条主线断言与180秒门禁保留，新增19次磁盘重启/38次转换按作者10/9房职责设独立180秒门禁。三次超时、未奏效且撤回的纹理保活候选、单房分段耗时均留证。30结构测试/11628升级静态/665路线/21运行器测试及导入结果见[本批报告](report/20261016_modern_workshop_integration.md)。W02/W03/A01仍部分完成，夹具不当作自然六区流程。

更新：2026-10-16。原始台账基线为 PR #15 的 `8320664`；本批基线 main `b8d6698`，#54 等较早批次作为历史证据保留于下方。用户任务表作为目标，已有原型不等于完整任务包通过；未逐房、未开伤害或未听感验证的内容保持待验收，不标记完成。

2026-10-16 再次同步：维护者已合入#89，main为`c6dce193`。#88保留原独立交付并纳入治疗/实时HUD成果，双方默认项和固定时钟取并集，共99套；生产源码按来源逐字节核对，组合验证与旧head证据分开记录。原验收边界不提升，后续CI以新head为准。

2026-10-16 基线同步：维护者已合入#87，main为`54863ec7`；#88保留完整路线清单与原子通道成果，合入main的玩法计划并保留两边诊断/完成契约。原提交验收与新组合验证分开记录，新组合6套功能/实走及严格导入已通过，76落点本地180秒超时仍OPEN；未将旧CI当作新head结果。

更新：2026-10-16。原始台账基线为 PR #15 的 `8320664`；本批基线main `b8d6698`，整合来源#59完整修复点 `fcc1b73`；各批历史证据保留于下方。用户任务表作为目标，已有原型不等于完整任务包通过；未逐房、未开伤害或未听感验证的内容保持待验收，不标记完成。

## 2026-10-16：待机足锚、真实步态与近战命中反馈

基于#88独立差量：改善待机整体注册以及减速/撞墙/反向/移动落地衔接；用户实录反馈的待机视觉漂移/帧间不连贯仍OPEN；短刀缘贴合原武器帧，真实接受命中才请求可调手柄震动。严格双轮导入、18套正常绘制回归及真实设置页目检通过。待机身体轮廓、双脚姿态和首尾连续尚未验收；新绘动作帧与稳定房间镜头不在本批；实体震感、完整自然流程及A02/C01/V02/V04/U06整包仍待验收。详见[本批报告](report/20261016_grounded_motion_melee_feedback.md)。

最新W00b2b整合：将已发布路线清单worker/分片交接与现代五通道、地图和#83事务组合，补取消和缓存代际入口；验证与未完成范围见[本批报告](report/20261016_route_manifest_integration.md)。下方早期状态须结合当前main专题，不将已有首区/覆盖分帧或五通道重新列为未实现。

## 2026-10-16 治疗资源循环现代主线整合

独立整合#86已修复来源到main b8d6698，保留现代叙事/UI，补治疗信号重入边界。严格双轮导入、16套受影响GL与三契印HUD检查已通过；4处既有ObjectDB警告未归因，新PR远端CI另核。完整验证见[本批报告](report/20261016_modern_combat_integration.md)；C02/E01/U03仍部分完成，局部资源结算不代表自然六区流程。

更新：2026-10-16。原始台账基线为 PR #15 的 `8320664`；本批同步 main `54863ec`（治疗整合与邻区玩法计划的原基线均为 `b8d6698`），下方PR #54的 `a448734` 及各较早批次继续作为历史证据保留。用户任务表作为目标，已有原型不等于完整任务包通过；未逐房、未开伤害或未听感验证的内容保持待验收，不标记完成。

最新 W00b2b 子项：邻区玩法候选扫描、限量选择和防御复制已改为可取消计划，完整发布前不预建角色；重复比较键保留旧排序作为不可抢占兼容例外，同键旧节点按预算退休。保留每帧共享创建/退休上限、原实例采用和存档行为；本次验证与明确边界见[本批报告](report/20261016_gameplay_plan_budget.md)。下方早期记录是历史证据，不把已有首区/路线分帧或五条实体通道重新列为未实现。

历史补修：`a448734` 远端80套中仅 `world_streaming` 失败；其2秒旧任务准备窗口与分帧配置校验不兼容。先等真实请求，再验证旧代数逐个丢弃且不能发布纹理，保持运行时预算和错误门禁。[本次结果](report/20261015_pr54_streaming_fixture_fix.md)。

前次修复：#54远端唯一失败为80轮邻区压力180秒超时（其余79套与双平台桌面通过）。入口变化现在只重检已发布配置的落点，复用原地区数据，角色/碰撞仍按入口重建；增加80轮读取/验证复用断言及进度输出，保留原超时、轮数和错误门禁。[修复结果](report/20261014_pr54_stress_fix.md)。

修复后9套相关真实GL回归通过：压力完整80轮/16403项、循环82.119秒；读取32次、重检落点128次、角色预建和退休各1320次。配置85项与正常伤害步行44项等其余专项、npm/campaign及两轮导入通过。原运行器保持字节一致；本地未运行完整80套，新远端CI与退出警告按修复报告单独记录。

本批继续 W00b2b：邻区配置复用 loader 的唯一后台读取服务，逐帧推进验证后才发布缓存；正式切区优先，取消与过期任务不进入预建对象。下一步拆分路线覆盖和缓存复制，并继续第五、六地区及升级工房的房间体验。详细验证与未完成范围见[本批报告](report/20261014_neighbor_config_budget.md)。

前提交 `cf492da` 的本地14套相关真实GL回归通过（新增69项、邻区玩法7429项、正常伤害步行44项），npm/campaign与两轮恢复模式导入通过。未运行本地完整80套；早期导入超时、未就绪资源检查失败及未归因ObjectDB警告均在报告保留，不计自然六区通关或长期稳定通过。

## 本批验证与边界

- 通行矩阵与真实入口适配553项、地图19项、跨区存档集成59项通过。通行测试覆盖“已开捷径但缺能力”回归、零数量物品、真实入口状态更新、双向地图条件。
- 静态路线657项、世界升级11013项通过，温室先行和黑曜先行两种首次区域访问序列存在；图搜索把进入地区视为获得当地能力，不能证明房间内物理可达。
- 初次新增测试有类型推断解析错误，已修正并复跑。测试夹具会设置物品和状态，不能当成首次探索或开启伤害通关。
- 完整46套Godot回归和本批地图GL渲染结果随后追加；记录在 artifacts/world_route_contract。
- 本PR基于PR #15分支，便于单独审查通行变化；先合并素材基线后再把本PR基线改为main。持续提交代码/素材/进度，不自动合并草稿。

### 实机地图与退出检查

PR #16代码检查点5ebfbb9已保存。两张地图GL截图使用人工能力/门闩状态，显示另一侧门闩与双向互通；长连接绕过中间卡片，条件不只依赖鼠标悬停。

PR #15的run38200560191中，45套游戏断言通过，但world_upgrade退出报告1个资源仍在使用，故CI失败；真实GL步骤成功。详细本地日志复跑402项未复现该错误。验证脚本改为延迟quit，让异步测试栈先释放局部存档Resource，这是针对退出时机的修正；是否消除远端间歇错误需以新CI结果确认，不能把未复现当成根因证实。

### 本批最终本地结果

完整46套回归通过，地图布局调整与延迟退出另做局部复验（地图19项、通行553项、工房402项）；回归运行器6单测通过。逐套日志、结果及夹具边界写入 artifacts/world_route_contract/verification.json。Boss试炼仍有ObjectDB退出警告，不能由本轮判定长期内存稳定性通过。

截图/布局与退出检查点462b6dd已保存。延迟退出同步到PR #15提交136164c；新远端CI待确认。本批完成的是W01/W05/U04的通行规则与反馈子任务，未完成45个任务包或P0全流程。下一批优先W02正常房间用途与遭遇、A02/C02操作和恢复窗口、T01/T04开启伤害体验。

### 2026-10-14 操作与战斗生命周期子项

承接最新main与未合并#46，普攻/冲刺输入缓存、方向保持和菜单/受伤/复活/切区清理已接入；本地完整73套真实GL回归通过，含新输入套件32项。证据与边界见[本批报告](report/20261014_hk_combat_input.md)。A02/C01整体体验与T03/T04仍待验收。

### 2026-10-14 镜头观察与战场构图子项

PR #48：镜头专项86项及本批完整74套真实GL回归通过；同步最新main后驻留/镜头/输入三套复验通过。静止观察、Boss封门构图、锁定优先级与生命周期恢复已接入。普通房间逐间镜头、人工手感及T03/T04仍待验收；[报告与四张取样图](report/20261014_hk_camera_focus.md)。

### 2026-10-14 首区房间镜头与恢复窗口子项

继续#48，W02/A02/C02/T01推进苔钟庭42个原有房间构图、入口／歇脚点遭遇节奏、首次行动教学与治疗误扣修复。173项定向检查和五处实际GL取样通过；75套最终逐套通过，首轮3套失败已修正并复验，六套恢复专项复验通过。场景路牌尺寸和旧亮圈也已纠正。其它五区、升级工房及T03/T04自然流程未标记完成；见[报告](report/20261014_first_court_experience.md)。

### 2026-10-14 铸雨渠房间构图与遭遇节奏子项

W02/A02/B02/C02继续第二地区38个原有房间的构图、长井跟随、NPC旁敌人领地与能力试炼收招。正常切区通知从永久结局横幅移到短时地区提示。新增真实GL专项与五处定位取样；验证统计与边界见[本批报告](report/20261014_rain_foundry_experience.md)。其它四区、升级工房、W00c/T03/T04及自然新档体验继续待验收；本批承接#49，未操作其合并状态。

### 2026-10-14 盐白书库多层构图与遭遇子项

继续#50基线，W02/A02/B02/C01推进第三地区15个原有房间的独立镜头、书塔/滑页井跟随、读者旁书吏与战前蜡枪兵领地、夹层决斗者双招收招。HUD/地图/进入提示统一地区名。铸雨渠专项同步检查新目的地书库镜头，保留切区恢复断言。验证和五处实际GL定位取样见[本批报告](report/20261014_salt_archive_experience.md)；其余三个地区、升级工房、W00c/T03/T04与自然新档体验仍待验收。

### 2026-10-14 断弦温室构图与停留空间子项

承接#51，W02/A02/B02/C01推进第四地区16个原有房间镜头、藤壁/树冠纵向跟随、蜂蜡暗屋/树心/根库/穹顶前停留位置与四个敌人的领地编排。猎手保留双招并增加收招余量；普通伤害开启的定位等待与局部战斗专项、五处实际GL取样见[本批报告](report/20261014_greenhouse_experience.md)。剩余两个地区及升级工房、W00c/T03/T04仍待验收。

## 黑曜巡礼道体验续接（2026-10-14）

基于 main b63daaf（含 #53），第五区14个原有房间加入独立镜头范围；三条纵向路线随当前高度跟随。营地钟轮移到东口石台，镜池战车移到灯后门前，采用 spawn 节奏覆盖保留双招、正常伤害、攻击几何与已发危险物。HUD／地图／到达提示统一章节名，引路人使用场景线索。新专项最终147项、0失败；8套相关真实GL回归通过，5处已落地定位取样通过，npm／campaign、解析和两轮恢复模式导入通过。初期专项和显示器环境失败保留；ObjectDB退出警告仍未归因。本地未运行全部默认套件，远端CI按最终提交报告。W02／A02／B02只推进第五区子项；第六区、升级工房、T03／T04和W00c其余范围继续待验收。[报告与画面](report/20261014_obsidian_experience.md) · [验证摘要](../artifacts/obsidian/verification.json)。

## 2026-10-15 第二份：战斗、构筑与剧情续接（本批子项已验收）

基于 #55 e3f2427；第一份由他人负责，本分支不包含其未发布改动且不处理 #54。推进 C01/C02 真实命中与恢复、E01/E05 四类槽位与方案、E02/E04/G01 付费部分补给及事务、B01/B02 普通敌群职责、N01/N02/N05 与 U02/U03/U05 已知线索/结局旅记及构筑界面。首轮86套80通过、6失败；修复后16套集中真实GL全部通过，新增六套348项；拉杆释放另复验一轮。两轮资源导入、npm/campaign、发布输入与20项打包单测通过，真实World展示画面已核对。ObjectDB/StringName退出警告未归因，整包、T04自然通关及T05最终发布不标完成。详细剩余编号和边界见 [本批报告](report/20261015_combat_build_next.md)。

本批新增：四类槽位兼容/解锁与休眠反馈、v3 构筑往返恢复、显式付费部分补给、先保存消耗再生成效果、保存失败回滚、结局首次提交约束。截图和精确验证边界见 [本批报告](report/20261015_combat_build_next.md)。

同步 PR #56 后，默认回归清单保留双方全部 suites，且每套均有独立完成标记；真实 GL lifecycle/render-loop 约束与 live/pixel 覆盖也保留。最新整合验证状态见本 PR 的精确 head 检查结果与连续世界报告。PR #57 的后续路线边界见该报告。

## 2026-10-15 第一份任务：连续世界与探索稳定

完成首区分帧加载/缓存所有权、第六区与 20 工房、动态地图认知、手柄焦点、首次工具教学和存档恢复。详细验收和仍待推进的普通出口共享物理、自然探索与长期稳定见 [报告](report/20261015_world_exploration_stability.md)。

## 2026-10-16 六区实体通道网络

在原排水钟管之上接入运书泵廊、军用运书廊、冠脊石道和根须影管，五条实际步行通道连通六区。坡道延长端碰撞与背景基座同步沿坡率生成。五条双向真实输入/碰撞路线及逐条取消重入共140项通过；其它既有加载/回滚/地图回归及15处真实GL画面独立验证，最终结果见 [本批记录](SIX_REGION_PASSAGE_NETWORK.md)。终点仍加载目标区，共享物理洞口、双区完整驻留、其它捷径及自然流程不标完成。

## 2026-10-19：战具练习回能隔离修复

新练习傀儡与练针架共享练习回能清算：普攻回能在离开所有练习目标后扣回。`tool_practice` 新增正式普攻击中傀儡、只记练习能量与离场清零检查；工匠 UI／材料配方沿用重建后的前置分支。

## 2026-10-23：T03 验证夹具音频退出

实际复现章节／洞窟 Ogg playback 退出泄漏；三个夹具改为树内捕获弱播放引用、退出后有界退役。最终原生 GL 三套零 ERROR／warning，洞窟撤捕获反向以断言失败及真实 ObjectDB warning 证实。生产代码未改；46 项最终验收、整合长跑与发布退出继续 OPEN。见[本批报告](report/20261023_t03_fixture_audio_exit.md)。

## 2026-10-23：V02/V04 主角格挡三素材

已交付raise/block/perfect三图接入独立单侧护幕、普通挡击与完美反馈，沿用实际Q/ward时长、朝向、伤害与预算。默认新增guard113项，实际Input、首帧低闪光、两朝向原生游戏尺寸12图通过；旧圆环实现反向17项失败。全部46项最终验收及自然混战/长期性能仍OPEN，定位夹具不算自然流程；详见[本批报告](report/20261023_v04_guard_material.md)。

## 2026-10-23：U01 共用原生弹窗主题

新旅途确认／取消与旧旅途窗口接入墨青、骨白、铜线焦点及统一按钮尺度，保留引擎几何。1280／960 真实控件前后图已目检；同最终夹具旧主题六项失败，修复57项通过，最终CPU六套通过。较早native三套未归因退出warning保留；未看过页面及实体手柄不冒称验收，46项仍OPEN。见[本批报告](report/20261023_u01_dialog_theme.md)。

## 2026-10-23：V02/V04 缝补三素材

已接入8格channel/6格complete/6格interrupt，绑定真实预约generation、疗伤timer和成功/取消结算，不改三契印数值或资源规则。默认95项、同源相关CPU五套、原生107项/12张三契印组件图与原camp真实受伤后正常H三图通过；旧无素材行为反向19项失败。World只覆盖crimson、组件不冒充三契印自然流程，46项最终验收与混战舒适度仍OPEN。见[本批报告](report/20261023_v04_heal_material.md)。

## 2026-10-24：T03 静靴夹具音频退出

原固定帧退出＋旧功能反向真实复现14个Ogg流／播放实例与ObjectDB warning。夹具改树内捕获、结束实际静态缓存所有权、节点释放及有界可观察退役；CPU24/0、native25/0和同最终旧功能反向5项失败均零ERROR／warning。只撤显式捕获的部分控制被观察gate拒绝但未再发警告，因果范围不扩大为单一调用或生产音频修复。全部46最终项仍OPEN。见[报告](report/20261024_t03_quiet_sole_audio.md)。

## 2026-10-24：E03/G01 完整升级物件容量

完整心结／能量纺锤原先只有背包计数，现按每个完整物件+1生命／+20绯线上限兑现，不免费回满；库存推导不写入构筑方案，三契印与旧存档保持进度，容量变化不取消已付款疗伤或格挡。35项、同源三PID CPU／原生World接触拾取与新PID精确恢复通过，旧实现反向19项失败，四套相关回归通过。World定位奖励实例仅为集成夹具，不冒充自然探索；全部46项最终验收保持OPEN。见[报告](report/20261024_e03_permanent_capacity.md)。

## 2026-10-24：V02/V04 二跳、贴墙与落地素材

实际二段消耗、墙接触边界/蹬墙与真实轻重落地接入三张18格素材，不改移动物理或能力。默认91项、05原生组件102项/11图与06原camp正常跑跳/触墙4图通过；旧图形同夹具反向11项失败，16输入分轮冻结/索引核对。组件与World边界明确，dash未授予；46项最终验收和长期混战舒适度仍OPEN。见[本批报告](report/20261024_v04_movement_material.md)。

## 2026-10-24：T04/G02 镜池新娘实际重试

镜前真实seed继续Boss伤害死一次，397→199＋198结；新PID精确证明后正常F找回，8个控制步骤返门手动F完整22HP、四招实际active、胜利回龛再新PID精确恢复435钱包／25种物品／完整构筑，无突进。最终main5f原生四PID均零ERROR／warning，早期native01未归因退出warning与失败保留；无生产参数修改，46项最终验收继续OPEN。见[本批报告](report/20261024_t04_bride_retry.md)。

## 2026-10-24：T04 C6 正常入区与下环

从真实 Bride 胜利 seed 正常输入 46 步经 C5 缆道进入 C6，下行雨池/弦棚/钟舌库，实际 F 拉杆及下环安坐。修复生成器填回 110px 落槽及末端 64px 唇沿过厚两处真实阻点，仅提取槽内 terrain/CaveMass 去料，保留历史 1024px² 派生漂移。最终 native 双 PID 29.34/4.25 秒、8879 源不变、0 ERROR/warning，旧连坡/旧唇沿严格反向及最终双向通过；19 错证明拒绝。钱包529、27种、13冠碎片、无dash；共鸣为走近前厅自动实取，F为后续交谈，本批未按R。地图未购、最终Boss未战，46项仍OPEN。见[本批报告](report/20261024_t04_crown_entry.md)。

## 2026-10-24：T04 C6 地图／西环／前廊龛

原样991da3 earned seed正常47步：F报价55购图、实际返龛补绘、西环战斗、苔庭奖励与F笼升降、F第六证言、返程F前廊龛；560钱/28种/25冠碎片/HP6/构筑不变/无dash，Boss未开。修金库两端底净空与原右坡一格CaveMass，发布仅去7264+1024px²、保留顶面/XY/其它terrain及历史格；同最终旧左右反向/修后双向和自然重走通过。native25.14+4.36秒、8923源不变、0ERROR/warning，19错证明拒绝、相关3套及npm两套通过，实际default154。全部46项仍OPEN，最终Boss另批。见[报告](report/20261024_t04_crown_survey.md)。

## 2026-10-27：N01–N05 世界观与故事回收

统一年代、人物身份与结局条件；九段持有证词驱动的故事梳理、五组一次重逢/短回应、三结局的代价确认与条件尾声接入实际 World/旅记。九套专项、npm两套通过。按项目方反馈撤销全部临时Boss动态分镜与自动播放/重播入口，正式视频待项目方资源。自然实玩、环境演出与最终验收仍OPEN，不标100%。见[报告](report/20261027_narrative_closure.md)。
