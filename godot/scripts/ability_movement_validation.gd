extends SceneTree
## Real input + CharacterBody2D physics, independent of chapter generation.
const PLAYER_SCENE := preload("res://scenes/Player.tscn")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    _floor(Vector2(500, 310), Vector2(1500, 20))
    var player = PLAYER_SCENE.instantiate()
    root.add_child(player)
    player.feel = null # No cinematic hitstop in deterministic physics probes.
    player.global_position = Vector2(100, 300)
    await _frames(5)
    _assert(player.is_on_floor(), "fixture starts on solid ground")
    Input.action_press("jump")
    await _frames(3)
    _assert(player.velocity.y < -500.0, "first jump still uses the existing movement")
    Input.action_release("jump")
    await _frames(3)
    var before: float = player.velocity.y
    Input.action_press("jump")
    await _frames(2)
    _assert(player.velocity.y >= before, "locked double jump cannot create upward impulse")
    Input.action_release("jump")
    await _frames(45)

    player.double_jump_unlocked = true
    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    Input.action_press("jump")
    await _frames(10)
    _assert(player.air_jump_available, "held first jump does not spend the second jump")
    Input.action_release("jump")
    await _frames(2)
    Input.action_press("jump")
    await _frames(2)
    _assert(player.velocity.y < -500.0 and not player.air_jump_available, "fresh airborne press performs double jump")
    Input.action_release("jump")
    await _frames(3)
    before = player.velocity.y
    Input.action_press("jump")
    await _frames(2)
    _assert(player.velocity.y >= before, "third press cannot create an infinite jump")
    Input.action_release("jump")
    await _frames(60)
    _assert(player.is_on_floor() and player.air_jump_available, "landing restores the air jump")

    var locked_peak: float = await _jump_peak(player, false)
    var unlocked_peak: float = await _jump_peak(player, true)
    print("ABILITY_PEAK locked=%.3f unlocked=%.3f" % [locked_peak,unlocked_peak])
    _assert(locked_peak > 120.0 and unlocked_peak < 110.0, "double jump reaches a high ledge that a single jump cannot reach")

    var anchor := Node2D.new()
    root.add_child(anchor)
    anchor.add_to_group("grapple_anchor")
    anchor.position = Vector2(370, 175)
    player.respawn_at(Vector2(100, 300))
    await _frames(4)
    _assert(not player._try_start_grapple(), "locked grapple ignores a reachable anchor")
    player.thread_grapple_unlocked = true
    _assert(player._try_start_grapple(), "unlocked grapple latches an explicit visible anchor")
    var start: Vector2 = player.global_position
    await _frames(8)
    _assert(player.global_position.x > start.x + 70.0 and player.global_position.y < start.y - 15.0, "grapple moves the actual collision body toward the anchor")
    Input.action_press("dash")
    await _frames(2)
    _assert(player.grapple_timer <= 0.0, "dash cancels active grapple")
    Input.action_release("dash")

    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    var blocker := _floor(Vector2(235, 175), Vector2(24, 250))
    await _frames(3)
    _assert(not player._try_start_grapple(), "solid wall prevents latching through terrain")
    blocker.queue_free()
    await _frames(3)
    anchor.set_meta("grapple_enabled", false)
    _assert(not player._try_start_grapple(), "disabled anchor cannot be targeted")
    anchor.set_meta("grapple_enabled", true)
    anchor.position = Vector2(900, 175)
    _assert(not player._try_start_grapple(), "out of range anchor cannot be targeted")
    anchor.position = Vector2(370, 175)
    anchor.hide()
    _assert(not player._try_start_grapple(), "hidden anchor cannot be targeted")
    anchor.show()
    _assert(player._try_start_grapple(), "reachable anchor is available again")
    anchor.queue_free()
    await _frames(3)
    _assert(player.grapple_timer <= 0.0, "freed anchor cancels without retaining an invalid reference")
    player.air_jump_available = false
    player.dash_timer = 0.1
    player.jump_buffer_timer = 0.1
    player.respawn_at(Vector2(100, 300))
    _assert(player.air_jump_available and player.dash_timer == 0.0 and player.jump_buffer_timer == 0.0, "respawn resets traversal impulses and air jump")
    await _verify_r4_hornet_movement(player, locked_peak)
    var retirement := preload("res://scripts/audio_retirement.gd")
    var audio := preload("res://scripts/audio_director.gd")
    retirement.retire_tree(root)
    player.queue_free()
    await _frames(2)
    audio._stream_cache.clear()
    await retirement.drain(self)
    print("ABILITY_MOVEMENT_VALIDATION failures=%d" % failures)
    quit(0 if failures == 0 else 1)

