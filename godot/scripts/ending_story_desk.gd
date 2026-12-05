extends ConfirmationDialog
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Full-screen manuscript ending theater: choice preview, multi-page epilogue,
## structured completion ledger, in-theater rolling credits, and same-save
## alternate crown gate revisit without mutating the canonical ending choice.
const JOURNEY := preload("res://scripts/narrative_journey.gd")
const PROGRESS := preload("res://scripts/journey_progress.gd")
const ENDING_GATES := preload("res://scripts/ending_gates.gd")
const CREDITS_CATALOG := preload("res://scripts/credits_catalog.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")

const NAME := "EndingStoryDesk"
const IVORY := Color("e8d7b8")
const GOLD := Color("bca07a")
const MUTED := Color("a2b3aa")
const RED := Color("c85450")
const COPPER := Color("b29168")
const FOLIO_BG := Color("0d181b")
const SUMMARY_BG := Color("132226")
const CURTAIN_EPILOGUE := Color(0.02, 0.038, 0.046, 0.94)
const CURTAIN_PREVIEW := Color(0.02, 0.038, 0.046, 0.78)
const ENDING_TINTS := {
    "ending_a": Color(1.0, 0.84, 0.38, 0.94),
    "ending_b": Color(1.0, 0.42, 0.46, 0.94),
    "ending_c": Color(0.52, 0.95, 1.0, 0.94),
}
const CREDITS_SCROLL_SPEED := 36.0
const PAGE_FADE_SECONDS := 0.26

var host_ref: WeakRef
var gate_ref: WeakRef
var ending := ""
var region := ""
var fingerprint := ""
var phase := "preview"
var pages: Array = []
var page := 0
var revisit_mode := false
var reader: RichTextLabel
var credits_button: Button
var back_epilogue_button: Button
var licenses_button: Button
var backdrop_layer: CanvasLayer
var backdrop_curtain: Control
var theater_frame: PanelContainer
var emblem: Control
var theater_heading: Label
var theater_meta: Label
var summary_panel: PanelContainer
var summary_completion_value: Label
var summary_clock_value: Label
var summary_bosses_value: Label
var revisit_hint_label: Label
var credits_scroll: ScrollContainer
var credits_content: VBoxContainer
var _credits_scroll_pos := 0.0
var _page_fade_timer := 0.0
var _last_summary_data: Dictionary = {}


class EndingCrownEmblem extends Control:
    var ending_id := "ending_a"
    var accent: Color = GOLD

    func configure(id: String, tint: Color) -> void:
        ending_id = id
        accent = tint
        queue_redraw()

    func _draw() -> void:
        var c := size * 0.5
        var r := minf(size.x, size.y) * 0.44
        draw_arc(c, r, 0.0, TAU, 36, Color(COPPER, 0.65), 1.1, true)
        draw_arc(c, r * 0.78, 0.0, TAU, 28, Color(accent, 0.35), 0.9, true)
        if ending_id == "ending_a":
            var bell := PackedVector2Array([
                c + Vector2(0.0, -r * 0.62), c + Vector2(r * 0.34, -r * 0.20),
                c + Vector2(r * 0.46, r * 0.34), c + Vector2(-r * 0.46, r * 0.34),
                c + Vector2(-r * 0.34, -r * 0.20), c + Vector2(0.0, -r * 0.62)
            ])
            draw_polyline(bell, accent, 1.8, true)
            draw_circle(c + Vector2(0.0, r * 0.46), 2.4, accent)
        elif ending_id == "ending_b":
            draw_polyline(PackedVector2Array([
                c + Vector2(-r * 0.54, r * 0.38), c + Vector2(-r * 0.42, -r * 0.48),
                c + Vector2(-r * 0.14, -r * 0.12)
            ]), accent, 1.9, true)
            draw_polyline(PackedVector2Array([
                c + Vector2(r * 0.14, -r * 0.18), c + Vector2(r * 0.44, -r * 0.50),
                c + Vector2(r * 0.54, r * 0.38)
            ]), accent, 1.9, true)
            draw_line(c + Vector2(-r * 0.46, r * 0.42), c + Vector2(-r * 0.10, r * 0.42), Color(COPPER, 0.8), 1.4, true)
            draw_line(c + Vector2(r * 0.10, r * 0.42), c + Vector2(r * 0.46, r * 0.42), Color(COPPER, 0.8), 1.4, true)
        else:
            var halo := PackedVector2Array([
                c + Vector2(0.0, -r * 0.62), c + Vector2(r * 0.56, 0.0),
                c + Vector2(0.0, r * 0.62), c + Vector2(-r * 0.56, 0.0),
                c + Vector2(0.0, -r * 0.62)
            ])
            draw_polyline(halo, accent, 1.7, true)
            draw_line(c + Vector2(-r * 0.56, 0.0), c + Vector2(r * 0.56, 0.0), Color(RED, 0.85), 1.2, true)
            draw_line(c + Vector2(0.0, -r * 0.62), c + Vector2(0.0, r * 0.62), Color(RED, 0.85), 1.2, true)
            draw_circle(c, 3.0, RED)


