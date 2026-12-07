extends SceneTree
## Wave B — R7-1 Validation Suite:
## 1. Universal Hit-Chain Boss Stagger across all 3 crests (Crimson / Bell / Salt),
##    blade clash & bell_guard parry, 1.85s kneeling torso contact-damage exemption,
##    and >4.2s idle smooth 0.18/s poise decay.
## 2. 1-mask / 2-mask heavy damage tiers, boss_windup_lethal.ogg routing,
##    crimson-gold silk-flame unblockable starburst, and platinum Boss weapon glint cleanup.
## 3. Beehave chain_cancel_ratio seamless combo cancels (with strict full-recovery preservation
##    when omitted), when == "air_heal" anti-air punish, Phase 3 transitions + opener protection,
##    and idempotent BossOverhaulController dynamic module hooks.

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const ENEMY_ATTACK_PHASES := preload("res://scripts/enemy_attack_phases.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const BRAIN_SCRIPT := preload("res://scripts/boss_behavior_brain.gd")
const ACTION_SCRIPT := preload("res://scripts/boss_behavior_action.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

var checks := 0
var failures := 0


class RecordingBoss extends "res://scripts/enemy_actor.gd":
	var played_sfx_keys: Array[String] = []

	func _play_sfx(audio_key: String, volume_db: float = -6.0, pitch_scale: float = 1.0, voice_priority: int = 1) -> void:
		played_sfx_keys.append(audio_key)
		super._play_sfx(audio_key, volume_db, pitch_scale, voice_priority)


class RecordingEnemy extends "res://scripts/enemy_actor.gd":
	var played_sfx_keys: Array[String] = []

	func _play_sfx(audio_key: String, volume_db: float = -6.0, pitch_scale: float = 1.0, voice_priority: int = 1) -> void:
		played_sfx_keys.append(audio_key)
		super._play_sfx(audio_key, volume_db, pitch_scale, voice_priority)


class FlatTerrain extends Node:
	var floor_y := 340.0

	func floor_height(_x: float, _y: float, _depth: float) -> float:
		return floor_y


class ArenaHost extends Node2D:
	var chapter_terrain: Node = null
	var toasts: Array[String] = []

	func _toast(message: String) -> void:
		toasts.append(message)


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R7_1_FAIL: " + label)


func _frames(count: int) -> void:
	for _i in range(count):
		await physics_frame


func _static_floor(pos: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 17
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	return body


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO_DIRECTOR._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO_DIRECTOR._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()


func _spawn_boss(host: Node, kind: String, pos: Vector2, hp_val: int = 120, extra_profile: Dictionary = {}) -> RecordingBoss:
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/original_creature_combat.json"))
	var profile: Dictionary = profiles.get(kind, {}).duplicate(true)
	profile.merge(extra_profile, true)
	var boss := RecordingBoss.new()
	boss.position = pos
	var cfg := {"id": "r71_" + kind + "_" + str(checks), "kind": kind, "hp": hp_val, "damage": 1}
	if not extra_profile.is_empty():
		cfg["encounter_profile"] = extra_profile.duplicate(true)
	boss.configure(cfg, "", true, profile)
	if not extra_profile.is_empty():
		boss.ai_profile.merge(extra_profile, true)
	host.add_child(boss)
	boss.set_physics_process(false)
	boss.arena_min_x = 80.0
	boss.arena_max_x = 1200.0
	return boss


func _run() -> void:
	var host := ArenaHost.new()
	host.name = "R71ValidationArena"
	var terrain := FlatTerrain.new()
	terrain.floor_y = 340.0
	host.chapter_terrain = terrain
	host.add_child(terrain)
	root.add_child(host)

	var floor_body := _static_floor(Vector2(640.0, 362.0), Vector2(1600.0, 44.0))
	host.add_child(floor_body)

	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	host.add_child(player)
	player.feel = null
	player.global_position = Vector2(360.0, 340.0)
	player.velocity = Vector2.ZERO
	await _frames(5)
	_check(player.is_on_floor(), "player settles cleanly onto validation arena floor")

	await _test_universal_crest_stagger_and_kneel_exemption(host, player)
	await _test_poise_idle_decay_and_harpoon(host, player)
	await _test_heavy_damage_audio_and_telegraph_cues(host, player)
	await _test_chain_cancel_ratio_and_full_recovery_redline(host, player)
	await _test_air_heal_and_phase_three_support(host, player)
	await _test_dynamic_boss_overhaul_controller_hook(host)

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
	_check(await RETIRE.drain(self, 3000), "all audio streams and playbacks retired cleanly")

	if failures > 0:
		print("BOSS_STAGGER_COMBO_TELEGRAPH_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("BOSS_STAGGER_COMBO_TELEGRAPH_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _reset_player_for_crest(player: CharacterBody2D, crest: String, pos: Vector2 = Vector2(360.0, 340.0), extra: Dictionary = {}) -> void:
	var stats := {"crest_id": crest, "mechanism_unlocked": true, "crimson_repaired": true}
	if crest == "crimson":
		stats["heal_airborne"] = true
	stats.merge(extra, true)
	player.ui_input_locked = false
	player.build_system = null
	player.apply_build_stats(stats)
	player.restore_at_save_point()
	player.respawn_at(pos)
	player.facing = 1
	if player.sprite != null:
		player.sprite.flip_h = false
	player.dash_unlocked = true
	player.double_jump_unlocked = true
	player.bell_guard_unlocked = true
	player.thread_grapple_unlocked = true
	player.crown_resonance_unlocked = true
	player.energy = player.max_energy
	player.hp = player.max_hp
	await _frames(3)


func _execute_melee_strike(player: CharacterBody2D, anim: StringName = &"attack_1", dir: Vector2 = Vector2.RIGHT, allow_traversal: bool = true) -> void:
	player.hurt_timer = 0.0
	player.attack_cancel_lock = 0.0
	player._start_attack(anim, allow_traversal, dir)
	player._update_attack(player.attack_windup + 0.01)
	player._update_attack(player.attack_duration + 0.01)


func _test_universal_crest_stagger_and_kneel_exemption(host: ArenaHost, player: CharacterBody2D) -> void:
	player.set_physics_process(false)

	# 1A. Crimson crest: basic poke (+0.085 <= 0.09, never interrupts windup alone),
	#     3rd combo finisher (+0.15), dash-slash (+0.15), airborne downslash (+0.14),
	#     hook_throw (+0.15), and thread skill (+0.22) -> 1.85s Boss kneel!
	await _reset_player_for_crest(player, "crimson", Vector2(430.0, 340.0))
	player.set_physics_process(false)
	var boss := _spawn_boss(host, "rust_crown_guardian", Vector2(500.0, 300.0), 160)
	var scythe_cmd: Dictionary = boss.ai_commands[0]
	boss._begin_attack(scythe_cmd)

	# Single raw take_hit(1, -1) injects <= 0.09 and keeps Boss windup uninterrupted.
	boss.take_hit(1, -1)
	_check(boss.state == "windup" and boss.boss_stagger_meter > 0.08 and boss.boss_stagger_meter <= 0.09,
		"single raw take_hit(1, -1) injects +0.085 (<= 0.09) without interrupting Boss windup")
	boss.boss_stagger_meter = 0.0

	# Crimson 3-hit combo: hit 1 (+0.085), hit 2 (+0.085), hit 3 finisher (+0.15) = 0.32
	player.global_position = Vector2(445.0, 340.0)
	player.combo_window_timer = 0.0
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.085), "Crimson basic needle hit 1 injects +0.085 Boss stagger")
	player.global_position = Vector2(445.0, 340.0)
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.17), "Crimson basic needle hit 2 accumulates to 0.17")
	player.global_position = Vector2(435.0, 340.0)
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.32), "Crimson 3rd-hit combo finisher injects +0.15 (0.32 total)")

	# Crimson dash-slash (+0.15 -> 0.47):
	player.global_position = Vector2(430.0, 340.0)
	player.dash_timer = 0.10
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT, true)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.47), "Crimson dash-slash injects +0.15 Boss stagger")

	# Hook throw (+0.15 -> 0.62):
	player.global_position = Vector2(410.0, 340.0)
	_execute_melee_strike(player, &"hook_throw", Vector2.RIGHT, false)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.62), "Hook throw needle-lance injects +0.15 Boss stagger")

	# Airborne downslash pogo (+0.14 -> 0.76):
	player.global_position = Vector2(500.0, 236.0)
	player.velocity = Vector2(0.0, 90.0)
	_execute_melee_strike(player, &"attack_1", Vector2.DOWN, true)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.76), "Crimson airborne downslash bounce injects +0.14 Boss stagger")

	# Line skill cleave (+0.22 -> 0.98) + 1 needle poke (+0.085 -> crosses 1.0 -> 1.85s kneel!):
	player.global_position = Vector2(430.0, 340.0)
	player.velocity = Vector2.ZERO
	player.energy = 100
	player.skill_cooldown = 0.0
	player.configure_selected_skill({"id": "cleave", "kind": "thrust", "energy_cost": 25, "damage": 2, "range": 120.0, "windup": 0.10, "active": 0.14, "recovery": 0.16})
	_check(player.cast_selected_skill(), "Crimson casts cleave thread skill against Boss")
	player._update_attack(player.attack_windup + 0.02)
	player._update_attack(player.attack_duration + 0.02)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.98), "Thread skill cleave injects +0.22 Boss stagger (0.98)")

	player.global_position = Vector2(445.0, 340.0)
	player.combo_window_timer = 0.0
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT)
	_check(boss.state == "recover" and is_equal_approx(boss.trip_timer, 1.85) and is_equal_approx(boss.state_timer, 1.85) and boss.boss_stagger_cooldown >= 5.9,
		"Crimson hit chain crosses poise threshold and triggers 1.85s Boss stagger kneel")

	# 1B. Passive torso contact-damage exemption during 1.85s Boss kneel (point-blank safe Silk Bind!):
	player.global_position = boss.global_position + Vector2(4.0, 40.0)
	player.hp = 3
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	boss.contact_timer = 0.0
	boss._on_body_entered(player)
	_check(player.hp == 3 and player.hurt_timer == 0.0,
		"Boss 1.85s stagger kneel exempts passive torso contact damage for point-blank punish/heal")

	# Hitting staggered Boss deals full HP damage without truncating the 1.85s stagger window:
	var hp_mid_kneel: int = boss.hp
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT)
	_check(boss.hp < hp_mid_kneel and is_equal_approx(boss.trip_timer, 1.85) and is_equal_approx(boss.state_timer, 1.85),
		"Punishing kneeling Boss deals HP damage without shortening 1.85s stagger window")

	# Once 1.85s kneel ends, normal passive torso contact damage resumes:
	boss._tick_timers(1.90)
	boss._update_recover(1.90)
	boss.contact_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	player.hurt_timer = 0.0
	boss._on_body_entered(player)
	_check(player.hp == 2, "Passive Boss torso contact damage resumes cleanly after 1.85s kneel expires")
	RETIRE.retire_tree(boss)
	boss.queue_free()

	# 1C. Salt crest: 3-hit beam finisher (+0.15), dash flash-jab (+0.15 + salt_mark),
	#     Salt heal resonance detonation (+0.22), and offensive tools (tri_pin / shard +0.22) -> 1.85s kneel!
	player.set_physics_process(true)
	await _reset_player_for_crest(player, "salt", Vector2(400.0, 340.0), {"heal_cost": 50, "heal_duration": 0.35})
	var salt_boss := _spawn_boss(host, "saltwhite_contract_judge", Vector2(510.0, 300.0), 160)
	player.set_physics_process(false)
	player.global_position = Vector2(440.0, 340.0)
	player.dash_timer = 0.10
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT, true)
	_check(is_equal_approx(salt_boss.boss_stagger_meter, 0.15) and salt_boss.salt_mark_timer > 0.0,
		"Salt dash flash-jab injects +0.15 Boss stagger and applies salt_mark")

	# Salt paid heal completion detonates salt_mark on Boss and injects +0.22 stagger (-> 0.37):
	player.set_physics_process(true)
	player.global_position = Vector2(400.0, 340.0)
	player.velocity = Vector2.ZERO
	await _frames(3)
	player.hp = player.max_hp - 1
	player.energy = 90
	_check(player._try_heal(), "Salt starts paid heal within 240px of marked Boss")
	for _tick in range(32):
		await _frames(1)
		if player.heal_timer <= 0.0:
			break
	_check(is_equal_approx(salt_boss.boss_stagger_meter, 0.37),
		"Salt heal resonance detonation injects +0.22 Boss stagger (0.15 -> 0.37)")

	# Offensive tool tri_pin (3-pin fan shares receipt -> exactly +0.22 per cast, -> 0.59):
	player._reset_traversal_state()
	player.global_position = Vector2(410.0, 340.0)
	player.facing = 1
	_check(player.cast_tool({"id": "tri_pin", "kind": "projectile", "damage": 1, "range": 520.0, "duration": 0.9}),
		"Salt casts tri_pin offensive tool")
	await _frames(8)
	_check(is_equal_approx(salt_boss.boss_stagger_meter, 0.59),
		"tri_pin offensive tool fan injects +0.22 Boss stagger once per cast (0.37 -> 0.59)")

	# Ranged thread skill needle (+0.22 -> 0.81) + Salt 3rd-hit finisher (+0.15) + poke (+0.085) -> 1.85s kneel!
	player._reset_traversal_state()
	player.energy = 100
	player.skill_cooldown = 0.0
	player.configure_selected_skill({"id": "needle", "kind": "ranged", "energy_cost": 20, "damage": 2, "range": 420.0, "windup": 0.08, "active": 0.14, "recovery": 0.14})
	_check(player.cast_selected_skill(), "Salt casts ranged needle skill")
	await _frames(14)
	_check(is_equal_approx(salt_boss.boss_stagger_meter, 0.81), "Ranged needle skill injects +0.22 Boss stagger (0.81)")
	player.set_physics_process(false)
	player._reset_traversal_state()
	player.global_position = Vector2(430.0, 340.0)
	player.combo_step = 1
	player.combo_window_timer = 0.40
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT, true)
	_check(is_equal_approx(salt_boss.boss_stagger_meter, 0.96), "Salt 3rd-hit beam finisher injects +0.15 Boss stagger (0.96)")
	player.global_position = Vector2(450.0, 340.0)
	player.combo_window_timer = 0.0
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT, true)
	_check(salt_boss.state == "recover" and is_equal_approx(salt_boss.trip_timer, 1.85),
		"Salt crest combo + skill + tool kneels Boss for 1.85s")
	RETIRE.retire_tree(salt_boss)
	salt_boss.queue_free()

	# 1D. Bell crest + Active Blade Clash (+0.45) + Bell Guard Parry (+0.55) -> 1.85s kneel!
	player.set_physics_process(true)
	await _reset_player_for_crest(player, "bell", Vector2(430.0, 340.0))
	player.set_physics_process(false)
	var bell_boss := _spawn_boss(host, "sunken_hammer_smith", Vector2(500.0, 300.0), 160)
	player.global_position = Vector2(435.0, 340.0)
	player.bell_pressure = 0
	_execute_melee_strike(player, &"attack_1", Vector2.RIGHT, true)
	_check(is_equal_approx(bell_boss.boss_stagger_meter, 0.135),
		"Bell wide heavy cleave retains superior +0.135 base stagger even at 0 bell_pressure")
	bell_boss.boss_stagger_meter = 0.0

	# Blade Clash (+0.45) + Bell Guard Perfect Parry (+0.55) = 1.00 -> immediate 1.85s Boss kneel!
	bell_boss.direction = -1
	bell_boss.attack_direction = -1
	bell_boss.state = "active"
	bell_boss.attack_execution_serial = 101
	bell_boss.active_attack = {"id": "boss_shears_close", "type": "melee", "damage": 1, "blockable": true, "range": 100.0}
	player.global_position = Vector2(445.0, 340.0)
	player.facing = 1
	player.current_attack = &"attack_2"
	player.current_attack_direction = Vector2.RIGHT
	player.attack_duration = 0.30
	player.attack_timer = 0.18
	player.hit_targets.clear()
	player.attack_shape.disabled = false
	bell_boss.take_hit(2, 1)
	player.attack_timer = 0.0
	player.attack_shape.disabled = true
	_check(is_equal_approx(bell_boss.boss_stagger_meter, 0.45), "Active blade clash injects +0.45 Boss stagger")

	bell_boss.state = "active"
	bell_boss.attack_execution_serial = 102
	bell_boss.attack_has_hit = false
	bell_boss.active_attack = {"id": "boss_shears_close", "type": "melee", "damage": 1, "blockable": true, "range": 100.0}
	player.global_position = Vector2(470.0, 340.0)
	player.facing = 1
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.guard_initial_duration = 0.42
	player.guard_timer = 0.40
	player.guard_refunded = false
	ENEMY_ATTACK_PHASES.try_damage_player(bell_boss, bell_boss.active_attack, bell_boss.global_position)
	_check(bell_boss.state == "recover" and is_equal_approx(bell_boss.trip_timer, 1.85),
		"Blade clash (+0.45) + perfect bell_guard (+0.55) kneels Boss for 1.85s")
	player.guard_timer = 0.0
	player.hurt_timer = 0.0
	RETIRE.retire_tree(bell_boss)
	bell_boss.queue_free()


