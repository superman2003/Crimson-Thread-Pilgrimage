extends RefCounted
## Sweep, wall blocking, travel-block recovery, and minor blink checks.
const FIXTURES := preload("res://scripts/enemy_attack_motion_fixture.gd")


static func run(harness: SceneTree) -> void:
	_check_room_attack_inheritance(harness)
	_check_sentinel_ring_release_wound(harness)
	_check_ordinary_thorn_ring_release_wound(harness)
	_check_sentinel_wall_release_wound(harness)
	_check_censer_rain_receipts(harness)
	_check_lutist_pool_receipts(harness)
	_check_mirror_chariot_pool_receipts(harness)
	var stage := Node2D.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.position = Vector2(150, 0)
	target.add_to_group("player")
	var player_shape := CollisionShape2D.new()
	var player_box := RectangleShape2D.new()
	player_box.size = Vector2(28, 64)
	player_shape.shape = player_box
	target.add_child(player_shape)
	# Sync the player body into PhysicsServer2D before running sweep checks.
	await harness.physics_frame
	for kind in ["lunge", "dive", "combo"]:
		var node := FIXTURES.make_enemy(stage, kind)
		target.hits = 0
		node._update_active(0.7)
		harness.check(target.hits == 1, kind + " sweeps target between endpoints")
		node._update_active(0.1)
		harness.check(target.hits == 1, kind + " retains single accepted contact")
		node.free()
	target.position = Vector2(45, 0)
	await harness.physics_frame
	target.hits = 0
	var through_player := FIXTURES.make_enemy(stage, "vault")
	through_player._update_active(0.7)
	harness.check(through_player.position.x > 80 and target.hits == 1,
		"a vault crosses the player as an attack target rather than terrain")
	through_player.free()
	target.position = Vector2(150, 0)
	await harness.physics_frame
	var node := FIXTURES.make_enemy(stage, "lunge")
	node.state_timer = 0.1
	node._update_active(1)
	harness.check(is_equal_approx(node.position.x, 100), "movement cannot borrow recovery duration")
	node.free()
	_check_attack_travel_block(harness, stage, target)
	_check_wax_trail_travel(harness, stage, target)
	await _check_page_combo_travel(harness, stage, target)
	target.position = Vector2(150, 0)
	var wall := StaticBody2D.new()
	wall.position = Vector2(100, -60)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 240)
	collider.shape = shape
	wall.add_child(collider)
	stage.add_child(wall)
	await harness.physics_frame
	await harness.process_frame
	for kind in ["lunge", "dive", "combo"]:
		node = FIXTURES.make_enemy(stage, kind)
		target.hits = 0
		node._update_active(0.7)
		harness.check(node.position.x < 86 and node.position.x > 80, kind + " body stops before actual wall")
		harness.check(target.hits == 0, kind + " wall shields target behind it")
		node.free()
	target.position.x = 45
	node = FIXTURES.make_enemy(stage, "lunge")
	node._update_active(0.7)
	harness.check(target.hits == 1, "target before obstruction remains hittable")
	node.free()
	node = FIXTURES.make_enemy(stage, "lunge")
	node._update_active(NAN)
	node._update_active(-1)
	harness.check(node.position == Vector2.ZERO and node.state_timer == 1, "invalid motion leaves attack state intact")
	node.free()
	stage.free()
	_check_ordinary_travel_profile_controls(harness)
	_check_maze_larva_runway(harness)
	_check_corridor_heavy_roll_bounds(harness)
	_check_tongue_larva_edge_burrow(harness)
	_check_crown_nook_roll_recovery(harness)
	_check_remaining_travel_block_moves(harness)
	await _check_minor_blink_motion(harness)


static func _check_room_attack_inheritance(harness: SceneTree) -> void:
	var life := preload("res://scripts/enemy_lifecycle.gd")
	var source := [{"id": "charge", "type": "lunge", "recover_on_travel_block": true, "share_body_and_strike_contact": true, "recover": .42}]
	var local := [
		{"id": "charge", "type": "lunge", "recover": 1.15},
		{"id": "charge", "type": "lunge", "recover_on_travel_block": false, "share_body_and_strike_contact": false},
		{"id": "charge", "type": "pool"},
		{"id": "different", "type": "lunge"},
	]
	var result: Array = life.inherit_species_motion_policy(local, source)
	harness.check(result[0].get("recover_on_travel_block", false) == true
		and result[0].get("share_body_and_strike_contact", false) == true
		and result[0].recover == 1.15,
		"matching room attack keeps species collision/contact policy and room pacing")
	harness.check(result[1].get("recover_on_travel_block", true) == false
		and result[1].get("share_body_and_strike_contact", true) == false
		and not result[2].has("recover_on_travel_block")
		and not result[2].has("share_body_and_strike_contact")
		and not result[3].has("recover_on_travel_block"),
		"explicit opt-outs or differing move identities never inherit motion or contact policy")
	harness.check(not local[0].has("recover_on_travel_block")
		and not local[0].has("share_body_and_strike_contact")
		and source[0].recover == .42,
		"command inheritance does not mutate authoring dictionaries")


