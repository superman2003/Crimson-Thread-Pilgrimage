extends SceneTree
## R13-4 validation: Engraved lore relic pedestal inspection halo (`scene_history_prop.gd`),
## shortcut portcullis/drop-bridge ratchet gears & lock-latch sparks (`physical_shortcut_gate.gd`),
## and 6-biome disguised secret wall seam draft & collapse masonry (`breakable_secret_wall.gd`).

const PROP_SCRIPT := preload("res://scripts/scene_history_prop.gd")
const GATE_SCRIPT := preload("res://scripts/physical_shortcut_gate.gd")
const WALL_SCRIPT := preload("res://scripts/breakable_secret_wall.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")

const ALL_RELIC_LOOKS := [
	"bell_mold",
	"pump_manifold",
	"book_press",
	"graft_bench",
	"name_spool",
	"lock_comb",
	"pledge_scar",
	"reversed_badges",
	"scraped_page",
	"grafted_collar",
	"rewritten_muster",
	"swallowed_key",
]

const ALL_GATE_THEMES := [
	"moss_cavern",
	"rain_foundry",
	"saltwhite_archive",
	"broken_string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown_core",
]

const ALL_WALL_CHAPTERS := [
	{"region": "demo_ch01_moss_bell_court", "clue": "ch01_hidden_attic", "kind": "moss_stone", "orient": "wall_seam"},
	{"region": "demo_ch02_rain_foundry_canal", "clue": "ch02_tide_listening_cell", "kind": "rusted_iron", "orient": "floor_seam"},
	{"region": "demo_ch03_saltwhite_archive", "clue": "ch03_secret_nook", "kind": "bookshelf_seam", "orient": "wall_seam"},
	{"region": "demo_ch04_broken_string_greenhouse", "clue": "ch04_beeswax_nook", "kind": "gnarled_bark", "orient": "wall_seam"},
	{"region": "demo_ch05_obsidian_pilgrim_road", "clue": "ch05_war_graves", "kind": "obsidian_brick", "orient": "wall_seam"},
	{"region": "demo_ch06_silent_crown_core", "clue": "ch06_bell_tongue_vault", "kind": "crown_filigree", "orient": "floor_seam"},
]

class StubPlayer extends Node2D:
	var hp := 4

class StubHost extends Node2D:
	var active_overlay := ""
	var current_room_id := "room_entry"
	var world_loading := false
	var world_mode := false
	var world_save_blocked := false
	var chapter_transitioning := false
	var story_flags: Dictionary = {}
	var opened_shortcuts: Dictionary = {}
	var config: Dictionary = {"id": "demo_ch01_moss_bell_court", "connections": []}
	var player: StubPlayer
	var focus_target: Area2D

	func _init() -> void:
		player = StubPlayer.new()
		player.position = Vector2(320.0, 240.0)
		add_child(player)

	func interaction_target(_candidate: Variant = null) -> Area2D:
		return focus_target

	func _art_theme_id() -> String:
		return String(config.get("id", "moss_cavern"))

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R13_4_FAIL: " + label)


func _flush_draw() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
	await process_frame


func _audit_source_invariants() -> void:
	var scripts := [
		"res://scripts/scene_history_prop.gd",
		"res://scripts/physical_shortcut_gate.gd",
		"res://scripts/breakable_secret_wall.gd",
	]
	var aa_regex := RegEx.new()
	aa_regex.compile("(draw_line|draw_arc|draw_polyline|draw_multiline)\\([^\\n]*,\\s*true\\s*\\)")
	var particle_regex := RegEx.new()
	particle_regex.compile("(GPU|CPU)Particles(2D|3D)\\.new\\(\\)")
	for path in scripts:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + ": readable source")
		_check(aa_regex.search(src) == null, path + ": zero antialiased=true draw calls (GLES3 godot#117602 safe)")
		_check(particle_regex.search(src) == null, path + ": zero GPUParticles2D/CPUParticles2D constructions")
	var prop_src := FileAccess.get_file_as_string("res://scripts/scene_history_prop.gd")
	_check(prop_src.count("var start:=player.global_position-Vector2(0,42)") == 1,
		"scene_history_prop.gd preserves exact upgrade-e08 sightline anchor line")


