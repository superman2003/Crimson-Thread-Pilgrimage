extends Node2D
## Renders 1.36x (z=16) and 1.52x (z=19) defocused foreground pillars, architectural
## silhouettes, ceiling hangings, and subtle bokeh motes via viewport-culled batched
## RenderingServer.canvas_item_add_triangle_array() draws (<= 1 GL draw call per plane).
## Mounted as a plain Node2D (never Parallax2D) with zero dynamic child nodes.

const DEFOCUS_SHADER := preload("res://shaders/foreground_defocus.gdshader")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")

const CLEAR_RADIUS_PX := 155.0
const MIN_OCCLUDED_ALPHA := 0.18
const MOTION_STEP_SEC := 1.0 / 30.0
const PLAYER_CENTER_OFFSET := Vector2(0.0, -42.0)
const BOSS_ROOM_HINTS := ["rust_crown_hall", "smith_arena", "mantis_court", "fracture_dome", "mirror_pool", "silent_throne", "boss_trial_hall"]
const CALM_ENEMY_DECISIONS := {"patrol": true, "return": true, "lurk": true, "hold_post": true, "return_post": true}
const ACTIVE_ENEMY_STATES := {"windup": true, "active": true, "recover": true, "support": true}

const THEME_VELVET := {
    "moss_cavern": {
        "ink": Color(0.068, 0.106, 0.108, 1.0),
        "rim": Color(0.46, 0.66, 0.56, 1.0),
        "accent": Color(0.76, 0.66, 0.38, 1.0),
        "bokeh_a": Color(0.82, 0.94, 0.62, 0.085),
        "bokeh_b": Color(0.42, 0.80, 0.72, 0.065),
        "pier": 3,
        "hang_a": 0,
        "hang_b": 2,
        "corner_bot": 4,
    },
    "rain_foundry": {
        "ink": Color(0.064, 0.096, 0.124, 1.0),
        "rim": Color(0.46, 0.66, 0.74, 1.0),
        "accent": Color(0.84, 0.58, 0.34, 1.0),
        "bokeh_a": Color(1.00, 0.76, 0.42, 0.085),
        "bokeh_b": Color(0.48, 0.80, 0.88, 0.070),
        "pier": 1,
        "hang_a": 2,
        "hang_b": 5,
        "corner_bot": 3,
    },
    "salt_archive": {
        "ink": Color(0.104, 0.088, 0.126, 1.0),
        "rim": Color(0.74, 0.68, 0.64, 1.0),
        "accent": Color(0.74, 0.28, 0.32, 1.0),
        "bokeh_a": Color(1.00, 0.88, 0.64, 0.085),
        "bokeh_b": Color(0.84, 0.80, 0.92, 0.065),
        "pier": 4,
        "hang_a": 1,
        "hang_b": 5,
        "corner_bot": 2,
    },
    "string_greenhouse": {
        "ink": Color(0.066, 0.112, 0.086, 1.0),
        "rim": Color(0.52, 0.72, 0.54, 1.0),
        "accent": Color(0.92, 0.82, 0.48, 1.0),
        "bokeh_a": Color(0.96, 0.78, 0.80, 0.085),
        "bokeh_b": Color(0.68, 0.92, 0.62, 0.070),
        "pier": 2,
        "hang_a": 1,
        "hang_b": 5,
        "corner_bot": 4,
    },
    "obsidian_pilgrim": {
        "ink": Color(0.092, 0.072, 0.112, 1.0),
        "rim": Color(0.70, 0.44, 0.48, 1.0),
        "accent": Color(0.96, 0.52, 0.24, 1.0),
        "bokeh_a": Color(1.00, 0.58, 0.32, 0.095),
        "bokeh_b": Color(0.76, 0.42, 0.52, 0.065),
        "pier": 4,
        "hang_a": 0,
        "hang_b": 2,
        "corner_bot": 3,
    },
    "silent_crown": {
        "ink": Color(0.072, 0.086, 0.128, 1.0),
        "rim": Color(0.66, 0.72, 0.86, 1.0),
        "accent": Color(0.86, 0.28, 0.38, 1.0),
        "bokeh_a": Color(0.92, 0.36, 0.44, 0.080),
        "bokeh_b": Color(0.78, 0.84, 0.96, 0.075),
        "pier": 1,
        "hang_a": 2,
        "hang_b": 0,
        "corner_bot": 4,
    },
}

static var _bokeh_additive_mat: CanvasItemMaterial
static var _bokeh_tex: GradientTexture2D

var theme_id := "moss_cavern"
var _decor_tex: Texture2D
var _decor_rects: Array[Rect2] = []
var _doorway_plane: DefocusPlane
var _ultra_plane: DefocusPlane
var _doorway_arch_plane: ArchSilhouettePlane
var _ultra_arch_plane: ArchSilhouettePlane
var _bokeh_plane: BokehPlane
var _mat_doorway: ShaderMaterial
var _mat_ultra: ShaderMaterial

var _motion_accum := 0.0
var _elapsed := 0.0
var _last_canvas_origin := Vector2(INF, INF)
var _last_canvas_scale := Vector2.ZERO
var _last_viewport_size := Vector2.ZERO
var _last_focus_hash := -1
var _last_motion_enabled := true
var _cached_host_id := 0
var _host_props: Dictionary = {}
var sync_redraw_count := 0


