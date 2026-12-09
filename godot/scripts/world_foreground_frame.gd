extends Node2D
## Silksong-style pure-black parallax foreground silhouette frame (z=18)
## and analytical velvet stage vignette (z=24).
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
		if Geometry2D.triangulate_polygon(pts).is_empty():
			return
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
	_draw_top_band_and_silhouettes(world_rect, local_rect, top_edge_alpha)
	_draw_bottom_band_and_silhouettes(world_rect, local_rect, bottom_edge_alpha)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_top_band_and_silhouettes(world_rect: Rect2, rect: Rect2, core_alpha: float) -> void:
	if core_alpha <= 0.01:
		return
	var left := rect.position.x - 16.0
	var right := rect.end.x + 16.0
	var top_y := rect.position.y - 8.0
	var lip_h := 18.0
	var c_solid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_mid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.62)
	var c_clear := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	# Soft continuous proscenium top lip (core + feathered skirt, zero hard horizontal cut).
	_draw_safe_polygon(
		PackedVector2Array([Vector2(left, top_y), Vector2(right, top_y), Vector2(right, top_y + lip_h), Vector2(left, top_y + lip_h)]),
		PackedColorArray([c_solid, c_solid, c_mid, c_mid])
	)
	_draw_safe_polygon(
		PackedVector2Array([Vector2(left, top_y + lip_h), Vector2(right, top_y + lip_h), Vector2(right, top_y + lip_h + 14.0), Vector2(left, top_y + lip_h + 14.0)]),
		PackedColorArray([c_mid, c_mid, c_clear, c_clear])
	)
	# Corner spandrel arches framing left/right upper screen corners.
	_draw_corner_spandrel(rect, true, true, core_alpha)
	_draw_corner_spandrel(rect, false, true, core_alpha)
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
	for cell in range(first_cell, last_cell + 1):
		var h0 := _cell_hash(cell, 101)
		var h1 := _cell_hash(cell, 211)
		var h2 := _cell_hash(cell, 307)
		var cell_u := (float(cell) + 0.18 + h0 * 0.64) * TOP_CELL_STEP
		var lx := (cell_u - shift) - world_left
		if lx < rect.position.x - 130.0 or lx > rect.end.x + 130.0:
			continue
		# Shallower near screen center so vertical jump headroom stays open; deeper near edges.
		var edge_bias := clampf(absf(lx - local_center_x) / half_w, 0.0, 1.0)
		var arch_scale := lerpf(0.76, 1.38, edge_bias * edge_bias)
		_draw_top_theme_motif(lx, rect.position.y, arch_scale, h0, h1, h2, core_alpha)
	_draw_parallax_hanging_pendants(world_rect, rect, core_alpha)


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
	for cell in range(first_cell, last_cell + 1):
		var h0 := _cell_hash(cell, 733)
		var h1 := _cell_hash(cell, 857)
		var band_ratio: float = float(PENDANT_PARALLAX_BANDS[posmod(cell, PENDANT_PARALLAX_BANDS.size())])
		var shift := cam_x * (band_ratio - 1.0)
		var cell_u := (float(cell) + 0.20 + h0 * 0.60) * PENDANT_CELL_STEP
		var lx := (cell_u - shift) - world_left
		if lx < rect.position.x - 84.0 or lx > rect.end.x + 84.0:
			continue
		var edge_bias := clampf(absf(lx - local_center_x) / half_w, 0.0, 1.0)
		var length := (58.0 + h1 * 46.0) * lerpf(0.66, 1.18, edge_bias * edge_bias)
		var sway := _pendant_sway_for_cell(cell, lx, h0, h1)
		INK_ART.draw_foreground_pendant(self, theme_id, Vector2(lx, rect.position.y + 3.0), length, sway, h0, h1, core_alpha)
		_visible_pendant_count += 1
		peak_sway = maxf(peak_sway, absf(sway))
	_max_pendant_sway_rad = 0.0 if not DECORATIVE_MOTION.enabled else peak_sway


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
	if core_alpha <= 0.01:
		return
	var left := rect.position.x - 16.0
	var right := rect.end.x + 16.0
	var bot_y := rect.end.y + 8.0
	var lip_h := 15.0
	var c_solid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_mid := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.58)
	var c_clear := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	_draw_safe_polygon(
		PackedVector2Array([Vector2(left, bot_y - lip_h), Vector2(right, bot_y - lip_h), Vector2(right, bot_y), Vector2(left, bot_y)]),
		PackedColorArray([c_mid, c_mid, c_solid, c_solid])
	)
	_draw_safe_polygon(
		PackedVector2Array([Vector2(left, bot_y - lip_h - 12.0), Vector2(right, bot_y - lip_h - 12.0), Vector2(right, bot_y - lip_h), Vector2(left, bot_y - lip_h)]),
		PackedColorArray([c_clear, c_clear, c_mid, c_mid])
	)
	_draw_corner_spandrel(rect, true, false, core_alpha)
	_draw_corner_spandrel(rect, false, false, core_alpha)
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
	for cell in range(first_cell, last_cell + 1):
		var h0 := _cell_hash(cell, 409)
		var h1 := _cell_hash(cell, 523)
		var h2 := _cell_hash(cell, 617)
		var cell_u := (float(cell) + 0.14 + h0 * 0.72) * BOTTOM_CELL_STEP
		var lx := (cell_u - shift) - world_left
		if lx < rect.position.x - 120.0 or lx > rect.end.x + 120.0:
			continue
		var edge_bias := clampf(absf(lx - local_center_x) / half_w, 0.0, 1.0)
		var depth_scale := lerpf(0.74, 1.36, edge_bias * edge_bias)
		_draw_bottom_theme_motif(lx, rect.end.y, depth_scale, h0, h1, h2, core_alpha)