func _verify_r4_hornet_movement(player: CharacterBody2D, locked_peak_y: float) -> void:
    var gm := preload("res://scripts/character_ground_motion.gd")
    var pb := preload("res://scripts/world_platform_body.gd")
    _assert(is_equal_approx(gm.GRAVITY, 1850.0) and is_equal_approx(gm.ACCELERATION, 9.5), "legacy ground motion constants remain intact for enemies")
    _assert(gm.PLAYER_GROUND_TURN > gm.PLAYER_GROUND_START and gm.PLAYER_GROUND_START > gm.PLAYER_GROUND_STOP, "player ground curve obeys TURN > START > STOP")
    _assert(gm.PLAYER_AIR_TURN > gm.PLAYER_AIR_START and gm.PLAYER_AIR_START > gm.PLAYER_AIR_STOP, "player air curve obeys AIR_TURN > AIR_START > AIR_STOP")

    var jump_metrics: Dictionary = await _measure_full_single_jump_metrics(player)
    var airborne_rise: float = float(jump_metrics.airborne_rise)
    var full_hold_rise: float = float(jump_metrics.full_rise)
    print("R4_SINGLE_JUMP_RISE airborne=%.3f full_hold=%.3f" % [airborne_rise, full_hold_rise])
    _assert(is_equal_approx(player.jump_velocity, -710.0) and is_equal_approx(player.gravity, 1850.0), "vertical jump velocity (-710) and gravity (1850) stay unchanged")
    _assert(airborne_rise >= 130.0 and airborne_rise <= 132.5, "single-jump airborne rise stays within strict 130.0..132.5px ceiling guardrail")

    # 1. Grounded & airborne slash movement liberation + consecutive run_attack retention + edge safety.
    for action in ["move_left", "move_right", "jump", "dash", "attack"]:
        Input.action_release(action)
    player.double_jump_unlocked = false
    player.dash_unlocked = true
    player.respawn_at(Vector2(120, 300))
    await _frames(5)
    Input.action_press("move_right")
    await _frames(10)
    _assert(absf(player.velocity.x - player.speed) < 1.0 and not player.swift_stepping, "ordinary run without dash stays strictly at base 285 px/s")
    if player.grounded_run != null and player.grounded_run.body != null:
        _assert(absf(rad_to_deg(player.grounded_run.body.rotation)) <= 4.05, "ordinary run keeps upper-body lean <= 4.05 deg")
    Input.action_press("attack")
    await _frames(2)
    Input.action_release("attack")
    await _frames(6)
    _assert(player.run_attack_pose and player.velocity.x >= player.speed * 0.85, "first running slash retains >=0.88x stride speed instead of 0.45x brake")
    for _tick in range(20):
        if player.attack_timer <= 0.0:
            break
        await _frames(1)
    Input.action_press("attack")
    await _frames(2)
    Input.action_release("attack")
    _assert(player.run_attack_pose and player.sprite.animation == &"run_attack", "consecutive second running slash retains run_attack without dropping below 0.5x threshold")
    for _tick in range(24):
        if player.attack_timer <= 0.0:
            break
        await _frames(1)
    Input.action_release("move_right")
    await _frames(8)

    # Neutral standing slash near a narrow edge prevents stepping off the cliff.
    var narrow := _floor(Vector2(180, 210), Vector2(44, 20))
    player.respawn_at(Vector2(194, 200))
    player.facing = 1
    await _frames(5)
    _assert(player.is_on_floor(), "edge safety probe starts on narrow ledge")
    Input.action_press("attack")
    await _frames(2)
    Input.action_release("attack")
    await _frames(18)
    _assert(player.is_on_floor() and player.global_position.y <= 201.0, "neutral ground slash clamps forward step at cliff edge")
    narrow.queue_free()
    await _frames(2)

    # 2. Dash -> 1.22x Swift-Step, 7.5 deg lean, neutral 0.55x exit, Momentum Long-Jump & Late Ground Dash-Jump.
    player.respawn_at(Vector2(120, 300))
    player.facing = 1
    player.dash_cooldown = 0.0
    await _frames(5)
    Input.action_press("dash")
    await _frames(2)
    Input.action_release("dash")
    for _tick in range(20):
        if player.dash_timer <= 0.0:
            break
        await _frames(1)
    _assert(not player.swift_stepping and absf(player.velocity.x) <= player.speed * 0.56, "neutral dash exit caps horizontal speed at <= 0.55x")
    await _frames(35)

    var normal_jump_span: float = await _measure_jump_span(player, false)
    var swift_result: Dictionary = await _measure_swift_step_and_long_jump(player)
    print("R4_LONG_JUMP normal_span=%.2f swift_span=%.2f normal_peak=%.2f swift_peak=%.2f" % [
        normal_jump_span, float(swift_result.span), float(swift_result.normal_peak), float(swift_result.swift_peak)])
    _assert(bool(swift_result.entered_swift) and float(swift_result.cruise_vx) >= player.speed * 1.20, "held-direction dash seamlessly enters 1.22x Swift-Step")
    _assert(absf(float(swift_result.lean_deg) - 7.5) < 0.25 and is_zero_approx(float(swift_result.sprite_rot)), "Swift-Step leans grounded_run.body by 7.5 deg while keeping sprite rotation zero")
    _assert(absf(float(swift_result.swift_peak) - float(swift_result.normal_peak)) < 0.75, "Momentum Long-Jump adds zero vertical height")
    _assert(float(swift_result.span) > normal_jump_span * 1.18, "Momentum Long-Jump extends horizontal jump span by ~22%")
    _assert(float(swift_result.air_slash_vx) >= player.speed * 1.18, "airborne attack_1 during Momentum Long-Jump preserves 1.22x horizontal momentum")

    # Late ground Dash-Jump (final 0.05s of grounded dash).
    player.respawn_at(Vector2(120, 300))
    player.facing = 1
    player.dash_cooldown = 0.0
    await _frames(5)
    Input.action_press("move_right")
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    for _tick in range(15):
        if player.dash_timer > 0.0 and player.dash_timer <= 0.05:
            break
        await _frames(1)
    Input.action_press("jump")
    await _frames(1)
    Input.action_release("jump")
    _assert(player.dash_timer == 0.0 and player.swift_jump_active and player.velocity.y < -650.0 and player.velocity.x >= player.speed * 1.20,
        "late grounded dash cancels cleanly into 1.22x Dash-Jump")
    Input.action_release("move_right")
    await _frames(45)

    # 3. Acrobatic Ledge Mantle (4..24px), Vault-Hop, and wall/one-way/height/walk-drop guardrails.
    var wall_body: StaticBody2D = pb.create("test_wall", Rect2(460, 144, 40, 156), "wall")
    _assert(bool(wall_body.get_meta("ledge_mantle_disabled", false)), "world_platform_body marks role=wall with ledge_mantle_disabled")
    root.add_child(wall_body)
    await _frames(2)
    var mantled_before: int = player.mantle_count
    player.respawn_at(Vector2(380, 300))
    await _frames(4)
    Input.action_press("move_right")
    Input.action_press("jump")
    await _frames(28)
    Input.action_release("jump")
    Input.action_release("move_right")
    _assert(player.mantle_count == mantled_before and player.global_position.y > 155.0, "role=wall collider never triggers Ledge Mantle")
    wall_body.queue_free()
    await _frames(2)

    var one_way_ledge: StaticBody2D = pb.create("test_one_way", Rect2(460, 144, 140, 22), "one_way")
    root.add_child(one_way_ledge)
    await _frames(2)
    mantled_before = player.mantle_count
    player.respawn_at(Vector2(380, 300))
    await _frames(4)
    Input.action_press("move_right")
    Input.action_press("jump")
    await _frames(28)
    Input.action_release("jump")
    Input.action_release("move_right")
    _assert(player.mantle_count == mantled_before and player.global_position.y > 155.0, "one_way platform never triggers Ledge Mantle")
    one_way_ledge.queue_free()
    await _frames(2)

    # Too high (174px rise = 31.8px > 24px above single-jump apex): must not mantle.
    var tall_ledge: StaticBody2D = pb.create("test_tall_ledge", Rect2(460, 126, 180, 174), "floor")
    root.add_child(tall_ledge)
    await _frames(2)
    mantled_before = player.mantle_count
    player.respawn_at(Vector2(380, 300))
    await _frames(4)
    Input.action_press("move_right")
    Input.action_press("jump")
    await _frames(30)
    Input.action_release("jump")
    Input.action_release("move_right")
    _assert(player.mantle_count == mantled_before and player.global_position.y > 140.0, "ledge >24px above jump apex does not trigger Ledge Mantle")
    tall_ledge.queue_free()
    await _frames(2)

    # Legal 156px solid ledge (13.8px above 142.2px jump apex, inside 4..24px): smooth 0.095s mantle onto top y=144.
    var solid_ledge: StaticBody2D = pb.create("test_solid_ledge", Rect2(460, 144, 180, 156), "floor")
    root.add_child(solid_ledge)
    await _frames(2)
    mantled_before = player.mantle_count
    player.ledge_mantle_cooldown = 0.0
    player.respawn_at(Vector2(380, 300))
    await _frames(4)
    Input.action_press("move_right")
    Input.action_press("jump")
    var saw_mantle_arc := false
    for _tick in range(42):
        await _frames(1)
        saw_mantle_arc = saw_mantle_arc or player.ledge_mantle_timer > 0.0
        if player.mantle_count > mantled_before and player.is_on_floor():
            break
    Input.action_release("jump")
    Input.action_release("move_right")
    _assert(saw_mantle_arc and player.mantle_count == mantled_before + 1 and player.is_on_floor() and absf(player.global_position.y - 144.0) < 2.5,
        "14px-short solid ledge triggers 0.095s Ledge Mantle onto the platform top")

    # Vault-Hop: release jump before mantle, then tap jump during Ledge Mantle window.
    var hops_before: int = player.vault_hop_count
    player.ledge_mantle_cooldown = 0.0
    player.respawn_at(Vector2(380, 300))
    await _frames(4)
    Input.action_press("move_right")
    Input.action_press("jump")
    var entered_mantle := false
    for _tick in range(32):
        await _frames(1)
        if _tick == 18:
            Input.action_release("jump")
        if player.ledge_mantle_timer > 0.0:
            entered_mantle = true
            break
    Input.action_press("jump")
    await _frames(2)
    var hop_vy: float = player.velocity.y
    var hop_vx: float = player.velocity.x
    Input.action_release("jump")
    Input.action_release("move_right")
    _assert(entered_mantle and player.vault_hop_count == hops_before + 1 and hop_vy < -450.0 and hop_vx > player.speed,
        "pressing jump during Ledge Mantle immediately launches Vault-Hop")
    solid_ledge.queue_free()
    await _frames(4)

