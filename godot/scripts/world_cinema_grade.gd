extends WorldEnvironment
## Session-resident 2D filmic colour grading, soft Canvas Layer 0 glow, and
## 30Hz viewport-culled character/NPC/enemy ambient integration + directional rim-light.
## Strictly isolated to World.tscn (`world_mode == true`, `background_canvas_max_layer = 0`)
## so Layer 1 HUD, Layer 120 ColourAssist, SparringHall, and standalone pixel-lock
## validation fixtures remain 100% untouched.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")

const LUT_STOPS := 17
const LUT_WIDTH := 256
const TRANSITION_SECONDS := 1.2
const LIGHT_STEP_SECONDS := 1.0 / 30.0
const REDUCED_FLASH_MAX_GLOW := 0.18

const SHRINE_LIT_RADIUS := 360.0
const SHRINE_UNLIT_RADIUS := 260.0
const ROUTE_LAMP_RADIUS := 210.0
const BRAZIER_RADIUS := 280.0
const PORTAL_RADIUS := 240.0

const CHAPTER_PRESETS := {
	"moss_cavern": {
		"toe_gamma": 1.25,
		"shoulder_gamma": 1.16,
		"black_floor": Vector3(0.004, 0.008, 0.011),
		"shadow_tint": Vector3(-0.020, 0.004, 0.014),
		"highlight_tint": Vector3(0.024, 0.008, -0.018),
		"white_point": Vector3(1.000, 0.988, 0.962),
		"brightness": 0.985,
		"contrast": 1.07,
		"saturation": 1.06,
		"glow_intensity": 0.42,
		"glow_strength": 0.96,
		"glow_bloom": 0.07,
		"glow_threshold": 0.78,
		"ambient_tint": Color(0.84, 0.90, 0.90, 1.0),
		"sky_rim_color": Color(0.74, 0.88, 0.82, 1.0),
		"sky_rim_strength": 0.11,
		"foot_shade": 0.16,
	},
	"rain_foundry": {
		"toe_gamma": 1.27,
		"shoulder_gamma": 1.15,
		"black_floor": Vector3(0.003, 0.007, 0.014),
		"shadow_tint": Vector3(-0.028, 0.002, 0.024),
		"highlight_tint": Vector3(0.022, 0.004, -0.012),
		"white_point": Vector3(0.996, 0.986, 0.972),
		"brightness": 0.978,
		"contrast": 1.09,
		"saturation": 1.04,
		"glow_intensity": 0.44,
		"glow_strength": 0.98,
		"glow_bloom": 0.08,
		"glow_threshold": 0.77,
		"ambient_tint": Color(0.79, 0.88, 0.95, 1.0),
		"sky_rim_color": Color(0.68, 0.84, 0.96, 1.0),
		"sky_rim_strength": 0.13,
		"foot_shade": 0.18,
	},
	"salt_archive": {
		"toe_gamma": 1.22,
		"shoulder_gamma": 1.17,
		"black_floor": Vector3(0.006, 0.006, 0.010),
		"shadow_tint": Vector3(-0.008, -0.010, 0.012),
		"highlight_tint": Vector3(0.020, 0.010, -0.016),
		"white_point": Vector3(1.000, 0.990, 0.966),
		"brightness": 0.990,
		"contrast": 1.06,
		"saturation": 1.02,
		"glow_intensity": 0.38,
		"glow_strength": 0.94,
		"glow_bloom": 0.06,
		"glow_threshold": 0.80,
		"ambient_tint": Color(0.92, 0.90, 0.85, 1.0),
		"sky_rim_color": Color(0.94, 0.90, 0.80, 1.0),
		"sky_rim_strength": 0.11,
		"foot_shade": 0.14,
	},
	"string_greenhouse": {
		"toe_gamma": 1.25,
		"shoulder_gamma": 1.16,
		"black_floor": Vector3(0.003, 0.009, 0.009),
		"shadow_tint": Vector3(-0.024, 0.014, 0.006),
		"highlight_tint": Vector3(0.014, 0.020, -0.016),
		"white_point": Vector3(0.994, 1.000, 0.964),
		"brightness": 0.982,
		"contrast": 1.08,
		"saturation": 1.08,
		"glow_intensity": 0.44,
		"glow_strength": 0.97,
		"glow_bloom": 0.08,
		"glow_threshold": 0.77,
		"ambient_tint": Color(0.81, 0.93, 0.88, 1.0),
		"sky_rim_color": Color(0.76, 0.95, 0.82, 1.0),
		"sky_rim_strength": 0.12,
		"foot_shade": 0.16,
	},
	"obsidian_pilgrim": {
		"toe_gamma": 1.28,
		"shoulder_gamma": 1.15,
		"black_floor": Vector3(0.005, 0.004, 0.012),
		"shadow_tint": Vector3(-0.010, -0.020, 0.022),
		"highlight_tint": Vector3(0.028, 0.002, -0.016),
		"white_point": Vector3(1.000, 0.982, 0.958),
		"brightness": 0.972,
		"contrast": 1.10,
		"saturation": 1.05,
		"glow_intensity": 0.46,
		"glow_strength": 1.00,
		"glow_bloom": 0.08,
		"glow_threshold": 0.76,
		"ambient_tint": Color(0.85, 0.81, 0.93, 1.0),
		"sky_rim_color": Color(0.82, 0.76, 0.94, 1.0),
		"sky_rim_strength": 0.12,
		"foot_shade": 0.19,
	},
	"silent_crown": {
		"toe_gamma": 1.29,
		"shoulder_gamma": 1.15,
		"black_floor": Vector3(0.004, 0.006, 0.013),
		"shadow_tint": Vector3(-0.018, -0.008, 0.022),
		"highlight_tint": Vector3(-0.006, 0.006, 0.022),
		"white_point": Vector3(0.982, 0.992, 1.000),
		"brightness": 0.976,
		"contrast": 1.11,
		"saturation": 0.98,
		"glow_intensity": 0.45,
		"glow_strength": 0.99,
		"glow_bloom": 0.07,
		"glow_threshold": 0.77,
		"ambient_tint": Color(0.85, 0.89, 0.97, 1.0),
		"sky_rim_color": Color(0.84, 0.90, 1.00, 1.0),
		"sky_rim_strength": 0.14,
		"foot_shade": 0.18,
	},
}

