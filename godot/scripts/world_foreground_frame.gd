extends Node2D
## Pure-black ink parallax foreground silhouette frame (z=18)
## and analytical velvet stage vignette (z=24) for 《绯线巡礼》.
## Mounted as a plain Node2D child of region_root (never CanvasLayer, never Parallax2D)
## so staged hidden builds and parallax_layout contracts stay 100% intact.

const STAGE_VIGNETTE_SHADER := preload("res://shaders/stage_vignette.gdshader")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")

const FOREGROUND_Z := 18
const VIGNETTE_Z := 24
const TOP_PARALLAX_X := 1.28
const BOTTOM_PARALLAX_X := 1.34
const PENDANT_PARALLAX_MIN := 1.48
const PENDANT_PARALLAX_MID := 1.55
const PENDANT_PARALLAX_MAX := 1.58
const PENDANT_PARALLAX_BANDS := [1.48, 1.52, 1.55, 1.58]
const PENDANT_CELL_STEP := 224.0
const EDGE_RETREAT_DISTANCE_PX := 135.0
const EDGE_RETREAT_INNER_PX := 40.0
const CORE_BASE_ALPHA := 0.90
const CORE_RETREAT_ALPHA := 0.20
const TOP_CELL_STEP := 156.0
const BOTTOM_CELL_STEP := 132.0

const CORE_INK := Color(0.0196, 0.0275, 0.0392, 1.0) # #05070a
const FEATHER_INK := Color(0.0314, 0.0471, 0.0706, 1.0) # #080c12

const FOREGROUND_CRAFT_PROFILES := {
	"moss_cavern": {
		"top": "bell_beam_handbell_and_fern",
		"bottom": "layered_fern_fronds_and_moss_stone",
		"pendant": "bronze_handbell_and_fern_fronds",
		"rim": Color(0.56, 0.72, 0.44, 1.0),
		"accent": Color(0.76, 0.62, 0.36, 1.0),
	},
	"rain_foundry": {
		"top": "riveted_gusset_chain_hook_and_valve",
		"bottom": "flanged_pipe_valve_and_balustrade",
		"pendant": "riveted_chain_hook_and_pipe_valve",
		"rim": Color(0.44, 0.72, 0.78, 1.0),
		"accent": Color(0.80, 0.56, 0.32, 1.0),
	},
	"salt_archive": {
		"top": "gothic_tracery_cusp_and_scroll_ribbon",
		"bottom": "folio_stack_and_lancet_stele",
		"pendant": "wax_seal_scroll_ribbon_and_tracery",
		"rim": Color(0.84, 0.74, 0.54, 1.0),
		"accent": Color(0.72, 0.26, 0.34, 1.0),
	},
	"string_greenhouse": {
		"top": "conservatory_rib_and_thorn_pod_vines",
		"bottom": "thorn_leaf_rosette_and_root_blades",
		"pendant": "thorn_pod_tendril",
		"rim": Color(0.58, 0.80, 0.46, 1.0),
		"accent": Color(0.86, 0.54, 0.60, 1.0),
	},
	"obsidian_pilgrim": {
		"top": "basalt_icicles_and_iron_brazier",
		"bottom": "cleaved_basalt_fangs_and_pilgrim_stake",
		"pendant": "basalt_icicle_and_iron_brazier",
		"rim": Color(0.64, 0.50, 0.62, 1.0),
		"accent": Color(0.92, 0.46, 0.22, 1.0),
	},
	"silent_crown": {
		"top": "cathedral_lancet_and_bone_silver_finial",
		"bottom": "bone_silver_lancet_balustrade",
		"pendant": "bone_silver_lancet_finial",
		"rim": Color(0.78, 0.84, 0.96, 1.0),
		"accent": Color(0.76, 0.24, 0.34, 1.0),
	},
}

const VIGNETTE_THEMES := {
	"moss_cavern": {"tint": Color(0.0157, 0.0392, 0.0392, 1.0), "opacity": 0.39}, # #040a0a
	"rain_foundry": {"tint": Color(0.0157, 0.0314, 0.0549, 1.0), "opacity": 0.41}, # #04080e
	"salt_archive": {"tint": Color(0.0431, 0.0353, 0.0627, 1.0), "opacity": 0.37}, # #0b0910
	"string_greenhouse": {"tint": Color(0.0157, 0.0392, 0.0235, 1.0), "opacity": 0.38}, # #040a06
	"obsidian_pilgrim": {"tint": Color(0.0431, 0.0235, 0.0392, 1.0), "opacity": 0.43}, # #0b060a
	"silent_crown": {"tint": Color(0.0157, 0.0235, 0.0510, 1.0), "opacity": 0.44}, # #04060d
}

static var _vignette_materials: Dictionary = {}
static var _quad_white_tex: Texture2D

var theme_id := "moss_cavern"
var region_id := ""
var region_size := Vector2(4096.0, 720.0)
var top_edge_alpha := CORE_BASE_ALPHA
var bottom_edge_alpha := CORE_BASE_ALPHA
var top_parallax_offset_x := 0.0
var bottom_parallax_offset_x := 0.0
var pendant_parallax_offset_x := 0.0
var vignette_node: StageVignetteQuad

var _view_world_rect := Rect2()
var _has_active_view := false
var _last_view_rect := Rect2()
var _last_top_alpha := -1.0
var _last_bottom_alpha := -1.0
var _last_reduced_flash := false
var _cached_host_id := 0
var _host_has_loading := false
var _host_has_transition := false
var _host_has_overlay := false
var _host_has_player := false
var _pendant_elapsed := 0.0
var _pendant_redraw_accum := 0.0
var _pendant_airflow_angle := 0.0
var _pendant_airflow_vel := 0.0
var _pendant_airflow_focus_x := 0.0
var _last_player_world_pos := Vector2.INF
var _visible_pendant_count := 0
var _visible_pendant_craft_count := 0
var _visible_top_motif_count := 0
var _visible_bottom_motif_count := 0
var _max_pendant_sway_rad := 0.0
var _pendant_static_settled := true


class StageVignetteQuad extends Node2D:
	var quad_rect := Rect2()
	var quad_texture: Texture2D
	var active := false
	var quad_alpha := 1.0

	func _draw() -> void:
		if not active or quad_texture == null:
			return
		if not is_finite(quad_rect.position.x) or not is_finite(quad_rect.position.y):
			return
		var w := quad_rect.size.x
		var h := quad_rect.size.y
		if not is_finite(w) or not is_finite(h) or w <= 2.0 or h <= 2.0:
			return
		var pts := PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)])
		var col := Color(1.0, 1.0, 1.0, quad_alpha)
		draw_set_transform(quad_rect.position, 0.0, Vector2.ONE)
		draw_polygon(
			pts,
			PackedColorArray([col, col, col, col]),
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]),
			quad_texture
		)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func white_quad_texture() -> Texture2D:
	if _quad_white_tex != null:
		return _quad_white_tex
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_quad_white_tex = ImageTexture.create_from_image(img)
	return _quad_white_tex


static func vignette_material_for(theme: String) -> ShaderMaterial:
	var resolved := theme if VIGNETTE_THEMES.has(theme) else "moss_cavern"
	if _vignette_materials.has(resolved):
		return _vignette_materials[resolved] as ShaderMaterial
	var cfg: Dictionary = VIGNETTE_THEMES[resolved]
	var mat := ShaderMaterial.new()
	mat.shader = STAGE_VIGNETTE_SHADER
	mat.set_shader_parameter("edge_tint", cfg.tint)
	mat.set_shader_parameter("corner_opacity", float(cfg.opacity))
	mat.set_shader_parameter("inner_clear_radius", 0.62)
	_vignette_materials[resolved] = mat
	return mat


static func _WorldForegroundFrame() -> Script:
	return preload("res://scripts/world_foreground_frame.gd")


