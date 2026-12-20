extends CanvasLayer
## Six gatekeepers back to back, on the clock. Supports inheriting the player's
## real build from World, true combat-death defeat settlement, four Pantheon
## bindings (needle / shell / silk / craft), a mid-rush Bell Shrine intermission
## after stage 3, and story_flags badge persistence.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const DIALOG_FOCUS := preload("res://scripts/dialog_focus_bridge.gd")
const CHROME_PATH := "res://scripts/pantheon_hall_chrome.gd"
const RITUAL_ART_PATH := "res://scripts/ui_pantheon_ritual_art.gd"
static var _ritual_art_present := -1
const STAGES: Array[String] = [
	"res://data/demo_ch01_moss_bell_court.json", "res://data/demo_ch02_rain_foundry_canal.json",
	"res://data/demo_ch03_saltwhite_archive.json", "res://data/demo_ch04_broken_string_greenhouse.json",
	"res://data/demo_ch05_obsidian_pilgrim_road.json", "res://data/demo_ch06_silent_crown_core.json",
]
const QUIT_HOLD := 1.2
const VICTORY_HOLD_SECONDS := 0.8
const MID_REST_SECONDS := 0.85
const MID_REST_AFTER_STAGE := 2
const BINDING_IDS: Array[String] = ["needle", "shell", "silk", "craft"]
const BINDING_SPECS := {
	"needle": {"name": "针锋束缚", "short": "针锋", "desc": "针击与技能伤害上限锁为 1", "flag": "pantheon_binding_needle"},
	"shell": {"name": "甲壳束缚", "short": "甲壳", "desc": "最大生命上限锁为 3", "flag": "pantheon_binding_shell"},
	"silk": {"name": "绯线束缚", "short": "绯线", "desc": "最大绯线上限锁为 50", "flag": "pantheon_binding_silk"},
	"craft": {"name": "器物束缚", "short": "器物", "desc": "禁用全部战具与被动铭饰", "flag": "pantheon_binding_craft"},
}
const PANTHEON_CLEAR_FLAG := "pantheon_clear"
const PANTHEON_ALL_BINDINGS_FLAG := "pantheon_all_bindings"
const GOLD := Color("e8c872")
const IVORY := Color("e8d7b8")
const STAGE_ABILITY_GRANTS: Array = [
	["thread_dash"],
	["silk_wall_grip"],
	["bell_guard"],
	["thorn_downstrike", "double_thread_jump"],
	["lantern_phase", "echo_hook"],
	["crown_resonance"],
]

class MidRushShrineRoom extends Node2D:
	var on_continue: Callable
	var title_label: Label
	var status_label: Label
	var continue_button: Button
	var sanctuary_backdrop: Control
	var completed_gates := 3
	var total_gates := 6
	var active_bindings: Array[String] = []
	var uses_hand_drawn_sanctuary := false

	static func _sanctuary_art() -> Variant:
		if not ResourceLoader.exists(RITUAL_ART_PATH):
			return null
		return load(RITUAL_ART_PATH)

	func _ready() -> void:
		name = "MidRushShrineRoom"
		var layer := CanvasLayer.new()
		layer.layer = 20
		add_child(layer)
		var art: Variant = _sanctuary_art()
		uses_hand_drawn_sanctuary = art != null and (art.sanctuary_arena_arch_sheet() as Texture2D) != null
		var backdrop := ColorRect.new()
		backdrop.color = Color(0.04, 0.035, 0.055, 0.95) if uses_hand_drawn_sanctuary else Color(0.05, 0.04, 0.06, 0.94)
		backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(backdrop)
		var chrome: Variant = load(CHROME_PATH) if ResourceLoader.exists(CHROME_PATH) else null
		if chrome != null:
			sanctuary_backdrop = chrome.MidRushSanctuaryBackdrop.new()
			sanctuary_backdrop.name = "MidRushSanctuaryBackdrop"
			sanctuary_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
			sanctuary_backdrop.configure_sanctuary(completed_gates, total_gates, active_bindings)
			layer.add_child(sanctuary_backdrop)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(center)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 12)
		center.add_child(box)
		title_label = Label.new()
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.add_theme_font_size_override("font_size", TYPE.TITLE)
		title_label.add_theme_color_override("font_color", GOLD)
		title_label.text = "中场钟龛 · 喘息休整"
		box.add_child(title_label)
		status_label = Label.new()
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.add_theme_font_size_override("font_size", TYPE.BODY)
		status_label.add_theme_color_override("font_color", IVORY)
		status_label.text = "前三门守门者已破 · 生命与绯线已回满"
		box.add_child(status_label)
		continue_button = Button.new()
		continue_button.name = "ContinueRushButton"
		continue_button.text = "敲钟迎战后三门"
		continue_button.custom_minimum_size = Vector2(220, 38)
		continue_button.pressed.connect(func():
			if on_continue.is_valid():
				on_continue.call())
		box.add_child(continue_button)
		_focus_continue_when_settled.call_deferred()

	func _focus_continue_when_settled() -> void:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if is_inside_tree() and is_instance_valid(continue_button):
			continue_button.grab_focus()

