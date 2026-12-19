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
