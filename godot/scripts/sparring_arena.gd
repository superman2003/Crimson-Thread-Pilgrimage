extends Node2D
## A disposable trial copy of the pilgrim and build inside the Hall of Statues.
## Bronze-bell trial sanctum supporting three seal tiers (standard / elevated / flawless),
## chapter-themed elevated ledges & pogo bells, and persistent story_flags seals.
const ORIGIN := Vector2(1000000, 1000000)
const WAVE_PREVIEW_SECONDS := 0.6
const SAFE_SPAWN_DISTANCE := 220.0
const ARRIVAL_GUARD_SECONDS := 0.35
const STATUE_TIERS: Array[String] = ["attuned", "ascended", "radiant"]
const STATUE_BOSS_HP_MULT := 1.35
const STATUE_TIER_LABELS := {
	"attuned": "标准",
	"ascended": "进阶",
	"radiant": "无瑕",
}
const CHAPTER_THEMES: Array[String] = ["moss", "copper", "salt", "fiber", "obsidian", "crown"]
const THEME_PALETTES := {
	"moss": {
		"bg": Color("141b18"),
		"vault": Color("1c2621"),
		"column": Color("2a362e"),
		"column_hi": Color("4d6253"),
		"banner": Color("273a2f"),
		"banner_trim": Color("a6be92"),
		"floor": Color("333a34"),
		"floor_hi": Color("586658"),
		"trim": Color("a6be92"),
		"pogo": Color("d6b265"),
		"accent": Color("77a885"),
	},
	"copper": {
		"bg": Color("141a20"),
		"vault": Color("1d262f"),
		"column": Color("2c343d"),
		"column_hi": Color("5c6b78"),
		"banner": Color("3a2924"),
		"banner_trim": Color("c99268"),
		"floor": Color("3c332e"),
		"floor_hi": Color("6e5648"),
		"trim": Color("c99268"),
		"pogo": Color("df9b58"),
		"accent": Color("6ea4ba"),
	},
	"salt": {
		"bg": Color("181b22"),
		"vault": Color("232732"),
		"column": Color("3c414d"),
		"column_hi": Color("7c8394"),
		"banner": Color("323642"),
		"banner_trim": Color("d8dce6"),
		"floor": Color("434752"),
		"floor_hi": Color("7a8090"),
		"trim": Color("d8dce6"),
		"pogo": Color("e2d8be"),
		"accent": Color("d4b46f"),
	},
	"fiber": {
		"bg": Color("151c17"),
		"vault": Color("1f2920"),
		"column": Color("33392c"),
		"column_hi": Color("636e51"),
		"banner": Color("2d3826"),
		"banner_trim": Color("9ebd7b"),
		"floor": Color("3c342b"),
		"floor_hi": Color("6a5948"),
		"trim": Color("9ebd7b"),
		"pogo": Color("d27d92"),
		"accent": Color("c9b363"),
	},
	"obsidian": {
		"bg": Color("131118"),
		"vault": Color("1d1824"),
		"column": Color("2b2333"),
		"column_hi": Color("5b4963"),
		"banner": Color("3d1d24"),
		"banner_trim": Color("b86b58"),
		"floor": Color("2d2833"),
		"floor_hi": Color("564d5e"),
		"trim": Color("b86b58"),
		"pogo": Color("e37c4d"),
		"accent": Color("d66052"),
	},
	"crown": {
		"bg": Color("151520"),
		"vault": Color("201d2e"),
		"column": Color("342e42"),
		"column_hi": Color("6f6282"),
		"banner": Color("3d1b2c"),
		"banner_trim": Color("dec585"),
		"floor": Color("3a3545"),
		"floor_hi": Color("6e6780"),
		"trim": Color("dec585"),
		"pogo": Color("f0d88b"),
		"accent": Color("cc485a"),
	},
}
const TIER_HERALDRY := {
	"attuned": {
		"rank": 1,
		"style": "bronze",
		"metal_dark": Color("4e3924"),
		"metal_mid": Color("966f42"),
		"metal_hi": Color("cfa768"),
		"crest_ring": Color("b88952"),
		"flame_outer": Color("c66a34"),
		"flame_core": Color("f0c979"),
		"silk": Color("8e3240"),
		"silk_hi": Color("b84c5c"),
	},
	"ascended": {
		"rank": 2,
		"style": "silvered_salt",
		"metal_dark": Color("475061"),
		"metal_mid": Color("93a0b5"),
		"metal_hi": Color("e0e7f2"),
		"crest_ring": Color("cfd8e6"),
		"flame_outer": Color("84b2cc"),
		"flame_core": Color("edf7ff"),
		"silk": Color("a83448"),
		"silk_hi": Color("d45a6e"),
	},
	"radiant": {
		"rank": 3,
		"style": "gilded_crimson",
		"metal_dark": Color("694a1c"),
		"metal_mid": Color("d6a447"),
		"metal_hi": Color("f7e096"),
		"crest_ring": Color("f2cf74"),
		"flame_outer": Color("d63b4b"),
		"flame_core": Color("fff1ba"),
		"silk": Color("c8283e"),
		"silk_hi": Color("f05b6d"),
	},
}
const UI_LANGUAGE := preload("res://scripts/ui_language.gd")
const RITUAL_ART_PATH := "res://scripts/ui_pantheon_ritual_art.gd"
static var _ritual_art_present := -1

static func _ritual_art() -> Variant:
	if _ritual_art_present == -1:
		_ritual_art_present = 1 if ResourceLoader.exists(RITUAL_ART_PATH) else 0
	if _ritual_art_present == 0:
		return null
	return load(RITUAL_ART_PATH)

class SparringTerrain extends Node:
	var floor_y := 0.0
	func _init(surface_y: float = 0.0) -> void:
		floor_y = surface_y
	func floor_height(_x: float, _reference_y: float = 0.0, _tolerance: float = 180.0) -> float:
		return floor_y

class SparringPogoNode extends Node2D:
	var ring_color := Color("d6b265")
	var reduced_flash := false
	var _ring_timer := 0.0
	var strike_count := 0
	var _draw_count := 0

	func _ready() -> void:
		add_to_group("pogo_bell")
		z_index = 4
		queue_redraw()

	func get_pogo_surface_rect() -> Rect2:
		return Rect2(global_position - Vector2(26.0, 26.0), Vector2(52.0, 52.0))

	func on_pogo_struck(_player: Node, _contact: Vector2) -> void:
		strike_count += 1
		_ring_timer = 0.32
		queue_redraw()

	func _process(delta: float) -> void:
		if _ring_timer <= 0.0:
			return
		_ring_timer = maxf(0.0, _ring_timer - delta)
		queue_redraw()

	func _draw() -> void:
		_draw_count += 1
		var pulse := _ring_timer / 0.32 if _ring_timer > 0.0 else 0.0
		var bronze_dark := ring_color.darkened(0.45)
		var bronze_hi := ring_color.lightened(0.28)
		var silk := Color("b83c48")
		# Forged suspension bracket & crimson tie cord
		draw_rect(Rect2(-9.0, -48.0, 18.0, 5.0), Color("3c3633"))
		draw_line(Vector2(-9.0, -48.0), Vector2(9.0, -48.0), bronze_hi, 1.5)
		draw_line(Vector2(0.0, -43.0), Vector2(0.0, -16.0), silk, 2.2)
		draw_circle(Vector2(0.0, -16.0), 3.0, bronze_hi)
		if pulse > 0.01:
			var flash_alpha := (0.28 if reduced_flash else 0.58) * pulse
			draw_arc(Vector2.ZERO, 20.0 + (1.0 - pulse) * 12.0, 0.0, TAU, 24, Color(ring_color.r, ring_color.g, ring_color.b, flash_alpha), 2.2)
			if not reduced_flash:
				draw_arc(Vector2.ZERO, 14.0 + (1.0 - pulse) * 6.0, 0.0, TAU, 20, Color(1.0, 0.94, 0.78, 0.42 * pulse), 1.6)
		var halo_alpha := 0.24 if reduced_flash else 0.40
		draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 20, Color(ring_color.r, ring_color.g, ring_color.b, halo_alpha), 1.6)
		# Multi-faceted cast bronze pogo bell
		var bell := PackedVector2Array([
			Vector2(-5.5, -14.0), Vector2(5.5, -14.0),
			Vector2(12.5, 2.0), Vector2(9.0, 12.0),
			Vector2(-9.0, 12.0), Vector2(-12.5, 2.0)
		])
		draw_colored_polygon(bell, ring_color)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-4.5, -13.0), Vector2(-0.5, -13.0),
			Vector2(-4.0, 11.0), Vector2(-9.5, 2.0)
		]), bronze_hi)
		draw_colored_polygon(PackedVector2Array([
			Vector2(2.0, -13.0), Vector2(5.0, -13.0),
			Vector2(11.0, 2.0), Vector2(7.5, 11.0)
		]), bronze_dark)
		draw_line(Vector2(-10.5, 2.0), Vector2(10.5, 2.0), bronze_dark, 1.8)
		draw_polyline(bell, bronze_dark, 1.5)
		draw_line(Vector2(0.0, 12.0), Vector2(0.0, 18.0), Color("3c3633"), 1.8)
		draw_circle(Vector2(0.0, 15.0), 3.2, Color("f5e9c9"))
		draw_line(Vector2(0.0, 18.0), Vector2(0.0, 24.0), silk, 1.8)

