extends SceneTree
## R8-1 validation: physical portcullis & rope-cut drop-bridge shortcut gates,
## save/residency persistence, Bellway Station rigs, and 6-corridor physical network.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const PASSAGE := preload("res://scripts/world_passage.gd")
const SHORTCUT_GATE := preload("res://scripts/physical_shortcut_gate.gd")
const STATE := preload("res://scripts/world_state.gd")

const SAVE_PATH := "user://physical_shortcuts_deportal_validation.json"
const CHAPTER_CONFIGS := [
	"res://data/demo_ch01_moss_bell_court.json",
	"res://data/demo_ch02_rain_foundry_canal.json",
	"res://data/demo_ch03_saltwhite_archive.json",
	"res://data/demo_ch04_broken_string_greenhouse.json",
	"res://data/demo_ch05_obsidian_pilgrim_road.json",
	"res://data/demo_ch06_silent_crown_core.json",
]

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R8_1_FAIL: " + label)


func _frames(count: int = 1) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _release_inputs() -> void:
	for action in ["move_left", "move_right", "jump", "interact", "close_overlay"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _clean_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".previous"]:
		var global_path := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix) or FileAccess.file_exists(global_path):
			DirAccess.remove_absolute(global_path)


func _retire_scene(node: Node) -> void:
	_release_inputs()
	if is_instance_valid(node):
		RETIRE.retire_tree(node)
		node.queue_free()
	await _frames(4)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()


func _validate_six_chapter_side_arch_levers() -> void:
	for config_path in CHAPTER_CONFIGS:
		var scene: Node = load("res://scenes/Main.tscn").instantiate()
		scene.set("config_path", config_path)
		root.add_child(scene)
		await READY.wait_for(scene)
		await _frames(2)
		var cfg_id := String(scene.config.get("id", ""))
		var gates := SHORTCUT_GATE.gates_in_level(scene)
		_check(not gates.is_empty(), cfg_id + ": mounts PhysicalShortcutGate on authored lever")
		if gates.is_empty():
			await _retire_scene(scene)
			continue
		var gate: AnimatableBody2D = gates[0]
		var lever := gate.get_parent() as Area2D
		_check(lever != null and String(lever.get_meta("kind", "")) == "lever", cfg_id + ": side-arch gate attaches to lever Area2D")
		_check(not gate.is_in_group("hazard") and not gate.is_in_group("pogo_surface"), cfg_id + ": gate never enters hazard or pogo_surface groups")
		_check(not gate.is_open and is_zero_approx(gate.travel), cfg_id + ": gate starts closed at travel=0")
		_check(gate.collision_layer == SHORTCUT_GATE.MECHANISM_LAYER and not gate.collision_shape.disabled,
			cfg_id + ": closed side-arch uses isolated MECHANISM_LAYER without blocking layer 1")
		var player: CharacterBody2D = scene.player
		var blocked_layer1 := player.test_move(Transform2D(0.0, gate.global_position), Vector2.RIGHT * 24.0)
		# Only check that gate itself is not the layer-1 blocker.
		var col := KinematicCollision2D.new()
		if blocked_layer1 and player.test_move(Transform2D(0.0, gate.global_position), Vector2.RIGHT * 24.0, col):
			_check(col.get_collider() != gate, cfg_id + ": side-arch never blocks player solid layer 1")
		else:
			_check(true, cfg_id + ": side-arch leaves player solid layer 1 unobstructed")

		var link_before: Dictionary = gate.map_link_snapshot(scene)
		_check(not bool(link_before.get("open", true)) and String(link_before.get("glyph", "")) == "⊣"
			and not String(link_before.get("from", "")).is_empty() and not String(link_before.get("to", "")).is_empty(),
			cfg_id + ": map_link_snapshot starts closed (⊣) with valid room endpoints")

		if cfg_id == "demo_ch06_silent_crown_core":
			player.set_meta("accessibility", {"camera_shake": 0.0})

		player.global_position = lever.global_position
		player.velocity = Vector2.ZERO
		scene.nearby_interactable = lever
		scene._try_interact()
		_check(gate.is_open and gate.collision_layer == 0 and gate.collision_shape.disabled,
			cfg_id + ": pulling lever immediately clears gate collision layer")
		_check(gate.nudge_count == 1 and gate.sfx_trigger_count == 1,
			cfg_id + ": pulling lever fires mechanical SFX and camera nudge once")
		if cfg_id == "demo_ch06_silent_crown_core":
			_check(is_zero_approx(gate.last_nudge_strength), cfg_id + ": camera_shake=0 zeroes camera nudge strength")
		else:
			_check(gate.last_nudge_strength > 0.0, cfg_id + ": default camera_shake produces positive nudge strength")

		# Step ~0.20s into the 0.45s lift curve.
		gate._process(0.20)
		_check(gate.travel > 0.25 and gate.travel < 0.85 and gate.position.y < gate.closed_origin.y - 6.0,
			cfg_id + ": 0.45s portcullis lift eases smoothly upward mid-transit")
		gate._process(0.35)
		_check(is_equal_approx(gate.travel, 1.0) and not gate.animating,
			cfg_id + ": portcullis lift settles at travel=1.0 after 0.45s")
		gate._process(0.30)
		_check(not gate.is_processing(), cfg_id + ": settled gate sleeps _process with zero idle overhead")
		var link_after: Dictionary = gate.map_link_snapshot(scene)
		_check(bool(link_after.get("open", false)) and String(link_after.get("glyph", "")) == "⇆",
			cfg_id + ": map_link_snapshot updates to connected (⇆) after lever open")

		await _retire_scene(scene)
		_check(await RETIRE.drain(self), cfg_id + ": audio playback retires cleanly")


