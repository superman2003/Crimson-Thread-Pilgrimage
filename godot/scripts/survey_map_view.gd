extends Control
## Camera only transforms the presentation; the cartography frame never moves.
const MARKER_CRAFT := preload("res://scripts/map_marker_craft.gd")
signal secondary_pressed(content_position: Vector2)
var content: Control
var marker_overlay: Control
var zoom := 1.0
var dragging := false
var view := -1
const PAN_SPEED := 560.0
var keyboard_pan := Vector2.ZERO
var pan_keys: Dictionary = {}
var stick_pan := Vector2.ZERO
var pan_device := -1
var view_memory: Dictionary = {}
var previous_size := Vector2.ZERO
const MAX_REMEMBERED_VIEWS := 8
func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    tooltip_text = "WASD / 左摇杆 平移 · PgUp/PgDn / RB/LB 缩放 · Home / Y 复位"
    visibility_changed.connect(_on_visibility_changed)
    Input.joy_connection_changed.connect(_controller_changed)
    resized.connect(_resize_view)
    child_entered_tree.connect(_on_view_child_entered)
    previous_size=size
    marker_overlay = MARKER_CRAFT.ensure_overlay(self)
    if is_instance_valid(content) and is_instance_valid(marker_overlay):
        marker_overlay.bind_content(content)

func _on_visibility_changed() -> void:
    _cancel_navigation()
    if not is_instance_valid(marker_overlay):
        return
    if not is_visible_in_tree():
        marker_overlay.freeze_motion()
    else:
        sync_marker_craft()

func _on_view_child_entered(child: Node) -> void:
    if child != marker_overlay:
        call_deferred("_raise_marker_overlay")

func _raise_marker_overlay() -> void:
    if not is_instance_valid(marker_overlay) or marker_overlay.get_parent() != self:
        return
    if marker_overlay.size != size:
        marker_overlay.size = size
    if is_instance_valid(content):
        marker_overlay.bind_content(content)
    var last_idx := get_child_count() - 1
    if last_idx >= 0 and marker_overlay.get_index() != last_idx:
        move_child(marker_overlay, last_idx)

func sync_marker_craft(level_hint: Node = null) -> void:
    if not is_instance_valid(marker_overlay):
        marker_overlay = MARKER_CRAFT.ensure_overlay(self)
    if not is_instance_valid(marker_overlay):
        return
    _raise_marker_overlay()
    marker_overlay.sync_from_view(level_hint, true)

func _redraw_marker_overlay() -> void:
    if not is_instance_valid(marker_overlay):
        return
    if marker_overlay.size != size:
        marker_overlay.size = size
    marker_overlay.queue_redraw()
func reset() -> void:
    _cancel_navigation()
    zoom = 1.0
    view_memory.erase(view)
    if not is_instance_valid(content):return
    content.scale = Vector2.ONE
    content.position = Vector2.ZERO
    _redraw_marker_overlay()
func set_view(next: int) -> void:
    if next != view:
        remember_view()
        view = next
        _cancel_navigation()
        restore_view()
        sync_marker_craft()

func remember_view() -> void:
    if view<0 or not is_instance_valid(content) or content.size.x<=0.0 or content.size.y<=0.0:return
    var center: Vector2=(size*0.5-content.position)/zoom/content.size
    if not center.is_finite():return
    view_memory.erase(view)
    view_memory[view]={"zoom":zoom,"center":center.clamp(Vector2.ZERO,Vector2.ONE)}
    while view_memory.size()>MAX_REMEMBERED_VIEWS:view_memory.erase(view_memory.keys()[0])

func restore_view() -> void:
    if not is_instance_valid(content):return
    var saved: Dictionary=view_memory.get(view,{})
    zoom=clampf(float(saved.get("zoom",1.0)),1.0,4.0)
    content.scale=Vector2.ONE*zoom
    var center: Vector2=saved.get("center",Vector2(0.5,0.5))
    content.position=size*0.5-center*content.size*zoom
    clamp_pan()
    _redraw_marker_overlay()

