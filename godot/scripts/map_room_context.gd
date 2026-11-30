extends RefCounted
## One fixed caption for mouse hover and controller/keyboard room focus.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const KNOWLEDGE := preload("res://scripts/survey_map_knowledge.gd")
const ATLAS_FOCUS := &"atlas_room_focus"
const RESTORE_PENDING := &"atlas_focus_restore_pending"


static func remember_toolbar_focus(level: Node, focused: Control) -> void:
    if level.active_overlay != "map" or not ("world_map_view" in level and level.world_map_view) or not is_instance_valid(level.map_panel) or not level.map_panel.is_ancestor_of(focused):
        return
    if is_atlas_room(level, focused) or (is_instance_valid(level.ui_shell) and level.ui_shell.has_modal_window()):
        return
    clear_atlas_focus(level)


static func clear_atlas_focus(level: Node) -> void:
    level.remove_meta(ATLAS_FOCUS)
    level.remove_meta(RESTORE_PENDING)


static func setup(level: Node) -> void:
    var caption:=level.map_panel.get_node_or_null("MapRoomContext") as Label
    if caption==null:
        caption=Label.new()
        caption.name="MapRoomContext"
        caption.position=Vector2(34,55)
        caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
        caption.clip_text=true
        caption.add_theme_font_size_override("font_size",TYPE.CAPTION)
        level.map_panel.add_child(caption)
    caption.text="选择房间查看邻室"
    # Apply the fixed band after the caption font and inherited theme resolve.
    # Sizing an empty Label first retains the larger default-font minimum.
    caption.size=Vector2(1108,20)
    caption.tooltip_text="悬停／方向键选择房间：查看上下层邻室；邻接不表示道路已开放。"

static func bind_room(level: Node, outline: Control, config: Dictionary, region: String, room: String) -> void:
    var description:=KNOWLEDGE.room_context(config,level.story_flags,region,room)
    if description.is_empty():return
    outline.tooltip_text=description
    outline.focus_mode=Control.FOCUS_ALL
    preload("res://scripts/map_room_navigation.gd").bind(outline)
    var reference: WeakRef=weakref(level.map_panel.get_node_or_null("MapRoomContext"))
    outline.mouse_entered.connect(func():show_context(reference,description))
    outline.focus_entered.connect(func():
        show_context(reference, description)
        # A draw rebuild destroys the Control, but not the room it represents.
        if level.world_map_view and is_atlas_room(level, outline):
            level.set_meta(ATLAS_FOCUS, [region, room]))

static func is_atlas_room(level: Node, control: Control) -> bool:
    return is_instance_valid(control) and control.get_parent() == level.map_draw_root and String(control.name).begins_with("WorldSurvey_") and control.has_meta("region_id") and control.has_meta("room_id")

static func restore_atlas_focus(level: Node) -> void:
    if level.active_overlay != "map" or not level.world_map_view or not level.map_panel.is_visible_in_tree() or (is_instance_valid(level.ui_shell) and level.ui_shell.has_modal_window()):
        return
    var remembered: Array = level.get_meta(ATLAS_FOCUS, [])
    if remembered.size() != 2:
        return
    # Consult only what the current atlas actually exposes, never old knowledge.
    for control in level.map_draw_root.get_children():
        if not control is Control or not is_atlas_room(level, control) or not control.is_visible_in_tree():
            continue
        if control.focus_mode != Control.FOCUS_ALL or control.get_meta("region_id") != remembered[0] or control.get_meta("room_id") != remembered[1]:
            continue
        # Rebuild restoration should not pan, unlike intentional room navigation.
        control.set_meta(&"keep_pan_on_focus", true)
        control.grab_focus()
        control.remove_meta(&"keep_pan_on_focus")
        return

static func show_context(reference: WeakRef, description: String) -> void:
    var caption:=reference.get_ref() as Label
    if not is_instance_valid(caption) or caption.is_queued_for_deletion():return
    caption.text=description.get_slice("\n",0)
    caption.tooltip_text=description
