extends CanvasLayer
## System pause menu opened by Escape during active exploration or from UI
## shortcuts. Pauses the SceneTree without toggling `ui_input_locked`, so an
## active heal channel freezes cleanly instead of cancelling and wasting energy.
const TYPE := preload("res://scripts/ui_type_scale.gd")
const SPACING := preload("res://scripts/ui_spacing_scale.gd")
const PROMPT_BINDINGS := preload("res://scripts/input_prompt_bindings.gd")
const TITLE_CARD := preload("res://scripts/title_card.gd")
const ACHIEVEMENT_NOTICE := preload("res://scripts/achievement_notice.gd")
const TITLE_MENU_ART_PATH := "res://scripts/ui_title_menu_art.gd"
const CLOSE_OWNER_NAME := "PilgrimageApplicationClose"
const NODE_NAME := "PauseMenu"
const PAL_OBSIDIAN := Color("091317")
const PAL_SLATE := Color("121f24")
const PAL_SLATE_TOP := Color("1a2a32")
const PAL_VELVET := Color("05090d")
const PAL_COLD_IRON := Color("768690")
const PAL_IRON_DARK := Color("243239")
const PAL_SILVER_EDGE := Color("ccd7dd")
const PAL_BRASS := Color("c59c5b")
const PAL_BRASS_DARK := Color("564023")
const PAL_GOLD := Color("bca07a")
const PAL_COPPER := Color("b29168")
const PAL_BONE := Color("e8d7b8")
const PAL_IVORY := Color("efe5d1")
const PAL_MUTED := Color("9aa6a2")
const PAL_THREAD := Color("c85450")
const PAL_CRIMSON_DARK := Color("581c22")
const PAL_BTN_NORMAL := Color("0f1b20")
const PAL_BTN_HOVER := Color("1e1b20")
const PAL_BTN_PRESSED := Color("2a1a1d")
const PAL_BTN_BORDER := Color("5d6a70")
static var closed_frame := -1
static var closed_physics_frame := -1
signal closed(action: String)
var level: Node
var buttons: Dictionary = {}
var audio_sliders: Dictionary = {}
var status_label: Label
var pending_discard_action := ""
var kept_audio_mode := Node.PROCESS_MODE_INHERIT
var kept_bgm_mode := Node.PROCESS_MODE_INHERIT
var holding_pause := false
var opened_frame := -1
var velvet_backdrop: Control
var panel_chrome: Control
var focus_cursor: Control

class PauseVelvetBackdrop extends Control:
    var panel_ref: WeakRef

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        focus_mode = Control.FOCUS_NONE
        process_mode = Node.PROCESS_MODE_ALWAYS
        resized.connect(queue_redraw)

    func _draw() -> void:
        if size.x <= 4.0 or size.y <= 4.0:
            return
        # Subtle layered elliptical velvet vignette around the viewport edges.
        var band_count := 6
        var edge_x := size.x * 0.22
        var edge_y := size.y * 0.20
        for i in band_count:
            var frac := 1.0 - float(i) / float(band_count)
            var alpha := 0.13 * frac * frac
            var dx := edge_x * (float(i + 1) / float(band_count))
            var dy := edge_y * (float(i + 1) / float(band_count))
            var tint := Color(PAL_VELVET, alpha)
            draw_rect(Rect2(0.0, 0.0, size.x, dy), tint)
            draw_rect(Rect2(0.0, size.y - dy, size.x, dy), tint)
            draw_rect(Rect2(0.0, dy, dx, maxf(0.0, size.y - dy * 2.0)), tint)
            draw_rect(Rect2(size.x - dx, dy, dx, maxf(0.0, size.y - dy * 2.0)), tint)
        # Subtle corner velvet shadow wedges shaping an elliptical focal frame.
        var cx_w := size.x * 0.30
        var cy_h := size.y * 0.32
        var corner_tint := Color(PAL_VELVET, 0.26)
        draw_colored_polygon(PackedVector2Array([Vector2(0.0, 0.0), Vector2(cx_w, 0.0), Vector2(0.0, cy_h)]), corner_tint)
        draw_colored_polygon(PackedVector2Array([Vector2(size.x, 0.0), Vector2(size.x - cx_w, 0.0), Vector2(size.x, cy_h)]), corner_tint)
        draw_colored_polygon(PackedVector2Array([Vector2(0.0, size.y), Vector2(cx_w, size.y), Vector2(0.0, size.y - cy_h)]), corner_tint)
        draw_colored_polygon(PackedVector2Array([Vector2(size.x, size.y), Vector2(size.x - cx_w, size.y), Vector2(size.x, size.y - cy_h)]), corner_tint)
        # Suspended gothic filigree arch lines framing the central pause reliquary.
        var mid_x := size.x * 0.5
        var panel_half_w := minf(size.x * 0.34, 300.0)
        var panel_top := size.y * 0.12
        var panel_bottom := size.y * 0.88
        var panel_ctrl: Variant = panel_ref.get_ref() if panel_ref != null else null
        if is_instance_valid(panel_ctrl) and panel_ctrl is Control and (panel_ctrl as Control).size.x > 40.0:
            var pr := (panel_ctrl as Control).get_rect()
            panel_half_w = pr.size.x * 0.5 + 34.0
            panel_top = maxf(18.0, pr.position.y - 18.0)
            panel_bottom = minf(size.y - 18.0, pr.end.y + 18.0)
        var outer_span := minf(size.x * 0.46, panel_half_w + 56.0)
        var arch_iron := Color(PAL_COLD_IRON, 0.16)
        var arch_brass := Color(PAL_BRASS, 0.14)
        var thread_line := Color(PAL_THREAD, 0.12)
        for sign_x: float in [-1.0, 1.0]:
            var x_inner: float = mid_x + sign_x * panel_half_w
            var x_outer: float = mid_x + sign_x * outer_span
            # Vertical suspension hairlines rising into the dark ceiling.
            draw_line(Vector2(x_inner, 0.0), Vector2(x_inner, panel_bottom + 24.0), arch_iron, 1.0, true)
            draw_line(Vector2(x_outer, 0.0), Vector2(x_outer, size.y), Color(PAL_COLD_IRON, 0.09), 0.9, true)
            # Pointed gothic cathedral arch rib curving inward toward the crown apex.
            var rib := PackedVector2Array()
            var steps := 14
            var apex := Vector2(mid_x, maxf(6.0, panel_top - 22.0))
            var spring_y := lerpf(panel_top, panel_bottom, 0.28)
            for s in steps + 1:
                var u := float(s) / float(steps)
                var px := lerpf(x_outer, apex.x, pow(u, 1.25))
                var py := lerpf(spring_y, apex.y, sin(u * PI * 0.5))
                rib.append(Vector2(px, py))
            draw_polyline(rib, arch_brass, 1.1, true)
            # Inner secondary rib.
            var inner_rib := PackedVector2Array()
            for s in steps + 1:
                var u := float(s) / float(steps)
                var px := lerpf(x_inner, apex.x, pow(u, 1.35))
                var py := lerpf(spring_y - 18.0, apex.y + 12.0, sin(u * PI * 0.5))
                inner_rib.append(Vector2(px, py))
            draw_polyline(inner_rib, arch_iron, 0.85, true)
            # Suspended filigree diamond nodes along the inner rails.
            for frac_y: float in [0.24, 0.50, 0.76]:
                var ny: float = lerpf(panel_top, panel_bottom, frac_y)
                var nc := Vector2(x_inner, ny)
                var d := 4.0
                draw_polyline(PackedVector2Array([
                    nc + Vector2(0.0, -d), nc + Vector2(d * 0.65, 0.0),
                    nc + Vector2(0.0, d), nc + Vector2(-d * 0.65, 0.0),
                    nc + Vector2(0.0, -d),
                ]), arch_brass, 0.9, true)
        # Faint central vertical silk suspension filament above and below the reliquary.
        draw_line(Vector2(mid_x, 0.0), Vector2(mid_x, maxf(0.0, panel_top - 6.0)), thread_line, 1.0, true)
        draw_line(Vector2(mid_x, minf(size.y, panel_bottom + 6.0)), Vector2(mid_x, size.y), Color(PAL_BRASS, 0.11), 0.9, true)

