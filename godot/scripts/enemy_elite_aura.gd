extends Node2D
## Persistent zero-GC Silksong-grade smoldering silk-ember threat aura for Elite enemies.
## Mounted as a sibling child of EnemyActor (never under EnemyActor.sprite, never mutating
## sprite material/modulate/scale, zero colliders, zero particle nodes, outside SECONDARY_GROUP).

const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const NODE_NAME := "EnemyEliteAura"
const WISP_COUNT := 6
const REDUCED_FLASH_MAX_ALPHA := 0.35
const VIEW_CULL_MARGIN := 220.0
const FLYING_RING_HIDE_HEIGHT := 42.0
const OUTER_RING_STEPS := 28
const INNER_RING_STEPS := 24

const INK_OUTLINE := Color(0.06, 0.04, 0.06, 1.0)
const CRIMSON_DEEP := Color(0.56, 0.10, 0.15, 1.0)
const CRIMSON_SILK := Color(0.84, 0.21, 0.23, 1.0)
const BURNISHED_GOLD := Color(0.93, 0.73, 0.35, 1.0)
const EMBER_IVORY := Color(1.0, 0.91, 0.70, 1.0)

var actor_ref: WeakRef = null
var _motion := DECORATIVE_MOTION.new()
var elapsed := 0.0
var fade_alpha := 1.0
var threat_intensity := 1.0
var reduced_flash := false
var is_frozen := false
var offscreen_culled := false
var ground_ring_visible := false
var dorsal_halo_visible := false
var last_max_drawn_alpha := 0.0

var _last_state := ""
var _last_reduced_flash := false
var _last_motion_enabled := true
var _last_fade_bucket := -1
var _last_intensity_bucket := -1
var _last_offscreen_culled := false

var _wisp_phase := PackedFloat32Array()
var _wisp_x_norm := PackedFloat32Array()
var _wisp_speed := PackedFloat32Array()
var _wisp_sway := PackedFloat32Array()
var _wisp_size := PackedFloat32Array()
var _wisp_gold_bias := PackedFloat32Array()

var _ring_outer := PackedVector2Array()
var _ring_inner := PackedVector2Array()
var _crown_pts := PackedVector2Array()
var _crown_inner_pts := PackedVector2Array()
var _diamond_pts := PackedVector2Array()
var _local_bounds: Array[Rect2] = [Rect2(-104.0, -156.0, 208.0, 212.0)]


static func ensure_attached(actor: Node) -> Node2D:
	if not is_instance_valid(actor) or actor.is_queued_for_deletion():
		return null
	if not (actor.get("is_elite") == true) or (actor.get("is_boss") == true):
		return null
	var existing := actor.get_node_or_null(NODE_NAME)
	if existing != null and is_instance_valid(existing) and not existing.is_queued_for_deletion() and existing is Node2D:
		var aura_node := existing as Node2D
		if aura_node.has_method("setup"):
			aura_node.call("setup", actor)
		if actor.get_child_count() > 1 and aura_node.get_index() != 0:
			actor.move_child(aura_node, 0)
		return aura_node
	var aura := new()
	aura.name = NODE_NAME
	aura.setup(actor)
	actor.add_child(aura)
	if actor.get_child_count() > 1:
		actor.move_child(aura, 0)
	return aura


func _init() -> void:
	_wisp_phase.resize(WISP_COUNT)
	_wisp_x_norm.resize(WISP_COUNT)
	_wisp_speed.resize(WISP_COUNT)
	_wisp_sway.resize(WISP_COUNT)
	_wisp_size.resize(WISP_COUNT)
	_wisp_gold_bias.resize(WISP_COUNT)
	_ring_outer.resize(OUTER_RING_STEPS + 1)
	_ring_inner.resize(INNER_RING_STEPS + 1)
	_crown_pts.resize(11)
	_crown_inner_pts.resize(7)
	_diamond_pts.resize(4)


func _ready() -> void:
	z_as_relative = true
	z_index = 0
	set_process(true)
	queue_redraw()


