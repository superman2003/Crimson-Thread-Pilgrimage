extends SceneTree
## WP-R20-1 validation: Hand-drawn P0 world mechanism atlases A-001..A-012 mounted into
## CaveLift (`cave_lift.gd`), six-chapter PogoBells (`pogo_bell.gd`), and PhysicalShortcutGate
## (`physical_shortcut_gate.gd`) via `world_mechanism_art.gd`.
## Verifies:
##   1. Source hygiene: zero `antialiased = true`, zero GPU/CPU particle nodes, zero per-frame `load()`.
##   2. All 12 P0 PNG atlases load cleanly, match `manifest.json` dimensions, contain non-empty opaque
##      pixels in all 34 slices, differ between state/biome cells, and cache on first access.
##   3. CaveLift (A-001..A-003): all 6 biome cabs, 132x22 collider, pulley rotation, inverse
##      counterweight, unlit/lit swaying lantern, reduced-motion freeze, and procedural fallback.
##   4. PogoBell (A-004..A-009): all 6 kinds, idle/strike/settle frame switching, 56x56 bounce rect,
##      zero colliders, low-flash & reduced-motion freeze, and procedural fallback.
##   5. PhysicalShortcutGate (A-010..A-012): explicit portcullis, drop_bridge (both hinge sides),
##      legacy side-arch MECHANISM_LAYER=512, 0.45s travel, viewport culling/redraw, reduced-motion,
##      <45 draw primitive budget, and procedural fallback.
##   6. Optional OpenGL3 SubViewport render probe + zero orphan node leaks.

const MECH_ART := preload("res://scripts/world_mechanism_art.gd")
const CAVE_LIFT := preload("res://scripts/cave_lift.gd")
const POGO_BELL := preload("res://scripts/pogo_bell.gd")
const SHORTCUT_GATE := preload("res://scripts/physical_shortcut_gate.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")

const BIOMES := [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

const POGO_KINDS := [
	{"kind": "bell_clapper", "asset": "A-004"},
	{"kind": "valve_lantern", "asset": "A-005"},
	{"kind": "archive_censer", "asset": "A-006"},
	{"kind": "thorn_bud", "asset": "A-007"},
	{"kind": "ember_brazier", "asset": "A-008"},
	{"kind": "crown_chime", "asset": "A-009"},
]

class StubPlayer extends CharacterBody2D:
	var hp := 4

class StubHost extends Node2D:
	var theme := "moss_cavern"
	var active_overlay := ""
	var world_loading := false
	var chapter_transitioning := false
	var config: Dictionary = {"id": "demo_ch01_moss_bell_court", "connections": []}
	var opened_shortcuts: Dictionary = {}
	var story_flags: Dictionary = {}
	var player: StubPlayer

	func _init() -> void:
		player = StubPlayer.new()
		player.position = Vector2(360.0, 420.0)
		add_child(player)

	func _art_theme_id() -> String:
		return theme

	func _play_sfx(_key: String, _volume_db: float = -8.0) -> void:
		pass

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R20_1_FAIL: " + label)


func _flush_draw() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
	await process_frame


func _count_colliders(node: Node) -> int:
	var total := 1 if (node is CollisionShape2D or node is CollisionPolygon2D) else 0
	for child in node.get_children():
		total += _count_colliders(child)
	return total


func _slice_pixel_signature(img: Image, rect: Rect2) -> Dictionary:
	var x0 := clampi(int(rect.position.x), 0, img.get_width() - 1)
	var y0 := clampi(int(rect.position.y), 0, img.get_height() - 1)
	var x1 := clampi(int(rect.end.x), x0 + 1, img.get_width())
	var y1 := clampi(int(rect.end.y), y0 + 1, img.get_height())
	var opaque := 0
	var r_sum := 0.0
	var g_sum := 0.0
	var b_sum := 0.0
	var weighted_x := 0.0
	var step := 2
	var y := y0
	while y < y1:
		var x := x0
		while x < x1:
			var c := img.get_pixel(x, y)
			if c.a > 0.12:
				opaque += 1
				r_sum += c.r
				g_sum += c.g
				b_sum += c.b
				weighted_x += float(x - x0)
			x += step
		y += step
	return {
		"opaque": opaque,
		"mean_r": r_sum / maxf(1.0, float(opaque)),
		"mean_g": g_sum / maxf(1.0, float(opaque)),
		"mean_b": b_sum / maxf(1.0, float(opaque)),
		"cx": weighted_x / maxf(1.0, float(opaque)),
	}


func _signatures_differ(a: Dictionary, b: Dictionary) -> bool:
	if absf(float(a.opaque) - float(b.opaque)) > 8.0:
		return true
	if absf(float(a.cx) - float(b.cx)) > 0.8:
		return true
	var color_delta := absf(float(a.mean_r) - float(b.mean_r)) \
		+ absf(float(a.mean_g) - float(b.mean_g)) \
		+ absf(float(a.mean_b) - float(b.mean_b))
	return color_delta > 0.015


func _audit_source_hygiene() -> void:
	var scripts := [
		"res://scripts/world_mechanism_art.gd",
		"res://scripts/cave_lift.gd",
		"res://scripts/pogo_bell.gd",
		"res://scripts/physical_shortcut_gate.gd",
	]
	var aa_regex := RegEx.new()
	aa_regex.compile("(draw_line|draw_arc|draw_polyline|draw_multiline)\\([^\\n]*,\\s*true\\s*\\)")
	var particle_regex := RegEx.new()
	particle_regex.compile("(GPU|CPU)Particles(2D|3D)\\.new\\(\\)")
	for path in scripts:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + ": readable source")
		_check(aa_regex.search(src) == null, path + ": zero antialiased=true draw calls")
		_check(particle_regex.search(src) == null, path + ": zero GPUParticles2D/CPUParticles2D")


