extends RefCounted
## Ground vault policy, ceiling clip, wall descent, runway, and physical landing checks.
const FIXTURES := preload("res://scripts/enemy_attack_motion_fixture.gd")


static func run(harness: SceneTree) -> void:
	_check_room_vault_motion_policy(harness)
	await _check_ceiling_clipped_vault(harness)
	await _check_vault_wall_descent(harness)
	await _check_physical_vault_recovery(harness)
	_check_diver_landing_facing(harness)
	_check_vault_min_runway(harness)
	await _check_vault_sweep_passes_real_player_body(harness)
	await _check_vault_policies_and_landing(harness)


static func _check_room_vault_motion_policy(harness: SceneTree) -> void:
	const ART = preload("res://scripts/hand_drawn_assets.gd")
	const LIFECYCLE = preload("res://scripts/enemy_lifecycle.gd")
	var chapter = ART.manifest("res://data/demo_ch04_broken_string_greenhouse.json")
	var placed: Dictionary = {}
	for spawn in chapter.get("enemy_spawns", []):
		if spawn.get("id") == "E11":
			placed = spawn
			break
	harness.check(placed.get("kind") == "root_cage_hunter", "loads authored E11 room override")
	var actor := FIXTURES.Enemy.new()
	actor.configure(placed, "", false)
	var close_attack: Dictionary = {}
	var net: Dictionary = {}
	for command in actor.ai_commands:
		if command.get("id") == "cage_snap":
			close_attack = command
		if command.get("id") == "cage_net":
			net = command
	harness.check(close_attack.get("type") == "melee" and not close_attack.has("min_runway")
		and is_equal_approx(float(close_attack.get("recover", 0.0)), 1.2)
		and is_equal_approx(float(close_attack.get("start_cooldown", 0.0)), 1.5),
		"E11 uses a planted close strike in its fenced pocket and retains the 1.2s recovery")
	harness.check(is_equal_approx(float(net.get("min_range", 0.0)), 110.0)
		and is_equal_approx(float(net.get("recover", 0.0)), 1.1),
		"E11 retains its spaced net and authored recovery")
	var overrides := [
		{"id": "cage_pounce", "type": "vault", "land_on_rise_block": false, "min_runway": 0, "face_after_landing": -1.0, "face_after_landing_min_dx": 0},
		{"id": "cage_pounce", "type": "lunge"},
		{"id": "another_vault", "type": "vault"},
		{"id": "clapper_fall", "type": "dive", "shallow_underside_release": false},
	]
	var species_source := [
		{"id": "cage_pounce", "type": "vault", "land_on_rise_block": true, "min_runway": 40, "face_after_landing": 0.25, "face_after_landing_min_dx": 14},
		{"id": "clapper_fall", "type": "dive", "shallow_underside_release": true},
	]
	var result := LIFECYCLE.inherit_species_motion_policy(overrides, species_source)
	harness.check(result == overrides, "explicit opt-out and unrelated moves are unaffected")
	var inherit_probe := LIFECYCLE.inherit_species_motion_policy(
		[{"id": "cage_pounce", "type": "vault", "recover": 1.2}, {"id": "clapper_fall", "type": "dive", "recover": 1.15}],
		species_source)
	harness.check(is_equal_approx(float(inherit_probe[0].get("face_after_landing", -1.0)), 0.25)
		and is_equal_approx(float(inherit_probe[0].get("face_after_landing_min_dx", 0.0)), 14.0)
		and inherit_probe[1].get("shallow_underside_release") == true,
		"room attack inheritance copies face_after_landing, face_after_landing_min_dx and shallow_underside_release")
	actor.vault_rise_blocked = true
	actor.vault_rise_landed = true
	actor.vault_needs_ground_landing = true
	actor.reset_for_respawn()
	harness.check(not actor.vault_rise_blocked and not actor.vault_rise_landed and not actor.vault_needs_ground_landing,
		"respawn resets vault landing flags")
	actor.free()


