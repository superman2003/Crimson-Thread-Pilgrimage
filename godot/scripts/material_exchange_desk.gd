extends Node
const MARKET := preload("res://scripts/material_exchange.gd")
var ui: Control
var window: AcceptDialog
var list: ItemList
var detail: Label
var amount: SpinBox
var maximum_button: Button
var review_button: Button
var rows: Array=[]
var confirm: ConfirmationDialog
var pending: Dictionary={}
var target_stock: SpinBox
var deficit_label: Label
var deficit_button: Button
var receipts: AcceptDialog
var strand_amount: SpinBox
var seal_strand_button: Button
var unseal_strand_button: Button
var strand_label: Label
var balance_tray: Control
var _last_tray_has_selection := false
var _last_tray_quote_ok := false
var _last_tray_row: Dictionary = {}
var _last_tray_batches := 1

func _load_chrome() -> Script:
    if not ResourceLoader.exists("res://scripts/wishboard_alchemy_chrome.gd", "Script"):
        return null
    return load("res://scripts/wishboard_alchemy_chrome.gd") as Script

static func install(shell: Control) -> void:
    var world: Variant=shell.level.get("world_mode")
    if not world is bool or not world:return
    var desk:=new();desk.name="MaterialExchangeDesk";shell.add_child(desk);desk.setup(shell)

func setup(shell: Control) -> void:
    ui=shell
    var button: Button=ui._button(ui.build_panel,"地区材料兑换",Vector2(405,535),Vector2(175,30),open)
    button.name="MaterialExchangeButton";button.add_theme_font_size_override("font_size",14)

func _build() -> void:
    window=preload("res://scripts/journey_desk_window.gd").new();window.title="地区材料兑换";ui.build_panel.add_child(window);window.bind_overlay(ui,ui.build_panel)
    window.text(window.column,"本区巡礼印作凭证，只兑换已到过的邻区材料。每份交出 3 份本区材料与 8 松脂，收入 1 份目标材料。每次最多十份，循环兑换始终亏损。",62)
    list=ItemList.new();list.custom_minimum_size=Vector2(880,150);window.column.add_child(list);list.item_selected.connect(func(_index: int):_default_target();refresh())
    var chrome:=_load_chrome()
    if chrome!=null:
        balance_tray=chrome.create_alchemy_balance_tray(window.column)
    var row: HBoxContainer=window.row(window.column)
    var label:=Label.new();label.text="兑换份数";row.add_child(label)
    amount=SpinBox.new();amount.min_value=1;amount.max_value=MARKET.LIMIT;amount.step=1;amount.value=1;row.add_child(amount);amount.value_changed.connect(func(_value: float):refresh())
    maximum_button=window.button(row,"选择当前最多可换",select_maximum)
    var conversion: Button=window.button(window.column,"规划已知材料兑换链",open_conversion)
    conversion.name="MaterialConversionPlanButton"
    var planning: HBoxContainer=window.row(window.column)
    var target_label:=Label.new();target_label.text="希望目标材料持有总量";planning.add_child(target_label)
    target_stock=SpinBox.new();target_stock.min_value=0;target_stock.max_value=999999;target_stock.step=1;planning.add_child(target_stock)
    target_stock.value_changed.connect(func(_value: float):refresh())
    deficit_button=window.button(planning,"按目标选择份数",select_deficit)
    deficit_label=window.text(window.column,"",52)
    detail=window.text(window.column,"",110);review_button=window.button(window.column,"核对本次兑换",ask)
    var strand_row: HBoxContainer=window.row(window.column)
    var strand_title:=Label.new();strand_title.text="封蜡串珠份数";strand_row.add_child(strand_title)
    strand_amount=SpinBox.new();strand_amount.min_value=1;strand_amount.max_value=MARKET.LIMIT;strand_amount.step=1;strand_amount.value=1;strand_row.add_child(strand_amount)
    strand_amount.value_changed.connect(func(_value: float):_refresh_strand_controls())
    seal_strand_button=window.button(strand_row,"封存松脂串（120→1串）",ask_seal_strand)
    seal_strand_button.name="SealResinStrandButton"
    unseal_strand_button=window.button(strand_row,"拆封松脂串（1串→100）",ask_unseal_strand)
    unseal_strand_button.name="UnsealResinStrandButton"
    strand_label=window.text(window.column,"",48)
    var receipt_button: Button=window.button(window.column,"查看本次运行钟龛收支",open_receipts)
    receipt_button.name="FieldReceiptsButton";window.footer()
    confirm=ConfirmationDialog.new();confirm.title="核对材料与费用";window.add_child(confirm);ui.register_text_entry_window(confirm);confirm.confirmed.connect(_confirm)
    window.visibility_changed.connect(func():
        if not window.visible:confirm.hide();pending={})

