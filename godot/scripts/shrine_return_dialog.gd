extends RefCounted
const TYPE := preload("res://scripts/ui_type_scale.gd")
const NETWORK:=preload("res://scripts/shrine_return_network.gd")
const BUTTON:="ShrineReturnButton"
const WINDOW:="ShrineReturnWindow"
const QUOTE:="shrine_quote"
const BANNER:="BellRoadNetworkBanner"
const CHROME_PATH:="res://scripts/journey_reliquary_chrome.gd"
const DESK_ART_PATH:="res://scripts/ui_sanctum_desk_art.gd"
static var _desk_art_present:=-1

static func _chrome() -> GDScript:
    return load(CHROME_PATH) as GDScript if ResourceLoader.exists(CHROME_PATH) else null

static func _desk_art() -> Variant:
    if _desk_art_present==-1:
        _desk_art_present=1 if ResourceLoader.exists(DESK_ART_PATH) else 0
    if _desk_art_present==0:
        return null
    return load(DESK_ART_PATH)

static func setup(level: Node) -> void:
    if not level.world_mode or not is_instance_valid(level.map_panel) or level.map_panel.has_node(BUTTON):return
    var host: WeakRef=weakref(level)
    var panel: WeakRef=weakref(level.map_panel)
    var button: Button=level.ui_shell._button(level.map_panel,"钟龛回访",Vector2(710,550),Vector2(134,32),func():open(host,panel))
    button.name=BUTTON
    button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    button.size=Vector2(134,32)
    button.tooltip_text="查看各区最近安坐的钟龛；先在当前钟龛安坐，再沿已开放钟路返回。"

static func valid(host: WeakRef, owner: WeakRef) -> bool:
    var level: Variant=host.get_ref()
    var panel: Variant=owner.get_ref()
    return is_instance_valid(level) and level.is_inside_tree() and not level.is_queued_for_deletion() and is_instance_valid(panel) and not panel.is_queued_for_deletion() and level.map_panel==panel

static func open(host: WeakRef, owner: WeakRef) -> void:
    if not valid(host,owner):return
    var level: Variant=host.get_ref()
    var panel: Control=owner.get_ref()
    if level.active_overlay!="map" or not panel.is_visible_in_tree() or level.world_loading:return
    var window:=panel.get_node_or_null(WINDOW) as ConfirmationDialog
    for child in panel.get_window().find_children("*","Window",true,false):
        if child is Window and child!=window and child.visible and child.exclusive:return
    if window==null:
        window=ConfirmationDialog.new()
        window.name=WINDOW
        window.title="钟龛回访 · 各区最近安坐处"
        window.theme=level.ui_shell.theme
        window.exclusive=true
        window.transient=true
        window.dialog_hide_on_ok=false
        window.min_size=Vector2i(800,510)
        window.ok_button_text="确认返回"
        window.cancel_button_text="留在这里"
        panel.add_child(window)
        var column:=VBoxContainer.new()
        column.custom_minimum_size=Vector2(740,390)
        window.add_child(column)
        var hint:=Label.new()
        hint.text="各区仅列出最近安坐且与原址一致的钟龛。未知站点不会列出。"
        hint.add_theme_font_size_override("font_size",16)
        column.add_child(hint)
        var chrome:=_chrome()
        var banner: Control=null
        if chrome!=null:
            banner=chrome.BellRoadNetworkBanner.new()
            banner.name=BANNER
            banner.custom_minimum_size=Vector2(740,50)
            column.add_child(banner)
        var list:=ItemList.new()
        list.name="Stations"
        list.custom_minimum_size=Vector2(740,152 if banner!=null else 190)
        column.add_child(list)
        var text:=RichTextLabel.new()
        text.name="Route"
        text.bbcode_enabled=false
        text.scroll_active=true
        text.custom_minimum_size=Vector2(740,134 if banner!=null else 160)
        text.add_theme_font_size_override("normal_font_size",17)
        text.add_theme_color_override("default_color",level.ui_shell.IVORY)
        column.add_child(text)
        var weak_window: WeakRef=weakref(window)
        list.item_selected.connect(func(index: int):select(host,owner,weak_window,index))
        window.confirmed.connect(func():confirm(host,owner,weak_window))
        window.canceled.connect(func():focus_source(host,owner))
        panel.visibility_changed.connect(func():
            var dialog: Variant=weak_window.get_ref()
            var parent: Variant=owner.get_ref()
            if is_instance_valid(dialog) and (not is_instance_valid(parent) or not parent.is_visible_in_tree()):dialog.hide())
        level.ui_shell.register_text_entry_window(window)
    var list:=window.find_child("Stations",true,false) as ItemList
    list.clear()
    var rows:=NETWORK.stations(level)
    window.set_meta("stations",rows)
    window.set_meta(QUOTE,{})
    for row in rows:list.add_item(String(row.region_name)+" · "+String(row.title))
    _apply_station_icons(list,level,rows)
    if rows.is_empty():
        window.find_child("Route",true,false).text="尚无可靠的钟龛安坐记录。正常探索并安坐后，再来查看。"
        window.get_ok_button().disabled=true
        _sync_banner(window,level,rows,"",{})
    else:
        list.select(0)
        select(host,owner,weakref(window),0)
    window.popup_centered()
    window.get_cancel_button().grab_focus()

