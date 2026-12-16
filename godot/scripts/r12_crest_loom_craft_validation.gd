extends SceneTree
## WP-R12-1 validation: Silksong Crest Loom Board ("契印织机盘"), four-family
## color-coded forged socket bezels, taut silk conductors, forged cold-iron
## padlock chains, active tab bone-needle indicator, locked-slot D-pad focus,
## field/artisan hiding, and DECORATIVE_MOTION steady-state zero extra redraws.

const READY := preload("res://scripts/world_ready_validation_helper.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")
const UI := preload("res://scripts/pilgrimage_interface.gd")
const BUILD := preload("res://scripts/build_system.gd")
const CREST_LOOM := preload("res://scripts/crest_loom_chrome.gd")

const SAVE_PATH := "user://r12_crest_loom_craft_validation.json"
const ARTISAN_CFG_PATH := "user://r12_crest_loom_artisan_fixture.cfg"

var checks := 0
var failures := 0


class MockArtisanPlayer extends Node:
    var hp := 5
    var max_hp := 5
    var energy := 60
    var max_energy := 100
    var build_profile := {"move_mult": 1.0}
    func get_seal_mechanism_snapshot() -> Dictionary:
        return {"label": "线势", "stacks": 0, "max_stacks": 3}
    func get_combat_ui_state() -> Dictionary:
        return {}


class MockArtisanRuntime extends Node:
    const AUDIO_SETTINGS_ROWS := [["master", "总音量"], ["music", "音乐"], ["sfx", "音效"], ["ambience", "环境"]]
    var audio_director: Node
    var player: Node
    var build_system: RefCounted
    var active_overlay := "build"
    var currency_count := 200
    var inventory_counts := {}
    var story_flags := {}
    var settings_selection := 0
    var current_room_id := "artisan_bench"
    var config := {"chapter_name": "工匠验证"}
    var boss_actor: Node
    var demo_complete := false
    func get_build_system() -> RefCounted:
        return build_system
    func is_near_shrine() -> bool:
        return false
    func is_near_artisan() -> bool:
        return true
    func near_artisan_id() -> String:
        return "apprentice"
    func _toggle_build() -> void:
        active_overlay = "build" if active_overlay.is_empty() else ""
    func _close_overlays() -> void:
        active_overlay = ""
    func _toggle_backpack() -> void:
        pass
    func _toggle_map() -> void:
        pass
    func _toggle_audio_settings() -> void:
        pass
    func _settings_selection_clamped() -> int:
        return settings_selection
    func _map_room_by_id(_id: String) -> Dictionary:
        return {"name": "工匠验证"}
    func _nearest_interactable(_range: int) -> Area2D:
        return null
    func _item_display_name(id: String) -> String:
        return id


func _initialize() -> void:
    call_deferred("run")


func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("R12_CREST_LOOM_FAIL: " + label)


func frames(count: int) -> void:
    for _i in count:
        await process_frame


func _cleanup_files() -> void:
    for suffix in ["", ".tmp", ".bak"]:
        var full := ProjectSettings.globalize_path(SAVE_PATH + suffix)
        if FileAccess.file_exists(full):
            DirAccess.remove_absolute(full)
    var cfg := ProjectSettings.globalize_path(ARTISAN_CFG_PATH)
    if FileAccess.file_exists(cfg):
        DirAccess.remove_absolute(cfg)


