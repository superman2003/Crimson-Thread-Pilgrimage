extends SceneTree
## Production Player acceptance + real helper transforms + simulated hardware.
## This validates routing/timing contracts; it cannot assess physical pad feel.
const MELEE := preload("res://scripts/player_melee_feedback.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")

class RecordingFeel extends "res://scripts/feel_kit.gd":
    var devices: Array[int] = [3, 7]
    var starts: Array[Dictionary] = []
    var stops: Array[int] = []
    var stop_requests: Array[float] = []
    var clock_usec := 1000000
    func _joy_devices() -> Array[int]:
        return devices
    func _send_joy_vibration(device: int, weak: float, strong: float, duration: float) -> void:
        starts.append({"device":device, "weak":weak, "strong":strong, "duration":duration})
    func _stop_joy_vibration(device: int) -> void:
        stops.append(device)
    func _now_usec() -> int:
        return clock_usec
    func hitstop(ms: float, _time_scale: float = 0.05) -> void:
        stop_requests.append(ms)

class ProbePlayer extends "res://scripts/player_controller.gd":
    func _play_sfx(_key: String, _volume: float = -5.0, _pitch: float = 1.0, _voice_key: String = "", _priority: int = 1) -> void:
        pass

class HitTarget extends Node2D:
    var hp := 20
    var accepts := true
    var hit_calls := 0
    func take_hit(amount: int, _hit_direction: int) -> void:
        hit_calls += 1
        if accepts:
            hp -= amount
    func get_hurtbox_rect() -> Rect2:
        return Rect2(global_position - Vector2(20, 30), Vector2(40, 60))

class BellReceiver extends HitTarget:
    var is_boss := false
    var combat_visuals_paused := false
    func contact_visual_call_serial() -> int:
        return int(get_meta(CONTACT_ART.CALL_META,0))
    func take_hit(amount: int, hit_direction: int) -> void:
        var serial := CONTACT_ART.begin_receiver_call(self)
        if accepts:
            CONTACT_ART.receiver_hit(self, hit_direction, serial)
        super.take_hit(amount, hit_direction)


var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run_device_selection" if OS.get_cmdline_user_args().has("--device-selection-only") else "_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        push_error(label)

func _joy_press(feel: RecordingFeel, device: int = 7) -> void:
    var event := InputEventJoypadButton.new()
    event.device = device
    event.button_index = JOY_BUTTON_X
    event.pressed = true
    feel._input(event)

func _new_frame(feel: RecordingFeel) -> void:
    # The recorded backend is driven explicitly; keep engine ticks independent.
    await physics_frame
    feel.clock_usec += 17000

func _axis_event(feel: RecordingFeel, axis: JoyAxis, value: float, device: int = 3) -> void:
    var event := InputEventJoypadMotion.new()
    event.device = device
    event.axis = axis
    event.axis_value = value
    feel._input(event)