func _validate_explicit_portcullis_and_drop_bridge() -> void:
	var scene: Node = load("res://scenes/Main.tscn").instantiate()
	scene.set("config_path", "res://data/demo_ch01_moss_bell_court.json")
	root.add_child(scene)
	await READY.wait_for(scene)
	for enemy in get_nodes_in_group("enemy"):
		enemy.queue_free()
	await _frames(2)

	# Build a dedicated high-altitude test runway in region space so no existing terrain interferes.
	var region_parent := LEVEL_HOST.region_parent(scene)
	var floor_left: StaticBody2D = scene._platform("r8_test_runway_left", Rect2(600.0, -420.0, 320.0, 32.0), Color("334438"), "moss_stone")
	var floor_right: StaticBody2D = scene._platform("r8_test_runway_right", Rect2(1060.0, -420.0, 260.0, 32.0), Color("334438"), "moss_stone")
	_check(floor_left != null and floor_right != null, "explicit gate runway platforms created")

	# 1) Explicit portcullis blocking runway_left at x=[760..802]
	var portcullis_data := {
		"id": "r8_explicit_portcullis_lever",
		"kind": "lever",
		"position": [660.0, -420.0],
		"requires_keys": 0,
		"label": "后门升梯拉杆",
		"shortcut_id": "r8_test_portcullis_sc",
		"gate_kind": "portcullis",
		"gate_rect": [760.0, -548.0, 42.0, 128.0],
	}
	scene.config["interactives"].append(portcullis_data)
	scene._lever(portcullis_data)
	var p_gate := region_parent.get_node_or_null("ShortcutGate_r8_explicit_portcullis_lever") as AnimatableBody2D
	_check(p_gate != null and p_gate.has_explicit_rect and p_gate.gate_kind == "portcullis",
		"explicit gate_rect portcullis spawns on region_parent")
	_check(p_gate.collision_layer == SHORTCUT_GATE.WORLD_SOLID_LAYER and not p_gate.collision_shape.disabled,
		"closed explicit portcullis blocks solid world layer 1")

	var player: CharacterBody2D = scene.player
	player.debug_invulnerable = true
	player.global_position = Vector2(705.0, -424.0)
	player.velocity = Vector2.ZERO
	await _frames(10)
	_check(player.is_on_floor(), "player settles on explicit portcullis approach floor")
	Input.action_press("move_right")
	await _frames(28)
	_release_inputs()
	_check(player.global_position.x < 758.0, "closed explicit portcullis physically stops player movement (x=%.1f)" % player.global_position.x)

	var p_lever := LEVEL_HOST.find(scene, "r8_explicit_portcullis_lever") as Area2D
	player.global_position = p_lever.global_position
	player.velocity = Vector2.ZERO
	scene._activate_lever(p_lever)
	await _frames(32)
	_check(p_gate.is_open and is_equal_approx(p_gate.travel, 1.0) and p_gate.collision_layer == 0 and p_gate.collision_shape.disabled,
		"pulling explicit portcullis lever lifts grate over 0.45s and clears layer 1 collision")
	_check(p_gate.position.y < p_gate.closed_origin.y - 80.0, "explicit portcullis physically translates upward into housing")

	Input.action_press("move_right")
	await _frames(36)
	_release_inputs()
	_check(player.global_position.x > 815.0 and player.is_on_floor(),
		"opened explicit portcullis lets player walk straight through (x=%.1f)" % player.global_position.x)

	# 2) Explicit drop_bridge spanning gap x=[920..1060] at y=-420
	var bridge_data := {
		"id": "r8_explicit_bridge_lever",
		"kind": "lever",
		"position": [880.0, -420.0],
		"requires_keys": 0,
		"label": "后门升梯拉杆",
		"shortcut_id": "r8_test_drop_bridge_sc",
		"gate_kind": "drop_bridge",
		"hinge_side": -1,
		"gate_rect": [920.0, -420.0, 140.0, 22.0],
	}
	scene.config["interactives"].append(bridge_data)
	scene._lever(bridge_data)
	var b_gate := region_parent.get_node_or_null("ShortcutGate_r8_explicit_bridge_lever") as AnimatableBody2D
	_check(b_gate != null and b_gate.has_explicit_rect and b_gate.gate_kind == "drop_bridge",
		"explicit gate_rect drop_bridge spawns on region_parent")
	_check(not b_gate.is_open and absf(b_gate.rotation) > 1.2 and b_gate.collision_layer == 0 and b_gate.collision_shape.disabled,
		"unopened drop_bridge stands upright with gap unbridged")

	var space: PhysicsDirectSpaceState2D = (scene as Node2D).get_world_2d().direct_space_state
	var ray_before := PhysicsRayQueryParameters2D.create(Vector2(990.0, -460.0), Vector2(990.0, -370.0), 1)
	_check(space.intersect_ray(ray_before).is_empty(), "chasm midpoint has no solid floor before cutting bridge rope")

	var b_lever := LEVEL_HOST.find(scene, "r8_explicit_bridge_lever") as Area2D
	player.global_position = b_lever.global_position
	player.velocity = Vector2.ZERO
	scene._activate_lever(b_lever)
	await _frames(12)
	_check(b_gate.travel > 0.15 and b_gate.travel < 0.95, "drop_bridge swings smoothly downward during 0.45s fall")
	await _frames(24)
	_check(b_gate.is_open and is_equal_approx(b_gate.rotation, 0.0) and b_gate.collision_layer == SHORTCUT_GATE.WORLD_SOLID_LAYER and not b_gate.collision_shape.disabled,
		"dropped bridge locks horizontal as solid layer-1 floor")
	var ray_after := PhysicsRayQueryParameters2D.create(Vector2(990.0, -460.0), Vector2(990.0, -370.0), 1)
	var hit_after: Dictionary = space.intersect_ray(ray_after)
	_check(not hit_after.is_empty() and hit_after.get("collider") == b_gate,
		"chasm midpoint raycast hits dropped bridge deck")

	player.global_position = Vector2(895.0, -424.0)
	player.velocity = Vector2.ZERO
	await _frames(8)
	var grounded_on_bridge := false
	Input.action_press("move_right")
	for _tick in range(48):
		await _frames(1)
		if player.global_position.x > 965.0 and player.global_position.x < 1025.0 and player.is_on_floor():
			grounded_on_bridge = true
		if player.global_position.x > 1095.0:
			break
	_release_inputs()
	_check(grounded_on_bridge and player.global_position.x > 1080.0 and player.is_on_floor(),
		"player physically walks across dropped bridge deck onto far ledge (x=%.1f)" % player.global_position.x)

	await _retire_scene(scene)
	_check(await RETIRE.drain(self), "explicit portcullis/bridge scene retires audio cleanly")


