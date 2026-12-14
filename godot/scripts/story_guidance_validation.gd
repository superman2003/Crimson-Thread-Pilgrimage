extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")

var failures := 0

const MAIN_SCENE := "res://scenes/Main.tscn"
const CONFIG_PATHS := [
    "res://data/demo_ch01_moss_bell_court.json",
    "res://data/demo_ch02_rain_foundry_canal.json",
    "res://data/demo_ch03_saltwhite_archive.json",
    "res://data/demo_ch04_broken_string_greenhouse.json",
    "res://data/demo_ch05_obsidian_pilgrim_road.json",
    "res://data/demo_ch06_silent_crown_core.json"
]
const FORBIDDEN_NPC_TEMPLATE_PHRASES := [
    "无需清空全图小怪",
    "竖井升降笼",
    "洞内沿地面与缓坡前进"
]


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    for config_path in CONFIG_PATHS:
        await _validate_config(config_path)

    var scene: Node = load(MAIN_SCENE).instantiate()
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    await process_frame
    await process_frame

    _assert(scene.get_demo_state().get("dialogue_overlay_ready") == true, "dialogue overlay is built")
    _assert(int(scene.get_demo_state().get("guide_marker_total", -1)) == 0, "guide arrow config is empty at runtime")
    _assert(_count_nodes_with_prefix(scene, "guide") == 0, "guide arrow nodes are not spawned")

    var npc: Area2D = LEVEL_HOST.find(scene, "npc_gate_pilgrim")
    _assert(npc != null, "story NPC exists")
    scene.player.global_position = npc.global_position
    scene._try_interact()
    _assert(scene.dialogue_panel.visible, "NPC opens dialogue panel")
    _assert(String(scene.dialogue_name_label.text).contains("守门朝圣者"), "dialogue panel shows NPC name")
    _assert(String(scene.dialogue_meta_label.text).contains("老巡礼者"), "dialogue panel shows NPC identity")
    var help_text := String(scene.dialogue_hint_label.text)
    _assert(help_text.contains("F") and help_text.contains("Esc"), "dialogue panel shows continuation and exit controls")
    _assert(String(scene.dialogue_text_label.text) == String(npc.get_meta("dialogue", [""])[0]), "dialogue panel shows the authored greeting")
    scene.ui_shell._topic("route")
    _assert(String(scene.dialogue_text_label.text) == String(npc.get_meta("dialogue_topics", {}).get("route", "")), "route choice shows authored combat-clear guidance")
    _validate_dynamic_map_binding_and_ch06_route_short(scene)

    if failures > 0:
        quit(1)
        return
    print("STORY_GUIDANCE_VALIDATION_PASS chapters=6 arrows=0 npc_story=true dialogue_panel=true")
    quit(0)