func _test_poise_idle_decay_and_harpoon(host: ArenaHost, player: CharacterBody2D) -> void:
	var boss := _spawn_boss(host, "broken_string_gardener", Vector2(520.0, 300.0), 120)
	boss.apply_stagger(0.50)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.50), "Boss stagger meter initialized to 0.50")

	# Within 4.2s without hits, meter holds steady without decaying:
	boss._tick_timers(2.0)
	boss._tick_timers(2.1)
	_check(is_equal_approx(boss.boss_stagger_meter, 0.50),
		"Boss stagger meter holds steady without decay during <= 4.2s dodging window")

	# Past 4.2s (4.1s + 1.1s = 5.2s -> 1.0s over 4.2s), decays smoothly at 0.18/s -> 0.32:
	boss._tick_timers(1.1)
	_check(absf(boss.boss_stagger_meter - 0.32) <= 0.002,
		"After >4.2s without hits/stagger, boss_stagger_meter decays smoothly at 0.18/s (got %.3f)" % boss.boss_stagger_meter)

	# Landing a combat harpoon strike (+0.15) resets idle decay timer and adds +0.15:
	player.set_physics_process(false)
	player.attack_timer = 0.0
	player.grapple_recovery_timer = 0.14
	boss.take_hit(1, 1)
	player.grapple_recovery_timer = 0.0
	_check(absf(boss.boss_stagger_meter - 0.47) <= 0.002 and is_equal_approx(boss.boss_stagger_idle_timer, 0.0),
		"Combat harpoon hit injects +0.15 Boss stagger and resets 4.2s decay timer")
	RETIRE.retire_tree(boss)
	boss.queue_free()


