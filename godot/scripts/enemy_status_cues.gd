extends Node2D
## Persistent zero-allocation on-body status cues for EnemyActor.
## Draws zero pixels and hides itself whenever no status timer is active or the actor is dying.
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const CUE_Z_INDEX := 74
const INK_OUTLINE := Color(0.08, 0.07, 0.09, 0.85)
const SALT_PALE := Color(0.92, 0.94, 0.96, 0.92)
const SALT_EXTENDED_GOLD := Color(0.96, 0.86, 0.58, 0.94)
const SNARE_CRIMSON := Color(0.86, 0.30, 0.26, 0.90)
const SNARE_GOLD := Color(0.92, 0.74, 0.40, 0.86)
const FOG_MIST := Color(0.84, 0.89, 0.91, 0.72)
const LURE_GOLD := Color(0.95, 0.80, 0.44, 0.88)
const POISE_GOLD := Color(0.98, 0.84, 0.46, 0.90)

var actor_ref: WeakRef
var _clock := 0.0
var _salt_burst_timer := 0.0
var _salt_extend_flash := 0.0
var _last_active := false


func _ready() -> void:
	z_as_relative = false
	z_index = mini(CUE_Z_INDEX, VISUAL_POLICY.SECONDARY_MAX_Z)
	visible = false
	set_process(false)


func setup(actor: Node) -> void:
	actor_ref = weakref(actor)
	reset()


func reset() -> void:
	_clock = 0.0
	_salt_burst_timer = 0.0
	_salt_extend_flash = 0.0
	_last_active = false
	visible = false
	set_process(false)
	queue_redraw()


func wake() -> void:
	_sync_visibility()


func notify_salt_extended() -> void:
	_salt_extend_flash = 0.35
	_sync_visibility()


func notify_salt_consumed() -> void:
	_salt_burst_timer = 0.24
	_sync_visibility()


func _actor() -> Node:
	if actor_ref == null:
		return null
	var node: Variant = actor_ref.get_ref()
	if node == null or not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
		return null
	return node as Node


static func _prop_float(obj: Object, prop: StringName) -> float:
	var val: Variant = obj.get(prop)
	return float(val) if (val is float or val is int) else 0.0


static func _prop_int(obj: Object, prop: StringName) -> int:
	var val: Variant = obj.get(prop)
	return int(val) if (val is int or val is float) else 0


func has_active_cues() -> bool:
	var actor := _actor()
	if actor == null or actor.get("dying") == true:
		return false
	if actor.has_method("world_residency_active") and not actor.world_residency_active():
		return false
	return _prop_float(actor, &"salt_mark_timer") > 0.0 \
		or _prop_float(actor, &"snare_timer") > 0.0 \
		or _prop_float(actor, &"trip_timer") > 0.0 \
		or _prop_float(actor, &"interference_timer") > 0.0 \
		or _prop_float(actor, &"lure_timer") > 0.0 \
		or _prop_float(actor, &"poise_timer") > 0.0 \
		or _salt_burst_timer > 0.0


func _sync_visibility() -> void:
	var active := has_active_cues()
	visible = active
	_last_active = active
	set_process(active)
	if active:
		queue_redraw()


func _process(delta: float) -> void:
	var actor := _actor()
	if actor == null or actor.get("dying") == true or (actor.has_method("world_residency_active") and not actor.world_residency_active()):
		if visible or _last_active:
			visible = false
			_last_active = false
			queue_redraw()
		set_process(false)
		return
	if actor.get("combat_visuals_paused") == true:
		return
	var step := maxf(0.0, delta)
	if _salt_burst_timer > 0.0:
		_salt_burst_timer = maxf(0.0, _salt_burst_timer - step)
	if _salt_extend_flash > 0.0:
		_salt_extend_flash = maxf(0.0, _salt_extend_flash - step)
	var active := has_active_cues()
	if not active:
		if visible or _last_active:
			visible = false
			_last_active = false
			queue_redraw()
		set_process(false)
		return
	visible = true
	_last_active = true
	_clock += step
	queue_redraw()