func _resize_view() -> void:
    if is_instance_valid(marker_overlay):
        marker_overlay.size = size
    if not is_instance_valid(content):previous_size=size;return
    var center: Vector2=(previous_size*0.5-content.position)/zoom
    content.position=size*0.5-center*zoom
    previous_size=size
    clamp_pan()
    _redraw_marker_overlay()

func navigation_available() -> bool:
    if not is_visible_in_tree() or not is_instance_valid(content):return false
    var window:=get_window()
    if window!=null:
        for child in window.find_children("*","Window",true,false):
            if child is Window and child.visible and child.exclusive:return false
    var focused:=get_viewport().gui_get_focus_owner()
    return not (focused is LineEdit or focused is TextEdit)
func magnify(factor: float, anchor: Vector2 = Vector2.INF) -> void:
    if not is_instance_valid(content) or not is_finite(factor) or factor <= 0.0: return
    if not anchor.is_finite(): anchor = size * 0.5
    var next := clampf(zoom * factor, 1.0, 4.0)
    content.position = anchor - (anchor - content.position) * (next / zoom)
    zoom = next
    content.scale = Vector2.ONE * zoom
    clamp_pan()
    _redraw_marker_overlay()
func clamp_pan() -> void:
    if not is_instance_valid(content):return
    var before := content.position
    var extent:=content.size*zoom
    var low:=(size-extent).min(Vector2.ZERO)
    var high:=(size-extent).max(Vector2.ZERO)*0.5
    content.position=content.position.clamp(low,high)
    if content.position != before:
        _redraw_marker_overlay()

func center_on(point: Vector2, minimum_zoom: float=2.0) -> bool:
    if content==null or not point.is_finite() or not is_finite(minimum_zoom) or minimum_zoom<1.0 or minimum_zoom>4.0:return false
    if not Rect2(Vector2.ZERO,content.size).has_point(point):return false
    _cancel_navigation()
    zoom=maxf(zoom,minimum_zoom)
    content.scale=Vector2.ONE*zoom
    content.position=size*0.5-point*zoom
    clamp_pan()
    _redraw_marker_overlay()
    return true
## Fit a public group into the same fixed paper coordinates used by markers.
## Invalid input must leave camera/navigation state unchanged.
func frame_bounds(bounds: Rect2, padding: float = 36.0) -> bool:
    if not is_instance_valid(content) or not is_finite(padding) or padding<0:
        return false
    if not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.x<=0 or bounds.size.y<=0:
        return false
    if not size.is_finite() or not content.size.is_finite() or content.size.x<=0 or content.size.y<=0:
        return false
    if not Rect2(Vector2.ZERO,content.size).encloses(bounds):
        return false
    var available := size-Vector2.ONE*padding*2
    if available.x<=0 or available.y<=0:
        return false
    var fit := minf(available.x/bounds.size.x,available.y/bounds.size.y)
    if not is_finite(fit) or fit<=0:
        return false
    _cancel_navigation()
    zoom=clampf(fit,1.0,4.0)
    content.scale=Vector2.ONE*zoom
    content.position=size*0.5-bounds.get_center()*zoom
    clamp_pan()
    _redraw_marker_overlay()
    return true

func _gui_input(event: InputEvent) -> void:
    if not navigation_available():_cancel_navigation();return
    if event is InputEventMagnifyGesture:
        magnify(event.factor,event.position)
        accept_event()
    elif event is InputEventPanGesture:
        if event.delta.is_finite():
            var before := content.position
            content.position-=event.delta*24.0
            clamp_pan()
            if content.position != before:
                _redraw_marker_overlay()
        accept_event()
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            magnify(1.25, event.position)
            accept_event()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            magnify(0.8, event.position)
            accept_event()
        elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
            if not dragging and Rect2(Vector2.ZERO, size).has_point(event.position):
                secondary_pressed.emit((event.position - content.position) / zoom)
            accept_event()
        elif event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed
            accept_event()
    elif event is InputEventMouseMotion and dragging and zoom > 1.0:
        var before := content.position
        content.position += event.relative
        clamp_pan()
        if content.position != before:
            _redraw_marker_overlay()
        accept_event()