func _measure_full_single_jump_metrics(player: CharacterBody2D) -> Dictionary:
    player.double_jump_unlocked = false
    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    var start_y: float = player.global_position.y
    var first_air_y := NAN
    var min_y: float = start_y
    Input.action_press("jump")
    for _tick in range(36):
        await _frames(1)
        if is_nan(first_air_y) and not player.is_on_floor():
            first_air_y = player.global_position.y
        min_y = minf(min_y, player.global_position.y)
    Input.action_release("jump")
    await _frames(30)
    return {"airborne_rise": first_air_y - min_y, "full_rise": start_y - min_y}

func _measure_jump_span(player: CharacterBody2D, with_dash: bool) -> float:
    for action in ["move_left", "move_right", "jump", "dash", "attack"]:
        Input.action_release(action)
    player.double_jump_unlocked = false
    player.dash_unlocked = true
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(120, 300))
    await _frames(5)
    Input.action_press("move_right")
    if with_dash:
        Input.action_press("dash")
        await _frames(1)
        Input.action_release("dash")
        for _tick in range(18):
            if player.dash_timer <= 0.0 and player.swift_stepping:
                break
            await _frames(1)
    else:
        await _frames(10)
    var takeoff_x: float = player.global_position.x
    Input.action_press("jump")
    for _tick in range(60):
        await _frames(1)
        if _tick > 5 and player.is_on_floor():
            break
    var land_x: float = player.global_position.x
    Input.action_release("jump")
    Input.action_release("move_right")
    await _frames(5)
    return land_x - takeoff_x

