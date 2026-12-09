extends SceneTree
## Wave D — R9-1 validation suite:
## 1) Hand-inked silk-doll v2 cel baker (384x384, foot baseline y ≈ 279, >= 48 distinct cels, Crest variants)
## 2) Non-intrusive PlayerAcrobaticsRig sibling attachment & Three Iron Laws preservation
## 3) Live physics & controller sync: sprint_loop, skid_brake & skid_backflip, 43° dive_slash & dive_vault_flip,
##    harpoon_throw & harpoon_zip, combo_finisher_3 & crest_flourish, shrine_sit repose, and hit-flash GPU sync.

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const CELS := preload("res://scripts/hero_acrobatics_cels.gd")
const RIG_SCRIPT := preload("res://scripts/player_acrobatics_rig.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const HAND_DRAWN := preload("res://scripts/hand_drawn_assets.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const ACTIONS := [
	"move_left", "move_right", "aim_up", "aim_down",
	"jump", "dash", "attack", "hook", "skill_1", "bell_guard", "heal"
]

var checks := 0
var failures: Array[String] = []
var arena: Node2D = null
var player = null
var rig = null


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("HERO_ACROBATICS_V2: " + label)


func _frames(count: int = 1) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _release_all() -> void:
	for act in ACTIONS:
		if InputMap.has_action(act):
			Input.action_release(act)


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


func _spawn_enemy(pos: Vector2, health: int = 20, flight: bool = false) -> Area2D:
	var enemy := Area2D.new()
	enemy.set_script(ENEMY_SCRIPT)
	enemy.global_position = pos
	var ai := {"locomotion": "flight", "hover_height": 0.0} if flight else {}
	enemy.configure({"id": "r9_acro_foe_" + str(checks), "kind": "moss_larva", "hp": health, "damage": 1, "patrol": 0}, "", false, ai)
	arena.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.contact_timer = 999.0
	return enemy


func _reset_player(crest: String = "crimson", extra_stats: Dictionary = {}, pos: Vector2 = Vector2(260.0, 300.0)) -> void:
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
	player.sprite.flip_h = false
	player.dash_unlocked = true
	player.double_jump_unlocked = true
	player.thread_grapple_unlocked = true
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
	await _frames(5)


