extends SceneTree
## Wave A — R6-1 Comprehensive Regression Suite:
## 1. Bidirectional active Blade Clash Parry + upgraded bell_guard perfect parry counter-recoil/stagger.
## 2. 60Hz real wall-clock Hit-Shake during hitstop + wall-clock contact flash & blade-arc highlight advance.
## 3. All 46 original creatures unlocked hand-drawn `hurt` poses + foot-anchored 80ms hit squash.
## 4. 4-tier weight knockback (390 / 290 / 85 / 0 px/s, Boss 28px poise-break slide, flight vertical impulse)
##    and species body_material SFX + 4-particle chip decoupling.

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const ENEMY_ATTACK_PHASES := preload("res://scripts/enemy_attack_phases.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")

const BOSS_KINDS := [
	"rust_crown_guardian",
	"sunken_hammer_smith",
	"saltwhite_contract_judge",
	"broken_string_gardener",
	"silent_pilgrim_commander",
	"silent_crown_core",
]

var checks := 0
var failures := 0


class FeelProbe extends Node:
	var hitstops: Array[Dictionary] = []
	var kicks: Array[Dictionary] = []
	var traumas: Array[float] = []
	var rumbles: int = 0

	func hitstop(duration_ms: float, time_scale_val: float = 0.05) -> void:
		hitstops.append({"ms": duration_ms, "scale": time_scale_val})

	func add_kick(dir: Vector2, strength: float, duration: float = 0.1) -> void:
		kicks.append({"dir": dir, "strength": strength, "duration": duration})

	func add_trauma(amount: float) -> void:
		traumas.append(amount)

	func melee_rumble(_attack_name: StringName, _heavy: bool, _dir: Vector2) -> void:
		rumbles += 1

	func black_frame(_duration_ms: float = 0.0) -> void:
		pass


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R6_1_FAIL: " + label)


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _load_creatures() -> Dictionary:
	var raw := FileAccess.get_file_as_string("res://data/original_creature_combat.json")
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		if parsed.get("creatures") is Dictionary:
			return parsed["creatures"]
		return parsed
	return {}


func _static_box(pos: Vector2, size: Vector2, layer: int = 17) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	return body


func _spawn_creature(stage: Node, kind: String, pos: Vector2, hp_val: int, profiles: Dictionary, boss_flag: bool = false) -> Area2D:
	var profile: Dictionary = profiles.get(kind, {}).duplicate(true)
	var actor := Area2D.new()
	actor.set_script(ENEMY_SCRIPT)
	actor.global_position = pos
	actor.configure({"id": "r6_" + kind, "kind": kind, "hp": hp_val, "damage": 2, "patrol": 0}, "", boss_flag, profile)
	stage.add_child(actor)
	actor.set_physics_process(false)
	return actor


func _arm_player_swing(player: CharacterBody2D, dir: Vector2, attack_id: StringName = &"attack_1") -> void:
	player.hurt_timer = 0.0
	player.death_timer = 0.0
	player.guard_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	player.facing = -1 if dir.x < -0.1 else 1
	player.current_attack = attack_id
	player.current_attack_direction = dir
	player.attack_duration = 0.24
	player.attack_timer = 0.16
	player.attack_hit_confirmed = false
	player.attack_pogo_paid = false
	player.hit_targets.clear()
	if player.attack_shape != null:
		player.attack_shape.disabled = false
		if player.attack_shape.shape is RectangleShape2D and player.has_method("_attack_size"):
			(player.attack_shape.shape as RectangleShape2D).size = player._attack_size()
	if player.attack_hitbox != null and player.has_method("_attack_center_offset"):
		player.attack_hitbox.position = player._attack_center_offset()


func _disarm_player_swing(player: CharacterBody2D) -> void:
	player.attack_timer = 0.0
	if player.attack_shape != null:
		player.attack_shape.disabled = true


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO_DIRECTOR._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO_DIRECTOR._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()


