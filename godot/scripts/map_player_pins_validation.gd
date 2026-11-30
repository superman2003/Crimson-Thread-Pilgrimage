extends SceneTree
const PINS := preload("res://scripts/map_player_pins.gd")
const UI := preload("res://scripts/map_player_pins_runtime.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const ATLAS := preload("res://scripts/world_atlas.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const SURVEY := preload("res://scripts/cartography_runtime.gd")
const NAVIGATION := preload("res://scripts/survey_navigation_validation.gd")
const SAVE := "user://map_player_pins_validation.json"
const A := "demo_ch01_moss_bell_court"
const B := "demo_ch02_rain_foundry_canal"
var checks := 0
var failures: Array[String] = []
var level: Node
var capture_output := ""
var input_samples: Array[Dictionary] = []
var check_results: Array[Dictionary] = []

func _initialize() -> void:
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--capture-output="): capture_output = argument.trim_prefix("--capture-output=")
    call_deferred("_run")
func _check(ok: bool, message: String) -> void:
    checks += 1
    check_results.append({"check": checks, "passed": ok, "message": message})
    if not ok: failures.append(message)
func _run() -> void:
    root.size = Vector2i(1280, 720)
    _model()
    await _world()
    if is_instance_valid(level): level.free()
    await process_frame
    for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
    if failures.is_empty():
        print("MAP PLAYER PINS PASS checks=%d" % checks)
        quit(0)
    else:
        for failure in failures: push_error(failure)
        quit(1)

func _model() -> void:
    var config := {"map_rooms": [{"id": "hall", "layout_rect": [0, 0, 1000, 600]},
        {"id": "secret", "hidden": true, "layout_rect": [100, 100, 100, 100]}]}
    var configs := {A: config, B: config}
    var flags := {}
    _check(not PINS.add(flags, configs, A, Vector2(50, 50), "goal").ok and flags.is_empty(), "unowned annotation rejection does not create or repair a journal")
    JOURNAL.region(flags, A).owned = true
    var before := flags.duplicate(true)
    _check(not PINS.add(flags, configs, A, Vector2(50, 50), "goal").ok and flags == before, "owned public outline is insufficient without resting to chart")
    JOURNAL.region(flags, A).charted["hall"] = true
    var result := PINS.add(flags, configs, A, Vector2(50, 50), "goal")
    _check(result.ok and not flags.has(PINS.KEY), "charted addition returns private candidate without mutating flags")
    if not result.ok: return
    flags[PINS.KEY] = result.records
    _check(not PINS.add(flags, configs, A, Vector2(150, 150), "goal").ok, "uncharted nested secret cannot borrow the enclosing hall knowledge")
    _check(not PINS.add(flags, configs, A, Vector2(200, 150), "goal").ok and not PINS.add(flags, configs, A, Vector2(1000, 300), "goal").ok, "nested and outer far boundaries never fall through to a broader room")
    JOURNAL.region(flags, A).charted["secret"] = true
    result = PINS.add(flags, configs, A, Vector2(150, 150), "return")
    _check(result.ok, "separately charted secret addition reaches its private candidate")
    if not result.ok: return
    flags[PINS.KEY] = result.records
    _check(result.ok and PINS.visible(flags, configs).size() == 2, "separately charted secret can own its own pin")
    JOURNAL.region(flags, A).charted.erase("secret")
    _check(PINS.records(flags, configs).size() == 1, "unknown old secret pin is ignored without leaking or consuming capacity")
    var unknown := []
    for index in 12: unknown.append({"id": index + 20, "region_id": B, "room_id": "hall", "kind": "goal", "position": [300 + index * 40, 300]})
    flags[PINS.KEY] = unknown
    result = PINS.add(flags, configs, A, Vector2(50, 50), "warning")
    _check(result.ok and result.records.size() == 1, "twelve unknown old pins cannot lock the user out of usable capacity")
    if not result.ok: return
    flags[PINS.KEY] = result.records
    _check(PINS.remove(flags, configs, int(result.records[0].id)).ok, "replacement known pin remains deletable")
    flags.erase(PINS.KEY)
    for index in 12:
        result = PINS.add(flags, configs, A, Vector2(300 + index * 40, 300), PINS.KINDS[index % 3])
        _check(result.ok, "known bounded pin %d is accepted" % index)
        if result.ok: flags[PINS.KEY] = result.records
    _check(PINS.records(flags, configs).size() == 12 and not PINS.add(flags, configs, A, Vector2(900, 300), "goal").ok, "global twelve-pin capacity is enforced")
    _check(not PINS.add(flags, configs, A, Vector2(305, 300), "return").ok, "nearby duplicate across types is rejected")
    _check(not PINS.add(flags, configs, A, Vector2(NAN, 3), "goal").ok and not PINS.add(flags, configs, A, Vector2(30, 30), "invented").ok, "nonfinite input and unknown type are rejected")
    var valid: Dictionary = flags[PINS.KEY][0].duplicate(true)
    var malformed: Array = [null, 1, "bad", {}, {"id": 1, "kind": "goal", "region_id": A, "room_id": "hall", "position": [true, 2]},
        {"id": 2, "kind": "goal", "region_id": "missing", "room_id": "hall", "position": [50, 50]}, valid, valid.duplicate(true)]
    flags[PINS.KEY] = malformed
    before = flags.duplicate(true)
    _check(PINS.records(flags, configs).size() == 1 and flags == before, "malformed and duplicate old records are ignored without read-time writes")
    flags[PINS.KEY] = "bad container"
    _check(PINS.records(flags, configs).is_empty(), "wrong old container is safe")
    flags[PINS.KEY] = []
    for unused in 1000: flags[PINS.KEY].append({})
    flags[PINS.KEY].append(valid)
    _check(PINS.records(flags, configs).is_empty(), "hostile old array scanning is capped rather than traversing every element")

func _spawn(resume: bool) -> void:
    level = load("res://scenes/World.tscn").instantiate()
    level.world_resume = resume
    level.world_save_path = SAVE
    root.add_child(level)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(level)
    level.set_process(false)
    level.player.set_physics_process(false)
    for actor in get_nodes_in_group("enemy"): actor.process_mode = Node.PROCESS_MODE_DISABLED
    await _frames(2)
func _frames(count: int = 2) -> void:
    for unused in count: await process_frame
func _known_here() -> void:
    var room := PINS.owner(level.config, level.player.global_position)
    _check(not room.is_empty(), "authored player location has an innermost map room")
    if room.is_empty(): return
    JOURNAL.region(level.story_flags, String(level.config.id)).owned = true
    JOURNAL.region(level.story_flags, String(level.config.id)).charted[String(room.id)] = true
func _records() -> Array[Dictionary]: return PINS.records(level.story_flags, UI.configurations(level))
func _count() -> int: return _records().size()
func _toolbar() -> Control: return level.map_panel.get_node("PlayerPinToolbar")

func _mouse(button: MouseButton, pressed: bool, local: Vector2) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = button
    event.pressed = pressed
    event.position = level.survey_map_view.get_global_transform_with_canvas() * local
    event.global_position = event.position
    Input.parse_input_event(event)
    await _frames()
func _right(region: String, point: Vector2) -> void:
    var content := UI.project(level, region, point)
    var local: Vector2 = level.map_draw_root.position + content * level.survey_map_view.zoom
    _check(Rect2(Vector2.ZERO, level.survey_map_view.size).has_point(local), "mouse fixture lies in clipped viewport")
    await _mouse(MOUSE_BUTTON_RIGHT, true, local)
    await _mouse(MOUSE_BUTTON_RIGHT, false, local)
    _sample("right_mouse", {"target_region": region, "local_target": [point.x, point.y], "viewport_point": [local.x, local.y]})
func _different_point(config: Dictionary, flags: Dictionary, region: String, from: Vector2) -> Vector2:
    var room := PINS.owner(config, from)
    var rect := SURVEY.room_rect(room)
    for x in [0.2, 0.4, 0.6, 0.8]:
        for y in [0.25, 0.5, 0.75]:
            var point := rect.position + rect.size * Vector2(x, y)
            if point.distance_to(from) > 60 and PINS.allowed(flags, region, config, point): return point
    return from

func _world() -> void:
    await _spawn(false)
    level._toggle_map()
    var toolbar := _toolbar()
    _check(not toolbar.get_node("PinKind").get_theme_font("font").multichannel_signed_distance_field and not toolbar.get_node("PinCurrent").get_theme_font("font").multichannel_signed_distance_field, "fixed pin controls use the ordinary HUD font cache")
    _check(not level.map_panel.get_node("SurveyMapTitle").get_theme_font("font").multichannel_signed_distance_field and not level.map_panel.get_node("PlayerPinStatus").get_theme_font("font").multichannel_signed_distance_field, "fixed title and instructions avoid zoom-only glyph rasterization")
    _check(toolbar.get_node("PinCurrent").focus_mode == Control.FOCUS_ALL and toolbar.get_node("PinKind").focus_mode == Control.FOCUS_ALL, "current-position and type controls support focus navigation")
    _check(toolbar.get_node("PinCurrent").disabled and _count() == 0, "unowned actual map disables current-position marker")
    await _right(A, level.player.global_position)
    _check(_count() == 0 and level.map_panel.get_node("PlayerPinStatus").text.contains("已补绘"), "actual right mouse rejects unknown rooms with a readable map-panel message")
    JOURNAL.region(level.story_flags, A).owned = true
    level._refresh_map_overlay()
    _check(toolbar.get_node("PinCurrent").disabled, "owned but uncharted actual map still disables marker")
    _known_here()
    level._refresh_map_overlay()
    var button: Button = toolbar.get_node("PinCurrent")
    button.grab_focus()
    var accept := InputEventAction.new()
    accept.action = "ui_accept"
    accept.pressed = true
    Input.parse_input_event(accept)
    await _frames()
    accept = InputEventAction.new()
    accept.action = "ui_accept"
    accept.pressed = false
    Input.parse_input_event(accept)
    await _frames()
    _check(_count() == 1 and button.has_focus(), "focused current-position button accepts UI activation and preserves focus after redraw")
    var marker: Label = level.map_draw_root.get_node_or_null("PlayerMapPin_1")
    _check(marker != null and marker.get_theme_font("font").multichannel_signed_distance_field, "actual map marker retains scalable glyphs inside the zoomed content")
    var toolbar_before: Transform2D=toolbar.get_global_transform_with_canvas()
    _check(marker != null and marker.mouse_filter == Control.MOUSE_FILTER_IGNORE and (marker.get_meta("map_anchor") as Vector2).distance_to(UI.project(level, A, level.player.global_position)) < 0.01 and (marker.position + Vector2(8, 12)).distance_to(marker.get_meta("map_anchor")) < 64.0, "regional marker projects local position and never steals drag input")
    toolbar.get_node("PinKind").select(1)
    var second := _different_point(level.config, level.story_flags, A, level.player.global_position)
    level.survey_map_view.magnify(2.0, UI.project(level, A, second))
    _check(toolbar.get_global_transform_with_canvas()==toolbar_before and marker.get_global_transform_with_canvas().get_scale().x>1.0, "zoom transforms map content while fixed toolbar remains in screen space")
    await _right(A, second)
    _check(_count() == 2 and _records()[1].kind == "warning" and Vector2(_records()[1].position[0], _records()[1].position[1]).distance_to(second) < 1.0, "real right mouse inverse zoom/pan stores the chosen local point and type")
    var locate_list: OptionButton=toolbar.get_node("PinList")
    locate_list.select(2)
    locate_list.item_selected.emit(2)
    var unchanged_flags: Dictionary=level.story_flags.duplicate(true)
    var unchanged_pose: Vector2=level.player.global_position
    var unchanged_disk:=FileAccess.get_file_as_bytes(SAVE)
    toolbar.get_node("PinLocate").pressed.emit()
    var located_point: Vector2=UI.project(level,A,second)*level.survey_map_view.zoom+level.map_draw_root.position
    _check(Rect2(Vector2.ZERO,level.survey_map_view.size).has_point(located_point) and level.survey_map_view.zoom>=2.0,"focused known pin can be brought into the regional viewport")
    _check(level.story_flags==unchanged_flags and level.player.global_position==unchanged_pose and FileAccess.get_file_as_bytes(SAVE)==unchanged_disk,"viewing a pin writes no progress save or player coordinates")
    var toolbar_bounds:=Rect2(Vector2.ZERO,toolbar.size)
    _check(toolbar_bounds.encloses(toolbar.get_node("PinLocate").get_rect()) and not toolbar.get_node("PinLocate").get_rect().intersects(toolbar.get_node("PinDelete").get_rect()),"new locate control fits the fixed toolbar without overlapping delete")
    # The following pre-existing popup journey deliberately starts on prompt 0.
    locate_list.select(0)
    locate_list.item_selected.emit(0)
    var signal_count := {"value": 0}
    var count_secondary := func(_point: Vector2): signal_count.value += 1
    level.survey_map_view.secondary_pressed.connect(count_secondary)
    var outside := InputEventMouseButton.new()
    outside.button_index = MOUSE_BUTTON_RIGHT
    outside.pressed = true
    outside.position = Vector2(-1, -1)
    level.survey_map_view._gui_input(outside)
    outside.position = Vector2(400, 200)
    level.survey_map_view.dragging = true
    level.survey_map_view._gui_input(outside)
    level.survey_map_view.dragging = false
    level.survey_map_view.secondary_pressed.disconnect(count_secondary)
    _check(signal_count.value == 0 and _count() == 2, "out-of-viewport and active-left-drag right presses emit no annotation event")
    var before_pan: Vector2 = level.map_draw_root.position
    var drag_at := Vector2(500, 260)
    await _mouse(MOUSE_BUTTON_LEFT, true, drag_at)
    var motion := InputEventMouseMotion.new()
    motion.position = level.survey_map_view.get_global_transform_with_canvas() * (drag_at - Vector2(30, 20))
    motion.relative = Vector2(-30, -20)
    Input.parse_input_event(motion)
    await _frames()
    await _mouse(MOUSE_BUTTON_LEFT, false, drag_at - Vector2(30, 20))
    _check(level.map_draw_root.position != before_pan and not level.survey_map_view.dragging and _count() == 2, "left drag and release still pan without creating a pin")
    await _navigation_with_pins()
    await _popup_with_live_refresh(second)
    var list: OptionButton = toolbar.get_node("PinList")
    list.select(0)
    list.item_selected.emit(0)
    _check(toolbar.get_node("PinDelete").disabled, "placeholder cannot enable delete")
    list.select(1)
    list.item_selected.emit(1)
    var original_key: Variant = level.story_flags[PINS.KEY]
    var disk := FileAccess.get_file_as_bytes(SAVE)
    var state: Dictionary = level.world_state.data
    var saved_currency := int(state.currency)
    level.currency_count += 7
    level.story_flags["pin_live_progress"] = true
    var earned_currency: int = level.currency_count
    level.world_save_failure_injected_for_validation = true
    toolbar.get_node("PinDelete").pressed.emit()
    _check(is_same(level.story_flags[PINS.KEY], original_key) and _count() == 2 and is_same(level.world_state.data, state) and FileAccess.get_file_as_bytes(SAVE) == disk, "failed delete restores only the exact old pin key and retains committed data and bytes")
    _check(bool(level.story_flags.pin_live_progress) and level.currency_count == earned_currency and int(state.currency) == saved_currency and not state.story_flags.has("pin_live_progress"), "pin rollback preserves newly earned live flag and currency while retaining the earlier committed checkpoint")
    var another := second + Vector2(40, 0)
    _check(PINS.allowed(level.story_flags, A, level.config, another), "failed-add fixture is a distinct charted point")
    var failed := UI.add_at_content(level, UI.project(level, A, another))
    _check(not failed.ok and String(failed.reason).contains("撤回") and is_same(level.story_flags[PINS.KEY], original_key) and _count() == 2, "failed add reaches storage and retains old pin ownership and count")
    level.world_save_failure_injected_for_validation = false
    level.world_save_blocked = true
    toolbar.get_node("PinDelete").pressed.emit()
    _check(is_same(level.story_flags[PINS.KEY], original_key) and is_same(level.world_state.data, state) and FileAccess.get_file_as_bytes(SAVE) == disk and level.map_panel.get_node("PlayerPinStatus").text.contains("暂停"), "blocked modification rejects before touching memory or disk")
    var blocked_add := UI.add_current(level)
    _check(not blocked_add.ok and String(blocked_add.reason).contains("暂停") and is_same(level.story_flags[PINS.KEY], original_key) and is_same(level.world_state.data, state) and FileAccess.get_file_as_bytes(SAVE) == disk, "blocked current-position addition rejects before touching pin ownership, checkpoint or disk")
    _check(UI.locate_selected(level).ok and FileAccess.get_file_as_bytes(SAVE)==disk,"read-only pin viewing remains available when saving is blocked")
    level.world_save_blocked = false
    level._refresh_map_overlay()
    level.world_map_view = true
    level._refresh_map_overlay()
    var config_b := ATLAS.configuration(B)
    var raw_point: Array = config_b.player_start
    var point_b := Vector2(raw_point[0], raw_point[1])
    await _right(B, point_b)
    _check(_count() == 2, "world overview rejects a point in an unknown region")
    var owner_b := PINS.owner(config_b, point_b)
    JOURNAL.region(level.story_flags, B).owned = true
    JOURNAL.region(level.story_flags, B).charted[String(owner_b.id)] = true
    level._refresh_map_overlay()
    level.survey_map_view.magnify(2.0, UI.project(level, B, point_b))
    await _right(B, point_b)
    _check(_count() == 3 and _records()[2].region_id == B and Vector2(_records()[2].position[0], _records()[2].position[1]).distance_to(point_b) < 1.0, "world overview right click inverts world origin plus zoom and pan to the correct region")
    marker = level.map_draw_root.get_node_or_null("PlayerMapPin_3")
    _check(marker != null and (marker.get_meta("map_anchor") as Vector2).distance_to(UI.project(level, B, point_b)) < 0.01 and (marker.position + Vector2(8, 12)).distance_to(marker.get_meta("map_anchor")) < 64.0, "world pin uses the same fixed projection as the atlas")
    var focus_context := preload("res://scripts/map_room_context.gd")
    var old_room: Control
    for child in level.map_draw_root.get_children():
        if child is Control and focus_context.is_atlas_room(level, child) and child.get_meta("region_id") == A and child.focus_mode == Control.FOCUS_ALL:
            old_room = child
            break
    _check(is_instance_valid(old_room), "remote pin case starts with an actually visible local-region atlas room")
    if is_instance_valid(old_room):
        old_room.grab_focus()
    _check(level.has_meta(focus_context.ATLAS_FOCUS), "focusing a real atlas room remembers its identity")
    level.world_map_view=false
    level._refresh_map_overlay()
    locate_list=toolbar.get_node("PinList")
    for index in locate_list.item_count:
        if locate_list.get_item_id(index)==3:locate_list.select(index)
    unchanged_flags=level.story_flags.duplicate(true)
    var locate: Button = toolbar.get_node("PinLocate")
    locate.disabled = false
    locate.grab_focus()
    _check(locate.has_focus(), "remote pin case starts from focused PinLocate on the local map")
    _check(UI.locate_selected(level).ok and level.world_map_view and level.config.id==A,"viewing a remote pin opens only the atlas and keeps the current region")
    _check(level.story_flags==unchanged_flags,"cross-region pin viewing never grants map knowledge")
    var pin_pan: Vector2 = level.map_draw_root.position
    var pin_zoom: float = level.survey_map_view.zoom
    _check(locate.has_focus(), "remote locate preserves its initiating toolbar focus")
    _check(not level.has_meta(focus_context.ATLAS_FOCUS), "successful remote locate retires old room focus")
    level.set_process(true)
    await _tab_map()
    _check(not level.world_map_view and locate.has_focus(), "first real Tab returns to the local map without moving toolbar focus")
    await _tab_map()
    level.set_process(false)
    _check(level.world_map_view and locate.has_focus(), "second real Tab cannot restore the stale atlas room")
    _check(level.map_draw_root.position.is_equal_approx(pin_pan) and is_equal_approx(level.survey_map_view.zoom, pin_zoom), "Tab round trip keeps the pin-centered atlas camera")
    for record in _records():
        var displayed: Label = level.map_draw_root.get_node("PlayerMapPin_" + str(record.id))
        var item_text := ""
        list = _toolbar().get_node("PinList")
        for index in range(1, list.item_count):
            if list.get_item_id(index) == int(record.id): item_text = list.get_item_text(index)
        _check(displayed.text.ends_with(str(record.id)) and item_text.begins_with(PINS.NAMES[PINS.KINDS.find(record.kind)] + str(record.id)), "visible marker and deletion list share pin number %d" % int(record.id))
    # Retain detached old controls deliberately: their callbacks must not act
    # on the persistent host after new region controls replace their owners.
    var old_view: Control = level.survey_map_view
    var old_toolbar: Control = toolbar
    level._close_overlays()
    level.map_panel.remove_child(old_toolbar)
    level.map_panel.remove_child(old_view)
    _check(await level.world_loader.replace_region_async(level, ROUTES.cached_config_path(B), point_b), "real cross-region transition carries custom pin journal")
    level.set_process(false)
    level.player.set_physics_process(false)
    _known_here()
    level._toggle_map()
    var pin_value: Variant = level.story_flags[PINS.KEY].duplicate(true)
    old_toolbar.get_node("PinCurrent").pressed.emit()
    old_view.secondary_pressed.emit(UI.project(level, B, point_b + Vector2(60, 0)))
    old_toolbar.get_node("PinDelete").pressed.emit()
    old_toolbar.get_node("PinLocate").pressed.emit()
    _check(level.story_flags[PINS.KEY] == pin_value and _toolbar() != old_toolbar and level.survey_map_view != old_view, "retained old buttons and view cannot mutate the new region journal")
    old_toolbar.free()
    old_view.free()
    _check(_count() == 3 and level.map_draw_root.get_node_or_null("PlayerMapPin_3") != null and level.map_draw_root.get_node_or_null("PlayerMapPin_1") == null, "destination regional view shows only its own pin while preserving the others")
    # Make an old-save fixture containing valid records plus JSON-safe damage.
    var malformed: Array = [1, {}, {"id": "bad", "position": ["bad", 0]}]
    malformed.append_array(level.story_flags[PINS.KEY])
    level.story_flags[PINS.KEY] = malformed
    _check(level._save_world(), "malformed-record old-save fixture remains valid World JSON")
    level.free()
    await _frames()
    await _spawn(true)
    level._toggle_map()
    _check(level.config.id == B and _count() == 3 and level.story_flags[PINS.KEY].size() == 6, "restart safely ignores malformed records without rewriting the old pin payload")
    list = _toolbar().get_node("PinList")
    for index in range(1, list.item_count):
        if list.get_item_id(index) == 3: list.select(index)
    list.item_selected.emit(list.selected)
    _toolbar().get_node("PinDelete").pressed.emit()
    _check(_count() == 2 and level.map_draw_root.get_node_or_null("PlayerMapPin_3") == null, "real delete button persists its selected known pin removal after restart")
    _toolbar().get_node("PinCurrent").pressed.emit()
    _check(_count() == 3, "current new-region button can add again after deletion")
    if not capture_output.is_empty(): await _capture()
    level._close_overlays()
    var closed_before: Variant = level.story_flags[PINS.KEY].duplicate(true)
    level.survey_map_view.secondary_pressed.emit(Vector2(200, 200))
    _toolbar().get_node("PinCurrent").pressed.emit()
    _check(level.story_flags[PINS.KEY] == closed_before, "closed map cannot accept lingering control events")
    _check(not UI.locate_selected(level).ok,"closed map rejects a stale locate command")
    var freed_toolbar := _toolbar()
    var freed_view: Control = level.survey_map_view
    level.map_panel.remove_child(freed_toolbar)
    level.map_panel.remove_child(freed_view)
    var freed_disk := FileAccess.get_file_as_bytes(SAVE)
    level.free()
    freed_toolbar.get_node("PinCurrent").pressed.emit()
    freed_view.secondary_pressed.emit(Vector2(200, 200))
    _check(FileAccess.get_file_as_bytes(SAVE) == freed_disk, "retained control callbacks after whole-host free do not error or write")
    freed_toolbar.free()
    freed_view.free()

func _pin_menu_input(controller: bool, accept: bool, pressed: bool) -> void:
    var event: InputEvent
    if controller:
        var button := InputEventJoypadButton.new()
        button.button_index = JOY_BUTTON_A if accept else JOY_BUTTON_DPAD_DOWN
        button.device = 0
        button.pressed = pressed
        event = button
    else:
        var key := InputEventKey.new()
        key.keycode = KEY_ENTER if accept else KEY_DOWN
        key.physical_keycode = key.keycode
        key.pressed = pressed
        var popup: PopupMenu = _toolbar().get_node("PinList").get_popup()
        key.window_id = popup.get_window_id() if popup.visible and not popup.is_embedded() else root.get_window_id()
        event = key
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func _pin_menu_tap(controller: bool, accept: bool) -> void:
    _pin_menu_input(controller, accept, true)
    await _frames()
    _pin_menu_input(controller, accept, false)
    await _frames()

func _popup_with_live_refresh(second: Vector2) -> void:
    # Keep actors paused, but restore the normal Main _process loop: this
    # regression must cross real redraw frames while PopupMenu owns input.
    # No select(), item_selected/pressed emit, or manual _process calls here.
    level.set_process(true)
    var list: OptionButton = _toolbar().get_node("PinList")
    var popup := list.get_popup()
    var delete_button: Button = _toolbar().get_node("PinDelete")
    for controller in [false, true]:
        var source := "controller" if controller else "keyboard"
        list.grab_focus()
        await _pin_menu_tap(controller, true)
        _check(popup.visible and popup.get_focused_item() == 0 and list.get_selected_id() == 0, source + ": real accept opens the pin popup on its uncommitted prompt during normal Main processing")
        await _pin_menu_tap(controller, false)
        var marker_id: int = level.map_draw_root.get_node("PlayerMapPin_1").get_instance_id()
        await _frames(3)
        _check(level.is_processing() and marker_id == level.map_draw_root.get_node("PlayerMapPin_1").get_instance_id(), source + ": a stationary map keeps its pin controls while the popup is open")
        var previous_position: Vector2 = level.player.global_position
        level.player.global_position += Vector2(1, 0)
        await _frames(2)
        _check(marker_id != level.map_draw_root.get_node("PlayerMapPin_1").get_instance_id(), source + ": relocating the player refreshes the map while the popup owns input")
        level.player.global_position = previous_position
        await _frames()
        _check(popup.visible and popup.get_focused_item() == 1 and list.get_selected_id() == 0 and delete_button.disabled, source + ": first down focus survives redraw without committing a pin")
        await _pin_menu_tap(controller, false)
        _check(popup.visible and popup.get_focused_item() == 2 and list.get_selected_id() == 0, source + ": a second down reaches the next pin across real redraw frames")
        await _pin_menu_tap(controller, true)
        _check(not popup.visible and list.get_selected_id() == 2 and not delete_button.disabled, source + ": real popup accept commits the navigated pin and enables delete")
        _sample(source + " popup selection", {"selected_pin_id": list.get_selected_id(), "main_processing": level.is_processing()})
        # Keep later failures diagnostic even when a broken menu never closes.
        if popup.visible: popup.hide()
        delete_button.grab_focus()
        await _pin_menu_tap(controller, true)
        _check(_count() == 1 and int(_records()[0].id) == 1 and list.item_count == 2 and list.get_selected_id() == 0 and delete_button.disabled, source + ": real focused delete removes only the chosen pin and restores the prompt")
        await _right(A, second)
        _check(_count() == 2 and int(_records()[1].id) == 2 and _records()[1].kind == "warning", source + ": real right-click restores the second fixture pin after deletion")
    # Contents, rather than just item count, decide whether a rebuild is needed.
    var original: Variant = level.story_flags[PINS.KEY]
    var changed: Array = original.duplicate(true)
    changed.reverse()
    changed[0].kind = "return"
    level.story_flags[PINS.KEY] = changed
    await _frames(3)
    _check(list.item_count == 3 and list.get_item_id(1) == 2 and list.get_item_id(2) == 1 and list.get_item_text(1).begins_with("回访2"), "live list refresh notices same-count reordering and type-label changes")
    var journal: Dictionary = JOURNAL.region(level.story_flags, A)
    var charted: Variant = journal.charted
    journal.charted = {}
    await _frames(3)
    _check(list.item_count == 1 and list.get_selected_id() == 0 and delete_button.disabled and list.get_item_text(0).begins_with("图钉 0 / 12"), "live loss of room knowledge removes pin labels and retains the empty-list prompt")
    journal.charted = charted
    level.story_flags[PINS.KEY] = original
    await _frames(3)
    _check(list.item_count == 3 and list.get_item_id(1) == 1 and list.get_item_id(2) == 2 and list.get_item_text(2).begins_with("留意2"), "live knowledge restoration restores original labels and order")
    level.set_process(false)

func _sample(action: String, details: Dictionary = {}) -> void:
    var view: Control = level.survey_map_view
    var sample := {"action": action, "world_view": bool(level.world_map_view),
        "region": String(level.config.id), "zoom": float(view.zoom),
        "camera_view": int(view.view), "map_title": String(level.map_panel.get_node("SurveyMapTitle").text),
        "pan": [view.content.position.x, view.content.position.y],
        "keyboard_pan": [view.keyboard_pan.x, view.keyboard_pan.y],
        "stick_pan": [view.stick_pan.x, view.stick_pan.y], "pan_device": int(view.pan_device),
        "dragging": bool(view.dragging), "pin_count": _count(), "fixture": true,
        "simulated_input": true, "physical_controller": false}
    sample.merge(details)
    input_samples.append(sample)

func _navigation_with_pins() -> void:
    # Reuse the modern actual-World input regression in both presentations.
    # These are synthetic keyboard/joypad events and bounded tick samples;
    # they do not claim physical-controller feel or natural exploration.
    # Existing atlas reads initialize missing per-region survey journals.
    # Warm both presentations before asserting navigation has no side effects.
    for warm_world_view in [true, false]:
        level.world_map_view = warm_world_view
        level._refresh_map_overlay()
    var source_flags: Dictionary = level.story_flags.duplicate(true)
    var source_state: Dictionary = level.world_state.data
    var source_value: Dictionary = source_state.duplicate(true)
    var source_disk := FileAccess.get_file_as_bytes(SAVE)
    var source_backup := FileAccess.get_file_as_bytes(SAVE + ".bak")
    var source_body: Vector2 = level.player.global_position
    var original_toolbar := _toolbar()
    var original_view: Control = level.survey_map_view
    var helper := NAVIGATION.new()
    for world_view in [false, true]:
        level.world_map_view = world_view
        level._refresh_map_overlay()
        var prefix := "world" if world_view else "region"
        _check(level.survey_map_view.tooltip_text.contains("右键") and level.survey_map_view.tooltip_text.contains("WASD") and level.survey_map_view.tooltip_text.contains("左摇杆") and level.survey_map_view.tooltip_text.contains("PgUp/PgDn") and level.survey_map_view.tooltip_text.contains("RB/LB") and level.survey_map_view.tooltip_text.contains("Home / Y"), prefix + ": refreshed pin tooltip preserves modern navigation help")
        var navigation_check := func(ok: bool, message: String):
            _check(ok, prefix + "-start pin navigation sequence: " + message)
            _sample(prefix + "-start navigation", {"assertion": message, "passed": ok})
        await helper.run(self, level, navigation_check)
        # The shared helper intentionally reopens the regional map, then exits
        # in atlas mode. Restore this requested presentation explicitly before
        # timing or projection claims; never label its reopened region as atlas.
        level.world_map_view = world_view
        level._refresh_map_overlay()
        var camera: Control = level.survey_map_view
        var expected_view := 1 if world_view else 0
        var expected_title := "世界地图" if world_view else String(level.config.get("chapter_name", "区域地图"))
        _check(level.world_map_view == world_view and camera.view == expected_view and level.map_panel.get_node("SurveyMapTitle").text == expected_title, prefix + ": requested presentation, camera view and title are explicitly restored after close/reopen helper")
        camera.set_process(false)
        for rate in [30, 60, 120]:
            camera.reset()
            camera.magnify(4.0)
            helper.key(KEY_D)
            var before_pan: Vector2 = camera.content.position
            for tick in rate: camera._process(1.0 / rate)
            var pan_ok: bool = level.world_map_view == world_view and camera.view == expected_view and level.map_panel.get_node("SurveyMapTitle").text == expected_title and is_equal_approx(before_pan.x - camera.content.position.x, camera.PAN_SPEED)
            _check(pan_ok, prefix + ": actual requested view pans by elapsed seconds at %d Hz" % rate)
            _sample(prefix + " explicit rate sample", {"rate_hz": rate, "seconds": 1.0, "before_pan": [before_pan.x, before_pan.y], "passed": pan_ok})
            helper.key(KEY_D, false)
        camera.reset()
        camera.set_process(true)
        _check(level.story_flags == source_flags and level.player.global_position == source_body and is_same(level.world_state.data, source_state) and level.world_state.data == source_value and FileAccess.get_file_as_bytes(SAVE) == source_disk and FileAccess.get_file_as_bytes(SAVE + ".bak") == source_backup, prefix + ": modern navigation preserves pins, checkpoint identity/value, live state and both save files")
        _check(_toolbar() == original_toolbar and level.survey_map_view == original_view and _count() == 2, prefix + ": close/reopen and view reset retain the same live pin control owners")
        for record in _records():
            var marker: Label = level.map_draw_root.get_node_or_null("PlayerMapPin_" + str(record.id))
            _check(marker != null and (marker.get_meta("map_anchor") as Vector2).distance_to(UI.project(level, record.region_id, Vector2(record.position[0], record.position[1]))) < 0.01 and (marker.position + Vector2(8, 12)).distance_to(marker.get_meta("map_anchor")) < 64.0, prefix + ": navigation redraw preserves projected marker %d" % int(record.id))
    level.world_map_view = false
    level._refresh_map_overlay()
    _sample("regional_view_restored_after_navigation")

func _capture() -> void:
    DirAccess.make_dir_recursive_absolute(capture_output)
    var layer := CanvasLayer.new()
    layer.layer = 110
    root.add_child(layer)
    var label := Label.new()
    label.position = Vector2(250, 3)
    label.text = "SHOWCASE | CHARTED MAP FIXTURE / PAUSED ACTORS / PLAYER PINS"
    label.add_theme_font_size_override("font_size", 13)
    layer.add_child(label)
    var rows := []
    for name in ["region", "world", "region_zoom4"]:
        level.world_map_view = name == "world"
        level._refresh_map_overlay()
        if name == "region_zoom4":
            level.survey_map_view.magnify(4.0, UI.project(level, String(level.config.id), level.player.global_position))
        await _frames(5)
        await RenderingServer.frame_post_draw
        var path := capture_output.path_join(name + ".webp")
        var image := root.get_texture().get_image()
        _check(image.get_size() == Vector2i(1280, 720) and image.save_webp(path, true, 0.88) == OK, "optional actual GL " + name + " screenshot writes")
        rows.append({"file": name + ".webp", "sha256": FileAccess.get_sha256(path), "fixture": true, "frame_post_draw": true,
            "zoom": level.survey_map_view.zoom, "toolbar_msdf": _toolbar().get_node("PinKind").get_theme_font("font").multichannel_signed_distance_field,
            "content_msdf": level.map_draw_root.get_theme_font("font").multichannel_signed_distance_field})
    var hashes := {}
    for file in ["main_level.gd", "survey_map_view.gd", "map_player_pins.gd", "map_player_pins_runtime.gd", "map_player_pins_validation.gd", "survey_navigation_validation.gd", "world_state.gd"]: hashes[file] = FileAccess.get_sha256("res://scripts/" + file)
    var handle := FileAccess.open(capture_output.path_join("manifest.json"), FileAccess.WRITE)
    handle.store_string(JSON.stringify({"sources_sha256": hashes, "screenshots": rows, "region": String(level.config.id), "input_samples": input_samples, "check_results_at_capture": check_results, "fixture": true, "natural_exploration": false, "physical_controller": false}, "  "))
    handle.close()
    layer.free()

func _tab_map() -> void:
    for held in [true, false]:
        var event := InputEventKey.new()
        event.keycode = KEY_TAB
        event.physical_keycode = KEY_TAB
        event.pressed = held
        Input.parse_input_event(event)
        await _frames()
