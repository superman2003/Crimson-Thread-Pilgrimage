extends Node2D
## Real-time shallow planar water reflections, sinusoidal wave refraction,
## symmetric protagonist & bell/shrine/brazier silhouette proxies, and zero-GC
## wading ripple expansion rings for Ch01 cisterns, Ch02 rain canals, and Ch05 mirror pools.
## Strictly non-colliding, trap-free, zero particle nodes, and governed by DecorativeMotion.

const PLANAR_WATER_SHADER := preload("res://shaders/planar_water.gdshader")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const PLAYER_ACROBATICS := preload("res://scripts/player_acrobatics_rig.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

const NODE_NAME := "PlanarWaterReflections"
const RIPPLE_CAPACITY := 24
const DROPLET_CAPACITY := 64
const CROWN_CAPACITY := 8
const VIEW_CULL_MARGIN := 220.0
const WADE_STEP_DISTANCE := 44.0
const WADE_STEP_COOLDOWN := 0.14
const WADE_DASH_COOLDOWN := 0.055
const WADE_TURN_COOLDOWN := 0.20
const BLADE_WATER_REACH_Y := 68.0
const HEAVY_LAND_MIN_VY := 480.0
const DROPLET_GRAVITY := 680.0

const WATER_PALETTES := {
	"moss_cavern": {
		"deep": Color(0.035, 0.115, 0.110, 0.56),
		"shallow": Color(0.120, 0.295, 0.275, 0.40),
		"rim": Color(0.68, 0.94, 0.84, 0.74),
		"tint": Color(0.72, 0.93, 0.86, 0.50),
		"ripple": Color(0.76, 0.96, 0.88, 0.70),
		"lamp_warm": Color(0.98, 0.80, 0.42, 0.64),
		"wave_amp": 0.020,
		"wave_freq": 19.0,
		"wave_speed": 1.45,
	},
	"rain_foundry": {
		"deep": Color(0.040, 0.125, 0.165, 0.58),
		"shallow": Color(0.145, 0.340, 0.415, 0.43),
		"rim": Color(0.74, 0.94, 0.99, 0.78),
		"tint": Color(0.78, 0.93, 0.99, 0.52),
		"ripple": Color(0.80, 0.96, 1.00, 0.76),
		"lamp_warm": Color(1.00, 0.64, 0.32, 0.66),
		"wave_amp": 0.025,
		"wave_freq": 23.0,
		"wave_speed": 2.05,
	},
	"obsidian_pilgrim": {
		"deep": Color(0.045, 0.050, 0.095, 0.64),
		"shallow": Color(0.140, 0.155, 0.245, 0.48),
		"rim": Color(0.84, 0.86, 0.97, 0.76),
		"tint": Color(0.84, 0.84, 0.96, 0.58),
		"ripple": Color(0.90, 0.86, 0.96, 0.74),
		"lamp_warm": Color(1.00, 0.58, 0.32, 0.70),
		"wave_amp": 0.016,
		"wave_freq": 16.5,
		"wave_speed": 1.25,
	},
}

## Authored basin bindings keyed by chapter id -> platform id + depth.
const CHAPTER_BASIN_SPECS := {
	"demo_ch01_moss_bell_court": [
		{"id": "ch01_cistern_ring_upper", "platform_id": "cr_upper", "depth": 38.0},
		{"id": "ch01_cistern_ring_lower", "platform_id": "cr_lower", "depth": 44.0},
		{"id": "ch01_cistern_deep_west", "platform_id": "fg_floor", "depth": 40.0},
		{"id": "ch01_cistern_deep_east", "platform_id": "cdg_floor", "depth": 38.0},
		{"id": "ch01_sluice_hall_pool", "platform_id": "sl_floor", "depth": 44.0},
		{"id": "ch01_well_throat_pool", "platform_id": "wt_floor", "depth": 44.0},
	],
	"demo_ch02_rain_foundry_canal": [
		{"id": "ch02_aqueduct_shrine_flume", "platform_id": "shrine_floor_a", "depth": 36.0},
		{"id": "ch02_pump_atrium_west_canal", "platform_id": "hub_floor_w", "depth": 44.0},
		{"id": "ch02_pump_atrium_east_canal", "platform_id": "hub_floor_e", "depth": 44.0},
		{"id": "ch02_overflow_upper_canal", "platform_id": "oc_upper", "depth": 38.0},
		{"id": "ch02_overflow_lower_canal", "platform_id": "oc_lower", "depth": 44.0},
		{"id": "ch02_undercanal_east", "platform_id": "uw_a", "depth": 36.0},
		{"id": "ch02_undercanal_mid", "platform_id": "uw_b", "depth": 34.0},
		{"id": "ch02_undercanal_west", "platform_id": "uc_end", "depth": 36.0},
		{"id": "ch02_tide_shrine_pool", "platform_id": "tide_floor", "depth": 40.0},
		{"id": "ch02_foundry_boss_sheet", "platform_id": "boss_floor", "depth": 46.0},
	],
	"demo_ch05_obsidian_pilgrim_road": [
		{"id": "ch05_mirror_approach_west", "platform_id": "mirror_walk_a", "depth": 30.0},
		{"id": "ch05_mirror_rest_basin", "platform_id": "mirror_rest_b", "depth": 28.0},
		{"id": "ch05_mirror_threshold_sheet", "platform_id": "boss_threshold", "depth": 30.0},
		{"id": "ch05_mirror_pool_main", "platform_id": "mirror_floor", "depth": 50.0},
	],
}

const OBSIDIAN_BRAZIERS := [
	Vector2(3892.0, 662.0),
	Vector2(4256.0, 618.0),
]

static var _white_quad_tex: Texture2D
static var _fallback_hero_tex: Texture2D
static var _lamp_proxy_tex: Texture2D


static func white_quad_texture() -> Texture2D:
	if _white_quad_tex != null:
		return _white_quad_tex
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white_quad_tex = ImageTexture.create_from_image(img)
	return _white_quad_tex


static func fallback_hero_silhouette_texture() -> Texture2D:
	if _fallback_hero_tex != null:
		return _fallback_hero_tex
	var w := 48
	var h := 72
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var cx := float(w) * 0.5
	for y in h:
		var ny := float(y) / float(h - 1)
		var half_w := lerpf(5.0, 16.0, clampf((ny - 0.15) / 0.85, 0.0, 1.0))
		if ny < 0.22:
			# Horned pilgrim hood silhouette at top of upright texture.
			var horn_sep := lerpf(7.5, 3.0, ny / 0.22)
			for x in w:
				var dx := absf(float(x) - cx)
				if absf(dx - horn_sep) <= 2.6 or (ny > 0.12 and dx <= 5.2):
					img.set_pixel(x, y, Color(0.12, 0.15, 0.18, 0.92))
		else:
			for x in w:
				var dx := absf(float(x) - cx)
				if dx <= half_w:
					var edge := 1.0 - smoothstep(half_w - 2.5, half_w, dx)
					var col := Color(0.16, 0.18, 0.22, 0.88 * edge)
					if ny > 0.34 and ny < 0.72 and dx < 3.2:
						col = Color(0.84, 0.24, 0.32, 0.86 * edge)
					img.set_pixel(x, y, col)
	_fallback_hero_tex = ImageTexture.create_from_image(img)
	return _fallback_hero_tex


static func lamp_bell_proxy_texture() -> Texture2D:
	if _lamp_proxy_tex != null:
		return _lamp_proxy_tex
	var w := 40
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var cx := float(w) * 0.5
	for y in h:
		var ny := float(y) / float(h - 1)
		var bell_hw := lerpf(5.0, 15.0, pow(clampf(ny, 0.0, 1.0), 0.75))
		for x in w:
			var dx := absf(float(x) - cx)
			var r := Vector2((float(x) - cx) / 18.0, (float(y) - 24.0) / 22.0).length()
			var halo := exp(-r * r * 2.8) * 0.52
			var body := 1.0 - smoothstep(bell_hw - 2.0, bell_hw + 1.0, dx) if (ny >= 0.15 and ny <= 0.86) else 0.0
			var a := clampf(maxf(halo, body * 0.86), 0.0, 1.0)
			if a > 0.01:
				var rgb := Color(1.0, 0.84, 0.46).lerp(Color(1.0, 0.62, 0.28), ny)
				img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))
	_lamp_proxy_tex = ImageTexture.create_from_image(img)
	return _lamp_proxy_tex


