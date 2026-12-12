extends SceneTree
## Validation suite for Wave C R9-3:
##   1. Highlight Ritual Setpieces (Bell Shrine 1.08x repose & instant move cancel,
##      Weaver crimson radial silhouette awakening & flash_enabled=false guard,
##      Boss calligraphy nameplate & seal stamp, Boss defeat inverted flash & persistent DefeatedBossHusk).
##   2. Shallow planar water reflections & shader (Ch01 cisterns, Ch02 rain canals, Ch05 mirror pools,
##      protagonist/bell/shrine symmetric reflection proxies, wading ripple expansion rings).
##   3. WorldSurfaceVfx forge sparks 1-bounce ground restitution & thermal cooling gradient
##      (copper / wet_copper / obsidian / ember_bridge across landing, dash, turn, wall_slide).

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const RITUALS := preload("res://scripts/ritual_setpieces.gd")
const PLANAR_WATER := preload("res://scripts/planar_water_reflections.gd")
const RIG := preload("res://scripts/player_acrobatics_rig.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const WATER_SHADER := preload("res://shaders/planar_water.gdshader")
const SURFACE_VFX := preload("res://scripts/world_surface_vfx.gd")
const AUDIO_RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

const SAVE_PATH := "user://ritual_setpieces_water_validation.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("RITUAL_SETPIECES_WATER_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _release_inputs() -> void:
	for act in ["move_left", "move_right", "jump", "dash", "attack", "interact", "close_overlay"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func _has_collision_descendant(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	for child in node.get_children():
		if _has_collision_descendant(child):
			return true
	return false


func _cleanup_save_files() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var global_path := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(global_path):
			DirAccess.remove_absolute(global_path)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	_cleanup_save_files()

	_validate_shader_and_spark_math()
	await _validate_forge_sparks_physics()
	await _validate_rituals_and_ch01_ch02_ch05_water()
	await _validate_boss_trial_defeat_flash_and_husk()

	_release_inputs()
	_cleanup_save_files()
	await _frames(3)
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	await AUDIO_RETIRE.drain(self)

	if not failures.is_empty():
		print("RITUAL_SETPIECES_WATER_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
		return
	print("RITUAL_SETPIECES_WATER_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _validate_shader_and_spark_math() -> void:
	# 1. Shader compilation & GL Compatibility safety (zero hint_screen_texture).
	_check(WATER_SHADER != null and WATER_SHADER is Shader, "planar_water.gdshader loads as valid Shader")
	var code := WATER_SHADER.code if WATER_SHADER != null else ""
	_check(not code.contains("hint_screen_texture"), "planar_water.gdshader avoids hint_screen_texture for GL Compatibility")
	_check(code.contains("uniform vec4 player_reflection") and code.contains("uniform vec4 ripple_0"), "planar_water.gdshader exposes player_reflection and ripple uniforms")

	# 2. Forge spark thermal color-temperature cooling gradient (bright white-gold -> blazing orange -> dark red -> out).
	var c_hot := SURFACE_VFX.forge_spark_color(1.0)
	var c_mid := SURFACE_VFX.forge_spark_color(0.52)
	var c_cool := SURFACE_VFX.forge_spark_color(0.12)
	var c_dead := SURFACE_VFX.forge_spark_color(0.0)
	_check(c_hot.r >= 0.98 and c_hot.g >= 0.92 and c_hot.b >= 0.75 and c_hot.a >= 0.95,
		"birth forge spark is bright white-gold (%s)" % str(c_hot))
	_check(c_mid.r >= 0.98 and c_mid.g >= 0.45 and c_mid.g <= 0.60 and c_mid.b <= 0.20,
		"mid-life forge spark cools to blazing orange (%s)" % str(c_mid))
	_check(c_cool.r > c_cool.g * 2.4 and c_cool.r <= 0.72 and c_cool.b < 0.14 and c_cool.a > 0.05 and c_cool.a < c_mid.a,
		"late-life forge spark cools to dark ember red (%s)" % str(c_cool))
	_check(is_equal_approx(c_dead.a, 0.0), "extinguished forge spark fades alpha cleanly to 0.0")


func _validate_forge_sparks_physics() -> void:
	var vfx := SURFACE_VFX.new()
	vfx.configure("rain_foundry", {
		"id": "spark_bounce_fixture",
		"platforms": [{"id": "forge_anvil", "rect": [100.0, 420.0, 600.0, 36.0]}],
	})
	root.add_child(vfx)
	await _frames(1)

	for style_mat in ["copper", "wet_copper", "obsidian", "ember_bridge"]:
		for evt in ["land_heavy", "dash", "wall_slide"]:
			vfx.clear_particles()
			var emit_pos := Vector2(360.0, 386.0) if evt == "wall_slide" else Vector2(360.0, 420.0)
			var emitted := vfx.emit_contact(evt, emit_pos, style_mat, 1.0, 1.15, false)
			_check(emitted >= 1 and vfx.active_spark_count() >= 1,
				"%s + %s emits incandescent forge sparks (emitted=%d sparks=%d)" % [style_mat, evt, emitted, vfx.active_spark_count()])

			# Step forward 24 ticks of 1/30s (0.80s) to observe trajectory: upward/arc -> 1st floor bounce -> cooling.
			var saw_upward_rebound := false
			var max_bounces_for_burst := 0
			var initial_sparks := vfx.total_sparks_emitted
			for _step in 24:
				vfx._process(1.0 / 30.0)
				if vfx.total_spark_bounces > 0:
					max_bounces_for_burst = maxi(max_bounces_for_burst, vfx.total_spark_bounces)
				for slot_i in SURFACE_VFX.CAPACITY:
					var st := vfx.slot_state(slot_i)
					if bool(st.get("is_spark", false)) and float(st.get("life", 0.0)) > 0.0 and bool(st.get("bounced", false)):
						var vel: Vector2 = st.get("vel", Vector2.ZERO)
						if vel.y < -15.0:
							saw_upward_rebound = true
			_check(max_bounces_for_burst >= 1 and max_bounces_for_burst <= initial_sparks and saw_upward_rebound,
				"%s + %s executes real 1-bounce floor restitution without multi-bounce loop (bounces=%d/%d)" % [style_mat, evt, max_bounces_for_burst, initial_sparks])

	if DisplayServer.get_name() != "headless":
		vfx.emit_contact("land_heavy", Vector2(360.0, 420.0), "copper", 1.0, 1.2, false)
		vfx._process(1.0 / 30.0)
		await process_frame

	vfx.queue_free()
	await _frames(2)


func _validate_rituals_and_ch01_ch02_ch05_water() -> void:
	var world: Node = load("res://scenes/World.tscn").instantiate()
	world.set("world_resume", false)
	world.set("world_save_path", SAVE_PATH)
	root.add_child(world)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
	current_scene = world
	await _frames(6)

	var player: CharacterBody2D = world.player
	var camera: Camera2D = player.get_node("Camera2D")
	var base_zoom := camera.zoom

	# Ensureenemies are paused during isolated setpiece & water framing checks so random patrols cannot hit player.
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	# 0. Save/startup load must NEVER falsely trigger Setpiece B (Weaver Awakening).
	var boot_ctrl := RITUALS.find_controller(world)
	_check(boot_ctrl == null or not boot_ctrl.weaver_awakening_active,
		"initial world load does not falsely trigger Weaver awakening")

	# 1. Ch01 Planar Water Reflections (蓄水池 cisterns).
	var ch01_water := LEVEL_HOST.find(world, PLANAR_WATER.NODE_NAME)
	_check(ch01_water != null and ch01_water.get_pool_count() >= 5,
		"Ch01 mounts PlanarWaterReflections across cistern & sluice basins")
	if ch01_water != null:
		_check(not _has_collision_descendant(ch01_water) and not ch01_water.is_in_group("hazard") and not ch01_water.is_in_group("pogo_surface"),
			"Ch01 PlanarWaterReflections has zero colliders and zero hazard/pogo groups")

	# 2. Setpiece A — Bell Shrine Repose (save_first_bell): 1.08x zoom, dust ring, FirstBellWarmth intact, move cancel.
	var shrine_pos := Vector2(1710.0, 3752.0)
	player.respawn_at(shrine_pos)
	world._warm_arrival_cave()
	world._warm_arrival_terrain()
	world._warm_arrival_platforms()
	world.world_gameplay_residency.warm_arrival(world, shrine_pos)
	await _frames(8)

	var shrine := LEVEL_HOST.find(world, "save_first_bell") as Area2D
	_check(shrine != null and is_instance_valid(shrine), "Ch01 save_first_bell shrine is resident")
	if shrine != null:
		var warmth_before := shrine.get_node_or_null("FirstBellWarmth")
		var child_count_before := shrine.get_child_count()

		# Use the actual rig now installed by the player; a same-name stub cannot receive this signal.
		var rig := RIG.get_rig(player)

		world._activate_save_point(shrine)
		var rituals := RITUALS.find_controller(world)
		_check(rituals != null, "activate_save_point mounts RitualSetpieces controller")
		_check(not bool(player.ui_input_locked), "Bell Shrine repose never locks player ui_input_locked")
		_check(shrine.get_node_or_null("FirstBellWarmth") == warmth_before and shrine.get_child_count() == child_count_before,
			"Bell Shrine repose leaves FirstBellWarmth and shrine child structure 100% untouched")
		_check(rig != null and rig.get_shrine_repose_phase() == &"enter",
			"Bell Shrine repose engages optional PlayerAcrobaticsRig.set_shrine_repose(true)")

		for _tick in 22:
			await _frames(1)
		_check(rituals != null and rituals.shrine_repose_active and rituals._shrine_dust_timer > 0.5,
			"Bell Shrine repose sustains rising golden-crimson dust & bell chime ripples while resting")
		_check(camera.zoom.x > base_zoom.x * 1.055 and camera.zoom.x <= base_zoom.x * 1.095,
			"Bell Shrine repose eases camera zoom to ~1.08x (base=%s zoom=%s)" % [str(base_zoom), str(camera.zoom)])

		# Simulate horizontal movement input -> immediate graceful retraction back to 1.0x base_zoom!
		Input.action_press("move_right")
		await _frames(3)
		_check(rituals != null and not rituals.shrine_repose_active and (rig != null and rig.get_shrine_repose_phase() not in [&"enter", &"loop"]),
			"player movement immediately exits shrine repose and notifies PlayerAcrobaticsRig(false)")
		Input.action_release("move_right")
		for _tick in 24:
			await _frames(1)
		_check(camera.zoom.is_equal_approx(base_zoom) and is_equal_approx(rituals.shrine_zoom_multiplier, 1.0),
			"camera zoom smoothly returns to exact 1.0x baseline (%s) after moving" % str(camera.zoom))

		# Verify standalone repose when PlayerAcrobaticsRig is absent.
		player.respawn_at(shrine_pos)
		await _frames(6)
		if is_instance_valid(rig):
			player.remove_child(rig)
			rig.free()
		world._activate_save_point(shrine)
		await _frames(4)
		_check(rituals != null and rituals.shrine_repose_active and player.get_node_or_null("PlayerAcrobaticsRig") == null,
			"Bell Shrine repose operates standalone without PlayerAcrobaticsRig")
		Input.action_press("jump")
		await _frames(2)
		Input.action_release("jump")
		for _tick in 24:
			await _frames(1)
		_check(camera.zoom.is_equal_approx(base_zoom), "jump input retracts standalone shrine zoom back to exact baseline")
		# Recreate the live rig after the no-rig case. Leaving the tree clears its resources.
		var restored_rig := RIG.ensure_attached(player)
		_check(is_instance_valid(restored_rig) and restored_rig.get_parent() == player
			and RIG.get_rig(player) == restored_rig and restored_rig.is_inside_tree(),
			"later water and ritual checks use the restored player rig")

	# 3. Setpiece B — Weaver Crimson Radial Silhouette Awakening (ability pickup + seal repair + flash_enabled=false + early fade).
	player.velocity = Vector2.ZERO
	await _frames(6)
	var before_snap := RITUALS.capture_progress_snapshot(world)
	world.ui_shell.accessibility["flash_enabled"] = true
	player.set_meta("accessibility", {"flash_enabled": true})
	world._add_inventory_item("thread_dash", 1, false)
	world.unlocked_abilities["thread_dash"] = "绯线冲刺"
	RITUALS.trigger_from_progress_delta(world, before_snap)
	var r_ctrl := RITUALS.find_controller(world)
	_check(r_ctrl != null and r_ctrl.weaver_awakening_active and r_ctrl.last_weaver_id == "thread_dash",
		"first acquisition of core ability thread_dash triggers Weaver awakening setpiece")
	_check(not bool(player.ui_input_locked), "Weaver awakening keeps ui_input_locked strictly false")
	_check(r_ctrl != null and r_ctrl.last_weaver_used_flash, "Weaver awakening uses ignition flash when flash_enabled == true")
	_check(r_ctrl != null and is_instance_valid(r_ctrl.overlay_canvas) and r_ctrl.overlay_canvas.layer >= 30 and r_ctrl.overlay_canvas.visible,
		"Weaver awakening renders on high-layer CanvasLayer")
	_check(r_ctrl != null and is_instance_valid(r_ctrl.weaver_layer) and r_ctrl.weaver_layer.title_label.text == "绯线冲刺",
		"Weaver awakening scroll banner displays awakened ability title")

	# Early dismissal via close_overlay key well before 1.35s!
	await _frames(4)
	Input.action_press("close_overlay")
	await _frames(2)
	Input.action_release("close_overlay")
	_check(r_ctrl != null and (r_ctrl.weaver_dismissing or not r_ctrl.weaver_awakening_active),
		"close_overlay input triggers early non-blocking fade of Weaver awakening")
	for _tick in 18:
		await _frames(1)
	_check(r_ctrl != null and not r_ctrl.weaver_awakening_active,
		"Weaver awakening finishes early fade cleanly (<0.5s instead of full 1.35s)")

	# Seal repair via level_build.gd sync_player_build with flash_enabled == false!
	world.ui_shell.accessibility["flash_enabled"] = false
	player.set_meta("accessibility", {"flash_enabled": false})
	var prev_weaver_count: int = int(r_ctrl.weaver_trigger_count) if r_ctrl != null else 0
	world.story_flags["quest_bring_names_complete"] = true
	world._sync_player_build()
	_check(r_ctrl != null and r_ctrl.weaver_trigger_count == prev_weaver_count + 1 and r_ctrl.last_weaver_kind == "seal" and r_ctrl.last_weaver_id == "crimson",
		"repairing crimson Seal via sync_player_build triggers Weaver Seal awakening")
	_check(r_ctrl != null and not r_ctrl.last_weaver_used_flash,
		"Weaver awakening skips high-contrast flash when flash_enabled == false")
	# Simulate save/load re-sync with same flags -> must NOT re-trigger!
	world._sync_player_build()
	_check(r_ctrl != null and r_ctrl.weaver_trigger_count == prev_weaver_count + 1,
		"repeated sync_player_build with already-repaired Seal does not re-trigger Weaver awakening")
	# Let full 1.35s duration complete naturally while stationary.
	for _tick in 92:
		await _frames(1)
	_check(r_ctrl != null and not r_ctrl.weaver_awakening_active,
		"Weaver awakening naturally completes and hides after 1.35s")
	world.ui_shell.accessibility["flash_enabled"] = true
	player.set_meta("accessibility", {"flash_enabled": true})

	# 4. Travel to Ch02 (Rain Foundry Canal) -> verify Ch02 rain canal reflections & lamp proxies.
	world._travel_world("res://data/demo_ch02_rain_foundry_canal.json", Vector2(3010.0, 1238.0))
	await _frames(6)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	var ch02_water := LEVEL_HOST.find(world, PLANAR_WATER.NODE_NAME)
	_check(ch02_water != null and ch02_water.get_pool_count() >= 6,
		"Ch02 Rain Foundry Canal mounts PlanarWaterReflections across rain flumes & canals")
	if ch02_water != null:
		_check(ch02_water.get_lamp_reflection_total() >= 2,
			"Ch02 rain canals reflect overhead shrine & bronze bell lanterns")
		ch02_water._process(1.0 / 60.0)
		var ch02_refl: Dictionary = ch02_water.get_player_reflection_snapshot()
		_check(bool(ch02_refl.get("active", false)) and String(ch02_refl.get("basin_id", "")) == "ch02_aqueduct_shrine_flume",
			"protagonist standing at Ch02 aqueduct shrine flume casts live symmetric reflection")

	# 5. Travel to Ch05 (Obsidian Pilgrim Road) -> Mirror Pool real-time reflection, wading ripples & Boss Setpiece C!
	world._travel_world("res://data/demo_ch05_obsidian_pilgrim_road.json", Vector2(4960.0, 698.0))
	await _frames(8)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	var ch05_water := LEVEL_HOST.find(world, PLANAR_WATER.NODE_NAME)
	_check(ch05_water != null and ch05_water.get_pool_count() == 4,
		"Ch05 Obsidian Pilgrim Road mounts all 4 Mirror Pool & approach water surfaces")
	if ch05_water != null:
		var main_pool: Node2D = ch05_water.find_pool("ch05_mirror_pool_main")
		_check(main_pool != null and main_pool.sheet_material is ShaderMaterial and main_pool.proxy_material is ShaderMaterial,
			"Ch05 main Mirror Pool binds planar_water.gdshader to both mirror sheet and reflection proxy layer")
		ch05_water._process(1.0 / 60.0)
		var refl_snap: Dictionary = ch05_water.get_player_reflection_snapshot()
		_check(bool(refl_snap.get("active", false)) and String(refl_snap.get("basin_id", "")) == "ch05_mirror_pool_main" and float(refl_snap.get("alpha", 0.0)) > 0.25,
			"protagonist on Ch05 Mirror Pool casts high-clarity symmetric reflection (%s)" % str(refl_snap))
		var shader_prefl: Variant = main_pool.sheet_material.get_shader_parameter("player_reflection")
		_check(shader_prefl is Vector4 and (shader_prefl as Vector4).z > 0.25,
			"Ch05 Mirror Pool updates shader player_reflection uniform in real time")

		# Wading movement across Ch05 Mirror Pool spawns expanding wading ripples & updates shader ripple_0.
		var ripples_before: int = ch05_water.total_ripples_spawned
		Input.action_press("move_right")
		for _tick in 22:
			await _frames(1)
		Input.action_release("move_right")
		_check(ch05_water.total_ripples_spawned > ripples_before and ch05_water.active_ripple_count() >= 1,
			"wading across Ch05 Mirror Pool spawns expanding ripple rings (spawned=%d->%d)" % [ripples_before, ch05_water.total_ripples_spawned])
		var rip_u0: Variant = main_pool.sheet_material.get_shader_parameter("ripple_0")
		_check(rip_u0 is Vector4 and (rip_u0 as Vector4).z > 0.01,
			"wading ripples feed wave distortion uniform ripple_0 into planar_water.gdshader")

		var previous_motion := MOTION.enabled
		MOTION.enabled = true
		var viewport: Rect2 = ch05_water.get_viewport_rect()
		var controller_canvas: Transform2D = ch05_water.get_global_transform_with_canvas()
		var pool_canvas: Transform2D = main_pool.get_global_transform_with_canvas()
		_check(viewport.intersects(pool_canvas * main_pool.pool_rect) and not viewport.grow(MOTION.MARGIN).has_point(controller_canvas.origin),
			"Mirror Pool is on screen while its controller origin lies outside the clock margin")
		var clock_before: float = ch05_water.elapsed
		ch05_water._process(1.0 / 30.0)
		_check(ch05_water.elapsed > clock_before
			and is_equal_approx(float(main_pool.sheet_material.get_shader_parameter("time_sec")), ch05_water.elapsed)
			and is_equal_approx(float(main_pool.proxy_material.get_shader_parameter("time_sec")), ch05_water.elapsed),
			"visible Mirror Pool advances both material clocks without its controller origin")
		clock_before = ch05_water.elapsed
		var position_in_pool: Vector2 = player.global_position
		var spawned_before_disable: int = ch05_water.total_ripples_spawned
		MOTION.enabled = false
		ch05_water._process(1.0 / 30.0)
		var sheet_rip: Vector4 = main_pool.sheet_material.get_shader_parameter("ripple_0")
		var proxy_rip: Vector4 = main_pool.proxy_material.get_shader_parameter("ripple_0")
		_check(ch05_water.active_ripple_count() == 0 and is_zero_approx(sheet_rip.z) and is_zero_approx(proxy_rip.z),
			"still water clears both live graphics and both ripple uniforms")
		_check(not ch05_water.spawn_ripple(position_in_pool, 1.0, "jump") and not ch05_water.spawn_ripple(position_in_pool, 1.0, "land")
			and ch05_water.total_ripples_spawned == spawned_before_disable,
			"still water rejects cosmetic jump and landing ripples")
		_check(is_equal_approx(ch05_water.elapsed, clock_before) and main_pool.has_player_reflection and main_pool.player_reflection_alpha > 0.25,
			"still water stops the clock but keeps the protagonist reflection")
		MOTION.enabled = true
		_check(ch05_water.spawn_ripple(position_in_pool, 1.0, "jump"), "re-enabling motion permits new ripples")
		ch05_water._process(1.0 / 30.0)
		_check(ch05_water.elapsed > clock_before, "re-enabling motion resumes the visible basin clock")
		MOTION.enabled = previous_motion

	# 6. Setpiece C in Ch05 Mirror Pool — Boss Calligraphy Nameplate (1.4s) & Boss Defeat Finale (flash_enabled == true).
	world.boss_unlocked = true
	world._spawn_boss()
	if is_instance_valid(world.boss_actor):
		world.boss_actor.set_physics_process(false)
	world._set_boss_arena_locked(true)
	var ch05_rituals := RITUALS.find_controller(world)
	_check(ch05_rituals != null and ch05_rituals.boss_calligraphy_active,
		"locking Ch05 Mirror Pool boss arena unfolds Boss calligraphy nameplate scroll")
	_check(not bool(player.ui_input_locked), "Boss calligraphy scroll keeps ui_input_locked strictly false")
	_check(ch05_rituals != null and ch05_rituals.calligraphy_layer.title_label.text == "镜池新娘" and ch05_rituals.calligraphy_layer.seal_label.text == "守门印",
		"Boss calligraphy scroll displays '镜池新娘' and vermilion seal stamp '守门印'")

	if DisplayServer.get_name() != "headless":
		await process_frame

	# Advance > 1.4s to verify calligraphy scroll fades out automatically.
	for _tick in 92:
		await _frames(1)
	_check(ch05_rituals != null and not ch05_rituals.boss_calligraphy_active,
		"Boss calligraphy nameplate fades out cleanly after 1.4s")

	# Defeat Ch05 boss with flash_enabled == true -> B&W inverted silhouette flash + crimson beams + DefeatedBossHusk!
	world.ui_shell.accessibility["flash_enabled"] = true
	player.set_meta("accessibility", {"flash_enabled": true})
	world._debug_kill_boss()
	_check(world.demo_complete, "Ch05 boss defeated cleanly")
	_check(ch05_rituals != null and ch05_rituals.boss_defeat_active and ch05_rituals.last_defeat_used_inverted_flash and ch05_rituals.inverted_flash_peak_alpha > 0.85,
		"Boss defeat with flash_enabled=true triggers B&W inverted silhouette flash & crimson silk beams")

	var husk := LEVEL_HOST.find(world, RITUALS.HUSK_NODE_NAME) as Node2D
	_check(husk != null and is_instance_valid(husk), "Boss defeat leaves persistent DefeatedBossHusk on arena floor")
	if husk != null:
		_check(not _has_collision_descendant(husk), "DefeatedBossHusk has zero collision nodes")
		_check(not husk.is_in_group("enemy") and not husk.is_in_group("enemy_dying") and not husk.is_in_group("hazard") and not husk.is_in_group("pogo_surface"),
			"DefeatedBossHusk stays out of enemy, enemy_dying, hazard, and pogo_surface groups")
		_check(absf(husk.position.y - 700.0) <= 2.0, "Ch05 DefeatedBossHusk rests on Mirror Pool floor y=700 (got %.1f)" % husk.position.y)
		_check(husk.active_wisp_count() >= 8, "DefeatedBossHusk emits rising residual soul-glimmer wisps")

	if DisplayServer.get_name() != "headless":
		await process_frame

	# Advance past 0.85s flash/beam completion -> husk must remain persistently on the arena floor!
	for _tick in 56:
		await _frames(1)
	_check(ch05_rituals != null and not ch05_rituals.boss_defeat_active and is_instance_valid(husk) and husk.is_inside_tree(),
		"DefeatedBossHusk remains persistently stationed on arena ground after defeat beams settle")

	# Unload Ch05 by traveling back to Ch01 -> verify old husk & water nodes release with zero leaks!
	var husk_ref: WeakRef = weakref(husk)
	var ch05_water_ref: WeakRef = weakref(ch05_water)
	world._travel_world("res://data/demo_ch01_moss_bell_court.json", Vector2(350.0, 3400.0))
	await _frames(6)
	_check(husk_ref.get_ref() == null and LEVEL_HOST.find(world, RITUALS.HUSK_NODE_NAME) == null,
		"DefeatedBossHusk is cleanly freed on region unload with zero leak")
	_check(ch05_water_ref.get_ref() == null,
		"Ch05 PlanarWaterReflections is cleanly freed on region unload with zero leak")

	AUDIO_RETIRE.retire_tree(world)
	world.queue_free()
	current_scene = null
	await _frames(5)


func _validate_boss_trial_defeat_flash_and_husk() -> void:
	# Verify Setpiece C under flash_enabled == false in standalone Boss Trial scene!
	var trial: Node = load("res://scenes/Main.tscn").instantiate()
	trial.set("config_path", "res://data/demo_ch01_boss_trial.json")
	trial.set("boss_trial_mode", true)
	root.add_child(trial)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(trial)
	await _frames(4)

	var t_rituals := RITUALS.find_controller(trial)
	_check(t_rituals != null and t_rituals.boss_calligraphy_count >= 1 and t_rituals.last_calligraphy_boss_name == "苔钟守母",
		"Boss Trial startup seal triggers calligraphy nameplate for '苔钟守母'")

	# Turn flash_enabled OFF -> defeat boss -> verify inverted white flash is strictly skipped while husk still spawns!
	if is_instance_valid(trial.ui_shell):
		trial.ui_shell.accessibility["flash_enabled"] = false
	if is_instance_valid(trial.player):
		trial.player.set_meta("accessibility", {"flash_enabled": false})

	trial._debug_kill_boss()
	await _frames(2)
	_check(trial.demo_complete, "Boss Trial boss defeated cleanly")
	_check(t_rituals != null and not t_rituals.last_defeat_used_inverted_flash and is_equal_approx(t_rituals.inverted_flash_peak_alpha, 0.0),
		"Boss defeat strictly skips high-contrast B&W inverted white flash when flash_enabled == false")
	var trial_husk := LEVEL_HOST.find(trial, RITUALS.HUSK_NODE_NAME) as Node2D
	_check(trial_husk != null and not _has_collision_descendant(trial_husk) and not trial_husk.is_in_group("enemy") and not trial_husk.is_in_group("hazard"),
		"Boss defeat with flash_enabled == false still leaves safe zero-collision DefeatedBossHusk")

	AUDIO_RETIRE.retire_tree(trial)
	trial.queue_free()
	await _frames(4)
