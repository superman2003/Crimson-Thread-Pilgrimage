extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Building the HUD and dialogue overlay in budgeted steps.
## Moved out of main_level.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const PILGRIMAGE_UI_SCRIPT := preload("res://scripts/pilgrimage_interface.gd")
const CHROME := preload("res://scripts/pilgrimage_chrome.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")

static func build_hud(level: Node) -> void:
    for job in level._hud_build_jobs():
        level.callv(job.method, job.args)
    level._check_wish_board_rewards()
    level._refresh_hud()


static func hud_build_jobs(level: Node) -> Array:
    var jobs: Array = [{"method": "_begin_hud", "args": []}]
    for method in PILGRIMAGE_UI_SCRIPT.build_steps():
        jobs.append({"method": "_build_interface_step", "args": [method]})
    jobs.append_array([
        {"method": "_build_hud_labels", "args": []},
        {"method": "_build_backpack_overlay", "args": []},
        {"method": "_build_interface_step", "args": ["begin_inventory_refresh"]}])
    var item_ids: Array[String] = ["currency"]
    for section in level.BACKPACK_SECTIONS:
        item_ids.append_array(level._inventory_ids_for_category(String(section[1])))
    for item_id in item_ids:
        jobs.append({"method": "_build_interface_step", "args": ["append_inventory_item", [item_id]]})
    jobs.append_array([
        {"method": "_build_interface_step", "args": ["finish_inventory_refresh"]},
        {"method": "_build_map_overlay", "args": []},
        {"method": "_refresh_map_overlay", "args": []},
        {"method": "_build_dialogue_overlay", "args": []},
        {"method": "_build_settings_overlay", "args": []},
        {"method": "_finish_hud", "args": []}])
    for index in range(PILGRIMAGE_UI_SCRIPT.DESKS.size()):
        jobs.append({"method": "_build_interface_step", "args": ["install_desk", [index]]})
    jobs.append({"method": "_complete_hud", "args": []})
    return jobs


static func begin_hud(level: Node) -> void:
    level.ui_canvas=CanvasLayer.new()
    LEVEL_HOST.region_parent(level).add_child(level.ui_canvas)
    level.ui_shell=PILGRIMAGE_UI_SCRIPT.new()
    level.ui_canvas.add_child(level.ui_shell)
    level.ui_shell.begin_bind(level)


static func build_interface_step(level: Node, method: String, args: Array = []) -> void:
    level.ui_shell.callv(method, args)


static func build_hud_labels(level: Node) -> void:
    level.hud_label=Label.new()
    level.hud_label.visible=false
    level.ui_shell.add_child(level.hud_label)
    level.toast_label=level.ui_shell.toast
    level.lore_banner_label=Label.new()
    level.lore_banner_label.position=Vector2(325,603)
    level.lore_banner_label.size=Vector2(620,54)
    level.lore_banner_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    level.lore_banner_label.add_theme_font_size_override("font_size",17)
    level.lore_banner_label.add_theme_color_override("font_color",PILGRIMAGE_UI_SCRIPT.IVORY)
    level.lore_banner_label.visible=false
    level.ui_shell.add_child(level.lore_banner_label)
    var win_backing := CHROME.new()
    win_backing.name="WinLabelBacking"
    win_backing.kind="win_banner"
    win_backing.position=Vector2(140,118)
    win_backing.size=Vector2(1000,96)
    win_backing.visible=false
    level.ui_shell.add_child(win_backing)
    level.win_label=Label.new()
    # Keep long localized ending lines inside the logical 1280-wide HUD.
    level.win_label.position=Vector2(190,132)
    level.win_label.size=Vector2(900,60)
    level.win_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    level.win_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    level.win_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    level.win_label.add_theme_font_size_override("font_size",TYPE.BANNER)
    level.win_label.add_theme_color_override("font_color",PILGRIMAGE_UI_SCRIPT.IVORY)
    level.win_label.add_theme_color_override("font_shadow_color",Color(0.0,0.0,0.0,0.78))
    level.win_label.add_theme_constant_override("shadow_offset_y",2)
    level.win_label.visible=false
    level.win_label.set_meta("win_backing",win_backing)
    var win_ref: WeakRef = weakref(level.win_label)
    var backing_ref: WeakRef = weakref(win_backing)
    var level_ref: WeakRef = weakref(level)
    level.win_label.visibility_changed.connect(func():
        var lbl := win_ref.get_ref() as Label
        var bg := backing_ref.get_ref() as Control
        var host := level_ref.get_ref() as Node
        if not is_instance_valid(lbl) or not is_instance_valid(bg):
            return
        var overlay := String(host.get("active_overlay")) if is_instance_valid(host) and "active_overlay" in host else ""
        if lbl.visible and not overlay.is_empty():
            lbl.modulate.a = 0.0
        bg.visible = lbl.visible and overlay.is_empty()
        if bg.visible:
            bg.size.y = maxf(92.0, lbl.get_combined_minimum_size().y + 32.0)
            bg.modulate.a = lbl.modulate.a)
    level.ui_shell.add_child(level.win_label)


static func finish_hud(level: Node) -> void:
    level.ui_shell.frame(level.map_panel)
    level.ui_shell.finish_bind(true)


## Last HUD job, after the desks: the interface opens to input only now, and
## the workbench entry is added after the desks' controls, as in a direct build.
static func complete_hud(level: Node) -> void:
    level.ui_shell.complete_bind()
    # The workbench is one shared entry bound to the current region's interface;
    # a destination built hidden binds it at handover instead (W00 stage 3).
    if level.world_mode and (level.world_loader == null or not level.world_loader.staging_building()):
        bind_journey_workbench(level)


static func bind_journey_workbench(level: Node) -> void:
    var workbench = level.get_node_or_null("/root/JourneyWorkbench")
    if workbench != null:
        workbench.bind_region_ui(level)


static func build_dialogue_overlay(level: Node) -> void:
    level.dialogue_panel=level.ui_shell.dialogue
    level.dialogue_name_label=level.ui_shell.dialogue_name
    level.dialogue_meta_label=level.ui_shell.dialogue_identity
    level.dialogue_text_label=level.ui_shell.dialogue_body
    level.dialogue_hint_label=level.ui_shell.dialogue_hint
