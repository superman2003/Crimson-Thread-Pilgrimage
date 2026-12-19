extends SceneTree
## WP-R19-3 validation suite: Ch04-Ch06 Boss Overhaul bespoke gothic hazard & telegraph craft.
## Verifies ThornyMotherRoot, MotherRootSporeBurst, MirrorCloneAfterimage,
## CrownCollapseBarrierSet, and CrownKeyholeCrossBeam in warning, active, fade, and
## reduced-flash modes across Headless and OpenGL3 with zero AA draw args and zero leaks.

const GARDENER := preload("res://scripts/boss_overhaul_broken_string_gardener.gd")
const BRIDE := preload("res://scripts/boss_overhaul_silent_pilgrim_commander.gd")
const CROWN := preload("res://scripts/boss_overhaul_silent_crown_core.gd")

const TARGET_PATHS := [
	"res://scripts/boss_overhaul_broken_string_gardener.gd",
	"res://scripts/boss_overhaul_silent_pilgrim_commander.gd",
	"res://scripts/boss_overhaul_silent_crown_core.gd",
]

var checks := 0
var failures := 0


class MockBossActor extends Node2D:
	var is_boss := true
	var kind := ""
	var dying := false
	var battle_phase := 3
	var attack_execution_serial := 1
	var attack_has_hit := false
	var paid_body_or_strike_serial := -1

	func world_residency_active() -> bool:
		return true

	func _play_combat_material(_key: String, _db: float = 0.0) -> void:
		pass


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R19_BOSS_OVERHAUL_CH04_CH06_CRAFT_FAIL: " + label)


func _run() -> void:
	_check_static_hygiene()
	_check_preserved_constants()
	await _check_ch04_gardener_visuals()
	await _check_ch05_bride_visuals()
	await _check_ch06_crown_visuals()
	await process_frame
	await process_frame
	if failures > 0:
		print("R19_BOSS_OVERHAUL_CH04_CH06_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R19_BOSS_OVERHAUL_CH04_CH06_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
	quit(0)


func _check_static_hygiene() -> void:
	var aa_re := RegEx.new()
	aa_re.compile("draw_(line|polyline|arc)\\([^\\n]*,\\s*" + "true" + "\\s*\\)")
	var prop_re := RegEx.new()
	prop_re.compile("anti" + "aliased\\s*=\\s*" + "true")
	var banned_terms: Array[String] = [
		"hol" + "low" + " knight",
		"silk" + "song",
		"nine" + " sols",
		"blasphe" + "mous",
		"空" + "洞" + "骑" + "士",
		"丝" + "之" + "歌",
		"九" + "日",
		"渎" + "神",
	]
	for path: String in TARGET_PATHS:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), "%s readable" % path)
		_check(aa_re.search(src) == null, "%s has zero trailing true-AA draw args" % path)
		_check(prop_re.search(src) == null, "%s has zero AA-enabled property assignments" % path)
		_check(src.find("func _is_reduced_flash()") != -1, "%s exposes _is_reduced_flash()" % path)
		_check(src.find("shared_wound_receipt") != -1, "%s preserves shared_wound_receipt" % path)
		var lower := src.to_lower()
		for term: String in banned_terms:
			_check(lower.find(term) == -1 and src.find(term) == -1, "%s free of banned term" % path)

	var bride_src := FileAccess.get_file_as_string(TARGET_PATHS[1])
	var crown_src := FileAccess.get_file_as_string(TARGET_PATHS[2])
	_check(bride_src.find("boss_overhaul_live") != -1, "Ch05 preserves boss_overhaul_live metadata check")
	_check(crown_src.find("boss_overhaul_live") != -1, "Ch06 preserves boss_overhaul_live metadata check")
	for bound_key: String in ["orig_min_x", "collapsed_min_x", "collapsed_max_x", "orig_max_x"]:
		_check(crown_src.find(bound_key) != -1, "Ch06 preserves barrier bound %s" % bound_key)