func _run() -> void:
	var profiles := _load_creatures()
	_check(profiles.size() == 46, "original_creature_combat.json contains all 46 species")

	var stage := Node2D.new()
	stage.name = "R6ClashPhysicsStage"
	root.add_child(stage)

	var floor_body := _static_box(Vector2(400.0, 222.0), Vector2(1400.0, 44.0), 17)
	stage.add_child(floor_body)

	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	stage.add_child(player)
	player.global_position = Vector2(200.0, 200.0)
	player.velocity = Vector2.ZERO
	await _frames(4)
	_check(player.is_on_floor(), "player settles onto static floor before clash tests")

	var feel_probe := FeelProbe.new()
	stage.add_child(feel_probe)
	player.feel = feel_probe

	await _test_bidirectional_blade_clash(stage, player, feel_probe, profiles)
	await _test_bell_guard_perfect_counter(stage, player, profiles)
	await _test_wall_clock_hit_shake_and_hitstop_vfx(stage, player, profiles)
	await _test_all_46_species_hurt_and_weight_material(stage, player, profiles)

	Engine.time_scale = 1.0
	player.set_physics_process(false)
	player.set_process(false)
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	for child in root.get_children():
		child.queue_free()
	await process_frame
	await process_frame
	await _frames(3)
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	ORIGINAL_ART.textures.clear()
	ORIGINAL_ART.frame_cache.clear()
	ORIGINAL_ART.manifest_cache.clear()
	ORIGINAL_ART.recent_region_assets.clear()
	BLADE_ARC._material_cache.clear()
	CONTACT_ART._add_material = null
	_check(await RETIRE.drain(self, 3000), "all audio streams and playbacks retired cleanly before exit")

	if failures > 0:
		quit(1)
		return
	print("BLADE_CLASH_HIT_PHYSICS_VALIDATION_PASS checks=%d species=46 clash=bidirectional shake=60hz_wallclock weights=4" % checks)
	quit(0)


