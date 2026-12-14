extends RefCounted
## Real-physics WP-4 regressions (StaticBody2D + real Player.tscn + physics_frame)
## covering ISS-11, ISS-13, ISS-14, and ISS-15.
const FIXTURES := preload("res://scripts/enemy_attack_motion_fixture.gd")
const ENEMY_ACTOR := preload("res://scripts/enemy_actor.gd")
const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const LIFECYCLE := preload("res://scripts/enemy_lifecycle.gd")
const PLAYER_DAMAGE := preload("res://scripts/player_damage.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")


static func run(harness: SceneTree) -> void:
	await _check_unpaid_moth_reentry(harness)
	await _check_iss13_single_wound_real_physics(harness)
	_check_bailiff_guard_then_contact(harness)
	_check_bailiff_full_cycle_wound(harness)
	_check_wax_bee_stinger_release(harness)
	_check_commander_rally_release(harness)
	_check_lutist_fan_release(harness)
	_check_clapper_fan_release(harness)
	await _check_iss14_player_vs_wall_and_guard(harness)
	await _check_iss15_vault_kinematics_real_physics(harness)
	await _check_iss11_pose_loop_role_and_phase_cleanup(harness)
	await _check_obsidian_bellwheel_dock(harness)


class CampLowerTerrain extends Node:
	func floor_height(_x: float, _reference: float, _tolerance: float) -> float:
		# The y1878 dock is a separate StaticBody2D, not a landform.
		return 2072.0


static func _check_obsidian_bellwheel_dock(harness: SceneTree) -> void:
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch05_obsidian_pilgrim_road.json"))
	var entry: Dictionary = {}
	var dock: Dictionary = {}
	for row: Dictionary in config.enemy_spawns:
		if row.id == "E07":entry = row
	for row: Dictionary in config.platforms:
		if row.id == String(entry.get("platform_id", "")):dock = row
	harness.check(not entry.is_empty() and not dock.is_empty(), "E07 is authored on the east camp dock")
	if entry.is_empty() or dock.is_empty():
		return
	var stage := FIXTURES.MotionStage.new()
	stage.chapter_terrain = CampLowerTerrain.new()
	stage.add_child(stage.chapter_terrain)
	harness.root.add_child(stage)
	var top := Rect2(float(dock.rect[0]), float(dock.rect[1]), float(dock.rect[2]), float(dock.rect[3]))
	var deck := _make_box_body(stage, top.get_center(), top.size)
	_make_box_body(stage, Vector2(945.0, 2082.0), Vector2(380.0, 20.0))
	var wheel := ENEMY_ACTOR.new()
	wheel.configure(entry, "", false, config.ai_profiles.obsidian_bellwheel)
	wheel.position = Vector2(float(entry.position[0]), float(entry.position[1]))
	stage.add_child(wheel)
	wheel.set_physics_process(false)
	var bounds: Vector2 = wheel.movement_limits()
	harness.check(bounds.x > top.position.x and bounds.y < top.end.x, "E07 authored roll bounds stay over the flat platform")
	var cmd: Dictionary = {}
	for attack: Dictionary in wheel.ai_commands:
		if attack.id == "bellwheel_roll":cmd = attack
	harness.check(not cmd.is_empty(), "E07 resolves its real authored camp roll")
	if not cmd.is_empty():
		for side in [-1, 1]:
			wheel.global_position = wheel.spawn_position
			wheel.state = "patrol"
			wheel.cooldowns.clear()
			wheel.direction = side
			wheel._begin_attack(cmd)
			wheel._update_windup(float(cmd.windup)+0.01)
			await harness.physics_frame
			var first := wheel.global_position
			var on_launch_deck := true
			for tick in 42:
				wheel._physics_process(1.0/60.0)
				on_launch_deck = on_launch_deck and absf(wheel.global_position.y - first.y) < .5
			harness.check(on_launch_deck and (wheel.global_position.x - first.x) * side > 10,
				"E07 rolls horizontally and recovers on the actual dock, not the lower landform, direction " + str(side))
	# Non-travelling waves finish a fraction off home after a spacing step.
	# Returning on the same tick must not sample the landform below the dock.
	var target := FIXTURES.PaidTarget.new()
	target.position = Vector2(1144, 1798)
	stage.add_child(target)
	target.add_to_group("player")
	var waves: Dictionary = {}
	for attack: Dictionary in wheel.ai_commands:
		if attack.id == "bellwheel_waves":waves = attack
	harness.check(wheel.ground_body != null and not waves.is_empty(), "E07 has a physical ground body and waves")
	if wheel.ground_body != null and not waves.is_empty():
		wheel.global_position = wheel.spawn_position + Vector2(0.16, 0)
		wheel.state = "recover"
		wheel.active_attack = waves
		wheel.attack_recovery = true
		wheel.state_timer = 0.01
		wheel.memory_timer = 2.4
		await harness.physics_frame
		wheel._physics_process(1.0 / 60.0)
		harness.check(wheel.state == "patrol" and wheel.last_ai_decision == "return",
			"E07 ends wave recovery with an out-of-leash return")
		harness.check(absf(wheel.global_position.y - wheel.spawn_position.y) < 0.5,
			"E07 recovery handoff stays on the raised camp dock")
		await harness.physics_frame
		wheel._physics_process(1.0 / 60.0)
		harness.check(wheel.ground_body.is_on_floor() and absf(wheel.global_position.y - wheel.spawn_position.y) < 0.5,
			"E07 patrol keeps actual dock support")
		deck.queue_free()
		await harness.process_frame
		var before := wheel.global_position.y
		for tick in 8:
			await harness.physics_frame
			wheel._physics_process(1.0 / 60.0)
		var fall := wheel.global_position.y - before
		harness.check(not wheel.ground_body.is_on_floor() and fall > 1.0 and fall < 100.0,
			"E07 still falls under gravity when dock support is removed")
	RETIRE.retire_tree(stage)
	stage.queue_free()
	await harness.process_frame