func _check_preserved_constants() -> void:
	_check(is_equal_approx(GARDENER.WARNING_SECONDS, 0.75), "Ch04 WARNING_SECONDS == 0.75")
	_check(is_equal_approx(GARDENER.ACTIVE_SECONDS, 1.65), "Ch04 ACTIVE_SECONDS == 1.65")
	_check(is_equal_approx(GARDENER.RETRACT_SECONDS, 0.24), "Ch04 RETRACT_SECONDS == 0.24")
	_check(is_equal_approx(GARDENER.PULSE_INTERVAL, 5.4), "Ch04 PULSE_INTERVAL == 5.4")
	_check(is_equal_approx(GARDENER.STAND_OFFSET, 260.0), "Ch04 STAND_OFFSET == 260.0")
	_check(is_equal_approx(GARDENER.MIN_STAND_CLEARANCE, 115.0), "Ch04 MIN_STAND_CLEARANCE == 115.0")

	_check(is_equal_approx(BRIDE.CLONE_DELAY_SECONDS, 0.32), "Ch05 CLONE_DELAY_SECONDS == 0.32")
	_check(is_equal_approx(BRIDE.CLONE_ACTIVE_SECONDS, 0.14), "Ch05 CLONE_ACTIVE_SECONDS == 0.14")
	_check(is_equal_approx(BRIDE.CLONE_FADE_SECONDS, 0.16), "Ch05 CLONE_FADE_SECONDS == 0.16")

	_check(is_equal_approx(CROWN.TARGET_SHRINK_RATIO, 0.24), "Ch06 TARGET_SHRINK_RATIO == 0.24")
	_check(is_equal_approx(CROWN.MIN_SIDE_SHRINK_RATIO, 0.055), "Ch06 MIN_SIDE_SHRINK_RATIO == 0.055")
	_check(is_equal_approx(CROWN.KEYHOLE_WARNING_SECONDS, 0.68), "Ch06 KEYHOLE_WARNING_SECONDS == 0.68")
	_check(is_equal_approx(CROWN.KEYHOLE_ACTIVE_SECONDS, 0.32), "Ch06 KEYHOLE_ACTIVE_SECONDS == 0.32")
	_check(is_equal_approx(CROWN.KEYHOLE_FADE_SECONDS, 0.16), "Ch06 KEYHOLE_FADE_SECONDS == 0.16")
	_check(is_equal_approx(CROWN.KEYHOLE_COOLDOWN_SECONDS, 2.35), "Ch06 KEYHOLE_COOLDOWN_SECONDS == 2.35")
	_check(is_equal_approx(CROWN.PHASE_THREE_CLEAVE_SURGE_SPEED, 145.0), "Ch06 PHASE_THREE_CLEAVE_SURGE_SPEED == 145.0")


func _render_frame(node: CanvasItem) -> void:
	node.queue_redraw()
	await process_frame


func _check_ch04_gardener_visuals() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var actor := MockBossActor.new()
	actor.kind = "broken_string_gardener"
	stage.add_child(actor)

	var mother_root := GARDENER.ThornyMotherRoot.new()
	mother_root.owner_actor = actor
	mother_root.position = Vector2(320.0, 260.0)
	stage.add_child(mother_root)
	# Warning phase
	mother_root.age = 0.25
	_check(not mother_root.is_armed(), "ThornyMotherRoot unarmed during warning")
	_check(mother_root.get_pogo_surface_rect() == Rect2(), "ThornyMotherRoot pogo rect empty during warning")
	await _render_frame(mother_root)
	# Active phase
	mother_root.age = 0.90
	_check(mother_root.is_armed(), "ThornyMotherRoot armed during active")
	_check(mother_root.get_pogo_surface_rect().size == Vector2(60.0, 44.0), "ThornyMotherRoot pogo surface rect preserved")
	await _render_frame(mother_root)
	# Reduced-flash + retract + pogo burst
	mother_root.reduced_flash = true
	_check(mother_root._is_reduced_flash(), "ThornyMotherRoot reduced-flash active")
	await _render_frame(mother_root)
	mother_root.on_pogo_struck(null, Vector2(320.0, 180.0))
	_check(mother_root.pogo_bounce_count == 1, "ThornyMotherRoot pogo bounce increments")
	# Low-height retract triangulation probes (h ~ 16px, 8.4px, 3.45px) with physics paused
	mother_root.set_physics_process(false)
	var root_total: float = mother_root.arm_delay + mother_root.active_life + mother_root.retract_life
	for rem: float in [0.042, 0.022, 0.009]:
		mother_root.age = root_total - rem
		await _render_frame(mother_root)
	_check(not mother_root.cancelled, "ThornyMotherRoot low-height retract probes rendered cleanly")

	var burst := GARDENER.MotherRootSporeBurst.new()
	burst.position = Vector2(320.0, 180.0)
	stage.add_child(burst)
	burst.age = 0.10
	await _render_frame(burst)
	burst.reduced_flash = true
	_check(burst._is_reduced_flash(), "MotherRootSporeBurst reduced-flash active")
	burst.age = 0.22
	await _render_frame(burst)

	stage.queue_free()
	await process_frame