class EndingTheaterCurtain extends Control:
    var accent: Color = GOLD
    var curtain_tint: Color = CURTAIN_EPILOGUE
    var pulse := 0.0
    var _clock := 0.0

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    func configure(tint: Color, backdrop_color: Color) -> void:
        accent = tint
        curtain_tint = backdrop_color
        queue_redraw()

    func _process(delta: float) -> void:
        if not visible or not MOTION.enabled:
            return
        var step := minf(maxf(delta, 0.0), 0.1)
        pulse += step
        _clock += step
        if _clock >= 1.0 / 30.0:
            _clock = fmod(_clock, 1.0 / 30.0)
            queue_redraw()

    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO, size), curtain_tint)
        var breath := (0.5 + 0.5 * sin(pulse * 1.4)) if MOTION.enabled else 0.5
        var top_glow := Vector2(size.x * 0.5, size.y * 0.14)
        for ring in 4:
            var radius := (120.0 + float(ring) * 85.0) * (0.96 + 0.04 * breath)
            var alpha := (0.075 - float(ring) * 0.016) * (0.85 + 0.25 * breath)
            draw_circle(top_glow, radius, Color(accent, maxf(0.0, alpha)))
        var inset := 22.0
        var frame_rect := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
        if frame_rect.size.x > 40.0 and frame_rect.size.y > 40.0:
            draw_rect(frame_rect, Color(COPPER, 0.36), false, 1.0, true)
            draw_rect(frame_rect.grow(-6.0), Color(accent, 0.22), false, 1.0, true)
            for corner: Vector2 in [
                frame_rect.position,
                Vector2(frame_rect.end.x, frame_rect.position.y),
                frame_rect.end,
                Vector2(frame_rect.position.x, frame_rect.end.y)
            ]:
                draw_polyline(PackedVector2Array([
                    corner + Vector2(0.0, -5.0), corner + Vector2(3.5, 0.0),
                    corner + Vector2(0.0, 5.0), corner + Vector2(-3.5, 0.0),
                    corner + Vector2(0.0, -5.0)
                ]), Color(accent, 0.72), 1.1, true)


func _folio_style(border_tint: Color, bg_tint: Color, pad: int = 16) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg_tint
    box.border_color = border_tint
    box.set_border_width_all(1)
    box.border_width_top = 2
    box.content_margin_left = pad
    box.content_margin_right = pad
    box.content_margin_top = pad
    box.content_margin_bottom = pad
    return box


func _make_stat_card(parent: Node, caption_text: String, value_color: Color) -> Label:
    var card := VBoxContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_constant_override("separation", SPACING.TIGHT)
    parent.add_child(card)
    var cap := Label.new()
    cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cap.add_theme_font_size_override("font_size", TYPE.CAPTION)
    cap.add_theme_color_override("font_color", MUTED)
    card.add_child(cap)
    cap.text = caption_text
    var val := Label.new()
    val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    val.add_theme_font_size_override("font_size", TYPE.TITLE)
    val.add_theme_color_override("font_color", value_color)
    card.add_child(val)
    return val


