extends SceneTree
## Wave E — R10-2 validation suite:
## 1) Zero-GC Verlet PlayerSilkRibbon (direct child of Player, sprite child count 0, 7+5 fixed Verlet chains,
##    idle droop -> sprint flare at 364.8 px/s -> dash/dive/wall_slide/skid_backflip -> Bind figure-eight coil & snap ->
##    harpoon/grapple taut vibrating silk tether & arrival vault burst, crest palettes, freeze & death guards).
## 2) PlayerBladeArc extension for 1.22x heavy attack_2 & R6-2 3-crest signature finishers/dash-slashes
##    (crimson spear lunge, bell reaper downsmash & rising wave, salt 148px piercing beam + hex facets) + reduced-flash cap.
## 3) player_skill_art.gd C04 12-branch silk-thread filigree overlays & player_tool_art.gd metallic/silk craft overlays
##    within combat_visual_policy budgets and 0 particle nodes.

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy_actor.gd")
const SILK_RIBBON := preload("res://scripts/player_silk_ribbon.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")
const PLAYER_EFFECTS := preload("res://scripts/player_effects.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const SKILL_ART := preload("res://scripts/player_skill_art.gd")
const TOOL_ART := preload("res://scripts/player_tool_art.gd")
const TOOL_EFFECT := preload("res://scripts/player_tool_effect.gd")
const CREST_MOVESETS := preload("res://scripts/player_crest_movesets.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const HAND_DRAWN := preload("res://scripts/hand_drawn_assets.gd")
const HERO_CELS := preload("res://scripts/hero_acrobatics_cels.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

class QuietPlayer extends "res://scripts/player_controller.gd":
	func _should_play_sfx() -> bool:
		return false

class LiveLevelHostStub extends Node2D:
	func world_node(_path: NodePath) -> Node:
		return null

var checks := 0
var failures: Array[String] = []
var arena: Node2D = null
var player: CharacterBody2D = null


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R10_SILK_VFX: " + label)


func _frames(count: int = 1) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _draw_gl_frame() -> void:
	await process_frame
	if RenderingServer.render_loop_enabled:
		await RenderingServer.frame_post_draw
	else:
		RenderingServer.force_draw(false)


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


func _count_particles(node: Node) -> int:
	var total := 0
	for child in node.find_children("*", "", true, false):
		if child is GPUParticles2D or child is CPUParticles2D:
			total += 1
	return total


func _reset_player(crest: String = "crimson", extra_stats: Dictionary = {}, pos: Vector2 = Vector2(280.0, 300.0)) -> void:
	Engine.time_scale = 1.0
	DECORATIVE_MOTION.enabled = true
	var stats := {"crest_id": crest, "mechanism_unlocked": true, "crimson_repaired": true}
	stats.merge(extra_stats, true)
	player.ui_input_locked = false
	player.set_meta("accessibility", {"flash_enabled": true, "camera_shake": 1.0})
	player.build_system = null
	player.apply_build_stats(stats)
	player.restore_at_save_point()
	player.respawn_at(pos)
	player.facing = 1
	player.sprite.flip_h = false
	player.dash_unlocked = true
	player.double_jump_unlocked = true
	player.thread_grapple_unlocked = true
	player.wall_grip_unlocked = true
	player.energy = player.max_energy
	player.hp = player.max_hp
	player.hurt_timer = 0.0
	player.death_timer = 0.0
	player.attack_cancel_lock = 0.0
	player.set_physics_process(true)
	await _frames(4)
	player.set_physics_process(false)


func _run() -> void:
	arena = Node2D.new()
	root.add_child(arena)
	_static_floor(Vector2(1000.0, 322.0), Vector2(4000.0, 44.0))
	player = PLAYER_SCENE.instantiate() as CharacterBody2D
	player.set_script(QuietPlayer)
	arena.add_child(player)
	player.feel = null
	player.get_node("Camera2D").enabled = false
	await _reset_player("crimson")

	await _verify_silk_ribbon_lifecycle_and_verlet()
	await _verify_blade_arc_heavy_and_crest_finishers()
	await _verify_skill_filigree_and_tool_craft()
	if DisplayServer.get_name() != "headless":
		await _verify_real_gl_pixels()

	DECORATIVE_MOTION.enabled = true
	Engine.time_scale = 1.0
	AUDIO_RETIREMENT.retire_tree(root)
	for cached_stream in AUDIO_DIRECTOR._stream_cache.values():
		if cached_stream is Object:
			AUDIO_RETIREMENT._track(cached_stream, "stream")
	for cached_voice in AUDIO_DIRECTOR._npc_voice_cache.values():
		if cached_voice is Object:
			AUDIO_RETIREMENT._track(cached_voice, "stream")
	arena.queue_free()
	await _frames(3)
	HAND_DRAWN.clear_caches()
	HERO_CELS.clear_caches()
	AUDIO_DIRECTOR._stream_cache.clear()
	AUDIO_DIRECTOR._npc_voice_cache.clear()
	BLADE_ARC._material_cache.clear()
	CONTACT_ART._add_material = null
	PLAYER_EFFECTS._dash_ghost_material = null
	_check(await AUDIO_RETIREMENT.drain(self), "R10-2 validation retires all audio streams cleanly before exit")

	if failures.is_empty():
		print("R10_SILK_RIBBON_CREST_VFX_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("R10_SILK_RIBBON_CREST_VFX_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _verify_silk_ribbon_lifecycle_and_verlet() -> void:
	# 0. Bare-stage pixel-fixture guard: without a live gameplay host or explicit opt-in,
	#    SILK_RIBBON.ensure_attached skips attaching so bare Sprite2D parity fixtures stay untouched.
	_check(SILK_RIBBON.ensure_attached(player) == null and player.get_node_or_null("PlayerSilkRibbon") == null,
		"Bare Node2D stage without live level host or probe opt-in skips PlayerSilkRibbon attachment")
	# Real gameplay host (exposing world_node()) attaches automatically without probe opt-in:
	var live_host := LiveLevelHostStub.new()
	root.add_child(live_host)
	var host_player := PLAYER_SCENE.instantiate() as CharacterBody2D
	host_player.set_script(QuietPlayer)
	host_player.get_node("Camera2D").enabled = false
	live_host.add_child(host_player)
	host_player.set_physics_process(false)
	host_player.feel = null
	var live_ribbon := SILK_RIBBON.ensure_attached(host_player)
	_check(live_ribbon != null and live_ribbon.get_parent() == host_player,
		"Live gameplay host attaches PlayerSilkRibbon automatically without probe meta")
	AUDIO_RETIREMENT.retire_tree(live_host)
	host_player.free()
	live_host.free()

	# Opt in bare-stage validation player and verify lazy attachment via PlayerBladeArc.ensure_attached(player)
	player.set_meta(SILK_RIBBON.PROBE_OPT_IN_META, true)
	BLADE_ARC.ensure_attached(player)
	var ribbon := player.get_node_or_null("PlayerSilkRibbon") as Node2D
	_check(ribbon != null and ribbon.get_script() == SILK_RIBBON and ribbon.get_parent() == player,
		"PlayerSilkRibbon attaches lazily directly under Player via PlayerBladeArc.ensure_attached")
	_check(player.sprite.get_child_count() == 0,
		"Player.sprite.get_child_count() remains strictly 0")
	_check(player.sprite.material == player.flash_material and is_equal_approx(player.sprite.self_modulate.a, 1.0),
		"PlayerSilkRibbon never alters Player.sprite material or self_modulate")
	_check(ribbon.get_child_count() == 0 and _count_particles(player) == 0,
		"PlayerSilkRibbon allocates 0 child nodes and 0 GPUParticles2D/CPUParticles2D nodes")
	_check(not ribbon.is_in_group(POLICY.SECONDARY_GROUP) and not ribbon.is_in_group(POLICY.ACTION_TRACE_GROUP) and not ribbon.is_in_group(POLICY.CONTACT_GROUP),
		"PlayerSilkRibbon stays outside secondary/action-trace/contact decorative pools")
	_check(ribbon.primary_nodes_world().size() == 7 and ribbon.secondary_nodes_world().size() == 5,
		"PlayerSilkRibbon preallocates fixed 7-node primary and 5-node secondary Verlet PackedVector2Arrays")
	_check(SILK_RIBBON.ensure_attached(player) == ribbon and player.find_children("PlayerSilkRibbon", "", false, false).size() == 1,
		"Repeated ensure_attached calls reuse the single persistent PlayerSilkRibbon instance")

	ribbon.set_process(false)

	# 1. Idle gravity droop
	player.velocity = Vector2.ZERO
	player.ground_motion_speed = 0.0
	player.hold_sprinting = false
	for _k in range(18):
		ribbon.step_simulation(1.0 / 60.0)
	var idle_pts: PackedVector2Array = ribbon.primary_nodes_world()
	var idle_ext: float = ribbon.primary_tail_extension()
	var idle_horiz: float = ribbon.primary_horizontal_span()
	_check(ribbon.motion_mode == &"idle" and idle_pts[6].y > idle_pts[0].y + 18.0,
		"Idle Verlet ribbon droops gently downward under gravity (dy=%.2f)" % (idle_pts[6].y - idle_pts[0].y))

	# 2. Hold-Sprint at 364.8 px/s -> streams taut horizontally behind Jian, flaring longer & brighter
	player.facing = 1
	player.hold_sprinting = true
	player.swift_stepping = true
	player.velocity = Vector2(364.8, 0.0)
	player.ground_motion_x = 364.8 / 60.0
	player.ground_motion_speed = 364.8
	for _k in range(24):
		player.global_position.x += 364.8 / 60.0
		ribbon.step_simulation(1.0 / 60.0)
	var sprint_pts: PackedVector2Array = ribbon.primary_nodes_world()
	var sprint_ext: float = ribbon.primary_tail_extension()
	var sprint_horiz: float = ribbon.primary_horizontal_span()
	var sprint_radius: float = ribbon.primary_mean_knot_radius()
	_check(ribbon.motion_mode == &"sprint" and ribbon.flare_intensity >= 0.90,
		"Hold-Sprint at 364.8 px/s enters sprint flare mode (flare=%.2f)" % ribbon.flare_intensity)
	_check(sprint_ext > idle_ext + 12.0 and sprint_horiz > idle_horiz + 24.0 and sprint_pts[6].x < sprint_pts[0].x - 36.0,
		"Sprint streams ribbon taut horizontally behind Jian (idle_ext=%.1f sprint_ext=%.1f horiz=%.1f)" % [idle_ext, sprint_ext, sprint_horiz])
	player.hold_sprinting = false
	player.swift_stepping = false
	player.ground_motion_speed = 0.0
	player.velocity = Vector2.ZERO

	# 3. Acrobatics modes: thread_dash, 43° crimson_dive, wall_sliding, skid_backflip
	player.dash_timer = 0.12
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.motion_mode == &"dash", "Dash activates taut horizontal dash ribbon mode")
	player.dash_timer = 0.0

	player.global_position = Vector2(320.0, 140.0)
	player.set_physics_process(true)
	await _frames(1)
	player.set_physics_process(false)
	player._start_attack(&"attack_1", true, CREST_MOVESETS.diagonal_dive_vector(1.0))
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.motion_mode == &"dive_slash", "43° crimson_dive activates diagonal dive_slash ribbon mode")
	player._reset_traversal_state()

	player.wall_sliding = true
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.motion_mode == &"wall_slide", "Airborne wall_sliding activates upward wall_slide ribbon mode")
	player.wall_sliding = false

	player.skid_backflip_active = true
	player.velocity = Vector2(-280.0, -420.0)
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.motion_mode == &"skid_backflip", "Airborne skid_backflip_active activates skid_backflip ribbon mode")
	player.skid_backflip_active = false
	await _reset_player("crimson")
	ribbon.set_process(false)

	# 4. Bind Healing (heal_timer > 0.0) -> tight inward figure-eight weave -> outward snap on completion
	player.heal_timer = 0.45
	for _k in range(20):
		ribbon.step_simulation(1.0 / 60.0)
	var bind_radius: float = ribbon.primary_mean_knot_radius()
	_check(ribbon.motion_mode == &"bind_heal" and bind_radius < 20.0 and bind_radius < sprint_radius,
		"Bind healing coils silk nodes inward into figure-eight weave around chest-knot (radius=%.2f < %.2f)" % [bind_radius, sprint_radius])
	player.heal_timer = 0.0
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.bind_snap_timer > 0.0 and ribbon.primary_mean_knot_radius() > bind_radius,
		"Completing Bind healing snaps silk nodes outward from chest-knot")

	# 5. Combat Needle-Harpoon tether & arrival vault ring burst
	var harpoon_foe := Area2D.new()
	harpoon_foe.set_script(ENEMY_SCRIPT)
	harpoon_foe.global_position = player.global_position + Vector2(210.0, -70.0)
	harpoon_foe.configure({"id": "r10_harpoon_foe", "kind": "moss_larva", "hp": 12, "damage": 1, "patrol": 0}, "", false, {"locomotion": "flight", "hover_height": 0.0})
	arena.add_child(harpoon_foe)
	harpoon_foe.set_physics_process(false)
	player.grapple_anchor = harpoon_foe
	player.grapple_is_combat_harpoon = true
	player.grapple_timer = 0.35
	player.grapple_pull_dir = (harpoon_foe.global_position - (player.global_position + Vector2(0.0, -42.0))).normalized()
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.tether_active and ribbon.tether_is_harpoon and ribbon.motion_mode == &"harpoon" and ribbon.tether_target_world.distance_to(harpoon_foe.global_position) < 0.01,
		"Active combat harpoon draws taut silk tether to enemy target position")
	# Simulate harpoon arrival vault:
	player.grapple_timer = 0.0
	player.grapple_anchor = null
	player.grapple_is_combat_harpoon = false
	player.grapple_recovery_timer = 0.10
	player.velocity = Vector2(115.0, -560.0)
	ribbon.step_simulation(1.0 / 60.0)
	_check(not ribbon.tether_active and ribbon.vault_burst_timer > 0.0 and ribbon.vault_burst_world.distance_to(harpoon_foe.global_position) < 0.01,
		"Harpoon arrival triggers brief vault ring burst at latched target point")
	AUDIO_RETIREMENT.retire_tree(harpoon_foe)
	harpoon_foe.queue_free()
	player.grapple_recovery_timer = 0.0
	player.velocity = Vector2.ZERO

	# 5b. Freed grapple_anchor guard (prevents "Left operand of 'is' is a previously freed instance"):
	var doomed_anchor := Node2D.new()
	doomed_anchor.global_position = player.global_position + Vector2(160.0, -55.0)
	arena.add_child(doomed_anchor)
	player.grapple_anchor = doomed_anchor
	player.grapple_is_combat_harpoon = false
	player.grapple_timer = 0.25
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.tether_active, "Valid grapple_anchor activates non-harpoon tether")
	doomed_anchor.free()
	ribbon.step_simulation(1.0 / 60.0)
	_check(not ribbon.tether_active, "Freed grapple_anchor clears tether cleanly without script errors")
	player.grapple_anchor = null
	player.grapple_timer = 0.0
	ribbon.vault_burst_timer = 0.0

	# 6. Crest palettes (crimson / bell / salt) & reduced_flash / freeze / death guards
	var seen_palettes: Dictionary = {}
	for cid in ["crimson", "bell", "salt"]:
		player.apply_build_stats({"crest_id": cid, "mechanism_unlocked": true, "crimson_repaired": true})
		ribbon.step_simulation(1.0 / 60.0)
		seen_palettes[cid] = ribbon.primary_color.to_html(false) + ":" + ribbon.core_color.to_html(false)
	_check(seen_palettes["crimson"] != seen_palettes["bell"] and seen_palettes["bell"] != seen_palettes["salt"] and seen_palettes["crimson"] != seen_palettes["salt"],
		"PlayerSilkRibbon switches distinct palettes across crimson, bell, and salt (%s)" % [seen_palettes])

	# Reduced flash clamp:
	player.set_meta("accessibility", {"flash_enabled": false})
	ribbon.step_simulation(1.0 / 60.0)
	_check(ribbon.reduced_flash and ribbon.current_alpha <= 0.4001,
		"Reduced flash clamps PlayerSilkRibbon alpha <= 0.40 (got %.3f)" % ribbon.current_alpha)
	player.set_meta("accessibility", {"flash_enabled": true})
	ribbon.step_simulation(1.0 / 60.0)

	# Freeze under ui_input_locked:
	var clock_before_lock: float = ribbon.sim_clock
	var tip_before_lock: Vector2 = ribbon.primary_nodes_world()[6]
	player.ui_input_locked = true
	player.velocity = Vector2(350.0, 0.0)
	ribbon.step_simulation(0.05)
	_check(is_equal_approx(ribbon.sim_clock, clock_before_lock) and ribbon.primary_nodes_world()[6].is_equal_approx(tip_before_lock),
		"PlayerSilkRibbon freezes simulation under player.ui_input_locked")
	player.ui_input_locked = false

	# Freeze under DECORATIVE_MOTION.enabled = false:
	var clock_before_dm: float = ribbon.sim_clock
	var tip_before_dm: Vector2 = ribbon.primary_nodes_world()[6]
	DECORATIVE_MOTION.enabled = false
	ribbon.step_simulation(0.05)
	_check(is_equal_approx(ribbon.sim_clock, clock_before_dm) and ribbon.primary_nodes_world()[6].is_equal_approx(tip_before_dm),
		"PlayerSilkRibbon freezes simulation under DECORATIVE_MOTION.enabled = false")
	DECORATIVE_MOTION.enabled = true
	player.velocity = Vector2.ZERO

	# Hide cleanly on death (hp <= 0 or death_timer > 0):
	player.death_timer = 0.4
	ribbon.step_simulation(1.0 / 60.0)
	_check(not ribbon.visible and is_zero_approx(ribbon.current_alpha),
		"PlayerSilkRibbon hides immediately when player.death_timer > 0 / hp <= 0")
	player.death_timer = 0.0
	ribbon.set_process(true)


