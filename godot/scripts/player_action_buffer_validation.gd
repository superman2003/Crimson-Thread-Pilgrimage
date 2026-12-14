extends SceneTree
## Real InputMap edges and controller physics on solid ground. No chapter/playthrough claim.
class ProbePlayer extends "res://scripts/player_controller.gd":
    var strike_count := 0
    var dash_count := 0
    func _start_attack(animation: StringName, traversal: bool = true, queued_direction: Vector2 = Vector2.ZERO) -> void:
        super._start_attack(animation, traversal, queued_direction)
        strike_count += 1
    func _start_dash() -> void:
        super._start_dash()
        dash_count += 1
    func _play_sfx(_key: String, _volume: float = -6.0, _pitch: float = 1.0, _voice_key: String = "", _priority_override: int = -1) -> void:
        pass

class HurtProbe extends Node2D:
    var hp := 5
    var is_boss := false
    func take_hit(damage: int, _direction: int) -> void:
        hp -= damage

const PAUSE := preload("res://scripts/pause_menu.gd")

var checks := 0
var failures: Array[String] = []
var player: ProbePlayer

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures.append(label)

func _frames(count: int) -> void:
    for index in range(count):
        await physics_frame
        await process_frame

func _reset() -> void:
    for action in ["attack", "dash", "hook", "skill_1", "bell_guard", "jump", "aim_up", "aim_down", "move_left", "move_right"]:
        Input.action_release(action)
    player.ui_input_locked = false
    player.restore_at_save_point()
    player.respawn_at(Vector2(300, 300))
    await _frames(4)
    player.strike_count = 0
    player.dash_count = 0