var chapter_terrain: Node
var level: Node
var bout: Dictionary
var source: Dictionary
var statue_tier := "attuned"
var arena_theme := "moss"
var elevated_platforms: Array[StaticBody2D] = []
var elevated_platform_rects: Array[Rect2] = []
var pogo_nodes: Array[Node2D] = []
var player: CharacterBody2D
var build: RefCounted
var wave := 0
var pending_wave_timer := 0.0
var pending_wave_positions: Array[float] = []
var boss_display_name := ""
var alive: Array[Area2D] = []
var actors: Array[Area2D] = []
var paused_groups: Dictionary = {}
var layers: Array = []
var old_mode: int
var old_visible: bool
var label: Label
var leave_button: Button
var toast_panel: PanelContainer
var toast_label: Label
var toast_text := ""
var toast_timer := 0.0
var finished := false
var closing := false
var elapsed := 0.0
var hits := 0
var last_hp := 0
var record: Dictionary = {}
var on_return: Callable
var _draw_count := 0
var _last_draw_theme := "moss"
var _last_draw_tier := "attuned"
var _last_draw_tier_style := "bronze"
var _last_draw_primitives := 0
var _last_draw_sigil_count := 0
var _last_draw_reduced_flash := false
var _last_draw_used_hand_drawn := false

static func normalize_tier(raw: Variant, is_boss_bout: bool = true) -> String:
	if not is_boss_bout:
		return "attuned"
	var clean := String(raw).strip_edges().to_lower()
	return clean if STATUE_TIERS.has(clean) else "attuned"

static func resolve_chapter_theme(bout_plan: Dictionary) -> String:
	var explicit := String(bout_plan.get("arena_theme", "")).strip_edges().to_lower()
	if THEME_PALETTES.has(explicit):
		return explicit
	var region := String(bout_plan.get("region", "")).strip_edges().to_lower()
	if region.contains("rain") or region.contains("foundry") or region.contains("ch02"):
		return "copper"
	if region.contains("salt") or region.contains("archive") or region.contains("ch03"):
		return "salt"
	if region.contains("greenhouse") or region.contains("string") or region.contains("ch04"):
		return "fiber"
	if region.contains("obsidian") or region.contains("pilgrim") or region.contains("ch05"):
		return "obsidian"
	if region.contains("crown") or region.contains("ch06"):
		return "crown"
	return "moss"

static func tier_heraldry(tier: String) -> Dictionary:
	var normalized := normalize_tier(tier, true)
	return TIER_HERALDRY.get(normalized, TIER_HERALDRY["attuned"])

static func statue_seal_flag(bout_id: String, tier: String) -> String:
	return "statue_seal_%s_%s" % [bout_id, normalize_tier(tier, true)]

static func statue_seals_summary(flags: Dictionary, bout_id: String) -> String:
	var chunks: Array[String] = []
	for tier_id in STATUE_TIERS:
		var key := statue_seal_flag(bout_id, tier_id)
		var earned := flags.get(key) is bool and bool(flags[key])
		chunks.append("%s %s" % ["●" if earned else "○", String(STATUE_TIER_LABELS[tier_id])])
	return " · ".join(chunks)

static func commit_statue_seal(target_level: Node, result_record: Dictionary) -> bool:
	if not bool(result_record.get("boss", false)) or not bool(result_record.get("complete", false)):
		return false
	var bout_id := String(result_record.get("bout", ""))
	if bout_id.is_empty() or not is_instance_valid(target_level):
		return false
	if not (target_level.get("story_flags") is Dictionary):
		return false
	var tier := normalize_tier(result_record.get("tier", "attuned"), true)
	var seal_key := statue_seal_flag(bout_id, tier)
	if target_level.story_flags.get(seal_key) is bool and bool(target_level.story_flags[seal_key]):
		return true
	var next_flags: Dictionary = target_level.story_flags.duplicate(true)
	next_flags[seal_key] = true
	if target_level.get("world_mode") == true and target_level.has_method("_persist_world_change"):
		var persisted: Dictionary = target_level._persist_world_change({"story_flags": next_flags})
		if bool(persisted.get("ok", false)):
			if target_level.get("world_state") != null and persisted.has("candidate"):
				target_level.world_state.data = persisted.candidate
			target_level.story_flags = next_flags
			return true
		return false
	target_level.story_flags[seal_key] = true
	if target_level.has_method("_save_world"):
		target_level._save_world()
	return true

func begin(real_level: Node, plan: Dictionary, callback: Callable) -> void:
	level = real_level
	bout = plan.duplicate(true)
	source = preload("res://scripts/sparring_policy.gd").sources(bout)
	on_return = callback
	statue_tier = normalize_tier(bout.get("statue_tier", "attuned"), bool(bout.get("boss", false)))
	arena_theme = resolve_chapter_theme(bout)
	old_mode = level.process_mode
	old_visible = level.visible
	for group in ["enemy", "player"]:
		paused_groups[group] = []
		for node in get_tree().get_nodes_in_group(group):
			paused_groups[group].append(weakref(node))
			node.remove_from_group(group)
	for layer in level.find_children("*", "CanvasLayer", true, false):
		layers.append({"node": weakref(layer), "visible": layer.visible})
		layer.hide()
	level.process_mode = Node.PROCESS_MODE_DISABLED
	level.hide()
	chapter_terrain = SparringTerrain.new(ORIGIN.y)
	add_child(chapter_terrain)
	_floor(Vector2(0, 20), Vector2(1200, 40))
	_floor(Vector2(-610, -220), Vector2(20, 520))
	_floor(Vector2(610, -220), Vector2(20, 520))
	_build_statue_arena_features()
	player = load("res://scenes/Player.tscn").instantiate()
	player.position = ORIGIN + Vector2(-250, 0)
	add_child(player)
	build = preload("res://scripts/build_system.gd").new()
	build.restore(level.build_system.serialize())
	player.build_system = build
	player.apply_build_stats(build.profile())
	player.selected_skill = build.selected_skill()
	for property in ["dash_unlocked", "wall_grip_unlocked", "double_jump_unlocked", "thread_grapple_unlocked", "bell_guard_unlocked", "thorn_downstrike_unlocked", "lantern_phase_unlocked", "crown_resonance_unlocked", "difficulty_damage_bonus", "difficulty_mercy", "footstep_material"]:
		player.set(property, level.player.get(property))
	if level.player.has_meta("accessibility"):
		var accessibility: Variant = level.player.get_meta("accessibility", {})
		if accessibility is Dictionary:
			player.set_meta("accessibility", accessibility.duplicate(true))
	_sync_pogo_accessibility()
	_apply_statue_tier_to_player()
	player.hp = player.max_hp
	player.energy = player.max_energy
	player.set_spawn(player.position)
	last_hp = int(player.hp)
	player.hp_changed.connect(_on_player_hp_changed)
	player.player_respawned.connect(func(): finish(false, "练习角色倒下"))
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	var feel := get_node_or_null("/root/FeelKit")
	if feel != null and feel.has_method("register_camera"):
		feel.register_camera(camera)
	var canvas := CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.theme = level.ui_shell.theme
	panel.position = Vector2(18, 18)
	canvas.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	label = Label.new()
	label.custom_minimum_size = Vector2(680, 96)
	column.add_child(label)
	leave_button = Button.new()
	leave_button.text = "结束并返回原旅途（Esc）"
	leave_button.focus_mode = Control.FOCUS_NONE
	leave_button.pressed.connect(close)
	column.add_child(leave_button)
	toast_panel = PanelContainer.new()
	toast_panel.theme = level.ui_shell.theme
	toast_panel.position = Vector2(360, 152)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	canvas.add_child(toast_panel)
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.custom_minimum_size = Vector2(320, 28)
	toast_panel.add_child(toast_label)
	boss_display_name = ""
	_next_wave()
	_refresh_hud()
	queue_redraw()

