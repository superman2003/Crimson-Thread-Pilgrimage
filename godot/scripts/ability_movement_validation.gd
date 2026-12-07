extends SceneTree
## Real input + CharacterBody2D physics, independent of chapter generation.
const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const GROUND_MOTION := preload("res://scripts/character_ground_motion.gd")
const VISUAL_POLICY := preload("res://scripts/combat_visual_policy.gd")
const RETIREMENT := preload("res://scripts/audio_retirement.gd")
const AUDIO := preload("res://scripts/audio_director.gd")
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
    await _verify_r4_hornet_movement(player, locked_peak)
    await _verify_r6_sprint_backflip_and_harpoon(player)

    _release_all()
    RETIREMENT.retire_tree(root)
    for cached_stream in AUDIO._stream_cache.values():
        if cached_stream is Object:
            RETIREMENT._track(cached_stream, "stream")
    for cached_voice in AUDIO._npc_voice_cache.values():
        if cached_voice is Object:
            RETIREMENT._track(cached_voice, "stream")
    for child in root.get_children():
        child.queue_free()
    await _frames(3)
    AUDIO._stream_cache.clear()
    AUDIO._npc_voice_cache.clear()
    _assert(await RETIREMENT.drain(self), "movement validation retires active audio before exit")
    print("ABILITY_MOVEMENT_VALIDATION failures=%d" % failures)
    quit(0 if failures == 0 else 1)


func _release_all() -> void:
    for action in ["jump", "move_left", "move_right", "dash", "hook", "aim_up", "aim_down", "heal", "attack"]:
        Input.action_release(action)


func _verify_r4_hornet_movement(player: CharacterBody2D, _locked_peak_y: float) -> void:
    _release_all()
    player.double_jump_unlocked = false
    player.wall_grip_unlocked = false
    player.thread_grapple_unlocked = false
    player.dash_unlocked = true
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


