extends RefCounted
## Logical 1280x720 UI layout. Window scaling remains the shell's responsibility.
## Keep the clipped map canvas separate from controls and readable explanations.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const VIEW := Rect2(34,78,1108,462)
const TOOLBAR := Rect2(34,550,668,34)
const FILTER := Rect2(860,590,134,32)
const DIRECTORY := Rect2(1008,550,134,32)
const EXPEDITION := Rect2(860,550,134,32)
const STATUS := Rect2(150,586,702,17)
const LEGEND := Rect2(150,604,702,18)
const HELP := Rect2(1008,590,134,32)
const FILTER_BUTTON := "MapMarkerFilter"
const FILTER_MODES := ["all","shrine","shortcut","pin"]
const FILTER_LABELS := ["全部","钟龛","捷径","图钉"]
const HELP_BUTTON := "MapLegendButton"
const HELP_WINDOW := "MapLegendWindow"

static func place(control: Control, rect: Rect2) -> void:
    if not is_instance_valid(control):return
    control.position=rect.position
    control.size=rect.size

static func apply(level: Node) -> void:
    if not is_instance_valid(level) or not level.get("world_mode"):return
    var panel: Control=level.get("map_panel")
    if not is_instance_valid(panel):return
    var view: Control=level.get("survey_map_view")
    var content: Control=level.get("map_draw_root")
    # Initial sizing precedes the first map draw. Reapplying the same layout
    # neither resets the camera nor discards its per-region pan/zoom memory.
    if is_instance_valid(content):content.size=VIEW.size
    if is_instance_valid(view):place(view,VIEW)
    var toolbar:=panel.get_node_or_null("PlayerPinToolbar") as Control
    if toolbar!=null:place(toolbar,TOOLBAR)
    place(panel.get_node_or_null("MapDirectoryButton") as Control,DIRECTORY)
    place(panel.get_node_or_null("ExpeditionDeskButton") as Control,EXPEDITION)
    var status:=panel.get_node_or_null("PlayerPinStatus") as Label
    if status!=null:
        status.clip_text=true
        status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        place(status,STATUS)
        status.tooltip_text=status.text
    var legend: Label=level.get("map_text")
    if is_instance_valid(legend):
        legend.autowrap_mode=TextServer.AUTOWRAP_OFF
        legend.max_lines_visible=1
        legend.clip_text=true
        legend.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        place(legend,LEGEND)
    var host: WeakRef=weakref(level)
    var parent: WeakRef=weakref(panel)
    var filter := panel.get_node_or_null(FILTER_BUTTON) as OptionButton
    if filter == null:
        filter = OptionButton.new()
        filter.name = FILTER_BUTTON
        # A translated popup option must not grow the closed control into Map Legend.
        filter.fit_to_longest_item = false
        filter.clip_text = true
        filter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        filter.focus_mode = Control.FOCUS_ALL
        filter.add_theme_font_size_override("font_size", TYPE.CONTROL)
        place(filter, FILTER)
        panel.add_child(filter)
        for index in FILTER_MODES.size():
            filter.add_item(FILTER_LABELS[index], index)
            filter.set_item_metadata(index, FILTER_MODES[index])
        filter.tooltip_text = "筛选" + " · " + "全部" + " / " + "钟龛" + " / " + "捷径" + " / " + "图钉"
        filter.item_selected.connect(func(index: int): _select_marker_filter(host, parent, index))
    else:
        place(filter, FILTER)
    var current_mode := String(level.get_meta("map_marker_filter", "all"))
    var mode_index := FILTER_MODES.find(current_mode)
    if mode_index < 0:
        mode_index = 0
    if filter.selected != mode_index:
        filter.select(mode_index)
    if panel.has_node(HELP_BUTTON):
        place(panel.get_node(HELP_BUTTON) as Control,HELP)
        return
    var button: Button=level.ui_shell._button(panel,"地图说明",HELP.position,HELP.size,func():open_help(host,parent))
    button.name=HELP_BUTTON
    button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    button.tooltip_text="完整阅读当前地图的路线/危险说明和图钉提示；支持键盘和手柄焦点。"

static func _select_marker_filter(host: WeakRef, parent: WeakRef, index: int) -> void:
    if not owns(host, parent): return
    var level: Variant = host.get_ref()
    var mode: String = FILTER_MODES[index] if index >= 0 and index < FILTER_MODES.size() else "all"
    level.set_meta("map_marker_filter", mode)
    if level.has_method("_play_sfx"):
        level._play_sfx("ui_menu_move_2", -5.0)
    if level.has_method("_refresh_map_overlay"):
        level._refresh_map_overlay()
    else:
        apply_marker_filter(level)

