extends SceneTree
## WP-R12-4 comprehensive validation:
## 1) player_movement_art.gd: 3-tier landing dust/shock compression, double_jump gossamer silk wings,
##    held wall_grip friction sparks, wall_jump rebound crescent, PlayerSkidDust heel-scrape streaks,
##    within SECONDARY_GROUP unit caps and reduced-flash alpha <= 0.38.
## 2) player_contact_art.gd: wall-clock advancement under Engine.time_scale = 0.05 hitstop,
##    normal vs heavy/kill double-halo crown vs cold-iron shield-deflect clang ring + ricochet sparks.
## 3) pogo_bell.gd: damped +/-14deg pendulum swing (0.65s), vibrating bronze clapper, 6 golden
##    bell-dust sparks, 2 concentric acoustic overtone rings, DECORATIVE_MOTION.enabled = false settle,
##    and invariant collision-free 56x56 pogo_bell bounce contract.
## 4) physical_drop_pickup.gd: multi-facet amber-crimson resin beads, ground contact micro-shadow,
##    spinning metallic-chitin shards, pilgrim_braid magnet_locked silk trail within POOL_CAPACITY = 16.

const MOVEMENT_ART := preload("res://scripts/player_movement_art.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const POGO_BELL := preload("res://scripts/pogo_bell.gd")
const PHYSICAL_DROPS := preload("res://scripts/physical_drop_pickup.gd")
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")

var checks := 0
var failures := 0


class QuietPlayer extends "res://scripts/player_controller.gd":
	func _should_play_sfx() -> bool:
		return false


class QuietEnemy extends "res://scripts/enemy_actor.gd":
	func _should_play_sfx() -> bool:
		return false


class StubReceiver extends Node2D:
	var is_boss := false
	var hp := 20
	var dying := false
	var last_hit_amount := 1
	var combat_visuals_paused := false


class StubBuildSystem extends RefCounted:
	var state := {"passives": []}


class StubLevel extends Node2D:
	var player: Node2D = null
	var build_system: StubBuildSystem = StubBuildSystem.new()
	var inventory_counts := {}
	var currency_count := 0
	var sfx_calls := 0

	func _add_currency(amount: int) -> void:
		currency_count += amount

	func _add_inventory_item(item_id: String, amount: int, _announce: bool = false) -> void:
		inventory_counts[item_id] = int(inventory_counts.get(item_id, 0)) + amount

	func _play_sfx_random(_keys: Array, _vol: float = -6.0) -> void:
		sfx_calls += 1

	func _refresh_hud() -> void:
		pass


class ContactDrawStage extends Node2D:
	var mode := "normal"
	var age := 0.03
	var lifetime := 0.16
	var strike_dir := Vector2.RIGHT
	var length := 18.0
	var reduced := false

	func _draw() -> void:
		CONTACT_ART.paint_contact(self, age, lifetime, strike_dir, length, reduced, mode)


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R12_4_FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in range(count):
		await physics_frame
		await process_frame


func _has_collision_descendant(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return true
	for child in node.get_children():
		if _has_collision_descendant(child):
			return true
	return false


func _retire_static_audio_caches() -> void:
	for cached_stream in AUDIO._stream_cache.values():
		if cached_stream is Object:
			RETIRE._track(cached_stream, "stream")
	for cached_voice in AUDIO._npc_voice_cache.values():
		if cached_voice is Object:
			RETIRE._track(cached_voice, "stream")
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var real_gl := DisplayServer.get_name() != "headless"

	await _verify_movement_art(real_gl)
	await _verify_contact_art(real_gl)
	await _verify_pogo_bells(real_gl)
	await _verify_physical_drops(real_gl)

	Engine.time_scale = 1.0
	DECORATIVE_MOTION.enabled = true
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	for child in root.get_children():
		child.queue_free()
	await _frames(4)
	RETIRE.retire_tree(root)
	_retire_static_audio_caches()
	BLADE_ARC._material_cache.clear()
	CONTACT_ART._add_material = null
	_check(await RETIRE.drain(self, 3000), "all audio streams and playbacks retired cleanly before exit")

	if failures > 0:
		push_error("R12_TRAVERSAL_CONTACT_BELLS_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R12_TRAVERSAL_CONTACT_BELLS_VALIDATION_PASS checks=%d real_gl=%s" % [checks, real_gl])
	quit(0)


func _verify_movement_art(real_gl: bool) -> void:
	# 1. Verify three-tier landing profile hierarchy and reduced-flash alpha cap <= 0.38.
	var p1 := MOVEMENT_ART.land_tier_profile(1)
	var p2 := MOVEMENT_ART.land_tier_profile(2)
	var p3 := MOVEMENT_ART.land_tier_profile(3)
	_check(float(p1.spread_x) < float(p2.spread_x) and float(p2.spread_x) < float(p3.spread_x),
		"landing tiers strictly scale horizontal dust spread (T1 < T2 < T3)")
	_check(int(p1.arc_count) == 1 and int(p2.arc_count) == 2 and int(p3.arc_count) == 3,
		"landing tiers escalate dust/air-cushion arc layers (1 / 2 / 3)")
	_check(int(p1.pebble_count) == 0 and int(p2.pebble_count) == 4 and int(p3.pebble_count) == 6,
		"Tier 2 and Tier 3 add progressive pebble grit counts while Tier 1 stays clean")
	_check(not bool(p1.has_shock_ellipse) and not bool(p2.has_shock_ellipse) and bool(p3.has_shock_ellipse),
		"only Tier 3 emits horizontal ground shock-compression ellipse")
	_check(MOVEMENT_ART.REDUCED_OVERLAY_ALPHA <= 0.38,
		"movement overlay reduced-flash alpha cap stays <= 0.38")

	var stage := Node2D.new()
	stage.name = "R12MovementStage"
	root.add_child(stage)
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(320, 320)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(960, 24)
	shape.shape = rect
	floor_body.add_child(shape)
	stage.add_child(floor_body)

	var player: CharacterBody2D = load("res://scenes/Player.tscn").instantiate()
	player.set_script(QuietPlayer)
	player.position = Vector2(320, 300)
	player.feel = null
	player.get_node("Camera2D").enabled = false
	stage.add_child(player)
	await _frames(3)
	player.set_physics_process(false)
	player.death_timer = 0.0
	player.ui_input_locked = false

	# Tier 1 / 2 / 3 via speed thresholds & thorn_downstrike heavy_impact override.
	var l1 := MOVEMENT_ART.land(player, 420.0, false)
	var l2 := MOVEMENT_ART.land(player, 760.0, false)
	var l3 := MOVEMENT_ART.land(player, 1180.0, false)
	var l3_thorn := MOVEMENT_ART.land(player, 350.0, true)
	_check(l1 != null and l1.land_tier == 1 and not l1.heavy and is_equal_approx(l1.size, 88.0) and l1.get_child_count() == 0,
		"Tier 1 land attaches single-unit MotionVisual (88px, 0 children)")
	_check(l2 != null and l2.land_tier == 2 and l2.heavy and is_equal_approx(l2.size, 128.0) and l2.get_child_count() == 0,
		"Tier 2 land attaches single-unit MotionVisual (128px, 0 children)")
	_check(l3 != null and l3.land_tier == 3 and l3.heavy and is_equal_approx(l3.size, 156.0) and is_equal_approx(l3.duration, 0.28),
		"Tier 3 high fall attaches 156px/0.28s MotionVisual")
	_check(l3_thorn != null and l3_thorn.land_tier == 3 and l3_thorn.heavy and is_equal_approx(l3_thorn.size, 156.0),
		"thorn_downstrike heavy_impact elevates landing directly to Tier 3")
	for node in [l1, l2, l3, l3_thorn]:
		if node != null:
			_check(int(node.get_meta("secondary_units", 0)) == 1 and node.paint_overlay.is_valid(),
				"land MotionVisual consumes exactly 1 SECONDARY_GROUP unit with valid procedural overlay")
			node.queue_redraw()
	# Frame-spike resilience: slow llvmpipe frame spikes (e.g. 0.25s delta) must clamp per-frame age <= 0.032s
	# so a Tier 1 soft land (0.18s) survives 5 spiked frames (0.16s < 0.18s) and expires cleanly on frame 6.
	if l1 != null:
		l1.set_process(false)
		l1._process(0.25) # first draw sample
		for _spike in range(5):
			l1._process(0.25)
		_check(not l1.is_queued_for_deletion() and l1.age <= 0.161 and l1.age >= 0.159,
			"Tier 1 land MotionVisual clamps slow frame spikes to 0.032s/frame and survives 5 spiked frames")
		l1._process(0.25)
		_check(l1.is_queued_for_deletion(),
			"Tier 1 land MotionVisual still expires cleanly once clamped age reaches 0.18s")
	MOVEMENT_ART.clear(player)

	# Double-jump silk wings, wall-jump rebound, and PlayerSkidDust heel streaks.
	var dj := MOVEMENT_ART.double_jump(player)
	var wj := MOVEMENT_ART.wall_jump(player, 1)
	var skid := MOVEMENT_ART.skid_dust(player, 1)
	_check(dj != null and dj.family == "double_jump" and dj.get_child_count() == 0 and int(dj.get_meta("secondary_units", 0)) == 1,
		"double_jump spawns 1-unit silk-wing MotionVisual without extra children")
	_check(wj != null and wj.family == "wall_grip" and not wj.held and wj.get_child_count() == 0 and int(wj.get_meta("secondary_units", 0)) == 1,
		"wall_jump spawns 1-unit rebound crescent MotionVisual")
	_check(skid != null and skid.name == "PlayerSkidDust" and not skid.has_meta("player_movement_art") and skid.get_child_count() == 0 and int(skid.get_meta("secondary_units", 0)) == 1,
		"PlayerSkidDust stays untagged as movement_art, 0 children, 1 SECONDARY_GROUP unit")

	# Reduced-flash clamping check on newly spawned land + skid + double_jump.
	player.set_meta("accessibility", {"flash_enabled": false})
	var dj_low := MOVEMENT_ART.double_jump(player)
	var l3_low := MOVEMENT_ART.land(player, 1200.0, false)
	var skid_low := MOVEMENT_ART.skid_dust(player, -1)
	_check(dj_low != null and dj_low.reduced and dj_low.frame == 3 and dj_low.opacity <= 0.4,
		"reduced-flash double_jump uses bounded cel 3 and low opacity")
	_check(l3_low != null and l3_low.reduced and l3_low.frame == 3 and l3_low.opacity <= 0.4,
		"reduced-flash Tier 3 land uses bounded cel 3 and low opacity")
	_check(skid_low != null and skid_low.reduced and skid_low.frame == 3 and skid_low.opacity <= 0.30,
		"reduced-flash PlayerSkidDust clamps opacity <= 0.30")
	player.set_meta("accessibility", {"flash_enabled": true})

	# Real GL pixel draw check across all movement art overlays (forced draw works under --disable-render-loop).
	if real_gl:
		var view := SubViewport.new()
		view.size = Vector2i(260, 180)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var bg := Polygon2D.new()
		bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(260, 0), Vector2(260, 180), Vector2(0, 180)])
		bg.color = Color("121820")
		view.add_child(bg)
		var probe_canvas := Node2D.new()
		probe_canvas.position = Vector2(130, 120)
		view.add_child(probe_canvas)
		await process_frame
		var t1_lit := await _sample_movement_overlay_pixels(view, probe_canvas, "land", 1, false, false, 1, 0.06, 0.18, false)
		var t3_lit := await _sample_movement_overlay_pixels(view, probe_canvas, "land", 3, true, false, 1, 0.09, 0.28, false)
		var dj_lit := await _sample_movement_overlay_pixels(view, probe_canvas, "double_jump", 0, false, false, 1, 0.08, 0.24, false)
		var wg_lit := await _sample_movement_overlay_pixels(view, probe_canvas, "wall_grip", 0, false, true, 1, 0.12, 0.24, false)
		var wj_lit := await _sample_movement_overlay_pixels(view, probe_canvas, "wall_grip", 0, false, false, 1, 0.07, 0.24, false)
		var sk_lit := await _sample_skid_overlay_pixels(view, probe_canvas, 1, 0.06, 0.20, false)
		_check(t1_lit > 10 and t3_lit > t1_lit, "Real GL Tier 3 landing renders broader dust/shock compression pixels than Tier 1 (%d > %d)" % [t3_lit, t1_lit])
		_check(dj_lit > 40 and wg_lit > 10 and wj_lit > 25 and sk_lit > 15,
			"Real GL renders distinct pixels for double_jump wings (%d), wall_grip sparks (%d), wall_jump rebound (%d), and skid streaks (%d)" % [dj_lit, wg_lit, wj_lit, sk_lit])
		view.queue_free()

	POLICY.clear_secondary(player)
	MOVEMENT_ART.clear(player)
	RETIRE.retire_tree(stage)
	stage.queue_free()
	await _frames(3)


