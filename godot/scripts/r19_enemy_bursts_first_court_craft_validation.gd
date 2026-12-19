extends SceneTree
## R19-5 Craft Validation:
## 1. enemy_effects.gd: 6-material faceted EnemyDeathBurst silhouettes, stationary hit chips,
##    Boss multi-beat crimson/gold harmonic shockwaves + silk-knot sparks, non-AA signature ribbons.
## 2. enemy_reactive_tactics.gd: EchoAfterimagePulse gothic pilgrim echo silhouette, converging
##    rune-compass ellipse/ring with cardinal ticks, pale-gold detonation petals & cancel invariants.
## 3. first_court_presentation.gd: PathLamp wrought-iron & patina-bronze lantern craft,
##    DECORATIVE_MOTION.enabled == false zero-steady-state-redraw settle, shrine/route invariants.

const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const ENEMY_EFFECTS := preload("res://scripts/enemy_effects.gd")
const REACTIVE_TACTICS := preload("res://scripts/enemy_reactive_tactics.gd")
const FIRST_COURT := preload("res://scripts/first_court_presentation.gd")
const SHRINE_PRES := preload("res://scripts/shrine_presentation.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")

const BIOME_MATERIALS := [
	"death_moss",
	"death_copper",
	"death_salt",
	"death_fiber",
	"death_obsidian",
	"death_silent",
]

var checks := 0
var failures := 0


class StubMotionHost extends Node2D:
	var world_loading := false
	var chapter_transitioning := false
	var active_overlay := ""
	var current_room_id := "entry_bell"
	var player: Node2D

	func _init() -> void:
		player = StubPlayer.new()
		add_child(player)


class StubPlayer extends Node2D:
	var hp := 5
	var ui_input_locked := false


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R19_5_FAIL: " + label)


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


func _spawn_enemy(stage: Node, kind: String, pos: Vector2, profiles: Dictionary, boss_flag: bool = false) -> Area2D:
	var profile: Dictionary = profiles.get(kind, {}).duplicate(true)
	var actor := Area2D.new()
	actor.set_script(ENEMY_SCRIPT)
	actor.global_position = pos
	actor.configure({"id": "r19_" + kind, "kind": kind, "hp": 8, "damage": 1, "patrol": 0}, "", boss_flag, profile)
	stage.add_child(actor)
	actor.set_physics_process(false)
	return actor


func _check_static_hygiene() -> void:
	var owned_scripts := [
		"res://scripts/enemy_effects.gd",
		"res://scripts/enemy_reactive_tactics.gd",
		"res://scripts/first_court_presentation.gd",
	]
	var aa_re := RegEx.new()
	aa_re.compile("draw_(?:line|polyline|arc|multiline|dashed_line|circle)\\([^\\n]*,\\s*true\\)")
	var line_aa_re := RegEx.new()
	line_aa_re.compile("antialiased\\s*=\\s*true")
	var banned_terms := [
		"hol" + "low",
		"silk" + "song",
		"met" + "roid",
		"cas" + "tle" + "vania",
	]
	for path in owned_scripts:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), "source readable: " + path)
		_check(aa_re.search(src) == null and line_aa_re.search(src) == null, "zero AA draw args in " + path)
		var lower := src.to_lower()
		for term in banned_terms:
			_check(not lower.contains(term), "clean original naming in " + path)
	var fc_src := FileAccess.get_file_as_string("res://scripts/first_court_presentation.gd")
	var preload_re := RegEx.new()
	preload_re.compile("preload\\(")
	_check(preload_re.search_all(fc_src).size() == 1, "first_court_presentation.gd adds zero new preloads for isolated contracts")


