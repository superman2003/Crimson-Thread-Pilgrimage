extends SceneTree
## Real input + CharacterBody2D physics, independent of chapter generation.
const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const GROUND_MOTION := preload("res://scripts/character_ground_motion.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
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

    await _r3_locomotion_checks(player)

    player.queue_free()
    await _frames(2)
    print("ABILITY_MOVEMENT_VALIDATION failures=%d" % failures)
    quit(0 if failures == 0 else 1)


func _release_all() -> void:
    for action in ["jump", "move_left", "move_right", "dash", "hook", "aim_up", "aim_down", "heal"]:
        Input.action_release(action)


func _r3_locomotion_checks(player: CharacterBody2D) -> void:
    # 1. Apex hangtime, asymmetric fall gravity, and airborne heal micro-gravity.
    _assert(is_equal_approx(GROUND_MOTION.GRAVITY, 1850.0) and is_equal_approx(GROUND_MOTION.ACCELERATION, 9.5), "shared ground motion GRAVITY and ACCELERATION constants remain unchanged")
    _assert(is_equal_approx(player.apex_velocity_threshold, 120.0) and is_equal_approx(player.apex_gravity_mult, 0.55) and is_equal_approx(player.fall_gravity_mult, 1.25) and is_equal_approx(player.apex_air_accel_mult, 1.12), "player exposes R3 apex and fall gravity tuning exports")
    player.double_jump_unlocked = false
    player.wall_grip_unlocked = false
    player.dash_unlocked = true
    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    var apex_frames := 0
    var min_y := player.global_position.y
    var peak_fall := 0.0
    Input.action_press("jump")
    for tick in range(60):
        await _frames(1)
        min_y = minf(min_y, player.global_position.y)
        if not player.is_on_floor():
            if absf(player.velocity.y) < player.apex_velocity_threshold:
                apex_frames += 1
            peak_fall = maxf(peak_fall, player.velocity.y)
        elif tick > 10:
            break
    Input.action_release("jump")
    _assert(apex_frames >= 10, "full jump widens apex hangtime window (%d frames)" % apex_frames)
    _assert(300.0 - min_y > 120.0 and 300.0 - min_y < 160.0, "full single jump stays within intended height band (%.1fpx)" % (300.0 - min_y))
    _assert(peak_fall >= 620.0 and peak_fall < 1050.0, "full single jump lands in tier 2 speed band (%.1f px/s)" % peak_fall)

    # Airborne heal micro-gravity hover (<= 40 px/s).
    player.build_profile = {"heal_airborne": true}
    player.hp = player.max_hp - 1
    player.energy = player.max_energy
    player.respawn_at(Vector2(100, 120))
    await _frames(1)
    var heal_started: bool = player._try_heal()
    var max_heal_vy := -INF
    for tick in range(15):
        await _frames(1)
        if player.heal_timer > 0.0:
            max_heal_vy = maxf(max_heal_vy, player.velocity.y)
    _assert(heal_started and player.heal_timer > 0.0 and max_heal_vy <= 40.5 and not player.is_on_floor(), "airborne heal applies micro-gravity hover (max_vy=%.1f)" % max_heal_vy)
    player._interrupt_heal()
    player.build_profile = {}
    player.hp = player.max_hp

    # 2. Separated ground/air/turn curves + upper-body lean + skid dust.
    var dt := 1.0 / 60.0
    var shared_step := GROUND_MOTION.approach_speed(0.0, 285.0, 285.0, dt)
    var ground_start := GROUND_MOTION.approach_player_speed(0.0, 285.0, 285.0, dt, true, false)
    var ground_stop := 285.0 - GROUND_MOTION.approach_player_speed(285.0, 0.0, 285.0, dt, true, false)
    var ground_turn := 285.0 - GROUND_MOTION.approach_player_speed(285.0, -285.0, 285.0, dt, true, false)
    var air_accel := GROUND_MOTION.approach_player_speed(0.0, 285.0, 285.0, dt, false, false)
    var air_apex := GROUND_MOTION.approach_player_speed(0.0, 285.0, 285.0, dt, false, true)
    var air_coast := 285.0 - GROUND_MOTION.approach_player_speed(285.0, 0.0, 285.0, dt, false, false)
    var air_turn := 285.0 - GROUND_MOTION.approach_player_speed(285.0, -285.0, 285.0, dt, false, false)
    _assert(is_equal_approx(shared_step, 285.0 * 9.5 * dt), "legacy approach_speed stays untouched for enemies")
    _assert(ground_turn > ground_start and ground_start > ground_stop and air_turn > air_accel and air_apex > air_accel and air_accel > air_coast, "player horizontal acceleration separates ground/air/turn/apex rates")

    player.respawn_at(Vector2(200, 300))
    await _frames(8)
    Input.action_press("move_right")
    var saw_forward_lean := false
    var sprite_rotated_in_run := false
    for tick in range(18):
        await _frames(1)
        if player.grounded_run != null and player.grounded_run.active:
            if absf(player.sprite.rotation) > 0.0001:
                sprite_rotated_in_run = true
            var deg := rad_to_deg(player.grounded_run.body.rotation)
            if deg > 0.5 and deg <= 4.05:
                saw_forward_lean = true
    Input.action_release("move_right")
    Input.action_press("move_left")
    var saw_skid_dust := false
    var skid_tagged_as_movement_art := false
    for tick in range(10):
        await _frames(1)
        for node in get_nodes_in_group(VISUAL_POLICY.SECONDARY_GROUP):
            if is_instance_valid(node) and not node.is_queued_for_deletion() and node.name == "PlayerSkidDust":
                saw_skid_dust = true
                if node.has_meta("player_movement_art"):
                    skid_tagged_as_movement_art = true
    Input.action_release("move_left")
    _assert(saw_forward_lean and not sprite_rotated_in_run, "running leans only grounded_run.body within 4 deg without rotating sprite")
    _assert(saw_skid_dust and not skid_tagged_as_movement_art, "high-speed reversal emits secondary skid dust without player_movement_art meta")
    await _frames(16)

    # 3. Corner correction: head-bonk clip, wide-ceiling rejection, opposing input rejection, dash ledge nudge & tall wall rejection.
    var ceiling := _floor(Vector2(271, 188), Vector2(120, 24)) # bottom at y=200, left edge at x=211
    await _frames(2)
    player.respawn_at(Vector2(200, 300)) # right edge at 217 -> 6px overlap under left edge of ceiling
    await _frames(5)
    Input.action_press("jump")
    var cleared_head := false
    for tick in range(30):
        await _frames(1)
        if player.global_position.y < 190.0:
            cleared_head = true
            break
    Input.action_release("jump")
    _assert(cleared_head and player.global_position.x < 197.0, "head-bonk corner correction nudges past 6px ceiling clip")
    await _frames(40)

    # Wide ceiling centered over player blocks both sides -> no horizontal shift.
    player.respawn_at(Vector2(271, 300))
    await _frames(5)
    Input.action_press("jump")
    var max_rise_under_wide := 300.0
    for tick in range(25):
        await _frames(1)
        max_rise_under_wide = minf(max_rise_under_wide, player.global_position.y)
    Input.action_release("jump")
    _assert(absf(player.global_position.x - 271.0) < 0.5 and max_rise_under_wide > 275.0, "wide ceiling with both sides blocked does not corner-correct")
    await _frames(30)

    # Holding input into the ceiling block suppresses opposite-direction nudge.
    player.respawn_at(Vector2(200, 300))
    await _frames(5)
    Input.action_press("move_right")
    Input.action_press("jump")
    var pushed_left := false
    for tick in range(15):
        await _frames(1)
        if player.global_position.x < 199.5:
            pushed_left = true
    _release_all()
    _assert(not pushed_left, "head-bonk corner correction refuses to push against held player input")
    ceiling.queue_free()
    await _frames(35)

    # Dash ledge nudge (3px lip) vs tall wall rejection.
    var low_ledge := _floor(Vector2(600, 307), Vector2(200, 20)) # top at y=297 (3px above y=300), left edge x=500
    await _frames(2)
    player.respawn_at(Vector2(455, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    await _frames(16)
    _assert(player.global_position.x > 510.0 and absf(player.global_position.y - 297.0) < 2.5, "dash ledge nudge lifts smoothly over 3px lip onto solid support")
    low_ledge.queue_free()
    await _frames(4)

    var tall_wall := _floor(Vector2(520, 200), Vector2(40, 200)) # left edge x=500, top y=100
    await _frames(2)
    player.respawn_at(Vector2(455, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    await _frames(16)
    _assert(player.global_position.x < 490.0 and absf(player.global_position.y - 300.0) < 2.5, "dash into tall solid wall remains blocked without upward lift")
    tall_wall.queue_free()
    await _frames(4)

    # 4. Three-tier foot-anchored landing weight.
    # Tier 1 (< 620)
    player.respawn_at(Vector2(150, 300))
    await _frames(6)
    Input.action_press("jump")
    await _frames(3)
    Input.action_release("jump")
    for tick in range(50):
        await _frames(1)
        if tick > 4 and player.is_on_floor():
            break
    var land_nodes := player.get_children().filter(func(n): return n.has_meta("player_movement_art") and n.family == "land" and not n.is_queued_for_deletion())
    var foot_err_t1: float = absf(player.sprite.position.y - player.sprite_base_position.y * (player.sprite.scale.y / player.sprite_base_scale.y))
    _assert(player.land_squash_tier == 1 and player.land_squash_peak == Vector2(1.06, 0.94) and foot_err_t1 < 0.05 and land_nodes.size() == 1 and not land_nodes[0].heavy and is_equal_approx(land_nodes[0].size, 88.0), "tier 1 landing applies foot-anchored light squash and 88px soft dust")
    await _frames(18)

    # Tier 2 (620..1050)
    player.respawn_at(Vector2(150, 300))
    await _frames(6)
    Input.action_press("jump")
    await _frames(24)
    Input.action_release("jump")
    for tick in range(60):
        await _frames(1)
        if player.is_on_floor():
            break
    land_nodes = player.get_children().filter(func(n): return n.has_meta("player_movement_art") and n.family == "land" and not n.is_queued_for_deletion())
    _assert(player.land_squash_tier == 2 and player.land_squash_peak == Vector2(1.12, 0.88) and land_nodes.size() == 1 and land_nodes[0].heavy and is_equal_approx(land_nodes[0].size, 128.0), "tier 2 landing applies medium squash and 128px heavy dust")
    await _frames(20)

    # Tier 3 (>= 1050)
    player.respawn_at(Vector2(150, -150))
    for tick in range(90):
        await _frames(1)
        if player.is_on_floor():
            break
    land_nodes = player.get_children().filter(func(n): return n.has_meta("player_movement_art") and n.family == "land" and not n.is_queued_for_deletion())
    var foot_err_t3: float = absf(player.sprite.position.y - player.sprite_base_position.y * (player.sprite.scale.y / player.sprite_base_scale.y))
    _assert(player.land_squash_tier == 3 and player.land_squash_peak == Vector2(1.20, 0.80) and foot_err_t3 < 0.05 and land_nodes.size() == 1 and land_nodes[0].heavy and is_equal_approx(land_nodes[0].size, 156.0) and is_equal_approx(land_nodes[0].duration, 0.28), "tier 3 high fall applies heavy foot-anchored squash and 156px/0.28s dust")
    player._reset_traversal_state()
    _assert(player.land_squash_timer == 0.0 and player.sprite.scale == player.sprite_base_scale and player.sprite.position == player.sprite_base_position, "traversal reset fully restores sprite scale and position")
    await _frames(4)

    # 5. Mobility chain: wall-coyote + ungrippable rejection + progressive wall-jump lock + hook arrival + dash exit taper & ground-dash coyote.
    var grip_wall := _floor(Vector2(720, 150), Vector2(40, 320)) # left face at x=700
    await _frames(2)
    player.wall_grip_unlocked = true
    player.double_jump_unlocked = true
    player.respawn_at(Vector2(676, 180))
    Input.action_press("move_right")
    await _frames(6)
    _assert(player.is_on_wall() and player.wall_coyote_timer > 0.0, "grippable wall refreshes wall_coyote_timer")
    Input.action_release("move_right")
    Input.action_press("move_left")
    await _frames(2)
    _assert(not player.is_on_wall() and player.wall_coyote_timer > 0.0, "brief wall departure preserves wall_coyote_timer")
    Input.action_press("jump")
    await _frames(1)
    Input.action_release("jump")
    Input.action_release("move_left")
    _assert(player.velocity.y < -550.0 and player.velocity.x < -300.0 and player.air_jump_available, "wall-coyote triggers wall jump without consuming air jump")
    # Progressive wall-jump lock: after 0.06s hard lock, steering toward right curves velocity back smoothly.
    Input.action_press("move_right")
    await _frames(3)
    var vx_hard_lock := player.velocity.x
    await _frames(5)
    var vx_soft_steer := player.velocity.x
    Input.action_release("move_right")
    _assert(vx_hard_lock < -380.0 and vx_soft_steer > vx_hard_lock + 25.0, "wall_jump_lock holds initial launch then linearly releases steering")

    # Ungrippable wall never populates wall_coyote_timer.
    grip_wall.set_meta("wall_grip_disabled", true)
    player.respawn_at(Vector2(676, 180))
    Input.action_press("move_right")
    await _frames(6)
    _assert(player.is_on_wall() and player.wall_coyote_timer == 0.0, "ungrippable wall never sets wall_coyote_timer")
    Input.action_release("move_right")
    grip_wall.queue_free()
    await _frames(3)

    # Echo-Hook normal arrival preserves horizontal carry, vault hop, air jump & dash cooldown refresh.
    var hook_anchor := Node2D.new()
    hook_anchor.add_to_group("grapple_anchor")
    hook_anchor.position = Vector2(400, 170)
    root.add_child(hook_anchor)
    player.thread_grapple_unlocked = true
    player.respawn_at(Vector2(220, 260))
    player.facing = 1
    player.air_jump_available = false
    player.dash_cooldown = 0.60
    _assert(player._try_start_grapple(), "hook arrival fixture latches reachable anchor")
    for tick in range(45):
        await _frames(1)
        if player.grapple_timer <= 0.0:
            break
    _assert(player.grapple_timer <= 0.0 and player.grapple_recovery_timer > 0.0 and player.air_jump_available and player.dash_cooldown <= 0.12 and player.velocity.x > 80.0 and player.velocity.y < -150.0, "normal hook arrival carries momentum, vaults upward, refreshes air jump/dash cooldown and keeps recovery")
    hook_anchor.queue_free()
    await _frames(4)

    # Thread-Dash exit velocity taper (neutral vs same-direction) and ground-dash ledge coyote.
    player.dash_unlocked = true
    player.respawn_at(Vector2(150, 300))
    player.facing = 1
    await _frames(5)
    var dash_start_x := player.global_position.x
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    for tick in range(20):
        await _frames(1)
        if player.dash_timer <= 0.0:
            break
    _assert(player.global_position.x - dash_start_x > 90.0 and absf(player.velocity.x) <= player.speed * 0.55 + 1.0, "neutral dash exit preserves full travel and tapers to 0.55x speed")
    await _frames(40)

    player.respawn_at(Vector2(150, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("move_right")
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    for tick in range(20):
        await _frames(1)
        if player.dash_timer <= 0.0:
            break
    var same_dir_exit_vx := player.velocity.x
    Input.action_release("move_right")
    _assert(same_dir_exit_vx > player.speed * 0.95 and same_dir_exit_vx <= player.speed * 1.25 + 1.0, "same-direction dash exit tapers smoothly to 1.25x speed")
    await _frames(40)

    # Ground dash off a raised platform edge grants >= 0.06s coyote window without spending air jump.
    var raised := _floor(Vector2(150, 110), Vector2(180, 20)) # top at y=100, right edge x=240
    await _frames(2)
    player.respawn_at(Vector2(200, 100))
    player.facing = 1
    await _frames(6)
    _assert(player.is_on_floor(), "ground-dash ledge fixture starts grounded")
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    for tick in range(20):
        await _frames(1)
        if player.dash_timer <= 0.0:
            break
    var coyote_after_dash: float = player.coyote_timer
    Input.action_press("jump")
    await _frames(1)
    Input.action_release("jump")
    _assert(not player.is_on_floor() and coyote_after_dash >= 0.04 and player.velocity.y < -600.0 and player.air_jump_available, "ground dash off ledge preserves coyote jump without spending air jump")
    raised.queue_free()
    _release_all()
    await _frames(3)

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
