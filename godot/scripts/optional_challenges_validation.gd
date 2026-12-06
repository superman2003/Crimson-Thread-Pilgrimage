extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## B04: optional challenge rooms and optional bosses — bypassable, revisit-safe,
## one-time rewards tied to evidence / growth, never blocking the main combat clear.
const ROUTES := preload("res://scripts/world_routes.gd")
const STATE := preload("res://scripts/world_state.gd")
const OPTIONAL_CHALLENGES := preload("res://scripts/optional_challenges.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_PROPS := preload("res://scripts/level_props.gd")
const SAVE := "user://optional_challenges_validation.json"
const CH01 := "demo_ch01_moss_bell_court"
const CH02 := "demo_ch02_rain_foundry_canal"
const CH03 := "demo_ch03_saltwhite_archive"
const CH04 := "demo_ch04_broken_string_greenhouse"
const CH05 := "demo_ch05_obsidian_pilgrim_road"
const CH06 := "demo_ch06_silent_crown_core"
var scene: Node
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func tick(count: int = 1) -> void:
	for unused in count:
		await physics_frame
		await process_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("PASS " + label)

func finish() -> void:
	print("OPTIONAL_CHALLENGES checks=%d failures=%d fixture_scope=production_world_challenge_clear_and_antibuse" % [checks, failures])
	quit(1 if failures > 0 else 0)

func wipe_save() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

func boot(resume: bool = false) -> void:
	scene = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = resume
	scene.world_save_path = SAVE
	root.add_child(scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	current_scene = scene
	await tick(4)

func travel(region: String, at: Vector2) -> void:
	var path := ROUTES.config_path(region)
	check(not path.is_empty(), "world route resolves " + region)
	if scene != null and String(scene.config.get("id", "")) == region and scene.player != null:
		scene.player.global_position = at
		scene.player.velocity = Vector2.ZERO
		scene._warm_arrival_cave()
		scene._warm_arrival_terrain()
		scene._warm_arrival_platforms()
		if scene.world_gameplay_residency != null:
			scene.world_gameplay_residency.warm_arrival(scene, at)
		scene.player.reset_camera_after_arrival()
		scene._update_room_visit()
		await tick(4)
		scene.player.debug_invulnerable = true
		return
	scene._travel_world(path, at)
	await tick(10)
	if scene.player != null:
		scene.player.debug_invulnerable = true

func challenge(region_challenge_id: String) -> Dictionary:
	return scene._optional_challenge(region_challenge_id)

func check_counterweight_jump_strip() -> void:
	var ledges := {}
	for platform in scene.config.platforms:
		if platform.id in ["wi_floor", "wi_up", "cw_niche"]:
			ledges[platform.id] = scene._rect2(platform.rect)
	check(ledges.size() == 3, "counterweight keeps the interior floor, step and niche")
	if ledges.size() != 3:
		return
	var body: RectangleShape2D = scene.player.get_node("CollisionShape2D").shape
	var niche: Rect2 = ledges["cw_niche"]
	var step: Rect2 = ledges["wi_up"]
	var floor_rect: Rect2 = ledges["wi_floor"]
	var gap := step.position.x - niche.end.x
	check(gap >= body.size.x + 12.0, "counterweight vertical strip fits the real player with room to steer")
	check(niche.end.x >= floor_rect.position.x and step.position.x <= floor_rect.end.x, "the full counterweight strip is above the actual interior floor")
	check(step.position.y == 4230 and niche.position.y == 4140 and floor_rect.position.y == 4330, "counterweight strip preserves the landing heights")


func free_challenge_foes() -> void:
	for node in scene.get_tree().get_nodes_in_group("enemy"):
		if not node.has_meta("optional_challenge_id"):
			continue
		if node.has_method("_cancel_attack_effects"):
			node._cancel_attack_effects()
		node.queue_free()
	await tick(2)

func challenge_enemy(spawn_id: String) -> Area2D:
	for node in scene.get_tree().get_nodes_in_group("enemy"):
		if String(node.get("spawn_id")) == spawn_id and node.has_meta("optional_challenge_id"):
			return node as Area2D
	return null

func check_tongue_overhead_exit(data: Dictionary) -> void:
	var player: CharacterBody2D = scene.player
	var origin := Vector2(2708, 2899.925)
	var apex := Vector2(2708, 2721)
	var flag := String(data.clear_flag)
	var wallet: int = scene.currency_count
	var evidence: int = scene.inventory_counts.get("evidence_bell_tongue_echo", 0)
	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	var clapper := challenge_enemy("CH06_N1")
	var larva := challenge_enemy("CH06_N2")
	var lock: Node = scene.challenge_arena_lock_body
	check(clapper != null and larva != null and is_instance_valid(lock), "ch06 overhead exit fixture starts with both actors and a locked west gate")
	player.global_position = apex
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(3)
	check(scene.current_room_id == "core_shaft" and not player.is_on_floor(), "ch06 overhead apex is airborne in the shaft room")
	check(not scene.has_meta("_optional_challenge_overhead_dodge") and String(scene.challenge_overhead_dodge.get("room_id", "")) == "core_shaft",
		"ch06 overhead dodge tracks state in managed region_runtime field without dynamic meta")
	check(scene.active_challenge_id == data.id and is_instance_valid(lock) and scene.challenge_arena_lock_body == lock and challenge_enemy("CH06_N1") == clapper and challenge_enemy("CH06_N2") == larva, "ch06 airborne shaft excursion preserves the same fight and gate")
	# West half of the vault sits under ring_west (x in [2530, 2635]); a high
	# jump above CH06_N1 must also stay alive until grounded in ring_west.
	player.global_position = Vector2(2580, 2710)
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(3)
	check(scene.current_room_id == "ring_west" and not player.is_on_floor(), "ch06 west overhead apex is airborne in ring_west")
	check(scene.active_challenge_id == data.id and is_instance_valid(lock) and scene.challenge_arena_lock_body == lock and challenge_enemy("CH06_N1") == clapper and challenge_enemy("CH06_N2") == larva, "ch06 airborne ring_west excursion preserves the same fight and gate")
	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id == data.room_id and scene.active_challenge_id == data.id, "ch06 landing back in the vault continues the trial")
	player.global_position = Vector2(3039, 2890)
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id != data.room_id and scene.active_challenge_id.is_empty() and scene.challenge_arena_lock_body == null, "ch06 actual east exit ends the fight and opens the gate")
	check(scene.currency_count == wallet and int(scene.inventory_counts.get("evidence_bell_tongue_echo", 0)) == evidence and not scene.story_flags.get(flag, false), "ch06 leaving does not award currency, evidence, or first clear")

	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	player.global_position = Vector2(2920, 2648)
	player.velocity = Vector2.ZERO
	await tick(19)
	check(scene.current_room_id == "core_shaft" and player.is_on_floor(), "ch06 fixture lands on actual shaft terrain")
	check(scene.active_challenge_id.is_empty() and scene.challenge_arena_lock_body == null and not scene.story_flags.get(flag, false), "ch06 a grounded shaft departure still ends the fight without a clear")
	await free_challenge_foes()

	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	player.global_position = Vector2(2460, 2650)
	player.velocity = Vector2.ZERO
	await tick(19)
	check(scene.current_room_id == "ring_west" and player.is_on_floor(), "ch06 fixture lands on actual ring_west terrain")
	check(scene.active_challenge_id.is_empty() and scene.challenge_arena_lock_body == null and not scene.story_flags.get(flag, false), "ch06 a grounded ring_west departure still ends the fight without a clear")
	await free_challenge_foes()

	# Horizontal out-of-well airborne exit (west into ring_west outside bell_tongue_vault) aborts without waiting for floor touch.
	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	player.global_position = Vector2(2580, 2710)
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(2)
	check(scene.current_room_id == "ring_west" and not player.is_on_floor() and scene.active_challenge_id == data.id,
		"ch06 horizontal out-of-well fixture starts airborne inside the chamber well")
	player.global_position = Vector2(2260, 2450)
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(2)
	check(scene.current_room_id == "ring_west" and not player.is_on_floor(), "ch06 horizontal out-of-well fixture stays airborne in ring_west")
	check(scene.active_challenge_id.is_empty() and scene.challenge_overhead_dodge.is_empty() and scene.challenge_arena_lock_body == null,
		"ch06 airborne horizontal departure beyond the chamber well aborts immediately")
	await free_challenge_foes()

	# Prolonged wall-cling / airborne hover inside an overhead room expires by timeout.
	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	player.global_position = apex
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(2)
	check(scene.current_room_id == "core_shaft" and not player.is_on_floor() and scene.active_challenge_id == data.id,
		"ch06 prolonged hover fixture starts airborne in core_shaft")
	player.set_physics_process(false)
	for step in range(5):
		OPTIONAL_CHALLENGES.tick_knockback_exit(scene, 0.5)
	player.set_physics_process(true)
	await tick(2)
	check(scene.active_challenge_id.is_empty() and scene.challenge_overhead_dodge.is_empty() and scene.challenge_arena_lock_body == null,
		"ch06 prolonged overhead hover without landing expires instead of stalling the trial")
	await free_challenge_foes()


