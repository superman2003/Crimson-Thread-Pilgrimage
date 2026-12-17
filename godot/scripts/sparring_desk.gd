extends Node
const POLICY := preload("res://scripts/sparring_policy.gd")
const ARENA := preload("res://scripts/sparring_arena.gd")
const CHROME_PATH := "res://scripts/pantheon_hall_chrome.gd"
var ui: Control
var window: AcceptDialog
var list: ItemList
var statue_showcase: Control
var tier_selector: OptionButton
var pantheon_button: Button
var detail: Label
var rows: Array = []
var selected_tier := "attuned"
var confirm: ConfirmationDialog
var pending: Dictionary = {}
var arena: Node2D
var history: Array = []
var store := preload("res://scripts/journey_desk_store.gd").new()

static func _chrome() -> Variant:
	return load(CHROME_PATH) if ResourceLoader.exists(CHROME_PATH) else null

static func install(shell: Control) -> void:
	var world: Variant = shell.level.get("world_mode")
	if not world is bool or not world:
		return
	var desk := new()
	desk.name = "SparringDesk"
	shell.add_child(desk)
	desk.setup(shell)

func setup(shell: Control) -> void:
	ui = shell
	store.configure("sparring", String(ui.level.world_save_path))
	var saved := store.read()
	if saved.get("history") is Array:
		for record in saved.history.slice(0, 20):
			if record is Dictionary and record.get("title") is String and record.get("complete") is bool and typeof(record.get("seconds")) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(record.seconds)) and float(record.seconds) >= 0 and float(record.seconds) <= 301:
				history.append(record)
	var button: Button = ui._button(ui.build_panel, "实战陪练场", Vector2(220, 535), Vector2(175, 30), open)
	button.name = "SparringButton"
	button.add_theme_font_size_override("font_size", 14)

func _build() -> void:
	window = preload("res://scripts/journey_desk_window.gd").new()
	window.title = "实战陪练场"
	ui.build_panel.add_child(window)
	window.bind_overlay(ui, ui.build_panel)
	window.text(window.column, "只复演旅途中已击败的敌人。复制当前构筑与已得能力；练习资源独立，结束恢复原旅途。五分钟上限，无掉落、图鉴登记或通关奖励。", 62)
	list = ItemList.new()
	list.custom_minimum_size = Vector2(880, 152)
	window.column.add_child(list)
	list.item_selected.connect(func(_index: int): _selection())
	var chrome: Variant = _chrome()
	if chrome != null:
		statue_showcase = chrome.StatueAltarShowcase.new()
		statue_showcase.name = "StatueAltarShowcase"
		statue_showcase.custom_minimum_size = Vector2(880, 114)
		statue_showcase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		window.column.add_child(statue_showcase)
	var controls: HBoxContainer = window.row(window.column)
	tier_selector = OptionButton.new()
	tier_selector.name = "StatueTierSelector"
	var tier_options := [
		["attuned", "雕像一档 · 标准（原数值）"],
		["ascended", "雕像二档 · 进阶（血量×1.35 · 双倍受击 · 章节高台）"],
		["radiant", "雕像三档 · 无瑕（血量×1.35 · 一击必败）"],
	]
	for idx in tier_options.size():
		tier_selector.add_item(String(tier_options[idx][1]))
		tier_selector.set_item_metadata(idx, String(tier_options[idx][0]))
	tier_selector.item_selected.connect(func(idx: int):
		selected_tier = String(tier_selector.get_item_metadata(idx))
		_selection())
	controls.add_child(tier_selector)
	pantheon_button = window.button(controls, "万神殿连战（束缚选配）", _open_pantheon)
	pantheon_button.name = "PantheonButton"
	detail = window.text(window.column, "", 88)
	window.button(window.column, "确认开始所选复演", ask)
	window.footer()
	confirm = ConfirmationDialog.new()
	confirm.ok_button_text = "开始陪练"
	confirm.cancel_button_text = "取消"
	window.add_child(confirm)
	ui.register_text_entry_window(confirm)
	confirm.confirmed.connect(start)
	window.visibility_changed.connect(func():
		if not window.visible:
			confirm.hide()
			pending = {})

func select_statue_tier(tier_id: String) -> void:
	selected_tier = ARENA.normalize_tier(tier_id, true)
	if is_instance_valid(tier_selector):
		for idx in tier_selector.item_count:
			if String(tier_selector.get_item_metadata(idx)) == selected_tier:
				tier_selector.select(idx)
				break
	_selection()