func _run() -> void:
    var floor_body := StaticBody2D.new()
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(4000, 20)
    shape.shape = rectangle
    floor_body.position = Vector2(1000, 310)
    floor_body.add_child(shape)
    root.add_child(floor_body)
    # Use the production scene's collision, hitbox, sprite, and camera nodes.
    var scene := load("res://scenes/Player.tscn") as PackedScene
    var instance := scene.instantiate() as CharacterBody2D
    instance.set_script(ProbePlayer)
    player = instance
    root.add_child(player)
    player.feel = null
    await _reset()
    _check(player.is_on_floor(), "Fixture has real floor contact")
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.05
    Input.action_press("aim_up")
    Input.action_press("attack")
    await _frames(1)
    _check(player.buffered_action == &"attack" and player.strike_count == 0, "Recovery retains a fresh attack press")
    Input.action_release("attack")
    Input.action_release("aim_up")
    await _frames(5)
    _check(player.strike_count == 1 and player.current_attack_direction == Vector2.UP, "Released buffered press fires once with original upward aim")
    _check(player.buffered_action == &"", "Executed attack consumes its pending command")
    await _frames(30)
    _check(player.strike_count == 1, "An executed command never repeats after recovery")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    Input.action_press("attack")
    await _frames(32)
    _check(player.strike_count == 0 and player.buffered_action == &"", "Early input expires and holding does not auto attack")

    await _reset()
    player.dash_cooldown = 0.05
    Input.action_press("move_left")
    Input.action_press("dash")
    await _frames(1)
    _check(player.buffered_action == &"dash" and player.dash_count == 0, "Dash cooldown retains a nearby press")
    Input.action_release("dash")
    Input.action_release("move_left")
    Input.action_press("move_right")
    await _frames(4)
    _check(player.dash_count == 1 and player.facing == -1 and player.velocity.x < 0, "Dash preserves pressed direction despite a later turn")
    await _frames(45)
    _check(player.dash_count == 1, "Dash command remains single use")

    await _reset()
    player.dash_cooldown = 0.4
    Input.action_press("dash")
    await _frames(32)
    _check(player.dash_count == 0, "Expired cooldown input does not dash later")
    player.dash_unlocked = false
    Input.action_release("dash")
    await _frames(2)
    Input.action_press("dash")
    await _frames(1)
    _check(player.buffered_action == &"" and player.dash_count == 0, "Locked ability cannot enqueue a dash")
    player.dash_unlocked = true

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    # Still inside the active frames: the recovery (where a dash would cut the
    # swing at once, see melee_recovery) has not started yet.
    player.attack_timer = 0.2
    Input.action_press("attack")
    await _frames(1)
    Input.action_release("attack")
    Input.action_press("dash")
    await _frames(1)
    _check(player.buffered_action == &"dash", "New dash replaces the pending attack")
    Input.action_release("dash")
    await _frames(6)
    _check(player.dash_count == 1 and player.strike_count == 0, "Only the latest command runs")

    await _reset()
    Input.action_press("attack")
    Input.action_press("dash")
    await _frames(1)
    _check(player.dash_count == 1 and player.strike_count == 0, "Same tick preserves dash priority")

    # C01: the hook is buffered like the nail instead of being dropped.
    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.05
    Input.action_press("hook")
    await _frames(1)
    _check(player.buffered_action == &"hook" and player.strike_count == 0, "Swing recovery retains a fresh hook press")
    Input.action_release("hook")
    await _frames(5)
    _check(player.strike_count == 1 and player.current_attack == &"hook_throw" and player.buffered_action == &"", "Buffered hook throws once after the swing")
    await _frames(40)
    _check(player.strike_count == 1, "A buffered hook never repeats")

    await _reset()
    player.attack_cancel_lock = 0.2
    Input.action_press("hook")
    await _frames(1)
    Input.action_release("hook")
    _check(player.strike_count == 0 and player.buffered_action == &"hook", "Owed recovery holds the hook press")
    var waited := 0
    while player.strike_count == 0 and waited < 30:
        await _frames(1)
        waited += 1
    _check(player.strike_count == 1 and player.current_attack == &"hook_throw" and player.attack_cancel_lock == 0.0, "Hook waits out an owed recovery longer than the buffer, then throws")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.5
    Input.action_press("hook")
    await _frames(40)
    _check(player.strike_count == 0 and player.buffered_action == &"", "Early hook press expires and holding does not auto throw")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.06
    Input.action_press("hook")
    await _frames(1)
    Input.action_release("hook")
    Input.action_press("attack")
    await _frames(1)
    Input.action_release("attack")
    _check(player.buffered_action == &"attack", "A later attack replaces the pending hook")
    await _frames(6)
    _check(player.strike_count == 1 and player.current_attack == &"attack_1", "Only the latest of hook and attack runs")

    await _reset()
    player.dash_timer = 0.05
    Input.action_press("hook")
    await _frames(1)
    Input.action_release("hook")
    await _frames(6)
    _check(player.strike_count == 1 and player.current_attack == &"hook_throw", "Hook pressed at the end of a dash throws when the dash ends")

    # A dash that cut a recovery leaves debt; a hook pressed at the start of
    # that dash (longer than the buffer) still waits for the debt, not dropped.
    await _reset()
    player.dash_timer = 0.16
    player.attack_cancel_lock = 0.3
    Input.action_press("hook")
    await _frames(1)
    Input.action_release("hook")
    waited = 0
    while player.strike_count == 0 and waited < 40:
        await _frames(1)
        waited += 1
    _check(player.strike_count == 1 and player.current_attack == &"hook_throw" and player.attack_cancel_lock == 0.0, "Hook pressed early in a recovery-cancelling dash throws once the debt is paid")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.05
    Input.action_press("attack")
    await _frames(1)
    player.ui_input_locked = true
    _check(player.buffered_action == &"", "Opening overlay clears the queue immediately")
    Input.action_release("attack")
    await _frames(10)
    player.ui_input_locked = false
    await _frames(10)
    _check(player.strike_count == 0, "Closing overlay cannot replay its old command")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    Input.action_press("attack")
    await _frames(1)
    Input.action_release("attack")
    player.take_damage(1, player.global_position + Vector2(50, 0))
    _check(player.buffered_action == &"", "Accepted damage clears pending combat input")
    await _frames(70)
    _check(player.strike_count == 0, "Damage recovery cannot replay a cleared attack")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.05
    Input.action_press("attack")
    await _frames(1)
    Input.action_release("attack")
    player.arrival_guard_timer = 0.5
    player.take_damage(1, player.global_position + Vector2(50, 0))
    _check(player.buffered_action == &"attack", "Ignored arrival damage does not erase a valid command")
    await _frames(5)
    _check(player.strike_count == 1, "Buffered attack still executes after ignored damage")

    await _reset()
    player._start_attack(&"attack_1")
    player.strike_count = 0
    player.attack_timer = 0.05
    Input.action_press("move_left")
    Input.action_press("attack")
    await _frames(1)
    Input.action_release("attack")
    Input.action_release("move_left")
    Input.action_press("move_right")
    await _frames(4)
    _check(player.strike_count == 1 and player.facing == -1, "Horizontal buffered strike preserves facing")
    _check(player.attack_hitbox.position.x < 0, "Queued strike hitbox agrees with preserved facing")

    for boundary in ["prepare_region_handoff", "restore_at_save_point", "_hard_respawn"]:
        await _reset()
        player._start_attack(&"attack_1")
        player.strike_count = 0
        Input.action_press("attack")
        await _frames(1)
        Input.action_release("attack")
        player.call(boundary)
        _check(player.buffered_action == &"", boundary + " clears pending combat input")
        await _frames(10)
        _check(player.strike_count == 0, boundary + " cannot replay a stale attack")

    await _reset()
    player.selected_skill = {"id":"cleave","kind":"melee","energy_cost":1,"windup":0.12,"active":0.12,"recovery":0.24,"cooldown":0.0}
    player.energy = 100
    player.skill_cooldown = 0.0
    _check(player.cast_selected_skill(), "A real skill can start for recovery dash")
    for i in range(40):
        if player.attack_timer <= 0.131:
            break
        await _frames(1)
    _check(player.attack_timer > 0.1 and player.attack_timer < 0.14, "Dash press is inside the bounded grace only")
    Input.action_press("move_left")
    Input.action_press("dash")
    await _frames(1)
    _check(player.dash_count == 0 and player.attack_timer > 0.0, "Late press does not interrupt the skill")
    Input.action_release("dash")
    Input.action_release("move_left")
    Input.action_press("move_right")
    for i in range(16):
        if player.attack_timer <= 0.0:
            break
        await _frames(1)
    _check(player.attack_timer <= 0.0, "Skill recovery actually finished")
    _check(player.dash_count == 0, "No dash before the next legal movement frame")
    await _frames(1)
    _check(player.dash_count == 1 and player.facing == -1, "Late skill press survives to the first legal tick in the pressed direction")
    await _frames(26)
    _check(player.dash_count == 1, "A resumed dash never repeats the input")

    await _reset()
    player.skill_cooldown = 0.0
    _check(player.cast_selected_skill(), "A real second skill can start")
    for i in range(40):
        if player.attack_timer <= 0.201:
            break
        await _frames(1)
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    await _frames(28)
    _check(player.dash_count == 0 and player.buffered_action == &"", "Earlier press still expires; grace cannot queue across long recovery")

    var authored_catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/build_catalog.json"))
    await _verify_cleave_handoff(authored_catalog.skills.cleave.duplicate(true))
    await _reset()
    var quick_ward: Dictionary = authored_catalog.skills.ward.duplicate(true)
    var quick_modifiers: Dictionary = quick_ward.branches.b.modifiers
    quick_ward.id = "ward"
    for property: String in ["duration", "recovery"]:
        quick_ward[property] = float(quick_ward[property]) + float(quick_modifiers[property])
    player.configure_selected_skill(quick_ward)
    player.energy = 100
    player.skill_cooldown = 0.0
    _check(player.cast_selected_skill(), "Authored quick ward starts")
    for i in range(25):
        if player.guard_timer > 0.0:
            break
        await _frames(1)
    _check(player.guard_timer > 0.0, "Authored ward reached the guard window")
    var guard_hp: int = player.hp
    player.take_damage(1, player.global_position + Vector2(80.0 * player.facing, 0), true)
    _check(player.hp == guard_hp and player.guard_contact_grace and player.hurt_timer > player.attack_timer,
        "Normal guard block shortens the skill while a longer action lock remains")
    Input.action_press("move_left")
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    Input.action_release("move_left")
    Input.action_press("move_right")
    _check(player.dash_count == 0 and player.hurt_timer > 0.0, "A press cannot cancel guard-hit recovery")
    for i in range(12):
        if player.hurt_timer <= 0.0:
            break
        _check(player.dash_count == 0, "No dash during an active guard-hit lock")
        await _frames(1)
    _check(player.hurt_timer <= 0.0 and player.dash_count == 1 and player.facing == -1,
        "Quick-ward dash fires at the first legal tick facing the pressed direction")
    await _frames(20)
    _check(player.dash_count == 1, "Guard-hit dash is single use")

    await _reset()
    player.action_buffer_time = 0.0
    Input.action_press("attack")
    await _frames(1)
    _check(player.strike_count == 1, "Zero buffer keeps immediate input usable")
    player.action_buffer_time = 0.1
    for landed in [false, true]:
        await _reset()
        player.selected_skill = {"id":"cleave","kind":"melee","energy_cost":1,
            "windup":.12,"active":.12,"recovery":.24,"cooldown":0.0}
        player.energy = 100
        player.skill_cooldown = 0.0
        player._start_attack(&"attack_1")
        player.attack_timer = .211
        player.confirmed_basic_wound = landed
        var before := player.last_skill_cast_serial
        player.set_physics_process(false)
        Input.action_press("skill_1")
        player._sample_action_input(.000833)
        Input.action_release("skill_1")
        await _frames(2)
        _check((player.buffered_action == &"skill_1") == landed, "Only a confirmed ground strike queues L in hitstop")
        player.set_physics_process(true)
        await _frames(6)
        _check(player.attack_timer > 0.0 and player.last_skill_cast_serial == before,
            "The skill does not cut the original strike")
        await _frames(12)
        _check(player.last_skill_cast_serial == before + (1 if landed else 0),
            "Confirmed skill fires once after recovery; a whiff never queues")
    # Real melee overlap with an HP-changing fixture. Bell conversion may
    # change the animation, but only the basic input earns a follow-up.
    for input_kind in [&"attack_1", &"attack_2"]:
        await _reset()
        player.build_profile["crest_id"] = "bell"
        player.skill_cooldown = 0.0
        player.set_physics_process(false)
        player.facing = 1
        player._start_attack(input_kind, true, Vector2.RIGHT)
        var target := HurtProbe.new()
        target.position = player.position + Vector2(65, -40)
        target.add_to_group("enemy")
        root.add_child(target)
        player._apply_attack_hits()
        _check(target.hp < 5 and player.current_attack == &"attack_2"
            and player.confirmed_basic_wound == (input_kind == &"attack_1"),
            "Bell's transformed basic (not a direct heavy strike) confirms the wound")
        target.free()
        Input.action_press("skill_1")
        player._sample_action_input(.01)
        Input.action_release("skill_1")
        _check((player.buffered_action == &"skill_1") == (input_kind == &"attack_1"),
            "Only Bell's basic input queues a follow-up")
        player.set_physics_process(true)
        await _frames(2)
    player.build_profile.erase("crest_id")

    await _reset()
    player.build_system = preload("res://scripts/build_system.gd").new()
    player.energy = 100
    player.skill_cooldown = 0.0
    player._start_attack(&"attack_1")
    player.confirmed_basic_wound = true
    player.set_physics_process(false)
    player.buffered_action = &"hook"
    player.action_buffer_timer = .11
    player.build_system.cooldowns["cleave"] = 1.0
    Input.action_press("skill_1")
    player._sample_action_input(.01)
    Input.action_release("skill_1")
    _check(player.buffered_action == &"hook" and is_equal_approx(player.action_buffer_timer, .10)
        and player.build_system.cooldowns.cleave == 1.0,
        "Live build cooldown preserves a previously buffered hook and is read-only")
    await _frames(2)
    player.build_system.cooldowns.clear()
    player._clear_action_buffer()
    player.position = Vector2(3100, 300)
    player.velocity = Vector2(0, 200)
    player.move_and_slide()
    _check(not player.is_on_floor() and player.confirmed_basic_wound,
        "Player has left the ground after a confirmed hit")
    Input.action_press("skill_1")
    player._sample_action_input(.01)
    Input.action_release("skill_1")
    _check(player.buffered_action == &"skill_1", "A grounded wound continues into a ready air-legal skill off the edge")
    var off_edge_serial := player.last_skill_cast_serial
    player.set_physics_process(true)
    await _frames(40)
    _check(player.last_skill_cast_serial == off_edge_serial + 1,
        "The queued off-edge skill fires exactly once after the original swing")
    player.build_system = null

    await _reset()
    player.set_physics_process(false)
    # Check equal simulated timeout across different physics rates.
    for rate in [30, 60, 120]:
        Input.action_release("attack")
        await _frames(2)
        Input.action_press("attack")
        player._sample_action_input(1.0 / rate)
        Input.action_release("attack")
        await _frames(2)
        for tick in range(int(ceil(0.11 * rate))):
            player._sample_action_input(1.0 / rate)
        _check(player.buffered_action == &"", "Timeout uses seconds at %d Hz" % rate)

    for action in ["attack", "dash", "hook", "skill_1", "bell_guard", "jump", "aim_up", "aim_down", "move_left", "move_right"]:
        Input.action_release(action)
    await _verify_r2_guard_airjump_tool()
    await _verify_pause_resume_heal()
    await _verify_start_resume_does_not_start_heal()
    # Native skill tests can create real voices even when _play_sfx is stubbed.
    var retirement := preload("res://scripts/audio_retirement.gd")
    retirement.retire_tree(player)
    player.queue_free()
    floor_body.queue_free()
    await _frames(3)
    preload("res://scripts/audio_director.gd")._stream_cache.clear()
    _check(await retirement.drain(self), "Input fixture releases real skill audio before exit")
    for failure in failures: push_error(failure)
    print("PLAYER_ACTION_BUFFER checks=%d failures=%d" % [checks, failures.size()])
    quit(0 if failures.is_empty() else 1)