func check_tongue_overhead_knockback_landing(data: Dictionary) -> void:
	var player: CharacterBody2D = scene.player
	var origin := Vector2(2708, 2899.925)
	var flag := String(data.clear_flag)
	var wallet: int = scene.currency_count
	var evidence: int = int(scene.inventory_counts.get("evidence_bell_tongue_echo", 0))
	for return_in_time in [true, false]:
		player.debug_invulnerable = true
		player.global_position = origin
		player.velocity = Vector2.ZERO
		player.hurt_timer = 0.0
		player.mercy_timer = 0.0
		player.arrival_guard_timer = 0.0
		player.hp = player.max_hp
		await tick(3)
		scene._start_optional_challenge(data)
		await tick(2)
		var clapper := challenge_enemy("CH06_N1")
		var lock: Node = scene.challenge_arena_lock_body
		# Knock the player airborne into core_shaft above its ledge, then let real physics land them.
		player.global_position = Vector2(2920, 2670)
		player.velocity = Vector2.ZERO
		player.debug_invulnerable = false
		check(player.take_damage(1, player.global_position + Vector2(-40, 0), false),
			"ch06 overhead knockback takes real nonlethal damage (return=%s)" % str(return_in_time))
		player.debug_invulnerable = true
		player.velocity.x = 0.0
		player.velocity.y = 80.0
		var landed_in_shaft := false
		for step in range(30):
			await tick()
			if scene.current_room_id == "core_shaft" and player.is_on_floor():
				landed_in_shaft = true
				break
		check(landed_in_shaft, "ch06 knockback player lands on actual core_shaft ledge (return=%s)" % str(return_in_time))
		check(scene.active_challenge_id == String(data.id) and scene.challenge_exit_grace_remaining > 0.0
			and scene.challenge_overhead_dodge.is_empty() and is_instance_valid(clapper) and is_instance_valid(lock),
			"ch06 overhead knockback landing enters knockback_return_seconds instead of 0-frame abort (return=%s)" % str(return_in_time))
		if return_in_time:
			player.global_position = origin
			player.velocity = Vector2.ZERO
			await tick(4)
			check(scene.current_room_id == String(data.room_id) and scene.challenge_exit_grace_remaining == 0.0
				and scene.active_challenge_id == String(data.id) and challenge_enemy("CH06_N1") == clapper
				and scene.challenge_arena_lock_body == lock,
				"ch06 returning from overhead knockback ledge within grace continues the original trial")
			scene._clear_active_challenge(false)
			await tick(2)
		else:
			player.set_physics_process(false)
			var remaining := float(scene.challenge_exit_grace_remaining)
			for step in range(8):
				OPTIONAL_CHALLENGES.tick_knockback_exit(scene, maxf(0.15, remaining / 4.0))
			player.set_physics_process(true)
			await tick(2)
			check(scene.active_challenge_id.is_empty() and scene.challenge_exit_grace_remaining == 0.0
				and scene.challenge_arena_lock_body == null and not is_instance_valid(clapper)
				and scene.currency_count == wallet and int(scene.inventory_counts.get("evidence_bell_tongue_echo", 0)) == evidence
				and not bool(scene.story_flags.get(flag, false)),
				"ch06 staying on overhead knockback ledge past grace expires the trial without reward")
		await free_challenge_foes()


func check_schema_and_default_grace() -> void:
	check(not OPTIONAL_CHALLENGES._is_airborne_overhead_room({"airborne_overhead_room": "core_shaft"}, "core_shaft"),
		"deprecated singular airborne_overhead_room key is no longer accepted")
	check(OPTIONAL_CHALLENGES._is_airborne_overhead_room({"airborne_overhead_rooms": ["core_shaft"]}, "core_shaft"),
		"plural airborne_overhead_rooms array is accepted")
	for region_id in [CH01, CH02, CH03, CH04, CH05, CH06]:
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(region_id)))
		for entry in raw.get("optional_challenges", []):
			if entry is Dictionary:
				check(not entry.has("airborne_overhead_room"),
					"%s %s migrates off deprecated airborne_overhead_room" % [region_id, String(entry.get("id", ""))])
	# Verify engine default spawn_contact_grace_seconds=0.2 applies when omitted, and explicit 0.0 overrides it.
	var base_trial := challenge("ch06_bell_tongue_trial").duplicate(true)
	base_trial.erase("spawn_contact_grace_seconds")
	scene.player.global_position = Vector2(2708, 2899.925)
	scene.player.velocity = Vector2.ZERO
	await tick(2)
	scene._start_optional_challenge(base_trial)
	var default_foe := challenge_enemy("CH06_N2")
	check(default_foe != null and default_foe.contact_timer >= 0.15,
		"omitted spawn_contact_grace_seconds falls back to engine default 0.2s")
	scene._clear_active_challenge(false)
	await free_challenge_foes()
	var zero_trial := base_trial.duplicate(true)
	zero_trial["spawn_contact_grace_seconds"] = 0.0
	scene._start_optional_challenge(zero_trial)
	var zero_foe := challenge_enemy("CH06_N2")
	check(zero_foe != null and is_zero_approx(zero_foe.contact_timer),
		"explicit spawn_contact_grace_seconds=0.0 overrides engine default")
	scene._clear_active_challenge(false)
	await free_challenge_foes()


func check_tongue_overhead_victory(data: Dictionary) -> void:
	var player: CharacterBody2D = scene.player
	var flag := String(data.clear_flag)
	var evidence: int = scene.inventory_counts.get("evidence_bell_tongue_echo", 0)
	player.global_position = Vector2(2708, 2899.925)
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	var ordinary := Area2D.new()
	ordinary.add_to_group("enemy")
	scene.add_child(ordinary)
	player.global_position = Vector2(2708, 2721)
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(3)
	check(scene.current_room_id == "core_shaft" and not player.is_on_floor() and scene.active_challenge_id == data.id, "ch06 final hits can land while the player is still airborne in the shaft")
	for id in scene.challenge_alive_ids.duplicate():
		scene._on_challenge_enemy_died(String(id))
	check(scene.active_challenge_id.is_empty() and scene.story_flags.get(flag, false) and int(scene.inventory_counts.get("evidence_bell_tongue_echo", 0)) == evidence + 1, "ch06 airborne victory closes the fight and pays exactly once")
	player.global_position = Vector2(2920, 2648)
	player.velocity = Vector2.ZERO
	await tick(19)
	check(scene.current_room_id == "core_shaft" and player.is_on_floor(), "ch06 airborne winner subsequently lands on shaft terrain")
	check(is_instance_valid(ordinary) and not ordinary.is_queued_for_deletion(), "ch06 landing after victory does not remove ordinary enemies")
	if is_instance_valid(ordinary):
		ordinary.queue_free()
	await free_challenge_foes()


func check_tongue_clapper_dive(data: Dictionary) -> void:
	var player: CharacterBody2D = scene.player
	player.global_position = Vector2(2680, 2899.925)
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	var clapper := challenge_enemy("CH06_N1")
	check(clapper != null, "ch06 clapper spawns in the live tongue vault")
	if clapper != null:
		var dive_origin := Vector2.ZERO
		var saw_dive := false
		var saw_recovery := false
		var travel := 0.0
		for unused in range(260):
			await tick()
			if not is_instance_valid(clapper):
				break
			var attack: Dictionary = clapper.get("active_attack")
			var phase := String(clapper.get("state"))
			if attack.get("id") != "clapper_fall":
				continue
			if phase == "active" and not saw_dive:
				saw_dive = true
				dive_origin = clapper.get("attack_start_position")
			if saw_dive and phase in ["active", "recover"]:
				travel = maxf(travel, clapper.global_position.distance_to(dive_origin))
				if phase == "recover":
					saw_recovery = true
					break
		check(saw_dive and saw_recovery, "ch06 clapper completes its marked dive and starts recovery")
		check(travel >= 60.0, "ch06 clapper can leave its hover instead of diving in place")
	scene._clear_active_challenge(false)
	await tick(2)