class DefocusPlane extends Node2D:
    var tex: Texture2D
    var decor_rects: Array[Rect2] = []
    var items: Array[Dictionary] = []
    var parallax := Vector2(1.36, 1.18)
    var cam_center := Vector2.ZERO
    var cam_scale := Vector2(1.25, 1.25)
    var viewport_size := Vector2(1280.0, 720.0)
    var sway_time := 0.0
    var last_draw_batches := 0
    var last_visible_items := 0
    var _pts := PackedVector2Array()
    var _cols := PackedColorArray()
    var _uvs := PackedVector2Array()
    var _idx := PackedInt32Array()
    var _empty_i32 := PackedInt32Array()
    var _empty_f32 := PackedFloat32Array()

    func _draw() -> void:
        last_draw_batches = 0
        last_visible_items = 0
        if tex == null or decor_rects.is_empty() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
            return
        var tsize := Vector2(tex.get_size())
        if tsize.x <= 0.0 or tsize.y <= 0.0:
            return
        _pts.clear()
        _cols.clear()
        _uvs.clear()
        _idx.clear()
        var hx := 0.5 / tsize.x
        var hy := 0.5 / tsize.y
        var screen_box := Rect2(Vector2.ZERO, viewport_size)
        var half_vp := viewport_size * 0.5
        for item: Dictionary in items:
            var idx: int = item.variant
            if idx < 0 or idx >= decor_rects.size():
                continue
            var src: Rect2 = decor_rects[idx]
            var anchor: Vector2 = item.anchor
            var rel := (anchor - cam_center) * parallax
            var sway_amp: float = item.sway
            if sway_amp > 0.0:
                rel.x += sin(sway_time * 0.85 + float(item.phase)) * sway_amp
            var w_screen := float(item.width) * cam_scale.x
            var h_screen := float(item.height) * cam_scale.y
            var anchor_screen := half_vp + rel * cam_scale
            var align_y: float = item.align_y
            var dest := Rect2(
                anchor_screen.x - w_screen * 0.5,
                anchor_screen.y - h_screen * align_y,
                w_screen,
                h_screen
            )
            if not screen_box.intersects(dest):
                continue
            var flip_h: bool = item.flip_h
            var u0 := (src.position.x / tsize.x) + hx
            var v0 := (src.position.y / tsize.y) + hy
            var u1 := (src.end.x / tsize.x) - hx
            var v1 := (src.end.y / tsize.y) - hy
            if flip_h:
                var tmp := u0
                u0 = u1
                u1 = tmp
            var meta := Color(
                (float(idx) + 0.5) / 8.0,
                float(item.rim),
                1.0 if flip_h else 0.0,
                float(item.alpha)
            )
            var base := _pts.size()
            _pts.append(dest.position)
            _pts.append(Vector2(dest.end.x, dest.position.y))
            _pts.append(dest.end)
            _pts.append(Vector2(dest.position.x, dest.end.y))
            _cols.append(meta)
            _cols.append(meta)
            _cols.append(meta)
            _cols.append(meta)
            _uvs.append(Vector2(u0, v0))
            _uvs.append(Vector2(u1, v0))
            _uvs.append(Vector2(u1, v1))
            _uvs.append(Vector2(u0, v1))
            _idx.append(base)
            _idx.append(base + 1)
            _idx.append(base + 2)
            _idx.append(base)
            _idx.append(base + 2)
            _idx.append(base + 3)
            last_visible_items += 1
        if not _idx.is_empty():
            RenderingServer.canvas_item_add_triangle_array(
                get_canvas_item(), _idx, _pts, _cols, _uvs, _empty_i32, _empty_f32, tex.get_rid()
            )
            last_draw_batches = 1


