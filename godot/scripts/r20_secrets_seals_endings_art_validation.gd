extends SceneTree
## WP-R20-3 validation:
## Verifies integration of the 23 P0 hand-drawn sprite sheets (A-026..A-048):
## - 6-chapter 4-stage breakable secret walls (`breakable_secret_wall.gd`)
## - 6-chapter hidden route clue seams (`hidden_route_clue.gd`)
## - 8 permanent ability seal steles in sealed/unlocked states (`ability_gate_sign.gd`)
## - 3 Silent Crown endgame destiny gates in inactive/ready states (`ending_gates.gd`)
## - Manifest slice bounds, non-empty pixels, multi-state frame distinctiveness,
##   safe procedural fallback without LFS, zero antialiased=true, zero particles,
##   viewport culling re-entry, reduced-motion freezes, and zero leaked instances.

const ART := preload("res://scripts/world_secret_seal_art.gd")
const WALL_SCRIPT := preload("res://scripts/breakable_secret_wall.gd")
const CLUE_SCRIPT := preload("res://scripts/hidden_route_clue.gd")
const SIGN_SCRIPT := preload("res://scripts/ability_gate_sign.gd")
const ENDING_GATES := preload("res://scripts/ending_gates.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")

const WALL_CHAPTERS := [
	{"region": "demo_ch01_moss_bell_court", "clue": "ch01_hidden_attic", "kind": "moss_stone", "orient": "wall_seam"},
	{"region": "demo_ch02_rain_foundry_canal", "clue": "ch02_tide_listening_cell", "kind": "rusted_iron", "orient": "floor_seam"},
	{"region": "demo_ch03_saltwhite_archive", "clue": "ch03_secret_nook", "kind": "bookshelf_seam", "orient": "wall_seam"},
	{"region": "demo_ch04_broken_string_greenhouse", "clue": "ch04_beeswax_nook", "kind": "gnarled_bark", "orient": "wall_seam"},
	{"region": "demo_ch05_obsidian_pilgrim_road", "clue": "ch05_war_graves", "kind": "obsidian_brick", "orient": "wall_seam"},
	{"region": "demo_ch06_silent_crown_core", "clue": "ch06_bell_tongue_vault", "kind": "crown_filigree", "orient": "floor_seam"},
]

const CLUE_CHAPTERS := [
	{"region": "demo_ch01_moss_bell_court", "kind": "moss"},
	{"region": "demo_ch02_rain_foundry_canal", "kind": "steam"},
	{"region": "demo_ch03_saltwhite_archive", "kind": "paper"},
	{"region": "demo_ch04_broken_string_greenhouse", "kind": "root"},
	{"region": "demo_ch05_obsidian_pilgrim_road", "kind": "ash"},
	{"region": "demo_ch06_silent_crown_core", "kind": "thread"},
]

const EIGHT_ABILITIES := [
	"thread_dash",
	"silk_wall_grip",
	"echo_hook",
	"double_thread_jump",
	"bell_guard",
	"thorn_downstrike",
	"lantern_phase",
	"crown_resonance",
]

const THREE_ENDINGS := [
	{"id": "ending_a", "tint": Color(1.0, 0.84, 0.38, 0.92), "craft_kind": "sealed_bell_crown"},
	{"id": "ending_b", "tint": Color(1.0, 0.42, 0.46, 0.92), "craft_kind": "severed_crown_arch"},
	{"id": "ending_c", "tint": Color(0.52, 0.95, 1.0, 0.92), "craft_kind": "woven_loom_crown"},
]


class StubPlayer extends Node2D:
	var hp := 5


class StubHost extends Node2D:
	var player: StubPlayer
	var active_overlay := ""
	var world_loading := false
	var world_mode := false
	var world_save_blocked := false
	var chapter_transitioning := false
	var story_flags: Dictionary = {}
	var inventory_counts: Dictionary = {}
	var config: Dictionary = {"id": "demo_ch01_moss_bell_court"}
	var current_target: Node = null

	func _init() -> void:
		player = StubPlayer.new()
		player.position = Vector2(320.0, 240.0)
		add_child(player)

	func interaction_target(_candidate: Variant = null) -> Node:
		return current_target

	func _owns_permanent_item(item_id: String) -> bool:
		return int(inventory_counts.get(item_id, 0)) > 0