signal finished(result: Dictionary)
var stages: Array[String] = STAGES
var store := preload("res://scripts/journey_desk_store.gd").new()
var label: Label
var quit_hint: Label
var binding_hint: Label
var stage_banner: Control
var stage := -1
var scene: Node
var fighting := false
var elapsed := 0.0
var splits: Array[float] = []
var quit_held := 0.0
var done := false
var pending_defeat := false
var defeated := false
var stopped_stage := 0
var stage_clear_delay := VICTORY_HOLD_SECONDS
var clear_wait := -1.0
var mid_rest_enabled := true
var mid_rest_duration := MID_REST_SECONDS
var in_mid_rest := false
var mid_rest_remaining := -1.0
var mid_rest_visited := false
var mid_rest_heal_events := 0
var active_bindings: Array[String] = []
var has_inherited_build := false
var inherited_build_state: Dictionary = {}
var runtime_build_state: Dictionary = {}
var inherited_inventory: Dictionary = {}
var inherited_story_flags: Dictionary = {}
var grant_cumulative_abilities := true
var persist_badges_on_clear := false
var carried_hp := -1
var carried_energy := -1
var return_slot := 1
var return_path := ""
var last_options: Dictionary = {}
## Validation hooks: production loads the real scenes.
var make_stage: Callable
var make_world: Callable

static func _chrome() -> Variant:
	return load(CHROME_PATH) if ResourceLoader.exists(CHROME_PATH) else null

static func _ritual_art() -> Variant:
	if _ritual_art_present == -1:
		_ritual_art_present = 1 if ResourceLoader.exists(RITUAL_ART_PATH) else 0
	if _ritual_art_present == 0:
		return null
	return load(RITUAL_ART_PATH)

static func normalize_bindings(raw: Variant) -> Array[String]:
	var clean: Array[String] = []
	if raw is Array:
		for item in raw:
			var id := String(item).strip_edges().to_lower()
			if BINDING_IDS.has(id) and not clean.has(id):
				clean.append(id)
	elif raw is Dictionary:
		for id in BINDING_IDS:
			if bool(raw.get(id, false)) and not clean.has(id):
				clean.append(id)
	return clean

static func earning_pantheon_flags(bindings_list: Array) -> Dictionary:
	var clean := normalize_bindings(bindings_list)
	var flags := {PANTHEON_CLEAR_FLAG: true}
	for id in clean:
		var flag_key := String(BINDING_SPECS.get(id, {}).get("flag", ""))
		if not flag_key.is_empty():
			flags[flag_key] = true
	if clean.size() == BINDING_IDS.size():
		flags[PANTHEON_ALL_BINDINGS_FLAG] = true
	return flags

static func pantheon_badge_summary(flags: Dictionary) -> String:
	var parts: Array[String] = []
	for id in BINDING_IDS:
		var spec: Dictionary = BINDING_SPECS[id]
		var earned := flags.get(String(spec.flag)) is bool and bool(flags[String(spec.flag)])
		parts.append(("%s %s" % ["●" if earned else "○", String(spec.short)]))
	var all_earned := flags.get(PANTHEON_ALL_BINDINGS_FLAG) is bool and bool(flags[PANTHEON_ALL_BINDINGS_FLAG])
	parts.append("%s 全束缚" % ("★" if all_earned else "☆"))
	return " · ".join(parts)

static func open_pantheon_setup(world: Node, parent: Node = null) -> AcceptDialog:
	var dialog := AcceptDialog.new()
	dialog.name = "PantheonSetupDialog"
	dialog.title = "万神殿 · 首领连战"
	dialog.ok_button_text = "踏入万神殿"
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	var shell: Variant = world.get("ui_shell") if is_instance_valid(world) else null
	if shell is Control and is_instance_valid(shell) and shell.theme != null:
		dialog.theme = shell.theme
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	dialog.add_child(box)
	var intro := Label.new()
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(500, 44)
	intro.text = "继承当前契印、线技分支、战具与铭饰构筑。战死立即折戟结算；第 3 关后设中场钟龛回血。"
	box.add_child(intro)
	var world_flags: Dictionary = world.get("story_flags") if is_instance_valid(world) and world.get("story_flags") is Dictionary else {}
	var badge_label := Label.new()
	badge_label.name = "BadgeSummary"
	badge_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	badge_label.text = "已铭刻徽章：" + pantheon_badge_summary(world_flags)
	box.add_child(badge_label)
	var plaque: Control = null
	var chrome: Variant = _chrome()
	if chrome != null:
		plaque = chrome.PantheonBindingPlaque.new()
		plaque.name = "PantheonBindingPlaque"
		plaque.custom_minimum_size = Vector2(500, 108)
		plaque.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plaque.configure(world_flags, [])
		box.add_child(plaque)
	var checks := {}
	var sync_plaque := func(_toggled: bool = false):
		var chosen_now: Array[String] = []
		for bid in BINDING_IDS:
			var c: CheckBox = checks[bid]
			if is_instance_valid(c) and c.button_pressed:
				chosen_now.append(bid)
		if is_instance_valid(plaque):
			plaque.set_active_bindings(chosen_now)
	for id in BINDING_IDS:
		var spec: Dictionary = BINDING_SPECS[id]
		var cb := CheckBox.new()
		cb.name = "Bind_" + id
		cb.text = "%s — %s" % [String(spec.name), String(spec.desc)]
		cb.toggled.connect(sync_plaque)
		box.add_child(cb)
		checks[id] = cb
	dialog.add_cancel_button("取消")
	var host: Node = parent if is_instance_valid(parent) else world
	if is_instance_valid(host):
		host.add_child(dialog)
	DIALOG_FOCUS.install(dialog)
	dialog.confirmed.connect(func():
		var chosen: Array[String] = []
		for id in BINDING_IDS:
			var cb: CheckBox = checks[id]
			if is_instance_valid(cb) and cb.button_pressed:
				chosen.append(id)
		dialog.hide()
		dialog.queue_free()
		if is_instance_valid(world):
			if world.has_method("_close_overlays"):
				world._close_overlays()
			var rush_Script := load("res://scripts/boss_rush.gd")
			var controller: Node = rush_Script.new()
			controller.begin(world, {"bindings": chosen}))
	dialog.popup_centered(Vector2i(560, 456))
	return dialog