func _test_enemy_effects_craft(stage: Node, player_stub: Node2D, profiles: Dictionary, real_gl: bool) -> void:
	var actor := _spawn_enemy(stage, "moss_larva", Vector2(260.0, 260.0), profiles, false)
	var seen_silhouettes: Array[PackedVector2Array] = []
	for mat_key in BIOME_MATERIALS:
		VISUAL_POLICY.clear_secondary(actor)
		actor.death_sfx_key = mat_key
		var burst := ENEMY_EFFECTS.spawn_death_burst(actor, 1)
		_check(burst != null and burst.name == "EnemyDeathBurst" and burst.is_in_group(VISUAL_POLICY.SECONDARY_GROUP),
			mat_key + " death burst attaches in SECONDARY_GROUP")
		if burst == null:
			continue
		burst.set_process(false)
		_check(String(burst.get("material_key")) == mat_key and is_equal_approx(float(burst.get("lifetime")), 0.46),
			mat_key + " burst records material key and 0.46s lifetime")
		var facets: Dictionary = burst._material_shard_facets(Vector2.ZERO, 0.0, 5.0)
		var outer: PackedVector2Array = facets["outer"]
		var facet: PackedVector2Array = facets["facet"]
		_check(outer.size() >= 4 and facet.size() >= 3, mat_key + " shard silhouette has >=4 outer and >=3 specular facet vertices")
		for prev in seen_silhouettes:
			_check(outer != prev, mat_key + " shard silhouette is distinct from prior biome materials")
		seen_silhouettes.append(outer)
		burst._process(0.016)
		burst._process(0.08)
		await _sync_draw(real_gl)
		if real_gl:
			_check(int(burst.get("_last_primitive_count")) >= 20,
				mat_key + " OpenGL3 renders faceted shards + bevels (%d prims)" % int(burst.get("_last_primitive_count")))
		burst.queue_free()
		await _frames(1)

	# Stationary hit chips
	actor.death_sfx_key = "death_obsidian"
	var chips := ENEMY_EFFECTS.spawn_stationary_hit_chips(actor, -1)
	_check(chips != null and chips.name == "EnemyHitChips" and bool(chips.get("is_chip_burst")) and is_equal_approx(float(chips.get("lifetime")), 0.28),
		"stationary hit chips spawn with 0.28s lifetime and chip burst flag")
	if chips != null:
		chips.set_process(false)
		_check(chips._positions.size() == 4 and chips.z_index == 56, "stationary hit chips emit 4 outward shards at z=56")
		chips._process(0.016)
		chips._process(0.06)
		await _sync_draw(real_gl)
		if real_gl:
			_check(int(chips.get("_last_primitive_count")) >= 16,
				"stationary hit chips render directional faceted glints under OpenGL3 (%d prims)" % int(chips.get("_last_primitive_count")))
		chips.queue_free()

	# Boss multi-beat crimson/gold harmonic shockwave rings + silk-knot sparks + reduced_flash
	var boss := _spawn_enemy(stage, "bell_warden", Vector2(460.0, 260.0), profiles, true)
	boss.death_sfx_key = "death_copper"
	var boss_burst := ENEMY_EFFECTS.spawn_death_burst(boss, 1)
	_check(boss_burst != null and boss_burst.name == "BossDeathBurst" and is_equal_approx(float(boss_burst.get("lifetime")), 0.96),
		"BossDeathBurst spawns with 0.96s multi-beat lifetime")
	if boss_burst != null:
		boss_burst.set_process(false)
		boss_burst.sampled = true
		var normal_prims := 0
		for sample_age in [0.08, 0.38, 0.70]:
			boss_burst.age = sample_age
			boss_burst.queue_redraw()
			await _sync_draw(real_gl)
			if real_gl:
				var p := int(boss_burst.get("_last_primitive_count"))
				if sample_age < 0.2:
					normal_prims = p
				_check(p >= 40, "BossDeathBurst beat age=%.2f renders harmonic rings + silk knots (%d prims)" % [sample_age, p])
		player_stub.set_meta("accessibility", {"flash_enabled": false})
		boss_burst.age = 0.08
		boss_burst._process(0.016)
		_check(bool(boss_burst.get("reduced_flash")), "BossDeathBurst honors reduced_flash accessibility setting")
		await _sync_draw(real_gl)
		if real_gl:
			_check(int(boss_burst.get("_last_primitive_count")) < normal_prims,
				"BossDeathBurst reduced_flash dampens silk-knot density (%d < %d)" % [int(boss_burst.get("_last_primitive_count")), normal_prims])
		player_stub.set_meta("accessibility", {"flash_enabled": true})
		boss_burst._process(0.95)
		_check(boss_burst.is_queued_for_deletion(), "BossDeathBurst retires cleanly once age >= lifetime")

	# Attack type signature crisp non-AA ribbon + muzzle offset + cancel invariants
	var sig_holder := Node2D.new()
	stage.add_child(sig_holder)
	var shock_sig := ENEMY_EFFECTS.add_attack_type_signature(actor, sig_holder, {"type": "shockwave"}, Vector2(100, 100), 220.0, 42.0, 1)
	var ink_child := shock_sig.get_node_or_null("SignatureInkBacking") as Line2D
	_check(shock_sig.name == "AttackTypeSignature" and shock_sig.points.size() == 5 and not shock_sig.antialiased,
		"AttackTypeSignature keeps 5-point shockwave geometry and non-AA rendering")
	_check(ink_child != null and not ink_child.antialiased and ink_child.z_index == -1 and ink_child.points == shock_sig.points,
		"AttackTypeSignature equips non-AA ink backing ribbon matching exact signature points")
	_check(ENEMY_EFFECTS.ranged_muzzle_offset(1).x > 0.0 and ENEMY_EFFECTS.ranged_muzzle_offset(-1).x < 0.0,
		"ranged_muzzle_offset preserves horizontal muzzle orientation")
	sig_holder.queue_free()
	actor.queue_free()
	boss.queue_free()
	await _frames(2)