var host: Node = null
var software_renderer := false
var _env: Environment = null
var _lut_gradient: Gradient = null
var _lut_texture: GradientTexture1D = null
var _preset_stops: Dictionary = {}

var _target_theme := ""
var _blend_t := 1.0
var _from_stops: Array[Color] = []
var _current_stops: Array[Color] = []
var _from_params: Dictionary = {}
var _active_params: Dictionary = {}

var _light_anchors: Array[Dictionary] = []
var _anchor_cache_key := ""
var _light_accum := LIGHT_STEP_SECONDS
var _last_frame_usec := 0
var _tree_connected := false


static func is_software_renderer() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	return adapter.contains("llvmpipe") or adapter.contains("softpipe") or adapter.contains("lavapipe")


func _init() -> void:
	name = "WorldCinemaGrade"
	process_mode = Node.PROCESS_MODE_ALWAYS
	software_renderer = is_software_renderer()
	_build_lut_resources()


func bind(level_host: Node) -> void:
	host = level_host


func _enter_tree() -> void:
	software_renderer = is_software_renderer()
	if _env != null:
		_env.glow_enabled = not software_renderer
	var tree := get_tree()
	if tree != null and not tree.process_frame.is_connected(_on_tree_process_frame):
		tree.process_frame.connect(_on_tree_process_frame)
		_tree_connected = true
	_last_frame_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	var tree := get_tree()
	if _tree_connected and tree != null and tree.process_frame.is_connected(_on_tree_process_frame):
		tree.process_frame.disconnect(_on_tree_process_frame)
	_tree_connected = false
	environment = null
	_light_anchors.clear()
	host = null


