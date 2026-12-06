extends SceneTree
## Production attacks must stay free of decorative Line2D/ACTION_TRACE_GROUP clutter
## while reviving the authored 6-cel Row 1 needle arc on PlayerBladeArc.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const BLADE_ARC := preload("res://scripts/player_blade_arc.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const PLAYER_EFFECTS := preload("res://scripts/player_effects.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
class QuietPlayer extends "res://scripts/player_controller.gd":
	func _should_play_sfx() -> bool: return false
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func frames(count: int) -> void:
	for index in count: await physics_frame; await process_frame
func live_lines(player: Node) -> Array:
	return player.find_children("*","Line2D",true,false).filter(func(n):return not n.is_queued_for_deletion())
func run() -> void:
	var arena := Node2D.new(); root.add_child(arena)
	var floor_body := StaticBody2D.new(); arena.add_child(floor_body)
	var shape := CollisionShape2D.new(); var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(1600,20); shape.shape = rectangle
	floor_body.position = Vector2(0,10); floor_body.add_child(shape)
	var player = load("res://scenes/Player.tscn").instantiate()
	player.set_script(QuietPlayer); arena.add_child(player)
	player.feel = null; player.get_node("Camera2D").enabled = false
	await frames(4)
	for crest in ["crimson","bell","salt"]:
		player.apply_build_stats({"crest_id":crest,"crimson_repaired":true})
		for airborne in [false,true]:
			for facing in [1,-1]:
				for direction in [Vector2(facing,0),Vector2.UP,Vector2.DOWN]:
					player._reset_traversal_state(); player.hurt_timer=0; player.arrival_guard_timer=0
					player.position=Vector2(0,-180 if airborne else 0); player.velocity=Vector2.ZERO
					player.set_physics_process(true); await frames(3); player.set_physics_process(false)
					check(player.is_on_floor()==not airborne,"fixture establishes actual ground/air contact")
					player.facing=facing; player.sprite.flip_h=facing<0
					player._start_attack(&"attack_1",false,direction)
					var before: Array=[player.attack_duration,player.attack_windup,player.attack_active_time,player.attack_damage,player.attack_range,player.attack_height,player.energy,player.hp]
					var prior_lines := live_lines(player)
					var dt: float=player.attack_duration/16.0
					var saw_active_arc := false
					for tick in 18:
						if tick>0: player._update_attack(dt)
						player._update_animation(0)
						check(player.get_node_or_null("AttackSlashVfx")==null,"no basic ribbon at any attack phase")
						check(player.sprite.get_child_count()==0,"AnimatedSprite2D stays free of blade children")
						check(live_lines(player).all(func(n):return prior_lines.has(n)),"attack allocates no line or ring fallback")
						check(get_nodes_in_group(POLICY.ACTION_TRACE_GROUP).filter(func(n):return not n.is_queued_for_deletion()).is_empty(),"seal cues add no decorative attack trace")
						var arc = player.get_node_or_null("PlayerBladeArc")
						if not player.attack_vfx_started:
							check(arc == null or not arc.visible, "anticipation/windup keeps PlayerBladeArc invisible")
						elif crest != "bell" and player.attack_timer > 0.0 and arc != null and arc.visible:
							saw_active_arc = true
							check(arc.get_parent() == player and not arc.z_as_relative and arc.z_index == 60, "PlayerBladeArc mounts on Player at z_index 60")
							check(arc.get_child_count() == 0 and not arc.is_in_group(POLICY.ACTION_TRACE_GROUP) and not arc.is_in_group(POLICY.SECONDARY_GROUP) and not arc.is_in_group(POLICY.CONTACT_GROUP), "PlayerBladeArc consumes zero restricted VFX group slots")
							check(arc.arc_span >= 116.0 and arc.arc_span <= 138.0, "PlayerBladeArc adapts span within 116..138px")
							check(is_equal_approx(wrapf(arc.rotation - direction.angle(), -PI, PI), 0.0), "PlayerBladeArc aligns with strike direction")
					if crest != "bell":
						check(saw_active_arc, crest + " basic attack_1 activates authored PlayerBladeArc")
					var post_arc = player.get_node_or_null("PlayerBladeArc")
					check(post_arc == null or not post_arc.visible, "completed swing hides PlayerBladeArc immediately")
					check(before==[player.attack_duration,player.attack_windup,player.attack_active_time,player.attack_damage,player.attack_range,player.attack_height,player.energy,player.hp],"blade arc preserves timing, geometry, HP and whiff energy")
					check(player.attack_timer<=0 and player.attack_shape.disabled,"attack still completes and closes its damage window")
					await process_frame

	# Verify 6-cel Row 1 progression over 0.15s, diagonal dive angle, alternating parity, and single reused node.
	player._reset_traversal_state()
	player.apply_build_stats({"crest_id":"crimson","crimson_repaired":true})
	player.facing = 1; player.sprite.flip_h = false
	var observed_signs: Array[float] = []
	for combo_idx in 4:
		player._reset_traversal_state()
		player._start_attack(&"attack_1", false, Vector2.RIGHT)
		player._update_attack(player.attack_windup + 0.001)
		player._update_animation(0)
		var arc = player.get_node_or_null("PlayerBladeArc")
		check(arc != null and arc.visible and arc.active_swing, "combo swing %d activates PlayerBladeArc" % combo_idx)
		if arc != null:
			observed_signs.append(arc.arc_sign)
	check(observed_signs.size() == 4 and is_equal_approx(absf(observed_signs[0]), 1.0)
		and is_equal_approx(observed_signs[1], -observed_signs[0])
		and is_equal_approx(observed_signs[2], observed_signs[0])
		and is_equal_approx(observed_signs[3], -observed_signs[0]),
		"consecutive basic attacks alternate arc_sign (+1 / -1) for up/down sword dance")
	check(player.find_children("PlayerBladeArc", "", false, false).size() == 1, "Player reuses a single persistent PlayerBladeArc child")

	# Verify full 6-cel sweep across 0.15s and clean retirement at >= 0.15s.
	player._reset_traversal_state()
	player._start_attack(&"attack_1", false, Vector2.RIGHT)
	player._update_attack(player.attack_windup + 0.001)
	player._update_animation(0)
	var sweep_arc = player.get_node_or_null("PlayerBladeArc")
	var visited_cels: Dictionary = {}
	if sweep_arc != null:
		sweep_arc._process(0.0) # first-frame sample guard holds cel 0
		check(sweep_arc.visible and sweep_arc.current_cel == 0, "first draw sample starts at Row 1 cel 0")
		visited_cels[sweep_arc.current_cel] = true
		for dt_step in [0.020, 0.028, 0.036, 0.030, 0.024]:
			sweep_arc._process(dt_step)
			if sweep_arc.visible:
				visited_cels[sweep_arc.current_cel] = true
		check(visited_cels.size() == 6, "0.15s sweep visits all 6 hand-drawn Row 1 cels")
		sweep_arc._process(0.020)
		check(not sweep_arc.visible and not sweep_arc.active_swing and is_zero_approx(sweep_arc.current_alpha), "blade arc retires cleanly at 0.15s with zero lingering alpha")

	# Verify arbitrary diagonal dive-slash angle alignment and idle/reset zero-pixel safety.
	var diag_dir := Vector2(0.55, 0.835).normalized()
	player._reset_traversal_state()
	player.position = Vector2(0, -180)
	player._start_attack(&"attack_1", false, diag_dir)
	player._update_attack(player.attack_windup + 0.001)
	var diag_arc = player.get_node_or_null("PlayerBladeArc")
	check(diag_arc != null and diag_arc.visible and is_equal_approx(wrapf(diag_arc.rotation - diag_dir.angle(), -PI, PI), 0.0),
		"diagonal dive-slash aligns PlayerBladeArc to arbitrary attack angle")
	player._play(&"idle", true)
	check(diag_arc != null and not diag_arc.visible, "transitioning to idle immediately hides PlayerBladeArc")

	# Verify reduced_flash locks static cel 3 with alpha <= 0.40 and disables bright edge boost.
	player._reset_traversal_state()
	player.set_meta("accessibility", {"flash_enabled": false})
	player.apply_build_stats({"crest_id":"salt"})
	player._start_attack(&"attack_1", false, Vector2.LEFT)
	player._update_attack(player.attack_windup + 0.001)
	player._update_animation(0)
	var low_arc = player.get_node_or_null("PlayerBladeArc")
	check(low_arc != null and low_arc.visible and low_arc.reduced_flash, "reduced_flash mode activates bounded PlayerBladeArc")
	if low_arc != null:
		low_arc._process(0.0)
		low_arc._process(0.04)
		var mat := low_arc.material as ShaderMaterial
		check(low_arc.current_cel == 3 and low_arc.current_alpha <= 0.40, "reduced_flash locks static cel 3 with alpha <= 0.40")
		check(mat != null and is_equal_approx(float(mat.get_shader_parameter("reduced_flash")), 1.0) and is_zero_approx(float(mat.get_shader_parameter("edge_boost"))),
			"reduced_flash shader disables bright flash boost")
	player.set_meta("accessibility", {"flash_enabled": true})

	# Previously this unsupported heavy family entered the pink line/ring fallback.
	player._reset_traversal_state(); player.apply_build_stats({"crest_id":"crimson","crimson_repaired":true})
	player._start_attack(&"attack_2",false,Vector2.RIGHT)
	player._update_attack(player.attack_windup+0.001)
	check(player.attack_vfx_started and player.get_node_or_null("SkillSlashVfx")==null and player.get_node_or_null("SkillBurstRingVfx")==null,"unsupported heavy slash cannot restore legacy line art")
	for action in ["cleave","crosscut","needle","snare","ward","shockwave"]:
		for phase in ["prepare","active","recovery"]: player._seal_present(action,phase)
	check(player.seal_presentation.active_effect_count()==0,"all attack cue stages are audio-only")
	player.seal_presentation.cue_unblockable(Vector2(40,-40))
	check(player.seal_presentation.active_effect_count()==1,"real unblockable danger cue remains available")
	if DisplayServer.get_name() != "headless":
		await _verify_real_gl_blade_arc_pixels()
	RETIREMENT.retire_tree(root)
	for cached_stream in AUDIO._stream_cache.values():
		if cached_stream is Object:
			RETIREMENT._track(cached_stream, "stream")
	for cached_voice in AUDIO._npc_voice_cache.values():
		if cached_voice is Object:
			RETIREMENT._track(cached_voice, "stream")
	arena.queue_free()
	await frames(3)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	BLADE_ARC._material_cache.clear()
	CONTACT_ART._add_material = null
	PLAYER_EFFECTS._dash_ghost_material = null
	check(await RETIREMENT.drain(self), "basic attack vfx validation retires active audio before exit")
	print("PLAYER_BASIC_ATTACK_VFX checks=%d failures=%d"%[checks,failures])
	quit(0 if failures==0 else 1)

