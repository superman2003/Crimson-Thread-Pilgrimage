extends RefCounted
## Session-owned framing and limits. Never changes player/world coordinates.
const LOOK_DELAY := 0.35
const LOOK_DISTANCE := 150.0
const NEUTRAL_HEIGHT := 55.0
const FLOOR_REBASE_DISTANCE := 12.0
const OFFSET_RESPONSE := 5.0
const FOLLOW_RESPONSE := 6.0
const LOOK_X_HOLD_TIME := 0.14
const LOOK_X_DEADZONE := 32.0
const LOOK_X_WALK_MAX := 15.5
const LOOK_X_DASH_MAX := 34.0
const LOOK_X_SPEED_THRESHOLD := 40.0
const LOOK_X_DASH_SPEED := 480.0
const LOOK_X_RESPONSE := 4.5
const LOOK_X_DASH_RESPONSE := 8.0
const LOOK_X_RETURN_RESPONSE := 6.0
const DUAL_FOCUS_MAX_X := 96.0
const DUAL_FOCUS_MAX_Y := 36.0
const DUAL_FOCUS_RESPONSE := 4.5
const DUAL_FOCUS_MAX_SPEED := 260.0
const BOSS_ARENA_LOOK_X_SCALE := 0.45
const BOSS_ARENA_COMBINED_MAX_X := 104.0
# World-space center, separate from the Camera2D's inherited player transform.
# A jump inside the safe band must not move this target at all.
var follow_ready := false
var follow_center_y := 0.0
var follow_smoothed_y := 0.0
var follow_floor_y := 0.0
var follow_observation := 0.0
var follow_look_x := 0.0
var follow_look_x_dir := 0
var follow_look_x_hold := 0.0
var follow_look_x_travel := 0.0
var follow_look_x_origin_x := 0.0
var follow_dual_focus := Vector2.ZERO
var follow_was_airborne := false
var follow_vertical_travel := false
var follow_vertical_direction := 0
var region_bounds := Rect2()
var locks: Dictionary = {}
var active_lock := ""
var look_direction := 0
var look_timer := 0.0
var look_offset := 0.0

func clear_look() -> void:
    look_direction = 0
    look_timer = 0.0
    look_offset = 0.0

func reset_horizontal_look(origin_x: float = 0.0) -> void:
    follow_look_x = 0.0
    follow_look_x_dir = 0
    follow_look_x_hold = 0.0
    follow_look_x_travel = 0.0
    follow_look_x_origin_x = origin_x
    follow_dual_focus = Vector2.ZERO

func configure(camera: Camera2D, bounds: Rect2) -> bool:
    if not is_instance_valid(camera) or not _valid_bounds(bounds):
        return false
    locks.clear()
    active_lock = ""
    clear_look()
    reset_horizontal_look(0.0)
    follow_ready = false
    region_bounds = bounds
    camera.drag_horizontal_enabled = false
    apply_limits(camera)
    return true

func push_lock(id: String, bounds: Rect2, priority: int = 0, prevent_up: bool = false, prevent_down: bool = false, follow_horizontal: bool = false) -> bool:
    if id.is_empty() or not _valid_bounds(bounds):
        return false
    if _valid_bounds(region_bounds) and not region_bounds.intersects(bounds):
        return false
    locks[id] = {"bounds": bounds, "priority": priority, "prevent_up": prevent_up, "prevent_down": prevent_down, "follow_horizontal": follow_horizontal}
    var selected := _select_lock()
    if (look_direction < 0 and bool(selected.get("prevent_up", false))) or (look_direction > 0 and bool(selected.get("prevent_down", false))):
        clear_look()
    return true

func remove_lock(id: String) -> void:
    locks.erase(id)

func _valid_bounds(bounds: Rect2) -> bool:
    return bounds.position.is_finite() and bounds.size.is_finite() and bounds.end.is_finite() and bounds.size.x > 0.0 and bounds.size.y > 0.0