func _build_statue_arena_features() -> void:
	elevated_platforms.clear()
	elevated_platform_rects.clear()
	pogo_nodes.clear()
	if not bool(bout.get("boss", false)) or statue_tier == "attuned":
		return
	var layout: Variant = bout.get("ascended_arena", {})
	if not (layout is Dictionary):
		return
	var palette: Dictionary = THEME_PALETTES.get(arena_theme, THEME_PALETTES["moss"])
	for raw_plat in layout.get("platforms", []):
		if raw_plat is Array and raw_plat.size() >= 4:
			var center_offset := Vector2(float(raw_plat[0]), float(raw_plat[1]))
			var extent := Vector2(float(raw_plat[2]), float(raw_plat[3]))
			var body := _elevated_platform(center_offset, extent)
			elevated_platforms.append(body)
			elevated_platform_rects.append(Rect2(ORIGIN + center_offset - extent * 0.5, extent))
	for raw_pogo in layout.get("pogo_nodes", []):
		if raw_pogo is Array and raw_pogo.size() >= 2:
			var pogo := SparringPogoNode.new()
			pogo.ring_color = palette["pogo"]
			pogo.position = ORIGIN + Vector2(float(raw_pogo[0]), float(raw_pogo[1]))
			add_child(pogo)
			pogo_nodes.append(pogo)

func _apply_statue_tier_to_player() -> void:
	if not is_instance_valid(player) or not bool(bout.get("boss", false)):
		return
	if statue_tier == "ascended":
		player.difficulty_damage_bonus = 0
		player.build_profile["damage_taken_mult"] = maxf(2.0, float(player.build_profile.get("damage_taken_mult", 1.0)) * 2.0)
	elif statue_tier == "radiant":
		player.difficulty_damage_bonus = 0
		player.build_profile["damage_taken_mult"] = 999.0

func _toast(message: String) -> void:
	if message.is_empty():
		return
	toast_text = message
	toast_timer = 2.6
	if is_instance_valid(toast_label):
		toast_label.text = UI_LANGUAGE.text(message)
	if is_instance_valid(toast_panel):
		toast_panel.visible = true

func _is_reduced_flash() -> bool:
	if is_instance_valid(player) and player.has_meta("accessibility"):
		var acc: Variant = player.get_meta("accessibility", {})
		if acc is Dictionary:
			return not bool(acc.get("flash_enabled", true))
	return false

func _sync_pogo_accessibility() -> void:
	var reduced := _is_reduced_flash()
	for node in pogo_nodes:
		if is_instance_valid(node) and node is SparringPogoNode:
			(node as SparringPogoNode).reduced_flash = reduced
			(node as SparringPogoNode).queue_redraw()

func _ellipse_polyline(center: Vector2, rx: float, ry: float, segments: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(segments + 1)
	for i in range(segments + 1):
		var angle := TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(angle) * rx, sin(angle) * ry)
	return pts

func _draw_sanctum_backdrop(palette: Dictionary, heraldry: Dictionary, use_themed: bool, reduced_flash: bool) -> int:
	var prims := 0
	var bg_col: Color = palette["bg"] if use_themed else Color("14171f")
	var vault_col: Color = palette["vault"] if use_themed else Color("1c202a")
	var trim_col: Color = palette["trim"] if use_themed else heraldry["metal_mid"]
	var stone_dark := Color("0f1116")
	# Outer sanctuary chamber & recessed gothic arcade wall (local to ORIGIN via draw_set_transform)
	draw_rect(Rect2(Vector2(-720.0, -560.0), Vector2(1440.0, 1240.0)), bg_col)
	prims += 1
	# Recessed arched bays spanning the trial sanctum
	for bay_x: float in [-480.0, -300.0, -120.0, 120.0, 300.0, 480.0]:
		var arch := PackedVector2Array([
			Vector2(bay_x - 56.0, 0.0),
			Vector2(bay_x - 56.0, -310.0),
			Vector2(bay_x - 32.0, -356.0),
			Vector2(bay_x, -374.0),
			Vector2(bay_x + 32.0, -356.0),
			Vector2(bay_x + 56.0, -310.0),
			Vector2(bay_x + 56.0, 0.0),
		])
		draw_colored_polygon(arch, vault_col)
		draw_polyline(arch, Color(trim_col.r, trim_col.g, trim_col.b, 0.16), 1.6)
		prims += 2
	# Central zenith sanctuary apse shaft
	var apse_alpha := 0.08 if reduced_flash else (0.18 if int(heraldry["rank"]) == 3 else 0.12)
	var crest_ring: Color = heraldry["crest_ring"]
	draw_colored_polygon(PackedVector2Array([
		Vector2(-92.0, 0.0),
		Vector2(-68.0, -384.0),
		Vector2(68.0, -384.0),
		Vector2(92.0, 0.0),
	]), Color(crest_ring.r, crest_ring.g, crest_ring.b, apse_alpha))
	prims += 1
	# Upper carved gallery frieze & molding beam
	draw_rect(Rect2(Vector2(-620.0, -404.0), Vector2(1240.0, 30.0)), stone_dark.lerp(vault_col, 0.45))
	draw_line(Vector2(-620.0, -404.0), Vector2(620.0, -404.0), heraldry["metal_mid"], 2.4)
	draw_line(Vector2(-620.0, -374.0), Vector2(620.0, -374.0), Color(trim_col.r, trim_col.g, trim_col.b, 0.55), 2.0)
	prims += 3
	return prims