func setup(actor: Node) -> void:
	actor_ref = weakref(actor)
	var raw_id: Variant = actor.get("spawn_id")
	var raw_kind: Variant = actor.get("kind")
	var seed_key := (String(raw_id) if raw_id != null else "elite") + ":" + (String(raw_kind) if raw_kind != null else "enemy")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_key)
	for i in range(WISP_COUNT):
		var slot := (float(i) + 0.5) / float(WISP_COUNT)
		_wisp_phase[i] = fposmod(float(i) / float(WISP_COUNT) + rng.randf_range(0.0, 0.14), 1.0)
		_wisp_x_norm[i] = lerpf(-0.88, 0.88, slot) + rng.randf_range(-0.10, 0.10)
		_wisp_speed[i] = rng.randf_range(0.28, 0.44)
		_wisp_sway[i] = rng.randf_range(4.2, 8.8)
		_wisp_size[i] = rng.randf_range(2.2, 3.3)
		_wisp_gold_bias[i] = 1.0 if (i % 2 == 0) else 0.0
	fade_alpha = 1.0
	threat_intensity = 1.0
	is_frozen = false
	offscreen_culled = false
	_last_fade_bucket = -1
	_last_intensity_bucket = -1
	_last_offscreen_culled = false
	queue_redraw()


func _actor() -> Node2D:
	if actor_ref == null:
		return null
	var obj: Variant = actor_ref.get_ref()
	if obj == null or not is_instance_valid(obj):
		return null
	if not (obj is Node2D):
		return null
	var node := obj as Node2D
	if node.is_queued_for_deletion():
		return null
	return node


func _is_paused_or_locked(actor: Node2D) -> bool:
	if is_inside_tree() and get_tree().paused:
		return true
	if actor.get("combat_visuals_paused") == true:
		return true
	var host := LEVEL_HOST.of(actor)
	if host != null and is_instance_valid(host) and not host.is_queued_for_deletion():
		var overlay_val: Variant = host.get("active_overlay")
		if overlay_val is String and not String(overlay_val).is_empty():
			return true
		if host.get("world_loading") == true or host.get("chapter_transitioning") == true:
			return true
		var host_player: Variant = host.get("player")
		if host_player != null and is_instance_valid(host_player):
			if host_player.get("ui_input_locked") == true:
				return true
			var php: Variant = host_player.get("hp")
			if (php is int or php is float) and float(php) <= 0.0:
				return true
	if is_inside_tree():
		var tree_player := get_tree().get_first_node_in_group("player")
		if tree_player != null and is_instance_valid(tree_player) and not tree_player.is_queued_for_deletion():
			if tree_player.get("ui_input_locked") == true:
				return true
			var tphp: Variant = tree_player.get("hp")
			if (tphp is int or tphp is float) and float(tphp) <= 0.0:
				return true
	return false


func _is_in_viewport() -> bool:
	if not is_inside_tree():
		return false
	var viewport_rect := get_viewport_rect().grow(VIEW_CULL_MARGIN)
	var canvas_xform := get_global_transform_with_canvas()
	if not canvas_xform.is_finite():
		return false
	return viewport_rect.intersects(canvas_xform * _local_bounds[0])


func _dirty_static_state(state_str: String) -> bool:
	var fade_bucket := int(round(fade_alpha * 50.0))
	var intensity_bucket := int(round(threat_intensity * 25.0))
	var motion_on := DECORATIVE_MOTION.enabled
	var dirty := state_str != _last_state \
		or reduced_flash != _last_reduced_flash \
		or motion_on != _last_motion_enabled \
		or fade_bucket != _last_fade_bucket \
		or intensity_bucket != _last_intensity_bucket \
		or offscreen_culled != _last_offscreen_culled
	if dirty:
		_last_state = state_str
		_last_reduced_flash = reduced_flash
		_last_motion_enabled = motion_on
		_last_fade_bucket = fade_bucket
		_last_intensity_bucket = intensity_bucket
		_last_offscreen_culled = offscreen_culled
	return dirty