func _test_heavy_damage_audio_and_telegraph_cues(host: ArenaHost, player: CharacterBody2D) -> void:
	player.set_physics_process(false)
	player.difficulty_damage_bonus = 0
	player.apply_build_stats({"crest_id": "crimson", "damage_taken_mult": 1.0})
	player.hp = 5
	player.max_hp = 5
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.guard_timer = 0.0

	var boss := _spawn_boss(host, "silent_crown_core", Vector2(500.0, 300.0), 125)
	boss.direction = -1
	boss.attack_direction = -1
	player.global_position = Vector2(440.0, 340.0)

	# 2A. 1-mask light Boss move -> boss_windup_light + weapon glint + 1 HP damage:
	boss.played_sfx_keys.clear()
	var light_melee := {"id": "boss_key_cleave", "type": "melee", "damage": 1, "blockable": true, "windup": 0.65, "active": 0.28, "recover": 0.80, "hit_width": 140.0, "hit_height": 90.0, "offset": 56.0}
	boss._begin_attack(light_melee)
	_check(boss.played_sfx_keys.has("boss_windup_light") and not boss.played_sfx_keys.has("boss_windup_lethal"),
		"1-damage standard Boss move plays boss_windup_light")
	var glint := boss.get_node_or_null("BossWeaponGlint")
	_check(glint != null and glint.is_in_group(VISUAL_POLICY.SECONDARY_GROUP),
		"Blockable Boss melee windup mounts platinum BossWeaponGlint in SECONDARY_GROUP")
	if glint != null:
		glint._process(0.18)
		glint.queue_redraw()
	boss._update_windup(0.66)
	_check(glint == null or glint.is_queued_for_deletion(),
		"BossWeaponGlint cleans up automatically as soon as windup releases into active")
	ENEMY_ATTACK_PHASES.try_damage_player(boss, boss.active_attack, boss.global_position)
	_check(player.hp == 4, "1-damage Boss melee strike deducts 1 HP")

	# 2B. 2-mask heavy Boss move ("damage": 2) -> boss_windup_lethal + 2 HP damage + interrupt cleanup:
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	boss.played_sfx_keys.clear()
	var heavy_melee := {"id": "boss_key_cleave", "type": "melee", "damage": 2, "telegraph_tier": "lethal", "blockable": true, "windup": 0.72, "active": 0.30, "recover": 0.90, "hit_width": 140.0, "hit_height": 90.0, "offset": 56.0}
	boss._begin_attack(heavy_melee)
	_check(boss.played_sfx_keys.has("boss_windup_lethal"),
		"2-damage / lethal Boss windup activates boss_windup_lethal warning audio")
	var lethal_glint := boss.get_node_or_null("BossWeaponGlint")
	_check(lethal_glint != null and bool(lethal_glint.get("lethal")),
		"2-damage blockable Boss windup marks BossWeaponGlint with lethal accent")
	# Interrupt with stagger -> glint cleaned up immediately:
	boss.boss_stagger_cooldown = 0.0
	boss.boss_stagger_meter = 0.0
	boss.apply_stagger(1.0)
	_check(lethal_glint == null or lethal_glint.is_queued_for_deletion(),
		"Boss stagger interrupt immediately clears BossWeaponGlint with zero leak")

	# Re-run heavy 2-damage strike and verify 2-mask HP deduction (including shared body-strike lunge):
	boss.reset_for_respawn()
	boss.position = Vector2(500.0, 300.0)
	boss.direction = -1
	boss.attack_direction = -1
	boss.played_sfx_keys.clear()
	var heavy_implicit := {"id": "boss_key_lunge", "type": "lunge", "damage": 2, "blockable": false, "windup": 0.75, "active": 0.32, "recover": 0.95, "hit_width": 140.0, "hit_height": 90.0, "offset": 56.0}
	boss._begin_attack(heavy_implicit)
	_check(boss.played_sfx_keys.has("boss_windup_lethal"),
		"is_boss with damage >= 2 activates boss_windup_lethal even without explicit telegraph_tier")
	var unblockable_cue := boss.get_node_or_null("UnblockablePresentation")
	_check(unblockable_cue != null and not unblockable_cue._effects.is_empty(),
		"Unblockable heavy Boss attack mounts UnblockablePresentation")
	if unblockable_cue != null and not unblockable_cue._effects.is_empty():
		var trace: Node2D = unblockable_cue._effects[0]
		_check(String(trace.get("visual_style")) == "silk_starburst" and bool(trace.get("lethal")),
			"ActionTrace uses crimson-gold silk_starburst style instead of legacy UI X lines")
		_check(trace.global_position.x < boss.global_position.x - 10.0,
			"Silk-flame starburst anchors forward toward Boss weapon/chest facing")
		trace._process(0.10)
		trace.queue_redraw()
	boss._update_windup(0.76)
	player.hp = 5
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	player.enemy_contact_guard_timer = 0.0
	player.arrival_guard_timer = 0.0
	boss.contact_timer = 0.0
	boss._on_body_entered(player)
	_check(player.hp == 3, "2-damage Boss lunge deducts 2 HP even when shared body-strike contact resolves first")

	# Non-boss explicit telegraph_tier == "lethal" also triggers boss_windup_lethal:
	var elite_foe := RecordingEnemy.new()
	elite_foe.position = Vector2(700.0, 300.0)
	elite_foe.configure({"id": "lethal_foe_probe", "kind": "gear_sentinel", "hp": 10}, "", false, {})
	host.add_child(elite_foe)
	elite_foe.set_physics_process(false)
	elite_foe._begin_attack({"id": "sentinel_exec", "type": "melee", "damage": 2, "telegraph_tier": "lethal", "windup": 0.60, "active": 0.22, "recover": 0.55})
	_check(elite_foe.played_sfx_keys.has("boss_windup_lethal"),
		"Explicit telegraph_tier == 'lethal' triggers boss_windup_lethal on non-boss attacks too")

	RETIRE.retire_tree(elite_foe)
	elite_foe.queue_free()
	RETIRE.retire_tree(boss)
	boss.queue_free()