func _verify_cleave_handoff(cleave: Dictionary) -> void:
    cleave.id = "cleave"
    for ticks: int in [6, 7]:
        await _reset()
        player.configure_selected_skill(cleave)
        player.energy = 100
        player.skill_cooldown = 0.0
        _check(player.cast_selected_skill(), "Cleave starts for the basic handoff")
        for frame in range(45):
            if player.attack_timer <= ticks / 60.0:
                break
            await _frames(1)
        _check(player.attack_timer > (ticks - 1) / 60.0 and player.attack_timer <= ticks / 60.0,
            "Cleave has exactly %d physics ticks left" % ticks)
        var before := player.strike_count
        Input.action_press("move_left")
        Input.action_press("attack")
        await _frames(1)
        Input.action_release("move_left")
        await _frames(ticks - 1)
        _check(player.strike_count == before and player.attack_timer == 0.0, "Basic never interrupts cleave")
        await _frames(1)
        var expected := before + int(ticks == 6)
        var first_legal := player.strike_count
        _check(first_legal == expected and (ticks == 7 or player.current_attack_direction == Vector2.LEFT),
            "Only a press within 100ms starts a basic on the first legal tick with its original aim")
        await _frames(30)
        Input.action_release("attack")
        _check(player.strike_count == first_legal and player.buffered_action == &"", "Held input never repeats or fires late")