func _ready() -> void:
    dialog_hide_on_ok = false
    min_size = Vector2i(740, 510)
    backdrop_layer = CanvasLayer.new()
    backdrop_layer.name = "EndingTheaterBackdrop"
    backdrop_layer.layer = 18
    backdrop_layer.visible = false
    add_child(backdrop_layer)
    backdrop_curtain = EndingTheaterCurtain.new()
    backdrop_curtain.name = "Curtain"
    backdrop_layer.add_child(backdrop_curtain)

    # Keep exactly one top-level Control child so dialog_reading_adapter.gd
    # scales text and clamps viewport bounds cleanly at 960x600 and 1280x720.
    theater_frame = PanelContainer.new()
    theater_frame.name = "EndingTheaterFrame"
    theater_frame.add_theme_stylebox_override("panel", _folio_style(COPPER, FOLIO_BG, 16))
    add_child(theater_frame)

    var column := VBoxContainer.new()
    column.name = "TheaterColumn"
    column.add_theme_constant_override("separation", SPACING.BLOCK)
    theater_frame.add_child(column)

    var header := HBoxContainer.new()
    header.name = "TheaterHeader"
    header.add_theme_constant_override("separation", SPACING.BLOCK)
    column.add_child(header)

    emblem = EndingCrownEmblem.new()
    emblem.name = "CrownEmblem"
    emblem.custom_minimum_size = Vector2(42, 42)
    emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
    header.add_child(emblem)

    var header_text := VBoxContainer.new()
    header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_text.add_theme_constant_override("separation", SPACING.TIGHT)
    header.add_child(header_text)

    theater_heading = Label.new()
    theater_heading.name = "TheaterHeading"
    theater_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    theater_heading.add_theme_font_size_override("font_size", TYPE.DISPLAY)
    theater_heading.add_theme_color_override("font_color", GOLD)
    header_text.add_child(theater_heading)

    theater_meta = Label.new()
    theater_meta.name = "TheaterMeta"
    theater_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    theater_meta.add_theme_font_size_override("font_size", TYPE.CAPTION)
    theater_meta.add_theme_color_override("font_color", MUTED)
    header_text.add_child(theater_meta)

    reader = RichTextLabel.new()
    reader.name = "TheaterReader"
    reader.custom_minimum_size = Vector2(640, 260)
    reader.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reader.size_flags_vertical = Control.SIZE_EXPAND_FILL
    reader.add_theme_font_size_override("normal_font_size", TYPE.SECTION)
    reader.add_theme_color_override("default_color", IVORY)
    reader.bbcode_enabled = false
    reader.scroll_active = true
    column.add_child(reader)

    summary_panel = PanelContainer.new()
    summary_panel.name = "CompletionSummaryPanel"
    summary_panel.add_theme_stylebox_override("panel", _folio_style(Color(COPPER, 0.72), SUMMARY_BG, 12))
    summary_panel.visible = false
    column.add_child(summary_panel)

    var summary_box := VBoxContainer.new()
    summary_box.add_theme_constant_override("separation", SPACING.TIGHT)
    summary_panel.add_child(summary_box)

    var summary_row := HBoxContainer.new()
    summary_row.add_theme_constant_override("separation", SPACING.SECTION)
    summary_box.add_child(summary_row)
    summary_completion_value = _make_stat_card(summary_row, "巡礼完成度", GOLD)
    summary_clock_value = _make_stat_card(summary_row, "旅途用时", IVORY)
    summary_bosses_value = _make_stat_card(summary_row, "守门者进度", GOLD)

    revisit_hint_label = Label.new()
    revisit_hint_label.name = "RevisitHintLabel"
    revisit_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    revisit_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    revisit_hint_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
    revisit_hint_label.add_theme_color_override("font_color", MUTED)
    revisit_hint_label.visible = false
    summary_box.add_child(revisit_hint_label)

    credits_scroll = ScrollContainer.new()
    credits_scroll.name = "EndingCreditsRoll"
    credits_scroll.custom_minimum_size = Vector2(640, 320)
    credits_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    credits_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    credits_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    credits_scroll.focus_mode = Control.FOCUS_ALL
    credits_scroll.visible = false
    column.add_child(credits_scroll)

    credits_content = VBoxContainer.new()
    credits_content.name = "CreditsContent"
    credits_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    credits_content.add_theme_constant_override("separation", SPACING.BLOCK)
    credits_scroll.add_child(credits_content)

    credits_button = add_button("演职员与来源", false, "credits")
    credits_button.visible = false
    back_epilogue_button = add_button("返回尾声", false, "back_epilogue")
    back_epilogue_button.visible = false
    licenses_button = add_button("查看完整许可", false, "licenses")
    licenses_button.visible = false

    custom_action.connect(_custom_action)
    confirmed.connect(_confirm)
    canceled.connect(hide)
    close_requested.connect(hide)
    visibility_changed.connect(_visibility_changed)


