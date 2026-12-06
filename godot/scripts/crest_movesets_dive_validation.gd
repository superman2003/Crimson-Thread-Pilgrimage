extends SceneTree
## Wave A — R6-2 validation suite:
## 1) Three true crest movesets (Crimson Hunter, Bell Reaper, Salt Scholar/Wanderer)
## 2) 43° four-phase diagonal dive-slash state machine, un-penalized crimson down-reach (>= +74px),
##    0.26s contact guard, and 4-frame vault full cancel (double-jump / dash / re-attack)
## 3) Front-guard deflect horizontal recoil (-hit_dir * 185 px/s, zero downward pogo) & attack_2 frame-0 windup SFX
## 4) 100ms Time.get_ticks_usec() wall-clock input buffer (hitstop-immune, relaxed skill_1 + C01 lock, buffered heal, lightweight probe safety)

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const INPUT_BUFFER := preload("res://scripts/player_input_buffer.gd")
const HAZARD_POGO := preload("res://scripts/hazard_pogo.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const ACTIONS := [
	"move_left", "move_right", "aim_up", "aim_down",
	"jump", "dash", "attack", "hook", "skill_1", "bell_guard", "heal"
]

class RecordingPlayer extends "res://scripts/player_controller.gd":
	var sfx_events: Array[Dictionary] = []
	func _should_play_sfx() -> bool:
		return true
	func _play_sfx_voice(audio_key: String, volume_db: float = -5.0, pitch_scale: float = 1.0, voice_key: String = "", voice_priority: int = 1) -> Node:
		var voice := super._play_sfx_voice(audio_key, volume_db, pitch_scale, voice_key, voice_priority)
		sfx_events.append({
			"key": audio_key,
			"volume": volume_db,
			"pitch": pitch_scale,
			"voice_key": voice_key,
			"elapsed": attack_duration - attack_timer,
			"struck": attack_vfx_started,
		})
		return voice

class LightweightBufferProbe extends Node:
	var SFX := {"attack_v1": "res://__missing_probe_v1.ogg"}
	var attack_sample_index := 0
	var played_keys: Array[String] = []
	func _play_sfx(key: String, _db: float, _pitch: float, _vkey: String) -> void:
		played_keys.append(key)

class PogoBellTarget extends Node2D:
	var hits := 0
	func get_pogo_surface_rect() -> Rect2:
		return Rect2(global_position - Vector2(30.0, 28.0), Vector2(60.0, 56.0))
	func on_pogo_struck(_player: Node, _contact: Vector2) -> void:
		hits += 1

class FragileFloorProbe extends Node2D:
	var broken := false
	func receive_ability_action(ability_id: String, _origin: Vector2, _dir: Vector2) -> void:
		if ability_id == "thorn_downstrike":
			broken = true

var checks := 0
var failures: Array[String] = []
var arena: Node2D = null
var player: RecordingPlayer = null


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)


func _frames(count: int) -> void:
	for _i in range(count):
		await physics_frame


func _until(cond: Callable, limit: int = 45, held: Array[String] = []) -> bool:
	for _i in range(limit):
		for h in held:
			if not Input.is_action_pressed(h):
				Input.action_press(h)
		if bool(cond.call()):
			return true
		await _frames(1)
	return bool(cond.call())


func _tap_until(action: String, cond: Callable, limit: int = 6, held: Array[String] = []) -> bool:
	Input.action_press(action)
	for _i in range(limit):
		for h in held:
			if not Input.is_action_pressed(h):
				Input.action_press(h)
		if not Input.is_action_pressed(action):
			Input.action_press(action)
		if bool(cond.call()):
			Input.action_release(action)
			return true
		await _frames(1)
	var ok := bool(cond.call())
	Input.action_release(action)
	return ok


func _release_all() -> void:
	for act in ACTIONS:
		Input.action_release(act)


func _reset_player(crest: String = "crimson", extra_stats: Dictionary = {}, pos: Vector2 = Vector2(300.0, 300.0)) -> void:
	_release_all()
	Engine.time_scale = 1.0
	var stats := {"crest_id": crest, "mechanism_unlocked": true, "crimson_repaired": true}
	stats.merge(extra_stats, true)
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
	player.thorn_downstrike_unlocked = false
	player.energy = player.max_energy
	player.hp = player.max_hp
	player.dash_cooldown = 0.0
	player.skill_cooldown = 0.0
	player.heal_cooldown = 0.0
	player.guard_cooldown = 0.0
	player.hurt_timer = 0.0
	player.attack_cancel_lock = 0.0
	player.attack_pogo_paid = false
	await _frames(5)
	player.sfx_events.clear()