class WaterSheetQuad extends Node2D:
	var pool_rect: Rect2 = Rect2()
	var quad_tex: Texture2D = null

	func _draw() -> void:
		if quad_tex != null and pool_rect.size.x > 0.0 and pool_rect.size.y > 0.0:
			draw_texture_rect(quad_tex, pool_rect, false)


class WaterReflectionProxyLayer extends Node2D:
	var pool_rect: Rect2 = Rect2()
	var lamps: Array[Dictionary] = []
	var lamp_tex: Texture2D = null
	var lamp_color: Color = Color(1.0, 0.80, 0.42, 0.66)
	var player_visible: bool = false
	var player_tex: Texture2D = null
	var player_world_x: float = 0.0
	var player_height_above: float = 0.0
	var player_flip_h: bool = false
	var player_draw_size: Vector2 = Vector2(46.0, 64.0)
	var player_opacity: float = 0.0

	func _draw() -> void:
		if pool_rect.size.x <= 0.0 or pool_rect.size.y <= 0.0:
			return
		var surface_y := pool_rect.position.y + 2.0
		var max_depth := pool_rect.size.y - 2.0

		# 1. Symmetric mirrored bell / shrine / brazier lantern proxies.
		if lamp_tex != null:
			for lamp in lamps:
				var lx := float(lamp.get("x", 0.0))
				var dist_y := float(lamp.get("height", 24.0))
				var strength := float(lamp.get("strength", 0.75))
				var mirror_h := minf(max_depth * 0.92, 34.0)
				var mirror_w := 30.0
				var y_top := surface_y + minf(dist_y * 0.16, max_depth * 0.30)
				var avail_h := maxf(0.0, pool_rect.end.y - y_top)
				if avail_h <= 4.0:
					continue
				var draw_h := minf(mirror_h, avail_h)
				# Negative height in draw_texture_rect flips vertically across the water surface.
				var dest := Rect2(lx - mirror_w * 0.5, y_top + draw_h, mirror_w, -draw_h)
				draw_texture_rect(lamp_tex, dest, false, Color(lamp_color.r, lamp_color.g, lamp_color.b, lamp_color.a * strength))

		# 2. Real-time symmetric protagonist reflection silhouette proxy.
		if player_visible and player_tex != null and player_opacity > 0.01:
			var air_gap := clampf(player_height_above * 0.32, 0.0, max_depth * 0.52)
			var y_top := surface_y + air_gap
			var avail_h := maxf(0.0, pool_rect.end.y - y_top)
			if avail_h > 4.0:
				var draw_h := minf(player_draw_size.y, avail_h)
				var draw_w := player_draw_size.x * (-1.0 if player_flip_h else 1.0)
				var x_left := player_world_x - draw_w * 0.5
				var dest := Rect2(x_left, y_top + draw_h, draw_w, -draw_h)
				draw_texture_rect(player_tex, dest, false, Color(0.86, 0.94, 0.98, player_opacity))


class WaterBasin extends Node2D:
	var basin_id: String = ""
	var surface_y: float = 0.0
	var pool_rect: Rect2 = Rect2()
	var sheet_quad: WaterSheetQuad = null
	var proxy_layer: WaterReflectionProxyLayer = null
	var sheet_material: ShaderMaterial = null
	var proxy_material: ShaderMaterial = null
	var lamps: Array[Dictionary] = []
	var has_player_reflection: bool = false
	var player_reflection_alpha: float = 0.0

	func configure_basin(id_value: String, rect_value: Rect2, pal: Dictionary, lamp_entries: Array[Dictionary]) -> void:
		basin_id = id_value
		name = id_value
		z_index = -1
		surface_y = rect_value.position.y
		# Slight 2px overlap onto walkable lip so water meniscus hugs the stone edge seamlessly.
		pool_rect = Rect2(rect_value.position.x, rect_value.position.y - 2.0, rect_value.size.x, rect_value.size.y + 2.0)
		lamps = lamp_entries

		sheet_material = ShaderMaterial.new()
		sheet_material.shader = PLANAR_WATER_SHADER
		sheet_material.set_shader_parameter("proxy_mode", 0.0)
		sheet_material.set_shader_parameter("deep_color", pal.deep)
		sheet_material.set_shader_parameter("shallow_color", pal.shallow)
		sheet_material.set_shader_parameter("rim_highlight", pal.rim)
		sheet_material.set_shader_parameter("reflection_tint", pal.tint)
		sheet_material.set_shader_parameter("wave_amplitude", float(pal.wave_amp))
		sheet_material.set_shader_parameter("wave_frequency", float(pal.wave_freq))
		sheet_material.set_shader_parameter("wave_speed", float(pal.wave_speed))
		sheet_material.set_shader_parameter("pool_size", pool_rect.size)

		var l0 := Vector4(-1.0, 0.0, 0.0, 1.0)
		var l1 := Vector4(-1.0, 0.0, 0.0, 1.0)
		if lamps.size() >= 1:
			var nx0 := clampf((float(lamps[0].x) - pool_rect.position.x) / maxf(pool_rect.size.x, 1.0), 0.0, 1.0)
			l0 = Vector4(nx0, 0.88, float(lamps[0].strength), 1.0)
		if lamps.size() >= 2:
			var nx1 := clampf((float(lamps[1].x) - pool_rect.position.x) / maxf(pool_rect.size.x, 1.0), 0.0, 1.0)
			l1 = Vector4(nx1, 0.88, float(lamps[1].strength), 1.0)
		sheet_material.set_shader_parameter("lamp_0", l0)
		sheet_material.set_shader_parameter("lamp_1", l1)

		proxy_material = ShaderMaterial.new()
		proxy_material.shader = PLANAR_WATER_SHADER
		proxy_material.set_shader_parameter("proxy_mode", 1.0)
		proxy_material.set_shader_parameter("reflection_tint", pal.tint)
		proxy_material.set_shader_parameter("wave_amplitude", float(pal.wave_amp) * 1.15)
		proxy_material.set_shader_parameter("wave_frequency", float(pal.wave_freq))
		proxy_material.set_shader_parameter("wave_speed", float(pal.wave_speed))
		proxy_material.set_shader_parameter("pool_size", pool_rect.size)

		sheet_quad = WaterSheetQuad.new()
		sheet_quad.name = "WaterMirrorSheet"
		sheet_quad.pool_rect = pool_rect
		sheet_quad.quad_tex = preload("res://scripts/planar_water_reflections.gd").white_quad_texture()
		sheet_quad.material = sheet_material
		add_child(sheet_quad)

		proxy_layer = WaterReflectionProxyLayer.new()
		proxy_layer.name = "WaterReflectionProxies"
		proxy_layer.pool_rect = pool_rect
		proxy_layer.lamps = lamps
		proxy_layer.lamp_tex = preload("res://scripts/planar_water_reflections.gd").lamp_bell_proxy_texture()
		proxy_layer.lamp_color = pal.lamp_warm
		proxy_layer.material = proxy_material
		add_child(proxy_layer)