func _run() -> void:
	arena = Node2D.new()
	root.add_child(arena)
	_static_floor(Vector2(1400.0, 322.0), Vector2(4400.0, 44.0))
	player = PLAYER_SCENE.instantiate() as CharacterBody2D
	arena.add_child(player)
	player.feel = null
	for act in ACTIONS:
		if InputMap.has_action(act):
			InputMap.action_erase_events(act)
	await _frames(6)
	rig = player.get_node_or_null("PlayerAcrobaticsRig") as AnimatedSprite2D

	await _verify_iron_laws_and_lazy_mount()
	_verify_baked_cels_and_anatomy()
	await _verify_sprint_and_skid_backflip()
	await _verify_dive_43_and_vault_flip()
	await _verify_harpoon_throw_and_zip()
	await _verify_combo_finisher_and_crest_flourish()
	await _verify_shrine_repose()
	await _verify_hit_flash_and_gpu_pixels()

	_release_all()
	Engine.time_scale = 1.0
	AUDIO_RETIREMENT.retire_tree(arena)
	arena.queue_free()
	await _frames(3)
	HAND_DRAWN.clear_caches()
	CELS.clear_caches()
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	_check(await AUDIO_RETIREMENT.drain(self), "R9-1 validation retires all audio streams cleanly")
	if failures.is_empty():
		print("HERO_ACROBATICS_V2_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("HERO_ACROBATICS_V2_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _verify_iron_laws_and_lazy_mount() -> void:
	# Iron Law 3: settings_remap_validation.gd header comments preserved.
	var anim_src := FileAccess.get_file_as_string("res://scripts/player_animation.gd")
	var sprites_src := FileAccess.get_file_as_string("res://scripts/player_sprites.gd")
	_check(anim_src.contains("## Moved out of player_controller.gd"),
		"player_animation.gd preserves '## Moved out of player_controller.gd' header comment")
	_check(sprites_src.contains("## Moved out of player_controller.gd"),
		"player_sprites.gd preserves '## Moved out of player_controller.gd' header comment")

	# Iron Law 1 & 2: sibling attachment, zero children under player.sprite, lazy SpriteFrames before first acrobatics.
	_check(rig != null and rig.get_script() == RIG_SCRIPT and rig.get_parent() == player,
		"PlayerAcrobaticsRig mounts as a direct sibling child under Player")
	_check(rig.sprite_frames == null and not rig.active and not rig.visible,
		"PlayerAcrobaticsRig stays lazily unallocated and invisible before first v2 acrobatics state")
	_check(not player.use_layered_idle and player.layered_idle == null and player.sprite.get_child_count() == 0,
		"player.sprite keeps zero children and use_layered_idle remains false")
	_check(player.PLAYER_MANIFEST == "res://assets/sprites/player/thread_doll_v1/manifest.json",
		"player.PLAYER_MANIFEST stays bound to thread_doll_v1/manifest.json")
	_check(player.sprite.sprite_frames.get_animation_names().size() == 32,
		"player.sprite retains all 32 authored v1 animations untouched")

	# Verify conventional v1 states keep self_modulate.a == 1.0, material == flash_material, and ±9° air pitch.
	player.set_physics_process(false)
	for v1_anim in [&"idle", &"run", &"jump_start", &"attack_1", &"attack_2", &"hurt", &"dash", &"heal", &"death", &"idle"]:
		player._play(v1_anim, true)
		_check(not rig.active and not rig.visible and is_equal_approx(player.sprite.self_modulate.a, 1.0) and player.sprite.material == player.flash_material,
			"v1 state '%s' preserves main sprite opacity 1.0 and flash_material" % String(v1_anim))
	for dir_sign in [-1, 1]:
		player.facing = dir_sign
		player.velocity = Vector2(0.0, -240.0)
		player._update_animation(0.0)
		_check(player.sprite.animation == &"jump_loop" and is_equal_approx(player.sprite.rotation_degrees, -9.0 * float(dir_sign)),
			"jump_loop preserves ±9° sprite pitch in facing %d" % dir_sign)
		player.velocity = Vector2(0.0, 300.0)
		player._update_animation(0.0)
		_check(player.sprite.animation == &"fall" and is_equal_approx(player.sprite.rotation_degrees, 9.0 * float(dir_sign)),
			"fall preserves ±9° sprite pitch in facing %d" % dir_sign)
	player.facing = 1
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	await _reset_player("crimson")


func _verify_baked_cels_and_anatomy() -> void:
	var expected_counts := {
		"sprint_loop": 8,
		"skid_brake": 4,
		"skid_backflip": 6,
		"dive_slash_43": 5,
		"dive_vault_flip": 5,
		"harpoon_throw": 4,
		"harpoon_zip": 4,
		"combo_finisher_3": 6,
		"crest_flourish": 4,
		"shrine_sit_enter": 3,
		"shrine_sit_loop": 4,
		"shrine_sit_stand": 3,
	}
	var frames := CELS.get_sprite_frames("beast")
	_check(CELS.total_animation_frame_budget() >= 48 and CELS.total_animation_frame_budget() == 56,
		"HeroAcrobaticsCels defines 56 (>= 48) cels per SpriteFrames")

	var digests: Dictionary = {}
	var total_verified := 0
	for anim_name in expected_counts.keys():
		var exp_n := int(expected_counts[anim_name])
		_check(frames.has_animation(anim_name) and frames.get_frame_count(anim_name) == exp_n,
			"Baked SpriteFrames includes '%s' with %d cels" % [anim_name, exp_n])
		for idx in range(exp_n):
			var tex := frames.get_frame_texture(anim_name, idx)
			var img := tex.get_image() if tex != null else null
			var valid_cel := tex is ImageTexture and tex.resource_path.begins_with(CELS.BAKED_DIR + "/") and img != null \
				and img.get_size() == Vector2i(384, 384) and img.get_used_rect().has_area()
			_check(valid_cel, "Cel %s[%d] is valid shipped 384x384 ImageTexture" % [anim_name, idx])
			if valid_cel:
				total_verified += 1
				digests[img.get_data().hex_encode().sha256_text()] = true
	_check(total_verified == 56 and digests.size() == 56,
		"All 56 baked 384x384 cels have non-empty pixels and 56 unique SHA-256 pose drawings (got %d)" % digests.size())

	# Check thread_doll_v1 anatomical & palette continuity (mask crown, crimson cloak, dark ink, silver needle, y≈279 foot support).
	var sample_img := frames.get_frame_texture("skid_brake", 1).get_image()
	var mask_px := 0
	var crimson_px := 0
	var ink_px := 0
	var silver_px := 0
	var sole_px := 0
	var rect := sample_img.get_used_rect()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := sample_img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if c.r > 0.80 and c.g > 0.72 and c.b > 0.62 and absf(c.r - c.b) < 0.25:
				mask_px += 1
			if c.r > 0.68 and c.g < 0.30 and c.b < 0.36:
				crimson_px += 1
			if c.r < 0.16 and c.g < 0.14 and c.b < 0.15 and c.a > 0.85:
				ink_px += 1
			if c.b > 0.80 and c.g > 0.76 and c.r > 0.72 and c.b >= c.r - 0.02:
				silver_px += 1
			if y >= 277 and y <= 280 and c.a > 0.75:
				sole_px += 1
	_check(mask_px >= 120 and crimson_px >= 120 and ink_px >= 150 and silver_px >= 25,
		"Baked cel matches bone-white mask (%d), crimson cloak (%d), sumi ink (%d), and silver needle (%d)" % [mask_px, crimson_px, ink_px, silver_px])
	_check(sole_px >= 16,
		"Grounded cel plants boot/needle support pixels right on baseline y≈279 (count=%d)" % sole_px)

	# Verify grounded sole support on shrine_sit_loop and combo_finisher_3 too:
	for grounded_anim in ["shrine_sit_loop", "combo_finisher_3", "harpoon_throw"]:
		var g_img := frames.get_frame_texture(grounded_anim, 0).get_image()
		var support := 0
		for y in range(277, 281):
			for x in range(140, 240):
				if g_img.get_pixel(x, y).a > 0.75:
					support += 1
		_check(support >= 12, "Grounded '%s' cel maintains support baseline at y≈279 (%d px)" % [grounded_anim, support])

	# Verify Wanderer / Reaper / Beast crest variants produce distinct combo_finisher_3 & crest_flourish cels.
	var f_beast := CELS.get_sprite_frames("beast")
	var f_reaper := CELS.get_sprite_frames("reaper")
	var f_wanderer := CELS.get_sprite_frames("wanderer")
	var h_b := f_beast.get_frame_texture("combo_finisher_3", 2).get_image().get_data().hex_encode().sha256_text()
	var h_r := f_reaper.get_frame_texture("combo_finisher_3", 2).get_image().get_data().hex_encode().sha256_text()
	var h_w := f_wanderer.get_frame_texture("combo_finisher_3", 2).get_image().get_data().hex_encode().sha256_text()
	_check(h_b != h_r and h_r != h_w and h_b != h_w,
		"combo_finisher_3 adapts blade crescent & cloak flare distinctly across Beast, Reaper, and Wanderer crests")


func _verify_sprint_and_skid_backflip() -> void:
	await _reset_player("crimson", {}, Vector2(140.0, 300.0))
	# Ordinary run uses grounded_run, NOT PlayerAcrobaticsRig:
	Input.action_press("move_right")
	await _frames(8)
	_check(player.grounded_run != null and player.grounded_run.active and player.grounded_run.visible and not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"Ordinary run keeps grounded_run visible and PlayerAcrobaticsRig inactive")

	# Hold dash + move_right -> dash -> Hold-Sprint (sprint_loop 8f):
	Input.action_press("dash")
	for _t in range(20):
		await _frames(1)
		if player.dash_timer <= 0.0 and player.hold_sprinting:
			break
	var seen_sprint_frames: Dictionary = {}
	var sprint_took_over := false
	for _t in range(24):
		await _frames(1)
		if player.hold_sprinting and rig.active and rig.current_state == &"sprint_loop":
			sprint_took_over = true
			seen_sprint_frames[rig.frame] = true
			if not is_zero_approx(player.sprite.self_modulate.a) or player.sprite.material != player.flash_material:
				_check(false, "Hold-Sprint keeps main sprite transparent while preserving flash_material")
	_check(sprint_took_over and seen_sprint_frames.size() >= 5,
		"Hold-Sprint activates sprint_loop and cycles through >=5 sprint cels (saw %d)" % seen_sprint_frames.size())
	_check(player.grounded_run != null and not player.grounded_run.visible and player.sprite.get_child_count() == 0,
		"Hold-Sprint suppresses duplicate grounded_run draw while keeping sprite child count 0")

	# Reverse direction during Hold-Sprint -> skid_brake -> jump -> skid_backflip:
	Input.action_release("move_right")
	Input.action_press("move_left")
	var saw_skid_brake := false
	for _t in range(3):
		await _frames(1)
		if player.sprint_skid_timer > 0.0 and rig.active and rig.current_state == &"skid_brake":
			saw_skid_brake = true
			break
	_check(saw_skid_brake and is_zero_approx(player.sprite.self_modulate.a),
		"Reversing out of Hold-Sprint activates skid_brake transition pose")

	Input.action_press("jump")
	var saw_backflip := false
	var backflip_frames: Dictionary = {}
	for _t in range(32):
		await _frames(1)
		if player.skid_backflip_active and rig.active and rig.current_state == &"skid_backflip" and rig.skid_backflip_timer > 0.0:
			saw_backflip = true
			backflip_frames[rig.frame] = true
		if _t > 8 and player.is_on_floor():
			break
	_release_all()
	for _t in range(35):
		if player.is_on_floor():
			break
		await _frames(1)
	await _frames(6)
	_check(saw_backflip and backflip_frames.size() >= 4,
		"Skid-Backflip activates skid_backflip somersault arc across >=4 cels (saw %d)" % backflip_frames.size())
	_check(not rig.active and not rig.visible and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"Landing from Skid-Backflip seamlessly restores main sprite opacity 1.0")


func _verify_dive_43_and_vault_flip() -> void:
	await _reset_player("crimson", {"attack_reach_mult": 0.80, "pogo_bounce_mult": 1.2}, Vector2(180.0, 74.0))
	var foe := _spawn_enemy(Vector2(320.0, 206.0), 25, false)
	player.velocity = Vector2(0.0, 35.0)
	await _frames(2)
	Input.action_press("aim_down")
	Input.action_press("move_right")
	await _frames(2)
	Input.action_press("attack")
	await _frames(1)
	if rig.active and rig.current_state == &"dive_slash_43":
		pass
	Input.action_release("attack")

	var saw_dive_43: bool = bool(rig.active) and rig.current_state == &"dive_slash_43"
	var saw_vault_flip := false
	var dive_frames: Dictionary = {}
	if saw_dive_43:
		dive_frames[int(rig.frame)] = true
	var vault_frames: Dictionary = {}
	for _t in range(28):
		await _frames(1)
		if rig.active and rig.current_state == &"dive_slash_43":
			saw_dive_43 = true
			dive_frames[rig.frame] = true
		elif rig.active and rig.current_state == &"dive_vault_flip":
			saw_vault_flip = true
			vault_frames[rig.frame] = true
		if saw_vault_flip and vault_frames.size() >= 3:
			break
	_release_all()
	_check(saw_dive_43 and dive_frames.size() >= 2,
		"43° airborne crimson_dive activates dive_slash_43 spear-lunge cels (saw %d)" % dive_frames.size())
	_check(saw_vault_flip and vault_frames.size() >= 3,
		"43° dive bounce transitions into dive_vault_flip swallow somersault (saw %d)" % vault_frames.size())

	# Air-dash cancel out of dive_vault_flip immediately restores v1 dash sprite:
	player.dash_cooldown = 0.0
	Input.action_press("dash")
	await _frames(2)
	Input.action_release("dash")
	_check(player.dash_timer > 0.0 and not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0) and player.sprite.animation == &"dash",
		"Cancelling dive_vault_flip into air-dash immediately restores v1 dash sprite")
	foe.queue_free()
	for _t in range(50):
		if player.is_on_floor():
			break
		await _frames(1)
	await _frames(4)