func _spawn_enemy(pos: Vector2, health: int = 30) -> Area2D:
	var enemy := Area2D.new()
	enemy.set_script(ENEMY_SCRIPT)
	enemy.global_position = pos
	enemy.configure({"id": "r6_probe_" + str(checks), "kind": "moss_larva", "hp": health, "damage": 1, "patrol": 0}, "", false, {})
	arena.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.contact_timer = 999.0
	return enemy


func _static_floor(center: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = 17
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	arena.add_child(body)
	return body


func _run() -> void:
	arena = Node2D.new()
	root.add_child(arena)
	_static_floor(Vector2(1000.0, 322.0), Vector2(4000.0, 44.0))
	var inst := PLAYER_SCENE.instantiate() as CharacterBody2D
	inst.set_script(RecordingPlayer)
	player = inst as RecordingPlayer
	arena.add_child(player)
	player.feel = null
	for act in ACTIONS:
		if InputMap.has_action(act):
			InputMap.action_erase_events(act)
	await _reset_player("crimson")
	_check(player.is_on_floor(), "R6-2 validation arena settles player on StaticBody2D floor")

	await _verify_crimson_moveset()
	await _verify_43_deg_dive_and_cleave_guard()
	await _verify_bell_moveset_and_afterglow()
	await _verify_salt_moveset_and_detonation()
	await _verify_front_guard_recoil_and_windup_sfx()
	await _verify_wallclock_buffer_and_probes()

	_release_all()
	Engine.time_scale = 1.0
	player.sfx_events.clear()
	AUDIO_RETIREMENT.retire_tree(arena)
	arena.queue_free()
	await _frames(3)
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	_check(await AUDIO_RETIREMENT.drain(self), "R6-2 validation retires all audio streams cleanly")
	if failures.is_empty():
		print("CREST_MOVESETS_DIVE_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("CREST_MOVESETS_DIVE_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _verify_crimson_moveset() -> void:
	# 1a. Crimson (reach=0.80) downward reach un-penalized (>= +74px below feet) while upslash keeps 0.80x.
	await _reset_player("crimson", {"attack_reach_mult": 0.80, "attack_speed_mult": 1.15, "pogo_bounce_mult": 1.2})
	player._start_attack(&"attack_1", false, Vector2.DOWN)
	var down_bottom: float = player._attack_center_offset().y + player._attack_size().y * 0.5
	_check(down_bottom >= 74.0, "Crimson (reach=0.80) downward hitbox reaches >= +74px below feet (got %.2f)" % down_bottom)
	player._start_attack(&"attack_1", false, Vector2.UP)
	_check(player._attack_size().is_equal_approx(Vector2(82.0, 120.0) * 0.80),
		"Crimson upward slash preserves authored 0.80x reach scaling")

	# 1b. Crimson 3-hit Needle Lunge Finisher (combo_step == 2 -> x1.28 range, forward micro-lunge, +1 finisher damage).
	await _reset_player("crimson", {"attack_reach_mult": 0.80, "attack_speed_mult": 1.15}, Vector2(240.0, 300.0))
	var dummy := _spawn_enemy(Vector2(290.0, 260.0), 30)
	await _frames(2)
	var ranges: Array[float] = []
	var dealt_per_hit: Array[int] = []
	var start_x_hit3 := 0.0
	var end_x_hit3 := 0.0
	for beat in range(3):
		var hp_before: int = dummy.hp
		if beat == 2:
			# Reposition dummy further out so the x1.28 finisher + lunge pierces cleanly.
			player.global_position = Vector2(240.0, 300.0)
			player.velocity = Vector2.ZERO
			dummy.global_position = Vector2(318.0, 260.0)
			await _frames(1)
			start_x_hit3 = player.global_position.x
		await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
		ranges.append(player.attack_range)
		await _until(func() -> bool: return player.attack_timer <= 0.0, 26)
		if beat == 2:
			end_x_hit3 = player.global_position.x
		dealt_per_hit.append(hp_before - dummy.hp)
		await _frames(1)
	_check(is_equal_approx(ranges[0], 86.0 * 0.80) and is_equal_approx(ranges[1], 86.0 * 0.80),
		"Crimson combo hits 1 and 2 keep exact base reach")
	_check(is_equal_approx(ranges[2], 86.0 * 0.80 * 1.28),
		"Crimson combo 3rd hit (combo_step==2) scales reach by x1.28 (got %.2f)" % ranges[2])
	_check(end_x_hit3 > start_x_hit3 + 10.0,
		"Crimson Needle Lunge Finisher advances forward with micro-lunge")
	_check(dealt_per_hit == [1, 1, 2],
		"Crimson hits 1-2 deal 1 dmg and 3rd finisher deals +1 bonus dmg (2 total): %s" % [dealt_per_hit])
	dummy.queue_free()
	await _frames(2)

	# 1c. Crimson Dash-Slash (both mid-dash and swift_stepping): cuts dash into high-speed piercing slash.
	await _reset_player("crimson", {"attack_reach_mult": 0.80, "attack_speed_mult": 1.15}, Vector2(220.0, 300.0))
	var dash_foe := _spawn_enemy(Vector2(338.0, 260.0), 20)
	await _frames(2)
	await _tap_until("dash", func() -> bool: return player.dash_timer > 0.0, 6)
	_check(player.dash_timer > 0.0, "Crimson dash starts before dash_slash input")
	var foe_hp0: int = dash_foe.hp
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
	_check(player.dash_timer == 0.0 and CREST_MOVESETS.current_move_id(player) == &"crimson_dash_slash",
		"Pressing attack mid-dash immediately cuts dash into crimson_dash_slash")
	_check(player.velocity.x >= player.speed * 1.55 and player.enemy_contact_guard_timer >= 0.24,
		"Crimson dash_slash drives high-speed forward lunge with >=0.24s contact guard")
	await _until(func() -> bool: return player.attack_timer <= 0.0, 26)
	_check(dash_foe.hp == foe_hp0 - 2, "Crimson dash_slash lands piercing +1 bonus damage strike")

	# Also from swift_stepping:
	player.global_position = Vector2(220.0, 300.0)
	player.velocity = Vector2(player.speed * 1.22, 0.0)
	player.swift_stepping = true
	player.swift_step_release_grace = 0.06
	Input.action_press("move_right")
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6, ["move_right"])
	Input.action_release("move_right")
	_check(CREST_MOVESETS.current_move_id(player) == &"crimson_dash_slash" and not player.swift_stepping,
		"Pressing attack during swift_stepping also converts into crimson_dash_slash")
	dash_foe.queue_free()
	await _until(func() -> bool: return player.attack_timer <= 0.0, 26)


func _verify_43_deg_dive_and_cleave_guard() -> void:
	# 2a. Constant 43° vector (±0.731, 0.682) & constant velocity both WITHOUT and WITH thorn_downstrike_unlocked.
	for thorn_unlocked in [false, true]:
		await _reset_player("crimson", {"attack_reach_mult": 0.80, "pogo_bounce_mult": 1.2}, Vector2(220.0, 110.0))
		player.thorn_downstrike_unlocked = thorn_unlocked
		player.velocity = Vector2(0.0, 20.0)
		var fragile := FragileFloorProbe.new()
		fragile.global_position = Vector2(310.0, 205.0)
		fragile.add_to_group("fragile_terrain")
		arena.add_child(fragile)
		await _frames(2)
		Input.action_press("aim_down")
		Input.action_press("move_right")
		await _frames(2)
		var sampled_dir: Vector2 = player._read_attack_direction()
		_check(absf(sampled_dir.x - 0.7313537) < 0.002 and absf(sampled_dir.y - 0.6819984) < 0.002 and is_equal_approx(sampled_dir.length(), 1.0),
			"Airborne aim_down+right locks normalized 43° vector (0.731, 0.682) [thorn=%s]" % thorn_unlocked)
		await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6, ["aim_down", "move_right"])
		_check(player.enemy_contact_guard_timer >= 0.24 and player.can_ignore_enemy_contact(player.global_position + Vector2(30.0, 20.0)),
			"43° dive grants 0.26s torso enemy_contact_guard_timer on entry [thorn=%s]" % thorn_unlocked)
		var active_angles: Array[float] = []
		var active_speeds: Array[float] = []
		for _tick in range(12):
			if not Input.is_action_pressed("aim_down"):
				Input.action_press("aim_down")
			if not Input.is_action_pressed("move_right"):
				Input.action_press("move_right")
			await _frames(1)
			if CREST_MOVESETS.current_dive_phase(player) == &"active_dive":
				active_angles.append(rad_to_deg(atan2(player.velocity.y, absf(player.velocity.x))))
				active_speeds.append(player.velocity.length())
		Input.action_release("move_right")
		Input.action_release("aim_down")
		_check(active_angles.size() >= 3, "Observed multiple active_dive physics frames [thorn=%s]" % thorn_unlocked)
		var angle_ok := true
		for ang in active_angles:
			if absf(ang - 43.0) > 0.35:
				angle_ok = false
		_check(angle_ok and active_speeds.size() > 0 and is_equal_approx(active_speeds[0], CREST_MOVESETS.DIVE_SPEED),
			"Active 43° dive holds constant 43.0° angle and speed without mutating to 66° drop [thorn=%s]: %s" % [thorn_unlocked, active_angles])
		_check(fragile.broken == thorn_unlocked,
			"thorn_downstrike breaks fragile_terrain during 43° dive iff unlocked [thorn=%s]" % thorn_unlocked)
		fragile.queue_free()
		await _until(func() -> bool: return player.is_on_floor(), 60)

	# 2b. Bounce into Vault Backflip on enemy / pogo_bell / hazard_pogo + 4-frame full cancel (double_jump, dash, re-attack).
	for cancel_mode in ["double_jump", "dash", "re_attack"]:
		await _reset_player("crimson", {"attack_reach_mult": 0.80, "pogo_bounce_mult": 1.2}, Vector2(200.0, 96.0))
		player.air_jump_available = false
		player.dash_cooldown = 0.40
		player.velocity = Vector2(0.0, 40.0)
		var target_node: Node2D = null
		if cancel_mode == "double_jump":
			target_node = _spawn_enemy(Vector2(288.0, 186.0), 20)
		elif cancel_mode == "dash":
			var bell := PogoBellTarget.new()
			bell.global_position = Vector2(282.0, 176.0)
			bell.add_to_group("pogo_bell")
			arena.add_child(bell)
			target_node = bell
		else:
			var spikes := Area2D.new()
			spikes.global_position = Vector2(288.0, 192.0)
			HAZARD_POGO.mark(spikes, "spikes", Vector2(90.0, 32.0))
			arena.add_child(spikes)
			target_node = spikes
		await _frames(2)
		Input.action_press("aim_down")
		Input.action_press("move_right")
		await _frames(2)
		await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6, ["aim_down", "move_right"])
		var bounced := await _until(func() -> bool: return player.attack_pogo_paid, 16, ["aim_down", "move_right"])
		_check(bounced and is_equal_approx(player.velocity.y, player.downslash_bounce_velocity * 1.2),
			"43° dive bounce immediately zeroes downward dive lock and launches vault vy=%.1f [%s]" % [player.velocity.y, cancel_mode])
		_check(player.attack_shape.disabled and player.air_jump_available,
			"Dive bounce disables downward hitbox and refreshes air_jump_available [%s]" % cancel_mode)
		# Advance 4 physics frames -> full cancel window open (attack_timer == 0, attack_cancel_lock == 0, dash_cooldown == 0).
		await _frames(4)
		_check(player.attack_timer == 0.0 and player.attack_cancel_lock == 0.0 and player.dash_cooldown == 0.0,
			"4 frames after dive bounce, attack_timer, attack_cancel_lock, and dash_cooldown are all 0 [%s]" % cancel_mode)
		if cancel_mode == "double_jump":
			Input.action_release("move_right")
			Input.action_release("aim_down")
			await _tap_until("jump", func() -> bool: return not player.air_jump_available, 5)
			_check(not player.air_jump_available and player.velocity.y < -250.0,
				"4-frame vault opens double_jump cancel cleanly")
		elif cancel_mode == "dash":
			Input.action_release("aim_down")
			await _tap_until("dash", func() -> bool: return player.dash_timer > 0.0, 5, ["move_right"])
			Input.action_release("move_right")
			_check(player.dash_timer > 0.0, "4-frame vault opens air-dash cancel cleanly")
		else:
			var second_dive := await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 5, ["aim_down", "move_right"])
			Input.action_release("move_right")
			Input.action_release("aim_down")
			_check(second_dive and CREST_MOVESETS.current_move_id(player) == &"crimson_dive",
				"4-frame vault opens immediate re-attack / second 43° dive cancel cleanly")
		target_node.queue_free()
		await _until(func() -> bool: return player.is_on_floor(), 70)

	# 2c. cleave preserves enemy_contact_guard_timer = maxf(..., 0.22) instead of zeroing it, while keeping active-skill non-immunity.
	await _reset_player("crimson")
	player.enemy_contact_guard_timer = 0.0
	player.configure_selected_skill({"id": "cleave", "kind": "thrust", "energy_cost": 25, "damage": 3, "range": 115.0, "windup": 0.12, "active": 0.14, "recovery": 0.20})
	_check(player.cast_selected_skill(), "cleave skill starts for contact-guard check")
	_check(player.enemy_contact_guard_timer >= 0.22,
		"cleave assigns maxf(..., 0.22) to enemy_contact_guard_timer instead of wiping it to 0")
	_check(not player.can_ignore_enemy_contact(player.global_position + Vector2(40.0, 0.0)),
		"Active skill commitment still denies contact immunity while active_skill is non-empty")
	await _until(func() -> bool: return player.attack_timer <= 0.0, 40)


