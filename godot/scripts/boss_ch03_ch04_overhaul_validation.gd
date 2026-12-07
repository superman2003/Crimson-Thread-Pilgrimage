extends SceneTree
## Wave B — R7-4 validation suite:
## 1) Ch3 Ash-Crowned Mantis Warlord (74 HP, Lace-style chain_cancel_ratio=0.26 sword combos,
##    airborne anti-air drop slash with 2-damage lethal tier, 1.15s flurry punish window,
##    Phase 2 guard-parry teleport cross-slash riposte, destructible flanking salt-crystal steles)
## 2) Ch4 Broken-String Bishop (78 HP, symmetric 110px one-way flower-stand trellises clear of
##    STAND=260 & OFFSETS & boss_gate, chain_cancel_ratio=0.28 cage->seeds & roots->2-damage staff,
##    Phase 2 pulsing 0.75s-warning Thorny Mother-Root with downslash pogo & zero leak cleanup)

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const BOSS_STYLE := preload("res://scripts/boss_combat_style.gd")
const BRAIN := preload("res://scripts/boss_behavior_brain.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const JUDGE_OVERHAUL := preload("res://scripts/boss_overhaul_saltwhite_contract_judge.gd")
const BISHOP_OVERHAUL := preload("res://scripts/boss_overhaul_broken_string_gardener.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const DIRECTOR := preload("res://scripts/audio_director.gd")

const CH03_PATH := "res://data/demo_ch03_saltwhite_archive.json"
const CH04_PATH := "res://data/demo_ch04_broken_string_greenhouse.json"
const CREATURES_PATH := "res://data/original_creature_combat.json"

var checks := 0
var failures := 0
var _lfs_sfx_ready := false


class ValidationBoss extends "res://scripts/enemy_actor.gd":
	var allow_generated_sfx := false
	func _should_play_sfx() -> bool:
		return allow_generated_sfx and super._should_play_sfx()


class ValidationPlayer extends "res://scripts/player_controller.gd":
	var allow_lfs_sfx := false
	func _should_play_sfx() -> bool:
		return allow_lfs_sfx and super._should_play_sfx()


class ArenaStage extends Node2D:
	var chapter_terrain: Node = null
	var boss_actor: Node = null


class FlatTerrain extends Node:
	var surface_y := 340.0
	func floor_height(_x: float, _ref_y: float, _tol: float = 180.0) -> float:
		return surface_y


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R7_4_BOSS_CH03_CH04: " + label)


func _frames(count: int) -> void:
	for _i in range(count):
		await physics_frame


func _release_inputs() -> void:
	for act in ["move_left", "move_right", "aim_up", "aim_down", "jump", "dash", "attack", "bell_guard", "heal"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)


func _command(actor: Node, move_id: String) -> Dictionary:
	for cmd: Dictionary in actor.ai_commands:
		if String(cmd.get("id", "")) == move_id:
			return cmd
	return {}


func _run() -> void:
	_lfs_sfx_ready = FileAccess.get_file_as_bytes("res://assets/audio/sfx/generated/boss_windup_light.ogg").size() > 256
	_verify_authored_data_contracts()
	await _verify_ch03_mantis_judge_overhaul()
	await _verify_ch04_bishop_overhaul_and_trellises()
	_release_inputs()
	ART.frame_cache.clear()
	ART.textures.clear()
	DIRECTOR._stream_cache.clear()
	DIRECTOR._npc_voice_cache.clear()
	await process_frame
	await process_frame
	_check(await RETIRE.drain(self, 3000), "all audio voices retired cleanly before exit")
	if failures > 0:
		print("BOSS_CH03_CH04_OVERHAUL_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("BOSS_CH03_CH04_OVERHAUL_PASS checks=%d failures=0" % checks)
	quit(0)


func _verify_authored_data_contracts() -> void:
	var ch03: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CH03_PATH))
	var ch04: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CH04_PATH))
	_check(int(ch03.get("boss", {}).get("hp", 0)) == 74, "Ch03 Ash-Crowned Mantis Warlord spawn HP is 74")
	_check(int(ch04.get("boss", {}).get("hp", 0)) == 78, "Ch04 Broken-String Bishop spawn HP is 78")

	# Verify Ch04 symmetric elevated flower-stand trellises (~110px above dome_floor y=832)
	var dome_floor := Rect2()
	var west_trellis := Rect2()
	var east_trellis := Rect2()
	var west_role := ""
	var east_role := ""
	for p: Dictionary in ch04.get("platforms", []):
		var pid := String(p.get("id", ""))
		var r: Array = p.get("rect", [])
		if r.size() < 4:
			continue
		var rect := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		if pid == "dome_floor":
			dome_floor = rect
		elif pid == "dome_trellis_west":
			west_trellis = rect
			west_role = String(p.get("collision_role", ""))
		elif pid == "dome_trellis_east":
			east_trellis = rect
			east_role = String(p.get("collision_role", ""))
	_check(west_trellis.has_area() and east_trellis.has_area(), "Ch04 boss room defines dome_trellis_west and dome_trellis_east")
	_check(west_role == "one_way" and east_role == "one_way", "Ch04 flower-stand trellises use one_way collision")
	_check(is_equal_approx(dome_floor.position.y - west_trellis.position.y, 110.0) and is_equal_approx(dome_floor.position.y - east_trellis.position.y, 110.0),
		"Ch04 flower-stand trellises sit 110px above dome_floor")
	var arena_center := (float(ch04.boss.arena_min_x) + float(ch04.boss.arena_max_x)) * 0.5
	_check(is_equal_approx((west_trellis.get_center().x + east_trellis.get_center().x) * 0.5, arena_center),
		"Ch04 flower-stand trellises are symmetric around the arena center")
	var home_x := float(ch04.boss.position[0])
	var stand_x := home_x - 260.0
	for sample_x: float in [stand_x, 5710.0, home_x + 240.0, home_x - 110.0, home_x - 240.0, home_x - 400.0, home_x - 580.0]:
		var sample_body := Rect2(sample_x - 17.0, dome_floor.position.y - 84.0, 34.0, 84.0)
		var clear_x := (sample_body.end.x <= west_trellis.position.x or sample_body.position.x >= west_trellis.end.x) \
			and (sample_body.end.x <= east_trellis.position.x or sample_body.position.x >= east_trellis.end.x)
		_check(clear_x, "Ch04 flower-stand trellises stay clear of sampled vertical column x=%.0f" % sample_x)

	# Verify combat styles and behavior tree combo cancellations & anti-air branches
	var judge_style: Dictionary = BOSS_STYLE.catalog.bosses.get("saltwhite_contract_judge", {})
	var bishop_style: Dictionary = BOSS_STYLE.catalog.bosses.get("broken_string_gardener", {})
	var overhead: Dictionary = judge_style.get("moves", {}).get("boss_mantis_overhead", {})
	var flurry: Dictionary = judge_style.get("moves", {}).get("boss_mantis_flurry", {})
	var staff: Dictionary = bishop_style.get("moves", {}).get("boss_bishop_staff", {})
	_check(int(overhead.get("damage", 1)) == 2 and String(overhead.get("telegraph_tier", "")) == "lethal",
		"boss_mantis_overhead deals 2 damage with lethal telegraph tier")
	_check(float(flurry.get("recover", 0.0)) >= 1.15,
		"boss_mantis_flurry leaves a >= 1.15s sheath punish window (> 1.10s contract)")
	_check(int(staff.get("damage", 1)) == 2 and String(staff.get("telegraph_tier", "")) == "lethal",
		"boss_bishop_staff deals 2 damage with lethal telegraph tier")

	var judge_tree: Dictionary = BRAIN.catalog.bosses.get("saltwhite_contract_judge", {})
	var bishop_tree: Dictionary = BRAIN.catalog.bosses.get("broken_string_gardener", {})
	var judge_has_air := false
	var judge_has_cancel := false
	for b: Dictionary in judge_tree.get("branches", []):
		if String(b.get("when", "")) == "airborne":
			judge_has_air = true
		for st: Dictionary in b.get("steps", []):
			if is_equal_approx(float(st.get("chain_cancel_ratio", 0.0)), 0.26):
				judge_has_cancel = true
	_check(judge_has_air and judge_has_cancel, "saltwhite_contract_judge behavior tree includes airborne anti-air branch and 0.26 chain_cancel_ratio combos")

	var bishop_has_air := false
	var bishop_has_cage_seeds := false
	var bishop_has_roots_staff := false
	for b: Dictionary in bishop_tree.get("branches", []):
		if String(b.get("when", "")) == "airborne":
			bishop_has_air = true
		var steps: Array = b.get("steps", [])
		if steps.size() >= 2:
			var m0: Array = steps[0].get("moves", [])
			var m1: Array = steps[1].get("moves", [])
			var c0 := float(steps[0].get("chain_cancel_ratio", 0.0))
			if "boss_bishop_cage" in m0 and "boss_bishop_seeds" in m1 and is_equal_approx(c0, 0.28):
				bishop_has_cage_seeds = true
			if "boss_bishop_roots" in m0 and "boss_bishop_staff" in m1 and is_equal_approx(c0, 0.28):
				bishop_has_roots_staff = true
	_check(bishop_has_air and bishop_has_cage_seeds and bishop_has_roots_staff,
		"broken_string_gardener behavior tree includes airborne branch and 0.28 chain_cancel_ratio cage->seeds & roots->staff combos")


