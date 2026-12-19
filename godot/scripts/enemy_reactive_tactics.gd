extends RefCounted
## R7-2 reactive tactics for ordinary/elite enemies:
## 1) <78px parabolic evade_hop -> riposte for nimble ground hunters/ranged/spearmen
## 2) Ground anti-air upward reach & priority against airborne/pogoing players (dy < -58px)
## 3) Dual-slot squad coordination (ground melee slot 1..2 + independent aerial/ranged slot 1)
## 4) Ch6 echo_* 0.45s delayed pale afterimage burst with readable ground/air warning rings

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const SWEEP := preload("res://scripts/enemy_motion_sweep.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const DAMAGE_CONTACT := preload("res://scripts/damage_contact.gd")

const EVADE_TRIGGER_RANGE := 78.0
const EVADE_HOP_DURATION := 0.22
const EVADE_BACKSTEP_COOLDOWN := 3.2
const EVADE_MIN_CLEAR_RUNWAY := 24.0
const EVADE_HOP_ARC_HEIGHT := 20.0
const RIPOSTE_WINDOW := 0.90

const ANTI_AIR_DY_THRESHOLD := -58.0
const ANTI_AIR_VERTICAL_TOLERANCE := 250.0

const GROUND_MELEE_SLOT_CAP := 2
const AERIAL_RANGED_SLOT_CAP := 1

const ECHO_PULSE_DELAY := 0.45
const ECHO_PULSE_ACTIVE := 0.28
const ECHO_PULSE_RADIUS := 40.0

const META_HOP := &"reactive_evade_hop"
const META_RIPOSTE_UNTIL := &"reactive_riposte_until"
const META_ECHO_SERIAL := &"reactive_echo_serial"
const META_ECHO_PULSES := &"reactive_echo_pulses"

const RANGED_ZONING_TYPES := ["projectile", "fan", "mortar", "beam", "pool", "rootline", "nova"]
const RIPOSTE_PREFERRED_TYPES := ["projectile", "fan", "mortar", "beam", "lunge", "vault", "combo", "melee"]
const UPWARD_ANTI_AIR_IDS := ["wax_high", "obsidian_raise", "larva_snap", "root_staff", "book_bite", "bailiff_cleave", "vine_bite", "imp_flurry", "minor_lances"]


static func _str_prop(obj: Object, prop: StringName) -> String:
	if obj == null or not is_instance_valid(obj):
		return ""
	var raw: Variant = obj.get(prop)
	return raw if raw is String else (String(raw) if raw is StringName else "")


static func should_apply_species_base_hp(actor: Node, data: Dictionary) -> bool:
	if actor == null or bool(actor.get("is_boss")):
		return false
	if not (actor.ai_profile is Dictionary) or not actor.ai_profile.has("base_hp"):
		return false
	if not data.has("hp"):
		return true
	# Chapter spawns in demo_ch03..06 carry legacy `"hp": 2` alongside `"position"`.
	# Lightweight unit-test probes pass explicit `"hp"` without `"position"` and keep it.
	var raw_hp := int(data.get("hp", 2))
	if raw_hp == 2 and data.has("position"):
		return true
	var spawn_id := String(data.get("id", "")).to_lower()
	return raw_hp == 2 and spawn_id.begins_with("ch0")


static func is_hopping(actor: Node) -> bool:
	return actor != null and is_instance_valid(actor) and actor.has_meta(META_HOP)


static func is_riposte_ready(actor: Node) -> bool:
	if actor == null or not is_instance_valid(actor) or not actor.has_meta(META_RIPOSTE_UNTIL):
		return false
	return float(actor.get("ai_clock")) <= float(actor.get_meta(META_RIPOSTE_UNTIL))


static func consume_riposte(actor: Node) -> void:
	if actor != null and is_instance_valid(actor) and actor.has_meta(META_RIPOSTE_UNTIL):
		actor.remove_meta(META_RIPOSTE_UNTIL)


static func abort_hop(actor: Node) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.has_meta(META_HOP):
		return
	var hop: Variant = actor.get_meta(META_HOP)
	actor.remove_meta(META_HOP)
	if hop is Dictionary and actor is Area2D:
		var base_y := float(hop.get("base_y", (actor as Node2D).global_position.y))
		var target_pos := Vector2((actor as Node2D).global_position.x, base_y)
		if actor.is_inside_tree():
			(actor as Node2D).global_position = SWEEP.constrain(actor as Area2D, (actor as Node2D).global_position, target_pos, false, true)
		else:
			(actor as Node2D).global_position = target_pos
		var gb: Variant = actor.get("ground_body")
		if gb != null and is_instance_valid(gb):
			gb.global_position = (actor as Node2D).global_position + gb.feet_offset
			gb.velocity = Vector2.ZERO


static func clear_state(actor: Node) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.has_meta(META_HOP):
		actor.remove_meta(META_HOP)
	if actor.has_meta(META_RIPOSTE_UNTIL):
		actor.remove_meta(META_RIPOSTE_UNTIL)
	if actor.has_meta(META_ECHO_SERIAL):
		actor.remove_meta(META_ECHO_SERIAL)
	cancel_echo_pulses(actor, false)


static func _has_wounded_support_ally(actor: Node) -> bool:
	if not actor.is_inside_tree() or _str_prop(actor, &"tactical_role") != "support" or float(actor.get("support_cooldown")) > 0.0:
		return false
	for node in actor.get_tree().get_nodes_in_group("enemy"):
		if node is Area2D and actor.has_method("_support_ally_valid") and actor._support_ally_valid(node):
			return true
	return false


static func is_evade_eligible(actor: Node) -> bool:
	if actor == null or not is_instance_valid(actor) or bool(actor.get("is_boss")) or bool(actor.get("dying")):
		return false
	if _str_prop(actor, &"locomotion") != "ground" or _str_prop(actor, &"state") != "patrol":
		return false
	if _str_prop(actor, &"weight_class") in ["heavy", "colossus"]:
		return false
	if _str_prop(actor, &"tactical_role") in ["guard", "support"]:
		return false
	if float(actor.get("contact_timer")) > 0.0 or float(actor.get("reveal_hold")) > 0.0 or float(actor.get("trip_timer")) > 0.0 or float(actor.get("lure_timer")) > 0.0 or float(actor.get("snare_timer")) > 0.0:
		return false
	if _has_wounded_support_ally(actor):
		return false
	if bool(actor.ai_profile.get("reactive_backstep", false)):
		return true
	for command in actor.ai_commands:
		if command is Dictionary and float(command.get("min_range", 0.0)) > 0.0:
			return true
	return false


static func _floor_safe_at(actor: Node, x: float, ref_base_y: float) -> Dictionary:
	if not actor.is_inside_tree():
		return {"ok": true, "base_y": ref_base_y}
	var host := LEVEL_HOST.of(actor)
	var terrain: Node = host.get("chapter_terrain") if host != null else null
	if terrain == null or not terrain.has_method("floor_height"):
		return {"ok": true, "base_y": ref_base_y}
	var clearance := float(actor.get("ground_clearance"))
	var sampled: float = terrain.floor_height(x, ref_base_y + clearance, 36.0)
	if not is_finite(sampled):
		return {"ok": false, "base_y": ref_base_y}
	var next_base_y := sampled - clearance
	if absf(next_base_y - ref_base_y) > 28.0:
		return {"ok": false, "base_y": ref_base_y}
	return {"ok": true, "base_y": next_base_y}


static func _desired_riposte_spacing(actor: Node) -> float:
	var best_min := 0.0
	var best_max := 220.0
	for command in actor.ai_commands:
		if not (command is Dictionary):
			continue
		var min_r := float(command.get("min_range", 0.0))
		var max_r := float(command.get("range", 160.0))
		if min_r > best_min:
			best_min = min_r
			best_max = max_r
	if best_min <= 0.0:
		best_min = 96.0
	return clampf(best_min + 28.0, 120.0, maxf(124.0, best_max - 20.0))


static func tick_reactive_hop(actor: Node, delta: float, target: CharacterBody2D, engaged: bool) -> void:
	if actor == null or not is_instance_valid(actor) or bool(actor.get("is_boss")):
		return
	if actor.has_meta(META_HOP):
		if _str_prop(actor, &"state") != "patrol" or bool(actor.get("dying")) or float(actor.get("trip_timer")) > 0.0:
			abort_hop(actor)
			return
		_advance_hop(actor, delta, target)
		return
	if not engaged or target == null or not is_finite(delta) or delta <= 0.0:
		return
	if float(actor.get("backstep_cooldown")) > 0.0 or not is_evade_eligible(actor):
		return
	var actor_pos: Vector2 = (actor as Node2D).global_position
	var signed_dx := target.global_position.x - actor_pos.x
	var dx := absf(signed_dx)
	var dy := absf(target.global_position.y - actor_pos.y)
	if dx >= EVADE_TRIGGER_RANGE or dy > 96.0:
		return
	var retreat_dir := -1 if signed_dx > 0.0 else (1 if signed_dx < 0.0 else -int(actor.get("direction")))
	if retreat_dir == 0:
		retreat_dir = -1
	var goal_spacing := _desired_riposte_spacing(actor)
	var needed_travel := clampf(goal_spacing - dx, 48.0, 112.0)
	var limits: Vector2 = actor.movement_limits()
	var max_bound_travel := INF
	if limits.x < limits.y:
		max_bound_travel = (actor_pos.x - limits.x) if retreat_dir < 0 else (limits.y - actor_pos.x)
	var probe_dist := minf(needed_travel, max_bound_travel)
	if probe_dist < EVADE_MIN_CLEAR_RUNWAY:
		return
	if actor.is_inside_tree() and actor is Area2D:
		var swept := SWEEP.constrain(actor as Area2D, actor_pos, actor_pos + Vector2(float(retreat_dir) * probe_dist, 0.0), false, true)
		probe_dist = absf(swept.x - actor_pos.x)
		var floor_probe := _floor_safe_at(actor, actor_pos.x + float(retreat_dir) * EVADE_MIN_CLEAR_RUNWAY, actor_pos.y)
		if not bool(floor_probe.ok):
			probe_dist = 0.0
	if probe_dist < EVADE_MIN_CLEAR_RUNWAY:
		return
	var hop_speed := clampf(needed_travel / EVADE_HOP_DURATION, 250.0, 510.0)
	actor.backstep_cooldown = EVADE_BACKSTEP_COOLDOWN
	actor.ground_motion_planning = false
	actor._face_target(target)
	if actor.has_method("_has_enemy_animation") and actor._has_enemy_animation("jump"):
		actor._set_enemy_animation("jump", true)
	else:
		actor._set_enemy_animation("walk", true)
	var hop := {
		"elapsed": 0.0,
		"duration": EVADE_HOP_DURATION,
		"retreat_dir": retreat_dir,
		"hop_speed": hop_speed,
		"base_y": actor_pos.y,
		"locked_pos": actor_pos,
	}
	actor.set_meta(META_HOP, hop)
	_advance_hop(actor, delta, target)


static func _advance_hop(actor: Node, delta: float, target: CharacterBody2D) -> void:
	var hop: Dictionary = actor.get_meta(META_HOP)
	actor.ground_motion_planning = false
	if not is_finite(delta) or delta <= 0.0:
		actor.last_ai_decision = "evade_hop"
		return
	var prev_elapsed := float(hop.get("elapsed", 0.0))
	var duration := float(hop.get("duration", EVADE_HOP_DURATION))
	var step_dt := minf(delta, maxf(0.0, duration - prev_elapsed))
	var elapsed := prev_elapsed + step_dt
	var progress := clampf(elapsed / maxf(0.001, duration), 0.0, 1.0)
	var retreat_dir := int(hop.get("retreat_dir", -1))
	var hop_speed := float(hop.get("hop_speed", 420.0))
	var base_y := float(hop.get("base_y", (actor as Node2D).global_position.y))
	var current_pos: Vector2 = (actor as Node2D).global_position
	var desired_x := current_pos.x + float(retreat_dir) * hop_speed * step_dt
	var limits: Vector2 = actor.movement_limits()
	if limits.x < limits.y:
		desired_x = clampf(desired_x, limits.x, limits.y)
	var floor_info := _floor_safe_at(actor, desired_x, base_y)
	if bool(floor_info.ok):
		base_y = float(floor_info.base_y)
	else:
		desired_x = current_pos.x
	var arc_y := base_y - sin(progress * PI) * EVADE_HOP_ARC_HEIGHT
	var next_pos := Vector2(desired_x, arc_y)
	if actor.is_inside_tree() and actor is Area2D:
		next_pos = SWEEP.constrain(actor as Area2D, current_pos, next_pos, false, true)
		if absf(desired_x - next_pos.x) > 0.05 and arc_y > current_pos.y + 0.05 and next_pos.y < arc_y - 0.05:
			next_pos = SWEEP.constrain(actor as Area2D, next_pos, Vector2(next_pos.x, arc_y), false, true)
	if limits.x < limits.y:
		next_pos.x = clampf(next_pos.x, limits.x, limits.y)
	(actor as Node2D).global_position = next_pos
	if target != null:
		actor._face_target(target)
	else:
		actor.direction = -retreat_dir
		actor._set_sprite_flip(actor.direction < 0)
	if elapsed >= duration - 0.0001:
		var land_pos := Vector2((actor as Node2D).global_position.x, base_y)
		if actor.is_inside_tree() and actor is Area2D:
			land_pos = SWEEP.constrain(actor as Area2D, (actor as Node2D).global_position, land_pos, false, true)
		if limits.x < limits.y:
			land_pos.x = clampf(land_pos.x, limits.x, limits.y)
		(actor as Node2D).global_position = land_pos
		var gb: Variant = actor.get("ground_body")
		if gb != null and is_instance_valid(gb):
			gb.global_position = land_pos + gb.feet_offset
			gb.velocity = Vector2.ZERO
		actor.remove_meta(META_HOP)
		actor.set_meta(META_RIPOSTE_UNTIL, float(actor.get("ai_clock")) + RIPOSTE_WINDOW)
		actor.attack_desire = maxf(float(actor.get("attack_desire")), actor._attack_desire_threshold() + 0.35)
		actor.last_ai_decision = "riposte"
		return
	hop["elapsed"] = elapsed
	hop["base_y"] = base_y
	hop["locked_pos"] = (actor as Node2D).global_position
	actor.set_meta(META_HOP, hop)
	actor.last_ai_decision = "evade_hop"


static func enforce_hop_pose(actor: Node) -> void:
	if not is_hopping(actor):
		return
	var hop: Dictionary = actor.get_meta(META_HOP)
	var locked: Variant = hop.get("locked_pos", null)
	if locked is Vector2:
		(actor as Node2D).global_position = locked
	var retreat_dir := int(hop.get("retreat_dir", -1))
	actor.direction = -retreat_dir
	actor._set_sprite_flip(actor.direction < 0)
	actor.last_ai_decision = "evade_hop"
	var gb: Variant = actor.get("ground_body")
	if gb != null and is_instance_valid(gb):
		gb.velocity = Vector2.ZERO


static func should_enforce_min_range(actor: Node, command: Dictionary, _ignore_cooldown: bool = false, target: CharacterBody2D = null) -> bool:
	var min_r := float(command.get("min_range", 0.0))
	if min_r <= 0.0 or actor == null:
		return false
	if String(command.get("type", "")) == "vault" and target != null and target_is_airborne_above(actor, target, float(command.get("range", 70.0))):
		return false
	for other in actor.ai_commands:
		if other is Dictionary and other.get("id") != command.get("id") and float(other.get("min_range", 0.0)) <= 0.0:
			return true
	return false


static func riposte_score_bonus(actor: Node, command: Dictionary) -> float:
	if not is_riposte_ready(actor):
		return 0.0
	var bonus := 0.0
	var attack_type := String(command.get("type", ""))
	if float(command.get("min_range", 0.0)) > 0.0 or attack_type in ["lunge", "projectile", "fan", "mortar", "beam"]:
		bonus += 4.2
	if attack_type in RIPOSTE_PREFERRED_TYPES:
		bonus += 1.6
	return bonus


static func is_upward_anti_air_slash(command: Dictionary) -> bool:
	var attack_id := String(command.get("id", ""))
	if attack_id in UPWARD_ANTI_AIR_IDS:
		return true
	return float(command.get("offset_y", -26.0)) <= -40.0 or float(command.get("hit_height", 58.0)) >= 105.0


static func is_ground_anti_air_candidate(actor: Node, command: Dictionary) -> bool:
	if actor == null or bool(actor.get("is_boss")) or _str_prop(actor, &"locomotion") != "ground":
		return false
	if command.has("roles") and Array(command.get("roles")).has("anti_air"):
		return true
	var attack_type := String(command.get("type", "melee"))
	if attack_type in ["vault", "projectile", "fan", "nova", "mortar", "beam", "pool", "rootline"]:
		return true
	if is_upward_anti_air_slash(command):
		return true
	return attack_type in ["guard", "feint", "retreat", "melee", "combo"]


static func target_is_airborne_above(actor: Node, target: CharacterBody2D, max_range: float = INF) -> bool:
	if actor == null or target == null or not is_instance_valid(target):
		return false
	var dy := target.global_position.y - (actor as Node2D).global_position.y
	if dy >= ANTI_AIR_DY_THRESHOLD:
		return false
	var dx := absf(target.global_position.x - (actor as Node2D).global_position.x)
	return dx <= max_range


static func effective_vertical_tolerance(actor: Node, command: Dictionary, base_tolerance: float, target: CharacterBody2D = null) -> float:
	if actor == null or bool(actor.get("is_boss")) or _str_prop(actor, &"locomotion") != "ground":
		return base_tolerance
	if not is_ground_anti_air_candidate(actor, command):
		return base_tolerance
	var check_target := target
	if check_target == null and actor.is_inside_tree() and actor.has_method("_target_player"):
		check_target = actor._target_player()
	var max_range := float(command.get("range", 70.0))
	if check_target != null and target_is_airborne_above(actor, check_target, max_range):
		return maxf(base_tolerance, ANTI_AIR_VERTICAL_TOLERANCE)
	return base_tolerance


static func anti_air_score_bonus(actor: Node, command: Dictionary, target: CharacterBody2D) -> float:
	if actor == null or bool(actor.get("is_boss")) or _str_prop(actor, &"locomotion") != "ground" or target == null:
		return 0.0
	var max_range := float(command.get("range", 70.0))
	if not target_is_airborne_above(actor, target, max_range):
		return 0.0
	var attack_type := String(command.get("type", "melee"))
	# Dedicated upward slashes and jumping vaults punish pogo attempts decisively.
	if is_upward_anti_air_slash(command):
		return 5.2
	if attack_type == "vault":
		return 4.8
	if attack_type in RANGED_ZONING_TYPES:
		return 3.6
	if attack_type == "wave":
		return -1.8
	if attack_type == "lunge" and float(command.get("hit_height", 58.0)) <= 72.0:
		return -1.2
	return 1.8 if is_ground_anti_air_candidate(actor, command) else 0.0


static func attacker_slot_for(node: Node) -> String:
	if node == null or not is_instance_valid(node):
		return "ground_melee"
	var loco := _str_prop(node, &"locomotion")
	var role := _str_prop(node, &"tactical_role")
	if loco in ["flight", "stationary"] or role in ["aerial", "ranged"]:
		return "aerial_ranged"
	var active: Variant = node.get("active_attack")
	if active is Dictionary and String(active.get("type", "")) in RANGED_ZONING_TYPES:
		return "aerial_ranged"
	var profile: Variant = node.get("ai_profile")
	if profile is Dictionary and float(profile.get("preferred_range", 54.0)) >= 120.0:
		return "aerial_ranged"
	return "ground_melee"


static func squad_slot_counts(actor: Node, target: CharacterBody2D) -> Dictionary:
	var my_slot := attacker_slot_for(actor)
	var ground_melee := 0
	var aerial_ranged := 0
	if actor == null or target == null or not actor.is_inside_tree():
		return {"actor_slot": my_slot, "ground_melee": 0, "aerial_ranged": 0}
	var radius := float(actor.get("ATTACKER_COORDINATION_RADIUS"))
	for node in actor.get_tree().get_nodes_in_group("enemy"):
		if node == actor or not is_instance_valid(node) or not (node is Node2D) or node.get("is_boss") == true:
			continue
		if node.has_method("world_residency_active") and not node.world_residency_active():
			continue
		var node_state: Variant = node.get("state")
		if not (node_state is String and node_state in ["windup", "active"]):
			continue
		if (node as Node2D).global_position.distance_to(target.global_position) <= radius:
			if attacker_slot_for(node) == "aerial_ranged":
				aerial_ranged += 1
			else:
				ground_melee += 1
	return {
		"actor_slot": my_slot,
		"ground_melee": ground_melee,
		"aerial_ranged": aerial_ranged,
	}


static func count_slot_attackers_for_cap(actor: Node, target: CharacterBody2D) -> int:
	var counts := squad_slot_counts(actor, target)
	var cap := int(actor.get("MAX_SIMULTANEOUS_ATTACKERS"))
	if String(counts.actor_slot) == "aerial_ranged":
		var active_ranged := int(counts.aerial_ranged)
		# Independent 1-attacker aerial/ranged slot: 0 active -> 0 (< cap), 1+ active -> >= cap.
		return 0 if active_ranged < AERIAL_RANGED_SLOT_CAP else cap + active_ranged - AERIAL_RANGED_SLOT_CAP
	return int(counts.ground_melee)


static func is_echo_species(actor: Node) -> bool:
	if actor == null or not is_instance_valid(actor) or bool(actor.get("is_boss")):
		return false
	var raw_kind: Variant = actor.get("kind")
	return raw_kind is String and raw_kind.begins_with("echo_")


static func try_spawn_echo_afterimage(actor: Node, command: Dictionary) -> Node2D:
	if not is_echo_species(actor):
		return null
	if bool(actor.get("dying")) or actor.is_queued_for_deletion() or not actor.is_inside_tree():
		return null
	if actor.has_method("world_residency_active") and not actor.world_residency_active():
		return null
	if _str_prop(actor, &"state") != "active":
		return null
	var parent := actor.get_parent()
	if parent == null or not is_instance_valid(parent):
		return null
	var serial := int(actor.get("attack_execution_serial"))
	if serial > 0 and int(actor.get_meta(META_ECHO_SERIAL, -1)) == serial:
		return null
	if serial > 0:
		actor.set_meta(META_ECHO_SERIAL, serial)
	var airborne := _str_prop(actor, &"locomotion") == "flight"
	var origin: Vector2 = (actor as Node2D).global_position
	var start_pos: Variant = actor.get("attack_start_position")
	if start_pos is Vector2 and start_pos.is_finite() and start_pos != Vector2.ZERO:
		origin = start_pos
	var pulse_pos := origin + Vector2(0.0, -24.0 if airborne else -16.0)
	if not airborne:
		var host := LEVEL_HOST.of(actor)
		var terrain: Node = host.get("chapter_terrain") if host != null else null
		var clearance := float(actor.get("ground_clearance"))
		if terrain != null and terrain.has_method("floor_height"):
			var sampled: float = terrain.floor_height(origin.x, origin.y + clearance, 120.0)
			if is_finite(sampled):
				pulse_pos = Vector2(origin.x, sampled - 18.0)
	var pulse := EchoAfterimagePulse.new()
	pulse.name = "EchoAfterimagePulse"
	pulse.owner_actor = actor as Node2D
	pulse.airborne_ring = airborne
	pulse.arm_delay = ECHO_PULSE_DELAY
	pulse.duration = ECHO_PULSE_DELAY + ECHO_PULSE_ACTIVE
	pulse.radius = ECHO_PULSE_RADIUS
	var raw_actor_dmg: Variant = actor.get("damage")
	var fallback_dmg: int = int(raw_actor_dmg) if (raw_actor_dmg is int or raw_actor_dmg is float) else 1
	pulse.damage = maxi(1, int(command.get("damage", fallback_dmg)))
	pulse.blockable = bool(command.get("blockable", true))
	pulse.facing = int(actor.get("attack_direction"))
	pulse.position = pulse_pos
	var owned := _pruned_echo_pulses(actor)
	owned.append(pulse)
	actor.set_meta(META_ECHO_PULSES, owned)
	parent.add_child(pulse)
	return pulse


static func _pruned_echo_pulses(actor: Node) -> Array:
	var kept: Array = []
	if actor == null or not is_instance_valid(actor) or not actor.has_meta(META_ECHO_PULSES):
		return kept
	var raw: Variant = actor.get_meta(META_ECHO_PULSES)
	if raw is Array:
		for item in raw:
			if is_instance_valid(item) and not item.is_queued_for_deletion() and not bool(item.get("cancelled")):
				kept.append(item)
	return kept


static func live_echo_pulses(actor: Node) -> Array:
	return _pruned_echo_pulses(actor)


static func cancel_echo_pulses(actor: Node, unarmed_only: bool = false) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.has_meta(META_ECHO_PULSES):
		return
	var raw: Variant = actor.get_meta(META_ECHO_PULSES)
	var survivors: Array = []
	if raw is Array:
		for item in raw:
			if not is_instance_valid(item) or item.is_queued_for_deletion():
				continue
			if unarmed_only and float(item.get("age")) >= float(item.get("arm_delay")):
				survivors.append(item)
			else:
				item.cancel()
	if survivors.is_empty():
		actor.remove_meta(META_ECHO_PULSES)
	else:
		actor.set_meta(META_ECHO_PULSES, survivors)


class EchoAfterimagePulse extends Node2D:
	const PALE_WARNING := Color(0.84, 0.91, 0.98, 0.78)
	const PALE_CORE := Color(0.92, 0.96, 1.0, 0.92)
	const PALE_GOLD := Color(0.96, 0.84, 0.60, 0.82)
	const SHADOW_INK := Color(0.08, 0.10, 0.15, 0.72)

	var effect_kind := "pulse"
	var owner_actor: Node2D
	var airborne_ring := false
	var arm_delay := ECHO_PULSE_DELAY
	var duration := ECHO_PULSE_DELAY + ECHO_PULSE_ACTIVE
	var radius := ECHO_PULSE_RADIUS
	var damage := 1
	var blockable := true
	var facing := 1
	var age := 0.0
	var hit_player := false
	var cancelled := false
	var armed_layer_applied := false
	var _last_primitive_count := 0

	func _ready() -> void:
		add_to_group("hostile_attack")
		add_to_group("echo_afterimage_pulse")
		set_meta("blockable", blockable)
		VISUAL_POLICY.place_danger(self, true)

	func cancel() -> void:
		if cancelled:
			return
		cancelled = true
		visible = false
		if is_in_group("hostile_attack"):
			remove_from_group("hostile_attack")
		if is_in_group("echo_afterimage_pulse"):
			remove_from_group("echo_afterimage_pulse")
		set_physics_process(false)
		queue_free()

	func _owner_valid() -> bool:
		if not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree() or owner_actor.is_queued_for_deletion():
			return false
		if owner_actor.get("dying") == true:
			return false
		if owner_actor.has_method("world_residency_active") and not owner_actor.world_residency_active():
			return false
		return true

	func _physics_process(delta: float) -> void:
		if cancelled or is_queued_for_deletion() or not _owner_valid():
			cancel()
			return
		var target := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if target != null and target.is_queued_for_deletion():
			target = null
		if target != null and (target.get("ui_input_locked") == true):
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		age += delta
		if age >= duration:
			cancel()
			return
		if age < arm_delay:
			queue_redraw()
			return
		if not armed_layer_applied:
			armed_layer_applied = true
			VISUAL_POLICY.place_danger(self, false)
		if target != null and not hit_player:
			var center := target.global_position - Vector2(0.0, 42.0)
			if center.distance_to(global_position) <= radius + 16.0:
				_apply_contact(target)
		queue_redraw()

	func _apply_contact(target: CharacterBody2D) -> void:
		var guard_before := float(target.get("guard_timer")) if target.get("guard_timer") != null else 0.0
		var guard_grace: bool = target.has_method("has_guard_contact_grace") and target.call("has_guard_contact_grace")
		hit_player = true
		var receipt := DAMAGE_CONTACT.receive(target, damage, global_position, blockable)
		if cancelled or is_queued_for_deletion() or not is_instance_valid(target) or target.is_queued_for_deletion():
			return
		var guard_after := float(target.get("guard_timer")) if target.get("guard_timer") != null else 0.0
		var blocked := guard_before > 0.0 and guard_after <= 0.0
		if receipt == DAMAGE_CONTACT.Receipt.REJECTED and not blocked and not guard_grace:
			hit_player = false

	func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
		var pts := PackedVector2Array()
		var steps := 24
		pts.resize(steps + 1)
		for i in range(steps + 1):
			var a := TAU * float(i) / float(steps)
			pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
		draw_polyline(pts, col, width, false)
		_last_primitive_count += 1

	func _draw_pilgrim_echo_silhouette(pulse: float, progress: float) -> void:
		var dir_x := -1.0 if facing < 0 else 1.0
		var float_y := -sin(progress * PI) * 2.5
		var base := Vector2(0.0, float_y)
		# Hooded gothic pilgrim mantle silhouette
		var hood_pts := PackedVector2Array([
			base + Vector2(dir_x * 2.0, -30.0),
			base + Vector2(dir_x * 10.5, -20.0),
			base + Vector2(dir_x * 14.0, -4.0),
			base + Vector2(dir_x * 9.0, 9.0),
			base + Vector2(dir_x * 2.0, 4.0),
			base + Vector2(-dir_x * 5.0, 10.0),
			base + Vector2(-dir_x * 13.5, 5.0),
			base + Vector2(-dir_x * 11.0, -14.0),
			base + Vector2(-dir_x * 5.0, -25.0),
		])
		draw_colored_polygon(hood_pts, Color(PALE_WARNING.r, PALE_WARNING.g, PALE_WARNING.b, pulse * 0.30))
		var hood_outline := PackedVector2Array()
		hood_outline.resize(hood_pts.size() + 1)
		for idx in range(hood_pts.size()):
			hood_outline[idx] = hood_pts[idx]
		hood_outline[hood_pts.size()] = hood_pts[0]
		draw_polyline(hood_outline, Color(SHADOW_INK, pulse * 0.68), 2.2, false)
		draw_polyline(hood_outline, Color(PALE_CORE, pulse * 0.80), 1.2, false)
		# Inner cowl fold & spectral crest
		var cowl := PackedVector2Array([
			base + Vector2(dir_x * 1.5, -25.0),
			base + Vector2(dir_x * 6.5, -16.5),
			base + Vector2(dir_x * 1.0, -10.5),
			base + Vector2(-dir_x * 4.5, -16.0),
		])
		draw_colored_polygon(cowl, Color(PALE_CORE.r, PALE_CORE.g, PALE_CORE.b, pulse * 0.52))
		# Diagonal needle-lance axis with eye-of-needle gold crossguard
		var lance_tail := base + Vector2(-dir_x * 15.0, 4.0)
		var lance_tip := base + Vector2(dir_x * 21.0, -22.0)
		var lance_dir := (lance_tip - lance_tail).normalized()
		var lance_perp := lance_dir.orthogonal()
		var guard_c := lance_tail.lerp(lance_tip, 0.34)
		var blade_pts := PackedVector2Array([
			lance_tip,
			guard_c + lance_perp * 2.2,
			lance_tail,
			guard_c - lance_perp * 2.2,
		])
		draw_colored_polygon(blade_pts, Color(PALE_CORE.r, PALE_CORE.g, PALE_CORE.b, pulse * 0.86))
		draw_line(lance_tail, lance_tip, Color(SHADOW_INK, pulse * 0.55), 1.0, false)
		draw_line(guard_c - lance_perp * 6.5, guard_c + lance_perp * 6.5, Color(PALE_GOLD, pulse * 0.90), 1.8, false)
		draw_circle(guard_c, 2.0, Color(PALE_GOLD, pulse * 0.95))
		_last_primitive_count += 8

	func _draw() -> void:
		_last_primitive_count = 0
		if cancelled:
			return
		var reduced := is_inside_tree() and CONTACT_ART.reduced_for(get_tree())
		if age < arm_delay:
			var progress := clampf(age / maxf(0.001, arm_delay), 0.0, 1.0)
			var pulse := 0.58 if reduced else (0.54 + 0.34 * (0.5 + 0.5 * sin(age * 18.0)))
			var warn_col := Color(PALE_WARNING.r, PALE_WARNING.g, PALE_WARNING.b, pulse)
			var rim_col := Color(PALE_GOLD.r, PALE_GOLD.g, PALE_GOLD.b, pulse * 0.90)
			if airborne_ring:
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(SHADOW_INK, pulse * 0.85), 4.2, false)
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, warn_col, 2.2, false)
				var inner_r := lerpf(radius * 1.18, maxf(8.0, radius * 0.24), progress)
				draw_arc(Vector2.ZERO, inner_r, 0.0, TAU, 28, rim_col, 1.7, false)
				_last_primitive_count += 3
				for idx in range(8):
					var ang := float(idx) * (TAU / 8.0) + (0.0 if reduced else progress * 0.35)
					var radial := Vector2.from_angle(ang)
					var major := (idx % 2) == 0
					var t_in := radius * (0.80 if major else 0.88)
					var t_out := radius * (1.12 if major else 1.05)
					draw_line(radial * t_in, radial * t_out, rim_col if major else warn_col, 2.0 if major else 1.2, false)
					_last_primitive_count += 1
			else:
				var floor_c := Vector2(0.0, 12.0)
				var floor_ry := 7.8
				_draw_ellipse(floor_c, radius, floor_ry, Color(SHADOW_INK, pulse * 0.85), 4.2)
				_draw_ellipse(floor_c, radius, floor_ry, warn_col, 2.2)
				var converge_rx := lerpf(radius * 1.15, maxf(8.0, radius * 0.25), progress)
				var converge_ry := 5.2 * (1.0 - progress * 0.50)
				_draw_ellipse(floor_c, converge_rx, converge_ry, rim_col, 1.7)
				for idx in range(8):
					var ang := float(idx) * (TAU / 8.0)
					var major := (idx % 2) == 0
					var unit := Vector2(cos(ang), sin(ang))
					var p_in := floor_c + Vector2(unit.x * radius * (0.76 if major else 0.88), unit.y * floor_ry * (0.72 if major else 0.86))
					var p_out := floor_c + Vector2(unit.x * radius * (1.14 if major else 1.06), unit.y * floor_ry * (1.22 if major else 1.10))
					draw_line(p_in, p_out, rim_col if major else warn_col, 2.0 if major else 1.2, false)
					_last_primitive_count += 1
				draw_arc(Vector2(0.0, -4.0), radius * 0.74, PI * 1.08, PI * 1.92, 20, Color(warn_col, pulse * 0.78), 1.8, false)
				_last_primitive_count += 1
			_draw_pilgrim_echo_silhouette(pulse, progress)
			return
		var burst_t := clampf((age - arm_delay) / maxf(0.001, duration - arm_delay), 0.0, 1.0)
		var fade := (1.0 - burst_t) * (0.68 if reduced else 0.96)
		var expand_r := lerpf(radius * 0.55, radius * 1.14, 1.0 - pow(1.0 - burst_t, 2.0))
		draw_circle(Vector2.ZERO, expand_r * 0.80, Color(PALE_WARNING.r, PALE_WARNING.g, PALE_WARNING.b, fade * 0.24))
		draw_arc(Vector2.ZERO, expand_r, 0.0, TAU, 32, Color(SHADOW_INK, fade * 0.82), 4.6, false)
		draw_arc(Vector2.ZERO, expand_r, 0.0, TAU, 32, Color(PALE_CORE, fade), 2.8, false)
		draw_arc(Vector2.ZERO, expand_r * 0.68, 0.0, TAU, 24, Color(PALE_GOLD, fade * 0.88), 1.9, false)
		_last_primitive_count += 4
		var petal_count := 6 if reduced else 8
		for idx in range(petal_count):
			var ang := float(idx) * (TAU / float(petal_count)) + (0.0 if reduced else burst_t * 0.28)
			var dir := Vector2.from_angle(ang)
			var perp := dir.orthogonal()
			var major := (idx % 2) == 0
			var r_base := expand_r * (0.28 if major else 0.42)
			var r_mid := expand_r * (0.72 if major else 0.78)
			var r_tip := expand_r * (1.16 if major else 0.98)
			var half_w := expand_r * (0.14 if major else 0.08) * (1.0 - burst_t * 0.35)
			var petal := PackedVector2Array([
				dir * r_base,
				dir * r_mid + perp * half_w,
				dir * r_tip,
				dir * r_mid - perp * half_w,
			])
			var fill_col := Color(PALE_GOLD, fade * 0.78) if major else Color(PALE_CORE, fade * 0.70)
			draw_colored_polygon(petal, fill_col)
			draw_polyline(PackedVector2Array([petal[0], petal[1], petal[2], petal[3], petal[0]]), Color(SHADOW_INK, fade * 0.62), 1.1, false)
			draw_line(dir * (r_base * 0.95), dir * (r_tip * 0.92), Color(PALE_CORE, fade * 0.90), 1.3, false)
			_last_primitive_count += 3