func _select_lock() -> Dictionary:
    active_lock = ""
    var priority := -2147483648
    # Lexical tie-break keeps overlapping event locks independent of insertion order.
    var ids := locks.keys()
    ids.sort()
    for id in ids:
        var candidate: Dictionary = locks[id]
        if active_lock.is_empty() or int(candidate.priority) > priority:
            active_lock = String(id)
            priority = int(candidate.priority)
    return locks[active_lock] if not active_lock.is_empty() else {}

func effective_bounds(camera: Camera2D, selected: Dictionary) -> Rect2:
    if not is_instance_valid(camera) or not camera.is_inside_tree() or not camera.zoom.is_finite() or not _valid_bounds(region_bounds):
        return Rect2()
    var bounds: Rect2 = selected.get("bounds", region_bounds)
    bounds = bounds.intersection(region_bounds)
    if not _valid_bounds(bounds):
        return region_bounds
    var view_size := camera.get_viewport_rect().size / camera.zoom.abs().max(Vector2(0.01, 0.01))
    # A small arena cannot contain a whole viewport. Center it inside the region,
    # without changing zoom or reversing the legal limits.
    var size := bounds.size.max(view_size).min(region_bounds.size)
    var origin := bounds.get_center() - size * 0.5
    origin.x = clampf(origin.x, region_bounds.position.x, region_bounds.end.x - size.x)
    origin.y = clampf(origin.y, region_bounds.position.y, region_bounds.end.y - size.y)
    if selected.is_empty() or bool(selected.get("follow_horizontal", false)):
        origin.x = region_bounds.position.x - view_size.x * 0.5
        size.x = region_bounds.size.x + view_size.x
    return Rect2(origin, size)

func apply_limits(camera: Camera2D) -> Dictionary:
    var selected := _select_lock()
    var bounds := effective_bounds(camera, selected)
    if not _valid_bounds(bounds):
        return selected
    camera.limit_left = floori(bounds.position.x)
    camera.limit_top = floori(bounds.position.y)
    camera.limit_right = ceili(bounds.end.x)
    camera.limit_bottom = ceili(bounds.end.y)
    return selected

func update(camera: Camera2D, delta: float, requested_direction: int, eligible: bool, strength: float, delay: float = LOOK_DELAY) -> float:
    var selected := apply_limits(camera)
    delay = clampf(delay,0.15,1.0) if is_finite(delay) else LOOK_DELAY
    delta = maxf(0.0, delta) if is_finite(delta) else 0.0
    strength = clampf(strength, 0.0, 1.0) if is_finite(strength) else 0.0
    requested_direction = clampi(requested_direction, -1, 1)
    var allowed := eligible and strength > 0.0
    if requested_direction < 0 and bool(selected.get("prevent_up", false)):
        allowed = false
    if requested_direction > 0 and bool(selected.get("prevent_down", false)):
        allowed = false
    var direction := requested_direction if allowed else 0
    if direction == 0:
        look_direction = 0
        look_timer = 0.0
    elif direction != look_direction:
        look_direction = direction
        look_timer = delta
    else:
        look_timer = minf(delay, look_timer + delta)
    var target := float(direction) * LOOK_DISTANCE * strength if direction != 0 and look_timer >= delay else 0.0
    # Player camera already eases this target; avoid a second observation filter.
    look_offset = target
    return look_offset


func reset_follow(point: Vector2) -> void:
    if not point.is_finite():return
    # Arrival/respawn owns the intentional cut. Ordinary room switches retain
    # this baseline and the existing eased room limits, without resetting scroll.
    follow_ready = true
    follow_center_y = point.y - NEUTRAL_HEIGHT
    follow_smoothed_y = follow_center_y
    follow_floor_y = point.y
    follow_observation = 0.0
    follow_was_airborne = false
    follow_vertical_travel = false
    follow_vertical_direction = 0
    reset_horizontal_look(point.x)