func run_challenge_clear(challenge_id: String, evidence_id: String) -> void:
	var data := challenge(challenge_id)
	check(not data.is_empty(), challenge_id + " is authored on the active region")
	var clear_flag := String(data.get("clear_flag", ""))
	check(not clear_flag.is_empty(), challenge_id + " records a clear flag")
	check(not bool(scene.story_flags.get(clear_flag, false)), challenge_id + " starts uncleared")
	var shrine_id := String(data.get("shrine", {}).get("id", ""))
	var shrine: Area2D = LEVEL_HOST.find(scene, shrine_id)
	check(shrine != null, challenge_id + " shrine exists in the live region")
	var before_currency: int = scene.currency_count
	var drop := String(scene.config.get("enemy_drop_item", ""))
	var before_mats: int = int(scene.inventory_counts.get(drop, 0))
	var before_evidence: int = int(scene.inventory_counts.get(evidence_id, 0))
	var before_defeated: int = scene.enemy_defeated
	var before_total: int = scene.enemy_total
	if scene.player != null:
		scene.player.energy = mini(30, maxi(0, scene.player.max_energy - 21))
	var before_energy: int = scene.player.energy if scene.player != null else 0
	scene._start_optional_challenge(data)
	await tick(4)
	check(scene.active_challenge_id == challenge_id, challenge_id + " becomes the active challenge")
	check(scene.challenge_arena_lock_body != null and is_instance_valid(scene.challenge_arena_lock_body), challenge_id + " seals the entrance while active")
	check(scene.challenge_alive_ids.size() == data.get("enemies", []).size(), challenge_id + " spawns every authored challenge enemy")
	check(scene.enemy_total == before_total, challenge_id + " does not inflate the region's combat-clear total")
	# Each foe must stand on real floor, then fall to real hits through its died signal.
	for spawn in data.get("enemies", []):
		var spawn_id := String(spawn.get("id", ""))
		var enemy := challenge_enemy(spawn_id)
		check(enemy != null, challenge_id + " foe " + spawn_id + " is live in the region")
		if enemy == null:
			continue
		# A spawn point off its floor is silently moved to the nearest other floor,
		# which can be a different room the player never reaches mid-trial.
		# Fliers hover above their floor point; judge them by that floor point.
		# Like the floor ray below, use physical feet for room membership.
		# An attack can move the displayed anchor above this room while the body stays planted.
		var ground_point: Vector2 = enemy.ground_body.global_position if is_instance_valid(enemy.ground_body) else enemy.global_position + Vector2(0, float(enemy.hover_height))
		check(String(scene._room_for_position(ground_point).get("id", "")) == String(data.get("room_id", "")), challenge_id + " foe " + spawn_id + " spawns inside the trial room")
		if String(enemy.locomotion) != "flight":
			# Attack presentation can offset the actor anchor from the physical
			# body. Measure floor support from the locomotion feet instead.
			var feet: Vector2 = enemy.ground_body.global_position if is_instance_valid(enemy.ground_body) else enemy.global_position
			var ray := PhysicsRayQueryParameters2D.create(feet + Vector2(0, -8), feet + Vector2(0, 80), 1)
			ray.collide_with_areas = false
			check(not enemy.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(), challenge_id + " foe " + spawn_id + " stands on floor")
		for attempt in 40:
			if not scene.challenge_alive_ids.has(spawn_id):
				break
			# Strike from its back as well: front-guard elites block head-on hits.
			if is_instance_valid(enemy) and not enemy.dying:
				enemy.take_hit(99, int(enemy.direction))
			await tick(2)
		check(not scene.challenge_alive_ids.has(spawn_id), challenge_id + " foe " + spawn_id + " dies to real hits")
	check(scene.active_challenge_id.is_empty(), challenge_id + " clears the active challenge after the last foe")
	check(scene.challenge_arena_lock_body == null or not is_instance_valid(scene.challenge_arena_lock_body), challenge_id + " opens the seal after clear")
	check(bool(scene.story_flags.get(clear_flag, false)), challenge_id + " writes the clear flag")
	var reward: Dictionary = data.get("reward", {})
	check(scene.currency_count == before_currency + int(reward.get("currency", 0)), challenge_id + " pays only the one-time clear reward, no per-foe loot")
	check(int(scene.inventory_counts.get(drop, 0)) == before_mats + int(reward.get("material_amount", 0)), challenge_id + " pays materials once")
	check(not reward.has("unlock_event") and not reward.has("unlock_events"), challenge_id + " does not re-grant a charm or tool an NPC already teaches")
	check(int(scene.inventory_counts.get(evidence_id, 0)) == before_evidence + int(reward.get("item_amount", 1)), challenge_id + " grants its evidence / growth item once")
	check(scene.enemy_defeated == before_defeated, challenge_id + " never advances the region's combat-clear counter")
	check(scene.player != null and scene.player.energy == before_energy, challenge_id + " challenge kills and the clear reward grant no energy")
	# Anti-farm: starting again after clear must no-op on rewards.
	var currency_after: int = scene.currency_count
	var evidence_after: int = int(scene.inventory_counts.get(evidence_id, 0))
	scene._activate_challenge_shrine(shrine)
	await tick(2)
	check(scene.active_challenge_id.is_empty(), challenge_id + " refuses to restart after clear")
	check(scene.currency_count == currency_after and int(scene.inventory_counts.get(evidence_id, 0)) == evidence_after, challenge_id + " cannot be farmed for a second reward")
	# Direct grant path is also latched.
	scene._grant_optional_challenge_reward(data)
	check(scene.currency_count == currency_after and int(scene.inventory_counts.get(evidence_id, 0)) == evidence_after, challenge_id + " grant helper stays latched by the clear flag")


func run_tracking_hunt_gate(challenge_id: String, evidence_id: String) -> void:
	var data := challenge(challenge_id)
	check(not data.is_empty(), challenge_id + " is authored on the active region")
	check(String(data.get("kind", "")) == "tracking_hunt", challenge_id + " is a tracking hunt")
	var tracks: Array = data.get("tracks", [])
	check(tracks.size() >= 2, challenge_id + " authors at least two tracks")
	var shrine_id := String(data.get("shrine", {}).get("id", ""))
	var shrine: Area2D = LEVEL_HOST.find(scene, shrine_id)
	check(shrine != null, challenge_id + " quarry shrine exists")
	# Before tracks: shrine must refuse to start.
	scene._activate_challenge_shrine(shrine)
	await tick(2)
	check(scene.active_challenge_id.is_empty(), challenge_id + " refuses to start before tracks are found")
	for track in tracks:
		var track_id := String(track.get("id", ""))
		var area: Area2D = LEVEL_HOST.find(scene, track_id)
		check(area != null, challenge_id + " track " + track_id + " exists in the live region")
		var flag := String(track.get("flag", ""))
		check(not bool(scene.story_flags.get(flag, false)), challenge_id + " track " + track_id + " starts unread")
		scene._activate_hunt_track(area)
		await tick(2)
		check(bool(scene.story_flags.get(flag, false)), challenge_id + " track " + track_id + " writes its flag")
	check(scene._challenge_tracks_ready(data), challenge_id + " becomes ready after all tracks")
	await run_challenge_clear(challenge_id, evidence_id)

# Production room/host fixture; position the player near the west edge,
# then let the real nonlethal damage path and physics cross it.
func root_hunt_knockback_exit(data: Dictionary, return_to_room: bool) -> void:
	var player: CharacterBody2D = scene.player
	var wallet: int = scene.currency_count
	var evidence: int = int(scene.inventory_counts.get("evidence_root_track", 0))
	var inner := Vector2(2348, 1878)
	player.debug_invulnerable = true
	player.global_position = inner
	player.velocity = Vector2.ZERO
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	await tick(3)
	check(scene.current_room_id == "root_vault", "root hunt knockback starts inside the west edge")
	scene._start_optional_challenge(data)
	await tick(2)
	var quarry := challenge_enemy("CH04_H1")
	var seal: Node = scene.challenge_arena_lock_body
	player.debug_invulnerable = false
	var source := player.global_position + Vector2(60, 0)
	check(player.take_damage(1, source, false), "root hunt test takes real nonlethal knockback")
	player.debug_invulnerable = true
	for elapsed in 50:
		await tick()
		if scene.current_room_id != "root_vault":
			break
	var outside: String = scene.current_room_id
	check(outside != "root_vault" and player.hp > 0 and player.hurt_timer > 0.0, "live hurt player crosses the west room boundary")
	check(scene.active_challenge_id == String(data.get("id", "")) and is_instance_valid(quarry) and is_instance_valid(seal), "knockback exit preserves the active quarry and seal")
	player.debug_invulnerable = true
	if return_to_room:
		player.global_position = inner + Vector2(52, -12)
		player.velocity = Vector2.ZERO
		await tick(62)
		check(scene.current_room_id == "root_vault" and scene.challenge_exit_grace_remaining == 0.0, "return resets the knockback exit deadline")
		check(challenge_enemy("CH04_H1") == quarry and scene.challenge_arena_lock_body == seal, "re-entry keeps the same quarry and seal")
		# A later healthy exit must not inherit the exception.
		player.global_position = Vector2(2274, 1878)
		player.velocity = Vector2.ZERO
		await tick(3)
		check(scene.active_challenge_id.is_empty(), "healthy west exit after re-entry still aborts immediately")
	else:
		# Hold the fixture just where it crossed so falling off the west
		# edge cannot drive a second room/respawn event.
		player.set_physics_process(false)
		await tick(24)
		player.hurt_timer = 0.0
		await tick(46)
		player.set_physics_process(true)
		check(scene.current_room_id == outside and player.hurt_timer <= 0.0, "timeout is checked without a second room change")
		check(scene.active_challenge_id.is_empty() and scene.challenge_exit_grace_remaining == 0.0, "remaining outside after knockback expires the trial")
	check(not is_instance_valid(quarry) and not is_instance_valid(seal) and scene.challenge_alive_ids.is_empty(), "knockback exit cleanup removes quarry and seal")
	check(scene.currency_count == wallet and int(scene.inventory_counts.get("evidence_root_track", 0)) == evidence and not bool(scene.story_flags.get("challenge_clear_ch04_root_hunt", false)), "an aborted root hunt never pays or marks a clear")
	player.global_position = Vector2(2480, 1942)
	player.velocity = Vector2.ZERO
	await tick(4)