func _verify_all_12_atlases_and_slices() -> void:
	MECH_ART.clear_caches()
	MECH_ART.set_fallback_forced(false)
	_check(MECH_ART.ASSET_IDS.size() == 12, "world_mechanism_art registers all 12 P0 assets A-001..A-012")
	var total_slices := 0
	for asset_id: String in MECH_ART.ASSET_IDS:
		var spec := MECH_ART.spec_for(asset_id)
		var path := String(spec.get("path", ""))
		var expected_size: Vector2i = spec.get("size", Vector2i.ZERO)
		var tex := MECH_ART.asset_texture(asset_id)
		_check(tex != null, asset_id + ": texture loads cleanly (" + path + ")")
		if tex == null:
			continue
		_check(tex.get_width() == expected_size.x and tex.get_height() == expected_size.y,
			"%s: texture dimensions match manifest (%dx%d == %dx%d)" % [asset_id, tex.get_width(), tex.get_height(), expected_size.x, expected_size.y])
		# Second lookup hits cache with zero extra load attempts.
		var tex_again := MECH_ART.texture(path)
		_check(tex_again == tex and MECH_ART.load_attempt_count(path) == 1,
			asset_id + ": texture stays cached across repeated lookups")

		var img := tex.get_image()
		_check(img != null and not img.is_empty(), asset_id + ": image data readable for pixel audit")
		if img == null or img.is_empty():
			continue
		var content_list: Array = spec.get("content", [])
		var labels: Array = spec.get("labels", [])
		var grid: Vector2i = spec.get("grid", Vector2i(1, 1))
		var cell: Vector2 = spec.get("cell", Vector2.ZERO)
		_check(content_list.size() == grid.x * grid.y and labels.size() == content_list.size(),
			"%s: content/labels match %dx%d grid" % [asset_id, grid.x, grid.y])

		var sigs: Array[Dictionary] = []
		for i in range(content_list.size()):
			var src := MECH_ART.cell_src_rect(spec, i)
			var orig := MECH_ART.cell_origin(spec, i)
			var cell_bounds := Rect2(orig, cell)
			_check(cell_bounds.encloses(src),
				"%s slice[%d] (%s): content rect sits inside cell bounds" % [asset_id, i, String(labels[i])])
			var sig := _slice_pixel_signature(img, src)
			_check(int(sig.opaque) >= 40,
				"%s slice[%d] (%s): contains non-empty hand-drawn pixels (opaque_samples=%d)" % [asset_id, i, String(labels[i]), int(sig.opaque)])
			sigs.append(sig)
			total_slices += 1

			# Verify pivot maps to exact anchor point in dest_rect_at_pivot.
			var pivot: Vector2 = spec.get("pivot", Vector2.ZERO)
			var anchor := Vector2(123.0, -45.0)
			var scale_v := Vector2(0.5, 0.75)
			var dest := MECH_ART.dest_rect_at_pivot(spec, i, anchor, scale_v)
			var mapped_pivot := dest.position + Vector2(
				(orig.x + pivot.x - src.position.x) * scale_v.x,
				(orig.y + pivot.y - src.position.y) * scale_v.y
			)
			_check(mapped_pivot.distance_to(anchor) < 0.01,
				"%s slice[%d]: pivot maps exactly to destination anchor" % [asset_id, i])

		if sigs.size() >= 2:
			_check(_signatures_differ(sigs[0], sigs[1]),
				"%s: primary state/variant cells [0]=%s and [1]=%s have distinct pixel content" % [asset_id, String(labels[0]), String(labels[1])])
	_check(total_slices == 34, "audited all 34 slices across A-001..A-012 (actual=%d)" % total_slices)