func _verify_r6_sprint_backflip_and_harpoon(player: CharacterBody2D) -> void:
    _release_all()
    var enemy_script := preload("res://scripts/enemy_actor.gd")
    var hand_drawn := preload("res://scripts/hand_drawn_assets.gd")
    player.double_jump_unlocked = false
    player.wall_grip_unlocked = false
    player.thread_grapple_unlocked = false
    player.dash_unlocked = true
    player.snare_timer = 0.0
    player.heal_speed_timer = 0.0

    # 1. Hold-Sprint (speed * 1.28 = 364.8 px/s) from ground run + dash hold, and release handoff to swift_stepping.
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(60, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("move_right")
    await _frames(6)
    _assert(absf(player.velocity.x - player.speed) < 1.5 and not player.hold_sprinting, "pre-sprint ground run stays at 285 px/s")
    Input.action_press("dash")
    for _tick in range(18):
        await _frames(1)
        if player.dash_timer <= 0.0:
            break
    var min_sprint_vx := INF
    var max_sprint_vx := -INF
    var held_sprint_all_ticks := true
    for _tick in range(20):
        await _frames(1)
        held_sprint_all_ticks = held_sprint_all_ticks and player.hold_sprinting
        min_sprint_vx = minf(min_sprint_vx, player.velocity.x)
        max_sprint_vx = maxf(max_sprint_vx, player.velocity.x)
    print("R6_HOLD_SPRINT min_vx=%.2f max_vx=%.2f target=%.2f" % [min_sprint_vx, max_sprint_vx, player.speed * 1.28])
    _assert(held_sprint_all_ticks and absf(min_sprint_vx - 364.8) < 1.0 and absf(max_sprint_vx - 364.8) < 1.0,
        "holding dash + direction sustains continuous 1.28x Hold-Sprint at 364.8 px/s")
    _assert(player.sprite.scale == player.sprite_base_scale and player.sprite.position == player.sprite_base_position and is_zero_approx(player.sprite.rotation),
        "Hold-Sprint preserves manifest sprite base scale (0.66) and foot anchor (-58.08)")

    # Releasing dash while holding direction hands off cleanly to #868 swift_stepping inertia window.
    Input.action_release("dash")
    await _frames(3)
    _assert(not player.hold_sprinting and player.swift_stepping and absf(player.velocity.x - player.speed * 1.22) < 6.0,
        "releasing dash from Hold-Sprint preserves swift_stepping inertia buffer")
    Input.action_release("move_right")
    await _frames(1)
    _assert(player.swift_stepping and player.swift_step_release_grace > 0.0,
        "releasing direction after Hold-Sprint retains 0.06s swift_step_release_grace")
    await _frames(10)

    # 2. Skid-Backflip: reversing during Hold-Sprint opens 0.14s sprint_skid_timer; jumping launches 1.18x reverse arc with peak locked in [140.5, 142.4]px.
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(180, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("move_right")
    Input.action_press("dash")
    for _tick in range(22):
        await _frames(1)
        if player.dash_timer <= 0.0 and player.hold_sprinting:
            break
    await _frames(4)
    _assert(player.hold_sprinting and absf(player.velocity.x - 364.8) < 1.0, "Skid-Backflip fixture enters steady 364.8 px/s Hold-Sprint")
    Input.action_release("move_right")
    Input.action_press("move_left")
    await _frames(2)
    var skid_remaining: float = player.sprint_skid_timer
    _assert(not player.hold_sprinting and skid_remaining > 0.08 and skid_remaining <= 0.141 and player.sprint_skid_dir == -1,
        "reversing direction in Hold-Sprint opens 0.14s sprint_skid_timer window (%.3fs)" % skid_remaining)
    var backflip_start_y: float = player.global_position.y
    var backflip_min_y: float = backflip_start_y
    Input.action_press("jump")
    await _frames(1)
    var backflip_takeoff_vx: float = player.velocity.x
    var backflip_takeoff_vy: float = player.velocity.y
    _assert(player.skid_backflip_active and player.facing == -1 and absf(backflip_takeoff_vx - (-player.speed * 1.18)) < 1.5 and backflip_takeoff_vy >= -710.0 and backflip_takeoff_vy < -680.0,
        "Skid-Backflip launches new-direction 1.18x horizontal impulse (-336.3 px/s) without exceeding -710 vertical cap (vx=%.2f vy=%.2f)" % [backflip_takeoff_vx, backflip_takeoff_vy])
    for tick in range(55):
        await _frames(1)
        backflip_min_y = minf(backflip_min_y, player.global_position.y)
        if tick > 6 and player.is_on_floor():
            break
    Input.action_release("jump")
    Input.action_release("dash")
    Input.action_release("move_left")
    var backflip_peak: float = backflip_start_y - backflip_min_y
    print("R6_SKID_BACKFLIP vx=%.2f vy=%.2f peak=%.2f" % [backflip_takeoff_vx, backflip_takeoff_vy, backflip_peak])
    _assert(backflip_peak >= 140.5 and backflip_peak <= 142.4,
        "Skid-Backflip full-hold peak stays strictly locked inside [140.5, 142.4]px (%.2fpx)" % backflip_peak)
    await _frames(6)

    # 3. Combat Needle-Harpoon: grapple_anchor priority, >=12 thread gate, solid wall & locked_gate occlusion,
    #    1050 px/s pull to 36px standoff, 1 pierce damage, contact immunity, and Harpoon Vault (-560 vy, 115 vx, air_jump + dash refresh).
    var flyer := Area2D.new()
    flyer.set_script(enemy_script)
    flyer.position = Vector2(360, 155)
    flyer.configure({"id": "r6_harpoon_flyer", "kind": "moss_larva", "hp": 5, "damage": 1, "patrol": 0}, "", false, {"locomotion": "flight", "hover_height": 0.0})
    root.add_child(flyer)
    flyer.set_physics_process(false)
    await _frames(3)

    player.thread_grapple_unlocked = true
    player.double_jump_unlocked = true
    player.respawn_at(Vector2(140, 300))
    player.facing = 1
    player.energy = 8
    await _frames(3)
    _assert(not player._try_start_grapple(), "Combat Needle-Harpoon requires >= 12 thread energy")

    # Solid wall (collision bit 1) blocks Combat Needle-Harpoon through terrain.
    player.energy = 40
    var harpoon_wall := _floor(Vector2(250, 180), Vector2(24, 240))
    await _frames(3)
    _assert(not player._try_start_grapple() and player.energy == 40 and flyer.hp == 5,
        "solid terrain wall blocks Combat Needle-Harpoon from latching enemy behind wall")
    harpoon_wall.queue_free()
    await _frames(3)

    # Unopened locked_gate blocks Combat Needle-Harpoon sequence-breaks.
    var sealed_gate := _floor(Vector2(250, 180), Vector2(24, 240))
    sealed_gate.add_to_group("locked_gate")
    sealed_gate.set_meta("required_ability", "lantern_phase")
    await _frames(3)
    _assert(not player._try_start_grapple() and player.energy == 40 and flyer.hp == 5,
        "unopened locked_gate blocks Combat Needle-Harpoon through sealed gate")
    sealed_gate.queue_free()
    await _frames(3)

    # Priority 1: reachable grapple_anchor always wins over enemy with 0 thread cost.
    var priority_ring := Node2D.new()
    priority_ring.add_to_group("grapple_anchor")
    priority_ring.position = Vector2(330, 165)
    root.add_child(priority_ring)
    await _frames(2)
    _assert(player._try_start_grapple() and player.grapple_anchor == priority_ring and not player.grapple_is_combat_harpoon and player.energy == 40,
        "grapple_anchor retains first priority over enemy without spending thread")
    player._stop_grapple()
    priority_ring.queue_free()
    await _frames(3)

    # Live airborne Combat Needle-Harpoon into elevated flying enemy via real hook Input.
    player.respawn_at(Vector2(140, 300))
    player.facing = 1
    player.hp = player.max_hp
    player.energy = 40
    await _frames(4)
    Input.action_press("jump")
    await _frames(8)
    Input.action_release("jump")
    player.air_jump_available = false
    player.dash_cooldown = 0.45
    Input.action_press("hook")
    await _frames(1)
    Input.action_release("hook")
    _assert(player.grapple_timer > 0.0 and player.grapple_is_combat_harpoon and player.grapple_anchor == flyer and player.energy == 28 and player.enemy_contact_guard_timer >= 0.25,
        "airborne hook latches high flying enemy, spends 12 thread, and grants >=0.30s pull contact guard")

    var peak_pull_speed := 0.0
    var vault_vy := 0.0
    var vault_vx := 0.0
    var vault_apex_eligible := false
    var vault_dash_cd := 99.0
    var vault_guard_timer := 0.0
    for _tick in range(40):
        if player.grapple_timer > 0.0:
            peak_pull_speed = maxf(peak_pull_speed, player.velocity.length())
        await _frames(1)
        if player.grapple_timer <= 0.0:
            vault_vy = player.velocity.y
            vault_vx = player.velocity.x
            vault_apex_eligible = player.jump_apex_eligible
            vault_dash_cd = player.dash_cooldown
            vault_guard_timer = player.enemy_contact_guard_timer
            break
    print("R6_HARPOON pull_speed=%.1f flyer_hp=%d player_hp=%d vault=(%.1f, %.1f) air_jump=%s dash_cd=%.3f" % [
        peak_pull_speed, flyer.hp, player.hp, vault_vx, vault_vy, str(player.air_jump_available), vault_dash_cd])
    _assert(peak_pull_speed >= 980.0 and peak_pull_speed <= 1060.0,
        "Combat Needle-Harpoon reels toward target at 1050 px/s (%.1f px/s)" % peak_pull_speed)
    _assert(flyer.hp == 4 and player.hp == player.max_hp and player.hurt_timer == 0.0 and vault_guard_timer >= 0.15,
        "Harpoon arrival pierces enemy for 1 damage with zero contact self-damage and >=0.18s detachment guard")
    _assert(is_equal_approx(vault_vy, -560.0) and is_equal_approx(vault_vx, 115.0) and vault_apex_eligible and player.air_jump_available and vault_dash_cd <= 0.081,
        "Harpoon Vault launches (-560 vy, 115 vx), arms apex hangtime, and refreshes air_jump + dash_cooldown")

    RETIREMENT.retire_tree(flyer)
    flyer.queue_free()
    hand_drawn.textures.clear()
    hand_drawn.frame_cache.clear()
    hand_drawn.manifest_cache.clear()
    hand_drawn.recent_region_assets.clear()
    hand_drawn.texture_requests.clear()
    await _frames(20)
    _release_all()
    player.respawn_at(Vector2(100, 300))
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
    var jump_height := 300.0 - min_y
    _assert(apex_frames >= 10, "full jump widens apex hangtime window (%d frames)" % apex_frames)
    _assert(jump_height >= 140.5 and jump_height <= 142.4, "60Hz full single jump peak height stays locked inside [140.5, 142.4]px (%.2fpx)" % jump_height)
    _assert(peak_fall >= 620.0 and peak_fall < 1050.0, "full single jump lands in tier 2 speed band (%.1f px/s)" % peak_fall)

    # Multi-tick-rate single-jump peak height drift (< 2.5px across 30/60/120Hz).
    var rate_heights: Array[float] = []
    for rate in [30, 60, 120]:
        Engine.physics_ticks_per_second = rate
        player.respawn_at(Vector2(100, 300))
        await _frames(4)
        var rate_min_y := player.global_position.y
        Input.action_press("jump")
        for tick in range(rate * 2):
            await _frames(1)
            rate_min_y = minf(rate_min_y, player.global_position.y)
            if tick > 4 and player.is_on_floor():
                break
        Input.action_release("jump")
        rate_heights.append(300.0 - rate_min_y)
    Engine.physics_ticks_per_second = 60
    var min_rate_h: float = minf(rate_heights[0], minf(rate_heights[1], rate_heights[2]))
    var max_rate_h: float = maxf(rate_heights[0], maxf(rate_heights[1], rate_heights[2]))
    _assert(max_rate_h - min_rate_h < 2.5, "single jump peak height drift across 30/60/120Hz stays < 2.5px (30=%.2f 60=%.2f 120=%.2f drift=%.2f)" % [rate_heights[0], rate_heights[1], rate_heights[2], max_rate_h - min_rate_h])

    # Walking off a ledge while holding jump must NOT trigger fake apex hangtime; pogo bounce MUST enable it.
    var walkoff_ledge := _floor(Vector2(150, 210), Vector2(80, 20)) # top y=200, right edge x=190
    await _frames(2)
    player.respawn_at(Vector2(160, 200))
    await _frames(5)
    Input.action_press("jump")
    await _frames(30)
    # Wait until landed back on walkoff_ledge while still holding jump (no fresh just_pressed).
    for tick in range(40):
        await _frames(1)
        if player.is_on_floor():
            break
    player.jump_buffer_timer = 0.0
    Input.action_press("move_right")
    var fake_walkoff_apex := false
    for tick in range(18):
        await _frames(1)
        if not player.is_on_floor() and player._is_in_jump_apex():
            fake_walkoff_apex = true
    _release_all()
    walkoff_ledge.queue_free()
    _assert(not fake_walkoff_apex, "walking off a ledge while holding jump never triggers fake apex hangtime")
    await _frames(25)

    player.respawn_at(Vector2(150, 220))
    await _frames(2)
    player.current_attack = &"attack_1"
    player.current_attack_direction = Vector2.DOWN
    player._apply_downslash_bounce(Vector2(150, 260))
    _assert(player.jump_apex_eligible and player.velocity.y < -500.0, "downslash pogo bounce sets jump_apex_eligible without holding jump")
    var saw_pogo_apex := false
    for tick in range(30):
        await _frames(1)
        if player._is_in_jump_apex():
            saw_pogo_apex = true
            break
    _assert(saw_pogo_apex, "pogo bounce activates apex hangtime near bounce peak")
    await _frames(30)

    # Airborne heal micro-gravity hover (<= 36 px/s) AND zero upward lift from jump takeoff (vy = -710).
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
    _assert(heal_started and player.heal_timer > 0.0 and max_heal_vy <= 36.5 and not player.is_on_floor(), "airborne heal applies micro-gravity hover (max_vy=%.1f)" % max_heal_vy)
    player._interrupt_heal()

    player.hp = player.max_hp - 1
    player.energy = player.max_energy
    player.heal_cooldown = 0.0
    player.respawn_at(Vector2(100, 300))
    await _frames(5)
    Input.action_press("jump")
    await _frames(1)
    Input.action_release("jump")
    _assert(not player.is_on_floor() and player.velocity.y < -600.0, "super-jump probe launches at full upward velocity")
    var y_at_heal := player.global_position.y
    var min_y_during_heal := y_at_heal
    var jump_heal_started: bool = player._try_heal()
    var vy_after_first_heal_tick := -999.0
    for tick in range(20):
        await _frames(1)
        if tick == 0:
            vy_after_first_heal_tick = player.velocity.y
        if player.heal_timer > 0.0:
            min_y_during_heal = minf(min_y_during_heal, player.global_position.y)
    _assert(jump_heal_started and vy_after_first_heal_tick >= 0.0 and (y_at_heal - min_y_during_heal) < 2.0, "starting airborne heal at vy=-710 kills upward velocity immediately (climb=%.2fpx, vy=%.2f)" % [y_at_heal - min_y_during_heal, vy_after_first_heal_tick])
    player._interrupt_heal()
    player.build_profile = {}
    player.hp = player.max_hp
    await _frames(25)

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
    await _frames(25)

    # Hazard Area2D on the open side suppresses head-bonk corner correction.
    var corner_spike := _hazard_area(Vector2(180, 195), Vector2(36, 40), 1, true)
    await _frames(2)
    player.respawn_at(Vector2(200, 300))
    await _frames(5)
    Input.action_press("jump")
    var pushed_into_spike := false
    for tick in range(18):
        await _frames(1)
        if player.global_position.x < 199.5:
            pushed_into_spike = true
    Input.action_release("jump")
    _assert(not pushed_into_spike, "head-bonk corner correction never nudges player into damage Area2D")
    corner_spike.queue_free()
    await _frames(25)

    # Hidden-room trigger Area2D on the open side suppresses head-bonk corner correction.
    var secret_area := _secret_trigger_area(Vector2(180, 195), Vector2(36, 40))
    await _frames(2)
    player.respawn_at(Vector2(200, 300))
    await _frames(5)
    Input.action_press("jump")
    var pushed_into_secret := false
    for tick in range(18):
        await _frames(1)
        if player.global_position.x < 199.5:
            pushed_into_secret = true
    Input.action_release("jump")
    _assert(not pushed_into_secret, "head-bonk corner correction never nudges player into hidden-room trigger Area2D")
    secret_area.queue_free()
    ceiling.queue_free()
    await _frames(30)

    # Dash ledge nudge (3px lip) vs tall wall, fragile/locked gate, and spike-topped ledge rejection.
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

    # Fragile terrain and locked_gate lips must NOT be dash-lifted onto.
    low_ledge.add_to_group("fragile_terrain")
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(455, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    await _frames(16)
    _assert(player.global_position.x < 490.0 and absf(player.global_position.y - 300.0) < 2.5, "dash ledge nudge excludes fragile_terrain lip")
    low_ledge.remove_from_group("fragile_terrain")

    low_ledge.set_meta("required_ability", "silk_wall_grip")
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(455, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    await _frames(16)
    _assert(player.global_position.x < 490.0 and absf(player.global_position.y - 300.0) < 2.5, "dash ledge nudge excludes locked_gate lip")
    low_ledge.set_meta("required_ability", "")

    var ledge_spike := _hazard_area(Vector2(512, 285), Vector2(36, 24), 1, true)
    await _frames(2)
    player.dash_cooldown = 0.0
    player.respawn_at(Vector2(455, 300))
    player.facing = 1
    await _frames(5)
    Input.action_press("dash")
    await _frames(1)
    Input.action_release("dash")
    await _frames(16)
    _assert(player.global_position.x < 490.0 and absf(player.global_position.y - 300.0) < 2.5, "dash ledge nudge refuses to lift player into spike Area2D")
    ledge_spike.queue_free()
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
    _assert(player.sprite_base_initialized and is_equal_approx(player.sprite_base_scale.x, 0.66) and is_equal_approx(player.sprite_base_scale.y, 0.66) and player.sprite_base_position.y < -40.0 and is_equal_approx(player.sprite_base_position.y, -58.08) and is_equal_approx(player.sprite.scale.x, 0.66) and is_equal_approx(player.sprite.position.y, -58.08), "manifest sprite base scale (0.66) and foot anchor (-58.08) survive initial idle pose sync")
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


func _hazard_area(center: Vector2, size: Vector2, damage: int = 1, pogo: bool = false) -> Area2D:
    var area := Area2D.new()
    area.set_meta("damage", damage)
    area.set_meta("kind", "spikes")
    if pogo:
        area.add_to_group("pogo_surface")
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = size
    shape.shape = rectangle
    area.add_child(shape)
    root.add_child(area)
    area.position = center
    return area


func _secret_trigger_area(center: Vector2, size: Vector2) -> Area2D:
    var area := Area2D.new()
    area.set_meta("hidden", true)
    area.set_meta("kind", "hidden_room")
    area.add_to_group("hidden_room")
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = size
    shape.shape = rectangle
    area.add_child(shape)
    root.add_child(area)
    area.position = center
    return area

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