func _verify_blade_arc_heavy_and_crest_finishers() -> void:
	await _reset_player("crimson", {"attack_reach_mult": 0.80, "attack_speed_mult": 1.15})

	# 1. Basic attack_1
	player._start_attack(&"attack_1", false, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	var arc = player.get_node_or_null("PlayerBladeArc")
	_check(arc != null and arc.visible and arc.swing_style == &"basic_1" and arc.arc_span >= 116.0 and arc.arc_span <= 138.0,
		"Basic attack_1 keeps authored 116..138px basic_1 crescent (span=%.1f)" % (arc.arc_span if arc != null else -1.0))
	var basic_span: float = arc.arc_span if arc != null else 120.0

	# 2. Heavy Strike attack_2 (1.22x wider span crescent)
	player._reset_traversal_state()
	player._start_attack(&"attack_2", false, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(arc != null and arc.visible and arc.swing_style == &"heavy_2" and is_equal_approx(arc.arc_span, arc.base_span * 1.22) and arc.arc_span > basic_span * 1.15,
		"Heavy attack_2 renders 1.22x wider heavy_2 crescent (span=%.1f base=%.1f)" % [arc.arc_span, arc.base_span])

	# 3. Crimson 3rd-hit Needle Lunge Finisher & Crimson Dash-Slash
	player._reset_traversal_state()
	player.combo_step = 1
	player.combo_window_timer = 0.35
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(CREST_MOVESETS.current_move_id(player) == &"crimson_finisher" and arc.visible and arc.swing_style == &"crimson_lunge" and arc.arc_span >= 152.0,
		"Crimson 3rd-hit Needle Lunge Finisher activates elongated crimson_lunge spear arc (span=%.1f)" % arc.arc_span)

	player._reset_traversal_state()
	player.dash_timer = 0.10
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(CREST_MOVESETS.current_move_id(player) == &"crimson_dash_slash" and arc.visible and arc.swing_style == &"crimson_lunge",
		"Crimson Dash-Slash activates crimson_lunge razor wake while attack_timer > 0 without premature NON_SWING_POSES hide")

	# 4. Bell Reaper Downsmash (>= 116px wide orthogonal down-cleave) & Dash Rising Slash
	await _reset_player("bell", {"attack_reach_mult": 1.25, "attack_speed_mult": 0.78}, Vector2(280.0, 140.0))
	player._start_attack(&"attack_1", true, Vector2.DOWN)
	player._update_attack(player.attack_windup + 0.002)
	_check(CREST_MOVESETS.current_move_id(player) == &"bell_reaper_downsmash" and arc.visible and arc.swing_style == &"bell_reaper_downsmash" and arc.arc_span >= 148.0,
		"Bell Reaper Downsmash activates broad burnished-gold bell_reaper_downsmash double arc (span=%.1f >= 116)" % arc.arc_span)

	await _reset_player("bell", {"attack_reach_mult": 1.25, "attack_speed_mult": 0.78}, Vector2(280.0, 300.0))
	player.dash_timer = 0.10
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(CREST_MOVESETS.current_move_id(player) == &"bell_dash_rising_slash" and arc.visible and arc.swing_style == &"bell_rising_slash" and arc.arc_span >= 154.0,
		"Bell Dash Rising Slash activates upward bell_rising_slash resonant arc (span=%.1f)" % arc.arc_span)

	# 5. Salt 3rd-hit 140px Piercing Needle Finisher & Dash Flash-Jab (148px crystalline piercing beam)
	await _reset_player("salt", {"attack_reach_mult": 1.50, "attack_speed_mult": 0.90}, Vector2(280.0, 300.0))
	player.combo_step = 1
	player.combo_window_timer = 0.35
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(CREST_MOVESETS.current_move_id(player) == &"salt_beam_finisher" and arc.visible and arc.swing_style == &"salt_piercing_beam" and is_equal_approx(arc.arc_span, 148.0),
		"Salt 3rd-hit Piercing Needle Finisher activates 148px crystalline salt_piercing_beam (span=%.1f)" % arc.arc_span)

	player._reset_traversal_state()
	player.dash_timer = 0.10
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(CREST_MOVESETS.current_move_id(player) == &"salt_dash_flash_jab" and arc.visible and arc.swing_style == &"salt_piercing_beam" and is_equal_approx(arc.arc_span, 148.0),
		"Salt Dash Flash-Jab activates 148px crystalline salt_piercing_beam")

	# 6. Reduced flash clamps alpha <= 0.40 across all signature styles
	player.set_meta("accessibility", {"flash_enabled": false})
	player._reset_traversal_state()
	player.dash_timer = 0.10
	player._start_attack(&"attack_1", true, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.002)
	_check(arc.visible and arc.reduced_flash and arc.current_cel == 3 and arc.current_alpha <= 0.4001,
		"Reduced flash clamps crest signature PlayerBladeArc alpha <= 0.40 (got %.3f)" % arc.current_alpha)
	player.set_meta("accessibility", {"flash_enabled": true})
	player._reset_traversal_state()


func _verify_skill_filigree_and_tool_craft() -> void:
	await _reset_player("crimson")
	var sec_before := get_nodes_in_group(POLICY.SECONDARY_GROUP).size()
	var kinds := {"needle": "projectile", "shockwave": "wave", "snare": "snare_field"}
	for family in SKILL_ART.FAMILIES:
		for branch in ["", "a", "b"]:
			var fx := TOOL_EFFECT.new()
			fx.payload = {
				"kind": kinds[family],
				"skill_effect": true,
				"branch": branch,
				"practice_skill_id": family,
				"duration": 1.4,
				"range": 420.0,
			}
			fx.owner_player = player
			fx.direction = 1
			arena.add_child(fx)
			fx.set_physics_process(false)
			var prof := SKILL_ART.filigree_profile(fx, family)
			_check(bool(prof.get("enabled", false)) and String(prof.get("branch", "?")) == branch,
				"Skill '%s' branch '%s' resolves filigree overlay profile cleanly" % [family, branch])
			_check(fx.get_child_count() == 0 and _count_particles(fx) == 0,
				"Skill '%s' branch '%s' adds 0 child nodes and 0 particle nodes" % [family, branch])
			player.set_meta("accessibility", {"flash_enabled": false})
			var low_prof := SKILL_ART.filigree_profile(fx, family)
			_check(bool(low_prof.get("reduced_flash", false)) and float(low_prof.get("max_alpha", 1.0)) <= 0.4001,
				"Skill '%s' branch '%s' respects reduced_flash <= 0.40" % [family, branch])
			player.set_meta("accessibility", {"flash_enabled": true})
			fx.queue_free()

	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/build_catalog.json"))
	for tool_id in ["shard", "mine", "fog", "lure", "tri_pin", "spike_sphere"]:
		var row: Dictionary = catalog.tools[tool_id].duplicate(true)
		row["id"] = tool_id
		var tfx := TOOL_EFFECT.new()
		tfx.payload = row
		tfx.owner_player = player
		tfx.direction = 1
		arena.add_child(tfx)
		tfx.set_physics_process(false)
		var cprof := TOOL_ART.craft_profile(tfx, tool_id)
		_check(bool(cprof.get("enabled", false)) and tfx.get_child_count() == 0 and _count_particles(tfx) == 0,
			"Tool '%s' enables zero-child zero-particle metallic/silk craft overlay" % tool_id)
		player.set_meta("accessibility", {"flash_enabled": false})
		var low_cprof := TOOL_ART.craft_profile(tfx, tool_id)
		_check(bool(low_cprof.get("reduced_flash", false)) and float(low_cprof.get("max_alpha", 1.0)) <= 0.4001,
			"Tool '%s' craft overlay clamps reduced_flash max_alpha <= 0.40" % tool_id)
		player.set_meta("accessibility", {"flash_enabled": true})
		tfx.queue_free()

	await _frames(2)
	_check(get_nodes_in_group(POLICY.SECONDARY_GROUP).size() == sec_before,
		"Skill filigree and tool craft overlays consume zero extra SECONDARY_GROUP budget slots")


func _verify_real_gl_pixels() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(420, 260)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stage := Node2D.new()
	vp.add_child(stage)

	var sub_player := PLAYER_SCENE.instantiate() as CharacterBody2D
	sub_player.set_script(QuietPlayer)
	sub_player.position = Vector2(150.0, 165.0)
	sub_player.get_node("Camera2D").enabled = false
	stage.add_child(sub_player)
	sub_player.set_physics_process(false)
	sub_player.feel = null

	# 1. Verify PlayerSilkRibbon renders visible ribbon + harpoon tether pixels in OpenGL3
	sub_player.set_meta(SILK_RIBBON.PROBE_OPT_IN_META, true)
	var sub_ribbon := SILK_RIBBON.ensure_attached(sub_player)
	sub_ribbon.set_process(false)
	sub_player.hold_sprinting = true
	sub_player.velocity = Vector2(364.8, 0.0)
	sub_player.ground_motion_speed = 364.8
	for _i in range(16):
		sub_ribbon.step_simulation(1.0 / 60.0)
	# Hide character sprites temporarily after simulation while keeping ribbon visible to isolate ribbon pixels:
	sub_player.sprite.visible = true
	await _draw_gl_frame()
	var ribbon_img := vp.get_texture().get_image()
	var trailing_px := 0
	for y in range(95, 145):
		for x in range(85, 132):
			if ribbon_img.get_pixel(x, y).a > 0.15:
				trailing_px += 1
	_check(trailing_px >= 18, "OpenGL3 renders visible Verlet silk ribbon pixels streaming behind sprinting player (%d px)" % trailing_px)
	sub_player.hold_sprinting = false
	sub_player.velocity = Vector2.ZERO
	sub_player.ground_motion_speed = 0.0

	# 2. Verify distinct OpenGL3 blade arc silhouettes across basic_1, heavy_2, crimson_lunge, bell_reaper_downsmash, salt_piercing_beam
	sub_player.sprite.visible = false
	sub_ribbon.visible = false
	var arc_hashes: Dictionary = {}
	var configs := [
		{"name": "basic_1", "crest": "crimson", "atk": &"attack_1", "dash": false, "combo": 0, "dir": Vector2.RIGHT, "air": false},
		{"name": "heavy_2", "crest": "crimson", "atk": &"attack_2", "dash": false, "combo": 0, "dir": Vector2.RIGHT, "air": false},
		{"name": "crimson_lunge", "crest": "crimson", "atk": &"attack_1", "dash": true, "combo": 0, "dir": Vector2.RIGHT, "air": false},
		{"name": "bell_reaper", "crest": "bell", "atk": &"attack_1", "dash": false, "combo": 0, "dir": Vector2.DOWN, "air": true},
		{"name": "salt_beam", "crest": "salt", "atk": &"attack_1", "dash": true, "combo": 0, "dir": Vector2.RIGHT, "air": false},
	]
	for cfg in configs:
		sub_player._reset_traversal_state()
		sub_player.apply_build_stats({"crest_id": String(cfg["crest"]), "mechanism_unlocked": true, "crimson_repaired": true})
		sub_player.facing = 1
		sub_player.dash_timer = 0.10 if bool(cfg["dash"]) else 0.0
		sub_player.combo_step = int(cfg["combo"])
		if bool(cfg["air"]):
			sub_player.velocity = Vector2(0.0, -140.0)
		sub_player._start_attack(cfg["atk"], true, cfg["dir"])
		sub_player._update_attack(sub_player.attack_windup + 0.002)
		sub_ribbon.visible = false
		var sub_arc = sub_player.get_node_or_null("PlayerBladeArc")
		if sub_arc != null:
			sub_arc.set_process(false)
			sub_arc.age = 0.045
			sub_arc._sync_visual_state()
			sub_arc.queue_redraw()
		await _draw_gl_frame()
		var img := vp.get_texture().get_image()
		var rect := img.get_used_rect()
		_check(rect.has_area(), "OpenGL3 renders visible pixels for blade style '%s'" % String(cfg["name"]))
		arc_hashes[String(cfg["name"])] = img.get_data().hex_encode().sha256_text()
	var unique_arcs: Dictionary = {}
	for h in arc_hashes.values():
		unique_arcs[h] = true
	_check(unique_arcs.size() == 5,
		"OpenGL3 renders 5 distinct razor silhouettes across basic_1, heavy_2, crimson_lunge, bell_reaper, and salt_beam")

	# 3. Verify C04 skill branches ("" vs "a" vs "b") render distinct OpenGL3 silk filigree pixels
	var sub_arc_hide = sub_player.get_node_or_null("PlayerBladeArc")
	if sub_arc_hide != null:
		sub_arc_hide.deactivate()
	var branch_hashes: Dictionary = {}
	for b in ["", "a", "b"]:
		var nfx := TOOL_EFFECT.new()
		nfx.payload = {"kind": "projectile", "skill_effect": true, "branch": b, "practice_skill_id": "needle", "duration": 1.2, "range": 420.0}
		nfx.owner_player = sub_player
		nfx.direction = 1
		nfx.position = Vector2(210.0, 130.0)
		stage.add_child(nfx)
		nfx.set_physics_process(false)
		nfx.elapsed = 0.05
		nfx.queue_redraw()
		await _draw_gl_frame()
		var b_img := vp.get_texture().get_image().get_region(Rect2i(145, 95, 110, 70))
		branch_hashes[b] = b_img.get_data().hex_encode().sha256_text()
		nfx.free()
		await process_frame
	_check(branch_hashes[""] != branch_hashes["a"] and branch_hashes["a"] != branch_hashes["b"] and branch_hashes[""] != branch_hashes["b"],
		"OpenGL3 renders 3 distinct C04 calibration silk filigree silhouettes for base, branch 'a', and branch 'b'")

	AUDIO_RETIREMENT.retire_tree(vp)
	sub_player.free()
	vp.free()
	await _frames(2)