func _verify_bell_moveset_and_afterglow() -> void:
	# 3a. Bell Reaper Downsmash: orthogonal Vector2.DOWN even when holding horizontal, width >= 112px, +0.30 stagger on hit.
	await _reset_player("bell", {"attack_reach_mult": 1.25, "attack_speed_mult": 0.78, "pogo_bounce_mult": 0.75}, Vector2(260.0, 110.0))
	var reaper_foe := _spawn_enemy(Vector2(268.0, 198.0), 30)
	player.velocity = Vector2(0.0, 80.0)
	await _frames(2)
	Input.action_press("aim_down")
	Input.action_press("move_right")
	await _frames(2)
	_check(player._read_attack_direction() == Vector2.DOWN,
		"Bell airborne aim_down+right stays strictly orthogonal Vector2.DOWN (no diagonal drift)")
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6, ["aim_down", "move_right"])
	Input.action_release("move_right")
	Input.action_release("aim_down")
	_check(player._attack_size().x >= 112.0 and is_equal_approx(player._attack_center_offset().x, 0.0),
		"Bell Reaper Downsmash has wide centered hitbox >= 112px (got %.1fpx)" % player._attack_size().x)
	await _until(func() -> bool: return player.attack_pogo_paid, 18)
	_check(reaper_foe.trip_timer >= 0.29,
		"Bell Reaper Downsmash inflicts +0.30 stagger on hit target (trip_timer=%.2f)" % reaper_foe.trip_timer)
	reaper_foe.queue_free()
	await _until(func() -> bool: return player.is_on_floor() and player.attack_timer <= 0.0, 65)

	# 3b. Bell Dash Rising Slash: dash/sprint + attack -> wide sweeping slash + upward lift (vy <= -220).
	await _reset_player("bell", {"attack_reach_mult": 1.25, "attack_speed_mult": 0.78}, Vector2(220.0, 300.0))
	await _tap_until("dash", func() -> bool: return player.dash_timer > 0.0, 6)
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
	var launch_vy: float = player.velocity.y
	_check(CREST_MOVESETS.current_move_id(player) == &"bell_dash_rising_slash" and launch_vy <= -219.5 and not player.is_on_floor(),
		"Bell Dash Rising Slash launches wide uppercut with upward lift vy <= -220 (got %.1f)" % launch_vy)
	await _until(func() -> bool: return player.is_on_floor() and player.attack_timer <= 0.0, 65)

	# 3c. Bell 6.0s Reaper Silk-Harvest Afterglow: heal completion grants +4 extra energy per melee hit for 6.0s.
	await _reset_player("bell", {"heal_cost": 80, "heal_amount": 2, "heal_duration": 0.45, "energy_per_hit": 15}, Vector2(220.0, 300.0))
	await _until(func() -> bool: return player.is_on_floor(), 15)
	player.hp = player.max_hp - 2
	player.energy = 80
	_check(player._try_heal(), "Bell paid heal starts for Reaper Afterglow check")
	await _until(func() -> bool: return player.heal_timer <= 0.0, 40)
	_check(player.hp == player.max_hp and CREST_MOVESETS.bell_reaper_thread_remaining(player) > 5.8,
		"Completed Bell heal activates 6.0s Reaper Silk-Harvest state")
	var harvest_foe := _spawn_enemy(Vector2(290.0, 260.0), 40)
	await _frames(2)
	var e_before: int = player.energy
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
	await _until(func() -> bool: return player.attack_timer <= 0.0, 45)
	_check(player.energy == e_before + player.energy_per_hit + 4,
		"Melee hit during Bell Reaper Afterglow grants +4 bonus thread (%d -> %d)" % [e_before, player.energy])
	player._seal_tick(6.2)
	_check(is_equal_approx(CREST_MOVESETS.bell_reaper_thread_remaining(player), 0.0),
		"Bell Reaper Afterglow expires cleanly after 6.0s")
	var e_after_exp: int = player.energy
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
	await _until(func() -> bool: return player.attack_timer <= 0.0, 45)
	_check(player.energy == mini(player.max_energy, e_after_exp + player.energy_per_hit),
		"Melee hit after Bell Reaper Afterglow expiry returns to base energy_per_hit")
	harvest_foe.queue_free()
	await _frames(2)