func _resume_button(down: bool, index: JoyButton = JOY_BUTTON_B) -> void:
    var event := InputEventJoypadButton.new()
    event.device = 0
    event.button_index = index
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()


func _verify_pause_resume_heal() -> void:
    for repress in [false, true]:
        await _reset()
        player.dash_unlocked = true
        player.hp = player.max_hp - 1
        player.energy = player.max_energy
        var hp_before := player.hp
        var energy_after := player.max_energy - player.heal_energy_cost
        Input.action_press("heal")
        await _frames(2)
        Input.action_release("heal")
        var frozen_timer := player.heal_timer
        _check(frozen_timer > 0.0 and player.energy == energy_after, "A real heal starts and reserves thread before pause")
        var menu := PAUSE.open(root)
        await _frames(6)
        _check(is_instance_valid(menu) and paused and is_equal_approx(player.heal_timer, frozen_timer), "Pause preserves the reserved heal and freezes its timer")
        _resume_button(true)
        await _frames(2)
        _check(not paused and player.heal_timer > 0.0 and player.energy == energy_after and player.dash_count == 0,
            "The B press that resumes play neither interrupts the heal nor dashes")
        _resume_button(false)
        await _frames(2)
        if repress:
            _resume_button(true)
            await _frames(2)
            _resume_button(false)
            _check(player.heal_timer == 0.0 and player.hp == hp_before, "A fresh B press after resume can still interrupt a heal")
        else:
            await _frames(65)
            _check(player.hp == hp_before + player.heal_amount and player.energy == energy_after,
                "Resumed heal finishes and restores HP with exactly one reservation")
        for key in [&"pause_resume_input_event", &"pause_resume_physics_frame", &"pause_suppress_frame", &"gamepad_chord_frame"]:
            if root.has_meta(key):
                root.remove_meta(key)


