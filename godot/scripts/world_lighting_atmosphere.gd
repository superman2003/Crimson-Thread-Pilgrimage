extends Node2D
## Volumetric slanted God-Rays (z=-6 midplane + z=14 22% foreground kiss),
## additive ambient point-light pools, dual-depth bokeh dust motes with 6-biome
## God-Ray shaft glints, and an 8-slot zero-GC combat contact transient flash corona
## (90ms, 96px radius, ivory-gold core + cross-axis lens gleam, BLEND_MODE_ADD).
## Strictly governed by DecorativeMotion freeze contracts and CaveSight dark-room suppression.

const GOD_RAY_SHADER := preload("res://shaders/volumetric_god_ray.gdshader")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")

const FAR_MOTES_Z := -81
const MID_RAYS_Z := -6
const FORE_GLOW_Z := 14
const FORE_KISS_RATIO := 0.22
const HIT_FLASH_SLOTS := 8
const HIT_FLASH_DURATION := 0.09
const HIT_FLASH_RADIUS := 96.0
const FAR_MOTE_COUNT := 28
const NEAR_MOTE_COUNT := 14
const VIEW_CULL_MARGIN := 180.0

const MOTE_GLINT_STYLES := {
	"moss_cavern": "bell_pollen_ring",
	"rain_foundry": "steam_glint",
	"salt_archive": "salt_crystal_facet",
	"string_greenhouse": "biolum_double_halo",
	"obsidian_pilgrim": "ember_ash_spark",
	"silent_crown": "silver_needle_star",
}

const CHAPTER_LIGHTING := {
	"moss_cavern": {
		"angle_deg": 18.0,
		"ray_top": Color(0.741, 0.910, 0.557, 1.0), # #bde88e
		"ray_bot": Color(0.949, 0.855, 0.541, 1.0), # #f2da8a
		"ray_alpha": 0.30,
		"pool_color": Color(1.0, 0.690, 0.290, 0.20), # #ffb04a
		"hit_color": Color(1.0, 0.88, 0.62, 0.34),
		"mote_far": Color(0.74, 0.93, 0.58, 0.26),
		"mote_near": Color(0.96, 0.86, 0.55, 0.22),
		"mote_drift": Vector2(8.0, -11.0),
		"glint_primary": Color(1.0, 0.92, 0.56, 1.0),
		"glint_secondary": Color(0.84, 0.97, 0.62, 1.0),
		"corona_core": Color(1.0, 0.97, 0.86, 1.0),
		"corona_gleam": Color(1.0, 0.90, 0.58, 1.0),
	},
	"rain_foundry": {
		"angle_deg": -14.0,
		"ray_top": Color(0.424, 0.780, 0.859, 1.0), # #6cc7db
		"ray_bot": Color(0.350, 0.680, 0.790, 1.0),
		"ray_alpha": 0.28,
		"pool_color": Color(1.0, 0.478, 0.188, 0.24), # #ff7a30 warm forge contrast
		"hit_color": Color(1.0, 0.74, 0.44, 0.35),
		"mote_far": Color(0.50, 0.82, 0.90, 0.24),
		"mote_near": Color(1.0, 0.58, 0.26, 0.24),
		"mote_drift": Vector2(-14.0, 18.0),
		"glint_primary": Color(0.54, 0.92, 1.0, 1.0),
		"glint_secondary": Color(1.0, 0.69, 0.32, 1.0),
		"corona_core": Color(1.0, 0.96, 0.85, 1.0),
		"corona_gleam": Color(1.0, 0.78, 0.46, 1.0),
	},
	"salt_archive": {
		"angle_deg": 22.0,
		"ray_top": Color(1.0, 0.945, 0.831, 1.0), # #fff1d4
		"ray_bot": Color(0.910, 0.820, 0.680, 1.0),
		"ray_alpha": 0.31,
		"pool_color": Color(1.0, 0.745, 0.392, 0.20), # #ffbe64
		"hit_color": Color(1.0, 0.93, 0.78, 0.32),
		"mote_far": Color(1.0, 0.94, 0.82, 0.25),
		"mote_near": Color(1.0, 0.84, 0.58, 0.21),
		"mote_drift": Vector2(6.0, -7.0),
		"glint_primary": Color(1.0, 0.97, 0.88, 1.0),
		"glint_secondary": Color(1.0, 0.87, 0.58, 1.0),
		"corona_core": Color(1.0, 0.98, 0.91, 1.0),
		"corona_gleam": Color(1.0, 0.92, 0.72, 1.0),
	},
	"string_greenhouse": {
		"angle_deg": 15.0,
		"ray_top": Color(0.800, 0.949, 0.486, 1.0), # #ccf27c
		"ray_bot": Color(1.0, 0.941, 0.604, 1.0), # #fff09a
		"ray_alpha": 0.31,
		"pool_color": Color(0.604, 0.949, 0.490, 0.19), # #9af27d
		"hit_color": Color(0.88, 1.0, 0.68, 0.33),
		"mote_far": Color(0.76, 0.96, 0.52, 0.27),
		"mote_near": Color(1.0, 0.93, 0.58, 0.22),
		"mote_drift": Vector2(9.0, -9.5),
		"glint_primary": Color(0.78, 1.0, 0.54, 1.0),
		"glint_secondary": Color(1.0, 0.96, 0.66, 1.0),
		"corona_core": Color(0.98, 1.0, 0.88, 1.0),
		"corona_gleam": Color(0.90, 1.0, 0.64, 1.0),
	},
	"obsidian_pilgrim": {
		"angle_deg": -24.0,
		"ray_top": Color(1.0, 0.431, 0.220, 1.0), # #ff6e38
		"ray_bot": Color(0.788, 0.329, 0.384, 1.0), # #c95462
		"ray_alpha": 0.27,
		"pool_color": Color(1.0, 0.470, 0.196, 0.25), # #ff7832 brazier pools
		"hit_color": Color(1.0, 0.62, 0.38, 0.36),
		"mote_far": Color(1.0, 0.48, 0.24, 0.28),
		"mote_near": Color(1.0, 0.68, 0.34, 0.24),
		"mote_drift": Vector2(-22.0, -16.0),
		"glint_primary": Color(1.0, 0.66, 0.28, 1.0),
		"glint_secondary": Color(1.0, 0.88, 0.56, 1.0),
		"corona_core": Color(1.0, 0.95, 0.82, 1.0),
		"corona_gleam": Color(1.0, 0.72, 0.38, 1.0),
	},
	"silent_crown": {
		"angle_deg": 6.0,
		"ray_top": Color(0.804, 0.855, 1.0, 1.0), # #cddaff
		"ray_bot": Color(0.680, 0.745, 0.920, 1.0),
		"ray_alpha": 0.28,
		"pool_color": Color(1.0, 0.380, 0.470, 0.19), # #ff6178 crimson-gold silk halo
		"hit_color": Color(0.92, 0.94, 1.0, 0.34),
		"mote_far": Color(0.82, 0.87, 1.0, 0.25),
		"mote_near": Color(1.0, 0.64, 0.72, 0.20),
		"mote_drift": Vector2(4.0, -12.0),
		"glint_primary": Color(0.88, 0.93, 1.0, 1.0),
		"glint_secondary": Color(1.0, 0.62, 0.70, 1.0),
		"corona_core": Color(1.0, 0.98, 0.92, 1.0),
		"corona_gleam": Color(0.90, 0.94, 1.0, 1.0),
	},
}