func _settle_world_residency(world: Node, focus: Vector2) -> void:
	world.player.global_position = focus
	world.player.velocity = Vector2.ZERO
	world.world_platforms.warm(world, focus)
	world.cave_world.warm_collision_focus(focus)
	world.chapter_terrain.warm_focus(focus)
	for _i in range(18):
		world.world_gameplay_residency.update(world, focus, Vector2.ZERO, 1.0 / 60.0)
		var snap: Dictionary = world.world_gameplay_residency.snapshot()
		if int(snap.get("pending_build", 0)) == 0 and int(snap.get("pending_release", 0)) == 0:
			break
		await process_frame


func _walk_world_passage(world: Node, direction: int) -> bool:
	_release_inputs()
	var move_action := "move_right" if direction > 0 else "move_left"
	Input.action_press(move_action)
	world.player.process_mode = Node.PROCESS_MODE_ALWAYS
	var prev: Vector2 = world.player_world_position()
	var max_step := 0.0
	var move_frames := 0
	var deadline := 0
	while move_frames < 5400:
		if not world.world_passage.settling:
			Input.action_press(move_action)
		await _frames(1)
		if not world.world_passage.settling:
			move_frames += 1
			world.world_passage.step()
		else:
			world.player.process_mode = Node.PROCESS_MODE_INHERIT
			if deadline == 0:
				deadline = Time.get_ticks_msec() + 18000
			if Time.get_ticks_msec() >= deadline:
				break
		var cur: Vector2 = world.player_world_position()
		max_step = maxf(max_step, cur.distance_to(prev))
		prev = cur
		if not world.world_passage.active:
			break
	_release_inputs()
	world.player.process_mode = Node.PROCESS_MODE_INHERIT
	_check(max_step < 35.0, "world position remains continuous across physical supply conduit (max_step=%.2f)" % max_step)
	return not world.world_passage.active