class BokehPlane extends Node2D:
    var glow_tex: Texture2D
    var motes: Array[Dictionary] = []
    var parallax := Vector2(1.52, 1.26)
    var cam_center := Vector2.ZERO
    var cam_scale := Vector2(1.25, 1.25)
    var viewport_size := Vector2(1280.0, 720.0)
    var elapsed := 0.0
    var last_draw_batches := 0
    var last_visible_motes := 0
    var _pts := PackedVector2Array()
    var _cols := PackedColorArray()
    var _uvs := PackedVector2Array()
    var _idx := PackedInt32Array()
    var _empty_i32 := PackedInt32Array()
    var _empty_f32 := PackedFloat32Array()

    func _draw() -> void:
        last_draw_batches = 0
        last_visible_motes = 0
        if glow_tex == null or motes.is_empty() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
            return
        _pts.clear()
        _cols.clear()
        _uvs.clear()
        _idx.clear()
        var screen_box := Rect2(Vector2.ZERO, viewport_size)
        var half_vp := viewport_size * 0.5
        for m: Dictionary in motes:
            var base_pos: Vector2 = m.anchor
            var phase: float = m.phase
            var drift := Vector2(
                sin(elapsed * 0.52 + phase) * 18.0,
                cos(elapsed * 0.39 + phase * 1.37) * 14.0
            )
            var rel := ((base_pos + drift) - cam_center) * parallax
            var center := half_vp + rel * cam_scale
            var rad := float(m.radius) * cam_scale.x
            var rect := Rect2(center - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
            if not screen_box.intersects(rect):
                continue
            var col: Color = m.color
            var base := _pts.size()
            _pts.append(rect.position)
            _pts.append(Vector2(rect.end.x, rect.position.y))
            _pts.append(rect.end)
            _pts.append(Vector2(rect.position.x, rect.end.y))
            _cols.append(col)
            _cols.append(col)
            _cols.append(col)
            _cols.append(col)
            _uvs.append(Vector2(0.0, 0.0))
            _uvs.append(Vector2(1.0, 0.0))
            _uvs.append(Vector2(1.0, 1.0))
            _uvs.append(Vector2(0.0, 1.0))
            _idx.append(base)
            _idx.append(base + 1)
            _idx.append(base + 2)
            _idx.append(base)
            _idx.append(base + 2)
            _idx.append(base + 3)
            last_visible_motes += 1
        if not _idx.is_empty():
            RenderingServer.canvas_item_add_triangle_array(
                get_canvas_item(), _idx, _pts, _cols, _uvs, _empty_i32, _empty_f32, glow_tex.get_rid()
            )
            last_draw_batches = 1


class ArchSilhouettePlane extends Node2D:
    var theme_id := "moss_cavern"
    var ink_color := Color(0.068, 0.106, 0.108, 1.0)
    var rim_color := Color(0.46, 0.66, 0.56, 1.0)
    var accent_color := Color(0.76, 0.66, 0.38, 1.0)
    var blur_pad := 4.0
    var items: Array[Dictionary] = []
    var parallax := Vector2(1.36, 1.18)
    var cam_center := Vector2.ZERO
    var cam_scale := Vector2(1.25, 1.25)
    var viewport_size := Vector2(1280.0, 720.0)
    var sway_time := 0.0
    var focus_points: Array[Vector2] = []
    var reduced_motion := false
    var last_draw_batches := 0
    var last_visible_items := 0
    var last_tri_count := 0
    var _pts := PackedVector2Array()
    var _cols := PackedColorArray()
    var _idx := PackedInt32Array()

    func _add_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
        if col.a <= 0.004:
            return
        var base := _pts.size()
        _pts.append(a); _pts.append(b); _pts.append(c); _pts.append(d)
        _cols.append(col); _cols.append(col); _cols.append(col); _cols.append(col)
        _idx.append(base); _idx.append(base + 1); _idx.append(base + 2)
        _idx.append(base); _idx.append(base + 2); _idx.append(base + 3)

    func _add_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
        if col.a <= 0.004:
            return
        var base := _pts.size()
        _pts.append(a); _pts.append(b); _pts.append(c)
        _cols.append(col); _cols.append(col); _cols.append(col)
        _idx.append(base); _idx.append(base + 1); _idx.append(base + 2)

    func _add_seg(a: Vector2, b: Vector2, w: float, col: Color) -> void:
        if col.a <= 0.004 or w <= 0.1:
            return
        var d := b - a
        var lsq := d.length_squared()
        if lsq <= 0.04:
            return
        var perp := Vector2(-d.y, d.x) * (w * 0.5 / sqrt(lsq))
        _add_quad(a - perp, b - perp, b + perp, a + perp, col)

    func _add_disc(center: Vector2, rad: float, col: Color, segs: int = 8) -> void:
        if rad <= 0.25 or col.a <= 0.004:
            return
        var base := _pts.size()
        _pts.append(center); _cols.append(col)
        var step := TAU / float(segs)
        for i in segs:
            var ang := float(i) * step
            _pts.append(center + Vector2(cos(ang) * rad, sin(ang) * rad))
            _cols.append(col)
        for i in segs:
            _idx.append(base); _idx.append(base + 1 + i); _idx.append(base + 1 + ((i + 1) % segs))

    func _add_box_defocus(x0: float, y0: float, x1: float, y1: float, pad: float, halo: Color, core: Color) -> void:
        _add_quad(Vector2(x0 - pad, y0 - pad), Vector2(x1 + pad, y0 - pad), Vector2(x1 + pad, y1 + pad), Vector2(x0 - pad, y1 + pad), halo)
        _add_quad(Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1), core)

    func _focus_gain_for(rect: Rect2) -> float:
        if focus_points.is_empty():
            return 1.0
        var min_d := 99999.0
        for fp: Vector2 in focus_points:
            var clamped := Vector2(clampf(fp.x, rect.position.x, rect.end.x), clampf(fp.y, rect.position.y, rect.end.y))
            min_d = minf(min_d, fp.distance_to(clamped))
        if reduced_motion:
            return MIN_OCCLUDED_ALPHA if min_d < CLEAR_RADIUS_PX * 0.85 else 1.0
        var t := clampf((min_d - 26.0) / maxf(1.0, CLEAR_RADIUS_PX - 26.0), 0.0, 1.0)
        t = t * t * (3.0 - 2.0 * t)
        return lerpf(MIN_OCCLUDED_ALPHA, 1.0, t)

    func _draw() -> void:
        last_draw_batches = 0
        last_visible_items = 0
        last_tri_count = 0
        if items.is_empty() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
            return
        _pts.clear(); _cols.clear(); _idx.clear()
        var screen_box := Rect2(Vector2.ZERO, viewport_size)
        var half_vp := viewport_size * 0.5
        for item: Dictionary in items:
            var anchor: Vector2 = item.anchor
            var rel := (anchor - cam_center) * parallax
            var sway_amp: float = item.sway
            var sway_dx := 0.0
            if sway_amp > 0.0:
                sway_dx = sin(sway_time * 0.82 + float(item.phase)) * sway_amp
                rel.x += sway_dx
            var w := float(item.width) * cam_scale.x
            var h := float(item.height) * cam_scale.y
            var pos := half_vp + rel * cam_scale
            var align_y: float = item.align_y
            var dest := Rect2(pos.x - w * 0.5, pos.y - h * align_y, w, h)
            if not screen_box.intersects(dest.grow(blur_pad * 2.0)):
                continue
            var alpha := float(item.alpha) * _focus_gain_for(dest)
            if alpha <= 0.015:
                continue
            var flip := -1.0 if bool(item.flip_h) else 1.0
            var pad := blur_pad * cam_scale.x
            var core := Color(ink_color.r, ink_color.g, ink_color.b, alpha)
            var halo := Color(ink_color.r * 0.85, ink_color.g * 0.85, ink_color.b * 0.85, alpha * 0.30)
            var rim := Color(rim_color.r, rim_color.g, rim_color.b, alpha * 0.42 * float(item.rim))
            var acc := Color(accent_color.r, accent_color.g, accent_color.b, alpha * 0.46)
            var role := String(item.role)
            if role == "pillar":
                _draw_pillar(dest, flip, pad, halo, core, rim, acc)
            else:
                _draw_hanging(dest, flip, pad, halo, core, rim, acc, sway_dx * cam_scale.x)
            last_visible_items += 1
        last_tri_count = _idx.size() / 3
        if not _idx.is_empty():
            RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
            last_draw_batches = 1

    func _draw_pillar(r: Rect2, flip: float, pad: float, halo: Color, core: Color, rim: Color, acc: Color) -> void:
        var cx := r.position.x + r.size.x * 0.5
        var hw := r.size.x * 0.36
        var rim_x := cx - hw * flip
        match theme_id:
            "moss_cavern":
                # Carved stone belfry column with stepped plinth, fluted shaft & bell-capital.
                _add_box_defocus(cx - hw * 1.38, r.position.y, cx + hw * 1.38, r.position.y + r.size.y * 0.11, pad, halo, core)
                _add_box_defocus(cx - hw * 0.92, r.position.y + r.size.y * 0.10, cx + hw * 0.92, r.end.y - r.size.y * 0.12, pad, halo, core)
                _add_box_defocus(cx - hw * 1.32, r.end.y - r.size.y * 0.12, cx + hw * 1.32, r.end.y, pad, halo, core)
                _add_seg(Vector2(rim_x, r.position.y + r.size.y * 0.08), Vector2(rim_x, r.end.y - r.size.y * 0.10), maxf(2.0, pad * 0.65), rim)
                for fy: float in [0.28, 0.52, 0.74]:
                    var py := r.position.y + r.size.y * fy
                    _add_seg(Vector2(cx - hw * 0.85, py), Vector2(cx + hw * 0.85, py), maxf(1.6, pad * 0.45), acc)
            "rain_foundry":
                # Riveted foundry girder stanchion with cross-braces & bolt flange studs.
                var fl_w := hw * 0.32
                _add_box_defocus(cx - hw, r.position.y, cx - hw + fl_w, r.end.y, pad, halo, core)
                _add_box_defocus(cx + hw - fl_w, r.position.y, cx + hw, r.end.y, pad, halo, core)
                for bi in 5:
                    var y0 := lerpf(r.position.y + r.size.y * 0.06, r.end.y - r.size.y * 0.06, float(bi) / 5.0)
                    var y1 := lerpf(r.position.y + r.size.y * 0.06, r.end.y - r.size.y * 0.06, float(bi + 1) / 5.0)
                    _add_seg(Vector2(cx - hw * 0.75, y0), Vector2(cx + hw * 0.75, y1), maxf(4.5, hw * 0.24), core)
                    _add_seg(Vector2(cx + hw * 0.75, y0), Vector2(cx - hw * 0.75, y1), maxf(4.5, hw * 0.24), core)
                    _add_disc(Vector2(cx - hw * 0.85, (y0 + y1) * 0.5), maxf(2.0, pad * 0.55), acc, 6)
                _add_seg(Vector2(rim_x, r.position.y), Vector2(rim_x, r.end.y), maxf(2.2, pad * 0.65), rim)
            "salt_archive":
                # Gothic archive rib-pier with clustered colonnettes & carved cornice molding.
                _add_box_defocus(cx - hw * 0.82, r.position.y, cx + hw * 0.82, r.end.y, pad, halo, core)
                _add_box_defocus(cx - hw * 1.24, r.position.y + r.size.y * 0.14, cx + hw * 1.24, r.position.y + r.size.y * 0.20, pad, halo, core)
                _add_box_defocus(cx - hw * 1.20, r.end.y - r.size.y * 0.16, cx + hw * 1.20, r.end.y - r.size.y * 0.10, pad, halo, core)
                for rx_off: float in [-0.46, 0.0, 0.46]:
                    _add_seg(Vector2(cx + hw * rx_off, r.position.y + r.size.y * 0.04), Vector2(cx + hw * rx_off, r.end.y - r.size.y * 0.04), maxf(2.0, pad * 0.5), rim)
            "string_greenhouse":
                # Braided greenhouse canopy bough with twin twisting trunks & side branch spurs.
                var prev_a := Vector2(cx - hw * 0.52, r.position.y)
                var prev_b := Vector2(cx + hw * 0.52, r.position.y)
                for seg in 6:
                    var t := float(seg + 1) / 6.0
                    var y := lerpf(r.position.y, r.end.y, t)
                    var twist := sin(t * PI * 2.2) * hw * 0.58 * flip
                    var na := Vector2(cx - twist, y)
                    var nb := Vector2(cx + twist, y)
                    _add_seg(prev_a, na, hw * 0.85 + pad, halo)
                    _add_seg(prev_b, nb, hw * 0.78 + pad, halo)
                    _add_seg(prev_a, na, hw * 0.68, core)
                    _add_seg(prev_b, nb, hw * 0.60, core)
                    _add_seg(prev_a, na, maxf(1.8, pad * 0.5), rim)
                    prev_a = na; prev_b = nb
            "obsidian_pilgrim":
                # Jagged fractured basalt monolith with stepped volcanic cleavage planes.
                var pts := [
                    Vector2(cx - hw * 1.15, r.end.y),
                    Vector2(cx - hw * 0.92, r.position.y + r.size.y * 0.62),
                    Vector2(cx - hw * 1.28, r.position.y + r.size.y * 0.34),
                    Vector2(cx - hw * 0.60, r.position.y),
                    Vector2(cx + hw * 0.78, r.position.y + r.size.y * 0.08),
                    Vector2(cx + hw * 1.18, r.position.y + r.size.y * 0.44),
                    Vector2(cx + hw * 0.88, r.position.y + r.size.y * 0.74),
                    Vector2(cx + hw * 1.22, r.end.y),
                ]
                _add_quad(pts[0] - Vector2(pad, 0), pts[3] - Vector2(pad, pad), pts[4] + Vector2(pad, -pad), pts[7] + Vector2(pad, 0), halo)
                _add_quad(pts[0], pts[1], pts[6], pts[7], core)
                _add_quad(pts[1], pts[2], pts[5], pts[6], core)
                _add_quad(pts[2], pts[3], pts[4], pts[5], core)
                _add_seg(pts[3], pts[2], maxf(2.0, pad * 0.6), rim)
                _add_seg(pts[2], pts[1], maxf(1.8, pad * 0.55), acc)
            _:
                # Inlaid silent-crown spire buttress with soaring taper & lancet relief.
                var top_l := Vector2(cx - hw * 0.42, r.position.y)
                var top_r := Vector2(cx + hw * 0.42, r.position.y)
                var bot_l := Vector2(cx - hw * 1.18, r.end.y)
                var bot_r := Vector2(cx + hw * 1.18, r.end.y)
                _add_quad(top_l - Vector2(pad, pad), top_r + Vector2(pad, -pad), bot_r + Vector2(pad, pad), bot_l - Vector2(pad, -pad), halo)
                _add_quad(top_l, top_r, bot_r, bot_l, core)
                _add_seg(top_l if flip > 0.0 else top_r, bot_l if flip > 0.0 else bot_r, maxf(2.2, pad * 0.65), rim)
                _add_seg(Vector2(cx, r.position.y + r.size.y * 0.14), Vector2(cx, r.end.y - r.size.y * 0.18), maxf(1.8, pad * 0.45), acc)

    func _draw_hanging(r: Rect2, flip: float, pad: float, halo: Color, core: Color, rim: Color, acc: Color, sway_px: float) -> void:
        var top := Vector2(r.position.x + r.size.x * 0.5, r.position.y)
        var head := Vector2(top.x + sway_px * 0.45, r.position.y + r.size.y * 0.68)
        var rad := minf(r.size.x * 0.34, r.size.y * 0.22)
        _add_seg(top, head, maxf(4.0, pad * 1.4), halo)
        _add_seg(top, head, maxf(2.6, pad * 0.8), core)
        match theme_id:
            "moss_cavern":
                # Hanging bronze censer silhouette with domed bell-cap & finial spire.
                _add_disc(head, rad + pad, halo, 10)
                _add_disc(head, rad, core, 10)
                _add_tri(head + Vector2(-rad * 0.9, -rad * 0.2), head + Vector2(0.0, -rad * 1.35), head + Vector2(rad * 0.9, -rad * 0.2), core)
                _add_tri(head + Vector2(-rad * 0.45, rad * 0.75), head + Vector2(0.0, rad * 1.65), head + Vector2(rad * 0.45, rad * 0.75), core)
                _add_seg(head + Vector2(-rad * 0.85, 0.0), head + Vector2(rad * 0.85, 0.0), maxf(2.0, pad * 0.55), acc)
                _add_seg(head + Vector2(-rad * flip * 0.7, -rad * 0.7), head + Vector2(-rad * flip * 0.8, rad * 0.5), maxf(1.8, pad * 0.5), rim)
            "rain_foundry":
                # Heavy foundry crane chain-hook & pulley sheave.
                _add_disc(head - Vector2(0.0, rad * 0.45), rad * 0.72 + pad * 0.6, halo, 10)
                _add_disc(head - Vector2(0.0, rad * 0.45), rad * 0.72, core, 10)
                var h0 := head + Vector2(0.0, rad * 0.15)
                var h1 := head + Vector2(rad * 0.65 * flip, rad * 0.95)
                var h2 := head + Vector2(-rad * 0.18 * flip, rad * 1.50)
                var h3 := head + Vector2(-rad * 0.82 * flip, rad * 0.82)
                _add_seg(h0, h1, rad * 0.42, core); _add_seg(h1, h2, rad * 0.44, core); _add_seg(h2, h3, rad * 0.34, core)
                _add_seg(h0, h1, maxf(1.8, pad * 0.5), rim); _add_disc(head - Vector2(0.0, rad * 0.45), rad * 0.25, acc, 6)
            "salt_archive":
                # Hanging gothic scroll banner with roller bar & notched tail.
                var bw := rad * 1.05
                var bar_y := head.y - rad * 1.05
                _add_box_defocus(head.x - bw * 1.3, bar_y - 3.5, head.x + bw * 1.3, bar_y + 3.5, pad * 0.6, halo, core)
                _add_box_defocus(head.x - bw, bar_y + 3.0, head.x + bw, head.y + rad * 1.05, pad * 0.8, halo, core)
                _add_tri(Vector2(head.x - bw, head.y + rad * 1.05), Vector2(head.x - bw * 0.35, head.y + rad * 1.75), Vector2(head.x, head.y + rad * 1.05), core)
                _add_tri(Vector2(head.x, head.y + rad * 1.05), Vector2(head.x + bw * 0.35, head.y + rad * 1.75), Vector2(head.x + bw, head.y + rad * 1.05), core)
                _add_seg(Vector2(head.x - bw * flip, bar_y), Vector2(head.x - bw * flip, head.y + rad * 1.05), maxf(2.0, pad * 0.55), rim)
                _add_disc(head + Vector2(0.0, rad * 0.25), rad * 0.30, acc, 7)
            "string_greenhouse":
                # Ribbed greenhouse spore-lantern with botanical calyx petals & warm core.
                _add_disc(head, rad * 1.15 + pad, halo, 10)
                _add_disc(head, rad * 0.92, core, 10)
                _add_disc(head, rad * 0.48, Color(acc.r, acc.g, acc.b, acc.a * 0.72), 8)
                for s_dir: float in [-1.0, 1.0]:
                    _add_tri(head + Vector2(0.0, -rad * 0.95), head + Vector2(s_dir * rad * 1.25, -rad * 0.15), head + Vector2(s_dir * rad * 0.45, rad * 0.35), core)
                    _add_seg(head + Vector2(0.0, -rad * 0.95), head + Vector2(s_dir * rad * 1.18, -rad * 0.15), maxf(1.8, pad * 0.45), rim)
            "obsidian_pilgrim":
                # Spiked iron pilgrim brazier cage & chain links.
                _add_quad(head + Vector2(-rad * 1.15, -rad * 0.55), head + Vector2(rad * 1.15, -rad * 0.55), head + Vector2(rad * 0.65, rad * 0.85), head + Vector2(-rad * 0.65, rad * 0.85), halo)
                _add_quad(head + Vector2(-rad * 0.95, -rad * 0.45), head + Vector2(rad * 0.95, -rad * 0.45), head + Vector2(rad * 0.52, rad * 0.72), head + Vector2(-rad * 0.52, rad * 0.72), core)
                _add_disc(head + Vector2(0.0, -rad * 0.18), rad * 0.46, acc, 7)
                _add_seg(head + Vector2(-rad * 0.95, -rad * 0.45), head + Vector2(rad * 0.95, -rad * 0.45), maxf(2.0, pad * 0.55), rim)
            _:
                # Inlaid silent-crown silver tuning pendant & crimson silk ribbon tail.
                _add_disc(head, rad * 0.92 + pad * 0.7, halo, 10)
                _add_disc(head, rad * 0.76, core, 10)
                _add_tri(head + Vector2(-rad * 0.36, rad * 0.5), head + Vector2(0.0, rad * 2.1), head + Vector2(rad * 0.36, rad * 0.5), core)
                _add_seg(head + Vector2(-rad * 0.82, -rad * 0.15), head + Vector2(rad * 0.82, -rad * 0.15), maxf(1.8, pad * 0.5), rim)
                _add_seg(head + Vector2(0.0, rad * 0.55), head + Vector2(sway_px * 0.7, rad * 2.2), maxf(2.2, pad * 0.55), acc)