func run() -> void:
	wipe_save()
	await boot(false)
	# Challenge room in ch01 crown splinter nook (dash-gated optional side room).
	await travel(CH01, Vector2(2060, 720))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH01, "fixture is in moss bell court")
	check(scene.config.get("optional_challenges", []).size() >= 1, "ch01 authors at least one optional challenge")
	check_ch01_e04_platform()
	# Lock push must keep the player on the shrine/enemy side (left of ch01's east wall).
	var ch01 := challenge("ch01_crown_nook_trial")
	var ch01_lock: Rect2 = scene._rect2(ch01.get("lock_rect", []))
	var ch01_inside: float = scene._challenge_lock_inside_x(ch01, ch01_lock)
	check(ch01_inside < ch01_lock.position.x, "ch01 lock inside is left of the east wall")
	scene.player.global_position = Vector2(ch01_lock.position.x + 10.0, 720)
	scene._start_optional_challenge(ch01)
	await tick(2)
	check(scene.player.global_position.x < ch01_lock.position.x, "ch01 seal push keeps the player inside left of the wall")
	scene._clear_active_challenge(false)
	await tick(2)
	await free_challenge_foes()
	# A spawn `_enemy` does not return must not stay in the alive set, or the
	# trial can never clear by kills. The validation seam stands in for that null.
	scene.challenge_spawn_null_ids_for_validation = {"CH01_N2": true}
	scene._start_optional_challenge(ch01)
	await tick(3)
	check(scene.challenge_alive_ids.has("CH01_N1") and not scene.challenge_alive_ids.has("CH01_N2"), "a failed challenge spawn is not latched in the alive set")
	check(challenge_enemy("CH01_N2") == null, "a failed challenge spawn leaves no foe")
	scene._clear_active_challenge(false)
	await free_challenge_foes()
	scene.challenge_spawn_null_ids_for_validation = {"CH01_N1": true, "CH01_N2": true}
	var currency_before_fail: int = scene.currency_count
	scene._start_optional_challenge(ch01)
	await tick(2)
	check(scene.active_challenge_id.is_empty() and scene.challenge_alive_ids.is_empty(), "a trial whose spawns all fail does not stay active")
	check(scene.currency_count == currency_before_fail and not bool(scene.story_flags.get(String(ch01.get("clear_flag", "")), false)), "a fully failed spawn grants nothing and stays uncleared")
	scene.challenge_spawn_null_ids_for_validation.clear()
	await tick(2)
	# Walking out through the unsealed side ends the attempt instead of leaving
	# the seal and the foes behind.
	scene.player.global_position = Vector2(ch01_inside, 700)
	await tick(4)
	check(scene.current_room_id == String(ch01.get("room_id", "")), "ch01 fixture stands in the trial room")
	var currency_before_abort: int = scene.currency_count
	scene.player.energy = mini(30, maxi(0, scene.player.max_energy - 21))
	var energy_before_abort: int = scene.player.energy
	scene._start_optional_challenge(ch01)
	await tick(4)
	check(scene.active_challenge_id == "ch01_crown_nook_trial", "ch01 trial starts for the leave-room check")
	var farm_foe := challenge_enemy("CH01_N1")
	check(farm_foe != null, "ch01 leave-room check has a live foe")
	if farm_foe != null:
		for attempt in 40:
			if not scene.challenge_alive_ids.has("CH01_N1"):
				break
			if is_instance_valid(farm_foe) and not farm_foe.dying:
				farm_foe.take_hit(99, int(farm_foe.direction))
			await tick(2)
	check(not scene.challenge_alive_ids.has("CH01_N1"), "killing one ch01 foe removes only that spawn")
	check(scene.active_challenge_id == "ch01_crown_nook_trial", "one ch01 kill does not finish the trial")
	check(scene.player.energy == energy_before_abort, "killing one challenge foe grants no energy")
	var outside := Vector2(ch01_lock.position.x + ch01_lock.size.x + 54.0, 700)
	check(String(scene._room_for_position(outside).get("id", "")) != String(ch01.get("room_id", "")), "ch01 outside point is another room")
	scene.player.global_position = outside
	await tick(6)
	check(scene.active_challenge_id.is_empty(), "leaving the trial room ends the attempt")
	check(scene.challenge_arena_lock_body == null or not is_instance_valid(scene.challenge_arena_lock_body), "leaving the trial room opens the seal")
	check(challenge_enemy("CH01_N1") == null and challenge_enemy("CH01_N2") == null, "leaving the trial room removes the trial foes")
	check(not bool(scene.story_flags.get(String(ch01.get("clear_flag", "")), false)) and scene.currency_count == currency_before_abort and scene.player.energy == energy_before_abort, "an abandoned attempt pays nothing, grants no energy, and stays uncleared")
	scene.player.global_position = Vector2(ch01_inside, 700)
	await tick(4)
	await check_live_trial_encounter("ch01_crown_nook_trial", Vector2(1980, 720), Vector2(2040, 720), ["CH01_N1", "CH01_N2"])
	await run_challenge_clear("ch01_crown_nook_trial", "evidence_crown_echo")
	check(scene._save_world(), "challenge progress saves")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch01_crown_nook", false)), "ch01 clear flag is on disk")
	# Challenge room + tracking hunt in ch02 rain foundry (optional side content).
	await travel(CH02, Vector2(5560, 4140))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH02, "fixture is in rain foundry canal")
	check(scene.config.get("optional_challenges", []).size() >= 2, "ch02 authors challenge room and tracking hunt")
	check_counterweight_jump_strip()
	await check_counterweight_mortar_arcs()
	await check_live_trial_encounter("ch02_counterweight_trial", Vector2(5500, 4140), Vector2(5600, 4140), ["CH02_N1", "CH02_N2"])
	await run_challenge_clear("ch02_counterweight_trial", "evidence_counterweight_echo")
	# Hunt tracks live across wish board / gauge gallery; travel near the quarry shrine.
	await travel(CH02, Vector2(3200, 1740))
	await tick(6)
	var track_a: Area2D = LEVEL_HOST.find(scene, "hunt_track_ch02_canal_a")
	check(track_a != null, "canal hunt track A spawns at the wish board")
	scene._activate_hunt_track(track_a)
	await tick(2)
	await travel(CH02, Vector2(3340, 2208))
	await tick(6)
	var track_b: Area2D = LEVEL_HOST.find(scene, "hunt_track_ch02_canal_b")
	check(track_b != null, "canal hunt track B spawns in the gauge gallery")
	scene._activate_hunt_track(track_b)
	await tick(2)
	await travel(CH02, Vector2(3580, 4760))
	await tick(6)
	var hunt := challenge("ch02_canal_shadow_hunt")
	check(scene._challenge_tracks_ready(hunt), "canal hunt becomes ready after both tracks")
	var shrine_hunt: Area2D = LEVEL_HOST.find(scene, String(hunt.get("shrine", {}).get("id", "")))
	# Without tracks the shrine would refuse; with tracks, clear through the shared path.
	# Re-clear gate: wipe track readiness check already passed; run full clear.
	# Ensure shrine still refuses if we strip a track flag (anti-skip).
	scene.story_flags["hunt_track_ch02_canal_b"] = false
	scene._activate_challenge_shrine(shrine_hunt)
	await tick(2)
	check(scene.active_challenge_id.is_empty(), "canal hunt still refuses when a track is missing")
	scene.story_flags["hunt_track_ch02_canal_b"] = true
	await run_challenge_clear("ch02_canal_shadow_hunt", "evidence_canal_track")
	check(scene._save_world(), "ch02 challenge progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch02_counterweight", false)), "ch02 challenge-room clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_canal_hunt", false)), "ch02 hunt clear flag is on disk")
	# Optional boss in ch03 wax seal vault (already an optional branch).
	await travel(CH03, Vector2(4465, 2634))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH03, "fixture is in saltwhite archive")
	var ch03 := challenge("ch03_wax_optional_boss")
	var ch03_lock: Rect2 = scene._rect2(ch03.get("lock_rect", []))
	var ch03_inside: float = scene._challenge_lock_inside_x(ch03, ch03_lock)
	check(ch03_inside > ch03_lock.position.x + ch03_lock.size.x, "ch03 lock inside is right of the west wall")
	scene.player.global_position = Vector2(ch03_lock.position.x - 10.0, 2634)
	scene._start_optional_challenge(ch03)
	await tick(2)
	check(scene.player.global_position.x > ch03_lock.position.x + ch03_lock.size.x, "ch03 seal push keeps the player inside right of the wall")
	scene._clear_active_challenge(false)
	await tick(2)
	await run_challenge_clear("ch03_wax_optional_boss", "evidence_salt_ledger")
	check(scene._save_world(), "optional boss progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch03_wax_boss", false)), "ch03 clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch01_crown_nook", false)), "ch01 clear flag survives travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_counterweight", false)), "ch02 challenge-room clear survives travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_canal_hunt", false)), "ch02 hunt clear survives travel")
	# Challenge room in ch04 beeswax nook (reward side room on the south ring).
	await travel(CH04, Vector2(4980, 2265))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH04, "fixture is in broken string greenhouse")
	check(scene.config.get("optional_challenges", []).size() >= 1, "ch04 authors at least one optional challenge")
	var ch04 := challenge("ch04_beeswax_nook_trial")
	var ch04_lock: Rect2 = scene._rect2(ch04.get("lock_rect", []))
	var ch04_inside: float = scene._challenge_lock_inside_x(ch04, ch04_lock)
	check(ch04_inside > ch04_lock.position.x + ch04_lock.size.x, "ch04 lock inside is right of the west wall")
	scene.player.global_position = Vector2(ch04_lock.position.x - 10.0, 2265)
	scene._start_optional_challenge(ch04)
	await tick(2)
	check(scene.player.global_position.x > ch04_lock.position.x + ch04_lock.size.x, "ch04 seal push keeps the player inside right of the wall")
	scene._clear_active_challenge(false)
	await tick(2)
	await run_challenge_clear("ch04_beeswax_nook_trial", "evidence_beeswax_echo")
	check(scene._save_world(), "ch04 challenge progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch04_beeswax", false)), "ch04 clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch01_crown_nook", false)), "ch01 clear flag survives ch04 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_counterweight", false)), "ch02 challenge-room clear survives ch04 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_canal_hunt", false)), "ch02 hunt clear survives ch04 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch03_wax_boss", false)), "ch03 clear flag survives ch04 travel")

	# Tracking hunt in ch04 greenhouse: overlook + west spoke tracks -> root vault quarry.
	await travel(CH04, Vector2(1980, 880))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH04, "fixture is in broken string greenhouse for hunt")
	check(scene.config.get("optional_challenges", []).size() >= 2, "ch04 authors challenge room and tracking hunt")
	var track_root_a: Area2D = LEVEL_HOST.find(scene, "hunt_track_ch04_root_a")
	check(track_root_a != null, "root hunt track A spawns at the canopy overlook")
	scene._activate_hunt_track(track_root_a)
	await tick(2)
	await travel(CH04, Vector2(1400, 1570))
	await tick(6)
	var track_root_b: Area2D = LEVEL_HOST.find(scene, "hunt_track_ch04_root_b")
	check(track_root_b != null, "root hunt track B spawns on the west spoke")
	scene._activate_hunt_track(track_root_b)
	await tick(2)
	await travel(CH04, Vector2(2480, 1942))
	await tick(6)
	var root_hunt := challenge("ch04_root_cage_hunt")
	check(scene._challenge_tracks_ready(root_hunt), "root hunt becomes ready after both tracks")
	var shrine_root: Area2D = LEVEL_HOST.find(scene, String(root_hunt.get("shrine", {}).get("id", "")))
	# Anti-skip: missing a track still refuses.
	scene.story_flags["hunt_track_ch04_root_b"] = false
	scene._activate_challenge_shrine(shrine_root)
	await tick(2)
	check(scene.active_challenge_id.is_empty(), "root hunt still refuses when a track is missing")
	scene.story_flags["hunt_track_ch04_root_b"] = true
	# Lock push keeps player on the shrine/enemy side (left of east wall).
	var ch04_hunt_lock: Rect2 = scene._rect2(root_hunt.get("lock_rect", []))
	var ch04_hunt_inside: float = scene._challenge_lock_inside_x(root_hunt, ch04_hunt_lock)
	check(ch04_hunt_inside < ch04_hunt_lock.position.x, "ch04 hunt lock inside is left of the east wall")
	scene.player.global_position = Vector2(ch04_hunt_lock.position.x + 10.0, 1942)
	scene._start_optional_challenge(root_hunt)
	await tick(2)
	check(scene.player.global_position.x < ch04_hunt_lock.position.x, "ch04 hunt seal push keeps the player inside left of the wall")
	scene._clear_active_challenge(false)
	await tick(2)
	await run_challenge_clear("ch04_root_cage_hunt", "evidence_root_track")
	check(scene._save_world(), "ch04 hunt progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch04_root_hunt", false)), "ch04 hunt clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch04_beeswax", false)), "ch04 beeswax clear survives hunt")

	# Challenge room in ch05 war graves (lantern/obsidian reward branch off the banner bridge).
	await travel(CH05, Vector2(200, 1352))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH05, "fixture is in obsidian pilgrim road")
	check(scene.config.get("optional_challenges", []).size() >= 1, "ch05 authors at least one optional challenge")
	var ch05 := challenge("ch05_war_graves_trial")
	var ch05_lock: Rect2 = scene._rect2(ch05.get("lock_rect", []))
	var ch05_inside: float = scene._challenge_lock_inside_x(ch05, ch05_lock)
	check(ch05_inside < ch05_lock.position.x, "ch05 lock inside is left of the east wall")
	scene.player.global_position = Vector2(ch05_lock.position.x + 10.0, 1352)
	scene._start_optional_challenge(ch05)
	await tick(2)
	check(scene.player.global_position.x < ch05_lock.position.x, "ch05 seal push keeps the player inside left of the wall")
	# Real authored actors, terrain, challenge membership and automatic AI ticks.
	# This is a positioned, invulnerable encounter fixture, not T04 playthrough.
	var flag_bearer := challenge_enemy("CH05_N2")
	var spear_fighter := challenge_enemy("CH05_N1")
	check(flag_bearer != null and spear_fighter != null and flag_bearer.tactical_role == "support", "the World challenge builds its flag bearer with the support role")
	if flag_bearer != null and spear_fighter != null:
		check(flag_bearer.get_meta("platform_id", "") == "graves_floor" and spear_fighter.get_meta("platform_id", "") == "graves_floor",
			"both grave trial enemies spawn on the arena floor after the exit steps move")
		spear_fighter.take_hit(1, spear_fighter.direction)
		var hurt_hp: int = spear_fighter.hp
		var money_before_mend: int = scene.currency_count
		var observed_channel := false
		for unused in 240:
			if flag_bearer.state == "support":
				observed_channel = true
				break
			await tick()
		check(observed_channel and hurt_hp < spear_fighter.max_hp, "the live grave encounter channels for its actually wounded companion")
		if observed_channel:
			var capture_path := OS.get_environment("B01_SUPPORT_CAPTURE")
			if not capture_path.is_empty() and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				check(scene.get_viewport().get_texture().get_image().save_webp(capture_path) == OK, "native GL support-channel capture saved")
			for unused in 90:
				if spear_fighter.hp != hurt_hp: break
				await tick()
		check(spear_fighter.hp == hurt_hp + 1 and scene.currency_count == money_before_mend, "automatic World support restores one HP without granting currency")
	scene._clear_active_challenge(false)
	await tick(2)
	await free_challenge_foes()
	await check_live_trial_encounter("ch05_war_graves_trial", Vector2(170, 1352), Vector2(180, 1352), ["CH05_N1", "CH05_N2"])
	await run_challenge_clear("ch05_war_graves_trial", "evidence_lantern_graves_echo")
	check(scene._save_world(), "ch05 challenge progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch05_war_graves", false)), "ch05 clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch01_crown_nook", false)), "ch01 clear flag survives ch05 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_counterweight", false)), "ch02 challenge-room clear survives ch05 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_canal_hunt", false)), "ch02 hunt clear survives ch05 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch03_wax_boss", false)), "ch03 clear flag survives ch05 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch04_beeswax", false)), "ch04 clear flag survives ch05 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch04_root_hunt", false)), "ch04 hunt clear survives ch05 travel")



	# Tracking hunt in ch05 obsidian: base road + pilgrim camp tracks -> ash pit quarry.
	await travel(CH05, Vector2(1560, 2675))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH05, "fixture is in obsidian pilgrim road for hunt")
	check(scene.config.get("optional_challenges", []).size() >= 2, "ch05 authors challenge room and tracking hunt")
	var track_ash_a: Area2D = LEVEL_HOST.find(scene, "hunt_track_ch05_ash_a")
	check(track_ash_a != null, "ash hunt track A spawns on the base road")
	scene._activate_hunt_track(track_ash_a)
	await tick(2)
	await travel(CH05, Vector2(700, 1870))
	await tick(6)
	var track_ash_b: Area2D = LEVEL_HOST.find(scene, "hunt_track_ch05_ash_b")
	check(track_ash_b != null, "ash hunt track B spawns at the pilgrim camp")
	scene._activate_hunt_track(track_ash_b)
	await tick(2)
	await travel(CH05, Vector2(3400, 2856))
	await tick(6)
	var ash_hunt := challenge("ch05_ash_banner_hunt")
	check(scene._challenge_tracks_ready(ash_hunt), "ash hunt becomes ready after both tracks")
	var shrine_ash: Area2D = LEVEL_HOST.find(scene, String(ash_hunt.get("shrine", {}).get("id", "")))
	scene.story_flags["hunt_track_ch05_ash_b"] = false
	scene._activate_challenge_shrine(shrine_ash)
	await tick(2)
	check(scene.active_challenge_id.is_empty(), "ash hunt still refuses when a track is missing")
	scene.story_flags["hunt_track_ch05_ash_b"] = true
	var ch05_hunt_lock: Rect2 = scene._rect2(ash_hunt.get("lock_rect", []))
	var ch05_hunt_inside: float = scene._challenge_lock_inside_x(ash_hunt, ch05_hunt_lock)
	check(ch05_hunt_inside > ch05_hunt_lock.position.x + ch05_hunt_lock.size.x, "ch05 hunt lock inside is right of the west wall")
	scene.player.global_position = Vector2(ch05_hunt_lock.position.x - 10.0, 2856)
	scene._start_optional_challenge(ash_hunt)
	await tick(2)
	check(scene.player.global_position.x > ch05_hunt_lock.position.x + ch05_hunt_lock.size.x, "ch05 hunt seal push keeps the player inside right of the wall")
	scene._clear_active_challenge(false)
	await tick(2)
	await free_challenge_foes()
	await check_live_trial_encounter("ch05_ash_banner_hunt", Vector2(3400, 2856), Vector2(3420, 2856), ["CH05_H1"])
	await run_challenge_clear("ch05_ash_banner_hunt", "evidence_ash_track")
	check(scene._save_world(), "ch05 hunt progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch05_ash_hunt", false)), "ch05 hunt clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch05_war_graves", false)), "ch05 war graves clear survives hunt")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch04_root_hunt", false)), "ch04 hunt clear survives ch05 hunt")

	# Challenge room in ch06 bell tongue vault (optional crown-side reward room).
	await travel(CH06, Vector2(2660, 2860))
	await tick(6)
	check(String(scene.config.get("id", "")) == CH06, "fixture is in silent crown core")
	check(scene.config.get("optional_challenges", []).size() >= 1, "ch06 authors at least one optional challenge")
	var ch06 := challenge("ch06_bell_tongue_trial")
	var ch06_lock: Rect2 = scene._rect2(ch06.get("lock_rect", []))
	var ch06_inside: float = scene._challenge_lock_inside_x(ch06, ch06_lock)
	check(ch06_inside > ch06_lock.position.x + ch06_lock.size.x, "ch06 lock inside is right of the west wall")
	scene.player.global_position = Vector2(ch06_lock.position.x - 10.0, 2860)
	scene._start_optional_challenge(ch06)
	await tick(2)
	check(scene.player.global_position.x > ch06_lock.position.x + ch06_lock.size.x, "ch06 seal push keeps the player inside right of the wall")
	scene._clear_active_challenge(false)
	await tick(2)
	await check_tongue_overhead_exit(ch06)
	await check_tongue_overhead_knockback_landing(ch06)
	await check_tongue_clapper_dive(ch06)
	await run_challenge_clear("ch06_bell_tongue_trial", "evidence_bell_tongue_echo")
	check(scene._save_world(), "ch06 challenge progress saves")
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved is Dictionary and bool(saved.get("story_flags", {}).get("challenge_clear_ch06_bell_tongue", false)), "ch06 clear flag is on disk")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch01_crown_nook", false)), "ch01 clear flag survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_counterweight", false)), "ch02 challenge-room clear survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch02_canal_hunt", false)), "ch02 hunt clear survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch03_wax_boss", false)), "ch03 clear flag survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch04_beeswax", false)), "ch04 clear flag survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch05_war_graves", false)), "ch05 clear flag survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch05_ash_hunt", false)), "ch05 hunt clear survives ch06 travel")
	check(bool(saved.get("story_flags", {}).get("challenge_clear_ch04_root_hunt", false)), "ch04 hunt clear survives ch06 travel")

	# Reload from disk: cleared challenges stay cleared, rewards do not repeat.
	scene.free()
	current_scene = null
	await tick(4)
	await boot(true)
	for reload_case in [
		[CH01, Vector2(2060, 720), "ch01_crown_nook_trial", "challenge_clear_ch01_crown_nook"],
		[CH02, Vector2(5560, 4140), "ch02_counterweight_trial", "challenge_clear_ch02_counterweight"],
		[CH05, Vector2(200, 1352), "ch05_war_graves_trial", "challenge_clear_ch05_war_graves"],
		[CH05, Vector2(3400, 2856), "ch05_ash_banner_hunt", "challenge_clear_ch05_ash_hunt"],
	]:
		await travel(String(reload_case[0]), reload_case[1])
		await tick(6)
		var cid := String(reload_case[2])
		var cflag := String(reload_case[3])
		check(bool(scene.story_flags.get(cflag, false)), "reloaded save keeps the %s clear flag" % cid)
		var cdata: Dictionary = challenge(cid)
		var before_re: int = scene.currency_count
		scene._activate_challenge_shrine(LEVEL_HOST.find(scene, String(cdata.get("shrine", {}).get("id", ""))))
		await tick(2)
		check(scene.currency_count == before_re and scene.active_challenge_id.is_empty() and scene.challenge_alive_ids.is_empty(),
			"reloaded %s refuses to respawn foes or pay again" % cid)
	# Main combat-clear total stays the authored enemy_spawns size (optional fights are extra).
	check(scene.enemy_total == scene.config.get("enemy_spawns", []).size(), "optional challenges never change enemy_total")

	# Isolate the knockback and spawn-contact checks from the cleared save above,
	# visiting each region once in order (CH01 -> CH06) to avoid redundant reloads.
	scene.free()
	current_scene = null
	await tick(4)
	await boot(false)
	await travel(CH01, Vector2(2050, 700))
	await check_spawn_contact("ch01_crown_nook_trial", "CH01_N1", "crown_splinter_nook", Vector2(2050,700), Vector2(1965,700), Vector2(2284,690), 2)
	await travel(CH02, Vector2(5640, 4140))
	await counterweight_east_knockback()
	await check_spawn_contact("ch02_counterweight_trial", "CH02_N2", "counterweight_niche", Vector2(5640,4140), Vector2(5480,4140), Vector2(5820,4140), 2)
	await travel(CH02, Vector2(3480, 4760))
	await check_spawn_contact("ch02_canal_shadow_hunt", "CH02_H1", "drowned_archive_pod", Vector2(3480,4760), Vector2(3620,4760), Vector2(3890,4530), 1)
	await travel(CH03, Vector2(4665, 2660))
	await wax_vault_knockback_exit()
	await wax_vault_damage_drift(false)
	await wax_vault_damage_drift(true)
	await travel(CH03, Vector2(4520, 2634))
	await check_spawn_contact("ch03_wax_optional_boss", "CH03_OB1", "wax_seal_vault", Vector2(4520,2634), Vector2(4350,2634), Vector2(4730,2638), 1)
	await travel(CH04, Vector2(2480, 1942))
	root_hunt = challenge("ch04_root_cage_hunt")
	check(not root_hunt.is_empty(), "knockback fixture loads the authored root hunt")
	await root_hunt_knockback_exit(root_hunt, true)
	await root_hunt_knockback_exit(root_hunt, false)
	await check_spawn_contact("ch04_root_cage_hunt", "CH04_H1", "root_vault", Vector2(2549,1982), Vector2(2360,1982), Vector2(2274,1878), 1)
	await travel(CH04, Vector2(5160, 2300))
	await beeswax_east_knockback()
	await travel(CH04, Vector2(5040, 2265))
	await check_spawn_contact("ch04_beeswax_nook_trial", "CH04_N1", "beeswax_nook", Vector2(5040,2265), Vector2(4880,2265), Vector2(5260,2300), 2)
	await travel(CH05, Vector2(200, 1392))
	await check_spawn_contact("ch05_war_graves_trial", "CH05_N2", "war_graves", Vector2(244,1392), Vector2(70,1392), Vector2(450,1580), 2)
	await travel(CH05, Vector2(3400, 2896))
	await check_ash_hunt_overhead_exit(challenge("ch05_ash_banner_hunt"))
	await check_spawn_contact("ch05_ash_banner_hunt", "CH05_H1", "ash_pit", Vector2(3480,2896), Vector2(3340,2896), Vector2(3475,2620), 1)
	await travel(CH06, Vector2(2660, 2860))
	await check_spawn_contact("ch06_bell_tongue_trial", "CH06_N2", "bell_tongue_vault", Vector2(2760,2900), Vector2(2620,2900), Vector2(3039,2890), 2)
	await check_tongue_overhead_victory(challenge("ch06_bell_tongue_trial"))
	await check_schema_and_default_grace()
	await check_gates_bells_and_exit_glow()
	finish()