func _verify_salt_moveset_and_detonation() -> void:
	# 4a. Salt 3rd-hit 140px narrow piercing needle beam + orthogonal 0.215s airborne down-thrust.
	await _reset_player("salt", {"attack_reach_mult": 1.5, "attack_speed_mult": 0.9}, Vector2(200.0, 300.0))
	var near_foe := _spawn_enemy(Vector2(290.0, 260.0), 20)
	var far_foe := _spawn_enemy(Vector2(380.0, 260.0), 20)
	await _frames(2)
	for beat in range(3):
		if beat == 2:
			player.global_position = Vector2(200.0, 300.0)
			player.velocity = Vector2.ZERO
			near_foe.global_position = Vector2(292.0, 260.0)
			far_foe.global_position = Vector2(376.0, 260.0)
			await _frames(1)
		var near_before: int = near_foe.hp
		var far_before: int = far_foe.hp
		await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
		if beat == 2:
			_check(CREST_MOVESETS.current_move_id(player) == &"salt_beam_finisher" and player.attack_range >= 140.0 and player.attack_height <= 52.0,
				"Salt 3rd hit extends >=140px narrow needle-beam hitbox (range=%.1f height=%.1f)" % [player.attack_range, player.attack_height])
		await _until(func() -> bool: return player.attack_timer <= 0.0, 28)
		if beat == 2:
			_check(near_foe.hp < near_before and far_foe.hp < far_before,
				"Salt 3rd-hit narrow needle beam pierces multiple lined-up enemies out to far range")
		await _frames(1)
	near_foe.queue_free()
	far_foe.queue_free()

	# Salt airborne orthogonal precision down-thrust:
	player.global_position = Vector2(260.0, 120.0)
	player.velocity = Vector2(0.0, 40.0)
	await _frames(2)
	Input.action_press("aim_down")
	Input.action_press("move_left")
	await _frames(2)
	_check(player._read_attack_direction() == Vector2.DOWN,
		"Salt airborne aim_down+left keeps crisp orthogonal Vector2.DOWN without diagonal drift")
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6, ["aim_down", "move_left"])
	Input.action_release("move_left")
	Input.action_release("aim_down")
	_check(player.attack_active_time >= 0.215 - 0.0001,
		"Salt airborne down-thrust preserves >=0.215s active window for fragile_gate_crack safety (%.3fs)" % player.attack_active_time)
	await _until(func() -> bool: return player.is_on_floor() and player.attack_timer <= 0.0, 60)

	# 4b. Salt Dash Flash-Jab (applies salt_mark with zero-stop speed) + Heal Salt-Mark Resonance Detonation (240px, 2 dmg + 1.0s snare).
	await _reset_player("salt", {"attack_reach_mult": 1.5, "heal_cost": 50, "heal_amount": 1, "heal_duration": 0.45}, Vector2(200.0, 300.0))
	var marked_foe := _spawn_enemy(Vector2(315.0, 260.0), 20)
	var unmarked_foe := _spawn_enemy(Vector2(150.0, 260.0), 20)
	var distant_marked_foe := _spawn_enemy(Vector2(620.0, 260.0), 20)
	distant_marked_foe.apply_salt_mark(5.0)
	await _frames(2)
	await _tap_until("dash", func() -> bool: return player.dash_timer > 0.0, 6)
	await _tap_until("attack", func() -> bool: return player.attack_timer > 0.0, 6)
	_check(CREST_MOVESETS.current_move_id(player) == &"salt_dash_flash_jab" and player.attack_windup <= 0.025 and player.velocity.x >= player.speed * 1.25,
		"Salt Dash Flash-Jab fires instant zero-stop jab (windup=%.3fs vx=%.1f)" % [player.attack_windup, player.velocity.x])
	await _until(func() -> bool: return player.attack_timer <= 0.0, 24)
	_check(marked_foe.salt_mark_timer > 0.0, "Salt Dash Flash-Jab applies 1 stack of salt_mark on hit")

	# Position player within 240px of marked_foe & unmarked_foe, >240px from distant_marked_foe, then complete Salt heal:
	player.global_position = Vector2(240.0, 300.0)
	player.velocity = Vector2.ZERO
	player.hp = player.max_hp - 1
	player.energy = 80
	await _until(func() -> bool: return player.is_on_floor(), 15)
	var marked_hp_pre_heal: int = marked_foe.hp
	var unmarked_hp_pre_heal: int = unmarked_foe.hp
	var distant_hp_pre_heal: int = distant_marked_foe.hp
	_check(player._try_heal(), "Salt paid heal starts for Resonance Detonation check")
	await _until(func() -> bool: return player.heal_timer <= 0.0, 40)
	_check(marked_foe.hp == marked_hp_pre_heal - 2 and marked_foe.snare_timer >= 0.95,
		"Salt heal completion detonates nearby salt_mark for 2 resonance damage and 1.0s snare (hp=%d->%d snare=%.2f)" % [marked_hp_pre_heal, marked_foe.hp, marked_foe.snare_timer])
	_check(unmarked_foe.hp == unmarked_hp_pre_heal and is_equal_approx(unmarked_foe.snare_timer, 0.0),
		"Unmarked nearby enemy takes zero salt resonance detonation")
	_check(distant_marked_foe.hp == distant_hp_pre_heal and is_equal_approx(distant_marked_foe.snare_timer, 0.0),
		"Marked enemy outside 240px radius is untouched by salt resonance detonation")
	marked_foe.queue_free()
	unmarked_foe.queue_free()
	distant_marked_foe.queue_free()
	await _frames(2)