static func attach(art: Node2D, theme: String, chapter: Dictionary, manifest: Dictionary) -> Node2D:
    var rooms: Array = chapter.get("map_rooms", [])
    if rooms.is_empty():
        return null
    var occluders := new()
    occluders.name = "WorldForegroundOccluders"
    occluders.configure(art, theme, chapter, manifest)
    art.add_child(occluders)
    return occluders


func occluder_count() -> int:
    var a := _doorway_plane.items.size() if _doorway_plane != null else 0
    var b := _ultra_plane.items.size() if _ultra_plane != null else 0
    return a + b


func arch_silhouette_count() -> int:
    var a := _doorway_arch_plane.items.size() if _doorway_arch_plane != null else 0
    var b := _ultra_arch_plane.items.size() if _ultra_arch_plane != null else 0
    return a + b


func configure(art: Node2D, theme: String, chapter: Dictionary, manifest: Dictionary) -> void:
    theme_id = theme if THEME_VELVET.has(theme) else "moss_cavern"
    sync_redraw_count = 0
    _decor_tex = art._texture("res://assets/sprites/flat_maps/" + theme_id + "/decor_atlas.png")
    _decor_rects.clear()
    for entry in manifest.get("decorations", []):
        if entry is Dictionary:
            var r: Array = entry.get("region", [])
            if r.size() == 4:
                _decor_rects.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])))
    if _decor_tex == null or _decor_rects.size() < 6:
        return

    var spec: Dictionary = THEME_VELVET[theme_id]
    _mat_doorway = _build_defocus_material(spec, 2.35, 0.30)
    _mat_ultra = _build_defocus_material(spec, 4.65, 0.22)

    _doorway_plane = DefocusPlane.new()
    _doorway_plane.name = "ForegroundDoorwayPlane"
    _doorway_plane.z_as_relative = false
    _doorway_plane.z_index = 16
    _doorway_plane.parallax = Vector2(1.36, 1.18)
    _doorway_plane.tex = _decor_tex
    _doorway_plane.decor_rects = _decor_rects
    _doorway_plane.material = _mat_doorway
    add_child(_doorway_plane)

    _doorway_arch_plane = ArchSilhouettePlane.new()
    _doorway_arch_plane.name = "ForegroundDoorwayArchPlane"
    _doorway_arch_plane.z_as_relative = false
    _doorway_arch_plane.z_index = 16
    _doorway_arch_plane.parallax = Vector2(1.36, 1.18)
    _doorway_arch_plane.theme_id = theme_id
    _doorway_arch_plane.ink_color = spec.ink
    _doorway_arch_plane.rim_color = spec.rim
    _doorway_arch_plane.accent_color = spec.accent
    _doorway_arch_plane.blur_pad = 3.2
    add_child(_doorway_arch_plane)

    _ultra_plane = DefocusPlane.new()
    _ultra_plane.name = "ForegroundUltraNearPlane"
    _ultra_plane.z_as_relative = false
    _ultra_plane.z_index = 19
    _ultra_plane.parallax = Vector2(1.52, 1.26)
    _ultra_plane.tex = _decor_tex
    _ultra_plane.decor_rects = _decor_rects
    _ultra_plane.material = _mat_ultra
    add_child(_ultra_plane)

    _ultra_arch_plane = ArchSilhouettePlane.new()
    _ultra_arch_plane.name = "ForegroundUltraArchPlane"
    _ultra_arch_plane.z_as_relative = false
    _ultra_arch_plane.z_index = 19
    _ultra_arch_plane.parallax = Vector2(1.52, 1.26)
    _ultra_arch_plane.theme_id = theme_id
    _ultra_arch_plane.ink_color = spec.ink
    _ultra_arch_plane.rim_color = spec.rim
    _ultra_arch_plane.accent_color = spec.accent
    _ultra_arch_plane.blur_pad = 5.4
    add_child(_ultra_arch_plane)

    _bokeh_plane = BokehPlane.new()
    _bokeh_plane.name = "ForegroundBokehPlane"
    _bokeh_plane.z_as_relative = false
    _bokeh_plane.z_index = 19
    _bokeh_plane.parallax = Vector2(1.52, 1.26)
    _bokeh_plane.material = _shared_bokeh_material()
    _bokeh_plane.glow_tex = _shared_bokeh_texture()
    add_child(_bokeh_plane)

    _populate_descriptors(chapter, spec)


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree() and is_visible_in_tree():
        _last_canvas_origin = Vector2(INF, INF)
        if _doorway_plane != null:
            _sync_view(0.0, true)