var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error("R20_3_FAIL: " + label)


func _flush_draw() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
	await process_frame


func _point_to_segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq <= 0.00001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _min_distance_to_polyline(p: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in range(poly.size() - 1):
		best = minf(best, _point_to_segment_distance(p, poly[i], poly[i + 1]))
	return best


func _region_pixel_stats(img: Image, rect: Rect2) -> Dictionary:
	var x0 := clampi(int(floor(rect.position.x)), 0, img.get_width() - 1)
	var y0 := clampi(int(floor(rect.position.y)), 0, img.get_height() - 1)
	var x1 := clampi(int(ceil(rect.end.x)), x0 + 1, img.get_width())
	var y1 := clampi(int(ceil(rect.end.y)), y0 + 1, img.get_height())
	var opaque := 0
	var checksum := 0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.08:
				opaque += 1
				var ri := int(round(c.r * 255.0))
				var gi := int(round(c.g * 255.0))
				var bi := int(round(c.b * 255.0))
				var ai := int(round(c.a * 255.0))
				checksum = (checksum * 131 + ((ri << 16) ^ (gi << 8) ^ bi ^ ai)) & 0x7FFFFFFF
	return {"opaque": opaque, "checksum": checksum}


func _verify_source_invariants() -> void:
	var paths := [
		"res://scripts/world_secret_seal_art.gd",
		"res://scripts/breakable_secret_wall.gd",
		"res://scripts/hidden_route_clue.gd",
		"res://scripts/ability_gate_sign.gd",
		"res://scripts/ending_gates.gd",
	]
	var aa_call_regex := RegEx.new()
	aa_call_regex.compile("(draw_line|draw_arc|draw_polyline|draw_multiline)\\([^\\n]*,\\s*true\\s*\\)")
	var aa_circle_regex := RegEx.new()
	aa_circle_regex.compile("draw_circle\\([^\\n]*,\\s*true\\s*\\)")
	var aa_prop_regex := RegEx.new()
	aa_prop_regex.compile("\\bantialiased\\s*=\\s*true\\b")
	var particle_regex := RegEx.new()
	particle_regex.compile("(GPU|CPU)Particles(2D|3D)\\.new\\(\\)")

	for path in paths:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.is_empty(), path + ": readable source")
		_check(aa_call_regex.search(src) == null, path + ": zero antialiased=true draw_line/arc/polyline/multiline calls")
		_check(aa_circle_regex.search(src) == null, path + ": zero antialiased=true draw_circle calls")
		_check(aa_prop_regex.search(src) == null, path + ": zero antialiased = true properties")
		_check(particle_regex.search(src) == null, path + ": zero GPUParticles2D/CPUParticles2D constructions")

	var clue_src := FileAccess.get_file_as_string("res://scripts/hidden_route_clue.gd")
	_check(clue_src.count("if region.contains(key):") == 1,
		"hidden_route_clue.gd preserves exact single mutation anchor 'if region.contains(key):' for upgrade-e07")
	_check(not clue_src.contains("46.0 - ring") and not clue_src.contains("for ring in 4"),
		"hidden_route_clue.gd preserves zero concentric spoiler glow rings")