func _draw_corner_spandrel(rect: Rect2, is_left: bool, is_top: bool, core_alpha: float) -> void:
	var sx := 1.0 if is_left else -1.0
	var sy := 1.0 if is_top else -1.0
	var ox := (rect.position.x - 6.0) if is_left else (rect.end.x + 6.0)
	var oy := (rect.position.y - 6.0) if is_top else (rect.end.y + 6.0)
	var span_x := minf(rect.size.x * 0.20, 196.0)
	var span_y := minf(rect.size.y * (0.22 if is_top else 0.17), 118.0 if is_top else 90.0)
	if span_x < 8.0 or span_y < 8.0:
		return
	var root_pt := Vector2(ox, oy)
	var arc_in: Array[Vector2] = [
		Vector2(ox + sx * span_x, oy),
		Vector2(ox + sx * span_x * 0.46, oy + sy * span_y * 0.30),
		Vector2(ox + sx * span_x * 0.18, oy + sy * span_y * 0.62),
		Vector2(ox, oy + sy * span_y),
	]
	var arc_out: Array[Vector2] = [
		Vector2(ox + sx * (span_x + 14.0), oy),
		Vector2(ox + sx * (span_x * 0.46 + 11.0), oy + sy * (span_y * 0.30 + 9.0)),
		Vector2(ox + sx * (span_x * 0.18 + 10.0), oy + sy * (span_y * 0.62 + 9.0)),
		Vector2(ox, oy + sy * (span_y + 12.0)),
	]
	var c_root := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha)
	var c_edge := Color(CORE_INK.r, CORE_INK.g, CORE_INK.b, core_alpha * 0.72)
	var c_zero := Color(FEATHER_INK.r, FEATHER_INK.g, FEATHER_INK.b, 0.0)
	for i in range(3):
		_draw_safe_polygon(
			PackedVector2Array([root_pt, arc_in[i], arc_in[i + 1]]),
			PackedColorArray([c_root, c_edge, c_edge])
		)
		_draw_safe_polygon(
			PackedVector2Array([arc_in[i], arc_in[i + 1], arc_out[i + 1], arc_out[i]]),
			PackedColorArray([c_edge, c_edge, c_zero, c_zero])
		)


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
	# Outer soft feather skirt
	var fo_l0 := base_pos - n * (half_base + feather_px)
	var fo_r0 := base_pos + n * (half_base + feather_px)
	var fo_l1 := mid_pos - n * (half_mid + feather_px * 0.85)
	var fo_r1 := mid_pos + n * (half_mid + feather_px * 0.85)
	var fo_tip := tip_pos + tip_ext
	_draw_safe_polygon(
		PackedVector2Array([fo_l0, fo_r0, fo_r1, fo_tip, fo_l1]),
		PackedColorArray([c_fbase, c_fbase, c_zero, c_zero, c_zero])
	)
	# Inner deep-ink silhouette core
	var ci_l0 := base_pos - n * half_base
	var ci_r0 := base_pos + n * half_base
	var ci_l1 := mid_pos - n * half_mid
	var ci_r1 := mid_pos + n * half_mid
	var ci_lt := tip_pos - n * half_tip
	var ci_rt := tip_pos + n * half_tip
	_draw_safe_polygon(
		PackedVector2Array([ci_l0, ci_r0, ci_r1, ci_rt, ci_lt, ci_l1]),
		PackedColorArray([c_base, c_base, c_base, c_tip, c_tip, c_base])
	)


