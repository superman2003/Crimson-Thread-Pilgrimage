extends SceneTree
## R19-4 Craft Validation:
## 1. seal_presentation.gd: 19-seal heraldry, 5 visual styles, audio-only attack invariant, unblockable cue, reduced_flash, zero AA.
## 2. heal_reservation_track.gd: exact segments() schema & HUD rect, forged brass/obsidian enamel channel, clasps, finials, zero AA.
## 3. hand_drawn_map_room.gd: zero preloads, detailed collision contours & coarse room frames, warm vellum + double-nib ink, zero AA.

const SEAL := preload("res://scripts/seal_presentation.gd")
const TRACK := preload("res://scripts/heal_reservation_track.gd")
const READOUT := preload("res://scripts/heal_resource_readout.gd")
const MAP_ROOM := preload("res://scripts/hand_drawn_map_room.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("R19_4_FAIL: " + label)


func _sync_draw(real_gl: bool) -> void:
	await process_frame
	if real_gl:
		RenderingServer.force_draw()
	else:
		await process_frame


func _verify_static_hygiene() -> void:
	var aa_rx := RegEx.new()
	aa_rx.compile("draw_(?:line|polyline|arc|circle|rect)\\([^\\n]*,\\s*" + "tr" + "ue\\s*\\)")
	var denied := [
		"hol" + "low" + "knight",
		"silk" + "song",
		"hor" + "net",
		"pharl" + "oom",
		"hallown" + "est",
	]
	var files := [
		"res://scripts/seal_presentation.gd",
		"res://scripts/heal_reservation_track.gd",
		"res://scripts/hand_drawn_map_room.gd",
	]
	for path in files:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + " source readable")
		_check(aa_rx.search(src) == null, path + " contains zero AA-flag draw args")
		var lowered := src.to_lower()
		for term in denied:
			_check(not lowered.contains(term), path + " stays 100% original IP (" + term + ")")
	var map_src := FileAccess.get_file_as_string("res://scripts/hand_drawn_map_room.gd")
	_check(not map_src.contains("pre" + "load("), "hand_drawn_map_room.gd keeps zero preloads for isolated contract runner")


func _verify_seal_presentation(real_gl: bool) -> void:
	_check(SEAL.IDS.size() == 19, "seal_presentation preserves all 19 IDS")
	_check(SEAL.MAX_EFFECTS == 8 and SEAL.MAX_VOICES == 4, "seal_presentation preserves MAX_EFFECTS and MAX_VOICES")
	var styles_seen: Dictionary = {}
	for seal_id in SEAL.IDS:
		var h: Dictionary = SEAL.heraldry_for_action(seal_id)
		var st: String = SEAL.style_for_action(seal_id)
		_check(SEAL.VISUAL_STYLES.has(st), seal_id + " resolves to a valid visual style")
		_check(h.has("primary") and h.has("accent") and h.has("dark") and int(h.get("spurs", 0)) >= 2, seal_id + " defines complete heraldry spec")
		styles_seen[st] = true
	_check(styles_seen.size() >= 4, "19 IDS span silk_starburst, bell_ripple, salt_prism, and needle_lance styles")

	var pres := SEAL.new()
	pres.muted = true
	root.add_child(pres)
	for seal_id in SEAL.IDS:
		pres.play_action(seal_id, "prepare", 1)
		pres.play_action(seal_id, "active", -1)
		pres.play_action(seal_id, "recovery", 1)
		pres.play_hit(seal_id, Vector2(120, 80))
		_check(pres.last_hit_id == seal_id, "play_hit records last_hit_id=" + seal_id)
	_check(pres.hit_play_count == 19, "play_hit increments hit_play_count for all 19 IDS")
	_check(pres.active_effect_count() == 0, "play_action and play_hit remain strictly audio-only with 0 active traces")

	pres.reduced_flash = false
	pres.cue_unblockable(Vector2(200, 140), -1, true)
	_check(pres.active_effect_count() == 1, "cue_unblockable spawns ActionTrace")
	var cue: Node2D = pres._effects.back()
	_check(cue.action_id == "unblockable" and cue.visual_style == "silk_starburst" and cue.lethal and not cue.subtle,
		"cue_unblockable sets silk_starburst, lethal, and full flash state")
	pres.reduced_flash = true
	pres.cue_unblockable(Vector2(220, 140), 1, false)
	var calm_cue: Node2D = pres._effects.back()
	calm_cue._process(0.05)
	_check(calm_cue.subtle and calm_cue.modulate.a <= 0.581, "reduced_flash caps ActionTrace alpha cleanly")
	pres.queue_free()
	await process_frame
	if real_gl:
		await _verify_seal_gl_pixels()