static func _check_attack_travel_block(harness: SceneTree, stage: Node2D, target: Node2D) -> void:
	for profile in [
		["gear_sentinel", true, "gear_elite_spin"],
		["pilgrim_chariot", true, "chariot_elite_drift"],
		["pilgrim_chariot", false, "chariot_charge"],
		["waterwheel_knight", false, "wheel_charge"],
		["waterwheel_knight", true, "wheel_elite_ride"],
		["corridor_heavy", false, "heavy_roll"],
		["echo_moss_larva", false, "echo_larva_burrow"],
		["valve_crawler", false, "valve_roll"],
		["salt_bookmite", false, "book_burrow"],
		["page_duelist", true, "page_elite_flurry"],
		["obsidian_bellwheel", false, "bellwheel_roll"],
		["ash_banner_imp", false, "imp_flurry"],
		["echo_pilgrim_commander_minor", false, "minor_lances"],
	]:
		var actor := FIXTURES.Enemy.new()
		actor.configure({"id": "travel_stop_catalog", "kind": profile[0], "elite": profile[1], "hp": 6}, "")
		var loaded := false
		for action: Dictionary in actor.ai_commands:
			if action.get("id") == profile[2]:
				loaded = action.get("recover_on_travel_block", false) == true
		harness.check(loaded, "production command, not encounter, authors its blocked-travel rule: " + String(profile[2]))
		actor.free()
	for kind in ["lunge", "combo"]:
		for side in [-1, 1]:
			for start_at_edge in [false, true]:
				var actor := FIXTURES.make_enemy(stage, kind)
				actor.active_attack["recover_on_travel_block"] = true
				actor.active_attack["recover"] = .82
				actor.set_platform_movement_bounds(-80.0, 80.0)
				actor.attack_direction = side
				actor.combo_origin_direction = side
				actor.position.x = side * (80.0 if start_at_edge else 70.0)
				target.position.x = side * 84.0
				target.hits = 0
				actor._update_active(.02)
				if not start_at_edge:
					harness.check(actor.state == "active" and actor.position.x == side * 80.0
						and target.hits == 1, "partial movement retains its real swept contact")
					actor._update_active(.02)
				harness.check(actor.state == "recover" and actor.state_timer == .82 and actor.recovery_velocity_x == 0.0,
					"travel stop enters the unchanged recover window on either edge")
				harness.check(target.hits == 1, "a charge that starts on an edge hits once, not zero or twice")
				actor.free()
	var spin := FIXTURES.make_enemy(stage, "combo")
	spin.active_attack.merge({"recover_on_travel_block": true, "combo_beats": [0.0, 0.5],
		"combo_beat_width": .43, "combo_alternate_sides": true}, true)
	spin.set_platform_movement_bounds(-80.0, 80.0)
	spin.position.x = 80.0
	spin._update_active(.02)
	harness.check(spin.state == "active", "alternating combo is still permitted to complete its authored beats")
	spin.free()
	var short_tick := FIXTURES.make_enemy(stage, "lunge")
	short_tick.active_attack["recover_on_travel_block"] = true
	short_tick.set_platform_movement_bounds(-80.0, 80.0)
	short_tick.position.x = 80.0
	short_tick._update_active(0.0)
	harness.check(short_tick.state == "active", "a zero-duration contact sample does not cancel movement")
	short_tick._update_active(.00001)
	harness.check(short_tick.state == "recover", "blocked positive request is recognized on a short tick")
	short_tick.free()
	for invalid in [[], "true", 1]:
		var actor := FIXTURES.make_enemy(stage, "lunge")
		actor.active_attack["recover_on_travel_block"] = invalid
		actor.set_platform_movement_bounds(-80.0, 80.0)
		actor.position.x = 80.0
		actor._update_active(.02)
		harness.check(actor.state == "active", "malformed opt-in cannot stop an attack")
		actor.free()


static func _check_wax_trail_travel(harness: SceneTree, stage: Node2D, target: Node2D) -> void:
	var catalog := FIXTURES.Enemy.new()
	catalog.configure({"id": "wax_trail_profile", "kind": "wax_lancer", "hp": 6}, "")
	var charge: Dictionary = {}
	var high: Dictionary = {}
	for command: Dictionary in catalog.ai_commands:
		if command.get("id") == "wax_charge":
			charge = command
		elif command.get("id") == "wax_high":
			high = command
	harness.check(charge.get("recover_on_travel_block", false) == true and charge.get("trail", false) == true,
		"wax charge opts into shared travel recovery without removing its moving trail")
	harness.check(not high.is_empty() and not high.has("recover_on_travel_block") and not high.get("trail", false),
		"wax high does not adopt charge movement or trail policy")
	catalog.free()
	if charge.is_empty():
		return
	for side in [-1, 1]:
		var actor := FIXTURES.make_enemy(stage, "lunge")
		actor.active_attack = charge.duplicate(true)
		actor.state_timer = float(charge.active)
		actor.set_platform_movement_bounds(-80.0, 80.0)
		actor.position.x = float(side) * 78.0
		actor.attack_direction = side
		target.position.x = float(side) * 87.0
		target.hits = 0
		actor.trail_clock = 0.15
		actor._update_active(1.0 / 60.0)
		harness.check(actor.state == "active" and is_equal_approx(actor.position.x, side * 80.0)
			and actor.owned_attack_effects.size() == 1,
			"partial final motion still places one trail pool at either edge")
		if actor.owned_attack_effects.size() == 1:
			var pool = actor.owned_attack_effects[0]
			harness.check(pool.effect_kind == "pool" and is_equal_approx(pool.position.x, actor.global_position.x),
				"the valid last wax pool is placed at the travelled position")
			pool.free()
		actor.owned_attack_effects.clear()
		actor.trail_clock = 0.15
		actor._update_active(1.0 / 60.0)
		harness.check(actor.state == "recover" and is_equal_approx(actor.state_timer, 0.95)
			and actor.owned_attack_effects.is_empty() and target.hits == 1,
			"a cadence-aligned blocked tick adds no pool, preserves recovery and does not hit again")
		for pool in actor.owned_attack_effects:
			if is_instance_valid(pool):
				pool.free()
		actor.free()


static func _check_maze_larva_runway(harness: SceneTree) -> void:
	var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
	var placements: Dictionary = {}
	for spawn: Dictionary in region.enemy_spawns:
		if String(spawn.id) in ["E11", "E01"]:
			placements[spawn.id] = spawn
	harness.check(placements.size() == 2, "C1 maze and tutorial larvae are present")
	if placements.size() != 2:
		return
	var actor := FIXTURES.Enemy.new()
	var target := FIXTURES.Target.new()
	actor.configure(placements["E11"], "")
	actor.spawn_position = Vector2(1200.0, 4200.0)
	actor.set_platform_movement_bounds(1135.2, 1264.8)
	actor.position = Vector2(1135.2, 4200.0)
	var curl: Dictionary = {}
	var snap: Dictionary = {}
	for attack: Dictionary in actor.ai_commands:
		if attack.id == "larva_curl":curl = attack
		if attack.id == "larva_snap":snap = attack
	harness.check(not curl.is_empty() and not snap.is_empty(), "E11 keeps both authored attacks")
	if curl.is_empty() or snap.is_empty():
		target.free()
		actor.free()
		return
	target.position = Vector2(1009.0, 4200.0)
	harness.check(not actor._attack_can_reach_target(curl, target, true), "E11 cannot wind up an immobile west lunge")
	target.position = Vector2(1080.0, 4200.0)
	harness.check(actor._attack_can_reach_target(snap, target, true), "E11 retains the west close bite")
	target.position = Vector2(1255.0, 4200.0)
	harness.check(actor._attack_can_reach_target(curl, target, true), "E11 can still lunge east from the west edge")
	actor.position.x = 1159.0
	target.position = Vector2(1029.0, 4200.0)
	harness.check(actor._attack_can_reach_target(curl, target, true), "E11 can lunge west with room to move")
	actor.position.x = 1264.8
	target.position = Vector2(1370.0, 4200.0)
	harness.check(not actor._attack_can_reach_target(curl, target, true), "E11 cannot wind up an immobile east lunge either")
	actor.configure(placements["E01"], "")
	harness.check(not actor.ai_profile.has("lunge_min_runway"), "the tutorial larva does not opt into the maze restriction")
	target.free()
	actor.free()