func _open_pantheon() -> void:
	if not is_instance_valid(ui) or not is_instance_valid(ui.level):
		return
	if ResourceLoader.exists("res://scripts/boss_rush.gd", "Script"):
		var rush_script: Variant = load("res://scripts/boss_rush.gd")
		if rush_script != null and rush_script.has_method("open_pantheon_setup"):
			rush_script.open_pantheon_setup(ui.level, window)

func open() -> void:
	if not ui.build_panel.is_visible_in_tree():
		return
	if not is_instance_valid(window):
		_build()
	rows = POLICY.available(ui.level)
	list.clear()
	var flags: Dictionary = ui.level.story_flags if ui.level.get("story_flags") is Dictionary else {}
	for row in rows:
		var item_label := String(row.title) + " · " + str(row.waves.size()) + "轮"
		if bool(row.get("boss", false)):
			item_label += " · [" + ARENA.statue_seals_summary(flags, String(row.id)) + "]"
		list.add_item(item_label)
	if not rows.is_empty():
		list.select(0)
	if is_instance_valid(pantheon_button) and ResourceLoader.exists("res://scripts/boss_rush.gd", "Script"):
		var rush_script: Variant = load("res://scripts/boss_rush.gd")
		pantheon_button.disabled = not (rush_script != null and bool(rush_script.available()))
	_selection()
	window.popup_centered()
	window.status.text = "最近记录：" + (String(history[0].title) + " · " + String(history[0].reason) if not history.is_empty() else "尚无记录")

func _selection() -> void:
	detail.text = "击败本区敌人后，对应轮战才会出现；未知敌人不提前展示。"
	var flags: Dictionary = ui.level.story_flags if is_instance_valid(ui) and is_instance_valid(ui.level) and ui.level.get("story_flags") is Dictionary else {}
	if list.get_selected_items().is_empty():
		if is_instance_valid(tier_selector):
			tier_selector.disabled = true
		if is_instance_valid(statue_showcase):
			statue_showcase.configure({}, flags, selected_tier, history)
		return
	var row: Dictionary = rows[list.get_selected_items()[0]]
	var is_boss := bool(row.get("boss", false))
	if is_instance_valid(tier_selector):
		tier_selector.disabled = not is_boss
	if is_instance_valid(statue_showcase):
		statue_showcase.configure(row, flags, selected_tier, history)
	var desc := String(row.title) + "\n" + ("重演原 Boss 招式。" if is_boss else "第一轮单敌，第二轮双敌。")
	if is_boss:
		desc += " 雕像印章：" + ARENA.statue_seals_summary(flags, String(row.id))
	desc += "\n使用当前装备的独立副本；普通攻击、技能、战具和缝补均可使用。"
	detail.text = desc

func ask() -> void:
	if list.get_selected_items().is_empty():
		return
	var row: Dictionary = rows[list.get_selected_items()[0]]
	var quote := POLICY.quote(ui.level, String(row.id))
	if not quote.ok:
		window.status.text = quote.reason
		return
	var tier := ARENA.normalize_tier(selected_tier, bool(row.get("boss", false)))
	pending = {"id": row.id, "tier": tier, "fingerprint": quote.fingerprint}
	confirm.title = String(row.title)
	confirm.dialog_text = "暂停旅途，开始陪练？"
	confirm.popup_centered()
	confirm.get_cancel_button().grab_focus()

func start() -> void:
	if pending.is_empty() or not window.visible:
		return
	var quote := POLICY.quote(ui.level, String(pending.id))
	if not quote.ok or quote.fingerprint != pending.fingerprint:
		pending = {}
		window.status.text = "状态已变化，请重新选择。"
		return
	var plan: Dictionary = quote.bout.duplicate(true)
	plan["statue_tier"] = ARENA.normalize_tier(pending.get("tier", "attuned"), bool(plan.get("boss", false)))
	pending = {}
	ui.level._close_overlays()
	arena = ARENA.new()
	get_tree().root.add_child(arena)
	arena.begin(ui.level, plan, _returned)

func _returned(record: Dictionary) -> void:
	if bool(record.get("boss", false)) and bool(record.get("complete", false)):
		ARENA.commit_statue_seal(ui.level, record)
	history.push_front(record)
	history = history.slice(0, 20)
	var saved: bool = store.write({"history": history})
	arena = null
	if is_instance_valid(window) and window.visible:
		_selection()
	ui.level._toast("陪练结束，原旅途已恢复。" + ("复盘记录未写入，仍保留本次内存记录。" if not saved else ""))