static func cumulative_abilities_for_stage(stage_path: String, stage_index: int = -1) -> Array[String]:
	var resolved := STAGES.find(stage_path)
	if resolved < 0:
		resolved = stage_index
	if resolved < 0:
		return []
	var limit := mini(resolved, STAGE_ABILITY_GRANTS.size() - 1)
	var abilities: Array[String] = []
	for idx in range(limit + 1):
		for ability_id in STAGE_ABILITY_GRANTS[idx]:
			var id := String(ability_id)
			if not abilities.has(id):
				abilities.append(id)
	return abilities

## Offered once every gatekeeper has been beaten in some journey.
static func available() -> bool:
	var record := preload("res://scripts/achievements.gd").new()
	record.load()
	return record.unlocked.has("all_gatekeepers")

static func clock_text(seconds: float) -> String:
	var tenths := int(floor(maxf(seconds, 0.0) * 10.0))
	return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]

func best() -> float:
	store.configure("boss_rush", "installation")
	var saved := store.read()
	var value: Variant = saved.get("best_seconds")
	if saved.size() == 1 and typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) > 0.0:
		return float(value)
	if not saved.is_empty():
		store.writable = false
	return 0.0

func _capture_world_build(world: Node, options: Dictionary) -> void:
	last_options = options.duplicate(true)
	if options.has("bindings"):
		active_bindings = normalize_bindings(options.get("bindings"))
	else:
		active_bindings = normalize_bindings(active_bindings)
	if options.has("mid_rest_enabled"):
		mid_rest_enabled = bool(options.get("mid_rest_enabled", true))
	if options.has("mid_rest_duration"):
		mid_rest_duration = maxf(0.0, float(options.get("mid_rest_duration", MID_REST_SECONDS)))
	if options.has("grant_cumulative_abilities"):
		grant_cumulative_abilities = bool(options.get("grant_cumulative_abilities", true))
	if options.has("persist_badges_on_clear"):
		persist_badges_on_clear = bool(options.get("persist_badges_on_clear", false))

	has_inherited_build = false
	inherited_build_state = {}
	inherited_inventory = {}
	inherited_story_flags = {}
	if options.get("inventory_counts") is Dictionary:
		inherited_inventory = (options.get("inventory_counts") as Dictionary).duplicate(true)
	elif is_instance_valid(world) and world.get("inventory_counts") is Dictionary:
		inherited_inventory = (world.get("inventory_counts") as Dictionary).duplicate(true)
	if options.get("story_flags") is Dictionary:
		inherited_story_flags = (options.get("story_flags") as Dictionary).duplicate(true)
	elif is_instance_valid(world) and world.get("story_flags") is Dictionary:
		inherited_story_flags = (world.get("story_flags") as Dictionary).duplicate(true)

	if options.get("build_state") is Dictionary and not (options.get("build_state") as Dictionary).is_empty():
		inherited_build_state = (options.get("build_state") as Dictionary).duplicate(true)
		has_inherited_build = true
	elif is_instance_valid(world):
		var bs: Variant = world.get("build_system")
		if bs != null and bs.has_method("serialize"):
			var serialized: Variant = bs.serialize()
			if serialized is Dictionary and not (serialized as Dictionary).is_empty():
				inherited_build_state = (serialized as Dictionary).duplicate(true)
				has_inherited_build = true
		elif world.get("world_state") != null and world.world_state.get("data") is Dictionary:
			var ws_data: Dictionary = world.world_state.data
			if ws_data.get("build_state") is Dictionary and not (ws_data.get("build_state") as Dictionary).is_empty():
				inherited_build_state = (ws_data.get("build_state") as Dictionary).duplicate(true)
				has_inherited_build = true
			if inherited_inventory.is_empty() and ws_data.get("inventory_counts") is Dictionary:
				inherited_inventory = (ws_data.get("inventory_counts") as Dictionary).duplicate(true)
			if inherited_story_flags.is_empty() and ws_data.get("story_flags") is Dictionary:
				inherited_story_flags = (ws_data.get("story_flags") as Dictionary).duplicate(true)

	runtime_build_state = inherited_build_state.duplicate(true)
	carried_hp = -1
	carried_energy = -1

