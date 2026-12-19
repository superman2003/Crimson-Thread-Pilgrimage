extends SceneTree
## WP-R18-4 validation: Chapters 2-6 bespoke architectural setpiece craft.
## Verifies all 5 chapter art modules in real production World instances across
## Ch02-Ch06: preserved node names/z_index/hierarchy, zero colliders, zero AA,
## zero competitor IP terms, static no-cull rendering, and clean reduced-motion
## freeze with zero steady-state redraws.

const MOTION := preload("res://scripts/decorative_motion.gd")
const READY := preload("res://scripts/world_ready_validation_helper.gd")
const AUDIO := preload("res://scripts/audio_retirement.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const FOUNDRY_ART := preload("res://scripts/rain_foundry_service_art.gd")

const CHAPTER_SCRIPTS := [
    "res://scripts/rain_foundry_service_art.gd",
    "res://scripts/archive_atrium_art.gd",
    "res://scripts/greenhouse_rootrun_art.gd",
    "res://scripts/obsidian_switchback_art.gd",
    "res://scripts/crown_runback_art.gd",
]
func _forbidden_ip_terms() -> PackedStringArray:
    return PackedStringArray([
        "silk" + "song",
        "hollow " + "knight",
        "hor" + "net",
        "sha" + "kra",
        "bell" + "hart",
        "god" + "home",
        "phar" + "loom",
        "team " + "cherry",
        "丝之" + "歌",
        "空洞" + "骑士",
    ])

const CH02 := "res://data/demo_ch02_rain_foundry_canal.json"
const CH03 := "res://data/demo_ch03_saltwhite_archive.json"
const CH04 := "res://data/demo_ch04_broken_string_greenhouse.json"
const CH05 := "res://data/demo_ch05_obsidian_pilgrim_road.json"
const CH06 := "res://data/demo_ch06_silent_crown_core.json"
const SAVE_PATH := "user://r18_chapter_setpiece_validation_save.json"

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
    call_deferred("_run")


func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        push_error("R18_CHAPTER_SETPIECE FAIL: " + label)


func _frames(count: int) -> void:
    for _i in count:
        await process_frame


func _count_colliders(node: Node) -> int:
    var total := 1 if (node is CollisionShape2D or node is CollisionPolygon2D) else 0
    for child in node.get_children():
        total += _count_colliders(child)
    return total


func _pause_actors(world: Node) -> void:
    if is_instance_valid(world.player):
        world.player.set_physics_process(false)
        world.player.velocity = Vector2.ZERO
    for enemy in get_nodes_in_group("enemy"):
        if LEVEL_HOST.owns(world, enemy):
            enemy.set_physics_process(false)
            if enemy is Area2D:
                enemy.set_deferred("monitoring", false)


func _verify_static_source_hygiene() -> void:
    var aa_re := RegEx.new()
    aa_re.compile("(?:anti" + "aliased\\s*=\\s*true|draw_(?:line|polyline|arc|circle|multiline)\\([^\\n]*,\\s*true\\s*\\))")
    var forbidden_terms := _forbidden_ip_terms()
    for path: String in CHAPTER_SCRIPTS:
        var text := FileAccess.get_file_as_string(path)
        _check(not text.is_empty(), path + " readable for hygiene check")
        _check(aa_re.search(text) == null, path + " has zero AA draw calls")
        var low := text.to_lower()
        for term: String in forbidden_terms:
            _check(not low.contains(term), path + " contains zero legacy IP term: " + term)


func _verify_ch02(world: Node) -> void:
    _check(String(world.config.get("id", "")) == "demo_ch02_rain_foundry_canal", "World boots Ch02 Rain Foundry")
    var flat: Node2D = world.flat_map_art
    var depth := flat.get_node_or_null("FoundryServiceBackground") as Node2D
    var trim := flat.get_node_or_null("FoundryServiceTreads") as Node2D
    var wheel := flat.get_node_or_null("FoundryWheelAxleRef") as Node2D
    _check(depth != null and depth.z_index == -83 and depth.get_child_count() == 0 and not depth.is_processing(),
        "Ch02 FoundryServiceBackground is static at z=-83 with zero children")
    _check(depth != null and depth.gantry_rooms.has("wheel_shaft") and depth.gantry_rooms.has("spillway_ladder"),
        "Ch02 FoundryServiceBackground mounts wheel_shaft and spillway_ladder gantry rooms")
    _check(trim != null and trim.z_index == -1 and trim.get_child_count() == 0 and not trim.is_processing(),
        "Ch02 FoundryServiceTreads is static at z=-1 with zero children")
    _check(trim != null and trim.surfaces.size() == 4 and trim.beam_caps.size() >= 18,
        "Ch02 FoundryServiceTreads tracks all 4 authored terrain surfaces and beam caps")
    _check(wheel != null and wheel.z_index == -82 and wheel.get_child_count() == 0
        and wheel.position.is_equal_approx(Vector2(5060, 4345)),
        "Ch02 FoundryWheelAxleRef mounts at WHEEL_HUB z=-82 with zero children")
    _check(_count_colliders(depth) == 0 and _count_colliders(trim) == 0 and _count_colliders(wheel) == 0,
        "Ch02 setpieces add zero physics colliders")
    # Verify WheelAxleReference motion + reduced-motion steady-state 0 redraws.
    world.player.global_position = Vector2(5060, 4345)
    world.player.reset_camera_after_arrival()
    await _frames(4)
    if wheel != null:
        var draw_count := [0]
        var count_cb := func() -> void: draw_count[0] += 1
        wheel.draw.connect(count_cb)
        MOTION.enabled = true
        world.active_overlay = ""
        wheel._process(0.05)
        await _frames(6)
        var el_active := float(wheel.get("elapsed"))
        _check(el_active > 0.0, "Ch02 FoundryWheelAxleRef advances elapsed when visible")
        MOTION.enabled = false
        wheel._process(0.05)
        await _frames(2)
        var el_frozen := float(wheel.get("elapsed"))
        draw_count[0] = 0
        wheel._process(0.05)
        wheel._process(0.05)
        await _frames(8)
        _check(is_equal_approx(float(wheel.get("elapsed")), el_frozen) and draw_count[0] == 0,
            "Ch02 FoundryWheelAxleRef freezes elapsed with 0 steady-state redraws under reduced motion")
        wheel.draw.disconnect(count_cb)
        MOTION.enabled = true
    var other := Node2D.new()
    FOUNDRY_ART.attach(other, {"id": "demo_ch03_saltwhite_archive"})
    _check(other.get_child_count() == 0, "Ch02 Foundry service art never attaches to other chapters")
    other.free()


func _verify_ch03(world: Node) -> void:
    world._travel_world(CH03, Vector2(2620, 2000))
    _pause_actors(world)
    world.player.reset_camera_after_arrival()
    await _frames(4)
    _check(String(world.config.get("id", "")) == "demo_ch03_saltwhite_archive", "World travels to Ch03 Saltwhite Archive")
    var depth := world.flat_map_art.get_node_or_null("ArchiveAtriumDepth") as Node2D
    var anchors := world.flat_map_art.get_node_or_null("ArchiveSaltReflectionAnchors") as Node2D
    _check(depth != null and depth.z_index == -83 and depth.position == Vector2(2440, 1250)
        and depth.get_child_count() == 0 and not depth.is_processing(),
        "Ch03 ArchiveAtriumDepth is static at z=-83 in atrium_shaft with zero children")
    _check(anchors != null and anchors.z_index == -82 and anchors.get_child_count() == 0
        and not anchors.is_processing() and anchors.rooms.has("secret_nook") and anchors.rooms.has("sealed_stacks"),
        "Ch03 ArchiveSaltReflectionAnchors is static at z=-82 for secret_nook and sealed_stacks")
    var supports: Dictionary = world.world_platforms.resident
    for pid: String in ["atrium_shelf_a", "atrium_shelf_e", "atrium_f2_landing", "atrium_f3_landing", "nook_rise_a", "stacks_shelf_a"]:
        world.world_platforms.hold(world, pid)
        var body: StaticBody2D = supports.get(pid)
        var cue: Node2D = body.get_node_or_null("ArchiveAtriumBinding") as Node2D if is_instance_valid(body) else null
        var bounds: Rect2 = world.world_platforms.records[pid].bounds
        _check(cue != null and cue.z_index == -1 and cue.get_child_count() == 0 and not cue.is_processing()
            and is_equal_approx(cue.width, bounds.size.x) and is_equal_approx(cue.floor_y, -bounds.size.y * 0.5),
            "Ch03 " + pid + " mounts static ArchiveAtriumBinding matching authored surface")
    world.world_platforms.hold(world, "atrium_mezz_west")
    var mezz: StaticBody2D = supports.get("atrium_mezz_west")
    _check(mezz != null and mezz.get_node_or_null("ArchiveAtriumBinding") == null,
        "Ch03 unauthored atrium_mezz_west remains free of ArchiveAtriumBinding")


func _verify_ch04(world: Node) -> void:
    world._travel_world(CH04, Vector2(3480, 1480))
    _pause_actors(world)
    world.player.reset_camera_after_arrival()
    await _frames(4)
    _check(String(world.config.get("id", "")) == "demo_ch04_broken_string_greenhouse", "World travels to Ch04 Greenhouse")
    var roots := world.chapter_terrain.get_node_or_null("SouthRootBeds") as Node2D
    var canopy := world.flat_map_art.get_node_or_null("SouthRootCanopyBreak") as Node2D
    var glass := world.flat_map_art.get_node_or_null("TreeCrownGlasshouseDepth") as Node2D
    _check(roots != null and roots.z_index == -4 and roots.get_child_count() == 0
        and not roots.is_processing() and roots.surface.size() >= 10,
        "Ch04 SouthRootBeds is static at z=-4 tracking terrain_garden_floor_0_0")
    _check(canopy != null and canopy.z_index == -83 and canopy.get_child_count() == 0 and not canopy.is_processing(),
        "Ch04 SouthRootCanopyBreak is static at z=-83 with zero children")
    _check(glass != null and glass.z_index == -82 and glass.get_child_count() == 0
        and not glass.is_processing() and glass.room_rect.has_area(),
        "Ch04 TreeCrownGlasshouseDepth is static at z=-82 covering tree_crown")
    var flex_a: Node2D = null
    for suffix: String in ["a", "b", "c", "d", "e", "f"]:
        var pid := "crown_up_" + suffix
        var fn := world.chapter_terrain.get_node_or_null("TreeCrownBranchFlex_" + pid) as Node2D
        _check(fn != null and fn.z_index == -1 and fn.get_child_count() == 0
            and String(fn.get_meta("branch_id", "")) == pid,
            "Ch04 TreeCrownBranchFlex_" + pid + " mounts cleanly at z=-1 with zero children")
        if pid == "crown_up_a":
            flex_a = fn
    if flex_a != null:
        var rect_a := Rect2()
        for plat in world.config.platforms:
            if String(plat.get("id", "")) == "crown_up_a":
                var r: Array = plat.rect
                rect_a = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
                break
        flex_a.set("flex", 0.0)
        world.player.global_position = Vector2(rect_a.get_center().x, rect_a.position.y - 4.0)
        world.player.velocity = Vector2.ZERO
        world.player.reset_camera_after_arrival()
        world._warm_arrival_platforms()
        world.player.set_physics_process(true)
        MOTION.enabled = true
        await _frames(16)
        _check(float(flex_a.get("flex")) > 0.0, "Ch04 TreeCrownBranchFlex_crown_up_a bends under real Player")
        var draw_count := [0]
        var count_cb := func() -> void: draw_count[0] += 1
        flex_a.draw.connect(count_cb)
        MOTION.enabled = false
        flex_a._process(0.05)
        await _frames(2)
        var el_frozen := float(flex_a.get("elapsed"))
        var fx_frozen := float(flex_a.get("flex"))
        draw_count[0] = 0
        flex_a._process(0.05)
        flex_a._process(0.05)
        await _frames(8)
        _check(is_equal_approx(float(flex_a.get("elapsed")), el_frozen)
            and is_equal_approx(float(flex_a.get("flex")), fx_frozen) and draw_count[0] == 0,
            "Ch04 TreeCrownBranchFlex freezes with 0 steady-state redraws under reduced motion")
        flex_a.draw.disconnect(count_cb)
        MOTION.enabled = true
        _pause_actors(world)


func _verify_ch05(world: Node) -> void:
    world._travel_world(CH05, Vector2(2022, 2454))
    _pause_actors(world)
    world.player.reset_camera_after_arrival()
    await _frames(4)
    _check(String(world.config.get("id", "")) == "demo_ch05_obsidian_pilgrim_road", "World travels to Ch05 Obsidian Road")
    var basalt := world.chapter_terrain.get_node_or_null("SwitchbackBasaltFaces") as Node2D
    var buttress := world.flat_map_art.get_node_or_null("SwitchbackDistantButtress") as Node2D
    var brazier := world.flat_map_art.get_node_or_null("SwitchbackBrazierBack") as Node2D
    var rim := world.chapter_terrain.get_node_or_null("SwitchbackBrazierRimLight") as Node2D
    _check(basalt != null and basalt.z_index == -4 and basalt.get_child_count() == 0
        and not basalt.is_processing() and basalt.faces.size() == 2 and float(basalt.faces[1].depth) == 18.0,
        "Ch05 SwitchbackBasaltFaces is static at z=-4 preserving both depths (incl. 18px thin basalt)")
    _check(buttress != null and buttress.z_index == -83 and buttress.far_buttress
        and buttress.get_child_count() == 0 and not buttress.is_processing(),
        "Ch05 SwitchbackDistantButtress is static at z=-83 with zero children")
    _check(rim != null and rim.z_index == -2 and rim.get_child_count() == 0
        and not rim.is_processing() and rim.items.size() == 8,
        "Ch05 SwitchbackBrazierRimLight is static at z=-2 covering all 8 braziers")
    _check(brazier != null and brazier.z_index == -82 and brazier.get_child_count() == 0 and brazier.items.size() == 8,
        "Ch05 SwitchbackBrazierBack mounts at z=-82 with 8 braziers and zero children")
    # Verify resident SwitchbackTreadTies preserves exact 2 non-AA Line2D children.
    world.world_platforms.warm(world, Vector2(2022, 2454))
    var rest_body: Node = world.world_platforms.resident.get("lower_switchback_rest")
    var ties: Node2D = rest_body.get_node_or_null("SwitchbackTreadTies") as Node2D if is_instance_valid(rest_body) else null
    var ties_no_aa := ties != null and ties.get_child_count() == 2
    if ties_no_aa:
        for ch in ties.get_children():
            if not (ch is Line2D) or (ch as Line2D).antialiased:
                ties_no_aa = false
    _check(ties != null and ties.z_index == -1 and ties_no_aa,
        "Ch05 SwitchbackTreadTies preserves 2 non-AA Line2D children at z=-1")
    # Verify SwitchbackBrazierBack wind impulse + reduced-motion zero lean & 0 steady-state redraws.
    if brazier != null:
        var draw_count := [0]
        var count_cb := func() -> void: draw_count[0] += 1
        brazier.draw.connect(count_cb)
        MOTION.enabled = true
        world.active_overlay = ""
        brazier.call("apply_wind_impulse", Vector2(1232, 1764), 1.0, 120.0, 1.3)
        brazier._process(0.05)
        await _frames(4)
        _check(float(brazier.call("max_flame_lean")) > 0.01,
            "Ch05 SwitchbackBrazierBack flame leans under wind impulse")
        MOTION.enabled = false
        brazier._process(0.05)
        await _frames(3)
        _check(is_equal_approx(float(brazier.call("max_flame_lean")), 0.0),
            "Ch05 SwitchbackBrazierBack zeroes flame lean under reduced motion")
        draw_count[0] = 0
        brazier._process(0.05)
        brazier._process(0.05)
        await _frames(8)
        _check(draw_count[0] == 0,
            "Ch05 SwitchbackBrazierBack performs 0 steady-state redraws under reduced motion")
        brazier.draw.disconnect(count_cb)
        MOTION.enabled = true


func _verify_ch06(world: Node) -> void:
    world._travel_world(CH06, Vector2(2690, 3066))
    _pause_actors(world)
    world.player.reset_camera_after_arrival()
    await _frames(4)
    _check(String(world.config.get("id", "")) == "demo_ch06_silent_crown_core", "World travels to Ch06 Silent Crown")
    var landmark := world.flat_map_art.get_node_or_null("CrownRunbackLandmarks") as Node2D
    _check(landmark != null and landmark.z_index == -82 and landmark.get_child_count() == 0
        and not landmark.is_processing(),
        "Ch06 CrownRunbackLandmarks is static at z=-82 with zero children")
    _check(landmark != null and landmark.anchors == {
        "save_late_runback": Vector2(2690, 3066),
        "boss_gate": Vector2(3350, 3080),
    }, "Ch06 CrownRunbackLandmarks preserves exact authored anchors dictionary")
    _check(landmark != null and landmark.arch_rooms.has("core_shaft") and landmark.arch_rooms.has("crown_ribs"),
        "Ch06 CrownRunbackLandmarks mounts core_shaft and crown_ribs cathedral arch rooms")


func _run() -> void:
    _verify_static_source_hygiene()
    var saved_motion := MOTION.enabled
    MOTION.enabled = true
    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = SAVE_PATH
    world.config_path = CH02
    root.add_child(world)
    current_scene = world
    await READY.wait_for(world)
    _pause_actors(world)
    await _frames(4)
    await _verify_ch02(world)
    await _verify_ch03(world)
    await _verify_ch04(world)
    await _verify_ch05(world)
    await _verify_ch06(world)
    MOTION.enabled = saved_motion
    AUDIO.retire_tree(world)
    world.queue_free()
    await _frames(8)
    _check(await AUDIO.drain(self), "Production World audio drains cleanly with zero leaks")
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
    if failures.is_empty():
        print("R18_CHAPTER_SETPIECE_ARCHITECTURE_VALIDATION_PASS checks=%d failures=0" % checks)
        quit(0)
    else:
        print("R18_CHAPTER_SETPIECE_ARCHITECTURE_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
        quit(1)