class PausePanelChrome extends Control:
    var heading_ref: WeakRef
    var last_draw_used_art := false
    var _art_present := -1

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        focus_mode = Control.FOCUS_NONE
        process_mode = Node.PROCESS_MODE_ALWAYS
        size_flags_horizontal = Control.SIZE_EXPAND_FILL
        size_flags_vertical = Control.SIZE_EXPAND_FILL
        resized.connect(queue_redraw)

    func _art() -> Variant:
        if _art_present == -1:
            _art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
        if _art_present == 0:
            return null
        return load(TITLE_MENU_ART_PATH)

    func _chamfer_polygon(rect: Rect2, cut: float) -> PackedVector2Array:
        var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.45)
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

    func _closed_polyline(poly: PackedVector2Array) -> PackedVector2Array:
        var out := PackedVector2Array(poly)
        if not poly.is_empty():
            out.append(poly[0])
        return out

    func _draw_rivet(center: Vector2) -> void:
        draw_circle(center + Vector2(0.0, 0.8), 2.3, Color(PAL_OBSIDIAN, 0.9))
        draw_circle(center, 1.9, PAL_BRASS)
        draw_circle(center + Vector2(-0.5, -0.5), 0.75, PAL_BONE)

    func _draw_diamond(center: Vector2, rx: float, ry: float, fill: Color, rim: Color) -> void:
        var pts := PackedVector2Array([
            center + Vector2(0.0, -ry),
            center + Vector2(rx, 0.0),
            center + Vector2(0.0, ry),
            center + Vector2(-rx, 0.0),
        ])
        draw_colored_polygon(pts, fill)
        draw_polyline(_closed_polyline(pts), rim, 1.0)

    func _draw_heading_divider() -> void:
        var mid_x := size.x * 0.5
        var heading_bottom := 52.0
        var heading_ctrl: Variant = heading_ref.get_ref() if heading_ref != null else null
        if is_instance_valid(heading_ctrl) and heading_ctrl is Control:
            var hc := heading_ctrl as Control
            if hc.size.y > 4.0:
                heading_bottom = (hc.global_position.y - global_position.y) + hc.size.y
        var divider_y := heading_bottom + 4.0
        var needle_span := minf(size.x * 0.38, 194.0)
        for sx: float in [-1.0, 1.0]:
            var base_x: float = mid_x + sx * 14.0
            var tip_x: float = mid_x + sx * needle_span
            var blade := PackedVector2Array([
                Vector2(base_x, divider_y - 1.9),
                Vector2(tip_x, divider_y),
                Vector2(base_x, divider_y + 1.9),
                Vector2(base_x - sx * 3.5, divider_y),
            ])
            draw_colored_polygon(blade, PAL_BONE)
            draw_line(Vector2(base_x, divider_y - 1.1), Vector2(tip_x, divider_y), PAL_SILVER_EDGE, 0.85)
            draw_line(Vector2(base_x, divider_y + 1.2), Vector2(tip_x, divider_y), Color(PAL_COLD_IRON, 0.72), 0.85)
            draw_arc(Vector2(base_x + sx * 10.0, divider_y), 2.5, 0.0, TAU, 10, PAL_BRASS, 0.9)
        _draw_diamond(Vector2(mid_x, divider_y), 7.5, 4.5, PAL_OBSIDIAN, PAL_BRASS)
        _draw_diamond(Vector2(mid_x, divider_y), 4.0, 2.5, PAL_THREAD, PAL_BONE)

    func _draw() -> void:
        if size.x <= 24.0 or size.y <= 24.0:
            return
        var outer_rect := Rect2(Vector2.ZERO, size)
        var cut := 15.0
        # Drop shadow backing behind the forged reliquary.
        var shadow_poly := _chamfer_polygon(outer_rect.grow(3.0), cut + 2.0)
        draw_colored_polygon(shadow_poly, Color(PAL_VELVET, 0.65))
        # C-009 hand-drawn forged bronze Pause Reliquary frame (or procedural fallback).
        var art: Variant = _art()
        var drew_frame: int = int(art.draw_pause_reliquary_frame(self, outer_rect, Color.WHITE)) if art != null else 0
        if drew_frame > 0:
            last_draw_used_art = true
            _draw_heading_divider()
            return
        last_draw_used_art = false
        # Chamfered obsidian slate fill.
        var outer_poly := _chamfer_polygon(outer_rect, cut)
        draw_colored_polygon(outer_poly, Color(PAL_OBSIDIAN, 0.96))
        # Subtle layered forged-slate inner sheen tablet.
        var inner_rect := outer_rect.grow(-6.0)
        var inner_poly := _chamfer_polygon(inner_rect, cut - 4.0)
        draw_colored_polygon(inner_poly, Color(PAL_SLATE, 0.84))
        var top_wash_h := minf(68.0, inner_rect.size.y * 0.25)
        var wash_rect := Rect2(inner_rect.position + Vector2(6.0, 1.0), Vector2(maxf(4.0, inner_rect.size.x - 12.0), top_wash_h))
        draw_rect(wash_rect, Color(PAL_SLATE_TOP, 0.36))
        # Double-bevel cold-iron outer border + silver top catch-light & dark shadow.
        var outer_loop := _closed_polyline(outer_poly)
        draw_polyline(outer_loop, PAL_COLD_IRON, 2.0, true)
        draw_line(outer_poly[0], outer_poly[1], Color(PAL_SILVER_EDGE, 0.82), 1.1, true)
        draw_line(outer_poly[7], outer_poly[0], Color(PAL_SILVER_EDGE, 0.68), 1.0, true)
        draw_line(outer_poly[1], outer_poly[2], Color(PAL_SILVER_EDGE, 0.45), 1.0, true)
        draw_line(outer_poly[4], outer_poly[5], Color(PAL_IRON_DARK, 0.95), 1.6, true)
        # Inner burnished-brass double-bevel frame.
        var brass_rect := outer_rect.grow(-5.5)
        var brass_poly := _chamfer_polygon(brass_rect, cut - 3.5)
        draw_polyline(_closed_polyline(brass_poly), Color(PAL_BRASS, 0.88), 1.15, true)
        var brass_shadow_rect := outer_rect.grow(-7.5)
        var brass_shadow_poly := _chamfer_polygon(brass_shadow_rect, cut - 5.0)
        draw_polyline(_closed_polyline(brass_shadow_poly), Color(PAL_BRASS_DARK, 0.82), 0.9, true)
        # Side forged-iron pilaster rails with mid-height brass studs.
        var mid_y := size.y * 0.5
        for side_x: float in [12.5, size.x - 12.5]:
            draw_line(Vector2(side_x, cut + 10.0), Vector2(side_x, size.y - cut - 10.0), Color(PAL_COLD_IRON, 0.24), 0.9, true)
            _draw_diamond(Vector2(side_x, mid_y), 3.0, 4.6, PAL_OBSIDIAN, PAL_BRASS)
        # Riveted forged cold-iron & brass corner brackets at all 4 chamfered corners.
        var arm := 22.0
        var c_pad := cut + 1.0
        var corners := [
            [Vector2(c_pad, 2.0), Vector2(c_pad + arm, 2.0), Vector2(2.0, c_pad), Vector2(2.0, c_pad + arm), Vector2(1.0, 1.0)],
            [Vector2(size.x - c_pad, 2.0), Vector2(size.x - c_pad - arm, 2.0), Vector2(size.x - 2.0, c_pad), Vector2(size.x - 2.0, c_pad + arm), Vector2(-1.0, 1.0)],
            [Vector2(c_pad, size.y - 2.0), Vector2(c_pad + arm, size.y - 2.0), Vector2(2.0, size.y - c_pad), Vector2(2.0, size.y - c_pad - arm), Vector2(1.0, -1.0)],
            [Vector2(size.x - c_pad, size.y - 2.0), Vector2(size.x - c_pad - arm, size.y - 2.0), Vector2(size.x - 2.0, size.y - c_pad), Vector2(size.x - 2.0, size.y - c_pad - arm), Vector2(-1.0, -1.0)],
        ]
        for corner in corners:
            var p_top: Vector2 = corner[0]
            var p_top_end: Vector2 = corner[1]
            var p_side: Vector2 = corner[2]
            var p_side_end: Vector2 = corner[3]
            var inward: Vector2 = corner[4]
            var bracket := PackedVector2Array([p_side_end, p_side, p_top, p_top_end])
            draw_polyline(bracket, PAL_SILVER_EDGE, 2.2, true)
            draw_polyline(PackedVector2Array([
                p_side_end + inward * Vector2(3.5, 0.0),
                p_side + inward * Vector2(3.5, 1.5),
                p_top + inward * Vector2(1.5, 3.5),
                p_top_end + inward * Vector2(0.0, 3.5),
            ]), PAL_BRASS, 1.1, true)
            _draw_rivet(p_top.lerp(p_top_end, 0.65) + inward * Vector2(0.0, 4.5))
            _draw_rivet(p_side.lerp(p_side_end, 0.65) + inward * Vector2(4.5, 0.0))
            _draw_rivet(p_top.lerp(p_side, 0.5) + inward * Vector2(4.5, 4.5))
        # Forged bone-needle & gothic crest ornament ABOVE Heading (crowning top rim).
        var mid_x := size.x * 0.5
        var crown_y := 1.0
        var wing_span := minf(size.x * 0.24, 118.0)
        draw_line(Vector2(mid_x - wing_span, crown_y + 4.5), Vector2(mid_x + wing_span, crown_y + 4.5), PAL_BRASS, 1.2, true)
        for sx: float in [-1.0, 1.0]:
            var wing := PackedVector2Array([
                Vector2(mid_x + sx * 10.0, crown_y + 4.5),
                Vector2(mid_x + sx * 28.0, crown_y - 3.5),
                Vector2(mid_x + sx * 52.0, crown_y + 2.5),
                Vector2(mid_x + sx * 76.0, crown_y + 4.5),
            ])
            draw_polyline(wing, PAL_BRASS, 1.25, true)
            _draw_diamond(Vector2(mid_x + sx * wing_span, crown_y + 4.5), 3.2, 2.4, PAL_OBSIDIAN, PAL_GOLD)
        # Vertical forged bone-needle spire crowning the top crest.
        var spire := PackedVector2Array([
            Vector2(mid_x, crown_y - 11.5),
            Vector2(mid_x + 3.2, crown_y + 1.5),
            Vector2(mid_x, crown_y + 9.5),
            Vector2(mid_x - 3.2, crown_y + 1.5),
        ])
        draw_colored_polygon(spire, PAL_BONE)
        draw_polyline(_closed_polyline(spire), PAL_COLD_IRON, 0.9, true)
        _draw_diamond(Vector2(mid_x, crown_y + 1.5), 4.8, 4.8, PAL_CRIMSON_DARK, PAL_BRASS)
        _draw_diamond(Vector2(mid_x, crown_y + 1.5), 2.3, 2.3, PAL_THREAD, PAL_BONE)
        # Forged twin bone-needle & crimson crest divider BELOW Heading.
        _draw_heading_divider()
        # Bottom center brass anchor stud closing the reliquary frame.
        _draw_diamond(Vector2(mid_x, size.y - 3.5), 5.5, 3.2, PAL_OBSIDIAN, PAL_BRASS)
        draw_circle(Vector2(mid_x, size.y - 3.5), 1.5, PAL_THREAD)