## Replace `world` with the first stage. The journey was saved by the caller.
func begin(world: Node, options: Dictionary = {}) -> void:
	name = "BossRush"
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capture_world_build(world, options)
	if not make_stage.is_valid():
		make_stage = func(path: String):
			var level: Node = load("res://scenes/Main.tscn").instantiate()
			level.config_path = path
			level.world_mode = false
			level.boss_trial_mode = true
			return level
	return_slot = int(world.get("world_slot")) if is_instance_valid(world) and world.get("world_slot") != null and int(world.get("world_slot")) >= 1 and int(world.get("world_slot")) <= 3 else 1
	return_path = String(world.get("world_save_path")) if is_instance_valid(world) and world.get("world_save_path") != null else ""
	if not make_world.is_valid():
		var slot_copy := return_slot
		var path_copy := return_path
		make_world = func():
			var level: Node = load("res://scenes/World.tscn").instantiate()
			level.world_startup_options_enabled = false
			level.world_slot = slot_copy
			if not path_copy.is_empty():
				level.world_save_path = path_copy
			return level
	var chrome: Variant = _chrome()
	if chrome != null:
		stage_banner = chrome.MidRushSanctuaryBackdrop.new()
		stage_banner.name = "StageBannerChrome"
		stage_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		stage_banner.offset_left = -246
		stage_banner.offset_right = 246
		stage_banner.offset_top = 84
		stage_banner.offset_bottom = 176 if not active_bindings.is_empty() else 154
		stage_banner.configure_banner(0, stages.size(), false, active_bindings)
		add_child(stage_banner)
	label = Label.new()
	label.name = "Clock"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.offset_left = -220
	label.offset_right = 220
	label.offset_top = 96
	label.offset_bottom = 124
	label.add_theme_font_size_override("font_size", TYPE.TITLE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	quit_hint = Label.new()
	quit_hint.name = "QuitHint"
	quit_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quit_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	quit_hint.offset_left = -220
	quit_hint.offset_right = 220
	quit_hint.offset_top = 126
	quit_hint.offset_bottom = 148
	quit_hint.add_theme_font_size_override("font_size", TYPE.CAPTION)
	quit_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quit_hint.text = "长按 Esc / Back 退出连战"
	add_child(quit_hint)
	if not active_bindings.is_empty():
		binding_hint = Label.new()
		binding_hint.name = "BindingHint"
		binding_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		binding_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		binding_hint.offset_left = -280
		binding_hint.offset_right = 280
		binding_hint.offset_top = 148
		binding_hint.offset_bottom = 170
		binding_hint.add_theme_font_size_override("font_size", TYPE.CAPTION)
		binding_hint.add_theme_color_override("font_color", GOLD)
		binding_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		binding_hint.text = _bindings_banner_text()
		add_child(binding_hint)
	var host := world.get_parent()
	host.add_child(self)
	_swap(world, null)
	_next()

func _bindings_banner_text() -> String:
	var names: Array[String] = []
	for id in active_bindings:
		names.append(String(BINDING_SPECS.get(id, {}).get("name", id)))
	return "束缚：" + " · ".join(names)

func _clear_feel_kit() -> void:
	var feel := get_node_or_null("/root/FeelKit")
	if feel == null:
		return
	if feel.has_method("cancel_hitstop"):
		feel.cancel_hitstop()
	if feel.has_method("cancel_rumble"):
		feel.cancel_rumble()
	if feel.has_method("_clear_camera_shake"):
		feel._clear_camera_shake()
	if feel.has_method("_clear_screen_effect"):
		feel._clear_screen_effect()
	if feel.get("_trauma") != null:
		feel.set("_trauma", 0.0)

func _snapshot_stage_carryover(level: Node) -> void:
	if not is_instance_valid(level):
		return
	if not has_inherited_build and active_bindings.is_empty():
		return
	var p: Variant = level.get("player")
	if p is Node and is_instance_valid(p):
		if p.get("hp") != null and int(p.get("hp")) > 0:
			carried_hp = int(p.get("hp"))
		if p.get("energy") != null:
			carried_energy = maxi(0, int(p.get("energy")))
	var bs: Variant = level.get("build_system")
	if has_inherited_build and bs != null and bs.has_method("serialize") and not ("craft" in active_bindings):
		var snap: Variant = bs.serialize()
		if snap is Dictionary and not (snap as Dictionary).is_empty():
			runtime_build_state = (snap as Dictionary).duplicate(true)

func _apply_pantheon_build_and_bindings(level: Node) -> void:
	if not is_instance_valid(level):
		return
	if not has_inherited_build and active_bindings.is_empty():
		return
	var player_node: Variant = level.get("player")
	var bs: Variant = level.get("build_system")
	if bs == null and ResourceLoader.exists("res://scripts/build_system.gd", "Script"):
		bs = load("res://scripts/build_system.gd").new()
		if "build_system" in level:
			level.set("build_system", bs)
	if bs != null:
		var counts_dict: Dictionary = level.get("inventory_counts") if level.get("inventory_counts") is Dictionary else {}
		var flags_dict: Dictionary = level.get("story_flags") if level.get("story_flags") is Dictionary else {}
		if has_inherited_build and not runtime_build_state.is_empty() and bs.has_method("restore"):
			bs.restore(runtime_build_state)
		if bs.has_method("sync_progress"):
			var cfg: Variant = level.get("config")
			var region_id := String(cfg.get("id", "")) if cfg is Dictionary else ""
			bs.sync_progress(counts_dict, region_id, flags_dict)
		if "craft" in active_bindings and bs.get("state") is Dictionary:
			bs.state.equipped_families["tool"] = ["", ""]
			bs.state.equipped_families["combat_accessory"] = ["", "", ""]
			bs.state.equipped_families["travel_accessory"] = ["", "", ""]
			if bs.state.get("tool_counts") is Dictionary:
				for tid in bs.state.tool_counts.keys():
					bs.state.tool_counts[tid] = 0
			if bs.has_method("_normalize_active_slots"):
				bs._normalize_active_slots()
			if bs.has_method("_touch_state"):
				bs._touch_state()
		if "needle" in active_bindings and bs.get("catalog") is Dictionary:
			var skills_tbl: Variant = bs.catalog.get("skills", {})
			if skills_tbl is Dictionary:
				for sid in skills_tbl:
					var sdef: Variant = skills_tbl[sid]
					if sdef is Dictionary:
						sdef["damage"] = mini(1, maxi(1, int(sdef.get("damage", 1))))
						var branches: Variant = sdef.get("branches", {})
						if branches is Dictionary:
							for bkey in branches:
								var bdef: Variant = branches[bkey]
								if bdef is Dictionary and bdef.get("modifiers") is Dictionary:
									var mods: Dictionary = bdef["modifiers"]
									if mods.has("damage") and float(mods["damage"]) > 0.0:
										mods["damage"] = 0.0
			var tools_tbl: Variant = bs.catalog.get("tools", {})
			if tools_tbl is Dictionary:
				for tid in tools_tbl:
					var tdef: Variant = tools_tbl[tid]
					if tdef is Dictionary and tdef.has("damage") and int(tdef.get("damage", 0)) > 1:
						tdef["damage"] = 1
	if player_node is Node and is_instance_valid(player_node):
		var profile: Dictionary = {}
		if bs != null and bs.has_method("profile"):
			profile = bs.profile().duplicate(true)
			if "build_system" in player_node:
				player_node.set("build_system", bs)
		else:
			var base_hp := int(player_node.get("max_hp")) if player_node.get("max_hp") != null else 5
			var base_en := int(player_node.get("max_energy")) if player_node.get("max_energy") != null else 100
			profile = {"max_hp": base_hp, "max_energy": base_en}
		if "needle" in active_bindings:
			profile["attack_damage_mult"] = 0.5
			profile["attack_bonus"] = -99
			profile["skill_damage_mult"] = 0.5
		if "shell" in active_bindings:
			profile["max_hp"] = mini(3, maxi(1, int(profile.get("max_hp", 5))))
		if "silk" in active_bindings:
			profile["max_energy"] = mini(50, maxi(1, int(profile.get("max_energy", 100))))
			profile["heal_cost"] = mini(50, maxi(1, int(profile.get("heal_cost", 60))))
			profile["heal_energy_cost"] = mini(50, maxi(1, int(profile.get("heal_energy_cost", 60))))
		if player_node.has_method("apply_build_stats"):
			player_node.apply_build_stats(profile)
		else:
			if "max_hp" in player_node and profile.has("max_hp"):
				player_node.set("max_hp", int(profile["max_hp"]))
			if "max_energy" in player_node and profile.has("max_energy"):
				player_node.set("max_energy", int(profile["max_energy"]))
		if bs != null and bs.has_method("selected_skill") and "selected_skill" in player_node:
			player_node.set("selected_skill", bs.selected_skill())
		if "max_hp" in player_node and "hp" in player_node:
			var max_h := int(player_node.get("max_hp"))
			player_node.set("hp", clampi(carried_hp, 1, max_h) if carried_hp > 0 else max_h)
			if player_node.has_signal("hp_changed"):
				player_node.emit_signal("hp_changed", int(player_node.get("hp")))
		if "max_energy" in player_node and "energy" in player_node:
			var max_e := int(player_node.get("max_energy"))
			if carried_energy >= 0:
				player_node.set("energy", clampi(carried_energy, 0, max_e))
			else:
				player_node.set("energy", mini(int(player_node.get("energy")), max_e))
			if player_node.has_signal("energy_changed"):
				player_node.emit_signal("energy_changed", int(player_node.get("energy")), max_e)
		if "needle" in active_bindings:
			if "attack_damage" in player_node and int(player_node.get("attack_damage")) > 1:
				player_node.set("attack_damage", 1)
			if player_node.has_signal("skill_cast"):
				var clamp_cb := _clamp_needle_binding_player.bind(weakref(player_node))
				if not player_node.is_connected("skill_cast", clamp_cb):
					player_node.connect("skill_cast", func(_sid: String): _clamp_needle_binding_player(weakref(player_node)))

func _clamp_needle_binding_player(player_ref: WeakRef) -> void:
	var p: Variant = player_ref.get_ref()
	if p is Node and is_instance_valid(p) and "attack_damage" in p and int(p.get("attack_damage")) > 1:
		p.set("attack_damage", 1)

func _bind_stage_player_death(level: Node) -> void:
	if not is_instance_valid(level):
		return
	var p: Variant = level.get("player")
	if not (p is Node and is_instance_valid(p)):
		return
	if p.has_signal("hp_changed"):
		var cb := _on_stage_player_hp_changed
		if not p.is_connected("hp_changed", cb):
			p.connect("hp_changed", cb)
	if p.has_signal("player_died"):
		var died_cb := _on_stage_player_died
		if not p.is_connected("player_died", died_cb):
			p.connect("player_died", died_cb)

func _on_stage_player_hp_changed(new_hp: int) -> void:
	if done or pending_defeat or in_mid_rest:
		return
	if new_hp <= 0:
		pending_defeat = true
		call_deferred("_finish_defeat")

func _on_stage_player_died() -> void:
	if done or pending_defeat or in_mid_rest:
		return
	pending_defeat = true
	call_deferred("_finish_defeat")

func _apply_stage_abilities(level: Node, stage_path: String, stage_index: int) -> void:
	if not is_instance_valid(level):
		return
	if level.get("boss_trial_mode") == true:
		var counts: Variant = level.get("inventory_counts")
		var flags: Variant = level.get("story_flags")
		if has_inherited_build:
			if counts is Dictionary:
				for k in inherited_inventory:
					counts[k] = inherited_inventory[k]
			if flags is Dictionary:
				for fk in inherited_story_flags:
					flags[fk] = inherited_story_flags[fk]
		if counts is Dictionary and grant_cumulative_abilities:
			var abilities := cumulative_abilities_for_stage(stage_path, stage_index)
			var unlocked: Variant = level.get("unlocked_abilities")
			for ability_id in abilities:
				if int(counts.get(ability_id, 0)) <= 0:
					if level.has_method("_add_inventory_item"):
						level._add_inventory_item(ability_id, 1, false)
					else:
						counts[ability_id] = 1
				if unlocked is Dictionary and not unlocked.has(ability_id):
					unlocked[ability_id] = ability_id
		if level.has_method("_sync_player_abilities"):
			level._sync_player_abilities()
	_apply_pantheon_build_and_bindings(level)
	_bind_stage_player_death(level)
	if level.has_method("_refresh_hud"):
		level._refresh_hud()

func _swap(old: Node, new: Node) -> void:
	_clear_feel_kit()
	var tree := get_tree()
	if is_instance_valid(old):
		RETIRE.retire_tree(old)
		old.get_parent().remove_child(old)
		old.queue_free()
	scene = new
	if new != null and tree != null:
		# Main publishes synchronously; the returning World may publish later
		# than this dialog and controller. Let the new scene own its eviction.
		new.set_meta("boss_rush_cache_boundary", true)
		get_parent().add_child(new)
		tree.current_scene = new

func _begin_mid_rest() -> void:
	in_mid_rest = true
	fighting = false
	clear_wait = -1.0
	mid_rest_visited = true
	mid_rest_heal_events += 1
	var target_hp := 3 if ("shell" in active_bindings) else 99
	var target_energy := 50 if ("silk" in active_bindings) else 999
	if is_instance_valid(scene):
		var p: Variant = scene.get("player")
		if p is Node and is_instance_valid(p):
			if p.get("max_hp") != null:
				target_hp = int(p.get("max_hp"))
			if p.get("max_energy") != null:
				target_energy = int(p.get("max_energy"))
		var bs: Variant = scene.get("build_system")
		if has_inherited_build and bs != null and not ("craft" in active_bindings):
			if bs.get("state") is Dictionary and bs.state.get("tool_counts") is Dictionary:
				for tid in bs.state.get("tools", []):
					var tool_id := String(tid)
					if not tool_id.is_empty() and bs.has_method("tool_capacity"):
						bs.state.tool_counts[tool_id] = int(bs.tool_capacity(tool_id))
			if bs.has_method("serialize"):
				runtime_build_state = bs.serialize().duplicate(true)
	carried_hp = target_hp
	carried_energy = target_energy
	mid_rest_remaining = mid_rest_duration
	if mid_rest_remaining <= 0.0:
		in_mid_rest = false
		_next()
		return
	var rest_room := MidRushShrineRoom.new()
	rest_room.on_continue = complete_mid_rest
	rest_room.completed_gates = mini(stage + 1, stages.size())
	rest_room.total_gates = stages.size()
	rest_room.active_bindings = active_bindings.duplicate()
	_swap(scene, rest_room)
	_refresh()

func complete_mid_rest() -> void:
	if not in_mid_rest or done:
		return
	in_mid_rest = false
	mid_rest_remaining = -1.0
	_next()

func _next() -> void:
	if stage >= 0 and is_instance_valid(scene) and not (scene is MidRushShrineRoom):
		_snapshot_stage_carryover(scene)
	fighting = false
	clear_wait = -1.0
	stage += 1
	if stage >= stages.size():
		_finish(true)
		return
	var stage_path := stages[stage]
	_swap(scene, make_stage.call(stage_path))
	_apply_stage_abilities(scene, stage_path, stage)
	_refresh()

func _use_pantheon_tool() -> bool:
	if "craft" in active_bindings or not is_instance_valid(scene):
		return false
	var bs: Variant = scene.get("build_system")
	var p: Variant = scene.get("player")
	if bs == null or not (p is Node and is_instance_valid(p)):
		return false
	if not bs.has_method("use_tool") or not p.has_method("cast_tool"):
		return false
	var res: Dictionary = bs.use_tool()
	if not bool(res.get("ok", false)):
		return false
	if bool(p.cast_tool(res)):
		if scene.has_method("_refresh_hud"):
			scene._refresh_hud()
		return true
	if bs.has_method("refund_tool"):
		bs.refund_tool(String(res.get("id", "")))
	return false

func _poll_pantheon_build_inputs() -> void:
	if not fighting or not is_instance_valid(scene):
		return
	var p: Variant = scene.get("player")
	if p is Node and is_instance_valid(p) and "needle" in active_bindings:
		if "attack_damage" in p and int(p.get("attack_damage")) > 1:
			p.set("attack_damage", 1)
	if not has_inherited_build and active_bindings.is_empty():
		return
	var bs: Variant = scene.get("build_system")
	if bs == null or not (p is Node and is_instance_valid(p)):
		return
	if InputMap.has_action("tool_cast") and Input.is_action_just_pressed("tool_cast"):
		_use_pantheon_tool()
	elif InputMap.has_action("tool_cycle") and Input.is_action_just_pressed("tool_cycle") and not ("craft" in active_bindings):
		if bs.has_method("cycle_tool"):
			bs.cycle_tool()
	elif InputMap.has_action("skill_cycle") and Input.is_action_just_pressed("skill_cycle"):
		if bs.has_method("cycle_skill"):
			bs.cycle_skill()
			if bs.has_method("selected_skill") and "selected_skill" in p:
				p.set("selected_skill", bs.selected_skill())

func _any_joy_back_pressed() -> bool:
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device, JOY_BUTTON_BACK):
			return true
	return false

