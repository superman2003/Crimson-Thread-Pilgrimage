extends SceneTree
## R8-5 comprehensive validation (>= 65 assertions):
## 1) Three-stage breakable disguised secret walls (`BreakableSecretWall`), all 6 regional
##    materials, melee / flying-needle / thread-skill strikes, walk-in semi-transparent yield
##    compatibility, foreground curtain fade, and `secret_wall_broken_<clue_id>` save/reload persistence.
## 2) Complete removal of 46px concentric spoiler glow rings in `hidden_route_clue.gd`.
## 3) 950px Shakra-style cartographer singing acoustic/visual beacon (`CartographerChantBeacon`),
##    scattered salt-ink parchment & gold-dust trail (`CartographerPaperTrail`), `trunk_hint`
##    query & shop integration, and hand-drawn parchment draft trunk links (`SurveyDraftLinks`).

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const WALL_SCRIPT := preload("res://scripts/breakable_secret_wall.gd")
const CLUE_SCRIPT := preload("res://scripts/hidden_route_clue.gd")
const NOTES := preload("res://scripts/hidden_clue_notes.gd")
const RUNTIME := preload("res://scripts/cartography_runtime.gd")
const KNOWLEDGE := preload("res://scripts/survey_map_knowledge.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const STATE := preload("res://scripts/world_state.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const TOOL_EFFECT := preload("res://scripts/player_tool_effect.gd")

const SAVE := "user://secret_walls_cartographer_validation.json"

class PierceProbe extends Area2D:
	var hp := 5
	var dying := false
	var is_boss := false
	var is_elite := false
	func take_hit(amount: int, _direction: int) -> void:
		hp -= amount
	func get_hurtbox_rect() -> Rect2:
		return Rect2(global_position - Vector2(4, 4), Vector2(8, 8))


var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R8_5_FAIL: " + label)
	else:
		print("PASS " + label)


func tick(count: int = 1) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func room_rect_in(region: String, room_id: String) -> Rect2:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTES.config_path(region)))
	for room in raw.get("map_rooms", []):
		if String(room.get("id", "")) == room_id:
			var r: Array = room.get("layout_rect", [0, 0, 0, 0])
			return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	return Rect2()


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

	_verify_spoiler_glow_removed()
	_verify_pure_cartography_knowledge()
	await _verify_world_walls_and_cartographer()

	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
	if failures > 0:
		push_error("SECRET_WALLS_CARTOGRAPHER_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("SECRET_WALLS_CARTOGRAPHER_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)


func _verify_spoiler_glow_removed() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/hidden_route_clue.gd")
	check(not source.is_empty(), "hidden_route_clue.gd source is readable")
	check(not source.contains("46.0 - ring * 10.0") and not source.contains("46.0 - ring"), "46px concentric glow ring formula is removed from hidden_route_clue.gd")
	check(not source.contains("for ring in 4"), "4-ring glow loop is removed from hidden_route_clue.gd")
	var clue := CLUE_SCRIPT.new()
	clue.clue_id = "r8_clue_probe"
	clue.set_meta("hidden_route", {"id": "r8_clue_probe", "region_id": "demo_ch03_saltwhite_archive"})
	root.add_child(clue)
	check(not clue.has_spoiler_glow_rings() and is_zero_approx(clue.max_glow_radius()), "HiddenRouteClue reports zero spoiler glow rings and zero halo radius")
	check(clue.crack.size() == 6 and clue.micro_split_count() == 3, "HiddenRouteClue preserves 6-point hairline crack and adds 3 subtle micro-splits")
	var expected_kinds := {
		"demo_ch01_moss_bell_court": "moss",
		"demo_ch02_rain_foundry_canal": "steam",
		"demo_ch03_saltwhite_archive": "paper",
		"demo_ch04_broken_string_greenhouse": "root",
		"demo_ch05_obsidian_pilgrim_road": "ash",
		"demo_ch06_silent_crown_core": "thread",
	}
	var all_styles_ok := true
	for reg in expected_kinds:
		clue.set_meta("hidden_route", {"id": "probe", "region_id": reg})
		if String(clue.material_style().get("kind", "")) != expected_kinds[reg]:
			all_styles_ok = false
	check(all_styles_ok, "HiddenRouteClue resolves all six regional subtle seam styles")
	clue.free()


