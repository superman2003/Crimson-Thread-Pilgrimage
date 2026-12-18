extends SceneTree
## WP-R12-3 validation: Bell-Bone Compass Medallion, Pulsing Silk-Cocoon Remnant
## Beacon, and Engraved Sanctuary/Artisan/Cartographer/Gate/Player-Pin Medallions.

const CRAFT := preload("res://scripts/map_marker_craft.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const PINS := preload("res://scripts/map_player_pins.gd")
const PINS_RT := preload("res://scripts/map_player_pins_runtime.gd")
const ATLAS := preload("res://scripts/world_atlas.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")

const SAVE := "user://r12_map_compass_pins_validation.json"

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("R12_MAP_COMPASS_PINS FAIL: " + label)


func _frames(count: int = 2) -> void:
	for _i in count:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var motion_was_enabled := DECORATIVE_MOTION.enabled
	DECORATIVE_MOTION.enabled = true

	var scene: Node = load("res://scenes/World.tscn").instantiate()
	scene.world_resume = false
	scene.world_save_path = SAVE
	root.add_child(scene)
	await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)

	scene.set_process(false)
	scene.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemy"):
		enemy.set_physics_process(false)
	scene._close_overlays()

	var region_id := String(scene.config.id)
	var view: Control = scene.survey_map_view
	_check(is_instance_valid(view), "World scene mounts SurveyMapView")
	var overlay: Control = view.get_node_or_null(CRAFT.OVERLAY_NAME) as Control
	_check(overlay != null and overlay == view.marker_overlay, "SurveyMapView mounts persistent MapMarkerCraftOverlay")
	_check(overlay != null and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "MapMarkerCraftOverlay uses MOUSE_FILTER_IGNORE")
	_check(overlay != null and overlay.focus_mode == Control.FOCUS_NONE and overlay.tooltip_text.is_empty(), "MapMarkerCraftOverlay never steals focus or pollutes legend tooltips")

	# Chart region rooms so map markers and NPC craft glyphs can be inspected.
	var journal := JOURNAL.region(scene.story_flags, region_id)
	journal.owned = true
	JOURNAL.grant_quill(scene.story_flags)
	for room in scene.config.get("map_rooms", []):
		if room is Dictionary:
			journal.charted[String(room.get("id", ""))] = true

	# Ensure compass is unequipped and navigation assist is off initially.
	scene.ui_shell.accessibility["navigation_assist"] = false
	if scene.build_system != null and scene.build_system.state.passives.has("compass"):
		scene.build_system.state.passives.erase("compass")
	scene._toggle_map()
	await _frames(3)
	_check(overlay.get_index() == view.get_child_count() - 1, "MapMarkerCraftOverlay renders above map_draw_root content")

	var summary: Dictionary = overlay.craft_summary()
	_check(not bool(summary.has_compass) and scene.map_draw_root.get_node_or_null("SurveyPlayerMarker") == null, "Bell-Bone Compass Medallion is hidden when compass unequipped and navigation assist off")
	_check(not bool(summary.has_remnant), "Silk-Cocoon Remnant Beacon is absent before any death_cache exists")
	_check(int(summary.draw_calls) > 0, "MapMarkerCraftOverlay executes _draw() on open map")

	# World overview also hides compass without equip/assist.
	scene.world_map_view = true
	scene._refresh_map_overlay()
	await _frames(2)
	summary = overlay.craft_summary()
	_check(not bool(summary.has_compass), "World atlas hides Bell-Bone Compass Medallion without compass or assist")

	# Equip compass in travel accessory slot -> Bell-Bone Compass Medallion appears on both views.
	scene.world_map_view = false
	if not scene.build_system.state.unlocked_passives.has("compass"):
		scene.build_system.state.unlocked_passives.append("compass")
	var travel_slots: Array = scene.build_system.state.equipped_families.travel_accessory
	var free_slot := travel_slots.find("")
	_check(free_slot >= 0 and scene.build_system.equip_family_slot("compass", "travel_accessory", free_slot).ok, "Compass equips in travel_accessory slot")
	scene.player.facing = 1
	scene._refresh_map_overlay()
	await _frames(2)
	summary = overlay.craft_summary()
	_check(bool(summary.has_compass) and int(summary.compass_facing) == 1, "Equipped compass renders Bell-Bone Compass Medallion pointing east for facing=1")

	# Facing flip updates directional needle without recreating nodes.
	scene.player.facing = -1
	view._process(1.0 / 60.0)
	await _frames(2)
	summary = overlay.craft_summary()
	_check(bool(summary.has_compass) and int(summary.compass_facing) == -1, "Compass directional needle flips west for facing=-1")

	# World overview renders compass when equipped.
	scene.world_map_view = true
	scene._refresh_map_overlay()
	await _frames(2)
	summary = overlay.craft_summary()
	_check(bool(summary.has_compass), "World atlas renders Bell-Bone Compass Medallion when compass is equipped")
	scene.world_map_view = false
	scene._refresh_map_overlay()
	await _frames(2)

	# 30+ stationary frame updates allocate 0 new child Control nodes and animate at 30Hz.
	var panel_children_before: int = scene.map_panel.get_child_count()
	var view_children_before: int = view.get_child_count()
	var root_children_before: int = scene.map_draw_root.get_child_count()
	var overlay_instance_id: int = overlay.get_instance_id()
	var redraws_before: int = overlay.active_redraw_count
	var elapsed_before: float = overlay.elapsed
	for _tick in 32:
		scene._process(1.0 / 60.0)
		view._process(1.0 / 60.0)
		await process_frame
	_check(scene.map_panel.get_child_count() == panel_children_before, "32 stationary map frames allocate 0 new children on map_panel")
	_check(view.get_child_count() == view_children_before, "32 stationary map frames allocate 0 new children on SurveyMapView")
	_check(scene.map_draw_root.get_child_count() == root_children_before, "32 stationary map frames allocate 0 new children on map_draw_root")
	_check(view.marker_overlay.get_instance_id() == overlay_instance_id, "MapMarkerCraftOverlay stays the exact same persistent node across stationary frames")
	_check(overlay.elapsed > elapsed_before + 0.3 and overlay.active_redraw_count > redraws_before, "30Hz breathing compass halo advances elapsed and active redraws when motion enabled")

	# Unequip compass -> hidden; enable navigation assist -> shown.
	scene.build_system.equip_family_slot("", "travel_accessory", free_slot)
	scene._refresh_map_overlay()
	await _frames(2)
	_check(not bool(overlay.craft_summary().has_compass), "Unequipping compass hides Bell-Bone Compass Medallion immediately")
	scene.ui_shell.accessibility["navigation_assist"] = true
	scene._refresh_map_overlay()
	await _frames(2)
	_check(bool(overlay.craft_summary().has_compass), "Navigation assist enables Bell-Bone Compass Medallion without equipped compass")

	# Silk-Cocoon Remnant Beacon lifecycle: active on death_cache, cleared on recovery.
	scene.currency_count = 80
	scene.last_safe_ground = scene.player.position
	scene.death_recorded = false
	scene._record_death_cache()
	scene._refresh_map_overlay()
	await _frames(2)
	var knot_marker: Label = scene.map_draw_root.get_node_or_null("DeathRecoveryMarker") as Label
	var expected_knot: Vector2 = PINS_RT.project(scene, region_id, scene.death_cache_area.position)
	summary = overlay.craft_summary()
	_check(knot_marker != null and knot_marker.mouse_filter == Control.MOUSE_FILTER_IGNORE, "DeathRecoveryMarker contract preserved with MOUSE_FILTER_IGNORE")
	_check(bool(summary.has_remnant) and (summary.remnant_anchor as Vector2).distance_to(expected_knot) < 0.05, "Silk-Cocoon Remnant Beacon activates at exact projected death_cache coordinate")

	# World overview also shows Silk-Cocoon Remnant Beacon.
	scene.world_map_view = true
	scene._refresh_map_overlay()
	await _frames(2)
	_check(bool(overlay.craft_summary().has_remnant), "World atlas displays Silk-Cocoon Remnant Beacon while death_cache is unrecovered")
	scene.world_map_view = false
	scene._refresh_map_overlay()
	await _frames(2)

	# Recover death_cache -> beacon clears cleanly.
	var knot_area: Area2D = scene.death_cache_area
	scene._recover_death_cache(knot_area)
	scene._refresh_map_overlay()
	await _frames(2)
	_check(not bool(overlay.craft_summary().has_remnant) and scene.map_draw_root.get_node_or_null("DeathRecoveryMarker") == null, "Recovering death_cache clears Silk-Cocoon Remnant Beacon and DeathRecoveryMarker")

	# Engraved shrine, artisan, cartographer, gate/shortcut, and all 3 player pin kinds.
	var start_room: Dictionary = PINS.owner(scene.config, scene.player.global_position)
	var start_rect := Rect2(
		float(start_room.layout_rect[0]),
		float(start_room.layout_rect[1]),
		float(start_room.layout_rect[2]),
		float(start_room.layout_rect[3])
	)
	var configs := {region_id: scene.config}
	for idx in PINS.KINDS.size():
		var pin_pt := start_rect.position + Vector2(64.0 + float(idx) * 90.0, start_rect.size.y * 0.5)
		var added := PINS.add(scene.story_flags, configs, region_id, pin_pt, String(PINS.KINDS[idx]))
		_check(added.ok, "Fixture adds player pin kind " + String(PINS.KINDS[idx]))
		if added.ok:
			scene.story_flags[PINS.KEY] = added.records
	scene._refresh_map_overlay()
	await _frames(2)
	summary = overlay.craft_summary()
	_check(int(summary.shrine_count) > 0, "Charted region renders bronze bell arch shrine micro-medallions")
	_check(int(summary.artisan_count) > 0, "Charted region renders artisan crossed hammer/needle micro-medallions")
	_check(int(summary.cartographer_count) > 0, "Charted region renders cartographer compass-scroll micro-medallions")
	_check(int(summary.gate_count) + int(summary.shortcut_count) > 0, "Charted region renders forged gate/shortcut micro-medallions")
	_check(int(summary.pin_count) == 3 and (summary.pin_kinds as Array).size() == 3, "All 3 player pin kinds render embossed wax/metal pin medallions")

	# Verify pin label bounds & anchors are untouched by MapMarkerCraftOverlay.
	var paper := Rect2(Vector2.ZERO, scene.map_draw_root.size)
	for pin_id in [1, 2, 3]:
		var pin_label := scene.map_draw_root.get_node_or_null("PlayerMapPin_" + str(pin_id)) as Label
		_check(pin_label != null and paper.encloses(Rect2(pin_label.position, pin_label.get_combined_minimum_size())), "PlayerMapPin_%d bounds stay inside map paper unchanged" % pin_id)
	_check(scene.map_draw_root.get_node_or_null(CRAFT.OVERLAY_NAME) == null, "MapMarkerCraftOverlay never alters map_draw_root child count")

	# Knowledge gating: uncharting an artisan's room hides its NPC medallion without mutating flags.
	var artisan_room_id := ""
	for npc_v in scene.config.get("npcs", []):
		if npc_v is Dictionary and CRAFT.classify_npc_marker(npc_v) == "artisan":
			var pos_a: Array = npc_v.get("position", [0, 0])
			var owner_r := PINS.owner(scene.config, Vector2(float(pos_a[0]), float(pos_a[1])))
			artisan_room_id = String(owner_r.get("id", ""))
			break
	if not artisan_room_id.is_empty():
		var count_before_unchart := int(overlay.craft_summary().artisan_count)
		journal.charted.erase(artisan_room_id)
		var flags_snapshot: Dictionary = scene.story_flags.duplicate(true)
		scene._refresh_map_overlay()
		await _frames(2)
		_check(int(overlay.craft_summary().artisan_count) < count_before_unchart, "Uncharting artisan room hides its medallion")
		_check(scene.story_flags == flags_snapshot, "MapMarkerCraftOverlay never mutates story_flags")
		journal.charted[artisan_room_id] = true
		scene._refresh_map_overlay()
		await _frames(2)

	# Filter mode gating: filtering to shrines hides pins and NPC medallions.
	scene.set_meta("map_marker_filter", "shrine")
	scene._refresh_map_overlay()
	await _frames(2)
	summary = overlay.craft_summary()
	_check(int(summary.shrine_count) > 0 and int(summary.pin_count) == 0 and int(summary.artisan_count) == 0 and int(summary.cartographer_count) == 0, "MapMarkerFilter 'shrine' hides non-shrine medallions")
	scene.set_meta("map_marker_filter", "all")
	scene._refresh_map_overlay()
	await _frames(2)

	# Reduced motion freezes motion with 0 active redraws.
	DECORATIVE_MOTION.enabled = false
	view._process(1.0 / 60.0)
	await _frames(2)
	var frozen_elapsed: float = overlay.elapsed
	var frozen_redraws: int = overlay.active_redraw_count
	for _tick in 30:
		view._process(1.0 / 60.0)
		await process_frame
	_check(is_equal_approx(overlay.elapsed, frozen_elapsed), "DECORATIVE_MOTION.enabled = false freezes compass/cocoon elapsed clock")
	_check(overlay.active_redraw_count == frozen_redraws, "DECORATIVE_MOTION.enabled = false performs 0 active decorative redraws")

	# Hidden map also freezes motion with 0 active redraws even when DECORATIVE_MOTION.enabled = true.
	DECORATIVE_MOTION.enabled = true
	scene._close_overlays()
	await _frames(2)
	var hidden_elapsed: float = overlay.elapsed
	var hidden_redraws: int = overlay.active_redraw_count
	for _tick in 20:
		view._process(1.0 / 60.0)
		await process_frame
	_check(is_equal_approx(overlay.elapsed, hidden_elapsed) and overlay.active_redraw_count == hidden_redraws, "Hidden map freezes motion with 0 active redraws")

	# Zoom/pan camera invariants preserved.
	scene._toggle_map()
	await _frames(2)
	_check(view.frame_bounds(Rect2(100, 100, 300, 200)) and view.zoom > 1.0, "SurveyMapView.frame_bounds remains intact with craft overlay")
	view.reset()
	_check(is_equal_approx(view.zoom, 1.0) and scene.map_draw_root.position == Vector2.ZERO, "SurveyMapView.reset remains intact with craft overlay")
	scene._close_overlays()

	# Clean teardown with audio retirement and zero leaks.
	DECORATIVE_MOTION.enabled = motion_was_enabled
	ATLAS.clear_caches()
	RETIRE.retire_tree(scene)
	scene.queue_free()
	await _frames(2)
	AUDIO._stream_cache.clear()
	AUDIO._npc_voice_cache.clear()
	_check(await RETIRE.drain(self), "Audio retirement drains cleanly before exit")

	for suffix in ["", ".tmp", ".bak"]:
		var path := SAVE + String(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	print("R12_MAP_COMPASS_PINS_VALIDATION checks=%d failures=%d" % [checks, failures])
	if failures == 0:
		print("R12_MAP_COMPASS_PINS_VALIDATION_PASS")
	quit(0 if failures == 0 else 1)