func _ending_tint() -> Color:
    return ENDING_TINTS.get(ending, GOLD)


func _apply_theater_visuals() -> void:
    var tint := _ending_tint()
    if is_instance_valid(emblem):
        emblem.configure(ending, tint)
    if is_instance_valid(theater_frame):
        theater_frame.add_theme_stylebox_override("panel", _folio_style(tint if phase != "preview" else COPPER, FOLIO_BG, 16))
    if is_instance_valid(theater_heading):
        theater_heading.add_theme_color_override("font_color", ENDING_TINTS.get(ending, GOLD) if phase != "preview" else GOLD)
    if is_instance_valid(backdrop_curtain):
        backdrop_curtain.configure(tint, CURTAIN_PREVIEW if phase == "preview" else CURTAIN_EPILOGUE)
    if is_instance_valid(backdrop_layer):
        backdrop_layer.visible = visible


func _process(delta: float) -> void:
    if not visible:
        return
    var step := maxf(delta, 0.0) if is_finite(delta) else 0.0
    if _page_fade_timer > 0.0 and is_instance_valid(reader):
        if MOTION.enabled:
            _page_fade_timer = maxf(0.0, _page_fade_timer - step)
            reader.self_modulate.a = clampf(1.0 - _page_fade_timer / PAGE_FADE_SECONDS, 0.0, 1.0)
        else:
            _page_fade_timer = 0.0
            reader.self_modulate.a = 1.0
    if phase == "credits_roll" and is_instance_valid(credits_scroll) and credits_scroll.visible and MOTION.enabled and step > 0.0:
        var bar := credits_scroll.get_v_scroll_bar()
        var max_scroll := maxf(0.0, bar.max_value - bar.page)
        if max_scroll > 0.0:
            if absf(float(credits_scroll.scroll_vertical) - _credits_scroll_pos) > 24.0:
                _credits_scroll_pos = float(credits_scroll.scroll_vertical)
            if _credits_scroll_pos < max_scroll:
                _credits_scroll_pos = minf(max_scroll, _credits_scroll_pos + CREDITS_SCROLL_SPEED * step)
                credits_scroll.scroll_vertical = int(round(_credits_scroll_pos))
                if _credits_scroll_pos >= max_scroll:
                    get_ok_button().text = "回到六城"