class PauseFocusCursor extends Control:
    const ANIM_STEP := 1.0 / 30.0
    var panel_ref: WeakRef
    var tracked_ref: WeakRef
    var has_tracked_focus := false
    var cursor_rect := Rect2()
    var target_rect := Rect2()
    var last_draw_used_art := false
    var _art_present := -1
    var _phase := 0.0
    var _redraw_accum := 0.0

    func _art() -> Variant:
        if _art_present == -1:
            _art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
        if _art_present == 0:
            return null
        return load(TITLE_MENU_ART_PATH)

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        focus_mode = Control.FOCUS_NONE
        process_mode = Node.PROCESS_MODE_ALWAYS
        size_flags_horizontal = Control.SIZE_EXPAND_FILL
        size_flags_vertical = Control.SIZE_EXPAND_FILL
        resized.connect(_refresh_from_focus)

    func get_tracked_control() -> Control:
        var ctrl: Variant = tracked_ref.get_ref() if tracked_ref != null else null
        if is_instance_valid(ctrl) and ctrl is Control:
            return ctrl as Control
        return null

    func track_control(ctrl: Control) -> void:
        if not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
            return
        var panel: Variant = panel_ref.get_ref() if panel_ref != null else null
        if not is_instance_valid(panel) or not (panel is Control):
            return
        var panel_ctrl := panel as Control
        if not panel_ctrl.is_ancestor_of(ctrl):
            return
        var prev_ctrl := get_tracked_control()
        tracked_ref = weakref(ctrl)
        var local_pos := ctrl.global_position - panel_ctrl.global_position
        var next_rect := Rect2(local_pos, ctrl.size)
        var first_lock := not has_tracked_focus or prev_ctrl == null or cursor_rect.size.x <= 2.0
        has_tracked_focus = true
        target_rect = next_rect
        if first_lock or not _motion_enabled():
            cursor_rect = target_rect
        queue_redraw()

    func clear_focus_if(ctrl: Control) -> void:
        if get_tracked_control() == ctrl:
            _refresh_from_focus()

    func _refresh_from_focus() -> void:
        if not is_inside_tree():
            return
        var vp := get_viewport()
        if vp == null:
            return
        var owner := vp.gui_get_focus_owner()
        var panel: Variant = panel_ref.get_ref() if panel_ref != null else null
        if is_instance_valid(owner) and owner is Control and is_instance_valid(panel) and panel is Control and (panel as Control).is_ancestor_of(owner):
            track_control(owner as Control)
        elif has_tracked_focus:
            var tracked := get_tracked_control()
            if tracked == null or not tracked.is_visible_in_tree() or not tracked.has_focus():
                has_tracked_focus = false
                tracked_ref = null
                queue_redraw()

    func _motion_enabled() -> bool:
        if ResourceLoader.exists("res://scripts/decorative_motion.gd", "Script"):
            var motion_script: Variant = load("res://scripts/decorative_motion.gd")
            if motion_script is Script:
                var enabled_val: Variant = motion_script.get("enabled")
                if enabled_val is bool:
                    return enabled_val
        return true

    func _process(delta: float) -> void:
        if not is_visible_in_tree():
            return
        var panel: Variant = panel_ref.get_ref() if panel_ref != null else null
        if not is_instance_valid(panel) or not (panel is Control):
            return
        var panel_ctrl := panel as Control
        var vp := get_viewport()
        var owner := vp.gui_get_focus_owner() if vp != null else null
        if is_instance_valid(owner) and owner is Control and panel_ctrl.is_ancestor_of(owner) and (owner as Control).is_visible_in_tree():
            var owner_ctrl := owner as Control
            var next_rect := Rect2(owner_ctrl.global_position - panel_ctrl.global_position, owner_ctrl.size)
            if get_tracked_control() != owner_ctrl or not has_tracked_focus:
                tracked_ref = weakref(owner_ctrl)
                var was_active := has_tracked_focus and cursor_rect.size.x > 2.0
                has_tracked_focus = true
                target_rect = next_rect
                if not was_active or not _motion_enabled():
                    cursor_rect = target_rect
                queue_redraw()
            elif not target_rect.is_equal_approx(next_rect):
                target_rect = next_rect
                if cursor_rect.size.x <= 2.0 or not _motion_enabled():
                    cursor_rect = target_rect
                    queue_redraw()
        elif has_tracked_focus:
            var tracked := get_tracked_control()
            if tracked == null or not tracked.is_visible_in_tree() or not tracked.has_focus():
                has_tracked_focus = false
                tracked_ref = null
                queue_redraw()
                return
        if not has_tracked_focus:
            return
        var motion_on := _motion_enabled()
        if not motion_on:
            var changed := not cursor_rect.is_equal_approx(target_rect)
            cursor_rect = target_rect
            _phase = 0.0
            _redraw_accum = 0.0
            if changed:
                queue_redraw()
            return
        var step_dt := clampf(delta, 0.0, 0.1)
        var t := 1.0 - exp(-22.0 * step_dt)
        cursor_rect = Rect2(
            cursor_rect.position.lerp(target_rect.position, t),
            cursor_rect.size.lerp(target_rect.size, t)
        )
        _phase += step_dt
        _redraw_accum += step_dt
        if _redraw_accum >= ANIM_STEP:
            _redraw_accum = fmod(_redraw_accum, ANIM_STEP)
            queue_redraw()

    func _draw_bone_needle_and_knot(tip: Vector2, dir_x: float, needle_len: float, breathe: float) -> void:
        # dir_x = +1.0 for left flank pointing RIGHT ->, -1.0 for right flank pointing LEFT <-
        var pommel := tip - Vector2(dir_x * needle_len, 0.0)
        var mid := tip.lerp(pommel, 0.32)
        var half_w := 2.4 if needle_len >= 10.0 else 1.8
        # Forged bone-needle spearhead pointing inward toward focused control.
        var blade := PackedVector2Array([
            tip,
            mid + Vector2(0.0, -half_w),
            pommel,
            mid + Vector2(0.0, half_w),
        ])
        draw_colored_polygon(blade, PAL_BONE)
        draw_line(tip, mid + Vector2(0.0, -half_w * 0.65), PAL_SILVER_EDGE, 0.9, true)
        draw_line(tip, mid + Vector2(0.0, half_w * 0.65), Color(PAL_COLD_IRON, 0.8), 0.9, true)
        # Needle eye loop at pommel.
        var eye_c := pommel + Vector2(dir_x * 2.2, 0.0)
        draw_arc(eye_c, 1.7, 0.0, TAU, 10, PAL_BRASS, 0.9, true)
        # Crimson silk knot trailing behind the pommel.
        var knot_c := pommel - Vector2(dir_x * 2.5, 0.0)
        var knot_r := 3.6 if needle_len >= 10.0 else 2.8
        var tail_sway := sin(_phase * 2.8) * 1.1 * breathe
        var tail_up := knot_c + Vector2(-dir_x * (knot_r + 3.2), -2.4 + tail_sway)
        var tail_dn := knot_c + Vector2(-dir_x * (knot_r + 2.6), 2.6 + tail_sway * 0.7)
        draw_line(knot_c, tail_up, Color(PAL_THREAD, 0.82), 1.25, true)
        draw_line(knot_c, tail_dn, Color(PAL_CRIMSON_DARK, 0.9), 1.15, true)
        var knot_poly := PackedVector2Array([
            knot_c + Vector2(0.0, -knot_r),
            knot_c + Vector2(knot_r * 0.85, 0.0),
            knot_c + Vector2(0.0, knot_r),
            knot_c + Vector2(-knot_r * 0.85, 0.0),
        ])
        var knot_loop := PackedVector2Array(knot_poly)
        knot_loop.append(knot_poly[0])
        draw_colored_polygon(knot_poly, PAL_CRIMSON_DARK)
        draw_polyline(knot_loop, PAL_THREAD, 1.25, true)
        draw_circle(knot_c, 1.35, PAL_BRASS)

    func _draw() -> void:
        if not has_tracked_focus or cursor_rect.size.x <= 2.0 or cursor_rect.size.y <= 2.0:
            return
        var breathe := 1.0 if _motion_enabled() else 0.0
        var shimmer := 0.86 + 0.14 * sin(_phase * 3.2) * breathe
        var mid_y := cursor_rect.position.y + cursor_rect.size.y * 0.5
        var is_wide := cursor_rect.size.x >= 220.0
        var needle_len := 12.0 if is_wide else 7.0
        var tip_gap := 4.5 if is_wide else 3.0
        var pulse_nudge := sin(_phase * 3.2) * 1.2 * breathe
        # Subtle gilded focus hairline hugging the top & bottom of the focused control.
        var hl_rect := cursor_rect.grow(1.5)
        draw_rect(hl_rect, Color(PAL_BRASS, 0.52 * shimmer), false, 1.0)
        draw_line(
            Vector2(cursor_rect.position.x + 8.0, cursor_rect.end.y + 1.5),
            Vector2(cursor_rect.end.x - 8.0, cursor_rect.end.y + 1.5),
            Color(PAL_THREAD, 0.72 * shimmer),
            1.1
        )
        # Twin inward-pointing forged bone-needles & crimson silk knots (C-009:cursor or procedural fallback).
        var left_tip := Vector2(cursor_rect.position.x - tip_gap + pulse_nudge, mid_y)
        var right_tip := Vector2(cursor_rect.end.x + tip_gap - pulse_nudge, mid_y)
        var art: Variant = _art()
        var sheet: Texture2D = art.pause_reliquary_sheet() as Texture2D if art != null else null
        if sheet != null:
            last_draw_used_art = true
            var src: Rect2 = art.PAUSE_RELIQUARY_RECTS["cursor"] as Rect2
            var dst_w := 30.0 if is_wide else 20.0
            var dst_h := dst_w * (src.size.y / maxf(1.0, src.size.x))
            var tip_x_frac := 104.0 / maxf(1.0, src.size.x)
            var tip_y_frac := 22.5 / maxf(1.0, src.size.y)
            # Left needle points RIGHT (+X).
            draw_texture_rect_region(
                sheet,
                Rect2(left_tip.x - dst_w * tip_x_frac, left_tip.y - dst_h * tip_y_frac, dst_w, dst_h),
                src,
                Color.WHITE
            )
            # Right needle points LEFT (-X) via Godot 4.6 in-place horizontal flip (negative width over [pos.x, pos.x + dst_w]).
            var right_x := right_tip.x - dst_w * (1.0 - tip_x_frac)
            draw_texture_rect_region(
                sheet,
                Rect2(right_x, right_tip.y - dst_h * tip_y_frac, -dst_w, dst_h),
                src,
                Color.WHITE
            )
            return
        last_draw_used_art = false
        _draw_bone_needle_and_knot(left_tip, 1.0, needle_len, breathe)
        _draw_bone_needle_and_knot(right_tip, -1.0, needle_len, breathe)

