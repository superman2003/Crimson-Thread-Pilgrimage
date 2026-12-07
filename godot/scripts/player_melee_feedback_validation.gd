extends SceneTree
## Production Player acceptance + real helper transforms + simulated hardware.
## This validates routing/timing contracts; it cannot assess physical pad feel.
const MELEE := preload("res://scripts/player_melee_feedback.gd")
const CONTACT_ART := preload("res://scripts/player_contact_art.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO_DIRECTOR := preload("res://scripts/audio_director.gd")

class RecordingFeel extends "res://scripts/feel_kit.gd":
    var devices: Array[int] = [3, 7]
    var starts: Array[Dictionary] = []
    var stops: Array[int] = []
    var stop_requests: Array[float] = []
    var stop_extend_requests: Array[float] = []
    var stop_scales: Array[float] = []
    var trauma_requests: Array[float] = []
    var kick_requests: Array[Dictionary] = []
    var flash_requests: Array[Dictionary] = []
    var clock_usec: int:
        get:
            return _clock_usec_override
        set(value):
            _clock_usec_override = value
    func _init() -> void:
        _clock_usec_override = 1000000
        _allow_headless_effects = true
    func _joy_devices() -> Array[int]:
        return devices
    func _send_joy_vibration(device: int, weak: float, strong: float, duration: float) -> void:
        starts.append({"device":device, "weak":weak, "strong":strong, "duration":duration})
    func _stop_joy_vibration(device: int) -> void:
        stops.append(device)
    func hitstop(ms: float, time_scale: float = 0.05) -> void:
        stop_requests.append(ms)
        stop_scales.append(time_scale)
        super.hitstop(ms, time_scale)
    func extend_hitstop(add_ms: float, time_scale: float = 0.05) -> void:
        stop_extend_requests.append(add_ms)
        stop_scales.append(time_scale)
        super.extend_hitstop(add_ms, time_scale)
    func add_trauma(amount: float) -> void:
        trauma_requests.append(amount)
        super.add_trauma(amount)
    func add_kick(direction: Vector2, pixels: float, decay_s: float = 0.09) -> void:
        kick_requests.append({"direction": direction, "pixels": pixels, "decay_s": decay_s})
        super.add_kick(direction, pixels, decay_s)
    func flash_screen(color: Color, alpha: float, frames: int = 1) -> void:
        flash_requests.append({"color":color, "alpha":alpha, "frames":frames})
        super.flash_screen(color, alpha, frames)

class ProbePlayer extends "res://scripts/player_controller.gd":
    var sfx_log: Array[Dictionary] = []
    func _play_sfx(key: String, volume: float = -5.0, pitch: float = 1.0, voice_key: String = "", priority: int = 1) -> void:
        sfx_log.append({"key": key, "volume": volume, "pitch": pitch, "voice_key": voice_key, "priority": priority})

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
    var is_elite := false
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
    feel.cancel_hitstop()
    _check_bell_contact(arena, player, feel)
    await _check_multi_target_dedup(arena, player, feel)
    _check_real_hitstop_upgrade(arena, player, feel)
    _check_generalized_melee_contact(arena, player, feel)
    feel.cancel_hitstop()
    await _check_parry_resonance_tool_feedback(arena, player, feel)
    feel.cancel_hitstop()
    await _check_r3_hierarchy_kick_recoil_and_aoe(arena, player, feel)
    feel.cancel_hitstop()
    _check(is_equal_approx(Engine.time_scale, 1.0), "Hitstop validation leaves global Engine.time_scale restored to 1.0")
    feel.cancel_rumble()
    AUDIO_RETIREMENT.retire_tree(arena)
    arena.queue_free()
    feel.queue_free()
    await process_frame
    await process_frame
    AUDIO_DIRECTOR._stream_cache.clear()
    AUDIO_DIRECTOR._npc_voice_cache.clear()
    _check(await AUDIO_RETIREMENT.drain(self), "Audio players retire cleanly before exit")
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
        feel.cancel_hitstop()
        feel.stop_requests.clear()
        feel.stop_extend_requests.clear()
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
    feel.cancel_hitstop()
    var backup := Vector2(-1.0,-2.0)
    _check(MELEE.melee_contact_point(Rect2(0,0,10,10), Rect2(10,3,20,10), Vector2.RIGHT, backup) == backup,
        "Nonoverlapping or edge-touching boxes keep the existing fallback")
    for direction: float in [-1.0, 1.0]:
        _check(MELEE.melee_contact_point(Rect2(0,0,10,10), Rect2(8,3,20,10), Vector2(direction, 0.0), backup) == Vector2(9,6.5),
            "Tight overlap insets safely in both directions")


func _check_multi_target_dedup(arena: Node2D, player: ProbePlayer, feel: RecordingFeel) -> void:
    # 1. Same-frame multi-target non-lethal sweep pays feedback exactly once.
    var squad: Array[HitTarget] = []
    for offset_x in [40.0, 52.0, 64.0]:
        var foe := HitTarget.new()
        arena.add_child(foe)
        foe.add_to_group("enemy")
        foe.hp = 20
        foe.global_position = player.global_position + Vector2(offset_x, -42.0)
        squad.append(foe)
    player.facing = 1
    player.build_profile = {}
    player.energy = 0
    _joy_press(feel, 3)
    feel.cancel_hitstop()
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.stop_extend_requests.clear()
    feel.trauma_requests.clear()
    feel.flash_requests.clear()
    await _new_frame(feel)
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(squad.all(func(foe): return foe.hp == 19) and player.energy == 3 * player.energy_per_hit,
        "Multi-target sweep still damages every hit enemy and preserves energy awards")
    _check(feel.stop_requests == [45.0] and feel.stop_extend_requests.is_empty() and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.16)
        and feel.starts.size() == 1 and feel.flash_requests.is_empty(),
        "Same-frame multi-target non-lethal sweep consumes hitstop, trauma and rumble once")
    for foe in squad:
        foe.free()

    # 2. Same-frame non-lethal + lethal sweep upgrades directly to a single kill feedback.
    var survivor := HitTarget.new()
    var finisher := HitTarget.new()
    for foe in [survivor, finisher]:
        arena.add_child(foe)
        foe.add_to_group("enemy")
    survivor.hp = 20
    finisher.hp = 1
    survivor.global_position = player.global_position + Vector2(44.0, -42.0)
    finisher.global_position = player.global_position + Vector2(58.0, -42.0)
    feel.cancel_hitstop()
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.stop_extend_requests.clear()
    feel.trauma_requests.clear()
    feel.flash_requests.clear()
    await _new_frame(feel)
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(survivor.hp == 19 and finisher.hp == 0, "Mixed lethal sweep resolves both targets")
    _check(feel.stop_requests == [90.0] and feel.stop_extend_requests.is_empty() and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.16)
        and feel.starts.size() == 1 and is_equal_approx(feel.starts[0].weak, 0.22) and feel.flash_requests.size() == 1,
        "Same-frame non-lethal plus lethal sweep pays one kill-tier hitstop, rumble, trauma and flash")
    survivor.free()
    finisher.free()

    # 3. Cross-frame hits within one heavy swing: primary once, kill upgrade delta only once.
    var first := HitTarget.new()
    var second := HitTarget.new()
    var third_kill := HitTarget.new()
    var fourth_kill := HitTarget.new()
    for foe in [first, second, third_kill, fourth_kill]:
        arena.add_child(foe)
        foe.add_to_group("enemy")
        foe.global_position = player.global_position + Vector2(500.0, -42.0)
    first.hp = 20
    second.hp = 20
    third_kill.hp = 2
    fourth_kill.hp = 2
    first.global_position = player.global_position + Vector2(54.0, -42.0)
    player.build_profile = {"crest_id": "bell"}
    feel.cancel_hitstop()
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.stop_extend_requests.clear()
    feel.trauma_requests.clear()
    feel.flash_requests.clear()
    await _new_frame(feel)
    var heavy_start_usec := feel.clock_usec
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(first.hp == 18 and feel.stop_requests == [75.0] and feel.stop_extend_requests.is_empty() and feel.trauma_requests.size() == 1
        and is_equal_approx(feel.trauma_requests[0], 0.30) and feel.starts.size() == 1 and feel.flash_requests.is_empty()
        and feel._hitstop_deadline_usec == heavy_start_usec + 37500,
        "First non-lethal heavy hit pays primary feedback once")
    second.global_position = player.global_position + Vector2(60.0, -42.0)
    await _new_frame(feel)
    player._update_attack(0.016)
    _check(second.hp == 18 and feel.stop_requests == [75.0] and feel.stop_extend_requests.is_empty() and feel.trauma_requests.size() == 1
        and feel.starts.size() == 1 and feel.flash_requests.is_empty()
        and feel._hitstop_deadline_usec == heavy_start_usec + 37500,
        "Second non-lethal hit in the same swing adds zero hitstop, trauma or rumble")
    third_kill.global_position = player.global_position + Vector2(64.0, -42.0)
    await _new_frame(feel)
    player._update_attack(0.016)
    _check(third_kill.hp == 0 and feel.stop_requests == [75.0] and feel.stop_extend_requests == [45.0] and feel.trauma_requests.size() == 1
        and feel.starts.size() == 1 and feel.flash_requests.size() == 1
        and feel._hitstop_deadline_usec == heavy_start_usec + 60000,
        "Later kill in the same swing extends live hitstop by +45ms to full 120ms deadline with kill flash, never double trauma or rumble")
    fourth_kill.global_position = player.global_position + Vector2(68.0, -42.0)
    await _new_frame(feel)
    player._update_attack(0.016)
    _check(fourth_kill.hp == 0 and feel.stop_requests == [75.0] and feel.stop_extend_requests == [45.0] and feel.trauma_requests.size() == 1
        and feel.starts.size() == 1 and feel.flash_requests.size() == 1
        and feel._hitstop_deadline_usec == heavy_start_usec + 60000,
        "A second kill in the same swing cannot replay the kill upgrade")
    for foe in [first, second, third_kill, fourth_kill]:
        foe.free()

    # 4. Cross-frame hook_throw kill (zero hitstop delta: 50ms -> 50ms) never adds extra hitstop.
    var hook_a := HitTarget.new()
    var hook_b := HitTarget.new()
    for foe in [hook_a, hook_b]:
        arena.add_child(foe)
        foe.add_to_group("enemy")
    hook_a.hp = 10
    hook_b.hp = 1
    hook_a.global_position = player.global_position + Vector2(70.0, -42.0)
    hook_b.global_position = player.global_position + Vector2(500.0, -42.0)
    player.build_profile = {}
    feel.cancel_hitstop()
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.stop_extend_requests.clear()
    feel.trauma_requests.clear()
    feel.flash_requests.clear()
    await _new_frame(feel)
    var hook_start_usec := feel.clock_usec
    player._start_attack(&"hook_throw", false)
    player._update_attack(player.attack_windup + 0.001)
    hook_b.global_position = player.global_position + Vector2(90.0, -42.0)
    await _new_frame(feel)
    player._update_attack(0.016)
    _check(hook_a.hp == 9 and hook_b.hp == 0 and feel.stop_requests == [50.0] and feel.stop_extend_requests.is_empty()
        and feel._hitstop_deadline_usec == hook_start_usec + 25000
        and feel.trauma_requests.size() == 1 and feel.starts.size() == 1 and feel.flash_requests.size() == 1,
        "Hook throw later kill keeps single 50ms hitstop and single trauma while emitting one kill flash")
    hook_a.free()
    hook_b.free()
    feel.cancel_hitstop()
    player.attack_timer = 0.0
    for mark in get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP):
        mark.free()


