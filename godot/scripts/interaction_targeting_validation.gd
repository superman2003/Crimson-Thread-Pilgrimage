extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const MARKER := preload("res://scripts/world_wayfinding.gd")
const GATE_SIGN := preload("res://scripts/ability_gate_sign.gd")
const HISTORY_PROP := preload("res://scripts/scene_history_prop.gd")
const ENEMY_PLACEMENT := preload("res://scripts/enemy_placement.gd")
var checker: Callable
var checks := 0
var failures := 0

func run(world: Node, callback: Callable) -> void:
    checker = callback
    var player: CharacterBody2D = world.player
    var previous := {
        "position": player.global_position, "hp": player.hp, "death_timer": player.death_timer,
        "overlay": world.active_overlay, "loading": world.world_loading,
        "transition": world.chapter_transitioning, "complete": world.demo_complete,
        "nearby": world.nearby_interactable, "flags": world.story_flags.duplicate(true),
        "physics": world.is_physics_processing()}
    world.set_physics_process(false)
    world.active_overlay = ""
    world.world_loading = false
    world.chapter_transitioning = false
    player.hp = player.max_hp
    player.death_timer = 0.0
    # Isolate target selection from authored geometry/combat. These inert areas
    # deliberately have no pickup side effect; _try_interact still selects them.
    var origin := Vector2(20000, -1000)
    player.global_position = origin
    world.story_flags["tutorial_interaction_seen_death_cache"] = true
    var z := _area(world, "Selection_Z", origin + Vector2(40, 0))
    var a := _area(world, "Selection_A", origin - Vector2(40, 0))
    _check(world.interaction_target() == a, "equal-distance selection follows authored ID, not insertion order")
    z.get_parent().move_child(z, z.get_parent().get_child_count() - 1)
    _check(world.interaction_target() == a, "reordering adopted area children keeps the same target")
    var a_marker: Node = a.get_node("Wayfinding")
    var z_marker: Node = z.get_node("Wayfinding")
    a_marker._process(0.0)
    z_marker._process(0.0)
    _check(a_marker.nearby and not z_marker.nearby, "only the chosen overlapping area displays a prompt")
    world.nearby_interactable = z
    world._try_interact()
    _check(world.nearby_interactable == a, "interaction dispatch replaces stale body-enter target with displayed target")
    var closer := _area(world, "Selection_ZZ_Closer", origin + Vector2(5, 0))
    _check(world.interaction_target() == closer, "distance still outranks the ID tie break")
    closer.queue_free()
    _check(world.interaction_target() == a, "queued target is excluded before the frame ends")
    await world.get_tree().process_frame
    a.hide()
    _check(world.interaction_target() == z, "hidden area cannot intercept a visible object's interaction")
    a_marker._process(0.0)
    _check(not a_marker.nearby and a_marker.key_hint.is_empty(), "hidden area loses its nearby prompt")
    a.show()
    a.global_position = origin + Vector2(600, 0)
    for distance in [140.0, 145.0, 150.0]:
        z.global_position = origin + Vector2(distance, 0)
        z_marker._process(0.0)
        _check(world.interaction_target() == z and z_marker.nearby and not z_marker.key_hint.is_empty(), "prompt and interaction agree at distance %.0f" % distance)
        world.nearby_interactable = null
        world._try_interact()
        _check(world.nearby_interactable == z, "actual dispatch includes reachable boundary %.0f" % distance)
    z.global_position = origin + Vector2(150.25, 0)
    z_marker._process(0.0)
    _check(world.interaction_target() == null and not z_marker.nearby and z_marker.key_hint.is_empty(), "outside the shared range neither target nor prompt remains")
    z.global_position = origin
    _check(world._nearest_interactable(0.0) == z, "zero-radius query includes an exactly coincident object")
    for radius in [-1.0, NAN, INF]:
        _check(world._nearest_interactable(radius) == null, "invalid query radius is rejected")

    z.global_position = origin + Vector2(50, 0)
    var exit_area := _area(world, "Selection_Exit", origin + Vector2(140, 0))
    exit_area.set_meta("kind", "chapter_exit")
    exit_area.set_meta("requires_demo_complete", false)
    _check(world.interaction_target() == exit_area, "ready chapter exit retains its existing selection priority")
    world.demo_complete = false
    exit_area.set_meta("requires_demo_complete", true)
    _check(world.interaction_target() == z, "locked exit does not gain ready-exit priority")
    exit_area.queue_free()
    var auto_pickup := _area(world, "Selection_AutoPickup", origin)
    auto_pickup.set_meta("kind", "item")
    _check(world.interaction_target() == z, "automatic pickup does not steal an interaction prompt")
    auto_pickup.set_meta("manual_pickup", true)
    _check(world.interaction_target() == auto_pickup, "manual pickup remains a valid nearest target")
    auto_pickup.set_meta("kind","currency");auto_pickup.set_meta("manual_pickup",false)
    _check(world.interaction_target()==z,"automatic currency does not steal an interaction prompt")
    auto_pickup.set_meta("manual_pickup",true)
    _check(world.interaction_target()==auto_pickup,"failed automatic currency exposes deliberate interaction retry")
    auto_pickup.queue_free()
    var challenge_bell:=_area(world,"Selection_ChallengeBell",origin+Vector2(-20,0))
    challenge_bell.set_meta("kind","challenge_shrine")
    _check(world.interaction_target()==challenge_bell,"challenge shrine is selectable through the actual interaction router")
    challenge_bell.set_meta("kind","hunt_track")
    _check(world.interaction_target()==challenge_bell,"authored hunt track is selectable through the same router")
    challenge_bell.queue_free()
    for overlay in ["map", "settings", "dialogue", "build", "backpack"]:
        world.active_overlay = overlay
        z_marker._process(0.0)
        _check(world.interaction_target() == null and not z_marker.nearby, "overlay suppresses target and prompt: " + overlay)
    world.active_overlay = ""
    player.hp = 0
    player.death_timer = 0.5
    z_marker._process(0.0)
    _check(world.interaction_target() == null and not z_marker.nearby, "dead player has no actionable proximity prompt")
    player.hp = player.max_hp
    player.death_timer = 0.0
    world.world_loading = true
    world.nearby_interactable = a
    world._try_interact()
    z_marker._process(0.0)
    _check(world.interaction_target() == null and not z_marker.nearby and world.nearby_interactable == a, "loading suppresses dispatch as well as proximity prompt")
    world.world_loading = false
    world.chapter_transitioning = true
    z_marker._process(0.0)
    _check(world.interaction_target() == null and not z_marker.nearby, "pending chapter transition has no actionable prompt")
    world.chapter_transitioning = false
    _check(world.interaction_target() == z, "target is available again after temporary locks clear")

    # Lift priority & mutual F-prompt exclusion when a lift landing sits beside an interactable.
    var lift_script := preload("res://scripts/cave_lift.gd")
    var lift: Node2D = lift_script.new()
    world.add_child(lift)
    lift.configure({"id": "targeting_lift_fixture", "x": origin.x, "top_y": origin.y - 300.0, "bottom_y": origin.y, "speed": 200.0}, world)
    lift.set_physics_process(false)
    world.cave_lifts.append(lift)
    z.set_meta("kind", "lever")
    z.global_position = origin + Vector2(130, 0)
    player.global_position = origin
    player.velocity = Vector2.ZERO
    z_marker._process(0.0)
    _check(world.interaction_target() == null and not z_marker.nearby, "riding on a lift overrides a nearby lever and hides its conflicting F prompt")
    world._try_interact()
    _check(lift.moving, "pressing interact while riding activates the lift instead of the nearby lever")
    lift.moving = false
    lift.recall_trip = false
    lift.basket.position.y = origin.y
    player.global_position = origin + Vector2(40, -10)
    z_marker._process(0.0)
    _check(world.interaction_target() == null and not z_marker.nearby, "standing closer to the lift call point prioritizes the lift over a nearby lever")
    player.global_position = origin + Vector2(105, -10)
    z_marker._process(0.0)
    lift._refresh_prompts()
    _check(world.interaction_target() == z and z_marker.nearby and not lift.landing_prompts[1].visible, "standing closer to the lever selects the lever and suppresses the lift landing F prompt")
    world.cave_lifts.erase(lift)
    lift.queue_free()
    player.global_position = origin

    # R5-WP-2: Diegetic plaque heights, single-caption HistoryProp yield & AbilityGateSign mutex.
    _check(z_marker._sign_center() == Vector2(0.0, -66.0), "non-portal wayfinding uses the single-line capsule anchor height")
    var plaque_probe := MARKER.new()
    plaque_probe.physical_sign = true
    plaque_probe.mount = "stone"
    var stone_y := plaque_probe._sign_center().y
    plaque_probe.mount = "wall"
    var wall_y := plaque_probe._sign_center().y
    plaque_probe.mount = "lantern"
    var lantern_y := plaque_probe._sign_center().y
    plaque_probe.free()
    _check(is_equal_approx(stone_y, -28.0) and is_equal_approx(wall_y, -36.0) and is_equal_approx(lantern_y, -44.0),
        "grounded physical portal plaques sit at low plinth/bracket heights without sky chains")

    z.global_position = origin + Vector2(600, 0)
    a.global_position = origin + Vector2(600, 0)
    var prop := HISTORY_PROP.new()
    prop.entry = {"id": "targeting_history_fixture", "title": "旧钟模", "look": "bell_mold", "role": "daily"}
    prop.set_meta("kind", "history")
    prop.set_meta("label", "旧钟模")
    world.add_child(prop)
    prop.global_position = origin
    prop.set_process(false)
    var prop_marker := MARKER.new()
    prop_marker.name = "Wayfinding"
    prop_marker.host = world
    prop_marker.area = prop
    prop.add_child(prop_marker)
    prop_marker.set_process(false)
    await world.get_tree().physics_frame
    prop._process(0.0)
    prop_marker._process(0.0)
    _check(world.interaction_target() == prop and prop.inspection_caption.visible and prop_marker._defers_to_parent_caption(),
        "selected HistoryProp displays only InspectionCaption while Wayfinding/Caption yields")
    prop.queue_free()
    await world.get_tree().process_frame

    var gate_sign := GATE_SIGN.new()
    gate_sign.host = world
    gate_sign.ability = "thread_dash"
    gate_sign.ability_name = "绯线冲刺"
    world.add_child(gate_sign)
    gate_sign.global_position = origin
    gate_sign.set_process(false)
    _check(is_equal_approx(GATE_SIGN.NEAR, 112.0), "ability gate sign near radius is tightened to 112px")
    player.global_position = origin + Vector2(130, 0)
    gate_sign._process(0.0)
    _check(not gate_sign.nearby, "ability gate sign stays in recessed distant seal state at 130px")
    player.global_position = origin + Vector2(-90, 40)
    gate_sign._process(0.0)
    _check(gate_sign.nearby and not gate_sign.is_caption_suppressed(),
        "ability gate sign shows its caption inside 112px when no interactable target is active")
    z.global_position = origin + Vector2(-70, 40)
    await world.get_tree().process_frame
    z_marker._process(0.0)
    gate_sign._process(0.0)
    _check(world.interaction_target() == z and z_marker.nearby and gate_sign.nearby and gate_sign.is_caption_suppressed(),
        "active interaction target suppresses nearby ability gate text box to prevent dual-prompt overlap")
    gate_sign.queue_free()
    player.global_position = origin

    # R5-WP-2: Runtime Sanctuary Patrol Fence (260px shrine / 220px NPC / |dy|<110px / non-inverting close fixture).
    _check_sanctuary_patrol_fence(world)

    a.queue_free()
    z.queue_free()
    await world.get_tree().process_frame
    player.global_position = previous.position
    player.hp = previous.hp
    player.death_timer = previous.death_timer
    world.active_overlay = previous.overlay
    world.world_loading = previous.loading
    world.chapter_transitioning = previous.transition
    world.demo_complete = previous.complete
    world.nearby_interactable = previous.nearby if is_instance_valid(previous.nearby) else null
    world.story_flags = previous.flags
    world.set_physics_process(previous.physics)
    print("INTERACTION_TARGETING checks=%d failures=%d" % [checks, failures])

