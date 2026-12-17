extends SceneTree
## R14-4 Craft Validation:
## 1. Blade-Clash asymmetric forged X-cross flare across chain tiers 1..3 + wall-clock clamping + reduced flash.
## 2. 4 body_material hit-chip geometries (flesh/chitin/armor/crystal) + reduced flash + budget discipline.
## 3. All 6 enemy_status_cues.gd families + salt extend/consume bursts + viewport culling + <40 primitives + inactive/death sleep.
## 4. danger_caption_surface.gd heraldic trim + StyleBoxFlat caching across contrast & font sizes [17..26].

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const BLADE_CLASH := preload("res://scripts/combat_blade_clash.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const DANGER_SURFACE := preload("res://scripts/danger_caption_surface.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R14_4_FAIL: " + label)


func _frames(count: int) -> void:
	for _i in count:
		await process_frame


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw()
	else:
		await process_frame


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
	actor.configure({"id": "r14_" + kind, "kind": kind, "hp": hp_val, "damage": 2, "patrol": 0}, "", boss_flag, profile)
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
	var real_gl := DisplayServer.get_name() != "headless"
	var profiles := _load_creatures()
	_check(profiles.size() == 46, "creature combat profile catalog loads all 46 species")

	var stage := Node2D.new()
	stage.name = "R14CraftStage"
	root.add_child(stage)

	var floor_body := _static_box(Vector2(400.0, 262.0), Vector2(1400.0, 44.0), 17)
	stage.add_child(floor_body)

	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	stage.add_child(player)
	player.global_position = Vector2(220.0, 240.0)
	player.velocity = Vector2.ZERO
	player.feel = null
	for _i in 4:
		await physics_frame
	_check(player.is_on_floor(), "player settles onto static floor for R14-4 craft suite")

	await _test_blade_clash_flare_and_chains(stage, player, profiles, real_gl)
	await _test_material_hit_chips(stage, player, profiles, real_gl)
	await _test_enemy_status_cues_six_families(stage, player, profiles, real_gl)
	await _test_danger_caption_heraldic_frame(real_gl)

	Engine.time_scale = 1.0
	player.set_physics_process(false)
	player.set_process(false)
	VISUAL_POLICY.clear_secondary(player)
	CONTACT_ART.clear_player(player)
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	for child in root.get_children():
		child.queue_free()
	await _frames(3)
	for _i in 2:
		await physics_frame
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	ORIGINAL_ART.textures.clear()
	ORIGINAL_ART.frame_cache.clear()
	ORIGINAL_ART.manifest_cache.clear()
	ORIGINAL_ART.recent_region_assets.clear()
	BLADE_ARC._material_cache.clear()
	CONTACT_ART._add_material = null
	_check(await RETIRE.drain(self, 3000), "all audio streams retired cleanly before exit")

	if failures > 0:
		print("R14_CLASH_STATUS_DANGER_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R14_CLASH_STATUS_DANGER_CRAFT_VALIDATION_PASS checks=%d failures=0 real_gl=%s" % [checks, str(real_gl)])
	quit(0)


func _latest_clash_flare(player: Node) -> Node2D:
	var latest: Node2D = null
	for node in get_nodes_in_group(StringName(VISUAL_POLICY.SECONDARY_GROUP)):
		if node is Node2D and not node.is_queued_for_deletion() and node.get_meta(BLADE_CLASH.CLASH_FLARE_META, false) == true:
			if int(node.get_meta("secondary_owner", 0)) == player.get_instance_id():
				latest = node as Node2D
	return latest


func _test_blade_clash_flare_and_chains(stage: Node2D, player: CharacterBody2D, profiles: Dictionary, real_gl: bool) -> void:
	# Verify preserved gameplay constants.
	_check(BLADE_CLASH.CLASH_ENERGY_GAIN == 12, "CLASH_ENERGY_GAIN stays 12")
	_check(is_equal_approx(BLADE_CLASH.CLASH_GROUND_RECOIL_SPEED, 210.0), "CLASH_GROUND_RECOIL_SPEED stays 210")
	_check(is_equal_approx(BLADE_CLASH.CLASH_AIR_LIFT_VELOCITY, -420.0), "CLASH_AIR_LIFT_VELOCITY stays -420")
	_check(is_equal_approx(BLADE_CLASH.CLASH_ENEMY_STUN_SECONDS, 0.28), "CLASH_ENEMY_STUN_SECONDS stays 0.28")
	_check(is_equal_approx(BLADE_CLASH.CLASH_HEAVY_STAGGER, 0.45), "CLASH_HEAVY_STAGGER stays 0.45")

	player.set_meta("accessibility", {"flash_enabled": true})
	var foe := _spawn_creature(stage, "gear_sentinel", Vector2(272.0, 220.0), 20, profiles, false)
	foe.direction = -1
	foe.attack_direction = -1
	var combo_cmd := {"id": "r14_chain", "type": "combo", "damage": 1, "blockable": true, "range": 86.0}
	var stages := ["beat_1", "beat_2", "beat_3"]
	var expected_sparks := [4, 6, 8]

	for idx in range(3):
		VISUAL_POLICY.clear_secondary(player)
		CONTACT_ART.clear_player(player)
		await process_frame
		foe.global_position = Vector2(272.0, 220.0)
		foe.state = "active"
		foe.attack_execution_serial = 100
		foe.combo_visual_stage = stages[idx]
		foe.active_attack = combo_cmd.duplicate(true)
		player.global_position = Vector2(220.0, 240.0)
		player.velocity = Vector2.ZERO
		player.set_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META, 2_000_000 + idx * 500_000)
		_arm_player_swing(player, Vector2.RIGHT, &"attack_1" if idx % 2 == 0 else &"attack_2")
		var clashed := BLADE_CLASH.try_clash_from_take_hit(foe)
		_check(clashed, "chain tier %d blade clash resolves" % (idx + 1))

		var flare := _latest_clash_flare(player)
		_check(flare != null, "chain tier %d spawns BladeClashFlare in SECONDARY_GROUP" % (idx + 1))
		if flare != null:
			_check(flare.z_index == VISUAL_POLICY.SECONDARY_MAX_Z, "BladeClashFlare respects SECONDARY_MAX_Z")
			_check(int(flare.get_meta(&"clash_chain_tier", 0)) == idx + 1, "chain tier %d metadata matches expected tier" % (idx + 1))
			_check(flare.chain_tier == idx + 1 and flare._spark_angles.size() == expected_sparks[idx], "chain tier %d preallocates %d spark vectors" % [idx + 1, expected_sparks[idx]])
			_check(flare.material is CanvasItemMaterial and not flare.reduced_flash, "normal flash mode equips additive CanvasItemMaterial")
			flare.set_process(false)
			flare.age = 0.02
			flare.queue_redraw()
			await _sync_draw(real_gl)
			if real_gl:
				_check(flare._last_ring_count == idx + 1, "OpenGL3 chain tier %d renders %d harmonic overtone rings (got %d)" % [idx + 1, idx + 1, flare._last_ring_count])
				_check(flare._last_spark_count == expected_sparks[idx], "OpenGL3 chain tier %d renders %d spark vectors (got %d)" % [idx + 1, expected_sparks[idx], flare._last_spark_count])
				_check(flare._last_primitive_count > 0 and flare._last_primitive_count < 40, "OpenGL3 chain tier %d stays within compact primitive budget (%d)" % [idx + 1, flare._last_primitive_count])

	# Verify wall-clock progression under Engine.time_scale=0.04 hitstop + 0.032s hitch clamp.
	var hitstop_flare := _latest_clash_flare(player)
	_check(hitstop_flare != null, "tier 3 flare present for wall-clock hitstop check")
	if hitstop_flare != null:
		hitstop_flare.set_process(false)
		hitstop_flare.age = 0.0
		hitstop_flare.sampled = false
		Engine.time_scale = BLADE_CLASH.CLASH_HITSTOP_SCALE
		hitstop_flare._process(0.04 / 60.0) # initial sample
		hitstop_flare._process(0.5) # extreme hitch -> clamped to 0.032s!
		_check(hitstop_flare.age <= BLADE_CLASH.WALL_CLOCK_MAX_STEP + 0.0005 and hitstop_flare.age > 0.03, "BladeClashFlare clamps wall-clock step to <=0.032s during hitstop (age=%.4f)" % hitstop_flare.age)
		for _step in 18:
			hitstop_flare._process(0.04 / 60.0)
		_check(hitstop_flare.is_queued_for_deletion(), "BladeClashFlare retires on wall-clock even while Engine.time_scale=0.04")
		Engine.time_scale = 1.0

	# Verify reduced-flash accessibility mode on BladeClashFlare.
	VISUAL_POLICY.clear_secondary(player)
	await process_frame
	player.set_meta("accessibility", {"flash_enabled": false})
	var reduced_flare := BLADE_CLASH.spawn_blade_clash_flare(player, Vector2(260.0, 220.0), Vector2.RIGHT, 2, "armor")
	_check(reduced_flare != null, "reduced-flash BladeClashFlare spawns cleanly")
	if reduced_flare != null:
		_check(reduced_flare.reduced_flash and reduced_flare.material == null, "reduced-flash BladeClashFlare disables additive blend material")
		reduced_flare.set_process(false)
		reduced_flare.age = 0.02
		reduced_flare.queue_redraw()
		await _sync_draw(real_gl)
		if real_gl:
			_check(reduced_flare._last_draw_reduced and reduced_flare._last_ring_count == 2, "reduced-flash OpenGL3 draw preserves calm 2-ring chain readability")
		reduced_flare.queue_free()

	player.set_meta("accessibility", {"flash_enabled": true})
	player.remove_meta(BLADE_CLASH.PLAYER_CLASH_CLOCK_OVERRIDE_META)
	_disarm_player_swing(player)
	VISUAL_POLICY.clear_secondary(player)
	CONTACT_ART.clear_player(player)
	RETIRE.retire_tree(foe)
	foe.queue_free()
	await _frames(2)