func _ready() -> void:
    _sync_view(0.0, true)


func _process(delta: float) -> void:
    if _doorway_plane == null or not is_inside_tree() or not is_visible_in_tree():
        return
    _sync_view(delta, false)


func _sync_view(delta: float, force: bool) -> void:
    var vp := get_viewport()
    if vp == null:
        return
    var host := LEVEL_HOST.of(self)
    if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
        return
    var paused := _host_pauses(host)
    if paused and not force:
        return

    var motion_enabled := DECORATIVE_MOTION.enabled
    var motion_tick := false
    if motion_enabled and not paused and is_finite(delta) and delta > 0.0:
        var step := minf(delta, 0.1)
        _motion_accum += step
        if _motion_accum + 0.00001 >= MOTION_STEP_SEC:
            _elapsed += _motion_accum
            _motion_accum = 0.0
            motion_tick = true
    else:
        _motion_accum = 0.0

    var screen_rect := get_viewport_rect()
    var vp_size := screen_rect.size
    if vp_size.x <= 0.0 or vp_size.y <= 0.0:
        return
    var canvas_xform := vp.get_canvas_transform()
    if absf(canvas_xform.determinant()) <= 0.0001:
        return
    var canvas_origin := canvas_xform.origin
    var canvas_scale := canvas_xform.get_scale()
    var foci := _collect_screen_foci(host, canvas_xform, vp_size)
    var f_hash := _hash_foci(foci)

    var camera_moved := canvas_origin.distance_squared_to(_last_canvas_origin) > 0.25 \
        or not canvas_scale.is_equal_approx(_last_canvas_scale) \
        or not vp_size.is_equal_approx(_last_viewport_size)
    var focus_changed := f_hash != _last_focus_hash or motion_enabled != _last_motion_enabled
    if not force and not camera_moved and not focus_changed and not motion_tick:
        return

    _last_canvas_origin = canvas_origin
    _last_canvas_scale = canvas_scale
    _last_viewport_size = vp_size
    _last_focus_hash = f_hash
    _last_motion_enabled = motion_enabled

    var inv_canvas := canvas_xform.affine_inverse()
    var cam_center := inv_canvas * (vp_size * 0.5)
    var cam_scale := Vector2(maxf(0.1, absf(canvas_scale.x)), maxf(0.1, absf(canvas_scale.y)))

    _update_focus_uniforms(_mat_doorway, foci, motion_enabled)
    _update_focus_uniforms(_mat_ultra, foci, motion_enabled)

    _doorway_plane.global_transform = inv_canvas
    _doorway_plane.cam_center = cam_center
    _doorway_plane.cam_scale = cam_scale
    _doorway_plane.viewport_size = vp_size
    _doorway_plane.sway_time = _elapsed
    _doorway_plane.queue_redraw()

    if _doorway_arch_plane != null:
        _doorway_arch_plane.global_transform = inv_canvas
        _doorway_arch_plane.cam_center = cam_center
        _doorway_arch_plane.cam_scale = cam_scale
        _doorway_arch_plane.viewport_size = vp_size
        _doorway_arch_plane.sway_time = _elapsed
        _doorway_arch_plane.focus_points = foci
        _doorway_arch_plane.reduced_motion = not motion_enabled
        _doorway_arch_plane.queue_redraw()

    _ultra_plane.global_transform = inv_canvas
    _ultra_plane.cam_center = cam_center
    _ultra_plane.cam_scale = cam_scale
    _ultra_plane.viewport_size = vp_size
    _ultra_plane.sway_time = _elapsed
    _ultra_plane.queue_redraw()

    if _ultra_arch_plane != null:
        _ultra_arch_plane.global_transform = inv_canvas
        _ultra_arch_plane.cam_center = cam_center
        _ultra_arch_plane.cam_scale = cam_scale
        _ultra_arch_plane.viewport_size = vp_size
        _ultra_arch_plane.sway_time = _elapsed
        _ultra_arch_plane.focus_points = foci
        _ultra_arch_plane.reduced_motion = not motion_enabled
        _ultra_arch_plane.queue_redraw()

    _bokeh_plane.global_transform = inv_canvas
    _bokeh_plane.cam_center = cam_center
    _bokeh_plane.cam_scale = cam_scale
    _bokeh_plane.viewport_size = vp_size
    _bokeh_plane.elapsed = _elapsed
    _bokeh_plane.queue_redraw()
    sync_redraw_count += 1