func configure(theme: String, chapter: Dictionary) -> void:
	name = "WorldForegroundFrame"
	z_as_relative = false
	z_index = FOREGROUND_Z
	theme_id = theme if VIGNETTE_THEMES.has(theme) else "moss_cavern"
	region_id = String(chapter.get("id", ""))
	var world_cfg: Dictionary = chapter.get("world", {})
	region_size = Vector2(float(world_cfg.get("width", 4096.0)), float(world_cfg.get("height", 720.0)))
	top_edge_alpha = CORE_BASE_ALPHA
	bottom_edge_alpha = CORE_BASE_ALPHA
	if vignette_node == null:
		vignette_node = StageVignetteQuad.new()
		vignette_node.name = "StageVignette"
		vignette_node.z_as_relative = false
		vignette_node.z_index = VIGNETTE_Z
		add_child(vignette_node)
	vignette_node.quad_texture = white_quad_texture()
	vignette_node.material = vignette_material_for(theme_id)


func _ready() -> void:
	z_as_relative = false
	z_index = FOREGROUND_Z
	if vignette_node != null:
		vignette_node.z_as_relative = false
		vignette_node.z_index = VIGNETTE_Z


func _process(delta: float) -> void:
	sync_camera_frame(delta)


func sync_camera_frame(delta: float = 0.0) -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var host := LEVEL_HOST.of(self)
	if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_2d()
	var screen_rect := vp.get_visible_rect()
	if cam == null or screen_rect.size.x <= 1.0 or screen_rect.size.y <= 1.0:
		if _has_active_view:
			_has_active_view = false
			if vignette_node != null:
				vignette_node.active = false
				vignette_node.queue_redraw()
			queue_redraw()
		return
	var canvas_xform := vp.get_canvas_transform()
	if absf(canvas_xform.determinant()) <= 0.0001:
		return
	var inv_canvas := canvas_xform.affine_inverse()
	var tl := to_local(inv_canvas * screen_rect.position)
	var br := to_local(inv_canvas * screen_rect.end)
	var world_rect := Rect2(tl, Vector2.ZERO).expand(br)
	var paused_by_host := _host_freezes_transition(host)
	var reduced_flash := _is_reduced_flash(host)
	var target_top := CORE_BASE_ALPHA
	var target_bottom := CORE_BASE_ALPHA
	var player := _resolve_player(host)
	if player != null and player.is_visible_in_tree():
		var feet_screen := canvas_xform * player.global_position
		var head_screen := canvas_xform * (player.global_position + Vector2(0.0, -56.0))
		var top_dist := maxf(0.0, minf(head_screen.y, feet_screen.y) - screen_rect.position.y)
		var bottom_dist := maxf(0.0, screen_rect.end.y - maxf(feet_screen.y, head_screen.y))
		target_top = _retreat_alpha_for_distance(top_dist)
		target_bottom = _retreat_alpha_for_distance(bottom_dist)
	if not paused_by_host:
		if not DECORATIVE_MOTION.enabled or delta <= 0.0 or not is_finite(delta):
			top_edge_alpha = target_top
			bottom_edge_alpha = target_bottom
		else:
			var step := minf(delta, 0.1) * 5.2
			top_edge_alpha = move_toward(top_edge_alpha, target_top, step)
			bottom_edge_alpha = move_toward(bottom_edge_alpha, target_bottom, step)
	var cam_center_x := world_rect.get_center().x
	top_parallax_offset_x = cam_center_x * TOP_PARALLAX_X
	bottom_parallax_offset_x = cam_center_x * BOTTOM_PARALLAX_X
	pendant_parallax_offset_x = cam_center_x * PENDANT_PARALLAX_MID
	_view_world_rect = world_rect
	_has_active_view = true
	var ui_locked: bool = player != null and (player.get("ui_input_locked") == true)
	var pendant_changed: bool = _step_pendant_motion(delta, world_rect, player, paused_by_host or ui_locked)
	if vignette_node != null:
		vignette_node.active = true
		vignette_node.quad_rect = world_rect.grow(2.0)
		vignette_node.quad_alpha = 0.78 if reduced_flash else 1.0
	var rect_moved := not _last_view_rect.position.is_equal_approx(world_rect.position) or not _last_view_rect.size.is_equal_approx(world_rect.size)
	var alpha_changed := not is_equal_approx(_last_top_alpha, top_edge_alpha) or not is_equal_approx(_last_bottom_alpha, bottom_edge_alpha)
	if rect_moved or alpha_changed or _last_reduced_flash != reduced_flash or pendant_changed:
		_last_view_rect = world_rect
		_last_top_alpha = top_edge_alpha
		_last_bottom_alpha = bottom_edge_alpha
		_last_reduced_flash = reduced_flash
		if vignette_node != null and (rect_moved or _last_reduced_flash != reduced_flash or not vignette_node.active):
			vignette_node.queue_redraw()
		elif vignette_node != null and alpha_changed:
			vignette_node.queue_redraw()
		queue_redraw()


static func _retreat_alpha_for_distance(dist_px: float) -> float:
	if dist_px >= EDGE_RETREAT_DISTANCE_PX:
		return CORE_BASE_ALPHA
	var weight := smoothstep(EDGE_RETREAT_INNER_PX, EDGE_RETREAT_DISTANCE_PX, dist_px)
	return lerpf(CORE_RETREAT_ALPHA, CORE_BASE_ALPHA, weight)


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


func _draw_safe_polygon(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if pts.size() != cols.size() or not _is_valid_polygon(pts):
		return
	draw_polygon(pts, cols)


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


static func _b_tri_cols(p0: Vector2, p1: Vector2, p2: Vector2, c0: Color, c1: Color, c2: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_cols.append(c0)
	_b_cols.append(c1)
	_b_cols.append(c2)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)


static func _b_tri(p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	_b_tri_cols(p0, p1, p2, col, col, col)


static func _b_quad_cols(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_cols.append(c0)
	_b_cols.append(c1)
	_b_cols.append(c2)
	_b_cols.append(c3)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)


static func _b_quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, col: Color) -> void:
	_b_quad_cols(p0, p1, p2, p3, col, col, col, col)


static func _b_pent(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2, col: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_pts.append(p4)
	_b_cols.append(col)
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
	_b_idx.append(base)
	_b_idx.append(base + 3)
	_b_idx.append(base + 4)


static func _b_swallowtail(p0: Vector2, p1: Vector2, p2: Vector2, notch: Vector2, p4: Vector2, col: Color) -> void:
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(notch)
	_b_pts.append(p4)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_cols.append(col)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 3)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)
	_b_idx.append(base)
	_b_idx.append(base + 3)
	_b_idx.append(base + 4)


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


func _craft_profile() -> Dictionary:
	return FOREGROUND_CRAFT_PROFILES.get(theme_id, FOREGROUND_CRAFT_PROFILES["moss_cavern"])