func _test_material_hit_chips(stage: Node2D, player: CharacterBody2D, profiles: Dictionary, real_gl: bool) -> void:
	var expected_silhouettes := {
		"flesh": "droplet_arc",
		"chitin": "curved_splinter",
		"armor": "forged_spark",
		"crystal": "prismatic_rhomboid",
	}
	var actor := _spawn_creature(stage, "moss_larva", Vector2(360.0, 220.0), 40, profiles, false)
	for bmat in ["flesh", "chitin", "armor", "crystal"]:
		actor.body_material = bmat
		actor.ai_profile["body_material"] = bmat
		for reduced_mode in [false, true]:
			player.set_meta("accessibility", {"flash_enabled": not reduced_mode})
			VISUAL_POLICY.clear_secondary(actor)
			await process_frame
			var chips := BLADE_CLASH.spawn_material_hit_chips(actor, 1)
			_check(chips != null, "MaterialHitChips spawns for %s (reduced=%s)" % [bmat, str(reduced_mode)])
			if chips != null:
				_check(chips.name == "EnemyHitChips" and chips.is_in_group(StringName(VISUAL_POLICY.SECONDARY_GROUP)), "%s chips admitted as EnemyHitChips in SECONDARY_GROUP" % bmat)
				_check(chips._positions.size() == 4, "%s chips keep exact 4-particle contract" % bmat)
				_check(String(chips.get_meta("body_material", "")) == bmat, "%s chips tag body_material meta" % bmat)
				_check(String(chips.get_meta("chip_silhouette", "")) == expected_silhouettes[bmat], "%s chips map to %s silhouette" % [bmat, expected_silhouettes[bmat]])
				_check(chips.reduced_flash == reduced_mode, "%s chips honor flash_enabled=%s" % [bmat, str(not reduced_mode)])
				chips.set_process(false)
				chips._process(0.016) # sample
				chips._process(0.5) # hitch clamped to <= 0.032
				_check(chips.age <= BLADE_CLASH.WALL_CLOCK_MAX_STEP + 0.0005, "%s chips clamp wall-clock delta to <=0.032s" % bmat)
				chips.queue_redraw()
				await _sync_draw(real_gl)
				if real_gl:
					_check(chips._last_primitive_count >= 4 and chips._last_primitive_count <= 16, "OpenGL3 %s chips draw distinct faceted primitives (%d)" % [bmat, chips._last_primitive_count])
	player.set_meta("accessibility", {"flash_enabled": true})
	VISUAL_POLICY.clear_secondary(actor)
	RETIRE.retire_tree(actor)
	actor.queue_free()
	await _frames(2)