func _check_sanctuary_patrol_fence(world: Node) -> void:
    var platforms: Array = world.config.get("platforms", [])
    var saves: Array = world.config.get("save_points", [])
    var npcs: Array = world.config.get("npcs", [])
    var old_platform_count := platforms.size()
    var old_save_count := saves.size()
    var old_npc_count := npcs.size()
    platforms.append({"id": "sanctuary_fence_fixture_floor", "rect": [19200, -860, 1600, 32], "collision_role": "floor"})
    saves.append({"id": "sanctuary_fixture_shrine", "position": [19500, -900]})
    saves.append({"id": "sanctuary_fixture_upper_shrine", "position": [20000, -1060]})
    npcs.append({"id": "sanctuary_fixture_npc", "position": [20500, -900]})
    world.remove_meta(&"spawn_platform_cache")

    var ground_bounds: Array = world._enemy_platform_movement_bounds("sanctuary_fence_fixture_floor", Vector2(20000, -900), {"id": "fence_ground", "kind": "moss_larva"})
    _check(ground_bounds.size() == 2
        and is_equal_approx(float(ground_bounds[0]), 19500.0 + ENEMY_PLACEMENT.SHRINE_SANCTUARY_RADIUS)
        and is_equal_approx(float(ground_bounds[1]), 20500.0 - ENEMY_PLACEMENT.NPC_SANCTUARY_RADIUS),
        "ground patrol bounds clip at 260px shrine fence and 220px NPC fence while ignoring |dy|>=110px shrines")

    var flight_bounds: Array = world._enemy_platform_movement_bounds("sanctuary_fence_fixture_floor", Vector2(20000, -900), {"id": "fence_flight", "kind": "bronze_moth", "locomotion": "flight"})
    _check(flight_bounds.size() == 2
        and float(flight_bounds[0]) - 100.0 >= 19500.0 + ENEMY_PLACEMENT.SHRINE_SANCTUARY_RADIUS - 0.01
        and float(flight_bounds[1]) + 100.0 <= 20500.0 - ENEMY_PLACEMENT.NPC_SANCTUARY_RADIUS + 0.01,
        "flight patrol bounds account for +/-100px air margin so flyers also stop outside shrine/NPC fences")

    for close_x in [19560.0, 19660.0, 20360.0]:
        var close_bounds: Array = world._enemy_platform_movement_bounds("sanctuary_fence_fixture_floor", Vector2(close_x, -900), {"id": "fence_close", "kind": "moss_larva"})
        _check(close_bounds.size() == 2 and float(close_bounds[0]) < float(close_bounds[1])
            and float(close_bounds[0]) <= close_x + 0.06 and float(close_bounds[1]) >= close_x - 0.06,
            "close-spawn fixture at %.0f degrades safely without inverting patrol interval" % close_x)

    platforms.resize(old_platform_count)
    saves.resize(old_save_count)
    npcs.resize(old_npc_count)
    world.remove_meta(&"spawn_platform_cache")

func _area(world: Node, id: String, position: Vector2) -> Area2D:
    var area := Area2D.new()
    area.name = id
    area.set_meta("kind", "death_cache")
    world.add_child(area)
    area.global_position = position
    var marker := MARKER.new()
    marker.name = "Wayfinding"
    marker.host = world
    marker.area = area
    area.add_child(marker)
    marker.set_process(false)
    return area

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
    checker.call(ok, label)