func _validate_dynamic_map_binding_and_ch06_route_short(scene: Node) -> void:
    var cartographer: Area2D = LEVEL_HOST.find(scene, "npc_gear_cartographer")
    _assert(cartographer != null, "cartographer NPC exists in Ch1 live scene")
    if cartographer != null:
        var raw_route := String(cartographer.get_meta("dialogue_topics", {}).get("route", ""))
        _assert(raw_route.contains("{key:map}") and not raw_route.contains("M 打开地图"), "cartographer route uses dynamic {key:map} placeholder")
        var ui_lang := preload("res://scripts/ui_language.gd")
        var prompts := preload("res://scripts/input_prompt_bindings.gd")
        var original_map_events: Array = InputMap.action_get_events("map").duplicate()
        var kb_m := InputEventKey.new()
        kb_m.physical_keycode = KEY_M
        kb_m.pressed = true
        prompts.observe(kb_m)
        scene._show_dialogue(cartographer, raw_route)
        var default_text := String(scene.dialogue_text_label.text)
        _assert(not default_text.contains("{key:") and default_text.contains("按 M 打开地图"), "cartographer dialogue resolves default map key without raw placeholder")
        InputMap.action_erase_events("map")
        var tab := InputEventKey.new()
        tab.physical_keycode = KEY_TAB
        tab.pressed = true
        InputMap.action_add_event("map", tab)
        scene._show_dialogue(cartographer, raw_route)
        var remapped_text := String(scene.dialogue_text_label.text)
        _assert(not remapped_text.contains("{key:") and remapped_text.contains("按 Tab 打开地图"), "cartographer dialogue follows remapped map key")
        ui_lang.apply("en")
        var translated := String(scene.dialogue_text_label.atr(remapped_text))
        _assert(not translated.contains("{key:") and translated.contains("Press Tab for the map."), "cartographer remapped route translates cleanly into English")
        ui_lang.apply("zh_CN")
        var original_interact_events: Array = InputMap.action_get_events("interact").duplicate()
        InputMap.action_erase_events("interact")
        var key_e := InputEventKey.new()
        key_e.physical_keycode = KEY_E
        key_e.pressed = true
        InputMap.action_add_event("interact", key_e)
        scene._show_dialogue(cartographer, "按 F 呼叫升降笼，按 M 打开地图。")
        var legacy_rendered := String(scene.dialogue_text_label.text)
        _assert(legacy_rendered.contains("按 E 呼叫升降笼") and legacy_rendered.contains("按 Tab 打开地图")
            and not legacy_rendered.contains("按 F") and not legacy_rendered.contains("按 M"),
            "level_dialogue renders legacy hardcoded key hints without requiring {key:} placeholders")
        InputMap.action_erase_events("interact")
        for ev in original_interact_events:
            InputMap.action_add_event("interact", ev)
        InputMap.action_erase_events("map")
        for ev in original_map_events:
            InputMap.action_add_event("map", ev)

    var apprentice := {}
    for npc in _load_json(CONFIG_PATHS[0]).get("npcs", []):
        if npc is Dictionary and npc.get("id") == "npc_threadsmith_apprentice":
            apprentice = npc
            break
    var topics: Dictionary = apprentice.get("dialogue_topics", {})
    var short_route := String(topics.get("route_short", ""))
    var full_route := String(topics.get("route", ""))
    _assert(not short_route.is_empty() and short_route.length() < full_route.length(), "ch01 apprentice offers a shorter route")
    _validate_route_details_toggle(scene, apprentice, "ch01 apprentice")

    var ch05 := _load_json("res://data/demo_ch05_obsidian_pilgrim_road.json")
    var ch05_hint := String(ch05.get("exploration_hint", ""))
    _assert(not ch05_hint.contains("按 F") and ch05_hint.contains("{key:interact}"), "ch05 top-level exploration_hint uses dynamic {key:interact} binding")
    var obsidian_guide := {}
    for item in ch05.get("npcs", []):
        if item is Dictionary and String(item.get("id", "")) == "npc_obsidian_guide":
            obsidian_guide = item
            break
    var guide_topics: Dictionary = obsidian_guide.get("dialogue_topics", {})
    var guide_route := String(guide_topics.get("route", ""))
    var guide_short := String(guide_topics.get("route_short", ""))
    _assert(not guide_route.is_empty() and not guide_route.contains("竖井升降笼") and not guide_route.contains("无需清空全图小怪") and not guide_route.contains("按 F"),
        "ch05 npc_obsidian_guide route removes residual lift-cage boilerplate and hardcoded key")
    _assert(not guide_short.is_empty() and guide_short != guide_route and guide_short.length() < guide_route.length(),
        "ch05 npc_obsidian_guide provides a concise route_short")
    _validate_route_details_toggle(scene, obsidian_guide, "ch05 npc_obsidian_guide")

    var ch06 := _load_json("res://data/demo_ch06_silent_crown_core.json")
    var echo_npc := {}
    for item in ch06.get("npcs", []):
        if item is Dictionary and String(item.get("id", "")) == "npc_first_pilgrim_echo":
            echo_npc = item
            break
    var echo_topics: Dictionary = echo_npc.get("dialogue_topics", {})
    var echo_route := String(echo_topics.get("route", ""))
    var echo_short := String(echo_topics.get("route_short", ""))
    _assert(not echo_route.is_empty() and not echo_route.contains("竖井升降笼") and not echo_route.contains("按 F"), "ch06 npc_first_pilgrim_echo route removes residual lift-cage template")
    _assert(not echo_short.is_empty() and echo_short != echo_route and echo_short.length() < echo_route.length(), "ch06 npc_first_pilgrim_echo provides a concise route_short")
    _validate_route_details_toggle(scene, echo_npc, "ch06 echo")

    # Preserve #845 CH05 collectible dynamic interact hint and canonical naming checks across CH01/CH02/CH05/world_routes.
    var ch05_note := String(ch05.get("collectibles", [{}, {}, {}, {}])[3].get("note", ""))
    _assert(ch05_note.contains("{key:interact}") and ch05_note.contains("逃旗手") and not ch05_note.contains("按 F"),
        "ch05 silent_order collectible note uses dynamic {key:interact} and canonical 逃旗手")
    _assert(not JSON.stringify(ch05).contains("逃旗者"), "ch05 removes legacy 逃旗者 naming")
    var ch01_raw := FileAccess.get_file_as_string("res://data/demo_ch01_moss_bell_court.json")
    var ch02_raw := FileAccess.get_file_as_string("res://data/demo_ch02_rain_foundry_canal.json")
    _assert(not ch01_raw.contains("盐白档案馆") and not ch02_raw.contains("盐白档案馆"),
        "ch01 and ch02 replace legacy 盐白档案馆 with canonical 盐白书库")
    var world_routes_raw := FileAccess.get_file_as_string("res://data/world_routes.json")
    _assert(not world_routes_raw.contains("Shift 冲刺拨开计时栅闩") and world_routes_raw.contains("{key:dash} 冲刺拨开计时栅闩"),
        "world_routes uses dynamic {key:dash} for timed dash latch hints")