static func _check_commander_rally_release(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var commander := FIXTURES.Enemy.new()
	commander.configure({"id": "rally_wound", "kind": "echo_pilgrim_commander_minor", "elite": true}, "")
	stage.add_child(commander)
	commander.attack_direction = 1
	var rally: Dictionary = {}
	var ordinary: Dictionary = {}
	for command: Dictionary in commander.ai_commands:
		if command.get("id") == "minor_elite_rally":
			rally = command
		elif command.get("id") == "minor_banner":
			ordinary = command
	commander._spawn_command_effects(rally, true)
	var roots: Array = commander.owned_attack_effects.duplicate()
	harness.check(roots.size() == 6, "commander rally still spawns all six spears")
	if roots.size() != 6:
		stage.queue_free()
		return
	harness.check(roots[0].effect_kind == "eruption"
		and is_equal_approx(roots[1].global_position.x - roots[0].global_position.x, 82.0)
		and is_equal_approx(roots[1].arm_delay - roots[0].arm_delay, 0.12)
		and not roots[0].get_meta("blockable", true),
		"rally retains the spacing, stagger and unblockable spears")
	target.reject_next = true
	roots[0]._apply_player_contact(target, roots[0].position)
	roots[1]._apply_player_contact(target, roots[1].position)
	harness.check(target.hp == 18, "a rejected contact does not consume the rally wound")
	roots[2]._apply_player_contact(target, roots[2].position)
	harness.check(target.hp == 18 and not roots[2].hit_player, "another spear of the same rally does not wound")
	var previous := commander.owned_attack_effects.size()
	commander._spawn_command_effects(rally, true)
	var later: Array = commander.owned_attack_effects.slice(previous)
	var before_later: int = target.hp
	if later.size() == 6:
		later[0]._apply_player_contact(target, later[0].position)
	harness.check(later.size() == 6 and target.hp == before_later - 2, "a later rally still wounds independently")
	previous = commander.owned_attack_effects.size()
	commander._spawn_command_effects(ordinary, true)
	var banner: Array = commander.owned_attack_effects.slice(previous)
	harness.check(banner.size() == 4 and banner[0].shared_wound_receipt.is_empty(),
		"the ordinary banner line keeps its own original behavior")
	stage.queue_free()


static func _check_lutist_fan_release(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
	var placement: Dictionary = chapter.enemy_spawns.filter(func(row: Dictionary) -> bool: return row.id == "E13")[0]
	var lutist := FIXTURES.Enemy.new()
	lutist.configure(placement, "", false, chapter.ai_profiles.pollen_lutist)
	stage.add_child(lutist)
	lutist.attack_direction = 1
	lutist.attack_target = Vector2(1556, 1604)
	var fan: Dictionary = lutist.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "pollen_arcs")[0]
	lutist._spawn_command_effects(fan, false)
	var bolts: Array = lutist.owned_attack_effects.duplicate()
	harness.check(bolts.size() == 4, "the E13 fan still casts all four shots")
	if bolts.size() == 4:
		harness.check(bolts[0].velocity != bolts[3].velocity and bolts.all(func(bolt: Node) -> bool: return bolt.get_meta("blockable", false)),
			"the distinct fan trajectories and blockable shots remain")
		target.reject_next = true
		bolts[0]._apply_player_contact(target, bolts[0].position)
		bolts[1]._apply_player_contact(target, bolts[1].position)
		harness.check(target.hp == 19, "a rejected fan shot does not spend the first actual wound")
		bolts[2]._apply_player_contact(target, bolts[2].position)
		bolts[3]._apply_player_contact(target, bolts[3].position)
		harness.check(target.hp == 19 and not bolts[2].hit_player and not bolts[3].hit_player,
			"trailing sibling shots do not wound the player again after knockback")
		lutist._spawn_command_effects(fan, false)
		var later: Array = lutist.owned_attack_effects.slice(4)
		harness.check(later.size() == 4, "a separate fan still produces all four shots")
		if later.size() == 4:
			later[0]._apply_player_contact(target, later[0].position)
			harness.check(target.hp == 18, "a separate fan can wound again")
	stage.queue_free()


static func _check_clapper_fan_release(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch06_silent_crown_core.json"))
	var placement: Dictionary = chapter.optional_challenges.filter(func(row: Dictionary) -> bool: return row.id == "ch06_bell_tongue_trial")[0].enemies[0]
	var clapper := FIXTURES.Enemy.new()
	clapper.configure(placement, "", false, chapter.ai_profiles.falling_clapper)
	stage.add_child(clapper)
	clapper.attack_direction = 1
	clapper.attack_target = Vector2(2723, 2858)
	var fan: Dictionary = clapper.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == "clapper_wave")[0]
	clapper._spawn_command_effects(fan, false)
	var bolts: Array = clapper.owned_attack_effects.duplicate()
	harness.check(bolts.size() == 3, "the trial clapper fan still casts all three shots")
	if bolts.size() == 3:
		harness.check(bolts[0].velocity != bolts[2].velocity and bolts.all(func(bolt: Node) -> bool: return bolt.get_meta("blockable", false)),
			"the distinct fan trajectories and blockable shots remain")
		target.reject_next = true
		bolts[0]._apply_player_contact(target, bolts[0].position)
		bolts[1]._apply_player_contact(target, bolts[1].position)
		harness.check(target.hp == 18, "a rejected fan shot does not spend the first actual wound")
		bolts[2]._apply_player_contact(target, bolts[2].position)
		harness.check(target.hp == 18 and not bolts[2].hit_player,
			"trailing sibling shots do not wound the player again after knockback")
		clapper._spawn_command_effects(fan, false)
		var later: Array = clapper.owned_attack_effects.slice(3)
		harness.check(later.size() == 3, "a separate fan still produces all three shots")
		var hp_before := target.hp
		if later.size() == 3:
			later[0]._apply_player_contact(target, later[0].position)
			harness.check(target.hp == hp_before - 2, "a separate trial clapper fan can wound again")
	stage.queue_free()


static func _make_box_body(parent: Node, pos: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	col.shape = rect
	body.add_child(col)
	body.position = pos
	parent.add_child(body)
	return body


static func _make_real_player(parent: Node, pos: Vector2) -> CharacterBody2D:
	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	player.position = pos
	parent.add_child(player)
	player.set_physics_process(false)
	player.feel = null
	player.hp = 20
	player.max_hp = 20
	player.energy = 100
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.death_timer = 0.0
	player.guard_timer = 0.0
	player.guard_cooldown = 0.0
	player.enemy_contact_guard_timer = 0.0
	player.debug_invulnerable = false
	player.ui_input_locked = false
	return player


static func _find_command(actor: Node, move_id: String) -> Dictionary:
	for cmd: Dictionary in actor.ai_commands:
		if String(cmd.get("id", "")) == move_id:
			return cmd
	return {}


static func _check_wax_bee_stinger_release(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var bee := FIXTURES.Enemy.new()
	bee.configure({"id": "bee_stinger_receipt", "kind": "wax_bee", "hp": 7}, "")
	stage.add_child(bee)
	bee.attack_direction = 1
	bee.attack_target = Vector2(250, 40)
	var cmd := _find_command(bee, "bee_stingers")
	bee._spawn_command_effects(cmd, false)
	var first := bee.owned_attack_effects.duplicate()
	harness.check(first.size() == 2, "wax bee still fires two stingers")
	if first.size() == 2:
		harness.check(first[0].velocity != first[1].velocity, "wax bee retains spread")
		target.reject_next = true
		first[0]._apply_player_contact(target, first[0].position)
		first[1]._apply_player_contact(target, first[1].position)
		harness.check(target.hp == 19, "a rejected stinger does not spend the volley wound")
		first[0]._apply_player_contact(target, first[0].position)
		harness.check(target.hp == 19 and not first[0].hit_player,
			"same-release sibling travels through after the first wound")
		bee._spawn_command_effects(cmd, false)
		var next := bee.owned_attack_effects.slice(first.size())
		harness.check(next.size() == 2, "a later release still fires both stingers")
		if next.size() == 2:
			var hp_before_next := target.hp
			next[0]._apply_player_contact(target, next[0].position)
			harness.check(target.hp == hp_before_next - 1, "later stinger release gets a fresh wound")
	stage.queue_free()


static func _check_bailiff_guard_then_contact(harness: SceneTree) -> void:
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch03_saltwhite_archive.json"))
	for spawn: Dictionary in chapter.enemy_spawns:
		if spawn.id not in ["E11", "E13"]:
			continue
		var stage := FIXTURES.MotionStage.new()
		harness.root.add_child(stage)
		var player := _make_real_player(stage, Vector2(365, 340))
		var actor := FIXTURES.Enemy.new()
		actor.configure(spawn, "", false, chapter.ai_profiles.erasure_bailiff)
		actor.position = Vector2(260, 300)
		actor.direction = 1
		actor.attack_direction = 1
		stage.add_child(actor)
		var cleave := _find_command(actor, "bailiff_cleave")
		actor._begin_attack(cleave)
		actor.state = "active"
		player.facing = -1
		player.bell_guard_unlocked = true
		harness.check(actor._target_player() == player and player._try_guard(), "player raises the bell guard for " + spawn.id)
		player.guard_timer = 0.04 # Normal guard, outside the perfect counter window.
		actor._try_damage_player(cleave)
		harness.check(actor.attack_has_hit and player.guard_timer == 0.0 and player.hp == 20
			and actor.paid_body_or_strike_serial != actor.attack_execution_serial,
			"guarding the blade is not a wound for " + spawn.id)
		actor.state = "recover"
		actor.attack_recovery = true
		player.global_position = actor.global_position + Vector2(10, 0)
		player._tick_movement_timers_and_gravity(0.2)
		actor._on_body_entered(player)
		harness.check(player.hp == 20 - actor.damage and actor.paid_body_or_strike_serial == actor.attack_execution_serial,
			"after guard grace expires the first body wound still counts for " + spawn.id)
		RETIRE.retire_tree(stage)
		stage.free()


static func _check_bailiff_full_cycle_wound(harness: SceneTree) -> void:
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch03_saltwhite_archive.json"))
	var entry: Dictionary = {}
	for spawn: Dictionary in config.enemy_spawns:
		if spawn.id == "E13":
			entry = spawn
			break
	harness.check(not entry.is_empty(), "C3 hosts the real elite Bailiff placement")
	if entry.is_empty():
		return
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	target.add_to_group("player")
	target.position = Vector2(320, 340)
	stage.add_child(target)
	var actor := FIXTURES.Enemy.new()
	actor.position = Vector2(260, 300)
	actor.configure(entry, "", false, config.ai_profiles.erasure_bailiff)
	stage.add_child(actor)
	actor.direction = 1
	actor.attack_direction = 1
	var beam := _find_command(actor, "bailiff_erase")
	harness.check(not beam.is_empty() and not beam.has("share_body_and_strike_full_cycle"),
		"the unrelated Bailiff beam does not inherit a melee contact receipt")
	for move in ["bailiff_cleave", "bailiff_elite_sweep"]:
		var cleave := _find_command(actor, move)
		harness.check(cleave.get("share_body_and_strike_full_cycle", false),
			"authored elite room opts into a full-cycle receipt for " + move)
		if cleave.is_empty():
			continue
		target.hp = 20
		actor.contact_timer = 0.0
		actor._begin_attack(cleave)
		target.reject_next = true
		actor._on_body_entered(target)
		harness.check(target.hp == 20 and actor.paid_body_or_strike_serial != actor.attack_execution_serial,
			"rejected windup contact does not spend the wound for " + move)
		actor.contact_timer = 0.0
		actor._on_body_entered(target)
		var first := 20 - target.hp
		harness.check(first == actor.damage and actor.paid_body_or_strike_serial == actor.attack_execution_serial,
			"accepted windup body contact spends the single wound for " + move)
		actor.state = "active"
		actor._try_damage_player(cleave)
		actor.state = "recover"
		actor.contact_timer = 0.0
		actor._on_body_entered(target)
		harness.check(target.hp == 20 - first, "the same swing cannot add weapon and recovery wounds for " + move)
		actor._begin_attack(cleave)
		actor.state = "active"
		actor._try_damage_player(cleave)
		var second := 20 - first - target.hp
		harness.check(second == int(cleave.damage) and target.last_blockable == bool(cleave.get("blockable", true)),
			"a later swing retains weapon damage and its authored guard rule for " + move)
		actor.state = "recover"
		actor.contact_timer = 0.0
		actor._on_body_entered(target)
		harness.check(target.hp == 20 - first - second, "weapon-first order suppresses recovery contact for " + move)
		actor._begin_attack(cleave)
		actor.state = "active"
		actor.contact_timer = 0.0
		actor._on_body_entered(target)
		harness.check(target.hp == 20 - first - second - actor.damage and not target.last_blockable,
			"active body contact retains its unguardable rule for " + move)
		actor._try_damage_player(cleave)
		harness.check(target.hp == 20 - first - second - actor.damage,
			"active body-first order suppresses its own weapon wound for " + move)
		actor.state = "patrol"
		actor.contact_timer = 0.0
		actor.active_attack = {}
		actor._on_body_entered(target)
		harness.check(target.hp == 20 - first - second - 2 * actor.damage, "patrol contact stays damaging after " + move)
	stage.queue_free()


static func _check_iss13_single_wound_real_physics(harness: SceneTree) -> void:
	# 1. Verify default invariant across all 16+ previously-uncovered vault/lunge/dive moves
	#    and verify multi-beat combos do NOT default to shared contact.
	var default_cases: Array = [
		["root_cage_hunter", false, false, "cage_pounce", true],
		["obsidian_spearman", true, false, "obsidian_elite_impale", true],
		["pilgrim_chariot", false, false, "chariot_charge", true],
		["pilgrim_chariot", true, false, "chariot_elite_drift", true],
		["obsidian_bellwheel", false, false, "bellwheel_roll", true],
		["bronze_moth", false, false, "moth_dive", true],
		["bell_mote", false, false, "mote_peck", true],
		["summoned_page", false, false, "page_skim", true],
		["wax_bee", false, false, "bee_dive", true],
		["falling_clapper", false, false, "clapper_fall", true],
		["sunken_hammer_smith", false, true, "boss_shears_turn", true],
		["silent_pilgrim_commander", false, true, "boss_bride_dash", true],
		["saltwhite_contract_judge", false, true, "boss_mantis_lunge", true],
		["page_duelist", false, false, "page_combo", false],
		["page_duelist", true, false, "page_elite_flurry", false],
		["gear_sentinel", true, false, "gear_elite_spin", false],
	]
	for entry: Array in default_cases:
		var probe := FIXTURES.Enemy.new()
		probe.configure({"id": "iss13_def_" + String(entry[3]), "kind": entry[0], "elite": entry[1], "hp": 10}, "", entry[2])
		var cmd := _find_command(probe, String(entry[3]))
		probe.state = "active"
		probe.active_attack = cmd.duplicate(true)
		harness.check(probe.shares_body_and_strike_contact() == bool(entry[4]),
			"ISS-13 engine default share_body_and_strike_contact for " + String(entry[3]))
		if bool(entry[4]):
			probe.active_attack["share_body_and_strike_contact"] = false
			harness.check(not probe.shares_body_and_strike_contact(),
				"ISS-13 explicit false opt-out overrides default for " + String(entry[3]))
		probe.free()

	# 2. Verify inherit_species_motion_policy propagates share_body_and_strike_contact and min_runway (including 0).
	var species_src := [
		{"id": "roll", "type": "lunge", "share_body_and_strike_contact": true, "recover_on_travel_block": true},
		{"id": "hop", "type": "vault", "min_runway": 40, "land_on_rise_block": true, "share_body_and_strike_contact": false},
		{"id": "zero_hop", "type": "vault", "min_runway": 0},
	]
	var room_ovr := [
		{"id": "roll", "type": "lunge", "recover": 1.0},
		{"id": "hop", "type": "vault", "recover": 0.9},
		{"id": "zero_hop", "type": "vault", "recover": 0.8},
	]
	var merged: Array = LIFECYCLE.inherit_species_motion_policy(room_ovr, species_src)
	harness.check(merged[0].get("share_body_and_strike_contact") == true
		and merged[1].get("share_body_and_strike_contact") == false
		and is_equal_approx(float(merged[1].get("min_runway", -1.0)), 40.0)
		and merged[2].has("min_runway") and is_equal_approx(float(merged[2].get("min_runway", -1.0)), 0.0),
		"ISS-13 inherit_species_motion_policy copies share_body_and_strike_contact and min_runway")

	# 3. Real physics frames: obsidian_elite_impale, cage_pounce, moth_dive crossing real Player.tscn
	#    with hurt_timer cleared each tick so i-frames cannot mask a double-hit bug.
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	_make_box_body(stage, Vector2(400, 350), Vector2(1200, 20))
	var player := _make_real_player(stage, Vector2(360, 340))
	await harness.physics_frame
	await harness.physics_frame

	for scenario: Array in [
		["obsidian_spearman", true, "obsidian_elite_impale", Vector2(260, 300), Vector2(450, 340)],
		["root_cage_hunter", false, "cage_pounce", Vector2(260, 300), Vector2(420, 340)],
		["bronze_moth", false, "moth_dive", Vector2(260, 230), Vector2(360, 340)],
	]:
		var actor: Area2D = ENEMY_ACTOR.new()
		actor.configure({"id": "iss13_live_" + String(scenario[2]), "kind": scenario[0], "elite": scenario[1], "hp": 10}, "")
		actor.position = scenario[3]
		stage.add_child(actor)
		actor.set_physics_process(false)
		actor.set_platform_movement_bounds(50.0, 900.0)
		var cmd := _find_command(actor, String(scenario[2]))
		harness.check(not cmd.is_empty(), "ISS-13 live actor exposes " + String(scenario[2]))
		player.global_position = scenario[4]
		player.hp = 20
		player.max_hp = 20
		player.hurt_timer = 0.0
		player.mercy_timer = 0.0
		player.guard_timer = 0.0
		player.enemy_contact_guard_timer = 0.0
		actor.direction = 1
		actor.attack_direction = 1
		actor._begin_attack(cmd)
		if String(cmd.get("type", "")) == "dive":
			actor.attack_target = Vector2(460, 310)
		actor._update_windup(float(cmd.get("windup", 0.5)) + 0.01)
		if String(cmd.get("type", "")) == "dive":
			actor.attack_target = Vector2(460, 310)
		await harness.physics_frame
		var expected_dmg := int(cmd.get("damage", actor.damage))
		var ticks := 0
		while actor.state == "active" and ticks < 80:
			# Clear player i-frames every tick so any double-hit bug is immediately exposed.
			player.hurt_timer = 0.0
			player.mercy_timer = 0.0
			player.velocity = Vector2.ZERO
			player.global_position = scenario[4]
			actor._update_active(1.0 / 60.0)
			await harness.physics_frame
			ticks += 1
		var lost := 20 - int(player.hp)
		harness.check((lost == expected_dmg or lost == int(actor.damage)) and actor.paid_body_or_strike_serial == actor.attack_execution_serial,
			"ISS-13 real physics %s crossing real Player deals single wound (lost=%d, cmd=%d, body=%d, paid=%d/%d)"
				% [String(scenario[2]), lost, expected_dmg, int(actor.damage), int(actor.paid_body_or_strike_serial), int(actor.attack_execution_serial)])
		if String(scenario[2]) == "moth_dive":
			harness.check(actor.global_position.x > player.global_position.x + 20.0,
				"ISS-14 real physics moth_dive flies past Player collider instead of stalling like a wall")
			_check_moth_landing_contact(harness, actor, player)
		RETIRE.retire_tree(actor)
		actor.queue_free()
		await harness.physics_frame

	RETIRE.retire_tree(stage)
	stage.queue_free()
	await harness.process_frame
	await harness.process_frame


# A consumed dive can cross into the player for the first time in recovery.
# Force a fresh contact callback without relying on player invulnerability.
static func _check_moth_landing_contact(harness: SceneTree, actor: Area2D, player: CharacterBody2D) -> void:
	harness.check(actor.state == "recover" and actor.attack_recovery, "moth dive reached natural recovery")
	for scenario: String in ["paid", "unpaid", "other_move", "next_cast", "patrol"]:
		actor.state = "patrol" if scenario == "patrol" else "recover"
		actor.attack_recovery = scenario != "patrol"
		actor.active_attack = _find_command(actor, "moth_dust" if scenario == "other_move" else "moth_dive")
		actor.paid_body_or_strike_serial = actor.attack_execution_serial
		if scenario == "unpaid":
			actor.paid_body_or_strike_serial = -1
		elif scenario == "next_cast":
			actor.attack_execution_serial += 1
		actor.contact_timer = 0.0
		player.hurt_timer = 0.0
		player.mercy_timer = 0.0
		player.enemy_contact_guard_timer = 0.0
		var before := int(player.hp)
		if scenario == "unpaid":
			player.debug_invulnerable = true
			actor._on_body_entered(player)
			player.debug_invulnerable = false
			harness.check(player.hp == before and actor.paid_body_or_strike_serial != actor.attack_execution_serial,
				"rejected landing contact leaves the dive available")
			actor.contact_timer = 0.0
		actor._on_body_entered(player)
		var expected := 0 if scenario == "paid" else int(actor.damage)
		harness.check(before - int(player.hp) == expected, "moth landing body contact: " + scenario)


static func _check_unpaid_moth_reentry(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var player := _make_real_player(stage, Vector2(720, 340))
	var moth := ENEMY_ACTOR.new()
	moth.configure({"id": "E03", "kind": "bronze_moth", "hp": 10}, "")
	stage.add_child(moth)
	moth.set_physics_process(false)
	moth.spawn_position = Vector2(360, 230)
	moth.global_position = Vector2(260, 230)
	moth.set_platform_movement_bounds(50.0, 900.0)
	moth.direction = 1
	moth.attack_direction = 1
	var dive := _find_command(moth, "moth_dive")
	moth._begin_attack(dive)
	moth.attack_target = Vector2(460, 310)
	moth._update_windup(float(dive.windup) + 0.01)
	moth.attack_target = Vector2(460, 310)
	var dt := 1.0 / 60.0
	for tick in 80:
		if moth.state != "active":
			break
		moth._update_active(dt)
		await harness.physics_frame
	var serial := moth.attack_execution_serial
	harness.check(moth.state == "recover" and moth.attack_recovery and player.hp == 20
		and moth.paid_body_or_strike_serial != serial, "dive missed before its first landing contact")
	for tick in 47:
		moth._tick_timers(dt)
		player._tick_status_and_cooldown_timers(dt)
		player._tick_movement_timers_and_gravity(dt)
		moth._update_recover(dt)
		player.global_position = moth.body_center() + Vector2(0, 40) if tick < 3 or tick >= 43 else Vector2(683, 340)
		await harness.physics_frame
		if tick == 2:
			harness.check(moth.overlaps_body(player) and player.hp == 20 - moth.damage
				and moth.paid_body_or_strike_serial == serial, "first landing wound consumes the dive")
		if tick == 41:
			harness.check(not moth.overlaps_body(player) and moth.contact_timer <= 0.0
				and player.hurt_timer <= 0.0 and player.mercy_timer <= 0.0, "separation outlasts contact and player protection")
	harness.check(moth.overlaps_body(player) and moth.state == "recover" and moth.attack_execution_serial == serial
		and player.hp == 20 - moth.damage, "a second physical entry during recovery cannot wound again")
	RETIRE.retire_tree(stage)
	stage.queue_free()
	await harness.physics_frame


static func _check_iss14_player_vs_wall_and_guard(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	_make_box_body(stage, Vector2(500, 350), Vector2(1400, 20))
	var player := _make_real_player(stage, Vector2(248, 340))
	await harness.physics_frame
	await harness.physics_frame

	# 1. page_combo face-to-face against standing real Player must NOT abort via recover_on_travel_block,
	#    while hitting a real StaticBody2D wall immediately enters recover.
	var duelist: Area2D = ENEMY_ACTOR.new()
	duelist.configure({"id": "iss14_duelist", "kind": "page_duelist", "hp": 10}, "")
	duelist.position = Vector2(204, 300)
	stage.add_child(duelist)
	duelist.set_physics_process(false)
	duelist.set_platform_movement_bounds(50.0, 900.0)
	var combo := _find_command(duelist, "page_combo")
	duelist.direction = 1
	duelist.attack_direction = 1
	duelist._begin_attack(combo)
	duelist._update_windup(float(combo.get("windup", 0.62)) + 0.01)
	await harness.physics_frame
	var stayed_active_against_player := true
	var ticks_against_player := 0
	for i in range(24):
		player.hurt_timer = 0.0
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(248, 340)
		duelist._update_active(1.0 / 60.0)
		await harness.physics_frame
		ticks_against_player += 1
		if duelist.state != "active":
			stayed_active_against_player = false
			break
	harness.check(stayed_active_against_player and ticks_against_player == 24
		and duelist.global_position.x < player.global_position.x,
		"ISS-14 page_combo face-to-face against standing Player completes active beats without premature travel-block cancel")

	# Now slam the same duelist into a real StaticBody2D wall -> immediate recover.
	var solid_wall := _make_box_body(stage, Vector2(540, 280), Vector2(20, 200))
	await harness.physics_frame
	await harness.physics_frame
	duelist.reset_for_respawn()
	duelist.set_physics_process(false)
	duelist.global_position = Vector2(500, 300)
	duelist.direction = 1
	duelist.attack_direction = 1
	duelist._begin_attack(combo)
	duelist._update_windup(float(combo.get("windup", 0.62)) + 0.01)
	await harness.physics_frame
	var wall_recovered_early := false
	for i in range(10):
		duelist._update_active(1.0 / 60.0)
		await harness.physics_frame
		if duelist.state == "recover":
			wall_recovered_early = true
			break
	harness.check(wall_recovered_early and is_equal_approx(duelist.state_timer, float(combo.get("recover", 0.7))),
		"ISS-14 page_combo slamming a real StaticBody2D wall immediately enters full recovery")
	RETIRE.retire_tree(duelist)
	duelist.queue_free()
	solid_wall.queue_free()
	await harness.physics_frame

	# 2. wax_charge charging into a guarding real Player stably blocks from the front
	#    (even on slight center overlap / pass-through and across the full active duration),
	#    while rear exposure still damages the Player.
	var lancer: Area2D = ENEMY_ACTOR.new()
	lancer.configure({"id": "iss14_lancer", "kind": "wax_lancer", "hp": 10}, "")
	lancer.position = Vector2(120, 300)
	stage.add_child(lancer)
	lancer.set_physics_process(false)
	lancer.set_platform_movement_bounds(20.0, 900.0)
	var charge := _find_command(lancer, "wax_charge")

	# 2a. Frontal bell_guard against live wax_charge across full active duration.
	player.global_position = Vector2(200, 340)
	player.facing = -1
	player.hp = 5
	player.max_hp = 5
	player.energy = 100
	player.bell_guard_unlocked = true
	player.hurt_timer = 0.0
	player.guard_cooldown = 0.0
	harness.check(player._try_guard(), "ISS-14 real Player raises bell_guard facing wax_lancer")
	lancer.direction = 1
	lancer.attack_direction = 1
	lancer._begin_attack(charge)
	lancer._update_windup(float(charge.get("windup", 0.82)) + 0.01)
	await harness.physics_frame
	for i in range(40):
		if lancer.state != "active":
			break
		if player.hurt_timer > 0.0:
			player.hurt_timer = maxf(0.0, player.hurt_timer - 1.0 / 60.0)
		lancer._update_active(1.0 / 60.0)
		await harness.physics_frame
	harness.check(player.hp == 5 and player.guard_timer == 0.0,
		"ISS-14 frontal bell_guard stably blocks wax_charge across full active window without body-contact leak")

	# 2b. Slight center overlap / pass-through during frontal guard still blocks cleanly.
	lancer.reset_for_respawn()
	lancer.set_physics_process(false)
	lancer.global_position = Vector2(160, 300)
	lancer.direction = 1
	lancer.attack_direction = 1
	lancer._begin_attack(charge)
	lancer._update_windup(float(charge.get("windup", 0.82)) + 0.01)
	player.global_position = Vector2(200, 340)
	player.facing = -1
	player.hp = 5
	player.energy = 100
	player.hurt_timer = 0.0
	player.guard_cooldown = 0.0
	player._try_guard()
	lancer.global_position = Vector2(208, 300)
	lancer._try_damage_player(charge, Vector2(194, 300))
	harness.check(player.hp == 5 and player.guard_timer == 0.0,
		"ISS-14 directional frontal guard succeeds even when oncoming charger slightly crosses player center")

	# 2c. Turning back to oncoming wax_charge exposes the rear and takes damage.
	lancer.reset_for_respawn()
	lancer.set_physics_process(false)
	lancer.global_position = Vector2(140, 300)
	lancer.direction = 1
	lancer.attack_direction = 1
	lancer._begin_attack(charge)
	lancer._update_windup(float(charge.get("windup", 0.82)) + 0.01)
	player.global_position = Vector2(200, 340)
	player.facing = 1
	player.hp = 5
	player.energy = 100
	player.hurt_timer = 0.0
	player.guard_cooldown = 0.0
	player._try_guard()
	await harness.physics_frame
	for i in range(25):
		if lancer.state != "active" or player.hp < 5:
			break
		lancer._update_active(1.0 / 60.0)
		await harness.physics_frame
	harness.check(player.hp == 4, "ISS-14 rear wax_charge still breaks through facing-away guard")

	# 2d. Guard-origin decoupling must never invert physical knockback when a vault
	#     leaps past a non-guarding Player (world_neighbor_gameplay_live aqueduct deck).
	var leech: Area2D = ENEMY_ACTOR.new()
	leech.configure({"id": "iss14_leech_kb", "kind": "drain_leech", "hp": 4}, "")
	leech.position = Vector2(260, 300)
	stage.add_child(leech)
	leech.set_physics_process(false)
	leech.set_platform_movement_bounds(50.0, 900.0)
	var leap := _find_command(leech, "leech_leap")
	leech.direction = -1
	leech.attack_direction = -1
	leech._begin_attack(leap)
	leech._update_windup(float(leap.get("windup", 0.55)) + 0.01)
	player.global_position = Vector2(208, 340)
	player.facing = 1
	player.hp = 4
	player.hurt_timer = 0.0
	player.guard_timer = 0.0
	player.velocity = Vector2.ZERO
	leech.global_position = Vector2(192, 270)
	leech._try_damage_player(leap, Vector2(192, 260))
	harness.check(player.hp == 3 and player.velocity.x > 0.0
		and not player.has_meta(PLAYER_DAMAGE.GUARD_SOURCE_META)
		and not player.has_meta(PLAYER_DAMAGE.INCOMING_DIRECTION_META),
		"ISS-14 vault leaping past unguarded Player knocks Player away from actor.global_position rather than back toward launch origin")
	RETIRE.retire_tree(leech)
	leech.queue_free()

	# 3. knockback_velocity and recovery_velocity_x ignore Player body, while stopping on StaticBody2D wall.
	player.global_position = Vector2(200, 340)
	await harness.physics_frame
	lancer.reset_for_respawn()
	lancer.set_physics_process(false)
	lancer.global_position = Vector2(170, 300)
	lancer.knockback_velocity = 560.0
	for i in range(10):
		lancer._tick_timers(1.0 / 60.0)
	harness.check(lancer.global_position.x > 210.0,
		"ISS-14 knockback_velocity crosses real Player collider instead of stopping like a wall")

	lancer.global_position = Vector2(170, 300)
	lancer.state = "recover"
	lancer.attack_recovery = true
	lancer.active_attack = charge
	lancer.state_timer = 0.5
	lancer.recovery_velocity_x = 120.0
	for i in range(15):
		lancer._update_recover(1.0 / 60.0)
	harness.check(lancer.global_position.x > 176.0,
		"ISS-14 recovery_velocity_x glides past real Player collider without zero-distance wall stop")

	var kb_wall := _make_box_body(stage, Vector2(360, 280), Vector2(20, 200))
	await harness.physics_frame
	await harness.physics_frame
	lancer.global_position = Vector2(320, 300)
	lancer.knockback_velocity = 560.0
	for i in range(10):
		lancer._tick_timers(1.0 / 60.0)
	harness.check(lancer.global_position.x < 335.0 and is_zero_approx(lancer.knockback_velocity),
		"ISS-14 knockback_velocity still stops cleanly at a real StaticBody2D wall")

	RETIRE.retire_tree(stage)
	stage.queue_free()
	await harness.process_frame
	await harness.process_frame


static func _check_iss15_vault_kinematics_real_physics(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	_make_box_body(stage, Vector2(400, 350), Vector2(1400, 20))
	var player := _make_real_player(stage, Vector2(290, 340))
	# Sealed trial lock door 36px ahead of hunter center (12px ahead of leading edge < 40px min_runway).
	var lock_door := _make_box_body(stage, Vector2(252, 240), Vector2(24, 220))
	await harness.physics_frame
	await harness.physics_frame

	# 1. Forward static wall / sealed door probe rejects ground vault even inside wide movement limits.
	var hunter: Area2D = ENEMY_ACTOR.new()
	hunter.configure({"id": "iss15_door_hunter", "kind": "root_cage_hunter", "hp": 10}, "")
	hunter.position = Vector2(200, 300)
	stage.add_child(hunter)
	hunter.set_physics_process(false)
	hunter.set_platform_movement_bounds(0.0, 900.0)
	var pounce := _find_command(hunter, "cage_pounce")
	harness.check(not hunter._attack_can_reach_target(pounce, player, true),
		"ISS-15 ground vault is rejected when facing a real StaticBody2D sealed door within min_runway")

	# 1b. Default min_runway applies when omitted; explicit min_runway=0 overrides even if legacy vault_min_runway exists.
	var implicit_vault := pounce.duplicate(true)
	implicit_vault.erase("min_runway")
	harness.check(not hunter._attack_can_reach_target(implicit_vault, player, true),
		"ISS-15 ground vault without explicit min_runway enforces default 40px runway against sealed door")
	hunter.ai_profile["vault_min_runway"] = 999.0
	var zero_runway := pounce.duplicate(true)
	zero_runway["min_runway"] = 0
	harness.check(hunter._attack_can_reach_target(zero_runway, player, true),
		"ISS-15 legacy vault_min_runway no longer overrides explicit per-move min_runway=0")
	hunter.ai_profile.erase("vault_min_runway")

	# 1c. Opening the door (or standing far enough back, even with Player directly in front) restores vault eligibility.
	lock_door.queue_free()
	await harness.physics_frame
	await harness.physics_frame
	player.global_position = Vector2(235, 340)
	await harness.physics_frame
	harness.check(hunter._attack_can_reach_target(pounce, player, true),
		"ISS-15 removing sealed door re-opens vault even with real Player standing immediately in front")

	# 2. Diagonal overhanging eave corner (clear straight above launch X, blocking diagonally
	#    ahead of launch X) triggers default land_on_rise_block and halts ground ice-skating.
	var eave_stage := FIXTURES.MotionStage.new()
	harness.root.add_child(eave_stage)
	var eave := _make_box_body(eave_stage, Vector2(112, 189), Vector2(140, 12))
	await harness.physics_frame
	await harness.physics_frame
	var diver := FIXTURES.make_enemy(eave_stage, "vault")
	diver.locomotion = "ground"
	diver.global_position = Vector2(0, 300)
	diver.attack_start_position = Vector2(0, 300)
	diver.hurtbox_size = Vector2(20, 40)
	diver.hurtbox_offset = Vector2(0, -20)
	diver.state_timer = 0.75
	# Deliberately omit land_on_rise_block to prove engine default is true for non-Boss ground vault.
	diver.active_attack = {"id": "eave_vault", "type": "vault", "active": 0.75, "recover": 0.6, "lunge_speed": 260.0, "jump_height": 130.0, "damage": 1}
	for step in range(24):
		diver._update_active(1.0 / 60.0)
	harness.check(diver.vault_rise_blocked and diver.vault_rise_landed and is_equal_approx(diver.position.y, 300.0),
		"ISS-15 diagonal vault hitting an overhanging eave corner triggers default land_on_rise_block and lands early")
	var landed_x: float = diver.position.x
	for step in range(15):
		if diver.state != "active":
			break
		diver._update_active(1.0 / 60.0)
	harness.check(is_equal_approx(diver.position.x, landed_x),
		"ISS-15 rise-blocked vault zeroes horizontal lunge speed once back on the ground (no 0.3s ice-skating)")
	# Explicit land_on_rise_block: false still opts out.
	var opt_out_vault := FIXTURES.make_enemy(eave_stage, "vault")
	opt_out_vault.locomotion = "ground"
	opt_out_vault.global_position = Vector2(0, 300)
	opt_out_vault.attack_start_position = Vector2(0, 300)
	opt_out_vault.state_timer = 0.75
	opt_out_vault.active_attack = {"id": "opt_out_vault", "type": "vault", "active": 0.75, "lunge_speed": 260.0, "jump_height": 130.0, "land_on_rise_block": false}
	for step in range(12):
		opt_out_vault._update_active(1.0 / 60.0)
	harness.check(not opt_out_vault.vault_rise_blocked,
		"ISS-15 explicit land_on_rise_block=false opt-out remains respected")
	eave.queue_free()
	eave_stage.queue_free()

	# 3. Vault vertical landing box bottom aligns with real EnemyGroundBody feet (~8.3px gap eliminated).
	var ledge_stage := FIXTURES.MotionStage.new()
	harness.root.add_child(ledge_stage)
	var upper_y := 268.0
	_make_box_body(ledge_stage, Vector2(300, upper_y + 10.0), Vector2(400, 20))
	var real_hunter: Area2D = ENEMY_ACTOR.new()
	real_hunter.configure({"id": "iss15_align_hunter", "kind": "root_cage_hunter", "hp": 10}, "")
	real_hunter.position = Vector2(300, 200)
	ledge_stage.add_child(real_hunter)
	real_hunter.set_physics_process(false)
	await harness.physics_frame
	await harness.physics_frame
	var real_pounce := _find_command(real_hunter, "cage_pounce")
	real_hunter.state = "active"
	real_hunter.attack_start_position = Vector2(300, 300)
	real_hunter.attack_elapsed = float(real_pounce.get("active", 0.6)) * 0.5
	real_hunter.state_timer = float(real_pounce.get("active", 0.6)) * 0.5
	real_hunter.active_attack = real_pounce.duplicate(true)
	real_hunter.active_attack["lunge_speed"] = 0.0
	for step in range(24):
		if real_hunter.state != "active":
			break
		real_hunter._update_active(1.0 / 60.0)
	var pre_handoff_y: float = real_hunter.global_position.y
	var expected_standing_y: float = upper_y - real_hunter.ground_body.feet_offset.y
	harness.check(absf(pre_handoff_y - expected_standing_y) <= 1.5,
		"ISS-15 vault descent stops flush with ground_body feet (no 8.3px floor sink: y=%.2f expected=%.2f)"
			% [pre_handoff_y, expected_standing_y])
	for step in range(10):
		await harness.physics_frame
		real_hunter._apply_step_locomotion(1.0 / 60.0, null, null, real_hunter.global_position, true, false)
		if real_hunter.ground_body.is_on_floor():
			break
	var handoff_shift: float = absf(real_hunter.global_position.y - pre_handoff_y)
	harness.check(real_hunter.ground_body.is_on_floor() and handoff_shift <= 1.5,
		"ISS-15 handoff to enemy_ground_body has <= 1.5px vertical delta (got %.2f)" % handoff_shift)
	RETIRE.retire_tree(ledge_stage)
	ledge_stage.queue_free()

	# 4. land_after_vault() enforces _clamp_movement_bounds() and steep-slope timeout prevents AI deadlock.
	var slope_stage := FIXTURES.MotionStage.new()
	harness.root.add_child(slope_stage)
	var steep := StaticBody2D.new()
	var steep_poly := CollisionPolygon2D.new()
	# 65-degree steep slope (not a walkable floor, pushes sliding body right past platform_max_x=200).
	steep_poly.polygon = PackedVector2Array([
		Vector2(140, 220), Vector2(260, 480), Vector2(140, 480)
	])
	steep.add_child(steep_poly)
	slope_stage.add_child(steep)
	var stuck_actor: Area2D = ENEMY_ACTOR.new()
	stuck_actor.configure({"id": "iss15_slope_hunter", "kind": "root_cage_hunter", "hp": 10}, "")
	stuck_actor.position = Vector2(185, 250)
	slope_stage.add_child(stuck_actor)
	stuck_actor.set_physics_process(false)
	stuck_actor.set_platform_movement_bounds(120.0, 200.0)
	stuck_actor.state = "patrol"
	stuck_actor.vault_needs_ground_landing = true
	await harness.physics_frame
	await harness.physics_frame
	var stayed_in_bounds := true
	var released_landing := false
	for tick in range(100):
		await harness.physics_frame
		stuck_actor._apply_step_locomotion(1.0 / 60.0, null, null, stuck_actor.global_position, true, false)
		if stuck_actor.global_position.x > 200.05 or stuck_actor.global_position.x < 119.95:
			stayed_in_bounds = false
		if not stuck_actor.vault_needs_ground_landing:
			released_landing = true
			break
	harness.check(stayed_in_bounds, "ISS-15 land_after_vault clamps horizontal slide within movement bounds")
	harness.check(released_landing, "ISS-15 steep-slope timeout releases vault_needs_ground_landing to prevent AI deadlock")

	RETIRE.retire_tree(slope_stage)
	slope_stage.queue_free()
	RETIRE.retire_tree(stage)
	stage.queue_free()
	await harness.process_frame
	await harness.process_frame


static func _check_iss11_pose_loop_role_and_phase_cleanup(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	target.position = Vector2(-80, 40)
	target.add_to_group("player")
	stage.add_child(target)

	# 1. pose_loop_role resets on begin_attack and reset_for_respawn so a second attack can reface cleanly.
	var diver := FIXTURES.Enemy.new()
	diver.configure({"id": "iss11_role_probe", "kind": "rust_diver", "hp": 10}, "")
	stage.add_child(diver)
	var vault := _find_command(diver, "diver_vault")
	diver.pose_loop_role = "recovery_reface"
	diver._begin_attack(vault)
	harness.check(diver.pose_loop_role == "", "ISS-11 begin_attack resets stale pose_loop_role")
	diver.pose_loop_role = "recovery_reface"
	diver.reset_for_respawn()
	harness.check(diver.pose_loop_role == "", "ISS-11 reset_for_respawn resets stale pose_loop_role")
	diver.free()

	# 2. Boss 55% _check_boss_phase_transition resets pose_loop_role, zeroes knockback_velocity,
	#    and immediately stops parade_voice on the exact phase_pause freeze frame.
	var boss := FIXTURES.BossSfxProbe.new()
	boss.configure({"id": "iss11_boss_phase", "kind": "silent_pilgrim_commander", "hp": 22}, "", true)
	boss.position = Vector2(500, 300)
	stage.add_child(boss)
	boss.arena_min_x = 100.0
	boss.arena_max_x = 1100.0
	var parade_stub := AudioStreamPlayer2D.new()
	parade_stub.name = "Sfx_ch05_beat_parade"
	boss.add_child(parade_stub)
	boss.parade_voice = parade_stub
	boss.state = "windup"
	boss.pose_loop_role = "recovery_reface"
	boss.knockback_velocity = 260.0
	boss.hp = 12
	var start_x: float = boss.global_position.x
	boss._step_enemy(1.0 / 60.0)
	harness.check(boss.battle_phase == 2 and boss.phase_pause > 0.0,
		"ISS-11 boss crosses 55% into phase_pause")
	harness.check(boss.pose_loop_role == "" and is_zero_approx(boss.knockback_velocity)
		and boss.parade_voice == null and parade_stub.is_queued_for_deletion(),
		"ISS-11 phase_pause frame resets pose_loop_role, zeroes knockback_velocity and stops parade_voice")
	# Advance past the full phase_pause and verify zero delayed knockback slide.
	for i in range(60):
		boss._step_enemy(1.0 / 60.0)
	harness.check(is_zero_approx(boss.knockback_velocity) and absf(boss.global_position.x - start_x) < 12.0,
		"ISS-11 residual knockback never slides boss after phase_pause ends")

	RETIRE.retire_tree(stage)
	stage.queue_free()
	await harness.process_frame
	await harness.process_frame