static func _make_button_style(bg: Color, border: Color, border_w: int = 1) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.border_color = border
    box.set_border_width_all(border_w)
    box.set_corner_radius_all(2)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 4
    box.content_margin_bottom = 4
    return box

func _style_pause_button(btn: Button) -> void:
    btn.add_theme_stylebox_override("normal", _make_button_style(Color(PAL_BTN_NORMAL, 0.90), Color(PAL_BTN_BORDER, 0.62), 1))
    btn.add_theme_stylebox_override("hover", _make_button_style(Color(PAL_BTN_HOVER, 0.95), Color(PAL_BRASS, 0.92), 1))
    btn.add_theme_stylebox_override("focus", _make_button_style(Color(PAL_BTN_HOVER, 0.94), Color(PAL_THREAD, 0.95), 1))
    btn.add_theme_stylebox_override("pressed", _make_button_style(Color(PAL_BTN_PRESSED, 0.96), Color(PAL_THREAD, 1.0), 1))
    btn.add_theme_color_override("font_color", PAL_IVORY)
    btn.add_theme_color_override("font_hover_color", PAL_BONE)
    btn.add_theme_color_override("font_focus_color", PAL_BONE)
    btn.add_theme_color_override("font_pressed_color", PAL_GOLD)
    btn.add_theme_color_override("font_shadow_color", PAL_OBSIDIAN)
    btn.add_theme_constant_override("shadow_offset_y", 1)