func _check_ch05_bride_visuals() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var actor := MockBossActor.new()
	actor.kind = "silent_pilgrim_commander"
	stage.add_child(actor)

	for pincer: bool in [false, true]:
		var clone := BRIDE.MirrorCloneAfterimage.new()
		clone.owner_actor_ref = weakref(actor)
		clone.slash_direction = -1 if pincer else 1
		clone.cross_pincer = pincer
		clone.hit_width = 196.0 if pincer else 184.0
		clone.position = Vector2(400.0, 260.0)
		stage.add_child(clone)
		_check(clone._slash_rect().size == Vector2(clone.hit_width, 96.0), "MirrorCloneAfterimage slash rect preserved (pincer=%s)" % str(pincer))
		# Warning
		clone.age = 0.14
		await _render_frame(clone)
		# Active
		clone.age = 0.36
		await _render_frame(clone)
		# Fade + reduced-flash + near-zero fade edge probe
		clone.reduced_flash = true
		_check(clone._is_reduced_flash(), "MirrorCloneAfterimage reduced-flash active")
		clone.set_physics_process(false)
		clone.age = 0.52
		await _render_frame(clone)
		clone.age = clone.arm_delay + clone.active_duration + clone.fade_duration - 0.001
		await _render_frame(clone)
		clone.cancel()

	stage.queue_free()
	await process_frame


func _check_ch06_crown_visuals() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var actor := MockBossActor.new()
	actor.kind = "silent_crown_core"
	stage.add_child(actor)

	var barrier := CROWN.CrownCollapseBarrierSet.new()
	barrier.owner_actor_ref = weakref(actor)
	barrier.orig_min_x = 120.0
	barrier.collapsed_min_x = 220.0
	barrier.collapsed_max_x = 620.0
	barrier.orig_max_x = 720.0
	barrier.floor_y = 320.0
	stage.add_child(barrier)
	barrier.pulse_side(-1)
	barrier.pulse_side(1)
	await _render_frame(barrier)
	barrier.reduced_flash = true
	_check(barrier._is_reduced_flash(), "CrownCollapseBarrierSet reduced-flash active")
	await _render_frame(barrier)

	var beam := CROWN.CrownKeyholeCrossBeam.new()
	beam.owner_actor_ref = weakref(actor)
	beam.floor_y = 320.0
	beam.position = Vector2(420.0, 128.0)
	stage.add_child(beam)
	_check(beam.ARM_ANGLES == [-0.26, 0.26], "CrownKeyholeCrossBeam ARM_ANGLES preserved")
	_check(is_equal_approx(beam.half_span, 185.0) and is_equal_approx(beam.beam_radius, 14.0), "CrownKeyholeCrossBeam geometry preserved")
	_check(not beam._hits_center(Vector2(420.0, 278.0)), "CrownKeyholeCrossBeam spares grounded player")
	_check(beam._hits_center(Vector2(420.0, 128.0)), "CrownKeyholeCrossBeam hits airborne player at anchor")
	# Warning
	beam.age = 0.28
	await _render_frame(beam)
	# Active
	beam.age = 0.80
	await _render_frame(beam)
	# Fade + reduced-flash
	beam.reduced_flash = true
	_check(beam._is_reduced_flash(), "CrownKeyholeCrossBeam reduced-flash active")
	beam.age = 1.06
	await _render_frame(beam)
	beam.cancel()

	stage.queue_free()
	await process_frame
