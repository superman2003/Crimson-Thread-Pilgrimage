extends RefCounted
## Only cosmetics: original traversal line and all action/hit logic stay owned by Player.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_hook/player_hook.png")
const MAX_DELTA := 0.032
const DURATION := 0.22
const HOOK_CRIMSON := Color(0.94, 0.28, 0.34, 0.92)
const HOOK_BRASS := Color(0.92, 0.72, 0.34, 0.90)
const HOOK_BONE := Color(0.98, 0.95, 0.86, 0.96)
const HOOK_GLINT := Color(1.0, 0.93, 0.72, 0.92)
const HOOK_SHADOW := Color(0.36, 0.14, 0.18, 0.78)

static func clear(player: Node, active_only: bool = false) -> void:
	if not player.is_inside_tree():
		return
	for node in player.get_tree().get_nodes_in_group(POLICY.SECONDARY_GROUP):
		if node.has_meta("player_hook_art") and node.owner_ref.get_ref() == player and (not active_only or node.kind != "latch"):
			node.visible = false
			node.queue_free()

static func combat(player: Node2D) -> Node2D:
	return _active(player, false)

static func attached(player: Node2D) -> Node2D:
	latch(player, player.grapple_anchor.global_position)
	return _active(player, true)

static func stopped(player: Node2D, recover: bool) -> void:
	clear(player, true)
	if recover and is_instance_valid(player.grapple_anchor) and player.grapple_anchor.global_position.distance_to(player.global_position + Vector2(0, -42)) <= 36:
		latch(player, player.grapple_anchor.global_position)

static func _active(player: Node2D, traversal: bool) -> Node2D:
	clear(player, true)
	var node := HookVisual.new()
	node.name = "PlayerHookActive"
	node.kind = "traversal" if traversal else "combat"
	node.owner_ref = weakref(player)
	node.z_index = 59
	node.set_meta("player_hook_art", true)
	node.prepare(player)
	return node if POLICY.attach_secondary(player, node, &"motion", player) else null

## Keep the combat head and cord on the same confirmed point as the original
## latch burst. Traversal uses the anchor's independent lifecycle.
static func combat_latch(player: Node2D, point: Vector2) -> Node2D:
	if point.is_finite():
		for child in player.get_children():
			if child is HookVisual and child.kind == "combat" and not child.is_queued_for_deletion():
				child.confirmed_contact = point
				child.queue_redraw()
				break
	return latch(player, point)

static func latch(player: Node2D, point: Vector2) -> Node2D:
	if not player.is_inside_tree() or player.hp <= 0 or player.death_timer > 0:
		return null
	var node := HookVisual.new()
	node.name = "PlayerHookLatch"
	node.kind = "latch"
	node.owner_ref = weakref(player)
	node.z_index = 59
	node.set_meta("player_hook_art", true)
	node.prepare(player)
	if not POLICY.attach_secondary(player.get_parent(), node, &"motion", player):
		return null
	node.global_position = point
	return node