func _check_real_hitstop_upgrade(arena: Node2D, player: ProbePlayer, feel: RecordingFeel) -> void:
    # Real FeelKit deadline verification at 1.0 hitstop scale:
    # A heavy non-lethal hit (75ms) followed +10ms later by a same-swing kill (+45ms)
    # MUST extend _hitstop_deadline_usec to t0 + 120ms (old hitstop(45ms) got swallowed
    # because t0 + 10ms + 45ms = t0 + 55ms <= t0 + 75ms).
    feel.set_accessibility({"hitstop_duration": 1.0})
    feel.cancel_hitstop()
    _check(is_equal_approx(Engine.time_scale, 1.0) and feel._hitstop_deadline_usec == 0,
        "Real hitstop upgrade fixture starts with an active-free clock at 1.0")
    var first := HitTarget.new()
    var finisher := HitTarget.new()
    for foe in [first, finisher]:
        arena.add_child(foe)
        foe.add_to_group("enemy")
    first.hp = 20
    finisher.hp = 2
    first.global_position = player.global_position + Vector2(54.0, -42.0)
    finisher.global_position = player.global_position + Vector2(500.0, -42.0)
    player.facing = 1
    player.build_profile = {"crest_id": "bell"}
    player.active_skill.clear()
    feel.stop_requests.clear()
    feel.stop_extend_requests.clear()
    feel.clock_usec += 200000
    var t0 := feel.clock_usec
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(first.hp == 18 and feel.stop_requests == [75.0] and feel.stop_extend_requests.is_empty()
        and feel._hitstop_deadline_usec == t0 + 75000 and is_equal_approx(feel._hitstop_remaining, 0.075)
        and is_equal_approx(Engine.time_scale, 0.05),
        "Real FeelKit sets exact 75ms deadline on first heavy hit")
    feel.clock_usec = t0 + 10000
    finisher.global_position = player.global_position + Vector2(64.0, -42.0)
    player._update_attack(0.016)
    _check(finisher.hp == 0 and feel.stop_requests == [75.0] and feel.stop_extend_requests == [45.0]
        and feel._hitstop_deadline_usec == t0 + 120000 and is_equal_approx(feel._hitstop_remaining, 0.110)
        and is_equal_approx(Engine.time_scale, 0.05),
        "Cross-frame kill at +10ms extends real FeelKit deadline from 75ms to exact 120ms from t0")
    feel.clock_usec = t0 + 119000
    feel._process(0.001)
    _check(feel._hitstop_deadline_usec == t0 + 120000 and is_equal_approx(Engine.time_scale, 0.05),
        "Extended hitstop remains smoothly frozen through 119ms without a gap")
    feel.clock_usec = t0 + 120000
    feel._process(0.001)
    _check(feel._hitstop_deadline_usec == 0 and is_equal_approx(feel._hitstop_remaining, 0.0)
        and is_equal_approx(Engine.time_scale, 1.0),
        "Extended hitstop restores Engine.time_scale cleanly at exactly 120ms")

    # Downslash +5ms cross-frame kill (40ms -> 50ms, +10ms delta; old hitstop(10ms) got swallowed).
    first.hp = 20
    finisher.hp = 1
    first.global_position = player.global_position + Vector2(0.0, 22.0)
    finisher.global_position = player.global_position + Vector2(500.0, 22.0)
    player.build_profile = {}
    feel.stop_requests.clear()
    feel.stop_extend_requests.clear()
    feel.clock_usec += 200000
    var t1 := feel.clock_usec
    player._start_attack(&"attack_1", false, Vector2.DOWN)
    player._update_attack(player.attack_windup + 0.001)
    _check(feel._hitstop_deadline_usec == t1 + 40000, "Downslash primary hit sets 40ms deadline")
    feel.clock_usec = t1 + 5000
    finisher.global_position = player.global_position + Vector2(0.0, 26.0)
    player._update_attack(0.016)
    _check(finisher.hp == 0 and feel.stop_extend_requests == [10.0] and feel._hitstop_deadline_usec == t1 + 50000,
        "Downslash cross-frame kill at +5ms extends deadline from 40ms to exact 50ms")
    feel.cancel_hitstop()

    # If the initial hitstop has already expired when the later kill lands, extend_hitstop triggers add_ms cleanly.
    first.hp = 20
    finisher.hp = 2
    first.global_position = player.global_position + Vector2(54.0, -42.0)
    finisher.global_position = player.global_position + Vector2(500.0, -42.0)
    player.build_profile = {"crest_id": "bell"}
    feel.clock_usec += 200000
    var t2 := feel.clock_usec
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(feel._hitstop_deadline_usec == t2 + 75000, "Post-expiry upgrade fixture starts with 75ms hitstop")
    feel.clock_usec = t2 + 80000
    finisher.global_position = player.global_position + Vector2(64.0, -42.0)
    player._update_attack(0.016)
    _check(finisher.hp == 0 and feel._hitstop_deadline_usec == t2 + 80000 + 45000
        and is_equal_approx(Engine.time_scale, 0.05),
        "Expired primary hitstop followed by kill starts a fresh +45ms supplemental hitstop")
    feel.clock_usec = t2 + 125000
    feel._process(0.001)
    _check(feel._hitstop_deadline_usec == 0 and is_equal_approx(Engine.time_scale, 1.0),
        "Supplemental hitstop releases cleanly at its deadline")

    # Cap, invalid inputs, pause, and disabled accessibility guards on extend_hitstop.
    feel.clock_usec += 200000
    var t3 := feel.clock_usec
    feel.hitstop(200.0)
    feel.extend_hitstop(100.0)
    _check(feel._hitstop_deadline_usec == t3 + 250000 and is_equal_approx(feel._hitstop_remaining, 0.25),
        "extend_hitstop obeys the 250ms total remaining freeze cap")
    for invalid_ms in [NAN, INF, -10.0, 0.0]:
        feel.extend_hitstop(invalid_ms)
    _check(feel._hitstop_deadline_usec == t3 + 250000,
        "Non-finite or non-positive extend_hitstop inputs leave the deadline untouched")
    feel.cancel_hitstop()
    paused = true
    feel.extend_hitstop(45.0)
    _check(feel._hitstop_deadline_usec == 0 and is_equal_approx(Engine.time_scale, 1.0),
        "Paused world rejects extend_hitstop")
    paused = false
    feel.set_accessibility({"hitstop_duration": 0.0})
    feel.extend_hitstop(45.0)
    _check(feel._hitstop_deadline_usec == 0 and is_equal_approx(Engine.time_scale, 1.0),
        "Zero hitstop_duration accessibility setting rejects extend_hitstop")

    first.free()
    finisher.free()
    feel.set_accessibility({"hitstop_duration": feel.DEFAULT_HITSTOP_DURATION})
    feel.cancel_hitstop()
    player.attack_timer = 0.0
    player.build_profile = {}
    _check(is_equal_approx(Engine.time_scale, 1.0), "Real hitstop upgrade checks leave Engine.time_scale at 1.0")
    for mark in get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP):
        mark.free()