func _process(delta: float) -> void:
	if done:
		return
	if pending_defeat:
		_finish_defeat()
		return
	var esc := Input.is_physical_key_pressed(KEY_ESCAPE) or _any_joy_back_pressed()
	quit_held = quit_held + delta if esc else 0.0
	if quit_held >= QUIT_HOLD:
		_finish(false)
		return
	if in_mid_rest:
		if not get_tree().paused:
			if (InputMap.has_action("interact") and Input.is_action_just_pressed("interact")) or (InputMap.has_action("ui_accept") and Input.is_action_just_pressed("ui_accept")):
				complete_mid_rest()
				return
			mid_rest_remaining -= minf(delta, 0.25)
			if mid_rest_remaining <= 0.0:
				complete_mid_rest()
				return
		_refresh()
		return
	if not is_instance_valid(scene):
		return
	var stage_player: Variant = scene.get("player")
	if stage_player is Node and is_instance_valid(stage_player):
		_bind_stage_player_death(scene)
		if stage_player.get("hp") != null and int(stage_player.get("hp")) <= 0:
			_finish_defeat()
			return
	if clear_wait >= 0.0:
		if not get_tree().paused:
			clear_wait -= minf(delta, 0.25)
		if clear_wait <= 0.0:
			clear_wait = -1.0
			if mid_rest_enabled and stage == MID_REST_AFTER_STAGE and stage + 1 < stages.size():
				_begin_mid_rest()
			else:
				_next()
			return
		_refresh()
		return
	if not fighting:
		# The clock starts when the gatekeeper stands in the arena, not while loading.
		var boss: Variant = scene.get("boss_actor")
		if boss is Node and is_instance_valid(boss):
			fighting = true
			var player_node: Variant = scene.get("player")
			if player_node is Node and is_instance_valid(player_node) and player_node.has_method("reset_camera_after_arrival"):
				player_node.reset_camera_after_arrival()
		_refresh()
		return
	_poll_pantheon_build_inputs()
	if scene.get("demo_complete") == true:
		splits.append(elapsed)
		if stage_clear_delay <= 0.0:
			if mid_rest_enabled and stage == MID_REST_AFTER_STAGE and stage + 1 < stages.size():
				_begin_mid_rest()
			else:
				_next()
			return
		clear_wait = stage_clear_delay
		_refresh()
		return
	if not get_tree().paused:
		elapsed += minf(delta, 0.25)
	_refresh()