static func apply_marker_filter(level: Node) -> void:
    if not is_instance_valid(level): return
    var draw_root: Control = level.get("map_draw_root")
    if not is_instance_valid(draw_root): return
    var mode := String(level.get_meta("map_marker_filter", "all"))
    if mode not in FILTER_MODES:
        mode = "all"
    for child in draw_root.get_children():
        if not child is CanvasItem: continue
        var node_name := String(child.name)
        var is_survey_pin := node_name.begins_with("SurveyPin_")
        var is_shrine := is_survey_pin and child is Label and String((child as Label).text) == "◎"
        var is_shortcut := node_name.begins_with("SurveyShortcut_") or node_name.begins_with("SurveyGate_") or node_name.begins_with("SurveyHazard_") \
            or node_name.begins_with("WorldShortcut_") or node_name.begins_with("WorldGate_") or node_name.begins_with("WorldHazard_") \
            or node_name.begins_with("WorldRouteState_") or (is_survey_pin and not is_shrine)
        var is_player_pin := node_name.begins_with("PlayerMapPin_") or node_name.begins_with("PlayerMapPinLeader_")
        if not (is_shrine or is_shortcut or is_player_pin):
            continue
        match mode:
            "all":
                child.visible = not child.has_meta("joined_into")
            "shrine":
                child.visible = is_shrine
            "shortcut":
                child.visible = is_shortcut
            "pin":
                child.visible = is_player_pin and not child.has_meta("joined_into")

static func owns(host: WeakRef, parent: WeakRef) -> bool:
    var level: Variant=host.get_ref()
    var panel: Variant=parent.get_ref()
    return is_instance_valid(level) and level.is_inside_tree() and not level.is_queued_for_deletion() and is_instance_valid(panel) and panel.is_inside_tree() and not panel.is_queued_for_deletion() and level.map_panel==panel

static func open_help(host: WeakRef, parent: WeakRef) -> void:
    if not owns(host,parent):return
    var level: Variant=host.get_ref()
    var panel: Control=parent.get_ref()
    if level.active_overlay!="map" or not panel.is_visible_in_tree() or level.world_loading:return
    var window:=panel.get_node_or_null(HELP_WINDOW) as AcceptDialog
    # A previous region may still be queued for deletion with its modal alive.
    # Respect the native root's current exclusive child instead of opening two.
    for child in panel.get_window().find_children("*","Window",true,false):
        if child is Window and child!=window and child.visible and child.exclusive:return
    if window==null:
        window=AcceptDialog.new()
        window.name=HELP_WINDOW
        window.title="地图说明"
        window.transient=true
        window.exclusive=true
        window.min_size=Vector2i(780,500)
        window.theme=level.ui_shell.theme
        window.ok_button_text="返回地图"
        panel.add_child(window)
        var text:=RichTextLabel.new()
        text.name="LegendText"
        text.custom_minimum_size=Vector2(730,400)
        text.bbcode_enabled=false
        text.scroll_active=true
        text.focus_mode=Control.FOCUS_ALL
        text.add_theme_font_size_override("normal_font_size",17)
        text.add_theme_color_override("default_color",level.ui_shell.IVORY)
        window.add_child(text)
        level.ui_shell.register_text_entry_window(window)
        var weak_window: WeakRef=weakref(window)
        panel.visibility_changed.connect(func():
            var dialog: Variant=weak_window.get_ref()
            var owner: Variant=parent.get_ref()
            if is_instance_valid(dialog) and (not is_instance_valid(owner) or not owner.is_visible_in_tree()):dialog.hide())
        window.confirmed.connect(func():restore_focus(host,parent))
        window.canceled.connect(func():restore_focus(host,parent))
    var label:=window.get_node("LegendText") as RichTextLabel
    label.text=help_text(level)
    label.scroll_to_line(0)
    window.popup_centered()
    window.get_ok_button().grab_focus()

static func append_detail(parts: Array[String], seen: Dictionary, value: String) -> void:
    var text:=value.strip_edges()
    if text.is_empty() or seen.has(text):return
    seen[text]=true
    parts.append(text)

static func rendered_details(node: Node, parts: Array[String], seen: Dictionary) -> void:
    # Only collect the current renderer's disclosed controls. Never traverse
    # authored configs or journal data to invent explanations for unknown rooms.
    if node.is_queued_for_deletion():return
    if node is CanvasItem and not node.is_visible_in_tree():return
    if node is Control:append_detail(parts,seen,node.tooltip_text)
    for child in node.get_children():rendered_details(child,parts,seen)

static func help_text(level: Node) -> String:
    var parts: Array[String]=[]
    var seen: Dictionary={}
    if is_instance_valid(level.map_text):
        append_detail(parts,seen,level.map_text.text)
        append_detail(parts,seen,level.map_text.tooltip_text)
    if is_instance_valid(level.map_draw_root):rendered_details(level.map_draw_root,parts,seen)
    var status:=level.map_panel.get_node_or_null("PlayerPinStatus") as Label
    if status!=null:append_detail(parts,seen,status.text)
    return "当前地图\n\n"+"\n\n".join(parts) if not parts.is_empty() else "当前地图尚无额外说明。"

static func restore_focus(host: WeakRef, parent: WeakRef) -> void:
    if not owns(host,parent):return
    var panel: Control=parent.get_ref()
    var button:=panel.get_node_or_null(HELP_BUTTON) as Button
    if panel.is_visible_in_tree() and is_instance_valid(button):button.grab_focus()