func _verify_real_gl_blade_arc_pixels() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(280, 220)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var stage := Node2D.new()
	view.add_child(stage)
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(280, 0), Vector2(280, 220), Vector2(0, 220)])
	bg.color = Color("141c22")
	stage.add_child(bg)
	var probe = load("res://scenes/Player.tscn").instantiate()
	probe.set_script(QuietPlayer)
	probe.position = Vector2(96, 150)
	probe.get_node("Camera2D").enabled = false
	stage.add_child(probe)
	probe.set_physics_process(false)
	probe.feel = null
	probe.sprite.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	var idle_img := view.get_texture().get_image()
	var bg_col := idle_img.get_pixel(200, 108)

	probe.apply_build_stats({"crest_id": "crimson", "crimson_repaired": true})
	probe.facing = 1
	probe._start_attack(&"attack_1", false, Vector2.RIGHT)
	probe._update_attack(probe.attack_windup + 0.001)
	var arc = probe.get_node_or_null("PlayerBladeArc")
	if arc != null:
		arc.set_process(false)
		arc.age = 0.055
		arc._sync_visual_state()
		arc.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var vivid_img := view.get_texture().get_image()
	var vivid_lit := 0
	var vivid_peak := 0.0
	for y in range(40, 180):
		for x in range(96, 240):
			var px := vivid_img.get_pixel(x, y)
			var delta := absf(px.r - bg_col.r) + absf(px.g - bg_col.g) + absf(px.b - bg_col.b)
			if delta > 0.08:
				vivid_lit += 1
				vivid_peak = maxf(vivid_peak, maxf(px.r, maxf(px.g, px.b)))
	check(vivid_lit >= 120 and vivid_peak > 0.72, "Real GL renders bright additive Row 1 crescent pixels during attack_1")

	probe.set_meta("accessibility", {"flash_enabled": false})
	if arc != null:
		arc.reduced_flash = true
		arc.age = 0.04
		arc._sync_visual_state()
		arc.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var low_img := view.get_texture().get_image()
	var low_peak := 0.0
	for y in range(40, 180):
		for x in range(96, 240):
			var px := low_img.get_pixel(x, y)
			low_peak = maxf(low_peak, maxf(px.r, maxf(px.g, px.b)))
	check(low_peak < vivid_peak, "Real GL reduced_flash suppresses peak white highlight intensity")

	probe.set_meta("accessibility", {"flash_enabled": true})
	probe._play(&"idle", true)
	await process_frame
	await RenderingServer.frame_post_draw
	var restored_img := view.get_texture().get_image()
	var residual := 0
	for y in range(40, 180):
		for x in range(96, 240):
			var px := restored_img.get_pixel(x, y)
			if absf(px.r - bg_col.r) + absf(px.g - bg_col.g) + absf(px.b - bg_col.b) > 0.02:
				residual += 1
	check(residual == 0, "Real GL returning to idle leaves zero residual blade arc pixels")
	RETIREMENT.retire_tree(view)
	probe.free()
	view.free()
	await process_frame
	await process_frame