func _validate_route_details_toggle(scene: Node, npc_data: Dictionary, label: String) -> void:
    var topics: Dictionary = npc_data.get("dialogue_topics", {})
    var full_route := String(topics.get("route", ""))
    var short_route := String(topics.get("route_short", ""))
    var fixture := Area2D.new()
    fixture.set_meta("label", String(npc_data.get("name", label)))
    fixture.set_meta("identity", String(npc_data.get("identity", "")))
    fixture.set_meta("help", String(npc_data.get("help", "")))
    fixture.set_meta("kind", "npc")
    fixture.set_meta("npc_id", String(npc_data.get("id", label)))
    fixture.set_meta("dialogue_topics", topics)
    scene.add_child(fixture)
    scene._show_dialogue(fixture, "...")
    var details_btn: Button = scene.ui_shell.dialogue.get_node("DialogueRouteDetails") as Button
    scene.ui_shell._topic("route")
    _assert(String(scene.dialogue_text_label.text) == short_route and details_btn.visible, label + " route opens concise route_short with details toggle")
    details_btn.pressed.emit()
    _assert(String(scene.dialogue_text_label.text) == full_route, label + " route details expands to clean full route")
    details_btn.pressed.emit()
    _assert(String(scene.dialogue_text_label.text) == short_route, label + " route details collapses back to route_short")
    scene._close_overlays()
    fixture.queue_free()


func _collect_strings(value: Variant, out: Array[String]) -> void:
    if value is String:
        out.append(String(value))
    elif value is Array:
        for entry in value:
            _collect_strings(entry, out)
    elif value is Dictionary:
        for entry in value.values():
            _collect_strings(entry, out)


func _validate_npc_clean_copy(config_path: String, npc: Dictionary) -> void:
    var npc_id := String(npc.get("id", ""))
    var texts: Array[String] = []
    _collect_strings(npc.get("dialogue", []), texts)
    _collect_strings(npc.get("story_dialogue", {}), texts)
    _collect_strings(npc.get("dialogue_topics", {}), texts)
    var hardcoded_key := RegEx.new()
    hardcoded_key.compile("(?:长?按\\s*[A-Z](?![A-Za-z0-9_])|(?<![A-Za-z0-9_{:])[A-Z]\\s*打开地图)")
    for text in texts:
        for phrase in FORBIDDEN_NPC_TEMPLATE_PHRASES:
            _assert(not text.contains(phrase), "%s NPC %s contains no residual boilerplate '%s'" % [config_path, npc_id, phrase])
        _assert(hardcoded_key.search(text) == null, "%s NPC %s contains no bare hardcoded key prompt: %s" % [config_path, npc_id, text])


func _validate_config(config_path: String) -> void:
    var config := _load_json(config_path)
    _assert(config.has("world_story"), config_path + " has world story")
    _assert(int(config.get("guides", []).size()) == 0, config_path + " has no guide arrows")
    for item in config.get("npcs", []):
        var npc: Dictionary = item
        _assert(not String(npc.get("identity", "")).is_empty(), config_path + " NPC identity exists: " + String(npc.get("id", "")))
        _assert(not String(npc.get("motive", "")).is_empty(), config_path + " NPC motive exists: " + String(npc.get("id", "")))
        _assert(not String(npc.get("help", "")).is_empty(), config_path + " NPC help exists: " + String(npc.get("id", "")))
        _assert(npc.get("dialogue", []).size() >= 2, config_path + " NPC has greeting and route dialogue: " + String(npc.get("id", "")))
        var topics: Dictionary = npc.get("dialogue_topics", {})
        _assert(not String(topics.get("route", "")).is_empty() and not String(topics.get("wish", "")).is_empty(), config_path + " NPC has route and wish choices: " + String(npc.get("id", "")))
        _validate_npc_clean_copy(config_path, npc)
    await process_frame


func _count_nodes_with_prefix(node: Node, prefix: String) -> int:
    var count := 0
    if String(node.name).begins_with(prefix):
        count += 1
    for child in node.get_children():
        count += _count_nodes_with_prefix(child, prefix)
    return count


func _load_json(path: String) -> Dictionary:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var data = JSON.parse_string(file.get_as_text())
    return data if typeof(data) == TYPE_DICTIONARY else {}


func _assert(condition: bool, label: String) -> void:
    if condition:
        print("PASS: " + label)
        return
    failures += 1
    push_error("FAIL: " + label)