func _test_bidirectional_blade_clash(stage: Node2D, player: CharacterBody2D, feel_probe: FeelProbe, profiles: Dictionary) -> void:
	# 1A. Player-first path (`enemy_actor.gd:take_hit`): grounded melee clash against medium attacker.
	player._reset_traversal_state()
	player.global_position = Vector2(200.0, 200.0)
	player.velocity = Vector2.ZERO
	await _frames(3)
	player.hp = 5
	player.max_energy = 100
	player.energy = 20
	feel_probe.hitstops.clear()
	feel_probe.kicks.clear()
	player.set_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META, 1000000)

	var foe := _spawn_creature(stage, "gear_sentinel", Vector2(252.0, 180.0), 10, profiles, false)
	foe.direction = -1
	foe.attack_direction = -1
	foe.state = "active"
	foe.attack_execution_serial = 11
	foe.active_attack = {"id": "thorn_slash", "type": "melee", "damage": 2, "blockable": true, "range": 86.0}
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")

	foe.take_hit(1, 1)
	_check(foe.hp == 10 and player.hp == 5, "player-first blade clash deals 0 HP damage to both sides")
	_check(player.energy == 32, "blade clash restores +12 silk energy")
	_check(player.enemy_contact_guard_timer >= 0.18 - 0.001, "blade clash grants >=0.18s contact guard protection")
	_check(is_equal_approx(player.velocity.x, -210.0), "grounded blade clash applies -dir * 210 px/s micro-recoil")
	_check(foe.state == "recover" and is_equal_approx(foe.state_timer, 0.28) and foe.active_attack.is_empty(), "medium enemy active slash is interrupted into 0.28s clash recovery")
	_check(is_equal_approx(foe.knockback_velocity, 280.0), "clashed light/medium enemy recoils at 280 px/s")
	_check(feel_probe.hitstops.size() == 1 and is_equal_approx(feel_probe.hitstops[0]["ms"], 80.0) and is_equal_approx(feel_probe.hitstops[0]["scale"], 0.04), "blade clash triggers FeelKit hitstop(80ms, 0.04)")
	_check(feel_probe.kicks.size() == 1 and feel_probe.kicks[0]["strength"] > 0.0, "blade clash triggers camera micro-kick")

	var sparks := get_nodes_in_group(StringName(VISUAL_POLICY.CONTACT_GROUP))
	var found_clash_spark := false
	for node in sparks:
		if node != null and String(node.name) == "BladeClashSpark":
			found_clash_spark = true
			if node.has_method("_draw"):
				node.queue_redraw()
			break
	_check(found_clash_spark, "blade clash spawns ivory/gilded twin-cross BladeClashSpark in CONTACT_GROUP")

	# Energy cap check + Enemy-first path (`enemy_attack_phases.gd:try_damage_player`) including tip-to-tip overlap.
	player.energy = 94
	player.velocity = Vector2.ZERO
	player.set_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META, 1450000)
	foe.global_position = Vector2(282.0, 180.0) # Far enough that enemy body doesn't touch player, tip-to-tip blades overlap!
	foe.state = "active"
	foe.attack_execution_serial = 12
	foe.attack_has_hit = false
	foe.contact_timer = 0.0
	foe.active_attack = {"id": "thorn_lunge", "type": "lunge", "damage": 2, "blockable": true, "range": 88.0}
	_arm_player_swing(player, Vector2.RIGHT, &"attack_2")
	var clash_before_tip := int(player.get_meta(&"blade_clash_count", 0))
	ENEMY_ATTACK_PHASES.try_damage_player(foe, foe.active_attack, foe.global_position)
	_check(int(player.get_meta(&"blade_clash_count", 0)) == clash_before_tip + 1 and player.hp == 5 and foe.hp == 10, "enemy-first tip-to-tip blade clash prevents player HP loss and deals 0 enemy HP damage")
	_check(player.energy == 100, "blade clash +12 silk energy respects max_energy cap")
	_check(foe.state == "recover" and is_equal_approx(foe.state_timer, 0.28), "enemy-first lunge clash deflects medium enemy into 0.28s stun")

	# Subsequent call on same serial does not damage or double-clash.
	foe.state = "active"
	foe.active_attack = {"id": "thorn_lunge", "type": "lunge", "damage": 2, "blockable": true, "range": 88.0}
	var repeat_clash := BLADE_CLASH.try_clash_from_enemy(foe, player, foe.active_attack, foe.contact_attack_rect(foe.active_attack))
	_check(not repeat_clash, "same attack_execution_serial cannot double-clash")

	# 1B. Combo multi-beat clash & 1.8s +2 semitone pitch climb + window reset.
	foe.global_position = Vector2(252.0, 180.0)
	foe.state = "active"
	foe.attack_execution_serial = 20
	var combo_cmd := {"id": "twin_combo", "type": "combo", "damage": 1, "blockable": true, "range": 86.0}
	player.set_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META, 5000000) # >1.8s after 1450000 -> resets chain to 0
	foe.combo_visual_stage = "beat_1"
	foe.active_attack = combo_cmd.duplicate(true)
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	_check(BLADE_CLASH.try_clash_from_take_hit(foe), "combo beat_1 clashes cleanly")
	var pitch_0 := float(player.get_meta(BLADE_CLASH.PLAYER_CLASH_PITCH_META, 0.0))
	_check(is_equal_approx(pitch_0, 1.0), "clash after >1.8s resets clang pitch to 1.0")

	# Re-enter beat_2 within 1.8s on the SAME attack_execution_serial=20!
	foe.state = "active"
	foe.combo_visual_stage = "beat_2"
	foe.active_attack = combo_cmd.duplicate(true)
	player.set_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META, 5600000)
	_arm_player_swing(player, Vector2.RIGHT, &"attack_2")
	_check(BLADE_CLASH.try_clash_from_take_hit(foe), "combo beat_2 on same serial clashes independently")
	var pitch_1 := float(player.get_meta(BLADE_CLASH.PLAYER_CLASH_PITCH_META, 0.0))
	_check(is_equal_approx(pitch_1, pow(2.0, 2.0 / 12.0)), "2nd clash within 1.8s climbs +2 semitones")

	foe.state = "active"
	foe.combo_visual_stage = "beat_3"
	foe.active_attack = combo_cmd.duplicate(true)
	player.set_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META, 6200000)
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	_check(BLADE_CLASH.try_clash_from_take_hit(foe), "combo beat_3 clashes independently")
	var pitch_2 := float(player.get_meta(BLADE_CLASH.PLAYER_CLASH_PITCH_META, 0.0))
	_check(is_equal_approx(pitch_2, pow(2.0, 4.0 / 12.0)), "3rd clash within 1.8s climbs +4 semitones")

	# 1C. Airborne / downslash clash: vy = -420, air_jump_available = true, dash_cooldown <= 0.08.
	player.global_position = Vector2(252.0, 118.0)
	player.velocity = Vector2(0.0, 240.0)
	await _frames(1)
	player.air_jump_available = false
	player.dash_cooldown = 0.42
	player.traversal_downstrike_active = true
	foe.global_position = Vector2(252.0, 175.0)
	foe.state = "active"
	foe.attack_execution_serial = 30
	foe.combo_visual_stage = ""
	foe.active_attack = {"id": "up_vault", "type": "vault", "damage": 2, "blockable": true, "range": 84.0}
	_arm_player_swing(player, Vector2.DOWN, &"attack_1")
	foe.take_hit(1, 1)
	_check(is_equal_approx(player.velocity.y, -420.0), "aerial/downslash clash grants vy = -420 px/s lift")
	_check(player.air_jump_available and player.dash_cooldown <= 0.08 + 0.0001 and not player.traversal_downstrike_active, "aerial/downslash clash refreshes air_jump_available and caps dash_cooldown <= 0.08s")

	# Return player to floor for guard/heavy/boss probes.
	_disarm_player_swing(player)
	player.global_position = Vector2(200.0, 200.0)
	player.velocity = Vector2.ZERO
	await _frames(4)

	# 1D. Guard exclusion (`type == "guard"` and `blockable == false` and `player.feel == null` safety).
	var clash_before := int(player.get_meta(&"blade_clash_count", 0))
	foe.global_position = Vector2(248.0, 180.0)
	foe.direction = -1
	foe.ai_profile["front_guard"] = true
	foe.state = "active"
	foe.attack_execution_serial = 40
	foe.active_attack = {"id": "shield_wall", "type": "guard", "blockable": true}
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	foe.take_hit(1, 1)
	_check(int(player.get_meta(&"blade_clash_count", 0)) == clash_before and foe.hp == 10, "front_guard ('guard' type) strictly bypasses blade clash")

	foe.active_attack = {"id": "unblockable_slam", "type": "melee", "damage": 2, "blockable": false, "range": 86.0}
	foe.attack_execution_serial = 41
	foe.take_hit(1, 1)
	_check(int(player.get_meta(&"blade_clash_count", 0)) == clash_before and foe.hp == 9, "unblockable attack (blockable=false) does not blade clash")

	player.feel = null
	var global_feel := root.get_node_or_null("FeelKit")
	if global_feel != null and global_feel.has_method("reset"):
		global_feel.reset()
	Engine.time_scale = 1.0
	foe.hp = 10
	foe.state = "active"
	foe.attack_execution_serial = 42
	foe.active_attack = {"id": "clean_slash", "type": "retreat", "damage": 1, "blockable": true, "range": 86.0}
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	foe.take_hit(1, 1)
	_check(int(player.get_meta(&"blade_clash_count", 0)) == clash_before + 1 and is_equal_approx(Engine.time_scale, 1.0), "player.feel == null guard executes blade clash physics with zero hitstop side effects")
	player.feel = feel_probe
	RETIRE.retire_tree(foe)
	foe.queue_free()

	# 1E. Heavy & Boss clash: uninterrupted active attack + apply_stagger(0.45) poise accumulation.
	var heavy := _spawn_creature(stage, "corridor_heavy", Vector2(254.0, 180.0), 18, profiles, false)
	heavy.direction = -1
	heavy.attack_direction = -1
	heavy.state = "active"
	heavy.attack_execution_serial = 50
	heavy.active_attack = {"id": "hammer_sweep", "type": "melee", "damage": 2, "blockable": true, "range": 92.0}
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	heavy.take_hit(1, 1)
	_check(heavy.hp == 18 and heavy.state == "active" and not heavy.active_attack.is_empty(), "heavy enemy keeps active swing during single blade clash")
	_check(is_equal_approx(heavy.boss_stagger_meter, 0.45) and heavy.trip_timer >= 0.45 - 0.001, "heavy enemy accumulates apply_stagger(0.45) on blade clash")
	RETIRE.retire_tree(heavy)
	heavy.queue_free()

	var boss := _spawn_creature(stage, "rust_crown_guardian", Vector2(260.0, 180.0), 40, profiles, true)
	boss.direction = -1
	boss.attack_direction = -1
	boss.state = "active"
	boss.attack_execution_serial = 60
	boss.active_attack = {"id": "crown_cleave", "type": "dive", "damage": 2, "blockable": true, "range": 98.0}
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	boss.take_hit(1, 1)
	_check(boss.hp == 40 and boss.state == "active" and is_equal_approx(boss.boss_stagger_meter, 0.45), "Boss does not hard-interrupt on first clash and accumulates +0.45 stagger")
	boss.attack_execution_serial = 61
	_arm_player_swing(player, Vector2.RIGHT, &"attack_2")
	boss.take_hit(1, 1)
	_check(boss.state == "active" and is_equal_approx(boss.boss_stagger_meter, 0.90), "Boss second clash reaches 0.90 stagger without hard interrupt")
	boss.attack_execution_serial = 62
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	boss.take_hit(1, 1)
	_check(boss.state == "recover" and boss.state_timer >= 0.52 - 0.001 and is_equal_approx(boss.knockback_velocity, 318.5), "Boss third clash crosses stagger threshold into poise-break recovery slide")
	_disarm_player_swing(player)
	player.remove_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META)
	RETIRE.retire_tree(boss)
	boss.queue_free()
	await _frames(2)


