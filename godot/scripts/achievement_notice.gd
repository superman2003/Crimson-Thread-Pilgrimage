extends CanvasLayer
## Short banner for a newly earned achievement. It has its own label so the
## game's toast line, which tests and players read for other news, is untouched.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const DESK_ART_PATH := "res://scripts/ui_sanctum_desk_art.gd"
const SECONDS := 4.0
const INTRO_SECONDS := 0.28
const FADE_OUT_SECONDS := 0.45
const SLIDE_DISTANCE := 12.0
const LABEL_REST_RIGHT := -34.0
const LABEL_MAX_WIDTH := 376.0
const LABEL_TOP := 150.0
const SEAL_RESERVE := 58.0
const PLAQUE_PAD_RIGHT := 18.0
const PLAQUE_PAD_Y := 12.0

const PAL_OBSIDIAN := Color("091317")
const PAL_SLATE := Color("142228")
const PAL_VELVET := Color("05090d")
const PAL_BRASS := Color("c59c5b")
const PAL_BRASS_DARK := Color("564023")
const PAL_GOLD := Color("bca07a")
const PAL_GOLD_LIGHT := Color("ebd19b")
const PAL_COPPER := Color("b29168")
const PAL_BONE := Color("efe1c4")
const PAL_THREAD := Color("c85450")
const PAL_CRIMSON_DARK := Color("691e23")
const PAL_CRIMSON_SHADOW := Color("3b1116")
const PAL_SILK_GLINT := Color("f3c2b0")
const PAL_INK := Color("071014")
const PAL_ART_WHITE := Color(1.0, 1.0, 1.0, 1.0)

static var _desk_art_present := -1

static func _desk_art() -> Variant:
    if _desk_art_present == -1:
        _desk_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
    if _desk_art_present == 0:
        return null
    return load(DESK_ART_PATH)

var plaque: Control
var label: Label
var left := 0.0
var presentation_serial := 0
var intro_elapsed := INTRO_SECONDS
var slide_offset := 0.0
var glint_progress := 1.0
var _last_layout_sig := ""

static func _decorative_motion_enabled() -> bool:
    if ResourceLoader.exists("res://scripts/decorative_motion.gd", "Script"):
        var motion_script: Variant = load("res://scripts/decorative_motion.gd")
        if motion_script is Script:
            var enabled_val: Variant = motion_script.get("enabled")
            if enabled_val is bool:
                return enabled_val
    return true