func _verify_all_23_atlases() -> void:
	ART.set_force_fallback(false)
	ART.clear_caches()
	var specs := ART.all_asset_specs()
	_check(specs.size() == 23, "world_secret_seal_art registers all 23 P0 assets A-026..A-048 (actual=%d)" % specs.size())

	var seen_ids := {}
	var seen_paths := {}
	var total_slices := 0
	var all_loaded_ok := true
	var all_pixels_ok := true
	var all_states_distinct := true

	for spec in specs:
		var id := String(spec.get("id", ""))
		var path := String(spec.get("path", ""))
		var expected_size: Vector2i = spec.get("size", Vector2i.ZERO)
		var content: Array = spec.get("content", [])
		seen_ids[id] = true
		seen_paths[path] = true

		var tex := ART.load_texture(path)
		if tex == null or tex.get_width() != expected_size.x or tex.get_height() != expected_size.y:
			all_loaded_ok = false
			push_error("Atlas load/size mismatch: %s (%s)" % [id, path])
			continue

		var img := tex.get_image()
		if img == null or img.is_empty():
			all_pixels_ok = false
			push_error("Atlas image empty: %s (%s)" % [id, path])
			continue

		var slice_checksums := {}
		for rect_v in content:
			var r: Rect2 = rect_v
			total_slices += 1
			if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > float(tex.get_width()) or r.end.y > float(tex.get_height()):
				all_pixels_ok = false
				push_error("Slice out of bounds for %s: %s" % [id, str(r)])
				continue
			var stats := _region_pixel_stats(img, r)
			if int(stats.opaque) < 60:
				all_pixels_ok = false
				push_error("Slice too sparse/empty for %s %s (opaque=%d)" % [id, str(r), int(stats.opaque)])
			slice_checksums[int(stats.checksum)] = true

		if content.size() > 1 and slice_checksums.size() != content.size():
			all_states_distinct = false
			push_error("Multi-state slices not pixel-distinct for %s (%d/%d)" % [id, slice_checksums.size(), content.size()])

	_check(seen_ids.size() == 23 and seen_paths.size() == 23,
		"all 23 asset IDs and res:// paths are unique (ids=%d paths=%d)" % [seen_ids.size(), seen_paths.size()])
	_check(total_slices == 52, "total atlas slice count across 6x4 + 6x1 + 8x2 + 3x2 equals 52 (actual=%d)" % total_slices)
	_check(all_loaded_ok, "all 23 P0 sprite sheets load cleanly with exact manifest dimensions")
	_check(all_pixels_ok, "all 52 manifest content regions contain real non-empty opaque pixels within bounds")
	_check(all_states_distinct, "all multi-state sheets (walls 4-stage, seals 2-state, endings 2-state) have distinct state artwork")

	# Verify missing / non-PNG LFS-pointer rejection without emitting Godot errors.
	_check(ART.load_texture("res://assets/sprites/world/secrets/does_not_exist_r20_probe.png") == null,
		"missing texture path returns null safely without error")
	var pointer_path := "user://r20_lfs_pointer_probe.png"
	var pf := FileAccess.open(pointer_path, FileAccess.WRITE)
	if pf != null:
		pf.store_string("version https://git-lfs.github.com/spec/v1\noid sha256:0000000000000000000000000000000000000000000000000000000000000000\nsize 12345\n")
		pf.close()
	_check(ART.load_texture(pointer_path) == null,
		"unhydrated Git LFS pointer file is safely rejected without Godot image-load error")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pointer_path))