func _draw_chapter_emblem(center: Vector2, theme_key: String, emblem_col: Color, accent_col: Color) -> int:
	var prims := 0
	match theme_key:
		"copper":
			# Rain Foundry Canal: sunken anvil & twin raindrop chevrons
			draw_rect(Rect2(center + Vector2(-13.0, -10.0), Vector2(26.0, 7.0)), emblem_col)
			draw_line(center + Vector2(0.0, -3.0), center + Vector2(0.0, 14.0), emblem_col, 3.2)
			draw_line(center + Vector2(-11.0, 13.0), center + Vector2(11.0, 13.0), accent_col, 2.2)
			draw_polyline(PackedVector2Array([
				center + Vector2(-9.0, -17.0), center + Vector2(0.0, -23.0), center + Vector2(9.0, -17.0)
			]), accent_col, 1.8)
			prims += 4
		"salt":
			# Saltwhite Archive: faceted crystalline ledger diamond & vertical spine
			draw_polyline(PackedVector2Array([
				center + Vector2(0.0, -18.0), center + Vector2(14.0, 0.0),
				center + Vector2(0.0, 18.0), center + Vector2(-14.0, 0.0),
				center + Vector2(0.0, -18.0)
			]), emblem_col, 2.4)
			draw_line(center + Vector2(0.0, -13.0), center + Vector2(0.0, 13.0), accent_col, 2.0)
			draw_line(center + Vector2(-8.0, 0.0), center + Vector2(8.0, 0.0), accent_col, 1.6)
			prims += 3
		"fiber":
			# Broken String Greenhouse: severed conservatory harp strings & vine arc
			for sx: float in [-8.0, 0.0, 8.0]:
				if is_zero_approx(sx):
					draw_line(center + Vector2(sx, -15.0), center + Vector2(sx, -3.0), emblem_col, 2.0)
					draw_line(center + Vector2(sx, 4.0), center + Vector2(sx, 15.0), emblem_col, 2.0)
					prims += 2
				else:
					draw_line(center + Vector2(sx, -15.0), center + Vector2(sx, 15.0), emblem_col, 1.8)
					prims += 1
			draw_arc(center, 15.0, PI * 0.15, PI * 0.85, 14, accent_col, 2.2)
			prims += 1
		"obsidian":
			# Obsidian Pilgrim Road: cleft basalt pennant & volcanic ember diamond
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-11.0, -16.0), center + Vector2(11.0, -16.0),
				center + Vector2(11.0, 13.0), center + Vector2(0.0, 5.0),
				center + Vector2(-11.0, 13.0)
			]), emblem_col)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0.0, -9.0), center + Vector2(6.0, -2.0),
				center + Vector2(0.0, 5.0), center + Vector2(-6.0, -2.0)
			]), accent_col)
			prims += 2
		"crown":
			# Silent Crown Core: three-pronged silent crown & crimson silk loop
			draw_polyline(PackedVector2Array([
				center + Vector2(-13.0, 10.0), center + Vector2(-15.0, -6.0),
				center + Vector2(-5.0, 2.0), center + Vector2(0.0, -15.0),
				center + Vector2(5.0, 2.0), center + Vector2(15.0, -6.0),
				center + Vector2(13.0, 10.0), center + Vector2(-13.0, 10.0)
			]), emblem_col, 2.4)
			draw_arc(center + Vector2(0.0, 16.0), 5.0, 0.0, TAU, 12, accent_col, 1.8)
			prims += 2
		_:
			# Moss Bell Court: twin hanging sanctuary chime bells & ivy arc
			for bx: float in [-8.0, 8.0]:
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(bx - 4.0, -9.0), center + Vector2(bx + 4.0, -9.0),
					center + Vector2(bx + 7.0, 6.0), center + Vector2(bx - 7.0, 6.0)
				]), emblem_col)
				draw_circle(center + Vector2(bx, 9.0), 2.2, accent_col)
				prims += 2
			draw_line(center + Vector2(-13.0, -12.0), center + Vector2(13.0, -12.0), accent_col, 2.0)
			prims += 1
	return prims

func _draw_chapter_columns_and_banners(palette: Dictionary, heraldry: Dictionary, theme_key: String, use_themed: bool, reduced_flash: bool = false) -> int:
	var prims := 0
	var col_body: Color = palette["column"] if use_themed else Color("252832")
	var col_hi: Color = palette["column_hi"] if use_themed else Color("4a5163")
	var trim_col: Color = palette["trim"] if use_themed else heraldry["metal_mid"]
	var accent_col: Color = palette["accent"] if use_themed else heraldry["metal_hi"]
	# 4 fluted chapter architectural backdrop columns
	for cx: float in [-420.0, -180.0, 180.0, 420.0]:
		var base := Vector2(cx, 0.0)
		draw_rect(Rect2(base + Vector2(-18.0, -374.0), Vector2(36.0, 374.0)), col_body)
		draw_rect(Rect2(base + Vector2(-24.0, -374.0), Vector2(48.0, 18.0)), col_hi)
		draw_rect(Rect2(base + Vector2(-23.0, -20.0), Vector2(46.0, 20.0)), col_hi)
		draw_line(base + Vector2(-9.0, -354.0), base + Vector2(-9.0, -22.0), Color(col_hi.r, col_hi.g, col_hi.b, 0.55), 1.6)
		draw_line(base + Vector2(9.0, -354.0), base + Vector2(9.0, -22.0), Color(0.05, 0.06, 0.08, 0.45), 1.6)
		prims += 5
		# Chapter-specific architectural detailing on each column shaft
		match theme_key:
			"copper":
				for ry: float in [-290.0, -195.0, -100.0]:
					draw_rect(Rect2(base + Vector2(-20.0, ry), Vector2(40.0, 8.0)), heraldry["metal_dark"])
					draw_line(base + Vector2(-19.0, ry + 1.0), base + Vector2(19.0, ry + 1.0), trim_col, 1.5)
					prims += 2
			"salt":
				draw_polyline(PackedVector2Array([
					base + Vector2(0.0, -330.0), base + Vector2(12.0, -260.0),
					base + Vector2(0.0, -190.0), base + Vector2(-12.0, -260.0),
					base + Vector2(0.0, -330.0)
				]), Color(trim_col.r, trim_col.g, trim_col.b, 0.52), 1.6)
				prims += 1
			"fiber":
				for sx: float in [-12.0, -4.0, 4.0, 12.0]:
					draw_line(base + Vector2(sx, -350.0), base + Vector2(sx, -64.0), Color(accent_col.r, accent_col.g, accent_col.b, 0.30), 1.2)
					prims += 1
			"obsidian":
				for ny: float in [-310.0, -230.0, -150.0]:
					draw_colored_polygon(PackedVector2Array([
						base + Vector2(-18.0, ny), base + Vector2(-26.0, ny + 8.0), base + Vector2(-18.0, ny + 16.0)
					]), col_hi)
					draw_colored_polygon(PackedVector2Array([
						base + Vector2(18.0, ny), base + Vector2(26.0, ny + 8.0), base + Vector2(18.0, ny + 16.0)
					]), col_hi)
					prims += 2
			"crown":
				draw_arc(base + Vector2(0.0, -280.0), 13.0, 0.0, TAU, 16, Color(trim_col.r, trim_col.g, trim_col.b, 0.45), 1.6)
				draw_line(base + Vector2(0.0, -266.0), base + Vector2(0.0, -90.0), Color(heraldry["silk_hi"].r, heraldry["silk_hi"].g, heraldry["silk_hi"].b, 0.38), 2.0)
				prims += 2
			_:
				# Moss Bell Court: hanging moss-ivy ribbons along capital
				for ivx: float in [-12.0, 0.0, 11.0]:
					draw_line(base + Vector2(ivx, -356.0), base + Vector2(ivx - 3.0, -310.0 + absf(ivx) * 1.6), Color(accent_col.r, accent_col.g, accent_col.b, 0.50), 2.0)
					prims += 1
	# Twin homeland heraldic tapestry banners hanging between columns
	var banner_bg: Color = palette["banner"] if use_themed else Color("2b1b24")
	var banner_trim: Color = palette["banner_trim"] if use_themed else heraldry["metal_hi"]
	for bx: float in [-300.0, 300.0]:
		var top := Vector2(bx, -356.0)
		draw_line(top + Vector2(-34.0, 0.0), top + Vector2(34.0, 0.0), heraldry["metal_hi"], 3.2)
		draw_circle(top + Vector2(-34.0, 0.0), 3.4, heraldry["metal_mid"])
		draw_circle(top + Vector2(34.0, 0.0), 3.4, heraldry["metal_mid"])
		var cloth := PackedVector2Array([
			top + Vector2(-28.0, 3.0), top + Vector2(28.0, 3.0),
			top + Vector2(28.0, 134.0), top + Vector2(0.0, 162.0),
			top + Vector2(-28.0, 134.0)
		])
		draw_colored_polygon(cloth, banner_bg)
		draw_polyline(cloth, banner_trim, 1.8)
		draw_line(top + Vector2(-22.0, 10.0), top + Vector2(22.0, 10.0), heraldry["silk_hi"], 2.0)
		prims += 6
		prims += _draw_chapter_emblem(top + Vector2(0.0, 74.0), theme_key, banner_trim, accent_col)
	# Twin hand-drawn C-024 sculpted arena pillars with cantilevered crimson banners & bronze war drums
	var art: Variant = _ritual_art()
	var arch_sheet: Texture2D = art.sanctuary_arena_arch_sheet() as Texture2D if art != null else null
	if arch_sheet != null and art != null:
		var arena_src: Rect2 = art.SANCTUARY_ARENA_RECTS["arena"]
		var rank: int = int(heraldry["rank"])
		var lum := 0.86 if reduced_flash else (0.98 if rank >= 3 else (0.93 if rank == 2 else 0.88))
		var arch_tint := Color(lum, lum, lum, 0.90).lerp(Color(trim_col.r, trim_col.g, trim_col.b, 0.90), 0.14 if use_themed else 0.06)
		var left_box := Rect2(-590.0, -372.0, 296.0, 372.0)
		var right_box := Rect2(294.0, -372.0, 296.0, 372.0)
		if bool(art.draw_slice_fit(self, arch_sheet, arena_src, left_box, arch_tint, 0.0, 1.0, false)):
			prims += 1
			_last_draw_used_hand_drawn = true
		if bool(art.draw_slice_fit(self, arch_sheet, arena_src, right_box, arch_tint, 1.0, 1.0, true)):
			prims += 1
			_last_draw_used_hand_drawn = true
	return prims

