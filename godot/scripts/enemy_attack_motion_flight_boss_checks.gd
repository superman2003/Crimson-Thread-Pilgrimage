extends RefCounted
## Flight dive, projectile, authored ray, combo manifest, shared contact, and Boss settle/phase SFX checks.
const FIXTURES := preload("res://scripts/enemy_attack_motion_fixture.gd")


static func run(harness: SceneTree) -> void:
	_check_moth_dust_facing(harness)
	_check_bell_mote_dive_facing(harness)
	_check_wheel_contact_shares_one_accepted_wound(harness)
	_check_authored_ray_edges(harness)
	await _check_shallow_flight_exit(harness)
	_check_flight_dive_release(harness)
	_check_elite_quake_trailing_wave(harness)
	_check_combo_manifests(harness)
	_check_authored_returning_projectile_spread(harness)
	_check_silent_bugler_volley(harness)
	_check_reflected_projectile_keeps_its_heading(harness)
	_check_crown_key_return_cruise(harness)
	_check_crown_key_wounds_per_leg(harness)
	_check_shared_body_strike_contacts(harness)
	_check_flight_dive_settle_and_release(harness)
	await _check_boss_settle_and_phase_sfx(harness)


static func _check_moth_dust_facing(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	target.position = Vector2(-110, 65)
	var moth := FIXTURES.Enemy.new()
	moth.configure({"id": "moth_recovery_facing", "kind": "bronze_moth", "hp": 4}, "")
	stage.add_child(moth)
	var command: Dictionary = moth.ai_commands[1]
	harness.check(command.id == "moth_dust" and is_equal_approx(float(command.recover), .5),
		"bronze moth retains its full half-second powder recovery")
	moth.active_attack = command
	moth.attack_direction = 1
	moth.direction = 1
	moth.state = "recover"
	moth.attack_recovery = true
	moth.state_timer = .5
	for i in range(13):
		moth._update_recover(1.0 / 60.0)
	harness.check(moth.direction == 1, "the wing follow-through is not cut short")
	for i in range(3):
		moth._update_recover(1.0 / 60.0)
	harness.check(moth.state == "recover" and moth.direction == -1 and moth.attack_direction == 1,
		"the moth tracks visually after dust release without changing committed aim")
	target.position.x = 110.0
	for i in range(12):
		moth._update_recover(1.0 / 60.0)
	harness.check(moth.direction == -1 and moth.state == "recover" and target.hits == 0,
		"one visual turn cannot add a hit or end the punish window early")
	stage.free()


static func _check_reflected_projectile_keeps_its_heading(harness: SceneTree) -> void:
	var arena := Node2D.new()
	harness.root.add_child(arena)
	var player := CharacterBody2D.new()
	player.add_to_group("player")
	player.position = Vector2(0, 420)
	arena.add_child(player)
	var projectile := preload("res://scripts/enemy_attack_effect.gd").new()
	projectile.effect_kind = "projectile"
	projectile.velocity = Vector2(240, 0)
	projectile.steering = 900.0
	projectile.reflected = true
	projectile.duration = 2.0
	projectile.add_to_group("hostile_attack")
	arena.add_child(projectile)
	projectile.set_physics_process(false)
	projectile._physics_process(0.1)
	harness.check(projectile.velocity.x > 239.0 and is_zero_approx(projectile.velocity.y),
		"a reflected homing projectile no longer turns back toward the player")
	projectile.free()
	arena.free()


static func _check_authored_ray_edges(harness: SceneTree) -> void:
	var host := Node2D.new()
	host.position = Vector2(80, -40)
	harness.root.add_child(host)
	var rect := Rect2(10, 20, 32, 40)
	var cave := preload("res://scripts/cave_world.gd").new()
	host.add_child(cave)
	cave.collision_streaming = true
	cave.solid_rects.append(rect)
	var terrain := preload("res://scripts/chapter_terrain.gd").new()
	host.add_child(terrain)
	terrain.collision_streaming = true
	terrain.collision_regions.append({"bounds": rect, "polygon": PackedVector2Array([
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])})
	var platforms := preload("res://scripts/world_platform_residency.gd").new()
	platforms.records["fixture"] = {"bounds": rect, "data": {}}
	var platform_ray := func(a: Vector2, b: Vector2) -> Dictionary: return platforms.ray_hit(host, a, b)
	for ray: Callable in [cave.rock_ray_hit, terrain.terrain_ray_hit, platform_ray]:
		for segment in [[Vector2(-10, 30), Vector2(10, 30)], [Vector2(20, 75), Vector2(20, 60)]]:
			var end := host.to_global(segment[1])
			var hit: Dictionary = ray.call(host.to_global(segment[0]), end)
			harness.check(not hit.is_empty() and end.is_equal_approx(hit.position), "sweep endpoint touches authored collision")
		harness.check(ray.call(host.to_global(Vector2(-10, 19)), host.to_global(Vector2(60, 19))).is_empty(),
			"short sweep outside the authored bounds stays clear")
	host.free()


static func _check_shallow_flight_exit(harness: SceneTree) -> void:
	var host := FIXTURES.SweepLevel.new()
	harness.root.add_child(host)
	host.world_platforms = preload("res://scripts/world_platform_residency.gd").new()
	host.world_platforms.register(host, {"id": "thick_shelf", "rect": [0, 0, 240, 160]}, Vector2(90, 160))
	host.world_platforms.register(host, {"id": "second_wall", "rect": [165, 152, 14, 70]}, Vector2(90, 160))
	await harness.physics_frame
	await harness.process_frame
	var body: StaticBody2D = host.world_platforms.resident.get("thick_shelf")
	harness.check(is_instance_valid(body) and body.get_child_count() > 0, "fixture uses the actual resident platform body")
	var node := FIXTURES.make_enemy(host, "dive")
	var sweep := preload("res://scripts/enemy_motion_sweep.gd")
	var shallow := Vector2(100, 193)
	node.position = shallow
	var down := Vector2(2, 5)
	harness.check(sweep.constrain(node, shallow, shallow + down) == shallow, "ordinary solid ray policy stays closed")
	var first: Vector2 = sweep.constrain(node, shallow, shallow + down, true)
	var second: Vector2 = sweep.constrain(node, first, first + down, true)
	harness.check(first.is_equal_approx(shallow + down) and second.is_equal_approx(shallow + 2.0 * down),
		"full level and body sweep permits two downward steps out of a pre-existing shallow overlap")
	var diagonal := Vector2(60, 25)
	var blocked: Vector2 = sweep.constrain(node, shallow, shallow + diagonal, true)
	harness.check(blocked.x > shallow.x + 1 and blocked.x < 156,
		"a separate solid body still blocks a dive made during the same release")
	for rejected in [Vector2(45, 1), Vector2(3, -2), Vector2(10, 0)]:
		harness.check(sweep.constrain(node, shallow, shallow + rejected, true) == shallow,
			"shallow escape must follow the real step and leave downwards instead of sliding or turning into the shelf")
	var deep := Vector2(100, 172)
	node.position = deep
	harness.check(sweep.constrain(node, deep, deep + Vector2(3, 30), true) == deep,
		"thickness does not increase allowable initial overlap")
	var below := Vector2(100, 212)
	node.position = below
	var into: Vector2 = sweep.constrain(node, below, below + Vector2(0, -100), true)
	harness.check(into.y >= 199 and into.y < below.y, "shallow release does not enable entry from outside")
	var live := FIXTURES.Enemy.new()
	live.configure({"id": "shallow_release_fixture", "kind": "wax_bee", "hp": 5}, "")
	host.add_child(live)
	live.hurtbox_size = Vector2(20, 40)
	live.hurtbox_offset = Vector2(0, -20)
	live.state = "active"
	live.attack_start_position = shallow
	live.attack_target = shallow + Vector2(8, 20)
	live.state_timer = 1.0
	live.active_attack = live.ai_commands[0].duplicate(true)
	live.active_attack["active"] = 1.0
	live.position = shallow
	live._update_active(.25)
	harness.check(live.position.is_equal_approx(shallow + down),
		"authored opt-in travels through active phase, collision sweep, level and resident body")
	live.free()
	host.free()


static func _check_flight_dive_release(harness: SceneTree) -> void:
	var host := FIXTURES.MotionStage.new()
	harness.root.add_child(host)
	for species in ["bronze_moth", "bell_mote", "summoned_page", "wax_bee", "falling_clapper"]:
		var node := FIXTURES.Enemy.new()
		node.configure({"id": "hover_release_fixture", "kind": species, "hp": 5}, "")
		host.add_child(node)
		var dive: Dictionary = {}
		for candidate: Dictionary in node.ai_commands:
			if candidate.get("type") == "dive":
				dive = candidate
				break
		_check_release_fixture(harness, node, dive, species)
	host.free()


static func _check_release_fixture(harness: SceneTree, node: Node2D, dive: Dictionary, species: String) -> void:
	harness.check(not dive.is_empty() and node.locomotion == "flight", "real flight dive: " + species)
	if dive.is_empty():
		return
	node.state = "windup"
	node.state_timer = .01
	node.active_attack = dive
	node.attack_start_position = Vector2(9, 0)
	node.attack_target = Vector2(100, 90)
	node.attack_direction = 1
	node.position = Vector2(30, 17)
	node._update_windup(.02)
	harness.check(node.state == "active" and node.attack_start_position == Vector2(30, 17)
		and node.attack_target == Vector2(100, 90) and node.attack_direction == 1,
		"first dive starts from the current hover while keeping aim and direction: " + species)


static func _check_combo_manifests(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	for original in [true, false]:
		var actor = load("res://scripts/enemy_actor.gd").new()
		actor.configure({"id": "combo_manifest_probe", "kind": "page_duelist", "hp": 20}, "")
		if original:
			actor.asset_path = "res://assets/sprites/original_creatures/page_duelist/manifest.json"
		stage.add_child(actor)
		actor.set_physics_process(false)
		var command: Dictionary = {}
		for candidate: Dictionary in actor.ai_commands:
			if String(candidate.get("type", "")) == "combo":
				command = candidate.duplicate(true)
				break
		harness.check(not command.is_empty(), "production duelist exposes its real combo command")
		actor._begin_attack(command)
		if original:
			harness.check(actor.authored_combat_sequences.is_empty(), "selected original manifest clears expanded choreography capabilities")
			harness.check(actor.active_attack == command and not actor.active_attack.has("combo_beats"), "original drawing set retains its authored combo clock and motion")
		else:
			harness.check(not actor.authored_combat_sequences.is_empty(), "production expanded manifest retains its choreography")
			harness.check(actor.active_attack.has("combo_beats") and not command.has("combo_beats"), "expanded combo uses authored beats without mutating the catalog command")
		actor.free()
	stage.free()


static func _check_bell_mote_dive_facing(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	target.position = Vector2(-38, 65)
	var mote := FIXTURES.Enemy.new()
	mote.configure({"id": "bell_mote_recovery_facing", "kind": "bell_mote", "hp": 3}, "")
	stage.add_child(mote)
	var command: Dictionary = mote.ai_commands[1]
	harness.check(command.id == "mote_peck" and is_equal_approx(float(command.active), .50) and is_equal_approx(float(command.recover), .70),
		"bell mote keeps its original dive and recovery lengths")
	harness.check(not mote.ai_profile.get("recovery_face_moves", {}).has("mote_seek"), "the independent seeking cast is not re-aimed")
	mote.active_attack = command
	mote.attack_direction = 1
	mote.direction = 1
	mote.state = "recover"
	mote.attack_recovery = true
	mote.state_timer = .70
	for i in range(17):
		mote._update_recover(1.0 / 60.0)
	harness.check(mote.direction == 1, "the committed dive keeps its full follow-through")
	target.position.x = -25.0
	for i in range(2):
		mote._update_recover(1.0 / 60.0)
	harness.check(mote.direction == 1, "mote dive does not flip for a near-centre crossing")
	target.position.x = -39.0
	mote.recovery_velocity_x = 29.0
	mote._update_recover(1.0 / 60.0)
	harness.check(mote.direction == 1, "mote dive does not flip against a significant late glide")
	mote._update_recover(1.0 / 60.0)
	mote._update_recover(1.0 / 60.0)
	harness.check(mote.state == "recover" and mote.direction == -1 and mote.attack_direction == 1,
		"the mote faces the crossed player once settled, without changing the committed direction")
	target.position.x = 95.0
	for i in range(19):
		mote._update_recover(1.0 / 60.0)
	harness.check(mote.direction == -1 and mote.state == "recover" and target.hits == 0, "a second crossing cannot add a hit or shorten recovery")
	mote._update_recover(1.0 / 60.0)
	harness.check(mote.state != "recover" and mote.completed_attack_count == 1 and target.hits == 0, "full dive recovery still ends on the original frame")
	stage.free()


static func _check_elite_quake_trailing_wave(harness: SceneTree) -> void:
	var arena := Node2D.new()
	harness.root.add_child(arena)
	var actor := FIXTURES.make_enemy(arena, "wave")
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var quake: Dictionary = {}
	for move: Dictionary in profiles.get("corridor_heavy", {}).get("elite", {}).get("attacks", []):
		if move.get("id") == "heavy_elite_quake":
			quake = move
			break
	harness.check(not quake.is_empty(), "real elite corridor quake command")
	if quake.is_empty():
		arena.free()
		return
	actor._spawn_command_effects(quake, false)
	var waves: Array[Node] = []
	for effect in harness.get_nodes_in_group("hostile_attack"):
		if effect.owner_actor == actor:
			waves.append(effect)
	harness.check(waves.size() == 3, "the elite quake retains three physical waves")
	if waves.size() == 3:
		harness.check(waves[0].velocity == Vector2(-210, 0) and waves[1].velocity == Vector2(210, 0),
			"original left and right fronts retain speed and direction")
		harness.check(waves[2].velocity == Vector2(-150, 0), "the trailing wave follows at its authored slower speed rather than overlapping")
		harness.check(waves[0].position == waves[2].position and waves[0].arm_delay == waves[2].arm_delay,
			"the wave origin and release timing remain shared")
		harness.check(waves[0].damage == 2 and waves[1].damage == 2 and waves[2].damage == 2,
			"per-wave damage remains unchanged")
	arena.free()


static func _check_wheel_contact_shares_one_accepted_wound(harness: SceneTree) -> void:
	var arena := Node2D.new()
	harness.root.add_child(arena)
	var target := FIXTURES.PaidTarget.new()
	arena.add_child(target)
	target.add_to_group("player")
	target.position.x = 60
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var authored: Dictionary = {}
	for move: Dictionary in data.get("waterwheel_knight", {}).get("elite", {}).get("attacks", []):
		if move.get("id") == "wheel_elite_ride":
			authored = move
			break
	harness.check(not authored.is_empty(), "real elite wheel lunge is available")
	if authored.is_empty():
		arena.free()
		return
	var wheel := FIXTURES.make_enemy(arena, "lunge")
	wheel.active_attack = authored
	wheel.damage = 2
	wheel._try_damage_player(authored)
	harness.check(target.hp == 18, "wheel strike still wounds for two")
	wheel._on_body_entered(target)
	harness.check(target.hp == 18, "body cannot add a second wound after this strike")
	target.hp = 20
	wheel.attack_execution_serial += 1
	wheel.attack_has_hit = false
	wheel.contact_timer = 0.0
	wheel._on_body_entered(target)
	harness.check(target.hp == 18, "new cast can wound through body first")
	wheel._try_damage_player(authored)
	harness.check(target.hp == 18, "strike cannot add a second wound after the body")
	target.hp = 20
	wheel.attack_execution_serial += 1
	wheel.attack_has_hit = false
	wheel.contact_timer = 0.0
	target.reject_next = true
	wheel._on_body_entered(target)
	wheel._try_damage_player(authored)
	harness.check(target.hp == 18, "a rejected body contact does not consume the real strike")
	target.hp = 20
	wheel.attack_execution_serial += 1
	wheel.attack_has_hit = false
	wheel.contact_timer = 0.0
	target.reject_next = true
	wheel._try_damage_player(authored)
	wheel._on_body_entered(target)
	harness.check(target.hp == 18, "a rejected strike does not consume the real body contact")
	target.hp = 20
	wheel.contact_timer = 0.0
	wheel.state = "recover"
	wheel._on_body_entered(target)
	harness.check(target.hp == 18, "ordinary body contact still applies outside active")
	arena.free()


static func _bugler_command(actor: Node, move_id: String) -> Dictionary:
	for move: Dictionary in actor.ai_commands:
		if move.get("id") == move_id:
			return move
	return {}


static func _check_silent_bugler_volley(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.PaidTarget.new()
	stage.add_child(target)
	var bugler := FIXTURES.Enemy.new()
	bugler.configure({"id": "bugler_volley_receipt", "kind": "silent_bugbler", "hp": 7}, "")
	stage.add_child(bugler)
	bugler.attack_direction = 1
	bugler.attack_target = Vector2(250, 40)
	var cmd := _bugler_command(bugler, "bugle_volley")
	bugler._spawn_command_effects(cmd, false)
	var first := bugler.owned_attack_effects.duplicate()
	harness.check(first.size() == 5, "silent bugler still fires five shots")
	if first.size() == 5:
		harness.check(first[0].velocity != first[1].velocity, "silent bugler retains spread")
		target.reject_next = true
		first[0]._apply_player_contact(target, first[0].position)
		first[1]._apply_player_contact(target, first[1].position)
		harness.check(target.hp == 19, "a rejected shot does not spend the volley wound")
		first[0]._apply_player_contact(target, first[0].position)
		harness.check(target.hp == 19 and not first[0].hit_player,
			"same-release sibling travels through after the first wound")
		bugler._spawn_command_effects(cmd, false)
		var next := bugler.owned_attack_effects.slice(first.size())
		harness.check(next.size() == 5, "a later release still fires five shots")
		if next.size() == 5:
			var hp_before_next := target.hp
			next[0]._apply_player_contact(target, next[0].position)
			harness.check(target.hp == hp_before_next - 1, "later shot release gets a fresh wound")
	var pulse := _bugler_command(bugler, "bugle_pulse")
	var before_pulse := bugler.owned_attack_effects.size()
	bugler._spawn_command_effects(pulse, false)
	var waves := bugler.owned_attack_effects.slice(before_pulse)
	harness.check(waves.size() == 2, "bugler pulse still releases two waves")
	if waves.size() == 2:
		harness.check(waves[0].effect_kind == "wave" and waves[1].effect_kind == "wave"
			and waves[0].velocity.x < 0.0 and waves[1].velocity.x > 0.0
			and waves[0].shared_wound_receipt.is_empty() and waves[1].shared_wound_receipt.is_empty(),
			"separate pulse remains bidirectional and outside volley accounting")

	stage.queue_free()


static func _check_authored_returning_projectile_spread(harness: SceneTree) -> void:
	var arena := Node2D.new()
	harness.root.add_child(arena)
	var wheel := FIXTURES.make_enemy(arena, "projectile")
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var authored: Dictionary = {}
	for move: Dictionary in profiles.get("echo_waterwheel_knight", {}).get("elite", {}).get("attacks", []):
		if move.get("id") == "echo_wheel_elite":
			authored = move
			break
	harness.check(not authored.is_empty(), "real returning twin-wheel command is available")
	if authored.is_empty():
		arena.free()
		return
	for side in [-1, 1]:
		wheel.attack_direction = side
		wheel.attack_target = Vector2(250 * side, -50)
		var origin := wheel.global_position + Vector2(side * 18, -22)
		var aim := (wheel.attack_target - origin).normalized()
		wheel._spawn_command_effects(authored, false)
		var shots: Array[Node] = []
		for shot in harness.get_nodes_in_group("hostile_attack"):
			if shot.owner_actor == wheel:
				shots.append(shot)
		harness.check(shots.size() == 2, "twin wheels release exactly two actual projectiles")
		if shots.size() == 2:
			var left: Vector2 = shots[0].velocity
			var right: Vector2 = shots[1].velocity
			var half := float(authored.get("spread")) * .5
			var speed := float(authored.get("projectile_speed"))
			harness.check(left.normalized().is_equal_approx(aim.rotated(-half)) and right.normalized().is_equal_approx(aim.rotated(half)),
				"both headings match the authored spread about the locked aim, facing %d" % side)
			harness.check(is_equal_approx(left.length(), speed) and is_equal_approx(right.length(), speed),
				"authored angular spread preserves projectile speed")
			harness.check(shots[0].returning and shots[1].returning, "both departing projectiles still return")
		for shot in shots:
			shot.free()
	arena.free()


static func _check_shared_body_strike_contacts(harness: SceneTree) -> void:
	var arena := FIXTURES.MotionStage.new()
	harness.root.add_child(arena)
	var target := FIXTURES.PaidTarget.new()
	arena.add_child(target)
	target.add_to_group("player")
	target.position.x = 60.0
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	for spec: Array in [
		["rust_diver", "diver_vault", "vault"],
		["drain_leech", "leech_leap", "vault"],
		["corridor_heavy", "heavy_roll", "lunge"],
		["wax_lancer", "wax_charge", "lunge"],
	]:
		var authored: Dictionary = {}
		for move: Dictionary in profiles.get(spec[0], {}).get("attacks", []):
			if move.get("id") == spec[1]:
				authored = move
				break
		harness.check(authored.get("share_body_and_strike_contact", false) == true,
			String(spec[1]) + " opts into shared body-and-strike wound receipt")
		if authored.is_empty():
			continue
		var actor := FIXTURES.make_enemy(arena, spec[2])
		actor.active_attack = authored
		actor.damage = 2
		actor.attack_execution_serial = 1
		target.hp = 20
		actor._try_damage_player(authored)
		harness.check(target.hp == 20 - int(authored.damage), String(spec[1]) + " strike wounds once")
		actor._on_body_entered(target)
		harness.check(target.hp == 20 - int(authored.damage), String(spec[1]) + " body cannot add a second wound after strike")
		target.hp = 20
		actor.attack_execution_serial += 1
		actor.attack_has_hit = false
		actor.contact_timer = 0.0
		actor._on_body_entered(target)
		harness.check(target.hp == 18, String(spec[1]) + " fresh cast can wound through body first")
		actor._try_damage_player(authored)
		harness.check(target.hp == 18, String(spec[1]) + " strike cannot add a second wound after body contact")
		target.hp = 20
		actor.attack_execution_serial += 1
		actor.attack_has_hit = false
		actor.contact_timer = 0.0
		target.reject_next = true
		actor._on_body_entered(target)
		actor._try_damage_player(authored)
		harness.check(target.hp == 20 - int(authored.damage), String(spec[1]) + " rejected body does not consume strike receipt")
		target.hp = 20
		actor.attack_execution_serial += 1
		actor.attack_has_hit = false
		actor.contact_timer = 0.0
		target.reject_next = true
		actor._try_damage_player(authored)
		actor._on_body_entered(target)
		harness.check(target.hp == 18, String(spec[1]) + " rejected strike does not consume body receipt")
		target.hp = 20
		actor.contact_timer = 0.0
		actor.state = "recover"
		actor._on_body_entered(target)
		harness.check(target.hp == 18, String(spec[1]) + " ordinary body contact still applies in recover")
		actor.free()
	for multi_beat: Array in [["page_duelist", "page_elite_flurry"], ["gear_sentinel", "gear_elite_spin"]]:
		var combo_move: Dictionary = {}
		for move: Dictionary in profiles.get(multi_beat[0], {}).get("elite", {}).get("attacks", []):
			if move.get("id") == multi_beat[1]:
				combo_move = move
				break
		harness.check(not combo_move.is_empty() and not combo_move.has("share_body_and_strike_contact"),
			String(multi_beat[1]) + " multi-beat combo does not share single wound receipt")
	arena.free()


static func _check_flight_dive_settle_and_release(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")
	for spec: Array in [
		["bronze_moth", "moth_dive", 0.32, 0.9, false],
		["summoned_page", "page_skim", 0.29, 0.7, false],
		["wax_bee", "bee_dive", 0.32, 0.85, true],
		["falling_clapper", "clapper_fall", 0.35, 1.15, true],
	]:
		var actor := FIXTURES.Enemy.new()
		actor.configure({"id": "flight_settle_" + String(spec[0]), "kind": spec[0], "hp": 5}, "")
		stage.add_child(actor)
		var face_moves: Dictionary = actor.ai_profile.get("recovery_face_moves", {})
		harness.check(is_equal_approx(float(face_moves.get(spec[1], -1.0)), float(spec[2])),
			String(spec[0]) + " authors recovery_face_moves for " + String(spec[1]))
		var cmd: Dictionary = actor.ai_commands.filter(func(row: Dictionary) -> bool: return row.id == spec[1])[0]
		harness.check(is_equal_approx(float(cmd.get("recover", 0.0)), float(spec[3])),
			String(spec[1]) + " preserves full authored recover duration")
		if bool(spec[4]):
			harness.check(cmd.get("shallow_underside_release") == true,
				String(spec[1]) + " enables shallow_underside_release")
		actor.global_position = Vector2.ZERO
		actor.spawn_position = Vector2.ZERO
		actor.active_attack = cmd
		actor.attack_direction = 1
		actor.direction = 1
		actor.state = "recover"
		actor.attack_recovery = true
		actor.state_timer = float(spec[3])
		actor.recovery_velocity_x = 0.0
		target.position = Vector2(-90, 60)
		target.hits = 0
		var settle_frames := int(floor(float(spec[2]) * 60.0)) - 1
		for i in range(settle_frames):
			actor._update_recover(1.0 / 60.0)
		harness.check(actor.direction == 1, String(spec[1]) + " holds committed dive facing before settle time")
		actor.recovery_velocity_x = 30.0
		actor._update_recover(1.0 / 60.0)
		harness.check(actor.direction == 1, String(spec[1]) + " does not flip while late glide velocity > 22")
		var turned := false
		var ticks := settle_frames + 1
		var total_frames := int(round(float(spec[3]) * 60.0))
		while actor.state == "recover" and ticks < total_frames + 5:
			actor._update_recover(1.0 / 60.0)
			ticks += 1
			if actor.state == "recover" and actor.direction == -1 and not turned:
				turned = true
				harness.check(actor.attack_direction == 1, String(spec[1]) + " turns visually without changing attack_direction")
				target.position.x = 90.0
			elif turned and actor.state == "recover":
				harness.check(actor.direction == -1, String(spec[1]) + " cannot flip twice in one recovery")
		harness.check(turned and ticks >= total_frames and ticks <= total_frames + 1 and actor.completed_attack_count == 1 and target.hits == 0,
			String(spec[1]) + " refaces once after glide slows and completes full authored recovery")
		actor.free()
	stage.free()


static func _check_boss_settle_and_phase_sfx(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var target := FIXTURES.Target.new()
	stage.add_child(target)
	target.add_to_group("player")

	for row: Array in [
		["rust_crown_guardian", "boss_moss_roots", 0.32, 1.35],
		["rust_crown_guardian", "boss_moss_stamp", 0.32, 0.95],
		["sunken_hammer_smith", "boss_shears_knots", 0.32, 1.1],
		["saltwhite_contract_judge", "boss_mantis_overhead", 0.32, 1.02],
		["saltwhite_contract_judge", "boss_mantis_flurry", 0.32, 1.24],
		["silent_crown_core", "boss_key_rings", 0.32, 1.2],
	]:
		var boss := FIXTURES.BossSfxProbe.new()
		boss.configure({"id": "settle_" + String(row[1]), "kind": row[0], "hp": 22}, "", true)
		boss.position = Vector2(600, 300)
		stage.add_child(boss)
		boss.arena_min_x = 100.0
		boss.arena_max_x = 1100.0
		var move: Dictionary = boss.ai_commands.filter(func(c: Dictionary) -> bool: return c.id == row[1])[0]
		var plant_val: float = float(move.get("face_after_plant", move.get("face_after_landing", -1.0)))
		harness.check(is_equal_approx(plant_val, float(row[2])) and is_equal_approx(float(move.get("recover", 0.0)), float(row[3])),
			String(row[1]) + " authors settle reface and preserves full recovery")
		boss.state = "recover"
		boss.attack_recovery = true
		boss.active_attack = move
		boss.direction = -1
		boss.attack_direction = -1
		boss.state_timer = float(row[3])
		target.position = Vector2(740, 340)
		var reface_tick := -1
		var ticks := 0
		var expected_ticks := int(round(float(row[3]) * 60.0))
		while boss.state == "recover" and ticks < expected_ticks + 5:
			boss._update_recover(1.0 / 60.0)
			ticks += 1
			if boss.state == "recover" and boss.direction == 1 and reface_tick < 0:
				reface_tick = ticks
				harness.check(boss.attack_direction == -1 and boss.animated_sprite.animation == &"ready_settle",
					String(row[1]) + " transitions once to ready_settle without retargeting")
				target.position = Vector2(460, 340)
			elif reface_tick > 0 and boss.state == "recover":
				harness.check(boss.direction == 1 and boss.attack_direction == -1,
					String(row[1]) + " does not flap on a second player crossing")
		harness.check(reface_tick >= 19 and reface_tick <= 22 and ticks >= expected_ticks and ticks <= expected_ticks + 1,
			String(row[1]) + " turns once after 0.32s plant and preserves full punish window")
		boss.queue_free()

	for pair: Array in [
		["broken_string_gardener", ["boss_bishop_seeds", "boss_bishop_cage"]],
		["silent_pilgrim_commander", ["boss_bride_mirror", "boss_bride_pools", "boss_bride_crescent"]],
		["silent_crown_core", ["boss_key_return"]],
	]:
		var catalog := FIXTURES.Enemy.new()
		catalog.configure({"id": "contract_" + String(pair[0]), "kind": pair[0], "hp": 22}, "", true)
		for cmd: Dictionary in catalog.ai_commands:
			if Array(pair[1]).has(cmd.id):
				harness.check(not cmd.has("face_after_plant") and not cmd.has("face_after_landing"),
					String(cmd.id) + " preserves back-3 Boss settle contract")
		catalog.free()

	for row: Array in [
		["broken_string_gardener", 22, 13, 12, "boss_ch04_phase_shift", false],
		["silent_crown_core", 28, 16, 15, "boss_ch06_phase_shift", true],
	]:
		var boss := FIXTURES.BossSfxProbe.new()
		boss.configure({"id": "phase_sfx_" + String(row[0]), "kind": row[0], "hp": row[1]}, "", true)
		boss.position = Vector2(500, 300)
		stage.add_child(boss)
		boss.arena_min_x = 100.0
		boss.arena_max_x = 1100.0
		boss.hp = int(row[2])
		boss.played.clear()
		boss.take_hit(1, 1)
		harness.check(boss.hp == int(row[3]) and boss.hp * 2 > boss.max_hp and not boss.boss_phase_shift_played
			and not boss.played.has(String(row[4])),
			String(row[0]) + " hit crossing 55% does not rely on take_hit 50% check")
		boss._physics_process(1.0 / 60.0)
		harness.check(boss.battle_phase == 2 and boss.phase_pause > 0.0 and boss.boss_phase_shift_played
			and boss.played.count(String(row[4])) == 1,
			String(row[0]) + " plays phase_shift on the exact 55% phase freeze frame")
		if bool(row[5]):
			harness.check(boss.played.count("ch06_beat_crown_resonance") == 1,
				"silent_crown_core layers ch06_beat_crown_resonance on the exact 55% phase freeze frame")
		boss.played.clear()
		var hp_before_pause_hit: int = boss.hp
		boss.take_hit(2, 1)
		harness.check(boss.hp == hp_before_pause_hit, String(row[0]) + " phase_pause blocks free damage during phase shift")
		boss.phase_pause = 0.0
		boss.take_hit(2, 1)
		boss._physics_process(1.0 / 60.0)
		harness.check(boss.hp == hp_before_pause_hit - 2 and boss.played.count(String(row[4])) == 0 and boss.played.count("ch06_beat_crown_resonance") == 0,
			String(row[0]) + " crossing 50% on a later hit never replays phase_shift")
		boss.reset_for_respawn()
		harness.check(boss.battle_phase == 1 and not boss.boss_phase_shift_played,
			String(row[0]) + " respawn resets phase_shift flag")
		boss.played.clear()
		boss.take_hit(int(row[1]), 1)
		boss._check_boss_phase_transition()
		harness.check(boss.battle_phase == 1 and not boss.boss_phase_shift_played and boss.played.count(String(row[4])) == 0,
			String(row[0]) + " lethal hit never triggers phase 2 or phase_shift")
		boss.queue_free()

	stage.queue_free()
	await harness.process_frame
	await harness.process_frame

static func _check_crown_key_return_cruise(harness: SceneTree) -> void:
	var stage := FIXTURES.MotionStage.new()
	harness.root.add_child(stage)
	var caster := FIXTURES.make_enemy(stage, "fan")
	caster.is_boss = true
	caster.global_position = Vector2(500, 300)
	var key_command := {"id":"boss_key_return", "boss_pattern":"crown_returning_keys", "returning":true}
	var z := caster._effect("projectile", Vector2(240, 300), Vector2(-225, 0), key_command, 0.0, 2.5)
	harness.check(z != null and z.velocity.x == -225, "Crown key keeps its authored outbound speed")
	if z != null:
		z.age = z.turn_after + 0.001
		for n in 42:z._physics_process(1.0 / 60.0)
		harness.check(z.velocity.x >= 210.0, "Crown key completes the turn and accelerates back instead of stalling")
		harness.check(z.global_position.x > 270.0, "Crown key actually traverses the return lane")
		for n in 105:
			if z.cancelled:break
			z._physics_process(1.0 / 60.0)
		harness.check(z.cancelled and z.global_position.distance_to(caster.global_position) <= z.radius, "Crown keys retire when they get back to their owner")
	var legacy := caster._effect("projectile", Vector2(240, 360), Vector2(-225, 0), {"returning":true}, 0.0, 2.5)
	harness.check(legacy != null and legacy.returning, "other returning projectiles keep their authored return flag")
	stage.queue_free()

static func _check_crown_key_wounds_per_leg(harness: SceneTree) -> void:
	var stage := Node2D.new()
	harness.root.add_child(stage)
	var caster := FIXTURES.make_enemy(stage, "fan")
	caster.is_boss = true
	caster.position = Vector2(500.0, 300.0)
	caster.attack_target = Vector2(300.0, 300.0)
	var player := FIXTURES.PaidTarget.new()
	stage.add_child(player)
	var command := {"id":"boss_key_return", "type":"fan", "damage":1, "shot_count":4, "spread":0.66, "projectile_speed":225.0, "boss_pattern":"crown_returning_keys", "returning":true}
	caster._spawn_command_effects(command, false)
	var shots := caster.owned_attack_effects.duplicate()
	harness.check(shots.size() == 4, "Crown volley preserves all four visible shots")
	if shots.size() == 4:
		player.reject_next = true
		harness.check(not shots[0]._apply_player_contact(player, Vector2.ZERO) and player.hp == 20,
			"a rejected Crown key does not spend the outbound wound")
		harness.check(shots[0]._apply_player_contact(player, Vector2.ZERO) and player.hp == 19,
			"an actual outbound Crown key retains its wound")
		shots[1].age = shots[1].turn_after + 0.12
		shots[1].velocity = shots[1].heading * 105.0
		harness.check(not shots[1]._apply_player_contact(player, Vector2.ZERO) and player.hp == 19,
			"a decelerating key still moving out cannot wound again")
		shots[1].velocity = -shots[1].heading * 225.0
		var before_return := player.hp
		harness.check(shots[1]._apply_player_contact(player, Vector2.ZERO) and player.hp == before_return - 1,
			"a physically returning key can still wound on the second pass")
		shots[2].age = shots[2].turn_after + 0.42
		shots[2].velocity = -shots[2].heading * 225.0
		harness.check(not shots[2]._apply_player_contact(player, Vector2.ZERO) and player.hp == before_return - 1,
			"a second returning key in the same volley does not add another wound")
		caster._spawn_command_effects(command, false)
		var before_next := player.hp
		harness.check(caster.owned_attack_effects.size() == 8 and caster.owned_attack_effects[4]._apply_player_contact(player, Vector2.ZERO) and player.hp == before_next - 1,
			"the next Crown volley has a new outbound wound")
	var legacy := command.duplicate()
	legacy.erase("boss_pattern")
	caster._spawn_command_effects(legacy, false)
	var neutral: Node2D = caster.owned_attack_effects.back()
	harness.check(neutral.shared_wound_receipt.is_empty() and (not ("return_leg_wound_receipt" in neutral) or neutral.return_leg_wound_receipt.is_empty()),
		"other returning fans keep their original contact policy")
	stage.free()