func _verify_breakable_secret_walls() -> void:
	var host := StubHost.new()
	root.add_child(host)
	var all_ok := true
	var max_prims := 0

	for spec in WALL_CHAPTERS:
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
		host.add_child(wall)
		wall.set_process(false)
		wall.set_physics_process(false)

		if not wall.using_hand_drawn_art() or wall.material_kind != String(spec.kind) or wall.wall_orientation != String(spec.orient):
			all_ok = false
		if wall.collision_layer != 0 or wall.is_in_group("hazard") or wall.is_in_group("pogo_surface"):
			all_ok = false
		if wall.get_node_or_null("ForegroundCurtain") == null or wall.get_node_or_null("WallHitAreaShape") == null:
			all_ok = false

		# Stages 0, 1, 2, 3
		await _flush_draw()
		var p0: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p0)
		if wall.current_art_stage() != 0 or p0 <= 0 or p0 >= 45:
			all_ok = false

		wall.register_weapon_hit("melee", Vector2.RIGHT, null)
		await _flush_draw()
		var p1: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p1)
		if wall.current_art_stage() != 1 or wall.shake_timer <= 0.0 or p1 <= 0 or p1 >= 45:
			all_ok = false

		wall.register_weapon_hit("flying_needle", Vector2.RIGHT, null)
		await _flush_draw()
		var p2: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p2)
		if wall.current_art_stage() != 2 or p2 <= 0 or p2 >= 45:
			all_ok = false

		wall.register_weapon_hit("thread_skill", Vector2.RIGHT, null)
		for _s in 30:
			wall._process(0.04)
		await _flush_draw()
		var p3: int = wall.last_draw_primitive_count()
		max_prims = maxi(max_prims, p3)
		if wall.current_art_stage() != 3 or not wall.is_broken or not wall.has_breached_arch_framing():
			all_ok = false
		if not bool(host.story_flags.get(wall.broken_flag_key(), false)) or not is_zero_approx(float(wall.curtain_alpha)):
			all_ok = false
		if p3 <= 0 or p3 >= 45:
			all_ok = false

		wall.free()

	_check(all_ok, "all 6 chapter BreakableSecretWall mounts render 4 hand-drawn stages (0..3), retain ForegroundVeil/flags/colliders & <45 prims (max=%d)" % max_prims)

	# Verify all 3 viewport culling re-entry paths: unbroken, reduced-motion, settled-broken.
	var saved_motion := MOTION.enabled
	var cull_wall: Area2D = WALL_SCRIPT.new()
	cull_wall.configure({"id": "r20_cull_probe", "region_id": "demo_ch01_moss_bell_court", "clue": {"position": [320.0, 240.0]}}, host)
	cull_wall.position = Vector2(50000.0, 50000.0)
	host.add_child(cull_wall)
	cull_wall.set_physics_process(false)
	cull_wall.set_process(false)
	await _flush_draw()
	_check(cull_wall.last_draw_primitive_count() == 0, "unbroken wall offscreen culls to 0 primitives")
	cull_wall.position = Vector2(320.0, 240.0)
	MOTION.enabled = true
	cull_wall._process(0.04)
	await _flush_draw()
	_check(cull_wall.last_draw_primitive_count() > 0, "unbroken wall auto-redraws upon re-entering viewport")

	# Path 2: reduced-motion offscreen -> onscreen
	MOTION.enabled = false
	cull_wall.position = Vector2(50000.0, 50000.0)
	cull_wall._process(0.04)
	await _flush_draw()
	_check(cull_wall.last_draw_primitive_count() == 0, "reduced-motion wall offscreen culls to 0 primitives")
	cull_wall.position = Vector2(320.0, 240.0)
	cull_wall._process(0.04)
	await _flush_draw()
	_check(cull_wall.last_draw_primitive_count() > 0, "reduced-motion wall auto-redraws upon re-entering viewport")

	# Path 3: settled-broken offscreen -> onscreen via _broken_vis_probe
	MOTION.enabled = true
	cull_wall.position = Vector2(50000.0, 50000.0)
	cull_wall._apply_instant_broken_state()
	cull_wall.set_process(true)
	await _flush_draw()
	_check(cull_wall.last_draw_primitive_count() == 0 and cull_wall.is_processing(),
		"settled-broken offscreen wall culls to 0 primitives and keeps visibility probe alive")
	cull_wall.position = Vector2(320.0, 240.0)
	cull_wall._process(0.15)
	await _flush_draw()
	_check(cull_wall.last_draw_primitive_count() > 0,
		"settled-broken wall auto-redraws broken arch art upon re-entering viewport")
	cull_wall._process(0.04)
	_check(not cull_wall.is_processing(),
		"settled-broken wall sleeps _process cleanly after drawing onscreen")

	cull_wall.free()
	host.free()
	MOTION.enabled = saved_motion
	await process_frame