func _process(delta: float) -> void:
	var actor := _actor()
	if actor == null or not (actor.get("is_elite") == true) or (actor.get("is_boss") == true):
		visible = false
		is_frozen = true
		ground_ring_visible = false
		dorsal_halo_visible = false
		return
	if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
		visible = false
		is_frozen = true
		offscreen_culled = false
		ground_ring_visible = false
		dorsal_halo_visible = false
		last_max_drawn_alpha = 0.0
		_last_fade_bucket = -1
		return
	if _is_paused_or_locked(actor):
		is_frozen = true
		return

	reduced_flash = is_inside_tree() and CONTACT_ART.reduced_for(get_tree())
	var safe_delta := minf(maxf(0.0, delta), 0.1) if is_finite(delta) else 0.0

	var hp_val: Variant = actor.get("hp")
	var hp_dead: bool = (hp_val is int or hp_val is float) and float(hp_val) <= 0.0
	var actor_dying: bool = (actor.get("dying") == true) or hp_dead
	if actor_dying:
		fade_alpha = maxf(0.0, fade_alpha - safe_delta * 3.8)
		if fade_alpha <= 0.01:
			fade_alpha = 0.0
			visible = false
			is_frozen = true
			ground_ring_visible = false
			dorsal_halo_visible = false
			last_max_drawn_alpha = 0.0
			queue_redraw()
			return
	else:
		fade_alpha = minf(1.0, fade_alpha + safe_delta * 5.0) if fade_alpha < 1.0 else 1.0

	var was_culled := offscreen_culled
	var was_hidden := not visible
	var in_view := _is_in_viewport()
	offscreen_culled = not in_view
	if offscreen_culled:
		visible = false
		is_frozen = true
		ground_ring_visible = false
		dorsal_halo_visible = false
		_last_offscreen_culled = true
		if not was_culled or not was_hidden:
			last_max_drawn_alpha = 0.0
			queue_redraw()
		return

	visible = true
	var state_val: Variant = actor.get("state")
	var state_str := String(state_val) if state_val != null else "patrol"
	var target_intensity := 1.0
	if state_str == "active":
		target_intensity = 1.22 if reduced_flash else 1.48
	elif state_str == "windup":
		target_intensity = 1.16 if reduced_flash else 1.36
	if not DECORATIVE_MOTION.enabled:
		threat_intensity = target_intensity
		is_frozen = true
		var static_dirty := _dirty_static_state(state_str)
		if was_culled or was_hidden or static_dirty or actor_dying:
			queue_redraw()
		return

	threat_intensity = move_toward(threat_intensity, target_intensity, safe_delta * 4.5)
	var stepped := _motion.step(actor, safe_delta, _local_bounds)
	elapsed = _motion.elapsed
	is_frozen = not _motion.active(actor, _local_bounds)
	var static_dirty := _dirty_static_state(state_str)
	if stepped or was_culled or was_hidden or actor_dying or static_dirty:
		queue_redraw()


func _is_elevated_flyer(actor: Node2D) -> bool:
	var loco_val: Variant = actor.get("locomotion")
	var locomotion := String(loco_val) if loco_val != null else "ground"
	var hover_val: Variant = actor.get("hover_height")
	var hover_h := float(hover_val) if (hover_val is float or hover_val is int) else 0.0
	return locomotion == "flight" and hover_h > FLYING_RING_HIDE_HEIGHT


func sample_visual_state() -> Dictionary:
	var actor := _actor()
	if offscreen_culled or fade_alpha <= 0.01 or actor == null or not (actor.get("is_elite") == true) or (actor.get("is_boss") == true):
		ground_ring_visible = false
		dorsal_halo_visible = false
		last_max_drawn_alpha = 0.0
		return {"visible": false, "ground_ring": false, "dorsal_halo": false, "max_alpha": 0.0, "reduced_flash": reduced_flash}
	if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
		ground_ring_visible = false
		dorsal_halo_visible = false
		last_max_drawn_alpha = 0.0
		return {"visible": false, "ground_ring": false, "dorsal_halo": false, "max_alpha": 0.0, "reduced_flash": reduced_flash}
	reduced_flash = is_inside_tree() and CONTACT_ART.reduced_for(get_tree())
	var flyer := _is_elevated_flyer(actor)
	ground_ring_visible = not flyer
	dorsal_halo_visible = flyer
	var boost := clampf((threat_intensity - 1.0) / 0.48, 0.0, 1.0)
	var cap := REDUCED_FLASH_MAX_ALPHA if reduced_flash else 0.94
	var peak := clampf((0.66 + 0.24 * boost) * fade_alpha, 0.0, cap)
	last_max_drawn_alpha = peak
	return {"visible": true, "ground_ring": ground_ring_visible, "dorsal_halo": dorsal_halo_visible, "max_alpha": peak, "reduced_flash": reduced_flash}