static func open(level: Node, gate: Area2D) -> void:
    if not level.world_mode or level.world_narrative == null:
        level._activate_ending_gate(gate)
        return
    if not level._can_interact_with_world() or not is_instance_valid(gate):
        return
    var selected := String(level.world_narrative.restored_ending_flags(level.story_flags).get("ending_chosen", ""))
    var requested := String(gate.get_meta("ending", ""))
    var alternate_revisit := false
    var alternate_info: Dictionary = {}
    if not selected.is_empty() and selected != requested:
        alternate_info = ENDING_GATES.can_revisit_alternate_ending(level, requested)
        if not bool(alternate_info.get("eligible", false)):
            level._activate_ending_gate(gate)
            return
        alternate_revisit = true
    var desk = LEVEL_HOST.find(level, NAME)
    if desk == null:
        desk = load("res://scripts/ending_story_desk.gd").new()
        desk.name = NAME
        desk.theme = level.ui_shell.theme
        LEVEL_HOST.region_parent(level).add_child(desk)
        level.ui_shell.register_text_entry_window(desk)
    desk.host_ref = weakref(level)
    desk.gate_ref = weakref(gate)
    desk.ending = requested
    desk.region = String(level.config.get("id", ""))
    desk.revisit_mode = alternate_revisit
    level.active_overlay = "ending_story"
    level._sync_ui_input_lock()
    if selected == requested:
        desk._show_epilogue(level)
    elif alternate_revisit:
        desk._show_revisit_preview(level, selected, alternate_info)
    else:
        desk._show_preview(level)
    desk.popup_centered()
    desk._apply_theater_visuals()
    if selected == requested:
        desk.get_ok_button().grab_focus()
    else:
        desk.get_cancel_button().grab_focus()


func _quote(level: Node) -> Dictionary:
    var result: Dictionary = level.world_narrative.evaluate_ending(ending, level.inventory_counts, level.story_flags)
    result["fingerprint"] = var_to_str([result.get("available"), result.get("missing"), result.get("already_chosen"), result.get("message")]).sha256_text()
    return result


func _show_preview(level: Node, notice: String = "") -> void:
    revisit_mode = false
    phase = "preview"
    var quote := _quote(level)
    fingerprint = String(quote.fingerprint)
    var ending_title := String(quote.get("title", "结局"))
    title = "抉择 · " + ending_title
    theater_heading.text = title
    theater_meta.text = "归途手札 · 终幕抉择"
    var lines: Array[String] = []
    if not notice.is_empty():
        lines.append(notice + "\n")
    if bool(quote.get("available", false)):
        var choice := JOURNEY.decision(ending)
        lines.append(String(choice.get("action", "")))
        lines.append("\n留下什么\n" + String(choice.get("promise", "")))
        lines.append("\n承担什么\n" + String(choice.get("cost", "")))
        lines.append("\n" + String(choice.get("question", "")))
        lines.append("\n确认后将写入这次旅途；取消可以继续探索。")
    else:
        lines.append("此门尚未回应。你仍可以离开，寻找已知线索。")
        for requirement in quote.get("known_missing", []):
            lines.append(String(requirement.get("label", "")))
            if not String(requirement.get("hint", "")).is_empty():
                lines.append(String(requirement.hint))
        if int(quote.get("hidden_missing_count", 0)) > 0:
            lines.append("仍有尚未发现的证言。")
    reader.visible = true
    reader.self_modulate.a = 1.0
    reader.text = "\n".join(lines)
    reader.scroll_to_line(0)
    summary_panel.visible = false
    credits_scroll.visible = false
    get_ok_button().text = "确认承担这一结果"
    get_ok_button().disabled = not bool(quote.get("available", false))
    get_cancel_button().text = "继续探索"
    get_cancel_button().visible = true
    if is_instance_valid(credits_button):
        credits_button.visible = false
    if is_instance_valid(back_epilogue_button):
        back_epilogue_button.visible = false
    if is_instance_valid(licenses_button):
        licenses_button.visible = false
    _apply_theater_visuals()