class AchievementPlaque extends Control:
    var glint_progress := 1.0
    var used_hand_drawn_art := false
    static var _plaque_art_present := -1

    static func _plaque_art() -> Variant:
        if _plaque_art_present == -1:
            _plaque_art_present = 1 if ResourceLoader.exists(DESK_ART_PATH) else 0
        if _plaque_art_present == 0:
            return null
        return load(DESK_ART_PATH)

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        focus_mode = Control.FOCUS_NONE
        resized.connect(queue_redraw)

    func _chamfer_poly(rect: Rect2, cut: float) -> PackedVector2Array:
        var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.44)
        var x0 := rect.position.x
        var y0 := rect.position.y
        var x1 := rect.end.x
        var y1 := rect.end.y
        return PackedVector2Array([
            Vector2(x0 + c, y0), Vector2(x1 - c, y0),
            Vector2(x1, y0 + c), Vector2(x1, y1 - c),
            Vector2(x1 - c, y1), Vector2(x0 + c, y1),
            Vector2(x0, y1 - c), Vector2(x0, y0 + c),
        ])

    func _closed(poly: PackedVector2Array) -> PackedVector2Array:
        var out := PackedVector2Array(poly)
        if not poly.is_empty():
            out.append(poly[0])
        return out

    func _draw_glint_sweep(cut: float) -> void:
        if glint_progress <= 0.01 or glint_progress >= 0.99:
            return
        var sweep_alpha := sin(glint_progress * PI) * 0.24
        var sweep_x := lerpf(cut, size.x - cut, glint_progress)
        var band_w := minf(44.0, size.x * 0.18)
        var x_a := clampf(sweep_x - band_w * 0.5, 4.0, size.x - 4.0)
        var x_b := clampf(sweep_x + band_w * 0.5, 4.0, size.x - 4.0)
        var x_c := clampf(x_b - 12.0, 4.0, size.x - 4.0)
        var x_d := clampf(x_a - 12.0, 4.0, size.x - 4.0)
        var glint_poly := PackedVector2Array([
            Vector2(x_a, 4.0), Vector2(x_b, 4.0),
            Vector2(x_c, size.y - 4.0), Vector2(x_d, size.y - 4.0),
        ])
        draw_colored_polygon(glint_poly, Color(PAL_GOLD_LIGHT, sweep_alpha))
        draw_line(Vector2(lerpf(x_a, x_b, 0.5), 4.0), Vector2(lerpf(x_d, x_c, 0.5), size.y - 4.0), Color(PAL_BONE, sweep_alpha * 1.35), 1.2, false)

    func _draw_wax_needle_seal(center: Vector2, radius: float) -> void:
        # Twin tucked crimson ribbon tails emerging beneath the wax medallion.
        var tail_l := PackedVector2Array([
            center + Vector2(-radius * 0.45, radius * 0.35),
            center + Vector2(-radius * 0.88, radius * 1.18),
            center + Vector2(-radius * 0.42, radius * 1.00),
            center + Vector2(-radius * 0.16, radius * 1.24),
            center + Vector2(-radius * 0.04, radius * 0.55),
        ])
        var tail_r := PackedVector2Array([
            center + Vector2(radius * 0.45, radius * 0.35),
            center + Vector2(radius * 0.88, radius * 1.16),
            center + Vector2(radius * 0.42, radius * 0.98),
            center + Vector2(radius * 0.16, radius * 1.22),
            center + Vector2(radius * 0.04, radius * 0.55),
        ])
        draw_colored_polygon(tail_l, Color(PAL_CRIMSON_DARK, 0.92))
        draw_colored_polygon(tail_r, Color(PAL_CRIMSON_DARK, 0.92))
        draw_polyline(_closed(tail_l), Color(PAL_BRASS, 0.55), 0.75, false)
        draw_polyline(_closed(tail_r), Color(PAL_BRASS, 0.55), 0.75, false)
        # Drop shadow under wax seal.
        draw_circle(center + Vector2(0.8, 1.5), radius + 1.8, Color(PAL_VELVET, 0.72))
        # Scalloped 12-lobe organic crimson wax rim.
        var wax_pts := PackedVector2Array()
        var steps := 36
        for i in steps:
            var a := (float(i) / float(steps)) * TAU
            var r := radius * (0.94 + 0.08 * sin(a * 12.0))
            wax_pts.append(center + Vector2(cos(a), sin(a)) * r)
        draw_colored_polygon(wax_pts, PAL_CRIMSON_DARK)
        draw_polyline(_closed(wax_pts), Color(PAL_CRIMSON_SHADOW, 0.92), 1.1, false)
        # Raised embossed wax medallion body & recessed antique-gold ring.
        draw_circle(center, radius * 0.82, PAL_THREAD)
        draw_arc(center, radius * 0.82, -PI * 0.85, -PI * 0.15, 14, Color(PAL_SILK_GLINT, 0.65), 1.2, false)
        draw_arc(center, radius * 0.72, 0.0, TAU, 24, PAL_CRIMSON_SHADOW, 1.4, false)
        draw_arc(center, radius * 0.64, 0.0, TAU, 24, PAL_BRASS, 1.15, false)
        draw_arc(center, radius * 0.55, 0.0, TAU, 20, Color(PAL_GOLD_LIGHT, 0.72), 0.75, false)
        # Embossed forged bone-needle & gold silk thread emblem inside seal.
        var tip := center + Vector2(radius * 0.44, -radius * 0.44)
        var tail := center + Vector2(-radius * 0.40, radius * 0.40)
        var perp := Vector2(0.707, 0.707) * (radius * 0.11)
        var needle := PackedVector2Array([
            tip,
            center.lerp(tail, 0.35) + perp,
            tail,
            center.lerp(tail, 0.35) - perp,
        ])
        draw_colored_polygon(needle, PAL_BONE)
        draw_line(tip, tail, PAL_GOLD_LIGHT, 0.9, false)
        draw_arc(tail.lerp(center, 0.28), radius * 0.11, 0.0, TAU, 10, PAL_GOLD_LIGHT, 0.9, false)
        # S-curve gold silk thread weaving through the needle.
        var silk := PackedVector2Array([
            center + Vector2(-radius * 0.44, -radius * 0.08),
            center + Vector2(-radius * 0.14, -radius * 0.24),
            center + Vector2(radius * 0.16, radius * 0.22),
            center + Vector2(radius * 0.42, radius * 0.08),
        ])
        draw_polyline(silk, PAL_GOLD_LIGHT, 1.15, false)

    func _draw() -> void:
        if size.x <= 20.0 or size.y <= 16.0:
            used_hand_drawn_art = false
            return
        var outer := Rect2(Vector2.ZERO, size)
        var cut := minf(10.0, size.y * 0.22)
        var art: Variant = _plaque_art()
        var sheet: Texture2D = art.achievement_sheet() as Texture2D if art != null else null
        if sheet != null:
            used_hand_drawn_art = true
            var shadow := _chamfer_poly(outer.grow(2.0), cut + 1.5)
            draw_colored_polygon(shadow, Color(PAL_VELVET, 0.58))
            var body := _chamfer_poly(outer.grow(-2.0), maxf(4.0, cut - 2.0))
            draw_colored_polygon(body, Color(PAL_OBSIDIAN, 0.88))
            var banner_src: Rect2 = art.ACHIEVEMENT_RECTS["banner"] as Rect2
            var dst_l := clampf(SEAL_RESERVE + 4.0, 42.0, size.x * 0.36)
            var dst_r := clampf(size.y * 0.58, 20.0, size.x * 0.20)
            art.draw_three_patch_h(self, sheet, banner_src, outer, 113.0, 68.0, dst_l, dst_r, PAL_ART_WHITE)
            var earned_src: Rect2 = art.ACHIEVEMENT_RECTS["earned"] as Rect2
            var seal_d := clampf(minf(size.y * 0.78, dst_l * 0.72), 20.0, 42.0)
            var seal_box := Rect2(Vector2(dst_l * 0.44 - seal_d * 0.5, size.y * 0.5 - seal_d * 0.5), Vector2(seal_d, seal_d))
            art.draw_slice_fit(self, sheet, earned_src, seal_box, PAL_ART_WHITE)
            _draw_glint_sweep(cut)
            return

        used_hand_drawn_art = false
        # Soft drop shadow behind plaque.
        var shadow := _chamfer_poly(outer.grow(2.5), cut + 1.5)
        draw_colored_polygon(shadow, Color(PAL_VELVET, 0.62))
        # Chamfered dark-obsidian body.
        var body := _chamfer_poly(outer, cut)
        draw_colored_polygon(body, Color(PAL_OBSIDIAN, 0.94))
        # Warm inner slate recessed bevel tablet.
        var inner := outer.grow(-4.0)
        var inner_poly := _chamfer_poly(inner, maxf(3.0, cut - 3.0))
        draw_colored_polygon(inner_poly, Color(PAL_SLATE, 0.78))
        # Antique-brass double-rimmed border + specular catch-light.
        draw_polyline(_closed(body), PAL_BRASS, 1.65, false)
        draw_line(body[0], body[1], Color(PAL_GOLD_LIGHT, 0.85), 1.0, false)
        draw_line(body[4], body[5], Color(PAL_BRASS_DARK, 0.92), 1.35, false)
        draw_polyline(_closed(inner_poly), Color(PAL_COPPER, 0.72), 0.95, false)
        # Corner diamond rivets on the right edge and brass divider separating the wax seal.
        var divider_x := minf(SEAL_RESERVE - 6.0, size.x * 0.36)
        if size.x > SEAL_RESERVE + 24.0:
            draw_line(Vector2(divider_x, 9.0), Vector2(divider_x, size.y - 9.0), Color(PAL_BRASS, 0.42), 0.9, false)
            var mid_d := Vector2(divider_x, size.y * 0.5)
            draw_colored_polygon(PackedVector2Array([
                mid_d + Vector2(0.0, -3.0), mid_d + Vector2(2.2, 0.0),
                mid_d + Vector2(0.0, 3.0), mid_d + Vector2(-2.2, 0.0),
            ]), PAL_BRASS)
        for rx in [size.x - 9.0]:
            for ry in [9.0, size.y - 9.0]:
                draw_circle(Vector2(rx, ry), 1.5, PAL_BRASS)
                draw_circle(Vector2(rx - 0.4, ry - 0.4), 0.6, PAL_GOLD_LIGHT)
        # Subtle gilded specular glint sweep during presentation intro.
        _draw_glint_sweep(cut)
        # Embossed crimson-and-gold Wax Needle-Seal Medallion on the left flank.
        var seal_r := clampf(minf(size.y * 0.34, 17.5), 10.0, 17.5)
        var seal_center := Vector2(minf(28.0, size.x * 0.22), size.y * 0.5)
        _draw_wax_needle_seal(seal_center, seal_r)