func _col(base: Color, alpha: float) -> Color:
	var cap := REDUCED_FLASH_MAX_ALPHA if reduced_flash else 0.94
	var a := clampf(alpha * fade_alpha, 0.0, cap)
	if a > last_max_drawn_alpha:
		last_max_drawn_alpha = a
	return Color(base.r, base.g, base.b, a)


func _fill_ellipse(target: PackedVector2Array, steps: int, center: Vector2, rx: float, ry: float) -> void:
	for i in range(steps + 1):
		var a := TAU * float(i) / float(steps)
		target[i] = center + Vector2(cos(a) * rx, sin(a) * ry)


func _draw() -> void:
	last_max_drawn_alpha = 0.0
	ground_ring_visible = false
	dorsal_halo_visible = false
	if offscreen_culled or fade_alpha <= 0.01:
		return
	var actor := _actor()
	if actor == null or not (actor.get("is_elite") == true) or (actor.get("is_boss") == true):
		return
	if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
		return

	reduced_flash = is_inside_tree() and CONTACT_ART.reduced_for(get_tree())
	var box_size_val: Variant = actor.get("hurtbox_size")
	var box_off_val: Variant = actor.get("hurtbox_offset")
	var box_size: Vector2 = box_size_val if (box_size_val is Vector2 and box_size_val != Vector2.ZERO) else Vector2(58.0, 56.0)
	var box_offset: Vector2 = box_off_val if (box_off_val is Vector2 and box_off_val != Vector2.ZERO) else Vector2(0.0, -18.0)
	var half_w := clampf(box_size.x * 0.56, 22.0, 54.0)
	var half_h := clampf(box_size.y * 0.52, 24.0, 68.0)

	var clear_val: Variant = actor.get("ground_clearance")
	var clearance := float(clear_val) if (clear_val is float or clear_val is int) else 40.0
	var is_elevated_flyer := _is_elevated_flyer(actor)

	var motion_live := DECORATIVE_MOTION.enabled and not reduced_flash
	var breath := sin(elapsed * 3.1) if motion_live else 0.0
	var boost := clampf((threat_intensity - 1.0) / 0.48, 0.0, 1.0)

	# 1. Ground pressure crest ring (grounded/low elites) OR faint dorsal halo (high flying elites).
	if not is_elevated_flyer:
		ground_ring_visible = true
		_draw_ground_crest_ring(Vector2(box_offset.x, clearance - 1.0), half_w, breath, boost)
	else:
		dorsal_halo_visible = true
		_draw_dorsal_halo(Vector2(box_offset.x, box_offset.y - half_h * 0.08), half_w, half_h, breath, boost)

	# 2. Six zero-GC rising silk-ember wisps drifting along the elite's silhouette.
	var base_y := (box_offset.y + half_h * 0.65) if is_elevated_flyer else minf(clearance - 3.0, box_offset.y + half_h * 0.92)
	var top_y := box_offset.y - half_h * 1.18 - boost * 9.0
	_draw_silk_wisps(box_offset.x, half_w, base_y, top_y, boost)

	# 3. Pulsing jagged crown-thorn sigil above/behind the upper torso.
	var crown_center := Vector2(box_offset.x, box_offset.y - half_h * 0.72 - 4.0)
	_draw_crown_thorn_sigil(crown_center, half_w, half_h, breath, boost)