func follow_position(camera: Camera2D, point: Vector2, motion: Vector2, grounded: bool, delta: float, strength: float, observation: float, dual_focus: Vector2 = Vector2.ZERO) -> Vector2:
    if not is_instance_valid(camera):return Vector2(0, -NEUTRAL_HEIGHT)
    if not point.is_finite() or not camera.is_inside_tree():
        return camera.position if camera.position.is_finite() else Vector2(0, -NEUTRAL_HEIGHT)
    # One invalid sample must not contaminate the persistent follow baseline.
    if not motion.is_finite():motion = Vector2.ZERO
    delta = maxf(delta, 0.0) if is_finite(delta) else 0.0
    strength = clampf(strength, 0.0, 1.0) if is_finite(strength) else 0.0
    observation = clampf(observation, -LOOK_DISTANCE, LOOK_DISTANCE) if is_finite(observation) else 0.0
    if not dual_focus.is_finite() or strength <= 0.0:
        dual_focus = Vector2.ZERO
    else:
        dual_focus = Vector2(
            clampf(dual_focus.x, -DUAL_FOCUS_MAX_X * strength, DUAL_FOCUS_MAX_X * strength),
            clampf(dual_focus.y, -DUAL_FOCUS_MAX_Y * strength, DUAL_FOCUS_MAX_Y * strength)
        )
    if not follow_ready:
        reset_follow(point)
    var weight := 1.0 - exp(-maxf(delta, 0.0) * OFFSET_RESPONSE)
    if strength <= 0.0:
        reset_horizontal_look(point.x)
    else:
        var in_boss_arena := active_lock == "boss_arena"
        var look_scale := BOSS_ARENA_LOOK_X_SCALE if in_boss_arena else 1.0
        var speed_x := absf(motion.x)
        var move_dir := 0 if speed_x < LOOK_X_SPEED_THRESHOLD else (-1 if motion.x < 0.0 else 1)
        var dashing := speed_x >= LOOK_X_DASH_SPEED
        var target_look_x := 0.0
        if move_dir == 0:
            follow_look_x_dir = 0
            follow_look_x_hold = 0.0
            follow_look_x_travel = 0.0
            follow_look_x_origin_x = point.x
        elif move_dir != follow_look_x_dir:
            follow_look_x_dir = move_dir
            follow_look_x_hold = delta
            follow_look_x_origin_x = point.x
            follow_look_x_travel = speed_x * delta
            if follow_look_x_hold >= LOOK_X_HOLD_TIME or follow_look_x_travel >= LOOK_X_DEADZONE:
                var lead := LOOK_X_DASH_MAX if dashing else LOOK_X_WALK_MAX * clampf(speed_x / 285.0, 0.0, 1.0)
                target_look_x = float(move_dir) * lead * look_scale * strength
        else:
            follow_look_x_hold += delta
            follow_look_x_travel = maxf(follow_look_x_travel + speed_x * delta, absf(point.x - follow_look_x_origin_x))
            if follow_look_x_hold >= LOOK_X_HOLD_TIME or follow_look_x_travel >= LOOK_X_DEADZONE:
                var lead := LOOK_X_DASH_MAX if dashing else LOOK_X_WALK_MAX * clampf(speed_x / 285.0, 0.0, 1.0)
                target_look_x = float(move_dir) * lead * look_scale * strength
        var look_rate := LOOK_X_DASH_RESPONSE if dashing else (LOOK_X_RESPONSE if absf(target_look_x) > absf(follow_look_x) else LOOK_X_RETURN_RESPONSE)
        follow_look_x = lerpf(follow_look_x, target_look_x, 1.0 - exp(-delta * look_rate))
        follow_look_x = clampf(follow_look_x, -LOOK_X_DASH_MAX * look_scale * strength, LOOK_X_DASH_MAX * look_scale * strength)
        if is_zero_approx(target_look_x) and absf(follow_look_x) < 0.01:
            follow_look_x = 0.0
        var desired_dual := follow_dual_focus.lerp(dual_focus, 1.0 - exp(-delta * DUAL_FOCUS_RESPONSE))
        follow_dual_focus = follow_dual_focus.move_toward(desired_dual, DUAL_FOCUS_MAX_SPEED * strength * delta)
        if dual_focus == Vector2.ZERO and follow_dual_focus.length_squared() < 0.0001:
            follow_dual_focus = Vector2.ZERO
    var lag_x := maxf(0.0, 1.0 / maxf(camera.position_smoothing_speed, 0.01) - delta) if camera.position_smoothing_enabled else 0.0
    var combined_lead_x := follow_look_x + follow_dual_focus.x
    if active_lock == "boss_arena":
        combined_lead_x = clampf(combined_lead_x, -BOSS_ARENA_COMBINED_MAX_X * strength, BOSS_ARENA_COMBINED_MAX_X * strength)
    var horizontal := motion.x * lag_x + combined_lead_x
    follow_observation = lerpf(follow_observation, observation, weight)
    if grounded:
        # Reframe a new platform layer, but ignore tiny floor-contact corrections.
        # Landing after genuine vertical travel also restores neutral framing.
        if absf(point.y - follow_floor_y) > FLOOR_REBASE_DISTANCE or (follow_was_airborne and follow_vertical_travel):
            follow_floor_y = point.y
            follow_center_y = point.y - NEUTRAL_HEIGHT
        follow_vertical_travel = false
        follow_vertical_direction = 0
    else:
        var half_height := camera.get_viewport_rect().size.y / maxf(absf(camera.zoom.y), 0.01) * 0.5
        # At 720p / 1.25 zoom, the ordinary 136px jump stays entirely inside
        # this band. Small viewports release earlier to keep head/feet visible.
        var upper_band := minf(160.0, maxf(24.0, half_height - 112.0))
        var lower_band := minf(100.0, maxf(24.0, half_height - 128.0))
        # Camera2D still provides its original world-position smoothing. Only
        # after leaving the safe band, compensate its lag so a fast shaft fall
        # reveals the landing route instead of letting the feet leave the view.
        # This safety follow remains active when optional lookahead is disabled.
        var lag := 1.0 / maxf(camera.position_smoothing_speed, 0.01) if camera.position_smoothing_enabled else 1.0 / FOLLOW_RESPONSE
        if motion.y < 0.0 and point.y < follow_center_y - upper_band:
            follow_vertical_direction = -1
            follow_vertical_travel = true
        elif motion.y > 0.0 and point.y > follow_center_y + lower_band:
            follow_vertical_direction = 1
            follow_vertical_travel = true
        # Once a shaft traversal begins, continue its motion each frame instead
        # of repeatedly crossing a threshold and moving in visible stair steps.
        # Prediction must also retract when a wall, ceiling or air action slows
        # the body. A one-way min/max would retain obsolete high-speed lead and
        # let the still-smoothed screen move away from the stopped player.
        if follow_vertical_direction < 0 and motion.y <= 0.0:
            follow_center_y = point.y + upper_band + motion.y * lag
        elif follow_vertical_direction > 0 and motion.y >= 0.0:
            follow_center_y = point.y - lower_band + motion.y * lag
    follow_was_airborne = not grounded
    # Compensate inherited Y immediately; lerping this local offset would feed
    # the jump back into the camera. Observation retains its eased response.
    # Authored room/Boss bounds and FeelKit offsets remain Camera2D-owned.
    var target_y := follow_center_y + follow_observation + follow_dual_focus.y
    if not camera.position_smoothing_enabled:
        # The production camera and body share render interpolation. Smooth Y
        # once here; native Camera2D smoothing can update on transform changes.
        follow_smoothed_y = lerpf(follow_smoothed_y, follow_center_y, 1.0 - exp(-delta * FOLLOW_RESPONSE))
        var half_height := camera.get_viewport_rect().size.y / maxf(absf(camera.zoom.y), 0.01) * 0.5
        follow_smoothed_y = clampf(follow_smoothed_y, point.y - maxf(24.0, half_height - 80.0), point.y + maxf(0.0, half_height - 116.0))
        target_y = clampf(follow_smoothed_y + follow_observation + follow_dual_focus.y, point.y - maxf(24.0, half_height - 80.0), point.y + maxf(0.0, half_height - 116.0))
    return Vector2(horizontal, target_y - point.y)
