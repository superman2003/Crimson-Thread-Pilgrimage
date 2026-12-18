extends SceneTree
## WP-R14-3 Craft Validation: Thread-Dash Aerodynamic Silk Slipstream,
## Echo-Hook Braided Tension Harpoon & Latch Crown, and Diegetic Crest Seal Aura Filigree.
## Runs in both headless and native OpenGL3 (--rendering-driver opengl3 --fixed-fps 60 --verbose).

const DASH_ART := preload("res://scripts/player_dash_art.gd")
const HOOK_ART := preload("res://scripts/player_hook_art.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const BUILD := preload("res://scripts/build_system.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const BG_COLOR := Color("18242b")

var stage: Node2D
var player: CharacterBody2D
var build: RefCounted
var checks := 0
var failures := 0
var has_gl := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R14_DASH_HOOK_SEAL: " + label)


func frames(n: int = 1) -> void:
	for _i in range(n):
		await physics_frame
		await process_frame


func dash_work() -> Array:
	return get_nodes_in_group(POLICY.SECONDARY_GROUP).filter(
		func(n: Node) -> bool: return n.has_meta("player_dash_art") and not n.is_queued_for_deletion()
	)


func hook_work(kind: String = "") -> Array:
	return get_nodes_in_group(POLICY.SECONDARY_GROUP).filter(
		func(n: Node) -> bool:
			return n.has_meta("player_hook_art") and not n.is_queued_for_deletion() and (kind.is_empty() or String(n.kind) == kind)
	)


func setup_player(crest: String = "crimson", direction: int = 1, flash_enabled: bool = true) -> void:
	for action in ["dash", "hook", "aim_up", "move_left", "move_right"]:
		Input.action_release(action)
	player.ui_input_locked = false
	player._reset_traversal_state()
	player.set_physics_process(false)
	build.state.crest = crest
	player.apply_build_stats(build.profile())
	player.restore_at_save_point()
	player.position = Vector2(480.0, 360.0)
	player.spawn_position = player.position
	player.velocity = Vector2.ZERO
	player.dash_unlocked = true
	player.thread_grapple_unlocked = true
	player.facing = direction
	player.sprite.flip_h = direction < 0
	player.sprite.visible = true
	player.arrival_guard_timer = 0.0
	player.debug_invulnerable = false
	player.phase_active = false
	player.respawn_reveal_timer = 0.0
	player.energy = 60
	player.set_meta("accessibility", {"flash_enabled": flash_enabled})
	player.set_physics_process(true)
	await frames(3)


func sample_region_metrics(region: Rect2i) -> Dictionary:
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var img := root.get_texture().get_image()
	var non_bg := 0
	var r_sum := 0.0
	var g_sum := 0.0
	var b_sum := 0.0
	var x0 := clampi(region.position.x, 0, img.get_width() - 1)
	var y0 := clampi(region.position.y, 0, img.get_height() - 1)
	var x1 := clampi(region.position.x + region.size.x, x0 + 1, img.get_width())
	var y1 := clampi(region.position.y + region.size.y, y0 + 1, img.get_height())
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := img.get_pixel(x, y)
			var diff := absf(c.r - BG_COLOR.r) + absf(c.g - BG_COLOR.g) + absf(c.b - BG_COLOR.b)
			if diff > 0.08:
				non_bg += 1
				r_sum += c.r
				g_sum += c.g
				b_sum += c.b
	var inv := 1.0 / float(maxi(1, non_bg))
	return {
		"count": non_bg,
		"avg_r": r_sum * inv,
		"avg_g": g_sum * inv,
		"avg_b": b_sum * inv,
	}


func run() -> void:
	has_gl = DisplayServer.get_name() != "headless"
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	stage = Node2D.new()
	root.add_child(stage)
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(960, 0), Vector2(960, 540), Vector2(0, 540)])
	bg.color = BG_COLOR
	stage.add_child(bg)
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(480.0, 380.0)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(2000.0, 40.0)
	shape.shape = box
	floor_body.add_child(shape)
	stage.add_child(floor_body)

	player = load("res://scenes/Player.tscn").instantiate()
	stage.add_child(player)
	player.feel = null
	for child in player.get_children():
		if child is Camera2D:
			child.enabled = false
	build = BUILD.new()
	build.state.unlocked_crests = build.catalog.crests.keys()
	build.state.mechanisms = ["crimson", "bell", "salt"]
	player.build_system = build
	await frames(4)

	await verify_dash_slipstream()
	await verify_hook_tether_and_latch()
	await verify_seal_aura_filigree()
	verify_gles3_non_aa_invariants()

	RETIREMENT.retire_tree(stage)
	stage.queue_free()
	await frames(5)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(get_nodes_in_group(POLICY.SECONDARY_GROUP).is_empty(), "scene exit releases all secondary motion VFX")
	check(await RETIREMENT.drain(self), "audio retirement drains cleanly")
	if failures == 0:
		print("R14_DASH_HOOK_SEAL_CRAFT_VALIDATION_PASS checks=%d gl=%s" % [checks, str(has_gl)])
	else:
		print("R14_DASH_HOOK_SEAL_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)


func verify_dash_slipstream() -> void:
	check(DASH_ART.ATLAS.get_size() == Vector2(1536, 128), "dash keeps bounded 1536x128 atlas")
	var crest_signatures: Dictionary = {}
	for crest in ["crimson", "bell", "salt"]:
		await setup_player(crest, 1, true)
		var start_pos: Vector2 = player.global_position
		Input.action_press("dash")
		await frames(1)
		Input.action_release("dash")
		for _i in range(40):
			if player.dash_timer <= 0.0:
				break
			await frames(1)
		check(dash_work().size() == 1, crest + " dash expiry spawns single PlayerDashRibbon")
		if dash_work().size() == 1:
			var ribbon: Node2D = dash_work()[0]
			check(ribbon.z_index == 56 and ribbon.get_meta("secondary_category") == &"motion" and ribbon.get_parent() == stage,
				crest + " dash ribbon preserves z=56, motion budget, and stage parent")
			check(String(ribbon.crest_id) == crest, crest + " dash ribbon resolves active crest palette")
			check(ribbon.from == start_pos + Vector2(0, -34) and ribbon.length > 24.0,
				crest + " dash ribbon preserves exact from/to endpoints")
			# Delta spike clamp check: 0.25s spike must not skip entire 0.20s lifetime.
			var age_before: float = ribbon.age
			ribbon.sampled = true
			ribbon._process(0.25)
			check(not ribbon.is_queued_for_deletion() and ribbon.age - age_before <= 0.0321,
				crest + " dash ribbon clamps llvmpipe frame spike delta to <= 0.032s")
			# Pause freeze check.
			var paused_age: float = ribbon.age
			paused = true
			await frames(3)
			check(is_equal_approx(ribbon.age, paused_age), crest + " pause freezes dash ribbon age")
			paused = false
			if has_gl:
				player.sprite.visible = false
				await frames(1)
				var mid: Vector2 = (ribbon.from + ribbon.to) * 0.5
				var m := await sample_region_metrics(Rect2i(int(mid.x) - 90, int(mid.y) - 44, 180, 88))
				player.sprite.visible = true
				check(int(m["count"]) > 120, crest + " dash slipstream renders visible GL pixels")
				crest_signatures[crest] = m
		await frames(20)
		check(dash_work().is_empty(), crest + " dash ribbon naturally retires within 20 frames")

	if has_gl and crest_signatures.size() == 3:
		var c_cr: Dictionary = crest_signatures["crimson"]
		var c_be: Dictionary = crest_signatures["bell"]
		var c_sa: Dictionary = crest_signatures["salt"]
		var diff_cb := absf(float(c_cr["avg_r"]) - float(c_be["avg_r"])) + absf(float(c_cr["avg_g"]) - float(c_be["avg_g"])) + absf(float(c_cr["avg_b"]) - float(c_be["avg_b"]))
		var diff_cs := absf(float(c_cr["avg_r"]) - float(c_sa["avg_r"])) + absf(float(c_cr["avg_g"]) - float(c_sa["avg_g"])) + absf(float(c_cr["avg_b"]) - float(c_sa["avg_b"]))
		check(diff_cb > 0.015 and diff_cs > 0.02, "distinct crest slipstream palettes render distinguishable GL hues")

	# Reduced-flash dash mode check.
	await setup_player("crimson", 1, false)
	Input.action_press("dash")
	await frames(1)
	Input.action_release("dash")
	for _i in range(40):
		if player.dash_timer <= 0.0:
			break
		await frames(1)
	check(dash_work().size() == 1, "reduced-flash dash spawns single ribbon")
	if dash_work().size() == 1:
		var red_ribbon: Node2D = dash_work()[0]
		check(red_ribbon.reduced and red_ribbon.frame == 3 and red_ribbon.opacity <= 0.35,
			"reduced-flash dash ribbon stays calm and opacity-capped")
		if has_gl:
			player.sprite.visible = false
			await frames(1)
			var mid_r: Vector2 = (red_ribbon.from + red_ribbon.to) * 0.5
			var m_red := await sample_region_metrics(Rect2i(int(mid_r.x) - 90, int(mid_r.y) - 44, 180, 88))
			player.sprite.visible = true
			check(int(m_red["count"]) > 40, "reduced-flash dash renders calm slipstream filament in GL")
	await frames(20)
	check(dash_work().is_empty(), "reduced-flash dash ribbon naturally retires")


func verify_hook_tether_and_latch() -> void:
	check(HOOK_ART.ATLAS.get_size() == Vector2(1152, 576), "hook keeps bounded 1152x576 atlas")
	var anchor := Node2D.new()
	anchor.add_to_group("grapple_anchor")
	stage.add_child(anchor)

	# 1. Traversal anchor acquisition + braided tether + latch crown.
	await setup_player("crimson", 1, true)
	anchor.position = Vector2(720.0, 250.0)
	anchor.visible = true
	anchor.set_meta("grapple_enabled", true)
	Input.action_press("aim_up")
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	Input.action_release("aim_up")
	check(hook_work("traversal").size() == 1 and hook_work("latch").size() == 1,
		"traversal hook creates active tether and latch crown")
	if hook_work("traversal").size() == 1 and hook_work("latch").size() == 1:
		var trav: Node2D = hook_work("traversal")[0]
		var burst: Node2D = hook_work("latch")[0]
		check(trav.z_index == 59 and int(trav.get_meta("secondary_units", 0)) == 1 and trav.get_child_count() == 0,
			"traversal hook keeps z=59 and single composite motion unit")
		check(trav.to_global(trav.local_tip(player)).is_equal_approx(anchor.global_position),
			"traversal hook local_tip matches anchor global position")
		if has_gl:
			player.sprite.visible = false
			await frames(1)
			var m_latch := await sample_region_metrics(Rect2i(int(burst.global_position.x) - 44, int(burst.global_position.y) - 44, 88, 88))
			var mid_t: Vector2 = (player.global_position + anchor.global_position) * 0.5
			var m_cord := await sample_region_metrics(Rect2i(int(mid_t.x) - 50, int(mid_t.y) - 50, 100, 100))
			player.sprite.visible = true
			check(int(m_latch["count"]) > 80 and int(m_cord["count"]) > 50,
				"traversal hook tether and 6-point latch crown render in GL")
	for _i in range(60):
		if player.grapple_timer <= 0.0:
			break
		await frames(1)
	await frames(22)
	check(hook_work().is_empty(), "traversal hook and latch naturally retire within 22 frames")

	# 2. Combat confirmed contact latch alignment + delta clamp.
	await setup_player("crimson", 1, true)
	anchor.visible = false
	var enemy: Area2D = load("res://scripts/enemy_actor.gd").new()
	enemy.configure({"id": "r14_hook_target", "hp": 20, "kind": "moss_larva"}, "", false, {})
	enemy.position = Vector2(555.0, 320.0)
	stage.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.contact_timer = 1000.0
	await frames(4)
	var hp_before: int = enemy.hp
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	for _i in range(20):
		if enemy.hp < hp_before and hook_work("combat").size() == 1 and hook_work("latch").size() == 1:
			break
		await frames(1)
	check(enemy.hp < hp_before and hook_work("combat").size() == 1 and hook_work("latch").size() == 1,
		"combat hook hit spawns active combat harpoon and latch burst")
	if hook_work("combat").size() == 1 and hook_work("latch").size() == 1:
		var combat_vis: Node2D = hook_work("combat")[0]
		var combat_latch: Node2D = hook_work("latch")[0]
		check(combat_vis.to_global(combat_vis.local_tip(player)).is_equal_approx(combat_latch.global_position),
			"combat hook local_tip matches confirmed latch contact point")
		var before_age: float = combat_latch.age
		combat_latch.sampled = true
		combat_latch._process(0.25)
		check(not combat_latch.is_queued_for_deletion() and combat_latch.age - before_age <= 0.0321,
			"hook latch clamps llvmpipe frame spike delta to <= 0.032s")
	enemy.queue_free()
	await frames(26)
	check(hook_work().is_empty(), "combat hook and latch naturally retire")

	# 3. Combat empty cast endpoint + no latch.
	await setup_player("salt", -1, true)
	anchor.visible = false
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	for _i in range(12):
		if hook_work("combat").size() == 1:
			break
		await frames(1)
	check(hook_work("combat").size() == 1 and hook_work("latch").is_empty(),
		"empty combat hook cast spawns active harpoon with zero latch")
	if hook_work("combat").size() == 1:
		var empty_vis: Node2D = hook_work("combat")[0]
		check(empty_vis.local_tip(player).is_equal_approx(Vector2(150.0 * empty_vis.direction, -38.0)),
			"empty combat hook preserves exact Vector2(150 * direction, -38) endpoint")
	await frames(24)
	check(hook_work().is_empty(), "empty combat hook naturally retires")

	# 4. Reduced-flash hook active + latch check.
	await setup_player("crimson", 1, false)
	anchor.visible = true
	anchor.position = Vector2(720.0, 250.0)
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	check(hook_work().size() == 2 and hook_work().all(func(n: Node) -> bool: return n.reduced and n.frame == 3 and n.opacity <= 0.35),
		"reduced-flash hook active and latch start bounded and calm")
	if has_gl and hook_work("latch").size() == 1:
		var red_latch: Node2D = hook_work("latch")[0]
		player.sprite.visible = false
		await frames(1)
		var m_rl := await sample_region_metrics(Rect2i(int(red_latch.global_position.x) - 40, int(red_latch.global_position.y) - 40, 80, 80))
		player.sprite.visible = true
		check(int(m_rl["count"]) > 30, "reduced-flash latch renders calm low-alpha ring in GL")
	player._reset_traversal_state()
	anchor.queue_free()
	await frames(2)
	check(hook_work().is_empty(), "hook cleanup removes all active/latch visuals")


func verify_seal_aura_filigree() -> void:
	await setup_player("crimson", 1, true)
	player.set_physics_process(false)
	player.position = Vector2(480.0, 360.0)
	player._seal_tick(0.016)
	var aura: Node2D = player.get_node_or_null("PlayerSealAura")
	check(aura != null and aura.z_as_relative and aura.z_index == 1 and is_equal_approx(float(aura.PHASE_ALPHA_SCALE), 0.25),
		"PlayerSealAura preserves relative z=1 and PHASE_ALPHA_SCALE=0.25")
	check(aura != null and not aura.visible and not aura.has_active_aura() and not aura.is_processing(),
		"inactive PlayerSealAura stays hidden and stops processing")

	# Zero-draw verification in GL when aura is inactive (keeps player_idle_motion 233/233 parity).
	var aura_box := Rect2i(int(player.position.x) - 55, int(player.position.y) - 96, 110, 112)
	if has_gl:
		POLICY.clear_secondary(player)
		player.sprite.visible = false
		await frames(2)
		var m_idle := await sample_region_metrics(aura_box)
		check(int(m_idle["count"]) == 0, "inactive PlayerSealAura draws ZERO GL pixels")

	# 1. Crimson stacks 1..3 + crown-stitch halo at max stacks.
	var chimes_before: int = aura.ready_chime_count
	player.line_stacks = 1
	player.line_expiry = 3.5
	aura.sync_state(player, true)
	check(aura.visible and aura.has_active_aura() and aura.line_stacks == 1 and aura.ready_chime_count == chimes_before,
		"crimson stack 1 activates sculpted bead aura without full chime")
	var m_cr1 := {}
	if has_gl:
		await frames(2)
		m_cr1 = await sample_region_metrics(aura_box)
		check(int(m_cr1["count"]) > 40, "crimson stack 1 renders silk weave and diamond bead in GL")

	player.line_stacks = 2
	aura.sync_state(player, true)
	check(aura.line_stacks == 2 and aura.ready_chime_count == chimes_before,
		"crimson stack 2 keeps chime silent before max stacks")

	player.line_stacks = 3
	aura.sync_state(player, true)
	check(aura.line_stacks == 3 and aura.ready_chime_count == chimes_before + 1,
		"crimson stack 2->3 fires ready chime once and opens crown-stitch halo")
	if has_gl:
		await frames(2)
		var m_cr3 := await sample_region_metrics(aura_box)
		var crown_box := Rect2i(int(player.position.x) - 24, int(player.position.y) - 86, 48, 22)
		var m_crown := await sample_region_metrics(crown_box)
		check(int(m_cr3["count"]) > int(m_cr1["count"]) and int(m_crown["count"]) > 15,
			"crimson max stacks renders auric crown-stitch halo and richer filigree in GL")

	# 2. Lantern Phase dimming (PHASE_ALPHA_SCALE = 0.25).
	player.phase_active = true
	aura.sync_state(player, false)
	check(aura.visible and aura.phase_active and is_equal_approx(aura.visibility_alpha, 0.25),
		"PlayerSealAura dims to 0.25 visibility_alpha during phase_active")
	if has_gl:
		await frames(2)
		var m_phase := await sample_region_metrics(aura_box)
		check(int(m_phase["count"]) > 10, "dimmed phase_active aura remains smoothly visible in GL")
	player.phase_active = false
	aura.sync_state(player, false)
	check(is_equal_approx(aura.visibility_alpha, 1.0), "PlayerSealAura restores visibility_alpha=1.0 after phase")

	# 3. Reduced-flash accessibility freezes clock processing.
	player.set_meta("accessibility", {"flash_enabled": false})
	aura.sync_state(player, false)
	check(aura.reduced_flash and is_equal_approx(aura.full_pulse, 0.0) and not aura.is_processing(),
		"PlayerSealAura respects flash_enabled=false without pulse loop")
	player.set_meta("accessibility", {"flash_enabled": true})

	# 4. Heal speed wind-feathers.
	player.line_stacks = 0
	player.line_expiry = 0.0
	player.heal_speed_timer = 2.0
	aura.sync_state(player, false)
	check(aura.visible and aura.has_active_aura() and aura.heal_speed_timer > 0.0,
		"heal_speed_timer activates swept gossamer wind-feathers")
	if has_gl:
		await frames(2)
		var wind_box := Rect2i(int(player.position.x) - 45, int(player.position.y) - 24, 48, 26)
		var m_wind := await sample_region_metrics(wind_box)
		check(int(m_wind["count"]) > 25, "heal_speed_timer renders gossamer wind-feathers behind facing direction in GL")
	player.heal_speed_timer = 0.0

	# 5. Bell pressure 1..2 + heal_stability_timer ward corner shields.
	build.state.crest = "bell"
	player.apply_build_stats(build.profile())
	player.bell_pressure = 1
	aura.sync_state(player, true)
	var bell_chimes: int = aura.ready_chime_count
	check(aura.visible and aura.bell_pressure == 1, "bell pressure 1 activates bronze yoke arcs")
	player.bell_pressure = 2
	aura.sync_state(player, true)
	check(aura.visible and aura.bell_pressure == 2 and aura.ready_chime_count == bell_chimes + 1,
		"bell pressure 1->2 triggers ready chime once and double-beveled resonance arcs")
	if has_gl:
		await frames(2)
		var m_bell := await sample_region_metrics(aura_box)
		check(int(m_bell["count"]) > 80, "bell pressure 2 renders beveled bronze yoke and tick pips in GL")

	player.bell_pressure = 0
	player.heal_stability_timer = 3.0
	aura.sync_state(player, false)
	check(aura.visible and aura.has_active_aura() and aura.heal_stability_timer > 0.0,
		"heal_stability_timer activates forged iron-gold ward corner shields")
	if has_gl:
		await frames(2)
		var stab_box := Rect2i(int(player.position.x) - 34, int(player.position.y) - 22, 68, 30)
		var m_stab := await sample_region_metrics(stab_box)
		check(int(m_stab["count"]) > 50, "heal_stability_timer renders forged ward corner shields in GL")

	# 6. Full reset returns to zero-draw idle state.
	player.heal_stability_timer = 0.0
	aura.reset_visuals()
	check(not aura.visible and not aura.has_active_aura() and not aura.is_processing(),
		"reset_visuals returns PlayerSealAura to hidden sleeping zero-draw state")
	if has_gl:
		await frames(2)
		var m_reset := await sample_region_metrics(aura_box)
		check(int(m_reset["count"]) == 0, "reset PlayerSealAura draws ZERO GL pixels")
		player.sprite.visible = true


func verify_gles3_non_aa_invariants() -> void:
	var rx := RegEx.new()
	rx.compile("draw_(?:line|polyline|arc)\\([^\\)]*,\\s*true\\s*\\)")
	for script_path in [
		"res://scripts/player_dash_art.gd",
		"res://scripts/player_hook_art.gd",
		"res://scripts/player_seal_aura.gd",
	]:
		var src := FileAccess.get_file_as_string(script_path)
		check(not src.is_empty(), "readable source " + script_path)
		check(rx.search(src) == null, script_path + " contains zero GLES3 antialiased=true draw calls")
