extends Node2D
## W04 / R8-5 / R15-1: disguised secret seam micro-masonry, six-chapter material
## bevel edge chips, recessed inner mortar shadow depth, and 2 deterministic
## crevice-draft dust motes within <= 14px (zero concentric rings or spoiler halos).
## Dims once the hidden room has been found.
const LIGHT := Color("f3d9a0")
const SEAM_SHADOW := Color(0.05, 0.06, 0.08, 1.0)
const MORTAR_DEEP := Color(0.02, 0.03, 0.04, 1.0)
const MAX_MOTE_SEAM_OFFSET := 14.0
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const SECRET_SEAL_ART := preload("res://scripts/world_secret_seal_art.gd")
const MATERIAL_STYLES := {
    "ch01": {"kind": "moss", "tint": Color("c1d5a2"), "chip": Color(0.24, 0.28, 0.22, 1.0)},
    "ch02": {"kind": "steam", "tint": Color("e7b58c"), "chip": Color(0.32, 0.25, 0.21, 1.0)},
    "ch03": {"kind": "paper", "tint": Color("e5d5af"), "chip": Color(0.36, 0.33, 0.27, 1.0)},
    "ch04": {"kind": "root", "tint": Color("b7d5a3"), "chip": Color(0.24, 0.25, 0.19, 1.0)},
    "ch05": {"kind": "ash", "tint": Color("b7b8d3"), "chip": Color(0.22, 0.23, 0.28, 1.0)},
    "ch06": {"kind": "thread", "tint": Color("d9bfda"), "chip": Color(0.30, 0.23, 0.30, 1.0)},
}
const DEFAULT_STYLE := {"kind": "thread", "tint": LIGHT, "chip": Color(0.28, 0.24, 0.26, 1.0)}
var _cached_style: Dictionary = {}
var _cached_region := ""
var clue_id := ""
var found := false:
    set(value):
        found=value
        if is_inside_tree():
            set_process(not found and is_visible_in_tree())
            queue_redraw()
var elapsed := 0.0
var _motion := DECORATIVE_MOTION.new()
var _last_motion_enabled := true
var crack: PackedVector2Array
var _micro_splits: Array[PackedVector2Array] = []
var _grain_offsets: PackedVector2Array = PackedVector2Array()
var _seam_chips: Array[Dictionary] = []
var _mote_seeds: Array[Dictionary] = []

func _ready() -> void:
    z_index = 3
    _last_motion_enabled = DECORATIVE_MOTION.enabled
    set_process(not found and is_visible_in_tree())
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(clue_id)
    crack = PackedVector2Array()
    for index in 6:
        crack.append(Vector2(rng.randf_range(-7.0, 7.0), -30.0 + index * 12.0))
    _micro_splits.clear()
    for branch_idx in [1, 3, 4]:
        var anchor: Vector2 = crack[branch_idx]
        var side := -1.0 if branch_idx % 2 == 1 else 1.0
        var tip := anchor + Vector2(side * rng.randf_range(5.5, 9.5), rng.randf_range(-5.0, 5.0))
        _micro_splits.append(PackedVector2Array([anchor, anchor.lerp(tip, 0.52) + Vector2(0.0, side * 1.4), tip]))
    _grain_offsets = PackedVector2Array([
        Vector2(rng.randf_range(-14.0, -9.0), -17.0),
        Vector2(rng.randf_range(9.0, 14.0), -2.0),
        Vector2(rng.randf_range(-13.0, -8.0), 15.0),
    ])
    _seam_chips.clear()
    for chip_idx in [1, 2, 3, 4]:
        var anchor: Vector2 = crack[chip_idx]
        var side := 1.0 if chip_idx % 2 == 0 else -1.0
        _seam_chips.append({
            "anchor": anchor,
            "side": side,
            "width": rng.randf_range(3.6, 5.4),
            "height": rng.randf_range(4.2, 6.6),
            "tilt": rng.randf_range(-1.8, 1.8),
        })
    _mote_seeds.clear()
    for mote_idx in 2:
        _mote_seeds.append({
            "seg": 1 if mote_idx == 0 else 3,
            "side": -1.0 if mote_idx == 0 else 1.0,
            "phase_offset": rng.randf_range(0.0, 1.0),
            "speed": rng.randf_range(0.22, 0.30),
            "wobble_phase": rng.randf_range(0.0, TAU),
        })

func _process(delta: float) -> void:
    if _last_motion_enabled != DECORATIVE_MOTION.enabled:
        _last_motion_enabled = DECORATIVE_MOTION.enabled
        queue_redraw()
    if not _motion.step(self, delta):
        return
    elapsed = fposmod(_motion.elapsed, 3600.0)
    queue_redraw()