func _check_generalized_melee_contact(arena: Node2D, player: ProbePlayer, _feel: RecordingFeel) -> void:
    var backup := Vector2(-1.0, -2.0)
    _check(MELEE.melee_contact_point(Rect2(0, 0, 20, 30), Rect2(4, 10, 12, 30), Vector2.DOWN, backup) == Vector2(10.0, 15.0),
        "Downslash contact point insets from the incoming top overlap edge")
    _check(MELEE.melee_contact_point(Rect2(0, 10, 20, 30), Rect2(4, 0, 12, 30), Vector2.UP, backup) == Vector2(10.0, 25.0),
        "Upslash contact point insets from the incoming bottom overlap edge")
    for dir_y in [Vector2.UP, Vector2.DOWN]:
        _check(MELEE.melee_contact_point(Rect2(0, 10, 20, 4), Rect2(4, 10, 12, 30), dir_y, backup) == Vector2(10.0, 12.0),
            "Tight vertical overlap insets safely in both directions: %s" % dir_y)
    _check(MELEE.melee_contact_point(Rect2(0, 0, 10, 10), Rect2(0, 0, 10, 10), Vector2(NAN, 0.0), backup) == backup,
        "Non-finite strike direction keeps the existing fallback")

    # Basic attack_1 (non-bell crest) horizontal and vertical incoming overlap edges.
    for crest in ["crimson", "salt"]:
        for direction: int in [-1, 1]:
            var foe := BellReceiver.new()
            arena.add_child(foe)
            foe.add_to_group("enemy")
            foe.position = player.position + Vector2(75.0 * direction, -40.0)
            player.facing = direction
            player.build_profile = {"crest_id": crest}
            player.active_skill.clear()
            player._start_attack(&"attack_1", false, Vector2(direction, 0))
            player._update_attack(player.attack_windup + 0.001)
            var marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
                func(mark: Node): return mark.get_meta("receiver_id", 0) == foe.get_instance_id())
            var overlap := Rect2(player.global_position + player._attack_center_offset() - player._attack_size() * 0.5,
                player._attack_size()).intersection(foe.get_hurtbox_rect())
            var inset := minf(5.0, overlap.size.x * 0.5)
            var expected := Vector2(overlap.position.x + inset if direction > 0 else overlap.end.x - inset, overlap.get_center().y)
            _check(marks.size() == 1 and marks[0].global_position.is_equal_approx(expected),
                "Horizontal basic %s attack_1 places spark on incoming edge (%d)" % [crest, direction])
            foe.free()

    # Vertical upslash and downslash (both attack_1 and attack_2).
    for case in [
        {"crest": "crimson", "anim": &"attack_1", "dir": Vector2.UP, "offset": Vector2(0.0, -110.0)},
        {"crest": "crimson", "anim": &"attack_1", "dir": Vector2.DOWN, "offset": Vector2(0.0, 28.0)},
        {"crest": "salt", "anim": &"attack_2", "dir": Vector2.DOWN, "offset": Vector2(0.0, 32.0)},
    ]:
        var foe := BellReceiver.new()
        arena.add_child(foe)
        foe.add_to_group("enemy")
        foe.position = player.position + case.offset
        player.facing = 1
        player.build_profile = {"crest_id": case.crest}
        player.active_skill.clear()
        player._start_attack(case.anim, false, case.dir)
        player._update_attack(player.attack_windup + 0.001)
        var marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
            func(mark: Node): return mark.get_meta("receiver_id", 0) == foe.get_instance_id())
        var overlap := Rect2(player.global_position + player._attack_center_offset() - player._attack_size() * 0.5,
            player._attack_size()).intersection(foe.get_hurtbox_rect())
        var inset_y := minf(5.0, overlap.size.y * 0.5)
        var expected_y := overlap.position.y + inset_y if case.dir.y > 0.0 else overlap.end.y - inset_y
        var expected := Vector2(overlap.get_center().x, expected_y)
        _check(marks.size() == 1 and marks[0].global_position.is_equal_approx(expected),
            "Vertical %s/%s (%s) places spark on incoming vertical overlap edge" % [case.crest, case.anim, case.dir])
        foe.free()

    # Melee thread skills: crosscut resolves incoming edge AND outward spark direction for both front and rear receivers.
    for face_dir: int in [1, -1]:
        var front := BellReceiver.new()
        var rear := BellReceiver.new()
        for foe in [front, rear]:
            arena.add_child(foe)
            foe.add_to_group("enemy")
        front.position = player.position + Vector2(85.0 * face_dir, -40.0)
        rear.position = player.position + Vector2(-85.0 * face_dir, -40.0)
        player.facing = face_dir
        player.build_profile = {"crest_id": "crimson"}
        player.energy = player.max_energy
        player.skill_cooldown = 0.0
        player.attack_timer = 0.0
        player.selected_skill = {"id": "crosscut", "kind": "crosscut", "energy_cost": 10, "damage": 2, "range": 120.0, "windup": 0.08, "active": 0.16, "recovery": 0.12, "cooldown": 0.2}
        _check(player.cast_selected_skill(), "Crosscut melee thread skill casts cleanly (facing=%d)" % face_dir)
        player._update_attack(player.attack_windup + 0.001)
        var skill_rect := Rect2(player.global_position + player._attack_center_offset() - player._attack_size() * 0.5, player._attack_size())
        var front_marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
            func(mark: Node): return mark.get_meta("receiver_id", 0) == front.get_instance_id())
        var rear_marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
            func(mark: Node): return mark.get_meta("receiver_id", 0) == rear.get_instance_id())
        for side in [
            {"foe": front, "marks": front_marks, "sign": float(face_dir), "label": "front"},
            {"foe": rear, "marks": rear_marks, "sign": float(-face_dir), "label": "rear"},
        ]:
            var foe: BellReceiver = side.foe
            var side_marks: Array = side.marks
            var overlap := skill_rect.intersection(foe.get_hurtbox_rect())
            var inset_x := minf(5.0, overlap.size.x * 0.5)
            var expected := Vector2(overlap.position.x + inset_x if side.sign > 0.0 else overlap.end.x - inset_x, overlap.get_center().y)
            var expected_dir := Vector2(side.sign, 0.0)
            _check(side_marks.size() == 1 and side_marks[0].global_position.is_equal_approx(expected),
                "Crosscut melee skill places %s receiver spark on player-facing incoming edge (facing=%d)" % [side.label, face_dir])
            _check(side_marks.size() == 1 and side_marks[0].strike_direction.is_equal_approx(expected_dir),
                "Crosscut %s spark points outward toward its receiver (facing=%d)" % [side.label, face_dir])
        _check(front_marks.size() == 1 and rear_marks.size() == 1
            and front_marks[0].strike_direction.dot(rear_marks[0].strike_direction) < -0.99,
            "Crosscut simultaneous front and rear sparks face strictly opposite outward directions (facing=%d)" % face_dir)
        front.free()
        rear.free()
        for mark in get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP):
            mark.free()

    # Unified crosscut detection: kind=="crosscut" without id=="crosscut" also orients rear sparks outward (both ReceiverContact and fallback ContactNick).
    var kind_rear := BellReceiver.new()
    var kind_plain := HitTarget.new()
    for foe in [kind_rear, kind_plain]:
        arena.add_child(foe)
        foe.add_to_group("enemy")
    kind_rear.position = player.position + Vector2(-80.0, -40.0)
    kind_plain.position = player.position + Vector2(-65.0, -40.0)
    player.facing = 1
    player.build_profile = {"crest_id": "crimson"}
    player._start_attack(&"attack_2", false, Vector2.RIGHT)
    player.active_skill = {"kind": "crosscut", "damage": 2}
    player.attack_forward_offset = 0.0
    player.attack_range = 240.0
    player._sync_attack_hitbox()
    player._update_attack(player.attack_windup + 0.001)
    var kind_rear_marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
        func(mark: Node): return mark.get_meta("receiver_id", 0) == kind_rear.get_instance_id())
    var kind_plain_marks := get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP).filter(
        func(mark: Node): return mark.name == "HitConfirmVfx" and int(mark.get_meta("contact_player_id", 0)) == player.get_instance_id())
    _check(kind_rear_marks.size() == 1 and kind_rear_marks[0].strike_direction.is_equal_approx(Vector2.LEFT),
        "Crosscut detected via kind alone orients rear receiver spark outward")
    _check(kind_plain_marks.size() == 1 and kind_plain_marks[0].strike_direction.is_equal_approx(Vector2.LEFT),
        "Crosscut detected via kind alone orients rear fallback ContactNick outward")
    kind_rear.free()
    kind_plain.free()
    for mark in get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP):
        mark.free()
    player.active_skill.clear()
    player.attack_timer = 0.0
    player.build_profile = {}