static func show_on(host: Node, names: Array) -> void:
    if names.is_empty() or not is_instance_valid(host) or not host.is_inside_tree():return
    var notice:=host.get_node_or_null("AchievementNotice")
    if notice==null:
        notice=new();notice.name="AchievementNotice";notice.layer=55;host.add_child(notice)
    notice.present(names)

func _ready() -> void:
    plaque = AchievementPlaque.new()
    plaque.name = "AchievementPlaque"
    plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
    plaque.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    add_child(plaque)
    label=Label.new();label.name="Text";label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    # Wrap localized batches so their minimum width cannot push past the right edge.
    label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    label.offset_left=LABEL_REST_RIGHT - LABEL_MAX_WIDTH
    label.offset_right=LABEL_REST_RIGHT
    label.offset_top=LABEL_TOP
    label.offset_bottom=LABEL_TOP + 28.0
    label.add_theme_font_size_override("font_size",TYPE.TITLE)
    label.add_theme_color_override("font_color",PAL_BONE)
    label.add_theme_color_override("font_shadow_color",PAL_INK)
    label.add_theme_constant_override("shadow_offset_y",1)
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(label)

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(label):
        _last_layout_sig = ""
        _layout_plaque()

func _layout_plaque() -> void:
    if not is_instance_valid(label) or not is_instance_valid(plaque):
        return
    var vp := get_viewport()
    var vp_w := vp.get_visible_rect().size.x if vp != null else 1280.0
    var max_w := LABEL_MAX_WIDTH
    if vp_w >= 140.0:
        max_w = minf(LABEL_MAX_WIDTH, maxf(120.0, vp_w - SEAL_RESERVE - PLAQUE_PAD_RIGHT - 28.0))
    var right_offset := LABEL_REST_RIGHT + slide_offset
    var sig := "%s|%.1f|%.1f|%.2f" % [label.atr(label.text), vp_w, max_w, slide_offset]
    if sig == _last_layout_sig:
        return
    _last_layout_sig = sig
    label.offset_right = right_offset
    label.offset_left = right_offset - max_w
    var displayed := label.atr(label.text)
    var font := label.get_theme_font("font")
    var font_size := label.get_theme_font_size("font_size")
    var line_h := maxf(float(label.get_line_height()), float(font_size) + 6.0)
    var text_w := max_w
    var text_h := 28.0
    if font != null and not displayed.is_empty():
        var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND | TextServer.BREAK_ADAPTIVE
        var measured := font.get_multiline_string_size(displayed, HORIZONTAL_ALIGNMENT_RIGHT, max_w, font_size, -1, flags)
        var multi := measured.y > line_h * 1.35 or label.get_line_count() > 1
        var cushion := 12.0 if multi else 10.0
        text_w = clampf(ceilf(measured.x) + cushion, 88.0, max_w)
        var lines := maxi(1, label.get_line_count())
        text_h = maxf(28.0, maxf(ceilf(measured.y), float(lines) * line_h))
    label.offset_left = right_offset - text_w
    label.offset_top = LABEL_TOP
    label.offset_bottom = LABEL_TOP + text_h
    plaque.offset_right = right_offset + PLAQUE_PAD_RIGHT
    plaque.offset_left = label.offset_left - SEAL_RESERVE
    plaque.offset_top = label.offset_top - PLAQUE_PAD_Y
    plaque.offset_bottom = label.offset_bottom + PLAQUE_PAD_Y
    plaque.queue_redraw()