func _bind_focus_tracking(ctrl: Control) -> void:
    if not is_instance_valid(ctrl) or not is_instance_valid(focus_cursor):
        return
    ctrl.focus_entered.connect(func():
        if is_instance_valid(focus_cursor) and is_instance_valid(ctrl):
            focus_cursor.call("track_control", ctrl))
    ctrl.focus_exited.connect(func():
        if is_instance_valid(focus_cursor) and is_instance_valid(ctrl):
            focus_cursor.call("clear_focus_if", ctrl))

static func is_open(world: Node) -> bool:
    if not is_instance_valid(world):
        return false
    var existing := world.get_node_or_null(NODE_NAME)
    return existing != null and not existing.is_queued_for_deletion()

static func toggle(world: Node) -> Node:
    if not is_instance_valid(world):
        return null
    var existing := world.get_node_or_null(NODE_NAME)
    if existing != null and not existing.is_queued_for_deletion():
        existing.choose("resume")
        return null
    return open(world)

static func open(world: Node) -> Node:
    if not is_instance_valid(world) or not world.is_inside_tree():
        return null
    if is_open(world):
        return world.get_node(NODE_NAME)
    var menu := new()
    menu.setup(world)
    world.add_child(menu)
    menu.hold()
    return menu

func setup(world: Node) -> void:
    level = world
    name = NODE_NAME
    layer = 59
    process_mode = Node.PROCESS_MODE_ALWAYS
    opened_frame = Engine.get_process_frames()
    var shade := ColorRect.new()
    shade.name = "Shade"
    shade.color = Color(0.02, 0.025, 0.03, 0.84)
    shade.set_anchors_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(shade)
    var backdrop := PauseVelvetBackdrop.new()
    backdrop.name = "PauseVelvetBackdrop"
    backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(backdrop)
    velvet_backdrop = backdrop
    var centre := CenterContainer.new()
    centre.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(centre)
    var shell: Variant = world.get("ui_shell")
    var has_shell := is_instance_valid(shell) and shell is Control
    if has_shell and shell.theme != null:
        centre.theme = shell.theme
    var panel := PanelContainer.new()
    panel.name = "PausePanel"
    panel.custom_minimum_size = Vector2(540, 0)
    panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    centre.add_child(panel)
    backdrop.panel_ref = weakref(panel)
    panel.resized.connect(backdrop.queue_redraw)
    var chrome := PausePanelChrome.new()
    chrome.name = "PausePanelChrome"
    panel.add_child(chrome)
    panel_chrome = chrome
    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 28)
    margin.add_theme_constant_override("margin_right", 28)
    margin.add_theme_constant_override("margin_top", 12)
    margin.add_theme_constant_override("margin_bottom", 12)
    panel.add_child(margin)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", SPACING.TIGHT)
    margin.add_child(column)
    var heading := Label.new()
    heading.name = "Heading"
    heading.text = "暂停"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", TYPE.BANNER)
    heading.add_theme_color_override("font_color", PAL_BONE)
    heading.add_theme_color_override("font_shadow_color", PAL_OBSIDIAN)
    heading.add_theme_constant_override("shadow_offset_y", 2)
    column.add_child(heading)
    chrome.heading_ref = weakref(heading)
    heading.resized.connect(chrome.queue_redraw)
    var cursor := PauseFocusCursor.new()
    cursor.name = "PauseFocusCursor"
    cursor.panel_ref = weakref(panel)
    panel.add_child(cursor)
    focus_cursor = cursor
    var entries := [
        ["resume", "继续旅途"],
        ["settings", "设置与无障碍"],
        ["new_journey", "新旅途"],
        ["title", "保存并返回标题"],
        ["quit", "保存并退出"],
    ]
    var world_mode: bool = world.get("world_mode") == true
    var new_dialog_val: Variant = world.get("new_journey_dialog")
    var has_new_dialog: bool = is_instance_valid(new_dialog_val) and new_dialog_val is ConfirmationDialog
    for entry in entries:
        var action := String(entry[0])
        if action == "new_journey" and (not world_mode or not has_new_dialog):
            continue
        if action == "title" and not world_mode:
            continue
        var button := Button.new()
        button.text = String(entry[1])
        button.custom_minimum_size = Vector2(300, 32)
        button.add_theme_font_size_override("font_size", TYPE.ACTION)
        _style_pause_button(button)
        button.pressed.connect(func(): choose(action))
        column.add_child(button)
        buttons[action] = button
        _bind_focus_tracking(button)
    var quick_entries: Array = []
    if world.has_method("_toggle_backpack"):
        quick_entries.append(["backpack", "行囊"])
    if world.has_method("_toggle_map"):
        quick_entries.append(["map", "地图"])
    if world.has_method("_toggle_build"):
        quick_entries.append(["build", "构筑"])
    if not quick_entries.is_empty():
        var quick_row := HBoxContainer.new()
        quick_row.name = "QuickJumpRow"
        quick_row.add_theme_constant_override("separation", SPACING.TIGHT)
        for quick in quick_entries:
            var q_action := String(quick[0])
            var q_btn := Button.new()
            q_btn.name = "QuickJump_" + q_action
            q_btn.text = String(quick[1])
            q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            q_btn.custom_minimum_size = Vector2(0, 30)
            q_btn.add_theme_font_size_override("font_size", TYPE.CONTROL)
            _style_pause_button(q_btn)
            q_btn.pressed.connect(func(): choose(q_action))
            quick_row.add_child(q_btn)
            buttons[q_action] = q_btn
            _bind_focus_tracking(q_btn)
        column.add_child(quick_row)
    var director: Variant = world.get("audio_director")
    var audio_rows: Variant = world.get("AUDIO_SETTINGS_ROWS")
    var ordered_sliders: Array[HSlider] = []
    if is_instance_valid(director) and director is Object and director.has_method("get_user_volume") and director.has_method("set_user_volume") and audio_rows is Array and not (audio_rows as Array).is_empty():
        var audio_title := Label.new()
        audio_title.name = "PauseAudioHeading"
        audio_title.text = "声音"
        audio_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        audio_title.add_theme_font_size_override("font_size", TYPE.CAPTION)
        if has_shell and shell.get("GOLD") is Color:
            audio_title.add_theme_color_override("font_color", shell.get("GOLD"))
        else:
            audio_title.add_theme_color_override("font_color", PAL_GOLD)
        column.add_child(audio_title)
        var audio_box := GridContainer.new()
        audio_box.name = "PauseAudioBox"
        audio_box.columns = 2
        audio_box.add_theme_constant_override("h_separation", SPACING.BLOCK)
        audio_box.add_theme_constant_override("v_separation", SPACING.TIGHT)
        for row_entry in audio_rows:
            if not (row_entry is Array) or (row_entry as Array).size() < 2:
                continue
            var key := String(row_entry[0])
            var row_hbox := HBoxContainer.new()
            row_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            row_hbox.add_theme_constant_override("separation", SPACING.TIGHT)
            var name_label := Label.new()
            name_label.text = String(row_entry[1]).split(" ")[0]
            name_label.custom_minimum_size = Vector2(60, 20)
            name_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
            name_label.add_theme_color_override("font_color", PAL_IVORY)
            row_hbox.add_child(name_label)
            var slider := HSlider.new()
            slider.name = "PauseVolume_" + key
            slider.min_value = 0
            slider.max_value = 100
            slider.step = 5
            slider.custom_minimum_size = Vector2(88, 20)
            slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            var current_val := float(director.call("get_user_volume", key))
            slider.value = current_val
            var pct_label := Label.new()
            pct_label.text = "%d%%" % int(round(current_val))
            pct_label.custom_minimum_size = Vector2(40, 20)
            pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
            pct_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
            pct_label.add_theme_color_override("font_color", PAL_GOLD)
            slider.value_changed.connect(func(value: float):
                pct_label.text = "%d%%" % int(round(value))
                if is_instance_valid(director) and director.has_method("set_user_volume"):
                    director.call("set_user_volume", key, value)
                if is_instance_valid(shell) and shell is Control:
                    var shell_sliders: Variant = shell.get("settings_sliders")
                    if shell_sliders is Dictionary and shell_sliders.has(key) and is_instance_valid(shell_sliders[key]):
                        shell_sliders[key].set_value_no_signal(value))
            row_hbox.add_child(slider)
            row_hbox.add_child(pct_label)
            audio_box.add_child(row_hbox)
            audio_sliders[key] = slider
            ordered_sliders.append(slider)
            _bind_focus_tracking(slider)
        column.add_child(audio_box)
    status_label = Label.new()
    status_label.name = "SaveStatus"
    status_label.visible = false
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", TYPE.CAPTION)
    if has_shell and shell.get("RED") is Color:
        status_label.add_theme_color_override("font_color", shell.get("RED"))
    else:
        status_label.add_theme_color_override("font_color", PAL_THREAD)
    column.add_child(status_label)
    var discard_btn := Button.new()
    discard_btn.name = "DiscardLeaveButton"
    discard_btn.visible = false
    discard_btn.custom_minimum_size = Vector2(300, 32)
    discard_btn.add_theme_font_size_override("font_size", TYPE.CONTROL)
    _style_pause_button(discard_btn)
    discard_btn.pressed.connect(func(): choose("discard_leave"))
    column.add_child(discard_btn)
    buttons["discard_leave"] = discard_btn
    _bind_focus_tracking(discard_btn)
    var hint := Label.new()
    hint.text = "Esc / 手柄 B 继续"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", TYPE.CAPTION)
    hint.add_theme_color_override("font_color", PAL_IVORY)
    column.add_child(hint)
    var chord_hint := Label.new()
    chord_hint.name = "GamepadChordHint"
    chord_hint.text = "手柄 L3+Start 暂停 · R3+Start 声音"
    chord_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    chord_hint.add_theme_font_size_override("font_size", TYPE.CAPTION)
    if has_shell and shell.get("MUTED") is Color:
        chord_hint.add_theme_color_override("font_color", shell.get("MUTED"))
    else:
        chord_hint.add_theme_color_override("font_color", PAL_MUTED)
    column.add_child(chord_hint)
    call_deferred("_wire_slider_focus", ordered_sliders)
    buttons["resume"].call_deferred("grab_focus")

