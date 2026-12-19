extends Node2D
## Wave B — R7-5: Ch5 Mirror Bride (silent_pilgrim_commander) overhaul controller.
## Leaves a 0.32s-delayed silver-white water-mirror clone afterimage at her origin
## after slashes, dashes, and Phase 2 blinks, forming a cross-pincer with shared
## wound_receipt, combat_visual_policy layering, and instant reset/exit cleanup.

const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")
const PLAYER_DAMAGE := preload("res://scripts/player_damage.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const CONTROLLER_NAME := "BossOverhaulController"
const CLONE_DELAY_SECONDS := 0.32
const CLONE_ACTIVE_SECONDS := 0.14
const CLONE_FADE_SECONDS := 0.16

var actor_ref: WeakRef = null
var _active_clones: Array[Node2D] = []
var _last_spawned_serial := -1
var _last_seen_phase := 1
var _had_activity := false


static func ensure_attached(actor: Node2D) -> Node2D:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return null
	if bool(actor.get("dying")) or not bool(actor.get("is_boss")) or String(actor.get("kind")) != "silent_pilgrim_commander":
		return null
	var existing := actor.get_node_or_null(CONTROLLER_NAME) as Node2D
	if existing != null and not existing.is_queued_for_deletion():
		if existing.has_method("setup"):
			existing.call("setup", actor)
		return existing
	var ctrl: Node2D = load("res://scripts/boss_overhaul_silent_pilgrim_commander.gd").new()
	ctrl.name = CONTROLLER_NAME
	actor.add_child(ctrl)
	ctrl.call("setup", actor)
	return ctrl


static func notify_spawn(actor: Node2D, command: Dictionary, warning: bool) -> void:
	var ctrl := ensure_attached(actor)
	if ctrl != null and ctrl.has_method("on_pattern_spawn"):
		ctrl.call("on_pattern_spawn", command, warning)


func setup(owner_actor: Node2D) -> void:
	if not is_instance_valid(owner_actor):
		return
	actor_ref = weakref(owner_actor)
	_last_seen_phase = int(owner_actor.get("battle_phase")) if owner_actor.get("battle_phase") != null else 1


func _actor() -> Node2D:
	return actor_ref.get_ref() as Node2D if actor_ref != null else null


func _is_live_encounter(actor: Node2D) -> bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return false
	if bool(actor.get("dying")):
		return false
	if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
		return false
	return actor.is_physics_processing() or bool(actor.get_meta("boss_overhaul_live", false))


func on_attack_started(_command: Dictionary) -> void:
	_had_activity = true


func on_phase_changed(new_phase: int) -> void:
	_last_seen_phase = new_phase
	clear_clones()


func on_hit_taken(_amount: int, _hit_direction: int) -> void:
	_had_activity = true


func on_reset() -> void:
	_last_spawned_serial = -1
	_last_seen_phase = 1
	_had_activity = false
	clear_clones()


func active_clone_count() -> int:
	_sync_reset_if_needed()
	_prune_clones()
	return _active_clones.size()


func _sync_reset_if_needed() -> void:
	if not _had_activity:
		return
	var actor := _actor()
	if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion() or bool(actor.get("dying")):
		clear_clones()
		return
	var phase := int(actor.get("battle_phase"))
	if phase < _last_seen_phase:
		on_reset()
		return
	if String(actor.get("state")) == "patrol" and Dictionary(actor.get("active_attack")).is_empty():
		var completed_serial := int(actor.get("attack_completed_serial"))
		var exec_serial := int(actor.get("attack_execution_serial"))
		if (completed_serial == -1 and int(actor.get("completed_attack_count")) == 0 and exec_serial > _last_spawned_serial) \
				or (_last_spawned_serial >= 0 and completed_serial < _last_spawned_serial and float(actor.get("state_timer")) == 0.0):
			on_reset()


func clear_clones() -> void:
	for index in range(_active_clones.size() - 1, -1, -1):
		var clone := _active_clones[index]
		if is_instance_valid(clone) and not clone.is_queued_for_deletion():
			clone.call("cancel")
	_active_clones.clear()


func _prune_clones() -> void:
	for index in range(_active_clones.size() - 1, -1, -1):
		var clone := _active_clones[index]
		if not is_instance_valid(clone) or clone.is_queued_for_deletion():
			_active_clones.remove_at(index)


func on_pattern_spawn(command: Dictionary, warning: bool) -> void:
	if warning:
		return
	_sync_reset_if_needed()
	var actor := _actor()
	if not _is_live_encounter(actor):
		return
	var host := actor.get_parent()
	if host == null or not is_instance_valid(host):
		return
	var move_id := String(command.get("id", ""))
	if move_id not in ["boss_bride_crescent", "boss_bride_dash", "boss_bride_mirror"]:
		return
	var phase := int(actor.get("battle_phase"))
	# Phase 1 spawns origin afterimage on melee crescent; Phase 2 expands to dash & blink cross-pincers.
	if move_id == "boss_bride_mirror" and phase < 2:
		return
	var serial := int(actor.get("attack_execution_serial"))
	if serial == _last_spawned_serial:
		return
	_last_spawned_serial = serial
	_had_activity = true

	var origin: Vector2 = actor.get("attack_start_position") if move_id in ["boss_bride_dash", "boss_bride_mirror"] else actor.global_position
	var arena_min := float(actor.get("arena_min_x"))
	var arena_max := float(actor.get("arena_max_x"))
	if is_finite(arena_min) and is_finite(arena_max) and arena_min < arena_max:
		origin.x = clampf(origin.x, arena_min + 32.0, arena_max - 32.0)
	origin.y = _resolve_floor_actor_y(actor, origin.x, origin.y)

	var slash_dir := int(actor.get("attack_direction"))
	if slash_dir == 0:
		slash_dir = int(actor.get("direction"))
	if slash_dir == 0:
		slash_dir = 1
	var pincer := phase >= 2 and move_id in ["boss_bride_dash", "boss_bride_mirror"]
	if pincer:
		# Phase 2 cross-pincer: origin mirror clone slashes inward toward the Bride's opposite flank / target.
		var target_node := actor.get_tree().get_first_node_in_group("player") as Node2D
		if move_id == "boss_bride_mirror":
			var dest: Vector2 = actor.get("boss_blink_destination")
			if absf(dest.x - origin.x) > 8.0:
				slash_dir = 1 if dest.x > origin.x else -1
		elif target_node != null and absf(target_node.global_position.x - origin.x) > 12.0:
			slash_dir = 1 if target_node.global_position.x > origin.x else -1

	var shared_receipt: Array[bool] = [false]
	if move_id == "boss_bride_mirror" and not actor.boss_blink_wound_receipt.is_empty():
		shared_receipt = actor.boss_blink_wound_receipt
	var clone_delay := CLONE_DELAY_SECONDS
	if String(command.get("type", "")) == "vault":
		# Vault contact activates after progress > 0.60; fire the origin echo 0.32s after mid-skim pass.
		clone_delay = float(command.get("active", 0.66)) * 0.52 + CLONE_DELAY_SECONDS
	var clone := MirrorCloneAfterimage.new()
	clone.name = "MirrorBrideAfterimage"
	clone.owner_actor_ref = weakref(actor)
	clone.parent_serial = serial
	clone.slash_direction = slash_dir
	clone.cross_pincer = pincer
	clone.blockable = bool(command.get("blockable", true))
	clone.shared_wound_receipt = shared_receipt
	clone.arm_delay = clone_delay
	clone.active_duration = CLONE_ACTIVE_SECONDS
	clone.fade_duration = CLONE_FADE_SECONDS
	clone.hit_width = 196.0 if pincer else 184.0
	clone.hit_height = 96.0
	clone.hit_offset_x = 48.0
	clone.damage = 1
	clone.position = origin
	_capture_bride_pose_snapshot(actor, clone)
	VISUAL_POLICY.place_danger(clone, true)
	host.add_child(clone)
	_prune_clones()
	_active_clones.append(clone)
	_spawn_mirror_shimmer_accent(host, actor, origin, slash_dir)


func _resolve_floor_actor_y(actor: Node2D, world_x: float, fallback_y: float) -> float:
	var level := LEVEL_HOST.of(actor)
	var terrain: Node = level.get("chapter_terrain") if level != null else null
	var clearance := float(actor.get("ground_clearance")) if actor.get("ground_clearance") != null else 40.0
	if terrain != null and terrain.has_method("floor_height"):
		var floor_y: float = float(terrain.call("floor_height", world_x, fallback_y + clearance, 210.0))
		if is_finite(floor_y):
			return floor_y - clearance
	return fallback_y


func _capture_bride_pose_snapshot(actor: Node2D, clone: Node2D) -> void:
	var anim: AnimatedSprite2D = actor.get("animated_sprite") as AnimatedSprite2D
	var sprite_root: Node2D = actor.get("sprite") as Node2D
	if anim == null or anim.sprite_frames == null or sprite_root == null:
		return
	var clip := String(anim.animation)
	if not anim.sprite_frames.has_animation(clip) or anim.sprite_frames.get_frame_count(clip) <= 0:
		clip = "idle" if anim.sprite_frames.has_animation("idle") else ""
	if clip.is_empty():
		return
	var frame_idx := clampi(anim.frame, 0, anim.sprite_frames.get_frame_count(clip) - 1)
	clone.set("snapshot_texture", anim.sprite_frames.get_frame_texture(clip, frame_idx))
	var base_scale: Vector2 = actor.get("sprite_base_scale") if actor.get("sprite_base_scale") is Vector2 else sprite_root.scale
	var base_pos: Vector2 = actor.get("sprite_base_position") if actor.get("sprite_base_position") is Vector2 else sprite_root.position
	var fit_scale := float(actor.get("frame_fit_scale")) if actor.get("frame_fit_scale") != null else 1.0
	clone.set("snapshot_scale", base_scale * fit_scale)
	clone.set("snapshot_offset", base_pos)


func _spawn_mirror_shimmer_accent(host: Node, actor: Node2D, origin: Vector2, dir: int) -> void:
	var ring := Line2D.new()
	ring.name = "MirrorCloneRipple"
	ring.closed = true
	ring.antialiased = false
	ring.width = 2.0
	ring.default_color = Color(0.86, 0.94, 1.0, 0.74)
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		var facet := 1.0 if i % 2 == 0 else 0.90
		pts.append(Vector2(cos(a) * 36.0 * facet, sin(a) * 9.0 * facet))
	ring.points = pts
	ring.position = origin + Vector2(float(dir) * 8.0, 34.0)
	if not VISUAL_POLICY.attach_secondary(host, ring, &"motion", actor):
		return
	var tween: Tween = actor.call("_combat_tween") if actor.has_method("_combat_tween") else ring.create_tween()
	tween.tween_property(ring, "scale", Vector2(1.45, 1.35), CLONE_DELAY_SECONDS + 0.12)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, CLONE_DELAY_SECONDS + 0.12)
	tween.tween_callback(ring.queue_free)