func _verify_hidden_route_clues() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var stage := Node2D.new()
	root.add_child(stage)

	var all_ok := true
	for i in CLUE_CHAPTERS.size():
		var spec: Dictionary = CLUE_CHAPTERS[i]
		var clue: Node2D = CLUE_SCRIPT.new()
		clue.clue_id = "r20_clue_%d" % i
		clue.set_meta("hidden_route", {"id": clue.clue_id, "region_id": String(spec.region)})
		clue.position = Vector2(100.0 + float(i) * 110.0, 220.0)
		stage.add_child(clue)
		clue.set_process(false)

		if not clue.using_hand_drawn_art() or String(clue.material_style().kind) != String(spec.kind):
			all_ok = false
		if clue.z_index != 3 or clue.has_spoiler_glow_rings() or not is_zero_approx(clue.max_glow_radius()):
			all_ok = false
		if clue.crack.size() != 6 or clue.micro_split_count() != 3 or clue.seam_chip_count() < 4:
			all_ok = false
		var motes: PackedVector2Array = clue.crevice_mote_positions()
		if motes.size() != 2:
			all_ok = false
		for pt in motes:
			if _min_distance_to_polyline(pt, clue.crack) > 14.0 + 0.001:
				all_ok = false

		clue._process(0.05)
		await _flush_draw()
		var el_live: float = clue.elapsed
		MOTION.enabled = false
		clue._process(0.08)
		if not is_equal_approx(clue.elapsed, el_live):
			all_ok = false
		MOTION.enabled = true

		clue.found = true
		await _flush_draw()
		if clue.is_processing() or not clue.crevice_mote_positions().is_empty():
			all_ok = false

	_check(all_ok, "all 6 chapter HiddenRouteClue nodes render hand-drawn seam art, keep zero spoiler halos, <=14px motes, found halt, and reduced-motion freeze")
	stage.free()
	MOTION.enabled = saved_motion
	await process_frame


func _verify_ability_gate_signs() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var host := StubHost.new()
	root.add_child(host)
	var blocker := Node2D.new()
	host.add_child(blocker)

	var sign_node: Node2D = SIGN_SCRIPT.new()
	sign_node.host = host
	sign_node.ability_name = "测试能力"
	sign_node.position = Vector2(280.0, 220.0)
	host.add_child(sign_node)
	sign_node.set_process(false)

	_check(is_equal_approx(SIGN_SCRIPT.NEAR, 112.0), "AbilityGateSign retains exact NEAR = 112.0")

	var all_ok := true
	for ability_id in EIGHT_ABILITIES:
		sign_node.ability = ability_id
		sign_node.requires_action = ability_id
		host.inventory_counts.erase(ability_id)
		host.current_target = null

		# Distant + sealed
		host.player.global_position = sign_node.global_position + Vector2(140.0, 0.0)
		sign_node._process(0.05)
		await _flush_draw()
		if not sign_node.using_hand_drawn_art() or sign_node.nearby or sign_node.current_seal_state() != "sealed":
			all_ok = false

		# Near + sealed
		host.player.global_position = sign_node.global_position + Vector2(-70.0, 10.0)
		sign_node._process(0.05)
		await _flush_draw()
		if not sign_node.nearby or sign_node.is_caption_suppressed() or sign_node.current_seal_state() != "sealed":
			all_ok = false

		# Near + unlocked (owns ability)
		host.inventory_counts[ability_id] = 1
		sign_node._process(0.05)
		await _flush_draw()
		if not sign_node.action_ready or sign_node.current_seal_state() != "unlocked":
			all_ok = false

		# Suppressed by active interaction target
		host.current_target = blocker
		sign_node._process(0.05)
		await _flush_draw()
		if not sign_node.is_caption_suppressed():
			all_ok = false
		host.current_target = null

	_check(all_ok, "all 8 AbilityGateSign steles render hand-drawn sealed/unlocked art while keeping NEAR=112 and caption mutex")

	# Shimmer clock + DECORATIVE_MOTION freeze
	sign_node._process(0.05)
	var s0 := float(sign_node.get("_shimmer_elapsed"))
	sign_node._process(0.06)
	var s1 := float(sign_node.get("_shimmer_elapsed"))
	_check(s1 > s0, "AbilityGateSign shimmer clock advances when near and unsuppressed")
	MOTION.enabled = false
	sign_node._process(0.10)
	_check(is_equal_approx(float(sign_node.get("_shimmer_elapsed")), s1),
		"DECORATIVE_MOTION=false freezes AbilityGateSign shimmer clock cleanly")
	MOTION.enabled = saved_motion

	host.free()
	await process_frame