func _draw() -> void:
	if not _has_active_view:
		return
	if not is_finite(_view_world_rect.position.x) or not is_finite(_view_world_rect.position.y):
		return
	if not is_finite(_view_world_rect.size.x) or not is_finite(_view_world_rect.size.y):
		return
	if _view_world_rect.size.x <= 8.0 or _view_world_rect.size.y <= 8.0:
		return
	var world_rect := _view_world_rect
	var origin := world_rect.position
	var local_rect := Rect2(Vector2.ZERO, world_rect.size)
	# Translate canvas origin to viewport top-left so all polygon vertices stay near (0, 0)
	# and never suffer Float32 shoelace cancellation at large world coordinates (e.g. 1e6).
	draw_set_transform(origin, 0.0, Vector2.ONE)
	var ci := get_canvas_item()
	_b_clear()
	_draw_top_band_and_silhouettes(world_rect, local_rect, top_edge_alpha)
	_draw_bottom_band_and_silhouettes(world_rect, local_rect, bottom_edge_alpha)
	_b_flush(ci)
	if top_edge_alpha > 0.01:
		_draw_parallax_hanging_pendants(world_rect, local_rect, top_edge_alpha)
		_b_flush(ci)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_top_band_and_silhouettes(world_rect: Rect2, rect: Rect2, core_alpha: float) -> void:
	_visible_top_motif_count = 0
	if core_alpha <= 0.01:
		_visible_pendant_count = 0
		_visible_pendant_craft_count = 0
		return
	var left := rect.position.x - 16.0
	var right := rect.end.x + 16.0
	var top_y := rect.position.y - 8.0
	var lip_h := 18.0
	var c_solid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_mid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.62)
	var c_clear := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	# Soft continuous proscenium top lip (core + feathered skirt, zero hard horizontal cut).
	_b_quad_cols(
		Vector2(left, top_y), Vector2(right, top_y), Vector2(right, top_y + lip_h), Vector2(left, top_y + lip_h),
		c_solid, c_solid, c_mid, c_mid
	)
	_b_quad_cols(
		Vector2(left, top_y + lip_h), Vector2(right, top_y + lip_h), Vector2(right, top_y + lip_h + 14.0), Vector2(left, top_y + lip_h + 14.0),
		c_mid, c_mid, c_clear, c_clear
	)
	# Corner spandrel arches framing left/right upper screen corners.
	var prof := _craft_profile()
	_draw_corner_spandrel(rect, true, true, core_alpha, prof)
	_draw_corner_spandrel(rect, false, true, core_alpha, prof)
	# 1.28x X-parallax silhouette cells: x_world = cam_x + (cell_u - 1.28 * cam_x).
	var world_left: float = world_rect.position.x
	var cam_x: float = world_left + rect.size.x * 0.5
	var shift: float = cam_x * (TOP_PARALLAX_X - 1.0)
	var u_min: float = (world_left + shift) - TOP_CELL_STEP
	var u_max: float = (world_left + rect.size.x + shift) + TOP_CELL_STEP
	var first_cell := floori(u_min / TOP_CELL_STEP)
	var last_cell := ceili(u_max / TOP_CELL_STEP)
	var half_w := maxf(rect.size.x * 0.5, 1.0)
	var local_center_x := rect.size.x * 0.5
	var th := theme_id.hash()
	for cell in range(first_cell, last_cell + 1):
		var h0 := _cell_hash_h(cell, 101, th)
		var h1 := _cell_hash_h(cell, 211, th)
		var h2 := _cell_hash_h(cell, 307, th)
		var cell_u := (float(cell) + 0.18 + h0 * 0.64) * TOP_CELL_STEP
		var lx := (cell_u - shift) - world_left
		if lx < rect.position.x - 130.0 or lx > rect.end.x + 130.0:
			continue
		# Shallower near screen center so vertical jump headroom stays open; deeper near edges.
		var edge_bias := clampf(absf(lx - local_center_x) / half_w, 0.0, 1.0)
		var arch_scale := lerpf(0.76, 1.38, edge_bias * edge_bias)
		_draw_top_theme_motif(lx, rect.position.y, arch_scale, h0, h1, h2, core_alpha, prof)
		_visible_top_motif_count += 1


func _step_pendant_motion(delta: float, world_rect: Rect2, player: Node2D, frozen: bool) -> bool:
	if not DECORATIVE_MOTION.enabled:
		_pendant_airflow_angle = 0.0
		_pendant_airflow_vel = 0.0
		_max_pendant_sway_rad = 0.0
		_pendant_redraw_accum = 0.0
		_last_player_world_pos = player.global_position if player != null else Vector2.INF
		if not _pendant_static_settled:
			_pendant_static_settled = true
			return true
		return false
	_pendant_static_settled = false
	if frozen or not is_finite(delta) or delta <= 0.0:
		_pendant_redraw_accum = 0.0
		return false
	var dt := minf(delta, 0.1)
	_pendant_elapsed += dt
	_pendant_redraw_accum += dt
	if player != null and player.is_visible_in_tree():
		var vx := 0.0
		var raw_vel: Variant = player.get("velocity")
		if raw_vel is Vector2:
			vx = (raw_vel as Vector2).x
		elif _last_player_world_pos.is_finite():
			vx = (player.global_position.x - _last_player_world_pos.x) / maxf(0.008, dt)
		_last_player_world_pos = player.global_position
		if absf(vx) > 135.0:
			var p_local := to_local(player.global_position) - world_rect.position
			var y_prox := 1.0 - clampf(absf(p_local.y - 110.0) / 420.0, 0.0, 0.72)
			_pendant_airflow_focus_x = p_local.x
			_pendant_airflow_vel += clampf(vx / 400.0, -1.4, 1.4) * y_prox * dt * 10.5
	_pendant_airflow_vel += (-17.5 * _pendant_airflow_angle - 4.6 * _pendant_airflow_vel) * dt
	_pendant_airflow_angle = clampf(_pendant_airflow_angle + _pendant_airflow_vel * dt, -0.30, 0.30)
	if absf(_pendant_airflow_angle) < 0.0003 and absf(_pendant_airflow_vel) < 0.0006:
		_pendant_airflow_angle = 0.0
		_pendant_airflow_vel = 0.0
	if _pendant_redraw_accum >= DECORATIVE_MOTION.FRAME_SECONDS:
		_pendant_redraw_accum = fmod(_pendant_redraw_accum, DECORATIVE_MOTION.FRAME_SECONDS)
		return true
	return false


func _pendant_sway_for_cell(_cell: int, lx: float, h0: float, h1: float) -> float:
	if not DECORATIVE_MOTION.enabled:
		return 0.0
	var omega := 1.38 + h0 * 0.74
	var phase := h1 * TAU
	var breeze := sin(_pendant_elapsed * omega + phase) * (0.044 + h0 * 0.026) + sin(_pendant_elapsed * omega * 0.53 + phase * 1.7) * 0.014
	var rush_falloff := exp(-absf(lx - _pendant_airflow_focus_x) / 260.0)
	return clampf(breeze + _pendant_airflow_angle * rush_falloff, -0.32, 0.32)


func _draw_parallax_hanging_pendants(world_rect: Rect2, rect: Rect2, core_alpha: float) -> void:
	_visible_pendant_count = 0
	_visible_pendant_craft_count = 0
	var peak_sway := 0.0
	var world_left: float = world_rect.position.x
	var cam_x: float = world_left + rect.size.x * 0.5
	var max_shift: float = absf(cam_x) * (PENDANT_PARALLAX_MAX - 1.0)
	var u_min: float = (world_left - max_shift) - PENDANT_CELL_STEP * 2.0
	var u_max: float = (world_left + rect.size.x + max_shift) + PENDANT_CELL_STEP * 2.0
	if cam_x >= 0.0:
		u_min = (world_left + cam_x * (PENDANT_PARALLAX_MIN - 1.0)) - PENDANT_CELL_STEP * 1.5
		u_max = (world_left + rect.size.x + cam_x * (PENDANT_PARALLAX_MAX - 1.0)) + PENDANT_CELL_STEP * 1.5
	var first_cell := floori(u_min / PENDANT_CELL_STEP)
	var last_cell := ceili(u_max / PENDANT_CELL_STEP)
	var half_w := maxf(rect.size.x * 0.5, 1.0)
	var local_center_x := rect.size.x * 0.5
	var prof := _craft_profile()
	var th := theme_id.hash()
	for cell in range(first_cell, last_cell + 1):
		var h0 := _cell_hash_h(cell, 733, th)
		var h1 := _cell_hash_h(cell, 857, th)
		var band_ratio: float = float(PENDANT_PARALLAX_BANDS[posmod(cell, PENDANT_PARALLAX_BANDS.size())])
		var shift := cam_x * (band_ratio - 1.0)
		var cell_u := (float(cell) + 0.20 + h0 * 0.60) * PENDANT_CELL_STEP
		var lx := (cell_u - shift) - world_left
		if lx < rect.position.x - 84.0 or lx > rect.end.x + 84.0:
			continue
		var edge_bias := clampf(absf(lx - local_center_x) / half_w, 0.0, 1.0)
		var length := (58.0 + h1 * 46.0) * lerpf(0.66, 1.18, edge_bias * edge_bias)
		var sway := _pendant_sway_for_cell(cell, lx, h0, h1)
		var anchor := Vector2(lx, rect.position.y + 3.0)
		INK_ART.draw_foreground_pendant(self, theme_id, anchor, length, sway, h0, h1, core_alpha)
		_draw_pendant_craft_finial(anchor, length, sway, h0, h1, core_alpha, prof)
		_visible_pendant_count += 1
		_visible_pendant_craft_count += 1
		peak_sway = maxf(peak_sway, absf(sway))
	_max_pendant_sway_rad = 0.0 if not DECORATIVE_MOTION.enabled else peak_sway