static func _check_ordinary_travel_profile_controls(harness: SceneTree) -> void:
	const ART = preload("res://scripts/hand_drawn_assets.gd")
	for sample in [
		["demo_ch01_moss_bell_court", "E11", "larva_curl", "larva_snap", .65, .32, .8, 260.0],
		["demo_ch01_moss_bell_court", "E01", "larva_curl", "larva_snap", .75, .18, 1.25, 140.0],
		["demo_ch05_obsidian_pilgrim_road", "E06", "obsidian_thrust", "obsidian_raise", .6, .3, .5, 230.0],
	]:
		var region: Dictionary = ART.manifest("res://data/%s.json" % sample[0])
		var placement: Dictionary = {}
		for spawn: Dictionary in region.get("enemy_spawns", []):
			if spawn.get("id") == sample[1]:
				placement = spawn
				break
		var actor := FIXTURES.Enemy.new()
		actor.configure(placement, "")
		var cmd: Dictionary = {}
		var companion: Dictionary = {}
		for attack: Dictionary in actor.ai_commands:
			if attack.get("id") == sample[2]:
				cmd = attack
			elif attack.get("id") == sample[3]:
				companion = attack
		var label := String(sample[1]) + " " + String(sample[2])
		harness.check(cmd.get("recover_on_travel_block") == true, label + " inherits/uses shared blocked travel")
		harness.check(cmd.get("windup") == sample[4] and cmd.get("active") == sample[5] and cmd.get("recover") == sample[6]
			and float(cmd.get("lunge_speed", -1)) == sample[7], label + " keeps authored warning, travel, recovery and speed")
		harness.check(not companion.is_empty() and not companion.has("recover_on_travel_block"), label + " does not alter the companion attack")
		if sample[1] == "E01":
			harness.check(cmd.get("blockable") == true and cmd.get("start_cooldown") == 2.0, "tutorial remains blockable and keeps opening delay")
		actor.free()


static func _check_corridor_heavy_roll_bounds(harness: SceneTree) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
	var e09: Dictionary = {}
	for spec: Dictionary in data.get("enemy_spawns", []):
		if spec.get("id") == "E09":
			e09 = spec
			break
	harness.check(e09.get("kind") == "corridor_heavy",
		"E09 still resolves to the corridor heavy species")
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var roll: Dictionary = {}
	for command: Dictionary in profiles.get("corridor_heavy", {}).get("attacks", []):
		if command.get("id") == "heavy_roll":
			roll = command
			break
	harness.check(roll.get("recover_on_travel_block", false) and roll.get("type") == "lunge" and is_equal_approx(float(roll.get("recover", 0.0)), 1.1),
		"E09 uses the authored heavy roll and its full recovery")
	if roll.is_empty():
		return
	var arena := Node2D.new()
	harness.root.add_child(arena)
	var target := FIXTURES.Target.new()
	arena.add_child(target)
	target.add_to_group("player")
	for sign_value: int in [-1, 1]:
		var bound := 3350.0 if sign_value < 0 else 3627.2
		for move_id: String in ["heavy_roll", "other_lunge"]:
			var actor := FIXTURES.make_enemy(arena, "lunge")
			actor.active_attack = roll.duplicate(true)
			actor.active_attack.id = move_id
			if move_id == "other_lunge":
				actor.active_attack.erase("recover_on_travel_block")
			actor.direction = sign_value
			actor.attack_direction = sign_value
			actor.spawn_position = Vector2(3530, 0)
			actor.leash_radius = 180.0
			actor.position.x = bound - 3.41 * sign_value
			actor.state_timer = .2116666667
			actor.set_platform_movement_bounds(3350.0, 3627.2)
			target.position = Vector2(bound + 48.0 * sign_value, 0)
			target.hits = 0
			actor._update_active(1.0 / 60.0)
			harness.check(is_equal_approx(actor.position.x, bound) and actor.state == "active" and target.hits == 1,
				"E09 last partial roll step at either bank retains its swept hit")
			actor._update_active(1.0 / 60.0)
			if move_id == "heavy_roll":
				harness.check(actor.state == "recover" and is_equal_approx(actor.state_timer, 1.1) and target.hits == 1,
					"E09 roll first blocked step starts full recovery without a duplicate wound")
			else:
				harness.check(actor.state == "active", "an unrelated lunge at the same bank is not canceled")
			actor.free()
	arena.free()


static func _check_tongue_larva_edge_burrow(harness: SceneTree) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	var larva: Dictionary = {}
	for trial: Dictionary in data.get("optional_challenges", []):
		if trial.get("id") != "ch06_bell_tongue_trial":
			continue
		for foe: Dictionary in trial.get("enemies", []):
			if foe.get("id") == "CH06_N2":
				larva = foe
				break
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var burrow: Dictionary = {}
	for attack: Dictionary in profiles.get("echo_moss_larva", {}).get("attacks", []):
		if attack.get("id") == "echo_larva_burrow":
			burrow = attack
			break
	harness.check(larva.get("kind") == "echo_moss_larva" and burrow.get("type") == "lunge" and burrow.get("recover_on_travel_block", false),
		"tongue trial keeps its real larva and authored burrow")
	if larva.is_empty() or burrow.is_empty():
		return
	var stage := Node2D.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	target.position = Vector2(2905.2, 0)
	var cap := 2857.2
	for move_id: String in ["echo_larva_burrow", "other_lunge"]:
		var actor := FIXTURES.make_enemy(stage, "lunge")
		actor.active_attack = burrow.duplicate(true)
		actor.active_attack.id = move_id
		if move_id == "other_lunge":
			actor.active_attack.erase("recover_on_travel_block")
		actor.direction = 1
		actor.attack_direction = 1
		actor.position.x = cap - 2.59
		actor.spawn_position = Vector2(2760, 0)
		actor.leash_radius = 200.0
		actor.state_timer = .15
		actor.set_platform_movement_bounds(2540.0, cap)
		target.hits = 0
		actor._update_active(1.0 / 60.0)
		harness.check(is_equal_approx(actor.position.x, cap) and actor.state == "active" and target.hits == 1,
			"tongue larva can still hit on the last real swept step")
		actor._update_active(1.0 / 60.0)
		if move_id == "echo_larva_burrow":
			harness.check(actor.state == "recover" and is_equal_approx(actor.state_timer, float(burrow.recover)) and target.hits == 1,
				"tongue larva recovers on its first blocked burrow step without a duplicate wound")
		else:
			harness.check(actor.state == "active", "the same barrier does not end unrelated attacks")
		actor.free()
	stage.free()