func _verify_cave_lift_integration_and_fallback() -> void:
	INK_ART.reset_diagnostics()
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var host := StubHost.new()
	root.add_child(host)

	# Verify A-001 cab dest rect spans exact 132px deck width and aligns walkable deck top to y=0.
	var cab_spec := MECH_ART.spec_for("A-001")
	var cab_dest := MECH_ART.dest_rect_at_pivot(cab_spec, 0, CAVE_LIFT.CAB_ART_ANCHOR, CAVE_LIFT.CAB_ART_SCALE)
	_check(absf(cab_dest.size.x - 132.0) < 1.5 and absf(cab_dest.end.y - 24.0) < 0.5,
		"A-001 cab sprite aligns width=%.1fpx to 132px physical deck and bottom=%.1fpx" % [cab_dest.size.x, cab_dest.end.y])

	for i in range(BIOMES.size()):
		var biome: String = BIOMES[i]
		host.theme = biome
		var lift: Node2D = CAVE_LIFT.new()
		host.add_child(lift)
		lift.configure({"id": "r20_lift_" + biome, "x": 360.0, "top_y": 180.0, "bottom_y": 420.0, "speed": 280.0}, host)
		lift.set_physics_process(false)

		var basket: AnimatableBody2D = lift.basket
		var cab_art: Node2D = lift.cab_art
		var col := basket.get_child(0) as CollisionShape2D
		var rect_shape := col.shape as RectangleShape2D if col != null else null
		_check(_count_colliders(lift) == 1 and rect_shape != null and rect_shape.size == Vector2(132.0, 22.0) and col.position == Vector2(0.0, 11.0),
			"%s CaveLift keeps exact 132x22 deck collider and zero extra colliders" % biome)
		_check(cab_art != null and cab_art.get_child_count() == 0 and int(cab_art.cab_biome_index()) == i,
			"%s LiftCabArt mounts with 0 child nodes and maps to biome slice index %d" % [biome, i])

		lift.queue_redraw()
		cab_art.queue_redraw()
		await _flush_draw()
		_check(bool(cab_art.get("_used_hand_drawn_cab")) and bool(cab_art.get("_used_hand_drawn_lantern")) and bool(lift.get("_used_hand_drawn_shaft")),
			"%s CaveLift renders hand-drawn A-001 cab, A-002 sheave/counterweight, and A-003 lantern" % biome)
		_check(int(INK_ART.biome_pass_records.get("lift_cab:" + biome, 0)) >= 1
			and int(INK_ART.biome_pass_records.get("lift_shaft:" + biome, 0)) >= 1,
			"%s CaveLift preserves INK_ART lift_cab & lift_shaft pass records" % biome)

		if biome == "silent_crown":
			# Idle lantern -> unlit (0); moving -> lit (1) + damped sway; inverse counterweight & pulley rotation.
			_check(int(cab_art.lantern_frame_index()) == 0, "idle CaveLift lantern selects frame 0 (unlit)")
			host.player.global_position = Vector2(360.0, 420.0)
			host.player.velocity = Vector2.ZERO
			_check(lift.request(host.player.global_position) and lift.moving, "CaveLift request starts upward service")
			var mid_cw_ok := false
			var mid_pulley_ok := false
			var saw_lit := false
			var saw_sway := false
			for _step in 60:
				lift._physics_process(0.02)
				if lift.moving:
					if int(cab_art.lantern_frame_index()) == 1:
						saw_lit = true
					if absf(float(cab_art.lantern_angle)) > 0.02:
						saw_sway = true
					if is_equal_approx(lift.counterweight_y(), lift.top_y + lift.bottom_y - basket.position.y):
						mid_cw_ok = true
					if is_equal_approx(lift.pulley_wheel_angle(), basket.position.y / CAVE_LIFT.CROWN_PULLEY_RADIUS):
						mid_pulley_ok = true
				else:
					break
			_check(saw_lit and saw_sway and mid_cw_ok and mid_pulley_ok,
				"moving CaveLift switches A-003 lantern to lit(1), sways, and keeps exact counterweight/pulley coupling")

			# Reduced motion freezes lantern sway strictly to 0.0 while keeping steady lit frame while moving.
			for _settle in 50:
				lift._physics_process(0.04)
			_check(int(cab_art.lantern_frame_index()) == 0 and is_zero_approx(float(cab_art.lantern_angle)),
				"settled CaveLift returns A-003 lantern to unlit(0) and 0.0 rest angle")
			MOTION.enabled = false
			lift.request(host.player.global_position)
			for _rm in 8:
				lift._physics_process(0.03)
			_check(lift.moving and int(cab_art.lantern_frame_index()) == 1 and is_zero_approx(float(cab_art.lantern_angle)),
				"DECORATIVE_MOTION=false freezes CaveLift lantern angle at 0.0 while displaying lit(1) in transit")
			MOTION.enabled = true

			# Graceful fallback when hand-drawn textures are unavailable.
			MECH_ART.set_fallback_forced(true)
			lift.queue_redraw()
			cab_art.queue_redraw()
			await _flush_draw()
			_check(not bool(cab_art.get("_used_hand_drawn_cab"))
				and not bool(cab_art.get("_used_hand_drawn_lantern"))
				and not bool(lift.get("_used_hand_drawn_shaft")),
				"CaveLift degrades cleanly to procedural cab/shaft/lantern when textures are absent")
			MECH_ART.set_fallback_forced(false)

		lift.queue_free()
		await process_frame

	host.queue_free()
	await process_frame
	MOTION.enabled = saved_motion