func _sample_movement_overlay_pixels(view: SubViewport, host: Node2D, family: String, tier: int, heavy: bool, held: bool, dir: int, age: float, duration: float, reduced: bool) -> int:
	var drawer := Node2D.new()
	host.add_child(drawer)
	drawer.draw.connect(func() -> void:
		MOVEMENT_ART.paint_motion_overlay(drawer, family, tier, heavy, held, dir, age, duration, reduced)
	)
	drawer.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)
	var img := view.get_texture().get_image()
	drawer.free()
	return _count_non_bg_pixels(img, img.get_pixel(2, 2))


func _sample_skid_overlay_pixels(view: SubViewport, host: Node2D, dir: int, age: float, duration: float, reduced: bool) -> int:
	var drawer := Node2D.new()
	host.add_child(drawer)
	drawer.draw.connect(func() -> void:
		MOVEMENT_ART.paint_skid_overlay(drawer, dir, age, duration, reduced)
	)
	drawer.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)
	var img := view.get_texture().get_image()
	drawer.free()
	return _count_non_bg_pixels(img, img.get_pixel(2, 2))


func _count_non_bg_pixels(img: Image, bg: Color) -> int:
	if img == null or img.is_empty():
		return 0
	var count := 0
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var px := img.get_pixel(x, y)
			if absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b) > 0.08:
				count += 1
	return count