func _verify_harpoon_throw_and_zip() -> void:
	await _reset_player("crimson", {}, Vector2(140.0, 300.0))
	# Verify ordinary grapple_anchor does NOT trigger harpoon acrobatics:
	var ring := Node2D.new()
	ring.add_to_group("grapple_anchor")
	ring.position = Vector2(320.0, 170.0)
	arena.add_child(ring)
	await _frames(2)
	_check(player._try_start_grapple() and not player.grapple_is_combat_harpoon,
		"Standard grapple_anchor starts non-harpoon grapple")
	await _frames(2)
	_check(not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0) and player.sprite.animation == &"hook_throw",
		"Standard grapple_anchor preserves v1 hook_throw presentation")
	player._stop_grapple()
	ring.queue_free()
	await _frames(3)

	# Combat Needle-Harpoon onto elevated flying enemy -> harpoon_throw -> harpoon_zip -> arrival restore:
	await _reset_player("crimson", {}, Vector2(140.0, 300.0))
	var flyer := _spawn_enemy(Vector2(440.0, 150.0), 10, true)
	await _frames(2)
	Input.action_press("jump")
	await _frames(7)
	Input.action_release("jump")
	Input.action_press("hook")
	await _frames(1)
	Input.action_release("hook")

	var saw_throw: bool = bool(rig.active) and rig.current_state == &"harpoon_throw"
	var saw_zip := false
	for _t in range(35):
		await _frames(1)
		if rig.active and rig.current_state == &"harpoon_throw":
			saw_throw = true
		elif rig.active and rig.current_state == &"harpoon_zip":
			saw_zip = true
		if player.grapple_timer <= 0.0 and (saw_throw and saw_zip):
			break
	_check(saw_throw, "Combat Needle-Harpoon starts with harpoon_throw bow-draw release pose")
	_check(saw_zip, "Combat Needle-Harpoon transitions into streamlined harpoon_zip pursuit pose")
	_check(player.grapple_timer <= 0.0 and not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"Harpoon arrival vault immediately restores main sprite opacity 1.0")
	flyer.queue_free()
	for _t in range(50):
		if player.is_on_floor():
			break
		await _frames(1)
	await _frames(4)