func _show_revisit_preview(level: Node, selected: String, alternate_info: Dictionary) -> void:
    revisit_mode = true
    phase = "preview"
    var chosen_title := String(level.world_narrative.evaluate_ending(selected, level.inventory_counts, level.story_flags).get("title", selected))
    var alt_title := String(alternate_info.get("title", ending))
    title = "异途瞻仰 · " + alt_title
    theater_heading.text = title
    theater_meta.text = "本档正典结局已定为「%s」 · 仅作瞻仰，不改写存档与世界后果" % chosen_title
    var choice := JOURNEY.decision(ending)
    var lines: Array[String] = [
        "本段旅途的正典结局已铭记为「%s」。" % chosen_title,
        "此冠门仍回应你亲手取得的印记，你可以直接瞻仰这条终途的尾声剧场。",
        "\n留下什么\n" + String(choice.get("promise", "")),
        "\n承担什么\n" + String(choice.get("cost", "")),
        "\n仅播放尾声与致谢，不会改写当前归途记录或六城余韵。"
    ]
    reader.visible = true
    reader.self_modulate.a = 1.0
    reader.text = "\n".join(lines)
    reader.scroll_to_line(0)
    summary_panel.visible = false
    credits_scroll.visible = false
    get_ok_button().text = "瞻仰此门尾声"
    get_ok_button().disabled = false
    get_cancel_button().text = "继续探索"
    get_cancel_button().visible = true
    if is_instance_valid(credits_button):
        credits_button.visible = false
    if is_instance_valid(back_epilogue_button):
        back_epilogue_button.visible = false
    if is_instance_valid(licenses_button):
        licenses_button.visible = false
    _apply_theater_visuals()


func _show_epilogue(level: Node) -> void:
    phase = "epilogue"
    pages = JOURNEY.epilogue(ending, level.story_flags)
    page = 0
    _show_page()


func journey_summary_data() -> Dictionary:
    var level = host_ref.get_ref() if host_ref != null else null
    if not is_instance_valid(level) or level.world_state == null:
        return {}
    var data: Dictionary = level.world_state.data
    var pct := PROGRESS.completion(data)
    var secs := int(level.journey_clock.seconds) if level.journey_clock != null else PROGRESS.recorded(String(level.world_save_path))
    var bosses := 0
    for region_data in data.get("regions", {}).values():
        if region_data is Dictionary and bool(region_data.get("boss_defeated", false)):
            bosses += 1
    return {
        "completion": pct,
        "seconds": secs,
        "clock": PROGRESS.clock_text(secs),
        "bosses": mini(bosses, 6),
    }


func _populate_summary_panel(level: Node) -> void:
    _last_summary_data = journey_summary_data()
    if _last_summary_data.is_empty():
        summary_panel.visible = false
        return
    summary_completion_value.text = "%d%%" % int(_last_summary_data.completion)
    summary_clock_value.text = String(_last_summary_data.clock)
    summary_bosses_value.text = "%d / 6" % int(_last_summary_data.bosses)
    summary_panel.visible = true
    if revisit_mode:
        revisit_hint_label.text = "当前为异途瞻仰，本档首次通关正典结局与六城余韵保持不变。"
        revisit_hint_label.visible = true
    elif is_instance_valid(level) and level.world_narrative != null:
        var chosen := String(level.world_narrative.restored_ending_flags(level.story_flags).get("ending_chosen", ""))
        var alternates := ENDING_GATES.eligible_alternate_endings(level, chosen)
        if not alternates.is_empty():
            revisit_hint_label.text = "同档留于无声王座时，仍可走向其余已应冠门再次瞻仰（不改写正典记录）。"
            revisit_hint_label.visible = true
        else:
            revisit_hint_label.visible = false
    else:
        revisit_hint_label.visible = false