func _check_device_selection() -> void:
    var feel := RecordingFeel.new()
    root.add_child(feel)
    feel.set_process(false)
    feel.set_process_input(false)
    var key := InputEventKey.new()
    key.keycode = KEY_J
    key.physical_keycode = KEY_J
    key.pressed = true
    feel._input(key)
    for axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
        var previous_starts := feel.starts.size()
        _axis_event(feel, axis, -1.0)
        feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
        _check(feel._active_joy_device == -1 and feel.starts.size() == previous_starts,
            "Resting negative trigger after keyboard input cannot select a controller: %d" % axis)
        # Isolate each negative input from any preceding failure.
        feel._input(key)
    for value in [NAN, INF, -INF]:
        _axis_event(feel, JOY_AXIS_LEFT_X, value)
        _check(feel._active_joy_device == -1, "Non-finite stick input cannot select a controller: %s" % value)
        feel._input(key)

    # A held key predates the deliberate controller action. Its later OS repeat
    # is not a fresh choice to leave the controller, and must not stop its pulse.
    _joy_press(feel, 7)
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    var starts_before := feel.starts.size()
    var stops_before := feel.stops.size()
    var deadline_before := feel._rumble_deadline_usec
    var echo := key.duplicate() as InputEventKey
    echo.echo = true
    feel._input(echo)
    _check(feel._active_joy_device == 7 and feel._rumble_device == 7,
        "Old keyboard repeat preserves the deliberately selected controller and active pulse")
    _check(feel.starts.size() == starts_before and feel.stops.size() == stops_before and feel._rumble_deadline_usec == deadline_before,
        "Keyboard echo neither restarts nor truncates the hardware pulse")
    var release := key.duplicate() as InputEventKey
    release.pressed = false
    feel._input(release)
    _check(feel._active_joy_device == 7 and feel._rumble_device == 7,
        "Releasing the old keyboard key does not steal controller feedback")
    for axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
        _joy_press(feel, 7)
        await _new_frame(feel)
        feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
        stops_before = feel.stops.size()
        _axis_event(feel, axis, -1.0, 3)
        _check(feel._active_joy_device == 7 and feel._rumble_device == 7 and feel.stops.size() == stops_before,
            "A second pad's resting trigger cannot steal or cancel the active pad: %d" % axis)
    starts_before = feel.starts.size()
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == starts_before + 1 and feel.starts.back().device == 7,
        "The next accepted hit still reaches the active pad after key echo and resting triggers")
    stops_before = feel.stops.size()
    feel._input(key)
    _check(feel._active_joy_device == -1 and feel._rumble_device == -1 and feel.stops.size() == stops_before + 1,
        "A genuine new keyboard press still stops the active pad immediately")

    for axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
        feel._input(key)
        _axis_event(feel, axis, 0.9, 3)
        await _new_frame(feel)
        starts_before = feel.starts.size()
        feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
        _check(feel._active_joy_device == 3 and feel.starts.size() == starts_before + 1 and feel.starts.back().device == 3,
            "A deliberate positive trigger still selects its controller and receives feedback: %d" % axis)
    _axis_event(feel, JOY_AXIS_LEFT_X, -0.9, 7)
    await _new_frame(feel)
    starts_before = feel.starts.size()
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel._active_joy_device == 7 and feel.starts.size() == starts_before + 1 and feel.starts.back().device == 7,
        "Intentional negative stick movement still selects its controller")
    var mouse := InputEventMouseButton.new()
    mouse.button_index = MOUSE_BUTTON_LEFT
    mouse.pressed = true
    stops_before = feel.stops.size()
    feel._input(mouse)
    _check(feel._active_joy_device == -1 and feel._rumble_device == -1 and feel.stops.size() == stops_before + 1,
        "A fresh mouse press still returns feedback to keyboard/mouse mode")
    feel.queue_free()
    await process_frame

func _run_device_selection() -> void:
    await _check_device_selection()
    print("PLAYER_MELEE_DEVICE_SELECTION checks=%d failures=%d hardware=simulated" % [checks, failures.size()])
    quit(0 if failures.is_empty() else 1)