func _cancel_navigation() -> void:
    dragging = false
    keyboard_pan = Vector2.ZERO
    stick_pan = Vector2.ZERO
    pan_device = -1
    pan_keys.clear()

func _controller_changed(device: int, connected: bool) -> void:
    if not connected and device == pan_device:
        stick_pan = Vector2.ZERO
        pan_device = -1

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _cancel_navigation()

func _process(delta: float) -> void:
    if not navigation_available():
        _cancel_navigation()
        if is_instance_valid(marker_overlay):
            marker_overlay.freeze_motion()
        return
    if is_instance_valid(marker_overlay):
        if marker_overlay.size != size:
            marker_overlay.size = size
        var last_idx := get_child_count() - 1
        if last_idx >= 0 and marker_overlay.get_index() != last_idx:
            move_child(marker_overlay, last_idx)
        marker_overlay.step_motion(delta)
    if zoom <= 1.0 or not is_finite(delta) or delta<=0.0:return
    var direction := (keyboard_pan + stick_pan).limit_length()
    var before := content.position
    content.position -= direction * PAN_SPEED * delta
    clamp_pan()
    if content.position != before:
        _redraw_marker_overlay()

static func _action_matches_key(action: String, event: InputEventKey, code: int) -> bool:
    if not InputMap.has_action(action):
        return false
    if event.is_action(action):
        return true
    for bound in InputMap.action_get_events(action):
        if bound is InputEventKey:
            var bound_code: int = bound.physical_keycode if bound.physical_keycode != 0 else bound.keycode
            if bound_code == code and bound_code != 0:
                return true
    return false

func _pan_slot(event: InputEventKey, code: int) -> String:
    if not (code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_TAB]):
        if _action_matches_key("aim_up", event, code): return "up"
        if _action_matches_key("aim_down", event, code): return "down"
        if _action_matches_key("move_left", event, code): return "left"
        if _action_matches_key("move_right", event, code): return "right"
    match code:
        KEY_W: return "up"
        KEY_S: return "down"
        KEY_A: return "left"
        KEY_D: return "right"
    return ""

func _recompute_keyboard_pan() -> void:
    var active := pan_keys.values()
    keyboard_pan = Vector2(
        (1.0 if active.has("right") else 0.0) - (1.0 if active.has("left") else 0.0),
        (1.0 if active.has("down") else 0.0) - (1.0 if active.has("up") else 0.0)
    )

func _input(event: InputEvent) -> void:
    # Release beyond the clipped viewport must also end a drag.
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
        dragging = false

    if not navigation_available():_cancel_navigation();return
    if event is InputEventKey:
        var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
        var slot := _pan_slot(event, code)
        if not slot.is_empty() or (not event.pressed and pan_keys.has(code)):
            if not event.echo:
                if event.pressed:
                    pan_keys[code] = slot
                else:
                    pan_keys.erase(code)
                _recompute_keyboard_pan()
            get_viewport().set_input_as_handled()
        elif event.pressed and not event.echo and code in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME]:
            if code == KEY_HOME: reset()
            else: magnify(1.25 if code == KEY_PAGEUP else 0.8)
            get_viewport().set_input_as_handled()
    elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_Y]:
        if event.button_index == JOY_BUTTON_Y: reset()
        else: magnify(1.25 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0.8)
        get_viewport().set_input_as_handled()
    elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y] and is_finite(event.axis_value):
        if pan_device != event.device:
            if absf(event.axis_value) <= 0.25: return
            stick_pan = Vector2.ZERO
            pan_device = event.device
        var value := signf(event.axis_value) * (absf(event.axis_value)-0.25)/0.75 if absf(event.axis_value)>0.25 else 0.0
        if event.axis == JOY_AXIS_LEFT_X: stick_pan.x = value
        else: stick_pan.y = value
        get_viewport().set_input_as_handled()