class HookVisual extends Node2D:
	var owner_ref: WeakRef
	var kind := "combat"
	var age := 0.0
	var sampled := false
	var confirmed_contact := Vector2.INF
	var frame := 0
	var direction := 1
	var reduced := false
	var opacity := 0.8

	func prepare(player: Node) -> void:
		direction = player.facing
		reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
		frame = 3 if reduced else 0
		opacity = 0.35 if reduced else 0.8

	func _process(delta: float) -> void:
		var player: Node = owner_ref.get_ref()
		if not is_instance_valid(player) or player.is_queued_for_deletion() or player.hp <= 0 or player.death_timer > 0 or player.hurt_timer > 0 or player.ui_input_locked:
			visible = false
			queue_free()
			return
		if kind == "traversal" and (player.grapple_timer <= 0 or not is_instance_valid(player.grapple_anchor)):
			visible = false
			queue_free()
			return
		if kind == "combat" and (player.current_attack != &"hook_throw" or player.attack_timer <= 0):
			visible = false
			queue_free()
			return
		if sampled:
			if is_finite(delta):
				age += minf(maxf(0.0, delta), MAX_DELTA)
		else:
			sampled = true
		if kind != "traversal" and age >= DURATION:
			visible = false
			queue_free()
			return
		reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
		frame = 3 if reduced else (int(age * 24.0) % 6 if kind == "traversal" else mini(5, int(age * 6.0 / DURATION)))
		opacity = (0.35 if reduced else 0.8) * (clampf((DURATION - age) / 0.05, 0.0, 1.0) if kind != "traversal" else 1.0)
		queue_redraw()

	func cel(row: int, index: int, rect: Rect2) -> void:
		draw_texture_rect_region(ATLAS, rect, Rect2(index * 192, row * 192, 192, 192), Color(1.0, 1.0, 1.0, opacity))

	func local_tip(player: Node) -> Vector2:
		if kind == "traversal" and is_instance_valid(player.grapple_anchor):
			return to_local(player.grapple_anchor.global_position)
		if kind == "combat" and confirmed_contact.is_finite():
			return to_local(confirmed_contact)
		return Vector2(150 * direction, -38)

	func _draw_braided_tether(distance: float) -> void:
		if distance < 4.0 or opacity <= 0.005:
			return
		if reduced:
			draw_line(
				Vector2.ZERO,
				Vector2(distance, 0.0),
				Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * 0.58),
				1.5
			)
			return
		var pluck_decay := exp(-age * 11.0)
		var pluck_amp := clampf(distance * 0.032, 1.6, 5.2) * pluck_decay * cos(age * 46.0)
		var braid_amp := clampf(distance * 0.012, 1.0, 2.0)
		var strand_crimson := PackedVector2Array()
		var strand_brass := PackedVector2Array()
		for i in range(9):
			var t := float(i) / 8.0
			var env := sin(t * PI)
			var base_y := env * pluck_amp
			var helix := sin(t * TAU * 2.5 - age * 18.0) * braid_amp * env
			strand_crimson.append(Vector2(distance * t, base_y + helix))
			strand_brass.append(Vector2(distance * t, base_y - helix))
		draw_polyline(strand_crimson, Color(HOOK_CRIMSON.r, HOOK_CRIMSON.g, HOOK_CRIMSON.b, opacity * 0.88), 1.7)
		draw_polyline(strand_brass, Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * 0.84), 1.4)
		draw_line(
			Vector2.ZERO,
			Vector2(distance, 0.0),
			Color(HOOK_BONE.r, HOOK_BONE.g, HOOK_BONE.b, opacity * 0.36),
			1.0
		)
		if distance >= 48.0:
			var knot_col := Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * 0.88)
			for kt in [0.34, 0.68]:
				var kx := distance * float(kt)
				var ky := sin(float(kt) * PI) * pluck_amp
				draw_colored_polygon(
					PackedVector2Array([
						Vector2(kx + 2.6, ky),
						Vector2(kx, ky - 1.8),
						Vector2(kx - 2.6, ky),
						Vector2(kx, ky + 1.8),
					]),
					knot_col
				)

	func _draw_harpoon_tip() -> void:
		if opacity <= 0.005:
			return
		# Brass thread-eye collar right behind the harpoon barb.
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(-15.5, 0.0),
				Vector2(-11.0, -4.6),
				Vector2(-6.5, 0.0),
				Vector2(-11.0, 4.6),
			]),
			Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * (0.65 if reduced else 0.92))
		)
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(-13.0, 0.0),
				Vector2(-11.0, -2.0),
				Vector2(-9.0, 0.0),
				Vector2(-11.0, 2.0),
			]),
			Color(HOOK_SHADOW.r, HOOK_SHADOW.g, HOOK_SHADOW.b, opacity * 0.95)
		)
		# Sharp bone-needle harpoon silhouette at tip.
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(18.0, 0.0),
				Vector2(2.0, -4.8),
				Vector2(5.5, 0.0),
				Vector2(2.0, 4.8),
			]),
			Color(HOOK_BONE.r, HOOK_BONE.g, HOOK_BONE.b, opacity * (0.70 if reduced else 0.95))
		)
		if not reduced:
			var pulse := 0.65 + 0.35 * sin(age * 32.0)
			var glint_col := Color(HOOK_GLINT.r, HOOK_GLINT.g, HOOK_GLINT.b, opacity * 0.90 * pulse)
			draw_line(Vector2(6.5, 0.0), Vector2(18.5, 0.0), glint_col, 1.3)
			draw_line(Vector2(12.5, -5.2), Vector2(12.5, 5.2), glint_col, 1.2)

	func _draw_latch_crown() -> void:
		if opacity <= 0.005:
			return
		var t := clampf(age / DURATION, 0.0, 1.0)
		if reduced:
			draw_arc(Vector2.ZERO, 17.5, 0.0, TAU, 24, Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * 0.56), 1.6)
			draw_arc(Vector2.ZERO, 11.5, 0.0, TAU, 18, Color(HOOK_CRIMSON.r, HOOK_CRIMSON.g, HOOK_CRIMSON.b, opacity * 0.36), 1.1)
			return
		var ease_out := 1.0 - pow(1.0 - t, 2.0)
		draw_arc(
			Vector2.ZERO,
			lerpf(11.0, 28.0, ease_out),
			0.0,
			TAU,
			24,
			Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * (0.86 - t * 0.30)),
			2.0
		)
		draw_arc(
			Vector2.ZERO,
			lerpf(7.0, 18.5, t),
			0.0,
			TAU,
			20,
			Color(HOOK_CRIMSON.r, HOOK_CRIMSON.g, HOOK_CRIMSON.b, opacity * (0.78 - t * 0.28)),
			1.4
		)
		# Crisp 6-point bronze-crimson anchor-bite spark star.
		var star_pts := PackedVector2Array()
		var r_out := lerpf(11.5, 5.5, t)
		var r_in := lerpf(4.4, 2.2, t)
		for idx in range(12):
			var ang := float(idx) * (TAU / 12.0) + 0.26
			var rad := r_out if (idx % 2) == 0 else r_in
			star_pts.append(Vector2(cos(ang) * rad, sin(ang) * rad))
		draw_colored_polygon(
			star_pts,
			Color(HOOK_BONE.r, HOOK_BONE.g, HOOK_BONE.b, opacity * (0.94 - t * 0.35))
		)
		for i in range(6):
			var ang := float(i) * (TAU / 6.0) + 0.26
			var dir := Vector2(cos(ang), sin(ang))
			var primary_ray := (i % 2) == 0
			var r0 := lerpf(6.0, 13.5, t)
			var r1 := lerpf(22.0 if primary_ray else 16.5, 31.0 if primary_ray else 23.0, ease_out)
			var ray_col := Color(HOOK_BRASS.r, HOOK_BRASS.g, HOOK_BRASS.b, opacity * 0.90) if primary_ray else Color(HOOK_CRIMSON.r, HOOK_CRIMSON.g, HOOK_CRIMSON.b, opacity * 0.85)
			draw_line(dir * r0, dir * r1, ray_col, 2.0 if primary_ray else 1.5)

	func _draw() -> void:
		var player: Node = owner_ref.get_ref()
		if not is_instance_valid(player):
			return
		if kind == "latch":
			cel(2, frame, Rect2(-36.0, -36.0, 72.0, 72.0))
			_draw_latch_crown()
			return
		var origin: Vector2 = player.thread_origin_offset()
		var tip := local_tip(player)
		var offset := tip - origin
		var distance := offset.length()
		var angle := offset.angle()
		var count := clampi(int(ceil(distance / 32.0)), 1, 16)
		draw_set_transform(origin, angle)
		for i in count:
			var span := distance / count
			cel(1, 3 if reduced else int(age * 20.0) % 4, Rect2(i * span, -12.0, span, 24.0))
		_draw_braided_tether(distance)
		draw_set_transform(tip, angle)
		cel(0, frame, Rect2(-24.0, -24.0, 48.0, 48.0))
		_draw_harpoon_tip()
		draw_set_transform(Vector2.ZERO)