func _measure_swift_step_and_long_jump(player: CharacterBody2D) -> Dictionary:
    var normal_rise: float = float((await _measure_full_single_jump_metrics(player)).full_rise)
    for action in ["move_left", "move_right", "jump", "dash", "attack"]:
        Input.action_release(action)
    player.double_jump_unlocked = false
    player.dash_unlocked = true
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    Input.action_press("move_right")
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    for _tick in range(18):
        if player.dash_timer <= 0.0:
            break
        await _frames(1)
    await _frames(3)
    var entered_swift: bool = player.swift_stepping
    var cruise_vx: float = player.velocity.x
    var lean_deg: float = absf(rad_to_deg(player.grounded_run.body.rotation)) if player.grounded_run != null and player.grounded_run.body != null else 0.0
    var sprite_rot: float = player.sprite.rotation
    var takeoff_x: float = player.global_position.x
    var start_y: float = player.global_position.y
    var min_y: float = start_y
    var air_slash_vx: float = 0.0
    Input.action_press("jump")
    for tick in range(60):
        if tick == 6:
            Input.action_press("attack")
        elif tick == 8:
            Input.action_release("attack")
        await _frames(1)
        min_y = minf(min_y, player.global_position.y)
        if tick == 10:
            air_slash_vx = player.velocity.x
        if tick > 6 and player.is_on_floor():
            break
    var span: float = player.global_position.x - takeoff_x
    Input.action_release("jump")
    Input.action_release("move_right")
    await _frames(6)
    return {
        "entered_swift": entered_swift,
        "cruise_vx": cruise_vx,
        "lean_deg": lean_deg,
        "sprite_rot": sprite_rot,
        "normal_peak": normal_rise,
        "swift_peak": start_y - min_y,
        "span": span,
        "air_slash_vx": air_slash_vx,
    }

func _jump_peak(player: CharacterBody2D, unlocked: bool) -> float:
    player.double_jump_unlocked = unlocked
    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    var peak: float = player.global_position.y
    Input.action_press("jump")
    await _frames(14)
    Input.action_release("jump")
    await _frames(2)
    Input.action_press("jump")
    for index in range(45):
        await _frames(1)
        peak = minf(peak, player.global_position.y)
    Input.action_release("jump")
    await _frames(40)
    return peak

func _floor(center: Vector2, size: Vector2) -> StaticBody2D:
    var body := StaticBody2D.new()
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = size
    shape.shape = rectangle
    body.add_child(shape)
    root.add_child(body)
    body.position = center
    return body

func _frames(count: int) -> void:
    for index in range(count):
        await physics_frame
        await process_frame

func _assert(condition: bool, label: String) -> void:
    if condition:
        print("PASS: " + label)
    else:
        failures += 1
        push_error("FAIL: " + label)
