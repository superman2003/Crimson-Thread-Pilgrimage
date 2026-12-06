extends Node2D
## Renders 1.36x (z=16) and 1.52x (z=19) hand-drawn defocused foreground pillars,
## ceiling hangings, and subtle bokeh motes via viewport-culled draw batches.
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


class DefocusPlane extends Node2D:
    var tex: Texture2D
    var decor_rects: Array[Rect2] = []
    var items: Array[Dictionary] = []
    var parallax := Vector2(1.36, 1.18)
    var cam_center := Vector2.ZERO
    var cam_scale := Vector2(1.25, 1.25)
    var viewport_size := Vector2(1280.0, 720.0)
    var sway_time := 0.0

    func _draw() -> void:
        if tex == null or decor_rects.is_empty() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
            return
        var tsize := Vector2(tex.get_size())
        if tsize.x <= 0.0 or tsize.y <= 0.0:
            return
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
            draw_polygon(
                PackedVector2Array([
                    dest.position,
                    Vector2(dest.end.x, dest.position.y),
                    dest.end,
                    Vector2(dest.position.x, dest.end.y),
                ]),
                PackedColorArray([meta, meta, meta, meta]),
                PackedVector2Array([
                    Vector2(u0, v0),
                    Vector2(u1, v0),
                    Vector2(u1, v1),
                    Vector2(u0, v1),
                ]),
                tex
            )


class BokehPlane extends Node2D:
    var glow_tex: Texture2D
    var motes: Array[Dictionary] = []
    var parallax := Vector2(1.52, 1.26)
    var cam_center := Vector2.ZERO
    var cam_scale := Vector2(1.25, 1.25)
    var viewport_size := Vector2(1280.0, 720.0)
    var elapsed := 0.0

    func _draw() -> void:
        if glow_tex == null or motes.is_empty() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
            return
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
            draw_texture_rect(glow_tex, rect, false, m.color)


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


func configure(art: Node2D, theme: String, chapter: Dictionary, manifest: Dictionary) -> void:
    theme_id = theme if THEME_VELVET.has(theme) else "moss_cavern"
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

    _ultra_plane = DefocusPlane.new()
    _ultra_plane.name = "ForegroundUltraNearPlane"
    _ultra_plane.z_as_relative = false
    _ultra_plane.z_index = 19
    _ultra_plane.parallax = Vector2(1.52, 1.26)
    _ultra_plane.tex = _decor_tex
    _ultra_plane.decor_rects = _decor_rects
    _ultra_plane.material = _mat_ultra
    add_child(_ultra_plane)

    _bokeh_plane = BokehPlane.new()
    _bokeh_plane.name = "ForegroundBokehPlane"
    _bokeh_plane.z_as_relative = false
    _bokeh_plane.z_index = 19
    _bokeh_plane.parallax = Vector2(1.52, 1.26)
    _bokeh_plane.material = _shared_bokeh_material()
    _bokeh_plane.glow_tex = _shared_bokeh_texture()
    add_child(_bokeh_plane)

    _populate_descriptors(chapter, spec)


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

    _ultra_plane.global_transform = inv_canvas
    _ultra_plane.cam_center = cam_center
    _ultra_plane.cam_scale = cam_scale
    _ultra_plane.viewport_size = vp_size
    _ultra_plane.sway_time = _elapsed
    _ultra_plane.queue_redraw()

    _bokeh_plane.global_transform = inv_canvas
    _bokeh_plane.cam_center = cam_center
    _bokeh_plane.cam_scale = cam_scale
    _bokeh_plane.viewport_size = vp_size
    _bokeh_plane.elapsed = _elapsed
    _bokeh_plane.queue_redraw()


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
            _append_item(_doorway_plane.items, pier_idx, pt, pier_h, 0.50,
                rng.randi_range(0, 1) == 1, 0.88, 0.95, 0.0, rng.randf() * TAU)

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
        _append_item(_doorway_plane.items, hang_a, top_anchor, rng.randf_range(340.0, 415.0), 0.0,
            false, 0.88, 0.94, 3.2, rng.randf() * TAU)
        # Ultra-near 1.52x corner defocus pair (bottom-right grounded silhouette & outer upper-right drape).
        _append_item(_ultra_plane.items, corner_bot, est_cam + Vector2(236.0, 224.0),
            rng.randf_range(235.0, 295.0), 1.0, true, 0.80, 0.74, 2.0, rng.randf() * TAU)
        _append_item(_ultra_plane.items, hang_b, est_cam + Vector2(-246.0, -238.0),
            rng.randf_range(275.0, 335.0), 0.0, true, 0.74, 0.68, 3.8, rng.randf() * TAU)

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
