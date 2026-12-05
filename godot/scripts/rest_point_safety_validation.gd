extends SceneTree
## B02: every shrine and NPC in the six World regions is a quiet place to stand.
## With the Player parked on the spot and nearby enemies resident and running
## their normal AI for 1.5s, no enemy announces engagement and no HP is lost.
const ROUTES := preload("res://scripts/world_routes.gd")
const FIRST_COURT := preload("res://scripts/first_court_presentation.gd")
const SHRINE_PRESENTATION := preload("res://scripts/shrine_presentation.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const REGIONS := ["demo_ch01_moss_bell_court", "demo_ch02_rain_foundry_canal", "demo_ch03_saltwhite_archive",
    "demo_ch04_broken_string_greenhouse", "demo_ch05_obsidian_pilgrim_road", "demo_ch06_silent_crown_core"]
const WAIT_FRAMES := 90

var failures := 0
var checks := 0
var points := 0
var shrines_verified := 0
var shrine_tints: Dictionary = {}


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = "user://rest_point_safety.json"
    root.add_child(world)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    await _frames(10)
    world._close_overlays()
    for region: String in REGIONS:
        var path := ROUTES.config_path(region)
        var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
        if String(world.config.id) != region:
            var entry: Array = config.save_points[0].position
            var arrived: bool = await world.world_loader.replace_region_async(world, path, Vector2(entry[0], entry[1]))
            _check(arrived, region + " loads")
            if not arrived:
                continue
        await _frames(30)
        var spots: Array = []
        for npc: Dictionary in config.get("npcs", []):
            spots.append(["NPC", String(npc.id), npc.position])
        for save: Dictionary in config.get("save_points", []):
            spots.append(["shrine", String(save.id), save.position])
        for spot: Array in spots:
            await _wait_at(world, region, spot)
    _check(points >= 40, "rest points measured (%d)" % points)
    _check(shrines_verified == 20, "all 20 shrines across 6 regions verified for steady warm glow (%d)" % shrines_verified)
    _check(shrine_tints.size() == 6, "all 6 regions use distinct harmonized shrine warmth palettes (%d)" % shrine_tints.size())
    if failures > 0:
        print("REST_POINT_SAFETY_FAIL failures=%d checks=%d" % [failures, checks])
        call_deferred("quit", 1)
        return
    print("REST_POINT_SAFETY_SHRINES shrines=%d" % [shrines_verified])
    print("REST_POINT_SAFETY_PASS points=%d checks=%d" % [points, checks])
    call_deferred("quit", 0)


func _wait_at(world: Node, region: String, spot: Array) -> void:
    var position := Vector2(float(spot[2][0]), float(spot[2][1]))
    var player: CharacterBody2D = world.player
    player.global_position = position
    player.velocity = Vector2.ZERO
    player.restore_at_save_point()
    player.arrival_guard_timer = 0.0
    player.hurt_timer = 0.0
    player.enemy_contact_guard_timer = 0.0
    player.reset_camera_after_arrival()
    # The same arrival warm-up a real teleport performs, so nearby foes are resident.
    world._warm_arrival_cave()
    world._warm_arrival_terrain()
    world._warm_arrival_platforms()
    world.world_gameplay_residency.warm_enemy_arrival(world, position)
    await _frames(4)
    for enemy in get_nodes_in_group("enemy"):
        enemy.engage_announced = false
    var hp_before: int = player.hp
    for frame in WAIT_FRAMES:
        player.velocity.x = 0.0
        await physics_frame
    var engaged: Array = []
    for enemy in get_nodes_in_group("enemy"):
        if is_instance_valid(enemy) and enemy.engage_announced:
            engaged.append("%s:%s" % [enemy.spawn_id, enemy.kind])
    points += 1
    _check(engaged.is_empty(), "%s %s %s stays quiet; engaged %s" % [region, spot[0], spot[1], engaged])
    _check(player.hp == hp_before, "%s %s %s costs no HP while standing" % [region, spot[0], spot[1]])
    if String(spot[0]) == "shrine":
        await _verify_shrine_warmth(world, region, String(spot[1]), position)