func _test_chain_cancel_ratio_and_full_recovery_redline(host: ArenaHost, player: CharacterBody2D) -> void:
	var boss := _spawn_boss(host, "rust_crown_guardian", Vector2(500.0, 300.0), 120)
	player.set_physics_process(false)
	player.global_position = Vector2(610.0, 340.0)
	var brain: Node = boss.boss_brain
	brain.target = player
	brain.sensed = {"position": player.global_position, "action": "idle"}

	var scythe_id := "boss_moss_scythe"
	var stamp_id := "boss_moss_stamp"
	var scythe_recover := 0.76
	for cmd: Dictionary in boss.ai_commands:
		if String(cmd.get("id", "")) == scythe_id:
			scythe_recover = float(cmd.get("recover", 0.76))

	# 3A. RED LINE: Leaf WITHOUT chain_cancel_ratio MUST wait for 100% full recovery!
	var plain_leaf := ACTION_SCRIPT.new()
	plain_leaf.specification = {"moves": [scythe_id]}
	plain_leaf.before_run(boss, brain.tree.blackboard)
	_check(plain_leaf.tick(boss, brain.tree.blackboard) == BeehaveNode.RUNNING,
		"Plain attack leaf without chain_cancel_ratio starts RUNNING")
	boss._update_windup(float(boss.active_attack.windup) + 0.01)
	boss._update_active(float(boss.active_attack.active) + 0.01)
	_check(boss.state == "recover", "Boss enters recover after plain attack active phase")
	boss._update_recover(scythe_recover * 0.35)
	_check(plain_leaf.tick(boss, brain.tree.blackboard) == BeehaveNode.RUNNING,
		"Plain leaf without chain_cancel_ratio stays RUNNING at 35% recovery")
	boss._update_recover(scythe_recover * 0.60)
	_check(plain_leaf.tick(boss, brain.tree.blackboard) == BeehaveNode.RUNNING,
		"Plain leaf without chain_cancel_ratio stays RUNNING at 95% recovery")
	var saved_cmds: Array = boss.ai_commands
	boss.ai_commands = []
	boss._update_recover(scythe_recover * 0.10)
	_check(plain_leaf.tick(boss, brain.tree.blackboard) == BeehaveNode.SUCCESS,
		"Plain leaf completes SUCCESS only after 100% full recovery finishes")
	boss.ai_commands = saved_cmds
	plain_leaf.free()

	# 3B. Live Beehave Sequence WITH chain_cancel_ratio: 0.28 seamlessly chains scythe -> stamp early in recovery!
	boss.reset_for_respawn()
	boss.position = Vector2(500.0, 300.0)
	var custom_kit := {
		"reaction_seconds": 0.05,
		"close_range": 240.0,
		"approach_range": 170.0,
		"branches": [
			{
				"id": "scythe_into_stamp_chain",
				"when": "always",
				"opening": [scythe_id],
				"steps": [
					{"task": "attack", "moves": [scythe_id], "chain_cancel_ratio": 0.28},
					{"task": "attack", "moves": [stamp_id]},
					{"task": "settle", "duration": 0.90},
				],
			},
		],
	}
	var saved_catalog_entry: Dictionary = BRAIN_SCRIPT.catalog.bosses["rust_crown_guardian"]
	BRAIN_SCRIPT.catalog.bosses["rust_crown_guardian"] = custom_kit
	boss.boss_brain.free()
	boss.boss_brain = null
	boss._ensure_boss_brain()
	brain = boss.boss_brain

	var saw_scythe := false
	var saw_stamp := false
	var remaining_recover_at_cancel := -1.0
	var prev_serial: int = boss.attack_execution_serial
	var last_recover_timer := 0.0
	for _tick in range(180):
		if boss.state == "recover":
			last_recover_timer = boss.state_timer
		boss._physics_process(1.0 / 60.0)
		if boss.attack_execution_serial != prev_serial:
			prev_serial = boss.attack_execution_serial
			if boss.last_attack_id == scythe_id:
				saw_scythe = true
			elif boss.last_attack_id == stamp_id and saw_scythe:
				saw_stamp = true
				remaining_recover_at_cancel = last_recover_timer
				break
	BRAIN_SCRIPT.catalog.bosses["rust_crown_guardian"] = saved_catalog_entry
	_check(saw_scythe and saw_stamp,
		"Live Beehave sequence with chain_cancel_ratio=0.28 seamlessly chains scythe -> stamp")
	_check(remaining_recover_at_cancel >= scythe_recover * 0.65 and remaining_recover_at_cancel <= scythe_recover * 0.75,
		"chain_cancel_ratio=0.28 cancels recovery right around 28%% elapsed (remaining=%.3fs of %.3fs)" % [remaining_recover_at_cancel, scythe_recover])

	RETIRE.retire_tree(boss)
	boss.queue_free()