const OBSIDIAN_BRAZIER_BASES := [
	Vector2(1232, 1798), Vector2(1896, 1596), Vector2(2514, 1398),
	Vector2(3178, 1224), Vector2(3196, 1014), Vector2(3224, 796),
	Vector2(3892, 662), Vector2(4256, 618),
]

static var _additive_material: CanvasItemMaterial
static var _radial_glow_tex: Texture2D
static var _mote_bokeh_tex: Texture2D
static var _white_quad_tex: Texture2D

var theme_id := "moss_cavern"
var region_id := ""
var elapsed := 0.0
var shafts: Array[Dictionary] = []
var ambient_pools: Array[Dictionary] = []
var dark_room_suppressed := false

var far_motes_node: FarBokehMotesLayer
var mid_rays_node: GodRayMidLayer
var fore_glow_node: ForeAtmosphereLayer
var _motion_anchor: Node2D
var _motion := DECORATIVE_MOTION.new()
var _ray_material: ShaderMaterial

# Preallocated 8-slot combat hit light ring buffer (zero per-frame GC).
var _hit_pos := PackedVector2Array()
var _hit_age := PackedFloat32Array()
var _hit_active := PackedByteArray()
var _hit_cursor := 0
var _seen_contacts := PackedInt64Array()
var _seen_cursor := 0
var _visible_shaft_indices := PackedInt32Array()
var _last_far_glint_count := 0
var _last_near_glint_count := 0
var _last_hit_corona_count := 0


class FarBokehMotesLayer extends Node2D:
	var owner_atmos: Variant
	var bokeh_tex: Texture2D

	func _draw() -> void:
		if owner_atmos != null:
			owner_atmos._draw_far_motes(self, bokeh_tex)


class GodRayMidLayer extends Node2D:
	var owner_atmos: Variant
	var quad_tex: Texture2D

	func _draw() -> void:
		if owner_atmos != null:
			owner_atmos._draw_mid_god_rays(self, quad_tex)


class ForeAtmosphereLayer extends Node2D:
	var owner_atmos: Variant
	var glow_tex: Texture2D
	var bokeh_tex: Texture2D

	func _draw() -> void:
		if owner_atmos != null:
			owner_atmos._draw_fore_atmosphere(self, glow_tex, bokeh_tex)


static func additive_material() -> CanvasItemMaterial:
	if _additive_material == null:
		_additive_material = CanvasItemMaterial.new()
		_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive_material


static func white_quad_texture() -> Texture2D:
	if _white_quad_tex != null:
		return _white_quad_tex
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white_quad_tex = ImageTexture.create_from_image(img)
	return _white_quad_tex


static func radial_glow_texture() -> Texture2D:
	if _radial_glow_tex != null:
		return _radial_glow_tex
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in size:
		var ny := (float(y) + 0.5 - half) / half
		for x in size:
			var nx := (float(x) + 0.5 - half) / half
			var r := sqrt(nx * nx + ny * ny)
			var falloff := pow(maxf(0.0, 1.0 - smoothstep(0.0, 1.0, r)), 2.1)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, falloff))
	_radial_glow_tex = ImageTexture.create_from_image(img)
	return _radial_glow_tex