func _verify_shrine_warmth(world: Node, region: String, shrine_id: String, position: Vector2) -> void:
    world.world_gameplay_residency.warm_arrival(world, position)
    await _frames(2)
    var shrine := LEVEL_HOST.find(world, NodePath(shrine_id)) as Area2D
    _check(is_instance_valid(shrine), "%s shrine %s is resident for warmth verification" % [region, shrine_id])
    if not is_instance_valid(shrine):
        return
    shrines_verified += 1
    var theme_id := String(world._art_theme_id())
    var expected_name := "FirstBellWarmth" if region == FIRST_COURT.REGION and shrine_id == FIRST_COURT.SHRINE else SHRINE_PRESENTATION.SHRINE_WARMTH_NODE
    var light := SHRINE_PRESENTATION.shrine_warmth_node(shrine)
    var ring := shrine.get_node_or_null("SavePointHalo") as Line2D
    var pedestal := shrine.get_node_or_null("SavePointPedestal") as Polygon2D
    _check(light != null and String(light.name) == expected_name, "%s shrine %s has steady warmth beacon %s" % [region, shrine_id, expected_name])
    _check(light == FIRST_COURT.shrine_warmth_node(shrine), "%s shrine %s preserves first_court_presentation compatibility forward" % [region, shrine_id])
    _check(light != null and light.z_index == SHRINE_PRESENTATION.SHRINE_WARMTH_Z and light.z_index > -5 and light.z_index < 0,
        "%s shrine %s warmth z_index (%d) sits above ground rock (-5) and behind player (0)" % [region, shrine_id, light.z_index if light != null else -999])
    _check(light != null and pedestal != null and light.z_index < pedestal.z_index,
        "%s shrine %s warmth sits behind pedestal and bell layers" % [region, shrine_id])
    _check(ring != null and ring.default_color.r > ring.default_color.g,
        "%s shrine %s halo initializes with harmonized warm color rather than legacy green" % [region, shrine_id])
    _check(String(shrine.get_meta("shrine_warmth_theme", "")) == theme_id, "%s shrine %s uses region warmth theme %s" % [region, shrine_id, theme_id])
    var tweens: Variant = shrine.get_meta("residency_tweens", [])
    _check(tweens is Array and (tweens as Array).is_empty(), "%s shrine %s has no whole-node blink/pulse tweens" % [region, shrine_id])
    _check(is_equal_approx(shrine.modulate.a, 1.0), "%s shrine %s keeps steady node alpha before activation" % [region, shrine_id])
    if light == null or ring == null:
        return
    var palette: Dictionary = FIRST_COURT.shrine_palette(theme_id)
    var expected_tint: Color = palette.tint
    shrine_tints[Color(expected_tint.r, expected_tint.g, expected_tint.b, 1.0)] = true
    var prev_activated := bool(shrine.get_meta("activated", false))
    FIRST_COURT.set_shrine_lit(shrine, false)
    var unlit_light_a: float = light.modulate.a
    var unlit_halo_a: float = ring.default_color.a
    _check(is_equal_approx(light.modulate.r, expected_tint.r) and is_equal_approx(light.modulate.g, expected_tint.g) and is_equal_approx(light.modulate.b, expected_tint.b),
        "%s shrine %s warmth tint matches region palette %s" % [region, shrine_id, theme_id])
    world._play_save_point_activation(shrine)
    await _frames(4)
    _check(bool(shrine.get_meta("activated", false)), "%s shrine %s marks activated" % [region, shrine_id])
    _check(light.modulate.a > unlit_light_a + 0.20, "%s shrine %s brightens steadily when seated (%.2f -> %.2f)" % [region, shrine_id, unlit_light_a, light.modulate.a])
    _check(ring.default_color.a > unlit_halo_a + 0.15, "%s shrine %s halo warms steadily when seated (%.2f -> %.2f)" % [region, shrine_id, unlit_halo_a, ring.default_color.a])
    _check(is_equal_approx(shrine.modulate.a, 1.0) and is_equal_approx(ring.scale.x, 1.0), "%s shrine %s never strobes or pulses after activation" % [region, shrine_id])
    var has_ring_burst := false
    for child in LEVEL_HOST.children(world):
        if String(child.name) == "SavePointActivationRing":
            has_ring_burst = true
            break
    _check(not has_ring_burst, "%s shrine %s spawns no expanding activation ring burst" % [region, shrine_id])
    if not prev_activated:
        shrine.set_meta("activated", false)
        FIRST_COURT.set_shrine_lit(shrine, false)


func _frames(count: int) -> void:
    for index in count:
        await process_frame


func _check(condition: bool, label: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error("REST_POINT_SAFETY " + label)
