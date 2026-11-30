extends RefCounted
const TYPE := preload("res://scripts/ui_type_scale.gd")
const GROUP = preload("res://scripts/map_group_framing.gd")
const COORD = preload("res://scripts/world_coordinates.gd")
const INDEX = preload("res://scripts/map_directory.gd")
const JOURNAL = preload("res://scripts/pilgrimage_cartography.gd")
const ATLAS = preload("res://scripts/world_atlas.gd")
const ROUTES = preload("res://scripts/world_routes.gd")
const PIN_VIEW = preload("res://scripts/map_player_pins_runtime.gd")
const SURFACE := preload("res://scripts/survey_map_surface.gd")

static func setup(level: Node) -> void:
    if not level.world_mode or level.map_panel==null or level.map_panel.has_node("MapDirectoryButton"):return
    var host: WeakRef=weakref(level);var panel: WeakRef=weakref(level.map_panel)
    var button: Button=level.ui_shell._button(level.map_panel,"已知地点目录",Vector2(1008,585),Vector2(134,32),func():
        var owner: Variant=host.get_ref();var map: Variant=panel.get_ref()
        if _owns(owner,map):open(owner))
    button.name="MapDirectoryButton"
    button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    button.tooltip_text="搜索已补绘的房间、跨区出口和地图标记。"
    var status: Label=level.map_panel.get_node_or_null("PlayerPinStatus")
    if status!=null:status.clip_text=true

static func _owns(level: Variant, panel: Variant) -> bool:
    return is_instance_valid(level) and level.is_inside_tree() and not level.is_queued_for_deletion() and is_instance_valid(panel) and panel==level.map_panel and panel.is_inside_tree() and not panel.is_queued_for_deletion()

static func configurations(level: Node) -> Dictionary:
    var configs:={}
    var journals: Variant=level.story_flags.get(JOURNAL.KEY,{})
    if not journals is Dictionary:return configs
    for id in journals:
        if not id is String or not journals[id] is Dictionary or not journals[id].get("owned") is bool or not journals[id].owned:continue
        if id==String(level.config.id):configs[id]=level.config
        elif not ROUTES.cached_config_path(id).is_empty():
            var config:=ATLAS.configuration(id)
            if not config.is_empty():configs[id]=config
    return configs

static func rows(level: Node) -> Array:
    var region_names := {}
    if ROUTES.cached_generation() >= 0:
        for chapter in level.campaign.get("chapters", []):
            region_names[String(chapter.runtime_config_id)] = String(chapter.name)
    return INDEX.records(configurations(level), level.story_flags, level.inventory_counts, level.opened_shortcuts, region_names)

static func open(level: Node) -> void:
    if level.active_overlay!="map" or not level.map_panel.visible or level.world_loading:return
    var dialog: AcceptDialog=level.map_panel.get_node_or_null("MapDirectoryDialog")
    if dialog==null:
        dialog=preload("res://scripts/map_directory_dialog.gd").new()
        dialog.name="MapDirectoryDialog";level.map_panel.add_child(dialog)
        level.ui_shell.register_text_entry_window(dialog)
        var reference: WeakRef=weakref(dialog)
        level.map_panel.visibility_changed.connect(func():
            var window:=reference.get_ref() as AcceptDialog
            if is_instance_valid(window) and not window.get_parent().is_visible_in_tree():window.hide())
    var host: WeakRef=weakref(level);var panel: WeakRef=weakref(level.map_panel)
    dialog.open(rows(level),func(row: Dictionary):
        var owner: Variant=host.get_ref();var map: Variant=panel.get_ref()
        return focus(owner,row) if _owns(owner,map) else {"ok":false,"reason":"地图已经关闭或重建。"},
        func(request: Dictionary):
            var owner: Variant=host.get_ref();var map: Variant=panel.get_ref()
            return focus_group(owner,request) if _owns(owner,map) else {"ok":false,"reason":"地图已经关闭或重建。"})

static func focus(level: Node, candidate: Dictionary) -> Dictionary:
    if level.active_overlay!="map" or not level.map_panel.visible or level.world_loading or level.chapter_transitioning:return {"ok":false,"reason":"请在当前地图中查看。"}
    for row in rows(level):
        if row.key!=candidate.get("key",""):continue
        # Rebuild from current knowledge; never trust a stale supplied point.
        if not level.world_map_view and row.region!=String(level.config.id):level.world_map_view=true;level._refresh_map_overlay(false)
        var point:=PIN_VIEW.project(level,row.region,row.point)
        if not level.survey_map_view.center_on(point):return {"ok":false,"reason":"当前地图无法框取此处。"}
        _mark_exit(level.map_draw_root, point if row.kind == "exit" else Vector2.INF)
        PIN_VIEW._notify(level,"正在查看「%s」；角色与旅途进度不变。" % String(row.title))
        return {"ok":true}
    return {"ok":false,"reason":"地点已不在已购且已补绘的记录中。"}

static func _mark_exit(content: Control, point: Vector2 = Vector2.INF) -> void:
    var marker := content.get_node_or_null("MapDirectoryExitFocus") as Panel
    if not point.is_finite():
        if marker != null:
            marker.free()
        return
    if marker == null:
        marker = Panel.new()
        marker.name = "MapDirectoryExitFocus"
        marker.size = Vector2(14, 14)
        marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var border := StyleBoxFlat.new()
        border.draw_center = false
        border.border_color = SURFACE.ACCENT
        border.set_border_width_all(1)
        marker.add_theme_stylebox_override("panel", border)
        content.add_child(marker)
    marker.position = point - marker.size * 0.5

static func focus_group(level: Node, request: Dictionary) -> Dictionary:
    if not is_instance_valid(level) or not level.is_inside_tree() or level.is_queued_for_deletion():
        return {"ok":false,"reason":"地图已经关闭或重建。"}
    if level.active_overlay!="map" or not level.map_panel.is_visible_in_tree() or level.world_loading or level.chapter_transitioning:
        return {"ok":false,"reason":"请在当前地图中查看。"}
    var resolved:=GROUP.resolve(rows(level),request)
    if not resolved.ok:return resolved
    var public_rows: Array=resolved.rows
    var use_world: bool=level.world_map_view or GROUP.needs_world(public_rows,String(level.config.id))
    var layout:=ATLAS.frame(level.map_draw_root.size) if use_world else {}
    var project:=func(region: String,point: Vector2) -> Vector2:
        if use_world:return ATLAS.project(COORD.to_world(region,point),layout)
        return PIN_VIEW.project(level,region,point)
    var framed:=GROUP.projected_bounds(public_rows,project,Rect2(Vector2.ZERO,level.map_draw_root.size))
    if not framed.ok:return {"ok":false,"reason":"当前地图无法框取这些地点。"}
    var old_mode: bool=level.world_map_view
    if use_world!=old_mode:
        level.world_map_view=use_world
        level._refresh_map_overlay(false)
    if not level.survey_map_view.frame_bounds(framed.bounds):
        if level.world_map_view!=old_mode:
            level.world_map_view=old_mode
            level._refresh_map_overlay(false)
        return {"ok":false,"reason":"当前地图视野尚未准备完成。"}
    _mark_exit(level.map_draw_root)
    PIN_VIEW._notify(level,"正在查看当前筛选的 %d 处已知地点；角色与旅途进度不变。" % public_rows.size())
    return {"ok":true,"count":public_rows.size()}