func _verify_contact_art(real_gl: bool) -> void:
	# 1. Verify silhouette tier hierarchy profiles and reduced-flash alpha <= 0.38.
	var p_norm := CONTACT_ART.contact_tier_profile("normal")
	var p_heavy := CONTACT_ART.contact_tier_profile("heavy")
	var p_kill := CONTACT_ART.contact_tier_profile("kill")
	var p_guard := CONTACT_ART.contact_tier_profile("front_guard")
	_check(int(p_norm.concentric_rings) == 1 and not bool(p_norm.has_crown) and bool(p_norm.has_crimson_droplets),
		"normal contact profile uses single shockwave and crimson silk droplets without crown")
	_check(int(p_heavy.concentric_rings) == 2 and bool(p_heavy.has_crown) and int(p_heavy.crown_spikes) == 4,
		"heavy contact profile upgrades to double-halo impact crown")
	_check(int(p_kill.concentric_rings) == 2 and bool(p_kill.has_crown) and int(p_kill.crown_spikes) == 6 and int(p_kill.silk_droplets) == 8,
		"kill contact profile uses 6-spike finisher crown and 8 silk droplets")
	_check(String(p_guard.kind) == "guard" and int(p_guard.concentric_rings) == 2 and int(p_guard.ricochet_sparks) == 7 and not bool(p_guard.has_crimson_droplets),
		"front_guard deflect profile uses 2 concentric cold-iron rings + 7 ricochet sparks with zero crimson droplets")
	_check(CONTACT_ART.REDUCED_MAX_ALPHA <= 0.38, "contact reduced-flash alpha ceiling stays <= 0.38")

	var stage := Node2D.new()
	stage.name = "R12ContactStage"
	root.add_child(stage)

	# 2. Verify ReceiverContact tier inference & refinement (without resetting age or length!).
	var mob := StubReceiver.new()
	mob.hp = 10
	mob.last_hit_amount = 1
	stage.add_child(mob)
	var serial1 := CONTACT_ART.begin_receiver_call(mob)
	var mark1 := CONTACT_ART.receiver_hit(mob, 1, serial1)
	_check(mark1 != null and mark1.impact_tier == "normal" and is_equal_approx(mark1.length, 17.0) and mark1.get_child_count() == 0,
		"normal mob receiver_hit spawns 1-unit ReceiverContact in normal tier")
	var orig_age: float = mark1.age
	var orig_len: float = mark1.length
	var refined := CONTACT_ART.refine_receiver(mob, serial1, Vector2(120, 90), Vector2.RIGHT, &"attack_2", {})
	_check(refined == mark1 and mark1.impact_tier == "heavy" and mark1.age == orig_age and mark1.length == orig_len,
		"refine_receiver promotes attack_2 to heavy tier without altering age or length")

	mob.hp = 0
	mob.dying = true
	var serial2 := CONTACT_ART.begin_receiver_call(mob)
	var kill_mark := CONTACT_ART.receiver_hit(mob, -1, serial2)
	_check(kill_mark != null and kill_mark.impact_tier == "kill",
		"lethal receiver_hit automatically selects kill finisher tier")

	# 3. Verify wall-clock advancement under Engine.time_scale = 0.05 hitstop (both scaled delta & Time.get_ticks_usec override!).
	Engine.time_scale = 0.05
	mark1.set_process(false)
	mark1.wall_clock_override_usec = 5_000_000
	mark1._process(0.0) # initial sample frame
	for step in range(6):
		mark1.wall_clock_override_usec = 5_000_000 + (step + 1) * 30_000 # +30ms real wall clock each tick with delta=0!
		mark1._process(0.0)
	_check(mark1.is_queued_for_deletion(),
		"ReceiverContact advances and retires via real wall-clock under Engine.time_scale=0.05 even with zero scaled delta")

	# Verify combat_visuals_paused freezes wall-clock contact cleanly.
	var paused_mob := StubReceiver.new()
	paused_mob.combat_visuals_paused = true
	stage.add_child(paused_mob)
	var s_pause := CONTACT_ART.begin_receiver_call(paused_mob)
	var p_mark := CONTACT_ART.receiver_hit(paused_mob, 1, s_pause)
	p_mark.set_process(false)
	p_mark.wall_clock_override_usec = 8_000_000
	p_mark._process(0.001)
	p_mark.wall_clock_override_usec = 8_500_000
	p_mark._process(0.001)
	_check(is_zero_approx(p_mark.age) and not p_mark.is_queued_for_deletion(),
		"combat_visuals_paused freezes ReceiverContact wall-clock cleanly")

	# 4. Verify GuardDeflectSpark (spawn_guard_deflect) under Engine.time_scale = 0.05 hitstop.
	var deflect := CONTACT_ART.spawn_guard_deflect(stage, Vector2(180, 120), Vector2.RIGHT)
	_check(deflect != null and deflect.name == "GuardDeflectSpark" and deflect.is_in_group(POLICY.CONTACT_GROUP) and deflect.get_child_count() == 0 and deflect.z_index == POLICY.CONTACT_Z and deflect.has_meta("guard_deflect_spark") and not deflect.has_meta("delivered_contact_art"),
		"spawn_guard_deflect attaches 1-slot GuardDeflectSpark in CONTACT_GROUP at CONTACT_Z without delivered_contact_art meta")
	deflect.set_process(false)
	deflect.wall_clock_override_usec = 9_000_000
	deflect._process(0.0)
	for step in range(8):
		deflect.wall_clock_override_usec = 9_000_000 + (step + 1) * 30_000
		deflect._process(0.0)
	_check(deflect.is_queued_for_deletion(),
		"GuardDeflectSpark advances and retires via wall-clock during Engine.time_scale=0.05 hitstop")
	Engine.time_scale = 1.0

	# 4b. End-to-end shielded EnemyActor take_hit() and live Player frontal attack deflection flow.
	CONTACT_ART.clear_receiver(mob)
	CONTACT_ART.clear_receiver(paused_mob)
	await _frames(1)
	var guard_foe := QuietEnemy.new()
	guard_foe.configure({"id": "r12_guard_probe", "hp": 20, "kind": "moss_larva"}, "", false, {"front_guard": true})
	guard_foe.position = Vector2(292.0, 260.0)
	stage.add_child(guard_foe)
	guard_foe.set_physics_process(false)
	guard_foe.contact_timer = 1000.0
	guard_foe.ai_profile["front_guard"] = true
	guard_foe.active_attack = {"type": "guard"}
	guard_foe.state = "windup"
	guard_foe.state_timer = 0.40
	guard_foe.direction = -1
	guard_foe.take_hit(1, 1)
	var direct_spark := guard_foe.get_node_or_null("GuardDeflectSpark")
	var direct_legacy_lines := 0
	for child in guard_foe.get_children():
		if child is Line2D:
			direct_legacy_lines += 1
	_check(guard_foe.hp == 20 and guard_foe.state_timer <= 0.085,
		"shielded enemy frontal take_hit rejects damage and shortens guard riposte windup")
	_check(direct_spark != null and direct_spark is CONTACT_ART.GuardDeflectSpark and not (direct_spark is Line2D) and direct_spark.has_meta("guard_deflect_spark") and not direct_spark.has_meta("delivered_contact_art") and direct_spark.is_in_group(POLICY.CONTACT_GROUP) and direct_spark.z_index == POLICY.CONTACT_Z and direct_spark.strike_direction.is_equal_approx(Vector2.RIGHT) and direct_legacy_lines == 0,
		"shielded enemy take_hit spawns CONTACT_ART GuardDeflectSpark with zero legacy Line2D")
	guard_foe.reset_for_respawn()
	var after_respawn_spark := guard_foe.get_node_or_null("GuardDeflectSpark")
	_check(after_respawn_spark == null or after_respawn_spark.is_queued_for_deletion(),
		"enemy respawn cleans up GuardDeflectSpark cleanly")
	await _frames(1)

	var guard_player: CharacterBody2D = load("res://scenes/Player.tscn").instantiate()
	guard_player.set_script(QuietPlayer)
	guard_player.position = Vector2(240.0, 300.0)
	guard_player.feel = null
	guard_player.get_node("Camera2D").enabled = false
	stage.add_child(guard_player)
	await _frames(2)
	guard_player.set_physics_process(false)
	guard_player.facing = 1
	guard_player.velocity = Vector2.ZERO
	guard_foe.position = Vector2(292.0, 260.0)
	guard_foe.hp = 20
	guard_foe.ai_profile["front_guard"] = true
	guard_foe.active_attack = {"type": "guard"}
	guard_foe.state = "active"
	guard_foe.direction = -1
	guard_player._start_attack(&"attack_1", true, Vector2.RIGHT)
	guard_player.velocity = Vector2.ZERO
	guard_player._update_attack(guard_player.attack_windup + 0.002)
	var live_spark := guard_foe.get_node_or_null("GuardDeflectSpark")
	var live_legacy_lines := 0
	for child in guard_foe.get_children():
		if child is Line2D:
			live_legacy_lines += 1
	var delivered_imprints := get_nodes_in_group(POLICY.CONTACT_GROUP).filter(func(n: Node) -> bool:
		return n.has_meta("delivered_contact_art") and not n.is_queued_for_deletion())
	_check(guard_foe.hp == 20 and is_equal_approx(guard_player.velocity.x, -185.0),
		"live player frontal slash into shielded enemy rejects damage and applies -185 px/s recoil")
	_check(live_spark != null and not live_spark.is_queued_for_deletion() and live_spark is CONTACT_ART.GuardDeflectSpark and not (live_spark is Line2D) and live_spark.has_meta("guard_deflect_spark") and not live_spark.has_meta("delivered_contact_art") and delivered_imprints.is_empty() and live_legacy_lines == 0,
		"live player frontal shield block spawns GuardDeflectSpark with 0 legacy Line2D and 0 delivered_contact_art imprints")
	POLICY.clear_secondary(guard_player)
	CONTACT_ART.clear_player(guard_player)
	RETIRE.retire_tree(guard_player)
	RETIRE.retire_tree(guard_foe)
	guard_player.queue_free()
	guard_foe.queue_free()
	await _frames(2)

	# 5. Real GL pixel distinction: confirmed crimson/gold hit vs cold-iron shield deflect + reduced-flash material check.
	if real_gl:
		var view := SubViewport.new()
		view.size = Vector2i(220, 220)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var bg := Polygon2D.new()
		bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(220, 0), Vector2(220, 220), Vector2(0, 220)])
		bg.color = Color("0c1016")
		view.add_child(bg)
		var drawer := ContactDrawStage.new()
		drawer.position = Vector2(110, 110)
		view.add_child(drawer)
		await process_frame

		drawer.mode = "normal"; drawer.age = 0.04; drawer.reduced = false; drawer.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var normal_img := view.get_texture().get_image()
		var normal_stats := _analyze_contact_image(normal_img, normal_img.get_pixel(2, 2))

		drawer.mode = "kill"; drawer.age = 0.04; drawer.reduced = false; drawer.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var kill_img := view.get_texture().get_image()
		var kill_stats := _analyze_contact_image(kill_img, kill_img.get_pixel(2, 2))

		drawer.mode = "guard"; drawer.age = 0.04; drawer.reduced = false; drawer.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var guard_img := view.get_texture().get_image()
		var guard_stats := _analyze_contact_image(guard_img, guard_img.get_pixel(2, 2))

		drawer.mode = "guard"; drawer.age = 0.04; drawer.reduced = true; drawer.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var guard_low_img := view.get_texture().get_image()
		var guard_low_stats := _analyze_contact_image(guard_low_img, guard_low_img.get_pixel(2, 2))
		_check(drawer.material == null, "reduced-flash guard deflect clears additive CanvasItemMaterial")

		_check(normal_stats.lit > 40 and kill_stats.lit > normal_stats.lit,
			"Real GL kill impact crown covers broader impact area than normal hit (%d > %d)" % [kill_stats.lit, normal_stats.lit])
		_check(normal_stats.warm_bias > 0.0 and guard_stats.cool_bias > 0.0 and guard_stats.lit > 40,
			"Real GL distinguishes warm crimson-ivory hits (warm=%.2f) from cold-iron shield deflect rings (cool=%.2f, lit=%d)" % [normal_stats.warm_bias, guard_stats.cool_bias, guard_stats.lit])
		_check(guard_low_stats.lit > 15 and guard_low_stats.peak < guard_stats.peak,
			"Real GL reduced-flash guard deflect remains visible while suppressing peak brightness (%.2f < %.2f)" % [guard_low_stats.peak, guard_stats.peak])
		view.queue_free()

	CONTACT_ART.clear_receiver(mob)
	CONTACT_ART.clear_receiver(paused_mob)
	stage.queue_free()
	await _frames(3)