func _validate_lore_relic_pedestals() -> void:
	var host := StubHost.new()
	root.add_child(host)
	var photo_window := Rect2(-130.0, -108.0, 260.0, 180.0)
	var all_looks_ok := true
	var max_prims := 0

	for look in ALL_RELIC_LOOKS:
		var prop: Area2D = PROP_SCRIPT.new()
		prop.entry = {"id": "r13_" + look, "look": look, "role": "artifact", "title": "旧物·" + look}
		prop.position = Vector2(320.0, 240.0)
		host.add_child(prop)
		prop.set_process(false)
		host.focus_target = prop
		prop._process(0.04)
		prop.queue_redraw()
		await _flush_draw()
		var prims_unseen: int = prop.last_draw_primitive_count()
		max_prims = maxi(max_prims, prims_unseen)
		var bounds: Rect2 = prop.draw_bounds_rect()
		var cap: Label = prop.inspection_caption
		var cap_rect := Rect2(cap.position, cap.size)
		if not photo_window.encloses(bounds) or not photo_window.encloses(cap_rect):
			all_looks_ok = false
		if prims_unseen <= 0 or prims_unseen >= 45:
			all_looks_ok = false
		prop.mark_seen()
		prop._process(0.04)
		await _flush_draw()
		var prims_seen: int = prop.last_draw_primitive_count()
		max_prims = maxi(max_prims, prims_seen)
		if prims_seen <= 0 or prims_seen >= 45:
			all_looks_ok = false
		prop.free()

	_check(all_looks_ok, "all 12 lore relic looks stay inside 260x180 photo window and <45 primitives (max=%d)" % max_prims)

	# Detailed state, decorative_motion freeze, witness visibility & viewport culling checks.
	var relic: Area2D = PROP_SCRIPT.new()
	relic.entry = {"id": "r13_detailed_relic", "look": "bell_mold", "role": "artifact", "title": "铸钟旧模"}
	relic.position = Vector2(320.0, 240.0)
	host.add_child(relic)
	relic.set_process(false)
	_check(relic.get_child_count() == 2, "SceneHistoryProp keeps exact 2-child layout (InspectionCaption + CollisionShape2D)")
	var shape_node := relic.get_child(1) as CollisionShape2D
	_check(shape_node != null and shape_node.shape is RectangleShape2D and (shape_node.shape as RectangleShape2D).size == Vector2(100, 80),
		"SceneHistoryProp preserves exact 100x80 CollisionShape2D at child index 1")

	# Unfocused vs focused inspection caliper + caption framing.
	host.focus_target = null
	relic._process(0.04)
	await _flush_draw()
	var prims_unfocused: int = relic.last_draw_primitive_count()
	_check(not relic.inspection_focused and not relic.inspection_caption.visible,
		"unfocused relic hides InspectionCaption and caliper halo")

	host.focus_target = relic
	relic._process(0.04)
	await _flush_draw()
	var prims_focused: int = relic.last_draw_primitive_count()
	_check(relic.inspection_focused and relic.inspection_caption.visible and prims_focused > prims_unfocused,
		"focused relic displays InspectionCaption and adds gothic brass caliper + pointer stem (%d > %d)" % [prims_focused, prims_unfocused])

	# Unread whisper motion advances under enabled decorative_motion and freezes when disabled.
	MOTION.enabled = true
	var el_before: float = relic.elapsed
	relic._process(0.05)
	_check(relic.elapsed > el_before, "unread relic advances warm whisper shimmer elapsed clock")
	var el_frozen: float = relic.elapsed
	MOTION.enabled = false
	relic._process(1.0)
	_check(is_equal_approx(relic.elapsed, el_frozen), "decorative_motion=false freezes relic whisper shimmer without rewinding")
	MOTION.enabled = true

	# Unseen vs seen caption rim tint and archived patina seal.
	var pill := relic.inspection_caption.get_theme_stylebox("normal") as StyleBoxFlat
	_check(pill != null and pill.border_color == PROP_SCRIPT.CAPSULE_RIM,
		"unread relic caption uses warm brass CAPSULE_RIM border")
	relic.mark_seen()
	relic._process(0.04)
	await _flush_draw()
	_check(relic.seen and pill != null and pill.border_color == PROP_SCRIPT.CAPSULE_ARCHIVED_RIM,
		"seen relic transitions caption rim to calm verdigris CAPSULE_ARCHIVED_RIM")
	_check(relic.inspection_text().begins_with("已记下"), "seen relic preserves recorded inspection caption prefix")

	# Offscreen viewport culling check.
	relic.position = Vector2(50000.0, 50000.0)
	relic.queue_redraw()
	await _flush_draw()
	_check(relic.last_draw_primitive_count() == 0, "offscreen SceneHistoryProp culls procedural draws (0 primitives)")
	relic.position = Vector2(320.0, 240.0)
	relic._process(0.04)
	await _flush_draw()
	_check(relic.last_draw_primitive_count() > 0 and relic.last_draw_primitive_count() < 45,
		"returning onscreen restores SceneHistoryProp procedural draw cleanly")

	# Witness visibility contract preserved.
	var witness: Area2D = PROP_SCRIPT.new()
	witness.entry = {"id": "r13_witness", "look": "scraped_page", "role": "witness", "room_id": "room_secret", "title": "刮擦书页"}
	witness.position = Vector2(320.0, 240.0)
	host.add_child(witness)
	witness.set_process(false)
	_check(not witness.visible, "witness relic starts hidden outside its authored room")
	host.current_room_id = "room_secret"
	witness._process(0.04)
	_check(witness.visible, "witness relic reveals itself upon entering authored room_id")

	witness.free()
	relic.free()
	host.free()
	await process_frame