func _wire_slider_focus(ordered_sliders: Array[HSlider]) -> void:
    if ordered_sliders.is_empty():
        return
    for idx in ordered_sliders.size():
        var cur := ordered_sliders[idx]
        if not is_instance_valid(cur) or not cur.is_inside_tree():
            continue
        if idx > 0 and is_instance_valid(ordered_sliders[idx - 1]):
            cur.focus_neighbor_top = cur.get_path_to(ordered_sliders[idx - 1])
        if idx + 1 < ordered_sliders.size() and is_instance_valid(ordered_sliders[idx + 1]):
            cur.focus_neighbor_bottom = cur.get_path_to(ordered_sliders[idx + 1])

func hold() -> void:
    if holding_pause:
        return
    PROMPT_BINDINGS.clear_held_joy_buttons()
    if is_instance_valid(level):
        var director: Variant = level.get("audio_director")
        if director is Node and is_instance_valid(director):
            kept_audio_mode = director.process_mode
            director.process_mode = Node.PROCESS_MODE_ALWAYS
        var bgm: Variant = level.get("bgm_player")
        if bgm is Node and is_instance_valid(bgm):
            kept_bgm_mode = bgm.process_mode
            bgm.process_mode = Node.PROCESS_MODE_ALWAYS
    holding_pause = true
    if get_tree() != null:
        get_tree().paused = true

