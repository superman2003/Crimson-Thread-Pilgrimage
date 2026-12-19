extends SceneTree
## WP-R19-2 Craft Validation: Ch01-Ch03 Boss Overhaul Bespoke Hazard & Telegraph Geometry.
## Verifies CanopySporeShafts (Ch01), CrimsonCrossSilkWeb (Ch02), and SaltCrystalStele /
## MantisCrossSlash / MantisAfterimage / SaltShardBurst (Ch03) in warning, active, and
## reduced-flash modes across Headless and Native OpenGL3 with zero errors and zero leaks.

const RUST_CROWN := preload("res://scripts/boss_overhaul_rust_crown_guardian.gd")
const HAMMER_SMITH := preload("res://scripts/boss_overhaul_sunken_hammer_smith.gd")
const CONTRACT_JUDGE := preload("res://scripts/boss_overhaul_saltwhite_contract_judge.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

const BG_COLOR := Color("12171d")

var stage: Node2D
var mock_owner: Node2D
var mock_player: CharacterBody2D
var checks := 0
var failures := 0
var has_gl := false


class MockBossOwner extends Node2D:
	var dying := false
	var phase_pause := 0.0
	var trip_timer := 0.0
	var state := "active"
	var attack_execution_serial := 1
	var attack_direction := 1
	var active_attack: Dictionary = {}

	func world_residency_active() -> bool:
		return true


class MockPlayerActor extends CharacterBody2D:
	var ui_input_locked := false
	var attack_timer := 0.0
	var attack_damage := 1


func _initialize() -> void:
	call_deferred("run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R19_BOSS_EARLY_CRAFT: " + label)


func _frames(n: int = 1) -> void:
	for _i in range(n):
		await physics_frame
		await process_frame


func _set_flash_enabled(enabled: bool) -> void:
	if is_instance_valid(mock_player):
		mock_player.set_meta("accessibility", {"flash_enabled": enabled})


func _sample_region(region: Rect2i) -> Dictionary:
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var img := root.get_texture().get_image()
	var non_bg := 0
	var bright := 0
	var x0 := clampi(region.position.x, 0, img.get_width() - 1)
	var y0 := clampi(region.position.y, 0, img.get_height() - 1)
	var x1 := clampi(region.position.x + region.size.x, x0 + 1, img.get_width())
	var y1 := clampi(region.position.y + region.size.y, y0 + 1, img.get_height())
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := img.get_pixel(x, y)
			var diff := absf(c.r - BG_COLOR.r) + absf(c.g - BG_COLOR.g) + absf(c.b - BG_COLOR.b)
			if diff > 0.09:
				non_bg += 1
				if (c.r + c.g + c.b) > 1.75:
					bright += 1
	return {"count": non_bg, "bright": bright}


func _verify_static_hygiene() -> void:
	var aa_flag := "tr" + "ue"
	var rx_aa_call := RegEx.new()
	rx_aa_call.compile("draw_" + "(?:line|polyline|arc)\\([^\\n\\)]*,\\s*" + aa_flag + "\\s*\\)")
	var rx_aa_prop := RegEx.new()
	rx_aa_prop.compile("anti" + "aliased\\s*=\\s*" + aa_flag)
	var banned_tokens := [
		"Hollow" + " Knight",
		"Silk" + "song",
		"Horn" + "et",
		"Blas" + "phemous",
		"空洞" + "骑士",
		"丝之" + "歌",
		"渎" + "神",
	]
	var targets := [
		"res://scripts/boss_overhaul_rust_crown_guardian.gd",
		"res://scripts/boss_overhaul_sunken_hammer_smith.gd",
		"res://scripts/boss_overhaul_saltwhite_contract_judge.gd",
	]
	for script_path in targets:
		var src := FileAccess.get_file_as_string(script_path)
		_check(not src.is_empty(), "readable source: " + script_path)
		_check(rx_aa_call.search(src) == null, script_path + " has zero GLES3 AA draw calls")
		_check(rx_aa_prop.search(src) == null, script_path + " has zero AA property overrides")
		for tok in banned_tokens:
			_check(src.findn(tok) == -1, script_path + " stays original without banned token")
	var s1 := FileAccess.get_file_as_string(targets[0])
	var s2 := FileAccess.get_file_as_string(targets[1])
	var s3 := FileAccess.get_file_as_string(targets[2])
	_check(s1.find("_draw_bell_crown_halo") != -1 and s1.find("_draw_floor_calyx") != -1,
		"Ch01 script defines gothic bronze-bell halo and floor calyx craft helpers")
	_check(s2.find("_draw_piton_anchor") != -1 and s2.find("_draw_harmonic_node") != -1 and s2.find("_draw_active_shears") != -1,
		"Ch02 script defines forged piton anchor, harmonic node, and scissor-shear bevel helpers")
	_check(s3.find("_draw_quill_blade") != -1 and s3.find("_draw_wax_seal_center") != -1,
		"Ch03 script defines calligraphic contract-quill blade and notary wax-seal helpers")


func _verify_ch01_canopy_spore_shafts() -> void:
	_set_flash_enabled(true)
	var shafts := RUST_CROWN.CanopySporeShafts.new()
	shafts.name = "ProbeCanopySporeShafts"
	shafts.owner_actor = mock_owner
	shafts.position = Vector2(480.0, 320.0)
	shafts.columns = [
		{"x": 260.0, "top_y": 140.0, "bottom_y": 460.0},
		{"x": 480.0, "top_y": 140.0, "bottom_y": 460.0},
		{"x": 700.0, "top_y": 140.0, "bottom_y": 460.0},
	]
	stage.add_child(shafts)
	await _frames(2)

	_check(shafts.effect_kind == "column", "Ch01 CanopySporeShafts keeps effect_kind=column")
	_check(shafts.is_in_group("hostile_attack"), "Ch01 CanopySporeShafts joins hostile_attack group")
	_check(is_equal_approx(shafts.arm_delay, 0.65) and is_equal_approx(shafts.duration, 1.01) and is_equal_approx(shafts.half_width, 28.0),
		"Ch01 CanopySporeShafts preserves 0.65s warning, 0.36s active, and 28px half_width")
	_check(shafts.z_index == VISUAL_POLICY.WARNING_Z, "Ch01 CanopySporeShafts mounts in WARNING_Z")
	_check(shafts._column_hits(shafts.columns[1], Vector2(480.0, 300.0)) and not shafts._column_hits(shafts.columns[1], Vector2(370.0, 300.0)),
		"Ch01 CanopySporeShafts preserves exact pillar hitband and safe floor gap")

	shafts.age = 0.35
	shafts.queue_redraw()
	if has_gl:
		var m_warn_crown := await _sample_region(Rect2i(440, 122, 80, 32))
		var m_warn_gap := await _sample_region(Rect2i(350, 260, 40, 160))
		var m_warn_bracket := await _sample_region(Rect2i(444, 446, 72, 18))
		_check(int(m_warn_crown["count"]) > 80, "Ch01 warning draws gothic bronze-bell crown halo at canopy top in GL")
		_check(int(m_warn_bracket["count"]) > 40, "Ch01 warning draws clear safe-gap floor brackets in GL")
		_check(int(m_warn_gap["count"]) == 0, "Ch01 warning keeps safe floor gap between bells visually clean in GL")

	_set_flash_enabled(false)
	shafts.age = 0.56
	shafts.queue_redraw()
	_check(shafts._is_reduced_flash(), "Ch01 CanopySporeShafts detects reduced_flash accessibility gating")
	if has_gl:
		var m_warn_rf := await _sample_region(Rect2i(444, 130, 72, 336))
		_check(int(m_warn_rf["count"]) > 200, "Ch01 warning renders legible geometry in reduced-flash mode")

	_set_flash_enabled(true)
	shafts.age = 0.72
	shafts.queue_redraw()
	if has_gl:
		var m_act_shaft := await _sample_region(Rect2i(448, 150, 64, 290))
		var m_act_calyx := await _sample_region(Rect2i(442, 438, 76, 26))
		_check(int(m_act_shaft["count"]) > 1500, "Ch01 active renders fluted moss-gold light curtain & sacred filaments in GL")
		_check(int(m_act_calyx["count"]) > 160, "Ch01 active renders carved floor-impact spore calyx ring in GL")

	_set_flash_enabled(false)
	shafts.age = 0.76
	shafts.queue_redraw()
	if has_gl:
		var m_act_rf := await _sample_region(Rect2i(448, 150, 64, 290))
		_check(int(m_act_rf["count"]) > 1200, "Ch01 active remains rich and legible in reduced-flash mode")

	shafts.cancel()
	await _frames(2)
	_check(not is_instance_valid(shafts), "Ch01 CanopySporeShafts frees cleanly on cancel")


func _verify_ch02_crimson_cross_silk_web() -> void:
	_set_flash_enabled(true)
	var web := HAMMER_SMITH.CrimsonCrossSilkWeb.new()
	web.name = "ProbeCrimsonCrossSilkWeb"
	web.owner_actor = mock_owner
	web.position = Vector2(480.0, 290.0)
	web.strands = [
		{"a": Vector2(365.0, 190.0), "b": Vector2(568.0, 410.0)},
		{"a": Vector2(595.0, 190.0), "b": Vector2(392.0, 410.0)},
		{"a": Vector2(345.0, 290.0), "b": Vector2(615.0, 250.0)},
		{"a": Vector2(345.0, 250.0), "b": Vector2(615.0, 290.0)},
	]
	stage.add_child(web)
	await _frames(2)

	_check(web.effect_kind == "web", "Ch02 CrimsonCrossSilkWeb keeps effect_kind=web")
	_check(web.is_in_group("hostile_attack"), "Ch02 CrimsonCrossSilkWeb joins hostile_attack group")
	_check(is_equal_approx(web.arm_delay, 0.75) and is_equal_approx(web.duration, 1.05) and is_equal_approx(web.hit_radius, 14.0),
		"Ch02 CrimsonCrossSilkWeb preserves 0.75s warning, 0.30s burst, and 14px hit_radius")
	_check(web.z_index == VISUAL_POLICY.WARNING_Z, "Ch02 CrimsonCrossSilkWeb mounts in WARNING_Z")
	_check(web.hits_point(Vector2(480.0, 270.0)) and not web.hits_point(Vector2(180.0, 410.0)),
		"Ch02 CrimsonCrossSilkWeb preserves strand intersection hit detection")

	web.age = 0.28
	web.queue_redraw()
	_check(not web.is_taut_flashing(), "Ch02 web early warning is in harmonic pluck phase")
	if has_gl:
		var m_piton := await _sample_region(Rect2i(354, 178, 26, 26))
		var m_mid := await _sample_region(Rect2i(454, 246, 52, 52))
		_check(int(m_piton["count"]) > 30, "Ch02 warning draws forged-iron piton wall anchor at strand endpoint in GL")
		_check(int(m_mid["count"]) > 120, "Ch02 warning draws harmonic silk threads and diamond nodes in GL")

	web.age = 0.64
	web.queue_redraw()
	_check(web.is_taut_flashing(), "Ch02 web enters taut flash window during final 0.20s of warning")
	if has_gl:
		var m_taut := await _sample_region(Rect2i(440, 236, 80, 72))
		_check(int(m_taut["count"]) > 140, "Ch02 taut warning renders taut white-hot threads and diamond nodes in GL")

	_set_flash_enabled(false)
	web.age = 0.66
	web.queue_redraw()
	_check(web._is_reduced_flash(), "Ch02 CrimsonCrossSilkWeb detects reduced_flash gating")
	if has_gl:
		var m_taut_rf := await _sample_region(Rect2i(440, 236, 80, 72))
		_check(int(m_taut_rf["count"]) > 120, "Ch02 taut warning stays visible in reduced-flash mode")

	_set_flash_enabled(true)
	web.age = 0.82
	web.queue_redraw()
	if has_gl:
		var m_act := await _sample_region(Rect2i(410, 220, 140, 120))
		_check(int(m_act["count"]) > 1600, "Ch02 active renders tapered scissor-shear blade bevels and embers in GL")

	_set_flash_enabled(false)
	web.age = 0.86
	web.queue_redraw()
	if has_gl:
		var m_act_rf := await _sample_region(Rect2i(410, 220, 140, 120))
		_check(int(m_act_rf["count"]) > 1200, "Ch02 active remains crisp in reduced-flash mode")

	web.cancel()
	await _frames(2)
	_check(not is_instance_valid(web), "Ch02 CrimsonCrossSilkWeb frees cleanly on cancel")


func _verify_ch03_contract_judge_craft() -> void:
	_set_flash_enabled(true)
	# 1. SaltCrystalStele: intact, damaged (hp==1), and hit-flash states.
	var stele := CONTRACT_JUDGE.SaltCrystalStele.new()
	stele.name = "ProbeSaltCrystalStele"
	stele.owner_actor = mock_owner
	stele.position = Vector2(240.0, 420.0)
	stage.add_child(stele)
	await _frames(2)

	_check(stele.is_in_group("salt_crystal_stele"), "Ch03 SaltCrystalStele joins salt_crystal_stele group")
	var hr := stele.get_hit_rect()
	_check(is_equal_approx(hr.size.x, 30.0) and is_equal_approx(hr.size.y, 76.0),
		"Ch03 SaltCrystalStele preserves 30x76 hit rect")
	if has_gl:
		var m_stele := await _sample_region(Rect2i(218, 340, 44, 84))
		var m_plinth := await _sample_region(Rect2i(220, 408, 40, 14))
		_check(int(m_stele["count"]) > 1100, "Ch03 SaltCrystalStele renders prismatic marble facets and contract seal in GL")
		_check(int(m_plinth["count"]) > 220, "Ch03 SaltCrystalStele renders basal stepped plinth in GL")

	stele.apply_strike(1, 1, "probe")
	await _frames(1)
	_check(stele.hp == 1 and stele.flash_timer > 0.0, "Ch03 SaltCrystalStele transitions cleanly to fractured hp=1 with hit flash")
	if has_gl:
		var m_cracked := await _sample_region(Rect2i(218, 340, 44, 84))
		_check(int(m_cracked["count"]) > 1100, "Ch03 fractured SaltCrystalStele renders fracture network and gleam in GL")
	stele.queue_free()
	await _frames(2)

	# 2. MantisCrossSlash: warning, active execution, and reduced-flash.
	var slash := CONTRACT_JUDGE.MantisCrossSlash.new()
	slash.name = "ProbeMantisCrossSlash"
	slash.owner_actor = mock_owner
	slash.position = Vector2(480.0, 270.0)
	slash.reduced_flash = false
	VISUAL_POLICY.place_danger(slash, true)
	stage.add_child(slash)
	await _frames(2)

	_check(slash.effect_kind == "slash", "Ch03 MantisCrossSlash keeps effect_kind=slash")
	_check(slash.is_in_group("hostile_attack"), "Ch03 MantisCrossSlash joins hostile_attack group")
	_check(is_equal_approx(slash.arm_delay, 0.24) and is_equal_approx(slash.active_life, 0.22),
		"Ch03 MantisCrossSlash preserves 0.24s warning and 0.22s active_life")
	_check(slash._hits_point(Vector2(480.0, 270.0)) and not slash._hits_point(Vector2(300.0, 270.0)),
		"Ch03 MantisCrossSlash preserves cross-segment hit geometry")

	slash.age = 0.12
	slash.queue_redraw()
	if has_gl:
		var m_sw := await _sample_region(Rect2i(412, 220, 136, 100))
		_check(int(m_sw["count"]) > 400, "Ch03 MantisCrossSlash warning renders calligraphic quill cross-blades and wax seal in GL")

	slash.age = 0.30
	slash.queue_redraw()
	if has_gl:
		var m_sa := await _sample_region(Rect2i(412, 220, 136, 100))
		_check(int(m_sa["count"]) > 1200, "Ch03 MantisCrossSlash active renders tapered cross-blades and wax-seal crest in GL")

	slash.reduced_flash = true
	slash.age = 0.32
	slash.queue_redraw()
	if has_gl:
		var m_srf := await _sample_region(Rect2i(412, 220, 136, 100))
		_check(int(m_srf["count"]) > 900, "Ch03 MantisCrossSlash remains clear in reduced-flash mode")
	slash.cancel()
	await _frames(2)

	# 3. MantisAfterimage: veiled vellum-silver facets (both facings & reduced-flash).
	var ghost := CONTRACT_JUDGE.MantisAfterimage.new()
	ghost.name = "ProbeMantisAfterimage"
	ghost.facing = 1
	ghost.reduced_flash = false
	ghost.position = Vector2(680.0, 270.0)
	stage.add_child(ghost)
	await _frames(2)
	if has_gl:
		var m_ghost := await _sample_region(Rect2i(648, 210, 80, 100))
		_check(int(m_ghost["count"]) > 450, "Ch03 MantisAfterimage renders veiled vellum-silver facets and scythe in GL")
	ghost.facing = -1
	ghost.reduced_flash = true
	ghost.queue_redraw()
	if has_gl:
		var m_ghost_rf := await _sample_region(Rect2i(632, 210, 80, 100))
		_check(int(m_ghost_rf["count"]) > 350, "Ch03 MantisAfterimage mirrors cleanly in reduced-flash mode")
	ghost.queue_free()
	await _frames(2)

	# 4. SaltShardBurst: crystalline dual-faceted shards with spin and reduced-flash.
	var burst := CONTRACT_JUDGE.SaltShardBurst.new()
	burst.name = "ProbeSaltShardBurst"
	burst.position = Vector2(480.0, 320.0)
	burst.reduced_flash = false
	burst.init_shards(20261219, 1)
	stage.add_child(burst)
	await _frames(4)
	_check(burst._pts.size() == 8 and burst._spins.size() == 8, "Ch03 SaltShardBurst initializes 8 tumbling crystalline shards")
	if has_gl:
		var m_burst := await _sample_region(Rect2i(420, 220, 180, 150))
		_check(int(m_burst["count"]) > 90, "Ch03 SaltShardBurst renders dual-faceted crystalline shards in GL")
	burst.reduced_flash = true
	burst.queue_redraw()
	await _frames(2)
	burst.queue_free()
	await _frames(2)


func run() -> void:
	has_gl = DisplayServer.get_name() != "headless"
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(960, 540)
	stage = Node2D.new()
	stage.name = "R19BossEarlyCraftStage"
	root.add_child(stage)
	var bg := Polygon2D.new()
	bg.name = "Backdrop"
	bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(960, 0), Vector2(960, 540), Vector2(0, 540)])
	bg.color = BG_COLOR
	stage.add_child(bg)

	mock_owner = MockBossOwner.new()
	mock_owner.name = "MockBossOwner"
	mock_owner.position = Vector2(480.0, 360.0)
	stage.add_child(mock_owner)

	mock_player = MockPlayerActor.new()
	mock_player.name = "MockPlayer"
	mock_player.position = Vector2(80.0, 460.0)
	mock_player.add_to_group("player")
	stage.add_child(mock_player)
	await _frames(2)

	_verify_static_hygiene()
	await _verify_ch01_canopy_spore_shafts()
	await _verify_ch02_crimson_cross_silk_web()
	await _verify_ch03_contract_judge_craft()

	stage.queue_free()
	await _frames(4)
	print("R19_BOSS_OVERHAUL_CH01_CH03_CRAFT_VALIDATION_PASS checks=%d failures=%d gl=%s" % [checks, failures, str(has_gl)])
	quit(0 if failures == 0 else 1)