func _test_air_heal_and_phase_three_support(host: ArenaHost, player: CharacterBody2D) -> void:
	# 4A. when == "air_heal" distinguishes grounded Silk Bind vs midair hover Silk Bind:
	var saved_crown_kit: Dictionary = BRAIN_SCRIPT.catalog.bosses["silent_crown_core"]
	var crown_test_kit := {
		"reaction_seconds": 0.08,
		"close_range": 260.0,
		"approach_range": 180.0,
		"branches": [
			{
				"id": "anti_air_heal_punish",
				"when": "air_heal",
				"opening": ["boss_key_return"],
				"steps": [{"task": "attack", "moves": ["boss_key_return"]}],
			},
			{
				"id": "crown_gate_opening",
				"phase": 2,
				"first_attack_in_phase": true,
				"when": "always",
				"opening": ["boss_key_gate"],
				"steps": [{"task": "attack", "moves": ["boss_key_gate"]}],
			},
			{
				"id": "crown_collapse_opening",
				"phase": 3,
				"first_attack_in_phase": true,
				"when": "always",
				"opening": ["boss_key_cleave"],
				"steps": [{"task": "attack", "moves": ["boss_key_cleave"]}],
			},
			{
				"id": "crown_phase_three_combo",
				"phase": 3,
				"when": "always",
				"opening": ["boss_key_return"],
				"steps": [{"task": "attack", "moves": ["boss_key_return"]}],
			},
			{
				"id": "crown_neutral",
				"when": "always",
				"opening": ["boss_key_cleave"],
				"steps": [{"task": "attack", "moves": ["boss_key_cleave"]}],
			},
		],
	}
	BRAIN_SCRIPT.catalog.bosses["silent_crown_core"] = crown_test_kit
	var crown := _spawn_boss(host, "silent_crown_core", Vector2(500.0, 300.0), 120, {
		"phase_threshold": 0.66,
		"phase_name": "第二乐章 · 百钥齐鸣",
		"phase_three_threshold": 0.33,
		"phase_three_name": "第三乐章 · 寂冠崩解",
	})
	var brain: Node = crown.boss_brain

	# Grounded heal -> does NOT match air_heal:
	player.set_physics_process(true)
	await _reset_player_for_crest(player, "crimson", Vector2(640.0, 340.0))
	player.hp = player.max_hp - 1
	player.energy = 100
	_check(player.is_on_floor() and player._try_heal(), "Grounded Crimson heal starts on floor")
	crown.last_player_command = crown._read_player_command(player)
	brain.observe(0.01, player)
	brain.observe(0.10, player)
	_check(not brain.response_matches("air_heal") and not brain.intent_allowed("anti_air_heal_punish"),
		"Grounded Silk Bind does NOT falsely trigger when == 'air_heal'")
	player._interrupt_heal()

	# Midair Crimson hover Silk Bind -> DOES match air_heal and triggers anti_air_heal_punish!
	player.global_position = Vector2(640.0, 230.0)
	player.velocity = Vector2(0.0, 30.0)
	await _frames(1)
	player.hp = player.max_hp - 1
	player.energy = 100
	player.heal_cooldown = 0.0
	_check(not player.is_on_floor() and player._try_heal(), "Airborne Crimson hover Silk Bind starts midair")
	crown.last_player_command = crown._read_player_command(player)
	brain.observe(0.01, player)
	brain.observe(0.10, player)
	_check(brain.response_matches("air_heal") and brain.intent_allowed("anti_air_heal_punish"),
		"Airborne Crimson hover Silk Bind matches when == 'air_heal' and unlocks anti-air punish branch")
	player._interrupt_heal()
	player.set_physics_process(false)
	player.global_position = Vector2(640.0, 340.0)
	player.velocity = Vector2.ZERO

	# 4B. Phase 2 (<= 66% HP) and Phase 3 (<= 33% HP) transitions + committed_phases opener isolation:
	host.toasts.clear()
	crown.reset_for_respawn()
	crown.position = Vector2(500.0, 300.0)
	crown.hp = 60 # 50% HP: <= 0.66, > 0.33 -> Phase 2 only!
	var serial_before: int = crown.attack_execution_serial
	for _tick in range(180):
		crown._physics_process(1.0 / 60.0)
		if crown.attack_execution_serial != serial_before:
			break
	_check(crown.battle_phase == 2 and host.toasts.has("第二乐章 · 百钥齐鸣"),
		"50% HP enters Phase 2 with phase_name toast without skipping to Phase 3")
	_check(crown.last_attack_id == "boss_key_gate" and brain.committed_phases.has(2) and not brain.committed_phases.has(3),
		"Phase 2 executes its one-shot opener and leaves Phase 3 uncommitted")
	_check(not brain.intent_allowed("crown_collapse_opening") and not brain.intent_allowed("crown_phase_three_combo"),
		"Phase 3 branches stay strictly locked while battle_phase == 2")

	# Drop to 30% HP (36 / 120 <= 0.33) -> transitions to battle_phase == 3!
	crown.cooldowns.clear()
	crown.snare_timer = 2.0
	crown.knockback_velocity = 180.0
	crown.hp = 36
	crown._check_boss_phase_transition()
	_check(crown.battle_phase == 3 and is_equal_approx(crown.phase_pause, 0.9) and crown.snare_timer == 0.0 and crown.knockback_velocity == 0.0,
		"<= phase_three_threshold transitions Boss into battle_phase=3 with 0.9s pause and state cleanup")
	_check(host.toasts.has("第三乐章 · 寂冠崩解"),
		"Phase 3 transition emits phase_three_name toast")

	serial_before = crown.attack_execution_serial
	for _tick in range(180):
		crown._physics_process(1.0 / 60.0)
		if crown.attack_execution_serial != serial_before:
			break
	_check(crown.last_attack_id == "boss_key_cleave" and brain.last_branch == "crown_collapse_opening" and brain.committed_phases.has(3),
		"Phase 3 fires its own one-shot Phase 3 opener without re-triggering Phase 2 opener")
	_check(not brain.intent_allowed("crown_collapse_opening") and not brain.intent_allowed("crown_gate_opening"),
		"Both Phase 2 and Phase 3 one-shot openers stay consumed after execution")
	crown.cooldowns.clear()
	brain.reset_plan(false)
	brain.target = player
	brain.sensed = {"position": player.global_position, "action": "idle"}
	_check(brain.intent_allowed("crown_phase_three_combo"),
		"Ordinary Phase 3 branches remain unlocked throughout battle_phase == 3")

	BRAIN_SCRIPT.catalog.bosses["silent_crown_core"] = saved_crown_kit
	RETIRE.retire_tree(crown)
	crown.queue_free()