func wax_vault_knockback_exit() -> void:
	var data := challenge("ch03_wax_optional_boss")
	var player: CharacterBody2D = scene.player
	var before_currency: int = scene.currency_count
	var before_evidence: int = int(scene.inventory_counts.get("evidence_salt_ledger", 0))
	player.debug_invulnerable = true
	player.global_position = Vector2(4665, 2660)
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id == "wax_seal_vault", "wax vault knockback starts just inside the east edge")
	scene._start_optional_challenge(data)
	await tick(3)
	var bailiff := challenge_enemy("CH03_OB1")
	var seal: Node = scene.challenge_arena_lock_body
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	player.debug_invulnerable = false
	check(player.take_damage(2, player.global_position - Vector2(60, 0), false), "wax vault takes real nonlethal eastward knockback")
	player.debug_invulnerable = true
	for elapsed in 30:
		await tick()
		if scene.current_room_id != "wax_seal_vault":
			break
	check(scene.current_room_id == "index_passage" and player.hp > 0 and player.hurt_timer > 0.0,
		"wax vault hurt player physically crosses the east edge")
	check(scene.challenge_exit_grace_remaining > 0.0 and is_instance_valid(bailiff) and is_instance_valid(seal),
		"east knockback grants a return window with the original bailiff and seal")
	player.global_position = Vector2(4625, 2665)
	player.velocity = Vector2.ZERO
	await tick(4)
	check(scene.current_room_id == "wax_seal_vault" and scene.challenge_exit_grace_remaining == 0.0 and challenge_enemy("CH03_OB1") == bailiff and is_instance_valid(seal) and scene.challenge_arena_lock_body == seal,
		"re-entering wax vault keeps the same fight and clears the return deadline")
	player.hurt_timer = 0.0
	player.global_position = Vector2(4730, 2638)
	player.velocity = Vector2.ZERO
	await tick(4)
	check(scene.current_room_id == "index_passage" and scene.challenge_exit_grace_remaining == 0.0 and scene.active_challenge_id.is_empty() and not is_instance_valid(bailiff) and not is_instance_valid(seal),
		"a healthy voluntary exit still immediately retires the wax vault fight")
	check(scene.currency_count == before_currency and int(scene.inventory_counts.get("evidence_salt_ledger", 0)) == before_evidence and not bool(scene.story_flags.get("challenge_clear_ch03_wax_boss", false)),
		"entering, returning and leaving a wax vault fight cannot mint a reward")