class WaterRippleOverlay extends Node2D:
	var owner_water: Node2D = null
	var custom_bounds: Rect2 = Rect2()

	func _init() -> void:
		name = "WaterRippleOverlay"
		z_index = 2

	func _enter_tree() -> void:
		apply_cull_bounds()

	func apply_cull_bounds() -> void:
		var ci := get_canvas_item()
		if not ci.is_valid():
			return
		if custom_bounds.has_area():
			RenderingServer.canvas_item_set_custom_rect(ci, true, custom_bounds)
		else:
			RenderingServer.canvas_item_set_custom_rect(ci, false, Rect2())

	func _draw() -> void:
		if is_instance_valid(owner_water):
			owner_water._draw_ripples(self)


var theme_id: String = "moss_cavern"
var region_id: String = ""
var palette: Dictionary = WATER_PALETTES["moss_cavern"]
var elapsed: float = 0.0
var basins: Array[WaterBasin] = []
var _motion_bounds: Array[Rect2] = []
var basins_by_id: Dictionary = {}
var ripple_overlay: WaterRippleOverlay = null
var total_ripples_spawned: int = 0
var last_ripple_event: String = ""
var total_droplets_spawned: int = 0
var blade_wake_count: int = 0
var plume_splash_count: int = 0
var last_splash_event: String = ""

var _motion := DECORATIVE_MOTION.new()
var _rip_x := PackedFloat32Array()
var _rip_y := PackedFloat32Array()
var _rip_age := PackedFloat32Array()
var _rip_life := PackedFloat32Array()
var _rip_max_r := PackedFloat32Array()
var _rip_strength := PackedFloat32Array()
var _rip_basin_idx := PackedInt32Array()
var _rip_cursor: int = 0
var _active_ripples: int = 0

var _drop_x := PackedFloat32Array()
var _drop_y := PackedFloat32Array()
var _drop_vx := PackedFloat32Array()
var _drop_vy := PackedFloat32Array()
var _drop_age := PackedFloat32Array()
var _drop_life := PackedFloat32Array()
var _drop_size := PackedFloat32Array()
var _drop_surface_y := PackedFloat32Array()
var _drop_basin_idx := PackedInt32Array()
var _drop_cursor: int = 0
var _active_droplets: int = 0

var _crown_x := PackedFloat32Array()
var _crown_y := PackedFloat32Array()
var _crown_age := PackedFloat32Array()
var _crown_life := PackedFloat32Array()
var _crown_height := PackedFloat32Array()
var _crown_spread := PackedFloat32Array()
var _crown_strength := PackedFloat32Array()
var _crown_basin_idx := PackedInt32Array()
var _crown_cursor: int = 0
var _active_crowns: int = 0
var _crown_poly := PackedVector2Array()

var _has_prev_player: bool = false
var _prev_player_pos: Vector2 = Vector2.ZERO
var _prev_player_vel: Vector2 = Vector2.ZERO
var _prev_on_floor: bool = true
var _prev_attack_timer: float = 0.0
var _prev_attack_sample_index: int = -1
var _prev_attack_name: StringName = &""
var _prev_attack_vfx_started: bool = false
var _prev_skill_active: bool = false
var _prev_skill_identity: String = ""
var _prev_skill_cast_serial: int = -1
var _peak_fall_vy: float = 0.0
var _dive_plume_armed: bool = false
var _dive_plume_paid: bool = false
var _wade_dist: float = 0.0
var _step_cd: float = 0.0
var _dash_cd: float = 0.0
var _turn_cd: float = 0.0
var _last_player_reflection_basin: String = ""
var _last_player_reflection_alpha: float = 0.0


func _init() -> void:
	name = NODE_NAME
	_rip_x.resize(RIPPLE_CAPACITY)
	_rip_y.resize(RIPPLE_CAPACITY)
	_rip_age.resize(RIPPLE_CAPACITY)
	_rip_life.resize(RIPPLE_CAPACITY)
	_rip_max_r.resize(RIPPLE_CAPACITY)
	_rip_strength.resize(RIPPLE_CAPACITY)
	_rip_basin_idx.resize(RIPPLE_CAPACITY)
	for i in RIPPLE_CAPACITY:
		_rip_life[i] = 0.0
		_rip_basin_idx[i] = -1
	_drop_x.resize(DROPLET_CAPACITY)
	_drop_y.resize(DROPLET_CAPACITY)
	_drop_vx.resize(DROPLET_CAPACITY)
	_drop_vy.resize(DROPLET_CAPACITY)
	_drop_age.resize(DROPLET_CAPACITY)
	_drop_life.resize(DROPLET_CAPACITY)
	_drop_size.resize(DROPLET_CAPACITY)
	_drop_surface_y.resize(DROPLET_CAPACITY)
	_drop_basin_idx.resize(DROPLET_CAPACITY)
	for i in DROPLET_CAPACITY:
		_drop_life[i] = 0.0
		_drop_basin_idx[i] = -1
	_crown_x.resize(CROWN_CAPACITY)
	_crown_y.resize(CROWN_CAPACITY)
	_crown_age.resize(CROWN_CAPACITY)
	_crown_life.resize(CROWN_CAPACITY)
	_crown_height.resize(CROWN_CAPACITY)
	_crown_spread.resize(CROWN_CAPACITY)
	_crown_strength.resize(CROWN_CAPACITY)
	_crown_basin_idx.resize(CROWN_CAPACITY)
	for i in CROWN_CAPACITY:
		_crown_life[i] = 0.0
		_crown_basin_idx[i] = -1
	_crown_poly.resize(4)


static func normalize_theme(raw_theme: String, config: Dictionary) -> String:
	var key := raw_theme.strip_edges().to_lower()
	if key == "moss_bell":
		key = "moss_cavern"
	if WATER_PALETTES.has(key):
		return key
	var cid := String(config.get("id", ""))
	if cid.contains("ch02") or cid.contains("rain_foundry"):
		return "rain_foundry"
	if cid.contains("ch05") or cid.contains("obsidian"):
		return "obsidian_pilgrim"
	return "moss_cavern"


static func should_attach(config: Dictionary, resolved_theme: String) -> bool:
	if not (config is Dictionary):
		return false
	var custom: Variant = config.get("water_surfaces", [])
	if custom is Array and not custom.is_empty():
		return true
	var cid := String(config.get("id", ""))
	if CHAPTER_BASIN_SPECS.has(cid):
		return true
	return resolved_theme in ["moss_cavern", "rain_foundry", "obsidian_pilgrim"] and CHAPTER_BASIN_SPECS.has(cid)


static func attach(parent: Node, config: Dictionary, raw_theme: String = "") -> Node2D:
	if not is_instance_valid(parent) or not (config is Dictionary):
		return null
	var resolved_theme := normalize_theme(raw_theme, config)
	var specs := collect_basin_rects(config)
	if specs.is_empty():
		return null
	var stale := parent.get_node_or_null(NODE_NAME)
	if stale != null:
		parent.remove_child(stale)
		stale.free()
	var node := new()
	node.configure(config, resolved_theme, specs)
	parent.add_child(node)
	return node