func _verify_front_guard_recoil_and_windup_sfx() -> void:
	# 5a. Horizontal slash into front_guard injects -hit_dir * 185 px/s recoil; downward slash into front_guard keeps vy > 0 (no pogo).
	await _reset_player("crimson", {}, Vector2(240.0, 300.0))
	var shield_foe := _spawn_enemy(Vector2(292.0, 260.0), 12)
	shield_foe.ai_profile["front_guard"] = true
	shield_foe.active_attack = {"type": "guard"}
	shield_foe.state = "active"
	shield_foe.direction = -1
	player.set_physics_process(false)
	player.facing = 1
	player.velocity = Vector2.ZERO
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player.velocity = Vector2.ZERO
	player._update_attack(player.attack_windup + 0.002)
	_check(shield_foe.hp == 12 and is_equal_approx(player.velocity.x, -185.0),
		"Horizontal slash rejected by front_guard injects -185 px/s deflect recoil (got %.1f)" % player.velocity.x)

	# Downward strike onto the same front_guard enemy keeps velocity.y > 0.0 without pogo bounce:
	player.global_position = Vector2(252.0, 212.0)
	player.velocity = Vector2(0.0, 210.0)
	player._start_attack(&"attack_1", true, Vector2.DOWN)
	player._update_attack(player.attack_windup + 0.002)
	_check(shield_foe.hp == 12 and player.velocity.y > 0.0 and not player.attack_pogo_paid,
		"Downward slash onto front_guard preserves downward velocity.y > 0 without pogo")
	shield_foe.queue_free()
	player.set_physics_process(true)
	await _frames(3)

	# 5b. attack_2 frame-0 subtle low-pitched needle-coil windup SFX.
	await _reset_player("bell", {}, Vector2(240.0, 300.0))
	player.sfx_events.clear()
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	var frame0_windups: Array = player.sfx_events.filter(func(ev: Dictionary) -> bool:
		return String(ev.get("voice_key", "")) == "player_heavy_windup" and not bool(ev.get("struck", true)) and is_equal_approx(float(ev.get("elapsed", 1.0)), 0.0))
	_check(frame0_windups.size() == 1 and float(frame0_windups[0].volume) <= -15.0 and float(frame0_windups[0].pitch) < 0.75,
		"attack_2 plays subtle low-pitched needle windup SFX on frame 0 to eliminate 100ms silent gap")
	await _until(func() -> bool: return player.attack_timer <= 0.0, 45)