func _analyze_contact_image(img: Image, bg: Color) -> Dictionary:
	var lit := 0
	var warm_sum := 0.0
	var cool_sum := 0.0
	var peak := 0.0
	if img == null or img.is_empty():
		return {"lit": 0, "warm_bias": 0.0, "cool_bias": 0.0, "peak": 0.0}
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var px := img.get_pixel(x, y)
			var diff := absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b)
			if diff > 0.10:
				lit += 1
				peak = maxf(peak, maxf(px.r, maxf(px.g, px.b)))
				if px.r > px.b + 0.06:
					warm_sum += px.r - px.b
				elif px.b > px.r + 0.04:
					cool_sum += px.b - px.r
	return {"lit": lit, "warm_bias": warm_sum, "cool_bias": cool_sum, "peak": peak}


func _verify_pogo_bells(real_gl: bool) -> void:
	var stage := Node2D.new()
	stage.name = "R12PogoBellStage"
	root.add_child(stage)

	var bell: Node2D = POGO_BELL.new()
	bell.name = "ProbePogoBell"
	bell.kind = "bell_clapper"
	bell.position = Vector2(220, 180)
	bell.chain_length = 72.0
	bell.anchored_to_ceiling = true
	stage.add_child(bell)
	await _frames(2)

	# 1. Group, collision-free, and exact 56x56 bounce surface invariants.
	var surface: Rect2 = bell.get_pogo_surface_rect()
	_check(bell.is_in_group(POGO_BELL.GROUP) and not bell.is_in_group("hazard") and not bell.is_in_group("pogo_surface"),
		"PogoBell belongs strictly to pogo_bell group and stays out of hazard/pogo_surface")
	_check(not _has_collision_descendant(bell), "PogoBell mounts zero colliders")
	_check(surface == Rect2(Vector2(220, 180) - Vector2(28, 28), Vector2(56, 56)),
		"PogoBell preserves exact 56x56 bounce surface coordinates")

	# 2. trigger_ring(1): damped +/-14deg pendulum oscillation over 0.65s + clapper vibration + 2 concentric overtone rings.
	DECORATIVE_MOTION.enabled = true
	bell.set_process(false)
	bell.trigger_ring(1)
	_check(is_equal_approx(bell.ring_timer, POGO_BELL.RING_DURATION) and is_equal_approx(POGO_BELL.RING_DURATION, 0.65),
		"trigger_ring starts 0.65s harmonic resonance window")
	_check(bell.sway_angle > 0.0 and absf(bell.sway_angle) <= POGO_BELL.MAX_SWAY_RAD + 0.0001,
		"initial pendulum tilt stays within +/-14 deg cap")

	var max_abs_angle: float = absf(float(bell.sway_angle))
	var saw_positive: bool = float(bell.sway_angle) > 0.02
	var saw_negative := false
	var saw_clapper_vibration: bool = absf(float(bell.clapper_offset_x)) > 0.5
	var saw_two_rings := false
	var ring0_prev := 0.0
	var ring0_expanded := false
	for step in range(42):
		bell._process(1.0 / 60.0)
		max_abs_angle = maxf(max_abs_angle, absf(bell.sway_angle))
		if bell.sway_angle > 0.02:
			saw_positive = true
		if bell.sway_angle < -0.02:
			saw_negative = true
		if absf(bell.clapper_offset_x) > 0.25:
			saw_clapper_vibration = true
		var radii: Array[float] = bell.overtone_ring_radii()
		if radii.size() >= 1:
			if ring0_prev > 0.0 and radii[0] > ring0_prev + 0.1:
				ring0_expanded = true
			ring0_prev = radii[0]
		if radii.size() == 2 and radii[0] > radii[1]:
			saw_two_rings = true
	_check(saw_positive and saw_negative and max_abs_angle <= POGO_BELL.MAX_SWAY_RAD + 0.0001,
		"PogoBell oscillates smoothly across positive/negative pendulum swing within +/-14 deg (peak=%.3f rad)" % max_abs_angle)
	_check(saw_clapper_vibration, "PogoBell drives vibrating bronze clapper offset during ring")
	_check(saw_two_rings and ring0_expanded, "PogoBell emits 2 concentric expanding acoustic overtone rings")
	_check(is_zero_approx(bell.ring_timer) and absf(bell.sway_angle) < 0.05,
		"PogoBell resonance decays cleanly over 0.65s window")

	# 3. DECORATIVE_MOTION.enabled = false settles active oscillation cleanly and blocks new swings.
	bell.trigger_ring(-1)
	_check(bell.ring_timer > 0.0 and absf(bell.sway_angle) > 0.01, "second trigger_ring restarts pendulum swing")
	DECORATIVE_MOTION.enabled = false
	bell._process(1.0 / 60.0)
	_check(is_zero_approx(bell.sway_angle) and is_zero_approx(bell.ring_timer) and is_zero_approx(bell.clapper_offset_x) and not bell.is_processing(),
		"disabling DECORATIVE_MOTION settles active PogoBell oscillation cleanly to rest")
	bell.trigger_ring(1)
	_check(is_zero_approx(bell.sway_angle) and is_zero_approx(bell.ring_timer) and bell.overtone_ring_radii().is_empty(),
		"trigger_ring under DECORATIVE_MOTION.enabled=false remains motionless")
	DECORATIVE_MOTION.enabled = true

	# 4. Live downward/diagonal dive-slash pogo detection on PogoBell.
	var player: CharacterBody2D = load("res://scenes/Player.tscn").instantiate()
	player.set_script(QuietPlayer)
	player.position = bell.position + Vector2(-12.0, -32.0)
	player.velocity = Vector2(60.0, 140.0)
	player.feel = null
	player.get_node("Camera2D").enabled = false
	stage.add_child(player)
	await _frames(2)
	player.set_physics_process(false)
	player.air_jump_available = false
	player.energy = 0
	var diag_dive := Vector2(0.45, 0.89).normalized()
	player._start_attack(&"attack_1", false, diag_dive)
	player._update_attack(player.attack_windup + 0.001)
	_check(player.attack_pogo_paid and player.velocity.y < -300.0 and player.air_jump_available and player.energy == 0,
		"diagonal dive-slash pogos off PogoBell cleanly with zero energy farm")
	_check(bell.strike_count == 1 and bell.ring_timer > 0.0 and absf(bell.sway_angle) > 0.01,
		"live dive-slash strike triggers PogoBell pendulum swing and overtone resonance")
	player.attack_pogo_paid = false
	var struck := POGO_BELL.try_trigger_player_pogo(player, [bell])
	_check(struck == bell and bell.strike_count == 2,
		"PogoBellContainer fallback hook also detects active diagonal dive-slash cleanly")

	# 5. Real GL draw check across all 6 regional bell kinds while ringing.
	if real_gl:
		var view := SubViewport.new()
		view.size = Vector2i(200, 200)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var bg := Polygon2D.new()
		bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(200, 0), Vector2(200, 200), Vector2(0, 200)])
		bg.color = Color("10151c")
		view.add_child(bg)
		for kind_name in ["bell_clapper", "valve_lantern", "archive_censer", "thorn_bud", "ember_brazier", "crown_chime"]:
			var b_probe: Node2D = POGO_BELL.new()
			b_probe.kind = kind_name
			b_probe.position = Vector2(100, 110)
			b_probe.chain_length = 64.0
			view.add_child(b_probe)
			b_probe.set_process(false)
			b_probe.trigger_ring(1)
			b_probe._process(0.18)
			b_probe.queue_redraw()
			await process_frame
			RenderingServer.force_draw(false)
			var bell_img := view.get_texture().get_image()
			var lit := _count_non_bg_pixels(bell_img, bell_img.get_pixel(2, 2))
			_check(lit > 60, "Real GL renders ringing PogoBell kind=%s with overtone rings & sparks (%d lit)" % [kind_name, lit])
			b_probe.free()
		view.queue_free()

	RETIRE.retire_tree(stage)
	stage.queue_free()
	await _frames(3)