func _verify_start_resume_does_not_start_heal() -> void:
    await _reset()
    var start_binding := InputEventJoypadButton.new()
    start_binding.button_index = JOY_BUTTON_START
    InputMap.action_add_event(&"heal", start_binding)
    player.hp = player.max_hp - 1
    player.energy = player.max_energy
    PAUSE.open(root)
    await _frames(6)
    _check(paused and player.heal_timer == 0.0, "Remapped Start fixture begins paused without a heal")
    _resume_button(true, JOY_BUTTON_START)
    await _frames(3)
    _check(not paused and player.energy == player.max_energy and player.heal_timer == 0.0 and player.heal_reserved_cost == 0,
        "Start used to resume does not start its remapped heal or reserve thread")
    _resume_button(false, JOY_BUTTON_START)
    await _frames(3)
    _resume_button(true, JOY_BUTTON_START)
    await _frames(3)
    _check(player.heal_timer > 0.0 and player.energy == player.max_energy - player.heal_energy_cost,
        "A fresh remapped Start press still starts healing")
    _resume_button(false, JOY_BUTTON_START)
    await _frames(75)
    await _reset()
    player.hp = player.max_hp - 1
    player.energy = player.max_energy
    _check(bool(player.get_heal_readiness().available), "Independent Heal control starts ready")
    var independent := InputEventKey.new()
    independent.physical_keycode = KEY_F7
    InputMap.action_add_event(&"heal", independent)
    PAUSE.open(root)
    await _frames(6)
    _resume_button(true, JOY_BUTTON_START)
    var press := independent.duplicate() as InputEventKey
    press.pressed = true
    Input.parse_input_event(press)
    Input.flush_buffered_events()
    await _frames(3)
    _check(not paused and player.heal_timer > 0.0 and player.energy == player.max_energy - player.heal_energy_cost,
        "An independent keyboard Heal after Start in the same tick still reserves thread")
    _resume_button(false, JOY_BUTTON_START)
    Input.parse_input_event(independent)
    Input.flush_buffered_events()
    InputMap.action_erase_event(&"heal", independent)
    InputMap.action_erase_event(&"heal", start_binding)
    for key in [&"pause_resume_input_event", &"pause_resume_physics_frame", &"pause_suppress_frame", &"gamepad_chord_frame"]:
        if root.has_meta(key):
            root.remove_meta(key)