func _check_parry_resonance_tool_feedback(arena: Node2D, player: ProbePlayer, feel: RecordingFeel) -> void:
    # 1. Perfect bell_guard parry triggers 55ms hitstop, 0.18 trauma (scaled by accessibility), and rumble.
    player._reset_traversal_state()
    player.hurt_timer = 0.0
    player.bell_guard_unlocked = true
    player.energy = 100
    player.facing = 1
    player.set_meta("accessibility", {"camera_shake": 0.5, "flash_enabled": true})
    feel.set_accessibility({"vibration_enabled": true, "vibration_strength": 1.0, "camera_shake": 0.5})
    _joy_press(feel, 3)
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.trauma_requests.clear()
    await _new_frame(feel)
    _check(player._try_guard(), "Parry feedback fixture starts bell_guard")
    player.take_damage(1, player.global_position + Vector2(60.0, 0.0), true)
    _check(feel.stop_requests == [55.0] and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.09) and feel.starts.size() == 1,
        "Perfect bell_guard parry triggers 55ms hitstop, accessibility-scaled 0.18 trauma and controller rumble")

    # 2. crown_resonance emits combat_observed, hitstop, trauma, VFX and seal_presentation.play_hit.
    player._reset_traversal_state()
    player.hurt_timer = 0.0
    player.resonance_cooldown = 0.0
    player.crown_resonance_unlocked = true
    player.energy = 100
    player.build_profile = {"crest_id": "crimson"}
    player.set_meta("accessibility", {"camera_shake": 1.0, "flash_enabled": true})
    feel.set_accessibility({"vibration_enabled": true, "vibration_strength": 1.0, "camera_shake": 1.0})
    var observed: Array[Dictionary] = []
    var on_obs := func(ev: Dictionary): observed.append(ev)
    player.combat_observed.connect(on_obs)
    var foe := HitTarget.new()
    arena.add_child(foe)
    foe.add_to_group("enemy")
    foe.hp = 10
    foe.global_position = player.global_position + Vector2(70.0, -30.0)
    feel.cancel_hitstop()
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.trauma_requests.clear()
    await _new_frame(feel)
    _check(player._try_resonance(), "Resonance feedback fixture starts")
    player._update_attack(player.attack_windup + 0.01)
    _check(foe.hp == 9 and observed.size() == 1 and observed[0].kind == "strike" and observed[0].damage == 1,
        "crown_resonance emits combat_observed on accepted hit")
    _check(feel.stop_requests == [42.0] and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.16) and feel.starts.size() == 1,
        "crown_resonance triggers graded hitstop, trauma and rumble")
    _check(player.seal_presentation != null and player.seal_presentation.last_hit_id == "crimson",
        "crown_resonance invokes seal_presentation.play_hit")

    # 3. Tool projectile/blast hit triggers combat_observed, hitstop, trauma and seal_presentation.play_hit.
    player._reset_traversal_state()
    observed.clear()
    feel.cancel_hitstop()
    feel.starts.clear()
    feel.stop_requests.clear()
    feel.trauma_requests.clear()
    await _new_frame(feel)
    var effect: Node2D = preload("res://scripts/player_tool_effect.gd").new()
    effect.payload = {"id": "mine", "kind": "trap", "damage": 3, "duration": 2.0, "range": 100.0}
    effect.owner_player = player
    effect.direction = 1
    effect.global_position = foe.global_position
    arena.add_child(effect)
    effect.set_physics_process(false)
    effect._physics_process(0.01)
    _check(foe.hp == 6 and observed.size() == 1 and observed[0].damage == 3,
        "Tool hit emits combat_observed with exact damage")
    _check(feel.stop_requests == [35.0] and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.14) and feel.starts.size() == 1,
        "Tool hit triggers graded light hitstop, trauma and rumble")
    _check(player.seal_presentation != null and player.seal_presentation.last_hit_id == "mine",
        "Tool hit invokes seal_presentation.play_hit with tool id")
    effect.free()
    player.combat_observed.disconnect(on_obs)
    foe.free()
    player._reset_traversal_state()
    player.build_profile = {}