static func _check_crown_nook_roll_recovery(harness: SceneTree) -> void:
	# ISS-16 (#799): configure the real elite trial spawn via Enemy.configure(spec, "")
	# instead of bypassing profile synthesis with a raw species JSON lookup.
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
	var spec: Dictionary = {}
	for trial: Dictionary in chapter.get("optional_challenges", []):
		if trial.get("id") != "ch01_crown_nook_trial":
			continue
		for entry: Dictionary in trial.get("enemies", []):
			if entry.get("id") == "CH01_N1":
				spec = entry
				break
	harness.check(bool(spec.get("elite", false)) and spec.get("kind") == "corridor_heavy",
		"the Crown Nook elite still resolves to the corridor heavy species")
	if spec.is_empty():
		return
	var configured := FIXTURES.Enemy.new()
	configured.configure(spec, "")
	var roll: Dictionary = {}
	var elite_quake: Dictionary = {}
	for entry: Dictionary in configured.ai_commands:
		if entry.get("id") == "heavy_roll":
			roll = entry.duplicate(true)
		elif entry.get("id") == "heavy_elite_quake":
			elite_quake = entry.duplicate(true)
	var base_hp := int(spec.get("hp", 2))
	var base_damage := int(spec.get("damage", 1))
	harness.check(configured.is_elite and configured.hp > base_hp and configured.damage == base_damage + 1,
		"Crown Nook CH01_N1 synthesizes real elite stats via Enemy.configure")
	harness.check(not roll.is_empty() and roll.get("recover_on_travel_block", false) == true
		and int(roll.get("damage", 0)) == 2 and not elite_quake.is_empty(),
		"Crown Nook elite synthesizes boosted heavy_roll with travel-block recovery and elite quake")
	configured.free()
	if roll.is_empty():
		return
	var arena := Node2D.new()
	harness.root.add_child(arena)
	var target := FIXTURES.Target.new()
	arena.add_child(target)
	target.add_to_group("player")
	for sign_value: int in [-1, 1]:
		var actor := FIXTURES.Enemy.new()
		actor.configure(spec, "")
		arena.add_child(actor)
		actor.state = "active"
		actor.hurtbox_size = Vector2(20, 40)
		actor.hurtbox_offset = Vector2(0, -20)
		actor.motion_box_size = actor.hurtbox_size
		actor.motion_box_offset = actor.hurtbox_offset
		actor.active_attack = roll.duplicate(true)
		actor.attack_direction = sign_value
		actor.direction = sign_value
		actor.state_timer = .38
		actor.set_platform_movement_bounds(0.0, 80.0)
		var bound := 0.0 if sign_value < 0 else 80.0
		actor.position.x = bound - 1.43 * sign_value
		target.position = Vector2(bound + 48.0 * sign_value, 0.0)
		target.hits = 0
		actor._update_active(1.0 / 60.0)
		harness.check(is_equal_approx(actor.position.x, bound) and actor.state == "active" and target.hits == 1,
			"the trial heavy's last moving step still makes one real contact")
		actor._update_active(1.0 / 60.0)
		harness.check(actor.state == "recover" and is_equal_approx(actor.state_timer, 1.1) and actor.recovery_velocity_x == 0.0 and target.hits == 1,
			"the trial heavy recovers at its first blocked roll tick without a duplicate wound")
		actor.free()
	arena.free()


static func _check_page_combo_travel(harness: SceneTree, stage: Node2D, target: Node2D) -> void:
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch03_saltwhite_archive.json"))
	for id: String in ["E04", "E07", "E14"]:
		var spawn: Dictionary = {}
		for entry: Dictionary in chapter.get("enemy_spawns", []):
			if entry.get("id") == id:
				spawn = entry
				break
		var configured := FIXTURES.Enemy.new()
		configured.configure(spawn, "")
		var combo: Dictionary = {}
		var feint: Dictionary = {}
		var flurry: Dictionary = {}
		for attack: Dictionary in configured.ai_commands:
			match attack.get("id"):
				"page_combo": combo = attack
				"page_feint": feint = attack
				"page_elite_flurry": flurry = attack
		var recover := 1.15 if id == "E04" else 0.7
		harness.check(combo.get("recover_on_travel_block") == true and combo.get("recover") == recover, id + " inherits shared travel policy without changing recovery")
		harness.check(not feint.is_empty() and not feint.has("recover_on_travel_block"), id + " short feint unchanged")
		if id == "E04":
			harness.check(combo.get("start_cooldown") == 1.6, "opening cooldown remains authored")
		if id == "E14":
			harness.check(flurry.get("recover_on_travel_block") == true and is_equal_approx(float(flurry.get("recover", 0.0)), 0.8),
				"E14 elite flurry opts into shared blocked-travel recovery without shortening recovery")
		configured.free()
		if id == "E14" and not flurry.is_empty():
			for side: int in [-1, 1]:
				for at_edge: bool in [false, true]:
					var elite_actor := FIXTURES.make_enemy(stage, "combo")
					elite_actor.active_attack = flurry.duplicate(true)
					elite_actor.attack_direction = side
					elite_actor.direction = side
					elite_actor.combo_origin_direction = side
					elite_actor.state_timer = float(flurry.active)
					elite_actor.set_platform_movement_bounds(-80.0, 80.0)
					elite_actor.position.x = side * (80.0 if at_edge else 79.0)
					target.position = Vector2(side * 120.0, 0)
					target.hits = 0
					elite_actor._update_active(1.0 / 60.0)
					if not at_edge:
						harness.check(elite_actor.state == "active" and is_equal_approx(elite_actor.position.x, side * 80.0) and target.hits == 1,
							"E14 flurry final moving step keeps real contact")
						elite_actor._update_active(1.0 / 60.0)
					harness.check(elite_actor.state == "recover" and is_equal_approx(elite_actor.state_timer, 0.8) and elite_actor.recovery_velocity_x == 0.0 and target.hits == 1,
						"E14 flurry first blocked step keeps valid contact once and enters original 0.8s recovery")
					elite_actor.free()
			var open_flurry := FIXTURES.make_enemy(stage, "combo")
			open_flurry.active_attack = flurry.duplicate(true)
			open_flurry.attack_direction = 1
			open_flurry.combo_origin_direction = 1
			open_flurry.state_timer = float(flurry.active)
			target.hits = 0
			for tick: int in range(50):
				target.position = open_flurry.position + Vector2(60.0, 0.0)
				await harness.physics_frame
				if open_flurry.state == "active":
					open_flurry._update_active(1.0 / 60.0)
			harness.check(open_flurry.state == "recover" and is_equal_approx(open_flurry.position.x, 152.0) and target.hits > 1,
				"clear terrain preserves E14 flurry full distance and successive beats")
			open_flurry.free()
		if combo.is_empty():
			continue
		for side: int in [-1, 1]:
			for at_edge: bool in [false, true]:
				var actor := FIXTURES.make_enemy(stage, "combo")
				actor.active_attack = combo.duplicate(true)
				actor.attack_direction = side
				actor.direction = side
				actor.state_timer = float(combo.active)
				actor.set_platform_movement_bounds(-80.0, 80.0)
				actor.position.x = side * (80.0 if at_edge else 79.0)
				target.position = Vector2(side * 155.0, 0)
				target.hits = 0
				actor._update_active(1.0 / 60.0)
				if not at_edge:
					harness.check(actor.state == "active" and is_equal_approx(actor.position.x, side * 80.0) and target.hits == 1,
						id + " final moving step keeps real contact")
					actor._update_active(1.0 / 60.0)
				harness.check(actor.state == "recover" and is_equal_approx(actor.state_timer, recover) and actor.recovery_velocity_x == 0.0 and target.hits == 1,
					id + " first blocked step keeps valid contact once and enters original recovery")
				actor.free()
		if id != "E04":
			continue
		var open := FIXTURES.make_enemy(stage, "combo")
		open.active_attack = combo.duplicate(true)
		open.attack_direction = 1
		open.state_timer = float(combo.active)
		target.hits = 0
		for tick: int in range(34):
			target.position = open.position + Vector2(75.0, 0.0)
			await harness.physics_frame
			if open.state == "active":
				open._update_active(1.0 / 60.0)
		harness.check(open.state == "recover" and is_equal_approx(open.position.x, 96.25) and target.hits > 1,
			"clear terrain preserves full combo distance and successive valid beats")
		open.free()