func _verify_ch03_mantis_judge_overhaul() -> void:
	var monitor := JUDGE_OVERHAUL.install_scene_monitor(self)
	_check(monitor != null and JUDGE_OVERHAUL.install_scene_monitor(self) == monitor,
		"Saltwhite Judge scene monitor installs idempotently")

	var stage := ArenaStage.new()
	var terrain := FlatTerrain.new()
	terrain.surface_y = 2704.0
	stage.chapter_terrain = terrain
	stage.add_child(terrain)
	root.add_child(stage)

	var floor_body := PLATFORM_BODY.create("mantis_floor", Rect2(5620.0, 2704.0, 640.0, 52.0), "floor", "archive_boss")
	var west_wall := PLATFORM_BODY.create("mantis_west_wall", Rect2(5608.0, 2440.0, 42.0, 280.0), "wall", "archive_boss")
	stage.add_child(floor_body)
	stage.add_child(west_wall)

	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	if not _lfs_sfx_ready:
		player.set_script(ValidationPlayer)
	player.debug_invulnerable = false
	stage.add_child(player)
	player.feel = null
	Engine.time_scale = 1.0
	player.global_position = Vector2(5790.0, 2690.0)
	player.max_hp = 20
	player.hp = 20
	await _frames(10)
	_check(player.is_on_floor(), "Player lands on Ch03 arena floor fixture")

	var creatures: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CREATURES_PATH))
	var ch03: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CH03_PATH))
	var judge := ValidationBoss.new()
	judge.allow_generated_sfx = _lfs_sfx_ready
	judge.configure(ch03.boss, "", true, creatures["saltwhite_contract_judge"])
	judge.position = Vector2(6050.0, 2664.0)
	stage.boss_actor = judge
	stage.add_child(judge)
	await _frames(3)

	var ctrl := JUDGE_OVERHAUL.ensure_attached(judge)
	_check(ctrl != null and JUDGE_OVERHAUL.ensure_attached(judge) == ctrl,
		"Judge BossOverhaulController attaches idempotently without duplicate children")
	_check(judge.hp == 74 and judge.max_hp == 74, "Live Judge actor configures with 74 HP")
	_check(ctrl.get_intact_stele_count() == 2, "Judge arena spawns 2 flanking destructible salt-crystal steles")

	var steles := get_nodes_in_group("salt_crystal_stele")
	for stele: Node in steles:
		if stele is Node2D:
			_check(absf((stele as Node2D).global_position.x - 5790.0) >= 88.0,
				"Flanking salt stele stays well clear of STAND=260 (x=5790)")

	# Shatter west stele with real Player melee strikes and verify salt shard burst + boss stagger chip
	judge.set_physics_process(false)
	judge.global_position = Vector2(5825.0, 2664.0)
	for _swing in range(2):
		player.global_position = Vector2(5724.0, 2700.0)
		player.velocity = Vector2.ZERO
		player.facing = -1
		await _frames(2)
		player.attack_timer = 0.0
		player._start_attack(&"attack_1")
		for _f in range(12):
			await _frames(1)
		await _frames(8)
	_check(ctrl.shattered_stele_count >= 1 and ctrl.get_intact_stele_count() == 1,
		"Player melee shatters flanking salt-crystal stele")
	_check(judge.boss_stagger_meter > 0.0, "Shattering salt stele near Judge chips Boss stagger meter")
	var found_shard_burst := false
	for sec in get_nodes_in_group(VISUAL_POLICY.SECONDARY_GROUP):
		if is_instance_valid(sec) and String(sec.name).begins_with("SaltSteleShardBurst"):
			found_shard_burst = true
	_check(found_shard_burst, "Shattered stele spawns SaltSteleShardBurst inside SECONDARY_GROUP budget")

	# Verify boss_mantis_overhead deals 2 masks of damage
	var overhead := _command(judge, "boss_mantis_overhead")
	judge.global_position = Vector2(5950.0, 2664.0)
	judge.direction = -1
	player.global_position = Vector2(5880.0, 2700.0)
	player.hurt_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	player.hp = 20
	judge.contact_timer = 999.0
	judge._begin_attack(overhead)
	judge._update_windup(float(overhead.windup) + 0.01)
	for _tick in range(16):
		judge.contact_timer = 999.0
		judge._update_active(1.0 / 60.0)
	_check(player.hp == 18, "boss_mantis_overhead lethal plunge deals 2 HP damage (20 -> 18)")
	judge.reset_for_respawn()
	ctrl.on_reset()

	# Verify airborne anti-air branch selection against hovering/jumping player
	judge.global_position = Vector2(5950.0, 2664.0)
	player.global_position = Vector2(5820.0, 2580.0)
	player.velocity = Vector2(0.0, -180.0)
	judge.last_player_command = "jump"
	judge.boss_brain.observe(0.02, player)
	judge.boss_brain.observe(0.22, player)
	_check(judge.boss_brain.intent_allowed("aerial_crown_drop"),
		"Airborne player in range activates Judge aerial_crown_drop anti-air branch")

	# Verify Phase 2 guard-parry riposte cross-slash & stele shatter
	judge.reset_for_respawn()
	judge.global_position = Vector2(6050.0, 2664.0)
	judge.set_physics_process(true)
	judge.hp = 30
	await _frames(4)
	judge.phase_pause = 0.0
	await _frames(2)
	_check(judge.battle_phase == 2 and ctrl.get_intact_stele_count() == 2,
		"Phase 2 transition refreshes flanking salt steles")
	judge.ai_commands = []
	judge.global_position = Vector2(6060.0, 2664.0)
	judge.direction = 1
	player.global_position = Vector2(6168.0, 2700.0)
	player.hurt_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	player.hp = 20
	var guard_cmd: Dictionary = creatures["saltwhite_contract_judge"].attacks[0].duplicate(true)
	guard_cmd.merge(BOSS_STYLE.catalog.bosses.saltwhite_contract_judge.moves.boss_mantis_guard, true)
	judge._begin_attack(guard_cmd)
	judge.take_hit(1, -1)
	_check(judge.get_node_or_null("GuardDeflectSpark") != null and judge.state_timer <= 0.085,
		"Frontal strike into boss_mantis_guard triggers GuardDeflectSpark and riposte windup")
	var slash_spawned := false
	for _step in range(12):
		judge.contact_timer = 999.0
		await _frames(1)
		for node in get_nodes_in_group("hostile_attack"):
			if is_instance_valid(node) and String(node.name).begins_with("MantisCrossSlash"):
				slash_spawned = true
	_check(slash_spawned and ctrl.riposte_cross_slash_count >= 1,
		"Phase 2 guard parry spawns MantisCrossSlash riposte")
	for _step in range(24):
		judge.contact_timer = 999.0
		await _frames(1)
	_check(ctrl.shattered_stele_count >= 2, "MantisCrossSlash shatters overlapping east salt-crystal stele")

	# Reset & cleanup verification
	judge.reset_for_respawn()
	ctrl.on_reset()
	await _frames(2)
	_check(ctrl.get_intact_stele_count() == 0 and get_nodes_in_group("salt_crystal_stele").is_empty(),
		"Judge on_reset cleans up all steles and riposte slashes")

	RETIRE.retire_tree(stage)
	stage.queue_free()
	if is_instance_valid(monitor):
		monitor.queue_free()
	await _frames(4)