func _verify_wallclock_buffer_and_probes() -> void:
	# 6a. Lightweight probe safety (SwingSelectionProbe-style bare Node without player_controller fields).
	var light_probe := LightweightBufferProbe.new()
	INPUT_BUFFER.play_attack_swing_sfx(light_probe)
	INPUT_BUFFER.clear_action_buffer(light_probe)
	INPUT_BUFFER.sample_action_input(light_probe, 0.016)
	_check(not INPUT_BUFFER.consume_action_input(light_probe, &"attack") and light_probe.played_keys == ["attack"],
		"Lightweight Node probe without combat fields runs safely through player_input_buffer")
	light_probe.free()

	# 6b. 100ms (100_000 usec) Time.get_ticks_usec() deadline & Engine.time_scale = 0.05 hitstop immunity.
	await _reset_player("crimson", {}, Vector2(240.0, 300.0))
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player.attack_timer = 0.08
	var before_press_usec: int = Time.get_ticks_usec()
	Engine.time_scale = 0.05
	await _tap_until("attack", func() -> bool: return player.buffered_action == &"attack", 4)
	var recorded_deadline: int = INPUT_BUFFER.buffer_deadline_usec(player)
	_check(player.buffered_action == &"attack" and recorded_deadline >= before_press_usec + 100_000,
		"Input buffer records >= 100_000 usec Time.get_ticks_usec() wall-clock deadline under Engine.time_scale=0.05")
	# Keep Engine.time_scale = 0.05 across multiple real frames (simulating heavy hitstop), then restore 1.0x:
	await _frames(5)
	_check(player.buffered_action == &"attack", "Buffered input survives Engine.time_scale=0.05 hitstop without being swallowed")
	Engine.time_scale = 1.0
	var chained := await _until(func() -> bool: return player.combo_step == 1 and player.attack_timer > 0.0, 14)
	_check(chained, "Hitstop-buffered attack executes cleanly on the first legal frame once recovery finishes")
	await _until(func() -> bool: return player.attack_timer <= 0.0, 24)

	# 6c. Relaxed skill_1 buffering (whiff recovery, dash tail, midair, and C01 attack_cancel_lock debt).
	var cleave_skill := {"id": "cleave", "kind": "thrust", "energy_cost": 15, "damage": 3, "range": 115.0, "windup": 0.10, "active": 0.12, "recovery": 0.18, "cooldown": 0.0}
	# (i) Whiff recovery queues skill_1 without cutting the whiff swing:
	await _reset_player("crimson", {}, Vector2(240.0, 300.0))
	player.configure_selected_skill(cleave_skill)
	var serial0: int = player.last_skill_cast_serial
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player.attack_timer = 0.09
	await _tap_until("skill_1", func() -> bool: return player.buffered_action == &"skill_1", 4)
	_check(player.buffered_action == &"skill_1" and player.last_skill_cast_serial == serial0,
		"Whiff recovery queues skill_1 into buffer without cutting remaining recovery")
	await _until(func() -> bool: return player.last_skill_cast_serial == serial0 + 1, 16)
	_check(player.last_skill_cast_serial == serial0 + 1, "Whiff-recovery buffered skill_1 fires once recovery finishes")
	await _until(func() -> bool: return player.attack_timer <= 0.0, 30)

	# (ii) Dash tail queues skill_1:
	await _reset_player("crimson", {}, Vector2(240.0, 300.0))
	player.configure_selected_skill(cleave_skill)
	var serial1: int = player.last_skill_cast_serial
	player.dash_timer = 0.08
	await _tap_until("skill_1", func() -> bool: return player.buffered_action == &"skill_1", 4)
	_check(player.buffered_action == &"skill_1", "Dash tail queues skill_1 into buffer")
	await _until(func() -> bool: return player.last_skill_cast_serial == serial1 + 1, 14)
	_check(player.last_skill_cast_serial == serial1 + 1, "Dash-tail buffered skill_1 fires immediately when dash ends")
	await _until(func() -> bool: return player.attack_timer <= 0.0, 30)

	# (iii) Midair + owed C01 attack_cancel_lock queues skill_1 and strictly waits out the lock:
	await _reset_player("crimson", {}, Vector2(240.0, 180.0))
	player.configure_selected_skill(cleave_skill)
	var serial2: int = player.last_skill_cast_serial
	player.attack_cancel_lock = 0.18
	await _frames(2)
	_check(not player.is_on_floor(), "Midair C01 skill buffer probe is airborne")
	await _tap_until("skill_1", func() -> bool: return player.buffered_action == &"skill_1", 4)
	_check(player.buffered_action == &"skill_1" and player.last_skill_cast_serial == serial2 and player.attack_cancel_lock > 0.0,
		"Airborne skill_1 queues under C01 attack_cancel_lock and waits instead of firing early")
	await _until(func() -> bool: return player.last_skill_cast_serial == serial2 + 1, 20)
	_check(player.last_skill_cast_serial == serial2 + 1 and is_equal_approx(player.attack_cancel_lock, 0.0),
		"Queued skill_1 fires only after C01 attack_cancel_lock is fully paid")
	await _until(func() -> bool: return player.is_on_floor() and player.attack_timer <= 0.0, 45)

	# 6d. Buffered heal pressed during late dash starts healing automatically on the first legal grounded frame.
	await _reset_player("bell", {"heal_cost": 60, "heal_amount": 1, "heal_duration": 0.45}, Vector2(240.0, 300.0))
	player.hp = player.max_hp - 1
	player.energy = 100
	player.dash_timer = 0.08
	await _tap_until("heal", func() -> bool: return player.buffered_action == &"heal", 4)
	_check(player.buffered_action == &"heal" and player.heal_timer <= 0.0,
		"Heal pressed during late dash is retained in the 100ms action buffer")
	var heal_started := await _until(func() -> bool: return player.heal_timer > 0.0, 10)
	_check(heal_started and player.buffered_action == &"",
		"Buffered heal consumes cleanly and starts channel as soon as dash finishes")
	player._interrupt_heal()
	await _frames(3)
