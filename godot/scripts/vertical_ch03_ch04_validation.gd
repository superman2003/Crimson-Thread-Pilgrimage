extends SceneTree
## R8-3 focused validation: Ch03 Three-Tier Upper Archive Tower & Ch04 Great-Tree Canopy Shaft
## + non-damaging kinetic/ecological gimmicks (sliding_bookcase, counterweight_scale,
## bloom_bud_platform, silk_catapult) and high-altitude copper grapple anchors.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const SURVEY := preload("res://scripts/survey_map_knowledge.gd")
const KINETIC := preload("res://scripts/kinetic_archive_greenhouse.gd")

const CH03_PATH := "res://data/demo_ch03_saltwhite_archive.json"
const CH04_PATH := "res://data/demo_ch04_broken_string_greenhouse.json"
const SAVE_PATH := "user://vertical_ch03_ch04_validation.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("VERTICAL_CH03_CH04_FAIL: " + label)


func _frames(count: int = 1) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _release_inputs() -> void:
	for action in ["move_left", "move_right", "jump", "dash", "attack", "aim_up", "aim_down", "hook", "interact"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _clean_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".previous"]:
		var global_p := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(SAVE_PATH + suffix):
			DirAccess.remove_absolute(global_p)


func _pause_enemies(world: Node) -> void:
	for enemy in get_nodes_in_group("enemy"):
		if LEVEL_HOST.owns(world, enemy):
			enemy.set_physics_process(false)
			if enemy is Area2D:
				(enemy as Area2D).monitoring = false