func _verify_physical_drops(real_gl: bool) -> void:
	var level := StubLevel.new()
	level.name = "R12DropLevel"
	root.add_child(level)

	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(300, 280)
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(900, 24)
	shape.shape = rect
	floor_body.add_child(shape)
	level.add_child(floor_body)

	var player := StubReceiver.new()
	player.hp = 5
	player.position = Vector2(120, 260)
	player.set_meta("accessibility", {"flash_enabled": true})
	level.add_child(player)
	level.player = player
	await _frames(2)

	# 1. Verify fixed POOL_CAPACITY = 16 under heavy overflow (24 spawns settle oldest cleanly, zero lost value).
	for i in range(24):
		PHYSICAL_DROPS.spawn_drop(level, Vector2(360 + float(i % 6) * 8.0, 220), "resin" if i % 2 == 0 else "shard", 1, Vector2(35.0, -140.0))
	var pool := level.get_node_or_null(PHYSICAL_DROPS.POOL_NODE_NAME) as Node2D
	_check(pool != null and pool.get_child_count() == PHYSICAL_DROPS.POOL_CAPACITY and PHYSICAL_DROPS.POOL_CAPACITY == 16,
		"PhysicalDropPool strictly maintains POOL_CAPACITY = 16 under 24-drop burst")
	_check(PHYSICAL_DROPS.active_count(level) == 16 and level.currency_count + int(level.inventory_counts.get("shell_shards", 0)) == 8,
		"pool overflow settles oldest 8 drops cleanly with zero value loss")
	var all_slots_childless := true
	for slot in pool.get_children():
		if slot.get_child_count() != 0:
			all_slots_childless = false
	_check(all_slots_childless, "every DropSlot renders procedurally with zero extra child nodes")

	# 2. Verify aerial drop has no floating shadow before floor contact, ground shadow during bounce -> floor rest, then magnet_locked silk trail.
	PHYSICAL_DROPS.clear_all(level)
	var resin_drop := PHYSICAL_DROPS.spawn_drop(level, Vector2(340, 220), "resin", 1, Vector2(20.0, -120.0))
	var shard_drop := PHYSICAL_DROPS.spawn_drop(level, Vector2(360, 220), "shard", 1, Vector2(-15.0, -130.0))
	_check(resin_drop != null and shard_drop != null, "resin bead and shard splinter activate cleanly")
	var shadow_pre_hit: Dictionary = resin_drop.ground_shadow_metrics()
	_check(not resin_drop.has_floor_hint and not bool(shadow_pre_hit.visible),
		"freshly spawned aerial drop defaults has_floor_hint=false and hides floating mid-air shadow before floor contact")
	var shadow_bounce: Dictionary = {}
	for _step in range(70):
		if resin_drop.active_drop:
			resin_drop._physics_process(1.0 / 60.0)
			if shadow_bounce.is_empty() and resin_drop.bounce_count >= 1 and not resin_drop.resting_on_floor:
				shadow_bounce = resin_drop.ground_shadow_metrics()
		if shard_drop.active_drop:
			shard_drop._physics_process(1.0 / 60.0)
	_check(not shadow_bounce.is_empty() and bool(shadow_bounce.visible) and float(shadow_bounce.rx) > 0.0,
		"bouncing resin drop projects ground contact micro-shadow once floor contact is established")
	var shadow_rest: Dictionary = resin_drop.ground_shadow_metrics()
	_check(resin_drop.resting_on_floor and resin_drop.has_floor_hint and bool(shadow_rest.visible) and float(shadow_rest.alpha) >= float(shadow_bounce.get("alpha", 0.0)) - 0.01,
		"resting resin bead anchors full-opacity ground contact micro-shadow directly beneath bead")

	# Equip pilgrim_braid and step magnetic homing to verify magnet_locked ribbon trail and clean reset.
	level.build_system.state["passives"] = ["pilgrim_braid"]
	player.position = Vector2(180, 260)
	var saw_magnet_trail := false
	var shadow_hidden_on_magnet := false
	var trail_max_observed := 0
	for _step in range(30):
		if resin_drop.active_drop:
			resin_drop._physics_process(1.0 / 60.0)
			if resin_drop.magnet_locked:
				trail_max_observed = maxi(trail_max_observed, resin_drop.magnet_trail.size())
				if resin_drop.magnet_trail.size() >= 2:
					saw_magnet_trail = true
				if not bool(resin_drop.ground_shadow_metrics().visible):
					shadow_hidden_on_magnet = true
	_check(saw_magnet_trail and trail_max_observed <= PHYSICAL_DROPS.MAGNET_TRAIL_MAX and shadow_hidden_on_magnet,
		"pilgrim_braid magnet_locked builds bounded silk magnetism trail (max=%d) and hides floor shadow" % trail_max_observed)
	_check(not resin_drop.active_drop and resin_drop.magnet_trail.is_empty(),
		"collected drop deactivates cleanly and clears magnet_trail for pool reuse")

	# 3. Real GL rendering check for faceted resin bead, spinning shard splinter, and magnet_locked silk ribbon.
	if real_gl:
		var view := SubViewport.new()
		view.size = Vector2i(160, 120)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var bg := Polygon2D.new()
		bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(160, 0), Vector2(160, 120), Vector2(0, 120)])
		bg.color = Color("0e131a")
		view.add_child(bg)
		var drop_view := Node2D.new()
		drop_view.set_script(PHYSICAL_DROPS)
		drop_view.position = Vector2(96, 60)
		view.add_child(drop_view)
		await process_frame

		drop_view._activate(level, Vector2(96, 60), "resin", 1, Vector2.ZERO)
		drop_view.set_physics_process(false)
		drop_view.resting_on_floor = true
		drop_view.floor_hint_y = 65.0
		drop_view.has_floor_hint = true
		drop_view.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var resin_img := view.get_texture().get_image()
		var resin_lit := _count_non_bg_pixels(resin_img, resin_img.get_pixel(2, 2))

		drop_view.drop_kind = "shard"
		drop_view.resting_on_floor = false
		drop_view.age = 0.25
		drop_view.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var shard_img := view.get_texture().get_image()
		var shard_lit := _count_non_bg_pixels(shard_img, shard_img.get_pixel(2, 2))

		drop_view.drop_kind = "resin"
		drop_view.magnet_locked = true
		drop_view.magnet_heading = Vector2.RIGHT
		drop_view.magnet_trail = PackedVector2Array([Vector2(48, 66), Vector2(64, 63), Vector2(80, 61), Vector2(92, 60)])
		drop_view.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
		var ribbon_img := view.get_texture().get_image()
		var ribbon_lit := _count_non_bg_pixels(ribbon_img, ribbon_img.get_pixel(2, 2))

		_check(resin_lit >= 18 and shard_lit >= 14 and ribbon_lit > resin_lit,
			"Real GL renders faceted resin (%d), spinning shard (%d), and golden-crimson magnet ribbon (%d)" % [resin_lit, shard_lit, ribbon_lit])
		drop_view._deactivate()
		view.queue_free()

	PHYSICAL_DROPS.clear_all(level)
	RETIRE.retire_tree(level)
	level.queue_free()
	await _frames(3)