func wax_vault_damage_drift(steering: bool) -> void:
	var player: CharacterBody2D = scene.player
	var before_currency: int = scene.currency_count
	var before_evidence: int = int(scene.inventory_counts.get("evidence_salt_ledger", 0))
	player.debug_invulnerable = true
	player.global_position = Vector2(4645, 2670)
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id == "wax_seal_vault", "residual test starts inside the actual east edge")
	scene._start_optional_challenge(challenge("ch03_wax_optional_boss"))
	await tick(2)
	var bailiff := challenge_enemy("CH03_OB1")
	var seal: Node = scene.challenge_arena_lock_body
	# Set up and sample on consecutive physics signals, not render frames.
	await physics_frame
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	player.debug_invulnerable = false
	check(player.take_damage(1, player.global_position - Vector2(60, 0), false), "residual test receives actual nonlethal knockback")
	player.debug_invulnerable = true
	# End hitstun on the next real controller tick but keep its damage velocity.
	# The native comparison covers the natural crossing threshold. Feed that
	# already-sampled movement to the production room-exit decision here so
	# this fixture does not depend on exact overlap geometry and settling.
	player.hurt_timer = 0.005
	if steering:
		Input.action_press("move_right")
	await physics_frame
	Input.action_release("move_right")
	check(player.hurt_timer == 0.0 and player.hp > 0 and player.velocity.x > 0.0
		and player.get_position_delta().x > 0.01,
		"controller produces positive motion after the hurt timer ends")
	scene.current_room_id = "index_passage"
	scene._abort_challenge_if_left_room()
	if steering:
		await tick(2)
		check(scene.active_challenge_id.is_empty() and scene.challenge_exit_grace_remaining == 0.0 and not is_instance_valid(bailiff),
			"actively steering across the edge clears damage-drift eligibility and leaves")
	else:
		check(scene.active_challenge_id == "ch03_wax_optional_boss" and scene.challenge_exit_grace_remaining > 0.0 and is_instance_valid(bailiff) and is_instance_valid(seal),
			"unsteered residual motion retains the bailiff and seal")
		player.global_position = Vector2(4630, 2670)
		player.velocity = Vector2.ZERO
		await tick(4)
		check(scene.current_room_id == "wax_seal_vault" and scene.challenge_exit_grace_remaining == 0.0 and challenge_enemy("CH03_OB1") == bailiff and scene.challenge_arena_lock_body == seal,
			"a return from residual slip continues the original fight")
		player.global_position = Vector2(4760, 2640)
		await tick(4)
		check(scene.active_challenge_id.is_empty() and not is_instance_valid(bailiff),
			"a subsequent healthy departure gets no grace")
	check(scene.currency_count == before_currency and int(scene.inventory_counts.get("evidence_salt_ledger", 0)) == before_evidence,
		"neither type of boundary crossing grants reward")