func _draw_pendant_craft_finial(anchor: Vector2, length: float, sway: float, h0: float, h1: float, core_alpha: float, prof: Dictionary) -> void:
	if length <= 18.0 or core_alpha <= 0.02:
		return
	var c_ink := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.96)
	var c_feather := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, core_alpha * 0.42)
	var rim_base: Color = prof.rim
	var acc_base: Color = prof.accent
	var c_rim := Color(rim_base.r, rim_base.g, rim_base.b, core_alpha * 0.34)
	var c_acc := Color(acc_base.r, acc_base.g, acc_base.b, core_alpha * 0.42)
	var clamped := clampf(sway, -0.34, 0.34)
	var dir_mid := Vector2(sin(clamped * 0.58), cos(clamped * 0.58))
	var dir_tip := Vector2(sin(clamped), cos(clamped))
	var perp_mid := Vector2(-dir_mid.y, dir_mid.x)
	var perp_tip := Vector2(-dir_tip.y, dir_tip.x)
	var mid_pt := anchor + dir_mid * (length * 0.48)
	var end_pt := mid_pt + dir_tip * (length * 0.52)

	match theme_id:
		"moss_cavern":
			# Hanging bronze handbell silhouette at tip + paired arched fern fronds along stem.
			var bell_top := end_pt + dir_tip * 2.0
			var bell_h := 13.0 + h1 * 4.0
			var bell_w := 6.8 + h0 * 2.4
			var b0 := bell_top - perp_tip * 2.8
			var b1 := bell_top + perp_tip * 2.8
			var b2 := bell_top + dir_tip * (bell_h * 0.55) + perp_tip * (bell_w * 0.72)
			var b3 := bell_top + dir_tip * bell_h + perp_tip * bell_w
			var b4 := bell_top + dir_tip * bell_h - perp_tip * bell_w
			var b5 := bell_top + dir_tip * (bell_h * 0.55) - perp_tip * (bell_w * 0.72)
			_b_quad(b0, b1, b2, b5, c_ink)
			_b_quad(b5, b2, b3, b4, c_ink)
			_b_line(b4, b3, c_acc, 1.35)
			var clap := bell_top + dir_tip * (bell_h + 2.2)
			_b_disc(clap, 2.1, c_ink)
			_b_disc(clap, 1.0, c_acc)
			# Paired fern-frond silhouette leaflets branching off mid-cord.
			for side: float in [-1.0, 1.0]:
				var f_base := mid_pt - dir_mid * (4.0 if side < 0.0 else 0.0)
				var f_tip := f_base + perp_mid * (side * (12.0 + h0 * 6.0)) + dir_mid * 9.0
				_draw_feathered_taper(f_base, f_tip, 3.0, 0.7, 3.2, core_alpha * 0.88)
				_b_line(f_base, f_tip, c_rim, 0.95)
		"rain_foundry":
			# Riveted ceiling flange + spoked pipe-valve wheel + forged iron chain-hook at tip.
			var valve_c := anchor + dir_mid * minf(22.0, length * 0.28)
			var valve_r := 7.6 + h0 * 2.4
			_b_disc(valve_c, valve_r + 1.6, c_feather)
			_b_arc(valve_c, valve_r, 0.0, TAU, 10, c_ink, 3.0)
			_b_arc(valve_c, valve_r - 0.8, -PI * 0.85, PI * 0.15, 6, c_rim, 1.15)
			for spk in 4:
				var sa := clamped + float(spk) * (PI * 0.5)
				var sd := Vector2(cos(sa), sin(sa))
				_b_line(valve_c - sd * (valve_r - 1.2), valve_c + sd * (valve_r - 1.2), c_ink, 1.8)
			_b_disc(valve_c, 2.4, c_ink)
			_b_disc(valve_c, 1.1, c_acc)
			# Forged J-hook silhouette suspended at end_pt.
			var hook_c := end_pt + dir_tip * 6.5
			var hook_r := 6.6 + h1 * 2.0
			_b_arc(hook_c, hook_r, -0.25, PI * 1.18, 8, c_ink, 3.6)
			_b_arc(hook_c, hook_r, 0.0, PI * 0.95, 6, c_rim, 1.15)
			var barb_base := hook_c + Vector2(cos(PI * 1.18), sin(PI * 1.18)) * hook_r
			_b_line(barb_base, barb_base + perp_tip * 3.8 - dir_tip * 3.2, c_ink, 2.4)
		"salt_archive":
			# Pointed Gothic tracery cusp at top bracket + crimson wax seal + twin swallowtail scroll ribbons.
			var c0 := anchor - Vector2(10.0, 0.0)
			var c1 := anchor + Vector2(10.0, 0.0)
			var c2 := anchor + dir_mid * 13.0 - perp_mid * 3.2
			var c3 := anchor + dir_mid * 17.5
			var c4 := anchor + dir_mid * 13.0 + perp_mid * 3.2
			_b_pent(c0, c1, c2, c3, c4, c_ink)
			_b_line(c2, c3, c_rim, 1.0)
			_b_line(c4, c3, c_rim, 1.0)
			# Circular wax-seal medallion on mid-scroll.
			_b_disc(mid_pt, 5.4, c_ink)
			_b_disc(mid_pt, 3.4, c_acc)
			_b_arc(mid_pt, 4.4, 0.0, TAU, 8, c_rim, 1.0)
			# Twin tapered swallowtail ribbon tails trailing from end_pt.
			var r_len := 14.0 + h1 * 7.0
			var t0 := end_pt - perp_tip * 4.0
			var t1 := end_pt + perp_tip * 0.6
			var t2 := end_pt + dir_tip * r_len + perp_tip * 2.4
			var t3 := end_pt + dir_tip * (r_len - 4.2) - perp_tip * 1.2
			var t4 := end_pt + dir_tip * r_len - perp_tip * 4.8
			_b_swallowtail(t0, t1, t2, t3, t4, c_ink)
			_b_line(t0, t4, c_rim, 1.0)
			var tail_b_tip := end_pt + dir_tip * (r_len * 0.82) + perp_tip * (6.2 + h0 * 3.0)
			_draw_feathered_taper(end_pt + perp_tip * 1.2, tail_b_tip, 2.6, 0.8, 2.8, core_alpha * 0.88)
		"string_greenhouse":
			# Thorn-pod tendril: alternating curved thorn barbs + swollen seed-pod silhouette + curled hook.
			for k in 3:
				var frac := 0.28 + float(k) * 0.24
				var t_base := anchor.lerp(end_pt, frac)
				var sgn := -1.0 if (k % 2 == 0) else 1.0
				var thorn_tip := t_base + perp_mid * (sgn * (6.5 + h0 * 3.0)) - dir_mid * 2.5
				_b_tri(t_base - dir_mid * 2.6, thorn_tip, t_base + dir_mid * 3.0, c_ink)
				_b_line(t_base - dir_mid * 1.4, thorn_tip, c_rim, 0.95)
			# Swollen ribbed thorn-pod hanging at tip.
			var pod_c := end_pt + dir_tip * 7.5
			var pod_r := 6.2 + h1 * 2.2
			_b_pent(
				end_pt - perp_tip * 2.2,
				end_pt + perp_tip * 2.2,
				pod_c + perp_tip * pod_r,
				pod_c + dir_tip * (pod_r * 1.45),
				pod_c - perp_tip * pod_r,
				c_ink
			)
			_b_line(end_pt, pod_c + dir_tip * (pod_r * 1.2), c_acc, 1.15)
			_b_arc(pod_c + dir_tip * (pod_r * 1.55) + perp_tip * 3.2, 3.6, PI * 0.4, PI * 1.7, 6, c_ink, 1.8)
		"obsidian_pilgrim":
			# Cleaved basalt icicles flanking anchor + hanging hexagonal iron brazier cage at tip.
			for side: float in [-1.0, 1.0]:
				var ib := anchor + Vector2(side * (9.0 + h0 * 4.0), -1.0)
				var it := ib + dir_mid * (18.0 + h1 * 12.0) + perp_mid * (side * 2.2)
				_b_tri(ib - Vector2(3.6, 0.0), ib + Vector2(3.6, 0.0), it, c_ink)
				_b_line(ib + Vector2(side * 1.5, 1.0), it, c_rim, 0.95)
			# Suspended iron brazier cage at end_pt.
			var bz_top := end_pt + dir_tip * 2.0
			var bz_h := 13.0 + h0 * 3.5
			var bz_w := 7.4 + h1 * 2.0
			var bz0 := bz_top - perp_tip * bz_w
			var bz1 := bz_top + perp_tip * bz_w
			var bz2 := bz_top + dir_tip * (bz_h * 0.65) + perp_tip * (bz_w * 0.72)
			var bz3 := bz_top + dir_tip * bz_h
			var bz4 := bz_top + dir_tip * (bz_h * 0.65) - perp_tip * (bz_w * 0.72)
			_b_pent(bz0, bz1, bz2, bz3, bz4, c_ink)
			_b_line(bz0, bz1, c_rim, 1.3)
			_b_line(bz_top + dir_tip * (bz_h * 0.34) - perp_tip * (bz_w * 0.56), bz_top + dir_tip * (bz_h * 0.34) + perp_tip * (bz_w * 0.56), c_acc, 1.6)
			_b_disc(bz_top + dir_tip * (bz_h * 0.48), 1.6, c_acc)
		"silent_crown":
			# Bone-silver quatrefoil collar at mid_pt + elongated pointed lancet finial at end_pt.
			var col_w := 5.6 + h0 * 1.6
			_b_quad(
				mid_pt - dir_mid * 4.5,
				mid_pt + perp_mid * col_w,
				mid_pt + dir_mid * 4.5,
				mid_pt - perp_mid * col_w,
				c_ink
			)
			_b_disc(mid_pt, 1.5, c_acc)
			# Pointed bone-silver lancet spear finial.
			var fin_len := 18.0 + h1 * 6.0
			var fin_w := 5.4 + h0 * 1.6
			var fn0 := end_pt - perp_tip * 2.4
			var fn1 := end_pt + perp_tip * 2.4
			var fn2 := end_pt + dir_tip * (fin_len * 0.34) + perp_tip * fin_w
			var fn3 := end_pt + dir_tip * fin_len
			var fn4 := end_pt + dir_tip * (fin_len * 0.34) - perp_tip * fin_w
			_b_pent(fn0, fn1, fn2, fn3, fn4, c_ink)
			_b_line(end_pt, end_pt + dir_tip * (fin_len - 1.5), c_rim, 1.25)
			_b_line(fn4, fn2, c_rim, 1.0)