func _verify_pogo_bells_integration_and_fallback() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var stage := Node2D.new()
	root.add_child(stage)

	for entry: Dictionary in POGO_KINDS:
		var kind_name := String(entry.kind)
		var expected_asset := String(entry.asset)
		var bell: Node2D = POGO_BELL.new()
		bell.kind = kind_name
		bell.position = Vector2(240.0, 200.0)
		bell.chain_length = 76.0
		bell.anchored_to_ceiling = true
		stage.add_child(bell)
		bell.set_process(false)

		_check(bell.active_art_asset_id() == expected_asset,
			"PogoBell kind=%s maps to %s" % [kind_name, expected_asset])
		_check(_count_colliders(bell) == 0 and bell.is_in_group(POGO_BELL.GROUP)
			and not bell.is_in_group("hazard") and not bell.is_in_group("pogo_surface"),
			"PogoBell kind=%s keeps zero colliders and pogo_bell-only group membership" % kind_name)
		_check(bell.get_pogo_surface_rect() == Rect2(Vector2(212.0, 172.0), Vector2(56.0, 56.0)),
			"PogoBell kind=%s preserves exact 56x56 bounce surface rect" % kind_name)

		# State 0: idle
		_check(bell.active_art_frame_index() == 0 and bell.active_art_state_label() == "idle",
			"PogoBell kind=%s rests on frame 0 (idle)" % kind_name)
		bell.queue_redraw()
		await _flush_draw()
		_check(bool(bell.get("_used_hand_drawn_art")),
			"PogoBell kind=%s renders hand-drawn %s" % [kind_name, expected_asset])

		# State 1: strike -> State 2: settle -> State 0: idle
		bell.trigger_ring(1)
		_check(bell.active_art_frame_index() == 1 and bell.active_art_state_label() == "strike",
			"PogoBell kind=%s switches to frame 1 (strike) on downslash trigger" % kind_name)
		bell.queue_redraw()
		await _flush_draw()
		var saw_settle := false
		for _step in 45:
			bell._process(1.0 / 60.0)
			if bell.active_art_frame_index() == 2 and bell.active_art_state_label() == "settle":
				saw_settle = true
		_check(saw_settle and bell.active_art_frame_index() == 0 and bell.active_art_state_label() == "idle",
			"PogoBell kind=%s transitions strike(1) -> settle(2) -> idle(0) across 0.65s resonance" % kind_name)

		# Low-flash & reduced motion
		bell.ring_flash_allowed = false
		bell.trigger_ring(-1)
		bell.queue_redraw()
		await _flush_draw()
		MOTION.enabled = false
		bell._process(1.0 / 60.0)
		_check(bell.active_art_frame_index() == 0 and is_zero_approx(float(bell.sway_angle)) and is_zero_approx(float(bell.ring_timer)),
			"PogoBell kind=%s freezes cleanly to idle(0) under DECORATIVE_MOTION=false" % kind_name)
		MOTION.enabled = true

		# Graceful fallback
		if kind_name == "bell_clapper" or kind_name == "crown_chime":
			MECH_ART.set_fallback_forced(true)
			bell.queue_redraw()
			await _flush_draw()
			_check(not bool(bell.get("_used_hand_drawn_art")),
				"PogoBell kind=%s degrades cleanly to procedural draw when texture is absent" % kind_name)
			MECH_ART.set_fallback_forced(false)

		bell.free()

	stage.queue_free()
	await process_frame
	MOTION.enabled = saved_motion


