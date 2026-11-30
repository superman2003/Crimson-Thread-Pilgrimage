extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const ATLAS := preload("res://scripts/world_atlas.gd")
const COORD := preload("res://scripts/world_coordinates.gd")
const SURVEY := preload("res://scripts/cartography_runtime.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const SURFACE := preload("res://scripts/survey_map_surface.gd")
const MAP_LANGUAGE := preload("res://scripts/ui_language.gd")
const TERRAIN := preload("res://scripts/chapter_terrain.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)

func _run() -> void:
    # Exterior perimeter stays correct for overlaps, duplicates and holes.
    var ring: Array[Rect2] = [Rect2(0,0,20,5),Rect2(0,15,20,5),Rect2(0,5,5,10),Rect2(15,5,5,10)]
    var perimeter := 0.0
    for segment in SURFACE.boundaries(ring): perimeter += segment[0].distance_to(segment[1])
    _check(is_equal_approx(perimeter,120.0), "room union retains the enclosed empty pocket")
    var overlaps: Array[Rect2] = [Rect2(0,0,10,10),Rect2(5,0,10,10),Rect2(0,0,10,10)]
    perimeter = 0.0
    for segment in SURFACE.boundaries(overlaps): perimeter += segment[0].distance_to(segment[1])
    _check(is_equal_approx(perimeter,50.0), "overlapping and duplicate rooms have one exterior border")
    var scene: Node = load("res://scenes/World.tscn").instantiate()
    scene.world_resume = false
    scene.world_save_path = "user://world_map_validation.json"
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    scene.set_process(false)
    scene.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)
    scene._toggle_map()
    _check(scene.active_overlay == "map" and scene.player.ui_input_locked, "map locks player movement")
    _check(scene.map_draw_root.get_node_or_null("WorldRegion_demo_ch01_moss_bell_court") == null, "local map remains initial view")
    var overview := scene.map_panel.get_node_or_null("UnownedAtlasButton") as Button
    await process_frame
    await process_frame
    _check(overview != null and overview.is_visible_in_tree() and overview.has_focus(),
        "unowned page offers a visible world overview action first in focus order")
    if overview == null:
        quit(1)
        return
    var region_before: Dictionary = JOURNAL.region(scene.story_flags, String(scene.config.id)).duplicate(true)
    var original_bindings := InputMap.action_get_events("inventory")
    var alternate := InputEventKey.new()
    alternate.physical_keycode = KEY_F8
    InputMap.action_erase_events("inventory")
    InputMap.action_add_event("inventory", alternate)
    MAP_LANGUAGE.apply("en")
    scene._refresh_map_overlay()
    _check(overview.text == "World Overview · F8", "English action uses the current custom keyboard binding")
    var font := overview.get_theme_font("font")
    var label_width := font.get_string_size(overview.text, HORIZONTAL_ALIGNMENT_LEFT, -1, overview.get_theme_font_size("font_size")).x
    _check(label_width < overview.size.x - 32.0, "English binding fits without touching button decoration")
    # Exercise the actual key pipeline, not just the button signal.
    scene.set_process(true)
    InputMap.action_erase_events("inventory")
    for original in original_bindings: InputMap.action_add_event("inventory", original)
    for key in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
        if key != KEY_TAB:
            InputMap.action_erase_events("inventory")
            var binding := InputEventKey.new()
            binding.physical_keycode = key
            InputMap.action_add_event("inventory", binding)
        await _atlas_key(key)
        _check(scene.world_map_view and overview.has_focus(), "one real key opens atlas and retains focus: %s" % key)
        await _atlas_key(key)
        _check(not scene.world_map_view and overview.has_focus(), "one real key returns to local map and retains focus: %s" % key)
    scene.set_process(false)
    InputMap.action_erase_events("inventory")
    InputMap.action_add_event("inventory", alternate)
    scene._refresh_map_overlay()
    var loaded_regions := ATLAS.configurations.keys()
    overview.pressed.emit()
    _check(scene.world_map_view and overview.has_focus() and overview.text == "Region Map · F8",
        "the same focused action opens the atlas and offers the reverse action")
    for control in scene.map_panel.get_children():
        if control is Button and control != overview and control.visible:
            _check(not overview.get_global_rect().intersects(control.get_global_rect()),
                "atlas button does not overlap the adjacent control " + control.text)
    _check(ATLAS.configurations.keys() == loaded_regions, "button path avoids loading unknown regional drawing data")
    overview.pressed.emit()
    _check(not scene.world_map_view and overview.has_focus() and scene.map_draw_root.has_node("MapNotPurchased"),
        "the focused action returns to the local notice")
    _check(JOURNAL.region(scene.story_flags, String(scene.config.id)) == region_before,
        "toggling by visible button neither buys nor charts the map")
    InputMap.action_erase_events("inventory")
    for original in original_bindings: InputMap.action_add_event("inventory", original)
    MAP_LANGUAGE.apply("zh_CN")
    overview.pressed.emit()
    _check(ATLAS.configurations.keys() == loaded_regions, "a new journey opens the atlas without loading unowned regional drawing data")
    _check(scene.map_panel.get_node("SurveyMapTitle").text == "世界地图", "world atlas has a concise title")
    var panels := 0
    var edges := 0
    for child in scene.map_draw_root.get_children():
        if String(child.name).begins_with("WorldRegion_") and not String(child.name).ends_with("Border"):
            panels += 1
            _check(child.position.y + child.size.y <= scene.map_draw_root.size.y, "world panels fit above map text")
        if child is Line2D:
            edges += 1
            _check(child.points.size() == 2, "atlas edges represent actual paired endpoints")
    _check(panels == 6, "atlas contains six canonical regions")
    _check(edges == 0, "atlas does not reveal routes before buying and charting a map")
    _check(scene.map_draw_root.get_node_or_null("WorldSurveyPlayer") == null, "atlas hides the position without a compass or navigation assist")
    scene.ui_shell.accessibility["navigation_assist"] = true
    scene._refresh_map_overlay()
    _check(scene.map_draw_root.get_node_or_null("WorldSurveyPlayer") != null, "atlas projects the live player with navigation assist")
    var layout: Dictionary = scene.map_draw_root.get_meta("world_atlas_frame")
    var original_flags: Dictionary = scene.story_flags.duplicate(true)
    for id in COORD.manifest().regions:
        _check(scene.map_draw_root.get_node("WorldRegion_" + id).position.is_equal_approx(ATLAS.project(COORD.region_bounds(id).position, layout) - Vector2(0,22)), id + " title uses fixed world origin")
        var journal := JOURNAL.region(scene.story_flags, id)
        journal.owned = true
    scene._refresh_map_overlay()
    _check(not overview.visible, "the first-map action does not change the owned atlas layout")
    var frames: Dictionary = {}
    var hidden: Array[String] = []
    for id in COORD.manifest().regions:
        for room in ATLAS.configuration(id).map_rooms:
            var name := "WorldSurvey_" + String(id) + "_" + String(room.id)
            var ink: Control = scene.map_draw_root.get_node_or_null(name)
            if not SURVEY.public_room(room):
                _check(ink == null, name + " hidden before charting")
                hidden.append(name)
                continue
            var physical := SURVEY.room_rect(room)
            if physical.size.x <= 0 or physical.size.y <= 0: continue
            _check(ink != null, name + " purchased coarse outline exists")
            if ink == null: continue
            _check(ink.position.is_equal_approx(ATLAS.project(COORD.to_world(id, physical.position), layout)) and ink.size.is_equal_approx(physical.size * layout.scale), name + " physical bounds projected with uniform scale")
            frames[name] = Rect2(ink.position, ink.size)
    for id in COORD.manifest().regions:
        for room in ATLAS.configuration(id).map_rooms:
            JOURNAL.visit(scene.story_flags, id, String(room.id))
    scene._refresh_map_overlay()
    for name in hidden:
        _check(scene.map_draw_root.get_node_or_null(name) == null, name + " pending notes cannot reveal hidden rooms")
    _check(JOURNAL.rest(scene.story_flags) == 0, "resting without the quill charts nothing")
    JOURNAL.grant_quill(scene.story_flags)
    JOURNAL.rest(scene.story_flags)
    scene._refresh_map_overlay()
    _check(scene.map_draw_root.get_meta("world_atlas_frame") == layout, "charting all hidden rooms leaves atlas frame fixed")
    for name in frames:
        var ink: Control = scene.map_draw_root.get_node(name)
        _check(Rect2(ink.position, ink.size) == frames[name] and ink.detailed, name + " charting changes ink without moving or scaling room")
    for name in hidden:
        _check(scene.map_draw_root.get_node_or_null(name) != null, name + " rest reveals charted hidden room")
    var physical_routes := 0
    for child in scene.map_draw_root.get_children():
        if not child is Line2D: continue
        _check(child.points[0].is_equal_approx(ATLAS.project(child.get_meta("source_world"), layout)) and child.points[1].is_equal_approx(ATLAS.project(child.get_meta("target_world"), layout)), "route ends align with actual world portals")
        if child.get_meta("physical_passage"):
            physical_routes += 1
            _check(child.get_meta("source_world").distance_to(child.get_meta("target_world")) > 7000, "physical connection retains its authored world span")
    _check(physical_routes == preload("res://scripts/world_passage.gd").routes().size(), "every registered physical link is drawn once in both directions")
    _check(not scene.map_text.text.contains("\n"), "world map instructions occupy one line")
    for child in scene.map_draw_root.get_children():
        if child is Line2D and not bool(child.get_meta("physical_passage")):
            _check(not child.visible, "abstract links stay out of the default overview")
            var source := "WorldSurvey_" + String(child.get_meta("source_region")) + "_" + String(child.get_meta("source_room"))
            var room: Control = scene.map_draw_root.get_node_or_null(source)
            if room != null:
                room.mouse_entered.emit()
                _check(child.visible, "hovering a portal room reveals its old link")
                room.mouse_exited.emit()
                _check(not child.visible, "old link disappears when leaving the room")
    # The normal process loop runs while the map accepts keyboard/controller focus.
    scene._process(0.0)
    var focus_room: Control = scene.map_draw_root.get_node(NodePath(frames.keys()[0]))
    focus_room.grab_focus()
    for tick in 4:
        scene._process(1.0 / 60.0)
    _check(is_instance_valid(focus_room) and focus_room.has_focus(), "inspecting a stationary atlas keeps the focused room between frames")
    var focused_room_name: String = focus_room.name
    var view: Control = scene.survey_map_view
    view.magnify(2.0, Vector2(300,200))
    scene.map_draw_root.position = -scene.map_draw_root.size
    view.clamp_pan()
    var pan: Vector2 = scene.map_draw_root.position
    _check(not view.get_global_rect().encloses(focus_room.get_global_rect()), "pan fixture moves the focused room off-screen")
    scene.set_process(true)
    await _atlas_key(KEY_TAB)
    _check(not scene.world_map_view and not is_instance_valid(focus_room), "real Tab releases the old atlas room without advancing focus")
    await _atlas_key(KEY_TAB)
    scene.set_process(false)
    var restored_room := scene.map_draw_root.get_node_or_null(focused_room_name) as Control
    _check(is_instance_valid(restored_room) and restored_room.has_focus(), "returning to atlas restores the still-visible room by identity")
    _check(scene.map_draw_root.position.is_equal_approx(pan) and view.zoom == 2.0,
        "room focus restoration preserves the player's saved atlas pan and zoom")
    var context := preload("res://scripts/map_room_context.gd")
    var routes := preload("res://scripts/world_routes.gd")
    scene.set_process(true)
    await _atlas_key(KEY_TAB)
    scene.set_process(false)
    routes._cached_stamp = -1
    _check(routes.cached_generation() < 0, "cold atlas fixture invalidates the actual routes cache")
    scene.set_process(true)
    await _atlas_key(KEY_TAB)
    for frame in 300:
        if scene.map_draw_root.has_meta("world_atlas_frame"):
            break
        await process_frame
    scene.set_process(false)
    restored_room = scene.map_draw_root.get_node_or_null(focused_room_name) as Control
    _check(is_instance_valid(restored_room) and restored_room.has_focus() and scene.map_draw_root.position.is_equal_approx(pan),
        "async atlas repaint restores the room without changing its saved pan")
    var zoom_in: Button = null
    for control in scene.map_panel.get_children():
        if control is Button and control.tooltip_text == "放大地图":
            zoom_in = control
            break
    _check(zoom_in != null and zoom_in.is_visible_in_tree(), "the real atlas zoom command is available")
    if zoom_in != null:
        zoom_in.grab_focus()
        _check(zoom_in.has_focus() and not scene.has_meta(context.ATLAS_FOCUS), "choosing the atlas toolbar clears stale room focus")
        scene.set_process(true)
        await _atlas_key(KEY_TAB)
        await _atlas_key(KEY_TAB)
        scene.set_process(false)
        _check(scene.world_map_view and zoom_in.has_focus(), "real Tab roundtrip preserves intentional zoom toolbar focus")
    await _atlas_toolbar_roundtrip(scene, overview)
    scene.world_map_view = false
    scene._refresh_map_overlay()
    var locate: Button = scene.map_panel.get_node("PlayerPinToolbar/PinLocate")
    locate.disabled = false
    locate.grab_focus()
    _check(locate.has_focus(), "programmatic map fixture begins with the locate toolbar focused")
    scene.world_map_view = true
    scene._refresh_map_overlay(false)
    _check(locate.has_focus(), "programmatic navigation does not take focus from the locate toolbar")
    locate.disabled = true
    view.reset()
    restored_room = scene.map_draw_root.get_node_or_null(focused_room_name) as Control
    if is_instance_valid(restored_room):
        var known_region: String = restored_room.get_meta("region_id")
        var ownership: Dictionary = preload("res://scripts/pilgrimage_cartography.gd").region(scene.story_flags, known_region)
        ownership.owned = false
        scene.world_map_view = false
        scene._refresh_map_overlay()
        scene.world_map_view = true
        scene._refresh_map_overlay()
        _check(not scene.map_draw_root.has_node(focused_room_name) and scene.map_panel.get_node("MapRoomContext").text == "选择房间查看邻室", "remembered focus never exposes a room absent from current atlas knowledge")
        ownership.owned = true
        scene._refresh_map_overlay()
    var original_position: Vector2 = scene.player.global_position
    var marker_before: Vector2 = scene.map_draw_root.get_node("WorldSurveyPlayer").position
    scene.player.global_position += Vector2(24, 0)
    scene._process(0.0)
    _check(not scene.map_draw_root.get_node("WorldSurveyPlayer").position.is_equal_approx(marker_before), "the open atlas follows a player relocation")
    scene.player.global_position = original_position
    scene._process(0.0)
    scene.ui_shell.accessibility["navigation_assist"] = false
    scene._process(0.0)
    _check(scene.map_draw_root.get_node_or_null("WorldSurveyPlayer") == null, "stationary map updates when the navigation aid changes")
    scene.ui_shell.accessibility["navigation_assist"] = true
    scene._process(0.0)
    var camera: Control = scene.survey_map_view
    _check(camera.clip_contents and scene.map_draw_root.get_parent() == camera, "camera clips drawing below the map header")
    var position_before: Vector2 = scene.map_draw_root.get_node("WorldSurveyPlayer").position
    camera.magnify(2.0, Vector2(300,200))
    _check(is_equal_approx(camera.zoom,2.0) and scene.map_draw_root.position.is_equal_approx(Vector2(-300,-200)), "zoom preserves the position beneath its anchor")
    _check(scene.map_draw_root.get_node("WorldSurveyPlayer").position == position_before and scene.map_draw_root.get_meta("world_atlas_frame") == layout, "zoom never modifies cartography coordinates")
    scene.map_draw_root.position = Vector2(-10000,10000)
    camera.clamp_pan()
    _check(scene.map_draw_root.position.is_equal_approx(Vector2(-scene.map_draw_root.size.x,0)), "pan stops at content edges")
    camera.reset()
    _check(camera.zoom == 1.0 and scene.map_draw_root.position == Vector2.ZERO, "reset restores the full atlas")
    await preload("res://scripts/survey_navigation_validation.gd").new().run(self,scene,_check)
    # Same clipped terrain as the local hand-drawn map, without scene building.
    var descriptor_polygons := ATLAS.terrain(String(scene.config.id))
    var live_polygons := SURVEY.terrain_polygons(scene)
    _check(descriptor_polygons == live_polygons, "atlas terrain matches live local-map collision descriptors")
    for id in COORD.manifest().regions:
        var data := ATLAS.configuration(id)
        var reference := TERRAIN.new()
        root.add_child(reference)
        reference.configure(data, String(data.art_theme))
        var polygons: Array[PackedVector2Array] = []
        for region in reference.collision_regions: polygons.append(region.polygon)
        for platform in data.get("platforms", []):
            if not String(platform.get("terrain_id", "")).is_empty(): continue
            polygons.append(SURVEY.rect_polygon(scene._rect2(platform.rect)))
        _check(ATLAS.terrain(id) == polygons, id + " atlas describes authoritative terrain and ordinary platforms")
        reference.free()
    scene.story_flags = original_flags
    _check(scene.wish_panel == null or not scene.wish_panel.visible, "atlas does not overlap wish board")
    var anchor: Node2D = LEVEL_HOST.find(scene, "moss_viaduct_ring")
    _check(not bool(anchor.get_meta("grapple_enabled")), "real world anchor remains locked without hook")
    scene._add_inventory_item("echo_hook", 1, false)
    scene._sync_player_abilities()
    _check(bool(anchor.get_meta("grapple_enabled")) and scene.player.thread_grapple_unlocked, "real world anchor and action unlock together")
    scene.world_map_view = false
    scene._refresh_map_overlay()
    _check(scene.map_draw_root.get_node_or_null("WorldRegion_demo_ch01_moss_bell_court") == null, "returning to local map clears atlas")
    _check(camera.zoom == 1.0 and not scene.map_text.text.contains("\n"), "local map resets camera and uses a quiet footer")
    for child in scene.map_draw_root.get_children():
        _check(not String(child.name).begins_with("SurveyLabel_") and not String(child.name).begins_with("SurveyEdge_"), "local map has no text labels or artificial center links")
    _check(scene.wish_panel == null or not scene.wish_panel.visible, "hand-drawn map keeps quest board out of paper")
    scene._close_overlays()
    _check(not scene.player.ui_input_locked, "map close returns player control")
    scene.queue_free()
    await process_frame
    for suffix in ["", ".tmp", ".bak"]:
        var path: String = "user://world_map_validation.json" + String(suffix)
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    print("WORLD_MAP checks=%d failures=%d" % [checks, failures])
    quit(1 if failures > 0 else 0)


func _atlas_key(key: Key) -> void:
    for held in [true, false]:
        var event := InputEventKey.new()
        event.keycode = key
        event.physical_keycode = key
        event.pressed = held
        Input.parse_input_event(event)
        await process_frame
        await process_frame

func _atlas_toolbar_roundtrip(scene: Node, overview: Button) -> void:
    var region: Dictionary = JOURNAL.region(scene.story_flags, String(scene.config.id))
    var was_owned: bool = region.get("owned", false)
    region.owned = false
    scene._refresh_map_overlay(false)
    overview.grab_focus()
    var context := preload("res://scripts/map_room_context.gd")
    scene.set_meta(context.ATLAS_FOCUS, ["demo_ch01_moss_bell_court", "entry_bell"])
    scene.set_process(true)
    await _atlas_key(KEY_ENTER)
    _check(not scene.world_map_view and overview.has_focus(), "Enter returns to the unowned page on the same button")
    await _atlas_key(KEY_ENTER)
    _check(scene.world_map_view and overview.has_focus(), "Enter on the unowned map keeps the button focused even with stale room memory")
    scene.set_process(false)
    region.owned = was_owned
    scene._refresh_map_overlay(false)