func _build_lut_resources() -> void:
	for theme_key in CHAPTER_PRESETS.keys():
		_preset_stops[theme_key] = _compute_scurve_stops(CHAPTER_PRESETS[theme_key])
	_lut_gradient = Gradient.new()
	_lut_gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	offsets.resize(LUT_STOPS)
	colors.resize(LUT_STOPS)
	var default_stops: Array[Color] = _preset_stops["moss_cavern"]
	_current_stops.clear()
	for i in range(LUT_STOPS):
		offsets[i] = float(i) / float(LUT_STOPS - 1)
		colors[i] = default_stops[i]
		_current_stops.append(default_stops[i])
	_lut_gradient.offsets = offsets
	_lut_gradient.colors = colors
	_lut_texture = GradientTexture1D.new()
	_lut_texture.width = LUT_WIDTH
	_lut_texture.gradient = _lut_gradient

	_env = Environment.new()
	_env.background_mode = Environment.BG_CANVAS
	_env.background_canvas_max_layer = 0
	_env.adjustment_enabled = true
	_env.adjustment_color_correction = _lut_texture
	_env.glow_enabled = not software_renderer
	_env.glow_normalized = true
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.glow_hdr_scale = 1.60
	_env.set_glow_level(0, 0.0)
	_env.set_glow_level(1, 0.62)
	_env.set_glow_level(2, 0.86)
	_env.set_glow_level(3, 0.56)
	_env.set_glow_level(4, 0.26)
	_env.set_glow_level(5, 0.0)
	_env.set_glow_level(6, 0.0)
	_active_params = CHAPTER_PRESETS["moss_cavern"].duplicate()


