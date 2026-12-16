extends Node
const CONTRACTS := preload("res://scripts/field_contracts.gd")
var ui: Control
var launcher: Button
var window: AcceptDialog
var list: ItemList
var detail: RichTextLabel
var query: LineEdit
var filter: OptionButton
var region_filter: OptionButton
var confirm: ConfirmationDialog
var rows: Array=[]
var selected:=""
var pending: Dictionary={}
var notice_backdrop: Control
var notice_header: Control

func _load_chrome() -> Script:
    if not ResourceLoader.exists("res://scripts/wishboard_alchemy_chrome.gd", "Script"):
        return null
    return load("res://scripts/wishboard_alchemy_chrome.gd") as Script

static func install(shell: Control) -> void:
    var world: Variant=shell.level.get("world_mode")
    if not world is bool or not world:return
    var desk:=new();desk.name="FieldContractDesk";shell.add_child(desk);desk.setup(shell)

func setup(shell: Control) -> void:
    ui=shell
    var scroll: ScrollContainer=ui.build_grid.get_parent()
    scroll.size.y=minf(scroll.size.y,298.0)
    var button: Button=ui._button(ui.build_panel,"六区巡礼契约",Vector2(34,535),Vector2(180,30),open)
    button.name="FieldContractButton"
    button.add_theme_font_size_override("font_size",14)
    button.clip_text=true
    button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    button.set_meta("field_contract_normal_style",button.get_theme_stylebox("normal"))
    launcher=button
    refresh_badge()

func refresh_badge() -> void:
    if not is_instance_valid(launcher) or not is_instance_valid(ui) or not is_instance_valid(ui.level):
        return
    var ready_count:=CONTRACTS.browse(CONTRACTS.entries(ui.level),"",4).size()
    var next_text:="(%d) " % ready_count + "六区巡礼契约" if ready_count>0 else "六区巡礼契约"
    if launcher.text!=next_text:
        launcher.text=next_text
    if ready_count>0:
        launcher.add_theme_stylebox_override("normal",ui._style(Color(0.22,0.17,0.08,0.88),ui.GOLD,2))
    elif launcher.has_meta("field_contract_normal_style"):
        launcher.add_theme_stylebox_override("normal",launcher.get_meta("field_contract_normal_style"))

func _build() -> void:
    window=preload("res://scripts/journey_desk_window.gd").new();window.name="FieldContractWindow"
    ui.build_panel.add_child(window);window.title="六区巡礼契约";window.bind_overlay(ui,ui.build_panel)
    window.text(window.column,"每区巡查与守路两份契约。最多同时三份；真实探索记录可回溯登记，巡礼印只领取一次。",42)
    var filters: HBoxContainer=window.row(window.column)
    query=window.search(filters,"搜索契约与已公开的步骤",func(_value: String):refresh())
    filter=OptionButton.new();filters.add_child(filter)
    for label in ["全部已知","可接取","进行中","已结算","待登记回礼"]:filter.add_item(label)
    filter.item_selected.connect(func(_index: int):refresh())
    region_filter=OptionButton.new();filters.add_child(region_filter)
    region_filter.item_selected.connect(func(_index: int):refresh())
    var columns: HBoxContainer=window.row(window.column)
    list=ItemList.new();list.custom_minimum_size=Vector2(315,275);columns.add_child(list)
    detail=RichTextLabel.new();detail.custom_minimum_size=Vector2(575,275)
    var chrome:=_load_chrome()
    if chrome!=null:
        var wrapped: Dictionary=chrome.wrap_contract_detail(columns,detail)
        notice_backdrop=wrapped.get("backdrop") as Control
        notice_header=wrapped.get("header") as Control
    else:
        columns.add_child(detail)
    list.item_selected.connect(func(index: int):selected=String(rows[index].contract_id);_selection())
    var actions: HBoxContainer=window.row(window.column)
    window.button(actions,"接取所选",func():ask("accept"));window.button(actions,"确认登记与回礼",func():ask("claim"));window.button(actions,"取消所选",func():ask("cancel"))
    window.button(window.column,"核对当前筛选全部回礼",ask_batch)
    window.footer()
    confirm=ConfirmationDialog.new();confirm.title="核对巡礼契约";confirm.min_size=Vector2i(640,240);window.add_child(confirm);ui.register_text_entry_window(confirm)
    confirm.confirmed.connect(_confirm)
    window.visibility_changed.connect(func():
        if not window.visible:confirm.hide();pending={})

func open() -> void:
    if not ui.build_panel.is_visible_in_tree():return
    if not is_instance_valid(window):_build()
    refresh();window.popup_centered();query.grab_focus()