func silhouette_craft_profile(theme: String = "") -> Dictionary:
	var resolved := theme_id if theme.is_empty() else theme
	return (FOREGROUND_CRAFT_PROFILES.get(resolved, FOREGROUND_CRAFT_PROFILES["moss_cavern"]) as Dictionary).duplicate()


func visible_top_motif_count() -> int:
	return _visible_top_motif_count


func visible_bottom_motif_count() -> int:
	return _visible_bottom_motif_count


func visible_pendant_craft_count() -> int:
	return _visible_pendant_craft_count


func pendant_motif_kind() -> String:
	return INK_ART.pendant_motif_for(theme_id)


func pendant_parallax_ratio() -> float:
	return PENDANT_PARALLAX_MID


func pendant_parallax_range() -> Vector2:
	return Vector2(PENDANT_PARALLAX_MIN, PENDANT_PARALLAX_MAX)


func visible_pendant_count() -> int:
	return _visible_pendant_count


func max_pendant_sway_rad() -> float:
	return 0.0 if not DECORATIVE_MOTION.enabled else _max_pendant_sway_rad


func pendant_elapsed() -> float:
	return _pendant_elapsed


func apply_pendant_airflow(local_x: float, velocity_x: float, strength: float = 1.0) -> void:
	if not DECORATIVE_MOTION.enabled:
		_pendant_airflow_angle = 0.0
		_pendant_airflow_vel = 0.0
		return
	var host := LEVEL_HOST.of(self)
	if _host_freezes_transition(host):
		return
	var p := _resolve_player(host)
	if p != null and (p.get("ui_input_locked") == true):
		return
	_pendant_airflow_focus_x = local_x
	_pendant_airflow_vel = clampf(_pendant_airflow_vel + clampf(velocity_x / 360.0, -1.5, 1.5) * strength * 0.95, -2.4, 2.4)
	_pendant_airflow_angle = clampf(_pendant_airflow_angle + _pendant_airflow_vel * 0.045, -0.30, 0.30)
	queue_redraw()


func _draw_bottom_band_and_silhouettes(world_rect: Rect2, rect: Rect2, core_alpha: float) -> void:
	_visible_bottom_motif_count = 0
	if core_alpha <= 0.01:
		return
	var left := rect.position.x - 16.0
	var right := rect.end.x + 16.0
	var bot_y := rect.end.y + 8.0
	var lip_h := 15.0
	var c_solid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_mid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.58)
	var c_clear := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	_b_quad_cols(
		Vector2(left, bot_y - lip_h), Vector2(right, bot_y - lip_h), Vector2(right, bot_y), Vector2(left, bot_y),
		c_mid, c_mid, c_solid, c_solid
	)
	_b_quad_cols(
		Vector2(left, bot_y - lip_h - 12.0), Vector2(right, bot_y - lip_h - 12.0), Vector2(right, bot_y - lip_h), Vector2(left, bot_y - lip_h),
		c_clear, c_clear, c_mid, c_mid
	)
	var prof := _craft_profile()
	_draw_corner_spandrel(rect, true, false, core_alpha, prof)
	_draw_corner_spandrel(rect, false, false, core_alpha, prof)
	# 1.34x X-parallax silhouette cells.
	var world_left: float = world_rect.position.x
	var cam_x: float = world_left + rect.size.x * 0.5
	var shift: float = cam_x * (BOTTOM_PARALLAX_X - 1.0)
	var u_min: float = (world_left + shift) - BOTTOM_CELL_STEP
	var u_max: float = (world_left + rect.size.x + shift) + BOTTOM_CELL_STEP
	var first_cell := floori(u_min / BOTTOM_CELL_STEP)
	var last_cell := ceili(u_max / BOTTOM_CELL_STEP)
	var half_w := maxf(rect.size.x * 0.5, 1.0)
	var local_center_x := rect.size.x * 0.5
	var th := theme_id.hash()
	for cell in range(first_cell, last_cell + 1):
		var h0 := _cell_hash_h(cell, 409, th)
		var h1 := _cell_hash_h(cell, 523, th)
		var h2 := _cell_hash_h(cell, 617, th)
		var cell_u := (float(cell) + 0.14 + h0 * 0.72) * BOTTOM_CELL_STEP
		var lx := (cell_u - shift) - world_left
		if lx < rect.position.x - 120.0 or lx > rect.end.x + 120.0:
			continue
		var edge_bias := clampf(absf(lx - local_center_x) / half_w, 0.0, 1.0)
		var depth_scale := lerpf(0.74, 1.36, edge_bias * edge_bias)
		_draw_bottom_theme_motif(lx, rect.end.y, depth_scale, h0, h1, h2, core_alpha, prof)
		_visible_bottom_motif_count += 1