func _physics_process(_delta: float) -> void:
	var actor := _actor()
	if actor == null or not is_instance_valid(actor) or actor.is_queued_for_deletion():
		clear_clones()
		return
	if bool(actor.get("dying")) or (actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active"))):
		clear_clones()
		return
	var phase := int(actor.get("battle_phase"))
	if phase < _last_seen_phase:
		on_reset()
		return
	_last_seen_phase = phase
	if float(actor.get("phase_pause")) > 0.0 or float(actor.get("trip_timer")) > 0.0:
		clear_clones()
		return
	if _had_activity and String(actor.get("state")) == "patrol" and Dictionary(actor.get("active_attack")).is_empty() and int(actor.get("hp")) == int(actor.get("max_hp")) and int(actor.get("completed_attack_count")) == 0 and float(actor.get("state_timer")) == 0.0:
		# Detects _reset_boss / respawn resets even when reset_for_respawn was bypassed by a fixture.
		on_reset()
		return
	_prune_clones()


func _exit_tree() -> void:
	clear_clones()


class MirrorCloneAfterimage extends Node2D:
	var effect_kind := "afterimage"
	var owner_actor_ref: WeakRef = null
	var parent_serial := -1
	var slash_direction := 1
	var cross_pincer := false
	var blockable := true
	var shared_wound_receipt: Array[bool] = [false]
	var arm_delay := 0.32
	var active_duration := 0.14
	var fade_duration := 0.16
	var hit_width := 184.0
	var hit_height := 96.0
	var hit_offset_x := 48.0
	var damage := 1
	var age := 0.0
	var hit_applied := false
	var cancelled := false
	var placed_active_layer := false
	var snapshot_texture: Texture2D = null
	var snapshot_scale := Vector2(0.68, 0.68)
	var snapshot_offset := Vector2(0.0, -49.0)
	var reduced_flash := false

	func _is_reduced_flash() -> bool:
		return reduced_flash or (CONTACT_ART.reduced_for(get_tree()) if is_inside_tree() else false)

	func _ready() -> void:
		add_to_group("hostile_attack")
		VISUAL_POLICY.place_danger(self, true)

	func cancel() -> void:
		if cancelled:
			return
		cancelled = true
		visible = false
		if not is_queued_for_deletion():
			queue_free()

	func _sync_parent_receipt(owner_actor: Node2D) -> void:
		if shared_wound_receipt.is_empty() or shared_wound_receipt[0]:
			return
		if not is_instance_valid(owner_actor):
			return
		if int(owner_actor.get("attack_execution_serial")) == parent_serial:
			if bool(owner_actor.get("attack_has_hit")) or int(owner_actor.get("paid_body_or_strike_serial")) == parent_serial:
				shared_wound_receipt[0] = true
				return
			if int(owner_actor.get_meta(BLADE_CLASH.LAST_CLASH_TOKEN_META, -999)) == parent_serial * 10:
				shared_wound_receipt[0] = true

	func _slash_rect() -> Rect2:
		var center := global_position + Vector2(float(slash_direction) * hit_offset_x, -28.0)
		var size := Vector2(hit_width, hit_height)
		return Rect2(center - size * 0.5, size)

	func _physics_process(delta: float) -> void:
		if cancelled or is_queued_for_deletion():
			return
		var owner_actor := owner_actor_ref.get_ref() as Node2D if owner_actor_ref != null else null
		if owner_actor == null or not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree() or owner_actor.is_queued_for_deletion() or bool(owner_actor.get("dying")):
			cancel()
			return
		if owner_actor.has_method("world_residency_active") and not bool(owner_actor.call("world_residency_active")):
			cancel()
			return
		var target := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if target != null and target.is_queued_for_deletion():
			target = null
		if target != null and (target.get("ui_input_locked") == true):
			return
		if not is_finite(delta) or delta <= 0.0:
			return

		_sync_parent_receipt(owner_actor)
		age += delta
		var total_life := arm_delay + active_duration + fade_duration
		if age >= total_life:
			cancel()
			return

		if age >= arm_delay and not placed_active_layer:
			placed_active_layer = true
			VISUAL_POLICY.place_danger(self, false)

		if age >= arm_delay and age < arm_delay + active_duration and not hit_applied:
			_try_slash_contact(owner_actor, target)

		queue_redraw()

	func _try_slash_contact(owner_actor: Node2D, target: CharacterBody2D) -> void:
		if target == null or not is_instance_valid(target):
			return
		if not shared_wound_receipt.is_empty() and shared_wound_receipt[0]:
			hit_applied = true
			return
		var player_rect := Rect2(target.global_position - Vector2(24.0, 84.0), Vector2(48.0, 88.0))
		var attack_rect := _slash_rect()
		if not attack_rect.intersects(player_rect):
			return
		if owner_actor.has_method("_has_line_of_sight") and not bool(owner_actor.call("_has_line_of_sight", target)):
			return
		hit_applied = true
		if not shared_wound_receipt.is_empty():
			shared_wound_receipt[0] = true
		var guard_before := float(target.get("guard_timer")) if target.get("guard_timer") != null else 0.0
		var guard_grace: bool = target.has_method("has_guard_contact_grace") and bool(target.call("has_guard_contact_grace"))
		target.set_meta(PLAYER_DAMAGE.GUARD_SOURCE_META, global_position)
		target.set_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META, slash_direction)
		target.set_meta(PLAYER_DAMAGE.INCOMING_ATTACKER_META, owner_actor)
		var receipt := DAMAGE_CONTACT.receive(target, damage, global_position, blockable)
		if is_instance_valid(target) and not target.is_queued_for_deletion():
			if target.has_meta(PLAYER_DAMAGE.GUARD_SOURCE_META):
				target.remove_meta(PLAYER_DAMAGE.GUARD_SOURCE_META)
			if target.has_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META):
				target.remove_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META)
			if target.has_meta(PLAYER_DAMAGE.INCOMING_ATTACKER_META):
				target.remove_meta(PLAYER_DAMAGE.INCOMING_ATTACKER_META)
		var accepted := receipt == DAMAGE_CONTACT.Receipt.WOUND
		var guard_after := float(target.get("guard_timer")) if is_instance_valid(target) and not target.is_queued_for_deletion() and target.get("guard_timer") != null else 0.0
		var blocked := guard_before > 0.0 and guard_after <= 0.0
		if receipt == DAMAGE_CONTACT.Receipt.REJECTED and not blocked and not guard_grace:
			hit_applied = false
			if not shared_wound_receipt.is_empty():
				shared_wound_receipt[0] = false
			return
		if accepted and is_instance_valid(owner_actor) and int(owner_actor.get("attack_execution_serial")) == parent_serial:
			owner_actor.set("attack_has_hit", true)

	func _draw_compass_star(center: Vector2, long_r: float, short_r: float, core_col: Color, rim_col: Color) -> void:
		if long_r <= 0.5 or short_r <= 0.2:
			return
		var diamond_h := PackedVector2Array([
			center + Vector2(-long_r, 0.0),
			center + Vector2(0.0, -short_r),
			center + Vector2(long_r, 0.0),
			center + Vector2(0.0, short_r),
		])
		var diamond_v := PackedVector2Array([
			center + Vector2(0.0, -long_r * 1.15),
			center + Vector2(short_r, 0.0),
			center + Vector2(0.0, long_r * 1.15),
			center + Vector2(-short_r, 0.0),
		])
		draw_colored_polygon(diamond_h, core_col)
		draw_colored_polygon(diamond_v, core_col)
		var diag := long_r * 0.42
		draw_line(center - Vector2(diag, diag), center + Vector2(diag, diag), rim_col, 1.3)
		draw_line(center + Vector2(-diag, diag), center + Vector2(diag, -diag), rim_col, 1.3)

	func _draw_mirror_pool_and_shards(dir: float, fade: float, reduced: bool, ice_edge: Color) -> void:
		var obsidian := Color(0.09, 0.11, 0.16, 0.88 * fade)
		var pool_base := Color(0.56, 0.76, 0.94, 0.34 * fade * (0.76 if reduced else 1.0))
		var pool_core := Color(0.84, 0.93, 1.0, 0.42 * fade * (0.76 if reduced else 1.0))
		var ripple_t := clampf(age / maxf(0.01, arm_delay + active_duration), 0.0, 1.0)
		# Faceted quicksilver mirror-pool & concentric ripples at feet
		var pool_pts := PackedVector2Array()
		for i in 12:
			var a := TAU * float(i) / 12.0
			var facet := 1.0 if i % 2 == 0 else 0.92
			pool_pts.append(Vector2(cos(a) * 44.0 * facet, 35.0 + sin(a) * 9.0 * facet))
		draw_colored_polygon(pool_pts, pool_base)
		var pool_loop := pool_pts.duplicate()
		pool_loop.append(pool_pts[0])
		draw_polyline(pool_loop, Color(ice_edge, ice_edge.a * 0.62), 1.5)
		for ring_idx in 2:
			var scale_r := lerpf(0.54 + 0.24 * float(ring_idx), 1.02 + 0.18 * float(ring_idx), ripple_t)
			var r_pts := PackedVector2Array()
			for i in 13:
				var a := TAU * float(i) / 12.0
				r_pts.append(Vector2(cos(a) * 38.0 * scale_r, 35.0 + sin(a) * 7.8 * scale_r))
			draw_polyline(r_pts, Color(pool_core, pool_core.a * (0.85 - 0.30 * float(ring_idx))), 1.3)
		draw_line(Vector2(-24.0, 35.0), Vector2(24.0, 35.0), Color(ice_edge, ice_edge.a * 0.50), 1.2)
		# Gothic obsidian-and-silver mirror frame shards framing the reflection
		for side: float in [-1.0, 1.0]:
			var lift := -6.0 * ripple_t if side == dir else -3.0 * ripple_t
			var shard := PackedVector2Array([
				Vector2(side * 28.0, 26.0 + lift),
				Vector2(side * 40.0, -18.0 + lift),
				Vector2(side * 30.0, -76.0 + lift),
				Vector2(side * 23.0, -56.0 + lift),
				Vector2(side * 31.0, -12.0 + lift),
			])
			draw_colored_polygon(shard, obsidian)
			draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[4], shard[0]]), Color(ice_edge, ice_edge.a * 0.78), 1.5)
			var sliver := PackedVector2Array([
				Vector2(side * 19.0, -68.0 + lift),
				Vector2(side * 26.0, -96.0 + lift),
				Vector2(side * 15.0, -84.0 + lift),
			])
			draw_colored_polygon(sliver, obsidian)
			draw_line(sliver[0], sliver[1], ice_edge, 1.4)

	func _draw() -> void:
		if cancelled:
			return
		var reduced := _is_reduced_flash()
		var dir := float(slash_direction)
		var total_life := arm_delay + active_duration + fade_duration
		var fade := 1.0
		if age > arm_delay + active_duration:
			fade = clampf((total_life - age) / maxf(0.01, fade_duration), 0.0, 1.0)

		var mirror_silver := Color(0.84, 0.93, 1.0, (0.48 if age < arm_delay else 0.72) * fade * (0.78 if reduced else 1.0))
		var ice_edge := Color(0.95, 0.98, 1.0, (0.78 if age < arm_delay else 0.95) * fade * (0.78 if reduced else 1.0))
		_draw_mirror_pool_and_shards(dir, fade, reduced, ice_edge)

		# Silver-white translucent bride silhouette
		if snapshot_texture != null:
			var tex_size := snapshot_texture.get_size()
			var draw_scale := Vector2(absf(snapshot_scale.x) * dir, absf(snapshot_scale.y))
			draw_set_transform(snapshot_offset, 0.0, draw_scale)
			draw_texture_rect(snapshot_texture, Rect2(-tex_size * 0.5, tex_size), false, mirror_silver)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var veil := PackedVector2Array([
				Vector2(-18.0 * dir, 34.0),
				Vector2(-10.0 * dir, -68.0),
				Vector2(2.0 * dir, -96.0),
				Vector2(16.0 * dir, -62.0),
				Vector2(22.0 * dir, 34.0),
			])
			draw_colored_polygon(veil, mirror_silver)
			draw_polyline(PackedVector2Array([veil[0], veil[1], veil[2], veil[3], veil[4]]), Color(ice_edge, ice_edge.a * 0.65), 1.4)

		_draw_lance_crescent(dir, fade, reduced, ice_edge)

	func _draw_lance_crescent(dir: float, fade: float, reduced: bool, ice_edge: Color) -> void:
		var reach := hit_offset_x + hit_width * 0.42
		var obsidian_rail := Color(0.10, 0.13, 0.20, 0.85 * fade)
		var pincer_crimson := Color(0.86, 0.30, 0.36, 0.80 * fade * (0.72 if reduced else 1.0))
		if age < arm_delay:
			var progress := clampf(age / maxf(0.01, arm_delay), 0.0, 1.0)
			var warn_alpha := (0.48 + 0.38 * progress) * (0.74 if reduced else 1.0)
			var outer_pts := PackedVector2Array()
			var inner_pts := PackedVector2Array()
			for i in 15:
				var u := float(i) / 14.0
				var a := lerpf(-1.08, 1.08, u)
				var taper := sin(u * PI)
				var r_out := reach * lerpf(0.76, 1.0, progress)
				var r_in := r_out - (5.0 + 7.0 * taper)
				outer_pts.append(Vector2(dir * (16.0 + cos(a) * r_out), -28.0 + sin(a) * hit_height * 0.48))
				inner_pts.append(Vector2(dir * (16.0 + cos(a) * r_in), -28.0 + sin(a) * hit_height * 0.45))
			var band := PackedVector2Array()
			for p: Vector2 in outer_pts:
				band.append(p)
			for i in range(inner_pts.size() - 1, -1, -1):
				band.append(inner_pts[i])
			draw_colored_polygon(band, Color(0.72, 0.88, 1.0, warn_alpha * 0.32))
			draw_polyline(outer_pts, Color(0.90, 0.96, 1.0, warn_alpha), 2.0)
			draw_polyline(inner_pts, pincer_crimson if cross_pincer else obsidian_rail, 1.4)
			var tip := Vector2(dir * (24.0 + 18.0 * progress), -44.0)
			var glint_r := lerpf(15.0, 7.5, progress)
			_draw_compass_star(tip, glint_r, glint_r * 0.24, ice_edge, Color(0.76, 0.90, 1.0, warn_alpha))
		else:
			var outer_pts := PackedVector2Array()
			var inner_pts := PackedVector2Array()
			var core_pts := PackedVector2Array()
			for i in 17:
				var u := float(i) / 16.0
				var a := lerpf(-1.18, 1.18, u)
				var taper := pow(sin(u * PI), 0.78)
				var r_out := reach
				var r_in := maxf(10.0, reach - (3.0 + 16.0 * taper))
				var r_mid := lerpf(r_in, r_out, 0.72)
				outer_pts.append(Vector2(dir * (18.0 + cos(a) * r_out), -28.0 + sin(a) * hit_height * 0.52))
				inner_pts.append(Vector2(dir * (18.0 + cos(a) * r_in), -28.0 + sin(a) * hit_height * 0.44))
				core_pts.append(Vector2(dir * (18.0 + cos(a) * r_mid), -28.0 + sin(a) * hit_height * 0.49))
			var crescent := PackedVector2Array()
			for p: Vector2 in outer_pts:
				crescent.append(p)
			for i in range(inner_pts.size() - 1, -1, -1):
				crescent.append(inner_pts[i])
			var fill_col := Color(0.86, 0.94, 1.0, 0.78 * fade) if cross_pincer else Color(0.70, 0.87, 1.0, 0.74 * fade)
			if reduced:
				fill_col.a *= 0.78
			draw_colored_polygon(crescent, fill_col)
			draw_polyline(inner_pts, pincer_crimson if cross_pincer else obsidian_rail, 1.8)
			draw_polyline(core_pts, Color(0.96, 0.99, 1.0, 0.92 * fade * (0.78 if reduced else 1.0)), 2.2)
			draw_polyline(outer_pts, ice_edge, 2.4)
			var apex := Vector2(dir * (18.0 + reach), -28.0)
			_draw_compass_star(apex, 13.0 * fade, 3.0 * fade, ice_edge, pincer_crimson if cross_pincer else Color(0.74, 0.90, 1.0, 0.85 * fade))