static func mote_bokeh_texture() -> Texture2D:
	if _mote_bokeh_tex != null:
		return _mote_bokeh_tex
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in size:
		var ny := (float(y) + 0.5 - half) / half
		for x in size:
			var nx := (float(x) + 0.5 - half) / half
			var r := sqrt(nx * nx + ny * ny)
			# Soft out-of-focus bokeh disc with gentle bright core and feathered halo.
			var core := exp(-r * r * 4.2) * 0.72
			var disc := (1.0 - smoothstep(0.42, 1.0, r)) * 0.36
			var a := clampf((core + disc) * (1.0 - smoothstep(0.78, 1.0, r)), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_mote_bokeh_tex = ImageTexture.create_from_image(img)
	return _mote_bokeh_tex


var _view_rect := Rect2(0.0, 0.0, 1024.0, 576.0)
var _has_view := false
var _reduced_flash := false
var _drawn_once := false
var _last_view_rect := Rect2()
var _last_dark_suppressed := false
var _last_reduced_flash := false
var _last_hit_active_any := false


func configure(theme: String, chapter: Dictionary) -> void:
	name = "WorldLightingAtmosphere"
	theme_id = theme if CHAPTER_LIGHTING.has(theme) else "moss_cavern"
	region_id = String(chapter.get("id", ""))
	elapsed = 0.0
	dark_room_suppressed = false
	_drawn_once = false
	_last_view_rect = Rect2()
	_last_dark_suppressed = false
	_last_reduced_flash = false
	_last_hit_active_any = false
	_last_far_glint_count = 0
	_last_near_glint_count = 0
	_last_hit_corona_count = 0
	_visible_shaft_indices.clear()
	_init_hit_ring_buffer()
	_build_deterministic_shafts(chapter)
	_build_ambient_light_pools(chapter)
	if _motion_anchor == null:
		_motion_anchor = Node2D.new()
		_motion_anchor.name = "LightingMotionAnchor"
		add_child(_motion_anchor)
	if far_motes_node == null:
		far_motes_node = FarBokehMotesLayer.new()
		far_motes_node.name = "AtmosphereMotesFar"
		far_motes_node.z_as_relative = false
		far_motes_node.z_index = FAR_MOTES_Z
		far_motes_node.material = additive_material()
		add_child(far_motes_node)
	far_motes_node.owner_atmos = self
	far_motes_node.bokeh_tex = mote_bokeh_texture()
	if mid_rays_node == null:
		mid_rays_node = GodRayMidLayer.new()
		mid_rays_node.name = "GodRaysMid"
		mid_rays_node.z_as_relative = false
		mid_rays_node.z_index = MID_RAYS_Z
		_ray_material = ShaderMaterial.new()
		_ray_material.shader = GOD_RAY_SHADER
		mid_rays_node.material = _ray_material
		add_child(mid_rays_node)
	mid_rays_node.owner_atmos = self
	mid_rays_node.quad_tex = white_quad_texture()
	if fore_glow_node == null:
		fore_glow_node = ForeAtmosphereLayer.new()
		fore_glow_node.name = "AtmosphereGlowFore"
		fore_glow_node.z_as_relative = false
		fore_glow_node.z_index = FORE_GLOW_Z
		fore_glow_node.material = additive_material()
		add_child(fore_glow_node)
	fore_glow_node.owner_atmos = self
	fore_glow_node.glow_tex = radial_glow_texture()
	fore_glow_node.bokeh_tex = mote_bokeh_texture()
	_sync_shader_uniforms()


func _init_hit_ring_buffer() -> void:
	_hit_pos.resize(HIT_FLASH_SLOTS)
	_hit_age.resize(HIT_FLASH_SLOTS)
	_hit_active.resize(HIT_FLASH_SLOTS)
	for i in HIT_FLASH_SLOTS:
		_hit_pos[i] = Vector2.ZERO
		_hit_age[i] = 0.0
		_hit_active[i] = 0
	_hit_cursor = 0
	_seen_contacts.resize(32)
	for i in _seen_contacts.size():
		_seen_contacts[i] = 0
	_seen_cursor = 0


func _build_deterministic_shafts(chapter: Dictionary) -> void:
	shafts.clear()
	var cfg: Dictionary = CHAPTER_LIGHTING[theme_id]
	var angle_rad := deg_to_rad(float(cfg.angle_deg))
	var dir := Vector2(sin(angle_rad), cos(angle_rad)).normalized()
	var default_vis := String(chapter.get("cave_world", {}).get("visibility", "normal"))
	for room_var in chapter.get("map_rooms", []):
		if not (room_var is Dictionary):
			continue
		var room: Dictionary = room_var
		if String(room.get("visibility", default_vis)) == "dark":
			continue
		var raw_rect: Array = room.get("layout_rect", [])
		if raw_rect.size() < 4:
			continue
		var r := Rect2(float(raw_rect[0]), float(raw_rect[1]), float(raw_rect[2]), float(raw_rect[3]))
		if r.size.x < 180.0 or r.size.y < 160.0:
			continue
		var room_id := String(room.get("id", ""))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s|%s|%s|godray_v1" % [region_id, theme_id, room_id])
		var count := 1
		if r.size.x >= 1450.0:
			count = 3
		elif r.size.x >= 640.0:
			count = 2
		for idx in count:
			var slot_t := (float(idx) + 0.5) / float(count)
			var jitter := rng.randf_range(-0.08, 0.08)
			var anchor_x := r.position.x + r.size.x * clampf(0.14 + slot_t * 0.72 + jitter, 0.10, 0.90)
			var anchor_y := r.position.y - 24.0
			var length := clampf(r.size.y * rng.randf_range(0.96, 1.16), 380.0, 1280.0)
			var top_w := rng.randf_range(94.0, 164.0)
			var bot_w := top_w * rng.randf_range(1.48, 1.80)
			var top_center := Vector2(anchor_x, anchor_y)
			var bot_center := top_center + dir * length
			var p0 := top_center + Vector2(-top_w * 0.5, 0.0)
			var p1 := top_center + Vector2(top_w * 0.5, 0.0)
			var p2 := bot_center + Vector2(bot_w * 0.5, 0.0)
			var p3 := bot_center + Vector2(-bot_w * 0.5, 0.0)
			var local_pts := PackedVector2Array([
				p0 - top_center,
				p1 - top_center,
				p2 - top_center,
				p3 - top_center,
			])
			if not _is_valid_polygon(local_pts):
				continue
			var bounds := Rect2(p0, Vector2.ZERO).expand(p1).expand(p2).expand(p3)
			var strength := rng.randf_range(0.82, 1.12) * (1.0 if idx == 0 else 0.82)
			shafts.append({
				"p0": p0,
				"p1": p1,
				"p2": p2,
				"p3": p3,
				"local_pts": local_pts,
				"top_center": top_center,
				"bot_center": bot_center,
				"top_w": top_w,
				"bot_w": bot_w,
				"mid_width": (top_w + bot_w) * 0.5,
				"bounds": bounds,
				"strength": strength,
				"primary": idx == 0,
			})


func _build_ambient_light_pools(chapter: Dictionary) -> void:
	ambient_pools.clear()
	var cfg: Dictionary = CHAPTER_LIGHTING[theme_id]
	var base_col: Color = cfg.pool_color
	for sp_var in chapter.get("save_points", []):
		if not (sp_var is Dictionary):
			continue
		var sp: Dictionary = sp_var
		var pos_arr: Array = sp.get("position", [])
		if pos_arr.size() >= 2:
			var hidden: bool = (sp.get("hidden") == true)
			ambient_pools.append({
				"pos": Vector2(float(pos_arr[0]), float(pos_arr[1]) - 36.0),
				"size": Vector2(210.0, 148.0) if hidden else Vector2(256.0, 176.0),
				"color": Color(base_col.r, base_col.g, base_col.b, base_col.a * (0.78 if hidden else 1.0)),
			})
	if region_id == "demo_ch05_obsidian_pilgrim_road":
		for brazier_pos in OBSIDIAN_BRAZIER_BASES:
			ambient_pools.append({
				"pos": brazier_pos + Vector2(24.0, -34.0),
				"size": Vector2(236.0, 156.0),
				"color": Color(1.0, 0.48, 0.20, 0.22),
			})


func _process(delta: float) -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
		return
	_update_view_rect(host)
	var prev_elapsed := _motion.elapsed
	var ticked := _motion.step(_motion_anchor if _motion_anchor != null else self, delta)
	var motion_active := _motion.active(_motion_anchor if _motion_anchor != null else self)
	if ticked:
		elapsed = _motion.elapsed
	if _reduced_flash:
		_clear_hit_flashes()
	elif motion_active and is_finite(delta) and delta > 0.0:
		var dt := minf(delta, 0.1)
		_observe_new_combat_contacts(host)
		_advance_hit_flashes(dt)
	_sync_shader_uniforms()
	var any_hit := _has_any_active_hit_flash()
	var hit_changed := any_hit or _last_hit_active_any
	var view_changed := (not _drawn_once) \
		or (not _last_view_rect.position.is_equal_approx(_view_rect.position)) \
		or (not _last_view_rect.size.is_equal_approx(_view_rect.size)) \
		or (_last_dark_suppressed != dark_room_suppressed) \
		or (_last_reduced_flash != _reduced_flash)
	var time_changed := ticked or prev_elapsed != elapsed
	if view_changed or time_changed or hit_changed:
		if _has_view:
			_drawn_once = true
		_last_view_rect = _view_rect
		_last_dark_suppressed = dark_room_suppressed
		_last_reduced_flash = _reduced_flash
		_last_hit_active_any = any_hit
		if far_motes_node != null and (view_changed or time_changed):
			far_motes_node.queue_redraw()
		if mid_rays_node != null and view_changed:
			mid_rays_node.queue_redraw()
		if fore_glow_node != null:
			fore_glow_node.queue_redraw()


func _update_view_rect(host: Node) -> void:
	_reduced_flash = _check_reduced_flash(host)
	dark_room_suppressed = _check_dark_room_active(host)
	var vp := get_viewport()
	if vp == null:
		_has_view = false
		return
	var screen_rect := vp.get_visible_rect()
	var canvas_xform := vp.get_canvas_transform()
	if screen_rect.size.x <= 1.0 or screen_rect.size.y <= 1.0 or absf(canvas_xform.determinant()) <= 0.0001:
		_has_view = false
		return
	var inv := canvas_xform.affine_inverse()
	var tl := to_local(inv * screen_rect.position)
	var br := to_local(inv * screen_rect.end)
	_view_rect = Rect2(tl, Vector2.ZERO).expand(br)
	_has_view = true
	if _motion_anchor != null:
		_motion_anchor.position = _view_rect.get_center()


func _sync_shader_uniforms() -> void:
	if _ray_material == null:
		return
	_ray_material.set_shader_parameter("time_sec", elapsed)
	var shimmer := 0.0 if (_reduced_flash or not DECORATIVE_MOTION.enabled) else 0.24
	_ray_material.set_shader_parameter("shimmer_strength", shimmer)


func _observe_new_combat_contacts(host: Node) -> void:
	if _reduced_flash:
		return
	var tree := get_tree()
	if tree == null:
		return
	var has_host := is_instance_valid(host)
	for node in tree.get_nodes_in_group(POLICY.CONTACT_GROUP):
		if not (node is Node2D):
			continue
		var mark := node as Node2D
		if not is_instance_valid(mark) or mark.is_queued_for_deletion():
			continue
		if has_host and not _belongs_to_host(host, mark):
			continue
		var iid := mark.get_instance_id()
		if _has_seen_contact(iid):
			continue
		_record_seen_contact(iid)
		emit_hit_light(to_local(mark.global_position))


func emit_hit_light(local_pos: Vector2) -> void:
	if _reduced_flash or _hit_pos.size() < HIT_FLASH_SLOTS:
		return
	var slot := _hit_cursor
	_hit_cursor = (slot + 1) % HIT_FLASH_SLOTS
	_hit_pos[slot] = local_pos
	_hit_age[slot] = 0.0
	_hit_active[slot] = 1


func active_hit_light_count() -> int:
	var n := 0
	for i in _hit_active.size():
		if _hit_active[i] != 0:
			n += 1
	return n


func mote_glint_style(theme: String = "") -> String:
	var resolved := theme_id if theme.is_empty() else theme
	return String(MOTE_GLINT_STYLES.get(resolved, "bell_pollen_ring"))


func last_far_glint_count() -> int:
	return _last_far_glint_count


func last_near_glint_count() -> int:
	return _last_near_glint_count


func last_mote_glint_count() -> int:
	return _last_far_glint_count + _last_near_glint_count


func last_hit_corona_count() -> int:
	return _last_hit_corona_count


func hit_flash_corona_profile(age_sec: float) -> Dictionary:
	if _reduced_flash:
		return {
			"outer_radius": 0.0,
			"outer_alpha": 0.0,
			"core_radius": 0.0,
			"core_alpha": 0.0,
			"gleam_half_len": 0.0,
			"gleam_alpha": 0.0,
		}
	var cfg: Dictionary = CHAPTER_LIGHTING[theme_id]
	var hit_col: Color = cfg.hit_color
	var t := clampf(age_sec / HIT_FLASH_DURATION, 0.0, 1.0)
	var fade := (1.0 - t) * (1.0 - t)
	var core_fade := pow(1.0 - t, 2.5)
	var gleam_fade := pow(1.0 - t, 2.15)
	return {
		"outer_radius": HIT_FLASH_RADIUS * lerpf(0.76, 1.08, t),
		"outer_alpha": hit_col.a * fade,
		"core_radius": HIT_FLASH_RADIUS * lerpf(0.32, 0.14, t),
		"core_alpha": 0.64 * core_fade,
		"gleam_half_len": HIT_FLASH_RADIUS * lerpf(0.66, 0.30, t),
		"gleam_alpha": 0.46 * gleam_fade,
	}


func shaft_illumination_at(local_pos: Vector2) -> float:
	if dark_room_suppressed or shafts.is_empty():
		return 0.0
	var peak := 0.0
	for shaft in shafts:
		var k := _shaft_sample(shaft, local_pos)
		if k > peak:
			peak = k
			if peak >= 0.99:
				return 1.0
	return clampf(peak, 0.0, 1.0)


func _refresh_visible_shafts(cull: Rect2) -> void:
	_visible_shaft_indices.clear()
	if dark_room_suppressed or shafts.is_empty():
		return
	for i in shafts.size():
		var bounds: Rect2 = shafts[i].bounds
		if cull.intersects(bounds):
			_visible_shaft_indices.append(i)


func _shaft_illumination_visible(local_pos: Vector2) -> float:
	if dark_room_suppressed or _visible_shaft_indices.is_empty():
		return 0.0
	var peak := 0.0
	for idx in _visible_shaft_indices:
		var k := _shaft_sample(shafts[idx], local_pos)
		if k > peak:
			peak = k
			if peak >= 0.99:
				return 1.0
	return clampf(peak, 0.0, 1.0)


static func _shaft_sample(shaft: Dictionary, local_pos: Vector2) -> float:
	var bounds: Rect2 = shaft.bounds
	if not bounds.has_point(local_pos):
		return 0.0
	var top_c: Vector2 = shaft.top_center
	var bot_c: Vector2 = shaft.bot_center
	var dy := bot_c.y - top_c.y
	if absf(dy) <= 4.0:
		return 0.0
	var v := (local_pos.y - top_c.y) / dy
	if v < 0.0 or v > 1.0:
		return 0.0
	var cx := lerpf(top_c.x, bot_c.x, v)
	var mid_w := float(shaft.get("mid_width", 140.0))
	var top_w := float(shaft.get("top_w", mid_w * 0.78))
	var bot_w := float(shaft.get("bot_w", mid_w * 1.22))
	var half_w := maxf(8.0, lerpf(top_w, bot_w, v) * 0.5)
	var u := absf(local_pos.x - cx) / half_w
	if u >= 1.0:
		return 0.0
	var radial := (1.0 - u) * (1.0 - u * 0.35)
	var vertical := smoothstep(0.0, 0.14, v) * smoothstep(1.0, 0.84, v)
	return clampf(radial * vertical * clampf(float(shaft.get("strength", 1.0)), 0.55, 1.2), 0.0, 1.0)


func _has_any_active_hit_flash() -> bool:
	for i in _hit_active.size():
		if _hit_active[i] != 0:
			return true
	return false


func _advance_hit_flashes(dt: float) -> void:
	for i in _hit_active.size():
		if _hit_active[i] == 0:
			continue
		var next_age := _hit_age[i] + dt
		if next_age >= HIT_FLASH_DURATION:
			_hit_active[i] = 0
			_hit_age[i] = 0.0
		else:
			_hit_age[i] = next_age


func _clear_hit_flashes() -> void:
	for i in _hit_active.size():
		_hit_active[i] = 0
		_hit_age[i] = 0.0


func _has_seen_contact(iid: int) -> bool:
	for i in _seen_contacts.size():
		if _seen_contacts[i] == iid:
			return true
	return false


func _record_seen_contact(iid: int) -> void:
	if _seen_contacts.is_empty():
		return
	_seen_contacts[_seen_cursor] = iid
	_seen_cursor = (_seen_cursor + 1) % _seen_contacts.size()


func _belongs_to_host(host: Node, node: Node) -> bool:
	if LEVEL_HOST.owns(host, node):
		return true
	var cur := node.get_parent()
	var root_container := LEVEL_HOST.container(host)
	while cur != null:
		if cur == host or (root_container != null and cur == root_container):
			return true
		cur = cur.get_parent()
	return false


static func _is_valid_polygon(pts: PackedVector2Array) -> bool:
	var n := pts.size()
	if n < 3:
		return false
	var area2 := 0.0
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		if not is_finite(a.x) or not is_finite(a.y):
			return false
		if a.distance_squared_to(b) <= 0.04:
			return false
		area2 += a.x * b.y - b.x * a.y
	if absf(area2) <= 0.5:
		return false
	return not Geometry2D.triangulate_polygon(pts).is_empty()


static var _quad_uvs := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])

