extends SceneTree
## A01: every closed ability gate in the six regions carries the pictogram of
## the ability that opens it; its written name shows only near the gate, and
## opening the gate removes the sign with the wall.
const MAIN_SCENE := preload("res://scenes/Main.tscn")
const WORLD_SCENE := preload("res://scenes/World.tscn")
const SIGN := preload("res://scripts/ability_gate_sign.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const WORLD_SAVE := "user://ability_gate_signs_world_validation.json"
const CHAPTERS := [
    "res://data/demo_ch01_moss_bell_court.json",
    "res://data/demo_ch02_rain_foundry_canal.json",
    "res://data/demo_ch03_saltwhite_archive.json",
    "res://data/demo_ch04_broken_string_greenhouse.json",
    "res://data/demo_ch05_obsidian_pilgrim_road.json",
    "res://data/demo_ch06_silent_crown_core.json",
]

var failures := 0
var checks := 0
var gates := 0
var abilities := {}
var world_gates := 0
var world_action_gates := 0
var world_abilities := {}
var tested_action_abilities := {}


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    for path: String in CHAPTERS:
        var scene: Node = MAIN_SCENE.instantiate()
        scene.set("config_path", path)
        root.add_child(scene)
        await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
        # The sign samples fixed positions while each rendered frame advances.
        scene.player.set_physics_process(false)
        scene.player.debug_invulnerable = true
        await _frames(4)
        for data: Dictionary in scene.config.get("locked_gates", []):
            await _check_gate(scene, data, path.get_file())
        AUDIO_RETIREMENT.retire_tree(scene)
        scene.queue_free()
        await _frames(4)
    _check(abilities.size() == 7, "every standalone chapter gated ability has a drawn pictogram %s" % str(abilities.keys()))
    await _run_world_checks()
    _check(world_abilities.size() == SIGN.GLYPHS.size() and world_abilities.has("bell_guard"),
        "World.tscn covers all %d gated abilities including bell_guard: %s" % [SIGN.GLYPHS.size(), str(world_abilities.keys())])
    print("ABILITY_GATE_SIGNS_WORLD gates=%d abilities=%d action_gates=%d" % [world_gates, world_abilities.size(), world_action_gates])
    if failures > 0:
        print("ABILITY_GATE_SIGNS_FAIL failures=%d checks=%d" % [failures, checks])
        quit(1)
        return
    print("ABILITY_GATE_SIGNS_PASS gates=%d abilities=%d checks=%d" % [gates, abilities.size(), checks])
    quit(0)


func _run_world_checks() -> void:
    _clean_world_save()
    for path: String in CHAPTERS:
        var scene: Node = WORLD_SCENE.instantiate()
        scene.config_path = path
        scene.world_resume = false
        scene.world_startup_options_enabled = false
        scene.world_save_path = WORLD_SAVE
        root.add_child(scene)
        var ready := await _await_world_ready(scene)
        _check(ready and is_instance_valid(scene.player), "world %s boots before checking ability gate signs" % path.get_file())
        if ready and is_instance_valid(scene.player):
            scene.player.set_physics_process(false)
            scene.player.debug_invulnerable = true
            for enemy in get_nodes_in_group("enemy"):
                enemy.set_physics_process(false)
            await _frames(4)
            for data: Dictionary in scene.config.get("locked_gates", []):
                await _check_world_gate(scene, data, path.get_file())
        AUDIO_RETIREMENT.retire_tree(scene)
        scene.queue_free()
        await _frames(4)
    _clean_world_save()


func _await_world_ready(scene: Node) -> bool:
    # Six cold World boots on loaded/software-GL runners can exceed the 15s single-boot helper.
    var deadline := Time.get_ticks_msec() + 60000
    while is_instance_valid(scene) and not bool(scene.get("initial_region_ready")):
        var loader: Variant = scene.get("world_loader")
        if Time.get_ticks_msec() > deadline or (is_instance_valid(loader) and String(loader.phase) == "startup_error"):
            return false
        await process_frame
    return is_instance_valid(scene) and bool(scene.get("initial_region_ready"))


func _check_world_gate(scene: Node, data: Dictionary, chapter: String) -> void:
    var id := String(data.get("id", ""))
    var ability := String(data.get("required_ability", ""))
    var requires_action := String(data.get("requires_action", ""))
    var body: Node2D = scene.locked_gate_bodies.get(id)
    if not is_instance_valid(body):
        return
    world_gates += 1
    world_abilities[ability] = true
    var sign: Node2D = body.get_node_or_null("AbilityGateSign")
    _check(sign != null and sign.ability == ability, "world %s %s shows the %s pictogram" % [chapter, id, ability])
    if sign == null:
        return
    _check(SIGN.GLYPHS.has(ability), "world %s %s ability has its own glyph" % [chapter, id])
    _check(String(sign.requires_action) == requires_action, "world %s %s forwards requires_action metadata" % [chapter, id])
    var expected_name := String(data.get("required_ability_name", ""))
    _check(not sign.action_ready and sign.caption() == "需要 · " + expected_name,
        "world %s %s shows amber requirement before owning %s" % [chapter, id, ability])
    if requires_action.is_empty():
        return
    world_action_gates += 1
    if tested_action_abilities.has(requires_action):
        return
    tested_action_abilities[requires_action] = true
    var had_count := int(scene.inventory_counts.get(requires_action, 0))
    scene._add_inventory_item(requires_action, 1, false)
    scene._refresh_ability_gates()
    scene.player.global_position = sign.global_position + Vector2(-80, 30)
    await _frames(2)
    _check(scene.locked_gate_bodies.has(id) and is_instance_valid(sign),
        "world %s %s action gate remains closed until the action is performed" % [chapter, id])
    _check(sign.action_ready and sign.nearby,
        "world %s %s switches sign into highlighted action-ready state once owned" % [chapter, id])
    var ready_caption: String = sign.caption()
    _check(not ready_caption.begins_with("需要 · ") and ready_caption.contains(expected_name) and ready_caption.contains(" · "),
        "world %s %s shows dynamic key action prompt instead of requirement: %s" % [chapter, id, ready_caption])
    if requires_action == "bell_guard" and InputMap.has_action("bell_guard"):
        var original := InputMap.action_get_events("bell_guard").duplicate()
        InputMap.action_erase_events("bell_guard")
        var remap := InputEventKey.new()
        remap.physical_keycode = KEY_B
        InputMap.action_add_event("bell_guard", remap)
        await _frames(2)
        _check(sign.caption().begins_with("B · ") and sign.caption().contains(expected_name),
            "world %s %s follows live key remapping: %s" % [chapter, id, sign.caption()])
        InputMap.action_erase_events("bell_guard")
        for event in original:
            InputMap.action_add_event("bell_guard", event)
    if had_count <= 0:
        scene.inventory_counts.erase(requires_action)
    else:
        scene.inventory_counts[requires_action] = had_count


func _clean_world_save() -> void:
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(WORLD_SAVE + suffix))