func _test_bell_guard_perfect_counter(stage: Node2D, player: CharacterBody2D, profiles: Dictionary) -> void:
	player._reset_traversal_state()
	player.global_position = Vector2(200.0, 200.0)
	player.velocity = Vector2.ZERO
	player.hp = 5
	player.energy = 10
	await _frames(2)

	# Medium melee attacker vs player perfect bell_guard -> 240 px/s recoil + stagger(0.55).
	var attacker := _spawn_creature(stage, "bellroot_acolyte", Vector2(226.0, 180.0), 12, profiles, false)
	attacker.direction = -1
	attacker.attack_direction = -1
	attacker.state = "active"
	attacker.attack_execution_serial = 70
	attacker.active_attack = {"id": "stalker_bite", "type": "melee", "damage": 2, "blockable": true, "range": 78.0}
	player.facing = 1
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.guard_initial_duration = 0.28
	player.guard_timer = 0.24
	player.guard_refunded = false
	ENEMY_ATTACK_PHASES.try_damage_player(attacker, attacker.active_attack, attacker.global_position)
	_check(player.hp == 5, "bell_guard perfect parry blocks melee damage")
	_check(is_equal_approx(attacker.knockback_velocity, 240.0), "bell_guard perfect parry counter-recoils melee attacker at -attack_dir * 240 px/s")
	_check(attacker.trip_timer >= 0.55 - 0.001, "bell_guard perfect parry applies apply_stagger(0.55) to attacker")
	RETIRE.retire_tree(attacker)
	attacker.queue_free()

	# Boss melee attacker vs player perfect bell_guard -> accumulates 0.55 boss_stagger_meter with 0 normal knockback.
	var boss := _spawn_creature(stage, "sunken_hammer_smith", Vector2(228.0, 180.0), 45, profiles, true)
	boss.direction = -1
	boss.attack_direction = -1
	boss.state = "active"
	boss.attack_execution_serial = 71
	boss.active_attack = {"id": "anvil_strike", "type": "melee", "damage": 2, "blockable": true, "range": 96.0}
	player.facing = 1
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.guard_initial_duration = 0.28
	player.guard_timer = 0.24
	player.guard_refunded = false
	ENEMY_ATTACK_PHASES.try_damage_player(boss, boss.active_attack, boss.global_position)
	_check(player.hp == 5 and is_equal_approx(boss.boss_stagger_meter, 0.55) and is_equal_approx(boss.knockback_velocity, 0.0), "bell_guard perfect parry applies +0.55 Boss stagger without sliding non-broken Boss")
	player.guard_timer = 0.0
	player.hurt_timer = 0.0
	RETIRE.retire_tree(boss)
	boss.queue_free()
	await _frames(2)


