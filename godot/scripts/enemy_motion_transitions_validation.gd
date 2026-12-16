extends SceneTree
## Positioned production-actor fixture with the real AnimatedSprite2D clock.
## It verifies presentation/interruptions, not a natural-route playthrough.
const ENEMY := preload("res://scripts/enemy_actor.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const RETIRE := preload("res://scripts/audio_retirement.gd")
const GROUND_MOTION := preload("res://scripts/character_ground_motion.gd")
var checks := 0
var failures := 0
var seen := {}
var output := ""

class Stage extends Node2D:
    var chapter_terrain: Node = null

func _initialize() -> void:call_deferred("run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("ENEMY_MOTION_TRANSITIONS: "+label)

func current_texture(actor) -> Texture2D:
    var sprite: AnimatedSprite2D = actor.animated_sprite
    return sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)

func face(actor, flip: bool) -> void:
    actor.requested_sprite_flip = not flip if actor.sprite_faces_left else flip
    actor._apply_sprite_flip()

func wait_seconds(seconds: float) -> void:
    await create_timer(seconds).timeout

func watch(actor) -> void:
    var sprite: AnimatedSprite2D = actor.animated_sprite
    if sprite.animation in [&"turn",&"brake"]:
        seen["%s#%d" % [sprite.animation,sprite.frame]]=true

func finish(actor) -> void:
    var deadline := Time.get_ticks_msec()+1500
    while not actor.motion_transitions.active.is_empty() and Time.get_ticks_msec()<deadline:
        await process_frame
    check(actor.motion_transitions.active.is_empty(),"real animation clock finishes gesture")


func check_committed_lunge_at_territory_edge(stage: Node2D) -> void:
    # Authored field knight: CH02 E06 wheel charge clips the left patrol edge.
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json"))
    var spawn: Dictionary = {}
    for candidate in region.enemy_spawns:
        if candidate.id == "E06":
            spawn = candidate
            break
    var knight := ENEMY.new()
    knight.configure(spawn, String(spawn.sprite), false, region.ai_profiles.waterwheel_knight)
    knight.position = Vector2(700,450)
    stage.add_child(knight)
    knight.set_physics_process(false)
    var charge: Dictionary = {}
    for command in knight.ai_commands:
        if command.id == "wheel_charge":
            charge = command
            break
    check(not charge.is_empty(),"field knight has its authored wheel charge")
    if charge.is_empty():return
    knight.platform_min_x = 698.0
    knight.platform_max_x = 800.0
    knight.direction = -1
    knight._set_sprite_flip(true)
    knight._begin_attack(charge)
    knight._update_windup(float(charge.windup)+.001)
    var flip := knight.animated_sprite.flip_h
    knight._update_active(1.0/60.0)
    check(is_equal_approx(knight.position.x,698.0),"wheel charge still stops at the authored platform edge")
    check(knight.state=="active" and knight.attack_direction==-1 and knight.direction==-1,
        "hitting the territory edge keeps the committed attack direction")
    check(knight.animated_sprite.flip_h==flip,"active wheel charge does not mirror for one frame at the edge")
    check(is_equal_approx(knight.state_timer,float(charge.active)-1.0/60.0),"edge contact consumes only the normal attack time")
    knight._update_active(float(charge.active))
    check(knight.state=="recover" and knight.animated_sprite.flip_h==flip,"authored recovery stays on the warning side")
    # 'patrol' is also the state while pursuing, spacing and knocked back.
    # A clamp from any of those paths must preserve both directions.
    knight.state="patrol"
    knight.position.x=697.0
    knight.patrol_direction=-1
    knight._clamp_movement_bounds()
    check(is_equal_approx(knight.position.x,698.0) and knight.direction==-1 and knight.patrol_direction==-1
        and knight.animated_sprite.flip_h==flip,"plain clamp in patrol state doesn't turn pursuit or knockback")
    knight._set_sprite_flip(false)
    knight.direction=1
    knight.position.x=805.0
    knight._clamp_movement_bounds()
    check(is_equal_approx(knight.position.x,800.0) and knight.direction==1 and knight.patrol_direction==-1
        and not knight.animated_sprite.flip_h,"plain clamp preserves facing at the opposite edge too")
    knight.position.x=698.0
    knight._patrol(1.0/60.0)
    check(knight.patrol_direction==1 and knight.patrol_pause_timer>0.0 and knight.direction==-1,
        "ordinary patrol queues a single inward turn at the territory boundary")
    knight.patrol_pause_timer=.005
    knight._patrol(1.0/60.0)
    check(knight.direction==1 and knight.animated_sprite.flip_h!=flip,"ordinary patrol faces inward after the turn pause")
    knight.queue_free()


func check_committed_vault_at_territory_edge(stage: Node2D) -> void:
    # Original #724 root-cage case: exercise the production vault/recover
    # updates instead of constructing an attack state only to call the clamp.
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
    var spawn: Dictionary = {}
    for candidate in region.enemy_spawns:
        if candidate.id == "E02":
            spawn = candidate
            break
    check(spawn.get("kind","")=="root_cage_hunter","CH04 E02 supplies the authored cage hunter")
    if spawn.is_empty():return
    var hunter := ENEMY.new()
    hunter.configure(spawn, String(spawn.sprite), false, region.ai_profiles.root_cage_hunter)
    hunter.position = Vector2(292,300)
    stage.add_child(hunter)
    hunter.set_physics_process(false)
    hunter.platform_min_x = 290.0
    hunter.platform_max_x = 310.0
    var pounce: Dictionary = {}
    for command in hunter.ai_commands:
        if command.id == "cage_pounce":
            pounce = command
            break
    check(pounce.get("type","")=="vault","root cage hunter uses its authored vault command")
    if pounce.is_empty():
        hunter.queue_free()
        return
    hunter.direction = -1
    hunter._set_sprite_flip(true)
    hunter._begin_attack(pounce)
    hunter._update_windup(float(pounce.windup)+.001)
    for _step in range(3):
        hunter._update_active(1.0/60.0)
        check(hunter.state=="active" and is_equal_approx(hunter.global_position.x,290.0),
            "root cage pounce is clipped on every committed active step")
        check(hunter.direction==-1 and hunter.attack_direction==-1 and hunter.requested_sprite_flip,
            "repeated active edge contact cannot reverse the cage pounce")
    hunter._update_active(float(pounce.active))
    check(hunter.state=="recover" and is_equal_approx(hunter.state_timer,float(pounce.recover)),
        "root cage pounce preserves its authored recovery window")
    # Exercise the shared recovery movement with residual outward momentum.
    hunter.recovery_velocity_x = -80.0
    for _step in range(3):
        hunter._update_recover(1.0/60.0)
        check(hunter.state=="recover" and is_equal_approx(hunter.global_position.x,290.0),
            "root cage recovery with outward momentum stays within its platform")
        check(hunter.direction==-1 and hunter.attack_direction==-1 and hunter.requested_sprite_flip,
            "repeated recovery edge contact cannot reverse the cage pounce")
    hunter._update_recover(float(pounce.recover))
    hunter.global_position.x = 292.0
    hunter.knockback_velocity = -560.0
    hunter._tick_timers(1.0/60.0)
    check(hunter.state=="patrol" and is_equal_approx(hunter.global_position.x,290.0)
        and hunter.direction==-1 and hunter.requested_sprite_flip,
        "real knockback clips without turning even in the patrol umbrella state")
    hunter.queue_free()


func check_pursuit_at_territory_edge(stage: Node2D) -> void:
    # A real flyer has direct movement (rather than a ground body's planner).
    var flyer := ENEMY.new()
    flyer.configure({"id":"edge_pursuit","kind":"bronze_moth","locomotion":"flight"},"",false,
        {"locomotion":"flight","preferred_range":120.0})
    flyer.position = Vector2(492,600)
    stage.add_child(flyer)
    flyer.set_physics_process(false)
    flyer.platform_min_x = 490.0
    flyer.platform_max_x = 530.0
    var target := CharacterBody2D.new()
    target.position = Vector2(280,600)
    stage.add_child(target)
    flyer._move_in_combat(.1,target)
    check(flyer.state=="patrol" and flyer.last_ai_decision in ["press","advance"]
        and is_equal_approx(flyer.global_position.x,490.0) and flyer.direction==-1 and flyer.requested_sprite_flip,
        "real pursuit clips at the edge without turning away from its target")
    target.queue_free()
    flyer.queue_free()


func check_root_vault_spacing_aim(stage: Node2D) -> void:
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch04_broken_string_greenhouse.json"))
    var spawn: Dictionary = {}
    for entry in region.enemy_spawns:
        if entry.id == "E12":
            spawn = entry
            break
    check(not spawn.is_empty(), "root-vault hunter has the authored placement")
    if spawn.is_empty(): return

    var target := CharacterBody2D.new()
    target.collision_layer = 0
    stage.add_child(target)
    const DT := 1.0 / 60.0
    for side in [-1, 1]:
        var distances: Array[float] = []
        for keep_aim in [true, false]:
            var hunter := ENEMY.new()
            var placement := spawn.duplicate(true)
            if not keep_aim:
                placement.encounter_profile.erase("keep_ground_spacing_aim")
            hunter.configure(placement, "", false, region.ai_profiles.root_cage_hunter)
            hunter.position = Vector2(2000, 1400)
            stage.add_child(hunter)
            hunter.set_physics_process(false)
            target.position = hunter.position + Vector2(side * 45.0, 0)
            hunter.direction = side
            hunter.ground_motion_planning = true
            hunter._move_in_combat(DT, target)
            var facing: int = side if keep_aim else -side
            check(hunter.last_ai_decision == "space" and hunter.direction == facing,
                "root-vault ground retreat plans backstep and preserves opt-in aim")
            hunter.ground_motion_planning = false
            var before := hunter.global_position
            await physics_frame
            hunter._apply_step_locomotion(DT, null, target, before, true, true)
            var travel: float = (hunter.global_position.x - before.x) * -side
            distances.append(travel)
            check(travel >= 0.015 and hunter.direction == facing and hunter.requested_sprite_flip == (facing < 0),
                "real backstep travels away without changing opt-in logical or requested sprite aim")
            hunter.queue_free()
        check(is_equal_approx(distances[0], distances[1]), "keeping aim does not change backstep travel")
    target.queue_free()


func check_court_heavy_spacing(stage: Node2D) -> void:
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json"))
    var spawn: Dictionary = {}
    for entry in region.enemy_spawns:
        if entry.id == "E13" and entry.kind == "corridor_heavy":
            spawn = entry
            break
    check(not spawn.is_empty(), "forecourt heavy has the authored placement")
    if spawn.is_empty(): return
    var target := CharacterBody2D.new()
    target.collision_layer = 0
    stage.add_child(target)
    const DT := 1.0 / 60.0
    for side in [-1, 1]:
        var heavy := ENEMY.new()
        heavy.configure(spawn, "", false, region.ai_profiles.corridor_heavy)
        heavy.position = Vector2(4240, 3860)
        stage.add_child(heavy)
        heavy.set_physics_process(false)
        heavy.attack_desire = 0.0
        heavy.direction = side
        heavy._set_sprite_flip(side < 0)
        await physics_frame
        # At the end of hit recovery the player is still on the same side,
        # first inside the spacing threshold, then just outside it.
        for gap in [31.0, 51.0]:
            var before := heavy.global_position
            target.position = before + Vector2(side * gap, 40.0)
            heavy.ground_motion_planning = true
            heavy.ground_target_speed = 0.0
            heavy.ground_stop_x = INF
            heavy._move_in_combat(DT, target)
            heavy.ground_motion_planning = false
            heavy._apply_step_locomotion(DT, null, target, before, true, true)
            if gap == 31.0:
                check(heavy.last_ai_decision == "space" and (heavy.position.x - before.x) * side < -0.015,
                    "E13 still takes a real backstep away from the player")
            else:
                check(heavy.last_ai_decision == "threaten", "E13 settles at its original spacing threshold")
            check(heavy.direction == side and heavy.animated_sprite.flip_h == (side < 0),
                "E13 keeps its body and sprite facing the player during %s on side %d" % [heavy.last_ai_decision, side])
        heavy.queue_free()
        await process_frame
    target.queue_free()


func check_camp_wheel_spacing(stage: Node2D) -> void:
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch05_obsidian_pilgrim_road.json"))
    var spawn: Dictionary = {}
    for entry in region.enemy_spawns:
        if entry.id == "E07":spawn = entry
    check(not spawn.is_empty(), "camp wheel placement exists")
    if spawn.is_empty():return
    var deck := StaticBody2D.new()
    var shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(200,28)
    shape.shape = rect
    deck.add_child(shape)
    deck.position = Vector2(920,1892)
    stage.add_child(deck)
    var target := CharacterBody2D.new()
    target.collision_layer = 0
    stage.add_child(target)
    target.add_to_group("player")
    for side in [-1,1]:
        var stops: Array[float] = []
        var travel: Array[float] = []
        for keep in [true,false]:
            var wheel := ENEMY.new()
            var placement := spawn.duplicate(true)
            if not keep:placement.encounter_profile.erase("keep_ground_spacing_aim")
            wheel.configure(placement,"",false,region.ai_profiles.obsidian_bellwheel)
            wheel.position = Vector2(955,1838)
            stage.add_child(wheel)
            wheel.set_physics_process(false)
            target.position = wheel.position + Vector2(side * 43,0)
            wheel.attack_desire = 0.0
            await physics_frame
            wheel._physics_process(1.0/60.0)
            var facing: int = side if keep else -side
            stops.append(wheel.ground_stop_x)
            travel.append((wheel.global_position.x - wheel.spawn_position.x) * -side)
            check(wheel.last_ai_decision == "space" and travel.back() > 0.015 and wheel.ground_body.is_on_floor(),
                "camp wheel backs away on its dock")
            check(wheel.direction == facing and wheel.animated_sprite.flip_h == (facing < 0),
                "camp wheel keeps actual sprite aim only with its encounter opt-in")
            wheel.cooldowns.clear()
            wheel.cooldowns["bellwheel_waves"] = 5.0
            wheel.attack_desire = 2.0
            await physics_frame
            wheel._physics_process(1.0/60.0)
            check(wheel.state == "windup" and wheel.last_attack_id == "bellwheel_roll"
                and wheel.attack_direction == side and wheel.active_attack.damage == 1,
                "camp wheel still aims its ordinary roll at the player")
            wheel.queue_free()
            await process_frame
        check(is_equal_approx(stops[0],stops[1]) and is_equal_approx(travel[0],travel[1]),
            "camp wheel facing does not alter retreat target or distance")
    target.queue_free()
    deck.queue_free()


func check_wetwall_wheel_edge(stage: Node2D) -> void:
    var region: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json"))
    var spawn: Dictionary = {}
    for entry in region.enemy_spawns:
        if entry.id == "E14":
            spawn = entry
            break
    check(spawn.get("kind") == "waterwheel_knight", "wetwall wheel placement exists")
    if spawn.is_empty(): return
    var target := CharacterBody2D.new()
    target.collision_layer = 0
    stage.add_child(target)
    # At the leash, spacing has no room to turn into a real retreat.
    # Check the decision and the post-motion aim independently on both sides.
    for side in [-1, 1]:
        var wheel := ENEMY.new()
        wheel.configure(spawn.duplicate(true), "", false, region.ai_profiles.waterwheel_knight)
        wheel.position = Vector2(1170, 3620)
        stage.add_child(wheel)
        wheel.set_physics_process(false)
        wheel.position.x += side * wheel.leash_radius
        var before := wheel.global_position
        target.position = before - Vector2(side * 32, 0)
        wheel._face_target(target)
        wheel.attack_desire = 0.0
        wheel.ground_motion_planning = true
        wheel._move_in_combat(1.0/60.0, target)
        check(wheel.last_ai_decision == "space" and wheel.direction == -side,
            "wetwall wheel keeps facing the player while planning a blocked retreat")
        wheel.ground_motion_planning = false
        await physics_frame
        wheel._apply_step_locomotion(1.0/60.0, null, target, before, true, true)
        check(absf(wheel.global_position.x - before.x) < 0.02 and wheel.direction == -side
            and wheel.requested_sprite_flip == (side > 0),
            "wetwall wheel does not turn away on a subpixel step")
        target.position = wheel.global_position + Vector2(side * 35, 0)
        wheel._face_target(target)
        check(wheel.direction == side, "wetwall wheel can still face a player who crossed it")
        wheel.queue_free()
    target.queue_free()


func check_grounded_locomotion(stage: Node2D) -> void:
    const GROUND_Y := 860.0
    var terrain := StaticBody2D.new()
    var ramp := CollisionPolygon2D.new()
    ramp.polygon = PackedVector2Array([
        Vector2(20, GROUND_Y), Vector2(300, GROUND_Y), Vector2(420, GROUND_Y - 60),
        Vector2(720, GROUND_Y - 60), Vector2(720, GROUND_Y + 100), Vector2(20, GROUND_Y + 100),
    ])
    terrain.add_child(ramp)
    stage.add_child(terrain)

    var walker := ENEMY.new()
    walker.configure({"id": "grounded_patrol", "kind": "moss_larva", "patrol": 185.0, "leash_radius": 1000.0,
        "encounter_profile": {"move_speed": 120.0, "aggro_range": 400.0, "preferred_range": 80.0}}, "")
    walker.position = Vector2(160, GROUND_Y - 40)
    stage.add_child(walker)
    var body: CharacterBody2D = walker.ground_body
    check(body != null, "ordinary enemy uses a separate terrain body")
    if body == null:
        walker.queue_free()
        terrain.queue_free()
        return
    check(body.collision_layer == 0 and walker is Area2D and walker.monitorable,
        "terrain movement is separate from the enemy damage area")
    var gait := walker.speed * 0.72
    var rate_limit := walker.speed * GROUND_MOTION.ACCELERATION / Engine.physics_ticks_per_second
    var previous_speed := 0.0
    var max_change := 0.0
    var max_x := walker.position.x
    var startup_steps := 0
    var braking_steps := 0
    var grounded_on_ramp := 0
    var saw_pause := false
    var reversed := false
    for tick in 300:
        await physics_frame
        var vx := body.velocity.x
        max_change = maxf(max_change, absf(vx - previous_speed))
        if not saw_pause and previous_speed < vx and vx < gait - 0.1:
            startup_steps += 1
        if not saw_pause and vx > 0.1 and vx < previous_speed:
            braking_steps += 1
        if body.global_position.x > 316.0 and body.global_position.x < 344.0 and body.is_on_floor():
            grounded_on_ramp += 1
        max_x = maxf(max_x, walker.position.x)
        saw_pause = saw_pause or walker.patrol_pause_timer > 0.0
        if saw_pause and vx < -0.1:
            reversed = true
            break
        previous_speed = vx
    check(startup_steps >= 3 and braking_steps >= 2 and max_change <= rate_limit + 0.7,
        "live patrol accelerates, brakes and reverses on the shared speed curve")
    check(grounded_on_ramp > 10 and walker.position.y <= GROUND_Y - 45.0,
        "walking enemies use physical floor contact on the ramp")
    check(reversed and max_x > 342.0 and max_x <= 345.15,
        "ordinary patrol pauses at the turn and remains inside its authored range (x %.3f, peak %.3f, paused %s, turned %s)"
            % [walker.position.x, max_x, saw_pause, reversed])

    var wall := StaticBody2D.new()
    var wall_shape := CollisionShape2D.new()
    var box := RectangleShape2D.new()
    box.size = Vector2(20, 240)
    wall_shape.shape = box
    wall.position = Vector2(510, GROUND_Y - 150)
    wall.add_child(wall_shape)
    stage.add_child(wall)
    walker.patrol_distance = 12.0
    walker.ai_commands = []
    var player := CharacterBody2D.new()
    player.position = Vector2(650, GROUND_Y - 60)
    player.add_to_group("player")
    var player_shape := CollisionShape2D.new()
    var player_box := RectangleShape2D.new()
    player_box.size = Vector2(34, 84)
    player_shape.shape = player_box
    player_shape.position.y = -42.0
    player.add_child(player_shape)
    stage.add_child(player)
    walker.last_seen_position = Vector2(630, GROUND_Y - 100)
    walker.memory_timer = 4.0
    walker.ai_profile["aggro_range"] = 700.0
    var blocked := false
    for tick in 160:
        await physics_frame
        if body.is_on_wall():
            blocked = true
            break
    await physics_frame
    check(blocked and walker.position.x + walker.body_size.x * 0.5 <= 500.1,
        "last-seen pursuit stops at a real wall")
    check(walker.animated_sprite.animation != &"walk", "walking animation stops when the enemy is blocked")
    wall.queue_free()
    player.position = Vector2(673, GROUND_Y - 60)
    for tick in 160:
        await physics_frame
        if walker.position.x > 541.0:
            break
    check(walker.position.x > 541.0 and walker.last_ai_decision in ["press", "advance"],
        "a visible target resumes the pursuit once the path opens")
    var chase_speed := body.velocity.x
    walker.ai_profile["preferred_range"] = 124.0
    player.position.x = walker.position.x + 42.0
    var retreated := false
    var reverse_change := 0.0
    for tick in 55:
        await physics_frame
        var vx := body.velocity.x
        reverse_change = maxf(reverse_change, absf(vx - chase_speed))
        chase_speed = vx
        if vx < -1.0 and walker.last_ai_decision == "space":
            retreated = true
            break
    check(retreated and reverse_change <= rate_limit + 0.7,
        "standoff AI eases out of a chase before retreating (last %s, peak speed change %.3f)"
            % [walker.last_ai_decision, reverse_change])

    # A wind-up can begin while a walker is moving. Patrol momentum must
    # not carry damage or move the telegraphed origin.
    var windup_position := walker.global_position
    walker._begin_attack({"id": "grounded_windup", "type": "melee", "windup": 0.25, "active": 0.12})
    for tick in 5:
        await physics_frame
    check(walker.state == "windup" and walker.global_position.is_equal_approx(windup_position)
        and body.velocity.is_zero_approx(), "attack wind-up holds its origin and drops walk momentum")
    walker.reset_for_respawn()
    check(walker.global_position == walker.spawn_position and body.velocity.is_zero_approx(),
        "respawn clears ground velocity and restores the original spawn")
    print("ENEMY_GROUND_MOTION startup=%d braking=%d ramp=%d max_speed_change=%.3f"
        % [startup_steps, braking_steps, grounded_on_ramp, max_change])
    RETIRE.retire_tree(walker)
    walker.queue_free()
    player.queue_free()
    terrain.queue_free()
    await process_frame


func check_waterwheel_gait(stage: Node2D) -> void:
    const PATH := "res://assets/sprites/original_creatures/waterwheel_knight/motion_redraw_manifest.json"
    const ATLAS := "res://assets/sprites/original_creatures/waterwheel_knight/waterwheel_gait_00.png"
    var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json"))
    check(ART.collect_region_assets(config).textures.has(ATLAS), "waterwheel gait atlas belongs to production prewarm")
    var bank := ART.frames(PATH)
    check(bank != null, "production waterwheel frame bank loads")
    if bank == null:return
    for action in [&"turn", &"brake"]:
        var present := bank.has_animation(action) and bank.get_frame_count(action) == 7
        check(present, "ordinary waterwheel has seven authored cels: " + String(action))
        if not present:continue
        var expected := 0.18 if action == &"turn" else 0.16
        check(not bank.get_animation_loop(action) and is_equal_approx(7.0 / bank.get_animation_speed(action), expected),
            "ordinary waterwheel gesture is a short, non-looping transition: " + String(action))
        var regions := {}
        var fixed_canvas := true
        for i in range(7):
            var texture: AtlasTexture = bank.get_frame_texture(action, i)
            fixed_canvas = fixed_canvas and texture.get_size() == Vector2(376,230)
            if i > 0:regions[texture.region] = true
        check(fixed_canvas and regions.size()==6, "six distinct waterwheel drawings retain the logical canvas: " + String(action))
    if not bank.has_animation(&"brake"):return
    var knight := ENEMY.new()
    knight.configure({"kind":"waterwheel_knight","id":"gait_subpixel_contact"}, "")
    knight.position=Vector2(80,300)
    stage.add_child(knight)
    knight.set_physics_process(false)
    knight._set_enemy_animation("walk")
    var last_walk := current_texture(knight)
    knight.motion_transitions.tick(knight,Vector2(.05,0),"patrol")
    knight._set_enemy_animation("idle")
    knight.motion_transitions.tick(knight,Vector2.ZERO,"patrol")
    check(knight.animated_sprite.animation==&"brake" and current_texture(knight)==last_walk,
        "subpixel walking step followed by the real stop preserves the last visible pose")
    check(knight.position==Vector2(80,300),"authored brake never moves the gameplay actor")
    knight.queue_free()



func run() -> void:
    for argument in OS.get_cmdline_user_args():
        if String(argument).begins_with("--output="):output=String(argument).trim_prefix("--output=")
    root.size=Vector2i(960,540)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
    RenderingServer.set_default_clear_color(Color(.06,.08,.09))
    var stage := Stage.new()
    root.add_child(stage)
    check_waterwheel_gait(stage)
    var actors: Array = []
    for index in 2:
        var actor := ENEMY.new()
        actor.configure({"kind":"moss_larva","id":"transition_%d" % index,"hp":999},"")
        actor.position=Vector2(400+index*140,300)
        stage.add_child(actor)
        actor.set_physics_process(false)
        actors.append(actor)
    var actor = actors[0]
    var twin = actors[1]
    var sprite: AnimatedSprite2D = actor.animated_sprite
    sprite.frame_changed.connect(watch.bind(actor))
    var shared: SpriteFrames = sprite.sprite_frames
    var original_turn: Texture2D = shared.get_frame_texture(&"turn",0)
    check(twin.animated_sprite.sprite_frames==shared,"actors initially share immutable cached frames")
    var rig_scale: Vector2 = sprite.scale
    var rig_position: Vector2 = sprite.position
    for action in [&"turn",&"brake"]:
        check(shared.get_frame_count(action)==7 and not shared.get_animation_loop(action),String(action)+" has six authored drawings and a starting pose")
        for index in shared.get_frame_count(action):
            check(shared.get_frame_texture(action,index).get_size()==Vector2(332,241),"every gesture pose has the fixed logical canvas")
    actor._set_enemy_animation("walk")
    sprite.set_frame_and_progress(3,.3)
    var visible := current_texture(actor)
    var initial_flip: bool = sprite.flip_h
    face(actor,not initial_flip)
    check(actor.motion_transitions.active.is_empty(),"spawn orientation changes immediately before first movement tick")
    face(actor,initial_flip)
    actor.motion_transitions.tick(actor,Vector2(1,0),"patrol")
    face(actor,not initial_flip)
    check(actor.motion_transitions.active==&"turn" and sprite.flip_h==initial_flip,"facing change starts authored pivot before horizontal flip")
    check(current_texture(actor)==visible,"pivot starts on the exact previously visible walking cel")
    check(sprite.sprite_frames!=shared and twin.animated_sprite.sprite_frames==shared,"gesture edits only this actor's frame bank")
    check(shared.get_frame_texture(&"turn",0)==original_turn,"cached starting pose remains immutable")
    actor._set_enemy_animation("idle")
    check(sprite.animation==&"turn","ordinary loop requests cannot overwrite a pivot")
    await finish(actor)
    check(sprite.flip_h!=initial_flip and sprite.animation==&"idle","completion commits facing and the latest requested loop")
    check(sprite.sprite_frames.get_frame_texture(&"turn",0)==original_turn,"completion restores the instance's original gesture start")
    for index in range(1,7):check(seen.has("turn#%d" % index),"actual playback visits turn drawing %d" % index)
    check(sprite.scale==rig_scale and sprite.position==rig_position,"turn keeps scale and local anchor exact")

    # Reverse request, pause on a painted pose, then request the other facing.
    face(actor,initial_flip)
    await wait_seconds(.055)
    actor._set_combat_visuals_paused(true)
    var held_frame := sprite.frame
    var held_progress := sprite.frame_progress
    await wait_seconds(.10)
    check(sprite.frame==held_frame and is_equal_approx(sprite.frame_progress,held_progress),"UI pause freezes the real gesture clock")
    face(actor,not initial_flip)
    check(sprite.flip_h!=initial_flip,"rapid reversal cannot flip midway through a pivot")
    actor._set_combat_visuals_paused(false)
    await finish(actor)
    check(sprite.flip_h==initial_flip,"paused reverse pivot completes in its captured direction")
    face(actor,not initial_flip)
    check(actor.motion_transitions.active==&"turn","latest facing can start the following pivot")
    actor.hit_clock_override_usec = 5_000_000
    actor.take_hit(1,1)
    actor.motion_transitions.tick(actor,Vector2.ZERO,"patrol")
    check(actor.motion_transitions.active.is_empty() and String(sprite.animation).begins_with("hurt") and sprite.flip_h!=initial_flip,"non-armored hit interrupts cosmetic pivot into authored hurt pose and commits target facing")
    check(actor.flash_timer>0 and actor.knockback_velocity>0,"accepted hit retains production flash and knockback")
    actor.hit_clock_override_usec = 5_100_000
    actor._process(0.016)
    actor.hit_clock_override_usec = -1
    check(sprite.scale.is_equal_approx(actor.sprite_base_scale) and sprite.position.is_equal_approx(actor.sprite_base_position),"wall-clock squash/shake restores exact local art rig")
    actor.state="patrol"
    actor.active_attack={}
    actor.hurt_pose_timer=0.0
    actor._set_enemy_animation("idle")

    # The actual measured movement feeds the presentation controller; no AI
    # timers or actor displacement are owned by that controller.
    actor._set_enemy_animation("walk")
    sprite.set_frame_and_progress(5,.2)
    var walk_texture := current_texture(actor)
    actor.motion_transitions.tick(actor,Vector2(1,0),"patrol")
    actor._set_enemy_animation("idle")
    var before: Vector2 = actor.position
    actor.motion_transitions.tick(actor,Vector2.ZERO,"patrol")
    check(sprite.animation==&"brake" and current_texture(actor)==walk_texture,"measured movement-to-idle starts on the last moving pose")
    check(actor.position==before,"braking presentation never moves the gameplay actor")
    await finish(actor)
    for index in range(1,7):check(seen.has("brake#%d" % index),"actual playback visits brake drawing %d" % index)
    actor.motion_transitions.tick(actor,Vector2.ZERO,"patrol")
    check(actor.motion_transitions.active.is_empty(),"continued idle does not restart braking")

    face(actor,not sprite.flip_h)
    var command: Dictionary = actor.ai_commands[0]
    actor.state="windup"
    actor.active_attack=command
    actor._pose_sprite("windup",command)
    check(actor.motion_transitions.active.is_empty() and sprite.animation!=&"turn","real attack poses interrupt presentation immediately")
    check(absf(actor._animation_seconds(String(sprite.animation))/sprite.speed_scale-float(command.windup))<.001,"attack windup retains the exact configured deadline")
    actor.state="patrol"
    actor.active_attack={}
    actor._set_enemy_animation("idle")
    face(actor,not sprite.flip_h)
    actor._set_enemy_animation("phase",true)
    check(actor.motion_transitions.active.is_empty(),"phase presentation interrupts movement gestures")
    actor._set_enemy_animation("idle")
    face(actor,not sprite.flip_h)
    actor.set_meta("world_residency_active",false)
    actor.motion_transitions.suspend(actor)
    check(actor.motion_transitions.active.is_empty() and not sprite.is_playing(),"retiring a room cancels and pauses its gesture")
    actor.set_meta("world_residency_active",true)
    actor._set_enemy_animation("idle")
    check(sprite.is_playing(),"returning to a resident room resumes its ordinary loop")
    check(sprite.scale==rig_scale and sprite.position==rig_position,"all interruption paths retain fixed rig geometry")
    var live := ENEMY.new()
    live.configure({"kind":"moss_larva","id":"transition_patrol","hp":999,"patrol":30},"")
    live.position=Vector2(700,300)
    stage.add_child(live)
    live.set_physics_process(false)
    live._physics_process(1.0/60.0)
    check(live.motion_transitions.initialized and live.animated_sprite.animation==&"walk","production physics hook observes patrol movement")
    live.position.x=live.start_x+31
    live._physics_process(1.0/60.0)
    var boundary: Vector2 = live.position
    live._physics_process(1.0/60.0)
    check(live.animated_sprite.animation==&"brake" and live.position==boundary,"production patrol pause triggers braking without extra displacement")
    await finish(live)
    live.patrol_pause_timer=.025
    live._physics_process(1.0/60.0)
    check(live.animated_sprite.animation==&"turn","production patrol reversal triggers the painted pivot")
    live.hide()
    live.motion_transitions.suspend(live)
    twin.motion_transitions.tick(twin,Vector2.ZERO,"patrol")
    face(twin,not twin.animated_sprite.flip_h)
    twin.take_hit(9999,1)
    check(twin.dying and twin.motion_transitions.active.is_empty() and twin.animated_sprite.animation==&"death","lethal hit immediately replaces the movement gesture with death")
    check_committed_lunge_at_territory_edge(stage)
    check_committed_vault_at_territory_edge(stage)
    check_pursuit_at_territory_edge(stage)
    await check_root_vault_spacing_aim(stage)
    await check_court_heavy_spacing(stage)
    await check_camp_wheel_spacing(stage)
    await check_wetwall_wheel_edge(stage)
    await check_grounded_locomotion(stage)
    if not output.is_empty():
        DirAccess.make_dir_recursive_absolute(output)
        actor._set_flash_amount(0.0)
        actor.flash_timer=0.0
        await wait_seconds(.7)
        for action in [&"turn",&"brake"]:
            sprite.play(action)
            sprite.pause()
            for index in range(1,7):
                sprite.set_frame_and_progress(index,0.0)
                await RenderingServer.frame_post_draw
                check(root.get_texture().get_image().save_png(output+"/%s-%02d.png" % [action,index])==OK,"save actual rendered gesture pose")
    RETIRE.retire_tree(root)
    preload("res://scripts/audio_director.gd")._stream_cache.clear()
    stage.queue_free()
    await process_frame
    await process_frame
    check(await RETIRE.drain(self),"audio voices retired")
    print("ENEMY_MOTION_TRANSITIONS checks=%d failures=%d" % [checks,failures])
    quit(0 if failures==0 else 1)