func has_spoiler_glow_rings() -> bool:
    return false

func max_glow_radius() -> float:
    return 0.0

func micro_split_count() -> int:
    return _micro_splits.size()

func seam_chip_count() -> int:
    return _seam_chips.size()

func using_hand_drawn_art() -> bool:
    return SECRET_SEAL_ART.has_clue_seam_art(String(material_style().kind))

func crevice_mote_positions() -> PackedVector2Array:
    var out := PackedVector2Array()
    if found or crack.size() < 2:
        return out
    for seed_data in _mote_seeds:
        var seg := clampi(int(seed_data.seg), 0, crack.size() - 2)
        var t := fposmod(elapsed * float(seed_data.speed) + float(seed_data.phase_offset), 1.0)
        var seam_pt: Vector2 = crack[seg].lerp(crack[seg + 1], t)
        var side: float = float(seed_data.side)
        var arch := sin(PI * t)
        var lateral := side * (2.4 + 4.2 * arch) + sin(elapsed * 1.15 + float(seed_data.wobble_phase)) * 2.8
        var vertical := -3.6 * arch
        var offset := Vector2(lateral, vertical)
        if offset.length() > MAX_MOTE_SEAM_OFFSET - 1.5:
            offset = offset.normalized() * (MAX_MOTE_SEAM_OFFSET - 1.5)
        out.append(seam_pt + offset)
    return out