func _draw() -> void:
	if not has_active_cues():
		return
	var actor := _actor()
	if actor == null:
		return
	var reduced := is_inside_tree() and CONTACT_ART.reduced_for(get_tree())
	var alpha_scale := 0.68 if reduced else 1.0
	var is_boss: bool = actor.get("is_boss") == true
	var box_size: Vector2 = actor.get("hurtbox_size") if actor.get("hurtbox_size") is Vector2 else Vector2.ZERO
	var box_offset: Vector2 = actor.get("hurtbox_offset") if actor.get("hurtbox_offset") is Vector2 else Vector2.ZERO
	if box_size == Vector2.ZERO:
		box_size = Vector2(142.0, 144.0) if is_boss else Vector2(58.0, 56.0)
	if box_offset == Vector2.ZERO:
		box_offset = Vector2(0.0, -40.0) if is_boss else Vector2(0.0, -18.0)
	var half_w := maxf(18.0, box_size.x * 0.48)
	var half_h := maxf(20.0, box_size.y * 0.48)
	var top_anchor := Vector2(box_offset.x, box_offset.y - half_h - 11.0)

	# 1. Salt mark: rotating pale salt diamond above the enemy.
	var salt_timer := _prop_float(actor, &"salt_mark_timer")
	if salt_timer > 0.0:
		var extended: bool = actor.get("salt_mark_extended") == true
		var angle := 0.0 if reduced else _clock * 2.2
		var pulse := 1.0 if reduced else (1.0 + 0.08 * sin(_clock * 6.0))
		var radius := (9.5 if is_boss else 7.5) * pulse
		var pts := PackedVector2Array([
			top_anchor + Vector2(0.0, -radius).rotated(angle),
			top_anchor + Vector2(radius * 0.72, 0.0).rotated(angle),
			top_anchor + Vector2(0.0, radius).rotated(angle),
			top_anchor + Vector2(-radius * 0.72, 0.0).rotated(angle),
		])
		var closed := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		var fill := SALT_EXTENDED_GOLD if extended else SALT_PALE
		fill.a *= alpha_scale * clampf(salt_timer / 0.35, 0.35, 1.0)
		draw_colored_polygon(pts, fill)
		draw_polyline(closed, Color(INK_OUTLINE, INK_OUTLINE.a * alpha_scale), 1.4, true)
		if extended and _salt_extend_flash > 0.0 and not reduced:
			var ring_t := 1.0 - _salt_extend_flash / 0.35
			draw_arc(top_anchor, radius + ring_t * 10.0, 0.0, TAU, 20, Color(SALT_EXTENDED_GOLD, (1.0 - ring_t) * 0.85), 1.6, true)

	# 1b. Salt mark consumption burst (four scattering pale shards).
	if _salt_burst_timer > 0.0:
		var burst_t := 1.0 - _salt_burst_timer / 0.24
		var burst_alpha := (1.0 - burst_t) * 0.9 * alpha_scale
		var spread := 6.0 + burst_t * 16.0
		for i in range(4):
			var dir := Vector2.from_angle(PI * 0.25 + float(i) * PI * 0.5)
			var p := top_anchor + dir * spread
			draw_line(p - dir * 3.0, p + dir * 3.0, Color(SALT_EXTENDED_GOLD, burst_alpha), 2.0, true)

	# 2. Snare / Trip: double-crossed crimson-gold binding knot across lower torso.
	var snare_timer := _prop_float(actor, &"snare_timer")
	var trip_timer := _prop_float(actor, &"trip_timer")
	if snare_timer > 0.0 or trip_timer > 0.0:
		var bind_center := Vector2(box_offset.x, box_offset.y + half_h * 0.38)
		var span_x := minf(half_w * 0.88, 34.0 if is_boss else 24.0)
		var span_y := 9.0 if is_boss else 7.0
		var crimson := Color(SNARE_CRIMSON, SNARE_CRIMSON.a * alpha_scale)
		var gold := Color(SNARE_GOLD, SNARE_GOLD.a * alpha_scale)
		draw_line(bind_center + Vector2(-span_x, -span_y), bind_center + Vector2(span_x, span_y), crimson, 2.4, true)
		draw_line(bind_center + Vector2(-span_x, span_y), bind_center + Vector2(span_x, -span_y), crimson, 2.4, true)
		draw_line(bind_center + Vector2(-span_x * 0.72, -span_y * 0.72), bind_center + Vector2(span_x * 0.72, span_y * 0.72), gold, 1.1, true)
		draw_line(bind_center + Vector2(-span_x * 0.72, span_y * 0.72), bind_center + Vector2(span_x * 0.72, -span_y * 0.72), gold, 1.1, true)
		draw_circle(bind_center, 3.2, gold)
		draw_arc(bind_center, 3.4, 0.0, TAU, 12, Color(INK_OUTLINE, INK_OUTLINE.a * alpha_scale), 1.0, true)

	# 3. Salt Fog Blind / Interference: twin drifting mist rings around the upper head.
	var fog_timer := _prop_float(actor, &"interference_timer")
	if fog_timer > 0.0:
		var head_center := Vector2(box_offset.x, box_offset.y - half_h * 0.42)
		var fog_r := minf(half_w * 0.82, 24.0)
		var drift := 0.0 if reduced else _clock * 2.4
		var mist := Color(FOG_MIST, FOG_MIST.a * alpha_scale * clampf(fog_timer / 0.4, 0.35, 1.0))
		draw_arc(head_center, fog_r, drift, drift + PI * 0.78, 14, mist, 1.8, true)
		draw_arc(head_center, fog_r + 3.5, drift + PI, drift + PI * 1.78, 14, Color(mist, mist.a * 0.75), 1.4, true)

	# 4. Lure Bell: concentric golden soundwave arcs pointing toward lure_position.
	var lure_timer := _prop_float(actor, &"lure_timer")
	if lure_timer > 0.0:
		var lure_pos: Vector2 = actor.get("lure_position") if actor.get("lure_position") is Vector2 else Vector2.ZERO
		var to_lure := signf(lure_pos.x - (actor as Node2D).global_position.x)
		if to_lure == 0.0:
			var actor_dir := _prop_int(actor, &"direction")
			to_lure = float(actor_dir) if actor_dir != 0 else 1.0
		var arc_origin := Vector2(box_offset.x + to_lure * (half_w * 0.35), top_anchor.y - 2.0)
		var base_angle := 0.0 if to_lure > 0.0 else PI
		var wave_phase := 0.0 if reduced else fposmod(_clock * 2.6, 1.0)
		for ring_i in range(2):
			var phase := fposmod(wave_phase + float(ring_i) * 0.5, 1.0)
			var r := 7.0 + phase * 11.0
			var c := Color(LURE_GOLD, LURE_GOLD.a * (1.0 - phase * 0.65) * alpha_scale)
			draw_arc(arc_origin, r, base_angle - 0.65, base_angle + 0.65, 12, c, 1.7, true)

	# 5. Poise (hyper-armor): metallic amber-gold shoulder glint chevrons flanking outer shoulders.
	var poise_timer := _prop_float(actor, &"poise_timer")
	if poise_timer > 0.0:
		var shimmer := 1.0 if reduced else (0.72 + 0.28 * sin(_clock * 11.0))
		var glint := Color(POISE_GOLD, POISE_GOLD.a * shimmer * alpha_scale)
		var edge := Color(INK_OUTLINE, INK_OUTLINE.a * alpha_scale)
		var shoulder_x := half_w + 5.0
		var shoulder_y := box_offset.y - half_h * 0.16
		for side: float in [-1.0, 1.0]:
			var sx: float = box_offset.x + side * shoulder_x
			var chevron := PackedVector2Array([
				Vector2(sx - side * 4.0, shoulder_y - 7.0),
				Vector2(sx + side * 3.5, shoulder_y),
				Vector2(sx - side * 4.0, shoulder_y + 7.0),
			])
			draw_polyline(chevron, edge, 3.6, true)
			draw_polyline(chevron, glint, 1.9, true)