func _sample_non_bg(img: Image, bg: Color, x0: int, y0: int, x1: int, y1: int) -> Dictionary:
	var count := 0
	var peak := 0.0
	var sum_r := 0.0
	var sum_g := 0.0
	var sum_b := 0.0
	for y in range(y0, y1):
		for x in range(x0, x1):
			var px := img.get_pixel(x, y)
			var d := absf(px.r - bg.r) + absf(px.g - bg.g) + absf(px.b - bg.b)
			if d > 0.06:
				count += 1
				peak = maxf(peak, maxf(px.r, maxf(px.g, px.b)))
				sum_r += px.r
				sum_g += px.g
				sum_b += px.b
	return {"count": count, "peak": peak, "r": sum_r, "g": sum_g, "b": sum_b}


func _verify_seal_gl_pixels() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(140, 120)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("12161c")
	var bg := ColorRect.new()
	bg.size = Vector2(140, 120)
	bg.color = bg_col
	view.add_child(bg)
	var trace := SEAL.ActionTrace.new()
	trace.position = Vector2(70, 60)
	trace.lifetime = 0.35
	trace.age = 0.08
	view.add_child(trace)
	trace.set_process(false)

	var style_counts: Dictionary = {}
	for style_name in SEAL.VISUAL_STYLES:
		trace.action_id = "unblockable"
		trace.visual_style = style_name
		trace.direction = 1
		trace.subtle = false
		trace.lethal = false
		trace.modulate.a = 0.90
		trace.queue_redraw()
		await _sync_draw(true)
		var stats := _sample_non_bg(view.get_texture().get_image(), bg_col, 10, 10, 130, 110)
		style_counts[style_name] = int(stats["count"])
		_check(int(stats["count"]) >= 220 and float(stats["peak"]) > 0.65,
			"OpenGL3 ActionTrace style renders crisp heraldry: " + style_name)

	# Verify reduced_flash suppresses peak luminance and lethal expands crimson-gold crest.
	trace.action_id = "unblockable"
	trace.visual_style = "silk_starburst"
	trace.subtle = false
	trace.lethal = false
	trace.modulate.a = 0.90
	trace.queue_redraw()
	await _sync_draw(true)
	var vivid := _sample_non_bg(view.get_texture().get_image(), bg_col, 10, 10, 130, 110)

	trace.subtle = true
	trace.modulate.a = 0.54
	trace.queue_redraw()
	await _sync_draw(true)
	var subdued := _sample_non_bg(view.get_texture().get_image(), bg_col, 10, 10, 130, 110)
	_check(float(subdued["peak"]) < float(vivid["peak"]) - 0.12,
		"OpenGL3 reduced_flash strictly attenuates ActionTrace peak brightness")

	trace.subtle = false
	trace.lethal = true
	trace.modulate.a = 0.90
	trace.queue_redraw()
	await _sync_draw(true)
	var lethal_stats := _sample_non_bg(view.get_texture().get_image(), bg_col, 10, 10, 130, 110)
	_check(int(lethal_stats["count"]) > int(vivid["count"]),
		"OpenGL3 lethal ActionTrace renders enlarged forged crest silhouette")

	# Exercise all 19 IDS drawing cleanly without error under Real GL.
	for idx in range(SEAL.IDS.size()):
		var seal_id: String = SEAL.IDS[idx]
		trace.action_id = seal_id
		trace.visual_style = "silk_starburst"
		trace.direction = 1 if (idx % 2 == 0) else -1
		trace.lethal = false
		trace.subtle = false
		trace.modulate.a = 0.90
		trace.queue_redraw()
		await _sync_draw(true)
		var stats := _sample_non_bg(view.get_texture().get_image(), bg_col, 10, 10, 130, 110)
		_check(int(stats["count"]) >= 160, "OpenGL3 renders heraldry trace for seal id: " + seal_id)

	trace.queue_free()
	view.queue_free()
	await process_frame
	await process_frame