func open() -> void:
    if not ui.build_panel.is_visible_in_tree():return
    if not is_instance_valid(window):_build()
    rows=MARKET.entries(ui.level);list.clear()
    for row in rows:list.add_item(ui.level._item_display_name(String(row.input))+" → "+ui.level._item_display_name(String(row.output)))
    if not rows.is_empty():list.select(0)
    _default_target()
    refresh();window.popup_centered();amount.get_line_edit().grab_focus()

func open_conversion() -> void:
    if not is_instance_valid(window) or not window.visible:return
    var dialog:=window.get_node_or_null("MaterialConversionPlan")
    if dialog==null:
        dialog=preload("res://scripts/material_conversion_plan_dialog.gd").new()
        dialog.name="MaterialConversionPlan"
        window.add_child(dialog)
        dialog.setup(ui,window)
    dialog.open()

func refresh() -> void:
    _refresh_strand_controls()
    maximum_button.disabled=true;review_button.disabled=true;deficit_button.disabled=true;deficit_label.text="请选择一条已知兑换。"
    if list.get_selected_items().is_empty():
        detail.text="先探索邻区，再带本区巡礼印回钟龛；未到地区不会提前列出。"
        _sync_balance_tray(false,false,{},int(amount.value))
        return
    var row: Dictionary=rows[list.get_selected_items()[0]]
    var quote:=MARKET.quote(ui.level,String(row.id),amount.value)
    var available:=MARKET.maximum(ui.level,String(row.id))
    maximum_button.disabled=not available.ok
    review_button.disabled=not quote.ok
    detail.text=String(quote.summary) if quote.ok else String(quote.reason)
    detail.text+="\n现有本区材料：%d；目标材料：%d；松脂：%d。" % [int(ui.level.inventory_counts.get(row.input,0)),int(ui.level.inventory_counts.get(row.output,0)),int(ui.level.currency_count)]
    detail.text+="\n"+String(available.reason)
    var stock_plan:=_stock_plan(row)
    deficit_button.disabled=not stock_plan.ok
    deficit_label.text=String(stock_plan.reason)
    _sync_balance_tray(true,bool(quote.ok),row,int(amount.value))

func _sync_balance_tray(has_selection: bool, quote_ok: bool, row: Dictionary, batches: int) -> void:
    _last_tray_has_selection=has_selection
    _last_tray_quote_ok=quote_ok
    _last_tray_row=row
    _last_tray_batches=batches
    if not is_instance_valid(balance_tray) or not balance_tray.has_method("sync_exchange") or not is_instance_valid(ui) or not is_instance_valid(ui.level):
        return
    var sb:=int(strand_amount.value) if is_instance_valid(strand_amount) else 1
    var seal_q:=MARKET.quote_seal_strand(ui.level,sb)
    var unseal_q:=MARKET.quote_unseal_strand(ui.level,sb)
    var held_val: Variant=ui.level.inventory_counts.get(MARKET.SEALED_STRAND_ITEM,0)
    var held:=int(held_val) if MARKET.counter(held_val) else 0
    var money:=int(ui.level.currency_count) if MARKET.counter(ui.level.currency_count,9999999) else 0
    var in_per:=int(row.get("input_amount",3)) if has_selection else 3
    var res_per:=int(row.get("currency",8)) if has_selection else 8
    var out_per:=int(row.get("output_amount",1)) if has_selection else 1
    balance_tray.call("sync_exchange",has_selection,quote_ok,batches,in_per,res_per,out_per,held,money,bool(seal_q.ok),bool(unseal_q.ok),sb)

func _default_target() -> void:
    if list.get_selected_items().is_empty():return
    var row: Dictionary=rows[list.get_selected_items()[0]]
    var held: Variant=ui.level.inventory_counts.get(row.output,0)
    target_stock.set_value_no_signal(minf(999999.0,float(held)+1.0) if preload("res://scripts/exchange_stock_plan.gd").counter(held) else 0)

func _stock_plan(row: Dictionary) -> Dictionary:
    return preload("res://scripts/exchange_stock_plan.gd").plan(ui.level.inventory_counts.get(row.output,0),target_stock.value,row.output_amount,func(count: int):return MARKET.quote(ui.level,String(row.id),count))

func select_deficit() -> void:
    if not window.visible or list.get_selected_items().is_empty():return
    var plan:=_stock_plan(rows[list.get_selected_items()[0]])
    if not plan.ok:refresh();window.status.text=String(plan.reason);return
    pending={};confirm.hide();amount.set_value_no_signal(int(plan.amount));refresh()
    window.status.text="已按目标选择份数；请核对收支，再确认兑换。"

func select_maximum() -> void:
    if not window.visible or list.get_selected_items().is_empty():return
    var row: Dictionary=rows[list.get_selected_items()[0]]
    var available:=MARKET.maximum(ui.level,String(row.id))
    if not available.ok:refresh();window.status.text=String(available.reason);return
    pending={};confirm.hide()
    amount.set_value_no_signal(float(available.maximum))
    refresh();window.status.text="已选择%d份；尚未兑换，请核对后确认。" % int(available.maximum)