func _verify_shortcut_gates_integration_and_fallback() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var host := StubHost.new()
	root.add_child(host)

	# 1. Explicit portcullis -> A-010 (closed -> mid-lift -> raised)
	var p_gate: AnimatableBody2D = SHORTCUT_GATE.new()
	p_gate.configure_explicit(host, {
		"id": "r20_portcullis_lever",
		"shortcut_id": "r20_portcullis_sc",
		"gate_kind": "portcullis",
	}, Rect2(280.0, 180.0, 44.0, 118.0))
	host.add_child(p_gate)
	p_gate.set_open(false, false, false)
	p_gate.mechanism_art.queue_redraw()
	await _flush_draw()
	_check(p_gate.active_art_asset_id() == "A-010" and p_gate.active_art_frame_index() == 0
		and p_gate.used_hand_drawn_art() and p_gate.collision_layer == SHORTCUT_GATE.WORLD_SOLID_LAYER
		and p_gate.get_child_count() == 2 and p_gate.last_draw_primitive_count() > 0 and p_gate.last_draw_primitive_count() < 45,
		"explicit portcullis renders hand-drawn A-010 closed(0) with layer=1, 2 children, <45 prims")
	p_gate.set_open(true, true, false)
	p_gate._process(0.225)
	await _flush_draw()
	_check(p_gate.used_hand_drawn_art() and p_gate.last_draw_primitive_count() > 0 and p_gate.last_draw_primitive_count() < 45,
		"explicit portcullis renders smooth mid-lift A-010 grate within <45 prims")
	p_gate._process(0.30)
	await _flush_draw()
	_check(p_gate.active_art_frame_index() == 1 and p_gate.collision_layer == 0 and p_gate.is_latch_spark_active()
		and p_gate.last_draw_primitive_count() > 0 and p_gate.last_draw_primitive_count() < 45,
		"explicit portcullis completes 0.45s travel to A-010 raised(1), clears layer=0, triggers latch spark")
	p_gate._process(0.30)
	_check(not p_gate.is_latch_spark_active() and not p_gate.is_processing(),
		"explicit portcullis sleeps _process cleanly after latch spark decay")

	# 2. Explicit drop_bridge -> A-011 (both hinge_side = -1 and +1)
	for side: int in [-1, 1]:
		var b_gate: AnimatableBody2D = SHORTCUT_GATE.new()
		b_gate.configure_explicit(host, {
			"id": "r20_bridge_lever_" + str(side),
			"shortcut_id": "r20_bridge_sc_" + str(side),
			"gate_kind": "drop_bridge",
			"hinge_side": side,
		}, Rect2(260.0, 260.0, 140.0, 22.0))
		host.add_child(b_gate)
		b_gate.set_open(false, false, false)
		b_gate.mechanism_art.queue_redraw()
		await _flush_draw()
		_check(b_gate.active_art_asset_id() == "A-011" and b_gate.active_art_frame_index() == 0
			and b_gate.used_hand_drawn_art() and b_gate.collision_layer == 0
			and b_gate.get_child_count() == 2 and b_gate.last_draw_primitive_count() > 0 and b_gate.last_draw_primitive_count() < 45,
			"drop_bridge (hinge=%d) renders hand-drawn A-011 raised(0) upright with layer=0" % side)
		b_gate.set_open(true, true, false)
		b_gate._process(0.225)
		await _flush_draw()
		_check(b_gate.used_hand_drawn_art() and b_gate.last_draw_primitive_count() > 0 and b_gate.last_draw_primitive_count() < 45,
			"drop_bridge (hinge=%d) renders mid-swing A-011 pier+plank within <45 prims" % side)
		b_gate._process(0.30)
		await _flush_draw()
		_check(b_gate.active_art_frame_index() == 1 and b_gate.collision_layer == SHORTCUT_GATE.WORLD_SOLID_LAYER
			and is_zero_approx(b_gate.rotation) and b_gate.is_latch_spark_active()
			and b_gate.last_draw_primitive_count() > 0 and b_gate.last_draw_primitive_count() < 45,
			"drop_bridge (hinge=%d) locks horizontal to A-011 lowered(1) on WORLD_SOLID_LAYER=1" % side)
		b_gate.free()

	# 3. Legacy side-arch lever -> A-012 (locked -> released, MECHANISM_LAYER=512, offscreen cull/redraw, reduced motion)
	var lever := Area2D.new()
	lever.name = "r20_side_lever"
	lever.position = Vector2(360.0, 260.0)
	lever.set_meta("kind", "lever")
	lever.set_meta("shortcut_id", "r20_side_sc")
	host.add_child(lever)
	var s_gate: AnimatableBody2D = SHORTCUT_GATE.attach_to_lever_prefab(host, lever, {"id": "r20_side_lever", "shortcut_id": "r20_side_sc"})
	s_gate.set_open(false, false, false)
	s_gate.mechanism_art.queue_redraw()
	await _flush_draw()
	_check(s_gate.active_art_asset_id() == "A-012" and s_gate.active_art_frame_index() == 0
		and s_gate.used_hand_drawn_art() and s_gate.collision_layer == SHORTCUT_GATE.MECHANISM_LAYER
		and s_gate.get_child_count() == 2 and s_gate.last_draw_primitive_count() > 0 and s_gate.last_draw_primitive_count() < 45,
		"legacy side-arch renders hand-drawn A-012 locked(0) on MECHANISM_LAYER=512")

	MOTION.enabled = false
	s_gate.set_open(true, true, false)
	s_gate._process(0.50)
	await _flush_draw()
	_check(s_gate.active_art_frame_index() == 1 and s_gate.collision_layer == 0
		and not s_gate.is_latch_spark_active() and not s_gate.is_processing(),
		"legacy side-arch completes 0.45s travel to A-012 released(1) with spark suppressed under DECORATIVE_MOTION=false")
	MOTION.enabled = true

	# Viewport culling + return-to-viewport auto redraw
	lever.position = Vector2(50000.0, 50000.0)
	s_gate.mechanism_art.queue_redraw()
	await _flush_draw()
	_check(s_gate.last_draw_primitive_count() == 0,
		"offscreen A-012 side-arch culls cleanly to 0 draw primitives")
	lever.position = Vector2(360.0, 260.0)
	s_gate.mechanism_art._process(0.15)
	await _flush_draw()
	_check(s_gate.last_draw_primitive_count() > 0 and s_gate.last_draw_primitive_count() < 45 and s_gate.used_hand_drawn_art(),
		"returning onscreen automatically redraws A-012 side-arch cleanly")

	# Graceful fallback across all 3 gate kinds (A-010, A-011, A-012)
	MECH_ART.set_fallback_forced(true)
	p_gate.mechanism_art.queue_redraw()
	s_gate.mechanism_art.queue_redraw()
	var fb_bridge: AnimatableBody2D = SHORTCUT_GATE.new()
	fb_bridge.configure_explicit(host, {"id": "r20_fb_bridge", "shortcut_id": "r20_fb_sc", "gate_kind": "drop_bridge"}, Rect2(260.0, 260.0, 140.0, 22.0))
	host.add_child(fb_bridge)
	fb_bridge.set_open(true, false, false)
	fb_bridge.mechanism_art.queue_redraw()
	await _flush_draw()
	_check(not p_gate.used_hand_drawn_art() and not s_gate.used_hand_drawn_art() and not fb_bridge.used_hand_drawn_art(),
		"PhysicalShortcutGate portcullis/drop_bridge/ratchet_arch all degrade cleanly to procedural draw")
	_check(p_gate.last_draw_primitive_count() > 0 and p_gate.last_draw_primitive_count() < 45
		and s_gate.last_draw_primitive_count() > 0 and s_gate.last_draw_primitive_count() < 45
		and fb_bridge.last_draw_primitive_count() > 0 and fb_bridge.last_draw_primitive_count() < 45,
		"procedural fallback gates all stay within <45 primitive budget")
	MECH_ART.set_fallback_forced(false)

	fb_bridge.free()
	p_gate.free()
	lever.free()
	host.free()
	await process_frame
	MOTION.enabled = saved_motion