func _verify_combo_finisher_and_crest_flourish() -> void:
	var seen_variants: Dictionary = {}
	for crest_id in ["crimson", "salt", "bell"]:
		await _reset_player(crest_id, {"attack_speed_mult": 1.05}, Vector2(240.0, 300.0))
		var hit12_clean := true
		var hit3_finisher := false
		var hit3_frames: Dictionary = {}
		for beat in range(3):
			Input.action_press("attack")
			for _k in range(6):
				if player.attack_timer > 0.0:
					break
				await _frames(1)
			Input.action_release("attack")
			while player.attack_timer > 0.0:
				if beat < 2:
					if rig.active or not is_equal_approx(player.sprite.self_modulate.a, 1.0):
						hit12_clean = false
				else:
					if rig.active and rig.current_state == &"combo_finisher_3":
						hit3_finisher = true
						hit3_frames[rig.frame] = true
						seen_variants[rig.current_crest_variant] = true
				await _frames(1)
			await _frames(1)
		_check(hit12_clean, "Crest '%s' combo hits 1 and 2 remain on standard v1 sprite" % crest_id)
		_check(hit3_finisher and hit3_frames.size() >= 3,
			"Crest '%s' 3rd hit triggers combo_finisher_3 across >=3 cels (saw %d)" % [crest_id, hit3_frames.size()])
		_check(not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0),
			"Crest '%s' combo_finisher_3 restores main sprite on completion" % crest_id)
	_check(seen_variants.size() == 3,
		"combo_finisher_3 switches across all 3 crest variants (beast, wanderer, reaper)")

	# Live grounded crest switch triggers crest_flourish (4f) and cancels cleanly on movement:
	await _reset_player("crimson", {}, Vector2(240.0, 300.0))
	player.apply_build_stats({"crest_id": "salt", "mechanism_unlocked": true})
	await _frames(1)
	_check(rig.active and rig.current_state == &"crest_flourish" and rig.current_crest_variant == "wanderer",
		"Switching crest while grounded idle triggers 4-frame crest_flourish silk dance")
	var flourish_frames: Dictionary = {int(rig.frame): true}
	for _t in range(18):
		await _frames(1)
		if rig.active and rig.current_state == &"crest_flourish":
			flourish_frames[rig.frame] = true
		else:
			break
	_check(flourish_frames.size() >= 3 and not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"crest_flourish visits >=3 cels and restores idle cleanly (saw %d)" % flourish_frames.size())


