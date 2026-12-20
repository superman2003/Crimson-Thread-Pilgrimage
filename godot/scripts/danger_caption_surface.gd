extends RefCounted
## Region-owned presentation. No enemies, world state or input are retained.
## Self-contained (zero external preloads) so isolated danger-caption contracts run cleanly.
const TITLE_MENU_ART_PATH := "res://scripts/ui_title_menu_art.gd"
var panel: PanelContainer
var labels: Array[Label]=[]
var style: StyleBoxFlat
var trim: DangerHeraldicTrim
var font_size := -1
var contrast: Variant=null

func clear() -> void:
    if is_instance_valid(panel):
        panel.hide()
        if panel.get_parent()!=null:panel.get_parent().remove_child(panel)
        panel.queue_free()
    panel=null;labels=[];style=null;trim=null;font_size=-1;contrast=null

func install(host: Control) -> Dictionary:
    if not is_instance_valid(host) or host.is_queued_for_deletion():clear();return {}
    if is_instance_valid(panel) and not panel.is_queued_for_deletion() and panel.get_parent()==host:return {"panel":panel,"labels":labels}
    clear()
    panel=PanelContainer.new();panel.name="DangerCaptionPanel";panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;panel.z_index=100
    panel.theme=host.theme;panel.position=Vector2(430,88);panel.size=Vector2(420,0);host.add_child(panel)
    trim=DangerHeraldicTrim.new();trim.name="DangerHeraldicTrim";trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
    trim.size_flags_horizontal=Control.SIZE_EXPAND_FILL;trim.size_flags_vertical=Control.SIZE_EXPAND_FILL
    panel.add_child(trim)
    var column:=VBoxContainer.new();column.mouse_filter=Control.MOUSE_FILTER_IGNORE;panel.add_child(column)
    for unused in 3:
        var label:=Label.new();label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.custom_minimum_size.x=410
        label.mouse_filter=Control.MOUSE_FILTER_IGNORE;column.add_child(label);labels.append(label)
    panel.hide()
    return {"panel":panel,"labels":labels}

func hide() -> void:
    if is_instance_valid(panel):panel.hide()
    for label in labels:
        if is_instance_valid(label):label.text="";label.hide()

func apply(preferences: Dictionary) -> void:
    if not is_instance_valid(panel) or panel.is_queued_for_deletion():return
    var next_contrast: bool=preferences.get("danger_caption_contrast",true)==true
    if style==null:
        style=StyleBoxFlat.new()
        style.content_margin_top=7;style.content_margin_bottom=7
        style.content_margin_left=10;style.content_margin_right=10
        style.border_width_top=2;style.border_width_bottom=2
        style.border_width_left=1;style.border_width_right=1
        style.corner_radius_top_left=3;style.corner_radius_top_right=3
        style.corner_radius_bottom_left=3;style.corner_radius_bottom_right=3
        style.shadow_offset=Vector2(0,2)
        panel.add_theme_stylebox_override("panel",style)
    if contrast!=next_contrast:
        contrast=next_contrast
        style.bg_color=Color(0.035,0.024,0.038,0.95 if next_contrast else 0.72)
        style.border_color=Color(0.76,0.28,0.22,0.94) if next_contrast else Color(0.62,0.30,0.24,0.68)
        style.shadow_color=Color(0.01,0.008,0.014,0.62) if next_contrast else Color(0.01,0.008,0.014,0.32)
        style.shadow_size=4 if next_contrast else 2
        if is_instance_valid(trim):
            trim.set_high_contrast(next_contrast)
    var next_size:=clampi(int(preferences.get("subtitle_size",21)),17,26)
    if font_size!=next_size:
        font_size=next_size
        for label in labels:
            if is_instance_valid(label):label.add_theme_font_size_override("font_size",font_size)