func _update_focus_uniforms(mat: ShaderMaterial, foci: Array[Vector2], motion_enabled: bool) -> void:
    if mat == null:
        return
    var packed: Array[Vector2] = []
    packed.resize(8)
    var count := mini(foci.size(), 8)
    for i in 8:
        packed[i] = foci[i] if i < count else Vector2(-99999.0, -99999.0)
    mat.set_shader_parameter("focus_points", packed)
    mat.set_shader_parameter("focus_count", count)
    mat.set_shader_parameter("reduced_motion", 0.0 if motion_enabled else 1.0)


func _collect_screen_foci(host: Node, canvas_xform: Transform2D, vp_size: Vector2) -> Array[Vector2]:
    var out: Array[Vector2] = []
    if is_instance_valid(host) and _host_props.get("player", false):
        var player_var: Variant = host.get("player")
        if player_var is Node2D and is_instance_valid(player_var) and (player_var as Node2D).is_visible_in_tree():
            var p_node := player_var as Node2D
            out.append(canvas_xform * (p_node.global_position + PLAYER_CENTER_OFFSET))
    var tree := get_tree()
    if tree == null:
        return out
    var screen_guard := Rect2(Vector2.ZERO, vp_size).grow(CLEAR_RADIUS_PX + 64.0)
    var has_host := is_instance_valid(host)
    for enemy in tree.get_nodes_in_group("enemy"):
        if out.size() >= 8:
            break
        if not (enemy is Node2D):
            continue
        var e_node := enemy as Node2D
        if not is_instance_valid(e_node) or e_node.is_queued_for_deletion() or not e_node.visible:
            continue
        if has_host and not LEVEL_HOST.owns(host, e_node):
            continue
        if e_node.has_meta("world_residency_active") and e_node.get_meta("world_residency_active", true) == false:
            continue
        if e_node.get("dying") == true:
            continue
        var state_val: Variant = e_node.get("state")
        var state_str := String(state_val) if state_val != null else ""
        var is_boss: bool = (e_node.get("is_boss") == true)
        var active: bool = is_boss or ACTIVE_ENEMY_STATES.has(state_str)
        if not active and (e_node.get("engage_announced") == true):
            var dec_val: Variant = e_node.get("last_ai_decision")
            var dec_str := String(dec_val) if dec_val != null else ""
            active = not CALM_ENEMY_DECISIONS.has(dec_str)
        if not active:
            continue
        var sp := canvas_xform * (e_node.global_position + Vector2(0.0, -28.0))
        if screen_guard.has_point(sp):
            out.append(sp)
    return out


func _hash_foci(foci: Array[Vector2]) -> int:
    var h := foci.size() * 31
    for p in foci:
        h = h * 131 + int(roundf(p.x * 0.5)) * 17 + int(roundf(p.y * 0.5))
    return h