func _verify_shrine_repose() -> void:
	await _reset_player("crimson", {}, Vector2(260.0, 300.0))
	rig.set_shrine_repose(true)
	_check(rig.active and rig.current_state == &"shrine_sit_enter" and is_zero_approx(player.sprite.self_modulate.a),
		"set_shrine_repose(true) enters shrine_sit_enter and hides main sprite")

	var saw_loop := false
	var loop_frames: Dictionary = {}
	for _t in range(55):
		await _frames(1)
		if rig.active and rig.current_state == &"shrine_sit_loop":
			saw_loop = true
			loop_frames[rig.frame] = true
	_check(saw_loop and loop_frames.size() >= 3,
		"Shrine repose settles into shrine_sit_loop breathing animation (saw %d frames)" % loop_frames.size())

	rig.set_shrine_repose(false)
	_check(rig.active and rig.current_state == &"shrine_sit_stand",
		"set_shrine_repose(false) while grounded transitions into shrine_sit_stand")
	for _t in range(20):
		await _frames(1)
		if not rig.active:
			break
	_check(not rig.active and not rig.is_shrine_repose_active() and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"Completing shrine_sit_stand restores standard idle with main sprite opacity 1.0")

	# Movement / jump immediate interrupt from shrine repose:
	rig.set_shrine_repose(true)
	await _frames(16)
	_check(rig.current_state == &"shrine_sit_loop", "Shrine repose re-enters loop before jump interrupt probe")
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	_check(not rig.active and not rig.is_shrine_repose_active() and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"Jumping immediately interrupts shrine repose and restores standard jump sprite")
	for _t in range(55):
		if player.is_on_floor():
			break
		await _frames(1)
	await _frames(4)