func _refresh() -> void:
	if label == null:
		return
	if in_mid_rest:
		label.text = "中场钟龛 · %s" % clock_text(elapsed)
	else:
		label.text = "%d / %d · %s" % [mini(stage + 1, stages.size()), stages.size(), clock_text(elapsed)]
	if quit_hint != null:
		if quit_held > 0.05:
			var pct := clampi(int(round(quit_held / QUIT_HOLD * 100.0)), 1, 100)
			quit_hint.text = "继续按住退出连战… %d%%" % pct
		else:
			quit_hint.text = "长按 Esc / Back 退出连战"
	if is_instance_valid(stage_banner):
		var banner_stage := mini(stage + 1, stages.size()) if in_mid_rest else maxi(0, stage)
		stage_banner.configure_banner(banner_stage, stages.size(), in_mid_rest, active_bindings)

func _persist_earned_badges_to_save(earned_flags: Dictionary) -> void:
	if earned_flags.is_empty() or return_path.is_empty():
		return
	if not FileAccess.file_exists(return_path):
		return
	if not ResourceLoader.exists("res://scripts/world_state.gd", "Script"):
		return
	var ws_script: Variant = load("res://scripts/world_state.gd")
	if ws_script == null:
		return
	var ws: RefCounted = ws_script.new()
	if not bool(ws.read(return_path)):
		return
	var merged_flags: Dictionary = ws.data.get("story_flags", {}).duplicate(true)
	var changed := false
	for k in earned_flags:
		if not (merged_flags.get(k) is bool and bool(merged_flags[k])):
			merged_flags[k] = true
			changed = true
	if changed and bool(ws.capture_global({"story_flags": merged_flags})):
		ws.write(return_path)