func _show_page() -> void:
    if pages.is_empty():
        hide()
        return
    var level = host_ref.get_ref() if host_ref != null else null
    var scene: Dictionary = pages[page]
    title = "尾声 · %s（%d / %d）" % [String(scene.title), page + 1, pages.size()]
    theater_heading.text = "尾声 · %s" % String(scene.title)
    theater_meta.text = ("异途瞻仰 · 第 %d / %d 幕" % [page + 1, pages.size()]) if revisit_mode else ("终幕手札 · 第 %d / %d 幕" % [page + 1, pages.size()])
    var body := String(scene.text) + "\n\n巡礼者 · " + String(scene.response)
    var is_last := page + 1 >= pages.size()
    reader.visible = true
    reader.text = body
    reader.scroll_to_line(0)
    if MOTION.enabled:
        _page_fade_timer = PAGE_FADE_SECONDS
        reader.self_modulate.a = 0.0
    else:
        _page_fade_timer = 0.0
        reader.self_modulate.a = 1.0
    credits_scroll.visible = false
    if is_last:
        _populate_summary_panel(level)
    else:
        summary_panel.visible = false
    get_ok_button().disabled = false
    get_ok_button().text = "下一幕" if not is_last else "回到六城"
    get_cancel_button().text = "回到六城"
    var cancel_had_focus := get_cancel_button().has_focus()
    get_cancel_button().visible = not is_last
    if is_last and cancel_had_focus:
        get_ok_button().grab_focus()
    if is_instance_valid(credits_button):
        credits_button.visible = is_last
    if is_instance_valid(back_epilogue_button):
        back_epilogue_button.visible = false
    if is_instance_valid(licenses_button):
        licenses_button.visible = false
    _apply_theater_visuals()


func _add_credit_line(text_value: String, font_size: int, color_value: Color) -> void:
    var label := Label.new()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color_value)
    credits_content.add_child(label)
    label.text = text_value


func _build_credits_roll(level: Node) -> void:
    for child in credits_content.get_children():
        child.queue_free()
    var top_pad := Control.new()
    top_pad.custom_minimum_size = Vector2(0, 32)
    credits_content.add_child(top_pad)
    _add_credit_line("绯线巡礼", TYPE.BANNER, ENDING_TINTS.get(ending, GOLD))
    _add_credit_line("Crimson Thread Pilgrimage", TYPE.CAPTION, MUTED)
    if not _last_summary_data.is_empty():
        _add_credit_line("巡礼完成度 %d%%  ·  用时 %s  ·  守门者 %d / 6" % [
            int(_last_summary_data.completion),
            String(_last_summary_data.clock),
            int(_last_summary_data.bosses)
        ], TYPE.BODY, IVORY)
    _add_credit_line("巡礼编纂与世界构建", TYPE.TITLE, GOLD)
    _add_credit_line("六城叙事、手札铭文与三结局余韵", TYPE.BODY, IVORY)
    _add_credit_line("动作战斗与手绘美术", TYPE.TITLE, GOLD)
    _add_credit_line("绯线机动体系、钟龛生态与首领乐章演出", TYPE.BODY, IVORY)
    _add_credit_line("声景混音与无障碍阅读", TYPE.TITLE, GOLD)
    _add_credit_line("自适应声场、手柄焦点桥接与动态阅读字号", TYPE.BODY, IVORY)
    var catalog := CREDITS_CATALOG.new()
    if catalog.load_catalog() and not catalog.entries.is_empty():
        _add_credit_line("随包致谢与开源来源", TYPE.TITLE, GOLD)
        for group_name in catalog.groups():
            if group_name == "全部":
                continue
            var rows := catalog.select("", group_name)
            if rows.is_empty():
                continue
            _add_credit_line(group_name, TYPE.ACTION, GOLD)
            for row in rows:
                _add_credit_line("%s\n%s" % [String(row.title), String(row.source)], TYPE.CAPTION, MUTED)
    _add_credit_line("感谢你走完六城沉默之路。", TYPE.SECTION, IVORY)
    var tail_pad := Control.new()
    tail_pad.custom_minimum_size = Vector2(0, 48)
    credits_content.add_child(tail_pad)
    if is_instance_valid(level) and level.world_narrative != null:
        var ending_title := String(level.world_narrative.evaluate_ending(ending, level.inventory_counts, level.story_flags).get("title", ""))
        if not ending_title.is_empty():
            theater_meta.text = "终曲致谢 · %s · 滚轮或摇杆可自由翻阅" % ending_title


