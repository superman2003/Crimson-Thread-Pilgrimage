extends SceneTree
## WP-R15-1 comprehensive validation:
## 1) Six-region obsidian-bronze wayfinding plaques (`stone`, `wall`, `lantern`, `post`),
##    forged regional relief glyphs, brass pointer arrowheads, iron padlock crossbar emblem,
##    and double-filigree `Caption` velvet capsule (`world_wayfinding.gd`).
## 2) Disguised secret seam micro-masonry, six-chapter material bevel chips, recessed
##    inner mortar shadow depth, and 2 deterministic crevice-draft dust motes within <= 14px
##    with zero spoiler glow rings (`hidden_route_clue.gd`).
## 3) Cartographic brass compass arrowheads, dotted brass guide spine, and forged iron
##    double-bar gate seal diamond under < 20 non-AA primitives (`atlas_route_cue.gd`).
## 4) Zero `antialiased = true` line/polyline/arc calls (GLES3 safety) and clean audio
##    retirement with zero leaked instances under Headless + Native OpenGL3 `--verbose`.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const WAYFINDING := preload("res://scripts/world_wayfinding.gd")
const CLUE := preload("res://scripts/hidden_route_clue.gd")
const ROUTE_CUE := preload("res://scripts/atlas_route_cue.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")

const SAVE := "user://r15_wayfinding_clues_craft_validation.json"

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R15_1_FAIL: " + label)
	else:
		print("PASS " + label)


func tick(count: int = 1) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func flush_render_frame() -> void:
	await process_frame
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