static func select(host: WeakRef, owner: WeakRef, dialog: WeakRef, index: int) -> void:
    if not valid(host,owner):return
    var window:=dialog.get_ref() as ConfirmationDialog
    if not is_instance_valid(window):return
    var rows: Array=window.get_meta("stations",[])
    if index<0 or index>=rows.size():return
    var quote:=NETWORK.quote(host.get_ref(),String(rows[index].key))
    window.set_meta(QUOTE,quote)
    var text:=window.find_child("Route",true,false) as RichTextLabel
    text.text=String(quote.reason)
    if quote.ok:
        var names: Array[String]=[]
        for region in quote.path:names.append(String(NETWORK.NAMES[region]))
        text.text+="\n\n经过："+" → ".join(names)+"\n出发前必须成功写入归途记录；取消或写入失败留在原处。"
    window.get_ok_button().disabled=not quote.ok
    _sync_banner(window,host.get_ref(),rows,String(rows[index].region),quote)

static func _sync_banner(window: ConfirmationDialog, level: Node, rows: Array, target_region: String, quote: Dictionary) -> void:
    var banner:=window.find_child(BANNER,true,false) as Control
    if not is_instance_valid(banner) or not banner.has_method("sync_network"):return
    var source_region:=""
    var source_info: Variant=quote.get("source",{})
    if source_info is Dictionary and not String(source_info.get("region","")).is_empty():
        source_region=String(source_info.region)
    elif is_instance_valid(level) and level.get("config") is Dictionary:
        source_region=String(level.config.get("id",""))
    var station_regions: Array[String]=[]
    for row in rows:
        if row is Dictionary and not String(row.get("region","")).is_empty():
            station_regions.append(String(row.region))
    var known:=NETWORK.known_regions(level) if is_instance_valid(level) else []
    var path: Array=quote.get("path",[]) if quote.get("path") is Array else []
    banner.sync_network(source_region,target_region,station_regions,known,path,bool(quote.get("ok",false)))

static func confirm(host: WeakRef, owner: WeakRef, dialog: WeakRef) -> void:
    if not valid(host,owner):return
    var level: Variant=host.get_ref()
    var window:=dialog.get_ref() as ConfirmationDialog
    if not is_instance_valid(window) or not window.visible or level.active_overlay!="map":return
    var quote: Dictionary=window.get_meta(QUOTE,{})
    if not quote.get("ok",false):return
    var result:=NETWORK.begin(level,String(quote.target.key),String(quote.fingerprint))
    if not result.ok:
        window.find_child("Route",true,false).text=String(result.reason)
        window.get_ok_button().disabled=true
        window.set_meta(QUOTE,{})
        _sync_banner(window,level,window.get_meta("stations",[]),String(quote.get("target",{}).get("region","")),{})
        return
    window.hide()

static func _apply_station_icons(list: ItemList, level: Node, rows: Array) -> void:
    if not is_instance_valid(list):return
    var art: Variant=_desk_art()
    var has_art:=art!=null and bool(art.has_sheet(art.SHEET_SAVE_LOCKETS))
    if not has_art:
        list.fixed_icon_size=Vector2i.ZERO
        for idx in range(list.item_count):list.set_item_icon(idx,null)
        return
    var current_region:=String(level.config.get("id","")) if is_instance_valid(level) and level.get("config") is Dictionary else ""
    var active_icon: Texture2D=art.save_locket_icon("active") as Texture2D
    var arch_icon: Texture2D=art.bellroad_arch_icon() as Texture2D
    list.fixed_icon_size=Vector2i(24,18)
    for idx in range(mini(list.item_count,rows.size())):
        var row: Dictionary=rows[idx] if rows[idx] is Dictionary else {}
        var is_current:=not current_region.is_empty() and String(row.get("region",""))==current_region
        list.set_item_icon(idx,active_icon if is_current else arch_icon)

static func focus_source(host: WeakRef, owner: WeakRef) -> void:
    if not valid(host,owner):return
    var panel: Control=owner.get_ref()
    if panel.is_visible_in_tree():panel.get_node(BUTTON).grab_focus()