static func _check_remaining_travel_block_moves(harness: SceneTree) -> void:
	var ch02: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json"))
	var ch03: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch03_saltwhite_archive.json"))
	var ch05: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch05_obsidian_pilgrim_road.json"))
	var ch06: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	var specs := [
		[ch02, "E03", false, "valve_roll", "lunge", 0.5, -1.0],
		[ch03, "E01", false, "book_burrow", "lunge", 0.85, -1.0],
		[ch05, "E07", false, "bellwheel_roll", "lunge", 1.2, 0.9],
		[ch05, "CH05_N2", true, "imp_flurry", "combo", 0.55, -1.0],
		[ch06, "E08", false, "minor_lances", "combo", 0.95, -1.0],
	]
	var arena := FIXTURES.MotionStage.new()
	harness.root.add_child(arena)
	var target := FIXTURES.Target.new()
	arena.add_child(target)
	target.add_to_group("player")
	for row: Array in specs:
		var chapter: Dictionary = row[0]
		var spawn_id: String = row[1]
		var in_trial: bool = row[2]
		var move_id: String = row[3]
		var move_type: String = row[4]
		var expected_recover: float = row[5]
		var expected_start_cd: float = row[6]
		var spawn: Dictionary = {}
		if in_trial:
			for trial: Dictionary in chapter.get("optional_challenges", []):
				for foe: Dictionary in trial.get("enemies", []):
					if foe.get("id") == spawn_id:
						spawn = foe
						break
		else:
			for foe: Dictionary in chapter.get("enemy_spawns", []):
				if foe.get("id") == spawn_id:
					spawn = foe
					break
		var configured := FIXTURES.Enemy.new()
		configured.configure(spawn, "")
		var move: Dictionary = {}
		var retreat: Dictionary = {}
		for attack: Dictionary in configured.ai_commands:
			if attack.get("id") == move_id:
				move = attack
			elif attack.get("id") == "imp_retreat":
				retreat = attack
		harness.check(move.get("recover_on_travel_block") == true and is_equal_approx(float(move.get("recover", 0.0)), expected_recover),
			spawn_id + " " + move_id + " enables blocked-travel recovery while preserving authored recover duration")
		if expected_start_cd >= 0.0:
			harness.check(is_equal_approx(float(move.get("start_cooldown", -1.0)), expected_start_cd),
				spawn_id + " " + move_id + " preserves room start_cooldown alongside inherited travel policy")
		if move_id == "imp_flurry":
			harness.check(not retreat.is_empty() and not retreat.has("recover_on_travel_block"),
				"imp_retreat keeps wall-adjacent counter window without blocked-travel cancellation")
		configured.free()
		if move.is_empty():
			continue
		for side: int in [-1, 1]:
			for at_edge: bool in [false, true]:
				var actor := FIXTURES.make_enemy(arena, move_type)
				actor.active_attack = move.duplicate(true)
				actor.attack_direction = side
				actor.direction = side
				actor.combo_origin_direction = side
				actor.state_timer = float(move.active)
				actor.set_platform_movement_bounds(-80.0, 80.0)
				actor.position.x = side * (80.0 if at_edge else 79.0)
				target.position = Vector2(side * 120.0, 0.0)
				target.hits = 0
				actor._update_active(1.0 / 60.0)
				if not at_edge:
					harness.check(actor.state == "active" and is_equal_approx(actor.position.x, side * 80.0) and target.hits == 1,
						spawn_id + " " + move_id + " final partial step keeps swept contact")
					actor._update_active(1.0 / 60.0)
				harness.check(actor.state == "recover" and is_equal_approx(actor.state_timer, expected_recover)
					and actor.recovery_velocity_x == 0.0 and target.hits == 1,
					spawn_id + " " + move_id + " first blocked step enters full recovery without duplicate hit")
				actor.free()
	arena.free()