func _draw_top_theme_motif(wx: float, top_y: float, scale_k: float, h0: float, h1: float, h2: float, core_alpha: float) -> void:
	var root_y := top_y + 2.0
	var lean := (h1 - 0.5) * 28.0
	if theme_id == "rain_foundry":
		# Riveted I-beam gusset + hanging iron chain silhouette
		var girder_d := (34.0 + h0 * 32.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 52.0 + h2 * 24.0, girder_d * 0.72, 8.5, core_alpha)
		var chain_len := (52.0 + h1 * 56.0) * scale_k
		_draw_feathered_taper(Vector2(wx, root_y + 6.0), Vector2(wx + lean * 0.25, root_y + chain_len), 6.2, 2.4, 7.0, core_alpha)
		if h2 > 0.35:
			_draw_feathered_arch_hump(wx + lean * 0.25, root_y + chain_len - 4.0, 1.0, 10.0, 13.0, 6.0, core_alpha * 0.92)
	elif theme_id == "salt_archive":
		# Pointed Gothic cusp arch + draped archive tapestry curtain
		var drape_h := (46.0 + h0 * 50.0) * scale_k
		_draw_feathered_arch_hump(wx - 24.0, root_y, 1.0, 44.0, drape_h * 0.70, 8.5, core_alpha)
		_draw_feathered_taper(Vector2(wx + 12.0, root_y + 4.0), Vector2(wx + 12.0 + lean * 0.22, root_y + drape_h * 1.10), 16.0, 2.0, 8.5, core_alpha)
	elif theme_id == "string_greenhouse":
		# Sweeping glasshouse arch rib + lush drooping vine boughs & closed thorn-bud
		var bough_h := (48.0 + h0 * 54.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 60.0 + h1 * 20.0, bough_h * 0.56, 9.0, core_alpha)
		_draw_feathered_taper(Vector2(wx - 14.0, root_y + 4.0), Vector2(wx - 14.0 + lean, root_y + bough_h), 10.5, 1.4, 8.0, core_alpha)
		_draw_feathered_taper(Vector2(wx + 18.0, root_y + 4.0), Vector2(wx + 18.0 + lean * 0.6, root_y + bough_h * 0.78), 8.0, 1.2, 7.5, core_alpha)
	elif theme_id == "obsidian_pilgrim":
		# Jagged columnar basalt spine + wind-torn pilgrim war banner
		var spike_h := (48.0 + h0 * 54.0) * scale_k
		_draw_feathered_taper(Vector2(wx, root_y + 2.0), Vector2(wx - 10.0 + lean * 0.4, root_y + spike_h), 20.0, 1.6, 8.0, core_alpha)
		if h1 > 0.30:
			_draw_feathered_taper(Vector2(wx + 26.0, root_y + 2.0), Vector2(wx + 8.0 - absf(lean) * 0.8, root_y + spike_h * 0.88), 12.5, 1.6, 8.0, core_alpha * 0.92)
	elif theme_id == "silent_crown":
		# Cathedral rib-bone pointed arch + crimson-black ceremonial valance & spire
		var rib_h := (46.0 + h0 * 50.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 54.0, rib_h * 0.66, 8.5, core_alpha)
		_draw_feathered_taper(Vector2(wx, root_y + 4.0), Vector2(wx + lean * 0.18, root_y + rib_h * 1.08), 12.0, 1.4, 8.0, core_alpha)
	else:
		# moss_cavern: Ancient bell-beam arch + drooping moss-draped aerial roots
		var vine_h := (46.0 + h0 * 54.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, 1.0, 56.0 + h2 * 20.0, vine_h * 0.56, 9.0, core_alpha)
		_draw_feathered_taper(Vector2(wx - 10.0, root_y + 4.0), Vector2(wx - 10.0 + lean, root_y + vine_h), 11.5, 1.4, 8.5, core_alpha)
		if h1 > 0.30:
			_draw_feathered_taper(Vector2(wx + 22.0, root_y + 4.0), Vector2(wx + 22.0 + lean * 0.65, root_y + vine_h * 0.76), 7.5, 1.2, 7.5, core_alpha * 0.94)