class DangerHeraldicTrim extends Control:
    const VELVET_HIGH := Color(0.055, 0.032, 0.052, 0.34)
    const VELVET_SOFT := Color(0.045, 0.028, 0.045, 0.16)
    const CRIMSON_RULE_HIGH := Color(0.84, 0.31, 0.24, 0.92)
    const CRIMSON_RULE_SOFT := Color(0.74, 0.32, 0.25, 0.60)
    const COPPER_RULE_HIGH := Color(0.86, 0.64, 0.36, 0.80)
    const COPPER_RULE_SOFT := Color(0.76, 0.56, 0.32, 0.50)
    const GILDED_NEEDLE_HIGH := Color(0.96, 0.80, 0.48, 0.94)
    const GILDED_NEEDLE_SOFT := Color(0.88, 0.72, 0.42, 0.62)

    var high_contrast := true
    var last_draw_used_art := false
    var _art_present := -1
    var _last_primitive_count := 0
    var _diamond := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
    var _chevron := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        focus_mode = Control.FOCUS_NONE

    func _art() -> Variant:
        if _art_present == -1:
            _art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
        if _art_present == 0:
            return null
        return load(TITLE_MENU_ART_PATH)

    func set_high_contrast(enabled: bool) -> void:
        if high_contrast == enabled:
            return
        high_contrast = enabled
        queue_redraw()

    func _draw_rivet(center: Vector2, rx: float, ry: float, col: Color) -> void:
        _diamond[0] = Vector2(center.x, center.y - ry)
        _diamond[1] = Vector2(center.x + rx, center.y)
        _diamond[2] = Vector2(center.x, center.y + ry)
        _diamond[3] = Vector2(center.x - rx, center.y)
        draw_colored_polygon(_diamond, col)
        _last_primitive_count += 1

    func _draw() -> void:
        _last_primitive_count = 0
        if size.x < 24.0 or size.y < 12.0:
            return
        var w := size.x
        var h := size.y
        var cy := h * 0.5
        var veil := VELVET_HIGH if high_contrast else VELVET_SOFT
        var crimson := CRIMSON_RULE_HIGH if high_contrast else CRIMSON_RULE_SOFT
        var copper := COPPER_RULE_HIGH if high_contrast else COPPER_RULE_SOFT
        var gilded := GILDED_NEEDLE_HIGH if high_contrast else GILDED_NEEDLE_SOFT

        # C-012 hand-drawn forged thorny danger warning banner (or procedural heraldic trim fallback).
        var art: Variant = _art()
        if art != null:
            var tint := Color(1.0, 0.98, 0.98, 0.95) if high_contrast else Color(0.92, 0.90, 0.92, 0.68)
            var drawn: int = int(art.draw_danger_warning_banner(self, Rect2(-16.0, -10.0, w + 32.0, h + 20.0), tint))
            if drawn > 0:
                last_draw_used_art = true
                _last_primitive_count += drawn
                var rule_inset := minf(28.0, w * 0.14)
                draw_line(Vector2(rule_inset, 2.0), Vector2(w - rule_inset, 2.0), Color(gilded.r, gilded.g, gilded.b, gilded.a * 0.45), 1.0, false)
                draw_line(Vector2(rule_inset, h - 2.0), Vector2(w - rule_inset, h - 2.0), Color(gilded.r, gilded.g, gilded.b, gilded.a * 0.45), 1.0, false)
                _last_primitive_count += 2
                return
        last_draw_used_art = false

        # Obsidian-velvet inner framing wash.
        draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), veil, true)
        _last_primitive_count += 1

        # Top & bottom forged crimson-copper double-rule warning hairlines with center diamond finials.
        var inset_x := minf(16.0, w * 0.08)
        var inner_x := minf(24.0, w * 0.12)
        draw_line(Vector2(inset_x, 1.0), Vector2(w - inset_x, 1.0), crimson, 1.5, false)
        draw_line(Vector2(inner_x, 3.5), Vector2(w - inner_x, 3.5), copper, 1.0, false)
        draw_line(Vector2(inset_x, h - 1.0), Vector2(w - inset_x, h - 1.0), crimson, 1.5, false)
        draw_line(Vector2(inner_x, h - 3.5), Vector2(w - inner_x, h - 3.5), copper, 1.0, false)
        _last_primitive_count += 4
        _draw_rivet(Vector2(w * 0.5, 2.2), 4.5, 2.0, gilded)
        _draw_rivet(Vector2(w * 0.5, h - 2.2), 4.5, 2.0, gilded)

        # Left & right inward-pointing lancet warning chevrons.
        var chev_h := minf(8.5, maxf(4.0, h * 0.28))
        for side: float in [-1.0, 1.0]:
            var edge_x := 4.5 if side < 0.0 else w - 4.5
            var tip_x := edge_x - side * 7.0
            _chevron[0] = Vector2(edge_x, cy - chev_h)
            _chevron[1] = Vector2(tip_x, cy)
            _chevron[2] = Vector2(edge_x, cy + chev_h)
            draw_polyline(_chevron, crimson, 1.8, false)
            _chevron[0] = Vector2(edge_x - side * 3.0, cy - chev_h * 0.62)
            _chevron[1] = Vector2(tip_x - side * 2.6, cy)
            _chevron[2] = Vector2(edge_x - side * 3.0, cy + chev_h * 0.62)
            draw_polyline(_chevron, gilded, 1.2, false)
            _last_primitive_count += 2
            _draw_rivet(Vector2(edge_x - side * 0.5, cy), 2.1, 2.1, copper)