func _validate_shortcut_ratchet_gates() -> void:
	var host := StubHost.new()
	root.add_child(host)
	var all_themes_ok := true
	var max_prims := 0

	for theme in ALL_GATE_THEMES:
		host.config["id"] = theme
		# 1) Explicit portcullis
		var p_gate: AnimatableBody2D = GATE_SCRIPT.new()
		p_gate.configure_explicit(host, {
			"id": "lever_p_" + theme,
			"shortcut_id": "sc_p_" + theme,
			"gate_kind": "portcullis",
		}, Rect2(280.0, 180.0, 44.0, 118.0))
		host.add_child(p_gate)
		p_gate.set_open(false, false, false)
		p_gate.mechanism_art.queue_redraw()
		await _flush_draw()
		var p_closed_prims: int = p_gate.last_draw_primitive_count()
		max_prims = maxi(max_prims, p_closed_prims)
		var angle_0: float = p_gate.ratchet_gear_angle()
		if p_gate.collision_layer != GATE_SCRIPT.WORLD_SOLID_LAYER or p_closed_prims <= 0 or p_closed_prims >= 45:
			all_themes_ok = false

		p_gate.set_open(true, true, false)
		p_gate._process(0.225)
		await _flush_draw()
		var angle_mid: float = p_gate.ratchet_gear_angle()
		var p_mid_prims: int = p_gate.last_draw_primitive_count()
		max_prims = maxi(max_prims, p_mid_prims)
		if not (angle_mid > angle_0 + 0.5) or p_mid_prims <= 0 or p_mid_prims >= 45:
			all_themes_ok = false

		# Finish 0.45s travel -> latch spark triggers without extra child nodes!
		p_gate._process(0.30)
		await _flush_draw()
		var angle_end: float = p_gate.ratchet_gear_angle()
		var p_spark_prims: int = p_gate.last_draw_primitive_count()
		max_prims = maxi(max_prims, p_spark_prims)
		if not (angle_end > angle_mid + 0.5) or not p_gate.is_latch_spark_active() or p_gate.latch_spark_count != 1:
			all_themes_ok = false
		if p_gate.get_child_count() != 2 or p_spark_prims <= 0 or p_spark_prims >= 45:
			all_themes_ok = false

		# Let 0.24s latch spark decay and verify idle sleep.
		p_gate._process(0.30)
		if p_gate.is_latch_spark_active() or p_gate.is_processing():
			all_themes_ok = false

		# 2) Explicit drop_bridge
		var b_gate: AnimatableBody2D = GATE_SCRIPT.new()
		b_gate.configure_explicit(host, {
			"id": "lever_b_" + theme,
			"shortcut_id": "sc_b_" + theme,
			"gate_kind": "drop_bridge",
			"hinge_side": -1,
		}, Rect2(260.0, 260.0, 136.0, 20.0))
		host.add_child(b_gate)
		b_gate.set_open(false, false, false)
		b_gate.mechanism_art.queue_redraw()
		await _flush_draw()
		var b_closed_prims: int = b_gate.last_draw_primitive_count()
		max_prims = maxi(max_prims, b_closed_prims)
		if b_gate.collision_layer != 0 or b_closed_prims <= 0 or b_closed_prims >= 45:
			all_themes_ok = false
		b_gate.set_open(true, true, false)
		b_gate._process(0.225)
		b_gate._process(0.30)
		await _flush_draw()
		var b_spark_prims: int = b_gate.last_draw_primitive_count()
		max_prims = maxi(max_prims, b_spark_prims)
		if b_gate.collision_layer != GATE_SCRIPT.WORLD_SOLID_LAYER or not b_gate.is_latch_spark_active() or b_gate.get_child_count() != 2:
			all_themes_ok = false
		if b_spark_prims <= 0 or b_spark_prims >= 45:
			all_themes_ok = false
		b_gate._process(0.30)
		if b_gate.is_latch_spark_active() or b_gate.is_processing():
			all_themes_ok = false

		p_gate.free()
		b_gate.free()

	_check(all_themes_ok, "all 6 chapter themes pass portcullis & drop_bridge ratchet rotation, latch spark, zero extra nodes & <45 prims (max=%d)" % max_prims)

	# Legacy side-arch lever mechanism layer + instant restore + reduced motion + offscreen culling.
	var lever := Area2D.new()
	lever.name = "r13_side_lever"
	lever.position = Vector2(360.0, 260.0)
	lever.set_meta("kind", "lever")
	lever.set_meta("shortcut_id", "sc_side_test")
	host.add_child(lever)
	var side_gate: AnimatableBody2D = GATE_SCRIPT.attach_to_lever_prefab(host, lever, {"id": "r13_side_lever", "shortcut_id": "sc_side_test"})
	if side_gate != null:
		side_gate.set_open(false, false, false)
	_check(side_gate != null and side_gate.collision_layer == GATE_SCRIPT.MECHANISM_LAYER,
		"legacy side-arch lever preserves isolated MECHANISM_LAYER=512 when closed")
	side_gate.mechanism_art.queue_redraw()
	await _flush_draw()
	_check(side_gate.last_draw_primitive_count() > 0 and side_gate.last_draw_primitive_count() < 45,
		"legacy side-arch renders within <45 primitive budget (%d)" % side_gate.last_draw_primitive_count())

	# Instant restore never plays latch spark or keeps _process running.
	side_gate.set_open(true, false, false)
	_check(side_gate.is_open and side_gate.collision_layer == 0 and side_gate.latch_spark_count == 0 and not side_gate.is_latch_spark_active() and not side_gate.is_processing(),
		"instant restore opens side-arch silently with zero latch spark and idle _process sleep")

	# Reduced motion suppresses latch spark timer.
	side_gate.set_open(false, false, false)
	MOTION.enabled = false
	side_gate.set_open(true, true, false)
	side_gate._process(0.50)
	_check(is_equal_approx(side_gate.travel, 1.0) and not side_gate.is_latch_spark_active() and not side_gate.is_processing(),
		"decorative_motion=false completes gate travel cleanly without lingering spark timer")
	MOTION.enabled = true

	# Offscreen culling check on GateMechanismArt.
	lever.position = Vector2(50000.0, 50000.0)
	side_gate.mechanism_art.queue_redraw()
	await _flush_draw()
	_check(side_gate.last_draw_primitive_count() == 0, "offscreen PhysicalShortcutGate culls mechanism draws (0 primitives)")
	lever.position = Vector2(360.0, 260.0)
	side_gate.mechanism_art._process(0.15)
	await _flush_draw()
	_check(side_gate.last_draw_primitive_count() > 0 and side_gate.last_draw_primitive_count() < 45,
		"re-entering viewport redraws PhysicalShortcutGate mechanism cleanly")

	lever.free()
	host.free()
	await process_frame