func _verify_ch04_bishop_overhaul_and_trellises() -> void:
	var monitor := BISHOP_OVERHAUL.install_scene_monitor(self)
	_check(monitor != null and BISHOP_OVERHAUL.install_scene_monitor(self) == monitor,
		"Broken-String Bishop scene monitor installs idempotently")

	var stage := ArenaStage.new()
	var terrain := FlatTerrain.new()
	terrain.surface_y = 832.0
	stage.chapter_terrain = terrain
	stage.add_child(terrain)
	root.add_child(stage)

	var floor_body := PLATFORM_BODY.create("dome_floor", Rect2(5640.0, 832.0, 640.0, 52.0), "floor", "root_boss")
	var west_body := PLATFORM_BODY.create("dome_trellis_west", Rect2(5728.0, 722.0, 62.0, 18.0), "one_way", "glassvine_bridge")
	var east_body := PLATFORM_BODY.create("dome_trellis_east", Rect2(6130.0, 722.0, 62.0, 18.0), "one_way", "glassvine_bridge")
	stage.add_child(floor_body)
	stage.add_child(west_body)
	stage.add_child(east_body)

	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	if not _lfs_sfx_ready:
		player.set_script(ValidationPlayer)
	player.debug_invulnerable = false
	player.thorn_downstrike_unlocked = true
	stage.add_child(player)
	player.feel = null
	Engine.time_scale = 1.0

	# 1. Verify STAND=260 (x=5810) settles cleanly on dome_floor (y=832), never snagged on west trellis
	player.global_position = Vector2(5810.0, 762.0)
	player.velocity = Vector2.ZERO
	await _frames(20)
	_check(player.is_on_floor() and absf(player.global_position.y - 832.0) < 6.0,
		"Player dropped at STAND=260 (x=5810) lands directly on dome_floor (y=832)")

	# 2. Verify single jump from dome_floor reaches the 110px-elevated west flower-stand trellis (y=722)
	player.global_position = Vector2(5759.0, 830.0)
	player.velocity = Vector2.ZERO
	await _frames(8)
	Input.action_press("jump")
	for _f in range(18):
		await _frames(1)
	Input.action_release("jump")
	for _f in range(32):
		await _frames(1)
		if player.is_on_floor() and player.global_position.y < 750.0:
			break
	_check(player.is_on_floor() and absf(player.global_position.y - 722.0) < 6.0,
		"Player single-jumps from dome_floor onto 110px elevated flower-stand trellis (y=722)")

	# 3. Spawn Bishop (78 HP) and verify 2-damage staff slam + Phase 2 ThornyMotherRoot
	var creatures: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CREATURES_PATH))
	var ch04: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CH04_PATH))
	var bishop := ValidationBoss.new()
	bishop.allow_generated_sfx = _lfs_sfx_ready
	bishop.configure(ch04.boss, "", true, creatures["broken_string_gardener"])
	bishop.position = Vector2(6070.0, 792.0)
	stage.boss_actor = bishop
	stage.add_child(bishop)
	await _frames(3)

	var ctrl := BISHOP_OVERHAUL.ensure_attached(bishop)
	_check(ctrl != null and BISHOP_OVERHAUL.ensure_attached(bishop) == ctrl,
		"Bishop BossOverhaulController attaches idempotently")
	_check(bishop.hp == 78 and bishop.max_hp == 78, "Live Bishop actor configures with 78 HP")

	bishop.set_physics_process(false)
	var staff := _command(bishop, "boss_bishop_staff")
	bishop.global_position = Vector2(6020.0, 792.0)
	bishop.direction = -1
	player.global_position = Vector2(5930.0, 828.0)
	player.velocity = Vector2.ZERO
	await _frames(6)
	player.max_hp = 20
	player.hp = 20
	player.hurt_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	bishop.contact_timer = 999.0
	bishop._begin_attack(staff)
	bishop._update_windup(float(staff.windup) + 0.01)
	for _tick in range(18):
		bishop.contact_timer = 999.0
		bishop._update_active(1.0 / 60.0)
	_check(player.hp == 18, "boss_bishop_staff heavy slam deals 2 HP damage (20 -> 18)")
	bishop.reset_for_respawn()
	ctrl.on_reset()

	# 4. Trigger Phase 2 and verify ThornyMotherRoot 0.75s warning, STAND=260 safety, pogo bounce, and cleanup
	bishop.global_position = Vector2(6070.0, 792.0)
	bishop.set_physics_process(true)
	bishop.hp = 34
	await _frames(3)
	bishop.phase_pause = 0.0
	await _frames(3)
	_check(bishop.battle_phase == 2 and ctrl.mother_root_pulse_count >= 1 and ctrl.get_active_mother_root_count() >= 1,
		"Bishop Phase 2 spawns pulsing ThornyMotherRoot partition")

	var roots := get_nodes_in_group("thorny_mother_root")
	_check(not roots.is_empty(), "ThornyMotherRoot registers in thorny_mother_root group")
	if not roots.is_empty():
		var mroot: Node2D = roots[0]
		bishop.set_physics_process(false)
		_check(is_equal_approx(float(mroot.get("arm_delay")), 0.75), "ThornyMotherRoot uses 0.75s warning delay")
		_check(absf(mroot.global_position.x - 5810.0) >= 115.0, "ThornyMotherRoot partition leaves STAND=260 (x=5810) clear")

		# Warning phase must deal 0 damage even when standing directly on the fissure
		player.global_position = Vector2(mroot.global_position.x, 828.0)
		player.velocity = Vector2.ZERO
		player.hp = 20
		player.hurt_timer = 0.0
		player.enemy_contact_guard_timer = 0.0
		await _frames(6)
		_check(player.hp == 20 and not mroot.is_armed(), "ThornyMotherRoot deals 0 damage during its 0.75s warning")

		# Advance past 0.75s warning and test downslash pogo bounce off the armed thorny crown
		player.global_position = Vector2(5810.0, 828.0)
		while is_instance_valid(mroot) and not mroot.is_armed():
			await _frames(1)
		_check(is_instance_valid(mroot) and mroot.is_armed() and mroot.get_pogo_surface_rect().has_area(),
			"Armed ThornyMotherRoot exposes pogo surface")

		bishop.global_position = Vector2(6180.0, 792.0)
		player.global_position = Vector2(mroot.global_position.x, mroot.global_position.y - 114.0)
		player.velocity = Vector2(0.0, 60.0)
		player.hp = 20
		player.hurt_timer = 0.0
		await _frames(1)
		Input.action_press("aim_down")
		player._start_attack(&"attack_1", true, Vector2.DOWN)
		for _f in range(10):
			await _frames(1)
			if int(mroot.get("pogo_bounce_count")) >= 1:
				break
		Input.action_release("aim_down")
		_check(int(mroot.get("pogo_bounce_count")) >= 1 and player.velocity.y < -250.0 and player.hp == 20,
			"Player downslash pogos cleanly over armed ThornyMotherRoot without taking damage")

		# Walking directly into the armed ThornyMotherRoot without pogo/guard deals 1 wound
		player.global_position = Vector2(mroot.global_position.x, 828.0)
		player.velocity = Vector2.ZERO
		player.attack_timer = 0.0
		player.attack_pogo_paid = false
		player.hurt_timer = 0.0
		player.enemy_contact_guard_timer = 0.0
		mroot._pogo_grace = 0.0
		await _frames(4)
		_check(player.hp == 19, "Walking into armed ThornyMotherRoot deals 1 contact damage")

	bishop.reset_for_respawn()
	ctrl.on_reset()
	await _frames(2)
	_check(ctrl.get_active_mother_root_count() == 0 and get_nodes_in_group("thorny_mother_root").is_empty(),
		"Bishop on_reset cleans up all ThornyMotherRoot instances with zero leaks")

	RETIRE.retire_tree(stage)
	stage.queue_free()
	if is_instance_valid(monitor):
		monitor.queue_free()
	await _frames(4)