func _warm_at(world: Node, pos: Vector2) -> void:
	var player: CharacterBody2D = world.player
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.hurt_timer = 0.0
	player.arrival_guard_timer = 0.0
	player.reset_camera_after_arrival()
	world._warm_arrival_cave()
	world._warm_arrival_terrain()
	world._warm_arrival_platforms()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	_clean_save()

	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.world_resume = false
	world.world_save_path = SAVE_PATH
	root.add_child(world)
	await READY.wait_for(world)
	current_scene = world
	await _frames(8)

	# Ch01 (moss_cavern) must NOT mount ArchiveGreenhouseGimmicks
	var ch01_host := LEVEL_HOST.region_parent(world)
	_check(ch01_host.get_node_or_null(KINETIC.CONTAINER_NAME) == null,
		"Ch01 moss_cavern does not activate Ch03/Ch04 archive_greenhouse_gimmicks")

	await _verify_ch03_archive(world)
	await _verify_ch04_greenhouse(world)

	_release_inputs()
	RETIRE.retire_tree(world)
	world.queue_free()
	await _frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	_check(await RETIRE.drain(self), "World audio ownership retires cleanly with zero pending players")

	await _verify_standalone_ch03_ch04()
	_clean_save()

	if failures.is_empty():
		print("VERTICAL_CH03_CH04_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("VERTICAL_CH03_CH04_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _verify_ch03_archive(world: Node) -> void:
	world._travel_world(CH03_PATH, Vector2(300.0, 2580.0))
	await _frames(8)
	_pause_enemies(world)

	_check(String(world.config.get("id", "")) == "demo_ch03_saltwhite_archive",
		"World travels to Ch03 Saltwhite Archive")
	var region_parent := LEVEL_HOST.region_parent(world)
	var container := region_parent.get_node_or_null(KINETIC.CONTAINER_NAME) as Node2D
	_check(container != null, "Ch03 mounts ArchiveGreenhouseGimmicks container")
	_check(get_nodes_in_group("pogo_surface").is_empty(), "Ch03 introduces zero pogo_surface nodes")
	_check(get_nodes_in_group("hazard").is_empty(), "Ch03 introduces zero hazard group nodes")
	_check(int(world.hazard_total) == 0, "Ch03 maintains hazard_total == 0")

	# Verify Upper Archive Tiers & Spire Lantern room topology, vertical span, and owner_room closure
	var room_by_id := {}
	for room in world.config.get("map_rooms", []):
		room_by_id[String(room.get("id", ""))] = room
	_check(room_by_id.has("upper_archive_tiers") and room_by_id.has("archive_spire_lantern"),
		"Ch03 defines upper_archive_tiers and archive_spire_lantern rooms")
	_check(READY.original_camera_zones(world) == 15,
		"Ch03 preserves exact 15 original camera zones for experience suite compatibility")

	var min_plat_y := INF
	var max_plat_y := -INF
	for plat in world.config.get("platforms", []):
		var r: Array = plat.get("rect", [])
		if r.size() == 4 and float(r[0]) < 7500.0:
			min_plat_y = minf(min_plat_y, float(r[1]))
			max_plat_y = maxf(max_plat_y, float(r[1]))
	_check(min_plat_y <= 260.0 and (max_plat_y - min_plat_y) >= 2450.0,
		"Ch03 vertical playable span expands upward to y<=260 (>=2450px total tower height)")

	var spire_owner := SURVEY.owner_room(world.config, Rect2(3820.0, 206.0, 12.0, 12.0))
	_check(String(spire_owner.get("id", "")) == "archive_spire_lantern",
		"Ch03 spire collectible closes cleanly inside archive_spire_lantern owner_room")

	# Verify 4 new brass grapple_anchors in Upper Archive Tiers & Spire
	world._add_inventory_item("echo_hook", 1, false)
	world._sync_player_abilities()
	for ring_id in ["archive_tier1_brass_ring", "archive_tier2_brass_ring", "archive_spire_east_ring", "archive_spire_apex_ring"]:
		var ring_node := LEVEL_HOST.find(world, ring_id) as Node2D
		_check(ring_node != null and ring_node.is_in_group("grapple_anchor") and bool(ring_node.get_meta("grapple_enabled", false)),
			"Ch03 upper brass grapple anchor %s instantiated and enabled with echo_hook" % ring_id)

	if container == null:
		return

	var player: CharacterBody2D = world.player
	var hp_start: int = player.hp

	# --- 1. Sliding Bookcase #1 ("bookcase_tier1_gate") lateral slash & climbing test ---
	var bc1 := container.get_node_or_null("bookcase_tier1_gate") as Node2D
	_check(bc1 != null and bc1.is_in_group("sliding_bookcase") and not bc1.is_in_group("hazard") and not bc1.is_in_group("pogo_surface"),
		"Ch03 bookcase_tier1_gate mounted in sliding_bookcase group without trap groups")
	if bc1 != null:
		# Stand beside the right side of bookcase_tier1_gate on uar_tier1_east [4020, 1086, 360, 26]
		_warm_at(world, Vector2(4348.0, 1084.0))
		await _frames(12)
		_check(player.is_on_floor() and absf(player.global_position.y - 1086.0) < 4.0,
			"Player stands on uar_tier1_east beside bookcase_tier1_gate")
		var before_rect: Rect2 = bc1.call("current_world_rect")
		_check(not bool(bc1.get("slid")) and is_zero_approx(float(bc1.get("current_dx"))),
			"bookcase_tier1_gate starts unslid at dx=0")

		# Face left toward the bookcase and perform a real lateral needle slash
		player.facing = -1
		player.sprite.flip_h = true
		player._start_attack(&"attack_1", false, Vector2.LEFT)
		for _tick in 45:
			await _frames(1)
			if bool(bc1.get("slid")) and not bool(bc1.get("moving")):
				break
		var after_rect: Rect2 = bc1.call("current_world_rect")
		_check(bool(bc1.get("slid")) and int(bc1.get("strike_count")) >= 1,
			"Lateral needle slash activates bookcase_tier1_gate")
		_check(is_equal_approx(float(bc1.get("current_dx")), -148.0) and absf(after_rect.position.x - (before_rect.position.x - 148.0)) < 1.0,
			"bookcase_tier1_gate glides smoothly -148px along its brass guide rail")
		_check((bc1.get("salt_motes") as Array).size() > 0,
			"bookcase_tier1_gate emits procedural salt-dust motes while sliding")

		# Stand physically on top of the slid AnimatableBody2D bookcase (top y = 970)
		_warm_at(world, Vector2(after_rect.get_center().x, after_rect.position.y - 4.0))
		await _frames(12)
		_check(player.is_on_floor() and absf(player.global_position.y - 970.0) < 4.0,
			"Slid bookcase_tier1_gate physically supports Player standing on its top cornice")

		# Also verify bookcase_tier2_alcove slides +136px to form Tier 3 stepping stone
		var bc2 := container.get_node_or_null("bookcase_tier2_alcove") as Node2D
		_check(bc2 != null, "Ch03 mounts second upper bookcase bookcase_tier2_alcove")
		if bc2 != null:
			bc2.call("on_player_slash", player, Vector2.RIGHT, &"slash")
			for _tick in 45:
				await _frames(1)
				if not bool(bc2.get("moving")):
					break
			_check(bool(bc2.get("slid")) and is_equal_approx(float(bc2.get("current_dx")), 136.0),
				"bookcase_tier2_alcove slides +136px into its Tier 3 stepping position")

	# --- 2. Counterweight Scale ("scale_tier1_central") coupled dual-pan linkage test ---
	var scale1 := container.get_node_or_null("scale_tier1_central") as Node2D
	_check(scale1 != null and scale1.is_in_group("counterweight_scale") and not scale1.is_in_group("hazard"),
		"Ch03 scale_tier1_central mounted cleanly")
	if scale1 != null:
		var left_pan := scale1.get_node_or_null("LeftPan") as AnimatableBody2D
		var right_pan := scale1.get_node_or_null("RightPan") as AnimatableBody2D
		_check(left_pan != null and right_pan != null, "scale_tier1_central owns LeftPan and RightPan AnimatableBody2D nodes")
		var neutral_y: float = scale1.global_position.y + float(scale1.get("hang_length"))

		# Land on LeftPan -> LeftPan sinks, RightPan rises symmetrically
		_warm_at(world, Vector2(left_pan.global_position.x, left_pan.global_position.y - 4.0))
		await _frames(62)
		var left_y_loaded: float = left_pan.global_position.y
		var right_y_lifted: float = right_pan.global_position.y
		_check(player.is_on_floor() and absf(player.global_position.y - left_y_loaded) < 5.0,
			"Player stays grounded on sinking LeftPan without detachment")
		_check(left_y_loaded > neutral_y + 70.0 and right_y_lifted < neutral_y - 70.0,
			"Standing on LeftPan depresses LeftPan (>70px) and simultaneously elevates RightPan (>70px)")
		_check(absf((left_y_loaded - neutral_y) + (right_y_lifted - neutral_y)) < 0.05,
			"Counterweight scale preserves exact symmetric dual-pan cable conservation")

		# Step off onto RightPan -> hold_timer keeps it steady first, then reverses balance!
		_warm_at(world, Vector2(right_pan.global_position.x, right_pan.global_position.y - 4.0))
		await _frames(115)
		_check(right_pan.global_position.y > neutral_y + 55.0 and left_pan.global_position.y < neutral_y - 55.0,
			"Standing on RightPan reverses balance and lifts LeftPan above neutral")

	# --- 3. Spire Lantern Apex reachability, grapple ring pull & camera framing ---
	_warm_at(world, Vector2(3590.0, 342.0))
	await _frames(10)
	_check(player.is_on_floor() and absf(player.global_position.y - 344.0) < 4.0,
		"Player stands on uar_spire_balcony_w inside archive_spire_lantern")
	player.facing = 1
	player.sprite.flip_h = false
	Input.action_press("aim_up")
	var hooked: bool = player._try_start_grapple()
	Input.action_release("aim_up")
	_check(hooked and is_instance_valid(player.grapple_anchor) and String(player.grapple_anchor.name) == "archive_spire_apex_ring",
		"Player grapples archive_spire_apex_ring from spire balcony")
	for _tick in 50:
		if player.grapple_timer <= 0.0:
			break
		await _frames(1)

	_warm_at(world, Vector2(3820.0, 242.0))
	await _frames(12)
	var cam: Camera2D = player.get_node("Camera2D")
	var half_view := Vector2(root.size) / cam.zoom * 0.5
	var view_rect := Rect2(cam.get_screen_center_position() - half_view, half_view * 2.0)
	_check(player.is_on_floor() and absf(player.global_position.y - 246.0) < 4.0,
		"Player stands solidly on Ch03 highest platform uar_spire_apex (y=246)")
	_check(view_rect.has_point(player.global_position + Vector2(0.0, -40.0)) and cam.limit_left < cam.limit_right and cam.limit_top < cam.limit_bottom,
		"Camera frames Player cleanly at Ch03 Spire Lantern apex without top clipping")
	_check(player.hp == hp_start, "All Ch03 archive gimmicks and spire ascent deal zero damage")


func _verify_ch04_greenhouse(world: Node) -> void:
	world._travel_world(CH04_PATH, Vector2(330.0, 1740.0))
	await _frames(8)
	_pause_enemies(world)

	_check(String(world.config.get("id", "")) == "demo_ch04_broken_string_greenhouse",
		"World travels to Ch04 Broken-String Greenhouse")
	var region_parent := LEVEL_HOST.region_parent(world)
	var container := region_parent.get_node_or_null(KINETIC.CONTAINER_NAME) as Node2D
	_check(container != null, "Ch04 mounts ArchiveGreenhouseGimmicks container")
	_check(get_nodes_in_group("pogo_surface").is_empty(), "Ch04 introduces zero pogo_surface nodes")
	_check(get_nodes_in_group("hazard").is_empty(), "Ch04 introduces zero hazard group nodes")
	_check(int(world.hazard_total) == 0, "Ch04 maintains hazard_total == 0")

	var room_by_id := {}
	for room in world.config.get("map_rooms", []):
		room_by_id[String(room.get("id", ""))] = room
	_check(room_by_id.has("canopy_shaft") and room_by_id.has("crown_sun_belfry"),
		"Ch04 defines canopy_shaft and crown_sun_belfry vertical rooms")
	_check(READY.original_camera_zones(world) == 16,
		"Ch04 preserves exact 16 original camera zones for greenhouse experience suite")

	var min_plat_y := INF
	var max_plat_y := -INF
	for plat in world.config.get("platforms", []):
		var r: Array = plat.get("rect", [])
		if r.size() == 4 and float(r[0]) < 7500.0:
			min_plat_y = minf(min_plat_y, float(r[1]))
			max_plat_y = maxf(max_plat_y, float(r[1]))
	_check(min_plat_y <= 210.0 and (max_plat_y - min_plat_y) >= 2250.0,
		"Ch04 vertical playable span expands upward to y<=210 (>=2250px total tree height)")

	var crown_owner := SURVEY.owner_room(world.config, Rect2(3535.0, 158.0, 12.0, 12.0))
	_check(String(crown_owner.get("id", "")) == "crown_sun_belfry",
		"Ch04 crown collectible closes cleanly inside crown_sun_belfry owner_room")

	world._add_inventory_item("echo_hook", 1, false)
	world._sync_player_abilities()
	for ring_id in ["canopy_shaft_west_ring", "canopy_shaft_east_ring", "canopy_belfry_west_ring", "canopy_belfry_apex_ring"]:
		var ring_node := LEVEL_HOST.find(world, ring_id) as Node2D
		_check(ring_node != null and ring_node.is_in_group("grapple_anchor") and bool(ring_node.get_meta("grapple_enabled", false)),
			"Ch04 canopy copper grapple anchor %s instantiated and enabled with echo_hook" % ring_id)

	if container == null:
		return

	var player: CharacterBody2D = world.player
	var hp_start: int = player.hp

	# --- 1. Bloom Bud Platform ("bud_canopy_lower") 0.15s bloom, 110px width, 3.5s hold & tremor ---
	var bud1 := container.get_node_or_null("bud_canopy_lower") as Node2D
	_check(bud1 != null and bud1.is_in_group("bloom_bud_platform") and not bud1.is_in_group("pogo_surface") and not bud1.is_in_group("hazard"),
		"bud_canopy_lower stays strictly out of pogo_surface and hazard groups")
	if bud1 != null:
		var cshape := bud1.get_node("BloomPetalBody/BloomCollisionShape") as CollisionShape2D
		_check(cshape != null and cshape.disabled and String(bud1.get("state")) == "closed",
			"bud_canopy_lower starts closed with CollisionShape2D disabled")
		_check(is_equal_approx(float(bud1.call("bloom_diameter")), 110.0),
			"bud_canopy_lower has exact 110px petal landing width")

		# Trigger with a real melee slash from adjacent position
		_warm_at(world, Vector2(bud1.global_position.x - 52.0, bud1.global_position.y + 18.0))
		player.velocity = Vector2.ZERO
		player.facing = 1
		player.sprite.flip_h = false
		player._start_attack(&"attack_1", false, Vector2.RIGHT)
		var entered_unfurl := false
		for _tick in 5:
			await _frames(1)
			if String(bud1.get("state")) == "unfurling":
				entered_unfurl = true
				break
		_check(entered_unfurl and cshape.disabled,
			"Slash puts bud_canopy_lower into 0.15s unfurling delay before enabling collider")

		# Advance past 0.15s unfurl delay (~11 physics frames)
		await _frames(11)
		_check(String(bud1.get("state")) == "bloomed" and not cshape.disabled and bool(bud1.call("is_bloomed")),
			"bud_canopy_lower blooms after 0.15s and enables its 110px CollisionShape2D")
		_check(float(bud1.get("state_timer")) > 3.1 and float(bud1.get("state_timer")) <= 3.5,
			"Bloomed bud initializes its 3.5s active support window")

		# Stand near outer petal edge (+34px from center, inside 110px diameter!) and jump off
		_warm_at(world, Vector2(bud1.global_position.x + 34.0, bud1.global_position.y - 4.0))
		await _frames(12)
		_check(player.is_on_floor() and absf(player.global_position.y - bud1.global_position.y) < 4.5,
			"Bloomed 110px petal platform physically supports Player standing off-center")

		Input.action_press("jump")
		await _frames(8)
		Input.action_release("jump")
		_check(player.velocity.y < -250.0 and player.global_position.y < bud1.global_position.y - 20.0,
			"Player can cleanly jump off the bloomed petal platform")

		# Advance into the final 0.85s pre-wilt window (~162 frames elapsed -> ~0.6s remaining)
		await _frames(158)
		_check(String(bud1.get("state")) == "bloomed" and bool(bud1.get("tremor_active")),
			"Bloomed bud activates pre-wilt micro-tremor warning before folding")

		# Advance past 3.5s total -> bud folds closed and disables collider
		await _frames(55)
		_check(String(bud1.get("state")) == "closed" and cshape.disabled and not bool(bud1.get("tremor_active")),
			"Bud folds back to closed state and disables CollisionShape2D after 3.5s")

	# --- 2. Test downslash & flying-needle triggers on the other bloom buds ---
	var bud2 := container.get_node_or_null("bud_canopy_east") as Node2D
	if bud2 != null:
		_warm_at(world, Vector2(bud2.global_position.x, bud2.global_position.y - 32.0))
		player.velocity = Vector2(0.0, 120.0)
		player.air_jump_available = false
		Input.action_press("aim_down")
		player._start_attack(&"attack_1", false, Vector2.DOWN)
		for _tick in 6:
			await _frames(1)
			if int(bud2.get("strike_count")) >= 1:
				break
		Input.action_release("aim_down")
		await _frames(11)
		_check(bool(bud2.call("is_bloomed")) and StringName(bud2.get("last_trigger_source")) == &"downslash",
			"Aerial downslash triggers bud_canopy_east to bloom in 0.15s and grants upward hop")

	var bud3 := container.get_node_or_null("bud_canopy_upper_w") as Node2D
	if bud3 != null:
		_warm_at(world, Vector2(bud3.global_position.x - 86.0, bud3.global_position.y + 16.0))
		player.facing = 1
		player.sprite.flip_h = false
		player._start_attack(&"hook_throw", false, Vector2.RIGHT)
		for _tick in 8:
			await _frames(1)
			if int(bud3.get("strike_count")) >= 1:
				break
		await _frames(11)
		_check(bool(bud3.call("is_bloomed")) and StringName(bud3.get("last_trigger_source")) == &"flying_needle",
			"Flying needle (hook_throw) triggers bud_canopy_upper_w to bloom in 0.15s")

	# --- 3. Silk Catapult ("catapult_canopy_west" & "catapult_canopy_heart") launch tests ---
	var cat1 := container.get_node_or_null("catapult_canopy_west") as Node2D
	_check(cat1 != null and cat1.is_in_group("silk_catapult") and not cat1.is_in_group("hazard"),
		"catapult_canopy_west mounted in silk_catapult group without hazard group")
	if cat1 != null:
		# Contact launch test: drop Player onto taut harp cord at [3000, 818]
		_warm_at(world, Vector2(cat1.global_position.x, cat1.global_position.y - 24.0))
		player.velocity = Vector2(0.0, 180.0)
		player.air_jump_available = false
		var min_y_contact := player.global_position.y
		var peak_up_vel := 0.0
		for _tick in 38:
			await _frames(1)
			min_y_contact = minf(min_y_contact, player.global_position.y)
			peak_up_vel = minf(peak_up_vel, player.velocity.y)
		_check(int(cat1.get("launch_count")) >= 1 and peak_up_vel <= -950.0 and player.air_jump_available,
			"Touching catapult_canopy_west launches Player skyward (vy<=-950) and refreshes air jump")
		_check(min_y_contact < cat1.global_position.y - 250.0,
			"catapult_canopy_west propels Player >250px high into canopy_shaft")

	var cat2 := container.get_node_or_null("catapult_canopy_heart") as Node2D
	_check(cat2 != null, "Ch04 mounts mid-shaft catapult_canopy_heart")
	if cat2 != null:
		# Slash-pluck launch test from canopy_shaft_bough_mid [3380, 566] below [3510, 508]
		_warm_at(world, Vector2(3510.0, 564.0))
		await _frames(8)
		_check(player.is_on_floor() and absf(player.global_position.y - 566.0) < 4.0,
			"Player stands on canopy_shaft_bough_mid beneath catapult_canopy_heart")
		Input.action_press("aim_up")
		player._start_attack(&"attack_1", false, Vector2.UP)
		var min_y_slash := player.global_position.y
		for _tick in 42:
			await _frames(1)
			min_y_slash = minf(min_y_slash, player.global_position.y)
		Input.action_release("aim_up")
		_check(int(cat2.get("launch_count")) >= 1 and float(cat2.get("harmonic_timer")) > 0.0 and min_y_slash < 280.0,
			"Slashing catapult_canopy_heart plucks harp harmonics and launches Player into crown_sun_belfry (y<280)")

	# --- 4. Crown Sun Belfry Apex landing & camera framing ---
	_warm_at(world, Vector2(3535.0, 194.0))
	await _frames(12)
	var cam: Camera2D = player.get_node("Camera2D")
	var half_view := Vector2(root.size) / cam.zoom * 0.5
	var view_rect := Rect2(cam.get_screen_center_position() - half_view, half_view * 2.0)
	_check(player.is_on_floor() and absf(player.global_position.y - 198.0) < 4.0,
		"Player stands solidly on Ch04 highest crown bough sun_belfry_apex (y=198)")
	_check(view_rect.has_point(player.global_position + Vector2(0.0, -40.0)) and cam.limit_left < cam.limit_right and cam.limit_top < cam.limit_bottom,
		"Camera frames Player cleanly at Ch04 Crown Sun Belfry apex without clipping")
	_check(player.hp == hp_start, "All Ch04 ecological gimmicks and canopy shaft ascent deal zero damage")


func _verify_standalone_ch03_ch04() -> void:
	for path in [CH03_PATH, CH04_PATH]:
		var scene: Node2D = load("res://scenes/Main.tscn").instantiate()
		scene.set("config_path", path)
		root.add_child(scene)
		await READY.wait_for(scene)
		await _frames(6)
		var r_parent := LEVEL_HOST.region_parent(scene)
		var gimmicks := r_parent.get_node_or_null(KINETIC.CONTAINER_NAME)
		_check(gimmicks != null and gimmicks.get_child_count() >= 4,
			path + " standalone Main.tscn mounts all authored archive/greenhouse gimmicks")
		var owned_rings := 0
		for ring in get_nodes_in_group("grapple_anchor"):
			if LEVEL_HOST.owns(scene, ring):
				owned_rings += 1
		_check(owned_rings >= 4, path + " standalone Main.tscn also mounts authored grapple_anchor copper rings")
		RETIRE.retire_tree(scene)
		scene.queue_free()
		await _frames(4)
		AUDIO._stream_cache.clear()
		AUDIO._npc_voice_cache.clear()
		_check(await RETIRE.drain(self), path + " standalone audio ownership retires cleanly")