## Fixture positions the actual player at the edge; real damage and room
## updates, not scripted level assignment, decide whether the exit is protected.
func counterweight_east_knockback() -> void:
	var data := challenge("ch02_counterweight_trial")
	var player: CharacterBody2D = scene.player
	var inner := Vector2(5701, 4140)
	var wallet: int = scene.currency_count
	player.debug_invulnerable = true
	player.global_position = inner
	player.velocity = Vector2.ZERO
	await tick(3)
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	check(scene.current_room_id == "counterweight_niche", "counterweight exit test starts on the east edge")
	scene._start_optional_challenge(data)
	await tick(2)
	var diver := challenge_enemy("CH02_N2")
	var seal: Node = scene.challenge_arena_lock_body
	player.debug_invulnerable = false
	check(player.take_damage(2, player.global_position - Vector2(60, 0), false), "real damage pushes the trial player east")
	player.debug_invulnerable = true
	for frame in range(30):
		await tick()
		if scene.current_room_id != "counterweight_niche":
			break
	check(scene.current_room_id == "wheel_interior" and player.hp > 0 and player.hurt_timer > 0.0,
		"east crossing happens during real nonlethal hitstun")
	check(scene.active_challenge_id == String(data.id) and scene.challenge_exit_grace_remaining > 0.0,
		"east damage alone does not throw away the fight")
	player.global_position = Vector2(5660, 4140)
	player.velocity = Vector2.ZERO
	await tick(4)
	check(scene.current_room_id == "counterweight_niche" and scene.challenge_exit_grace_remaining == 0.0
		and is_instance_valid(diver) and challenge_enemy("CH02_N2") == diver and scene.challenge_arena_lock_body == seal,
		"returning preserves the original foe and seal")
	player.hurt_timer = 0.0
	player.global_position = Vector2(5790, 4230)
	player.velocity = Vector2.ZERO
	await tick(4)
	check(scene.active_challenge_id.is_empty() and not is_instance_valid(diver) and scene.currency_count == wallet
		and not bool(scene.story_flags.get("challenge_clear_ch02_counterweight", false)),
		"a later healthy exit clears instead of paying a reward")


func check_spawn_contact(challenge_id: String, spawn_id: String, room_id: String, overlap: Vector2, away: Vector2, outside: Vector2, expected_count: int) -> void:
	var data := challenge(challenge_id)
	var player: CharacterBody2D = scene.player
	player.debug_invulnerable = true
	player.global_position = overlap
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id == room_id and not data.is_empty(), challenge_id + " fixture stands at the real spawn")
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	player.debug_invulnerable = false
	var hp_before: int = player.hp
	var before_wallet: int = scene.currency_count
	scene._start_optional_challenge(data)
	await tick(3)
	var foe := challenge_enemy(spawn_id)
	check(foe != null and scene.challenge_alive_ids.size() == expected_count, "short contact delay neither postpones nor skips a foe")
	if foe == null:
		return
	check(player.hp == hp_before and foe.contact_timer > 0.0, "initial live overlap does not cost health")
	player.global_position = away
	player.velocity = Vector2.ZERO
	await tick(15)
	check(foe.contact_timer == 0.0, "arrival-only touch cooldown expires in real physics")
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	# Dispatch the ordinary callback after the initial overlap was left.
	foe._on_body_entered(player)
	check(player.hp < hp_before, "ordinary subsequent body contact still damages the player")
	player.hurt_timer = 0.0
	player.velocity = Vector2.ZERO
	player.debug_invulnerable = true
	player.global_position = outside
	await tick(12)
	check(scene.active_challenge_id.is_empty() and not is_instance_valid(foe) and scene.currency_count == before_wallet,
		"leaving without clearing removes the fight and pays nothing")


func check_ch01_e04_platform() -> void:
	var ba12_rect := Rect2()
	for platform in scene.config.get("platforms", []):
		if String(platform.get("id", "")) == "ba12":
			ba12_rect = scene._rect2(platform.get("rect", []))
			break
	check(ba12_rect.size.x >= 86.0, "ch01 ba12 platform meets minimum enemy spawn width")
	var e04: Area2D = null
	for node in scene.get_tree().get_nodes_in_group("enemy"):
		if String(node.get("spawn_id")) == "E04":
			e04 = node as Area2D
			break
	check(e04 != null and String(e04.get_meta("platform_id", "")) == "ba12", "ch01 E04 spawns on its authored ba12 platform without silent relocation")


func check_counterweight_mortar_arcs() -> void:
	var data := challenge("ch02_counterweight_trial")
	scene.player.global_position = Vector2(5520, 4140)
	scene.player.velocity = Vector2.ZERO
	await tick(3)
	scene._start_optional_challenge(data)
	await tick(2)
	var thrower := challenge_enemy("CH02_N1")
	check(thrower != null, "ch02 counterweight pipe_thrower spawns for mortar arc check")
	if thrower != null:
		var mortar_cmd: Dictionary = {}
		for command in thrower.ai_commands:
			if String(command.get("id", "")) == "pipe_mortar":
				mortar_cmd = command
				break
		check(not mortar_cmd.is_empty() and float(mortar_cmd.get("projectile_speed", 185.0)) <= 60.0 and float(mortar_cmd.get("gravity", 540.0)) >= 800.0,
			"ch02 CH02_N1 uses local compact mortar ballistics inside counterweight_niche")
		thrower.set_physics_process(false)
		for dir in [1, -1]:
			for existing in scene.get_tree().get_nodes_in_group("hostile_attack"):
				if existing.get("owner_actor") == thrower and existing.has_method("cancel"):
					existing.cancel()
			await tick(2)
			thrower.attack_direction = dir
			thrower.attack_target = thrower.global_position + Vector2(dir * 80, 0)
			thrower._spawn_command_effects(mortar_cmd, false)
			var tracked: Array[Node2D] = []
			for node in scene.get_tree().get_nodes_in_group("hostile_attack"):
				if node.get("owner_actor") == thrower and not node.is_queued_for_deletion() and not bool(node.get("cancelled")):
					tracked.append(node)
			check(tracked.size() == 3, "ch02 CH02_N1 fires three mortar shells facing %d" % dir)
			var floor_pools := 0
			for step in range(90):
				await tick()
				var remaining := false
				for shot in tracked:
					if is_instance_valid(shot) and String(shot.get("effect_kind")) == "projectile":
						remaining = true
				if not remaining:
					break
			for shot in tracked:
				if is_instance_valid(shot) and String(shot.get("effect_kind")) == "pool":
					var p: Vector2 = shot.global_position
					if p.x >= 5480.0 and p.x <= 5708.0 and absf(p.y - 4140.0) <= 18.0:
						floor_pools += 1
				if is_instance_valid(shot) and shot.has_method("cancel"):
					shot.cancel()
			await tick(2)
			if dir == 1:
				check(floor_pools == 3, "ch02 CH02_N1 eastward mortar shells all land on cw_niche instead of falling into the pit")
			else:
				check(floor_pools >= 1, "ch02 CH02_N1 westward mortar lands inside cw_niche instead of all slamming the west gate")
		thrower.set_physics_process(true)
	scene._clear_active_challenge(false)
	await tick(2)
	await free_challenge_foes()


func beeswax_east_knockback() -> void:
	var data := challenge("ch04_beeswax_nook_trial")
	var player: CharacterBody2D = scene.player
	var inner := Vector2(5172, 2300)
	var wallet: int = scene.currency_count
	player.debug_invulnerable = true
	player.global_position = inner
	player.velocity = Vector2.ZERO
	await tick(3)
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	check(scene.current_room_id == "beeswax_nook", "beeswax knockback test starts inside the east edge")
	scene._start_optional_challenge(data)
	await tick(2)
	var bee := challenge_enemy("CH04_N2")
	var seal: Node = scene.challenge_arena_lock_body
	player.debug_invulnerable = false
	check(player.take_damage(1, player.global_position - Vector2(60, 0), false), "beeswax trial takes real eastward knockback")
	player.debug_invulnerable = true
	for frame in range(35):
		await tick()
		if scene.current_room_id != "beeswax_nook":
			break
	check(scene.current_room_id == "vine_ascent" and player.hp > 0 and (player.hurt_timer > 0.0 or player.has_damage_knockback_drift()),
		"beeswax east crossing happens under real nonlethal damage knockback")
	check(scene.active_challenge_id == String(data.id) and scene.challenge_exit_grace_remaining > 0.0 and is_instance_valid(bee) and is_instance_valid(seal),
		"beeswax east knockback preserves the fight and seal during the return window")
	player.global_position = Vector2(5060, 2300)
	player.velocity = Vector2.ZERO
	await tick(4)
	check(scene.current_room_id == "beeswax_nook" and scene.challenge_exit_grace_remaining == 0.0 and challenge_enemy("CH04_N2") == bee and scene.challenge_arena_lock_body == seal,
		"returning to beeswax nook continues the original fight")
	player.hurt_timer = 0.0
	player.global_position = Vector2(5260, 2300)
	player.velocity = Vector2.ZERO
	await tick(4)
	check(scene.active_challenge_id.is_empty() and not is_instance_valid(bee) and scene.currency_count == wallet and not bool(scene.story_flags.get("challenge_clear_ch04_beeswax", false)),
		"healthy voluntary east exit from beeswax nook still aborts immediately without reward")
	await free_challenge_foes()