func _show_credits_roll(level: Node) -> void:
    phase = "credits_roll"
    title = "终曲致谢 · 绯线巡礼"
    theater_heading.text = "终曲致谢 · 绯线巡礼"
    theater_meta.text = "终曲致谢 · 滚轮或摇杆可自由翻阅"
    _build_credits_roll(level)
    reader.visible = false
    summary_panel.visible = false
    credits_scroll.visible = true
    _credits_scroll_pos = 0.0
    credits_scroll.scroll_vertical = 0
    get_ok_button().disabled = false
    get_ok_button().text = "跳过致谢"
    get_cancel_button().visible = false
    if is_instance_valid(credits_button):
        credits_button.visible = false
    if is_instance_valid(back_epilogue_button):
        back_epilogue_button.visible = true
    if is_instance_valid(licenses_button):
        licenses_button.visible = true
    _apply_theater_visuals()
    get_ok_button().grab_focus()


func _open_full_licenses() -> void:
    var level = host_ref.get_ref() if host_ref != null else null
    hide()
    if not is_instance_valid(level) or level.ui_shell == null:
        return
    level._toggle_audio_settings()
    var reader_desk: Node = level.ui_shell.get_node_or_null("CreditsReader")
    if reader_desk != null and reader_desk.has_method("open"):
        reader_desk.call_deferred("open")


func _custom_action(action: StringName) -> void:
    var key := String(action)
    var level = host_ref.get_ref() if host_ref != null else null
    if key == "credits":
        _show_credits_roll(level)
    elif key == "back_epilogue":
        phase = "epilogue"
        page = maxi(0, pages.size() - 1)
        _show_page()
        get_ok_button().grab_focus()
    elif key == "licenses":
        _open_full_licenses()


func _confirm() -> void:
    var level = host_ref.get_ref() if host_ref != null else null
    if not is_instance_valid(level) or level.active_overlay != "ending_story":
        hide()
        return
    if phase == "credits_roll":
        hide()
        return
    if phase == "epilogue":
        if page + 1 >= pages.size():
            hide()
        else:
            page += 1
            _show_page()
        return
    var gate = gate_ref.get_ref() if gate_ref != null else null
    if not is_instance_valid(gate) or gate.is_queued_for_deletion() or not LEVEL_HOST.owns(level, gate) or String(gate.get_meta("ending", "")) != ending or String(level.config.get("id", "")) != region or level.world_loading or level.chapter_transitioning or level.player == null or level.player.hp <= 0 or level.player.global_position.distance_to(gate.global_position) > level.INTERACTION_REACH:
        hide()
        return
    if revisit_mode:
        var revisit := ENDING_GATES.can_revisit_alternate_ending(level, ending)
        if not bool(revisit.get("eligible", false)):
            hide()
            return
        if level.audio_director != null and level.audio_director.has_method("play_stinger"):
            level.audio_director.play_stinger(ending)
        _show_epilogue(level)
        return
    var fresh := _quote(level)
    if String(fresh.fingerprint) != fingerprint or not bool(fresh.get("available", false)):
        _show_preview(level, "证词或世界状态已变化，请重新核对。")
        get_cancel_button().grab_focus()
        return
    # Reuse the production transaction, including rollback on failed writes.
    level.active_overlay = ""
    level._activate_ending_gate(gate)
    level.active_overlay = "ending_story"
    level._sync_ui_input_lock()
    if String(level.story_flags.get("ending_chosen", "")) == ending:
        _show_epilogue(level)
    else:
        _show_preview(level, "归途记录未写入，选择尚未生效。可以重试或取消。")


func _visibility_changed() -> void:
    if is_instance_valid(backdrop_layer):
        backdrop_layer.visible = visible
    if visible:
        _apply_theater_visuals()
        return
    _page_fade_timer = 0.0
    var level = host_ref.get_ref() if host_ref != null else null
    if is_instance_valid(level) and level.active_overlay == "ending_story":
        level.active_overlay = ""
        level._sync_ui_input_lock()