static func _compute_scurve_stops(preset: Dictionary) -> Array[Color]:
	var stops: Array[Color] = []
	var toe_gamma := float(preset.get("toe_gamma", 1.25))
	var shoulder_gamma := float(preset.get("shoulder_gamma", 1.16))
	var black_floor: Vector3 = preset.get("black_floor", Vector3.ZERO)
	var shadow_tint: Vector3 = preset.get("shadow_tint", Vector3.ZERO)
	var highlight_tint: Vector3 = preset.get("highlight_tint", Vector3.ZERO)
	var white_point: Vector3 = preset.get("white_point", Vector3.ONE)
	for i in range(LUT_STOPS):
		var u := float(i) / float(LUT_STOPS - 1)
		var toe := pow(u, toe_gamma)
		var shoulder := 1.0 - pow(1.0 - u, shoulder_gamma)
		var w := u * u * (3.0 - 2.0 * u)
		var base := lerpf(toe, shoulder, w)
		var shadow_bell := 4.0 * u * (1.0 - u) * (1.0 - u)
		var highlight_bell := 4.0 * u * u * (1.0 - u)
		var r := black_floor.x * (1.0 - u) + base * white_point.x + shadow_tint.x * shadow_bell + highlight_tint.x * highlight_bell
		var g := black_floor.y * (1.0 - u) + base * white_point.y + shadow_tint.y * shadow_bell + highlight_tint.y * highlight_bell
		var b := black_floor.z * (1.0 - u) + base * white_point.z + shadow_tint.z * shadow_bell + highlight_tint.z * highlight_bell
		stops.append(Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
	return stops


func _on_tree_process_frame() -> void:
	if process_mode != Node.PROCESS_MODE_ALWAYS:
		process_mode = Node.PROCESS_MODE_ALWAYS
	var now_usec := Time.get_ticks_usec()
	var delta := clampf(float(now_usec - _last_frame_usec) / 1000000.0, 0.0, 0.1)
	_last_frame_usec = now_usec
	_step(delta)


func _should_suspend_environment() -> bool:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return true
	if host.get("world_mode") != true:
		return true
	if not (host is CanvasItem) or not (host as CanvasItem).is_visible_in_tree():
		return true
	# Suspend when UI is temporarily reparented into an isolated capture SubViewport
	# (which shares root's World3D Environment by default in Godot 4).
	var ui_canvas_node: Variant = host.get("ui_canvas")
	if is_instance_valid(ui_canvas_node) and ui_canvas_node is Node and not LEVEL_HOST.owns(host, ui_canvas_node as Node):
		return true
	var region_node: Variant = host.get("region_root")
	if not is_instance_valid(region_node) or not (region_node is CanvasItem) or not (region_node as CanvasItem).is_visible_in_tree():
		return true
	# Isolated pure-color UI capture fixtures (e.g. settings_construction_capture_validation)
	# hide every CanvasItem inside LEVEL_HOST.children(world) while leaving region_root visible.
	var passage_node: Variant = host.get("world_passage")
	var in_passage: bool = is_instance_valid(passage_node) and passage_node.get("active") == true
	var player_node: Variant = host.get("player")
	var player_vis: bool = is_instance_valid(player_node) and player_node is CanvasItem and (player_node as CanvasItem).visible
	var art_node: Variant = host.get("flat_map_art")
	var art_vis: bool = is_instance_valid(art_node) and art_node is CanvasItem and (art_node as CanvasItem).visible
	var terrain_node: Variant = host.get("chapter_terrain")
	var terrain_vis: bool = is_instance_valid(terrain_node) and terrain_node is CanvasItem and (terrain_node as CanvasItem).visible
	var cave_node: Variant = host.get("cave_world")
	var cave_vis: bool = is_instance_valid(cave_node) and cave_node is CanvasItem and (cave_node as CanvasItem).visible
	if not in_passage and not player_vis and not art_vis and not terrain_vis and not cave_vis:
		return true
	return false


func _resolve_theme() -> String:
	var loader: Variant = host.get("world_loader")
	if loader != null and loader.has_method("staging_building") and loader.staging_building() == true:
		return _target_theme if not _target_theme.is_empty() else "moss_cavern"
	var theme := ""
	if host.has_method("_art_theme_id"):
		theme = String(host._art_theme_id())
	if theme.is_empty():
		var cfg: Variant = host.get("config")
		if cfg is Dictionary:
			theme = String((cfg as Dictionary).get("art_theme", ""))
	if theme == "moss_bell" or theme.is_empty():
		theme = "moss_cavern"
	if not CHAPTER_PRESETS.has(theme):
		theme = "moss_cavern"
	return theme


func _is_reduced_flash() -> bool:
	var player_node: Variant = host.get("player")
	if is_instance_valid(player_node) and player_node.has_meta("accessibility"):
		var acc: Variant = player_node.get_meta("accessibility")
		if acc is Dictionary and (acc as Dictionary).get("flash_enabled", true) == false:
			return true
	var ui_node: Variant = host.get("ui_shell")
	if is_instance_valid(ui_node):
		var ui_acc: Variant = ui_node.get("accessibility")
		if ui_acc is Dictionary and (ui_acc as Dictionary).get("flash_enabled", true) == false:
			return true
	return false


func _step(delta: float) -> void:
	if _should_suspend_environment():
		if environment != null:
			environment = null
		return
	if host.get("initial_region_ready") != true:
		return
	var loader: Variant = host.get("world_loader")
	if loader != null:
		var lphase := String(loader.get("phase"))
		if not lphase.is_empty() and lphase not in ["idle", "staging", "staged"]:
			return
	var tree := get_tree()
	var snap_immediate: bool = (tree != null and tree.root != null and tree.root.process_mode == Node.PROCESS_MODE_DISABLED) or not host.can_process()
	var desired_theme := _resolve_theme()
	if _target_theme.is_empty():
		_target_theme = desired_theme
		_blend_t = 1.0
		_apply_theme_immediate(desired_theme)
	elif desired_theme != _target_theme:
		if snap_immediate:
			_target_theme = desired_theme
			_blend_t = 1.0
			_apply_theme_immediate(desired_theme)
		else:
			_from_stops = _current_stops.duplicate()
			_from_params = _active_params.duplicate()
			_target_theme = desired_theme
			_blend_t = 0.0

	if _blend_t < 1.0:
		if snap_immediate:
			_blend_t = 1.0
			_apply_theme_immediate(_target_theme)
		else:
			_blend_t = minf(1.0, _blend_t + delta / TRANSITION_SECONDS)
			_interpolate_grade(_blend_t)

	_sync_environment_parameters()
	if environment != _env:
		environment = _env

	if snap_immediate:
		_refresh_light_anchors_if_needed()
		_update_character_lighting()
		return
	_light_accum += delta
	if _light_accum >= LIGHT_STEP_SECONDS:
		_light_accum = 0.0
		_refresh_light_anchors_if_needed()
		_update_character_lighting()


func _apply_theme_immediate(theme: String) -> void:
	var target_stops: Array[Color] = _preset_stops[theme]
	_current_stops.clear()
	var colors := PackedColorArray()
	colors.resize(LUT_STOPS)
	for i in range(LUT_STOPS):
		colors[i] = target_stops[i]
		_current_stops.append(target_stops[i])
	_lut_gradient.colors = colors
	_active_params = CHAPTER_PRESETS[theme].duplicate()


func _interpolate_grade(raw_t: float) -> void:
	var t := raw_t * raw_t * (3.0 - 2.0 * raw_t)
	var target_stops: Array[Color] = _preset_stops[_target_theme]
	var colors := PackedColorArray()
	colors.resize(LUT_STOPS)
	for i in range(LUT_STOPS):
		var c := _from_stops[i].lerp(target_stops[i], t)
		_current_stops[i] = c
		colors[i] = c
	_lut_gradient.colors = colors

	var dst: Dictionary = CHAPTER_PRESETS[_target_theme]
	for scalar_key in ["brightness", "contrast", "saturation", "glow_intensity", "glow_strength", "glow_bloom", "glow_threshold", "sky_rim_strength", "foot_shade"]:
		_active_params[scalar_key] = lerpf(float(_from_params.get(scalar_key, dst[scalar_key])), float(dst[scalar_key]), t)
	for color_key in ["ambient_tint", "sky_rim_color"]:
		var c_from: Color = _from_params.get(color_key, dst[color_key])
		var c_to: Color = dst[color_key]
		_active_params[color_key] = c_from.lerp(c_to, t)


func _sync_environment_parameters() -> void:
	_env.adjustment_brightness = float(_active_params.get("brightness", 0.985))
	_env.adjustment_contrast = float(_active_params.get("contrast", 1.07))
	_env.adjustment_saturation = float(_active_params.get("saturation", 1.05))
	_env.glow_enabled = not software_renderer
	if software_renderer:
		return
	var reduced := _is_reduced_flash()
	_env.glow_strength = float(_active_params.get("glow_strength", 0.96))
	_env.glow_hdr_threshold = float(_active_params.get("glow_threshold", 0.78))
	var base_intensity := float(_active_params.get("glow_intensity", 0.42))
	if reduced:
		_env.glow_bloom = 0.0
		_env.glow_intensity = minf(base_intensity, REDUCED_FLASH_MAX_GLOW)
	else:
		_env.glow_bloom = float(_active_params.get("glow_bloom", 0.07))
		_env.glow_intensity = base_intensity


func _refresh_light_anchors_if_needed() -> void:
	var loader: Variant = host.get("world_loader")
	if loader != null:
		if loader.has_method("staging_building") and loader.staging_building() == true:
			return
		var lphase := String(loader.get("phase"))
		if not lphase.is_empty() and lphase not in ["idle", "staging", "staged"]:
			return
	var cfg: Variant = host.get("config")
	if not (cfg is Dictionary):
		return
	var region_id := String((cfg as Dictionary).get("id", ""))
	var gen := int(loader.get("generation")) if loader != null else 0
	var art_node: Variant = host.get("flat_map_art")
	var art_id: int = (art_node as Object).get_instance_id() if is_instance_valid(art_node) and art_node is Object else 0
	var key := "%s:%d:%d" % [region_id, gen, art_id]
	if key == _anchor_cache_key:
		return
	_anchor_cache_key = key
	_light_anchors.clear()

	var config_dict := cfg as Dictionary
	for sp_val in config_dict.get("save_points", []):
		if not (sp_val is Dictionary):
			continue
		var sp := sp_val as Dictionary
		var pos_arr: Variant = sp.get("position", [])
		if not (pos_arr is Array) or (pos_arr as Array).size() < 2:
			continue
		var p := Vector2(float((pos_arr as Array)[0]), float((pos_arr as Array)[1]))
		_light_anchors.append({
			"kind": "shrine",
			"id": String(sp.get("id", "")),
			"region_id": region_id,
			"pos": (host as Node2D).to_global(p + Vector2(0.0, -30.0)),
			"lit_radius": SHRINE_LIT_RADIUS,
			"unlit_radius": SHRINE_UNLIT_RADIUS,
			"lit_color": Color(1.00, 0.81, 0.44, 1.0),
			"unlit_color": Color(0.88, 0.65, 0.36, 1.0),
			"lit_strength": 0.82,
			"unlit_strength": 0.42,
		})

	if is_instance_valid(art_node) and art_node is Node2D:
		var lamps_root := (art_node as Node2D).get_node_or_null("OpeningRouteLamps")
		if lamps_root != null:
			for lamp in lamps_root.get_children():
				if lamp is Node2D:
					_light_anchors.append({
						"kind": "lamp",
						"pos": (lamp as Node2D).global_position + Vector2(0.0, -34.0),
						"radius": ROUTE_LAMP_RADIUS,
						"color": Color(1.00, 0.83, 0.48, 1.0),
						"strength": 0.68,
					})
		var braziers := (art_node as Node2D).get_node_or_null("SwitchbackBrazierBack")
		if braziers != null:
			var items_val: Variant = braziers.get("items")
			if items_val is Array:
				for item_val in items_val:
					if item_val is Dictionary and (item_val as Dictionary).get("base") is Vector2:
						var base_pt: Vector2 = (item_val as Dictionary)["base"]
						_light_anchors.append({
							"kind": "brazier",
							"pos": (host as Node2D).to_global(base_pt + Vector2(0.0, -36.0)),
							"radius": BRAZIER_RADIUS,
							"color": Color(1.00, 0.64, 0.30, 1.0),
							"strength": 0.78,
						})

	for inter_val in config_dict.get("interactives", []):
		if not (inter_val is Dictionary):
			continue
		var inter := inter_val as Dictionary
		var ikind := String(inter.get("kind", ""))
		if ikind not in ["chapter_exit", "world_portal", "ending_exit", "ending_gate"]:
			continue
		var ipos: Variant = inter.get("position", [])
		if not (ipos is Array) or (ipos as Array).size() < 2:
			continue
		var p := Vector2(float((ipos as Array)[0]), float((ipos as Array)[1]))
		var target_cfg := String(inter.get("target_config_id", inter.get("next_runtime_config_id", "")))
		var use_crimson := ikind != "world_portal" or target_cfg.contains("crown") or target_cfg.contains("obsidian")
		_light_anchors.append({
			"kind": "portal",
			"pos": (host as Node2D).to_global(p + Vector2(0.0, -32.0)),
			"radius": PORTAL_RADIUS,
			"color": Color(0.98, 0.46, 0.52, 1.0) if use_crimson else Color(0.56, 0.90, 0.96, 1.0),
			"strength": 0.58,
		})


func _is_shrine_lit(shrine_id: String, region_id: String) -> bool:
	if shrine_id.is_empty():
		return false
	if String(host.get("active_save_point_id")) == shrine_id:
		return true
	var mem_val: Variant = host.get("save_point_residency_memory")
	if mem_val is Dictionary and (mem_val as Dictionary).get(region_id + ":" + shrine_id, false) == true:
		return true
	var node := LEVEL_HOST.find(host, NodePath(shrine_id))
	if is_instance_valid(node) and node.get_meta("activated", false) == true:
		return true
	return false


func _is_dark_room() -> bool:
	var cw: Variant = host.get("cave_world")
	var default_vis := "normal"
	if is_instance_valid(cw):
		var fog_node: Variant = cw.get("fog")
		if is_instance_valid(fog_node) and fog_node is CanvasItem and (fog_node as CanvasItem).visible:
			return true
		var dv: Variant = cw.get("default_visibility")
		if dv is String:
			default_vis = dv
	if host.has_method("_map_room_by_id"):
		var rid := String(host.get("current_room_id"))
		var room: Variant = host._map_room_by_id(rid)
		if room is Dictionary:
			return String((room as Dictionary).get("visibility", default_vis)) == "dark"
	return default_vis == "dark"


func _sample_light_at(world_point: Vector2) -> Dictionary:
	var base_ambient: Color = _active_params.get("ambient_tint", Color.WHITE)
	var sky_rim_col: Color = _active_params.get("sky_rim_color", Color(0.8, 0.88, 0.92, 1.0))
	var sky_rim_str := float(_active_params.get("sky_rim_strength", 0.11))
	if _is_dark_room():
		sky_rim_str = maxf(sky_rim_str, 0.24)
		sky_rim_col = sky_rim_col.lerp(Color(0.95, 0.88, 0.72, 1.0), 0.65)
	var base_foot := float(_active_params.get("foot_shade", 0.16))

	var total_weight := 0.0
	var peak_strength := 0.0
	var accum_vec := Vector2.ZERO
	var accum_r := 0.0
	var accum_g := 0.0
	var accum_b := 0.0

	for anchor in _light_anchors:
		var lpos: Vector2 = anchor["pos"]
		var radius := 0.0
		var col := Color.WHITE
		var max_str := 0.0
		if String(anchor.get("kind", "")) == "shrine":
			var lit := _is_shrine_lit(String(anchor.get("id", "")), String(anchor.get("region_id", "")))
			radius = float(anchor["lit_radius"] if lit else anchor["unlit_radius"])
			col = anchor["lit_color"] if lit else anchor["unlit_color"]
			max_str = float(anchor["lit_strength"] if lit else anchor["unlit_strength"])
		else:
			radius = float(anchor["radius"])
			col = anchor["color"]
			max_str = float(anchor["strength"])
		var dx := lpos.x - world_point.x
		var dy := lpos.y - world_point.y
		var dist_sq := dx * dx + dy * dy
		if dist_sq >= radius * radius:
			continue
		var dist := sqrt(dist_sq)
		var falloff := pow(1.0 - clampf(dist / radius, 0.0, 1.0), 1.32)
		var w := falloff * max_str
		if w <= 0.002:
			continue
		var aimed := Vector2(dx, minf(dy, -26.0)).normalized()
		accum_vec += aimed * w
		accum_r += col.r * w
		accum_g += col.g * w
		accum_b += col.b * w
		total_weight += w
		peak_strength = maxf(peak_strength, w)

	if total_weight <= 0.004:
		return {
			"ambient_tint": base_ambient,
			"rim_strength": sky_rim_str,
			"rim_color": sky_rim_col,
			"world_dir": Vector2(0.0, -1.0),
			"foot_shade": base_foot,
		}

	var light_col := Color(accum_r / total_weight, accum_g / total_weight, accum_b / total_weight, 1.0)
	var light_dir := accum_vec.normalized() if accum_vec.length_squared() > 0.0001 else Vector2(0.0, -1.0)
	var blend := clampf(peak_strength * 1.35, 0.0, 1.0)
	var final_dir := Vector2(0.0, -1.0).lerp(light_dir, blend).normalized()
	var final_rim_col := sky_rim_col.lerp(light_col, blend)
	var final_rim_str := clampf(lerpf(sky_rim_str, 0.86, clampf(peak_strength * 1.12, 0.0, 1.0)), 0.0, 0.88)
	var warm_fill := Color(1.0, 0.96, 0.90, 1.0).lerp(light_col, 0.24)
	var final_ambient := base_ambient.lerp(warm_fill, clampf(peak_strength * 0.72, 0.0, 0.80))
	var final_foot := base_foot * (1.0 - 0.38 * clampf(peak_strength, 0.0, 1.0))
	return {
		"ambient_tint": final_ambient,
		"rim_strength": final_rim_str,
		"rim_color": final_rim_col,
		"world_dir": final_dir,
		"foot_shade": final_foot,
	}


func _viewport_world_rect() -> Rect2:
	var vp := host.get_viewport()
	if vp == null:
		return Rect2(Vector2(-100000.0, -100000.0), Vector2(200000.0, 200000.0))
	var vis := vp.get_visible_rect()
	var inv := vp.get_canvas_transform().affine_inverse()
	var p0 := inv * vis.position
	var p1 := inv * Vector2(vis.end.x, vis.position.y)
	var p2 := inv * vis.end
	var p3 := inv * Vector2(vis.position.x, vis.end.y)
	return Rect2(p0, Vector2.ZERO).expand(p1).expand(p2).expand(p3).grow(220.0)


static func _apply_sample_to_material(mat: ShaderMaterial, sample: Dictionary, flipped: bool, grounded_factor: float = 1.0) -> void:
	var wdir: Vector2 = sample["world_dir"]
	var uv_dir := Vector2(-wdir.x if flipped else wdir.x, wdir.y)
	mat.set_shader_parameter("ambient_tint", sample["ambient_tint"])
	mat.set_shader_parameter("rim_strength", float(sample["rim_strength"]))
	mat.set_shader_parameter("rim_color", sample["rim_color"])
	mat.set_shader_parameter("rim_dir", uv_dir)
	mat.set_shader_parameter("foot_shade", float(sample["foot_shade"]) * grounded_factor)


static func _sync_animated_atlas_region(sprite: AnimatedSprite2D, mat: ShaderMaterial) -> void:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		mat.set_shader_parameter("frame_region", Vector4.ZERO)
		return
	var count := sprite.sprite_frames.get_frame_count(sprite.animation)
	if sprite.frame < 0 or sprite.frame >= count:
		mat.set_shader_parameter("frame_region", Vector4.ZERO)
		return
	var ftex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if ftex is AtlasTexture:
		var r: Rect2 = (ftex as AtlasTexture).region
		mat.set_shader_parameter("frame_region", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	else:
		mat.set_shader_parameter("frame_region", Vector4.ZERO)


func _update_character_lighting() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var view_rect := _viewport_world_rect()

	# 1. Player (and synced grounded_run parts via thread_doll_run_presentation).
	var player_val: Variant = host.get("player")
	if is_instance_valid(player_val) and player_val is CharacterBody2D:
		var player := player_val as CharacterBody2D
		var pmat: Variant = player.get("flash_material")
		var psprite_val: Variant = player.get("sprite")
		var psprite: AnimatedSprite2D = psprite_val as AnimatedSprite2D if is_instance_valid(psprite_val) and psprite_val is AnimatedSprite2D else null
		if is_instance_valid(pmat) and pmat is ShaderMaterial and psprite != null:
			var p_sample := _sample_light_at(player.global_position + Vector2(0.0, -28.0))
			var grounded_mul := 1.0 if player.is_on_floor() else 0.45
			_apply_sample_to_material(pmat as ShaderMaterial, p_sample, psprite.flip_h == true, grounded_mul)

	# 2. Visible viewport NPCs (FriendlyFamilySprite lazy-cached ShaderMaterial).
	for npc_node in tree.get_nodes_in_group("npc_sound_landmark"):
		if not is_instance_valid(npc_node) or not (npc_node is Node2D) or not LEVEL_HOST.owns(host, npc_node):
			continue
		var npc := npc_node as Node2D
		if not npc.is_visible_in_tree() or not view_rect.has_point(npc.global_position):
			continue
		var nsprite := npc.get_node_or_null("FriendlyFamilySprite") as AnimatedSprite2D
		if nsprite == null:
			continue
		var nmat := nsprite.material as ShaderMaterial
		if nmat == null or nmat.shader != HIT_FLASH_SHADER:
			nmat = ShaderMaterial.new()
			nmat.shader = HIT_FLASH_SHADER
			nmat.set_shader_parameter("presentation_alpha", nsprite.modulate.a)
			nsprite.material = nmat
		else:
			nmat.set_shader_parameter("presentation_alpha", nsprite.modulate.a)
		_sync_animated_atlas_region(nsprite, nmat)
		var n_sample := _sample_light_at(npc.global_position + Vector2(0.0, -28.0))
		_apply_sample_to_material(nmat, n_sample, nsprite.flip_h == true, 1.0)

	# 3. Visible viewport enemies across all 46 creature & boss kinds.
	for enemy_node in tree.get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy_node) or not (enemy_node is Node2D) or not LEVEL_HOST.owns(host, enemy_node):
			continue
		var enemy := enemy_node as Node2D
		if not enemy.is_visible_in_tree():
			continue
		var is_boss_enemy: bool = enemy.get("is_boss") == true
		if not is_boss_enemy and not view_rect.has_point(enemy.global_position):
			continue
		var mats_val: Variant = enemy.get("flash_materials")
		if not (mats_val is Array) or (mats_val as Array).is_empty():
			continue
		var anim_val: Variant = enemy.get("animated_sprite")
		var anim_sprite: AnimatedSprite2D = anim_val as AnimatedSprite2D if is_instance_valid(anim_val) and anim_val is AnimatedSprite2D else null
		var raw_val: Variant = enemy.get("sprite")
		var raw_sprite: CanvasItem = raw_val as CanvasItem if is_instance_valid(raw_val) and raw_val is CanvasItem else null
		var flipped := false
		if anim_sprite != null:
			flipped = anim_sprite.flip_h == true
		elif raw_sprite != null and raw_sprite is Sprite2D:
			flipped = (raw_sprite as Sprite2D).flip_h == true
		var wing_active: bool = enemy.get("wing_flap_active") == true
		var grounded_mul := 1.0 if String(enemy.get("locomotion")) == "ground" else 0.30
		var e_sample := _sample_light_at(enemy.global_position + Vector2(0.0, -36.0 if is_boss_enemy else -22.0))
		for m_val in mats_val as Array:
			if not is_instance_valid(m_val) or not (m_val is ShaderMaterial):
				continue
			var emat := m_val as ShaderMaterial
			if not wing_active:
				if anim_sprite != null:
					_sync_animated_atlas_region(anim_sprite, emat)
				elif raw_sprite is Sprite2D and (raw_sprite as Sprite2D).region_enabled:
					var rr: Rect2 = (raw_sprite as Sprite2D).region_rect
					emat.set_shader_parameter("frame_region", Vector4(rr.position.x, rr.position.y, rr.size.x, rr.size.y))
				else:
					emat.set_shader_parameter("frame_region", Vector4.ZERO)
			_apply_sample_to_material(emat, e_sample, flipped, grounded_mul)
