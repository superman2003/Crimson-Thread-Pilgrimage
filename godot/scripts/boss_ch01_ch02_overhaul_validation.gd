extends SceneTree
## Wave B R7-3 validation suite:
## Ch1 Moss Bell Matriarch (48 HP, 3 canopy pogo_bells, 2-HP lethal stamp, 0.65s canopy spore light pillars, 0.28 chain combos)
## Ch2 Crimson Thread Scissor Apostle (62 HP, airborne diagonal crosscut & anti-air branch, 2-HP lethal turn, Phase 2 0.75s taut cross-silk web)

const MAIN_SCENE := preload("res://scenes/Main.tscn")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const DIRECTOR := preload("res://scripts/audio_director.gd")
const POGO_BELL := preload("res://scripts/pogo_bell.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const CH01_OVERHAUL := preload("res://scripts/boss_overhaul_rust_crown_guardian.gd")
const CH02_OVERHAUL := preload("res://scripts/boss_overhaul_sunken_hammer_smith.gd")
const BOSS_STYLE := preload("res://scripts/boss_combat_style.gd")
const ENEMY_ACTOR := preload("res://scripts/enemy_actor.gd")

const CH01_PATH := "res://data/demo_ch01_moss_bell_court.json"
const CH01_TRIAL_PATH := "res://data/demo_ch01_boss_trial.json"
const CH02_PATH := "res://data/demo_ch02_rain_foundry_canal.json"
const STYLES_PATH := "res://data/boss_combat_styles.json"
const TREES_PATH := "res://data/boss_behavior_trees.json"

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("BOSS_CH01_CH02_OVERHAUL_FAIL: " + label)


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _end_hitstop() -> void:
	var feel := root.get_node_or_null("FeelKit")
	if feel != null and feel.has_method("cancel_hitstop"):
		feel.cancel_hitstop()


func _release_inputs() -> void:
	for action in ["move_left", "move_right", "jump", "dash", "bell_guard", "aim_down", "aim_up", "attack"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


func _command_by_id(boss: Node, move_id: String) -> Dictionary:
	for cmd: Dictionary in boss.get("ai_commands"):
		if String(cmd.get("id", "")) == move_id:
			return cmd
	for cmd: Dictionary in boss.get("ai_profile").get("attacks", []):
		if String(cmd.get("id", "")) == move_id:
			return cmd
	return {}


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_validate_authored_data()
	await _validate_ch01_trial_and_court()
	await _validate_ch02_foundry()
	_release_inputs()
	_end_hitstop()
	await _frames(6)
	DIRECTOR._stream_cache.clear()
	DIRECTOR._npc_voice_cache.clear()
	ART.frame_cache.clear()
	ART.textures.clear()
	await process_frame
	await process_frame
	_check(await RETIRE.drain(self, 3000), "all native audio retired cleanly before exit")
	if failures == 0:
		print("BOSS_CH01_CH02_OVERHAUL_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
		quit(0)
	else:
		print("BOSS_CH01_CH02_OVERHAUL_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)


func _validate_authored_data() -> void:
	var ch01 := _load_json(CH01_PATH)
	var ch01_trial := _load_json(CH01_TRIAL_PATH)
	var ch02 := _load_json(CH02_PATH)
	var styles := _load_json(STYLES_PATH)
	var trees := _load_json(TREES_PATH)

	_check(int(ch01.get("boss", {}).get("hp", 0)) == 48, "Ch1 Moss Bell Court boss HP upgraded to 48")
	_check(int(ch01_trial.get("boss", {}).get("hp", 0)) == 48, "Ch1 Boss Trial boss HP upgraded to 48")
	_check((ch01_trial.get("platforms", []) as Array).size() <= 4, "Ch1 Boss Trial preserves platform_total <= 4")
	_check((ch01_trial.get("pogo_bells", []) as Array).size() == 3, "Ch1 Boss Trial authors 3 canopy pogo_bells")
	var ch01_boss_bells := 0
	for item: Dictionary in ch01.get("pogo_bells", []):
		var pos: Array = item.get("position", [])
		if pos.size() >= 2 and float(pos[0]) >= 5730.0 and float(pos[0]) <= 6370.0:
			ch01_boss_bells += 1
	_check(ch01_boss_bells == 3, "Ch1 Moss Bell Court authors 3 canopy pogo_bells inside Boss hall")
	_check(int(ch02.get("boss", {}).get("hp", 0)) == 62, "Ch2 Rain Foundry Canal boss HP upgraded to 62")

	var moss_style: Dictionary = styles.get("bosses", {}).get("rust_crown_guardian", {})
	var shears_style: Dictionary = styles.get("bosses", {}).get("sunken_hammer_smith", {})
	var stamp_style: Dictionary = moss_style.get("moves", {}).get("boss_moss_stamp", {})
	var turn_style: Dictionary = shears_style.get("moves", {}).get("boss_shears_turn", {})
	_check(int(stamp_style.get("damage", 0)) == 2 and String(stamp_style.get("telegraph_tier", "")) == "lethal",
		"boss_moss_stamp configured as 2-damage lethal heavy slam")
	_check(is_equal_approx(float(stamp_style.get("recover", 0.0)), 0.95),
		"boss_moss_stamp retains exact 0.95s recover punish contract")
	_check(int(turn_style.get("damage", 0)) == 2 and String(turn_style.get("telegraph_tier", "")) == "lethal",
		"boss_shears_turn configured as 2-damage lethal reversal vault")
	_check(is_equal_approx(float(turn_style.get("active", 0.0)), 0.8) and is_equal_approx(float(turn_style.get("recover", 0.0)), 0.82),
		"boss_shears_turn retains exact 0.80s active and 0.82s recover contracts")

	var moss_branches: Array = trees.get("bosses", {}).get("rust_crown_guardian", {}).get("branches", [])
	var shears_branches: Array = trees.get("bosses", {}).get("sunken_hammer_smith", {}).get("branches", [])
	_check(not moss_branches.is_empty() and String(moss_branches[0].get("id", "")) == "root_crown_opening"
		and moss_branches[0].get("opening", []) == ["boss_moss_roots"],
		"Ch1 preserves root_crown_opening -> boss_moss_roots Phase 2 opener at index 0")
	_check(not shears_branches.is_empty() and String(shears_branches[0].get("id", "")) == "shears_turn_opening"
		and shears_branches[0].get("opening", []) == ["boss_shears_turn"],
		"Ch2 preserves shears_turn_opening -> boss_shears_turn Phase 2 opener at index 0")

	var moss_combo_found := false
	var moss_root_combo_found := false
	for br: Dictionary in moss_branches:
		var bid := String(br.get("id", ""))
		var steps: Array = br.get("steps", [])
		if bid == "scythe_stamp_combo" and steps.size() >= 3:
			moss_combo_found = is_equal_approx(float(steps[0].get("chain_cancel_ratio", 0.0)), 0.28) \
				and (steps[0].get("moves", []) as Array).has("boss_moss_scythe") \
				and (steps[1].get("moves", []) as Array).has("boss_moss_stamp") \
				and float(steps[2].get("duration", 0.0)) >= 0.85
		if bid == "root_then_sweep" and steps.size() >= 4:
			moss_root_combo_found = is_equal_approx(float(steps[0].get("chain_cancel_ratio", 0.0)), 0.28) \
				and (steps[0].get("moves", []) as Array).has("boss_moss_roots") \
				and (steps[2].get("moves", []) as Array).has("boss_moss_scythe") \
				and float(steps[3].get("duration", 0.0)) >= 0.85
	_check(moss_combo_found, "Ch1 authors scythe -> stamp 0.28 chain combo with >=0.85s settle")
	_check(moss_root_combo_found, "Ch1 authors roots -> approach -> scythe 0.28 chain combo with >=0.85s settle")

	var shears_airborne_found := false
	var shears_hunter_combo_found := false
	for br: Dictionary in shears_branches:
		var bid := String(br.get("id", ""))
		var steps: Array = br.get("steps", [])
		if String(br.get("when", "")) == "airborne":
			var open_moves: Array = br.get("opening", [])
			shears_airborne_found = open_moves.has("boss_shears_thread") and open_moves.has("boss_shears_turn")
		if bid == "hunter_pincer_reversal" and steps.size() >= 3:
			shears_hunter_combo_found = is_equal_approx(float(steps[0].get("chain_cancel_ratio", 0.0)), 0.28) \
				and (steps[0].get("moves", []) as Array).has("boss_shears_close") \
				and (steps[1].get("moves", []) as Array).has("boss_shears_turn") \
				and float(steps[2].get("duration", 0.0)) >= 0.85
	_check(shears_airborne_found, "Ch2 authors airborne anti-air branch with thread & turn")
	_check(shears_hunter_combo_found, "Ch2 authors close -> turn 0.28 hunter combo with >=0.85s settle")

	# Verify crown_alternating_wheels remains intact when canopy_pulses was split out.
	var crown := ENEMY_ACTOR.new()
	crown.configure({"id": "crown_wheels_probe", "kind": "silent_crown_core", "hp": 125}, "", true)
	var holder := Node2D.new()
	root.add_child(holder)
	holder.add_child(crown)
	crown.set_physics_process(false)
	var wheels_cmd := _command_by_id(crown, "boss_key_rings")
	crown._spawn_command_effects(wheels_cmd, false)
	var wheel_waves := crown.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "wave")
	_check(wheel_waves.size() == int(wheels_cmd.get("shot_count", 4)), "crown_alternating_wheels remains intact after splitting canopy_pulses")
	crown._cancel_attack_effects()
	RETIRE.retire_tree(holder)
	holder.queue_free()


func _validate_ch01_trial_and_court() -> void:
	var scene: Node = MAIN_SCENE.instantiate()
	scene.set("config_path", CH01_PATH)
	root.add_child(scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	await _frames(3)
	for enemy in get_nodes_in_group("enemy"):
		if not bool(enemy.get("is_boss")):
			enemy._cancel_attack_effects()
			enemy.queue_free()
	for node in scene.find_children("*", "Control", true, false):
		if node.get_script() != null and node.get_script().resource_path.ends_with("pilgrimage_interface.gd"):
			node.set_process(false)
	scene.boss_unlocked = true
	scene._spawn_boss()
	scene._set_boss_arena_locked(true)
	await _frames(4)

	var boss: Area2D = scene.boss_actor
	var player: CharacterBody2D = scene.player
	_check(is_instance_valid(boss) and boss.max_hp == 48 and boss.hp == 48, "Ch1 live Boss spawns with 48/48 HP")
	var ctrl_a := CH01_OVERHAUL.ensure_attached(boss)
	var ctrl_b := CH01_OVERHAUL.ensure_attached(boss)
	_check(ctrl_a != null and ctrl_a == ctrl_b and boss.get_node_or_null("BossOverhaulController") == ctrl_a,
		"Ch1 BossOverhaulController attaches idempotently")

	var bells: Array[Node2D] = ctrl_a.get_arena_bells()
	_check(bells.size() == 3, "Ch1 Boss hall links 3 canopy pogo_bells")
	for bell: Node2D in bells:
		_check(bell.is_in_group(POGO_BELL.GROUP) and not bell.is_in_group("hazard"),
			"Ch1 canopy bell " + String(bell.name) + " is a harmless pogo_bell")

	var home: Vector2 = boss.global_position
	var floor_y := 3980.0
	player.debug_invulnerable = false
	boss.ai_commands = []

	# 1. Verify boss_moss_stamp deals 2 HP heavy damage and activates heavy/lethal flag.
	var stamp_cmd := _command_by_id(boss, "boss_moss_stamp")
	player.restore_at_save_point()
	player.max_hp = 10
	player.hp = 10
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	player.global_position = Vector2(home.x - 110.0, floor_y - 30.0)
	player.velocity = Vector2.ZERO
	for _f in 12:
		boss.contact_timer = 999.0
		boss.global_position = home
		await physics_frame
	var hp_before_stamp: int = player.hp
	boss.battle_phase = 1
	boss._begin_attack(stamp_cmd)
	_check(boss._active_attack_is_heavy(), "boss_moss_stamp activates heavy/lethal windup tier")
	var wave_damage := 0
	for _f in 160:
		_end_hitstop()
		boss.contact_timer = 999.0
		await physics_frame
		if player.hp < hp_before_stamp:
			wave_damage = hp_before_stamp - player.hp
			break
	_check(wave_damage == 2, "boss_moss_stamp wave removes 2 HP (actual=%d)" % wave_damage)
	boss._cancel_attack_effects()
	ctrl_a.on_reset()

	# 2. Verify Phase 2 stamp emits 4 double-layer waves, resonates 3 canopy bells, and drops 0.65s spore light pillars.
	boss.active_attack = {}
	boss.state = "patrol"
	boss.battle_phase = 2
	boss.global_position = home
	player.restore_at_save_point()
	player.max_hp = 10
	player.hp = 10
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	# Place player at STAND=260 (x=5790) first to confirm safe floor gap during spore shafts!
	player.global_position = Vector2(home.x - 260.0, floor_y - 30.0)
	player.velocity = Vector2.ZERO
	for _f in 8:
		boss.contact_timer = 999.0
		await physics_frame
	CH01_OVERHAUL.spawn_canopy_pulses(boss, stamp_cmd)
	var p2_waves: Array = boss.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "wave")
	_check(p2_waves.size() == 4, "Phase 2 boss_moss_stamp emits 4 double-layer ground waves (actual=%d)" % p2_waves.size())
	# Cancel ground waves so we isolate the canopy spore shafts behavior cleanly.
	boss._cancel_attack_effects()
	var rang_all := bells.size() == 3
	for bell: Node2D in bells:
		rang_all = rang_all and float(bell.get("ring_timer")) > 0.0
	_check(rang_all, "boss_moss_stamp impact resonates all 3 bronze canopy bells")
	_check(ctrl_a.active_hazards.size() == 1, "boss_moss_stamp spawns CanopySporeShafts hazard")
	if ctrl_a.active_hazards.size() == 1:
		var shafts: Node2D = ctrl_a.active_hazards[0]
		shafts.set_physics_process(false)
		_check(is_equal_approx(float(shafts.arm_delay), 0.65) and shafts.z_index == VISUAL_POLICY.WARNING_Z,
			"CanopySporeShafts starts in WARNING_Z with 0.65s warning delay")
		# Under center bell during warning (<0.65s): zero damage.
		player.global_position = Vector2(bells[1].global_position.x, floor_y - 2.0)
		player.hurt_timer = 0.0
		var pre_warn_hp: int = player.hp
		shafts._physics_process(0.60)
		_check(player.hp == pre_warn_hp and not shafts.hit_player, "CanopySporeShafts deals zero damage during 0.65s warning")
		# Safe gap at STAND=260 (x=5790) after arming (>=0.65s): zero damage.
		player.global_position = Vector2(home.x - 260.0, floor_y - 2.0)
		shafts._physics_process(0.08)
		_check(shafts.z_index == VISUAL_POLICY.DANGER_Z and player.hp == pre_warn_hp,
			"CanopySporeShafts leaves STAND=260 safe gap completely unharmed when armed")
		# Directly under center bell when armed: 1 wound, shared receipt blocks second bell wound.
		player.global_position = Vector2(bells[1].global_position.x, floor_y - 2.0)
		shafts._physics_process(0.02)
		_end_hitstop()
		var after_first_shaft: int = player.hp
		player.hurt_timer = 0.0
		player.global_position = Vector2(bells[0].global_position.x, floor_y - 2.0)
		shafts._physics_process(0.02)
		_check(after_first_shaft == pre_warn_hp - 1 and player.hp == after_first_shaft and shafts.shared_wound_receipt[0],
			"CanopySporeShafts deals 1 wound under bell and shares wound_receipt across all 3 pillars")
		# Reset clears active spore shafts immediately.
		ctrl_a.on_reset()
		_check(ctrl_a.active_hazards.is_empty() and shafts.is_queued_for_deletion(),
			"Boss reset immediately cancels CanopySporeShafts")

	# 3. Verify Player can downslash-pogo off canopy bell to vault above double ground waves unharmed.
	player.restore_at_save_point()
	player.max_hp = 10
	player.hp = 10
	player.energy = 0
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	boss.global_position = home
	boss.contact_timer = 999.0
	var west_bell: Node2D = bells[0]
	var strikes_before := int(west_bell.get("strike_count"))
	CH01_OVERHAUL.spawn_canopy_pulses(boss, stamp_cmd)
	player.global_position = west_bell.global_position + Vector2(0.0, -26.0)
	player.velocity = Vector2(0.0, 110.0)
	player.air_jump_available = false
	player.attack_timer = 0.0
	player.attack_cancel_lock = 0.0
	Input.action_press("aim_down")
	player._start_attack(&"attack_1", false, Vector2.DOWN)
	var bounced := false
	for _f in 10:
		_end_hitstop()
		boss.contact_timer = 999.0
		await physics_frame
		if player.attack_pogo_paid and player.velocity.y < -300.0:
			bounced = true
			break
	Input.action_release("aim_down")
	for _f in 24:
		_end_hitstop()
		boss.contact_timer = 999.0
		await physics_frame
	_check(bounced and player.air_jump_available and int(west_bell.get("strike_count")) > strikes_before and player.hp == 10 and player.energy == 0,
		"Player downslash-pogos off Boss-hall canopy bell above double ground waves with zero HP loss and zero energy farm")

	boss._cancel_attack_effects()
	ctrl_a.on_reset()
	RETIRE.retire_tree(scene)
	scene.queue_free()
	await _frames(4)


func _validate_ch02_foundry() -> void:
	var scene: Node = MAIN_SCENE.instantiate()
	scene.set("config_path", CH02_PATH)
	root.add_child(scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	await _frames(3)
	for enemy in get_nodes_in_group("enemy"):
		if not bool(enemy.get("is_boss")):
			enemy._cancel_attack_effects()
			enemy.queue_free()
	for node in scene.find_children("*", "Control", true, false):
		if node.get_script() != null and node.get_script().resource_path.ends_with("pilgrimage_interface.gd"):
			node.set_process(false)
	scene.boss_unlocked = true
	scene._spawn_boss()
	scene._set_boss_arena_locked(true)
	await _frames(4)

	var boss: Area2D = scene.boss_actor
	var player: CharacterBody2D = scene.player
	_check(is_instance_valid(boss) and boss.max_hp == 62 and boss.hp == 62, "Ch2 live Boss spawns with 62/62 HP")
	var ctrl_a := CH02_OVERHAUL.ensure_attached(boss)
	var ctrl_b := CH02_OVERHAUL.ensure_attached(boss)
	_check(ctrl_a != null and ctrl_a == ctrl_b and boss.get_node_or_null("BossOverhaulController") == ctrl_a,
		"Ch2 BossOverhaulController attaches idempotently")

	var home: Vector2 = boss.global_position
	var floor_y := 3820.0
	var saved_commands: Array = boss.ai_commands.duplicate(true)
	var thread_cmd := _command_by_id(boss, "boss_shears_thread")
	var knots_cmd := _command_by_id(boss, "boss_shears_knots")
	var turn_cmd := _command_by_id(boss, "boss_shears_turn")

	# 1. Grounded vs Airborne diagonal anti-air boss_shears_thread + Beehave airborne branch selection.
	boss.ai_commands = saved_commands.duplicate(true)
	boss.battle_phase = 1
	boss.cooldowns.clear()
	boss.boss_brain.reset_encounter()
	player.debug_invulnerable = true
	player.global_position = Vector2(home.x - 210.0, floor_y - 145.0)
	player.velocity = Vector2(0.0, -180.0)
	var prev_serial: int = boss.attack_execution_serial
	for _f in 40:
		player.global_position = Vector2(home.x - 210.0, floor_y - 145.0)
		player.velocity = Vector2(0.0, -180.0)
		boss.contact_timer = 999.0
		await physics_frame
		if boss.attack_execution_serial != prev_serial:
			break
	_check(boss.boss_brain.last_branch == "scissor_air_denial" and boss.last_attack_id == "boss_shears_thread",
		"Ch2 Beehave selects scissor_air_denial -> boss_shears_thread against high-hovering airborne player (branch=%s, move=%s)" % [boss.boss_brain.last_branch, boss.last_attack_id])
	var air_beams: Array = boss.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "beam")
	_check(air_beams.size() == 1 and air_beams[0].heading.y < -0.15 and air_beams[0]._hits_player(player.global_position - Vector2(0.0, 42.0)),
		"Airborne boss_shears_thread angles diagonally upward and intersects airborne hover lane")
	boss._cancel_attack_effects()
	boss._clear_telegraph()
	boss.active_attack = {}
	boss.state = "patrol"

	# Grounded crosscut stays horizontal.
	boss.ai_commands = []
	boss.direction = -1
	boss.attack_direction = -1
	player.global_position = Vector2(home.x - 220.0, floor_y - 2.0)
	player.velocity = Vector2.ZERO
	boss._begin_attack(thread_cmd)
	var ground_beams: Array = boss.owned_attack_effects.filter(func(e): return is_instance_valid(e) and e.effect_kind == "beam")
	_check(ground_beams.size() == 1 and absf(ground_beams[0].heading.y) < 0.05,
		"Grounded boss_shears_thread keeps horizontal floor-lane trajectory")
	boss._cancel_attack_effects()
	boss._clear_telegraph()
	boss.active_attack = {}
	boss.state = "patrol"

	# 2. Verify boss_shears_turn deals 2 HP heavy damage.
	player.debug_invulnerable = false
	player.restore_at_save_point()
	player.max_hp = 10
	player.hp = 10
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	player.global_position = Vector2(home.x - 210.0, floor_y - 30.0)
	player.velocity = Vector2.ZERO
	for _f in 10:
		boss.contact_timer = 999.0
		boss.global_position = home
		await physics_frame
	var hp_before_turn: int = player.hp
	boss.battle_phase = 2
	boss.direction = -1
	boss._begin_attack(turn_cmd)
	_check(boss._active_attack_is_heavy(), "boss_shears_turn activates heavy/lethal windup tier")
	var turn_damage := 0
	for _f in 140:
		_end_hitstop()
		boss.contact_timer = 999.0
		await physics_frame
		if player.hp < hp_before_turn:
			turn_damage = hp_before_turn - player.hp
			break
	_check(turn_damage == 2, "boss_shears_turn removes 2 HP on reversal impact (actual=%d)" % turn_damage)
	boss._cancel_attack_effects()
	boss._clear_telegraph()
	boss.active_attack = {}
	boss.state = "patrol"
	boss.global_position = home
	ctrl_a.on_reset()

	# 3. Verify Phase 1 knots spawn 0 webs, while Phase 2 knots/thread spawn 0.75s taut-flash CrimsonCrossSilkWeb with shared wound_receipt & cleanup.
	boss.battle_phase = 1
	boss.attack_execution_serial += 1
	boss.direction = -1
	boss.attack_direction = -1
	boss.attack_target = Vector2(home.x - 200.0, floor_y - 42.0)
	boss._spawn_command_effects(knots_cmd, true)
	_check(ctrl_a.active_hazards.is_empty(), "Phase 1 boss_shears_knots does not spawn Phase 2 cross-silk web")
	boss._cancel_attack_effects()

	boss.battle_phase = 2
	boss.attack_execution_serial += 1
	boss._spawn_command_effects(knots_cmd, true)
	boss._cancel_attack_effects() # Isolate web from ground knots.
	_check(ctrl_a.active_hazards.size() == 1, "Phase 2 boss_shears_knots spawns CrimsonCrossSilkWeb")
	if ctrl_a.active_hazards.size() == 1:
		var web: Node2D = ctrl_a.active_hazards[0]
		web.set_physics_process(false)
		_check(is_equal_approx(float(web.arm_delay), 0.75) and web.strands.size() == 4 and web.z_index == VISUAL_POLICY.WARNING_Z,
			"CrimsonCrossSilkWeb starts with 0.75s warning and 4 intersecting silk strands in WARNING_Z")
		var in_bounds := true
		for s: Dictionary in web.strands:
			in_bounds = in_bounds and s.a.x >= boss.arena_min_x and s.a.x <= boss.arena_max_x
			in_bounds = in_bounds and s.b.x >= boss.arena_min_x and s.b.x <= boss.arena_max_x
		_check(in_bounds, "CrimsonCrossSilkWeb strands stay strictly inside Ch2 arena bounds")
		_check(not web.hits_point(Vector2(home.x - 260.0, floor_y - 42.0)),
			"CrimsonCrossSilkWeb leaves STAND=260 heal position clear")

		var cross_pt := Vector2(web.position.x, floor_y - 136.0)
		_check(web.hits_point(cross_pt), "CrimsonCrossSilkWeb upper scissor intersection covers airborne escape lane")
		player.restore_at_save_point()
		player.max_hp = 10
		player.hp = 10
		player.arrival_guard_timer = 0.0
		player.hurt_timer = 0.0
		player.global_position = cross_pt + Vector2(0.0, 42.0)
		var pre_web_hp: int = player.hp
		web._physics_process(0.62)
		_check(web.is_taut_flashing() and player.hp == pre_web_hp and not web.hit_player,
			"CrimsonCrossSilkWeb displays taut white flash during final warning window without premature damage")
		web._physics_process(0.16)
		_end_hitstop()
		var after_burst_hp: int = player.hp
		player.hurt_timer = 0.0
		web._physics_process(0.05)
		_check(web.z_index == VISUAL_POLICY.DANGER_Z and after_burst_hp == pre_web_hp - 1 and player.hp == after_burst_hp and web.shared_wound_receipt[0],
			"CrimsonCrossSilkWeb burst deals strictly 1 wound at 4-strand intersection via shared_wound_receipt")

		# Verify immediate cleanup on Boss death.
		boss.take_hit(999, 1)
		web._physics_process(0.016)
		_check(web.cancelled and web.is_queued_for_deletion(),
			"CrimsonCrossSilkWeb immediately cancels and cleans up on Boss death")

	RETIRE.retire_tree(scene)
	scene.queue_free()
	await _frames(4)