func _host_pauses(host: Node) -> bool:
    if not is_instance_valid(host) or host.is_queued_for_deletion():
        return false
    var hid := host.get_instance_id()
    if _cached_host_id != hid:
        _cached_host_id = hid
        _host_props.clear()
        for info in host.get_property_list():
            _host_props[String(info.name)] = true
    if _host_props.get("world_loading", false) and host.get("world_loading") == true:
        return true
    if _host_props.get("chapter_transitioning", false) and host.get("chapter_transitioning") == true:
        return true
    if _host_props.get("active_overlay", false):
        var ov: Variant = host.get("active_overlay")
        if ov is String and not ov.is_empty():
            return true
    if _host_props.get("player", false):
        var p: Variant = host.get("player")
        if p is Object and is_instance_valid(p):
            var hp: Variant = p.get("hp")
            if (hp is int or hp is float) and float(hp) <= 0.0:
                return true
    return false


func _populate_descriptors(chapter: Dictionary, spec: Dictionary) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("fg_occluders|%s|%s" % [theme_id, String(chapter.get("id", ""))])
    var rooms: Array[Dictionary] = []
    var boss_rects: Array[Rect2] = []
    var boss_data: Variant = chapter.get("boss", {})
    var boss_pos := Vector2(-99999.0, -99999.0)
    if boss_data is Dictionary and (boss_data as Dictionary).has("position"):
        var bp: Array = (boss_data as Dictionary).get("position", [])
        if bp.size() >= 2:
            boss_pos = Vector2(float(bp[0]), float(bp[1]))

    for raw_room in chapter.get("map_rooms", []):
        if not (raw_room is Dictionary):
            continue
        var box: Array = raw_room.get("layout_rect", [])
        if box.size() != 4:
            continue
        var rect := Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
        var rid := String(raw_room.get("id", ""))
        var is_boss_room := rect.has_point(boss_pos)
        for hint in BOSS_ROOM_HINTS:
            if rid.contains(hint):
                is_boss_room = true
                break
        if is_boss_room:
            boss_rects.append(rect.grow(80.0))
        rooms.append({"id": rid, "rect": rect, "boss": is_boss_room})

    # 1. Cross-room doorway giant pillars (z = 16, 1.36x parallax, 440~560px tall).
    var doorway_points: Array[Vector2] = []
    var pier_idx := int(spec.pier)
    for i in rooms.size():
        for j in range(i + 1, rooms.size()):
            var ra: Rect2 = rooms[i].rect
            var rb: Rect2 = rooms[j].rect
            if bool(rooms[i].boss) and bool(rooms[j].boss):
                continue
            var seam_x := INF
            if absf(ra.end.x - rb.position.x) <= 96.0:
                seam_x = (ra.end.x + rb.position.x) * 0.5
            elif absf(rb.end.x - ra.position.x) <= 96.0:
                seam_x = (rb.end.x + ra.position.x) * 0.5
            if not is_finite(seam_x):
                continue
            var ov_top := maxf(ra.position.y, rb.position.y)
            var ov_bot := minf(ra.end.y, rb.end.y)
            if ov_bot - ov_top < 110.0:
                continue
            var pt := Vector2(seam_x, lerpf(ov_top, ov_bot, 0.56))
            var inside_boss := false
            for br in boss_rects:
                if br.grow(-120.0).has_point(pt):
                    inside_boss = true
                    break
            if inside_boss:
                continue
            var duplicate := false
            for prev in doorway_points:
                if prev.distance_to(pt) < 420.0:
                    duplicate = true
                    break
            if duplicate:
                continue
            doorway_points.append(pt)
            var pier_h := rng.randf_range(445.0, 555.0)
            var flip_pier := rng.randi_range(0, 1) == 1
            var pier_phase := rng.randf() * TAU
            _append_item(_doorway_plane.items, pier_idx, pt, pier_h, 0.50,
                flip_pier, 0.88, 0.95, 0.0, pier_phase)
            if _doorway_arch_plane != null:
                _doorway_arch_plane.items.append({
                    "role": "pillar",
                    "anchor": pt + Vector2(-42.0 if flip_pier else 42.0, 0.0),
                    "width": rng.randf_range(64.0, 86.0),
                    "height": pier_h * 1.04,
                    "align_y": 0.50,
                    "flip_h": flip_pier,
                    "alpha": 0.82,
                    "rim": 0.92,
                    "sway": 0.0,
                    "phase": pier_phase,
                })

    # 2. Sanctuary & NPC theatrical upper-right / corner foreground framing (1.36x & 1.52x).
    var focal_anchors: Array[Vector2] = []
    for s in chapter.get("save_points", []):
        if s is Dictionary and (s as Dictionary).get("position", []).size() >= 2:
            var sp: Array = (s as Dictionary).get("position", [])
            focal_anchors.append(Vector2(float(sp[0]), float(sp[1])))
    for n in chapter.get("npcs", []):
        if n is Dictionary and (n as Dictionary).get("position", []).size() >= 2:
            var np: Array = (n as Dictionary).get("position", [])
            focal_anchors.append(Vector2(float(np[0]), float(np[1])))

    var placed_hangs: Array[Vector2] = []
    var hang_a := int(spec.hang_a)
    var hang_b := int(spec.hang_b)
    var corner_bot := int(spec.corner_bot)
    for fa in focal_anchors:
        var too_close := false
        for prev in placed_hangs:
            if prev.distance_to(fa) < 340.0:
                too_close = true
                break
        if too_close:
            continue
        var in_boss := false
        for br in boss_rects:
            if br.has_point(fa):
                in_boss = true
                break
        if in_boss:
            continue
        placed_hangs.append(fa)
        var est_cam := Vector2(fa.x, fa.y - 95.0)
        for rm_check in rooms:
            var rr: Rect2 = rm_check.rect
            if rr.grow(24.0).has_point(fa):
                var min_cx := rr.position.x + minf(512.0, rr.size.x * 0.5)
                var max_cx := maxf(min_cx, rr.end.x - minf(512.0, rr.size.x * 0.5))
                var min_cy := rr.position.y + minf(288.0, rr.size.y * 0.5)
                var max_cy := maxf(min_cy, rr.end.y - minf(288.0, rr.size.y * 0.5))
                est_cam = Vector2(clampf(fa.x, min_cx, max_cx), clampf(fa.y - 95.0, min_cy, max_cy))
                break
        # Upper-right 1.36x heavy hanging silhouette (crane hooks / bronze bell / banner / flower drape / bone chimes).
        var top_anchor := est_cam + Vector2(212.0, -252.0)
        var hang_phase := rng.randf() * TAU
        _append_item(_doorway_plane.items, hang_a, top_anchor, rng.randf_range(340.0, 415.0), 0.0,
            false, 0.88, 0.94, 3.2, hang_phase)
        if _doorway_arch_plane != null:
            _doorway_arch_plane.items.append({
                "role": "hanging",
                "anchor": est_cam + Vector2(-224.0, -256.0),
                "width": rng.randf_range(76.0, 98.0),
                "height": rng.randf_range(215.0, 270.0),
                "align_y": 0.0,
                "flip_h": true,
                "alpha": 0.80,
                "rim": 0.90,
                "sway": 3.0,
                "phase": hang_phase + 1.1,
            })
        # Ultra-near 1.52x corner defocus pair (bottom-right grounded silhouette & outer upper-right drape).
        _append_item(_ultra_plane.items, corner_bot, est_cam + Vector2(236.0, 224.0),
            rng.randf_range(235.0, 295.0), 1.0, true, 0.80, 0.74, 2.0, rng.randf() * TAU)
        var ultra_hang_phase := rng.randf() * TAU
        _append_item(_ultra_plane.items, hang_b, est_cam + Vector2(-246.0, -238.0),
            rng.randf_range(275.0, 335.0), 0.0, true, 0.74, 0.68, 3.8, ultra_hang_phase)
        if _ultra_arch_plane != null:
            _ultra_arch_plane.items.append({
                "role": "hanging",
                "anchor": est_cam + Vector2(248.0, -242.0),
                "width": rng.randf_range(88.0, 112.0),
                "height": rng.randf_range(220.0, 285.0),
                "align_y": 0.0,
                "flip_h": false,
                "alpha": 0.66,
                "rim": 0.72,
                "sway": 3.6,
                "phase": ultra_hang_phase + 0.8,
            })

    # 3. General grand-hall upper hangings & ultra-near corner silhouettes + bokeh motes across rooms.
    var bokeh_a: Color = spec.bokeh_a
    var bokeh_b: Color = spec.bokeh_b
    for rm in rooms:
        if bool(rm.boss):
            continue
        var r: Rect2 = rm.rect
        if r.size.x >= 680.0 and r.size.y >= 240.0:
            var mid := r.get_center()
            var near_existing := false
            for prev in placed_hangs:
                if prev.distance_to(mid) < 420.0:
                    near_existing = true
                    break
            if not near_existing:
                var h_variant := hang_a if rng.randf() < 0.68 else hang_b
                var side := 1.0 if rng.randi_range(0, 1) == 0 else -1.0
                var hx := mid.x + side * minf(260.0, r.size.x * 0.28)
                var hy := maxf(r.position.y - 24.0, mid.y - minf(260.0, r.size.y * 0.48))
                _append_item(_doorway_plane.items, h_variant, Vector2(hx, hy),
                    rng.randf_range(310.0, 405.0), 0.0, side < 0.0, 0.84, 0.88, 3.0, rng.randf() * TAU)
                _append_item(_ultra_plane.items, corner_bot,
                    Vector2(mid.x - side * minf(275.0, r.size.x * 0.30), r.end.y + 34.0),
                    rng.randf_range(240.0, 315.0), 1.0, side > 0.0, 0.76, 0.68, 1.8, rng.randf() * TAU)
                if _doorway_arch_plane != null:
                    _doorway_arch_plane.items.append({
                        "role": "pillar",
                        "anchor": Vector2(mid.x - side * minf(295.0, r.size.x * 0.34), mid.y + 18.0),
                        "width": rng.randf_range(62.0, 82.0),
                        "height": rng.randf_range(380.0, 470.0),
                        "align_y": 0.50,
                        "flip_h": side > 0.0,
                        "alpha": 0.76,
                        "rim": 0.84,
                        "sway": 0.0,
                        "phase": rng.randf() * TAU,
                    })
                placed_hangs.append(mid)

        var mote_count := clampi(int(floor(r.size.x / 520.0)), 1, 3)
        for mi in mote_count:
            var mp := Vector2(
                rng.randf_range(r.position.x + 60.0, maxf(r.position.x + 61.0, r.end.x - 60.0)),
                rng.randf_range(r.position.y + 50.0, maxf(r.position.y + 51.0, r.end.y - 50.0))
            )
            _bokeh_plane.motes.append({
                "anchor": mp,
                "radius": rng.randf_range(13.0, 28.0),
                "phase": rng.randf() * TAU,
                "color": bokeh_a if (mi % 2 == 0) else bokeh_b,
            })