static func collect_basin_rects(config: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not (config is Dictionary):
		return out
	var platforms_by_id := {}
	for entry in config.get("platforms", []):
		if not (entry is Dictionary):
			continue
		var pid := String((entry as Dictionary).get("id", ""))
		var r_arr: Variant = (entry as Dictionary).get("rect", [])
		if not pid.is_empty() and r_arr is Array and r_arr.size() >= 4:
			var rect := Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
			if rect.size.x > 24.0 and rect.size.y > 4.0:
				platforms_by_id[pid] = rect

	var cid := String(config.get("id", ""))
	if CHAPTER_BASIN_SPECS.has(cid):
		for spec in CHAPTER_BASIN_SPECS[cid]:
			var pid := String(spec.get("platform_id", ""))
			if not platforms_by_id.has(pid):
				continue
			var prect: Rect2 = platforms_by_id[pid]
			var depth := clampf(float(spec.get("depth", prect.size.y)), 18.0, maxf(prect.size.y + 8.0, 24.0))
			out.append({
				"id": String(spec.get("id", "water_" + pid)),
				"platform_id": pid,
				"rect": Rect2(prect.position.x + 4.0, prect.position.y, maxf(16.0, prect.size.x - 8.0), depth),
			})

	var custom: Variant = config.get("water_surfaces", [])
	if custom is Array:
		for idx in (custom as Array).size():
			var item: Variant = custom[idx]
			if not (item is Dictionary):
				continue
			var d := item as Dictionary
			var r_raw: Variant = d.get("rect", [])
			var rect := Rect2()
			if r_raw is Rect2:
				rect = r_raw
			elif r_raw is Array and r_raw.size() >= 4:
				rect = Rect2(float(r_raw[0]), float(r_raw[1]), float(r_raw[2]), float(r_raw[3]))
			if rect.size.x > 12.0 and rect.size.y > 6.0:
				out.append({
					"id": String(d.get("id", "custom_water_%d" % idx)),
					"platform_id": String(d.get("platform_id", "")),
					"rect": rect,
				})
	return out


static func _collect_lamp_sources(config: Dictionary, cid: String) -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	for sp in config.get("save_points", []):
		if sp is Dictionary:
			var pos: Variant = (sp as Dictionary).get("position", [])
			if pos is Array and pos.size() >= 2:
				sources.append({"x": float(pos[0]), "y": float(pos[1]) - 36.0, "strength": 0.92, "kind": "shrine"})
	for pb in config.get("pogo_bells", []):
		if pb is Dictionary:
			var pos: Variant = (pb as Dictionary).get("position", [])
			if pos is Array and pos.size() >= 2:
				sources.append({"x": float(pos[0]), "y": float(pos[1]), "strength": 0.74, "kind": "bell"})
	if cid == "demo_ch05_obsidian_pilgrim_road":
		for brazier in OBSIDIAN_BRAZIERS:
			sources.append({"x": brazier.x, "y": brazier.y - 34.0, "strength": 0.88, "kind": "brazier"})
	return sources


func configure(config: Dictionary, resolved_theme: String, precollected_specs: Array[Dictionary] = []) -> void:
	name = NODE_NAME
	theme_id = resolved_theme if WATER_PALETTES.has(resolved_theme) else "moss_cavern"
	palette = WATER_PALETTES[theme_id]
	region_id = String(config.get("id", ""))
	elapsed = 0.0
	for child in get_children():
		remove_child(child)
		child.free()
	basins.clear()
	_motion_bounds.clear()
	basins_by_id.clear()
	clear_ripples()
	clear_droplets()
	total_droplets_spawned = 0
	blade_wake_count = 0
	plume_splash_count = 0
	last_splash_event = ""

	var specs := precollected_specs if not precollected_specs.is_empty() else collect_basin_rects(config)
	var all_lamps := _collect_lamp_sources(config, region_id)
	for spec in specs:
		var rect: Rect2 = spec.rect
		var local_lamps: Array[Dictionary] = []
		for lamp in all_lamps:
			var lx := float(lamp.x)
			var ly := float(lamp.y)
			if lx >= rect.position.x - 28.0 and lx <= rect.end.x + 28.0 and ly <= rect.position.y + 12.0 and rect.position.y - ly <= 280.0:
				local_lamps.append({
					"x": lx,
					"height": maxf(4.0, rect.position.y - ly),
					"strength": float(lamp.strength),
					"kind": String(lamp.kind),
				})
		# Ensure every major mirror pool / cistern has at least one gentle ambient bell-lantern reflection accent if none authored directly overhead.
		if local_lamps.is_empty() and rect.size.x >= 320.0:
			local_lamps.append({
				"x": rect.get_center().x,
				"height": 48.0,
				"strength": 0.52,
				"kind": "ambient_lamp",
			})
		var basin := WaterBasin.new()
		basin.configure_basin(String(spec.id), rect, palette, local_lamps)
		add_child(basin)
		basins.append(basin)
		_motion_bounds.append(basin.pool_rect)
		basins_by_id[basin.basin_id] = basin

	ripple_overlay = WaterRippleOverlay.new()
	ripple_overlay.owner_water = self
	var merged_water_bounds := Rect2()
	for b_rect in _motion_bounds:
		var grown := b_rect.grow(120.0)
		merged_water_bounds = merged_water_bounds.merge(grown) if merged_water_bounds.has_area() else grown
	ripple_overlay.custom_bounds = merged_water_bounds
	add_child(ripple_overlay)
	ripple_overlay.apply_cull_bounds()


func clear_ripples() -> void:
	for i in RIPPLE_CAPACITY:
		_rip_life[i] = 0.0
		_rip_basin_idx[i] = -1
	_active_ripples = 0
	_rip_cursor = 0
	_sync_basin_ripple_uniforms()
	if is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()


func clear_droplets() -> void:
	for i in DROPLET_CAPACITY:
		_drop_life[i] = 0.0
		_drop_basin_idx[i] = -1
	_active_droplets = 0
	_drop_cursor = 0
	for i in CROWN_CAPACITY:
		_crown_life[i] = 0.0
		_crown_basin_idx[i] = -1
	_active_crowns = 0
	_crown_cursor = 0
	if is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()


func active_droplet_count() -> int:
	return _active_droplets


func active_crown_count() -> int:
	return _active_crowns


func mean_active_droplet_vx() -> float:
	if _active_droplets <= 0:
		return 0.0
	var sum_vx := 0.0
	var n := 0
	for i in DROPLET_CAPACITY:
		if _drop_life[i] > 0.0:
			sum_vx += _drop_vx[i]
			n += 1
	return sum_vx / float(maxi(n, 1))


func active_droplet_vx_bounds() -> Vector2:
	if _active_droplets <= 0:
		return Vector2.ZERO
	var min_vx := INF
	var max_vx := -INF
	for i in DROPLET_CAPACITY:
		if _drop_life[i] > 0.0:
			min_vx = minf(min_vx, _drop_vx[i])
			max_vx = maxf(max_vx, _drop_vx[i])
	return Vector2(min_vx, max_vx) if min_vx <= max_vx else Vector2.ZERO


func get_pool_count() -> int:
	return basins.size()


func get_pool_ids() -> Array[String]:
	var ids: Array[String] = []
	for b in basins:
		ids.append(b.basin_id)
	return ids


func find_pool(pool_id: String) -> Node2D:
	return basins_by_id.get(pool_id, null) as Node2D


func active_ripple_count() -> int:
	return _active_ripples


func get_lamp_reflection_total() -> int:
	var count := 0
	for b in basins:
		count += b.lamps.size()
	return count


func get_player_reflection_snapshot() -> Dictionary:
	return {
		"active": _last_player_reflection_alpha > 0.01,
		"basin_id": _last_player_reflection_basin,
		"alpha": _last_player_reflection_alpha,
	}


func find_basin_index_at(world_pos: Vector2, y_tolerance: float = 26.0) -> int:
	for idx in basins.size():
		var r := basins[idx].pool_rect
		if world_pos.x >= r.position.x - 6.0 and world_pos.x <= r.end.x + 6.0:
			if absf(world_pos.y - basins[idx].surface_y) <= y_tolerance:
				return idx
	return -1


func spawn_ripple(world_pos: Vector2, strength: float = 1.0, event_kind: String = "wade") -> bool:
	if not DECORATIVE_MOTION.enabled or not world_pos.is_finite():
		return false
	var b_idx := find_basin_index_at(world_pos, 36.0)
	if b_idx < 0:
		return false
	var basin := basins[b_idx]
	var slot := _rip_cursor
	_rip_cursor = (_rip_cursor + 1) % RIPPLE_CAPACITY
	if _rip_life[slot] <= 0.0:
		_active_ripples += 1
	var clamped_strength := clampf(strength, 0.35, 1.65)
	_rip_x[slot] = clampf(world_pos.x, basin.pool_rect.position.x + 6.0, basin.pool_rect.end.x - 6.0)
	_rip_y[slot] = basin.surface_y
	_rip_age[slot] = 0.0
	_rip_life[slot] = lerpf(0.46, 0.76, clampf((clamped_strength - 0.35) / 1.3, 0.0, 1.0))
	_rip_max_r[slot] = lerpf(28.0, 74.0, clampf((clamped_strength - 0.35) / 1.3, 0.0, 1.0))
	_rip_strength[slot] = clamped_strength
	_rip_basin_idx[slot] = b_idx
	total_ripples_spawned += 1
	last_ripple_event = event_kind
	_sync_basin_ripple_uniforms()
	if is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()
	return true


func _push_ripple_slot(b_idx: int, world_x: float, strength: float, max_r: float, life: float, event_kind: String) -> void:
	var basin := basins[b_idx]
	var slot := _rip_cursor
	_rip_cursor = (_rip_cursor + 1) % RIPPLE_CAPACITY
	if _rip_life[slot] <= 0.0:
		_active_ripples += 1
	_rip_x[slot] = clampf(world_x, basin.pool_rect.position.x + 6.0, basin.pool_rect.end.x - 6.0)
	_rip_y[slot] = basin.surface_y
	_rip_age[slot] = 0.0
	_rip_life[slot] = life
	_rip_max_r[slot] = max_r
	_rip_strength[slot] = clampf(strength, 0.35, 1.75)
	_rip_basin_idx[slot] = b_idx
	total_ripples_spawned += 1
	last_ripple_event = event_kind


func _push_droplet_slot(b_idx: int, wx: float, wy: float, vx: float, vy: float, life: float, size_px: float) -> void:
	var basin := basins[b_idx]
	var slot := _drop_cursor
	_drop_cursor = (_drop_cursor + 1) % DROPLET_CAPACITY
	if _drop_life[slot] <= 0.0:
		_active_droplets += 1
	_drop_x[slot] = clampf(wx, basin.pool_rect.position.x + 3.0, basin.pool_rect.end.x - 3.0)
	_drop_y[slot] = wy
	_drop_vx[slot] = vx
	_drop_vy[slot] = vy
	_drop_age[slot] = 0.0
	_drop_life[slot] = life
	_drop_size[slot] = size_px
	_drop_surface_y[slot] = basin.surface_y
	_drop_basin_idx[slot] = b_idx
	total_droplets_spawned += 1


func spawn_blade_slash_wake(world_pos: Vector2, swing_dir: Vector2, strength: float = 1.0) -> int:
	if not DECORATIVE_MOTION.enabled or not world_pos.is_finite():
		return 0
	var h_dir := 1.0 if swing_dir.x >= 0.0 else -1.0
	if absf(swing_dir.x) < 0.05:
		h_dir = 1.0
	var b_idx := find_basin_index_at(world_pos, BLADE_WATER_REACH_Y)
	if b_idx < 0:
		b_idx = find_basin_index_at(Vector2(world_pos.x + h_dir * 26.0, world_pos.y), BLADE_WATER_REACH_Y)
	if b_idx < 0:
		return 0
	var basin := basins[b_idx]
	var carve_x := clampf(world_pos.x + h_dir * 12.0, basin.pool_rect.position.x + 10.0, basin.pool_rect.end.x - 10.0)
	var surf_y := basin.surface_y
	var str_c := clampf(strength, 0.75, 1.45)

	# Fast twin expanding ripples carving along the blade-wind vector.
	_push_ripple_slot(b_idx, carve_x - h_dir * 10.0, 1.12 * str_c, 52.0 * str_c, 0.44, "blade_wake")
	_push_ripple_slot(b_idx, carve_x + h_dir * 18.0, 1.38 * str_c, 74.0 * str_c, 0.54, "blade_wake")
	_sync_basin_ripple_uniforms()

	# 5..8 arcing translucent biome-tinted water droplets following swing direction.
	var drop_count := clampi(int(round(lerpf(6.0, 8.0, clampf((str_c - 0.85) / 0.55, 0.0, 1.0)))), 5, 8)
	for k in drop_count:
		var frac := float(k) / float(maxi(drop_count - 1, 1))
		var vx := h_dir * lerpf(112.0, 268.0, frac) * str_c
		var vy := -lerpf(124.0, 246.0, sin(frac * PI * 0.76 + 0.20)) * str_c
		var sx := carve_x + h_dir * lerpf(-6.0, 22.0, frac)
		var life := lerpf(0.32, 0.54, frac)
		var sz := lerpf(2.3, 3.7, 1.0 - absf(frac - 0.55))
		_push_droplet_slot(b_idx, sx, surf_y - 2.0, vx, vy, life, sz)

	blade_wake_count += 1
	last_splash_event = "blade_wake"
	if is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()
	return drop_count


func spawn_plume_splash(world_pos: Vector2, impact_vy: float = 540.0, event_kind: String = "heavy_land") -> int:
	if not DECORATIVE_MOTION.enabled or not world_pos.is_finite():
		return 0
	var b_idx := find_basin_index_at(world_pos, 42.0)
	if b_idx < 0:
		return 0
	var basin := basins[b_idx]
	var impact_x := clampf(world_pos.x, basin.pool_rect.position.x + 12.0, basin.pool_rect.end.x - 12.0)
	var surf_y := basin.surface_y
	var intensity := clampf(maxf(impact_vy, 480.0) / 520.0, 0.92, 1.50)

	# High-amplitude dual concentric shock-ripples.
	_push_ripple_slot(b_idx, impact_x, 1.64, 92.0 * intensity, 0.82, event_kind)
	_push_ripple_slot(b_idx, impact_x, 1.28, 54.0 * intensity, 0.58, event_kind)
	_sync_basin_ripple_uniforms()

	# Symmetric V-Crown splash plume sheet.
	var c_slot := _crown_cursor
	_crown_cursor = (_crown_cursor + 1) % CROWN_CAPACITY
	if _crown_life[c_slot] <= 0.0:
		_active_crowns += 1
	_crown_x[c_slot] = impact_x
	_crown_y[c_slot] = surf_y
	_crown_age[c_slot] = 0.0
	_crown_life[c_slot] = 0.34
	_crown_height[c_slot] = lerpf(26.0, 42.0, clampf((intensity - 0.92) / 0.58, 0.0, 1.0))
	_crown_spread[c_slot] = lerpf(24.0, 40.0, clampf((intensity - 0.92) / 0.58, 0.0, 1.0))
	_crown_strength[c_slot] = intensity
	_crown_basin_idx[c_slot] = b_idx

	# Symmetric twin-wing crown droplets (4 left + 4 right = 8 droplets).
	var spawned := 0
	for side: float in [-1.0, 1.0]:
		for tier in 4:
			var t := float(tier) / 3.0
			var vx := side * lerpf(62.0, 198.0, t) * intensity
			var vy := -lerpf(296.0, 168.0, t) * intensity
			var sx := impact_x + side * lerpf(4.0, 14.0, t)
			var life := lerpf(0.38, 0.58, 1.0 - t * 0.45)
			var sz := lerpf(3.5, 2.3, t)
			_push_droplet_slot(b_idx, sx, surf_y - 2.5, vx, vy, life, sz)
			spawned += 1

	plume_splash_count += 1
	last_splash_event = event_kind
	if is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()
	return spawned


func _resolve_player() -> Node2D:
	var host := LEVEL_HOST.of(self)
	if not is_instance_valid(host):
		return null
	var p: Variant = host.get("player")
	return p as Node2D if p is Node2D and is_instance_valid(p) else null


func _sprite_frame(sprite: AnimatedSprite2D) -> Texture2D:
	if sprite == null or sprite.sprite_frames == null:
		return null
	var bank := sprite.sprite_frames
	var anim := sprite.animation
	if not bank.has_animation(anim) or bank.get_frame_count(anim) <= 0:
		return null
	return bank.get_frame_texture(anim, clampi(sprite.frame, 0, bank.get_frame_count(anim) - 1))


func _extract_player_sprite_state(player: Node2D) -> Dictionary:
	var spr := PLAYER_ACROBATICS.get_rig(player) as AnimatedSprite2D
	var tex: Texture2D = null
	if spr != null and spr.is_visible_in_tree() and spr.self_modulate.a > 0.01:
		tex = _sprite_frame(spr)
	if tex == null:
		spr = player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		tex = _sprite_frame(spr)
	if tex == null:
		return {
			"texture": fallback_hero_silhouette_texture(),
			"flip_h": &"facing" in player and int(player.get("facing")) < 0,
			"size": Vector2(48.0, 68.0),
		}
	var ts := tex.get_size()
	var draw_size := Vector2(
		clampf(ts.x * absf(spr.scale.x) * 0.52, 34.0, 88.0),
		clampf(ts.y * absf(spr.scale.y) * 0.46, 28.0, 78.0)
	)
	return {"texture": tex, "flip_h": spr.flip_h, "size": draw_size}


func _sync_player_reflection_mirror(player: Node2D) -> bool:
	_last_player_reflection_basin = ""
	_last_player_reflection_alpha = 0.0
	var has_valid_player := player != null and player.is_visible_in_tree() and player.global_position.is_finite()
	var p_pos := player.global_position if has_valid_player else Vector2.INF
	var sprite_info := _extract_player_sprite_state(player) if has_valid_player else {}

	for idx in basins.size():
		var basin := basins[idx]
		var r := basin.pool_rect
		var inside_x := has_valid_player and p_pos.x >= r.position.x + 8.0 and p_pos.x <= r.end.x - 8.0
		var height_above := basin.surface_y - p_pos.y if has_valid_player else 9999.0
		var reflects := inside_x and height_above >= -14.0 and height_above <= 185.0
		if reflects:
			var h_norm := clampf(maxf(0.0, height_above) / 185.0, 0.0, 1.0)
			var edge_dist := minf(p_pos.x - r.position.x, r.end.x - p_pos.x)
			var edge_fade := clampf(edge_dist / 28.0, 0.0, 1.0)
			var alpha := (1.0 - h_norm * 0.78) * edge_fade * 0.76
			basin.has_player_reflection = alpha > 0.01
			basin.player_reflection_alpha = alpha
			var norm_x := clampf((p_pos.x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 1.0)
			var hw_uv := clampf(26.0 / maxf(r.size.x, 1.0), 0.02, 0.25)
			basin.sheet_material.set_shader_parameter("player_reflection", Vector4(norm_x, h_norm, alpha, hw_uv))
			var pl := basin.proxy_layer
			var next_tex: Texture2D = sprite_info.get("texture", null) as Texture2D
			var next_flip: bool = bool(sprite_info.get("flip_h", false))
			var next_size: Vector2 = sprite_info.get("size", Vector2(48.0, 68.0))
			var changed: bool = (not pl.player_visible) \
				or absf(pl.player_world_x - p_pos.x) > 0.35 \
				or absf(pl.player_height_above - maxf(0.0, height_above)) > 0.35 \
				or pl.player_tex != next_tex \
				or pl.player_flip_h != next_flip \
				or not pl.player_draw_size.is_equal_approx(next_size)
			pl.player_visible = true
			pl.player_tex = next_tex
			pl.player_flip_h = next_flip
			pl.player_draw_size = next_size
			pl.player_world_x = p_pos.x
			pl.player_height_above = maxf(0.0, height_above)
			pl.player_opacity = alpha
			if changed:
				pl.queue_redraw()
			if alpha > _last_player_reflection_alpha:
				_last_player_reflection_alpha = alpha
				_last_player_reflection_basin = basin.basin_id
		else:
			if basin.has_player_reflection or basin.proxy_layer.player_visible:
				basin.has_player_reflection = false
				basin.player_reflection_alpha = 0.0
				basin.sheet_material.set_shader_parameter("player_reflection", Vector4(-1.0, 0.0, 0.0, 0.06))
				basin.proxy_layer.player_visible = false
				basin.proxy_layer.player_opacity = 0.0
				basin.proxy_layer.queue_redraw()
	return has_valid_player


func _update_player_reflection_and_wading(delta: float) -> void:
	var player := _resolve_player()
	if not _sync_player_reflection_mirror(player):
		_has_prev_player = false
		_prev_attack_timer = 0.0
		_prev_attack_sample_index = -1
		_prev_attack_name = &""
		_prev_attack_vfx_started = false
		_prev_skill_active = false
		_prev_skill_identity = ""
		_prev_skill_cast_serial = -1
		_dive_plume_armed = false
		_dive_plume_paid = false
		return
	var p_pos := player.global_position

	_step_cd = maxf(0.0, _step_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_turn_cd = maxf(0.0, _turn_cd - delta)

	var cur_vel: Vector2 = player.get("velocity") if player.get("velocity") is Vector2 else Vector2.ZERO
	var on_floor := bool(player.is_on_floor()) if player.has_method("is_on_floor") else true
	var dash_t := float(player.get("dash_timer")) if player.get("dash_timer") != null else 0.0
	var attack_t := float(player.get("attack_timer")) if player.get("attack_timer") != null else 0.0
	var facing_val := float(player.get("facing")) if player.get("facing") != null else (1.0 if cur_vel.x >= 0.0 else -1.0)
	if is_zero_approx(facing_val):
		facing_val = 1.0
	var raw_skill: Variant = player.get("active_skill")
	var has_skill := raw_skill is Dictionary and not (raw_skill as Dictionary).is_empty()
	var skill_identity := ""
	if has_skill:
		var sk_dict := raw_skill as Dictionary
		skill_identity = "%s:%s" % [String(sk_dict.get("id", "")), String(sk_dict.get("kind", ""))]
	var raw_sample_idx: Variant = player.get("attack_sample_index")
	var has_sample_idx := raw_sample_idx is int
	var attack_sample_idx := int(raw_sample_idx) if has_sample_idx else -1
	var raw_attack_name: Variant = player.get("current_attack")
	var cur_attack_name := StringName(raw_attack_name) if (raw_attack_name is StringName or raw_attack_name is String) else &""
	var raw_vfx_started: Variant = player.get("attack_vfx_started")
	var cur_vfx_started := bool(raw_vfx_started) if raw_vfx_started is bool else false
	var raw_skill_serial: Variant = player.get("last_skill_cast_serial")
	var has_skill_serial := raw_skill_serial is int
	var skill_cast_serial := int(raw_skill_serial) if has_skill_serial else -1
	var atk_dir := Vector2(facing_val, 0.0)
	var raw_dir: Variant = player.get("current_attack_direction")
	if raw_dir is Vector2 and (raw_dir as Vector2).length_squared() > 0.01:
		atk_dir = (raw_dir as Vector2).normalized()
	var is_dive_slash := (not on_floor) and attack_t > 0.0 and (
		atk_dir.y > 0.45
		or bool(player.get("traversal_downstrike_active"))
		or (player.has_meta(&"_crest_move_id") and StringName(player.get_meta(&"_crest_move_id")) == &"crimson_dive")
	)

	if on_floor and _prev_on_floor and attack_t <= 0.0 and not has_skill:
		_dive_plume_armed = false
		_dive_plume_paid = false
	elif not on_floor and attack_t <= 0.0 and not has_skill:
		_dive_plume_armed = false
		if cur_vel.y < -120.0:
			_dive_plume_paid = false

	# Blade-wind water carve or dive-slash arming on the first frame of a swing/skill,
	# including buffered back-to-back swings when one render frame spans >= 2 physics ticks.
	var attack_reloaded := attack_t > 0.0 and (
		_prev_attack_timer <= 0.0
		or attack_t > _prev_attack_timer + 0.005
		or (_has_prev_player and has_sample_idx and _prev_attack_sample_index >= 0 and attack_sample_idx != _prev_attack_sample_index)
		or (_has_prev_player and _prev_attack_timer > 0.0 and cur_attack_name != &"" and _prev_attack_name != &"" and cur_attack_name != _prev_attack_name)
		or (_has_prev_player and _prev_attack_timer > 0.0 and _prev_attack_vfx_started and not cur_vfx_started)
	)
	var skill_reloaded := has_skill and (
		not _prev_skill_active
		or (_has_prev_player and skill_identity != _prev_skill_identity)
		or (_has_prev_player and has_skill_serial and _prev_skill_cast_serial >= 0 and skill_cast_serial != _prev_skill_cast_serial)
	)
	var swing_started := attack_reloaded or skill_reloaded
	if swing_started and DECORATIVE_MOTION.enabled:
		if is_dive_slash:
			_dive_plume_armed = true
			_dive_plume_paid = false
			if find_basin_index_at(p_pos, 36.0) >= 0:
				spawn_plume_splash(p_pos, maxf(maxf(cur_vel.y, _peak_fall_vy), 530.0), "dive_plume")
				_dive_plume_paid = true
		else:
			var heavy_swing := has_skill or cur_attack_name == &"attack_2"
			var wake_origin := p_pos + Vector2(atk_dir.x * 20.0, 0.0)
			spawn_blade_slash_wake(wake_origin, atk_dir, 1.25 if heavy_swing else 1.0)

	if not _has_prev_player or _prev_player_pos.distance_squared_to(p_pos) > 240.0 * 240.0:
		_has_prev_player = true
		_prev_player_pos = p_pos
		_prev_player_vel = cur_vel
		_prev_on_floor = on_floor
		_prev_attack_timer = attack_t
		_prev_attack_sample_index = attack_sample_idx
		_prev_attack_name = cur_attack_name
		_prev_attack_vfx_started = cur_vfx_started
		_prev_skill_active = has_skill
		_prev_skill_identity = skill_identity
		_prev_skill_cast_serial = skill_cast_serial
		_peak_fall_vy = maxf(0.0, cur_vel.y) if not on_floor else 0.0
		_wade_dist = 0.0
		return

	if not on_floor:
		_peak_fall_vy = maxf(_peak_fall_vy, maxf(cur_vel.y, _prev_player_vel.y))
		if (_dive_plume_armed or is_dive_slash) and not _dive_plume_paid and DECORATIVE_MOTION.enabled:
			if find_basin_index_at(p_pos, 30.0) >= 0:
				spawn_plume_splash(p_pos, maxf(maxf(cur_vel.y, _peak_fall_vy), 530.0), "dive_plume")
				_dive_plume_paid = true

	var b_idx := find_basin_index_at(p_pos, 18.0)
	if b_idx >= 0:
		if not _prev_on_floor and on_floor:
			var impact_vy := maxf(_prev_player_vel.y, _peak_fall_vy)
			if not _dive_plume_paid:
				if _dive_plume_armed or is_dive_slash:
					spawn_plume_splash(p_pos, maxf(impact_vy, 530.0), "dive_plume")
					_dive_plume_paid = true
				elif impact_vy >= HEAVY_LAND_MIN_VY:
					spawn_plume_splash(p_pos, impact_vy, "heavy_land")
				else:
					var land_strength := clampf(maxf(impact_vy, 180.0) / 460.0, 0.75, 1.55)
					spawn_ripple(p_pos, land_strength, "land")
			_dive_plume_armed = false
			if attack_t <= 0.0 and not has_skill:
				_dive_plume_paid = false
			_peak_fall_vy = 0.0
			_wade_dist = 0.0
		elif _prev_on_floor and not on_floor and cur_vel.y < -120.0:
			spawn_ripple(_prev_player_pos, 0.92, "jump")
			_wade_dist = 0.0
		elif on_floor and DECORATIVE_MOTION.enabled:
			if dash_t > 0.0 and _dash_cd <= 0.0:
				spawn_ripple(p_pos, 1.15, "dash")
				_dash_cd = WADE_DASH_COOLDOWN
			elif _turn_cd <= 0.0 and absf(_prev_player_vel.x) > 150.0 and cur_vel.x * _prev_player_vel.x < -80.0:
				spawn_ripple(p_pos, 1.05, "turn")
				_turn_cd = WADE_TURN_COOLDOWN
			elif absf(cur_vel.x) > 48.0:
				_wade_dist += absf(p_pos.x - _prev_player_pos.x)
				if _wade_dist >= WADE_STEP_DISTANCE and _step_cd <= 0.0:
					_wade_dist = 0.0
					_step_cd = WADE_STEP_COOLDOWN
					spawn_ripple(p_pos, 0.72, "step")

	if on_floor:
		_peak_fall_vy = 0.0
		if not _prev_on_floor:
			_dive_plume_armed = false
			if attack_t <= 0.0 and not has_skill:
				_dive_plume_paid = false
	_prev_player_pos = p_pos
	_prev_player_vel = cur_vel
	_prev_on_floor = on_floor
	_prev_attack_timer = attack_t
	_prev_attack_sample_index = attack_sample_idx
	_prev_attack_name = cur_attack_name
	_prev_attack_vfx_started = cur_vfx_started
	_prev_skill_active = has_skill
	_prev_skill_identity = skill_identity
	_prev_skill_cast_serial = skill_cast_serial


func _step_ripples(dt: float) -> void:
	if _active_ripples <= 0:
		return
	var alive := 0
	for i in RIPPLE_CAPACITY:
		var life := _rip_life[i]
		if life <= 0.0:
			continue
		var next_age := _rip_age[i] + dt
		if next_age >= life:
			_rip_life[i] = 0.0
			_rip_basin_idx[i] = -1
			continue
		_rip_age[i] = next_age
		alive += 1
	_active_ripples = alive
	_sync_basin_ripple_uniforms()
	if is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()


func _sync_basin_ripple_uniforms() -> void:
	for b_idx in basins.size():
		var basin := basins[b_idx]
		var best0 := Vector4(-1.0, 0.0, 0.0, 0.0)
		var best1 := Vector4(-1.0, 0.0, 0.0, 0.0)
		for i in RIPPLE_CAPACITY:
			if _rip_life[i] <= 0.0 or _rip_basin_idx[i] != b_idx:
				continue
			var prog := clampf(_rip_age[i] / maxf(_rip_life[i], 0.001), 0.0, 1.0)
			var fade := (1.0 - prog) * clampf(_rip_strength[i], 0.3, 1.5)
			var w := maxf(basin.pool_rect.size.x, 1.0)
			var nx := clampf((_rip_x[i] - basin.pool_rect.position.x) / w, 0.0, 1.0)
			var rad_uv := lerpf(4.0, _rip_max_r[i], 1.0 - pow(1.0 - prog, 2.0)) / w
			var vec := Vector4(nx, rad_uv, clampf(fade, 0.0, 1.0), 0.0)
			if vec.z > best0.z:
				best1 = best0
				best0 = vec
			elif vec.z > best1.z:
				best1 = vec
		basin.sheet_material.set_shader_parameter("ripple_0", best0)
		basin.sheet_material.set_shader_parameter("ripple_1", best1)
		basin.proxy_material.set_shader_parameter("ripple_0", best0)
		basin.proxy_material.set_shader_parameter("ripple_1", best1)


func _step_droplets_and_crowns(dt: float) -> void:
	var dirty := false
	if _active_droplets > 0:
		dirty = true
		var alive_d := 0
		for i in DROPLET_CAPACITY:
			var life := _drop_life[i]
			if life <= 0.0:
				continue
			var next_age := _drop_age[i] + dt
			if next_age >= life:
				_drop_life[i] = 0.0
				_drop_basin_idx[i] = -1
				continue
			_drop_vy[i] += DROPLET_GRAVITY * dt
			_drop_x[i] += _drop_vx[i] * dt
			_drop_y[i] += _drop_vy[i] * dt
			if _drop_vy[i] > 0.0 and next_age > 0.07 and _drop_y[i] >= _drop_surface_y[i]:
				_drop_life[i] = 0.0
				_drop_basin_idx[i] = -1
				continue
			_drop_age[i] = next_age
			alive_d += 1
		_active_droplets = alive_d
	if _active_crowns > 0:
		dirty = true
		var alive_c := 0
		for i in CROWN_CAPACITY:
			var life := _crown_life[i]
			if life <= 0.0:
				continue
			var next_age := _crown_age[i] + dt
			if next_age >= life:
				_crown_life[i] = 0.0
				_crown_basin_idx[i] = -1
				continue
			_crown_age[i] = next_age
			alive_c += 1
		_active_crowns = alive_c
	if dirty and is_instance_valid(ripple_overlay):
		ripple_overlay.queue_redraw()


func _is_motion_frozen(host: Node) -> bool:
	if not is_instance_valid(host) or host.is_queued_for_deletion():
		return false
	if bool(host.get("world_loading")) or bool(host.get("chapter_transitioning")):
		return true
	var ov: Variant = host.get("active_overlay")
	if ov is String and not ov.is_empty():
		return true
	var p: Variant = host.get("player")
	if is_instance_valid(p):
		var hp: Variant = p.get("hp")
		if (hp is int or hp is float) and float(hp) <= 0.0:
			return true
		if bool(p.get("ui_input_locked")):
			return true
	return false


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
		return
	if not DECORATIVE_MOTION.enabled:
		_has_prev_player = false
		_sync_player_reflection_mirror(_resolve_player())
		if _active_ripples > 0:
			clear_ripples()
		if _active_droplets > 0 or _active_crowns > 0:
			clear_droplets()
		return
	if _is_motion_frozen(host):
		return
	var dt := minf(delta, 0.1)
	if _motion.step(self, dt, _motion_bounds):
		elapsed = _motion.elapsed
		for basin in basins:
			basin.sheet_material.set_shader_parameter("time_sec", elapsed)
			basin.proxy_material.set_shader_parameter("time_sec", elapsed)
	_update_player_reflection_and_wading(dt)
	if _active_ripples > 0:
		_step_ripples(dt)
	if _active_droplets > 0 or _active_crowns > 0:
		_step_droplets_and_crowns(dt)


func _draw_ripples(canvas: Node2D) -> void:
	if _active_ripples <= 0 and _active_droplets <= 0 and _active_crowns <= 0:
		return
	var has_cull := false
	var cull_rect := Rect2()
	var vp := canvas.get_viewport()
	var vrect := canvas.get_viewport_rect()
	if vp != null and vrect.has_area():
		var xform := vp.get_canvas_transform() * canvas.global_transform
		if xform.is_finite() and absf(xform.determinant()) > 0.0001:
			var inv := xform.affine_inverse()
			var tl := inv * vrect.position
			var tr := inv * Vector2(vrect.end.x, vrect.position.y)
			var bl := inv * Vector2(vrect.position.x, vrect.end.y)
			var br := inv * vrect.end
			cull_rect = Rect2(tl, Vector2.ZERO).expand(tr).expand(bl).expand(br).grow(VIEW_CULL_MARGIN)
			has_cull = true
	var base_col: Color = palette.ripple
	var rim_col: Color = palette.rim
	var shallow_col: Color = palette.shallow

	if _active_ripples > 0:
		for i in RIPPLE_CAPACITY:
			var life := _rip_life[i]
			if life <= 0.0:
				continue
			if has_cull and not cull_rect.has_point(Vector2(_rip_x[i], _rip_y[i])):
				continue
			var prog := clampf(_rip_age[i] / maxf(life, 0.001), 0.0, 1.0)
			var ease_p := 1.0 - pow(1.0 - prog, 2.1)
			var radius := lerpf(5.0, _rip_max_r[i], ease_p)
			var alpha := base_col.a * (1.0 - prog) * clampf(_rip_strength[i], 0.5, 1.25)
			if alpha <= 0.015:
				continue
			var center := Vector2(_rip_x[i], _rip_y[i] + 1.0)
			var col := Color(base_col.r, base_col.g, base_col.b, clampf(alpha, 0.0, 0.92))
			canvas.draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
			canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, col, lerpf(2.2, 0.9, prog), true)
			if prog < 0.72:
				canvas.draw_arc(
					Vector2.ZERO,
					radius * 0.58,
					0.0,
					TAU,
					22,
					Color(col.r, col.g, col.b, col.a * 0.56),
					lerpf(1.5, 0.7, prog),
					true
				)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _active_crowns > 0:
		for i in CROWN_CAPACITY:
			var life := _crown_life[i]
			if life <= 0.0:
				continue
			if has_cull and not cull_rect.has_point(Vector2(_crown_x[i], _crown_y[i])):
				continue
			var prog := clampf(_crown_age[i] / maxf(life, 0.001), 0.0, 1.0)
			var rise := sin(minf(prog * 1.35, 1.0) * PI * 0.82)
			var fade := (1.0 - prog) * (1.0 - prog * 0.35)
			if fade <= 0.02:
				continue
			var cx := _crown_x[i]
			var cy := _crown_y[i] + 1.0
			var h := _crown_height[i] * (0.35 + 0.75 * rise)
			var sp := _crown_spread[i] * lerpf(0.30, 1.15, prog)
			var sheet_c := Color(shallow_col.r, shallow_col.g, shallow_col.b, clampf(0.46 * fade, 0.0, 0.72))
			var crest_c := Color(rim_col.r, rim_col.g, rim_col.b, clampf(0.88 * fade, 0.0, 0.96))
			for side: float in [-1.0, 1.0]:
				var base_in := Vector2(cx + side * 2.5, cy)
				var base_out := Vector2(cx + side * (8.5 + sp * 0.35), cy)
				var tip_out := Vector2(cx + side * sp, cy - h)
				var tip_in := Vector2(cx + side * (sp * 0.54), cy - h * 0.78)
				_crown_poly[0] = base_in
				_crown_poly[1] = base_out
				_crown_poly[2] = tip_out
				_crown_poly[3] = tip_in
				canvas.draw_colored_polygon(_crown_poly, sheet_c)
				canvas.draw_line(base_out, tip_out, crest_c, lerpf(2.2, 1.0, prog), true)
				canvas.draw_line(tip_out, tip_in, crest_c, 1.3, true)

	if _active_droplets > 0:
		for i in DROPLET_CAPACITY:
			var life := _drop_life[i]
			if life <= 0.0:
				continue
			if has_cull and not cull_rect.has_point(Vector2(_drop_x[i], _drop_y[i])):
				continue
			var prog := clampf(_drop_age[i] / maxf(life, 0.001), 0.0, 1.0)
			var fade := 1.0 - prog * prog
			if fade <= 0.02:
				continue
			var pos := Vector2(_drop_x[i], _drop_y[i])
			var vel := Vector2(_drop_vx[i], _drop_vy[i])
			var tail := pos - vel * 0.024
			var sz := _drop_size[i] * lerpf(1.0, 0.62, prog)
			var trail_c := Color(base_col.r, base_col.g, base_col.b, clampf(base_col.a * 0.72 * fade, 0.0, 0.85))
			var bead_c := Color(rim_col.r, rim_col.g, rim_col.b, clampf(rim_col.a * 0.96 * fade, 0.0, 0.96))
			canvas.draw_line(tail, pos, trail_c, maxf(1.1, sz * 0.68), true)
			canvas.draw_circle(pos, maxf(1.0, sz * 0.54), bead_c)