func _test_echo_afterimage_craft(stage: Node, player_stub: Node2D, profiles: Dictionary, real_gl: bool) -> void:
	for entry in [["echo_moss_larva", false], ["echo_contract_scribe", true]]:
		var kind: String = entry[0]
		var expect_air: bool = entry[1]
		var echo := _spawn_enemy(stage, kind, Vector2(360.0, 240.0), profiles, false)
		echo.state = "active"
		echo.attack_direction = 1
		echo.attack_execution_serial = 1
		var pulse := REACTIVE_TACTICS.try_spawn_echo_afterimage(echo, {"damage": 1, "blockable": true})
		_check(pulse != null and bool(pulse.get("airborne_ring")) == expect_air, kind + " spawns EchoAfterimagePulse in expected ground/air mode")
		if pulse != null:
			pulse.set_physics_process(false)
			_check(is_equal_approx(float(pulse.get("arm_delay")), 0.45) and is_equal_approx(float(pulse.get("radius")), 40.0),
				kind + " preserves 0.45s arm_delay and 40.0px radius")
			_check(pulse.z_index == VISUAL_POLICY.WARNING_Z, kind + " warning starts on WARNING_Z")
			pulse._physics_process(0.18)
			await _sync_draw(real_gl)
			if real_gl:
				_check(int(pulse.get("_last_primitive_count")) >= 18,
					kind + " warning renders pilgrim silhouette + rune-compass ticks (%d prims)" % int(pulse.get("_last_primitive_count")))
			pulse._physics_process(0.32)
			_check(pulse.z_index == VISUAL_POLICY.DANGER_Z, kind + " armed burst elevates to DANGER_Z")
			await _sync_draw(real_gl)
			var normal_burst_prims := int(pulse.get("_last_primitive_count"))
			if real_gl:
				_check(normal_burst_prims >= 24, kind + " burst renders harmonic detonation petals (%d prims)" % normal_burst_prims)
			player_stub.set_meta("accessibility", {"flash_enabled": false})
			pulse.queue_redraw()
			await _sync_draw(real_gl)
			if real_gl:
				_check(int(pulse.get("_last_primitive_count")) < normal_burst_prims,
					kind + " reduced_flash dampens detonation petal count (%d < %d)" % [int(pulse.get("_last_primitive_count")), normal_burst_prims])
			player_stub.set_meta("accessibility", {"flash_enabled": true})
			# Armed pulse survives unarmed_only cancel; full cancel removes it.
			REACTIVE_TACTICS.cancel_echo_pulses(echo, true)
			_check(REACTIVE_TACTICS.live_echo_pulses(echo).size() == 1, kind + " armed pulse survives unarmed_only cancel")
			REACTIVE_TACTICS.cancel_echo_pulses(echo, false)
			_check(REACTIVE_TACTICS.live_echo_pulses(echo).is_empty(), kind + " full cancel clears all echo pulses")
		echo.queue_free()
		await _frames(2)