func run() -> void:
    root.size = Vector2i(1280, 720)
    _cleanup_files()
    var saved_motion := MOTION.enabled
    MOTION.enabled = true

    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = SAVE_PATH
    root.add_child(world)
    await READY.wait_for(world)
    await frames(3)
    world.set_process(false)
    world.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)

    var ui: Control = world.ui_shell
    var panel: Control = ui.build_panel
    check(panel != null and panel.name == "BuildOverlay", "World UI mounts BuildOverlay")

    var stage := panel.get_node_or_null(CREST_LOOM.STAGE_NAME) as Control
    var overlay := panel.get_node_or_null(CREST_LOOM.OVERLAY_NAME) as Control
    check(stage != null and overlay != null, "BuildOverlay mounts CrestLoomStage and CrestSocketOverlay")
    if stage == null or overlay == null:
        await _teardown(world, null, saved_motion)
        return

    check(stage.mouse_filter == Control.MOUSE_FILTER_IGNORE and stage.focus_mode == Control.FOCUS_NONE,
        "CrestLoomStage ignores mouse and never steals keyboard/gamepad focus")
    check(overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE and overlay.focus_mode == Control.FOCUS_NONE,
        "CrestSocketOverlay ignores mouse and never steals keyboard/gamepad focus")
    check(stage.get_index() < ui.build_art.get_index(),
        "CrestLoomStage sits behind ui.build_art and slot buttons")
    check(overlay.z_index >= 1,
        "CrestSocketOverlay layers above slot frames for padlock & chain clarity")

    # 1. Field read-only view (far from shrine, not near artisan): loom hides cleanly.
    var shrine: Area2D = null
    for child in LEVEL_HOST.children(world):
        if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
            shrine = child
            break
    check(shrine != null, "World start region provides a real save_point shrine")
    if shrine != null:
        world.player.global_position = shrine.global_position + Vector2(680.0, 0.0)
    check(not world.is_near_shrine(), "Player starts away from shrine for field read-only check")
    world._toggle_build()
    await frames(3)
    check(panel.visible and not stage.visible and not overlay.visible,
        "Field read-only cycling view hides CrestLoomStage and CrestSocketOverlay cleanly")
    check(ui.build_grid.get_child_count() == 2,
        "Field read-only view keeps both quick-cycle controls intact")
    world._close_overlays()
    await frames(2)

    # 2. Move player to real shrine workstation and configure a mixed loadout:
    #    - all 3 crests unlocked for mandala switching;
    #    - mechanisms empty so locked expansion slots (awaiting mechanism / 承力扣) exist;
    #    - active equipped + empty + locked slots across all 4 families.
    if shrine != null:
        world.player.global_position = shrine.global_position
    check(world.is_near_shrine(), "Player stands at shrine workstation")
    var build_sys: RefCounted = world.build_system
    build_sys.state.unlocked_crests = ["crimson", "bell", "salt"]
    build_sys.state.unlocked_skills = ["cleave", "needle"]
    build_sys.state.unlocked_tools = ["shard", "mine"]
    build_sys.state.unlocked_passives = ["stride", "shell", "mender"]
    build_sys.state.mechanisms = []
    build_sys.state.crafted = []
    build_sys.state.crest = "crimson"
    build_sys.state.equipped_families.thread_skill = ["cleave", ""]
    build_sys.state.equipped_families.tool = ["shard", ""]
    build_sys.state.equipped_families.combat_accessory = ["shell", "", ""]
    build_sys.state.equipped_families.travel_accessory = ["stride", "", ""]
    build_sys._normalize_active_slots()

    world._toggle_build()
    ui.build_category = "契印"
    ui.refresh_build()
    await frames(3)

    # 3. Verify Crest Loom Mandala switches bespoke geometry across crimson / bell / salt.
    var expected_mandalas := {
        "crimson": "crimson_loom",
        "bell": "bell_rosewheel",
        "salt": "salt_astrolabe",
    }
    var seen_styles := {}
    for target_seal in ["crimson", "bell", "salt"]:
        var clicked := false
        for child in ui.build_grid.get_children():
            if child is Button and String(child.get_meta("build_id", "")) == target_seal:
                child.focus_entered.emit()
                clicked = true
                break
        check(clicked, "Crest page exposes button for seal '%s'" % target_seal)
        await frames(2)
        var s_state: Dictionary = stage.call("get_loom_state")
        var o_state: Dictionary = overlay.call("get_loom_state")
        check(stage.visible and overlay.visible and bool(s_state.show_mandala) and ui.build_art.visible,
            "Crest page shows CrestLoomStage mandala and overlay for '%s'" % target_seal)
        check(String(s_state.seal_id) == target_seal and String(s_state.mandala_style) == String(expected_mandalas[target_seal]),
            "Crest '%s' renders bespoke mandala style '%s' (got '%s')" % [target_seal, expected_mandalas[target_seal], String(s_state.mandala_style)])
        check(String(o_state.seal_id) == target_seal,
            "CrestSocketOverlay syncs active seal '%s'" % target_seal)
        seen_styles[String(s_state.mandala_style)] = true
    check(seen_styles.size() == 3, "All three crests render three distinct mandala geometries")

    # Verify orbital 4-family constellation on Crest page connects occupied silk conductors,
    # empty grooves, and locked padlocks into central build_art medallion.
    var crest_stage_state: Dictionary = stage.call("get_loom_state")
    var orbital_fams: Array = crest_stage_state.orbital_families_present
    check(orbital_fams.has("thread_skill") and orbital_fams.has("tool") and orbital_fams.has("combat_accessory") and orbital_fams.has("travel_accessory"),
        "Crest loom mandala orbits all four equipment families around central build_art medallion")
    check(int(crest_stage_state.orbital_conductor_count) >= 4,
        "Occupied slots connect luminous taut silk conductors into build_art medallion (%d)" % int(crest_stage_state.orbital_conductor_count))
    check(int(crest_stage_state.orbital_groove_count) >= 1,
        "Empty unlocked slots draw dimmed muted-iron trace grooves (%d)" % int(crest_stage_state.orbital_groove_count))
    check(int(crest_stage_state.orbital_padlock_count) >= 1,
        "Locked slots render cold-iron padlock markers on loom constellation (%d)" % int(crest_stage_state.orbital_padlock_count))
    var crest_tab_rect: Rect2 = overlay.call("get_loom_state").active_tab_rect
    check(crest_tab_rect.is_equal_approx(Rect2(ui.build_tabs[0].position, ui.build_tabs[0].size)),
        "Active tab bone-needle & crimson-knot indicator aligns to active '契印' tab")

    # 4. Verify all four slot families on equipment pages: distinct bezels, conductors, padlocks.
    var family_cases := [
        {"category": "技能", "family": "thread_skill", "bezel": "gothic_pointed_arch", "tab_idx": 1},
        {"category": "战具", "family": "tool", "bezel": "brass_rhombus_collar", "tab_idx": 2},
        {"category": "铭饰", "family": "combat_accessory", "bezel": "ruby_steel_octagon", "tab_idx": 3},
        {"category": "铭饰", "family": "travel_accessory", "bezel": "amber_compass_ring", "tab_idx": 3},
    ]
    var seen_bezels := {}
    for spec in family_cases:
        ui.build_category = String(spec.category)
        if String(spec.category) == "铭饰":
            ui.build_family = String(spec.family)
        ui.build_assign_slot = 0
        ui.refresh_build()
        await frames(2)
        var s_state: Dictionary = stage.call("get_loom_state")
        var o_state: Dictionary = overlay.call("get_loom_state")
        check(stage.visible and overlay.visible and not bool(s_state.show_mandala),
            "%s (%s) renders slot bezels/conductors while mandala stays hidden with build_art" % [spec.category, spec.family])
        check(String(s_state.active_family) == String(spec.family),
            "%s syncs active family '%s'" % [spec.category, spec.family])
        var slots_list: Array = s_state.slots
        check(slots_list.size() == ui.build_slot_buttons.size() and slots_list.size() >= 2,
            "%s exposes slot bezel metadata for every visible slot button (%d)" % [spec.family, slots_list.size()])
        var all_match_bezel := true
        for slot_entry in slots_list:
            if String(slot_entry.bezel_style) != String(spec.bezel):
                all_match_bezel = false
        check(all_match_bezel,
            "%s uses family-coded forged bezel '%s'" % [spec.family, spec.bezel])
        seen_bezels[String(spec.bezel)] = true
        check(int(s_state.occupied_conductor_count) >= 1,
            "%s draws luminous taut silk conductor for occupied slot (%d)" % [spec.family, int(s_state.occupied_conductor_count)])
        check(int(o_state.locked_padlock_count) >= 1,
            "%s draws forged cold-iron padlock & chains overlay on locked slot (%d)" % [spec.family, int(o_state.locked_padlock_count)])
        var tab_btn: Button = ui.build_tabs[int(spec.tab_idx)]
        check(Rect2(o_state.active_tab_rect).is_equal_approx(Rect2(tab_btn.position, tab_btn.size)),
            "Active tab indicator tracks '%s' tab" % spec.category)
    check(seen_bezels.size() == 4, "All four slot families have four distinct forged bezel geometries")

    # Verify empty-slot muted-iron groove differentiation on combat_accessory (slot 0 equipped, slot 1 empty, slot 2 locked).
    ui.build_category = "铭饰"
    ui.build_family = "combat_accessory"
    ui.refresh_build()
    await frames(2)
    var combat_state: Dictionary = stage.call("get_loom_state")
    check(int(combat_state.occupied_conductor_count) == 1 and int(combat_state.empty_groove_count) == 1 and int(combat_state.locked_padlock_count) == 1,
        "Combat accessory page simultaneously distinguishes equipped silk (1), empty groove (1), and locked padlock (1)")

    # 5. Locked-slot D-pad focusability (U02) under CrestSocketOverlay padlock chains.
    ui.build_category = "战具"
    ui.build_assign_slot = 0
    ui.refresh_build()
    await frames(2)
    var tool_overlay_state: Dictionary = overlay.call("get_loom_state")
    check(int(tool_overlay_state.locked_padlock_count) == 1,
        "Tool slot 2 displays forged cold-iron padlock & chain overlay")
    check(ui.build_slot_buttons.size() == 2 and ui.build_slot_buttons[1].focus_mode == Control.FOCUS_ALL and not ui.build_slot_buttons[1].disabled,
        "Locked tool slot stays focusable and enabled for controller inspection under overlay")
    ui.build_slot_buttons[0].grab_focus()
    await frames(1)
    var nav_right := InputEventJoypadButton.new()
    nav_right.device = -1
    nav_right.button_index = JOY_BUTTON_DPAD_RIGHT
    nav_right.pressed = true
    ui.get_viewport().push_input(nav_right)
    await frames(2)
    check(ui.get_viewport().gui_get_focus_owner() == ui.build_slot_buttons[1],
        "Controller D-pad reaches locked slot smoothly through MOUSE_FILTER_IGNORE CrestSocketOverlay")
    ui.build_slot_buttons[1].pressed.emit()
    await frames(2)
    check(ui.build_assign_slot == 1 and ui.build_detail.text.contains("尚未解锁"),
        "Selecting locked slot updates assign target and displays unlock condition")

    # 6. 强化 & 构筑 tab hiding on workstation + Artisan view hiding.
    ui.build_category = "强化"
    ui.refresh_build()
    await frames(2)
    check(not stage.visible and not ui.build_art.visible,
        "Workstation '强化' tab hides CrestLoomStage cleanly while build_art is hidden")
    check(int(overlay.call("get_loom_state").locked_padlock_count) == 0,
        "Workstation '强化' tab draws zero padlock overlays")
    ui.build_category = "构筑"
    ui.refresh_build()
    await frames(2)
    check(not stage.visible,
        "Workstation '构筑' tab hides CrestLoomStage cleanly")

    var artisan_runtime := MockArtisanRuntime.new()
    root.add_child(artisan_runtime)
    artisan_runtime.player = MockArtisanPlayer.new()
    artisan_runtime.add_child(artisan_runtime.player)
    artisan_runtime.build_system = BUILD.new()
    var artisan_ui := UI.new()
    artisan_ui.accessibility_path = ARTISAN_CFG_PATH
    artisan_runtime.add_child(artisan_ui)
    artisan_ui.bind(artisan_runtime)
    artisan_ui.set_process(false)
    artisan_ui.build_panel.visible = true
    artisan_ui.refresh_build()
    await frames(2)
    var artisan_stage := artisan_ui.build_panel.get_node_or_null(CREST_LOOM.STAGE_NAME) as Control
    var artisan_overlay := artisan_ui.build_panel.get_node_or_null(CREST_LOOM.OVERLAY_NAME) as Control
    check(artisan_stage != null and artisan_overlay != null and not artisan_stage.visible and not artisan_overlay.visible,
        "Artisan reinforcement view hides both CrestLoomStage and CrestSocketOverlay cleanly")

    # 7. DECORATIVE_MOTION.enabled = false and idle steady-state: 0 extra redraws!
    ui.build_category = "契印"
    ui.refresh_build()
    await frames(2)
    MOTION.enabled = false
    for target_seal in ["bell", "salt", "crimson"]:
        for child in ui.build_grid.get_children():
            if child is Button and String(child.get_meta("build_id", "")) == target_seal:
                child.focus_entered.emit()
                break
        await frames(1)
        check(not bool(stage.call("get_loom_state").pulse_active) and not stage.is_processing(),
            "DECORATIVE_MOTION.enabled = false suppresses pulse animation on '%s'" % target_seal)
    await frames(2)
    var stage_draws_before := int(stage.call("get_loom_state").draw_count)
    var overlay_draws_before := int(overlay.call("get_loom_state").draw_count)
    var stage_motion_before := int(stage.call("get_loom_state").motion_redraw_count)
    var overlay_motion_before := int(overlay.call("get_loom_state").motion_redraw_count)
    for _tick in 12:
        ui.refresh_build()
        await frames(1)
    var stage_draws_after := int(stage.call("get_loom_state").draw_count)
    var overlay_draws_after := int(overlay.call("get_loom_state").draw_count)
    var stage_motion_after := int(stage.call("get_loom_state").motion_redraw_count)
    var overlay_motion_after := int(overlay.call("get_loom_state").motion_redraw_count)
    check(stage_draws_after == stage_draws_before and overlay_draws_after == overlay_draws_before,
        "DECORATIVE_MOTION.enabled = false steady state performs 0 extra redraws (stage=%d->%d overlay=%d->%d)" % [stage_draws_before, stage_draws_after, overlay_draws_before, overlay_draws_after])
    check(stage_motion_after == stage_motion_before and overlay_motion_after == overlay_motion_before,
        "DECORATIVE_MOTION.enabled = false records 0 cosmetic motion redraws")

    # Re-enable DECORATIVE_MOTION, trigger a crest transition pulse, let it settle,
    # then confirm idle steady-state returns to 0 redraws and stops _process.
    MOTION.enabled = true
    for child in ui.build_grid.get_children():
        if child is Button and String(child.get_meta("build_id", "")) == "bell":
            child.focus_entered.emit()
            break
    check(bool(stage.call("get_loom_state").pulse_active) and stage.is_processing(),
        "DECORATIVE_MOTION.enabled = true triggers brief resonance pulse on crest switch")
    for _step in 12:
        stage._process(0.04)
        overlay._process(0.04)
    await frames(2)
    check(not bool(stage.call("get_loom_state").pulse_active) and not stage.is_processing() and not overlay.is_processing(),
        "Resonance pulse settles cleanly back to idle with _process disabled")
    var idle_stage_draws := int(stage.call("get_loom_state").draw_count)
    var idle_overlay_draws := int(overlay.call("get_loom_state").draw_count)
    await frames(12)
    check(int(stage.call("get_loom_state").draw_count) == idle_stage_draws and int(overlay.call("get_loom_state").draw_count) == idle_overlay_draws,
        "Idle steady state performs 0 extra redraws after pulse settles")

    # Verify visual render actually drew non-zero frames under both headless and opengl3.
    check(idle_stage_draws > 0 and idle_overlay_draws > 0,
        "CrestLoomStage and CrestSocketOverlay completed actual CanvasItem _draw() passes (stage=%d overlay=%d)" % [idle_stage_draws, idle_overlay_draws])

    await _teardown(world, artisan_runtime, saved_motion)


func _teardown(world: Node, artisan_runtime: Node, saved_motion: bool) -> void:
    MOTION.enabled = saved_motion
    if is_instance_valid(world):
        world._close_overlays()
        AUDIO_RETIREMENT.retire_tree(world)
        world.free()
    if is_instance_valid(artisan_runtime):
        AUDIO_RETIREMENT.retire_tree(artisan_runtime)
        artisan_runtime.free()
    await frames(3)
    check(await AUDIO_RETIREMENT.drain(self), "AudioStreamPlayback drains cleanly before exit")
    _cleanup_files()
    if failures == 0:
        print("R12_CREST_LOOM_CRAFT_VALIDATION_PASS checks=%d failures=0" % checks)
    else:
        print("R12_CREST_LOOM_CRAFT_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)