const OCT_DIRS: Array[Vector2] = [
	Vector2(1.0, 0.0),
	Vector2(0.70710678, 0.70710678),
	Vector2(0.0, 1.0),
	Vector2(-0.70710678, 0.70710678),
	Vector2(-1.0, 0.0),
	Vector2(-0.70710678, -0.70710678),
	Vector2(0.0, -1.0),
	Vector2(0.70710678, -0.70710678),
]

static var _b_pts := PackedVector2Array()
static var _b_cols := PackedColorArray()
static var _b_idx := PackedInt32Array()


static func _b_clear() -> void:
	_b_pts.clear()
	_b_cols.clear()
	_b_idx.clear()


static func _b_flush(ci: RID) -> void:
	if not _b_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci, _b_idx, _b_pts, _b_cols)
	_b_pts.clear()
	_b_cols.clear()
	_b_idx.clear()


static func _b_quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, col: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)


static func _b_line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var d := b - a
	var lsq := d.length_squared()
	if lsq <= 0.0001:
		return
	var hw := maxf(0.5, width * 0.5)
	var n := Vector2(-d.y, d.x) * (hw / sqrt(lsq))
	_b_quad(a - n, b - n, b + n, a + n, col)


static func _b_disc(center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.1:
		return
	var base := _b_pts.size()
	_b_pts.append(center)
	_b_cols.append(col)
	for k in 8:
		_b_pts.append(center + OCT_DIRS[k] * radius)
		_b_cols.append(col)
	for k in 8:
		_b_idx.append(base)
		_b_idx.append(base + 1 + k)
		_b_idx.append(base + 1 + ((k + 1) % 8))


static func _b_arc(center: Vector2, radius: float, a0: float, a1: float, segments: int, col: Color, width: float) -> void:
	if radius <= 0.2 or segments < 2:
		return
	var step := (a1 - a0) / float(segments)
	var prev := center + Vector2(cos(a0), sin(a0)) * radius
	for i in range(1, segments + 1):
		var ang := a0 + float(i) * step
		var cur := center + Vector2(cos(ang), sin(ang)) * radius
		_b_line(prev, cur, col, width)
		prev = cur


func _draw_mid_god_rays(canvas: Node2D, quad_tex: Texture2D) -> void:
	if dark_room_suppressed or not _has_view or quad_tex == null or shafts.is_empty():
		return
	var cfg: Dictionary = CHAPTER_LIGHTING[theme_id]
	var base_alpha := float(cfg.ray_alpha)
	if _reduced_flash:
		base_alpha = minf(base_alpha * 0.62, 0.13)
	var top_rgb: Color = cfg.ray_top
	var bot_rgb: Color = cfg.ray_bot
	var cull := _view_rect.grow(VIEW_CULL_MARGIN)
	for shaft in shafts:
		var bounds: Rect2 = shaft.bounds
		if not cull.intersects(bounds):
			continue
		var origin: Vector2 = shaft.top_center
		var pts: PackedVector2Array = shaft.local_pts
		var a := clampf(base_alpha * float(shaft.strength), 0.0, 0.36)
		var c_top := Color(top_rgb.r, top_rgb.g, top_rgb.b, a)
		var c_bot := Color(bot_rgb.r, bot_rgb.g, bot_rgb.b, a * 0.85)
		canvas.draw_set_transform(origin, 0.0, Vector2.ONE)
		canvas.draw_polygon(
			pts,
			PackedColorArray([c_top, c_top, c_bot, c_bot]),
			_quad_uvs,
			quad_tex
		)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fore_atmosphere(canvas: Node2D, glow_tex: Texture2D, bokeh_tex: Texture2D) -> void:
	if not _has_view or glow_tex == null:
		return
	var cfg: Dictionary = CHAPTER_LIGHTING[theme_id]
	var cull := _view_rect.grow(VIEW_CULL_MARGIN)
	# 1. Foreground 22% God-Ray kiss on visible room shafts (suppressed in dark rooms).
	if not dark_room_suppressed:
		var ray_top: Color = cfg.ray_top
		var ray_bot: Color = cfg.ray_bot
		var fore_base := float(cfg.ray_alpha) * FORE_KISS_RATIO * (0.62 if _reduced_flash else 1.0)
		for shaft in shafts:
			var bounds: Rect2 = shaft.bounds
			if not cull.intersects(bounds):
				continue
			var k := 1.0 if bool(shaft.primary) else 0.72
			var mid := (shaft.top_center as Vector2).lerp(shaft.bot_center as Vector2, 0.48)
			var w := float(shaft.mid_width) * 1.42
			var h := (shaft.top_center as Vector2).distance_to(shaft.bot_center as Vector2) * 0.78
			var ang := ((shaft.bot_center as Vector2) - (shaft.top_center as Vector2)).angle() - PI * 0.5
			var tint := ray_top.lerp(ray_bot, 0.45)
			tint.a = clampf(fore_base * float(shaft.strength) * k, 0.0, 0.095)
			canvas.draw_set_transform(mid, ang, Vector2.ONE)
			canvas.draw_texture_rect(glow_tex, Rect2(Vector2(-w * 0.5, -h * 0.5), Vector2(w, h)), false, tint)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 2. Ambient additive point-light pools (shrine warmth spill + Ch5 ember braziers).
	var pool_scale := 0.70 if _reduced_flash else 1.0
	for pool in ambient_pools:
		var p: Vector2 = pool.pos
		var sz: Vector2 = pool.size
		var rect := Rect2(p - sz * 0.5, sz)
		if not cull.intersects(rect):
			continue
		var col: Color = pool.color
		canvas.draw_texture_rect(glow_tex, rect, false, Color(col.r, col.g, col.b, col.a * pool_scale))
	# 3. Near-plane soft bokeh floating motes + God-Ray shaft glints (additive, governed by DecorativeMotion elapsed).
	_last_near_glint_count = 0
	if bokeh_tex != null:
		_refresh_visible_shafts(cull)
		_last_near_glint_count = _draw_mote_field(
			canvas, bokeh_tex, NEAR_MOTE_COUNT, cfg.mote_near,
			(cfg.mote_drift as Vector2) * 1.28, 12.0, 24.0, 7919, false, cfg
		)
	# 4. 8-slot combat hit transient additive light corona (90ms, radius 96px, ivory-gold core + cross-axis lens gleam).
	_last_hit_corona_count = 0
	if not _reduced_flash:
		var hit_col: Color = cfg.hit_color
		var core_col: Color = cfg.corona_core
		var gleam_col: Color = cfg.corona_gleam
		_b_clear()
		for i in _hit_active.size():
			if _hit_active[i] == 0:
				continue
			var prof := hit_flash_corona_profile(_hit_age[i])
			var radius := float(prof.outer_radius)
			var pos := _hit_pos[i]
			var hrect := Rect2(pos - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
			if not cull.intersects(hrect):
				continue
			_last_hit_corona_count += 1
			# Layer A: outer soft radial additive wash (keeps glow_tex batch contiguous).
			canvas.draw_texture_rect(glow_tex, hrect, false, Color(hit_col.r, hit_col.g, hit_col.b, float(prof.outer_alpha)))
			# Layer B: inner ivory-gold specular core + tight hot pinpoint (deferred to single tri-array batch).
			var core_r := float(prof.core_radius)
			var core_a := float(prof.core_alpha)
			if core_r > 2.0 and core_a > 0.01:
				var crect := Rect2(pos - Vector2(core_r, core_r), Vector2(core_r * 2.0, core_r * 2.0))
				canvas.draw_texture_rect(glow_tex, crect, false, Color(core_col.r, core_col.g, core_col.b, core_a))
				_b_disc(pos, maxf(2.0, core_r * 0.22), Color(1.0, 0.99, 0.93, core_a * 0.82))
			# Layer C: subtle cross-axis lens gleam (batched GLES3-safe diamond blades).
			var gleam_len := float(prof.gleam_half_len)
			var gleam_a := float(prof.gleam_alpha)
			if gleam_len > 4.0 and gleam_a > 0.01:
				_batch_hit_cross_gleam(pos, gleam_len, gleam_a, i, gleam_col, core_col)
		_b_flush(canvas.get_canvas_item())


func _batch_hit_cross_gleam(
	center: Vector2,
	half_len: float,
	alpha: float,
	slot_index: int,
	gleam_col: Color,
	core_col: Color
) -> void:
	var tilt := (float(slot_index) - 3.5) * 0.055
	var ux := Vector2(cos(tilt), sin(tilt))
	var uy := Vector2(-ux.y, ux.x)
	var h_len := half_len
	var h_thick := maxf(1.4, half_len * 0.068)
	var v_len := half_len * 0.56
	var v_thick := maxf(1.1, half_len * 0.050)
	var col_outer := Color(gleam_col.r, gleam_col.g, gleam_col.b, alpha * 0.78)
	var col_core := Color(core_col.r, core_col.g, core_col.b, alpha * 0.92)
	_b_quad(center - ux * h_len, center + uy * h_thick, center + ux * h_len, center - uy * h_thick, col_outer)
	_b_quad(center - uy * v_len, center + ux * v_thick, center + uy * v_len, center - ux * v_thick, Color(gleam_col.r, gleam_col.g, gleam_col.b, alpha * 0.62))
	var star_r := maxf(2.4, half_len * 0.14)
	_b_quad(center - ux * star_r * 1.45, center + uy * star_r * 0.65, center + ux * star_r * 1.45, center - uy * star_r * 0.65, col_core)


func _draw_far_motes(canvas: Node2D, bokeh_tex: Texture2D) -> void:
	_last_far_glint_count = 0
	if not _has_view or bokeh_tex == null or dark_room_suppressed:
		return
	var cfg: Dictionary = CHAPTER_LIGHTING[theme_id]
	var cull := _view_rect.grow(VIEW_CULL_MARGIN)
	_refresh_visible_shafts(cull)
	_last_far_glint_count = _draw_mote_field(
		canvas, bokeh_tex, FAR_MOTE_COUNT, cfg.mote_far, cfg.mote_drift, 6.5, 14.0, 3571, true, cfg
	)


func _draw_mote_field(
	canvas: Node2D,
	bokeh_tex: Texture2D,
	count: int,
	base_col: Color,
	drift: Vector2,
	min_size: float,
	max_size: float,
	seed_salt: int,
	is_far: bool,
	cfg: Dictionary
) -> int:
	var span := _view_rect.size + Vector2(160.0, 120.0)
	if span.x <= 10.0 or span.y <= 10.0:
		return 0
	var origin := _view_rect.position - Vector2(80.0, 60.0)
	var t := 0.0 if _reduced_flash else elapsed
	var alpha_cap := 0.55 if _reduced_flash else 1.0
	var glint_count := 0
	var th := theme_id.hash()
	_b_clear()
	for i in count:
		var h0 := _mote_hash_h(i, seed_salt + 11, th)
		var h1 := _mote_hash_h(i, seed_salt + 37, th)
		var h2 := _mote_hash_h(i, seed_salt + 73, th)
		var speed_k := 0.65 + h2 * 0.75
		var sway := Vector2(sin(t * (0.9 + h0) + h1 * TAU) * 14.0, cos(t * (0.7 + h1) + h0 * TAU) * 9.0)
		var raw := Vector2(h0 * 4096.0, h1 * 2304.0) + drift * (t * speed_k) + (Vector2.ZERO if _reduced_flash else sway)
		var wx := origin.x + fposmod(raw.x - origin.x, span.x)
		var wy := origin.y + fposmod(raw.y - origin.y, span.y)
		var pos := Vector2(wx, wy)
		var sz := lerpf(min_size, max_size, h2)
		var twinkle := 1.0 if _reduced_flash else (0.72 + 0.28 * sin(t * (1.4 + h2) + h0 * TAU))
		var shaft_k := 0.0 if dark_room_suppressed else _shaft_illumination_visible(pos)
		var boost := 1.0 + shaft_k * (0.18 if _reduced_flash else 0.44)
		var draw_sz := sz * (1.0 + shaft_k * (0.08 if _reduced_flash else 0.16))
		var col := Color(base_col.r, base_col.g, base_col.b, clampf(base_col.a * twinkle * alpha_cap * boost, 0.0, 0.85))
		# Emit all textured bokeh quads contiguously (single GL batch); glints flush after loop.
		canvas.draw_texture_rect(bokeh_tex, Rect2(Vector2(wx - draw_sz * 0.5, wy - draw_sz * 0.5), Vector2(draw_sz, draw_sz)), false, col)
		if shaft_k > 0.08:
			glint_count += 1
			_batch_mote_glint(pos, draw_sz, shaft_k, twinkle, t, h0, h1, h2, is_far, cfg)
	_b_flush(canvas.get_canvas_item())
	return glint_count


func _batch_mote_glint(
	pos: Vector2,
	sz: float,
	shaft_k: float,
	twinkle: float,
	t: float,
	h0: float,
	h1: float,
	h2: float,
	is_far: bool,
	cfg: Dictionary
) -> void:
	var depth_k := 0.68 if is_far else 1.0
	var motion_k := 0.44 if _reduced_flash else 0.88
	var ga := clampf(shaft_k * twinkle * depth_k * motion_k, 0.0, 0.82)
	if ga <= 0.03:
		return
	var p_col: Color = cfg.glint_primary
	var s_col: Color = cfg.glint_secondary
	var c_prim := Color(p_col.r, p_col.g, p_col.b, ga)
	var c_sec := Color(s_col.r, s_col.g, s_col.b, ga * 0.72)
	var r := maxf(2.4, sz * (0.34 if is_far else 0.38))
	match theme_id:
		"moss_cavern":
			# Golden bell-pollen rings: concentric pollen halo + tiny sunlit pollen core.
			_b_arc(pos, r, 0.0, TAU, 8, c_prim, 1.15 if is_far else 1.35)
			_b_arc(pos, r * 0.52, 0.0, TAU, 6, c_sec, 0.95)
			_b_disc(pos, maxf(1.1, r * 0.22), Color(1.0, 0.98, 0.84, ga * 0.92))
		"rain_foundry":
			# Cyan-amber steam glints: oblique dual-tone droplet sheen + rising mist streak.
			var ang := -0.45 + (h0 - 0.5) * 0.35
			var dir := Vector2(cos(ang), sin(ang))
			var perp := Vector2(-dir.y, dir.x)
			_b_line(pos - dir * (r * 1.15), pos + dir * (r * 0.35), c_prim, 1.3)
			_b_line(pos - dir * (r * 0.20) + perp * 1.4, pos + dir * (r * 1.10) + perp * 1.4, c_sec, 1.2)
			_b_arc(pos, r * 0.62, -PI * 0.85, -PI * 0.15, 5, c_prim, 1.1)
			_b_disc(pos, maxf(1.1, r * 0.22), Color(0.92, 0.99, 1.0, ga * 0.85))
		"salt_archive":
			# Diamond salt-crystal facets: crisp 4-point rotated prism diamond + specular bar.
			var rot := (h1 - 0.5) * 0.45 + (0.0 if _reduced_flash else sin(t * 0.8 + h0 * TAU) * 0.14)
			var u := Vector2(cos(rot), sin(rot))
			var v := Vector2(-u.y, u.x)
			var rx := r * 0.92
			var ry := r * 1.28
			var d0 := pos - v * ry
			var d1 := pos + u * rx
			var d2 := pos + v * ry
			var d3 := pos - u * rx
			_b_quad(d0, d1, d2, d3, Color(p_col.r, p_col.g, p_col.b, ga * 0.42))
			_b_line(d0, d1, c_prim, 1.1)
			_b_line(d1, d2, c_prim, 1.1)
			_b_line(d2, d3, c_prim, 1.1)
			_b_line(d3, d0, c_prim, 1.1)
			_b_line(pos - u * (rx * 0.72), pos + u * (rx * 0.72), c_sec, 1.0)
		"string_greenhouse":
			# Bioluminescent double-halo spores: twin concentric luminous rings + inner seed.
			var pulse := 1.0 if _reduced_flash else (0.90 + 0.14 * sin(t * (1.8 + h2) + h1 * TAU))
			_b_arc(pos, r * 1.15 * pulse, 0.0, TAU, 8, c_prim, 1.05)
			_b_arc(pos, r * 0.64, 0.0, TAU, 6, c_sec, 1.15)
			_b_disc(pos, maxf(1.3, r * 0.28), Color(0.98, 1.0, 0.86, ga * 0.90))
		"obsidian_pilgrim":
			# Rising ember-ash sparks: wind-sheared glowing spark tail + bright ash kernel.
			var drift_dir := Vector2(-0.78269, -0.62241)
			var tail_len := r * (1.85 + h2 * 0.65)
			var perp := Vector2(-drift_dir.y, drift_dir.x)
			_b_quad(
				pos + drift_dir * (r * 0.55),
				pos + perp * maxf(1.1, r * 0.28),
				pos - drift_dir * tail_len,
				pos - perp * maxf(1.1, r * 0.28),
				Color(p_col.r, p_col.g, p_col.b, ga * 0.72)
			)
			_b_line(pos + drift_dir * (r * 0.45), pos - drift_dir * (tail_len * 0.78), c_sec, 1.15)
			_b_disc(pos + drift_dir * (r * 0.18), maxf(1.2, r * 0.26), Color(1.0, 0.96, 0.80, ga * 0.95))
		"silent_crown":
			# Silver needle-star motes: fine asymmetric 4-ray silver needle star + crimson-silk pip.
			var needle_v := r * 1.55
			var needle_h := r * 1.12
			var w_v := maxf(0.85, r * 0.18)
			var w_h := maxf(0.85, r * 0.16)
			_b_quad(pos + Vector2(0.0, -needle_v), pos + Vector2(w_v, 0.0), pos + Vector2(0.0, needle_v), pos + Vector2(-w_v, 0.0), c_prim)
			_b_quad(pos + Vector2(-needle_h, 0.0), pos + Vector2(0.0, w_h), pos + Vector2(needle_h, 0.0), pos + Vector2(0.0, -w_h), Color(p_col.r, p_col.g, p_col.b, ga * 0.82))
			_b_disc(pos, maxf(1.05, r * 0.22), c_sec)


static func _mote_hash_h(index: int, salt: int, th: int) -> float:
	var n: int = (index * 2654435761) ^ (salt * 2246822519) ^ th
	return float(posmod(n, 10000)) / 10000.0


func _mote_hash(index: int, salt: int) -> float:
	return _mote_hash_h(index, salt, theme_id.hash())


func _check_dark_room_active(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	var cw: Variant = host.get("cave_world")
	if cw is Node and is_instance_valid(cw):
		var fog_node: Variant = cw.get("fog")
		if fog_node is CanvasItem and is_instance_valid(fog_node) and (fog_node as CanvasItem).visible:
			return true
	return false


func _check_reduced_flash(host: Node) -> bool:
	if is_instance_valid(host):
		var p: Variant = host.get("player")
		if p is Node and is_instance_valid(p) and p.has_meta("accessibility"):
			var acc: Variant = p.get_meta("accessibility", {})
			if acc is Dictionary and not bool((acc as Dictionary).get("flash_enabled", true)):
				return true
	return false