func _test_dynamic_boss_overhaul_controller_hook(host: ArenaHost) -> void:
	var hook_path := "res://scripts/boss_overhaul_rust_crown_guardian.gd"
	var dyn_script := GDScript.new()
	dyn_script.source_code = """extends Node2D
var events: Array[String] = []
var bound_boss: Node = null

func setup(boss: Node) -> void:
	bound_boss = boss
	events.append("setup:" + String(boss.kind))

func on_attack_started(command: Dictionary) -> void:
	events.append("attack:" + String(command.get("id", "")))

func on_phase_changed(new_phase: int) -> void:
	events.append("phase:" + str(new_phase))

func on_hit_taken(amount: int, hit_dir: int) -> void:
	events.append("hit:%d:%d" % [amount, hit_dir])

func on_reset() -> void:
	events.append("reset")
"""
	_check(dyn_script.reload() == OK, "Dynamic BossOverhaulController probe script compiles cleanly")
	dyn_script.take_over_path(hook_path)

	var boss := _spawn_boss(host, "rust_crown_guardian", Vector2(500.0, 300.0), 100, {
		"phase_threshold": 0.60,
		"phase_three_threshold": 0.30,
	})
	var ctrl := boss.get_node_or_null("BossOverhaulController")
	_check(ctrl != null and ctrl.get("bound_boss") == boss,
		"EnemyActor._ready automatically mounts BossOverhaulController and calls setup(self)")

	# Idempotency check: repeated _ensure_boss_overhaul_controller calls never duplicate node or re-run setup:
	var ctrl_again: Node = boss._ensure_boss_overhaul_controller()
	var count_controllers := 0
	for child in boss.get_children():
		if child.name == "BossOverhaulController":
			count_controllers += 1
	_check(ctrl_again == ctrl and count_controllers == 1,
		"BossOverhaulController mounting is strictly idempotent")

	boss._begin_attack(boss.ai_commands[0])
	boss.take_hit(45, -1) # 100 -> 55 (<= 60% -> Phase 2 on check)
	boss._check_boss_phase_transition()
	boss.phase_pause = 0.0
	boss.take_hit(30, 1) # 55 -> 25 (<= 30% -> Phase 3 on check)
	boss._check_boss_phase_transition()
	boss.reset_for_respawn()

	var recorded: Array = ctrl.get("events") if ctrl != null else []
	var expected := [
		"setup:rust_crown_guardian",
		"attack:" + String(boss.ai_commands[0].get("id", "")),
		"hit:45:-1",
		"phase:2",
		"hit:30:1",
		"phase:3",
		"reset",
	]
	_check(recorded == expected,
		"BossOverhaulController receives setup / on_attack_started / on_hit_taken / on_phase_changed(2,3) / on_reset in exact order (got %s)" % [recorded])

	dyn_script.take_over_path("")
	RETIRE.retire_tree(boss)
	boss.queue_free()