func _validate_secret_wall_seam_and_collapse() -> void:
	var host := StubHost.new()
	root.add_child(host)
	var all_biomes_ok := true
	var max_prims := 0

	for spec in ALL_WALL_CHAPTERS:
		var wall: Area2D = WALL_SCRIPT.new()
		var cid := String(spec.clue)
		wall.configure({
			"id": cid,
			"region_id": String(spec.region),
			"entrance_room_id": "room_entry",
			"hidden_room_id": "room_hidden",
			"clue": {"position": [320.0, 240.0]},
		}, host)
		wall.position = Vector2(320.0, 240.0)
		var hit_stages: Array[int] = []
		var broken_ids: Array[String] = []
		wall.wall_hit.connect(func(stage: int, _src: String) -> void: hit_stages.append(stage))
		wall.wall_broken.connect(func(id: String) -> void: broken_ids.append(id))
		host.add_child(wall)
		wall.set_process(false)
		wall.set_physics_process(false)

		if wall.material_kind != String(spec.kind) or wall.wall_orientation != String(spec.orient):
			all_biomes_ok = false
		if wall.collision_layer != 0 or wall.is_in_group("hazard") or wall.is_in_group("pogo_surface"):
			all_biomes_ok = false

		# Stage 0: subtle seam draft seepage & decorative_motion freeze.
		MOTION.enabled = true
		wall._process(0.05)
		await _flush_draw()
		var p0: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p0)
		var el0: float = wall.seam_elapsed
		if not wall.seam_draft_active() or el0 <= 0.0 or p0 <= 0 or p0 >= 45:
			all_biomes_ok = false
		MOTION.enabled = false
		wall._process(0.50)
		if not is_equal_approx(wall.seam_elapsed, el0):
			all_biomes_ok = false
		MOTION.enabled = true

		# Stage 1: first hit fracture glow
		wall.register_weapon_hit("melee", Vector2.RIGHT, null)
		await _flush_draw()
		var p1: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p1)
		if wall.hits_taken != 1 or wall.is_broken or p1 <= 0 or p1 >= 45:
			all_biomes_ok = false

		# Stage 2: deeper glowing interior fissure veins + active debris still <45 prims
		wall.register_weapon_hit("flying_needle", Vector2.RIGHT, null)
		await _flush_draw()
		var p2: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p2)
		if wall.hits_taken != 2 or wall.is_broken or p2 <= 0 or p2 >= 45:
			all_biomes_ok = false

		# Stage 3: collapse + story_flags persistence + carved broken-arch reveal framing
		wall.register_weapon_hit("thread_skill", Vector2.RIGHT, null)
		for _step in 28:
			wall._process(0.04)
		await _flush_draw()
		var p3: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p3)
		if not wall.is_broken or not wall.has_breached_arch_framing() or wall.seam_draft_active():
			all_biomes_ok = false
		if not bool(host.story_flags.get(wall.broken_flag_key(), false)):
			all_biomes_ok = false
		if hit_stages != [1, 2, 3] or broken_ids != [cid]:
			all_biomes_ok = false
		if p3 <= 0 or p3 >= 45:
			all_biomes_ok = false

		# Offscreen viewport culling check on breached secret wall
		wall.position = Vector2(50000.0, 50000.0)
		wall.queue_redraw()
		await _flush_draw()
		if wall.last_draw_primitive_count() != 0:
			all_biomes_ok = false
		wall.position = Vector2(320.0, 240.0)
		wall.queue_redraw()
		await _flush_draw()
		if wall.last_draw_primitive_count() <= 0 or wall.last_draw_primitive_count() >= 45:
			all_biomes_ok = false

		wall.free()

	_check(all_biomes_ok, "all 6 chapter secret walls (ch01..ch06) pass seam seepage, stages 0..3 fissure/arch reveal, signals, flags & <45 prims (max=%d)" % max_prims)

	host.free()
	await process_frame


func _run() -> void:
	var initial_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_audit_source_invariants()
	await _validate_lore_relic_pedestals()
	await _validate_shortcut_ratchet_gates()
	await _validate_secret_wall_seam_and_collapse()
	MOTION.enabled = true
	await process_frame
	await process_frame
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(final_orphans <= initial_orphans, "zero orphan nodes leaked (initial=%d final=%d)" % [initial_orphans, final_orphans])
	_check(checks >= 20, "validation exercises >= 20 assertions (actual=%d)" % checks)
	if failures.is_empty():
		print("R13_RELIC_SHORTCUT_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("R13_RELIC_SHORTCUT_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