func _draw_rear_balustrade(palette: Dictionary, heraldry: Dictionary, use_themed: bool) -> int:
	var prims := 0
	var rail_stone: Color = palette["floor"] if use_themed else Color("2b2d36")
	var rail_hi: Color = palette["floor_hi"] if use_themed else Color("565a6b")
	var bronze: Color = heraldry["metal_mid"]
	draw_rect(Rect2(Vector2(-596.0, -14.0), Vector2(1192.0, 14.0)), rail_stone.darkened(0.32))
	draw_rect(Rect2(Vector2(-596.0, -56.0), Vector2(1192.0, 8.0)), rail_stone)
	draw_line(Vector2(-596.0, -56.0), Vector2(596.0, -56.0), Color(bronze.r, bronze.g, bronze.b, 0.72), 2.0)
	prims += 3
	for bx in range(-560, 580, 48):
		var px := float(bx)
		draw_rect(Rect2(px - 4.0, -48.0, 8.0, 34.0), rail_stone.lerp(rail_hi, 0.25))
		draw_line(Vector2(px - 2.0, -46.0), Vector2(px - 2.0, -16.0), Color(rail_hi.r, rail_hi.g, rail_hi.b, 0.45), 1.2)
		prims += 2
	return prims

func _draw_compass_bell_rosette(center: Vector2, radius: float, heraldry: Dictionary, reduced_flash: bool, include_sunburst: bool = false) -> int:
	var prims := 0
	var rank: int = int(heraldry["rank"])
	var metal_dark: Color = heraldry["metal_dark"]
	var metal_mid: Color = heraldry["metal_mid"]
	var metal_hi: Color = heraldry["metal_hi"]
	var silk: Color = heraldry["silk"]
	var ring_col: Color = heraldry["crest_ring"]
	draw_circle(center, radius, Color("15141b"))
	draw_arc(center, radius, 0.0, TAU, 28, metal_mid, 2.4)
	prims += 2
	if rank >= 2:
		draw_arc(center, radius * 0.80, 0.0, TAU, 24, metal_hi, 1.8)
		prims += 1
	if rank >= 3:
		var outer_alpha := 0.34 if reduced_flash else 0.70
		draw_arc(center, radius + 6.0, 0.0, TAU, 28, Color(ring_col.r, ring_col.g, ring_col.b, outer_alpha), 2.0)
		prims += 1
	# 8 compass needle spikes (4 cardinal + 4 intercardinal)
	for i in range(8):
		var ang := float(i) * PI * 0.25
		var is_cardinal := (i % 2) == 0
		var inner_r := radius * 0.36
		var outer_r := radius * (0.98 if is_cardinal else 0.74)
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(center + dir * inner_r, center + dir * outer_r, metal_hi if is_cardinal else metal_dark, 2.2 if is_cardinal else 1.5)
		prims += 1
	if include_sunburst and rank >= 3 and not reduced_flash:
		for i in range(12):
			var ang := float(i) * (TAU / 12.0)
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(center + dir * (radius + 8.0), center + dir * (radius + 17.0), Color(metal_hi.r, metal_hi.g, metal_hi.b, 0.55), 1.6)
			prims += 1
	# Central embossed crimson sanctuary bell silhouette
	var bell_s := radius * 0.34
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-bell_s * 0.45, -bell_s * 0.85),
		center + Vector2(bell_s * 0.45, -bell_s * 0.85),
		center + Vector2(bell_s * 0.92, bell_s * 0.70),
		center + Vector2(-bell_s * 0.92, bell_s * 0.70),
	]), silk)
	draw_circle(center + Vector2(0.0, bell_s * 0.85), maxf(2.0, bell_s * 0.24), metal_hi)
	prims += 2
	return prims

func _draw_colosseum_floor_and_rosette(palette: Dictionary, heraldry: Dictionary, use_themed: bool, reduced_flash: bool) -> int:
	var prims := 0
	var floor_col: Color = palette["floor"] if use_themed else Color("342d33")
	var floor_hi: Color = palette["floor_hi"] if use_themed else Color("6b5957")
	var seam_col: Color = palette["trim"] if use_themed else heraldry["metal_mid"]
	var bronze_hi: Color = heraldry["metal_hi"]
	draw_rect(Rect2(Vector2(-640.0, 26.0), Vector2(1280.0, 220.0)), Color("111016"))
	draw_rect(Rect2(Vector2(-600.0, 0.0), Vector2(1200.0, 26.0)), floor_col)
	draw_rect(Rect2(Vector2(-600.0, 26.0), Vector2(1200.0, 16.0)), floor_col.darkened(0.35))
	draw_rect(Rect2(Vector2(-600.0, 0.0), Vector2(1200.0, 4.0)), bronze_hi.lerp(seam_col, 0.45))
	draw_line(Vector2(-600.0, 26.0), Vector2(600.0, 26.0), floor_hi, 2.0)
	draw_line(Vector2(-600.0, 42.0), Vector2(600.0, 42.0), heraldry["metal_dark"], 2.0)
	prims += 6
	var idx := 0
	for x in range(-560, 600, 80):
		var px := float(x)
		draw_line(Vector2(px, 4.0), Vector2(px, 26.0), seam_col, 2.0)
		draw_line(Vector2(px + 40.0, 26.0), Vector2(px + 40.0, 42.0), Color(seam_col.r, seam_col.g, seam_col.b, 0.45), 1.6)
		prims += 2
		if abs(x) >= 80 and (idx % 2 == 0):
			var d_c := Vector2(px + 40.0, 15.0)
			draw_colored_polygon(PackedVector2Array([
				d_c + Vector2(0.0, -5.0), d_c + Vector2(7.0, 0.0),
				d_c + Vector2(0.0, 5.0), d_c + Vector2(-7.0, 0.0),
			]), Color(bronze_hi.r, bronze_hi.g, bronze_hi.b, 0.65))
			prims += 1
		idx += 1
	var floor_center := Vector2(0.0, 15.0)
	draw_polyline(_ellipse_polyline(floor_center, 66.0, 10.5, 24), bronze_hi, 2.0)
	draw_polyline(_ellipse_polyline(floor_center, 44.0, 7.0, 20), heraldry["silk_hi"], 1.8)
	draw_line(floor_center + Vector2(-74.0, 0.0), floor_center + Vector2(74.0, 0.0), heraldry["metal_mid"], 1.8)
	draw_colored_polygon(PackedVector2Array([
		floor_center + Vector2(0.0, -6.5), floor_center + Vector2(10.0, 0.0),
		floor_center + Vector2(0.0, 6.5), floor_center + Vector2(-10.0, 0.0)
	]), heraldry["silk_hi"])
	prims += 4
	prims += _draw_compass_bell_rosette(Vector2(0.0, -328.0), 34.0, heraldry, reduced_flash, true)
	return prims

