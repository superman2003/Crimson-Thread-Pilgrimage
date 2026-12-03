extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MARKER := preload("res://scripts/world_wayfinding.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
    call_deferred("run")
func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)
func run() -> void:
    var scene: Node = load("res://scenes/World.tscn").instantiate()
    scene.world_resume = false
    scene.world_save_path = "user://wayfinding_validation.json"
    root.add_child(scene)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(scene)
    await process_frame
    scene.set_process(false)
    scene.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)
    var rests: Array = []
    for child in LEVEL_HOST.children(scene):
        if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
            rests.append(child)
    check(not rests.is_empty(), "authored rest points exist")
    scene.story_flags.erase("tutorial_interaction_seen_save_point")
    var first_rest := true
    for rest in rests:
        var marker: Node = rest.get_node("Wayfinding")
        check(marker.symbol == "rest", "all checkpoints share flame glyph")
        scene.player.global_position = rest.global_position + Vector2(350, 0)
        marker._process(0)
        check(not marker.visible and marker.key_hint.is_empty(), "distant/hidden checkpoint has no floating prompt")
        scene.player.global_position = rest.global_position
        marker._process(0)
        check(marker.visible and marker.nearby, "approaching rest shows object pictogram")
        await process_frame
        var rest_caption := marker.get_node_or_null("Caption") as Node2D
        var expected_lift := -48.0 if String(rest.name) == "save_first_bell" else 0.0
        check(rest_caption != null and is_equal_approx(rest_caption.position.y,expected_lift), "only the first shrine caption has jump clearance")
        if first_rest:
            check(String(scene.toast_label.text).contains("休息"), "first rest encounter teaches interaction once")
            first_rest = false
        scene.toast_label.text = "sentinel"
        marker._process(0)
        check(scene.toast_label.text == "sentinel", "repeat rest encounter does not replace toast with tutorial")
        scene.active_overlay = "map"
        marker._process(0)
        check(not marker.visible and marker.key_hint.is_empty(), "overlay clears nearby prompt")
        scene.active_overlay = ""
    var saved := preload("res://scripts/world_state.gd").new()
    check(saved.read(scene.world_save_path) and bool(saved.data.story_flags.get("tutorial_interaction_seen_save_point", false)), "seen tutorial persists in save")
    var portal: Node = LEVEL_HOST.find(scene, "moss_rain_pipe")
    var sign: Node = portal.get_node("Wayfinding")
    check(sign.physical_sign and sign.symbol == "forge" and sign.interact_to_enter, "junction sign marks the foundry as an interactable entrance")
    scene.player.global_position = portal.global_position
    sign._process(0)
    var bindings := InputMap.action_get_events("interact")
    InputMap.action_erase_events("interact")
    var event := InputEventKey.new()
    event.physical_keycode = KEY_E
    InputMap.action_add_event("interact", event)
    scene.story_flags.erase("tutorial_interaction_seen_portal")
    scene.toast_label.text = "portal sentinel"
    sign._process(0)
    check(scene.toast_label.text == "portal sentinel" and not scene.story_flags.has("tutorial_interaction_seen_portal"), "key-operated passage uses its proximity caption without a second tutorial toast")
    check(sign.key_hint == "E", "proximity key follows remapping")
    # The plate hangs behind the actors; its key and caption must not.
    await process_frame
    var caption: Node2D = sign.get_node_or_null("Caption")
    check(sign.z_index < 0 and caption != null and not caption.z_as_relative and caption.z_index >= 20 and caption.z_index > scene.player.z_index, "portal caption is drawn in front of whoever stands at the plate")
    check(caption != null and caption.is_visible_in_tree() and sign.interaction_caption.begins_with("E · "), "portal caption is shown with the key")
    check(caption != null and is_zero_approx(caption.position.y), "unrelated passage keeps its authored caption height")
    var revisit: Area2D = LEVEL_HOST.find(scene, "a01_court_sleeping_bell_home")
    check(is_instance_valid(revisit), "first-route revisit latch exists")
    if is_instance_valid(revisit):
        scene.player.global_position = revisit.global_position
        var revisit_sign: Node2D = revisit.get_node("Wayfinding")
        revisit_sign._process(0)
        await process_frame
        var revisit_caption := revisit_sign.get_node_or_null("Caption") as Node2D
        check(revisit_caption != null and is_equal_approx(revisit_caption.position.y, -216.0), "revisit caption clears the jump lane without moving the sign plate")
        check(revisit_sign.position.is_equal_approx(Vector2(0, 20)) and revisit_sign.interaction_caption.begins_with("E · 查看门闩"), "same latch and remapped key remain usable under the raised caption")
    var locked: Area2D = LEVEL_HOST.find(scene, "moss_salt_shortcut_lower")
    check(is_instance_valid(locked), "fresh world has its authored salt return latch")
    if is_instance_valid(locked):
        scene.ui_shell.accessibility["tutorial_hints"] = false
        scene.player.global_position = Vector2(200, 3400)
        var latch: Node = locked.get_node("Wayfinding")
        latch._process(0)
        check(latch.interaction_caption.begins_with("E · 查看门闩"), "quiet mode retains the remapped locked-door caption")
        scene._try_interact()
        check(scene.toast_label.text.contains("门闩在另一侧") and not scene.world_portal_request_pending, "quiet mode keeps the actual rejection and does not open the gate")
        scene.ui_shell.accessibility["tutorial_hints"] = true
    InputMap.action_erase_events("interact")
    for binding in bindings:
        InputMap.action_add_event("interact", binding)
    for child in LEVEL_HOST.children(scene):
        if child is Area2D and child.has_meta("map_seller_region"):
            scene.player.global_position = child.global_position
            var marker: Node = child.get_node("Wayfinding")
            marker._process(0)
            check(marker.symbol == "map" and not child.has_node("MapSellerMarker"), "map seller uses distinct book-map glyph without price caption")
    var trial_bell: Area2D = LEVEL_HOST.find(scene, "challenge_shrine_ch01_crown_nook")
    check(is_instance_valid(trial_bell), "real Crown Nook trial bell is present")
    if is_instance_valid(trial_bell):
        var marker: Node2D = trial_bell.get_node("Wayfinding")
        scene.player.global_position = trial_bell.global_position
        marker._process(0)
        check(marker.visible and not marker.interaction_caption.is_empty(), "idle trial bell advertises its interaction")
        scene.active_challenge_id = String(trial_bell.get_meta("challenge_id"))
        marker._process(0)
        check(not marker.visible and marker.key_hint.is_empty() and marker.interaction_caption.is_empty(),
            "the active trial bell does not draw an interaction cue over the fight")
        check(trial_bell.is_visible_in_tree() and scene.interaction_target() == trial_bell,
            "bell prop and existing interaction routing are unchanged")
        scene.active_challenge_id = "another_trial"
        marker._process(0)
        check(marker.visible and not marker.interaction_caption.is_empty(), "different trial does not mute the nearby inactive bell")
        scene.active_challenge_id = ""
        marker._process(0)
        check(marker.visible and not marker.interaction_caption.is_empty(), "trial bell advertises retry or reward again after the fight")
    var targeting_checks := preload("res://scripts/interaction_targeting_validation.gd").new()
    await targeting_checks.run(scene, check)
    scene.ui_shell._process(0)
    check(not scene.ui_shell.prompt.visible and scene.ui_shell.prompt.text.is_empty(), "HUD does not duplicate interaction prose")
    scene.player.global_position = portal.global_position
    check(scene.world_passage.begin("moss_rain_pipe"), "pipe begins")
    var floor_art: Texture2D = scene.world_passage.get_node("AuthoredFloor").material.get_shader_parameter("edge_atlas")
    var ceiling_art: Texture2D = scene.world_passage.get_node("AuthoredCeiling").material.get_shader_parameter("edge_atlas")
    check(floor_art.resource_path != ceiling_art.resource_path, "floor and ceiling use independently authored images")
    var rim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/flat_maps/shared_ink/edges.json"))
    var floor_data: Dictionary = rim.floor
    var anchor: float = floor_data.anchor_v
    var max_rim_shift := maxf(absf(float(floor_data.edge_pixel_range[0])/float(floor_data.height)-anchor),absf(float(floor_data.edge_pixel_range[1])/float(floor_data.height)-anchor))*600*0.18+600/255
    check(max_rim_shift < 20, "painted floor rim stays within 20px of collision; boots remain readable")
    var endpoint_count := 0
    var mounts: Array = []
    for child in scene.world_passage.get_children():
        check(not child is CanvasLayer and not child is Label, "pipe contains no text guidance layer")
        if String(child.name).begins_with("Endpoint_"):
            endpoint_count += 1
            mounts.append(child.mount)
            check(child is Node2D and child.physical_sign, "pipe endpoint is grounded sign")
    check(mounts.has("stone") and mounts.has("lantern"), "pipe mixes grounded and hanging signs with same semantic glyphs")
    check(endpoint_count == 2, "both pipe directions have physical signs")
    scene.world_passage._return_to_source(true)
    var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_routes.json"))
    var crown_return: Dictionary = {}
    for route in authored.chapters["demo_ch06_silent_crown_core"].portals:
        if route.id == "world_6_5_back":
            crown_return = route
            break
    var entrance_point: Array = crown_return.get("position", [])
    check(entrance_point.size() == 2
        and Vector2(float(entrance_point[0]), float(entrance_point[1])) == Vector2(2870, 660)
        and is_equal_approx(float(crown_return.get("sign_caption_lift", 0.0)), 144.0)
        and String(crown_return.get("required_ability", "")) == "lantern_phase",
        "Crown entrance moves only the return caption, not its ability lock or trigger")
    scene.free()
    await process_frame
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path("user://wayfinding_validation.json" + suffix))
    print("WORLD_WAYFINDING checks=%d failures=%d" % [checks, failures])
    quit(1 if failures else 0)