func _verify_opengl_render_probe() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var view := SubViewport.new()
	view.size = Vector2i(640, 360)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(640, 0), Vector2(640, 360), Vector2(0, 360)])
	bg.color = Color(0.03, 0.04, 0.05, 1.0)
	view.add_child(bg)

	var host := StubHost.new()
	host.theme = "silent_crown"
	view.add_child(host)
	var lift: Node2D = CAVE_LIFT.new()
	host.add_child(lift)
	lift.configure({"id": "gl_lift", "x": 140.0, "top_y": 170.0, "bottom_y": 300.0}, host)
	lift.set_physics_process(false)

	var bell: Node2D = POGO_BELL.new()
	bell.kind = "thorn_bud"
	bell.position = Vector2(310.0, 180.0)
	bell.chain_length = 80.0
	view.add_child(bell)
	bell.set_process(false)
	bell.trigger_ring(1)

	var gate: AnimatableBody2D = SHORTCUT_GATE.new()
	gate.configure_explicit(host, {"id": "gl_portcullis", "shortcut_id": "gl_sc", "gate_kind": "portcullis"}, Rect2(440.0, 150.0, 44.0, 128.0))
	host.add_child(gate)
	gate.set_open(false, false, false)

	await _flush_draw()
	var img := view.get_texture().get_image()
	var bg_col := img.get_pixel(4, 4)
	var lit := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var c := img.get_pixel(x, y)
			if absf(c.r - bg_col.r) + absf(c.g - bg_col.g) + absf(c.b - bg_col.b) > 0.08:
				lit += 1
	_check(lit >= 350, "OpenGL3 renders hand-drawn CaveLift + PogoBell + Portcullis cleanly (lit_samples=%d)" % lit)

	gate.free()
	bell.free()
	lift.free()
	host.free()
	view.queue_free()
	await process_frame


func _run() -> void:
	var initial_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_audit_source_hygiene()
	_verify_all_12_atlases_and_slices()
	await _verify_cave_lift_integration_and_fallback()
	await _verify_pogo_bells_integration_and_fallback()
	await _verify_shortcut_gates_integration_and_fallback()
	await _verify_opengl_render_probe()

	# Verify cache efficiency remained strictly 1 load attempt per atlas after all draws.
	for asset_id: String in MECH_ART.ASSET_IDS:
		var path := String(MECH_ART.spec_for(asset_id).get("path", ""))
		_check(MECH_ART.load_attempt_count(path) == 1,
			asset_id + ": zero redundant reloads after full multi-biome/multi-state draw sweep")

	MECH_ART.clear_caches()
	CAVE_LIFT._cached_global_font = null
	MOTION.enabled = true
	await process_frame
	await process_frame
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(final_orphans <= initial_orphans,
		"zero orphan nodes leaked (initial=%d final=%d)" % [initial_orphans, final_orphans])
	_check(checks >= 120, "suite exercises >= 120 assertions (actual=%d)" % checks)
	if failures.is_empty():
		print("R20_MECHANISMS_POGO_SHORTCUTS_ART_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("R20_MECHANISMS_POGO_SHORTCUTS_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