func _verify_pure_cartography_knowledge() -> void:
	var sellers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cartography_sellers.json"))
	check(sellers.size() == 6, "cartography_sellers.json defines all six regional cartographers")
	var all_trunks_valid := true
	for reg_id in sellers:
		var entry: Dictionary = sellers[reg_id]
		var th := KNOWLEDGE.trunk_hint(entry)
		if th.is_empty() or not th.contains("主干草稿") or int(entry.get("price", 0)) <= 0:
			all_trunks_valid = false
	check(all_trunks_valid, "every regional seller provides a non-empty authored trunk_hint and valid price")

	var fallback_cfg := {
		"map_rooms": [
			{"id": "secret_vault", "name": "隐秘金库", "kind": "secret", "layout_rect": [0, 0, 100, 100]},
			{"id": "entry", "name": "门廊", "layout_rect": [100, 0, 200, 100]},
			{"id": "atrium", "name": "中庭", "layout_rect": [320, 0, 200, 100]},
			{"id": "hidden_pocket", "name": "暗袋", "hidden": true, "layout_rect": [540, 0, 100, 100]},
			{"id": "tower", "name": "高塔", "layout_rect": [660, 0, 200, 100]},
		],
		"connections": [
			{"from": "entry", "to": "atrium"},
			{"from": "atrium", "to": "tower"},
			{"from": "atrium", "to": "secret_vault"},
		],
	}
	var derived_hint := KNOWLEDGE.trunk_hint({}, fallback_cfg)
	check(derived_hint == "门廊 → 中庭 → 高塔" and not derived_hint.contains("隐秘") and not derived_hint.contains("暗袋"),
		"fallback trunk_hint summarizes public rooms without leaking secret or hidden rooms")

	var flags: Dictionary = {}
	var far := KNOWLEDGE.chant_proximity(Vector2(0, 0), Vector2(1200, 0), flags, "r8_reg", false)
	check(not far.active and not far.in_range and far.band == "silent" and is_zero_approx(far.strength),
		"chant_proximity stays silent beyond 950px outside the seller room")
	var edge := KNOWLEDGE.chant_proximity(Vector2(0, 0), Vector2(950, 0), flags, "r8_reg", false)
	check(edge.active and edge.in_range and edge.band == "faint",
		"chant_proximity activates cleanly at the exact 950px boundary")
	var mid := KNOWLEDGE.chant_proximity(Vector2(100, 0), Vector2(600, 0), flags, "r8_reg", false)
	check(mid.active and mid.band == "clear" and mid.strength > 0.40 and is_equal_approx(mid.direction.x, 1.0),
		"chant_proximity reports clear strength and exact direction vector at 500px")
	var near := KNOWLEDGE.chant_proximity(Vector2(450, 0), Vector2(600, 0), flags, "r8_reg", false)
	check(near.active and near.band == "close" and near.strength > 0.80,
		"chant_proximity escalates to close band within 280px")
	var same_room_far := KNOWLEDGE.chant_proximity(Vector2(0, 0), Vector2(1250, 0), flags, "r8_reg", true)
	check(same_room_far.active and same_room_far.in_seller_room and same_room_far.strength >= 0.24,
		"chant_proximity stays audible anywhere inside the cartographer's own room")

	check(KNOWLEDGE.draft_trunk_links(fallback_cfg, flags, "r8_reg").is_empty(),
		"unpurchased map exposes zero draft trunk links")
	JOURNAL.region(flags, "r8_reg").owned = true
	var after_buy := KNOWLEDGE.chant_proximity(Vector2(560, 0), Vector2(600, 0), flags, "r8_reg", true)
	check(not after_buy.active and after_buy.owned and after_buy.band == "silent" and is_zero_approx(after_buy.strength),
		"purchasing the regional map immediately silences chant_proximity even beside the seller")
	var public_links := KNOWLEDGE.draft_trunk_links(fallback_cfg, flags, "r8_reg")
	check(public_links.size() == 2, "purchased base map emits trunk links only between public rooms")
	var leaked_secret := false
	for l in public_links:
		if String(l.from) == "secret_vault" or String(l.to) == "secret_vault":
			leaked_secret = true
	check(not leaked_secret, "draft_trunk_links never leaks unvisited secret room connections")
	JOURNAL.region(flags, "r8_reg").charted["secret_vault"] = true
	check(KNOWLEDGE.draft_trunk_links(fallback_cfg, flags, "r8_reg").size() == 3,
		"draft_trunk_links includes a secret room connection once that secret room is charted")