func _test_wall_clock_hit_shake_and_hitstop_vfx(stage: Node2D, player: CharacterBody2D, profiles: Dictionary) -> void:
	# Verify zero idle _process overhead before hit, then real wall-clock 60Hz shake during Engine.time_scale = 0.05!
	var samples := [
		{"kind": "moss_larva", "boss": false, "amp": 6.0},
		{"kind": "gear_sentinel", "boss": false, "amp": 4.5},
		{"kind": "corridor_heavy", "boss": false, "amp": 3.0},
		{"kind": "rust_crown_guardian", "boss": true, "amp": 2.2},
	]
	Engine.time_scale = 0.05
	for entry in samples:
		var actor := _spawn_creature(stage, entry["kind"], Vector2(420.0, 180.0), 30, profiles, bool(entry["boss"]))
		_check(not actor.is_processing(), entry["kind"] + " has set_process(false) at idle for zero steady overhead")
		var t0 := 10_000_000
		actor.hit_clock_override_usec = t0
		actor.take_hit(2, 1)
		_check(actor.is_processing() and actor.hit_shake_duration_usec >= 55000, entry["kind"] + " enables _process and >=55ms wall-clock shake on hit")
		_check(is_equal_approx(actor.hit_shake_amplitude, float(entry["amp"])), entry["kind"] + " uses authored weight shake amplitude")

		# Each 60Hz step is 16667 usec. Sample step 0 (+4ms -> +) and step 1 (+20ms -> -) while time_scale=0.05!
		actor.hit_clock_override_usec = t0 + 4000
		actor._process(0.0008)
		var offset_a: float = actor.hit_shake_offset.x
		var sprite_dx_a: float = actor.sprite.position.x - actor.sprite_base_position.x
		actor.hit_clock_override_usec = t0 + 20000
		actor._process(0.0008)
		var offset_b: float = actor.hit_shake_offset.x
		_check(offset_a > 0.0 and offset_b < 0.0 and absf(sprite_dx_a) > float(entry["amp"]) * 0.75, entry["kind"] + " 60Hz damped square wave alternates sign in real wall-clock despite Engine.time_scale=0.05")

		# Advance past shake & squash completion -> _process shuts back off and sprite transform restores cleanly!
		actor.hit_clock_override_usec = t0 + 95000
		actor._process(0.0008)
		_check(not actor.is_processing() and actor.hit_shake_offset == Vector2.ZERO, entry["kind"] + " disables _process(false) immediately once wall-clock hit-shake finishes")
		_check(actor.sprite.position.distance_to(actor.sprite_base_position) < 0.01 and actor.sprite.scale.distance_to(actor.sprite_base_scale) < 0.001, entry["kind"] + " restores exact sprite base position and scale after shake/squash")
		actor.hit_clock_override_usec = -1
		RETIRE.retire_tree(actor)
		actor.queue_free()

	# Verify PlayerBladeArc jumps to highlight cel 2 on hitstop/hit-confirm and ReceiverContact uses wall-clock delta!
	_arm_player_swing(player, Vector2.RIGHT, &"attack_1")
	var blade_arc := BLADE_ARC.trigger(player)
	player.attack_hit_confirmed = true
	_check(blade_arc != null, "player triggers PlayerBladeArc node")
	if blade_arc != null:
		blade_arc._sync_visual_state()
		_check(blade_arc.current_cel >= 2, "PlayerBladeArc advances immediately to peak highlight cel >= 2 on hitstop/hit-confirm")
		blade_arc.deactivate()
	_disarm_player_swing(player)

	var dummy_receiver := _spawn_creature(stage, "moss_larva", Vector2(520.0, 180.0), 10, profiles, false)
	var serial := CONTACT_ART.begin_receiver_call(dummy_receiver)
	var flash: Node2D = CONTACT_ART.receiver_hit(dummy_receiver, 1, serial)
	_check(flash != null, "ReceiverContact spawns for accepted hit")
	if flash != null:
		flash.set_process(false)
		# Under Engine.time_scale = 0.05, one 60Hz game frame passes delta = 0.05 / 60 = 0.000833s (~16.7ms wall-clock).
		flash._process(0.05 / 60.0) # sample frame 0
		for _step in 11:
			flash._process(0.05 / 60.0) # 11 * 16.67ms = 183.3ms wall-clock > 160ms ReceiverContact lifetime
		_check(flash.is_queued_for_deletion(), "ReceiverContact advances and retires on real wall-clock during Engine.time_scale=0.05 hitstop")
	Engine.time_scale = 1.0
	RETIRE.retire_tree(dummy_receiver)
	dummy_receiver.queue_free()
	await _frames(2)