func refresh() -> void:
    var known:=CONTRACTS.entries(ui.level)
    var region:=String(region_filter.get_selected_metadata()) if region_filter.item_count>0 else ""
    region_filter.clear();region_filter.add_item("全部已知地区");region_filter.set_item_metadata(0,"")
    for place in CONTRACTS.regions(known):
        region_filter.add_item(String(place.name));var index:=region_filter.item_count-1
        region_filter.set_item_metadata(index,String(place.id))
        if place.id==region:region_filter.select(index)
    rows=[];list.clear()
    for row in CONTRACTS.browse(known,query.text,filter.selected,String(region_filter.get_selected_metadata())):
        rows.append(row);list.add_item(String(row.title)+(" · 已结算" if row.claimed else " · 可登记" if row.accepted and row.ready else " · 进行中" if row.accepted else " · 可接取"))
        if row.contract_id==selected:list.select(list.item_count-1)
    if list.get_selected_items().is_empty() and list.item_count>0:list.select(0);selected=String(rows[0].contract_id)
    if rows.is_empty():selected=""
    _selection()
    window.status.text="符合筛选%d / 已知%d份 · 待登记回礼%d份；操作仍须在钟龛旁确认。" % [rows.size(),known.size(),CONTRACTS.browse(known,"",4).size()]
    refresh_badge()

func _selection() -> void:
    detail.text="尚无匹配的已知契约。"
    var active_row: Dictionary={}
    for row in rows:
        if row.contract_id!=selected:continue
        active_row=row
        var lines: Array[String]=[String(row.title),String(row.description),""]
        for step in row.steps:lines.append(("● " if step.complete else "○ ")+String(step.label))
        lines.append("\n回礼："+String(row.reward_name)+" × 1\n"+String(row.guidance))
        detail.text="\n".join(lines)
    if is_instance_valid(notice_backdrop) and notice_backdrop.has_method("sync_contract"):
        notice_backdrop.call("sync_contract",active_row)

func ask(action: String) -> void:
    var quote: Dictionary=CONTRACTS.quote(ui.level,selected,action)
    if not quote.ok:window.status.text=String(quote.reason);return
    pending={"id":selected,"action":action,"fingerprint":quote.fingerprint}
    confirm.dialog_text=String(quote.summary);confirm.popup_centered();confirm.get_cancel_button().grab_focus()

func _confirm() -> void:
    if pending.is_empty() or not window.visible:return
    var request:=pending.duplicate(true);pending={}
    if request.get("action")=="batch":
        var fresh:=batch_quote(request.ids)
        if not fresh.ok:refresh();window.status.text=String(fresh.reason);return
        if fresh.fingerprint!=request.fingerprint:
            refresh();window.status.text="契约或库存已经变化，请重新核对整批回礼。";return
        var settled:=preload("res://scripts/field_transaction.gd").commit(ui.level,fresh.counts,fresh.flags,int(ui.level.currency_count))
        refresh();window.status.text=String(settled.reason)
        return
    var result: Dictionary=CONTRACTS.perform(ui.level,String(request.id),String(request.action),String(request.fingerprint))
    refresh();window.status.text=String(result.reason)

func batch_quote(ids: Array) -> Dictionary:
    var known:=CONTRACTS.entries(ui.level)
    var selected_rows: Array=[]
    for id in ids:
        var found:=false
        for row in known:
            if row.contract_id!=id:continue
            if not row.accepted or not row.ready or row.claimed:return {"ok":false,"reason":"整批中的契约已不再待领取，请重新核对。"}
            selected_rows.append(row);found=true;break
        if not found:return {"ok":false,"reason":"整批中的契约已不可见，请重新核对。"}
    return preload("res://scripts/contract_batch_settlement.gd").quote(selected_rows,ui.level.inventory_counts,ui.level.story_flags,func(id: String):return CONTRACTS.quote(ui.level,id,"claim"))

func ask_batch() -> void:
    if not is_instance_valid(window) or not window.visible:return
    var ids: Array=[]
    for row in rows:
        if row.accepted and row.ready and not row.claimed:ids.append(String(row.contract_id))
    var quote:=batch_quote(ids)
    if not quote.ok:window.status.text=String(quote.reason);return
    pending={"action":"batch","ids":ids.duplicate(),"fingerprint":quote.fingerprint}
    confirm.dialog_text=String(quote.summary)+"\n仅领取当前筛选中的这些回礼；不接取或取消其它契约。保存失败整批保留。"
    confirm.popup_centered();confirm.get_cancel_button().grab_focus()