func ask() -> void:
    if list.get_selected_items().is_empty():return
    var row: Dictionary=rows[list.get_selected_items()[0]]
    var quote:=MARKET.quote(ui.level,String(row.id),amount.value)
    if not quote.ok:window.status.text=quote.reason;return
    pending={"kind":"exchange","id":row.id,"amount":int(amount.value),"fingerprint":quote.fingerprint}
    confirm.dialog_text=String(quote.summary)+"\n"+preload("res://scripts/exchange_stock_plan.gd").balance(row,ui.level.inventory_counts,ui.level.currency_count,quote,func(id: String):return ui.level._item_display_name(id))+"\n保存失败不会扣除任何物品。"
    confirm.popup_centered();confirm.get_cancel_button().grab_focus()

func _refresh_strand_controls() -> void:
    if not is_instance_valid(seal_strand_button) or not is_instance_valid(unseal_strand_button) or not is_instance_valid(strand_label):return
    var batches:=int(strand_amount.value) if is_instance_valid(strand_amount) else 1
    var seal_q:=MARKET.quote_seal_strand(ui.level,batches)
    var unseal_q:=MARKET.quote_unseal_strand(ui.level,batches)
    seal_strand_button.disabled=not seal_q.ok
    unseal_strand_button.disabled=not unseal_q.ok
    var held_val: Variant=ui.level.inventory_counts.get(MARKET.SEALED_STRAND_ITEM,0)
    var held:=int(held_val) if MARKET.counter(held_val) else 0
    var money:=int(ui.level.currency_count) if MARKET.counter(ui.level.currency_count,9999999) else 0
    strand_label.text="封蜡松脂串持有：%d 串 · 当前碎钱：%d（120 封存 1 串防掉落，拆封返还 100）。" % [held,money]
    if is_instance_valid(balance_tray) and balance_tray.has_method("sync_exchange"):
        var in_per:=int(_last_tray_row.get("input_amount",3)) if _last_tray_has_selection else 3
        var res_per:=int(_last_tray_row.get("currency",8)) if _last_tray_has_selection else 8
        var out_per:=int(_last_tray_row.get("output_amount",1)) if _last_tray_has_selection else 1
        balance_tray.call("sync_exchange",_last_tray_has_selection,_last_tray_quote_ok,_last_tray_batches,in_per,res_per,out_per,held,money,bool(seal_q.ok),bool(unseal_q.ok),batches)

func ask_seal_strand() -> void:
    if not is_instance_valid(window) or not window.visible:return
    var batches:=int(strand_amount.value)
    var quote:=MARKET.quote_seal_strand(ui.level,batches)
    if not quote.ok:window.status.text=String(quote.reason);return
    pending={"kind":"seal_strand","amount":batches,"fingerprint":quote.fingerprint}
    confirm.dialog_text=String(quote.summary)+"\n保存失败不会扣除任何物品。"
    confirm.popup_centered();confirm.get_cancel_button().grab_focus()

func ask_unseal_strand() -> void:
    if not is_instance_valid(window) or not window.visible:return
    var batches:=int(strand_amount.value)
    var quote:=MARKET.quote_unseal_strand(ui.level,batches)
    if not quote.ok:window.status.text=String(quote.reason);return
    pending={"kind":"unseal_strand","amount":batches,"fingerprint":quote.fingerprint}
    confirm.dialog_text=String(quote.summary)+"\n保存失败不会扣除任何物品。"
    confirm.popup_centered();confirm.get_cancel_button().grab_focus()

func _confirm() -> void:
    if pending.is_empty() or not window.visible:return
    var request:=pending.duplicate(true);pending={}
    var result: Dictionary
    var kind:=String(request.get("kind","exchange"))
    if kind=="seal_strand":
        result=MARKET.perform_seal_strand(ui.level,request.amount,String(request.fingerprint))
    elif kind=="unseal_strand":
        result=MARKET.perform_unseal_strand(ui.level,request.amount,String(request.fingerprint))
    else:
        result=MARKET.perform(ui.level,String(request.id),request.amount,String(request.fingerprint))
    refresh();window.status.text=String(result.reason)

func open_receipts() -> void:
    if not is_instance_valid(window) or not window.visible or not ui.build_panel.is_visible_in_tree():return
    if not is_instance_valid(receipts):
        receipts=preload("res://scripts/transaction_receipt_dialog.gd").new()
        receipts.name="FieldReceiptsWindow";window.add_child(receipts)
        var reference: WeakRef=weakref(receipts)
        var parent_ref: WeakRef=weakref(window)
        window.visibility_changed.connect(func():
            var child:=reference.get_ref() as Window
            var parent:=parent_ref.get_ref() as Window
            if is_instance_valid(child) and (not is_instance_valid(parent) or not parent.visible):child.hide())
    receipts.open_for(self)