func _draw_corner_spandrel(rect: Rect2, is_left: bool, is_top: bool, core_alpha: float, prof: Dictionary) -> void:
	var sx := 1.0 if is_left else -1.0
	var sy := 1.0 if is_top else -1.0
	var ox := (rect.position.x - 6.0) if is_left else (rect.end.x + 6.0)
	var oy := (rect.position.y - 6.0) if is_top else (rect.end.y + 6.0)
	var span_x := minf(rect.size.x * 0.20, 196.0)
	var span_y := minf(rect.size.y * (0.22 if is_top else 0.17), 118.0 if is_top else 90.0)
	if span_x < 8.0 or span_y < 8.0:
		return
	var root_pt := Vector2(ox, oy)
	var ai0 := Vector2(ox + sx * span_x, oy)
	var ai1 := Vector2(ox + sx * span_x * 0.46, oy + sy * span_y * 0.30)
	var ai2 := Vector2(ox + sx * span_x * 0.18, oy + sy * span_y * 0.62)
	var ai3 := Vector2(ox, oy + sy * span_y)
	var ao0 := Vector2(ox + sx * (span_x + 14.0), oy)
	var ao1 := Vector2(ox + sx * (span_x * 0.46 + 11.0), oy + sy * (span_y * 0.30 + 9.0))
	var ao2 := Vector2(ox + sx * (span_x * 0.18 + 10.0), oy + sy * (span_y * 0.62 + 9.0))
	var ao3 := Vector2(ox, oy + sy * (span_y + 12.0))
	var c_root := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_edge := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.72)
	var c_zero := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	_b_tri_cols(root_pt, ai0, ai1, c_root, c_edge, c_edge)
	_b_tri_cols(root_pt, ai1, ai2, c_root, c_edge, c_edge)
	_b_tri_cols(root_pt, ai2, ai3, c_root, c_edge, c_edge)
	_b_quad_cols(ai0, ai1, ao1, ao0, c_edge, c_edge, c_zero, c_zero)
	_b_quad_cols(ai1, ai2, ao2, ao1, c_edge, c_edge, c_zero, c_zero)
	_b_quad_cols(ai2, ai3, ao3, ao2, c_edge, c_edge, c_zero, c_zero)
	# Subtle recessed architectural cusp/flange rim along the inner corner curve.
	var rim_base: Color = prof.rim
	var c_rim := Color(rim_base.r, rim_base.g, rim_base.b, core_alpha * 0.24)
	_b_line(ai0, ai1, c_rim, 1.2)
	_b_line(ai1, ai2, c_rim, 1.2)
	_b_line(ai2, ai3, c_rim, 1.2)


func _draw_feathered_taper(base_pos: Vector2, tip_pos: Vector2, half_base: float, half_tip: float, feather_px: float, core_alpha: float) -> void:
	var dir := tip_pos - base_pos
	var len := dir.length()
	if len <= 2.0 or half_base <= 0.4 or half_tip <= 0.2 or feather_px <= 0.5:
		return
	var n := Vector2(-dir.y, dir.x) / len
	var tip_ext := dir / len * feather_px
	var c_base := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_tip := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.74)
	var c_fbase := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, core_alpha * 0.38)
	var c_zero := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	var mid_pos := base_pos.lerp(tip_pos, 0.52)
	var half_mid := lerpf(half_base, half_tip, 0.45)
	# Outer soft feather skirt (quad + tip triangle)
	var fo_l0 := base_pos - n * (half_base + feather_px)
	var fo_r0 := base_pos + n * (half_base + feather_px)
	var fo_l1 := mid_pos - n * (half_mid + feather_px * 0.85)
	var fo_r1 := mid_pos + n * (half_mid + feather_px * 0.85)
	var fo_tip := tip_pos + tip_ext
	_b_quad_cols(fo_l0, fo_r0, fo_r1, fo_l1, c_fbase, c_fbase, c_zero, c_zero)
	_b_tri_cols(fo_l1, fo_r1, fo_tip, c_zero, c_zero, c_zero)
	# Inner deep-ink silhouette core (two stacked quads)
	var ci_l0 := base_pos - n * half_base
	var ci_r0 := base_pos + n * half_base
	var ci_l1 := mid_pos - n * half_mid
	var ci_r1 := mid_pos + n * half_mid
	var ci_lt := tip_pos - n * half_tip
	var ci_rt := tip_pos + n * half_tip
	_b_quad_cols(ci_l0, ci_r0, ci_r1, ci_l1, c_base, c_base, c_base, c_base)
	_b_quad_cols(ci_l1, ci_r1, ci_rt, ci_lt, c_base, c_base, c_tip, c_tip)