func _wall_probe_needle(player: Node2D, at: Vector2, direction: int) -> Node2D:
	var needle := TOOL_EFFECT.new()
	needle.owner_player = player
	needle.direction = direction
	needle.payload = {"id": "tri_pin", "kind": "projectile", "damage": 1, "range": 320.0, "duration": 1.2, "fan_subprojectile": true}
	player.get_parent().add_child(needle)
	needle.global_position = at
	needle.set_physics_process(false)
	return needle


func _verify_world_walls_and_cartographer() -> void:
	var scene: Node = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = false
	scene.world_save_path = SAVE
	root.add_child(scene)
	current_scene = scene
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	await tick(4)
	scene.player.debug_invulnerable = true
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	# 1. Verify all 8 planned secret walls across all 6 regions & 6 material profiles.
	var plan: Array = ROUTES.cached_data().get("hidden_route_plan", [])
	check(plan.size() == 8, "world manifest contains all 8 planned hidden routes")
	var seen_materials := {}
	var by_region := {}
	for entry in plan:
		var reg := String(entry.region_id)
		if not by_region.has(reg):
			by_region[reg] = []
		by_region[reg].append(entry)

	var region_order := [
		"demo_ch02_rain_foundry_canal",
		"demo_ch03_saltwhite_archive",
		"demo_ch04_broken_string_greenhouse",
		"demo_ch05_obsidian_pilgrim_road",
		"demo_ch06_silent_crown_core",
		"demo_ch01_moss_bell_court",
	]
	for reg in region_order:
		var first_entry: Dictionary = by_region[reg][0]
		var target_center := room_rect_in(reg, String(first_entry.entrance_room_id)).get_center()
		if String(scene.config.get("id", "")) != reg:
			scene._travel_world(ROUTES.config_path(reg), target_center)
			await tick(10)
		for enemy in get_nodes_in_group("enemy"):
			enemy.set_physics_process(false)
		check(String(scene.config.get("id", "")) == reg, "travel reaches " + reg + " for secret wall & beacon audit")
		var reg_beacon := LEVEL_HOST.find(scene, "CartographerChantBeacon")
		var reg_trail := LEVEL_HOST.find(scene, "CartographerPaperTrail")
		check(reg_beacon != null and reg_trail != null and reg_trail.trail_count() >= 6 and reg_trail.max_trail_distance() <= RUNTIME.CHANT_BEACON_RANGE,
			reg + " spawns CartographerChantBeacon and >=6 CartographerPaperTrail pages within 950px")
		check(not reg_beacon.is_in_group("hazard") and not reg_beacon.is_in_group("pogo_surface") and not reg_trail.is_in_group("hazard") and not reg_trail.is_in_group("pogo_surface"),
			reg + " cartographer beacon and paper trail obey trap-free group contract")
		if reg == "demo_ch05_obsidian_pilgrim_road" and is_instance_valid(reg_trail):
			var route: Array[Vector2] = [Vector2(1270, 2760), Vector2(1120, 2760), Vector2(965, 2760), Vector2(798, 2708), Vector2(670, 2708), Vector2(535, 2756)]
			var aligned: bool = reg_trail.trail_count() == route.size()
			if aligned:
				for i in route.size():
					var next := route[i + 1] if i + 1 < route.size() else Vector2(460, 2720)
					var item: Dictionary = reg_trail.trail_items[i]
					aligned = aligned and (item.world_pos as Vector2).is_equal_approx(route[i]) \
						and (item.dir as Vector2).dot((next - route[i]).normalized()) > 0.999
			check(aligned, "Obsidian papers lie on the six ordered public landings and mark the next reachable step")
			check(reg_trail.min_trail_distance() > 82.0 and reg_trail.min_trail_distance() < 85.0
				and reg_trail.max_trail_distance() < 812.0, "Obsidian paper route continues from the approach to beside the seller")

		for entry in by_region[reg]:
			var cid := String(entry.id)
			var wall: Area2D = LEVEL_HOST.find(scene, "SecretWall_" + cid) as Area2D
			var clue: Node2D = LEVEL_HOST.find(scene, "HiddenClue_" + cid) as Node2D
			check(wall != null and clue != null and wall.position.is_equal_approx(clue.position),
				cid + " mounts paired BreakableSecretWall at exact HiddenClue position")
			if wall != null:
				seen_materials[String(wall.material_kind)] = true
				check(wall.collision_layer == 0 and not wall.is_in_group("hazard") and not wall.is_in_group("pogo_surface"),
					cid + " BreakableSecretWall is collision_layer=0 Area2D and trap-free")

				if cid == "ch04_beeswax_nook":
					# South rootrun: only the upper body reaches the veil at floor height.
					var saved_pos: Vector2 = scene.player.global_position
					scene.player.global_position = Vector2(4599.7, 2432.0)
					wall._poll_player_squeeze(scene, scene.player)
					for _s in 12:
						wall._process(0.04)
					check(wall.is_yielding_to_player() and float(wall.curtain_alpha) < 0.55,
						"beeswax veil yields when only the player's head overlaps")
					scene.player.global_position = Vector2(4566.0, 2432.0)
					wall._poll_player_squeeze(scene, scene.player)
					for _s in 12:
						wall._process(0.04)
					check(not wall.is_yielding_to_player() and float(wall.curtain_alpha) > 0.80,
						"beeswax veil conceals again one pixel clear of the player")
					check(not wall.is_broken and wall.hits_taken == 0 and not bool(scene.story_flags.get(wall.broken_flag_key(), false)),
						"passing below the beeswax veil does not break the wall")
					scene.player.global_position = saved_pos

	check(seen_materials.size() == 6
		and seen_materials.has("moss_stone")
		and seen_materials.has("rusted_iron")
		and seen_materials.has("bookshelf_seam")
		and seen_materials.has("gnarled_bark")
		and seen_materials.has("obsidian_brick")
		and seen_materials.has("crown_filigree"),
		"all 6 regional disguised wall materials (moss_stone/rusted_iron/bookshelf_seam/gnarled_bark/obsidian_brick/crown_filigree) are instantiated")

	# 2. In demo_ch01_moss_bell_court: verify line-of-sight non-occlusion, walk-in squeeze yield,
	#    and 3-hit shatter across Melee (hit 1), Flying Needle (hit 2), and Thread Skill (hit 3)!
	scene.player.set_physics_process(false)
	var attic_id := "ch01_hidden_attic"
	var attic_wall: Area2D = LEVEL_HOST.find(scene, "SecretWall_" + attic_id) as Area2D
	var attic_clue: Node2D = LEVEL_HOST.find(scene, "HiddenClue_" + attic_id) as Node2D
	check(attic_wall != null and not attic_wall.is_broken and attic_wall.hits_taken == 0,
		"ch01_hidden_attic wall starts unbroken at stage 0")
	var initial_curtain := float(attic_wall.curtain_alpha)
	check(initial_curtain > 0.85, "unbroken secret wall starts with opaque foreground disguise curtain")

	scene.player.global_position = attic_clue.global_position + Vector2(-48.0, 12.0)
	scene.player.velocity = Vector2.ZERO
	await tick(2)
	check(NOTES.can_observe(scene, attic_clue), "BreakableSecretWall never blocks HiddenClue sight raycast")

	# Walk-in squeeze without swinging weapon: yields semi-transparently without breaking!
	var attic_hidden_center := room_rect_in("demo_ch01_moss_bell_court", "hidden_attic").get_center()
	scene.player.global_position = attic_wall.global_position + Vector2(36.0, 0.0)
	attic_wall._physics_process(0.016)
	for _s in 12:
		attic_wall._process(0.04)
	check(attic_wall.is_yielding_to_player() and float(attic_wall.curtain_alpha) < 0.55,
		"walking into unbroken disguise yields foreground curtain semi-transparently")
	scene.player.global_position = attic_hidden_center
	scene._update_room_visit()
	attic_wall._physics_process(0.016)
	check(not attic_wall.is_broken and attic_wall.hits_taken == 0 and not bool(scene.story_flags.get("secret_wall_broken_" + attic_id, false)),
		"squeezing into hidden room without swinging does NOT break wall or grant secret_wall_broken_*")

	# Step back in front of the wall and re-enable player physics on a safe support platform for real weapon strikes.
	scene.player.global_position = attic_wall.global_position + Vector2(-56.0, 16.0)
	scene.player.velocity = Vector2.ZERO
	scene._update_room_visit()
	await tick(2)
	attic_wall._physics_process(0.016)
	for _s in 16:
		attic_wall._process(0.05)
	check(not attic_wall.is_yielding_to_player() and float(attic_wall.curtain_alpha) > 0.80,
		"stepping back out restores opaque disguised foreground curtain")

	# Hit 1: Real lateral basic melee slash (`attack_1`) via `player.attack_hitbox`.
	scene.player.global_position = attic_wall.global_position + Vector2(-42.0, 16.0)
	scene.player.facing = 1
	scene.player.sprite.flip_h = false
	scene.player.attack_timer = 0.0
	scene.player.attack_cancel_lock = 0.0
	scene.player._start_attack(&"attack_1", false, Vector2.RIGHT)
	for _step in 6:
		scene.player._update_attack(0.025)
		attic_wall._physics_process(0.025)
		if attic_wall.hits_taken >= 1:
			break
	check(attic_wall.hits_taken == 1 and not attic_wall.is_broken and attic_wall.last_hit_source == "melee",
		"Hit 1: lateral melee slash registers stage-1 crack on BreakableSecretWall")
	check(attic_wall.shake_timer > 0.0 and attic_wall.active_debris_count() >= 6 and attic_wall.sfx_event_count == 1,
		"Hit 1: produces micro-shake,moss-stone debris chips, and muffled echo SFX")
	# Finishing the same swing frames must NOT double-hit!
	for _step in 10:
		scene.player._update_attack(0.03)
		attic_wall._physics_process(0.03)
	check(attic_wall.hits_taken == 1, "single melee swing never multi-hits across active frames")

	# Hit 2: test actual needle advancement, not a manually asserted hit.
	var seam: Rect2 = attic_wall.get_hit_rect()
	var center := seam.get_center()
	var outgoing := _wall_probe_needle(scene.player, Vector2(seam.end.x + 20.0, center.y), 1)
	attic_wall._poll_combat_effects(scene.player)
	outgoing._advance_tri_pin(0.05)
	check(attic_wall.hits_taken == 1 and not attic_wall.is_broken,
		"An outward needle outside the real seam never cracks it, even inside the old proximity margin")
	outgoing.free()
	var inside_outgoing := _wall_probe_needle(scene.player, center + Vector2(18.0, 0.0), 1)
	inside_outgoing._advance_tri_pin(0.06)
	check(attic_wall.hits_taken == 1, "A needle starting inside the volume must not count when it moves outward")
	inside_outgoing.free()
	check(not attic_wall.accept_tri_pin_travel(Vector2(seam.end.x, center.y), Vector2(seam.end.x + 8.0, center.y), false, scene.player) and attic_wall.hits_taken == 1,
		"A needle starting on the outward edge and leaving does not register a zero-time hit")

	var ground_stop := StaticBody2D.new()
	var stop_shape := CollisionShape2D.new()
	var barrier := RectangleShape2D.new()
	barrier.size = Vector2(8.0, 54.0)
	stop_shape.shape = barrier
	ground_stop.add_child(stop_shape)
	scene.player.get_parent().add_child(ground_stop)
	ground_stop.global_position = Vector2(seam.end.x + 20.0, center.y - 25.0)
	await tick(2)
	var occluded := _wall_probe_needle(scene.player, Vector2(seam.end.x + 44.0, center.y - 25.0), -1)
	occluded._advance_tri_pin(0.10)
	check(occluded.is_queued_for_deletion() and occluded.global_position.x > seam.end.x and attic_wall.hits_taken == 1,
		"Actual solid terrain retires the inbound needle before it can reach the seam")
	ground_stop.free()
	await tick(2)

	var pierce_targets: Array[PierceProbe] = []
	for dx in [38.0, 64.0]:
		var dummy := PierceProbe.new()
		dummy.add_to_group("enemy")
		scene.player.get_parent().add_child(dummy)
		dummy.global_position = Vector2(seam.end.x + dx, center.y - 25.0)
		pierce_targets.append(dummy)
	var spent_needle := _wall_probe_needle(scene.player, Vector2(seam.end.x + 99.0, center.y - 25.0), -1)
	spent_needle._advance_tri_pin(0.16)
	check(pierce_targets[0].hp == 4 and pierce_targets[1].hp == 4 and spent_needle.is_queued_for_deletion(),
		"The needle still damages two enemies and is retired by its existing pierce limit")
	check(spent_needle.global_position.x > seam.end.x and attic_wall.hits_taken == 1,
		"A pierce-exhausted needle never checks the untravelled path through the seam")
	for dummy in pierce_targets:
		dummy.free()

	var needle := _wall_probe_needle(scene.player, center + Vector2(-18.0, -24.0), 1)
	needle._advance_tri_pin(0.012)
	check(attic_wall.hits_taken == 1, "A needle spawning inside does not crack the wall before reaching the seam")
	needle._advance_tri_pin(0.025)
	check(attic_wall.hits_taken == 2 and not attic_wall.is_broken and attic_wall.last_hit_source == "flying_needle",
		"Hit 2: travelling through the seam deepens fractures without shattering early")
	check(attic_wall.total_debris_spawned >= 20 and attic_wall.sfx_event_count == 2 and not bool(scene.story_flags.get("secret_wall_broken_" + attic_id, false)),
		"Hit 2: spawns deeper stage-2 debris & echo while withholding broken flag until hit 3")
	needle._advance_tri_pin(0.016)
	check(attic_wall.hits_taken == 2, "The same needle cannot score another impact as it exits the seam")
	if is_instance_valid(needle):
		needle.free()

	# Hit 3: Thread skill strike (`cast_selected_skill` / `cleave` thread art) shatters the wall!
	scene.player.attack_timer = 0.0
	scene.player.attack_cancel_lock = 0.0
	scene.player.skill_cooldown = 0.0
	scene.player.energy = scene.player.max_energy
	var cast_ok: bool = scene.player.cast_selected_skill()
	if not cast_ok:
		scene.player._start_attack(&"attack_2", false, Vector2.RIGHT)
		scene.player.active_skill = {"id": "cleave", "kind": "melee", "damage": 2}
	for _step in 10:
		scene.player._update_attack(0.03)
		attic_wall._physics_process(0.03)
		if attic_wall.is_broken:
			break
	check(attic_wall.hits_taken == 3 and attic_wall.is_broken and attic_wall.last_hit_source == "thread_skill",
		"Hit 3: thread skill strike shatters BreakableSecretWall at stage 3")
	check(attic_wall.total_debris_spawned >= 40 and attic_wall.sfx_event_count == 3,
		"Hit 3: triggers full collapse debris burst and heavy shatter SFX")
	check(bool(scene.story_flags.get("secret_wall_broken_" + attic_id, false)),
		"Hit 3: writes story_flags['secret_wall_broken_ch01_hidden_attic'] = true")
	for _fade in 24:
		attic_wall._process(0.04)
	check(is_zero_approx(attic_wall.curtain_alpha),
		"Hit 3: foreground disguise curtain smoothly fades to 0.0 to reveal secret passage")

	var disk_state := STATE.new()
	check(disk_state.read(SAVE) and bool(disk_state.data.get("story_flags", {}).get("secret_wall_broken_" + attic_id, false)),
		"Hit 3: broken secret wall flag is durably persisted to WorldState disk save")

	# 3. Verify 950px Cartographer Singing Beacon, Paper Trail, Trunk Hint & Draft Links in live World.
	var ch01_id := String(scene.config.get("id", ""))
	var stall: Area2D = LEVEL_HOST.find(scene, "npc_gear_cartographer") as Area2D
	var beacon := LEVEL_HOST.find(scene, "CartographerChantBeacon")
	var trail := LEVEL_HOST.find(scene, "CartographerPaperTrail")
	check(stall != null and beacon != null and trail != null, "CH01 cartographer NPC, singing beacon, and paper trail are live")
	check(trail.visible and trail.trail_count() >= 6 and trail.min_trail_distance() >= 60.0 and trail.max_trail_distance() <= 950.0,
		"unpurchased CH01 shows scattered salt-ink paper trail between 60px and 950px of cartographer")

	# Park far outside 950px and outside rain_overlook (`entry_bell` start).
	scene.player.global_position = scene._vec2(scene.config.player_start)
	scene._update_room_visit()
	var far_sense: Dictionary = RUNTIME.sense_cartographer_chant(scene)
	check(not bool(far_sense.active) and not beacon.is_singing_active and float(far_sense.distance) > 950.0,
		"beacon stays silent when player is far beyond 950px in entry_bell")

	# Move within 950px of cartographer (`700px` away).
	scene.player.global_position = stall.global_position + Vector2(-700.0, 0.0)
	scene._update_room_visit()
	var near_sense: Dictionary = RUNTIME.sense_cartographer_chant(scene)
	check(bool(near_sense.active) and beacon.is_singing_active and float(near_sense.distance) <= 950.0 and float(near_sense.strength) > 0.2,
		"entering 950px range activates CartographerChantBeacon singing state and proximity strength")
	check(String(near_sense.trunk_hint).contains("主干草稿") and int(near_sense.trail_count) == trail.trail_count(),
		"sense_cartographer_chant returns live trunk_hint and trail_count")
	beacon.step_beacon(0.5, false)
	check(int(beacon.chant_pulse_count) >= 1, "stepping active CartographerChantBeacon emits rhythmic singing pulses")

	# Reduced motion compatibility check on beacon and trail.
	MOTION.enabled = false
	var prev_el := float(beacon.elapsed)
	beacon.step_beacon(0.2, false)
	check(is_equal_approx(float(beacon.elapsed), prev_el), "reduced motion freezes beacon cosmetic ring expansion")
	MOTION.enabled = true

	# Open unpurchased map while within 950px: exact MapNotPurchased text preserved + MapChantHint shown!
	scene._toggle_map()
	var unowned_label := scene.map_draw_root.get_node_or_null("MapNotPurchased") as Label
	var chant_label := scene.map_draw_root.get_node_or_null("MapChantHint") as Label
	check(unowned_label != null and unowned_label.text == "还未获得此区域地图",
		"unpurchased map preserves exact MapNotPurchased text")
	check(chant_label != null and chant_label.visible and chant_label.text.contains("吟唱"),
		"unpurchased map within 950px displays non-intrusive cartographer chant wayfinding hint")
	scene._close_overlays()

	# Buy map from cartographer and verify immediate beacon silence, paper trail hide, trunk_hint in shop, and SurveyDraftLinks!
	scene.player.global_position = stall.global_position
	scene.currency_count = 60
	RUNTIME.open_shop(scene, stall)
	var dialog: ConfirmationDialog = LEVEL_HOST.find(scene, "MapPurchaseDialog") as ConfirmationDialog
	check(dialog != null and dialog.visible and dialog.dialog_text.contains("主干草稿"),
		"cartographer purchase dialog displays authored regional trunk_hint")
	dialog.confirmed.emit()
	check(JOURNAL.owned(scene.story_flags, ch01_id), "confirming cartographer dialog purchases CH01 map")
	check(not RUNTIME.sense_cartographer_chant(scene).active and not beacon.is_singing_active and not trail.visible,
		"buying the map immediately silences CartographerChantBeacon and hides CartographerPaperTrail")

	scene._toggle_map()
	var draft_links := scene.map_draw_root.get_node_or_null("SurveyDraftLinks") as Control
	check(draft_links != null and draft_links.get("links").size() > 0,
		"purchased regional parchment renders SurveyDraftLinks trunk connections")
	check(scene.map_draw_root.get_node_or_null("SurveyRoom_hidden_attic") == null,
		"purchased parchment with draft links still withholds unvisited/uncharted hidden rooms")
	scene._close_overlays()

	# 4. Reload from disk and verify broken wall persistence + owned map beacon suppression!
	RETIRE.retire_tree(scene)
	scene.free()
	current_scene = null
	await tick(3)

	scene = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = true
	scene.world_save_path = SAVE
	root.add_child(scene)
	current_scene = scene
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	await tick(4)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var reloaded_attic: Area2D = LEVEL_HOST.find(scene, "SecretWall_ch01_hidden_attic") as Area2D
	var reloaded_grotto: Area2D = LEVEL_HOST.find(scene, "SecretWall_ch01_fake_moss_grotto") as Area2D
	var reloaded_beacon := LEVEL_HOST.find(scene, "CartographerChantBeacon")
	var reloaded_trail := LEVEL_HOST.find(scene, "CartographerPaperTrail")
	check(reloaded_attic != null and reloaded_attic.is_broken and reloaded_attic.hits_taken == 3 and is_zero_approx(reloaded_attic.curtain_alpha),
		"reloaded save restores ch01_hidden_attic wall in permanently shattered & revealed state")
	check(reloaded_grotto != null and not reloaded_grotto.is_broken and reloaded_grotto.hits_taken == 0 and reloaded_grotto.curtain_alpha > 0.85,
		"reloaded save keeps untouched ch01_fake_moss_grotto wall intact")
	check(reloaded_beacon != null and not reloaded_beacon.is_singing_active and reloaded_trail != null and not reloaded_trail.visible,
		"reloaded save with owned CH01 map keeps singing beacon silent and paper trail hidden")

	RETIRE.retire_tree(scene)
	scene.queue_free()
	current_scene = null
	await tick(3)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self), "all audio streams and playback retire cleanly before exit")