func _apply_earned_badges_to_world_node(world_node: Node, earned_flags: Dictionary) -> void:
	if earned_flags.is_empty() or not is_instance_valid(world_node):
		return
	if world_node.get("story_flags") is Dictionary:
		for k in earned_flags:
			world_node.story_flags[k] = true
	if world_node.get("world_state") != null and world_node.world_state.get("data") is Dictionary:
		if world_node.world_state.data.get("story_flags") is Dictionary:
			for k in earned_flags:
				world_node.world_state.data.story_flags[k] = true

func retry_from_defeat() -> Node:
	if not is_instance_valid(scene):
		return null
	var host := get_parent()
	if not is_instance_valid(host):
		return null
	var retry_opts := last_options.duplicate(true)
	retry_opts["bindings"] = active_bindings.duplicate()
	if has_inherited_build and not inherited_build_state.is_empty():
		retry_opts["build_state"] = inherited_build_state.duplicate(true)
	if not inherited_inventory.is_empty():
		retry_opts["inventory_counts"] = inherited_inventory.duplicate(true)
	if not inherited_story_flags.is_empty():
		retry_opts["story_flags"] = inherited_story_flags.duplicate(true)
	retry_opts["mid_rest_enabled"] = mid_rest_enabled
	retry_opts["mid_rest_duration"] = mid_rest_duration
	var next_rush: Node = get_script().new()
	next_rush.stages = stages.duplicate()
	next_rush.make_stage = make_stage
	next_rush.make_world = make_world
	next_rush.stage_clear_delay = stage_clear_delay
	var world_ref := scene
	scene = null
	name = "BossRushRetiring"
	next_rush.begin(world_ref, retry_opts)
	host.remove_child(self)
	queue_free()
	return next_rush