func _test_all_46_species_hurt_and_weight_material(stage: Node2D, player: CharacterBody2D, profiles: Dictionary) -> void:
	var weight_counts := {"light": 0, "medium": 0, "heavy": 0, "colossus": 0}
	var material_counts := {"flesh": 0, "chitin": 0, "armor": 0, "crystal": 0}
	var non_stationary_species := 0
	var unlocked_hurt_species := 0

	for kind in profiles.keys():
		var prof: Dictionary = profiles[kind]
		var wclass := String(prof.get("weight_class", ""))
		var bmat := String(prof.get("body_material", ""))
		_check(weight_counts.has(wclass), kind + " has valid weight_class")
		_check(material_counts.has(bmat), kind + " has valid body_material")
		if weight_counts.has(wclass):
			weight_counts[wclass] += 1
		if material_counts.has(bmat):
			material_counts[bmat] += 1

		var is_boss_kind := BOSS_KINDS.has(kind)
		var actor := _spawn_creature(stage, kind, Vector2(600.0, 180.0), 60, profiles, is_boss_kind)
		actor.state = "patrol"
		actor.hit_clock_override_usec = 20_000_000

		# Verify material-first hit & death SFX decoupling across chapters!
		var mismatched_chapter := "death_copper" if bmat == "flesh" else "death_moss"
		actor.death_sfx_key = BLADE_CLASH.death_sfx_for_material(actor.body_material, mismatched_chapter)
		var expected_hit_tier := String(BLADE_CLASH.HIT_SFX_BY_BODY_MATERIAL.get(bmat, "hit_soft"))
		_check(actor._hit_tier_key() == expected_hit_tier, kind + " _hit_tier_key follows species body_material instead of chapter fallback")

		var base_pos: Vector2 = actor.sprite_base_position
		actor.take_hit(2, 1)
		var hurt_base_scale: Vector2 = actor.sprite_base_scale

		var anim := String(actor.animated_sprite.animation) if actor.animated_sprite != null else ""
		_check(anim.begins_with("hurt"), kind + " unlocks hand-drawn hurt animation on non-armored hit (got '" + anim + "')")
		if anim.begins_with("hurt"):
			unlocked_hurt_species += 1

		if actor.locomotion == "stationary":
			_check(actor.sprite.position == actor.sprite_base_position and actor.sprite.scale == hurt_base_scale, kind + " stationary creature keeps rigid transform on hit")
			_check(is_equal_approx(actor.knockback_velocity, 0.0), kind + " stationary creature takes 0 knockback")
		else:
			non_stationary_species += 1
			_check(is_equal_approx(actor.sprite.scale.x, hurt_base_scale.x * 0.91) and is_equal_approx(actor.sprite.scale.y, hurt_base_scale.y * 1.09), kind + " applies transient foot-anchored Vector2(0.91, 1.09) squash at hit start")
			actor.hit_clock_override_usec = 20_090_000
			actor._process(0.016)
			_check(actor.sprite.scale.distance_to(hurt_base_scale) < 0.001, kind + " recovers Vector2.ONE scale after 80ms squash")

			if is_boss_kind or wclass == "colossus":
				var start_x := actor.global_position.x
				_check(is_equal_approx(actor.knockback_velocity, 0.0), kind + " colossus Boss takes 0 px/s normal hit knockback")
				actor._tick_timers(0.25)
				_check(is_equal_approx(actor.global_position.x, start_x), kind + " colossus Boss does not slide on normal hits")
				# Trigger poise break -> ~28px slide!
				actor.boss_stagger_cooldown = 0.0
				actor.boss_stagger_meter = 0.0
				player.global_position = Vector2(start_x - 80.0, 200.0)
				actor.apply_stagger(1.0)
				for _step in 32:
					actor._tick_timers(1.0 / 60.0)
				var slide_dist := actor.global_position.x - start_x
				_check(slide_dist >= 25.0 and slide_dist <= 31.5, kind + " colossus Boss slides ~28px only on poise-break stagger (got %.2f)" % slide_dist)

		var chips := actor.get_node_or_null("EnemyHitChips")
		_check(chips != null and chips.is_in_group(StringName(VISUAL_POLICY.SECONDARY_GROUP)) and String(chips.get_meta("body_material", "")) == bmat and chips._positions.size() == 4, kind + " spawns 4-particle budget-managed EnemyHitChips matching body_material")
		if chips != null and chips.has_method("_draw"):
			chips.queue_redraw()

		actor.hit_clock_override_usec = -1
		VISUAL_POLICY.clear_secondary(actor)
		CONTACT_ART.clear_receiver(actor)
		RETIRE.retire_tree(actor)
		actor.queue_free()
		await process_frame

	_check(weight_counts["colossus"] == 6 and weight_counts["light"] > 0 and weight_counts["medium"] > 0 and weight_counts["heavy"] > 0, "all 4 weight tiers populated with 6 colossus Bosses")
	_check(unlocked_hurt_species == 46 and non_stationary_species == 38, "all 46 original species play unlocked hurt frames and all 38 mobile species squash")

	# Verify exact 4-tier base knockback speeds (amount=1) + heavy active light super-armor + flight vertical impulse!
	var tier_expectations := {
		"moss_larva": 390.0,
		"gear_sentinel": 290.0,
		"corridor_heavy": 85.0,
	}
	for kind in tier_expectations.keys():
		var probe := _spawn_creature(stage, kind, Vector2(460.0, 180.0), 25, profiles, false)
		probe.state = "patrol"
		probe.take_hit(1, 1)
		_check(is_equal_approx(probe.knockback_velocity, float(tier_expectations[kind])), kind + " 1-damage hit matches exact weight-tier knockback speed")
		RETIRE.retire_tree(probe)
		probe.queue_free()

	var heavy_armor := _spawn_creature(stage, "corridor_heavy", Vector2(460.0, 180.0), 25, profiles, false)
	heavy_armor.state = "active"
	heavy_armor.active_attack = {"id": "heavy_swing", "type": "melee", "damage": 2, "blockable": false}
	heavy_armor.take_hit(1, 1)
	_check(heavy_armor.state == "active", "heavy weight_class grants light super-armor against 1-damage pokes while attacking")
	RETIRE.retire_tree(heavy_armor)
	heavy_armor.queue_free()

	var flyer := _spawn_creature(stage, "bronze_moth", Vector2(480.0, 150.0), 20, profiles, false)
	flyer.state = "patrol"
	var base_hover_y: float = flyer.spawn_position.y - flyer.hover_height
	flyer.global_position = Vector2(480.0, base_hover_y)
	_arm_player_swing(player, Vector2.UP, &"attack_1")
	flyer.take_hit(1, 1)
	_check(flyer.knockback_velocity_y < -200.0, "flying light creature receives upward vertical impulse from upslash")
	for _step in 36:
		flyer._tick_timers(1.0 / 60.0)
		flyer._update_locomotion(1.0 / 60.0, null)
	_check(absf(flyer.knockback_velocity_y) < 1.0 and absf(flyer.global_position.y - base_hover_y) < 16.0, "flying creature vertical impulse decays cleanly without breaking hover return")
	_disarm_player_swing(player)
	RETIRE.retire_tree(flyer)
	flyer.queue_free()

	# Verify ch05 death_obsidian fallback compatibility for armor/crystal creatures.
	_check(BLADE_CLASH.death_sfx_for_material("armor", "death_obsidian") == "death_obsidian", "armor creature in ch05 preserves death_obsidian chapter beat hook")
	_check(BLADE_CLASH.death_sfx_for_material("flesh", "death_obsidian") == "death_moss", "flesh creature in ch05 keeps fleshy death_moss instead of obsidian")
	await _frames(2)