func _check_r3_hierarchy_kick_recoil_and_aoe(arena: Node2D, player: ProbePlayer, feel: RecordingFeel) -> void:
    # 1. FeelKit.add_kick offsets camera without changing zoom and zeroes cleanly when camera_shake <= 0.
    var cam := Camera2D.new()
    arena.add_child(cam)
    cam.zoom = Vector2(1.25, 1.25)
    feel.register_camera(cam)
    feel.set_accessibility({"camera_shake": 1.0, "flash_enabled": true, "hitstop_duration": 1.0, "vibration_enabled": true, "vibration_strength": 1.0})
    feel.add_kick(Vector2.RIGHT, 7.0, 0.09)
    _check(cam.offset.x > 6.5 and is_equal_approx(cam.offset.y, 0.0) and cam.zoom == Vector2(1.25, 1.25),
        "FeelKit.add_kick applies directional offset without touching camera.zoom")
    feel.clock_usec += 45000
    feel._process(0.045)
    _check(cam.offset.x > 0.0 and cam.offset.x < 6.5, "FeelKit.add_kick decays smoothly over decay_s")
    feel.set_accessibility({"camera_shake": 0.0})
    _check(cam.offset == Vector2.ZERO and is_equal_approx(feel._kick_remaining, 0.0),
        "Disabling camera_shake clears active directional kick immediately")
    feel.add_kick(Vector2.LEFT, 7.0, 0.09)
    _check(cam.offset == Vector2.ZERO, "Disabled camera_shake rejects subsequent directional kicks")
    feel.set_accessibility({"camera_shake": 1.0, "flash_enabled": true, "hitstop_duration": 1.0, "vibration_enabled": true, "vibration_strength": 1.0})
    feel.register_camera(null)
    cam.free()

    # 2. Boss kill hierarchy: extend_hitstop(200ms, 0.06) + 0.42 trauma + 7px kick + warm gold-white flash + heavy rumble.
    player._reset_traversal_state()
    player.facing = 1
    player.build_profile = {"crest_id": "crimson", "crimson_repaired": true}
    player.set_meta("accessibility", {"camera_shake": 1.0, "flash_enabled": true})
    _joy_press(feel, 3)
    feel.cancel_hitstop()
    feel.starts.clear(); feel.stop_requests.clear(); feel.stop_extend_requests.clear(); feel.stop_scales.clear()
    feel.trauma_requests.clear(); feel.kick_requests.clear(); feel.flash_requests.clear()
    var boss := BellReceiver.new()
    boss.is_boss = true
    boss.hp = 1
    arena.add_child(boss)
    boss.add_to_group("enemy")
    boss.global_position = player.global_position + Vector2(54.0, -42.0)
    await _new_frame(feel)
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(boss.hp == 0 and feel.stop_extend_requests == [200.0] and is_equal_approx(Engine.time_scale, 0.06),
        "Boss kill upgrades to 200ms hitstop at 0.06 time_scale via extend_hitstop")
    _check(feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.42),
        "Boss kill emits 0.42 trauma")
    _check(feel.kick_requests.size() == 1 and is_equal_approx(float(feel.kick_requests[0].pixels), 7.0) and is_equal_approx(float(feel.kick_requests[0].decay_s), 0.26),
        "Boss kill emits 7px directional camera kick with 0.26s decay outlasting 200ms hitstop")
    _check(feel.flash_requests.size() == 1 and is_equal_approx(float(feel.flash_requests[0].alpha), 0.12) and int(feel.flash_requests[0].frames) == 2 and feel.flash_requests[0].color.b < 0.85,
        "Boss kill emits warm gold-white flash within 0.12 budget")
    _check(feel.starts.size() == 1 and feel.starts[0].weak >= 0.40 and feel.starts[0].duration <= 0.09,
        "Boss kill triggers bounded heavy controller rumble")
    boss.free()
    var kill_usec := feel.clock_usec
    # Godot can deliver the pre-physics scale's delta on the frame that
    # the hit sets time_scale to 0.06. Use one real 60 Hz frame of clock time.
    feel.clock_usec = kill_usec + 16667
    feel._process(1.0 / 60.0)
    _check(absf(feel._kick_remaining - 0.243333) < 0.00001 and feel._kick_offset.x > 6.0
        and is_equal_approx(Engine.time_scale, 0.06),
        "Boss kill kick survives the first callback carrying the pre-hitstop scale")
    feel.clock_usec = kill_usec + 33334
    feel._process(0.06 / 60.0)
    _check(absf(feel._kick_remaining - 0.226666) < 0.00001 and feel._kick_offset.x > 5.0
        and is_equal_approx(Engine.time_scale, 0.06),
        "Boss kill kick decays during steady slowed frames")
    feel.clock_usec = kill_usec + 200000
    feel._process(0.06 / 60.0)
    _check(absf(feel._kick_remaining - 0.06) < 0.00001 and feel._kick_offset.x > 0.0
        and is_equal_approx(Engine.time_scale, 1.0),
        "Boss kill camera kick retains directional offset when emerging from 200ms freeze")
    feel.clock_usec = kill_usec + 260000
    feel._process(1.0 / 60.0)
    _check(is_zero_approx(feel._kick_remaining) and feel._kick_offset == Vector2.ZERO,
        "Boss kill kick expires at 260ms on the restored clock")
    feel._clear_camera_shake()

    # 3. Elite kill hierarchy: +35ms hitstop, +0.08 trauma, 5.5px kick.
    var elite := BellReceiver.new()
    elite.is_elite = true
    elite.hp = 1
    arena.add_child(elite)
    elite.add_to_group("enemy")
    elite.global_position = player.global_position + Vector2(54.0, -42.0)
    feel.starts.clear(); feel.stop_requests.clear(); feel.stop_extend_requests.clear()
    feel.trauma_requests.clear(); feel.kick_requests.clear(); feel.flash_requests.clear()
    feel.clock_usec += 250000
    await _new_frame(feel)
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(elite.hp == 0 and feel.stop_requests == [125.0] and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.24),
        "Elite kill adds +35ms hitstop and +0.08 trauma above normal kill tier")
    _check(feel.kick_requests.size() == 1 and is_equal_approx(float(feel.kick_requests[0].pixels), 5.5),
        "Elite kill emits 5.5px directional camera kick")
    elite.free()
    feel.cancel_hitstop()

    # 4. Empowered skill & full bell-pressure attack_2: +15ms hitstop, +0.06 trauma, 5.0px kick.
    var tank := BellReceiver.new()
    tank.hp = 40
    arena.add_child(tank)
    tank.add_to_group("enemy")
    tank.global_position = player.global_position + Vector2(60.0, -42.0)
    player.build_profile = {"crest_id": "bell", "mechanism_unlocked": true}
    player.bell_pressure = 2
    feel.stop_requests.clear(); feel.trauma_requests.clear(); feel.kick_requests.clear()
    player.sfx_log.clear()
    await _new_frame(feel)
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    _check(feel.stop_requests == [90.0] and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.36)
        and feel.kick_requests.size() == 1 and is_equal_approx(float(feel.kick_requests[0].pixels), 5.0),
        "Bell-pressure heavy strike adds +15ms hitstop, +0.06 trauma and 5px kick")
    var hit_skill_sfx: Array = player.sfx_log.filter(func(entry): return entry.key == "skill")
    _check(hit_skill_sfx.size() == 1 and float(hit_skill_sfx[0].volume) >= -7.0,
        "Bell heavy strike plays full-weight heavy impact sound on accepted hit")
    tank.global_position = player.global_position + Vector2(600.0, -42.0)
    player.sfx_log.clear()
    player.bell_pressure = 0
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player._update_attack(player.attack_windup + 0.001)
    var whiff_skill_sfx: Array = player.sfx_log.filter(func(entry): return entry.key == "skill")
    var whiff_swing_sfx: Array = player.sfx_log.filter(func(entry): return entry.key == "attack")
    _check(whiff_swing_sfx.size() == 1 and whiff_skill_sfx.size() == 1 and float(whiff_skill_sfx[0].volume) <= -18.0,
        "Bell heavy whiff plays blade wind and suppresses loud heavy impact")
    tank.free()
    feel.cancel_hitstop()

    # 5. Tool AoE same-tick non-lethal + kill uses extend_hitstop so kill delta is never swallowed.
    var aoe_a := HitTarget.new()
    var aoe_b := HitTarget.new()
    for foe in [aoe_a, aoe_b]:
        arena.add_child(foe)
        foe.add_to_group("enemy")
    aoe_a.hp = 20
    aoe_b.hp = 2
    aoe_a.global_position = player.global_position + Vector2(40.0, -42.0)
    aoe_b.global_position = player.global_position + Vector2(75.0, -42.0)
    feel.stop_requests.clear(); feel.stop_extend_requests.clear(); feel.flash_requests.clear()
    feel.clock_usec += 250000
    var t_aoe := feel.clock_usec
    var wave: Node2D = preload("res://scripts/player_tool_effect.gd").new()
    wave.payload = {"id": "shockwave", "kind": "wave", "damage": 3, "duration": 0.8, "range": 160.0, "skill_effect": true}
    wave.owner_player = player
    wave.direction = 1
    arena.add_child(wave)
    wave.global_position = player.global_position + Vector2(20.0, -42.0)
    wave.set_physics_process(false)
    wave._physics_process(0.12)
    _check(aoe_a.hp == 17 and aoe_b.hp == -1 and feel.stop_requests == [35.0] and feel.stop_extend_requests == [20.0]
        and feel._hitstop_deadline_usec == t_aoe + 55000,
        "AoE wave same-tick wound-then-kill extends live hitstop from 35ms to exact 55ms via extend_hitstop")
    wave.free()
    aoe_a.free()
    aoe_b.free()
    feel.cancel_hitstop()

    # 6. Next-physics-frame horizontal recoil: zero movement on hit frame, exact recoil on next tick, halved when pressing forward.
    var solid_foe := BellReceiver.new()
    solid_foe.is_boss = true
    solid_foe.hp = 40
    arena.add_child(solid_foe)
    solid_foe.add_to_group("enemy")
    solid_foe.global_position = player.global_position + Vector2(54.0, -42.0)
    player._reset_traversal_state()
    player.facing = 1
    player.build_profile = {"crest_id": "crimson"}
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player.velocity = Vector2.ZERO
    player._update_attack(player.attack_windup + 0.001)
    _check(is_equal_approx(player.velocity.x, 0.0) and player.has_meta(&"pending_hit_recoil_x"),
        "Horizontal hit defers recoil to next physics frame, keeping hit-frame velocity untouched")
    player._update_attack(0.016)
    _check(is_equal_approx(player.velocity.x, -110.0) and not player.has_meta(&"pending_hit_recoil_x"),
        "Next physics tick applies -110 px/s attack_1 recoil and clears pending meta")
    Input.action_press("move_right")
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player.velocity = Vector2.ZERO
    player._update_attack(player.attack_windup + 0.001)
    player._update_attack(0.016)
    Input.action_release("move_right")
    _check(is_equal_approx(player.velocity.x, -55.0),
        "Holding forward halves horizontal hit recoil to 0.5x for smooth combo chasing")
    player.build_profile = {"crest_id": "bell"}
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player.velocity = Vector2.ZERO
    player._update_attack(player.attack_windup + 0.001)
    player._update_attack(0.016)
    _check(is_equal_approx(player.velocity.x, -135.0),
        "Bell attack_2 applies -135 px/s next-frame horizontal hit recoil")
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    player.velocity = Vector2.ZERO
    player._update_attack(player.attack_windup + 0.001)
    player.dash_timer = 0.1
    player._update_attack(0.016)
    _check(is_equal_approx(player.velocity.x, 0.0) and not player.has_meta(&"pending_hit_recoil_x"),
        "Active dash discards queued hit recoil cleanly")
    player.dash_timer = 0.0
    solid_foe.free()
    feel.cancel_hitstop()

    # 6b. Real _physics_process + move_and_slide against a real CollisionObject2D enemy:
    #     guard cancellation, wall_jump_lock preservation, ui_input_locked purge, and kiting retreat speed cap.
    var recoil_floor := StaticBody2D.new()
    var recoil_floor_shape := CollisionShape2D.new()
    var recoil_floor_rect := RectangleShape2D.new()
    recoil_floor_rect.size = Vector2(2000.0, 24.0)
    recoil_floor_shape.shape = recoil_floor_rect
    recoil_floor.position = Vector2(300.0, 212.0)
    recoil_floor.add_child(recoil_floor_shape)
    arena.add_child(recoil_floor)
    var real_foe = load("res://scripts/enemy_actor.gd").new()
    real_foe.configure({"id": "recoil_body_foe", "hp": 120, "kind": "moss_larva"}, "", false, {})
    arena.add_child(real_foe)
    real_foe.set_physics_process(false)
    feel.set_accessibility({"hitstop_duration": 0.0, "camera_shake": 1.0, "flash_enabled": true, "vibration_enabled": true, "vibration_strength": 1.0})
    player._reset_traversal_state()
    player.ui_input_locked = false
    player.position = Vector2(300.0, 200.0)
    player.velocity = Vector2.ZERO
    player.facing = 1
    player.build_profile = {"crest_id": "crimson"}
    player.set_physics_process(true)
    for _settle in range(6):
        await physics_frame
    _check(player.is_on_floor(), "Real recoil fixture settles player onto StaticBody2D floor")

    # (i) Real CollisionObject2D hit defers recoil on hit tick and slides player backward on next tick.
    real_foe.global_position = player.global_position + Vector2(54.0, -20.0)
    var foe_hp_before: int = real_foe.hp
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    for _step in range(12):
        await physics_frame
        if real_foe.hp < foe_hp_before:
            break
    var x_on_hit_frame: float = player.global_position.x
    _check(real_foe.hp < foe_hp_before and player.has_meta(&"pending_hit_recoil_x"),
        "Real _physics_process queues pending_hit_recoil_x against CollisionObject2D enemy on hit frame")
    await physics_frame
    _check(not player.has_meta(&"pending_hit_recoil_x") and player.velocity.x < -60.0 and player.global_position.x < x_on_hit_frame,
        "Next real _physics_process + move_and_slide shifts player backward and clears pending recoil")
    while player.attack_timer > 0.0:
        await physics_frame

    # (ii) Bell guard cancels pending recoil cleanly without backward slide.
    player.position = Vector2(300.0, 200.0)
    player.velocity = Vector2.ZERO
    await physics_frame
    real_foe.global_position = player.global_position + Vector2(54.0, -20.0)
    foe_hp_before = real_foe.hp
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    for _step in range(12):
        await physics_frame
        if real_foe.hp < foe_hp_before:
            break
    _check(player.has_meta(&"pending_hit_recoil_x"), "Guard-cancel fixture queues hit recoil")
    player.bell_guard_unlocked = true
    player.guard_cooldown = 0.0
    player.energy = 100
    player.guard_timer = 0.42
    player.guard_initial_duration = 0.42
    player.velocity.x = 0.0
    var guard_x: float = player.global_position.x
    await physics_frame
    _check(not player.has_meta(&"pending_hit_recoil_x") and is_equal_approx(player.velocity.x, 0.0) and is_equal_approx(player.global_position.x, guard_x),
        "Active bell_guard discards pending hit recoil with zero backward slide in _physics_process")
    player.guard_timer = 0.0
    player.attack_timer = 0.04
    player.set_meta(&"pending_hit_recoil_x", -135.0)
    player.set_meta(&"pending_hit_recoil_gen", int(player.combat_effect_generation))
    _check(player._try_guard() and not player.has_meta(&"pending_hit_recoil_x"),
        "_try_guard immediately clears pending_hit_recoil_x when cutting recovery into guard")
    player.guard_timer = 0.0
    player.attack_timer = 0.0
    player.attack_cancel_lock = 0.0

    # (iii) wall_jump_lock preserves fixed wall-jump trajectory without recoil contamination.
    player.set_meta(&"pending_hit_recoil_x", -135.0)
    player.set_meta(&"pending_hit_recoil_gen", int(player.combat_effect_generation))
    player.position = Vector2(300.0, 140.0)
    player.wall_jump_lock = 0.16
    player.velocity = Vector2(420.0, -640.0)
    await physics_frame
    _check(not player.has_meta(&"pending_hit_recoil_x") and is_equal_approx(player.velocity.x, 420.0),
        "wall_jump_lock discards pending hit recoil and preserves exact 420 px/s wall-jump arc")
    player.wall_jump_lock = 0.0

    # (iv) Opening UI overlay (ui_input_locked = true) purges pending recoil immediately; closing overlay never recoils.
    player.position = Vector2(300.0, 200.0)
    player.velocity = Vector2.ZERO
    for _s in range(6):
        await physics_frame
    real_foe.global_position = player.global_position + Vector2(54.0, -20.0)
    foe_hp_before = real_foe.hp
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    for _step in range(12):
        await physics_frame
        if real_foe.hp < foe_hp_before:
            break
    player.velocity = Vector2.ZERO
    player.ui_input_locked = true
    _check(not player.has_meta(&"pending_hit_recoil_x"),
        "Setting ui_input_locked=true immediately purges pending_hit_recoil_x")
    for _wait in range(5):
        await physics_frame
    player.attack_timer = 0.0
    player.ui_input_locked = false
    var post_menu_x: float = player.global_position.x
    await physics_frame
    _check(absf(player.velocity.x) < 0.01 and is_equal_approx(player.global_position.x, post_menu_x),
        "Closing UI overlay never triggers stale post-menu recoil")

    # (v) Retreating / kiting slash caps backward velocity (never stacks -285 + -135 = -420 px/s).
    player.build_profile = {"crest_id": "bell"}
    player.position = Vector2(300.0, 200.0)
    player.velocity = Vector2.ZERO
    await physics_frame
    real_foe.global_position = player.global_position + Vector2(64.0, -20.0)
    foe_hp_before = real_foe.hp
    Input.action_press("move_left")
    player._start_attack(&"attack_1", true, Vector2.RIGHT)
    for _step in range(12):
        await physics_frame
        if real_foe.hp < foe_hp_before:
            break
    await physics_frame
    Input.action_release("move_left")
    _check(player.velocity.x <= -135.0 and player.velocity.x >= -200.5,
        "Grounded back-pedal heavy slash caps backward speed at 200 px/s (got %.1f)" % player.velocity.x)
    player.attack_timer = 0.0
    player.position = Vector2(300.0, 150.0)
    player.velocity = Vector2(-285.0, 0.0)
    player.set_meta(&"pending_hit_recoil_x", -135.0)
    player.set_meta(&"pending_hit_recoil_gen", int(player.combat_effect_generation))
    player.attack_timer = 0.12
    player.wall_jump_lock = 0.0
    # Test direct full-speed -285 px/s retreat entering _update_attack before move_and_slide:
    player.set_physics_process(false)
    player.velocity = Vector2(-285.0, 0.0)
    player._update_attack(0.016)
    _check(is_equal_approx(player.velocity.x, -285.0) and absf(player.velocity.x) <= player.speed + 0.01,
        "Full-speed -285 px/s kiting retreat never stacks heavy recoil beyond run speed (-420 px/s prevented)")
    real_foe.free()
    recoil_floor.free()
    player.position = Vector2(300.0, 200.0)
    player.velocity = Vector2.ZERO
    feel.set_accessibility({"hitstop_duration": 1.0, "camera_shake": 1.0, "flash_enabled": true, "vibration_enabled": true, "vibration_strength": 1.0})

    # 7. Heal completion tactile burst (zero hitstop, trauma + warm flash + rumble), #844 overlay freeze, & C02 partial refund.
    player._reset_traversal_state()
    player.build_profile = {"crest_id": "crimson", "heal_airborne": true, "heal_interrupt_loss_ratio": 0.5}
    player.heal_amount = 1
    player.heal_duration = 0.55
    player.heal_energy_cost = 60
    player.hp = player.max_hp - 2
    player.energy = 100
    player.heal_cooldown = 0.0
    feel.starts.clear(); feel.stop_requests.clear(); feel.stop_extend_requests.clear(); feel.trauma_requests.clear(); feel.flash_requests.clear()
    feel.clock_usec += 250000
    await _new_frame(feel)
    _check(player._try_heal(), "Heal feedback fixture starts crimson bind")
    player._update_heal(player.heal_duration)
    _check(feel.stop_requests.is_empty() and feel.stop_extend_requests.is_empty() and is_equal_approx(Engine.time_scale, 1.0)
        and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.10)
        and feel.flash_requests.size() == 1 and is_equal_approx(float(feel.flash_requests[0].alpha), 0.07) and feel.starts.size() == 1,
        "Single-mask heal completion emits zero hitstop, 0.10 trauma, 0.07 warm flash and light rumble")
    player.heal_amount = 2
    player.hp = player.max_hp - 2
    player.energy = 100
    player.heal_cooldown = 0.0
    feel.starts.clear(); feel.stop_requests.clear(); feel.stop_extend_requests.clear(); feel.trauma_requests.clear(); feel.flash_requests.clear()
    feel.clock_usec += 250000
    await _new_frame(feel)
    _check(player._try_heal(), "Heal feedback fixture starts 2-mask bind")
    player._update_heal(player.heal_duration)
    _check(feel.stop_requests.is_empty() and feel.stop_extend_requests.is_empty() and is_equal_approx(Engine.time_scale, 1.0)
        and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.14),
        "Two-mask heal completion emits zero hitstop and 0.14 trauma")
    # Multi-step channel across #844 ui_input_locked freeze + C02 partial refund on active-move cancel:
    player.heal_amount = 1
    player.hp = player.max_hp - 2
    player.energy = 80
    player.heal_cooldown = 0.0
    feel.trauma_requests.clear()
    _check(player._try_heal() and player.energy == 20 and player.heal_reserved_cost == 60,
        "Active-move interrupt fixture reserves 60 thread up front")
    player._update_heal(0.25)
    var remaining_mid_bind: float = player.heal_timer
    player.ui_input_locked = true
    player._tick_ui_locked_state()
    player._tick_ui_locked_state()
    _check(is_equal_approx(player.heal_timer, remaining_mid_bind) and player.heal_reserved_cost == 60 and player.energy == 20,
        "Overlay lock (#844) freezes active heal channel without premature settlement")
    player.ui_input_locked = false
    Input.action_press("move_right")
    player._update_heal(0.016)
    Input.action_release("move_right")
    _check(player.heal_timer <= 0.0 and player.energy == 50 and feel.trauma_requests.size() == 1 and is_equal_approx(feel.trauma_requests[0], 0.08),
        "Post-overlay movement cancellation settles C02 50% refund (20->50) and emits 0.08 snap trauma")

    for mark in get_nodes_in_group(VISUAL_POLICY.CONTACT_GROUP):
        mark.free()
    feel.set_accessibility({"hitstop_duration": feel.DEFAULT_HITSTOP_DURATION, "camera_shake": 1.0, "flash_enabled": true})
    feel.cancel_hitstop()
    player._reset_traversal_state()
    player.build_profile = {}