func _draw_ground_crest_ring(center: Vector2, half_w: float, breath: float, boost: float) -> void:
	var rx := half_w * (1.18 + 0.045 * breath + 0.14 * boost)
	var ry := clampf(rx * 0.24, 6.5, 13.5)
	_fill_ellipse(_ring_outer, OUTER_RING_STEPS, center, rx, ry)
	_fill_ellipse(_ring_inner, INNER_RING_STEPS, center, rx * 0.74, ry * 0.72)

	# Soft crimson pressure wash beneath footing.
	draw_polyline(_ring_outer, _col(CRIMSON_DEEP, 0.24 + 0.10 * boost), 5.2, true)
	draw_polyline(_ring_outer, _col(INK_OUTLINE, 0.44), 2.5, true)
	draw_polyline(_ring_outer, _col(CRIMSON_SILK, 0.58 + 0.18 * boost), 1.65, true)
	draw_polyline(_ring_inner, _col(BURNISHED_GOLD, 0.44 + 0.22 * boost), 1.15, true)

	# Four cardinal burnished-gold needle-tick crest marks on the ground ring.
	var tick_col := _col(BURNISHED_GOLD, 0.56 + 0.22 * boost)
	var edge_col := _col(INK_OUTLINE, 0.40)
	for i in range(4):
		var a := float(i) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var p_in := center + Vector2(dir.x * rx * 0.80, dir.y * ry * 0.80)
		var p_out := center + Vector2(dir.x * (rx + 4.5), dir.y * (ry + 2.2))
		draw_line(p_in, p_out, edge_col, 2.4, true)
		draw_line(p_in, p_out, tick_col, 1.25, true)


func _draw_dorsal_halo(center: Vector2, half_w: float, half_h: float, breath: float, boost: float) -> void:
	var halo_r := clampf(maxf(half_w, half_h) * (0.92 + 0.04 * breath + 0.10 * boost), 24.0, 56.0)
	var spin := (elapsed * 0.42) if (DECORATIVE_MOTION.enabled and not reduced_flash) else 0.0
	var crimson_arc := _col(CRIMSON_SILK, 0.34 + 0.16 * boost)
	var gold_arc := _col(BURNISHED_GOLD, 0.36 + 0.18 * boost)
	var ink_arc := _col(INK_OUTLINE, 0.32)
	for side in range(2):
		var start_a := spin + float(side) * PI - 0.85
		var end_a := spin + float(side) * PI + 0.85
		draw_arc(center, halo_r, start_a, end_a, 16, ink_arc, 3.0, true)
		draw_arc(center, halo_r, start_a, end_a, 16, crimson_arc, 1.5, true)
		draw_arc(center, halo_r * 0.82, start_a + 0.22, end_a - 0.22, 12, gold_arc, 1.0, true)
	for i in range(4):
		var a := spin + PI * 0.25 + float(i) * PI * 0.5
		var d := Vector2.from_angle(a)
		draw_line(center + d * (halo_r * 0.88), center + d * (halo_r + 6.0), gold_arc, 1.15, true)


func _draw_silk_wisps(center_x: float, half_w: float, base_y: float, top_y: float, boost: float) -> void:
	for i in range(WISP_COUNT):
		var life := fposmod(_wisp_phase[i] + elapsed * _wisp_speed[i], 1.0)
		var env := sin(life * PI)
		if env <= 0.02:
			continue
		var sway_phase := elapsed * 2.3 + float(i) * 1.45 + life * 4.4
		var x_now := center_x + _wisp_x_norm[i] * half_w * 1.04 + sin(sway_phase) * _wisp_sway[i]
		var y_now := lerpf(base_y, top_y, life)
		var tail_life := maxf(0.0, life - 0.14)
		var tail_phase := elapsed * 2.3 + float(i) * 1.45 + tail_life * 4.4
		var x_tail := center_x + _wisp_x_norm[i] * half_w * 1.04 + sin(tail_phase) * _wisp_sway[i]
		var y_tail := lerpf(base_y, top_y, tail_life)
		var mid_pt := Vector2((x_now + x_tail) * 0.5 + cos(sway_phase) * 1.8, (y_now + y_tail) * 0.5)
		var head := Vector2(x_now, y_now)
		var tail := Vector2(x_tail, y_tail)

		var silk_col := _col(CRIMSON_SILK, env * (0.48 + 0.20 * boost))
		var deep_col := _col(CRIMSON_DEEP, env * (0.30 + 0.14 * boost))
		draw_line(tail, mid_pt, deep_col, 1.25, true)
		draw_line(mid_pt, head, silk_col, 1.6, true)

		var sz := _wisp_size[i] * (0.72 + 0.32 * env + 0.18 * boost)
		var tip_base := BURNISHED_GOLD if _wisp_gold_bias[i] > 0.5 else EMBER_IVORY
		var tip_col := _col(tip_base, env * (0.64 + 0.20 * boost))
		_diamond_pts[0] = head + Vector2(0.0, -sz * 1.35)
		_diamond_pts[1] = head + Vector2(sz * 0.62, 0.0)
		_diamond_pts[2] = head + Vector2(0.0, sz * 0.95)
		_diamond_pts[3] = head + Vector2(-sz * 0.62, 0.0)
		draw_colored_polygon(_diamond_pts, tip_col)