func _draw_tier_brazier(anchor: Vector2, heraldry: Dictionary, reduced_flash: bool, scale_factor: float = 1.0) -> int:
	var prims := 0
	var rank: int = int(heraldry["rank"])
	var metal_dark: Color = heraldry["metal_dark"]
	var metal_mid: Color = heraldry["metal_mid"]
	var metal_hi: Color = heraldry["metal_hi"]
	var flame_outer: Color = heraldry["flame_outer"]
	var flame_core: Color = heraldry["flame_core"]
	var s := scale_factor
	# Forged stone corbel & tiered bronze/silvered/gilded bowl
	draw_colored_polygon(PackedVector2Array([
		anchor + Vector2(-14.0 * s, 0.0), anchor + Vector2(14.0 * s, 0.0),
		anchor + Vector2(8.0 * s, 14.0 * s), anchor + Vector2(-8.0 * s, 14.0 * s)
	]), metal_dark)
	draw_colored_polygon(PackedVector2Array([
		anchor + Vector2(-18.0 * s, -12.0 * s), anchor + Vector2(18.0 * s, -12.0 * s),
		anchor + Vector2(13.0 * s, 0.0), anchor + Vector2(-13.0 * s, 0.0)
	]), metal_mid)
	draw_line(anchor + Vector2(-19.0 * s, -12.0 * s), anchor + Vector2(19.0 * s, -12.0 * s), metal_hi, 2.4)
	prims += 3
	# Flame plume scales with trial tier (bronze -> silvered-salt -> gilded crimson-gold)
	var flame_h := (26.0 + float(rank) * 7.0) * s
	var halo_alpha := 0.14 if reduced_flash else (0.28 if rank == 3 else 0.20)
	draw_circle(anchor + Vector2(0.0, -14.0 * s - flame_h * 0.35), 20.0 * s + float(rank) * 3.5, Color(flame_outer.r, flame_outer.g, flame_outer.b, halo_alpha))
	draw_colored_polygon(PackedVector2Array([
		anchor + Vector2(-11.0 * s, -12.0 * s),
		anchor + Vector2(-6.0 * s, -12.0 * s - flame_h * 0.62),
		anchor + Vector2(0.0, -12.0 * s - flame_h),
		anchor + Vector2(6.0 * s, -12.0 * s - flame_h * 0.62),
		anchor + Vector2(11.0 * s, -12.0 * s),
	]), flame_outer)
	draw_colored_polygon(PackedVector2Array([
		anchor + Vector2(-5.5 * s, -12.0 * s),
		anchor + Vector2(0.0, -12.0 * s - flame_h * 0.68),
		anchor + Vector2(5.5 * s, -12.0 * s),
	]), flame_core)
	prims += 3
	return prims

func _draw_boundary_pillars_and_braziers(palette: Dictionary, heraldry: Dictionary, use_themed: bool, reduced_flash: bool) -> int:
	var prims := 0
	var rank: int = int(heraldry["rank"])
	var pillar_col: Color = palette["column"] if use_themed else Color("232530")
	var pillar_hi: Color = palette["column_hi"] if use_themed else Color("4a4e61")
	var metal_mid: Color = heraldry["metal_mid"]
	var metal_hi: Color = heraldry["metal_hi"]
	var silk: Color = heraldry["silk"]
	for side: float in [-1.0, 1.0]:
		var edge_x := side * 600.0
		var body_left := edge_x - (28.0 if side < 0.0 else 0.0)
		draw_rect(Rect2(body_left, -476.0, 28.0, 524.0), pillar_col)
		draw_line(Vector2(edge_x, -476.0), Vector2(edge_x, 48.0), metal_hi, 2.4)
		draw_line(Vector2(edge_x - side * 12.0, -460.0), Vector2(edge_x - side * 12.0, 32.0), pillar_hi, 1.6)
		prims += 3
		for cy: float in [-380.0, -240.0, -108.0, 0.0]:
			draw_rect(Rect2(body_left - 2.0, cy - 5.0, 32.0, 10.0), metal_mid)
			draw_line(Vector2(body_left - 2.0, cy - 5.0), Vector2(body_left + 30.0, cy - 5.0), metal_hi, 1.4)
			prims += 2
		var tassel_x := edge_x - side * 10.0
		draw_line(Vector2(tassel_x, -375.0), Vector2(tassel_x, -318.0), silk, 3.0)
		draw_circle(Vector2(tassel_x, -318.0), 3.6, metal_hi)
		prims += 2
		var brazier_x := edge_x - side * 34.0
		prims += _draw_tier_brazier(Vector2(brazier_x, -108.0), heraldry, reduced_flash, 1.0)
		if rank >= 2:
			prims += _draw_tier_brazier(Vector2(brazier_x, -246.0), heraldry, reduced_flash, 0.78 if rank == 2 else 0.92)
	return prims

func _draw_elevated_ledges(palette: Dictionary, heraldry: Dictionary) -> int:
	var prims := 0
	var floor_col: Color = palette["floor"]
	var trim_col: Color = palette["trim"]
	var metal_hi: Color = heraldry["metal_hi"]
	var metal_dark: Color = heraldry["metal_dark"]
	var tier_cap := trim_col.lerp(metal_hi, 0.45 if int(heraldry["rank"]) >= 2 else 0.20)
	for world_rect: Rect2 in elevated_platform_rects:
		var rect := Rect2(world_rect.position - ORIGIN, world_rect.size)
		draw_line(Vector2(rect.position.x + 14.0, rect.end.y), Vector2(rect.position.x + 14.0, 0.0), Color(trim_col.r, trim_col.g, trim_col.b, 0.20), 3.0)
		draw_line(Vector2(rect.end.x - 14.0, rect.end.y), Vector2(rect.end.x - 14.0, 0.0), Color(trim_col.r, trim_col.g, trim_col.b, 0.20), 3.0)
		# Main carved stone ledge body + metallic upper coping + underside shadow trim
		draw_rect(rect, floor_col)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4.5)), tier_cap)
		draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y), metal_dark, 2.2)
		# Twin forged underside corbel brackets
		draw_colored_polygon(PackedVector2Array([
			Vector2(rect.position.x + 8.0, rect.end.y),
			Vector2(rect.position.x + 28.0, rect.end.y),
			Vector2(rect.position.x + 14.0, rect.end.y + 12.0),
		]), metal_dark)
		draw_colored_polygon(PackedVector2Array([
			Vector2(rect.end.x - 28.0, rect.end.y),
			Vector2(rect.end.x - 8.0, rect.end.y),
			Vector2(rect.end.x - 14.0, rect.end.y + 12.0),
		]), metal_dark)
		# Center heraldic rivet stud
		draw_circle(Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.55), 2.5, metal_hi)
		prims += 8
	return prims

func _draw_wave_preview_sigils(heraldry: Dictionary, reduced_flash: bool) -> int:
	var prims := 0
	var ratio := clampf(1.0 - pending_wave_timer / WAVE_PREVIEW_SECONDS, 0.0, 1.0)
	var base_alpha := (0.34 + 0.28 * ratio) if reduced_flash else (0.48 + 0.46 * ratio)
	var sigil_col := Color(0.95, 0.74, 0.38, base_alpha)
	var crimson_col := Color(0.86, 0.26, 0.36, base_alpha * 0.92)
	var metal_hi: Color = heraldry["metal_hi"]
	for world_spawn_x: float in pending_wave_positions:
		var spawn_x := world_spawn_x - ORIGIN.x
		var floor_pt := Vector2(spawn_x, -2.0)
		var outer_rx := 34.0 + (1.0 - ratio) * 14.0
		var inner_rx := 12.0 + ratio * 20.0
		draw_polyline(_ellipse_polyline(floor_pt, outer_rx, 7.5, 24), sigil_col, 2.2)
		draw_polyline(_ellipse_polyline(floor_pt, inner_rx, 4.5, 20), crimson_col, 2.0)
		draw_line(Vector2(spawn_x - 30.0, -2.0), Vector2(spawn_x + 30.0, -2.0), Color(metal_hi.r, metal_hi.g, metal_hi.b, base_alpha), 3.0)
		draw_line(Vector2(spawn_x, -4.0), Vector2(spawn_x, -48.0 - 30.0 * ratio), sigil_col, 2.4)
		var apex_y := -48.0 - 30.0 * ratio
		draw_polyline(PackedVector2Array([
			Vector2(spawn_x - 9.0, apex_y + 10.0),
			Vector2(spawn_x, apex_y),
			Vector2(spawn_x + 9.0, apex_y + 10.0),
		]), crimson_col, 2.0)
		prims += 5
	return prims

