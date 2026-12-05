extends Node
## U01/U05: every page dialog under the shell follows the reading size, as the
## settings forms do. A dialog with one content column has its text scaled in
## place on each popup (scrolling parts give back height if it would leave the
## screen); a bare message box scales its text and buttons. Dialogs that
## already carry a journey or settings layout are left to it.
const POLICY := preload("res://scripts/journey_window_layout.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const WATCHED := "dialog_reading_watched"
const MIN_HEIGHT := "dialog_reading_min_height"
const MIN_WIDTH := "dialog_reading_min_width"
const ORIG_AUTOWRAP := "dialog_reading_orig_autowrap"
const PREFERRED_MIN := "dialog_reading_preferred_min_size"
const CLAMPED_MIN := "dialog_reading_clamped_min_size"
const MIN_SCROLLER := 80.0
const MIN_SCROLLER_TIGHT := 48.0
const MIN_WIDTH_FLOOR := 120.0
var scaled := 0
var pending_refresh := false
var watched_dialogs: Array[WeakRef] = []

func _enter_tree() -> void:
    if not get_tree().node_added.is_connected(_node_added):
        get_tree().node_added.connect(_node_added)
    var viewport := get_viewport()
    if viewport != null and not viewport.size_changed.is_connected(_viewport_resized):
        viewport.size_changed.connect(_viewport_resized)
    scan()

func _exit_tree() -> void:
    if get_tree().node_added.is_connected(_node_added):
        get_tree().node_added.disconnect(_node_added)
    var viewport := get_viewport()
    if viewport != null and viewport.size_changed.is_connected(_viewport_resized):
        viewport.size_changed.disconnect(_viewport_resized)

func scan() -> void:
    var shell := get_parent()
    if shell == null or not is_instance_valid(shell):
        return
    var pending: Array[Node] = [shell]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        if node is AcceptDialog:
            _node_added(node)
        pending.append_array(node.get_children())
    var level: Variant = shell.get("level")
    if level is Node and is_instance_valid(level):
        for child in LEVEL_HOST.children(level):
            if child is AcceptDialog:
                _node_added(child)

func _owns_dialog(node: Node) -> bool:
    var shell := get_parent()
    if shell == null or not is_instance_valid(shell):
        return false
    if shell.is_ancestor_of(node):
        return true
    var level: Variant = shell.get("level")
    if level is Node and is_instance_valid(level) and level.is_ancestor_of(node):
        var current := node.get_parent()
        var active_container: Node = LEVEL_HOST.container(level)
        while current != null and current != level:
            if current.has_meta(LEVEL_HOST.META) and current != active_container:
                return false
            current = current.get_parent()
        return true
    return false

func _viewport_resized() -> void:
    if not pending_refresh:
        pending_refresh = true
        refresh.call_deferred()

func _node_added(node: Node) -> void:
    if not node is AcceptDialog or node.has_meta(WATCHED):
        return
    if not _owns_dialog(node):
        return
    node.set_meta(WATCHED, true)
    watched_dialogs.append(weakref(node))
    node.about_to_popup.connect(_popup_requested.bind(weakref(node)))

func _popup_requested(ref: WeakRef) -> void:
    # about_to_popup fires before popup() applies the authored size.
    call_deferred("_prepare", ref)

func _reading() -> int:
    var shell := get_parent()
    var value: Variant = shell.get_accessibility("subtitle_size", 21) if shell != null and shell.has_method("get_accessibility") else 21
    return POLICY.reading_size(value)

static func handled(host: AcceptDialog) -> bool:
    return host.get_node_or_null("SettingsDialogLayout") != null or host.get_node_or_null("JourneyWindowScroll") != null

static func content_column(host: AcceptDialog) -> Control:
    var controls: Array[Control] = []
    for child in host.get_children():
        if child is Control:
            controls.append(child)
    if controls.size() != 1:
        return null
    var only := controls[0]
    if only is ScrollContainer:
        var inner: Array[Control] = []
        for child in only.get_children():
            if child is Control:
                inner.append(child)
        return inner[0] if inner.size() == 1 else null
    return only

func _prepare(ref: WeakRef) -> void:
    var host: Variant = ref.get_ref()
    if not is_instance_valid(host) or host.is_queued_for_deletion() or not host.visible or handled(host):
        return
    var column := content_column(host)
    if column == null:
        _scale_bare(host)
        _fit_on_screen(host, null)
        return
    # Scale in place. Installing the settings adapter would move or resize a
    # dialog's own scroll body (and the d-pad bridge's scrolled-to row with it);
    # text inside an existing scroll body simply scrolls.
    _watch_content(column)
    _scale_in_place(host, column)
    scaled += 1

## Rows built after the popup (search results, pages) take the same scale.
func _watch_content(node: Node) -> void:
    if not node.child_entered_tree.is_connected(_content_added):
        node.child_entered_tree.connect(_content_added)
    for child in node.get_children():
        _watch_content(child)

func _content_added(node: Node) -> void:
    _watch_content(node)
    if not pending_refresh:
        pending_refresh = true
        refresh.call_deferred()

func _scale_in_place(host: AcceptDialog, column: Control) -> void:
    _restore_width_floors(column)
    for list in _scrollers(column):
        if list.has_meta(MIN_HEIGHT):
            list.custom_minimum_size.y = float(list.get_meta(MIN_HEIGHT))
    POLICY.apply_reading(column, _reading())
    _scale_bare(host)
    _fit_on_screen(host, column)

func _preferred_min_size(host: AcceptDialog) -> Vector2i:
    var clamped: Vector2i = host.get_meta(CLAMPED_MIN, Vector2i(-1, -1))
    if not host.has_meta(PREFERRED_MIN) or (clamped != Vector2i(-1, -1) and host.min_size != clamped):
        host.set_meta(PREFERRED_MIN, host.min_size)
    return host.get_meta(PREFERRED_MIN, Vector2i.ZERO)

func _restore_width_floors(column: Control) -> void:
    if column == null:
        return
    var pending: Array[Node] = [column]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        pending.append_array(node.get_children())
        if node is Label and node.has_meta(ORIG_AUTOWRAP):
            node.autowrap_mode = int(node.get_meta(ORIG_AUTOWRAP)) as TextServer.AutowrapMode
        if node is Control and node.has_meta(MIN_WIDTH):
            node.custom_minimum_size.x = float(node.get_meta(MIN_WIDTH))

static func _wrap_wide_labels(column: Control, max_width: float) -> void:
    if column == null:
        return
    var pending: Array[Node] = [column]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        pending.append_array(node.get_children())
        if node is Label and node.autowrap_mode == TextServer.AUTOWRAP_OFF:
            if node.get_combined_minimum_size().x > max_width:
                if not node.has_meta(ORIG_AUTOWRAP):
                    node.set_meta(ORIG_AUTOWRAP, int(node.autowrap_mode))
                if not node.has_meta(MIN_WIDTH):
                    node.set_meta(MIN_WIDTH, node.custom_minimum_size.x)
                node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                node.custom_minimum_size.x = minf(max_width, maxf(MIN_WIDTH_FLOOR, node.custom_minimum_size.x if node.custom_minimum_size.x > 0.0 else max_width))

static func _row_key(control: Control, column: Control) -> Object:
    var cur: Node = control.get_parent()
    while cur != null and cur != column:
        if cur is HBoxContainer:
            return cur
        cur = cur.get_parent()
    return control

static func _shrinkable_widths(column: Control) -> Array[Control]:
    var found: Array[Control] = []
    if column == null:
        return found
    var pending: Array[Node] = [column]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        pending.append_array(node.get_children())
        if not node is Control:
            continue
        var elastic: bool = node is ScrollContainer or node is ItemList or node is TextEdit or node is RichTextLabel \
            or node is LineEdit or node is Container \
            or (node is Label and node.autowrap_mode != TextServer.AUTOWRAP_OFF)
        if elastic and (node.custom_minimum_size.x > MIN_WIDTH_FLOOR or node.has_meta(MIN_WIDTH)):
            found.append(node)
    return found

## Larger text or smaller viewports (e.g. 960x600) must not push the window off
## screen: clamp min_size, give back width/height from scrolling/elastic parts,
## and keep both dimensions and position within the visible viewport budget.
func _fit_on_screen(host: AcceptDialog, column: Control) -> void:
    var viewport := host.get_parent().get_viewport() if host.get_parent() != null else null
    if viewport == null:
        return
    var view: Dictionary = POLICY.frame(viewport.get_visible_rect(), Vector2i(8192, 8192))
    if not view.ok:
        return
    var budget: Vector2i = view.rect.size
    var pref_min := _preferred_min_size(host)
    var clamped_min := Vector2i(mini(pref_min.x, budget.x), mini(pref_min.y, budget.y))
    host.min_size = clamped_min
    host.set_meta(CLAMPED_MIN, clamped_min)
    if column == null:
        if int(ceil(host.get_contents_minimum_size().x)) > budget.x and not String(host.dialog_text).is_empty():
            host.dialog_autowrap = true
            var bare_label := host.get_label()
            if bare_label != null:
                bare_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    else:
        var over_x := int(ceil(host.get_contents_minimum_size().x)) - budget.x
        if over_x > 0:
            var cap_x := maxf(MIN_WIDTH_FLOOR, float(budget.x - 40))
            _wrap_wide_labels(column, cap_x)
            over_x = int(ceil(host.get_contents_minimum_size().x)) - budget.x
        if over_x > 0:
            var wide := _shrinkable_widths(column)
            wide.sort_custom(func(a, b): return a.custom_minimum_size.x > b.custom_minimum_size.x)
            var cap_x := maxf(MIN_WIDTH_FLOOR, float(budget.x - 40))
            for item in wide:
                if item.custom_minimum_size.x > cap_x:
                    if not item.has_meta(MIN_WIDTH):
                        item.set_meta(MIN_WIDTH, item.custom_minimum_size.x)
                    item.custom_minimum_size.x = cap_x
            over_x = int(ceil(host.get_contents_minimum_size().x)) - budget.x
            if over_x > 0:
                wide.sort_custom(func(a, b): return a.custom_minimum_size.x > b.custom_minimum_size.x)
                for item in wide:
                    if over_x <= 0:
                        break
                    if not item.has_meta(MIN_WIDTH):
                        item.set_meta(MIN_WIDTH, item.custom_minimum_size.x)
                    var give_x := minf(float(over_x), item.custom_minimum_size.x - MIN_WIDTH_FLOOR)
                    if give_x > 0.0:
                        item.custom_minimum_size.x -= give_x
                        over_x = int(ceil(host.get_contents_minimum_size().x)) - budget.x
        var over_y := int(ceil(host.get_contents_minimum_size().y)) - budget.y
        if over_y > 0:
            var lists := _scrollers(column)
            var row_groups: Dictionary = {}
            for list in lists:
                var key: Object = _row_key(list, column)
                if not row_groups.has(key):
                    row_groups[key] = []
                row_groups[key].append(list)
            var rows: Array = row_groups.values()
            for floor_y in [MIN_SCROLLER, MIN_SCROLLER_TIGHT]:
                rows.sort_custom(func(a, b):
                    var ma := 0.0
                    for x in a: ma = maxf(ma, x.custom_minimum_size.y)
                    var mb := 0.0
                    for x in b: mb = maxf(mb, x.custom_minimum_size.y)
                    return ma > mb)
                for group in rows:
                    if over_y <= 0:
                        break
                    var row_max := 0.0
                    for list in group:
                        row_max = maxf(row_max, list.custom_minimum_size.y)
                    var give_y := minf(float(over_y), row_max - floor_y)
                    if give_y > 0.0:
                        var next_cap := maxf(floor_y, row_max - give_y)
                        for list in group:
                            if list.custom_minimum_size.y > next_cap:
                                if not list.has_meta(MIN_HEIGHT):
                                    list.set_meta(MIN_HEIGHT, list.custom_minimum_size.y)
                                list.custom_minimum_size.y = next_cap
                        over_y = int(ceil(host.get_contents_minimum_size().y)) - budget.y
                if over_y <= 0:
                    break
    var need := Vector2i(host.get_contents_minimum_size().ceil())
    var target_x := mini(budget.x, maxi(maxi(host.size.x, clamped_min.x), need.x))
    var target_y := mini(budget.y, maxi(maxi(need.y, clamped_min.y), mini(host.size.y, budget.y)))
    host.size = Vector2i(target_x, target_y)
    var origin: Vector2i = view.rect.position
    host.position = Vector2i(
        clampi(host.position.x, origin.x, origin.x + maxi(0, budget.x - host.size.x)),
        clampi(host.position.y, origin.y, origin.y + maxi(0, budget.y - host.size.y)))

static func _scrollers(column: Control) -> Array[Control]:
    var found: Array[Control] = []
    if column == null:
        return found
    var pending: Array[Node] = [column]
    while not pending.is_empty():
        var node: Node = pending.pop_back()
        pending.append_array(node.get_children())
        if node is ItemList or node is TextEdit or node is ScrollContainer or (node is RichTextLabel and node.scroll_active and not node.fit_content):
            if node.custom_minimum_size.y > MIN_SCROLLER_TIGHT or node.has_meta(MIN_HEIGHT):
                found.append(node)
    return found

func _scale_bare(host: AcceptDialog) -> void:
    var reading := _reading()
    if not String(host.dialog_text).is_empty():
        POLICY.apply_reading(host.get_label(), reading)
    POLICY.apply_reading(host.get_ok_button(), reading)
    if host is ConfirmationDialog:
        POLICY.apply_reading(host.get_cancel_button(), reading)

## Called when the reading size or viewport size changes: open dialogs rescale at once.
func refresh() -> void:
    pending_refresh = false
    for ref in watched_dialogs.duplicate():
        var node := ref.get_ref() as AcceptDialog
        if not is_instance_valid(node) or node.is_queued_for_deletion():
            watched_dialogs.erase(ref)
            continue
        if node.visible and not handled(node):
            var column := content_column(node)
            if column != null:
                _scale_in_place(node, column)
            else:
                _scale_bare(node)
                _fit_on_screen(node, null)
