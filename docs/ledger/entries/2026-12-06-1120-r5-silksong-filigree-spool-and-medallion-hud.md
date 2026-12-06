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