func _verify_ending_gates() -> void:
	var saved_motion := MOTION.enabled
	MOTION.enabled = true
	var host := StubHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.name = "Region"
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)

	_check(ENDING_GATES.GATE_SPRITE_Z < ENDING_GATES.GATE_CRAFT_Z
		and ENDING_GATES.GATE_CRAFT_Z < ENDING_GATES.GATE_GLOW_Z
		and ENDING_GATES.GATE_GLOW_Z < ENDING_GATES.GATE_CREST_Z
		and ENDING_GATES.GATE_CREST_Z < -10,
		"ending_gates preserves 4-layer z depth strictly behind player (-10)")

	var all_ok := true
	for i in THREE_ENDINGS.size():
		var spec: Dictionary = THREE_ENDINGS[i]
		var eid := String(spec.id)
		var area := Area2D.new()
		area.name = "r20_ending_" + eid
		area.position = Vector2(200.0 + float(i) * 200.0, 240.0)
		area.set_meta("requires", {"items": ["test_key_" + eid]})
		region_root.add_child(area)

		var glow := Line2D.new()
		glow.name = "EndingGateGlow"
		glow.antialiased = false
		area.add_child(glow)

		var craft: Node2D = ENDING_GATES.EndingGateCraft.new()
		craft.name = "EndingGateCraft"
		craft.z_index = ENDING_GATES.GATE_CRAFT_Z
		craft.set_process(false)
		craft.configure(eid, spec.tint, glow)
		area.add_child(craft)

		if not craft.using_hand_drawn_art() or craft.get_child_count() != 0 or String(craft.craft_kind) != String(spec.craft_kind):
			all_ok = false

		# Inactive (sealed) when missing requirement
		craft.refresh_gate_state()
		await _flush_draw()
		if craft.is_gate_ready():
			all_ok = false

		# Ready (resonating) once requirement owned
		host.inventory_counts["test_key_" + eid] = 1
		craft.refresh_gate_state()
		await _flush_draw()
		if not craft.is_gate_ready():
			all_ok = false

		# Explicit elapsed advance + full freeze contract (overlay / world_loading / death / reduced motion)
		craft._process(0.05)
		var live_el := float(craft.elapsed)
		if live_el <= 0.0:
			all_ok = false
		host.active_overlay = "map"
		craft._process(0.08)
		if not is_equal_approx(float(craft.elapsed), live_el):
			all_ok = false
		host.active_overlay = ""
		host.world_loading = true
		craft._process(0.08)
		if not is_equal_approx(float(craft.elapsed), live_el):
			all_ok = false
		host.world_loading = false
		host.player.hp = 0
		craft._process(0.08)
		if not is_equal_approx(float(craft.elapsed), live_el):
			all_ok = false
		host.player.hp = 5
		MOTION.enabled = false
		craft._process(0.12)
		if not is_equal_approx(float(craft.elapsed), live_el):
			all_ok = false
		MOTION.enabled = true
		craft._process(0.05)
		if float(craft.elapsed) <= live_el:
			all_ok = false

		# Ending chosen commits chosen gate as ready and seals non-chosen gates
		host.story_flags["ending_chosen"] = "ending_a"
		craft.refresh_gate_state()
		await _flush_draw()
		var expected_after_commit := (eid == "ending_a")
		if craft.is_gate_ready() != expected_after_commit:
			all_ok = false
		host.story_flags.erase("ending_chosen")

	_check(all_ok, "all 3 Silent Crown EndingGateCraft portals render hand-drawn inactive/ready states, obey 0-child & full elapsed freeze contract")
	host.free()
	MOTION.enabled = saved_motion
	await process_frame


