## 2026-12-16：六区巡礼契约羊皮纸告示框与巡礼药房黄铜天平工艺（WP-R13-2）

- 新增程序化工艺组件 `godot/scripts/wishboard_alchemy_chrome.gd`（`WishParchmentHeader`、`WishNoticeBackdrop` 与 `AlchemyBalanceTray`），严守 `ui_type_scale.gd` 字号、`ui_spacing_scale.gd` 间距、顶层 `const PAL_*` 文本色板、零粒子节点及 GLES3 安全约束（零 `antialiased = true`、单控件图元 `< 65`），并遵循 `decorative_motion.gd` 减动效冻结规则。
- 在 `godot/scripts/field_contract_desk.gd` 保持 `detail: RichTextLabel` 文本内容、节点引用与 `575x275` 尺寸完全兼容的前提下，为契约详情列包覆钟镇风格暗羊皮纸钉板告示框：四角铸铜钉帽、双线墨边、六区纹章水印、步骤完成度蜡珠与右下角五态火漆印章（`claimed` 绯金巡礼蜡印、`ready` 脉动金蜡印、`accepted` 绯丝钉线、`available` 未封铜环、`empty` 素卷）。
- 在 `godot/scripts/material_exchange_desk.gd` 新增紧凑型 `AlchemyBalanceTray`（`880x96`），左侧绘制响应 `quote.ok` 与 `amount.value`（`1..10`）平滑或确定性倾斜的黄铜药房天平（左盘 `3×本区材料 + 8松脂` 砝码，右盘 `1×目标材料` 遗物坩埚），右侧绘制同步实时松脂串持有量与碎钱余额的琥珀色 `封蜡松脂串`（`120→1→100`）蜡线串珠徽章；完整保留既有节点名、按钮文案、二次确认流程与 `1280x720` / `960x600` 视口适配。
- 新增验证脚本 `godot/scripts/r13_wishboard_alchemy_craft_validation.gd` 与合同 `.github/contracts/r13-wishboard-alchemy-craft.yml`，在 Headless 与 Native OpenGL3（`--disable-render-loop --verbose`）双环境下验证全部契约状态、六区纹章、减动效冻结、天平倾角与松脂串封拆同步、既有回归及零泄漏退出。