static func _check_ceiling_clipped_vault(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.position = Vector2(48, 300)
	target.add_to_group("player")
	var node := FIXTURES.make_enemy(stage, "vault")
	node.global_position = Vector2(0, 300)
	node.attack_start_position = node.global_position
	node.platform_min_x = -200
	node.platform_max_x = 0
	node.active_attack.merge({"land_on_rise_block": true, "lunge_speed": 290, "offset": 48, "jump_height": 100}, true)
	var roof := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var roof_shape := RectangleShape2D.new()
	roof_shape.size = Vector2(240, 12)
	collider.shape = roof_shape
	roof.add_child(collider)
	roof.position = Vector2(0, node.get_motion_rect().position.y - 12)
	stage.add_child(roof)
	await harness.physics_frame
	await harness.process_frame
	for step in range(9):
		node._update_active(1.0 / 60.0)
	harness.check(node.vault_rise_blocked and node.state == "active" and is_equal_approx(node.position.y, 300.0),
		"an obstructed rise settles to its launch level early without ending the active phase")
	harness.check(target.hits == 0, "a ceiling cannot move vault damage before its authored contact window")
	for step in range(52):
		node._update_active(1.0 / 60.0)
	harness.check(target.hits == 1 and node.state == "recover", "a landed vault still delivers one allowed hit and enters recovery")
	node.free()
	roof.free()
	target.remove_from_group("player")
	var open := FIXTURES.make_enemy(stage, "vault")
	open.global_position = Vector2(0, 300)
	open.attack_start_position = open.global_position
	open.platform_min_x = -200
	open.platform_max_x = 0
	open.active_attack.merge({"land_on_rise_block": true, "lunge_speed": 290, "jump_height": 100}, true)
	for step in range(15):
		open._update_active(1.0 / 60.0)
	harness.check(not open.vault_rise_blocked and open.position.y < 250.0 and is_zero_approx(open.position.x),
		"a horizontal patrol limit alone still preserves the authored arc")
	stage.free()


static func _check_vault_wall_descent(harness: SceneTree) -> void:
	for side: int in [-1, 1]:
		for has_floor: bool in [false, true]:
			var stage := FIXTURES.MotionStage.new()
			harness.root.add_child(stage)
			var wall := StaticBody2D.new()
			var collider := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(8, 160)
			collider.shape = box
			wall.add_child(collider)
			stage.add_child(wall)
			wall.position = Vector2(side * 39, 240)
			if has_floor:
				var floor_body := StaticBody2D.new()
				var floor_shape := CollisionShape2D.new()
				var slab := RectangleShape2D.new()
				slab.size = Vector2(110, 12)
				floor_shape.shape = slab
				floor_body.add_child(floor_shape)
				stage.add_child(floor_body)
				floor_body.position = Vector2(0, 266)
			await harness.physics_frame
			await harness.process_frame
			var node := FIXTURES.make_enemy(stage, "vault")
			node.position = Vector2(0, 200)
			node.attack_start_position = Vector2(0, 300)
			node.platform_min_x = -200
			node.platform_max_x = 200
			node.attack_direction = side
			node.attack_elapsed = .5
			node.state_timer = .5
			node.active_attack.merge({"land_on_rise_block": true, "lunge_speed": 290, "jump_height": 100}, true)
			var max_drop := 0.0
			for step in range(31):
				var old_y := node.position.y
				node._update_active(1.0 / 60.0)
				max_drop = maxf(max_drop, node.position.y - old_y)
				if node.state != "active":
					break
			harness.check(absf(node.position.x) < 37, "descending vault remains behind both rock sides")
			harness.check(max_drop < 6.0, "descending vault has no recovery-frame snap")
			if has_floor:
				harness.check(node.position.y > 250 and node.position.y <= 261, "descending vault settles onto a real floor without tunneling")
			else:
				harness.check(is_equal_approx(node.position.y, 300.0) and node.state == "recover", "wall alone cannot hold an opt-in vault in the air")
			stage.free()


static func _check_physical_vault_recovery(harness: SceneTree) -> void:
	for interrupted: bool in [false, true]:
		for upper_floor: bool in [false, true]:
			var stage := FIXTURES.MotionStage.new()
			harness.root.add_child(stage)
			var floor_body := StaticBody2D.new()
			var floor_shape := CollisionShape2D.new()
			var slab := RectangleShape2D.new()
			slab.size = Vector2(320, 12)
			floor_shape.shape = slab
			floor_body.add_child(floor_shape)
			stage.add_child(floor_body)
			var floor_y := 268.0 if upper_floor else 340.0
			floor_body.position = Vector2(0, floor_y + 6)
			var node := FIXTURES.make_enemy(stage, "vault")
			node.locomotion = "ground"
			node.position = Vector2(0, 200)
			node.attack_start_position = Vector2(0, 300)
			node.attack_elapsed = .5
			node.state_timer = .5
			node.active_attack.merge({"land_on_rise_block": true, "lunge_speed": 0, "jump_height": 100,
				"active": 1.0, "recover": .50}, true)
			node.ground_body = preload("res://scripts/enemy_ground_body.gd").new()
			node.ground_body.setup(Vector2(28, 40), 40.0)
			node.motion_box_size = Vector2(28, 40)
			node.motion_box_offset = Vector2(0, 20)
			node.add_child(node.ground_body)
			node.ground_body.global_position = node.global_position + node.ground_body.feet_offset
			await harness.physics_frame
			await harness.process_frame
			node._update_active(1.0 / 60.0)
			harness.check(node.vault_needs_ground_landing, "vault remembers it is physically airborne")
			if interrupted:
				node.take_hit(1, 1)
				harness.check(node.active_attack.is_empty() and node.vault_needs_ground_landing,
					"an interruption clears the attack, not the landing")
			else:
				for step in range(31):
					if node.state != "active":
						break
					node._update_active(1.0 / 60.0)
				harness.check(node.state == "recover" and is_equal_approx(node.state_timer, .50),
					"vault landing does not delay or restart the recovery timer")
			var max_drop := 0.0
			for step in range(42):
				await harness.physics_frame
				var old := node.global_position
				node._apply_step_locomotion(1.0 / 60.0, null, null, old, true, false)
				max_drop = maxf(max_drop, node.position.y - old.y)
				if node.ground_body.is_on_floor():
					break
			harness.check(max_drop <= 8.2, "vault recovery vertical motion is bounded")
			harness.check(node.ground_body.is_on_floor() and absf(node.position.y - (floor_y - 40)) < .25,
				"actual ground body settles on the first real support")
			stage.free()


static func _check_diver_landing_facing(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	var node := FIXTURES.Enemy.new()
	node.configure({"id": "diver_landing_probe", "kind": "rust_diver", "hp": 10}, "")
	stage.add_child(node)
	var vault: Dictionary = node.ai_commands[0]
	harness.check(vault.id == "diver_vault" and is_equal_approx(float(vault.recover), .85),
		"rust diver uses its authored vault and original full punish window")
	node.state = "recover"
	node.attack_recovery = true
	node.active_attack = vault
	node.direction = 1
	node.attack_direction = 1
	node.state_timer = float(vault.recover)
	target.position = Vector2(-18, 40)
	for i in 14:
		node._update_recover(1.0 / 60.0)
	harness.check(node.direction == 1, "rust diver keeps its landing plant")
	target.position.x = -13.0
	for i in 4:
		node._update_recover(1.0 / 60.0)
	harness.check(node.direction == 1, "rust diver does not flip in the centre-line dead zone")
	target.position.x = 18.0
	node._update_recover(1.0 / 60.0)
	harness.check(node.direction == 1, "rust diver does not flip for a player already in front")
	target.position.x = -18.0
	node._update_recover(1.0 / 60.0)
	harness.check(node.state == "recover" and node.direction == -1 and node.attack_direction == 1,
		"rust diver visually turns toward the crossed player without retargeting its committed swing")
	target.position.x = 25.0
	for i in 30:
		node._update_recover(1.0 / 60.0)
	harness.check(node.direction == -1 and node.state == "recover" and target.hits == 0,
		"no flip spam, damage or premature follow-up inside the punish window")
	node._update_recover(1.0 / 60.0)
	harness.check(node.state != "recover" and node.completed_attack_count == 1 and target.hits == 0,
		"original recovery ends once without adding a hit")
	stage.free()


static func _check_vault_min_runway(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	var ch02: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json"))
	var ch04: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
	var e01: Dictionary = ch02.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E01")[0]
	var e10: Dictionary = ch02.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E10")[0]
	var e12: Dictionary = ch04.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E12")[0]

	var leech := FIXTURES.Enemy.new()
	leech.configure(e01, "")
	stage.add_child(leech)
	var leap: Dictionary = leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_leap")[0]
	var bite: Dictionary = leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_drain")[0]
	leech.set_platform_movement_bounds(992.0, 1100.0)
	leech.position = Vector2(1100.0, 840.0)
	leech.spawn_position = leech.position
	leech.direction = -1
	target.position = Vector2(1137.0, 880.0)
	harness.check(not leech._attack_can_reach_target(leap, target, true)
		and leech._attack_can_reach_target(bite, target, true),
		"aqueduct east edge rejects stationary vault while preserving close bite")
	harness.check(leech._target_inside_leash(target), "in-leash edge target stays engaged for melee")
	target.position.x = 1245.0
	leech.leash_radius = 120.0
	harness.check(not leech._target_inside_leash(target),
		"out-of-leash margin disengages when blocked edge leaves no reachable attack")
	leech.position.x = 1040.0
	harness.check(leech._target_inside_leash(target) and leech._attack_can_reach_target(leap, target, true),
		"interior deck runway re-opens both east vault and reachable leash margin")
	leech.leash_radius = 220.0
	leech.position.x = 1100.0
	target.position.x = 1015.0
	harness.check(leech._attack_can_reach_target(leap, target, true),
		"aqueduct leech still vaults west where runway exists")

	var second_leech := FIXTURES.Enemy.new()
	second_leech.configure(e10, "")
	stage.add_child(second_leech)
	var second_leap: Dictionary = second_leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_leap")[0]
	second_leech.set_platform_movement_bounds(4394.0, 4646.0)
	second_leech.position = Vector2(4394.0, 4490.0)
	second_leech.spawn_position = Vector2(4424.0, 4490.0)
	target.position = Vector2(4260.0, 4490.0)
	harness.check(not second_leech._attack_can_reach_target(second_leap, target, true),
		"shared species policy also stops E10 from vaulting stationary into its west lip")

	var hunter := FIXTURES.Enemy.new()
	hunter.configure(e12, "")
	stage.add_child(hunter)
	var pounce: Dictionary = hunter.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "cage_pounce")[0]
	hunter.set_platform_movement_bounds(2384.0, 2676.0)
	hunter.position = Vector2(2660.0, 1942.0)
	hunter.spawn_position = Vector2(2650.0, 1942.0)
	target.position = Vector2(2760.0, 1942.0)
	harness.check(not hunter._attack_can_reach_target(pounce, target, true),
		"shared vault runway policy also protects narrow east ledges on root_cage_hunter")
	var opt_out := pounce.duplicate(true)
	opt_out["min_runway"] = 0
	harness.check(hunter._attack_can_reach_target(opt_out, target, true),
		"explicit zero min_runway opt-out restores edge vault eligibility")
	stage.free()


static func _check_vault_sweep_passes_real_player_body(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	target.collision_layer = 1
	var collider := CollisionShape2D.new()
	var player_shape := RectangleShape2D.new()
	player_shape.size = Vector2(34, 84)
	collider.shape = player_shape
	collider.position.y = -42
	target.add_child(collider)
	target.position = Vector2(24, 0)
	await harness.physics_frame
	await harness.physics_frame

	var rising := FIXTURES.make_enemy(stage, "vault")
	rising.position = Vector2(0, 0)
	rising.attack_start_position = Vector2(0, 0)
	rising.active_attack.merge({"land_on_rise_block": true, "lunge_speed": 300.0, "jump_height": 110.0, "active": 0.6}, true)
	rising.state_timer = 0.6
	for step in range(8):
		rising._update_active(1.0 / 60.0)
	harness.check(rising.position.x > 36.0 and rising.position.y < -50.0 and not rising.vault_rise_blocked,
		"vault ascent crosses a real player collider without stalling or faking a ceiling hit")
	rising.free()

	target.position = Vector2(0, 0)
	var falling := FIXTURES.make_enemy(stage, "vault")
	falling.position = Vector2(0, -140)
	falling.attack_start_position = Vector2(0, 0)
	falling.attack_elapsed = 0.35
	falling.state_timer = 0.25
	falling.active_attack.merge({"lunge_speed": 0.0, "jump_height": 140.0, "active": 0.6}, true)
	target.hits = 0
	for step in range(16):
		if falling.state != "active":
			break
		falling._update_active(1.0 / 60.0)
	harness.check(falling.state == "recover" and is_zero_approx(falling.position.y) and target.hits == 1,
		"ordinary vault descent and recovery snap land cleanly through the player body")
	falling.free()

	var boss_vault := FIXTURES.make_enemy(stage, "vault")
	boss_vault.is_boss = true
	boss_vault.max_hp = 100
	boss_vault.hp = 40
	boss_vault.battle_phase = 1
	boss_vault.position = Vector2(0, -140)
	boss_vault.attack_start_position = Vector2(0, 0)
	boss_vault.attack_elapsed = 0.45
	boss_vault.state_timer = 0.25
	boss_vault.active_attack.merge({"lunge_speed": 0.0, "jump_height": 140.0, "active": 0.6}, true)
	boss_vault._update_active(1.0 / 60.0)
	harness.check(boss_vault.position.y > -105.0, "Boss vault active descent passes into player collider space without stalling")
	boss_vault.position = Vector2(0, -150)
	boss_vault._check_boss_phase_transition()
	harness.check(boss_vault.battle_phase == 2 and is_zero_approx(boss_vault.position.y),
		"Boss mid-vault phase transition lands on the floor instead of hovering on the player")
	boss_vault.free()

	var sweep := preload("res://scripts/enemy_motion_sweep.gd")
	var probe := FIXTURES.make_enemy(stage, "lunge")
	probe.position = Vector2(0, -150)
	var landing := Vector2(0, -2)
	harness.check(sweep.constrain(probe, probe.global_position, landing).y < -80.0,
		"non-vault movement still stops at the registered player collider")
	harness.check(sweep.constrain(probe, probe.global_position, landing, false, true).is_equal_approx(landing),
		"vault opt-in crosses the registered player collider")
	target.remove_from_group("player")
	harness.check(sweep.constrain(probe, probe.global_position, landing, false, true).y < -80.0,
		"the same physical body blocks a vault once it is not in the player group")
	probe.free()
	stage.free()


static func _check_vault_policies_and_landing(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")

	var diver := FIXTURES.Enemy.new()
	diver.configure({"id": "diver_ceiling_probe", "kind": "rust_diver", "hp": 10}, "")
	stage.add_child(diver)
	var diver_vault: Dictionary = diver.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "diver_vault")[0]
	harness.check(diver_vault.get("land_on_rise_block") == true and is_equal_approx(float(diver_vault.get("min_runway", 0.0)), 40.0),
		"rust_diver diver_vault enables ceiling landing and runway guard")
	var roof := StaticBody2D.new()
	var roof_col := CollisionShape2D.new()
	var roof_box := RectangleShape2D.new()
	roof_box.size = Vector2(360, 12)
	roof_col.shape = roof_box
	roof.add_child(roof_col)
	diver.global_position = Vector2(0, 300)
	diver.attack_start_position = diver.global_position
	diver.hurtbox_size = Vector2(20, 40)
	diver.hurtbox_offset = Vector2(0, -20)
	diver.state = "active"
	diver.state_timer = float(diver_vault.active)
	diver.active_attack = diver_vault.duplicate(true)
	roof.position = Vector2(0, diver.get_motion_rect().position.y - 50)
	stage.add_child(roof)
	target.position = Vector2(90, 300)
	target.hits = 0
	await harness.physics_frame
	await harness.process_frame
	for step in range(18):
		diver._update_active(1.0 / 60.0)
	harness.check(diver.vault_rise_blocked and diver.state == "active" and target.hits == 0,
		"rust_diver ceiling clip settles early without triggering premature damage before contact window")
	diver.free()
	roof.free()

	var leech := FIXTURES.Enemy.new()
	leech.configure({"id": "leech_landing_probe", "kind": "drain_leech", "hp": 6}, "")
	stage.add_child(leech)
	var leap: Dictionary = leech.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "leech_leap")[0]
	harness.check(leap.get("land_on_rise_block") == true
		and is_equal_approx(float(leap.get("face_after_landing", -1.0)), 0.25)
		and is_equal_approx(float(leap.get("face_after_landing_min_dx", 0.0)), 14.0),
		"drain_leech leech_leap enables ceiling landing and landing refacing")
	leech.global_position = Vector2.ZERO
	leech.spawn_position = Vector2.ZERO
	leech.state = "recover"
	leech.attack_recovery = true
	leech.active_attack = leap
	leech.direction = 1
	leech.attack_direction = 1
	leech.state_timer = float(leap.recover)
	target.position = Vector2(-18, 40)
	target.hits = 0
	for i in range(14):
		leech._update_recover(1.0 / 60.0)
	harness.check(leech.direction == 1, "leech_leap holds landing plant before 0.25s")
	target.position.x = -13.0
	for i in range(4):
		leech._update_recover(1.0 / 60.0)
	harness.check(leech.direction == 1, "leech_leap ignores near-centre deadzone below 14px")
	target.position.x = -18.0
	leech._update_recover(1.0 / 60.0)
	harness.check(leech.state == "recover" and leech.direction == -1 and leech.attack_direction == 1,
		"leech_leap turns once toward crossed player without changing committed attack_direction")
	target.position.x = 25.0
	for i in range(28):
		leech._update_recover(1.0 / 60.0)
	harness.check(leech.direction == -1 and leech.state == "recover" and target.hits == 0,
		"leech_leap preserves full 0.8s punish window with no flip spam")
	leech._update_recover(1.0 / 60.0)
	harness.check(leech.state != "recover" and leech.completed_attack_count == 1,
		"leech_leap finishes full 0.8s recovery cleanly")
	leech.free()

	var ch04: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
	var e12_spec_ch04: Dictionary = ch04.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E12")[0]
	var hunter := FIXTURES.Enemy.new()
	hunter.configure(e12_spec_ch04, "")
	stage.add_child(hunter)
	var authored_pounce: Dictionary = hunter.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "cage_pounce")[0]
	harness.check(is_equal_approx(float(authored_pounce.get("recover", 0.0)), 0.5),
		"E12 retains the unchanged authored pounce recovery")
	var pounce: Dictionary = authored_pounce.duplicate()
	pounce["recover"] = 1.2 # An isolated extended recovery tests that facing never truncates the timing.
	hunter.global_position = Vector2.ZERO
	hunter.spawn_position = Vector2.ZERO
	hunter.leash_radius = 200.0
	hunter.state = "recover"
	hunter.attack_recovery = true
	hunter.active_attack = pounce
	hunter.direction = 1
	hunter.attack_direction = 1
	hunter.state_timer = float(pounce.recover)
	target.position = Vector2(-60, 40)
	for i in range(14):
		hunter._update_recover(1.0 / 60.0)
	harness.check(hunter.direction == 1, "Canonical hunter pounce holds plant before 0.25s")
	for i in range(3):
		hunter._update_recover(1.0 / 60.0)
	harness.check(hunter.state == "recover" and hunter.direction == -1 and hunter.attack_direction == 1,
		"Canonical hunter pounce turns visually toward crossed player via species face_after_landing")
	target.position.x = 60.0
	for i in range(54):
		hunter._update_recover(1.0 / 60.0)
	harness.check(hunter.direction == -1 and hunter.state == "recover",
		"Canonical hunter pounce retains full 1.2s fixture recovery window")
	hunter._update_recover(1.0 / 60.0)
	harness.check(hunter.state != "recover" and hunter.completed_attack_count == 1,
		"Canonical hunter pounce finishes on the fixture’s 72-frame recovery")
	hunter.free()

	var ch05: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch05_obsidian_pilgrim_road.json"))
	var e12_spec: Dictionary = ch05.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E12")[0]
	var n1_spec: Dictionary = {}
	for trial: Dictionary in ch05.get("optional_challenges", []):
		for foe: Dictionary in trial.get("enemies", []):
			if foe.get("id") == "CH05_N1":
				n1_spec = foe
				break
	for entry: Array in [[e12_spec, 2074.0, 2226.0, 2110.0, 686.0], [n1_spec, 94.0, 246.0, 110.0, 1352.0]]:
		var spear := FIXTURES.Enemy.new()
		spear.configure(entry[0], "")
		stage.add_child(spear)
		var impale: Dictionary = spear.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "obsidian_elite_impale")[0]
		var thrust: Dictionary = spear.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "obsidian_thrust")[0]
		var raise: Dictionary = spear.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "obsidian_raise")[0]
		harness.check(impale.get("land_on_rise_block") == true and is_equal_approx(float(impale.get("min_runway", 0.0)), 40.0),
			String(entry[0].id) + " obsidian_elite_impale enables min_runway=40 and land_on_rise_block")
		spear.set_platform_movement_bounds(entry[1], entry[2])
		spear.global_position = Vector2(entry[3], entry[4])
		spear.spawn_position = spear.global_position
		target.global_position = Vector2(entry[3] - 60.0, entry[4])
		harness.check(not spear._attack_can_reach_target(impale, target, true)
			and spear._attack_can_reach_target(thrust, target, true)
			and spear._attack_can_reach_target(raise, target, true),
			String(entry[0].id) + " rejects west stationary impale (<40px runway) while keeping thrust and raise")
		target.global_position = Vector2(entry[3] + 90.0, entry[4])
		harness.check(spear._attack_can_reach_target(impale, target, true),
			String(entry[0].id) + " allows east impale where runway >= 40px")
		spear.free()
	stage.free()