func _draw() -> void:
	_draw_count += 1
	var theme_key := arena_theme if THEME_PALETTES.has(arena_theme) else resolve_chapter_theme(bout)
	var palette: Dictionary = THEME_PALETTES.get(theme_key, THEME_PALETTES["moss"])
	var heraldry: Dictionary = tier_heraldry(statue_tier)
	var use_themed := bool(bout.get("boss", false)) and statue_tier != "attuned"
	var reduced_flash := _is_reduced_flash()
	_last_draw_used_hand_drawn = false
	var prims := 0
	draw_set_transform(ORIGIN, 0.0, Vector2.ONE)
	prims += _draw_sanctum_backdrop(palette, heraldry, use_themed, reduced_flash)
	prims += _draw_chapter_columns_and_banners(palette, heraldry, theme_key, use_themed, reduced_flash)
	prims += _draw_rear_balustrade(palette, heraldry, use_themed)
	prims += _draw_colosseum_floor_and_rosette(palette, heraldry, use_themed, reduced_flash)
	prims += _draw_boundary_pillars_and_braziers(palette, heraldry, use_themed, reduced_flash)
	if use_themed:
		prims += _draw_elevated_ledges(palette, heraldry)
	var sigil_count := 0
	if pending_wave_timer > 0.0:
		sigil_count = pending_wave_positions.size()
		prims += _draw_wave_preview_sigils(heraldry, reduced_flash)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_last_draw_theme = theme_key
	_last_draw_tier = statue_tier
	_last_draw_tier_style = String(heraldry["style"])
	_last_draw_primitives = prims
	_last_draw_sigil_count = sigil_count
	_last_draw_reduced_flash = reduced_flash

func _floor(offset: Vector2, extent: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = ORIGIN + offset
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = extent
	shape.shape = rect
	body.add_child(shape)
	add_child(body)

func _elevated_platform(offset: Vector2, extent: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "StatueArenaPlatform"
	body.position = ORIGIN + offset
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = extent
	shape.shape = rect
	shape.one_way_collision = true
	body.add_child(shape)
	add_child(body)
	return body

func _plan_wave_xs(count: int) -> Array[float]:
	var result: Array[float] = []
	if count <= 0:
		return result
	var min_x := ORIGIN.x - 520.0
	var max_x := ORIGIN.x + 520.0
	var player_x := player.position.x if is_instance_valid(player) else ORIGIN.x - 250.0
	var spawn_right := player_x <= ORIGIN.x
	var step := 180.0
	if spawn_right:
		var start_x := maxf(ORIGIN.x + 140.0, player_x + maxf(SAFE_SPAWN_DISTANCE, 240.0))
		if count > 1 and start_x + step * float(count - 1) > max_x:
			step = 160.0
			start_x = minf(start_x, max_x - step * float(count - 1))
			start_x = maxf(start_x, player_x + SAFE_SPAWN_DISTANCE)
		for index in count:
			var x := clampf(start_x + step * float(index), maxf(min_x, player_x + SAFE_SPAWN_DISTANCE), max_x)
			result.append(x)
	else:
		var start_x := minf(ORIGIN.x - 140.0, player_x - maxf(SAFE_SPAWN_DISTANCE, 240.0))
		if count > 1 and start_x - step * float(count - 1) < min_x:
			step = 160.0
			start_x = maxf(start_x, min_x + step * float(count - 1))
			start_x = minf(start_x, player_x - SAFE_SPAWN_DISTANCE)
		for index in count:
			var x := clampf(start_x - step * float(index), min_x, minf(max_x, player_x - SAFE_SPAWN_DISTANCE))
			result.append(x)
	return result

func _next_wave() -> void:
	if finished:
		return
	pending_wave_timer = 0.0
	pending_wave_positions.clear()
	if wave >= bout.waves.size():
		finish(true, "全部轮次完成")
		return
	var ids: Array = bout.waves[wave]
	wave += 1
	var spawn_xs := _plan_wave_xs(ids.size())
	if wave > 1 and is_instance_valid(player):
		player.arrival_guard_timer = maxf(float(player.arrival_guard_timer), ARRIVAL_GUARD_SECONDS)
	for index in ids.size():
		var data: Dictionary = source.actors[String(ids[index])].duplicate(true)
		if bool(bout.boss) and boss_display_name.is_empty():
			boss_display_name = String(data.get("name", bout.title))
		if bool(bout.boss) and statue_tier in ["ascended", "radiant"]:
			data["hp"] = maxi(1, int(round(float(data.get("hp", 20)) * STATUE_BOSS_HP_MULT)))
		data.id = "sparring_" + String(bout.id) + "_" + str(wave) + "_" + str(index)
		data.position = [0, 0]
		data.patrol = 100
		data.leash_radius = 1100
		data.arena_min_x = ORIGIN.x - 560
		data.arena_max_x = ORIGIN.x + 560
		var actor := Area2D.new()
		actor.set_script(preload("res://scripts/enemy_actor.gd"))
		actor.configure(data, level.SPRITES.get(String(data.kind), level.SPRITES.moss_larva), bool(bout.boss), source.profiles.get(String(data.kind), {}))
		var spawn_x: float = spawn_xs[index] if index < spawn_xs.size() else ORIGIN.x + 140.0 + float(index) * 180.0
		actor.position = Vector2(spawn_x, ORIGIN.y - actor.ground_clearance)
		actor.set_meta("sparring_actor", true)
		add_child(actor)
		if actor.get("ground_body") != null and is_instance_valid(actor.ground_body):
			for plat in elevated_platforms:
				if is_instance_valid(plat):
					actor.ground_body.add_collision_exception_with(plat)
		alive.append(actor)
		actors.append(actor)
		actor.died.connect(func(_id: String, _boss: bool, _kind: String): _defeated(actor))
	queue_redraw()

func _on_player_hp_changed(new_hp: int) -> void:
	if new_hp < last_hp:
		hits += 1
		if statue_tier == "radiant" and bool(bout.get("boss", false)) and not finished:
			last_hp = 0
			if is_instance_valid(player):
				player.hp = 0
			finish(false, "练习角色倒下")
			return
	last_hp = new_hp

func _defeated(actor: Area2D) -> void:
	if finished or not alive.has(actor):
		return
	alive.erase(actor)
	if alive.is_empty():
		if wave >= bout.waves.size():
			call_deferred("_next_wave")
		elif pending_wave_timer <= 0.0:
			pending_wave_timer = WAVE_PREVIEW_SECONDS
			pending_wave_positions = _plan_wave_xs(bout.waves[wave].size())
			queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(level):
		close()
		return
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if toast_timer <= 0.0 and is_instance_valid(toast_panel):
			toast_panel.visible = false
	if finished:
		return
	elapsed += delta
	if player.hp <= 0 or player.global_position.y > ORIGIN.y + 120:
		finish(false, "练习角色倒下")
		return
	if elapsed >= 300:
		finish(false, "五分钟练习时限已到")
		return
	if pending_wave_timer > 0.0:
		pending_wave_timer = maxf(0.0, pending_wave_timer - delta)
		queue_redraw()
		if pending_wave_timer <= 0.0:
			_next_wave()
			if finished:
				return
	if Input.is_action_just_pressed("tool_cast"):
		_use_tool()
	elif Input.is_action_just_pressed("tool_cycle"):
		build.cycle_tool()
	elif Input.is_action_just_pressed("skill_cycle"):
		build.cycle_skill()
		player.selected_skill = build.selected_skill()
	_refresh_hud()

func _refresh_hud() -> void:
	if not is_instance_valid(label) or not is_instance_valid(player):
		return
	var title_display := UI_LANGUAGE.text(String(bout.title))
	if bool(bout.get("boss", false)) and statue_tier != "attuned":
		title_display += " [" + UI_LANGUAGE.text(String(STATUE_TIER_LABELS.get(statue_tier, "标准"))) + "]"
	var text := UI_LANGUAGE.text("%s · 第 %d/%d 轮 · 余敌 %d · %.1f 秒\n生命 %d/%d · 绯线 %d · 本场零掉落，旅途资源不变") % [title_display, wave, bout.waves.size(), alive.size(), elapsed, player.hp, player.max_hp, player.energy]
	if bool(bout.get("boss", false)):
		var boss: Area2D = null
		for actor in alive:
			if is_instance_valid(actor) and actor.is_boss:
				boss = actor
				break
		if boss != null:
			var name_text := boss_display_name if not boss_display_name.is_empty() else String(bout.title)
			text += "\n%s · HP %d/%d · %s %d" % [UI_LANGUAGE.text(name_text), maxi(0, int(boss.hp)), int(boss.max_hp), UI_LANGUAGE.text("阶段"), int(boss.battle_phase)]
	if build != null:
		var none_text := UI_LANGUAGE.text("无")
		var skill_id := String(build.state.get("skill", ""))
		var skill_name := UI_LANGUAGE.text(String(build.catalog.skills.get(skill_id, {}).get("name", ""))) if not skill_id.is_empty() else none_text
		if skill_name.is_empty():
			skill_name = none_text
		var tool_id := String(build.state.get("tool", ""))
		var tool_name := UI_LANGUAGE.text(String(build.catalog.tools.get(tool_id, {}).get("name", ""))) if not tool_id.is_empty() else none_text
		if tool_name.is_empty():
			tool_name = none_text
		var tool_count := int(build.state.get("tool_counts", {}).get(tool_id, 0)) if not tool_id.is_empty() else 0
		var tool_cap := int(build.tool_capacity(tool_id)) if not tool_id.is_empty() else 0
		var crest_id := String(build.state.get("crest", "crimson"))
		var crest_name := UI_LANGUAGE.text(String(build.catalog.crests.get(crest_id, {}).get("name", crest_id)))
		var seal_status := crest_name
		if crest_id == "crimson":
			seal_status = "%s %d/3" % [crest_name, int(player.line_stacks)]
		elif crest_id == "bell":
			seal_status = "%s %d/2" % [crest_name, int(player.bell_pressure)]
		else:
			var marked := 0
			for actor in alive:
				if is_instance_valid(actor) and float(actor.salt_mark_timer) > 0.0:
					marked += 1
			seal_status = "%s %d" % [crest_name, marked]
		text += "\n%s %s [C] · %s %s %d/%d [G/T] · %s %s" % [UI_LANGUAGE.text("线技"), skill_name, UI_LANGUAGE.text("战具"), tool_name, tool_count, tool_cap, UI_LANGUAGE.text("契印"), seal_status]
	if pending_wave_timer > 0.0:
		text += "\n... %d/%d (%.1fs)" % [wave + 1, bout.waves.size(), pending_wave_timer]
	label.text = text

func _use_tool() -> bool:
	var result: Dictionary = build.use_tool()
	if not result.ok:
		return false
	if player.cast_tool(result):
		return true
	build.refund_tool(String(result.get("id", "")))
	return false

func _input(event: InputEvent) -> void:
	if closing:
		return
	var cancel_key: bool = event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE)
	var cancel_pad: bool = event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_START or event.button_index == JOY_BUTTON_BACK or (finished and event.button_index == JOY_BUTTON_B))
	if cancel_key or cancel_pad:
		get_viewport().set_input_as_handled()
		close()