func _verify_heal_reservation_track(real_gl: bool) -> void:
	var track := TRACK.new()
	_check(track.position == Vector2(30, 236) and track.size == Vector2(300, 4),
		"heal_reservation_track preserves exact HUD position (30, 236) and size (300, 4)")
	_check(not track.visible and track.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"heal_reservation_track starts hidden and mouse-ignoring")
	var snap := READOUT.snapshot({"reason": "channeling", "remaining": 0.6, "duration": 1.2, "reserved": 60, "cost": 60, "interrupt_loss": 30, "amount": 2}, 90, 100)
	var parts := TRACK.segments(snap, 300.0)
	_check(parts.size() == 3 and parts[0].kind == "loss" and parts[0].rect == Rect2(0, 0, 150, 4), "loss segment schema intact")
	_check(parts[1].kind == "return" and parts[1].rect == Rect2(150, 0, 50, 4), "return segment schema intact")
	_check(parts[2].kind == "capacity" and parts[2].rect == Rect2(200, 0, 100, 4), "capacity segment schema intact")
	for bad_w in [0.0, -5.0, NAN, INF]:
		_check(TRACK.segments(snap, bad_w).is_empty(), "invalid extent returns empty segments")

	var view := SubViewport.new()
	view.size = Vector2i(360, 40)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("141a20")
	var bg := ColorRect.new()
	bg.size = Vector2(360, 40)
	bg.color = bg_col
	view.add_child(bg)
	track.position = Vector2(30, 18)
	view.add_child(track)
	track.update_snapshot(snap, false)
	_check(track.visible, "active snapshot makes reservation track visible")
	await _sync_draw(real_gl)
	if real_gl:
		var img := view.get_texture().get_image()
		var left_cap := _sample_non_bg(img, bg_col, 22, 12, 30, 26)
		var right_cap := _sample_non_bg(img, bg_col, 330, 12, 338, 26)
		var loss_zone := _sample_non_bg(img, bg_col, 40, 16, 170, 24)
		var return_zone := _sample_non_bg(img, bg_col, 185, 16, 225, 24)
		var cap_zone := _sample_non_bg(img, bg_col, 235, 16, 325, 24)
		_check(int(left_cap["count"]) >= 12 and int(right_cap["count"]) >= 12, "OpenGL3 renders forged needle-finial endcaps")
		_check(int(loss_zone["count"]) >= 300 and float(loss_zone["r"]) > float(loss_zone["b"]) * 1.6, "OpenGL3 renders crimson enamel loss segment")
		_check(int(return_zone["count"]) >= 100 and float(return_zone["g"]) > float(return_zone["b"]) * 1.2, "OpenGL3 renders gilded return segment")
		_check(int(cap_zone["count"]) >= 200, "OpenGL3 renders hatched pewter capacity overflow segment")

	track.update_snapshot(snap, true)
	_check(not track.visible, "obscured overlay hides reservation track")
	await _sync_draw(real_gl)
	if real_gl:
		var hidden_stats := _sample_non_bg(view.get_texture().get_image(), bg_col, 18, 10, 344, 30)
		_check(int(hidden_stats["count"]) == 0, "OpenGL3 hidden track leaves 0 residual pixels")

	view.queue_free()
	await process_frame
	await process_frame


func _verify_hand_drawn_map_room(real_gl: bool) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(180, 120)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg_col := Color("ede3cc")
	var bg := ColorRect.new()
	bg.size = Vector2(180, 120)
	bg.color = bg_col
	view.add_child(bg)

	var room := MAP_ROOM.new()
	_check(room.draw_ink and not room.detailed and room.seed_value == 0 and is_equal_approx(room.stroke_scale, 1.0) and room.contours.is_empty(),
		"hand_drawn_map_room preserves default property contract")
	room.position = Vector2(20, 16)
	room.size = Vector2(140, 88)
	room.seed_value = -4217
	room.stroke_scale = 1.0
	view.add_child(room)

	# 1. Coarse room-frame mode (detailed == false).
	room.detailed = false
	room.draw_ink = true
	room.queue_redraw()
	await _sync_draw(real_gl)
	var coarse_count := 0
	if real_gl:
		var coarse := _sample_non_bg(view.get_texture().get_image(), bg_col, 14, 10, 166, 110)
		coarse_count = int(coarse["count"])
		_check(coarse_count >= 350, "OpenGL3 coarse map room renders vellum wash, double-nib ink, and corner ticks")

	# 2. Detailed collision-contour mode (detailed == true).
	var poly_a := PackedVector2Array([Vector2(0.08, 0.12), Vector2(0.92, 0.10), Vector2(0.94, 0.88), Vector2(0.56, 0.88), Vector2(0.52, 0.56), Vector2(0.10, 0.84)])
	var poly_b := PackedVector2Array([Vector2(0.16, 0.24), Vector2(0.42, 0.24), Vector2(0.42, 0.48), Vector2(0.16, 0.48)])
	room.contours = [poly_a, poly_b]
	room.detailed = true
	room.stroke_scale = 1.2
	room.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		var detailed_stats := _sample_non_bg(view.get_texture().get_image(), bg_col, 14, 10, 166, 110)
		_check(int(detailed_stats["count"]) >= 1200 and int(detailed_stats["count"]) != coarse_count,
			"OpenGL3 detailed collision-contour mode renders warm vellum, inner bevel, and double-nib iron-gall ink")

	# 3. draw_ink == false draws strictly zero pixels.
	room.draw_ink = false
	room.queue_redraw()
	await _sync_draw(real_gl)
	if real_gl:
		var blank := _sample_non_bg(view.get_texture().get_image(), bg_col, 14, 10, 166, 110)
		_check(int(blank["count"]) == 0, "OpenGL3 draw_ink=false leaves strictly 0 drawn pixels")

	view.queue_free()
	await process_frame
	await process_frame


func _run() -> void:
	var real_gl := DisplayServer.get_name() != "headless"
	_verify_static_hygiene()
	await _verify_seal_presentation(real_gl)
	await _verify_heal_reservation_track(real_gl)
	await _verify_hand_drawn_map_room(real_gl)
	_check(await RETIRE.drain(self), "audio retirement drains cleanly with zero leaked voices")
	if failures == 0:
		print("R19_SEAL_HUD_CARTOGRAPHY_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
	else:
		print("R19_SEAL_HUD_CARTOGRAPHY_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