func _append_item(
    target: Array[Dictionary],
    variant: int,
    anchor: Vector2,
    height: float,
    align_y: float,
    flip_h: bool,
    alpha: float,
    rim: float,
    sway: float,
    phase: float
) -> void:
    if variant < 0 or variant >= _decor_rects.size():
        return
    var src := _decor_rects[variant]
    if not src.has_area():
        return
    var width := src.size.x * (height / src.size.y)
    target.append({
        "variant": variant,
        "anchor": anchor,
        "width": width,
        "height": height,
        "align_y": align_y,
        "flip_h": flip_h,
        "alpha": alpha,
        "rim": rim,
        "sway": sway,
        "phase": phase,
    })


func _build_defocus_material(spec: Dictionary, blur_px: float, rim_str: float) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = DEFOCUS_SHADER
    var tsize := Vector2(_decor_tex.get_size())
    var regions: Array[Vector4] = []
    regions.resize(6)
    for i in 6:
        var r := _decor_rects[mini(i, _decor_rects.size() - 1)]
        regions[i] = Vector4(r.position.x / tsize.x, r.position.y / tsize.y, r.end.x / tsize.x, r.end.y / tsize.y)
    mat.set_shader_parameter("region_uv", regions[0])
    mat.set_shader_parameter("atlas_regions", regions)
    mat.set_shader_parameter("atlas_region_count", mini(_decor_rects.size(), 6))
    mat.set_shader_parameter("blur_radius_px", blur_px)
    mat.set_shader_parameter("velvet_ink", spec.ink)
    mat.set_shader_parameter("rim_color", spec.rim)
    mat.set_shader_parameter("rim_strength", rim_str)
    mat.set_shader_parameter("clear_radius", CLEAR_RADIUS_PX)
    mat.set_shader_parameter("min_occlusion_alpha", MIN_OCCLUDED_ALPHA)
    return mat


static func _shared_bokeh_material() -> CanvasItemMaterial:
    if _bokeh_additive_mat == null:
        _bokeh_additive_mat = CanvasItemMaterial.new()
        _bokeh_additive_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    return _bokeh_additive_mat


static func _shared_bokeh_texture() -> GradientTexture2D:
    if _bokeh_tex == null:
        var grad := Gradient.new()
        grad.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
        grad.colors = PackedColorArray([
            Color(1.0, 1.0, 1.0, 0.65),
            Color(1.0, 1.0, 1.0, 0.48),
            Color(1.0, 1.0, 1.0, 0.14),
            Color(1.0, 1.0, 1.0, 0.0),
        ])
        _bokeh_tex = GradientTexture2D.new()
        _bokeh_tex.width = 64
        _bokeh_tex.height = 64
        _bokeh_tex.fill = GradientTexture2D.FILL_RADIAL
        _bokeh_tex.fill_from = Vector2(0.5, 0.5)
        _bokeh_tex.fill_to = Vector2(1.0, 0.5)
        _bokeh_tex.gradient = grad
    return _bokeh_tex