func _check_gate(scene: Node, data: Dictionary, chapter: String) -> void:
    var id := String(data.get("id", ""))
    var ability := String(data.get("required_ability", ""))
    var body: Node2D = scene.locked_gate_bodies.get(id)
    if not is_instance_valid(body):
        # Already opened for this host (owned ability): no wall, no sign.
        return
    gates += 1
    abilities[ability] = true
    var sign: Node2D = body.get_node_or_null("AbilityGateSign")
    _check(sign != null and sign.ability == ability, "%s %s shows the %s pictogram" % [chapter, id, ability])
    if sign == null:
        return
    _check(SIGN.GLYPHS.has(ability), "%s %s ability has its own glyph" % [chapter, id])
    _check(not String(sign.ability_name).is_empty() and sign.caption() == "需要 · " + String(data.get("required_ability_name", "")), "%s %s names the ability" % [chapter, id])
    var player: Node2D = scene.player
    player.global_position = sign.global_position + Vector2(600, 0)
    await _frames(2)
    _check(not sign.nearby, "%s %s keeps its caption hidden from afar" % [chapter, id])
    player.global_position = sign.global_position + Vector2(-90, 40)
    await _frames(2)
    _check(sign.nearby, "%s %s shows its caption up close" % [chapter, id])
    scene._unlock_ability_gate(id)
    await _frames(2)
    _check(not is_instance_valid(sign), "%s %s sign leaves with the opened gate" % [chapter, id])


func _frames(count: int) -> void:
    for index in count:
        await process_frame


func _check(condition: bool, label: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error("ABILITY_GATE_SIGNS " + label)