func _clear_combat_effects() -> void:
	for actor in actors:
		if is_instance_valid(actor):
			if actor.has_method("_cancel_attack_effects"):
				actor._cancel_attack_effects()
			if actor.has_method("_clear_telegraph"):
				actor._clear_telegraph()
			actor.set_physics_process(false)
	for child in get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		if child.is_in_group("hostile_attack") or child.is_in_group("player_combat_effect") or child.is_in_group("player_trap") or child.is_in_group("player_snare_field"):
			if child.has_method("cancel"):
				child.cancel()
			else:
				child.queue_free()
	if is_inside_tree():
		for group_name in ["hostile_attack", "player_combat_effect", "player_trap", "player_snare_field"]:
			for node in get_tree().get_nodes_in_group(group_name):
				if not is_instance_valid(node) or node.is_queued_for_deletion():
					continue
				var owner_actor: Variant = node.get("owner_actor")
				var owned_here: bool = node.get_parent() == self \
					or (is_instance_valid(player) and node.get("owner_player") == player) \
					or (owner_actor is Area2D and is_instance_valid(owner_actor) and actors.has(owner_actor))
				if owned_here:
					if node.has_method("cancel"):
						node.cancel()
					else:
						node.queue_free()

func _clear_feel() -> void:
	var feel := get_node_or_null("/root/FeelKit")
	if feel != null:
		if feel.has_method("cancel_hitstop"):
			feel.cancel_hitstop()
		if feel.has_method("cancel_rumble"):
			feel.cancel_rumble()

func finish(complete: bool, reason: String) -> void:
	if finished:
		return
	finished = true
	pending_wave_timer = 0.0
	pending_wave_positions.clear()
	queue_redraw()
	record = {
		"bout": String(bout.id),
		"title": String(bout.title),
		"boss": bool(bout.get("boss", false)),
		"tier": statue_tier,
		"complete": complete,
		"seconds": elapsed,
		"hits": hits,
		"reason": reason,
	}
	if is_instance_valid(player):
		player.ui_input_locked = true
	_clear_combat_effects()
	_clear_feel()
	if is_instance_valid(label):
		label.text = UI_LANGUAGE.text("%s · %.1f 秒 · %s\n练习记录只供复盘；点击返回原旅途。") % [UI_LANGUAGE.text(String(bout.title)), elapsed, UI_LANGUAGE.text(reason)]
	if is_instance_valid(leave_button):
		leave_button.focus_mode = Control.FOCUS_ALL
		leave_button.call_deferred("grab_focus")

func close() -> void:
	if closing:
		return
	closing = true
	if not finished:
		finish(false, "主动结束")
	_clear_combat_effects()
	_clear_feel()
	if is_instance_valid(level):
		level.set_meta("pause_suppress_frame", Engine.get_process_frames())
	if InputMap.has_action("close_overlay"):
		Input.action_release("close_overlay")
	_restore_journey()
	if bool(record.get("boss", false)) and bool(record.get("complete", false)):
		commit_statue_seal(level, record)
	if on_return.is_valid():
		on_return.call(record.duplicate(true))
	preload("res://scripts/audio_retirement.gd").retire_tree(self)
	queue_free()

func _restore_journey() -> void:
	if is_instance_valid(level):
		level.process_mode = old_mode
		level.visible = old_visible
		for layer in layers:
			var node: Variant = layer.node.get_ref()
			if is_instance_valid(node):
				node.visible = layer.visible
		if is_instance_valid(level.player):
			var cam: Camera2D = level.player.get_node("Camera2D")
			cam.make_current()
			var feel := get_node_or_null("/root/FeelKit")
			if feel != null and feel.has_method("register_camera"):
				feel.register_camera(cam)
	for group in paused_groups:
		for reference in paused_groups[group]:
			var node: Variant = reference.get_ref()
			if is_instance_valid(node):
				node.add_to_group(group)
	paused_groups = {}
	layers = []

func _exit_tree() -> void:
	if not paused_groups.is_empty():
		_restore_journey()