func _verify_r2_guard_airjump_tool() -> void:
    player.set_physics_process(true)
    # 1. bell_guard input buffering during cooldown + pause-resume suppression.
    await _reset()
    player.bell_guard_unlocked = true
    player.energy = 100
    player.guard_cooldown = 0.05
    Input.action_press("bell_guard")
    await _frames(1)
    _check(player.buffered_action == &"bell_guard" and player.guard_timer <= 0.0, "Guard cooldown retains a fresh bell_guard press")
    Input.action_release("bell_guard")
    await _frames(5)
    _check(player.guard_timer > 0.0 and player.buffered_action == &"", "Buffered bell_guard executes once cooldown expires")

    await _reset()
    player.bell_guard_unlocked = true
    player.energy = 100
    root.set_meta("pause_resume_physics_frame", Engine.get_physics_frames() + 1)
    Input.action_press("bell_guard")
    await _frames(1)
    Input.action_release("bell_guard")
    root.remove_meta("pause_resume_physics_frame")
    _check(player.guard_timer <= 0.0 and player.buffered_action == &"", "bell_guard ignores pause-resume physics frame edge")

    # 2. bell_guard cancels basic melee recovery (and forbids ground/air jump during guard).
    await _reset()
    player.bell_guard_unlocked = true
    player.energy = 100
    player._start_attack(&"attack_1")
    player.attack_timer = 0.08
    var cancels_before := player.recovery_cancel_count
    Input.action_press("bell_guard")
    await _frames(1)
    Input.action_release("bell_guard")
    _check(player.guard_timer > 0.0 and player.attack_timer == 0.0 and player.recovery_cancel_count == cancels_before + 1 and player.attack_cancel_lock > 0.0,
        "bell_guard cancels melee recovery and records owed attack_cancel_lock")
    Input.action_press("jump")
    await _frames(2)
    Input.action_release("jump")
    _check(player.is_on_floor() and player.velocity.y >= 0.0, "Active guard forbids ground jump to prevent locked midair drift")

    # 3. bell_guard parry guard_contact_grace allows early release by active counter-attack/dash/jump.
    for counter_action in ["attack", "dash", "jump"]:
        await _reset()
        player.bell_guard_unlocked = true
        player.energy = 100
        player.facing = 1
        _check(player._try_guard(), counter_action + " parry fixture begins bell_guard")
        player.take_damage(1, player.global_position + Vector2(80, 0), true)
        _check(player.guard_contact_grace and player.guard_grace_cancelable and player.hurt_timer > 0.0,
            counter_action + " bell_guard parry grants cancelable guard_contact_grace")
        var before_strikes := player.strike_count
        var before_dashes := player.dash_count
        Input.action_press(counter_action)
        await _frames(2)
        Input.action_release(counter_action)
        var acted := (player.strike_count > before_strikes) if counter_action == "attack" else ((player.dash_count > before_dashes) if counter_action == "dash" else (player.velocity.y < 0.0))
        _check(acted and not player.guard_contact_grace and player.hurt_timer == 0.0,
            "Active " + counter_action + " releases bell_guard contact grace immediately")

    # 4. Midair double jump consumes jump_buffer_timer pressed during late air dash.
    await _reset()
    player.double_jump_unlocked = true
    player.position = Vector2(300, 120)
    player.velocity = Vector2.ZERO
    player.move_and_slide()
    player.air_jump_available = true
    player.coyote_timer = 0.0
    player.dash_timer = 0.04
    Input.action_press("jump")
    await _frames(1)
    Input.action_release("jump")
    _check(player.jump_buffer_timer > 0.0 and player.air_jump_available, "Air jump press during late dash is buffered")
    await _frames(4)
    _check(not player.air_jump_available and player.velocity.y < -300.0, "Buffered midair double jump executes as soon as air dash finishes")

    # 5. Tool throw has short windup (0.10s) followed by jump/dash-cancelable recovery (0.18s).
    await _reset()
    player.energy = 100
    _check(player.cast_tool({"id": "lure", "kind": "tool", "damage": 0, "range": 180.0, "duration": 0.5}), "Tool throw starts")
    _check(is_equal_approx(player.attack_windup, 0.10) and is_equal_approx(player.attack_duration, 0.28), "Tool throw uses 0.10s windup and 0.18s recovery")
    Input.action_press("jump")
    await _frames(2)
    Input.action_release("jump")
    _check(player.attack_timer > 0.0 and player.is_on_floor(), "Jump cannot cancel tool during its 0.10s windup")
    player.jump_buffer_timer = 0.0
    await _frames(6)
    _check(player._attack_recovery_cancelable(), "Tool enters cancelable recovery after 0.10s windup")
    Input.action_press("dash")
    await _frames(2)
    Input.action_release("dash")
    _check(player.dash_count == 1 and player.attack_timer == 0.0 and player.active_skill.is_empty(), "Dash cancels tool recovery and clears active_skill cleanly")
    for action in ["attack", "dash", "hook", "skill_1", "bell_guard", "jump", "aim_up", "aim_down", "move_left", "move_right"]:
        Input.action_release(action)