func _test_enemy_status_cues_six_families(stage: Node2D, player: CharacterBody2D, profiles: Dictionary, real_gl: bool) -> void:
	player.set_meta("accessibility", {"flash_enabled": true})
	var actor := _spawn_creature(stage, "moss_larva", Vector2(320.0, 260.0), 40, profiles, false)
	var cues: Node2D = actor.status_cues
	_check(cues != null and cues.z_index == 74, "EnemyStatusCues attaches with CUE_Z_INDEX=74")
	_check(not cues.has_active_cues() and not cues.visible and not cues.is_processing(), "EnemyStatusCues starts hidden and asleep when inactive")

	# 1. Salt mark + extend flash + consume shatter burst.
	actor.apply_salt_mark(2.0)
	_check(cues.has_active_cues() and cues.visible and cues.is_processing(), "salt_mark wakes EnemyStatusCues")
	actor.extend_salt_mark_once(1.2)
	_check(cues._salt_extend_flash > 0.0 and actor.salt_mark_extended, "notify_salt_extended primes golden oath halo flash")
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"salt_mark") and cues._last_primitive_count > 0 and cues._last_primitive_count < 40, "OpenGL3 draws salt_mark crystalline diamond crown (%d prims)" % cues._last_primitive_count)

	actor.consume_salt_mark()
	_check(cues._salt_burst_timer > 0.0 and cues.has_active_cues() and cues.visible, "notify_salt_consumed keeps shatter burst active")
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"salt_burst") and cues._last_primitive_count == 4, "OpenGL3 draws 4 radially shattering crystal splinters on salt consume")

	# 2-6. Individually verify snare, trip, interference, lure, poise, then all 6 combined.
	cues.reset()
	actor.snare_timer = 1.5
	cues.wake()
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"snare") and not cues._last_drawn_families.has(&"trip"), "OpenGL3 snare draws mid-body weave independently of trip")

	actor.snare_timer = 0.0
	actor.trip_timer = 1.2
	cues.wake()
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"trip") and not cues._last_drawn_families.has(&"snare"), "OpenGL3 trip draws ankle barbs & grounding pins independently of snare")

	actor.trip_timer = 0.0
	actor.interference_timer = 1.5
	cues.wake()
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"interference"), "OpenGL3 interference draws disrupted bronze bell-wave crescents")

	actor.interference_timer = 0.0
	actor.lure_timer = 1.5
	actor.lure_position = Vector2(540.0, 260.0)
	cues.wake()
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"lure"), "OpenGL3 lure draws swaying chime pendulum & concentric ripples")

	actor.lure_timer = 0.0
	actor.poise_timer = 1.5
	actor.boss_stagger_meter = 0.85
	cues.wake()
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.has(&"poise"), "OpenGL3 poise draws notched crown-poise stress arc")

	# All 6 families + salt extend + salt burst simultaneously active: must stay strictly < 40 non-AA primitives!
	actor.salt_mark_timer = 2.0
	actor.salt_mark_extended = true
	cues._salt_extend_flash = 0.25
	cues._salt_burst_timer = 0.16
	actor.snare_timer = 1.5
	actor.trip_timer = 1.2
	actor.interference_timer = 1.5
	actor.lure_timer = 1.5
	actor.poise_timer = 1.5
	cues.wake()
	cues._process(0.03)
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._last_drawn_families.size() == 7, "all 6 status families plus salt shatter burst draw together (got %d)" % cues._last_drawn_families.size())
		_check(cues._last_primitive_count > 0 and cues._last_primitive_count < 40, "combined 6-family draw stays strictly < 40 non-AA primitives (got %d)" % cues._last_primitive_count)

	# Viewport culling: offscreen actor skips draw completely.
	actor.global_position = Vector2(99999.0, 99999.0)
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(cues._culled_last_draw and cues._last_primitive_count == 0, "offscreen EnemyStatusCues viewport-culls to 0 primitives")
	actor.global_position = Vector2(320.0, 260.0)
	cues.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(not cues._culled_last_draw and cues._last_primitive_count > 0, "onscreen EnemyStatusCues resumes drawing after viewport return")

	# Inactive sleep and death sleep.
	actor.salt_mark_timer = 0.0
	actor.snare_timer = 0.0
	actor.trip_timer = 0.0
	actor.interference_timer = 0.0
	actor.lure_timer = 0.0
	actor.poise_timer = 0.0
	cues._salt_burst_timer = 0.0
	cues._process(0.05)
	_check(not cues.has_active_cues() and not cues.visible and not cues.is_processing(), "clearing all timers returns EnemyStatusCues to hidden asleep state")

	actor.apply_salt_mark(2.0)
	actor.dying = true
	cues._process(0.05)
	_check(not cues.has_active_cues() and not cues.visible and not cues.is_processing(), "actor.dying immediately hides and sleeps EnemyStatusCues")

	RETIRE.retire_tree(actor)
	actor.queue_free()
	await _frames(2)


