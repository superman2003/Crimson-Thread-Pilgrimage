extends SceneTree
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const PROMPTS := preload("res://scripts/input_prompt_bindings.gd")
const UI := preload("res://scripts/pilgrimage_interface.gd")
const AUDIO := preload("res://scripts/audio_retirement.gd")
const SAVE := "user://input_prompt_validation.json"
var checks := 0
var failures := 0
var original_bindings: Dictionary = {}

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var world: Node = load("res://scenes/World.tscn").instantiate()
    world.world_resume = false
    world.world_save_path = SAVE
    root.add_child(world)
    await preload("res://scripts/world_ready_validation_helper.gd").wait_for(world)
    world.set_process(false)
    world.set_physics_process(false)
    world.player.set_physics_process(false)
    for enemy in get_nodes_in_group("enemy"):
        enemy.set_physics_process(false)
    var ui: Control = world.ui_shell
    ui.set_process(false)
    for action in ["interact", "jump", "attack", "close_overlay", "skill_1","hook","bell_guard","lantern_phase","crown_resonance","dash"]:
        original_bindings[action] = InputMap.action_get_events(action).duplicate()
    _bind("interact", [_key(KEY_F), _button(JOY_BUTTON_BACK)])
    _bind("jump", [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
    var left := InputEventMouseButton.new()
    left.button_index = MOUSE_BUTTON_LEFT
    _bind("attack", [left, _key(KEY_J), _button(JOY_BUTTON_X)])
    _bind("close_overlay", [_key(KEY_ESCAPE), _button(JOY_BUTTON_B)])
    _bind("skill_1", [_key(KEY_L), _button(JOY_BUTTON_Y)])

    # Go through the real viewport input callback, not only the pure formatter.
    await _send(_key(KEY_F))
    _check(ui._short_binding("interact") == "F", "keyboard prompts read the live action map")
    _check(ui._short_binding("attack") == "J" and PROMPTS.action_label("attack", true) == "J / 鼠标左键", "keyboard reaches the attack even if the mouse was registered first")
    await _send(_button(JOY_BUTTON_GUIDE, 7))
    _check(ui._short_binding("interact") == "手柄 Back", "viewport controller input switches interaction prompt")
    _check(ui._short_binding("jump") == "手柄 A", "controller jump hint is independent of event order")
    _check(ui._short_binding("skill_1") == "手柄 Y", "HUD skill prompt follows the same device")
    _check(PROMPTS.action_label("attack", true) == "手柄 X", "the controller lesson has only its own device")
    _check(ui._dialogue_binding_hint() == "手柄 Back 继续\n手柄 B 离开", "dialogue uses real interact and close-overlay bindings")

    var rest: Area2D
    for child in LEVEL_HOST.children(world):
        if child is Area2D and String(child.get_meta("kind", "")) == "save_point":
            rest = child
            break
    _check(is_instance_valid(rest), "real world has a checkpoint sign fixture")
    if is_instance_valid(rest):
        # Positioning is a fixture; selection and displayed prompt use production logic.
        world.player.global_position = rest.global_position
        var marker: Node = rest.get_node("Wayfinding")
        marker._process(0.0)
        _check(marker.nearby and marker.key_hint == "手柄 Back", "real world sign displays active controller binding")
        _bind("interact", [_key(KEY_E), _button(JOY_BUTTON_X)])
        marker._process(0.0)
        _check(marker.key_hint == "手柄 X", "sign refresh reads remapped controller binding immediately")
        await _send(_key(KEY_E))
        marker._process(0.0)
        _check(marker.key_hint == "E", "same sign switches back to remapped keyboard key")
        var old_route: Variant=world.config.get("boss_route_via_exploration",false)
        world.world_mode=false;world.config["boss_route_via_exploration"]=true
        _check(world._chapter_objective_text().contains("E 呼叫升降笼"),"chapter lift objective reads remapped keyboard binding")
        world.world_mode=true;world.config["boss_route_via_exploration"]=old_route

        await _send(_button(JOY_BUTTON_GUIDE, 7))
        world.world_mode=false;world.config["boss_route_via_exploration"]=true
        _check(world._chapter_objective_text().contains("手柄 X 呼叫升降笼"),"chapter lift objective reads active controller binding")
        world.world_mode=true;world.config["boss_route_via_exploration"]=old_route
        world.active_overlay = "dialogue"
        marker._process(0.0)
        _check(not marker.nearby and marker.key_hint.is_empty(), "overlay still suppresses world interaction prompt")
        world.active_overlay = ""

    ui.accessibility["tutorial_hints"] = true
    var teaching_room: String = world.current_room_id
    world.current_room_id = "entry_bell"
    ui._process(0.0)
    _check(not ui.tutorial_hint.visible, "opening does not duplicate contextual teaching with general shortcuts")
    world.current_room_id = "court_hub"
    ui._process(0.0)
    _check(ui.tutorial_hint.visible, "general shortcuts stay available beyond the opening")
    _check(ui.tutorial_hint.text.contains("手柄 A") and ui.tutorial_hint.text.contains("手柄 X"), "existing tutorial HUD refresh uses controller mapping")
    world.current_room_id = teaching_room
    ui.dialogue.show()
    world.active_overlay = "dialogue"
    ui._process(0.0)
    _check(ui.dialogue_hint.text == "手柄 X 继续\n手柄 B 离开", "visible dialogue refreshes after a remap")
    for line in ui.dialogue_hint.text.split("\n"):
        _check(ui.dialogue_hint.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= ui.dialogue_hint.size.x, "controller dialogue label fits its own column")
    await _capture("controller", world)
    await _send(_key(KEY_E))
    ui._process(0.0)
    _check(ui.dialogue_hint.text == "E 继续\nEscape 离开", "visible dialogue switches to keyboard without reopening")
    await _capture("keyboard", world)
    world.active_overlay = ""
    ui.dialogue.hide()

    await _send(_button(JOY_BUTTON_GUIDE, 7))
    var replacement := UI.new()
    _check(replacement._short_binding("jump") == "手柄 A", "replacement region UI keeps current device without retaining old UI")
    replacement.free()
    Input.joy_connection_changed.emit(8, false)
    _check(ui._short_binding("jump") == "手柄 A", "another controller disconnect does not steal the active mode")
    # Disconnect during the gap between region UI lifetimes.
    Input.joy_connection_changed.disconnect(ui._on_joy_connection_changed)
    Input.joy_connection_changed.emit(7, false)
    Input.joy_connection_changed.connect(ui._on_joy_connection_changed)
    _check(ui._short_binding("jump") == "Space", "active controller disconnect returns to keyboard")
    Input.joy_connection_changed.emit(7, true)
    _check(ui._short_binding("jump") == "Space", "reconnection alone does not claim input mode")

    await _send(_axis(JOY_AXIS_LEFT_X, 0.18, 7))
    await _send(_axis(JOY_AXIS_TRIGGER_LEFT, -1.0, 7))
    await _send(_axis(JOY_AXIS_RIGHT_Y, NAN, 7))
    _check(ui._short_binding("jump") == "Space", "stick drift, resting trigger and NaN cannot change mode")
    await _send(_axis(JOY_AXIS_LEFT_X, -0.9, 7))
    _check(ui._short_binding("jump") == "手柄 A", "deliberate negative stick input selects controller")
    var key_release := _key(KEY_SPACE)
    key_release.pressed = false
    await _send(key_release)
    var repeat_key := _key(KEY_SPACE)
    repeat_key.echo = true
    await _send(repeat_key)
    await _send(InputEventMouseMotion.new())
    _check(ui._short_binding("jump") == "手柄 A", "key release, key echo and mouse motion do not flicker hints")
    var mouse := InputEventMouseButton.new()
    mouse.button_index = MOUSE_BUTTON_LEFT
    mouse.pressed = true
    mouse.position = Vector2(-100, -100)
    await _send(mouse)
    _check(ui._short_binding("jump") == "Space", "mouse click selects keyboard and mouse prompts")
    _check(ui._short_binding("attack") == "鼠标左键", "a real click prefers the mouse shortcut")
    mouse.pressed = false
    await _send(mouse)
    await _send(_key(KEY_D))
    _check(ui._short_binding("attack") == "J", "keyboard movement restores the keyboard shortcut")
    await _send(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9, 7))
    _check(ui._short_binding("jump") == "手柄 A", "intentional trigger press selects controller")

    var specific := _button(JOY_BUTTON_X, 8)
    _bind("jump", [specific, _key(KEY_K)])
    _check(ui._short_binding("jump") == "键盘 K", "another device's binding falls back explicitly to keyboard")
    _bind("jump", [specific])
    _check(ui._short_binding("jump") == "未设置", "other-device-only action does not advertise an unusable button")
    _bind("jump", [_button(JOY_BUTTON_Y)])
    _check(ui._short_binding("jump") == "手柄 Y", "device-independent controller binding remains usable")
    _bind("jump", [])
    _check(ui._short_binding("jump") == "未设置" and ui._short_binding("validation_missing_action") == "未设置", "empty and missing actions have honest prompts")
    _bind("jump", [InputEventKey.new(), _key(KEY_K)])
    _check(ui._short_binding("jump") == "键盘 K", "invalid empty key cannot hide a valid fallback")
    var modified := _key(KEY_K)
    modified.ctrl_pressed = true
    _check(PROMPTS.binding_label(modified).contains("Ctrl") and PROMPTS.binding_label(modified).contains("K"), "physical key labels preserve required modifiers")
    var logical := InputEventKey.new()
    logical.keycode = KEY_Q
    _check(PROMPTS.binding_label(logical) == "Q", "logical-only keyboard binding displays correctly")
    _check(PROMPTS.binding_label(_axis(JOY_AXIS_LEFT_X, -1.0)) == "左摇杆 ←", "left-stick binding uses readable direction")
    _check(PROMPTS.binding_label(_axis(JOY_AXIS_RIGHT_Y, 1.0)) == "右摇杆 ↓", "right-stick binding uses readable direction")
    _check(PROMPTS.binding_label(_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)) == "手柄 L2", "trigger binding has a readable control name")
    var side_button := InputEventMouseButton.new()
    side_button.button_index = MOUSE_BUTTON_XBUTTON1
    _check(PROMPTS.binding_label(side_button) == "鼠标侧键 1", "mouse side-button remaps have a readable label")

    _authored_hints(world)
    for action in original_bindings:
        _bind(action, original_bindings[action])
    PROMPTS.observe(_key(KEY_SPACE))
    AUDIO.retire_tree(world)
    world.queue_free()
    await process_frame
    _check(await AUDIO.drain(self), "prompt validation retires its real world audio")
    for suffix in ["", ".tmp", ".bak"]:
        if FileAccess.file_exists(SAVE + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
    print("INPUT_PROMPT_VALIDATION checks=%d failures=%d" % [checks, failures])
    quit(0 if failures == 0 else 1)

func _authored_hints(world: Node) -> void:
    var hints:=preload("res://scripts/authored_control_hints.gd")
    var knowledge:=preload("res://scripts/survey_map_knowledge.gd")
    var source:="按 K 钩住铜环；按 Q 格挡；长按 E 穿影门；按 R 共鸣。"
    _bind("hook",[_key(KEY_F),_button(JOY_BUTTON_RIGHT_SHOULDER)])
    _bind("interact",[_key(KEY_E),_button(JOY_BUTTON_X)])
    _bind("bell_guard",[_key(KEY_Z),_button(JOY_BUTTON_LEFT_SHOULDER)])
    _bind("lantern_phase",[_key(KEY_C),_axis(JOY_AXIS_TRIGGER_LEFT,1)])
    _bind("crown_resonance",[_key(KEY_V),_button(JOY_BUTTON_Y)])
    _bind("dash",[_key(KEY_ALT),_button(JOY_BUTTON_RIGHT_STICK)])
    PROMPTS.observe(_key(KEY_P))
    _check(hints.render(source)=="按 F 钩住铜环；按 Z 格挡；按住 C 穿影门；按 V 共鸣。","authored ability instructions resolve all four current keyboard bindings")
    _check(hints.render("{key:dash} 冲刺拨开计时栅闩。")=="Alt 冲刺拨开计时栅闩。","authored dash placeholder resolves remapped keyboard binding")
    _check(hints.render("Shift 冲刺拨开计时栅闩。")=="Alt 冲刺拨开计时栅闩。","legacy Shift dash hint resolves remapped keyboard binding")
    _check(hints.gate_instruction("thread_dash")=="在门前按 Alt，冲刺拨开计时栅闩。","thread_dash gate instruction uses remapped dash binding")
    var dialogue_fixture := Area2D.new()
    dialogue_fixture.set_meta("label", "测试")
    dialogue_fixture.set_meta("identity", "")
    dialogue_fixture.set_meta("help", "")
    world.add_child(dialogue_fixture)
    world._show_dialogue(dialogue_fixture, "按 F 交谈，按 Shift 冲刺。")
    _check(String(world.dialogue_text_label.text) == "按 E 交谈，按 Alt 冲刺。", "dialogue renderer resolves legacy key hints without explicit {key:} tokens")
    world._close_overlays()
    dialogue_fixture.queue_free()
    _check(hints.render("按 K 钩住；按 F 交谈。")=="按 F 钩住；按 E 交谈。","inserted labels are never reinterpreted as another action's legacy key")
    _check(hints.render("按 Key 记录；K 是题记编号。")=="按 Key 记录；K 是题记编号。","ordinary prose and key-name prefixes stay unchanged")
    var room: Dictionary=world.config.map_rooms[0]
    var before: Dictionary=room.duplicate(true)
    room.guide=source
    _check(world._room_map_copy(String(room.id),"guide","").contains("按 F 钩住"),"actual room description resolves remapped exploration controls")
    world.world_catalog["remap_hint_fixture"]={"description":source}
    _check(world._item_display_description("remap_hint_fixture").contains("按 Z 格挡"),"actual item reader resolves authored functional instructions")
    var gate:={"id":"hint_gate","required_ability":"echo_hook","required_ability_name":"回声钩索","requires_action":"echo_hook","rect":[10,10,20,20]}
    var config:={"map_rooms":[{"id":"hall","layout_rect":[0,0,200,200]}],"locked_gates":[gate]}
    var flags:={preload("res://scripts/pilgrimage_cartography.gd").KEY:{"hint_region":{"owned":true,"charted":{"hall":true}}}}
    var rows: Array=knowledge.marker_records(config,flags,"hint_region",{"echo_hook":1})
    _check(rows.size()==1 and rows[0].tooltip.contains("按 F"),"known map gate uses the same live action hint as exploration text")
    _check(not knowledge.gate_tooltip(gate,{},{}).contains("按 "),"unearned ability does not expose future operation instructions")
    _check(knowledge.gate_tooltip(gate,{"echo_hook":1},{"action_gate_hint_gate":true}).ends_with("已接通"),"opened gate shows its persistent state instead of another activation command")
    PROMPTS.observe(_button(JOY_BUTTON_GUIDE,7))
    _check(hints.render(source)=="按 手柄 RB 钩住铜环；按 手柄 LB 格挡；按住 手柄 L2 穿影门；按 手柄 Y 共鸣。","authored text switches all four ability hints to the active controller")
    _check(hints.render("{key:dash} 冲刺拨开计时栅闩。")=="手柄 R3 冲刺拨开计时栅闩。" and hints.gate_instruction("thread_dash").contains("手柄 R3"),"dash placeholder and thread_dash gate instruction follow controller binding")
    _check(world._room_map_copy(String(room.id),"guide","").contains("手柄 RB") and world._item_display_description("remap_hint_fixture").contains("手柄 LB"),"real room and item readers refresh without changing source data")
    _check(knowledge.marker_records(config,flags,"hint_region",{"echo_hook":1})[0].tooltip.contains("手柄 RB"),"map gate refresh switches to controller too")
    _bind("hook",[])
    _check(hints.gate_instruction("echo_hook").contains("未设置"),"missing ability binding is reported honestly")
    _check(room.guide==source and world.world_catalog.remap_hint_fixture.description==source,"rendering never rewrites authored guides or item data")
    room.clear();room.merge(before)
    world.world_catalog.erase("remap_hint_fixture")

func _bind(action: String, events: Array) -> void:
    InputMap.action_erase_events(action)
    for event in events:
        InputMap.action_add_event(action, event)

func _key(code: int) -> InputEventKey:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.pressed = true
    return event

func _button(index: int, device: int = -1) -> InputEventJoypadButton:
    var event := InputEventJoypadButton.new()
    event.button_index = index
    event.device = device
    event.pressed = true
    return event

func _axis(axis: int, value: float, device: int = -1) -> InputEventJoypadMotion:
    var event := InputEventJoypadMotion.new()
    event.axis = axis
    event.axis_value = value
    event.device = device
    return event

func _send(event: InputEvent) -> void:
    Input.parse_input_event(event)
    await process_frame

func _capture(name: String, world: Node) -> void:
    var directory := OS.get_environment("INPUT_PROMPT_CAPTURE_DIR")
    if directory.is_empty():
        return
    world.ui_shell.dialogue_name.text = "操作提示验证"
    world.ui_shell.dialogue_body.text = "此画面用于检查当前绑定在对话栏中的显示与排版。"
    await RenderingServer.frame_post_draw
    DirAccess.make_dir_recursive_absolute(directory)
    _check(root.get_texture().get_image().save_png(directory.path_join(name + ".png")) == OK, "save optional rendered prompt capture")

func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("FAIL: " + label)