func _validate_world_persistence_bellways_and_corridor() -> void:
	_clean_save()
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	world.config_path = ROUTES.config_path("demo_ch01_moss_bell_court")
	root.add_child(world)
	await READY.wait_for(world)
	current_scene = world
	for enemy in get_nodes_in_group("enemy"):
		enemy.queue_free()
	await _frames(3)

	# 1) Bellway Station Rigs in Ch01
	var archive_bellway := LEVEL_HOST.find(world, "moss_archive_return") as Area2D
	var lift_bellway := LEVEL_HOST.find(world, "moss_salt_lift_lower") as Area2D
	var sleeping_bell := LEVEL_HOST.find(world, "a01_court_sleeping_bell_home") as Area2D
	var drainpipe_mouth := LEVEL_HOST.find(world, "moss_rain_pipe") as Area2D
	var workshop_foyer := LEVEL_HOST.find(world, "upgrade_thread_dash_1_access_a") as Area2D
	_check(archive_bellway != null and archive_bellway.has_node("BellwayStationRig"),
		"cross-region fast-travel portal mounts BellwayStationRig")
	_check(lift_bellway != null and lift_bellway.has_node("BellwayStationRig")
		and sleeping_bell != null and sleeping_bell.has_node("BellwayStationRig"),
		"cableway and sleeping-bell stations mount BellwayStationRig")
	_check(drainpipe_mouth != null and not drainpipe_mouth.has_node("BellwayStationRig"),
		"walkable physical passage mouth keeps corridor mouth without BellwayStationRig")
	_check(workshop_foyer != null and not workshop_foyer.has_node("BellwayStationRig"),
		"local upgrade workshop foyer omits BellwayStationRig")

	var rig: Node2D = archive_bellway.get_node("BellwayStationRig")
	_check(not bool(rig.get("station_open")), "locked archive return Bellway starts with damper engaged")
	world.story_flags["world_shortcut_archive_return"] = true
	world._add_inventory_item("double_thread_jump", 1, false)
	world._sync_player_abilities()
	world._refresh_world_portals()
	rig.call("sync_from_portal")
	_check(bool(rig.get("station_open")), "unlocking latch + ability opens BellwayStationRig state")
	rig.call("ring_departure", world)
	_check(int(rig.get("resonance_count")) == 1 and float(rig.get("resonance_timer")) > 0.3 and rig.is_processing(),
		"BellwayStationRig departure ritual triggers acoustic resonance waves")
	rig._process(0.60)
	_check(is_zero_approx(float(rig.get("resonance_timer"))) and not rig.is_processing(),
		"BellwayStationRig sleeps _process once departure resonance fades")

	# 2) Ch01 Lever PhysicalShortcutGate residency release/rebuild + disk restart persistence
	var lever_pos := Vector2(2460.0, 5620.0)
	await _settle_world_residency(world, lever_pos)
	var ch1_lever := LEVEL_HOST.find(world, "shortcut_lever") as Area2D
	_check(is_instance_valid(ch1_lever), "Ch01 lever becomes resident in World mode")
	var ch1_gate := ch1_lever.get_node_or_null("PhysicalShortcutGate") as AnimatableBody2D
	_check(ch1_gate != null and not ch1_gate.is_open, "World Ch01 lever mounts closed PhysicalShortcutGate")
	world.player.global_position = lever_pos
	world._activate_lever(ch1_lever)
	_check(ch1_gate.is_open and world._is_shortcut_open("ch01_vault_hub_shortcut"),
		"activating World Ch01 lever opens gate and records opened_shortcuts")

	# Release outside keep window (+6000px) and rebuild
	await _settle_world_residency(world, lever_pos + Vector2(6000.0, 0.0))
	_check(not is_instance_valid(ch1_lever), "distant opened lever releases cleanly from residency")
	await _settle_world_residency(world, lever_pos)
	var rebuilt_lever := LEVEL_HOST.find(world, "shortcut_lever") as Area2D
	var rebuilt_gate := rebuilt_lever.get_node_or_null("PhysicalShortcutGate") as AnimatableBody2D if is_instance_valid(rebuilt_lever) else null
	_check(rebuilt_gate != null and rebuilt_gate.is_open and is_equal_approx(rebuilt_gate.travel, 1.0) and rebuilt_gate.collision_layer == 0,
		"residency-rebuilt lever restores PhysicalShortcutGate in open state")

	# Save at first bell shrine and restart a fresh World instance from disk
	var shrine_pos := Vector2(1710.0, 3712.0)
	await _settle_world_residency(world, shrine_pos)
	var shrine := LEVEL_HOST.find(world, "save_first_bell") as Area2D
	world.player.global_position = shrine_pos
	world._activate_save_point(shrine)
	var disk := STATE.new()
	_check(disk.read(SAVE_PATH) and bool(disk.get_region("demo_ch01_moss_bell_court").get("opened_shortcuts", {}).get("ch01_vault_hub_shortcut", false)),
		"opened shortcut persists in world save file on disk")

	await _retire_scene(world)
	world = load("res://scenes/World.tscn").instantiate()
	world.world_resume = true
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	await READY.wait_for(world)
	current_scene = world
	for enemy in get_nodes_in_group("enemy"):
		enemy.queue_free()
	await _frames(3)
	await _settle_world_residency(world, lever_pos)
	var resumed_lever := LEVEL_HOST.find(world, "shortcut_lever") as Area2D
	var resumed_gate := resumed_lever.get_node_or_null("PhysicalShortcutGate") as AnimatableBody2D if is_instance_valid(resumed_lever) else null
	_check(resumed_gate != null and resumed_gate.is_open and is_equal_approx(resumed_gate.travel, 1.0)
		and resumed_gate.collision_layer == 0 and resumed_gate.nudge_count == 0,
		"disk-resumed World restores opened PhysicalShortcutGate immediately without replay shake")

	# 3) Cross-region physical passage #6: obsidian_rain_supply_conduit (Ch05 <-> Ch02)
	var routes := PASSAGE.routes()
	_check(routes.size() == 6, "six physical corridors registered in world_passages.json")
	var rain_mouth := ROUTES.portal("demo_ch02_rain_foundry_canal", "upgrade_obsidian_rain_return_b")
	world._travel_world(ROUTES.config_path("demo_ch02_rain_foundry_canal"), Vector2(rain_mouth.position[0], rain_mouth.position[1]))
	await _frames(6)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var rain_area := LEVEL_HOST.find(world, "upgrade_obsidian_rain_return_b") as Area2D
	_check(rain_area != null and bool(rain_area.get_meta("world_portal_data", {}).get("interact_to_enter", false)),
		"Ch02 supply conduit mouth enforces deliberate F entry")
	world.player.global_position = rain_area.global_position
	_check(not world.world_passage.begin("upgrade_obsidian_rain_return_b") and not world.world_passage.active,
		"Ch02 near-side supply conduit stays locked before far-side camp unlock")

	var obs_mouth := ROUTES.portal("demo_ch05_obsidian_pilgrim_road", "upgrade_obsidian_rain_return_a")
	world.process_mode = Node.PROCESS_MODE_INHERIT
	world._travel_world(ROUTES.config_path("demo_ch05_obsidian_pilgrim_road"), Vector2(obs_mouth.position[0], obs_mouth.position[1]))
	await _frames(8)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var obs_area := LEVEL_HOST.find(world, "upgrade_obsidian_rain_return_a") as Area2D
	_check(obs_area != null and bool(obs_area.get_meta("world_portal_data", {}).get("interact_to_enter", false)),
		"Ch05 camp supply conduit mouth enforces deliberate F entry")
	world.player.global_position = obs_area.global_position
	world.player.velocity = Vector2.ZERO
	world.world_platforms.warm(world, obs_area.global_position)
	world.cave_world.warm_collision_focus(obs_area.global_position)
	world.chapter_terrain.warm_focus(obs_area.global_position)
	world.player.process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(10)

	Input.action_press("move_left")
	world.world_passage.try_walk_entry()
	_release_inputs()
	_check(not world.world_passage.active, "walking left across Ch05 camp shrine does not auto-enter conduit")

	world._try_interact()
	_check(world.world_passage.active and String(world.world_passage.route.get("id", "")) == "obsidian_rain_supply_conduit",
		"pressing F at Ch05 supply mouth enters physical obsidian_rain_supply_conduit")
	var arrived_ch02 := await _walk_world_passage(world, -1)
	_check(arrived_ch02 and String(world.config.get("id", "")) == "demo_ch02_rain_foundry_canal",
		"physical walk from Ch05 arrives seamlessly in Ch02 Rain Foundry")
	_check(bool(world.world_passage.last_result.get("staged", false)),
		"obsidian_rain_supply_conduit stages destination during the walk")
	_check(bool(world.story_flags.get("world_shortcut_obsidian_rain_service", false)),
		"arriving from Ch05 unlocks persistent world_shortcut_obsidian_rain_service latch")

	var rain_return := LEVEL_HOST.find(world, "upgrade_obsidian_rain_return_b") as Area2D
	world.player.global_position = rain_return.global_position
	world.player.velocity = Vector2.ZERO
	world.world_platforms.warm(world, rain_return.global_position)
	world.cave_world.warm_collision_focus(rain_return.global_position)
	world.chapter_terrain.warm_focus(rain_return.global_position)
	world.player.process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(10)
	world._try_interact()
	_check(world.world_passage.active and String(world.world_passage.route.get("id", "")) == "obsidian_rain_supply_conduit",
		"unlocked Ch02 supply mouth admits return walk to Ch05")
	var arrived_ch05 := await _walk_world_passage(world, 1)
	_check(arrived_ch05 and String(world.config.get("id", "")) == "demo_ch05_obsidian_pilgrim_road",
		"physical return walk from Ch02 arrives seamlessly back in Ch05 Obsidian Camp")

	world.process_mode = Node.PROCESS_MODE_INHERIT
	await _retire_scene(world)
	current_scene = null
	_clean_save()
	_check(await RETIRE.drain(self), "World persistence & passage validation retires all audio")


func _run() -> void:
	await _validate_six_chapter_side_arch_levers()
	await _validate_explicit_portcullis_and_drop_bridge()
	await _validate_world_persistence_bellways_and_corridor()
	_check(checks >= 40, "suite exercises at least 40 assertions (actual=%d)" % checks)
	if failures.is_empty():
		print("PHYSICAL_SHORTCUTS_DEPORTAL_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("PHYSICAL_SHORTCUTS_DEPORTAL_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