func _shifted_polyline(points: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
    var shifted := PackedVector2Array()
    shifted.resize(points.size())
    for i in points.size():
        shifted[i] = points[i] + delta
    return shifted

func _draw() -> void:
    var style := material_style()
    var kind := String(style.kind)
    var light: Color = style.tint
    var chip_base: Color = style.get("chip", DEFAULT_STYLE.chip)
    var motion_active := DECORATIVE_MOTION.enabled
    var strength := 0.28 if found else (0.62 + 0.16 * sin(elapsed * 1.9) if motion_active else 0.68)
    var slice := SECRET_SEAL_ART.clue_seam_slice(kind)
    if not slice.is_empty():
        var tex := slice.get("texture") as Texture2D
        var src_rect: Rect2 = slice.get("region", Rect2())
        if tex != null and src_rect.size.y > 0.0:
            var scale_factor := 76.0 / src_rect.size.y
            var draw_size := src_rect.size * scale_factor
            var dst := Rect2(-draw_size * 0.5, draw_size)
            var art_alpha := 0.42 if found else (clampf(0.84 + 0.10 * sin(elapsed * 1.9), 0.78, 0.94) if motion_active else 0.88)
            var art_mod := Color(0.76, 0.78, 0.80, art_alpha) if found else Color(1.0, 1.0, 1.0, art_alpha)
            draw_texture_rect_region(tex, dst, src_rect, art_mod)
        if crack.size() >= 2:
            draw_polyline(crack, Color(light, 0.26 * strength), 1.0)
        if found:
            draw_polyline(PackedVector2Array([Vector2(14, 30), Vector2(18, 34), Vector2(26, 26)]), Color(light, 0.28), 1.6)
    else:
        _draw_material(kind, light)
        _draw_texture_misalignment(kind, light, strength)
        # Recessed inner mortar shadow depth + subtle stone bevel rim + thin micro-glint (zero spoiler halos).
        if crack.size() >= 2:
            var mortar_recess := _shifted_polyline(crack, Vector2(1.4, 0.9))
            var bevel_lip := _shifted_polyline(crack, Vector2(-1.1, -0.5))
            draw_polyline(mortar_recess, Color(MORTAR_DEEP, 0.30 if found else 0.62), 4.0)
            draw_polyline(crack, Color(SEAM_SHADOW, 0.42 if found else 0.80), 3.2)
            draw_polyline(bevel_lip, Color(light, 0.18 * strength), 1.0)
            draw_polyline(crack, Color(light, 0.48 * strength), 1.25)
        for split_line in _micro_splits:
            draw_polyline(_shifted_polyline(split_line, Vector2(0.8, 0.6)), Color(MORTAR_DEEP, 0.22 if found else 0.46), 2.3)
            draw_polyline(split_line, Color(SEAM_SHADOW, 0.30 if found else 0.58), 1.9)
            draw_polyline(split_line, Color(light, 0.32 * strength), 1.0)
        _draw_seam_chips(kind, light, chip_base, strength)
    # 2 tiny deterministic crevice-draft dust motes drifting within <= 14px of the seam when !found.
    if not found and motion_active:
        var motes := crevice_mote_positions()
        for i in motes.size():
            var pt: Vector2 = motes[i]
            var seed_data: Dictionary = _mote_seeds[i]
            var t := fposmod(elapsed * float(seed_data.speed) + float(seed_data.phase_offset), 1.0)
            var fade := sin(PI * t)
            var side: float = float(seed_data.side)
            var wisp := Vector2(side * 2.2, -2.8)
            draw_line(pt, pt + wisp, Color(light, 0.24 * strength * fade), 1.0)
            draw_circle(pt, 1.1, Color(light, 0.46 * strength * fade))

func _draw_seam_chips(kind: String, tint: Color, chip_base: Color, strength: float) -> void:
    var fill_col := Color(chip_base, 0.34 if found else 0.72)
    var shadow_col := Color(MORTAR_DEEP, 0.32 if found else 0.68)
    var edge_col := Color(tint, 0.26 if found else 0.52 * strength)
    for chip in _seam_chips:
        var a: Vector2 = chip.anchor
        var s: float = float(chip.side)
        var w: float = float(chip.width)
        var h: float = float(chip.height)
        var tilt: float = float(chip.tilt)
        var poly: PackedVector2Array
        match kind:
            "moss":
                # Chipped wet-limestone bevel flakes hugging the disguised stone seam.
                poly = PackedVector2Array([
                    a + Vector2(s * 0.8, -h * 0.52),
                    a + Vector2(s * (w + 0.8), -h * 0.24 + tilt * 0.4),
                    a + Vector2(s * (w * 0.78), h * 0.46),
                    a + Vector2(s * 0.8, h * 0.38),
                ])
            "steam":
                # Sheared cast-iron seam plate bevel with diagonal corner notch.
                poly = PackedVector2Array([
                    a + Vector2(s * 1.0, -h * 0.48),
                    a + Vector2(s * (w + 1.0), -h * 0.48),
                    a + Vector2(s * (w + 1.0), h * 0.16),
                    a + Vector2(s * (w * 0.45), h * 0.48),
                    a + Vector2(s * 1.0, h * 0.48),
                ])
            "paper":
                # Curled parchment & cedar wainscot edge chip peeling beside the seam.
                poly = PackedVector2Array([
                    a + Vector2(s * 0.9, -h * 0.58),
                    a + Vector2(s * (w + 1.2), -h * 0.12 + tilt * 0.5),
                    a + Vector2(s * 1.2, h * 0.52),
                ])
            "root":
                # Split fibrous bark scale with tapered splinter tip.
                poly = PackedVector2Array([
                    a + Vector2(s * 0.8, -h * 0.62),
                    a + Vector2(s * (w * 0.95), -h * 0.08),
                    a + Vector2(s * (w * 0.52), h * 0.62),
                    a + Vector2(s * 0.8, h * 0.28),
                ])
            "ash":
                # Cleaved obsidian-basalt flint shard along the volcanic mortar seam.
                poly = PackedVector2Array([
                    a + Vector2(s * 0.8, -h * 0.55),
                    a + Vector2(s * (w + 0.6), tilt * 0.6),
                    a + Vector2(s * (w * 0.48), h * 0.55),
                    a + Vector2(s * 0.8, h * 0.30),
                ])
            _:
                # Carved crown-filigree stone tooth & frayed silk crevice lip.
                poly = PackedVector2Array([
                    a + Vector2(s * 0.9, -h * 0.48),
                    a + Vector2(s * (w * 0.88), -h * 0.28),
                    a + Vector2(s * (w + 0.4), h * 0.05),
                    a + Vector2(s * (w * 0.82), h * 0.42),
                    a + Vector2(s * 0.9, h * 0.42),
                ])
        draw_colored_polygon(_shifted_polyline(poly, Vector2(s * 0.7, 0.9)), shadow_col)
        draw_colored_polygon(poly, fill_col)
        draw_line(poly[0], poly[1], edge_col, 1.0)
        if kind == "steam":
            draw_circle(a + Vector2(s * (w * 0.62), 0.0), 0.85, edge_col)
        elif kind == "thread":
            draw_line(a + Vector2(s * 1.0, 0.0), a + Vector2(s * (w + 1.8), tilt * 0.7), edge_col, 1.0)

func _draw_texture_misalignment(kind: String, tint: Color, strength: float) -> void:
    var shadow := Color(SEAM_SHADOW, 0.26 if found else 0.54)
    var edge := Color(tint, 0.24 * strength)
    for index in _grain_offsets.size():
        var pt: Vector2 = _grain_offsets[index]
        var dir := -1.0 if pt.x < 0.0 else 1.0
        match kind:
            "steam":
                draw_line(pt, pt + Vector2(dir * 7.0, 0.0), shadow, 2.2)
                draw_line(pt + Vector2(0.0, 1.4), pt + Vector2(dir * 6.5, 1.4), edge, 1.1)
                draw_circle(pt + Vector2(dir * 2.2, -1.6), 0.9, edge)
            "paper":
                draw_line(pt + Vector2(0.0, -5.0), pt + Vector2(dir * 2.2, 5.0), shadow, 2.0)
                draw_line(pt + Vector2(dir * 1.2, -4.5), pt + Vector2(dir * 3.0, 4.5), edge, 1.0)
            "root":
                draw_arc(pt, 5.0, -0.7, 0.9, 8, shadow, 2.0)
                draw_arc(pt + Vector2(dir * 1.0, 0.5), 4.5, -0.6, 0.8, 8, edge, 1.0)
            "ash":
                draw_polyline(PackedVector2Array([pt, pt + Vector2(dir * 5.5, -2.5), pt + Vector2(dir * 8.0, 1.5)]), shadow, 2.0)
                draw_line(pt, pt + Vector2(dir * 5.5, -2.5), edge, 1.0)
            _:
                draw_line(pt, pt + Vector2(dir * 6.5, 0.8), shadow, 2.2)
                draw_line(pt + Vector2(0.0, -1.2), pt + Vector2(dir * 6.0, -0.4), edge, 1.0)

func _notification(what: int) -> void:
    if what==NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
        set_process(not found and is_visible_in_tree())

func material_style() -> Dictionary:
    var data: Variant=get_meta("hidden_route",{})
    var region:=String(data.get("region_id","")) if data is Dictionary else ""
    if not _cached_style.is_empty() and region == _cached_region:
        return _cached_style
    _cached_region = region
    for key in MATERIAL_STYLES:
        if region.contains(key):
            _cached_style = MATERIAL_STYLES[key]
            return _cached_style
    _cached_style = DEFAULT_STYLE
    return _cached_style

func _draw_material(kind: String,tint: Color) -> void:
    var ink:=Color(tint,0.28 if found else 0.54)
    var mortar:=Color(SEAM_SHADOW,0.24 if found else 0.48)
    for side in [-1,1]:
        var x:=float(side)*18.0
        match kind:
            "moss":
                draw_polyline(PackedVector2Array([Vector2(x,27),Vector2(x-3,-3),Vector2(x+2,-28)]),ink,1.6)
                for y in [-18,-3,12]:
                    draw_line(Vector2(x,y),Vector2(x+side*6,y-5),ink,2.0)
                    draw_line(Vector2(x-side*3,y+2),Vector2(x+side*2,y+2),mortar,1.2)
            "steam":
                draw_polyline(PackedVector2Array([Vector2(x,28),Vector2(x,-18),Vector2(x-side*7,-27)]),ink,2.4)
                for y in [-11,5,20]:
                    draw_line(Vector2(x-4,y),Vector2(x+4,y),ink,1.5)
                    draw_circle(Vector2(x+side*2.2,y-3.0),0.9,mortar)
            "paper":
                for y in [-22,0,22]:
                    if side<0:
                        draw_colored_polygon(PackedVector2Array([Vector2(x-5,y-4),Vector2(x+5,y-7),Vector2(x+2,y+6)]),ink)
                        draw_line(Vector2(x-5,y-4),Vector2(x+2,y+6),mortar,1.0)
                    else:
                        draw_line(Vector2(x-5,y-2),Vector2(x+5,y+2),ink,1.5)
                        draw_line(Vector2(x-4,y+2),Vector2(x+4,y+5),mortar,1.0)
            "root":
                draw_polyline(PackedVector2Array([Vector2(x+side*4,28),Vector2(x-2,12),Vector2(x+3,-5),Vector2(x,-28)]),ink,2.0)
                draw_arc(Vector2(x,3),7,0,PI,10,ink,1.5)
                draw_line(Vector2(x-side*3,-14),Vector2(x+side*3,-9),mortar,1.2)
            "ash":
                draw_polyline(PackedVector2Array([Vector2(x,28),Vector2(x-6,9),Vector2(x+5,-8),Vector2(x,-28),Vector2(x+6,-4),Vector2(x,28)]),ink,1.5)
                draw_line(Vector2(x,-18),Vector2(x+2,16),ink,1.0)
                draw_line(Vector2(x-4,2),Vector2(x+4,-2),mortar,1.2)
            _:
                for y in [-21,-7,7,21]:
                    draw_polyline(PackedVector2Array([Vector2(x+side*5,y-4),Vector2(x,y),Vector2(x+side*5,y+4)]),ink,1.5)
                    draw_line(Vector2(x-side*2,y),Vector2(x+side*3,y),mortar,1.0)
    if found:
        draw_polyline(PackedVector2Array([Vector2(14,30),Vector2(18,34),Vector2(26,26)]),ink,1.6)