func _finish_defeat() -> void:
	if done:
		return
	pending_defeat = false
	done = true
	fighting = false
	defeated = true
	in_mid_rest = false
	stopped_stage = clampi(stage + 1, 1, maxi(1, stages.size()))
	if get_tree() != null:
		get_tree().paused = false
	var previous := best()
	var result := {
		"cleared": false,
		"defeated": true,
		"stopped_stage": stopped_stage,
		"stage_index": maxi(0, stage),
		"seconds": elapsed,
		"splits": splits.duplicate(),
		"bindings": active_bindings.duplicate(),
		"best": previous,
		"record": false,
	}
	_swap(scene, make_world.call())
	if label != null:
		label.visible = false
	if quit_hint != null:
		quit_hint.visible = false
	if binding_hint != null:
		binding_hint.visible = false
	if is_instance_valid(stage_banner):
		stage_banner.visible = false
	var window := AcceptDialog.new()
	window.name = "Result"
	window.title = "首领连战"
	window.ok_button_text = "退回钟龛"
	window.add_button("重新挑战", true, "retry")
	window.process_mode = Node.PROCESS_MODE_ALWAYS
	var bind_note := ("\n" + _bindings_banner_text()) if not active_bindings.is_empty() else ""
	window.dialog_text = "折戟败北 · 止步第 %d / %d 关 · 用时 %s%s" % [stopped_stage, stages.size(), clock_text(elapsed), bind_note]
	add_child(window)
	DIALOG_FOCUS.install(window)
	var close := func():
		finished.emit(result)
		queue_free()
	window.confirmed.connect(close)
	window.canceled.connect(close)
	window.custom_action.connect(func(action: StringName):
		if String(action) == "retry":
			result["retried"] = true
			finished.emit(result)
			retry_from_defeat())
	window.popup_centered()
	window.get_ok_button().call_deferred("grab_focus")

func _finish(cleared: bool) -> void:
	done = true
	fighting = false
	in_mid_rest = false
	if get_tree() != null:
		get_tree().paused = false
	var previous := best()
	var improved := cleared and (previous <= 0.0 or elapsed < previous)
	var record := improved and store.writable and store.write({"best_seconds": elapsed})
	var unsaved := improved and not record
	var earned_flags: Dictionary = {}
	if cleared and (stages.size() == STAGES.size() or persist_badges_on_clear or not active_bindings.is_empty()):
		earned_flags = earning_pantheon_flags(active_bindings)
		_persist_earned_badges_to_save(earned_flags)
	var returned_world: Node = make_world.call()
	if not earned_flags.is_empty():
		_apply_earned_badges_to_world_node(returned_world, earned_flags)
	var result := {
		"cleared": cleared,
		"defeated": false,
		"seconds": elapsed,
		"splits": splits.duplicate(),
		"best": elapsed if record else previous,
		"record": record,
		"bindings": active_bindings.duplicate(),
		"badges": earned_flags.keys(),
		"mid_rest_visited": mid_rest_visited,
	}
	_swap(scene, returned_world)
	label.visible = false
	if quit_hint != null:
		quit_hint.visible = false
	if binding_hint != null:
		binding_hint.visible = false
	if is_instance_valid(stage_banner):
		stage_banner.visible = false
	var window := AcceptDialog.new()
	window.name = "Result"
	window.title = "首领连战"
	window.process_mode = Node.PROCESS_MODE_ALWAYS
	var base_clear_text := "用时 %s%s" % [clock_text(elapsed), "　新纪录" if record else ("　未能保存纪录。" + store.error if unsaved else ("　最佳 " + clock_text(previous) if previous > 0.0 else ""))]
	if cleared and not active_bindings.is_empty():
		base_clear_text += "\n已铭刻：" + _bindings_banner_text()
	window.dialog_text = base_clear_text if cleared else "已退出连战。"
	add_child(window)
	DIALOG_FOCUS.install(window)
	var close := func():
		finished.emit(result)
		queue_free()
	window.confirmed.connect(close)
	window.canceled.connect(close)
	window.popup_centered()
	window.get_ok_button().call_deferred("grab_focus")