static func _check_minor_blink_motion(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	target.collision_layer = 1
	var player_col := CollisionShape2D.new()
	var player_box := RectangleShape2D.new()
	player_box.size = Vector2(34, 84)
	player_col.shape = player_box
	player_col.position.y = -42
	target.add_child(player_col)
	await harness.physics_frame
	await harness.physics_frame

	for pair: Array in [["phase_censor", "censor_blink", 115.0], ["delayed_shadow", "shadow_blink", 135.0]]:
		var actor := FIXTURES.Enemy.new()
		actor.configure({"id": "blink_pass_" + String(pair[0]), "kind": pair[0], "hp": 6}, "")
		stage.add_child(actor)
		actor.hurtbox_size = Vector2(30, 44)
		actor.hurtbox_offset = Vector2(0, -22)
		actor.global_position = Vector2(500, 300)
		actor.spawn_position = Vector2(500, 300)
		actor.leash_radius = 300.0
		actor.set_platform_movement_bounds(200.0, 800.0)
		var cmd: Dictionary = actor.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == pair[1])[0]
		actor.attack_direction = 1
		actor.direction = 1
		actor.attack_target = Vector2(730, 260)
		target.global_position = Vector2(560, 320)
		await harness.physics_frame
		actor._spawn_command_effects(cmd, false)
		var expected_x: float = 730.0 - float(pair[2])
		harness.check(is_equal_approx(actor.global_position.x, expected_x),
			String(pair[1]) + " crosses player collider without mid-path truncation")
		actor._cancel_attack_effects()
		actor.free()

	var wall := StaticBody2D.new()
	var wall_col := CollisionShape2D.new()
	var wall_box := RectangleShape2D.new()
	wall_box.size = Vector2(16, 200)
	wall_col.shape = wall_box
	wall.add_child(wall_col)
	wall.position = Vector2(560, 300)
	stage.add_child(wall)
	await harness.physics_frame
	await harness.physics_frame
	var blocked := FIXTURES.Enemy.new()
	blocked.configure({"id": "blink_wall_probe", "kind": "phase_censor", "hp": 6}, "")
	stage.add_child(blocked)
	blocked.hurtbox_size = Vector2(30, 44)
	blocked.hurtbox_offset = Vector2(0, -22)
	blocked.global_position = Vector2(500, 300)
	blocked.spawn_position = Vector2(500, 300)
	blocked.leash_radius = 300.0
	blocked.set_platform_movement_bounds(200.0, 800.0)
	var censor_cmd: Dictionary = blocked.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "censor_blink")[0]
	blocked.attack_direction = 1
	blocked.attack_target = Vector2(730, 260)
	blocked._spawn_command_effects(censor_cmd, false)
	harness.check(blocked.global_position.x < 550.0, "solid terrain still blocks minor enemy blink")
	blocked._cancel_attack_effects()
	blocked.free()
	wall.free()
	await harness.physics_frame

	var ch06: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	var e07_spec: Dictionary = ch06.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E07")[0]
	var shadow := FIXTURES.Enemy.new()
	shadow.configure(e07_spec, "")
	stage.add_child(shadow)
	shadow.hurtbox_size = Vector2(30, 44)
	shadow.hurtbox_offset = Vector2(0, -22)
	shadow.spawn_position = Vector2(2270, 2478)
	shadow.global_position = Vector2(2270, 2478)
	shadow.set_platform_movement_bounds(2194.0, 2346.0)
	var shadow_cmd: Dictionary = shadow.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "shadow_blink")[0]
	for side: int in [-1, 1]:
		shadow.global_position = Vector2(2270, 2478)
		shadow.attack_direction = side
		shadow.direction = side
		shadow.attack_target = Vector2(2270.0 - side * 80.0, 2478.0)
		target.global_position = Vector2(2270.0, 2520.0)
		shadow._spawn_command_effects(shadow_cmd, false)
		harness.check(shadow.global_position.x >= 2180.0 - 0.01 and shadow.global_position.x <= 2360.0 + 0.01,
			"Ch6 E07 shadow_blink clamps inside leash movement_limits [2180, 2360]")
		harness.check(not shadow._should_return_to_spawn(target, 300.0),
			"Ch6 E07 shadow_blink never leaves leash territory and abandons combat")
		shadow._cancel_attack_effects()

	shadow.global_position = Vector2(2270, 2478)
	shadow.spawn_position = Vector2(2270, 2478)
	shadow.leash_radius = 300.0
	shadow.set_platform_movement_bounds(1900.0, 2700.0)
	shadow.attack_direction = -1
	shadow.direction = -1
	shadow.attack_target = Vector2(2150, 2460)
	target.global_position = Vector2(2460, 2500)
	shadow._spawn_command_effects(shadow_cmd, false)
	harness.check(is_equal_approx(shadow.global_position.x, 2285.0), "shadow_blink reaches committed landing spot")
	harness.check(shadow.attack_direction == -1 and shadow.direction == -1,
		"blink syncs both attack_direction and direction to committed attack_target, not live swapped player")
	var shots: Array[Node] = []
	for effect in shadow.owned_attack_effects:
		if is_instance_valid(effect):
			shots.append(effect)
	harness.check(shots.size() == 1, "blink emits one follow-up projectile")
	if shots.size() == 1:
		var shot: Node2D = shots[0]
		harness.check(is_equal_approx(shot.position.x, shadow.global_position.x + shadow.attack_direction * 20.0)
			and signf(shot.velocity.x) == float(shadow.attack_direction),
			"blink projectile leaves the forward muzzle along the committed facing without shooting backwards through self")
	shadow._cancel_attack_effects()
	shadow.free()
	stage.free()


class CenserTarget extends CharacterBody2D:
	var hp := 10
	var snare_seconds := 0.0
	var snare_count := 0

	func take_damage(amount: int, _point: Vector2, _blockable: bool) -> bool:
		hp -= amount
		return true

	func apply_snare(seconds: float) -> void:
		snare_seconds = seconds
		snare_count += 1