func _run() -> void:
    await _check_device_selection()
    var arena := Node2D.new()
    arena.position = Vector2(50, 20)
    root.add_child(arena)
    var sprite := AnimatedSprite2D.new()
    sprite.sprite_frames = SpriteFrames.new()
    var image := Image.create(384, 384, false, Image.FORMAT_RGBA8)
    var texture := ImageTexture.create_from_image(image)
    for animation: StringName in MELEE.BLADE_ANCHORS:
        sprite.sprite_frames.add_animation(animation)
        for frame in range(MELEE.BLADE_ANCHORS[animation].size()):
            sprite.sprite_frames.add_frame(animation, texture)
    _check(MELEE.BLADE_ANCHORS.has(&"attack_1") and MELEE.BLADE_ANCHORS.has(&"run_attack") and MELEE.BLADE_ANCHORS.has(&"air_attack"), "Measured blade anchors load for the packaged melee poses")
    var measured_tip: Vector2 = MELEE.BLADE_ANCHORS[&"attack_1"][2][1] - MELEE.SOURCE_SIZE * 0.5
    sprite.animation = &"attack_1"
    sprite.frame = 2
    sprite.position = Vector2(0, -58.08)
    sprite.scale = Vector2.ONE * 0.66
    arena.add_child(sprite)
    var right := MELEE.blade_points(sprite, 2, arena)
    _check(right.size() == 2 and right[1].is_equal_approx(sprite.position + measured_tip * 0.66), "Trail tip uses the measured displayed weapon anchor")
    sprite.flip_h = true
    var left := MELEE.blade_points(sprite, 2, arena)
    _check(is_equal_approx(left[1].x, -right[1].x) and is_equal_approx(left[1].y, right[1].y), "Weapon anchors mirror with the actual sprite")
    sprite.offset = Vector2(3, -2)
    var offset_left := MELEE.blade_points(sprite, 2, arena)
    _check(offset_left[1].is_equal_approx(left[1] + sprite.offset * sprite.scale), "Sprite draw offset is not mirrored with its texture")
    sprite.offset = Vector2.ZERO
    sprite.flip_h = false
    var contact = MELEE.spawn_hit(arena, Vector2(100, 80), Vector2.LEFT, &"attack_1", {"flash_enabled":false})
    contact.set_process(false)
    _check(contact.global_position == Vector2(100, 80) and contact.length == 11.0 and contact.reduced_flash, "Contact is a compact world-anchored nick")
    contact._process(0.001)
    contact._process(0.066)
    _check(contact.is_queued_for_deletion(), "Contact mark cleans up without an expanding ring")
    var retired_contacts: Array[WeakRef] = []
    for first_delta in [0.053, 0.1]:
        var slow_contact = MELEE.spawn_hit(arena, Vector2(100, 80), Vector2.RIGHT, &"attack_1")
        slow_contact.set_process(false)
        slow_contact._process(first_delta)
        _check(slow_contact.sampled and slow_contact.age == 0.0 and not slow_contact.is_queued_for_deletion(), "Low-FPS contact has one first draw sample at its original opacity: %s" % first_delta)
        slow_contact._process(first_delta)
        _check(slow_contact.is_queued_for_deletion() == (first_delta >= MELEE.CONTACT_SECONDS), "Every later contact delta counts toward the 65 ms lifetime: %s" % first_delta)
        slow_contact._process(0.013)
        _check(slow_contact.is_queued_for_deletion(), "Low-FPS contact expires instead of renewing first-frame grace: %s" % first_delta)
        var final_age: float = slow_contact.age
        slow_contact._process(0.001)
        _check(slow_contact.age == final_age and slow_contact.is_queued_for_deletion(), "Retired contact cannot restart or resample: %s" % first_delta)
        retired_contacts.append(weakref(slow_contact))
    var cancelled_contact = MELEE.spawn_hit(arena, Vector2.ZERO, Vector2.RIGHT, &"attack_1")
    cancelled_contact.set_process(false)
    cancelled_contact.queue_free()
    cancelled_contact._process(0.1)
    _check(not cancelled_contact.sampled and cancelled_contact.is_queued_for_deletion(), "Explicit contact cancellation takes precedence over first-frame grace")
    retired_contacts.append(weakref(cancelled_contact))
    var invalid_contact = MELEE.spawn_hit(arena, Vector2.ZERO, Vector2.RIGHT, &"attack_1")
    invalid_contact.set_process(false)
    invalid_contact.length = 0.0
    invalid_contact._process(0.1)
    _check(not invalid_contact.sampled and invalid_contact.is_queued_for_deletion(), "Non-drawable contact cancels without waiting indefinitely")
    retired_contacts.append(weakref(invalid_contact))
    await process_frame
    await process_frame
    for reference in retired_contacts:
        _check(reference.get_ref() == null, "Expired/cancelled contact nodes are actually freed by the SceneTree")

    var feel := RecordingFeel.new()
    root.add_child(feel)
    feel.set_process(false)
    feel.set_process_input(false)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.is_empty(), "Connected controllers alone are not permission to vibrate all pads")
    var drift := InputEventJoypadMotion.new()
    drift.device = 3
    drift.axis_value = 0.1
    feel._input(drift)
    _check(feel._active_joy_device == -1, "Stick drift cannot steal the feedback device")
    _joy_press(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == 1 and feel.starts[0].device == 7, "Accepted hit routes to the latest active connected pad only")
    _check(is_equal_approx(feel.starts[0].weak, 0.17) and is_equal_approx(feel.starts[0].duration, 0.045), "Normal contact produces the bounded light pulse")
    feel.melee_rumble(&"attack_2", true, Vector2.RIGHT)
    _check(feel.starts.size() == 1, "Same-tick multi-target contact does not stack pulses")
    feel.set_accessibility({"vibration_enabled":false})
    _check(feel.stops == [7] and feel._rumble_device == -1, "Disabling stops the current pulse immediately")
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == 1, "Disabled setting rejects future pulses")
    feel.set_accessibility({"vibration_enabled":true, "vibration_strength":0.5})
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == 2 and is_equal_approx(feel.starts.back().weak, 0.085), "Strength scales both motors without increasing duration")
    feel.clock_usec += 46000
    feel._process(0.0001)
    _check(feel._rumble_device == -1, "Pulse expiry uses real time even during hitstop")
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    paused = true
    feel._process(0.001)
    _check(feel._rumble_device == -1, "Pausing stops any active hardware pulse")
    var before_pause := feel.starts.size()
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == before_pause, "Paused gameplay cannot start another pulse")
    paused = false
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    feel._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    _check(feel._rumble_device == -1 and feel._active_joy_device == -1, "Focus loss clears active feedback and controller selection")
    _joy_press(feel)
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    feel.devices = [3]
    feel._on_joy_connection_changed(7, false)
    var before_disconnect := feel.starts.size()
    await _new_frame(feel)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel._active_joy_device == -1 and feel._rumble_device == -1 and feel.starts.size() == before_disconnect, "Disconnected device is a safe no-op and does not redirect to another pad")
    _joy_press(feel, 3)
    var key := InputEventKey.new()
    key.pressed = true
    key.keycode = KEY_J
    feel._input(key)
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == before_disconnect, "Keyboard input does not buzz a connected idle controller")
    _joy_press(feel, 3)
    feel.set_accessibility({"vibration_strength":0.0})
    feel.melee_rumble(&"attack_1", false, Vector2.RIGHT)
    _check(feel.starts.size() == before_disconnect, "Zero strength is fully silent")
    feel.set_accessibility({"vibration_strength":5.0})
    _check(feel._vibration_strength == 1.0, "Out-of-range strength is clamped")
    feel.set_accessibility({"vibration_strength":NAN})
    _check(feel._vibration_strength == 1.0, "Non-finite strength cannot reach the hardware backend")
    for animation in [&"attack_1", &"attack_2", &"hook_throw"]:
        for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
            for killed in [false, true]:
                var pulse := RecordingFeel.melee_rumble_profile(animation, killed, direction)
                _check(pulse.x >= 0.0 and pulse.x <= 1.0 and pulse.y >= 0.0 and pulse.y <= 1.0 and pulse.z > 0.0 and pulse.z <= 0.09, "Every hit profile is finite and bounded: %s/%s/%s" % [animation, direction, killed])

    # Production Player scene and accepted-damage gate, with no hardware writes.
    var player_scene := load("res://scenes/Player.tscn") as PackedScene
    var player = player_scene.instantiate()
    player.set_script(ProbePlayer)
    arena.add_child(player)
    player.set_physics_process(false)
    player.set_process(false)
    player.feel = feel
    player.position = Vector2(300, 200)
    player.energy = 0
    var target := HitTarget.new()
    arena.add_child(target)
    target.add_to_group("enemy")
    target.global_position = player.global_position + Vector2(500, -40)
    _joy_press(feel, 3)
    feel.starts.clear()
    feel.stop_requests.clear()
    await _new_frame(feel)
    player._start_attack(&"attack_1")
    var combat_before := [player.attack_duration, player.attack_windup, player.attack_active_time, player.attack_damage, player.attack_range, player.attack_height]
    player._update_attack(player.attack_windup + 0.001)
    player._update_attack_pose()
    _check(feel.starts.is_empty() and feel.stop_requests.is_empty() and target.hit_calls == 0, "Real player whiff causes no rumble, hitstop, or target call")
    _check(player.get_node_or_null("AttackSlashVfx") == null, "Real active boundary emits no procedural blade trail")
    target.global_position = player.global_position + player._attack_center_offset()
    target.accepts = false
    player._apply_attack_hits()
    _check(feel.starts.is_empty() and feel.stop_requests.is_empty() and player.energy == 0, "Rejected damage has no hit confirmation, hitstop, rumble, or energy")
    player.hit_targets.clear()
    target.accepts = true
    var hp_before: int = target.hp
    player._apply_attack_hits()
    _check(target.hp == hp_before - player.attack_damage and player.energy == player.energy_per_hit, "Accepted hit preserves damage and the existing energy award")
    _check(feel.starts.size() == 1 and feel.stop_requests.size() == 1 and is_equal_approx(feel.stop_requests[0], 45.0), "Accepted production hit reaches one rumble and the unchanged hitstop tier")
    player._apply_attack_hits()
    _check(target.hp == hp_before - player.attack_damage and feel.starts.size() == 1, "Per-target hit deduplication remains unchanged")
    _check(combat_before == [player.attack_duration, player.attack_windup, player.attack_active_time, player.attack_damage, player.attack_range, player.attack_height], "Feedback does not alter timings, damage, or attack geometry")
    _check(arena.get_node_or_null("HitConfirmVfx") != null, "Accepted production hit creates the compact contact mark")
    target.remove_from_group("enemy")
    _check_bell_contact(arena, player, feel)
    feel.cancel_rumble()
    arena.queue_free()
    feel.queue_free()
    await process_frame
    await process_frame
    if failures.is_empty():
        print("PLAYER_MELEE_FEEDBACK_PASS checks=%d hardware=simulated physical_feel=unverified" % checks)
        quit(0)
    else:
        print("PLAYER_MELEE_FEEDBACK_FAIL checks=%d failures=%s" % [checks, failures])
        quit(1)