func run() -> void:
	AudioServer.set_bus_mute(0, true)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

	_verify_gles3_non_aa_sources()
	await _verify_wayfinding_plaques_and_caption()
	await _verify_hidden_route_clues_micro_masonry()
	await _verify_atlas_route_cues()
	await _verify_live_world_integration()

	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))

	if failures > 0:
		push_error("R15_WAYFINDING_CLUES_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	print("R15_WAYFINDING_CLUES_CRAFT_VALIDATION_PASS checks=%d failures=%d" % [checks, failures])
	quit(0)


func _verify_gles3_non_aa_sources() -> void:
	var aa_regex := RegEx.new()
	aa_regex.compile("(draw_line|draw_polyline|draw_arc)\\([^\\n]*,\\s*true\\s*\\)")
	for path in [
		"res://scripts/world_wayfinding.gd",
		"res://scripts/hidden_route_clue.gd",
		"res://scripts/atlas_route_cue.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		check(not src.is_empty(), path + " source is readable")
		check(aa_regex.search(src) == null, path + " contains zero antialiased=true line/polyline/arc calls")
	var clue_src := FileAccess.get_file_as_string("res://scripts/hidden_route_clue.gd")
	check(not clue_src.contains("46.0 - ring") and not clue_src.contains("for ring in 4"),
		"hidden_route_clue.gd preserves complete removal of concentric spoiler glow rings")


func _verify_wayfinding_plaques_and_caption() -> void:
	# Static caption_for and region_symbol invariants.
	check(WAYFINDING.caption_for("save_point", "旧钟龛", "F") == "F · 安坐：旧钟龛",
		"caption_for formats save_point caption unchanged")
	check(WAYFINDING.caption_for("world_portal", "雨铸渠口", "E", false, "", "open") == "E · 通行：雨铸渠口",
		"caption_for formats open portal caption unchanged")
	check(WAYFINDING.caption_for("world_portal", "雨铸渠口", "E", false, "", "far_side") == "E · 查看门闩：雨铸渠口",
		"caption_for formats far_side locked portal caption unchanged")
	check(WAYFINDING.caption_for("world_portal", "雨铸渠口", "E", false, "", "ability") == "E · 查看通行条件：雨铸渠口",
		"caption_for formats ability-gated portal caption unchanged")
	check(WAYFINDING.caption_for("history", "旧钟模", "F", false) == "F · 观察旧物",
		"caption_for hides unrecorded history title unchanged")
	check(WAYFINDING.caption_for("history", "旧钟模", "F", true) == "F · 重读旧物：旧钟模",
		"caption_for formats recorded history title unchanged")
	check(WAYFINDING.caption_for("npc", "测绘匠", "F", false, "map") == "F · 查看报价：测绘匠",
		"caption_for formats map seller npc caption unchanged")
	check(WAYFINDING.caption_for("npc", "行商", "F", false, "shop") == "F · 查看报价：行商",
		"caption_for formats shop npc caption unchanged")

	var expected_symbols := {
		"demo_ch01_moss_bell_court": "bell",
		"demo_ch02_rain_foundry_canal": "forge",
		"demo_ch03_saltwhite_archive": "book",
		"demo_ch04_broken_string_greenhouse": "leaf",
		"demo_ch05_obsidian_pilgrim_road": "crystal",
		"demo_ch06_silent_crown_core": "crown",
		"unknown_sanctum": "passage",
	}
	var symbols_ok := true
	for region_id in expected_symbols:
		if WAYFINDING.region_symbol(region_id) != expected_symbols[region_id]:
			symbols_ok = false
	check(symbols_ok, "region_symbol resolves all six chapter emblems and passage fallback")

	# Live rendering across all mounts, glyphs, directions, and gate states.
	var stage := Node2D.new()
	stage.name = "R15WayfindingStage"
	root.add_child(stage)

	var probe := WAYFINDING.new()
	probe.set_process(false)
	stage.add_child(probe)
	check(probe._sign_center() == Vector2(0.0, -66.0), "non-portal sign center remains at -66px")
	probe.physical_sign = true
	probe.mount = "stone"
	check(is_equal_approx(probe._sign_center().y, -28.0), "stone plinth sign center remains at -28px")
	probe.mount = "wall"
	check(is_equal_approx(probe._sign_center().y, -36.0), "wall cantilever sign center remains at -36px")
	probe.mount = "lantern"
	check(is_equal_approx(probe._sign_center().y, -44.0), "lantern cage sign center remains at -44px")

	var mounts := ["stone", "wall", "lantern", "post"]
	var glyphs := ["bell", "forge", "book", "leaf", "crystal", "crown", "rest", "passage", "map", "shop", "talk", "lever"]
	var dirs := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	var gates := ["open", "far_side", "ability"]
	var created: Array[Node2D] = []
	for idx in glyphs.size():
		var plaque := WAYFINDING.new()
		plaque.set_process(false)
		plaque.physical_sign = true
		plaque.mount = mounts[idx % mounts.size()]
		plaque.symbol = glyphs[idx]
		plaque.direction = dirs[idx % dirs.size()]
		plaque.interact_to_enter = (idx % 3 == 0)
		plaque.gate_state = gates[idx % gates.size()]
		plaque.position = Vector2(120.0 + float(idx % 4) * 140.0, 140.0 + float(idx / 4) * 130.0)
		plaque.nearby = (idx == 0 or idx == 5)
		plaque.key_hint = "F" if plaque.nearby else ""
		plaque.interaction_caption = WAYFINDING.caption_for("world_portal", "试炼通道", "F", false, "", plaque.gate_state) if plaque.nearby else ""
		plaque.caption_lift = 48.0 if idx == 0 else 0.0
		stage.add_child(plaque)
		plaque.queue_redraw()
		created.append(plaque)

	await flush_render_frame()
	var profiles_ok := true
	for plaque in created:
		var prof: Dictionary = plaque.mount_craft_profile()
		if int(prof.get("plaque_rivets", 0)) != 4 or not bool(prof.get("has_filigree_brackets", false)):
			profiles_ok = false
		if bool(prof.get("has_gate_crossbar", false)) != (plaque.gate_state != "open"):
			profiles_ok = false
		if bool(prof.get("antialiased", true)):
			profiles_ok = false
	check(profiles_ok, "all four mount types and twelve relief glyphs draw cleanly with 4 rivets, filigree brackets, gate crossbar, and non-AA")

	var lifted_caption := created[0].get_node_or_null("Caption") as Node2D
	var standard_caption := created[5].get_node_or_null("Caption") as Node2D
	check(lifted_caption != null and not lifted_caption.z_as_relative and lifted_caption.z_index >= 20 and is_equal_approx(lifted_caption.position.y, -48.0),
		"Caption child preserves non-relative z_index >= 20 and exact authored caption_lift")
	check(standard_caption != null and is_zero_approx(standard_caption.position.y),
		"Caption child without lift keeps 0.0 y offset")

	stage.free()
	await process_frame


func _verify_hidden_route_clues_micro_masonry() -> void:
	var stage := Node2D.new()
	stage.name = "R15HiddenClueStage"
	root.add_child(stage)

	var regions := [
		["demo_ch01_moss_bell_court", "moss"],
		["demo_ch02_rain_foundry_canal", "steam"],
		["demo_ch03_saltwhite_archive", "paper"],
		["demo_ch04_broken_string_greenhouse", "root"],
		["demo_ch05_obsidian_pilgrim_road", "ash"],
		["demo_ch06_silent_crown_core", "thread"],
	]
	var clues: Array[Node2D] = []
	for i in regions.size():
		var c := CLUE.new()
		c.clue_id = "r15_clue_%d" % i
		c.set_meta("hidden_route", {"id": c.clue_id, "region_id": regions[i][0]})
		c.position = Vector2(100.0 + float(i) * 110.0, 220.0)
		stage.add_child(c)
		c.set_process(false)
		clues.append(c)

	var styles_ok := true
	var invariants_ok := true
	var motes_within_14px := true
	for i in clues.size():
		var c := clues[i]
		if String(c.material_style().get("kind", "")) != regions[i][1]:
			styles_ok = false
		if c.z_index != 3 or c.has_spoiler_glow_rings() or not is_zero_approx(c.max_glow_radius()):
			invariants_ok = false
		if c.crack.size() != 6 or c.micro_split_count() != 3 or c.seam_chip_count() < 4:
			invariants_ok = false
		for step in 10:
			c.elapsed = float(step) * 0.47
			var motes: PackedVector2Array = c.crevice_mote_positions()
			if motes.size() != 2:
				motes_within_14px = false
			for pt in motes:
				if _min_distance_to_polyline(pt, c.crack) > 14.0 + 0.001:
					motes_within_14px = false
		c.queue_redraw()

	check(styles_ok, "HiddenRouteClue resolves all six chapter material seam tells (moss/steam/paper/root/ash/thread)")
	check(invariants_ok, "HiddenRouteClue keeps z_index=3, zero spoiler glow rings, 6-point crack, 3 micro-splits, and >=4 bevel seam chips")
	check(motes_within_14px, "HiddenRouteClue emits exactly 2 deterministic crevice-draft dust motes strictly within <= 14px of seam")

	# Determinism check for identical clue_id.
	var twin_a := CLUE.new()
	twin_a.clue_id = "r15_determinism_seed"
	stage.add_child(twin_a)
	twin_a.set_process(false)
	var twin_b := CLUE.new()
	twin_b.clue_id = "r15_determinism_seed"
	stage.add_child(twin_b)
	twin_b.set_process(false)
	twin_a.elapsed = 1.35
	twin_b.elapsed = 1.35
	check(twin_a.crack == twin_b.crack and twin_a.crevice_mote_positions() == twin_b.crevice_mote_positions(),
		"HiddenRouteClue seam geometry and crevice-draft motes are 100% deterministic by clue_id")

	await flush_render_frame()

	# Found state dimming, process halt, and 0 motes.
	clues[0].found = true
	check(not clues[0].is_processing() and clues[0].crevice_mote_positions().is_empty(),
		"marking HiddenRouteClue found stops processing and clears active crevice-draft motes")
	clues[0].queue_redraw()
	await flush_render_frame()

	# DECORATIVE_MOTION freeze invariant.
	var active_clue := clues[1]
	active_clue.set_process(true)
	var prev_motion := MOTION.enabled
	MOTION.enabled = true
	active_clue._process(0.05)
	var before_freeze: float = active_clue.elapsed
	MOTION.enabled = false
	active_clue._process(0.08)
	check(is_equal_approx(active_clue.elapsed, before_freeze),
		"DECORATIVE_MOTION=false freezes HiddenRouteClue elapsed clock cleanly")
	MOTION.enabled = prev_motion
	active_clue.set_process(false)

	stage.free()
	await process_frame


func _verify_atlas_route_cues() -> void:
	# Static state() compatibility across all 4 combinations.
	check(ROUTE_CUE.state({"open": true}, {"open": true}) == "双向可通", "AtlasRouteCue.state bidirectional open")
	check(ROUTE_CUE.state({"open": true}, {"open": false}) == "仅正向可通", "AtlasRouteCue.state forward-only open")
	check(ROUTE_CUE.state({"open": false}, {"open": true}) == "仅反向可通", "AtlasRouteCue.state reverse-only open")
	check(ROUTE_CUE.state({"open": false}, {"open": false}) == "两侧均有门槛", "AtlasRouteCue.state both gated")

	var stage := Node2D.new()
	stage.name = "R15AtlasCueStage"
	root.add_child(stage)

	var cases := [
		{"a": Vector2(40, 80), "b": Vector2(220, 80), "out": true, "in": true, "budget": 11},
		{"a": Vector2(40, 140), "b": Vector2(220, 140), "out": true, "in": false, "budget": 7},
		{"a": Vector2(40, 200), "b": Vector2(220, 200), "out": false, "in": true, "budget": 7},
		{"a": Vector2(40, 260), "b": Vector2(220, 260), "out": false, "in": false, "budget": 5},
		{"a": Vector2(260, 80), "b": Vector2(290, 100), "out": true, "in": true, "budget": 9},
		{"a": Vector2(300, 80), "b": Vector2(310, 80), "out": true, "in": true, "budget": 0},
		{"a": Vector2.INF, "b": Vector2(100, 100), "out": true, "in": true, "budget": 0},
	]
	var budgets_ok := true
	var tip_ok := true
	for cdata in cases:
		var cue := ROUTE_CUE.new()
		cue.configure(cdata.a, cdata.b, {"open": cdata.out}, {"open": cdata.in})
		stage.add_child(cue)
		var count: int = cue.primitive_budget_count()
		if count != int(cdata.budget) or count >= 20:
			budgets_ok = false
		if cdata.a.is_finite() and cdata.b.is_finite() and cdata.a.distance_to(cdata.b) >= 20.0:
			var dir: Vector2 = cdata.a.direction_to(cdata.b)
			var tip_pt: Vector2 = cdata.a.lerp(cdata.b, 0.65)
			var legacy_tip: PackedVector2Array = cue.arrow_tip(tip_pt, dir)
			var spear: PackedVector2Array = cue.compass_spearhead(tip_pt, dir)
			if legacy_tip.size() != 3 or not legacy_tip[1].is_equal_approx(tip_pt):
				tip_ok = false
			if spear.size() != 4 or not spear[0].is_equal_approx(tip_pt):
				tip_ok = false
	await flush_render_frame()
	check(budgets_ok, "AtlasRouteCue renders all 4 states, short links, and non-finite guards strictly under < 20 non-AA primitives")
	check(tip_ok, "AtlasRouteCue preserves arrow_tip compatibility and builds 4-point beveled compass_spearhead")

	stage.free()
	await process_frame


func _verify_live_world_integration() -> void:
	var scene: Node = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = false
	scene.world_save_path = SAVE
	root.add_child(scene)
	current_scene = scene
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
	await tick(4)
	scene.set_process(false)
	scene.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)

	# 1. Verify save_first_bell -48.0 lift ONLY vs other save points.
	var saw_first_bell := false
	var lift_rules_ok := true
	for child in LEVEL_HOST.children(scene):
		if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
			var marker: Node2D = child.get_node_or_null("Wayfinding") as Node2D
			if marker == null:
				lift_rules_ok = false
				continue
			scene.player.global_position = child.global_position
			marker._process(0.0)
			await process_frame
			var cap := marker.get_node_or_null("Caption") as Node2D
			var expected := -48.0 if String(child.name) == "save_first_bell" else 0.0
			if String(child.name) == "save_first_bell":
				saw_first_bell = true
			if cap == null or cap.z_as_relative or cap.z_index < 20 or not is_equal_approx(cap.position.y, expected):
				lift_rules_ok = false
	check(saw_first_bell and lift_rules_ok,
		"live World keeps -48.0 Caption lift ONLY on save_first_bell and z_index >= 20 non-relative")

	# 2. Verify physical portal plaque (moss_rain_pipe) z_index < 0 + Caption layer + live render.
	var portal := LEVEL_HOST.find(scene, "moss_rain_pipe") as Area2D
	check(portal != null, "live CH01 moss_rain_pipe portal exists")
	if portal != null:
		var sign := portal.get_node_or_null("Wayfinding") as Node2D
		scene.player.global_position = portal.global_position
		sign._process(0.0)
		await flush_render_frame()
		var cap := sign.get_node_or_null("Caption") as Node2D
		check(sign != null and sign.z_index < 0 and sign.physical_sign and sign.symbol == "forge"
			and cap != null and not cap.z_as_relative and cap.z_index >= 20 and not sign.interaction_caption.is_empty(),
			"live CH01 physical portal renders bronze plaque behind actors with filigree Caption in front")

	# 3. Verify live CH01 HiddenClue_* nodes render cleanly without spoiler halos.
	var live_clues := 0
	var live_clues_ok := true
	for clue in scene.hidden_route_clues:
		if not is_instance_valid(clue):
			continue
		live_clues += 1
		if clue.z_index != 3 or clue.has_spoiler_glow_rings() or not is_zero_approx(clue.max_glow_radius()) or clue.seam_chip_count() < 4:
			live_clues_ok = false
		if not clue.found:
			var motes: PackedVector2Array = clue.crevice_mote_positions()
			if motes.size() != 2:
				live_clues_ok = false
			for pt in motes:
				if _min_distance_to_polyline(pt, clue.crack) > 14.0 + 0.001:
					live_clues_ok = false
	check(live_clues >= 2 and live_clues_ok,
		"live CH01 HiddenClue nodes carry bevel seam chips, <= 14px crevice motes, and zero spoiler halos")

	# 4. Open World Atlas overview with a charted portal room and verify live DirectionCue instances draw under < 20 primitives.
	var ch01_id := String(scene.config.get("id", "demo_ch01_moss_bell_court"))
	var ch01_journal: Dictionary = JOURNAL.region(scene.story_flags, ch01_id)
	ch01_journal["owned"] = true
	if portal != null:
		var portal_room := String(portal.get_meta("world_portal_data", {}).get("room_id", ""))
		if not portal_room.is_empty():
			ch01_journal["charted"][portal_room] = true
	scene._toggle_map()
	scene.world_map_view = true
	scene._refresh_map_overlay()
	await flush_render_frame()
	var cue_count := 0
	var cues_ok := true
	if is_instance_valid(scene.map_draw_root):
		for child in scene.map_draw_root.get_children():
			if child is Line2D and String(child.name).begins_with("WorldRoute_"):
				var cue := child.get_node_or_null("DirectionCue") as Node2D
				if cue != null:
					cue_count += 1
					if int(cue.primitive_budget_count()) >= 20:
						cues_ok = false
	check(cue_count >= 1 and cues_ok,
		"live World Atlas mounts DirectionCue brass compass markers strictly under < 20 non-AA primitives")
	scene._close_overlays()
	await flush_render_frame()

	# 5. Retire all audio streams, PersistentSfx_* nodes, and caches before quit (0 leaks under OpenGL3 --verbose).
	if scene.has_method("_release_region_audio"):
		scene._release_region_audio()
	RETIRE.retire_tree(scene)
	for node in root.get_children():
		if node is AudioStreamPlayer and String(node.name).begins_with("PersistentSfx_"):
			RETIRE.retire_tree(node)
			node.queue_free()
	scene.queue_free()
	current_scene = null
	await tick(4)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	check(await RETIRE.drain(self, 3000), "all audio streams and playback retire cleanly before exit")