static func _check_censer_rain_receipts(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := CenserTarget.new()
	stage.add_child(target)
	var censer := FIXTURES.Enemy.new()
	censer.configure({"id": "censer_rain_receipt", "kind": "rain_censer_mote", "hp": 5}, "")
	stage.add_child(censer)
	censer.attack_direction = 1
	censer.attack_target = Vector2(250, 40)
	var rain: Dictionary = {}
	var cloud: Dictionary = {}
	for move: Dictionary in censer.ai_commands:
		if move.get("id") == "censer_rain":
			rain = move
		elif move.get("id") == "censer_cloud":
			cloud = move
	censer._spawn_command_effects(rain, false)
	var shots := censer.owned_attack_effects.duplicate()
	harness.check(shots.size() == 4, "censer rain still fires four shots")
	if shots.size() != 4:
		stage.queue_free()
		return
	harness.check(shots[0].velocity != shots[1].velocity
		and is_equal_approx(shots[0].gravity, 130.0), "censer rain retains spread and fall arc")
	shots[0]._apply_player_contact(target, shots[0].position)
	harness.check(target.hp == 9 and target.snare_count == 1
		and is_equal_approx(target.snare_seconds, 0.55), "first rain wound still inflicts the authored slow")
	shots[1]._apply_player_contact(target, shots[1].position)
	harness.check(target.hp == 9 and target.snare_count == 1 and not shots[1].hit_player,
		"same-rain sibling does not wound or restart the slow")
	var before_later := censer.owned_attack_effects.size()
	censer._spawn_command_effects(rain, false)
	var next := censer.owned_attack_effects.slice(before_later)
	harness.check(next.size() == 4, "next rain still fires four shots")
	if next.size() == 4:
		var hp_before := target.hp
		next[0]._apply_player_contact(target, next[0].position)
		harness.check(target.hp == hp_before - 1, "next rain release can still wound")
	var before_pool := censer.owned_attack_effects.size()
	censer._spawn_command_effects(cloud, false)
	var pools := censer.owned_attack_effects.slice(before_pool)
	harness.check(pools.size() == 1, "the separate censer pool still appears")
	if pools.size() == 1:
		var hp_before := target.hp
		pools[0]._apply_player_contact(target, pools[0].position)
		harness.check(pools[0].effect_kind == "pool" and pools[0].shared_wound_receipt.is_empty()
			and target.hp == hp_before - 1, "censer pool is independent of rain wounds")
	stage.queue_free()


static func _check_sentinel_ring_release_wound(harness: SceneTree) -> void:
	var stage := Node2D.new()
	harness.root.add_child(stage)
	var enemy := FIXTURES.make_enemy(stage, "nova")
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var ring: Dictionary = catalog.echo_thorn_sentinel.attacks[0]
	enemy._spawn_command_effects(ring, false)
	var first_release := enemy.owned_attack_effects.duplicate()
	harness.check(first_release.size() == 10, "Spaced Thorn Sentinel still emits exactly ten spokes")
	if first_release.size() == 10:
		target.reject_next = true
		harness.check(not first_release[0]._apply_player_contact(target, Vector2.ZERO) and target.hp == 20,
			"rejected ring contact spends no wound")
		harness.check(first_release[1]._apply_player_contact(target, Vector2.ZERO) and target.hp == 19,
			"the first accepted thorn spoke deals its authored wound")
		harness.check(not first_release[2]._apply_player_contact(target, Vector2.ZERO) and target.hp == 19,
			"a trailing spoke from the same release cannot wound again")
		enemy._spawn_command_effects(ring, false)
		var next_release = enemy.owned_attack_effects[10]
		var before_next := target.hp
		harness.check(next_release._apply_player_contact(target, Vector2.ZERO) and target.hp == before_next - 1,
			"the next independent ring can wound again")
	var control: Dictionary = catalog.isotope_lumen.attacks[0]
	enemy._spawn_command_effects(control, false)
	var unrelated = enemy.owned_attack_effects.back()
	harness.check(unrelated.shared_wound_receipt.is_empty(), "unrelated light nova keeps its existing receipt policy")
	stage.free()

static func _check_sentinel_wall_release_wound(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var sentinel := FIXTURES.Enemy.new()
	sentinel.configure({"id": "thorn_wall_receipt", "kind": "thorn_sentinel", "hp": 10}, "")
	stage.add_child(sentinel)
	sentinel.attack_direction = -1
	var wall: Dictionary = {}
	var ring: Dictionary = {}
	for move: Dictionary in sentinel.ai_commands:
		if move.get("id") == "thorn_wall": wall = move
		if move.get("id") == "thorn_ring": ring = move
	sentinel._spawn_command_effects(wall, true)
	var roots := sentinel.owned_attack_effects.duplicate()
	harness.check(roots.size() == 3, "thorn wall keeps its three announced eruptions")
	if roots.size() == 3:
		harness.check(roots[0].effect_kind == "eruption" and roots[1].effect_kind == "eruption"
			and roots[2].effect_kind == "eruption" and is_equal_approx(roots[0].arm_delay, 1.25)
			and is_equal_approx(roots[1].arm_delay - roots[0].arm_delay, 0.12)
			and is_equal_approx(roots[2].arm_delay - roots[1].arm_delay, 0.12)
			and is_equal_approx(roots[0].global_position.x - roots[1].global_position.x, 90.0)
			and is_equal_approx(roots[1].global_position.x - roots[2].global_position.x, 90.0)
			and not roots[0].get_meta("blockable", true),
			"thorn wall keeps spacing, staggered warnings and unblockable contact")
		target.reject_next = true
		harness.check(not roots[0]._apply_player_contact(target, roots[0].position) and target.hp == 20,
			"rejected root contact spends no wound")
		harness.check(roots[0]._apply_player_contact(target, roots[0].position) and target.hp == 19,
			"first accepted root still deals its authored wound")
		var second_hit: bool = roots[1]._apply_player_contact(target, roots[1].position)
		var third_hit: bool = roots[2]._apply_player_contact(target, roots[2].position)
		harness.check(not second_hit and not third_hit and target.hp == 19,
			"knockback into sibling roots in one wall cannot wound again")
	var before_next := sentinel.owned_attack_effects.size()
	sentinel._spawn_command_effects(wall, true)
	var later := sentinel.owned_attack_effects.slice(before_next)
	var hp_before_next := target.hp
	harness.check(later.size() == 3 and later[0]._apply_player_contact(target, later[0].position) and target.hp == hp_before_next - 1,
		"an independent next thorn wall can still wound")
	var before_ring := sentinel.owned_attack_effects.size()
	sentinel._spawn_command_effects(ring, false)
	var shots := sentinel.owned_attack_effects.slice(before_ring)
	var hp_before_ring := target.hp
	harness.check(shots.size() == 6 and shots[0]._apply_player_contact(target, shots[0].position)
		and target.hp == hp_before_ring - 1,
		"a new ring can wound independently after the root wall")
	harness.check(shots.size() == 6 and not shots[1]._apply_player_contact(target, shots[1].position)
		and target.hp == hp_before_ring - 1,
		"the ring's own receipt still prevents another wound from a sibling shot")
	stage.free()


static func _check_lutist_pool_receipts(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := CenserTarget.new()
	stage.add_child(target)
	var lutist := FIXTURES.Enemy.new()
	lutist.configure({"id": "lutist_pool_receipt", "kind": "pollen_lutist", "hp": 8}, "")
	stage.add_child(lutist)
	lutist.attack_direction = 1
	lutist.attack_target = Vector2(250, 40)
	var spots: Dictionary = {}
	var arcs: Dictionary = {}
	for move: Dictionary in lutist.ai_commands:
		if move.get("id") == "pollen_spots":
			spots = move
		elif move.get("id") == "pollen_arcs":
			arcs = move
	lutist._spawn_command_effects(spots, true)
	var pools := lutist.owned_attack_effects.duplicate()
	harness.check(pools.size() == 2, "lutist still spawns both announced pools")
	if pools.size() != 2:
		stage.queue_free()
		return
	harness.check(pools[0].effect_kind == "pool" and pools[1].effect_kind == "pool"
		and is_equal_approx(absf(pools[1].global_position.x-pools[0].global_position.x), 105.0)
		and is_equal_approx(pools[0].arm_delay, 1.65)
		and not pools[0].get_meta("blockable", true),
		"pollen spacing, warning and non-blockable behavior are unchanged")
	pools[0]._apply_player_contact(target, pools[0].position)
	harness.check(target.hp == 9, "first pool wound still counts")
	pools[1]._apply_player_contact(target, pools[1].position)
	harness.check(target.hp == 9 and not pools[1].hit_player, "one release cannot wound again in sibling pool")
	var previous := lutist.owned_attack_effects.size()
	lutist._spawn_command_effects(spots, true)
	var later := lutist.owned_attack_effects.slice(previous)
	var before := target.hp
	if later.size() == 2:
		later[1]._apply_player_contact(target, later[1].position)
	harness.check(later.size() == 2 and target.hp == before-1, "a later pool release still wounds independently")
	previous = lutist.owned_attack_effects.size()
	lutist._spawn_command_effects(arcs, false)
	var fan := lutist.owned_attack_effects.slice(previous)
	harness.check(fan.size() == 4
		and fan.all(func(shot: Node) -> bool: return shot.effect_kind == "projectile" and shot.get_meta("blockable", false))
		and fan[0].velocity != fan[3].velocity,
		"independent pollen fan still fires four blockable spread shots")
	before = target.hp
	if fan.size() == 4:
		fan[0]._apply_player_contact(target, fan[0].position)
	harness.check(fan.size() == 4 and target.hp == before - 1,
		"a pollen fan can pay its first wound after the preceding pools")
	stage.queue_free()

static func _check_ordinary_thorn_ring_release_wound(harness: SceneTree) -> void:
	var stage := Node2D.new()
	harness.root.add_child(stage)
	var sentinel := FIXTURES.Enemy.new()
	sentinel.configure({"kind":"thorn_sentinel", "hp":10}, "")
	stage.add_child(sentinel)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var ring: Dictionary = sentinel.ai_commands[0]
	sentinel._spawn_command_effects(ring, false)
	var shots := sentinel.owned_attack_effects.duplicate()
	harness.check(ring.id == "thorn_ring" and shots.size() == 6,
		"ordinary Thorn Sentinel retains six spikes")
	if shots.size() == 6:
		target.reject_next = true
		harness.check(not shots[0]._apply_player_contact(target, Vector2.ZERO) and target.hp == 20,
			"the ordinary ring does not spend its wound on rejected contact")
		harness.check(shots[0]._apply_player_contact(target, Vector2.ZERO) and target.hp == 19,
			"the ordinary ring's first spoke retains its authored damage")
		harness.check(not shots[1]._apply_player_contact(target, Vector2.ZERO) and target.hp == 19,
			"an opposing spoke of the same ordinary ring cannot wound again")
		sentinel._spawn_command_effects(ring, false)
		var before_next := target.hp
		harness.check(sentinel.owned_attack_effects.size() == 12 and sentinel.owned_attack_effects[6]._apply_player_contact(target, Vector2.ZERO) and target.hp == before_next - 1,
			"the next ordinary ring can still wound")
	stage.free()

static func _check_mirror_chariot_pool_receipts(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://data/demo_ch05_obsidian_pilgrim_road.json"))
	var actor := FIXTURES.Enemy.new()
	var guard_spec: Dictionary = {}
	for spec: Dictionary in chapter.get("enemy_spawns", []):
		if spec.get("id") == "E13":
			guard_spec = spec
			break
	harness.check(not guard_spec.is_empty(), "mirror approach has the authored E13 chariot")
	if guard_spec.is_empty():
		actor.free()
		stage.queue_free()
		return
	actor.configure(guard_spec, "")
	stage.add_child(actor)
	actor.attack_target = Vector2(250, 40)
	actor.attack_direction = -1
	var caltrops: Dictionary = {}
	for move: Dictionary in actor.ai_commands:
		if move.get("id") == "chariot_caltrops":
			caltrops = move
			break
	harness.check(not caltrops.is_empty(), "E13 keeps its own caltrop command")
	if caltrops.is_empty():
		stage.queue_free()
		return
	actor._spawn_command_effects(caltrops, true)
	var first := actor.owned_attack_effects.duplicate()
	harness.check(first.size() == 3, "mirror chariot still spawns all three pools")
	if first.size() != 3:
		stage.queue_free()
		return
	var all_announced := true
	for pool: Node in first:
		all_announced = (all_announced and pool.effect_kind == "pool"
			and not pool.get_meta("blockable", true) and is_equal_approx(pool.arm_delay, 1.6))
	harness.check(all_announced
		and is_equal_approx(first[1].position.x - first[0].position.x, 90.0)
		and is_equal_approx(first[2].position.x - first[1].position.x, 90.0),
		"caltrop warning, gaps and unblockability are unchanged")
	target.reject_next = true
	harness.check(not first[2]._apply_player_contact(target, first[2].position),
		"an invulnerable contact does not spend the caltrop wound")
	harness.check(first[1]._apply_player_contact(target, first[1].position) and target.hp == 19,
		"center pool keeps the first wound")
	harness.check(not first[0]._apply_player_contact(target, first[0].position)
		and target.hp == 19 and not first[0].hit_player,
		"knockback into the adjacent pool cannot wound again within the same release")
	var hp_before_next := target.hp
	actor._spawn_command_effects(caltrops, true)
	var next := actor.owned_attack_effects.slice(first.size())
	harness.check(next.size() == 3 and next[0]._apply_player_contact(target, next[0].position)
		and target.hp == hp_before_next - 1, "the next E13 release can wound independently")
	stage.queue_free()