func _draw_top_theme_motif(wx: float, top_y: float, scale_k: float, h0: float, h1: float, h2: float, core_alpha: float, prof: Dictionary) -> void:
	var root_y := top_y + 2.0
	var lean := (h1 - 0.5) * 28.0
	var c_ink := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.96)
	var rim_base: Color = prof.rim
	var acc_base: Color = prof.accent
	var c_rim := Color(rim_base.r, rim_base.g, rim_base.b, core_alpha * 0.28)
	var c_acc := Color(acc_base.r, acc_base.g, acc_base.b, core_alpha * 0.36)
	if theme_id == "rain_foundry":
		# Riveted I-beam gusset + pipe valve wheel + hanging forged chain-hook silhouette
		var girder_d := (34.0 + h0 * 32.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 52.0 + h2 * 24.0, girder_d * 0.72, 8.5, core_alpha)
		# Bolted gusset notch & subtle rivet studs along flange.
		_b_disc(Vector2(wx - 20.0, root_y + 10.0), 1.6, c_rim)
		_b_disc(Vector2(wx, root_y + 10.0), 1.6, c_rim)
		_b_disc(Vector2(wx + 20.0, root_y + 10.0), 1.6, c_rim)
		var chain_len := (50.0 + h1 * 52.0) * scale_k
		var tip := Vector2(wx + lean * 0.25, root_y + chain_len)
		_draw_feathered_taper(Vector2(wx, root_y + 6.0), tip, 6.0, 2.2, 6.8, core_alpha)
		if h2 > 0.32:
			# Forged chain-hook arc & pipe-valve wheel silhouette.
			_b_arc(tip + Vector2(0.0, 5.0), 6.2, -0.2, PI * 1.15, 8, c_ink, 3.2)
			_b_arc(tip + Vector2(0.0, 5.0), 6.2, 0.1, PI * 0.92, 6, c_rim, 1.05)
		else:
			var vc := Vector2(wx + 24.0, root_y + girder_d * 0.45)
			_b_arc(vc, 8.2, 0.0, TAU, 8, c_ink, 2.8)
			_b_line(vc - Vector2(7.0, 0.0), vc + Vector2(7.0, 0.0), c_ink, 1.6)
			_b_line(vc - Vector2(0.0, 7.0), vc + Vector2(0.0, 7.0), c_ink, 1.6)
			_b_arc(vc, 7.5, -PI * 0.8, 0.0, 6, c_rim, 1.0)
	elif theme_id == "salt_archive":
		# Pointed Gothic tracery cusp arch + wax-seal scroll ribbon silhouette
		var drape_h := (46.0 + h0 * 50.0) * scale_k
		_draw_feathered_arch_hump(wx - 22.0, root_y, 1.0, 44.0, drape_h * 0.68, 8.5, core_alpha)
		# Pointed Gothic trefoil cusp silhouette.
		var cusp_tip := Vector2(wx - 22.0, root_y + drape_h * 0.84)
		_b_tri(Vector2(wx - 36.0, root_y + 6.0), Vector2(wx - 8.0, root_y + 6.0), cusp_tip, c_ink)
		_b_line(Vector2(wx - 31.0, root_y + 12.0), cusp_tip, c_rim, 1.05)
		var rib_tip := Vector2(wx + 14.0 + lean * 0.22, root_y + drape_h * 1.04)
		_draw_feathered_taper(Vector2(wx + 14.0, root_y + 4.0), rib_tip, 14.0, 2.2, 8.0, core_alpha)
		# Crimson wax-seal medallion & forked ribbon notch.
		var seal_c := Vector2(wx + 14.0 + lean * 0.10, root_y + drape_h * 0.48)
		_b_disc(seal_c, 4.8, c_ink)
		_b_disc(seal_c, 2.8, c_acc)
	elif theme_id == "string_greenhouse":
		# Sweeping glasshouse arch rib + thorn-pod tendril vines
		var bough_h := (48.0 + h0 * 54.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 60.0 + h1 * 20.0, bough_h * 0.56, 9.0, core_alpha)
		var vine_a := Vector2(wx - 14.0 + lean, root_y + bough_h)
		var vine_b := Vector2(wx + 18.0 + lean * 0.6, root_y + bough_h * 0.78)
		_draw_feathered_taper(Vector2(wx - 14.0, root_y + 4.0), vine_a, 10.0, 1.5, 8.0, core_alpha)
		_draw_feathered_taper(Vector2(wx + 18.0, root_y + 4.0), vine_b, 7.6, 1.2, 7.2, core_alpha)
		# Thorn barbs & teardrop thorn-pod at vine_a tip.
		var mid_v := Vector2(wx - 14.0, root_y + 4.0).lerp(vine_a, 0.55)
		_b_tri(mid_v - Vector2(0.0, 3.0), mid_v + Vector2(8.5, -1.0), mid_v + Vector2(0.0, 3.5), c_ink)
		_b_tri(vine_a + Vector2(-4.5, -2.0), vine_a + Vector2(4.5, -2.0), vine_a + Vector2(0.0, 9.5), c_ink)
		_b_line(vine_a + Vector2(0.0, -1.0), vine_a + Vector2(0.0, 8.0), c_acc, 1.1)
	elif theme_id == "obsidian_pilgrim":
		# Jagged hexagonal basalt icicles + suspended iron brazier silhouette
		var spike_h := (48.0 + h0 * 52.0) * scale_k
		var s_tip := Vector2(wx - 10.0 + lean * 0.35, root_y + spike_h)
		_draw_feathered_taper(Vector2(wx, root_y + 2.0), s_tip, 19.0, 1.6, 8.0, core_alpha)
		_b_line(Vector2(wx + 4.0, root_y + 6.0), s_tip, c_rim, 1.0)
		if h1 > 0.28:
			var b_x := wx + 26.0
			var b_y := root_y + spike_h * 0.64
			_draw_feathered_taper(Vector2(b_x, root_y + 2.0), Vector2(b_x, b_y), 3.6, 1.8, 5.0, core_alpha * 0.94)
			_b_pent(
				Vector2(b_x - 8.5, b_y),
				Vector2(b_x + 8.5, b_y),
				Vector2(b_x + 5.6, b_y + 10.5),
				Vector2(b_x, b_y + 14.0),
				Vector2(b_x - 5.6, b_y + 10.5),
				c_ink
			)
			_b_line(Vector2(b_x - 4.8, b_y + 4.5), Vector2(b_x + 4.8, b_y + 4.5), c_acc, 1.5)
	elif theme_id == "silent_crown":
		# Cathedral pointed lancet arch + bone-silver lancet finial spire
		var rib_h := (46.0 + h0 * 50.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 54.0, rib_h * 0.64, 8.5, core_alpha)
		var f_tip := Vector2(wx + lean * 0.16, root_y + rib_h * 1.06)
		_draw_feathered_taper(Vector2(wx, root_y + 4.0), f_tip, 11.0, 1.4, 7.8, core_alpha)
		# Carved lancet collar & silver center spine.
		var collar_y := root_y + rib_h * 0.56
		_b_quad(
			Vector2(wx - 7.5, collar_y),
			Vector2(wx, collar_y - 4.5),
			Vector2(wx + 7.5, collar_y),
			Vector2(wx, collar_y + 4.5),
			c_ink
		)
		_b_line(Vector2(wx, root_y + 12.0), f_tip, c_rim, 1.15)
		_b_disc(Vector2(wx, collar_y), 1.4, c_acc)
	else:
		# moss_cavern: Ancient bell-beam arch + hanging bronze handbell & drooping fern fronds
		var vine_h := (46.0 + h0 * 52.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 56.0 + h2 * 20.0, vine_h * 0.54, 9.0, core_alpha)
		var v_tip := Vector2(wx - 10.0 + lean, root_y + vine_h)
		_draw_feathered_taper(Vector2(wx - 10.0, root_y + 4.0), v_tip, 10.5, 1.4, 8.0, core_alpha)
		# Paired fern leaflets along drooping aerial frond.
		var f_mid := Vector2(wx - 10.0, root_y + 4.0).lerp(v_tip, 0.52)
		_draw_feathered_taper(f_mid, f_mid + Vector2(-11.0, 7.0), 2.8, 0.7, 3.0, core_alpha * 0.88)
		_draw_feathered_taper(f_mid, f_mid + Vector2(11.0, 8.0), 2.8, 0.7, 3.0, core_alpha * 0.88)
		if h1 > 0.28:
			# Miniature hanging bronze handbell silhouette suspended from beam arch.
			var bx := wx + 22.0
			var by := root_y + vine_h * 0.56
			_draw_feathered_taper(Vector2(bx, root_y + 4.0), Vector2(bx, by), 2.6, 1.4, 4.2, core_alpha * 0.94)
			var hb2 := Vector2(bx + 7.4, by + 12.0)
			var hb3 := Vector2(bx - 7.4, by + 12.0)
			_b_quad(Vector2(bx - 3.2, by), Vector2(bx + 3.2, by), hb2, hb3, c_ink)
			_b_line(hb3, hb2, c_acc, 1.25)
			_b_disc(Vector2(bx, by + 13.8), 1.8, c_ink)