func check_ash_hunt_overhead_exit(data: Dictionary) -> void:
	var player: CharacterBody2D = scene.player
	var origin := Vector2(3400, 2896)
	var wallet: int = scene.currency_count
	var flag := String(data.clear_flag)
	player.debug_invulnerable = true
	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id == "ash_pit", "ch05 ash hunt overhead test starts in ash_pit")
	scene._start_optional_challenge(data)
	await tick(2)
	var quarry := challenge_enemy("CH05_H1")
	var lock: Node = scene.challenge_arena_lock_body
	check(quarry != null and is_instance_valid(lock), "ch05 ash hunt starts with quarry and west lock")
	player.global_position = Vector2(3300, 2640)
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	await tick(3)
	check(scene.current_room_id == "funicular_shaft" and not player.is_on_floor(), "ch05 ash hunt high jump enters funicular_shaft airborne")
	check(scene.active_challenge_id == data.id and challenge_enemy("CH05_H1") == quarry and scene.challenge_arena_lock_body == lock, "ch05 airborne funicular_shaft excursion preserves quarry and lock")
	player.global_position = origin
	player.velocity = Vector2.ZERO
	await tick(3)
	check(scene.current_room_id == "ash_pit" and scene.active_challenge_id == data.id, "ch05 landing back in ash_pit continues the hunt")
	player.global_position = Vector2(3475, 2620)
	player.velocity = Vector2.ZERO
	await tick(19)
	check(scene.current_room_id == "funicular_shaft" and player.is_on_floor(), "ch05 fixture lands on shaft_bridge_f2 in funicular_shaft")
	check(scene.active_challenge_id.is_empty() and scene.challenge_arena_lock_body == null and scene.currency_count == wallet and not bool(scene.story_flags.get(flag, false)),
		"ch05 grounded exit onto funicular_shaft still aborts the hunt without reward")
	await free_challenge_foes()


## Live-room end-to-end check for a trial/hunt: real shrine bell activation,
## live enemy/quarry attack execution, and nonlethal hit without accidental abort.
func check_live_trial_encounter(challenge_id: String, shrine_pos: Vector2, combat_pos: Vector2, expected_foes: Array) -> void:
	var data := challenge(challenge_id)
	var player: CharacterBody2D = scene.player
	var shrine_id := String(data.get("shrine", {}).get("id", ""))
	var shrine: Area2D = LEVEL_HOST.find(scene, shrine_id)
	check(not data.is_empty() and shrine != null, challenge_id + " live room has authored trial and shrine")
	if data.is_empty() or shrine == null:
		return
	player.debug_invulnerable = true
	player.global_position = shrine_pos
	player.velocity = Vector2.ZERO
	await tick(3)
	scene._activate_challenge_shrine(shrine)
	await tick(3)
	var lock: Node = scene.challenge_arena_lock_body
	check(scene.active_challenge_id == challenge_id and is_instance_valid(lock) and scene.challenge_alive_ids.size() == expected_foes.size(),
		challenge_id + " real shrine bell activates the trial, lock, and all foes")
	var foes: Dictionary = {}
	for spawn_id in expected_foes:
		var foe := challenge_enemy(String(spawn_id))
		check(foe != null, challenge_id + " live foe " + String(spawn_id) + " spawned by shrine")
		if foe != null:
			foes[String(spawn_id)] = foe
	player.global_position = combat_pos
	player.velocity = Vector2.ZERO
	var saw_action: Dictionary = {}
	for frame in range(260):
		await tick()
		for spawn_id in foes:
			if saw_action.has(spawn_id):
				continue
			var foe: Area2D = foes[spawn_id]
			if not is_instance_valid(foe):
				continue
			var state := String(foe.get("state"))
			var attack: Variant = foe.get("active_attack")
			if (attack is Dictionary and not attack.is_empty()) or state in ["windup", "active", "recover", "support"]:
				saw_action[spawn_id] = true
		if saw_action.size() == foes.size():
			break
	for spawn_id in foes:
		check(saw_action.has(spawn_id), challenge_id + " live foe " + String(spawn_id) + " executes an authored action in the real room")
	# Real nonlethal damage inside the room must not falsely abort the trial.
	player.global_position = combat_pos
	player.velocity = Vector2.ZERO
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.hp = player.max_hp
	player.debug_invulnerable = false
	var hurt_ok: bool = player.take_damage(1, combat_pos + Vector2(48.0, 0.0), false)
	player.debug_invulnerable = true
	await tick(14)
	check(hurt_ok and player.hp > 0 and scene.active_challenge_id == challenge_id and is_instance_valid(lock) and scene.challenge_alive_ids.size() == expected_foes.size(),
		challenge_id + " nonlethal player hit preserves the active trial without accidental abort")
	player.hurt_timer = 0.0
	player.velocity = Vector2.ZERO
	scene._clear_active_challenge(false)
	await tick(2)
	await free_challenge_foes()


func check_gates_bells_and_exit_glow() -> void:
	# Verify chapter boss gate uses procedural themed visual (no boss_gate.png fallback).
	var boss_gate: Area2D = null
	var chapter_exit: Area2D = null
	for entry in scene.config.get("interactives", []):
		if not (entry is Dictionary):
			continue
		var k := String(entry.get("kind", ""))
		if k == "boss_gate" and boss_gate == null:
			boss_gate = LEVEL_HOST.find(scene, String(entry.get("id", "")))
		elif (k == "chapter_exit" or k == "ending_exit") and chapter_exit == null:
			chapter_exit = LEVEL_HOST.find(scene, String(entry.get("id", "")))
	check(boss_gate != null, "live chapter exposes boss gate for visual verification")
	if boss_gate != null:
		var gate_vis := boss_gate.get_node_or_null("BossGateVisual")
		check(gate_vis != null and gate_vis is LEVEL_PROPS.ChapterBossGateVisual, "boss gate renders procedural ChapterBossGateVisual")
		var legacy_sprite := boss_gate.get_node_or_null("Sprite2D")
		check(legacy_sprite == null, "boss gate has no legacy placeholder Sprite2D")
		check(not String(boss_gate.get_meta("boss_gate_visual_theme", "")).is_empty(), "boss gate records chapter theme palette")
	check(chapter_exit != null, "live chapter exposes exit for glow motion verification")
	if chapter_exit != null:
		var exit_vis := chapter_exit.get_node_or_null("ChapterExitVisual")
		var glow := chapter_exit.get_node_or_null("ChapterExitGlow") as Line2D
		check(exit_vis != null and exit_vis is LEVEL_PROPS.ChapterBossGateVisual, "chapter exit renders procedural ChapterBossGateVisual")
		check(glow != null and glow is LEVEL_PROPS.ChapterExitGlow, "chapter exit glow uses DECORATIVE_MOTION driver instead of infinite tween")
		if glow != null:
			var prev_enabled := DECORATIVE_MOTION.enabled
			DECORATIVE_MOTION.enabled = false
			await tick(3)
			var frozen_scale := glow.scale
			var frozen_alpha := glow.modulate.a
			await tick(6)
			check(glow.scale == Vector2.ONE and glow.scale == frozen_scale and is_equal_approx(glow.modulate.a, frozen_alpha),
				"ChapterExitGlow holds steady soft glow without moving when decorative motion is disabled")
			check(exit_vis != null and bool(exit_vis.get("_static_settled")),
				"ChapterBossGateVisual queues one static redraw settle when decorative motion is disabled at runtime")
			DECORATIVE_MOTION.enabled = prev_enabled
	# Verify Echo Trial Bell visual on active chapter shrine (no lever sprite reuse).
	var ch06_trial := challenge("ch06_bell_tongue_trial")
	var shrine_id := String(ch06_trial.get("shrine", {}).get("id", ""))
	var shrine: Area2D = LEVEL_HOST.find(scene, shrine_id)
	check(shrine != null, "CH06 optional shrine exists for bell visual verification")
	if shrine != null:
		var bell := shrine.get_node_or_null("ChallengeShrineVisual")
		check(bell != null and bell is OPTIONAL_CHALLENGES.EchoTrialBellVisual, "optional shrine renders procedural EchoTrialBellVisual")
		check(shrine.get_node_or_null("ChallengeShrineSprite") == null, "optional shrine no longer reuses lever Sprite2D")
	# Verify Hunt Ember Track visual on a tracking hunt chapter (CH05 ash hunt).
	await travel(CH05, Vector2(3400, 2896))
	var hunt := challenge("ch05_ash_banner_hunt")
	var tracks: Array = hunt.get("tracks", [])
	check(not tracks.is_empty(), "CH05 hunt has authored tracks for visual verification")
	if not tracks.is_empty():
		var track_id := String((tracks[0] as Dictionary).get("id", ""))
		var track_node: Area2D = LEVEL_HOST.find(scene, track_id)
		check(track_node != null, "CH05 hunt track exists in live region")
		if track_node != null:
			var track_vis := track_node.get_node_or_null("HuntTrackVisual")
			check(track_vis != null and track_vis is OPTIONAL_CHALLENGES.HuntEmberTrackVisual, "hunt track renders procedural HuntEmberTrackVisual")
			check(track_node.get_node_or_null("HuntTrackSprite") == null, "hunt track no longer reuses lever Sprite2D")