func _draw_crown_thorn_sigil(center: Vector2, half_w: float, half_h: float, breath: float, boost: float) -> void:
	var c_scale := 1.0 + 0.045 * breath + 0.18 * boost
	var span := clampf(half_w * 0.72, 16.0, 32.0) * c_scale
	var h := clampf(half_h * 0.34, 10.0, 20.0) * c_scale

	# Outer 5-point gothic needle-thorn crown arc (11 vertices).
	_crown_pts[0] = center + Vector2(-span, h * 0.55)
	_crown_pts[1] = center + Vector2(-span * 0.84, -h * 0.18)
	_crown_pts[2] = center + Vector2(-span * 0.58, h * 0.18)
	_crown_pts[3] = center + Vector2(-span * 0.42, -h * 0.62)
	_crown_pts[4] = center + Vector2(-span * 0.18, -h * 0.08)
	_crown_pts[5] = center + Vector2(0.0, -h * 1.08)
	_crown_pts[6] = center + Vector2(span * 0.18, -h * 0.08)
	_crown_pts[7] = center + Vector2(span * 0.42, -h * 0.62)
	_crown_pts[8] = center + Vector2(span * 0.58, h * 0.18)
	_crown_pts[9] = center + Vector2(span * 0.84, -h * 0.18)
	_crown_pts[10] = center + Vector2(span, h * 0.55)

	# Inner burnished-gold filigree crest trace (7 vertices).
	_crown_inner_pts[0] = center + Vector2(-span * 0.64, h * 0.24)
	_crown_inner_pts[1] = center + Vector2(-span * 0.42, -h * 0.40)
	_crown_inner_pts[2] = center + Vector2(-span * 0.16, h * 0.02)
	_crown_inner_pts[3] = center + Vector2(0.0, -h * 0.84)
	_crown_inner_pts[4] = center + Vector2(span * 0.16, h * 0.02)
	_crown_inner_pts[5] = center + Vector2(span * 0.42, -h * 0.40)
	_crown_inner_pts[6] = center + Vector2(span * 0.64, h * 0.24)

	draw_polyline(_crown_pts, _col(INK_OUTLINE, 0.52 + 0.14 * boost), 3.2, true)
	draw_polyline(_crown_pts, _col(CRIMSON_SILK, 0.58 + 0.24 * boost), 1.8, true)
	draw_polyline(_crown_inner_pts, _col(BURNISHED_GOLD, 0.54 + 0.26 * boost), 1.15, true)

	# Central spire ember-ivory needle spark.
	var spark_pos := center + Vector2(0.0, -h * 0.46)
	var spark_r := (2.6 + 1.2 * boost) * (1.0 + 0.08 * breath)
	_diamond_pts[0] = spark_pos + Vector2(0.0, -spark_r * 1.45)
	_diamond_pts[1] = spark_pos + Vector2(spark_r * 0.72, 0.0)
	_diamond_pts[2] = spark_pos + Vector2(0.0, spark_r * 1.45)
	_diamond_pts[3] = spark_pos + Vector2(-spark_r * 0.72, 0.0)
	draw_colored_polygon(_diamond_pts, _col(EMBER_IVORY, 0.66 + 0.24 * boost))