func release() -> void:
    if not holding_pause:
        return
    holding_pause = false
    PROMPT_BINDINGS.clear_held_joy_buttons()
    if get_tree() != null:
        get_tree().paused = false
    if is_instance_valid(level):
        var director: Variant = level.get("audio_director")
        if director is Node and is_instance_valid(director):
            director.process_mode = kept_audio_mode
        var bgm: Variant = level.get("bgm_player")
        if bgm is Node and is_instance_valid(bgm):
            bgm.process_mode = kept_bgm_mode

func _exit_tree() -> void:
    if holding_pause:
        release()

func _mark_closed(resume_input: InputEvent = null) -> void:
    PROMPT_BINDINGS.clear_held_joy_buttons()
    closed_frame = Engine.get_process_frames()
    closed_physics_frame = Engine.get_physics_frames()
    if is_instance_valid(level):
        level.set_meta("pause_suppress_frame", closed_frame)
        level.set_meta("pause_resume_physics_frame", closed_physics_frame)
        if resume_input != null:
            level.set_meta(&"pause_resume_input_event", resume_input)
        elif level.has_meta(&"pause_resume_input_event"):
            level.remove_meta(&"pause_resume_input_event")
        level.set_meta("gamepad_chord_frame", closed_frame)
    for action_name in ["close_overlay", "dash", "jump", "inventory", "map", "build_menu"]:
        if InputMap.has_action(action_name):
            Input.action_release(action_name)
    # Release only a Heal press that actually closed this menu, so a separate
    # Heal input can register even before the next physics tick.
    if resume_input != null and InputMap.has_action(&"heal") and resume_input.is_action_pressed(&"heal"):
        Input.action_release(&"heal")
    if name == NODE_NAME:
        name = "PauseMenuClosing"

func _input(event: InputEvent) -> void:
    if event is InputEventJoypadButton and not event.pressed:
        PROMPT_BINDINGS.observe(event)
    if is_queued_for_deletion() or Engine.get_process_frames() == opened_frame:
        return
    var cancel_key: bool = event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE)
    var cancel_pad: bool = event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_B or event.button_index == JOY_BUTTON_START)
    if cancel_key or cancel_pad:
        get_viewport().set_input_as_handled()
        choose("resume", event)

static func _is_player_dying(target_level: Node) -> bool:
    if not is_instance_valid(target_level):
        return false
    var player: Variant = target_level.get("player")
    if player == null or not (player is Object) or not is_instance_valid(player):
        return false
    var hp_val: Variant = player.get("hp")
    var timer_val: Variant = player.get("death_timer")
    return (hp_val != null and int(hp_val) <= 0) or (timer_val != null and float(timer_val) > 0.0)