func _check_bell_contact(arena: Node2D, player: ProbePlayer, feel: RecordingFeel) -> void:
    for direction: int in [-1, 1]:
        var enemy := BellReceiver.new()
        arena.add_child(enemy)
        enemy.add_to_group("enemy")
        enemy.position = player.position + Vector2(100 * direction, -40)
        player.facing = direction
        player.build_profile = {"crest_id": "bell"}
        player.energy = 0
        feel.stop_requests.clear()
        player._start_attack(&"attack_1", true, Vector2(direction, 0))
        player._update_attack(player.attack_windup + 0.001)
        var marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
            func(mark: Node): return mark.get_meta("receiver_id", 0) == enemy.get_instance_id())
        var overlap := Rect2(player.global_position + player._attack_center_offset() - player._attack_size() * 0.5,
            player._attack_size()).intersection(enemy.get_hurtbox_rect())
        var expected_x := overlap.position.x + 5.0 if direction > 0 else overlap.end.x - 5.0
        var expected := Vector2(expected_x, overlap.get_center().y)
        _check(marks.size() == 1 and marks[0].global_position.is_equal_approx(expected),
            "Horizontal Bell repositions exactly one token to the incoming overlap edge: %d" % direction)
        _check(enemy.hit_calls == 1 and enemy.hp == 20 - player.attack_damage and player.energy == player.energy_per_hit,
            "Bell contact does not change damage or energy")
        _check(feel.stop_requests == [75.0], "Nonlethal Bell contact retains its existing hitstop tier")
        enemy.free()
    var backup := Vector2(-1.0,-2.0)
    _check(MELEE.bell_contact_point(Rect2(0,0,10,10), Rect2(10,3,20,10), 1.0, backup) == backup,
        "Nonoverlapping or edge-touching boxes keep the existing fallback")
    for direction: float in [-1.0, 1.0]:
        _check(MELEE.bell_contact_point(Rect2(0,0,10,10), Rect2(8,3,20,10), direction, backup) == Vector2(9,6.5),
            "Tight overlap insets safely in both directions")