func _draw_bottom_theme_motif(wx: float, bot_y: float, scale_k: float, h0: float, h1: float, h2: float, core_alpha: float) -> void:
	var root_y := bot_y - 2.0
	var lean := (h1 - 0.5) * 30.0
	if theme_id == "rain_foundry":
		# Wrought-iron balustrade post + dark flanged canal pipe
		var post_h := (34.0 + h0 * 38.0) * scale_k
		_draw_feathered_arch_hump(wx + 20.0, root_y, -1.0, 42.0, post_h * 0.54, 7.5, core_alpha)
		_draw_feathered_taper(Vector2(wx - 8.0, root_y - 2.0), Vector2(wx - 8.0, root_y - post_h), 7.5, 3.6, 7.0, core_alpha)
	elif theme_id == "salt_archive":
		# Stacked folio silhouettes + weathered broken stele tablet
		var stele_h := (34.0 + h0 * 40.0) * scale_k
		_draw_feathered_arch_hump(wx - 14.0, root_y, -1.0, 40.0 + h2 * 16.0, stele_h * 0.58, 8.0, core_alpha)
		_draw_feathered_taper(Vector2(wx + 16.0, root_y - 2.0), Vector2(wx + 16.0 + lean * 0.25, root_y - stele_h), 13.5, 5.0, 8.0, core_alpha)
	elif theme_id == "string_greenhouse":
		# Broad tropical leaf cluster + curled surface root blades
		var leaf_h := (38.0 + h0 * 44.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, -1.0, 50.0, leaf_h * 0.56, 8.5, core_alpha)
		_draw_feathered_taper(Vector2(wx - 12.0, root_y - 2.0), Vector2(wx - 28.0 + lean, root_y - leaf_h), 12.5, 1.6, 8.0, core_alpha)
		_draw_feathered_taper(Vector2(wx + 10.0, root_y - 2.0), Vector2(wx + 28.0 + lean * 0.5, root_y - leaf_h * 0.84), 10.5, 1.5, 7.5, core_alpha)
	elif theme_id == "obsidian_pilgrim":
		# Angular obsidian scree shards + spiked pilgrim road-stakes
		var stake_h := (36.0 + h0 * 44.0) * scale_k
		_draw_feathered_taper(Vector2(wx, root_y - 2.0), Vector2(wx + lean * 0.45, root_y - stake_h), 16.5, 1.4, 7.5, core_alpha)
		_draw_feathered_arch_hump(wx + 26.0, root_y, -1.0, 36.0, stake_h * 0.52, 7.5, core_alpha)
	elif theme_id == "silent_crown":
		# Carved bone balustrade spire + ossuary rib cluster
		var bone_h := (34.0 + h0 * 40.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, -1.0, 44.0, bone_h * 0.54, 8.0, core_alpha)
		_draw_feathered_taper(Vector2(wx, root_y - 2.0), Vector2(wx + lean * 0.18, root_y - bone_h * 1.06), 9.5, 1.8, 7.5, core_alpha)
	else:
		# moss_cavern: Layered black fern fronds + mossy foreground stone
		var fern_h := (36.0 + h0 * 42.0) * scale_k
		_draw_feathered_arch_hump(wx, root_y, -1.0, 48.0 + h2 * 16.0, fern_h * 0.56, 8.5, core_alpha)
		_draw_feathered_taper(Vector2(wx - 8.0, root_y - 2.0), Vector2(wx - 24.0 + lean, root_y - fern_h), 10.0, 1.4, 7.5, core_alpha)
		_draw_feathered_taper(Vector2(wx + 10.0, root_y - 2.0), Vector2(wx + 26.0 + lean * 0.6, root_y - fern_h * 0.84), 8.5, 1.4, 7.2, core_alpha)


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
	var inner := [p0, p1, p2, p3, p4]
	var outer := [f0, f1, f2, f3, f4]
	for i in range(4):
		_draw_safe_polygon(
			PackedVector2Array([inner[i], inner[i + 1], outer[i + 1], outer[i]]),
			PackedColorArray([c_crest, c_crest, c_zero, c_zero])
		)
	_draw_safe_polygon(
		PackedVector2Array([p0, p1, p2, p3, p4]),
		PackedColorArray([c_base, c_crest, c_crest, c_crest, c_base])
	)


func _cell_hash(cell: int, salt: int) -> float:
	var n: int = (cell * 73856093) ^ (salt * 19349663) ^ theme_id.hash()
	return float(posmod(n, 10000)) / 10000.0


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