func _draw_bottom_theme_motif(wx: float, bot_y: float, scale_k: float, h0: float, h1: float, h2: float, core_alpha: float, prof: Dictionary) -> void:
	var root_y := bot_y - 2.0
	var lean := (h1 - 0.5) * 30.0
	var c_ink := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.96)
	var rim_base: Color = prof.rim
	var acc_base: Color = prof.accent
	var c_rim := Color(rim_base.r, rim_base.g, rim_base.b, core_alpha * 0.26)
	var c_acc := Color(acc_base.r, acc_base.g, acc_base.b, core_alpha * 0.34)
	if theme_id == "rain_foundry":
		# Wrought-iron balustrade post + flanged canal pipe & spoked valve wheel
		var post_h := (34.0 + h0 * 38.0) * scale_k
		_draw_feathered_arch_hump(wx + 20.0, root_y, -1.0, 42.0, post_h * 0.54, 7.5, core_alpha)
		var p_top := Vector2(wx - 8.0, root_y - post_h)
		_draw_feathered_taper(Vector2(wx - 8.0, root_y - 2.0), p_top, 7.5, 3.4, 7.0, core_alpha)
		# Pipe valve wheel atop balustrade stanchion.
		_b_arc(p_top, 6.8, 0.0, TAU, 8, c_ink, 2.6)
		_b_line(p_top - Vector2(6.0, 0.0), p_top + Vector2(6.0, 0.0), c_ink, 1.5)
		_b_arc(p_top, 6.2, -PI * 0.85, -PI * 0.1, 5, c_rim, 1.0)
	elif theme_id == "salt_archive":
		# Stacked folio silhouettes + Gothic lancet stele finial & ribbon tag
		var stele_h := (34.0 + h0 * 40.0) * scale_k
		_draw_feathered_arch_hump(wx - 14.0, root_y, -1.0, 40.0 + h2 * 16.0, stele_h * 0.58, 8.0, core_alpha)
		var s_top := Vector2(wx + 16.0 + lean * 0.22, root_y - stele_h)
		_draw_feathered_taper(Vector2(wx + 16.0, root_y - 2.0), s_top, 13.0, 4.2, 7.8, core_alpha)
		# Gothic pointed pediment crown & wax-seal pip.
		_b_tri(s_top + Vector2(-6.5, 4.0), s_top + Vector2(6.5, 4.0), s_top + Vector2(0.0, -7.5), c_ink)
		_b_line(s_top + Vector2(-5.5, 3.5), s_top + Vector2(0.0, -6.5), c_rim, 1.0)
		_b_disc(s_top + Vector2(0.0, 4.0), 2.1, c_acc)
	elif theme_id == "string_greenhouse":
		# Broad thorn-leaf cluster + curled root blades & upright bud pod
		var leaf_h := (38.0 + h0 * 44.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, -1.0, 50.0, leaf_h * 0.56, 8.5, core_alpha)
		var l_tip := Vector2(wx - 28.0 + lean, root_y - leaf_h)
		var r_tip := Vector2(wx + 28.0 + lean * 0.5, root_y - leaf_h * 0.84)
		_draw_feathered_taper(Vector2(wx - 12.0, root_y - 2.0), l_tip, 12.0, 1.6, 8.0, core_alpha)
		_draw_feathered_taper(Vector2(wx + 10.0, root_y - 2.0), r_tip, 10.0, 1.5, 7.5, core_alpha)
		var bud_c := Vector2(wx, root_y - leaf_h * 0.62)
		_b_tri(bud_c + Vector2(-4.2, 4.0), bud_c + Vector2(4.2, 4.0), bud_c + Vector2(0.0, -7.0), c_ink)
		_b_disc(bud_c + Vector2(0.0, -2.0), 1.6, c_acc)
	elif theme_id == "obsidian_pilgrim":
		# Cleaved basalt prism fangs + iron pilgrim brazier stake
		var stake_h := (36.0 + h0 * 44.0) * scale_k
		var st_tip := Vector2(wx + lean * 0.40, root_y - stake_h)
		_draw_feathered_taper(Vector2(wx, root_y - 2.0), st_tip, 16.0, 1.6, 7.5, core_alpha)
		_b_line(Vector2(wx + 3.0, root_y - 8.0), st_tip, c_rim, 1.0)
		_draw_feathered_arch_hump(wx + 26.0, root_y, -1.0, 36.0, stake_h * 0.52, 7.5, core_alpha)
		if h2 > 0.35:
			var cage_c := Vector2(wx + 26.0, root_y - stake_h * 0.58)
			_b_line(cage_c - Vector2(4.5, 0.0), cage_c + Vector2(4.5, 0.0), c_acc, 1.5)
	elif theme_id == "silent_crown":
		# Bone-silver lancet balustrade spire + carved ossuary finial ribs
		var bone_h := (34.0 + h0 * 40.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, -1.0, 44.0, bone_h * 0.54, 8.0, core_alpha)
		var b_tip := Vector2(wx + lean * 0.16, root_y - bone_h * 1.06)
		_draw_feathered_taper(Vector2(wx, root_y - 2.0), b_tip, 9.2, 1.6, 7.5, core_alpha)
		var cross_y := root_y - bone_h * 0.66
		_b_quad(
			Vector2(wx - 7.0, cross_y),
			Vector2(wx, cross_y - 4.0),
			Vector2(wx + 7.0, cross_y),
			Vector2(wx, cross_y + 4.0),
			c_ink
		)
		_b_line(Vector2(wx, root_y - 10.0), b_tip, c_rim, 1.15)
		_b_disc(Vector2(wx, cross_y), 1.35, c_acc)
	else:
		# moss_cavern: Layered black fern fronds + mossy bell-stone foreground silhouette
		var fern_h := (36.0 + h0 * 42.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, -1.0, 48.0 + h2 * 16.0, fern_h * 0.56, 8.5, core_alpha)
		var lf_tip := Vector2(wx - 24.0 + lean, root_y - fern_h)
		var rf_tip := Vector2(wx + 26.0 + lean * 0.6, root_y - fern_h * 0.84)
		_draw_feathered_taper(Vector2(wx - 8.0, root_y - 2.0), lf_tip, 9.8, 1.4, 7.5, core_alpha)
		_draw_feathered_taper(Vector2(wx + 10.0, root_y - 2.0), rf_tip, 8.4, 1.4, 7.2, core_alpha)
		# Fine serrated fern pinnae notches & soft moss rim.
		var lf_mid := Vector2(wx - 8.0, root_y - 2.0).lerp(lf_tip, 0.55)
		_draw_feathered_taper(lf_mid, lf_mid + Vector2(-9.0, -5.0), 2.4, 0.6, 2.8, core_alpha * 0.86)
		_b_line(Vector2(wx - 8.0, root_y - 6.0), lf_tip, c_rim, 0.95)


func _draw_feathered_arch_hump(cx: float, base_y: float, sign_y: float, half_w: float, height: float, feather_px: float, core_alpha: float) -> void:
	if half_w <= 2.0 or height <= 2.0 or feather_px <= 0.5 or is_zero_approx(sign_y):
		return
	var c_base := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_crest := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.80)
	var c_zero := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	var p0 := Vector2(cx - half_w, base_y)
	var p1 := Vector2(cx - half_w * 0.56, base_y + sign_y * height * 0.72)
	var p2 := Vector2(cx, base_y + sign_y * height)
	var p3 := Vector2(cx + half_w * 0.56, base_y + sign_y * height * 0.72)
	var p4 := Vector2(cx + half_w, base_y)
	var f0 := Vector2(cx - half_w - feather_px, base_y)
	var f1 := Vector2(cx - half_w * 0.60 - feather_px * 0.7, base_y + sign_y * (height * 0.74 + feather_px))
	var f2 := Vector2(cx, base_y + sign_y * (height + feather_px * 1.15))
	var f3 := Vector2(cx + half_w * 0.60 + feather_px * 0.7, base_y + sign_y * (height * 0.74 + feather_px))
	var f4 := Vector2(cx + half_w + feather_px, base_y)
	_b_quad_cols(p0, p1, f1, f0, c_crest, c_crest, c_zero, c_zero)
	_b_quad_cols(p1, p2, f2, f1, c_crest, c_crest, c_zero, c_zero)
	_b_quad_cols(p2, p3, f3, f2, c_crest, c_crest, c_zero, c_zero)
	_b_quad_cols(p3, p4, f4, f3, c_crest, c_crest, c_zero, c_zero)
	var base := _b_pts.size()
	_b_pts.append(p0)
	_b_pts.append(p1)
	_b_pts.append(p2)
	_b_pts.append(p3)
	_b_pts.append(p4)
	_b_cols.append(c_base)
	_b_cols.append(c_crest)
	_b_cols.append(c_crest)
	_b_cols.append(c_crest)
	_b_cols.append(c_base)
	_b_idx.append(base)
	_b_idx.append(base + 1)
	_b_idx.append(base + 2)
	_b_idx.append(base)
	_b_idx.append(base + 2)
	_b_idx.append(base + 3)
	_b_idx.append(base)
	_b_idx.append(base + 3)
	_b_idx.append(base + 4)


static func _cell_hash_h(cell: int, salt: int, th: int) -> float:
	var n: int = (cell * 73856093) ^ (salt * 19349663) ^ th
	return float(posmod(n, 10000)) / 10000.0


func _cell_hash(cell: int, salt: int) -> float:
	return _cell_hash_h(cell, salt, theme_id.hash())


func _resolve_player(host: Node) -> Node2D:
	if is_instance_valid(host):
		var hid := host.get_instance_id()
		if _cached_host_id != hid:
			_refresh_host_caps(host)
		if _host_has_player:
			var p: Variant = host.get("player")
			if p is Node2D and is_instance_valid(p):
				return p as Node2D
	return null


func _is_reduced_flash(host: Node) -> bool:
	var p := _resolve_player(host)
	if p != null:
		var acc: Variant = p.get_meta("accessibility", {}) if p.has_meta("accessibility") else {}
		if acc is Dictionary and not bool((acc as Dictionary).get("flash_enabled", true)):
			return true
	return false


func _host_freezes_transition(host: Node) -> bool:
	if not is_instance_valid(host) or host.is_queued_for_deletion():
		return false
	var hid := host.get_instance_id()
	if _cached_host_id != hid:
		_refresh_host_caps(host)
	if _host_has_loading and host.get("world_loading") == true:
		return true
	if _host_has_transition and host.get("chapter_transitioning") == true:
		return true
	if _host_has_overlay:
		var ov: Variant = host.get("active_overlay")
		if ov is String and not String(ov).is_empty():
			return true
	if _host_has_player:
		var p: Variant = host.get("player")
		if is_instance_valid(p):
			var hp_val: Variant = p.get("hp")
			if (hp_val is int or hp_val is float) and float(hp_val) <= 0.0:
				return true
	return false


func _refresh_host_caps(host: Node) -> void:
	_cached_host_id = host.get_instance_id()
	_host_has_loading = &"world_loading" in host
	_host_has_transition = &"chapter_transitioning" in host
	_host_has_overlay = &"active_overlay" in host
	_host_has_player = &"player" in host