func _test_first_court_lantern_craft(real_gl: bool) -> void:
	var host := StubMotionHost.new()
	host.name = "R19FirstCourtHost"
	root.add_child(host)
	var backdrop := Node2D.new()
	backdrop.name = "FlatMapArt"
	host.add_child(backdrop)
	var chapter := {
		"platforms": [
			{"id": "start_ground", "rect": [0, 260, 400, 40], "terrain_flat_span": [40, 360]},
			{"id": "entry_step_a", "rect": [420, 260, 240, 40], "terrain_flat_span": [440, 640]},
			{"id": "entry_step_b", "rect": [680, 260, 240, 40], "terrain_flat_span": [700, 900]},
			{"id": "md_step", "rect": [940, 260, 240, 40], "terrain_flat_span": [960, 1160]},
		]
	}
	FIRST_COURT.add_route_art(backdrop, chapter)
	var lamps := backdrop.get_node_or_null("OpeningRouteLamps") as Node2D
	_check(lamps != null and lamps.get_child_count() == 4, "add_route_art creates OpeningRouteLamps with 4 BrambleLamp_* lanterns")
	if lamps != null and lamps.get_child_count() == 4:
		for key in FIRST_COURT.LAMP_FRACTIONS.keys():
			var node := lamps.get_node_or_null("BrambleLamp_" + String(key)) as Node2D
			_check(node != null and node.z_index == -3 and node.get_child_count() == 1,
				"BrambleLamp_" + String(key) + " keeps z_index=-3 and exact 1 Sprite2D glow child")
		var lamp := lamps.get_node("BrambleLamp_start_ground") as Node2D
		lamp.set_process(false)
		DECORATIVE_MOTION.enabled = true
		lamp.apply_wind_impulse(1.0, 1.2)
		lamp._process(0.05)
		_check(absf(float(lamp.get("flame_lean"))) > 0.01, "PathLamp responds to blade wind impulse when DECORATIVE_MOTION enabled")
		await _sync_draw(real_gl)
		if real_gl:
			_check(int(lamp.get("_last_primitive_count")) >= 28,
				"PathLamp renders moss-stone plinth, fluted stem, hexagonal cage & finial ring (%d prims)" % int(lamp.get("_last_primitive_count")))
		DECORATIVE_MOTION.enabled = false
		lamp._process(0.05)
		var settled_redraws := int(lamp.get("_redraw_requests"))
		_check(is_zero_approx(float(lamp.get("flame_lean"))) and is_zero_approx(float(lamp.get("_ember_phase"))),
			"DECORATIVE_MOTION=false settles PathLamp flame_lean and ember_phase to zero")
		for _tick in range(10):
			lamp._process(0.05)
		_check(int(lamp.get("_redraw_requests")) == settled_redraws,
			"DECORATIVE_MOTION=false performs zero steady-state redraws after settle")
		DECORATIVE_MOTION.enabled = true
	var shrine := Area2D.new()
	shrine.name = FIRST_COURT.SHRINE
	host.add_child(shrine)
	FIRST_COURT.configure_shrine(shrine, "moss_cavern", FIRST_COURT.REGION, false)
	var warmth := FIRST_COURT.shrine_warmth_node(shrine)
	_check(warmth != null and warmth.name == "FirstBellWarmth", "configure_shrine preserves FirstBellWarmth beacon")
	FIRST_COURT.set_shrine_lit(shrine, true)
	_check(warmth != null and warmth.modulate.a >= 0.85, "set_shrine_lit illuminates sanctuary beacon")
	host.queue_free()
	await _frames(2)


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
	_check_static_hygiene()
	var profiles := _load_creatures()
	_check(profiles.size() >= 46, "original creature catalog loads (%d profiles)" % profiles.size())

	var stage := Node2D.new()
	stage.name = "R19CraftStage"
	root.add_child(stage)
	var player_stub := CharacterBody2D.new()
	player_stub.add_to_group("player")
	player_stub.set_meta("accessibility", {"flash_enabled": true})
	player_stub.position = Vector2(960.0, 260.0)
	stage.add_child(player_stub)

	await _test_enemy_effects_craft(stage, player_stub, profiles, real_gl)
	await _test_echo_afterimage_craft(stage, player_stub, profiles, real_gl)
	await _test_first_court_lantern_craft(real_gl)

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
	CONTACT_ART._add_material = null
	FIRST_COURT._fallback_warm_light = null
	FIRST_COURT._additive_light_material = null
	FIRST_COURT.PathLamp._lamp_additive_material = null
	SHRINE_PRES._warm_light = null
	SHRINE_PRES._warm_light_material = null
	_check(await RETIRE.drain(self, 3000), "all audio streams retired cleanly before exit")

	print("R19_ENEMY_BURSTS_FIRST_COURT_CRAFT checks=%d failures=%d real_gl=%s" % [checks, failures, str(real_gl)])
	if failures == 0:
		print("R19_ENEMY_BURSTS_FIRST_COURT_CRAFT_VALIDATION_PASS")
	call_deferred("quit", 0 if failures == 0 else 1)