func _verify_procedural_fallback_paths() -> void:
	ART.set_force_fallback(true)
	var host := StubHost.new()
	root.add_child(host)
	var region_root := Node2D.new()
	region_root.set_meta(LEVEL_HOST.META, host)
	host.add_child(region_root)

	# 1. Secret wall procedural fallback across stages 0..3
	var wall: Area2D = WALL_SCRIPT.new()
	wall.configure({"id": "r20_fb_wall", "region_id": "demo_ch03_saltwhite_archive", "clue": {"position": [220.0, 220.0]}}, host)
	wall.position = Vector2(220.0, 220.0)
	region_root.add_child(wall)
	wall.set_process(false)
	wall.set_physics_process(false)
	await _flush_draw()
	var wall_fb_ok: bool = not wall.using_hand_drawn_art() and int(wall.last_draw_primitive_count()) > 0 and int(wall.last_draw_primitive_count()) < 45
	wall.register_weapon_hit("melee", Vector2.RIGHT, null)
	wall.register_weapon_hit("melee", Vector2.RIGHT, null)
	wall.register_weapon_hit("melee", Vector2.RIGHT, null)
	wall._apply_instant_broken_state()
	await _flush_draw()
	wall_fb_ok = wall_fb_ok and int(wall.last_draw_primitive_count()) > 0 and int(wall.last_draw_primitive_count()) < 45
	_check(wall_fb_ok, "BreakableSecretWall falls back cleanly to procedural masonry when atlases are absent")

	# 2. Hidden route clue procedural fallback
	var clue: Node2D = CLUE_SCRIPT.new()
	clue.clue_id = "r20_fb_clue"
	clue.set_meta("hidden_route", {"id": "r20_fb_clue", "region_id": "demo_ch05_obsidian_pilgrim_road"})
	clue.position = Vector2(320.0, 220.0)
	region_root.add_child(clue)
	clue.set_process(false)
	await _flush_draw()
	_check(not clue.using_hand_drawn_art() and not clue.has_spoiler_glow_rings(),
		"HiddenRouteClue falls back cleanly to procedural micro-masonry when atlases are absent")

	# 3. Ability gate sign procedural fallback
	var sign_node: Node2D = SIGN_SCRIPT.new()
	sign_node.host = host
	sign_node.ability = "crown_resonance"
	sign_node.ability_name = "王冠共鸣"
	sign_node.position = Vector2(420.0, 220.0)
	region_root.add_child(sign_node)
	sign_node.set_process(false)
	host.player.global_position = sign_node.global_position + Vector2(-40.0, 0.0)
	sign_node._process(0.05)
	await _flush_draw()
	_check(not sign_node.using_hand_drawn_art() and sign_node.nearby,
		"AbilityGateSign falls back cleanly to procedural bronze medallion when atlases are absent")

	# 4. Ending gates procedural fallback (all 3 endings)
	var endings_fb_ok := true
	for spec in THREE_ENDINGS:
		var craft: Node2D = ENDING_GATES.EndingGateCraft.new()
		craft.set_process(false)
		craft.configure(String(spec.id), spec.tint, null)
		craft.position = Vector2(520.0, 220.0)
		region_root.add_child(craft)
		await _flush_draw()
		if craft.using_hand_drawn_art():
			endings_fb_ok = false
	_check(endings_fb_ok, "EndingGateCraft falls back cleanly to procedural crown silhouettes for all 3 endings when atlases are absent")

	host.free()
	ART.set_force_fallback(false)
	await process_frame


func _run() -> void:
	var initial_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_verify_source_invariants()
	_verify_all_23_atlases()
	await _verify_breakable_secret_walls()
	await _verify_hidden_route_clues()
	await _verify_ability_gate_signs()
	await _verify_ending_gates()
	await _verify_procedural_fallback_paths()

	ART.clear_caches()
	AUDIO_RETIREMENT.retire_tree(root)
	await process_frame
	await process_frame
	_check(await AUDIO_RETIREMENT.drain(self, 2000), "audio retirement drains cleanly before exit")

	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(final_orphans <= initial_orphans, "zero orphan nodes leaked (initial=%d final=%d)" % [initial_orphans, final_orphans])

	if failures.is_empty():
		print("R20_SECRETS_SEALS_ENDINGS_ART_VALIDATION_PASS checks=%d failures=0" % checks)
		call_deferred("quit", 0)
	else:
		print("R20_SECRETS_SEALS_ENDINGS_ART_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
		call_deferred("quit", 1)