func _apply_visuals() -> void:
    var intro_alpha := 1.0
    if intro_elapsed < INTRO_SECONDS:
        intro_alpha = clampf(0.35 + 0.65 * (intro_elapsed / INTRO_SECONDS), 0.35, 1.0)
    var fade_alpha := clampf(left / FADE_OUT_SECONDS, 0.0, 1.0)
    var alpha := minf(intro_alpha, fade_alpha)
    if is_instance_valid(label):
        label.modulate.a = alpha
    if is_instance_valid(plaque):
        plaque.modulate.a = alpha
        var prev_glint := float(plaque.get("glint_progress"))
        if absf(prev_glint - glint_progress) > 0.001:
            plaque.set("glint_progress", glint_progress)
            plaque.queue_redraw()
    _layout_plaque()

func present(names: Array) -> void:
    presentation_serial += 1
    label.text="成就 · "+" · ".join(names)
    left=SECONDS
    _last_layout_sig = ""
    if _decorative_motion_enabled():
        intro_elapsed = 0.0
        slide_offset = SLIDE_DISTANCE
        glint_progress = 0.0
    else:
        intro_elapsed = INTRO_SECONDS
        slide_offset = 0.0
        glint_progress = 1.0
    _apply_visuals()
    call_deferred("_layout_plaque")
    set_process(true)

func _process(delta: float) -> void:
    var step_dt := maxf(0.0, delta)
    left -= step_dt
    var motion_on := _decorative_motion_enabled()
    if not motion_on:
        var was_moving := intro_elapsed < INTRO_SECONDS or absf(slide_offset) > 0.01 or glint_progress < 0.99
        intro_elapsed = INTRO_SECONDS
        slide_offset = 0.0
        glint_progress = 1.0
        if was_moving:
            _last_layout_sig = ""
    elif intro_elapsed < INTRO_SECONDS:
        intro_elapsed = minf(INTRO_SECONDS, intro_elapsed + minf(step_dt, 0.1))
        var t := clampf(intro_elapsed / INTRO_SECONDS, 0.0, 1.0)
        var eased := 1.0 - pow(1.0 - t, 3.0)
        slide_offset = (1.0 - eased) * SLIDE_DISTANCE
        glint_progress = t
    else:
        slide_offset = 0.0
        glint_progress = 1.0
    _apply_visuals()
    if left <= 0.0:
        queue_free()