func _test_danger_caption_heraldic_frame(real_gl: bool) -> void:
	var host := Control.new()
	host.name = "R14DangerHost"
	host.size = Vector2(1280.0, 720.0)
	root.add_child(host)

	var surface := DANGER_SURFACE.new()
	var installed := surface.install(host)
	_check(not installed.is_empty(), "DangerCaptionSurface installs cleanly onto Control host")
	_check(host.get_child_count() == 1, "host receives exactly one child (DangerCaptionPanel)")
	var panel: PanelContainer = surface.panel
	_check(panel != null and panel.name == "DangerCaptionPanel", "panel retains DangerCaptionPanel name")
	_check(panel.position == Vector2(430, 88) and panel.z_index == 100 and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "panel preserves position=(430,88), z_index=100, MOUSE_FILTER_IGNORE")
	_check(surface.labels.size() == 3, "surface exposes 3 centered caption labels")
	var trim := panel.get_node_or_null("DangerHeraldicTrim") as Control
	_check(trim != null and trim.mouse_filter == Control.MOUSE_FILTER_IGNORE and trim.get_index() == 0, "DangerHeraldicTrim backdrop attaches inside panel at index 0 with MOUSE_FILTER_IGNORE")

	# High-contrast + min font size (17)
	surface.apply({"danger_caption_contrast": true, "subtitle_size": 17})
	var first_style := surface.style
	_check(first_style != null and is_equal_approx(first_style.bg_color.a, 0.95), "high-contrast mode uses 0.95 obsidian-velvet backing")
	_check(first_style.border_width_top == 2 and first_style.border_width_bottom == 2, "StyleBoxFlat equips forged top/bottom border rules")
	_check(surface.labels[0].get_theme_font_size("font_size") == 17, "subtitle_size=17 applies to caption labels")
	_check(trim.high_contrast == true, "DangerHeraldicTrim syncs high_contrast=true")

	surface.labels[0].text = "右侧 · 不可格挡 · 重砸"
	surface.labels[0].show()
	surface.labels[1].text = "左侧 · 突进 ×2"
	surface.labels[1].show()
	panel.show()
	await _sync_draw(real_gl)
	if real_gl:
		_check(trim._last_primitive_count >= 10, "OpenGL3 renders heraldic double-rules and lancet chevrons in high contrast (%d prims)" % trim._last_primitive_count)

	# Translucent + max font size (26) + StyleBoxFlat caching invariant
	surface.apply({"danger_caption_contrast": false, "subtitle_size": 26})
	_check(surface.style == first_style, "contrast toggle mutates cached StyleBoxFlat without reallocating")
	_check(is_equal_approx(surface.style.bg_color.a, 0.72), "translucent mode preserves exact 0.72 alpha contract")
	_check(surface.labels[0].get_theme_font_size("font_size") == 26, "subtitle_size=26 applies to caption labels")
	_check(trim.high_contrast == false, "DangerHeraldicTrim syncs high_contrast=false")
	trim.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		_check(trim._last_primitive_count >= 10, "OpenGL3 renders heraldic trim cleanly in translucent mode (%d prims)" % trim._last_primitive_count)

	# Clamp bounds [17..26]
	surface.apply({"danger_caption_contrast": true, "subtitle_size": 9})
	_check(surface.labels[0].get_theme_font_size("font_size") == 17, "subtitle_size clamps lower bound to 17")
	surface.apply({"danger_caption_contrast": true, "subtitle_size": 48})
	_check(surface.labels[0].get_theme_font_size("font_size") == 26, "subtitle_size clamps upper bound to 26")

	surface.hide()
	_check(not panel.visible and surface.labels[0].text.is_empty(), "hide() hides panel and clears stale caption text")
	surface.clear()
	_check(surface.panel == null and surface.labels.is_empty() and surface.trim == null, "clear() frees panel and resets cached references")
	host.queue_free()
	await _frames(2)