static func _flush_dying_respawn_snapshot(target_level: Node) -> bool:
    if not is_instance_valid(target_level):
        return true
    if not target_level.has_method("_persist_world_change"):
        return true
    var player: Variant = target_level.get("player")
    if player == null or not (player is Object) or not is_instance_valid(player):
        return true
    var active_spawn: Vector2 = target_level.get("active_spawn") if target_level.get("active_spawn") is Vector2 else Vector2.ZERO
    var max_hp := maxi(1, int(player.get("max_hp")) if player.get("max_hp") != null else 5)
    var patch: Dictionary = {"hp": max_hp, "energy": 0, "entry": active_spawn}
    var charging_death := not bool(target_level.get("death_recorded"))
    if charging_death:
        var currency := int(target_level.get("currency_count"))
        var lost := int(currency / 2)
        var safe_ground: Vector2 = target_level.get("last_safe_ground") if target_level.get("last_safe_ground") is Vector2 else Vector2.ZERO
        var recovery: Vector2 = safe_ground if safe_ground != Vector2.ZERO else active_spawn
        if bool(target_level.get("boss_spawned")):
            recovery = active_spawn
        var config: Variant = target_level.get("config")
        var region_id := String(config.get("id", "")) if config is Dictionary else ""
        patch["currency"] = currency - lost
        # A death that costs nothing must not replace an unclaimed knot.
        if lost > 0 and not region_id.is_empty():
            patch["death_cache"] = {"region_id": region_id, "position": [recovery.x, recovery.y], "currency": lost}
    var result: Dictionary = target_level.call("_persist_world_change", patch)
    if not bool(result.get("ok", false)):
        return false
    if result.has("candidate") and target_level.get("world_state") != null:
        target_level.world_state.data = result.candidate
    if charging_death and result.has("candidate"):
        target_level.set("currency_count", int(result.candidate.currency))
        target_level.set("death_recorded", true)
        if target_level.has_method("_spawn_death_cache"):
            target_level.call("_spawn_death_cache")
    var clock: Variant = target_level.get("journey_clock")
    if clock != null and clock.has_method("flush"):
        clock.call("flush")
    return true

func _save_if_ready() -> bool:
    if not is_instance_valid(level):
        return true
    if level.has_method("_save_world") and level.get("world_mode") == true and level.get("initial_region_ready") == true and level.get("world_loading") != true and level.get("chapter_transitioning") != true:
        if _is_player_dying(level):
            return _flush_dying_respawn_snapshot(level)
        return level._save_world() == true
    return true

func _show_save_failure(action: String) -> void:
    pending_discard_action = action
    if is_instance_valid(status_label):
        status_label.text = "保存失败，未退出。请检查磁盘空间或权限后重试。" if action == "quit" else "保存失败，未返回标题。请检查磁盘空间或权限后重试。"
        status_label.visible = true
    if buttons.has("discard_leave") and is_instance_valid(buttons["discard_leave"]):
        var btn: Button = buttons["discard_leave"]
        btn.text = "不保存直接退出" if action == "quit" else "不保存返回标题"
        btn.visible = true
        btn.grab_focus()

func _leave_world(action: String, discarded: bool = false, fresh_notice: CanvasLayer = null) -> void:
    if action == "quit":
        _mark_closed()
        release()
        closed.emit(action)
        queue_free()
        var tree := get_tree()
        if tree != null:
            var owner := tree.root.get_node_or_null(NodePath(CLOSE_OWNER_NAME))
            if owner != null:
                if owner.has_method("request_close"):
                    owner.call("request_close", true)
                else:
                    tree.root.close_requested.emit()
            else:
                tree.quit()
        return
    if action == "title":
        _mark_closed()
        release()
        closed.emit(action)
        queue_free()
        if is_instance_valid(level):
            var has_journey := true
            if discarded:
                var save_path := String(level.get("world_save_path")) if level.get("world_save_path") != null else ""
                if not save_path.is_empty():
                    has_journey = FileAccess.file_exists(save_path)
            var notice := level.get_node_or_null("AchievementNotice")
            if notice != null and notice != fresh_notice:
                notice.queue_free()
            var card := TITLE_CARD.open(level, has_journey)
            # A first unlock during the save belongs to the title. Its timer
            # runs there while gameplay is paused and it cannot return on resume.
            if is_instance_valid(fresh_notice) and fresh_notice == notice:
                fresh_notice.reparent(card, false)
                fresh_notice.layer = card.layer + 1

func choose(action: String, resume_input: InputEvent = null) -> void:
    if is_queued_for_deletion():
        return
    if action == "discard_leave":
        if pending_discard_action == "quit" or pending_discard_action == "title":
            _leave_world(pending_discard_action, true)
        return
    if action == "quit" or action == "title":
        var previous: ACHIEVEMENT_NOTICE
        if action == "title" and is_instance_valid(level):
            previous = level.get_node_or_null("AchievementNotice") as ACHIEVEMENT_NOTICE
        var serial := previous.presentation_serial if previous != null else 0
        if not _save_if_ready():
            _show_save_failure(action)
            return
        var fresh: ACHIEVEMENT_NOTICE
        if action == "title" and is_instance_valid(level):
            var current := level.get_node_or_null("AchievementNotice") as ACHIEVEMENT_NOTICE
            if current != null and (current != previous or current.presentation_serial != serial):
                fresh = current
        _leave_world(action, false, fresh)
        return
    var target_level := level
    _mark_closed(resume_input if action == "resume" else null)
    release()
    if action == "settings" and is_instance_valid(target_level) and target_level.has_method("_toggle_audio_settings"):
        target_level._toggle_audio_settings()
        TITLE_CARD.arm_settings_return(target_level, "pause", false, false, "settings")
    elif action == "backpack" and is_instance_valid(target_level) and target_level.has_method("_toggle_backpack"):
        target_level._toggle_backpack()
    elif action == "map" and is_instance_valid(target_level) and target_level.has_method("_toggle_map"):
        target_level._toggle_map()
    elif action == "build" and is_instance_valid(target_level) and target_level.has_method("_toggle_build"):
        target_level._toggle_build()
    elif action == "new_journey" and is_instance_valid(target_level):
        var dialog: Variant = target_level.get("new_journey_dialog")
        if dialog is ConfirmationDialog and is_instance_valid(dialog):
            dialog.popup_centered()
            target_level.set("active_overlay", "new_journey")
            if target_level.has_method("_sync_ui_input_lock"):
                target_level.call("_sync_ui_input_lock")
    closed.emit(action)
    queue_free()