func _verify_hit_flash_and_gpu_pixels() -> void:
	await _reset_player("crimson", {}, Vector2(260.0, 300.0))
	rig.set_shrine_repose(true)
	await _frames(16)
	var rig_mat: ShaderMaterial = rig.material as ShaderMaterial
	player.flash_material.set_shader_parameter("flash_amount", 1.0)
	player.flash_material.set_shader_parameter("presentation_alpha", 0.45)
	rig.sync(player)
	_check(rig_mat != null and is_equal_approx(float(rig_mat.get_shader_parameter("flash_amount")), 1.0) \
		and is_equal_approx(float(rig_mat.get_shader_parameter("presentation_alpha")), 0.45) \
		and not bool(rig_mat.get_shader_parameter("hide_source")),
		"PlayerAcrobaticsRig shader material synchronizes flash_amount and presentation_alpha from player.flash_material")
	player.flash_material.set_shader_parameter("flash_amount", 0.0)
	player.flash_material.set_shader_parameter("presentation_alpha", 1.0)
	rig.sync(player)

	# Real damage during acrobatics interrupts rig into hurt with hit-flash active on main sprite:
	player.set_meta("accessibility", {"flash_enabled": true, "camera_shake": 1.0})
	player.arrival_guard_timer = 0.0
	player.hurt_timer = 0.0
	player.mercy_timer = 0.0
	var damaged: bool = bool(player.take_damage(1, player.global_position + Vector2(40.0, 0.0), false))
	_check(damaged and not rig.active and is_equal_approx(player.sprite.self_modulate.a, 1.0) \
		and player.sprite.animation == &"hurt" and is_equal_approx(float(player.flash_material.get_shader_parameter("flash_amount")), 1.0),
		"Taking damage during acrobatics immediately hands back to hurt sprite with flash_amount=1.0")
	await _reset_player("crimson", {}, Vector2(260.0, 300.0))

	if DisplayServer.get_name() != "headless":
		var vp := SubViewport.new()
		vp.size = Vector2i(384, 384)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var sub_player = PLAYER_SCENE.instantiate()
		vp.add_child(sub_player)
		sub_player.set_physics_process(false)
		sub_player.get_node("Camera2D").enabled = false
		sub_player.position = Vector2(192.0, 240.0)
		await process_frame
		var sub_rig = sub_player.get_node("PlayerAcrobaticsRig")
		sub_rig.set_shrine_repose(true)
		sub_player.flash_material.set_shader_parameter("presentation_alpha", 1.0)
		sub_player.flash_material.set_shader_parameter("flash_amount", 0.0)
		sub_rig.sync(sub_player)
		await process_frame
		await RenderingServer.frame_post_draw
		var normal_img := vp.get_texture().get_image()
		_check(normal_img.get_used_rect().has_area(), "OpenGL3 SubViewport renders visible PlayerAcrobaticsRig pixels")

		sub_player.flash_material.set_shader_parameter("flash_amount", 1.0)
		sub_rig.sync(sub_player)
		await process_frame
		await RenderingServer.frame_post_draw
		var flash_img := vp.get_texture().get_image()
		var opaque_white := 0
		var non_white := 0
		for y in flash_img.get_height():
			for x in flash_img.get_width():
				var px := flash_img.get_pixel(x, y)
				if px.a > 0.95:
					opaque_white += 1
					if minf(px.r, minf(px.g, px.b)) < 0.98 * px.a:
						non_white += 1
		_check(opaque_white > 400 and non_white == 0,
			"OpenGL3 hit-flash turns every opaque PlayerAcrobaticsRig pixel pure white (white=%d non_white=%d)" % [opaque_white, non_white])

		sub_player.flash_material.set_shader_parameter("presentation_alpha", 0.0)
		sub_rig.sync(sub_player)
		await process_frame
		await RenderingServer.frame_post_draw
		_check(vp.get_texture().get_image().is_invisible(),
			"OpenGL3 presentation_alpha=0.0 cleanly hides PlayerAcrobaticsRig pixels")

		AUDIO_RETIREMENT.retire_tree(vp)
		vp.queue_free()
		await _frames(3)
