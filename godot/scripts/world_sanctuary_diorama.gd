extends Node2D
## Builds rich multi-plane hand-drawn architectural dioramas behind all 20 rest
## shrines and 25 NPCs from already-resident decor_atlas.png, platform_atlas.png
## and original_interactables/atlas.png (zero ART.textures growth, zero Area2D child mutation).

const PROP_SHADER := preload("res://shaders/sanctuary_prop.gdshader")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const INTERACTABLES_ATLAS_PATH := "res://assets/sprites/original_interactables/atlas.png"

const FRAME_SECONDS := 1.0 / 30.0
const VIEWPORT_CULL_MARGIN := 280.0
const VIEWPORT_REDRAW_HYSTERESIS := 32.0

const INTERACTABLE_REGIONS := {
    "rest_bell": Rect2(23, 13, 361, 467),
    "rest_root": Rect2(384, 91, 384, 391),
    "gate_closed": Rect2(19, 512, 361, 453),
    "gate_open": Rect2(420, 512, 348, 453),
    "chest_closed": Rect2(813, 690, 312, 285),
}

const THEME_PALETTES := {
    "moss_cavern": {
        "shadow": Color(0.05, 0.10, 0.11, 1.0),
        "warmth": Color(1.00, 0.86, 0.56, 1.0),
        "rug_body": Color(0.42, 0.11, 0.14, 0.94),
        "rug_deep": Color(0.24, 0.06, 0.09, 0.96),
        "rug_gold": Color(0.84, 0.68, 0.36, 0.90),
        "chain": Color(0.14, 0.21, 0.19, 0.90),
        "chain_hi": Color(0.46, 0.58, 0.44, 0.62),
        "wax": Color(0.92, 0.86, 0.72, 0.95),
        "glow": Color(1.00, 0.80, 0.42, 0.26),
        "amber_halo": Color(1.00, 0.66, 0.24, 0.36),
        "incense": Color(0.86, 0.90, 0.82, 0.36),
    },
    "rain_foundry": {
        "shadow": Color(0.05, 0.09, 0.13, 1.0),
        "warmth": Color(1.00, 0.78, 0.46, 1.0),
        "rug_body": Color(0.40, 0.12, 0.13, 0.94),
        "rug_deep": Color(0.22, 0.07, 0.09, 0.96),
        "rug_gold": Color(0.82, 0.62, 0.34, 0.90),
        "chain": Color(0.11, 0.16, 0.20, 0.92),
        "chain_hi": Color(0.48, 0.60, 0.64, 0.66),
        "wax": Color(0.90, 0.83, 0.70, 0.95),
        "glow": Color(1.00, 0.72, 0.36, 0.28),
        "amber_halo": Color(1.00, 0.58, 0.22, 0.38),
        "incense": Color(0.80, 0.88, 0.92, 0.36),
    },
    "salt_archive": {
        "shadow": Color(0.09, 0.08, 0.13, 1.0),
        "warmth": Color(1.00, 0.89, 0.66, 1.0),
        "rug_body": Color(0.48, 0.13, 0.18, 0.95),
        "rug_deep": Color(0.27, 0.07, 0.12, 0.96),
        "rug_gold": Color(0.88, 0.73, 0.44, 0.92),
        "chain": Color(0.28, 0.13, 0.18, 0.90),
        "chain_hi": Color(0.72, 0.46, 0.48, 0.64),
        "wax": Color(0.96, 0.93, 0.86, 0.97),
        "glow": Color(1.00, 0.86, 0.56, 0.25),
        "amber_halo": Color(1.00, 0.74, 0.34, 0.35),
        "incense": Color(0.94, 0.90, 0.84, 0.38),
    },
    "string_greenhouse": {
        "shadow": Color(0.05, 0.11, 0.08, 1.0),
        "warmth": Color(0.98, 0.88, 0.54, 1.0),
        "rug_body": Color(0.44, 0.13, 0.17, 0.93),
        "rug_deep": Color(0.24, 0.07, 0.10, 0.95),
        "rug_gold": Color(0.84, 0.71, 0.38, 0.88),
        "chain": Color(0.12, 0.20, 0.15, 0.90),
        "chain_hi": Color(0.48, 0.64, 0.46, 0.62),
        "wax": Color(0.95, 0.88, 0.66, 0.96),
        "glow": Color(0.98, 0.86, 0.46, 0.25),
        "amber_halo": Color(0.98, 0.76, 0.28, 0.36),
        "incense": Color(0.86, 0.94, 0.80, 0.36),
    },
    "obsidian_pilgrim": {
        "shadow": Color(0.08, 0.06, 0.11, 1.0),
        "warmth": Color(1.00, 0.68, 0.40, 1.0),
        "rug_body": Color(0.46, 0.11, 0.15, 0.95),
        "rug_deep": Color(0.24, 0.06, 0.09, 0.96),
        "rug_gold": Color(0.84, 0.58, 0.34, 0.90),
        "chain": Color(0.14, 0.11, 0.17, 0.92),
        "chain_hi": Color(0.56, 0.40, 0.42, 0.64),
        "wax": Color(0.90, 0.78, 0.68, 0.95),
        "glow": Color(1.00, 0.62, 0.30, 0.30),
        "amber_halo": Color(1.00, 0.48, 0.20, 0.40),
        "incense": Color(0.88, 0.76, 0.70, 0.36),
    },
    "silent_crown": {
        "shadow": Color(0.06, 0.08, 0.14, 1.0),
        "warmth": Color(0.98, 0.82, 0.72, 1.0),
        "rug_body": Color(0.48, 0.11, 0.18, 0.95),
        "rug_deep": Color(0.24, 0.06, 0.11, 0.96),
        "rug_gold": Color(0.82, 0.84, 0.90, 0.90),
        "chain": Color(0.20, 0.23, 0.31, 0.90),
        "chain_hi": Color(0.72, 0.76, 0.86, 0.66),
        "wax": Color(0.94, 0.93, 0.95, 0.96),
        "glow": Color(0.98, 0.76, 0.62, 0.26),
        "amber_halo": Color(0.98, 0.66, 0.46, 0.36),
        "incense": Color(0.90, 0.90, 0.96, 0.38),
    },
}

static var _prop_materials: Dictionary = {}
static var _additive_material: CanvasItemMaterial
static var _glow_texture: GradientTexture2D

var theme_id := "moss_cavern"
var light_anchors: Array[Dictionary] = []
var elapsed := 0.0
var _site_count := 0
var _accum := 0.0
var _shrine_ids: Array[String] = []
var _shrine_lit_states: Dictionary = {}
var _shrine_explicit_states: Dictionary = {}
var _shrine_sync_done := false
var _backstage: PropBatchLayer
var _furnishings: PropBatchLayer
var _carpets: CarpetCandleLayer
var _glows: WarmGlowLayer
var _has_cull_rect := false
var _last_cull_has_view := false
var _last_cull_rect := Rect2()

var _cached_host_id := 0
var _host_has_loading := false
var _host_has_transition := false
var _host_has_overlay := false
var _host_has_player := false
var _cached_player_id := 0
var _p_has_hp := false
var _p_has_ui_lock := false


class PropBatchLayer extends Node2D:
    var owner_diorama: Node2D
    var quads: Array[Dictionary] = []
    var chains: Array[Dictionary] = []
    var brackets: Array[Dictionary] = []
    var last_drawn_count := 0

    func _draw() -> void:
        var vrect: Rect2 = owner_diorama.compute_view_rect(self) if is_instance_valid(owner_diorama) else Rect2()
        var cull := vrect.has_area()
        var drawn := 0
        for ch: Dictionary in chains:
            if cull and not vrect.intersects(ch.bounds as Rect2):
                continue
            drawn += 1
            var p0: Vector2 = ch.top
            var p1: Vector2 = ch.bottom
            var col: Color = ch.color
            var hi: Color = ch.hi
            draw_line(p0, p1, col, 3.4, false)
            draw_line(p0 + Vector2(-1.0, 0.0), p1 + Vector2(-1.0, 0.0), hi, 1.2, false)
            var span := p1.y - p0.y
            var links := clampi(int(floor(span / 16.0)), 1, 24)
            for i in links:
                var ly := lerpf(p0.y + 6.0, p1.y - 6.0, (float(i) + 0.5) / float(links))
                draw_rect(Rect2(p0.x - 2.4, ly - 3.0, 4.8, 6.0), col, false, 1.2)
                draw_rect(Rect2(p0.x - 1.6, ly - 1.6, 1.2, 3.2), hi)
        for q: Dictionary in quads:
            if cull and not vrect.intersects(q.bounds as Rect2):
                continue
            var tex: Texture2D = q.tex
            if tex == null:
                continue
            drawn += 1
            draw_polygon(q.pts, q.cols, q.uvs, tex)
        for br: Dictionary in brackets:
            if cull and not vrect.intersects(br.bounds as Rect2):
                continue
            drawn += 1
            _draw_bracket(br)
        last_drawn_count = drawn

    func _draw_bracket(br: Dictionary) -> void:
        var kind := String(br.get("kind", "alcove"))
        var pos: Vector2 = br.pos
        var col: Color = br.color
        var hi: Color = br.hi
        var gold: Color = br.gold
        var silk: Color = br.silk
        if kind == "ceiling_rosette":
            # Forged ceiling anchor rosette + scrolled iron braces.
            draw_rect(Rect2(pos.x - 13.0, pos.y - 2.0, 26.0, 4.5), col)
            draw_rect(Rect2(pos.x - 10.0, pos.y - 1.2, 20.0, 1.4), hi)
            draw_colored_polygon(PackedVector2Array([
                pos + Vector2(-9.0, 2.5),
                pos + Vector2(9.0, 2.5),
                pos + Vector2(4.2, 8.5),
                pos + Vector2(-4.2, 8.5),
            ]), col)
            draw_polyline(PackedVector2Array([
                pos + Vector2(-12.0, 2.5),
                pos + Vector2(-7.0, 8.0),
                pos + Vector2(-3.0, 6.5),
            ]), hi, 1.3, false)
            draw_polyline(PackedVector2Array([
                pos + Vector2(12.0, 2.5),
                pos + Vector2(7.0, 8.0),
                pos + Vector2(3.0, 6.5),
            ]), hi, 1.3, false)
            draw_rect(Rect2(pos.x - 1.8, pos.y + 3.2, 3.6, 3.2), gold)
            return
        if kind == "lantern_collar":
            # Forged bell-cap collar uniting suspension chain and sanctuary lantern.
            draw_colored_polygon(PackedVector2Array([
                pos + Vector2(-4.5, -5.0),
                pos + Vector2(4.5, -5.0),
                pos + Vector2(9.0, 2.0),
                pos + Vector2(-9.0, 2.0),
            ]), col)
            draw_rect(Rect2(pos.x - 8.0, pos.y + 0.5, 16.0, 2.0), gold)
            draw_rect(Rect2(pos.x - 2.0, pos.y - 3.2, 4.0, 2.2), hi)
            return
        # Flanking sanctuary alcove votive-bell wall bracket (faces inward by `dir`).
        var dir: float = float(br.get("dir", 1.0))
        # Forged vertical wall backplate with rivets.
        draw_rect(Rect2(pos.x - 2.6, pos.y - 15.0, 5.2, 30.0), col)
        draw_rect(Rect2(pos.x - 1.6, pos.y - 13.0, 1.4, 26.0), hi)
        draw_rect(Rect2(pos.x - 1.4, pos.y - 11.5, 2.8, 2.4), gold)
        draw_rect(Rect2(pos.x - 1.4, pos.y + 9.0, 2.8, 2.4), gold)
        # S-curved forged arm + lower scroll brace.
        var arm_tip := pos + Vector2(dir * 19.0, -4.0)
        draw_polyline(PackedVector2Array([
            pos + Vector2(dir * 1.5, -8.5),
            pos + Vector2(dir * 10.5, -10.5),
            arm_tip,
        ]), col, 2.6, false)
        draw_polyline(PackedVector2Array([
            pos + Vector2(dir * 2.0, -9.2),
            pos + Vector2(dir * 10.5, -11.2),
            arm_tip + Vector2(0.0, -0.8),
        ]), hi, 1.1, false)
        draw_polyline(PackedVector2Array([
            pos + Vector2(dir * 2.0, 6.5),
            pos + Vector2(dir * 9.5, 0.5),
            pos + Vector2(dir * 12.5, -6.0),
        ]), col, 1.8, false)
        # Hanging forged miniature votive bell + gilded rim + crimson silk tassel.
        var bell_top := arm_tip + Vector2(0.0, 1.5)
        draw_line(arm_tip, bell_top + Vector2(0.0, 3.0), hi, 1.2, false)
        draw_colored_polygon(PackedVector2Array([
            bell_top + Vector2(-2.2, 3.0),
            bell_top + Vector2(2.2, 3.0),
            bell_top + Vector2(4.8, 10.5),
            bell_top + Vector2(-4.8, 10.5),
        ]), col)
        draw_colored_polygon(PackedVector2Array([
            bell_top + Vector2(-1.4, 4.0),
            bell_top + Vector2(1.2, 4.0),
            bell_top + Vector2(2.8, 9.2),
            bell_top + Vector2(-2.6, 9.2),
        ]), Color(hi.r, hi.g, hi.b, 0.45))
        draw_rect(Rect2(bell_top.x - 5.2, bell_top.y + 9.6, 10.4, 2.0), gold)
        draw_rect(Rect2(bell_top.x - 1.2, bell_top.y + 11.4, 2.4, 2.2), gold)
        draw_line(bell_top + Vector2(0.0, 13.4), bell_top + Vector2(0.0, 20.5), silk, 1.8, false)
        draw_rect(Rect2(bell_top.x - 1.4, bell_top.y + 18.8, 2.8, 2.2), gold)


class CarpetCandleLayer extends Node2D:
    var owner_diorama: Node2D
    var slabs: Array[Dictionary] = []
    var carpets: Array[Dictionary] = []
    var candles: Array[Dictionary] = []
    var censers: Array[Dictionary] = []
    var elapsed := 0.0
    var last_drawn_count := 0
    var last_incense_filaments_drawn := 0

    func _draw() -> void:
        var vrect: Rect2 = owner_diorama.compute_view_rect(self) if is_instance_valid(owner_diorama) else Rect2()
        var cull := vrect.has_area()
        var drawn := 0
        var filaments := 0
        for s: Dictionary in slabs:
            if cull and not vrect.intersects(s.bounds as Rect2):
                continue
            var tex: Texture2D = s.tex
            if tex != null:
                drawn += 1
                draw_polygon(s.pts, s.cols, s.uvs, tex)
        for rug: Dictionary in carpets:
            if cull and not vrect.intersects(rug.bounds as Rect2):
                continue
            drawn += 1
            _draw_carpet(rug)
        for c: Dictionary in candles:
            if cull and not vrect.intersects(c.bounds as Rect2):
                continue
            drawn += 1
            _draw_candle_cluster(c)
        for cen: Dictionary in censers:
            if cull and not vrect.intersects(cen.bounds as Rect2):
                continue
            drawn += 1
            filaments += _draw_incense_censer(cen)
        last_drawn_count = drawn
        last_incense_filaments_drawn = filaments

    func _is_site_lit(shrine_id: String) -> bool:
        if shrine_id.is_empty():
            return true
        if is_instance_valid(owner_diorama):
            return owner_diorama.is_shrine_lit(shrine_id)
        return false

    func _draw_carpet(rug: Dictionary) -> void:
        var left: float = rug.left
        var right: float = rug.right
        var y: float = rug.floor_y
        var body: Color = rug.body
        var deep: Color = rug.deep
        var gold: Color = rug.gold
        var w := right - left
        if w < 36.0:
            return
        # Grounded contact shadow along stone tread.
        draw_rect(Rect2(left - 5.0, y + 0.2, w + 10.0, 4.8), Color(0.02, 0.02, 0.03, 0.62))
        # Main woven sanctuary runner sitting atop the stone tread.
        draw_colored_polygon(PackedVector2Array([
            Vector2(left, y - 3.4),
            Vector2(right, y - 3.4),
            Vector2(right + 3.2, y + 2.4),
            Vector2(left - 3.2, y + 2.4),
        ]), body)
        # Double gold-thread woven border strips along runner tread.
        draw_rect(Rect2(left + 1.5, y - 3.2, w - 3.0, 1.5), gold)
        draw_rect(Rect2(left + 5.0, y - 0.8, w - 10.0, 1.0), Color(gold.r, gold.g, gold.b, 0.56))
        # Repeating inlaid gold-thread diamond weave motif across the runner surface.
        var weave_count := clampi(int(floor((w - 22.0) / 24.0)), 3, 9)
        var weave_gold := Color(gold.r, gold.g, gold.b, 0.78)
        for wi in weave_count:
            var wx := lerpf(left + 13.0, right - 13.0, float(wi) / float(maxi(1, weave_count - 1)))
            draw_colored_polygon(PackedVector2Array([
                Vector2(wx, y - 2.6),
                Vector2(wx + 3.2, y - 0.6),
                Vector2(wx, y + 1.4),
                Vector2(wx - 3.2, y - 0.6),
            ]), weave_gold)
            draw_rect(Rect2(wx - 1.0, y - 1.3, 2.0, 1.4), deep)
        # Braided gold-thread corner border tassels anchoring both ends of the runner.
        for side_x: float in [left - 2.0, right + 2.0]:
            var out_s := -1.0 if side_x < left else 1.0
            draw_rect(Rect2(side_x - 1.6, y - 1.6, 3.2, 2.6), gold)
            draw_line(Vector2(side_x, y + 1.0), Vector2(side_x + out_s * 2.4, y + 5.4), gold, 1.4, false)
            draw_line(Vector2(side_x - out_s * 1.4, y + 1.0), Vector2(side_x + out_s * 0.6, y + 4.8), Color(gold.r, gold.g, gold.b, 0.72), 1.1, false)
        # Draped central ceremonial valence hanging over the front stone lip.
        var drape_half := clampf(w * 0.34, 24.0, 96.0)
        var cx := (left + right) * 0.5
        var dl := cx - drape_half
        var dr := cx + drape_half
        var drop := 12.0
        draw_colored_polygon(PackedVector2Array([
            Vector2(dl - 3.0, y + 1.5),
            Vector2(dr + 3.0, y + 1.5),
            Vector2(dr, y + drop + 2.8),
            Vector2(dl, y + drop + 2.8),
        ]), Color(0.02, 0.02, 0.04, 0.54))
        var valence := PackedVector2Array([
            Vector2(dl, y + 0.5),
            Vector2(dr, y + 0.5),
            Vector2(dr - 3.0, y + drop - 1.5),
            Vector2(cx + drape_half * 0.45, y + drop + 1.6),
            Vector2(cx, y + drop - 2.0),
            Vector2(cx - drape_half * 0.45, y + drop + 1.6),
            Vector2(dl + 3.0, y + drop - 1.5),
        ])
        draw_colored_polygon(valence, deep)
        draw_colored_polygon(PackedVector2Array([
            Vector2(dl + 3.0, y + 1.0),
            Vector2(dr - 3.0, y + 1.0),
            Vector2(dr - 6.0, y + drop - 2.6),
            Vector2(dl + 6.0, y + drop - 2.6),
        ]), body)
        # Double embroidered gold-thread border ribbon on valence.
        draw_polyline(PackedVector2Array([
            Vector2(dl + 2.0, y + 1.2),
            Vector2(dl + 5.0, y + drop - 2.0),
            Vector2(cx, y + drop - 3.2),
            Vector2(dr - 5.0, y + drop - 2.0),
            Vector2(dr - 2.0, y + 1.2),
        ]), gold, 1.5, false)
        draw_polyline(PackedVector2Array([
            Vector2(dl + 5.0, y + 2.0),
            Vector2(dl + 7.5, y + drop - 4.0),
            Vector2(cx, y + drop - 5.0),
            Vector2(dr - 7.5, y + drop - 4.0),
            Vector2(dr - 5.0, y + 2.0),
        ]), Color(gold.r, gold.g, gold.b, 0.48), 1.0, false)
        # Embroidered central pilgrim diamond medallion + ivory silk stitch pip.
        draw_colored_polygon(PackedVector2Array([
            Vector2(cx, y + 1.8),
            Vector2(cx + 6.2, y + 5.6),
            Vector2(cx, y + 9.4),
            Vector2(cx - 6.2, y + 5.6),
        ]), Color(gold.r, gold.g, gold.b, 0.88))
        draw_colored_polygon(PackedVector2Array([
            Vector2(cx, y + 3.2),
            Vector2(cx + 3.4, y + 5.6),
            Vector2(cx, y + 8.0),
            Vector2(cx - 3.4, y + 5.6),
        ]), deep)
        draw_rect(Rect2(cx - 1.1, y + 4.7, 2.2, 1.8), Color(1.0, 0.96, 0.84, 0.90))
        if drape_half >= 44.0:
            for side: float in [-1.0, 1.0]:
                var fx := cx + side * drape_half * 0.46
                draw_colored_polygon(PackedVector2Array([
                    Vector2(fx, y + 3.0),
                    Vector2(fx + 3.6, y + 5.4),
                    Vector2(fx, y + 7.8),
                    Vector2(fx - 3.6, y + 5.4),
                ]), Color(gold.r, gold.g, gold.b, 0.72))
        # Knotted golden fringe tassels along the draped hem.
        var tassel_count := clampi(int(floor((dr - dl) / 13.0)), 3, 13)
        for ti in tassel_count:
            var tx := lerpf(dl + 5.0, dr - 5.0, float(ti) / float(maxi(1, tassel_count - 1)))
            var ty := y + drop - 1.2 + (1.4 if ti % 2 == 1 else 0.0)
            draw_rect(Rect2(tx - 1.3, ty - 2.0, 2.6, 2.0), gold)
            draw_line(Vector2(tx, ty), Vector2(tx, ty + 4.2), gold, 1.4, false)

    func _draw_candle_cluster(cluster: Dictionary) -> void:
        var origin: Vector2 = cluster.pos
        var wax: Color = cluster.wax
        var wax_shade := Color(wax.darkened(0.20), wax.a)
        var wax_hi := Color(wax.lightened(0.14), 0.95)
        var flame: Color = cluster.flame
        var amber_halo: Color = cluster.amber_halo
        var bronze: Color = cluster.bronze
        var bronze_hi: Color = cluster.bronze_hi
        var ink := Color(0.06, 0.05, 0.07, 0.92)
        var shrine_id := String(cluster.get("shrine_id", ""))
        var is_lit := _is_site_lit(shrine_id)
        var flame_scale := 1.0 if is_lit else 0.70
        var halo_mult := 1.0 if is_lit else 0.56
        var phase_base: float = float(cluster.get("phase", 0.0))
        var specs: Array = cluster.sticks

        # Forged bronze votive drip tray anchoring the tallow cluster.
        draw_colored_polygon(PackedVector2Array([
            origin + Vector2(-13.0, 0.8),
            origin + Vector2(-10.5, 2.8),
            origin + Vector2(10.5, 2.8),
            origin + Vector2(13.0, 0.8),
        ]), bronze)
        draw_rect(Rect2(origin.x - 11.2, origin.y + 0.4, 22.4, 1.0), bronze_hi)

        # Pooled melted tallow wax across tray and carpet lip.
        draw_colored_polygon(PackedVector2Array([
            origin + Vector2(-11.2, 0.8),
            origin + Vector2(-5.4, -1.6),
            origin + Vector2(6.0, -1.6),
            origin + Vector2(11.6, 0.8),
            origin + Vector2(4.2, 2.2),
            origin + Vector2(-6.0, 2.0),
        ]), Color(wax.darkened(0.10), 0.92))
        draw_rect(Rect2(origin.x - 6.0, origin.y - 1.2, 11.5, 1.2), Color(wax_hi.r, wax_hi.g, wax_hi.b, 0.52))

        for si in specs.size():
            var st: Dictionary = specs[si]
            var sx := origin.x + float(st.dx)
            var h := float(st.h)
            var w := float(st.w)
            var drip_len := float(st.get("drip", h * 0.42))
            var drip_side := float(st.get("drip_side", 1.0))
            var top_y := origin.y - h
            # Sculpted tallow shaft with dark ink contour, left highlight, and right shading.
            draw_rect(Rect2(sx - w * 0.5 - 0.8, top_y - 0.8, w + 1.6, h + 1.2), ink)
            draw_rect(Rect2(sx - w * 0.5, top_y, w, h), wax)
            draw_rect(Rect2(sx - w * 0.5, top_y + 0.5, maxf(1.0, w * 0.30), h - 1.0), wax_hi)
            draw_rect(Rect2(sx + w * 0.18, top_y + 0.5, maxf(1.0, w * 0.32), h - 1.0), wax_shade)
            # Cupped rim & cascading tallow wax drips along the shaft flank.
            draw_rect(Rect2(sx - w * 0.5 - 0.3, top_y - 0.6, w + 0.6, 1.4), wax_hi)
            var dx_drip := sx + drip_side * (w * 0.5 - 0.5)
            draw_rect(Rect2(dx_drip - 0.8, top_y + 0.6, 1.6, drip_len), wax_hi)
            draw_colored_polygon(PackedVector2Array([
                Vector2(dx_drip - 1.2, top_y + drip_len + 0.2),
                Vector2(dx_drip + 1.2, top_y + drip_len + 0.2),
                Vector2(dx_drip, top_y + drip_len + 2.6),
            ]), wax)
            var sec_drip := drip_len * 0.55
            var opp_x := sx - drip_side * (w * 0.5 - 0.4)
            draw_rect(Rect2(opp_x - 0.7, top_y + 0.8, 1.4, sec_drip), wax)
            # Charred wick.
            draw_line(Vector2(sx, top_y), Vector2(sx, top_y - 2.2), ink, 1.1, false)
            # Gentle frozen-safe sway & layered amber outer-halo / golden body / ivory wick-core teardrops.
            var sway := sin(elapsed * 3.1 + phase_base + float(si) * 1.9) * (0.65 if is_lit else 0.22)
            var fh := 7.6 * flame_scale
            var fw := 2.4 * flame_scale
            # Layer 1: soft amber outer-halo teardrop.
            var halo_col := Color(amber_halo.r, amber_halo.g, amber_halo.b, amber_halo.a * halo_mult)
            draw_colored_polygon(PackedVector2Array([
                Vector2(sx - fw * 1.65, top_y - 2.8),
                Vector2(sx + sway * 1.15, top_y - 2.6 - fh * 1.42),
                Vector2(sx + fw * 1.65, top_y - 2.8),
                Vector2(sx, top_y - 0.4),
            ]), halo_col)
            # Layer 2: golden-amber mid-flame teardrop.
            draw_colored_polygon(PackedVector2Array([
                Vector2(sx - fw, top_y - 2.7),
                Vector2(sx + sway, top_y - 2.3 - fh),
                Vector2(sx + fw, top_y - 2.7),
                Vector2(sx, top_y - 1.1),
            ]), Color(flame.r, flame.g, flame.b, 0.94 if is_lit else 0.74))
            # Layer 3: luminous ivory wick-core teardrop.
            var cw := fw * 0.48
            var ch := fh * 0.54
            draw_colored_polygon(PackedVector2Array([
                Vector2(sx - cw, top_y - 2.6),
                Vector2(sx + sway * 0.45, top_y - 2.4 - ch),
                Vector2(sx + cw, top_y - 2.6),
                Vector2(sx, top_y - 1.5),
            ]), Color(1.0, 0.97, 0.86, 0.96 if is_lit else 0.72))

    func _draw_incense_censer(cen: Dictionary) -> int:
        var origin: Vector2 = cen.pos
        var bronze: Color = cen.bronze
        var bronze_hi: Color = cen.bronze_hi
        var gold: Color = cen.gold
        var ember: Color = cen.ember
        var incense_col: Color = cen.incense
        var shrine_id := String(cen.get("shrine_id", ""))
        var is_lit := _is_site_lit(shrine_id)

        # Forged bronze tripod incense bowl seated beside the shrine rug.
        draw_line(origin + Vector2(-4.5, -1.2), origin + Vector2(-5.5, 1.4), bronze, 1.6, false)
        draw_line(origin + Vector2(4.5, -1.2), origin + Vector2(5.5, 1.4), bronze, 1.6, false)
        draw_colored_polygon(PackedVector2Array([
            origin + Vector2(-7.2, -5.2),
            origin + Vector2(7.2, -5.2),
            origin + Vector2(5.0, -0.6),
            origin + Vector2(-5.0, -0.6),
        ]), bronze)
        draw_rect(Rect2(origin.x - 7.8, origin.y - 6.0, 15.6, 1.6), gold)
        draw_rect(Rect2(origin.x - 4.4, origin.y - 4.2, 5.0, 1.2), bronze_hi)
        # Glowing ember incense coal bed on lit shrines vs dark quiet ash when unlit.
        if is_lit:
            draw_colored_polygon(PackedVector2Array([
                origin + Vector2(-4.8, -5.8),
                origin + Vector2(0.0, -8.0),
                origin + Vector2(4.8, -5.8),
            ]), Color(ember.r, ember.g, ember.b, 0.78))
            draw_rect(Rect2(origin.x - 2.2, origin.y - 7.0, 4.4, 1.4), Color(1.0, 0.94, 0.78, 0.86))
        else:
            draw_colored_polygon(PackedVector2Array([
                origin + Vector2(-4.4, -5.8),
                origin + Vector2(0.0, -7.2),
                origin + Vector2(4.4, -5.8),
            ]), Color(0.24, 0.22, 0.25, 0.82))
            return 0

        # Delicate rising incense-smoke curl filaments (lit shrines only; frozen cleanly when DECORATIVE_MOTION is off).
        var phase_base: float = float(cen.get("phase", 0.0))
        var filaments_drawn := 0
        for fi in 2:
            var f_phase := phase_base + float(fi) * 2.45
            var cycle := fposmod(elapsed * 0.22 + float(fi) * 0.50 + phase_base * 0.07, 1.0)
            var base_rise := 7.5 + cycle * 9.0
            var total_h := 30.0 + float(fi) * 9.0
            var pts := PackedVector2Array()
            pts.resize(6)
            for si in 6:
                var u := float(si) / 5.0
                var y_off := base_rise + u * total_h
                var amp := 2.4 + u * 6.4
                var curl_x := sin(elapsed * 1.45 + f_phase + u * 4.35) * amp + (float(fi) * 2.4 - 1.2)
                pts[si] = origin + Vector2(curl_x, -y_off)
            var alpha_fade := sin(clampf(cycle, 0.05, 0.95) * PI)
            var wisp_a := incense_col.a * (0.48 + 0.52 * alpha_fade)
            var outer_col := Color(incense_col.r, incense_col.g, incense_col.b, wisp_a)
            var core_col := Color(1.0, 0.97, 0.92, wisp_a * 0.58)
            draw_polyline(pts, outer_col, 1.8, false)
            var upper := PackedVector2Array([pts[1], pts[2], pts[3], pts[4]])
            draw_polyline(upper, core_col, 1.0, false)
            filaments_drawn += 1
        return filaments_drawn


class WarmGlowLayer extends Node2D:
    var owner_diorama: Node2D
    var glow_tex: Texture2D
    var pools: Array[Dictionary] = []
    var last_drawn_count := 0

    func _draw() -> void:
        if glow_tex == null:
            return
        var vrect: Rect2 = owner_diorama.compute_view_rect(self) if is_instance_valid(owner_diorama) else Rect2()
        var cull := vrect.has_area()
        var drawn := 0
        for p: Dictionary in pools:
            var rect: Rect2 = p.rect
            if cull and not vrect.intersects(rect):
                continue
            var tint: Color = p.color
            var shrine_id := String(p.get("shrine_id", ""))
            if not shrine_id.is_empty() and is_instance_valid(owner_diorama):
                var lit: bool = owner_diorama.is_shrine_lit(shrine_id)
                tint = Color(tint.r, tint.g, tint.b, tint.a * (1.22 if lit else 0.72))
            drawn += 1
            draw_texture_rect(glow_tex, rect, false, tint)
        last_drawn_count = drawn


static func attach(art: Node2D, theme: String, chapter: Dictionary, manifest: Dictionary) -> Node2D:
    var saves: Array = chapter.get("save_points", [])
    var npcs: Array = chapter.get("npcs", [])
    if saves.is_empty() and npcs.is_empty():
        return null
    var diorama := new()
    diorama.name = "WorldSanctuaryDiorama"
    diorama.configure(art, theme, chapter, manifest)
    art.add_child(diorama)
    return diorama


func diorama_count() -> int:
    return _site_count


func shrine_ids() -> Array[String]:
    return _shrine_ids.duplicate()


func is_shrine_lit(shrine_id: String) -> bool:
    return bool(_shrine_lit_states.get(shrine_id, false))


func set_shrine_lit(shrine_id: String, lit: bool) -> bool:
    if shrine_id.is_empty():
        return false
    var changed := (not _shrine_lit_states.has(shrine_id)) or bool(_shrine_lit_states[shrine_id]) != lit
    _shrine_lit_states[shrine_id] = lit
    _shrine_explicit_states[shrine_id] = true
    if changed:
        if is_instance_valid(_carpets):
            _carpets.queue_redraw()
        if is_instance_valid(_glows):
            _glows.queue_redraw()
    return changed


func lit_shrine_count() -> int:
    var total := 0
    for sid in _shrine_ids:
        if bool(_shrine_lit_states.get(sid, false)):
            total += 1
    return total


func incense_censer_count() -> int:
    return _carpets.censers.size() if is_instance_valid(_carpets) else 0


func active_incense_count() -> int:
    if not is_instance_valid(_carpets):
        return 0
    var active := 0
    for cen: Dictionary in _carpets.censers:
        if is_shrine_lit(String(cen.get("shrine_id", ""))):
            active += 1
    return active


func votive_bracket_count() -> int:
    return _furnishings.brackets.size() if is_instance_valid(_furnishings) else 0


func candle_cluster_count() -> int:
    return _carpets.candles.size() if is_instance_valid(_carpets) else 0


func carpet_count() -> int:
    return _carpets.carpets.size() if is_instance_valid(_carpets) else 0


func compute_view_rect(item: CanvasItem) -> Rect2:
    if not is_instance_valid(item) or not item.is_inside_tree():
        return Rect2()
    var vp := item.get_viewport()
    if vp == null:
        return Rect2()
    var xform := vp.get_canvas_transform()
    var vrect := item.get_viewport_rect()
    if vrect.size.x <= 0.0 or vrect.size.y <= 0.0 or absf(xform.determinant()) <= 0.0001:
        return Rect2()
    var inv := xform.affine_inverse()
    var tl := inv * vrect.position
    var tr := inv * Vector2(vrect.end.x, vrect.position.y)
    var bl := inv * Vector2(vrect.position.x, vrect.end.y)
    var br := inv * vrect.end
    return Rect2(tl, Vector2.ZERO).expand(tr).expand(bl).expand(br).grow(VIEWPORT_CULL_MARGIN)


func _queue_redraw_all_layers() -> void:
    if is_instance_valid(_backstage):
        _backstage.queue_redraw()
    if is_instance_valid(_furnishings):
        _furnishings.queue_redraw()
    if is_instance_valid(_carpets):
        _carpets.queue_redraw()
    if is_instance_valid(_glows):
        _glows.queue_redraw()


func _refresh_viewport_cull() -> void:
    var vrect := compute_view_rect(self)
    var has_view := vrect.has_area()
    var thresh_sq := VIEWPORT_REDRAW_HYSTERESIS * VIEWPORT_REDRAW_HYSTERESIS
    if _has_cull_rect and has_view == _last_cull_has_view:
        if not has_view:
            return
        if vrect.position.distance_squared_to(_last_cull_rect.position) < thresh_sq \
                and vrect.end.distance_squared_to(_last_cull_rect.end) < thresh_sq:
            return
    _has_cull_rect = true
    _last_cull_has_view = has_view
    _last_cull_rect = vrect
    _queue_redraw_all_layers()


func _process(delta: float) -> void:
    if not is_finite(delta) or delta <= 0.0:
        return
    if not is_inside_tree() or not is_visible_in_tree():
        return
    var host := LEVEL_HOST.of(self)
    if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
        return
    if not _shrine_sync_done:
        _sync_live_shrine_states()
    _refresh_viewport_cull()
    if not DECORATIVE_MOTION.enabled:
        _accum = 0.0
        return
    if _host_paused(host):
        return
    if not _has_visible_animated_site():
        return
    _accum += minf(delta, 0.1)
    if _accum + 0.00001 < FRAME_SECONDS:
        return
    var dt := minf(_accum, 0.1)
    _accum = 0.0
    elapsed += dt
    if is_instance_valid(_carpets):
        _carpets.elapsed = elapsed
        _carpets.queue_redraw()


func _has_visible_animated_site() -> bool:
    if not is_instance_valid(_carpets):
        return false
    var vrect := compute_view_rect(_carpets)
    var cull := vrect.has_area()
    for cen: Dictionary in _carpets.censers:
        if is_shrine_lit(String(cen.get("shrine_id", ""))):
            if not cull or vrect.intersects(cen.bounds as Rect2):
                return true
    for c: Dictionary in _carpets.candles:
        if not cull or vrect.intersects(c.bounds as Rect2):
            return true
    return false


func _sync_live_shrine_states() -> void:
    _shrine_sync_done = true
    var art_parent := get_parent()
    if not is_instance_valid(art_parent):
        return
    var region_root := art_parent.get_parent()
    if not is_instance_valid(region_root):
        return
    var any_changed := false
    for sid in _shrine_ids:
        if _shrine_explicit_states.has(sid):
            continue
        var area := region_root.get_node_or_null(sid) as Area2D
        if is_instance_valid(area):
            var lit := bool(area.get_meta("activated", false))
            if bool(_shrine_lit_states.get(sid, false)) != lit:
                _shrine_lit_states[sid] = lit
                any_changed = true
    if any_changed:
        if is_instance_valid(_carpets):
            _carpets.queue_redraw()
        if is_instance_valid(_glows):
            _glows.queue_redraw()


func _host_paused(host: Node) -> bool:
    if not is_instance_valid(host) or host.is_queued_for_deletion():
        return false
    var hid := host.get_instance_id()
    if _cached_host_id != hid:
        _cached_host_id = hid
        _host_has_loading = &"world_loading" in host
        _host_has_transition = &"chapter_transitioning" in host
        _host_has_overlay = &"active_overlay" in host
        _host_has_player = &"player" in host
    var h: Variant = host
    if _host_has_loading and h.world_loading == true:
        return true
    if _host_has_transition and h.chapter_transitioning == true:
        return true
    if _host_has_overlay:
        var overlay: Variant = h.active_overlay
        if overlay is String and not overlay.is_empty():
            return true
    if _host_has_player:
        var p: Variant = h.player
        if is_instance_valid(p):
            var pid: int = (p as Object).get_instance_id()
            if _cached_player_id != pid:
                _cached_player_id = pid
                _p_has_hp = &"hp" in p
                _p_has_ui_lock = &"ui_input_locked" in p
            if _p_has_hp and float(p.hp) <= 0.0:
                return true
            if _p_has_ui_lock and bool(p.ui_input_locked):
                return true
    return false


func configure(art: Node2D, theme: String, chapter: Dictionary, manifest: Dictionary) -> void:
    theme_id = theme if THEME_PALETTES.has(theme) else "moss_cavern"
    light_anchors.clear()
    _shrine_ids.clear()
    _shrine_lit_states.clear()
    _shrine_explicit_states.clear()
    _shrine_sync_done = false
    elapsed = 0.0
    _accum = 0.0
    _site_count = 0
    _has_cull_rect = false
    _last_cull_has_view = false
    _last_cull_rect = Rect2()
    for child in get_children():
        remove_child(child)
        child.free()
    _backstage = null
    _furnishings = null
    _carpets = null
    _glows = null

    var decor_tex: Texture2D = art._texture("res://assets/sprites/flat_maps/" + theme_id + "/decor_atlas.png")
    var plat_tex: Texture2D = art._texture("res://assets/sprites/flat_maps/" + theme_id + "/platform_atlas.png")
    var inter_tex: Texture2D = art._texture(INTERACTABLES_ATLAS_PATH)
    if decor_tex == null and inter_tex == null:
        return

    var decor_rects: Array[Rect2] = []
    for entry in manifest.get("decorations", []):
        if entry is Dictionary:
            var r: Array = entry.get("region", [])
            if r.size() == 4:
                decor_rects.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])))
    var ceremonial_rect := _platform_variant_rect(manifest, 11)
    var corbel_rect := _platform_variant_rect(manifest, 8)
    var palette: Dictionary = THEME_PALETTES[theme_id]
    var prop_mat := _material_for_theme(theme_id, palette)

    var backstage := PropBatchLayer.new()
    backstage.name = "SanctuaryBackstage"
    backstage.owner_diorama = self
    backstage.z_as_relative = false
    backstage.z_index = -14
    backstage.material = prop_mat
    backstage.set_process(false)
    add_child(backstage)
    _backstage = backstage

    var furnishings := PropBatchLayer.new()
    furnishings.name = "SanctuaryFurnishings"
    furnishings.owner_diorama = self
    furnishings.z_as_relative = false
    furnishings.z_index = -11
    furnishings.material = prop_mat
    furnishings.set_process(false)
    add_child(furnishings)
    _furnishings = furnishings

    var carpets := CarpetCandleLayer.new()
    carpets.name = "SanctuaryCarpets"
    carpets.owner_diorama = self
    carpets.z_as_relative = false
    carpets.z_index = -1
    carpets.set_process(false)
    add_child(carpets)
    _carpets = carpets

    var glows := WarmGlowLayer.new()
    glows.name = "SanctuaryWarmGlow"
    glows.owner_diorama = self
    glows.z_as_relative = false
    glows.z_index = -1
    glows.material = _shared_additive_material()
    glows.glow_tex = _shared_glow_texture()
    glows.set_process(false)
    add_child(glows)
    _glows = glows

    var shrine_sites: Array[Dictionary] = []
    for raw_save in chapter.get("save_points", []):
        if not (raw_save is Dictionary):
            continue
        var pos_arr: Array = raw_save.get("position", [])
        if pos_arr.size() < 2:
            continue
        var save_pos := Vector2(float(pos_arr[0]), float(pos_arr[1]))
        var site := _probe_site(chapter, save_pos)
        var sid := String(raw_save.get("id", "save_point"))
        site["id"] = sid
        site["hidden"] = raw_save.get("hidden") == true
        _shrine_ids.append(sid)
        _shrine_lit_states[sid] = bool(raw_save.get("activated", false))
        shrine_sites.append(site)
        _site_count += 1

    var npc_sites: Array[Dictionary] = []
    for raw_npc in chapter.get("npcs", []):
        if not (raw_npc is Dictionary):
            continue
        var pos_arr: Array = raw_npc.get("position", [])
        if pos_arr.size() < 2:
            continue
        var npc_pos := Vector2(float(pos_arr[0]), float(pos_arr[1]))
        var site := _probe_site(chapter, npc_pos)
        site["id"] = String(raw_npc.get("id", "npc"))
        site["role"] = String(raw_npc.get("role", ""))
        site["identity"] = String(raw_npc.get("identity", ""))
        var near_shrine_idx := -1
        var best_dx := 99999.0
        for si in shrine_sites.size():
            var sh: Dictionary = shrine_sites[si]
            if absf(float(sh.floor_y) - float(site.floor_y)) <= 36.0:
                var dx := absf(float(sh.pos.x) - npc_pos.x)
                if dx < 205.0 and dx < best_dx:
                    best_dx = dx
                    near_shrine_idx = si
        site["near_shrine_idx"] = near_shrine_idx
        site["near_shrine_dx"] = best_dx
        if near_shrine_idx >= 0:
            shrine_sites[near_shrine_idx]["paired_npc_pos"] = npc_pos
        npc_sites.append(site)
        _site_count += 1

    for site: Dictionary in shrine_sites:
        _build_shrine_diorama(site, palette, decor_tex, decor_rects, plat_tex, ceremonial_rect, inter_tex, backstage, furnishings, carpets, glows)

    for site: Dictionary in npc_sites:
        _build_npc_diorama(site, palette, decor_tex, decor_rects, plat_tex, corbel_rect, inter_tex, backstage, furnishings, carpets, glows)

    set_meta("sanctuary_light_anchors", light_anchors)


func _build_shrine_diorama(
    site: Dictionary,
    palette: Dictionary,
    decor_tex: Texture2D,
    decor_rects: Array[Rect2],
    plat_tex: Texture2D,
    ceremonial_rect: Rect2,
    inter_tex: Texture2D,
    backstage: PropBatchLayer,
    furnishings: PropBatchLayer,
    carpets: CarpetCandleLayer,
    glows: WarmGlowLayer
) -> void:
    var cx: float = site.pos.x
    var floor_y: float = site.floor_y
    var left_lim: float = site.span_left
    var right_lim: float = site.span_right
    var ceil_y: float = site.ceil_y
    var room_h := maxf(135.0, floor_y - ceil_y)
    var is_hidden: bool = site.hidden
    var shrine_id := String(site.id)
    var h_scale := clampf(room_h / 300.0, 0.64, 1.04) * (0.88 if is_hidden else 1.0)

    # 1. Gothic ivy-and-red-knot stone archway frame (original_interactables gate_open).
    if inter_tex != null:
        var arch_h := 258.0 * h_scale
        _append_grounded_quad(backstage.quads, inter_tex, INTERACTABLE_REGIONS["gate_open"],
            cx, floor_y + 3.0, arch_h, false, Color(0.96, 0.94, 0.90, 0.91), Color(0.56, 0.53, 0.55, 0.95))

    # 2. Chapter-bespoke high-res sanctuary altar & flanking architecture (z = -14).
    if decor_tex != null and decor_rects.size() >= 6:
        match theme_id:
            "moss_cavern":
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[1],
                    cx, floor_y + 2.0, 286.0 * h_scale, false, Color(0.92, 0.96, 0.92, 0.88), Color(0.48, 0.54, 0.52, 0.92))
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[4],
                    cx, floor_y + 1.0, 206.0 * h_scale, false, Color(1.0, 0.98, 0.92, 0.94), Color(0.58, 0.60, 0.58, 0.96))
                _try_flank_pair(backstage.quads, decor_tex, decor_rects[3], cx, floor_y + 2.0,
                    192.0 * h_scale, 126.0, left_lim, right_lim, 0.88)
            "rain_foundry":
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[4],
                    cx, floor_y + 4.0, 246.0 * h_scale, false, Color(0.98, 0.96, 0.92, 0.94), Color(0.55, 0.58, 0.62, 0.96))
                _try_flank_pair(backstage.quads, decor_tex, decor_rects[1], cx, floor_y + 2.0,
                    256.0 * h_scale, 118.0, left_lim, right_lim, 0.86)
            "salt_archive":
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[0],
                    cx, floor_y + 1.0, 218.0 * h_scale, false, Color(1.0, 0.97, 0.93, 0.95), Color(0.62, 0.58, 0.64, 0.96))
                if not _try_flank_pair(backstage.quads, decor_tex, decor_rects[4], cx, floor_y + 2.0,
                        236.0 * h_scale, 144.0, left_lim, right_lim, 0.92):
                    _try_flank_single(backstage.quads, decor_tex, decor_rects[2], cx, floor_y + 2.0,
                        168.0 * h_scale, 86.0, left_lim, right_lim, 0.88)
            "string_greenhouse":
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[0],
                    cx, floor_y + 2.0, 280.0 * h_scale, false, Color(0.96, 0.98, 0.94, 0.90), Color(0.52, 0.58, 0.52, 0.94))
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[3],
                    cx, floor_y + 2.0, 216.0 * h_scale, false, Color(1.0, 0.98, 0.92, 0.94), Color(0.56, 0.60, 0.54, 0.96))
                _try_flank_pair(backstage.quads, decor_tex, decor_rects[2], cx, floor_y + 2.0,
                    214.0 * h_scale, 136.0, left_lim, right_lim, 0.85)
            "obsidian_pilgrim":
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[1],
                    cx, floor_y + 2.0, 268.0 * h_scale, false, Color(0.98, 0.92, 0.90, 0.94), Color(0.54, 0.48, 0.56, 0.96))
                if not _try_flank_pair(backstage.quads, decor_tex, decor_rects[4], cx, floor_y + 2.0,
                        182.0 * h_scale, 128.0, left_lim, right_lim, 0.90):
                    _try_flank_single(backstage.quads, decor_tex, decor_rects[4], cx, floor_y + 2.0,
                        164.0 * h_scale, 82.0, left_lim, right_lim, 0.88)
                # Twin pilgrim war banners hung high flanking the shrine arch.
                for side: float in [-1.0, 1.0]:
                    var bx := cx + side * 112.0
                    if bx >= left_lim - 24.0 and bx <= right_lim + 24.0:
                        _append_top_quad(backstage.quads, decor_tex, decor_rects[0],
                            bx, floor_y - 252.0 * h_scale, 186.0 * h_scale, side < 0.0, 0.86)
            "silent_crown":
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[1],
                    cx, floor_y + 2.0, 274.0 * h_scale, false, Color(0.96, 0.97, 1.0, 0.90), Color(0.54, 0.56, 0.66, 0.94))
                _append_grounded_quad(backstage.quads, decor_tex, decor_rects[3],
                    cx, floor_y + 3.0, 224.0 * h_scale, false, Color(1.0, 0.96, 0.98, 0.94), Color(0.58, 0.58, 0.68, 0.96))
                _try_flank_pair(backstage.quads, decor_tex, decor_rects[4], cx, floor_y + 2.0,
                    168.0 * h_scale, 122.0, left_lim, right_lim, 0.88)

        # 3. Overhead hand-drawn sanctuary chandelier / lantern / brazier (decor[5], z = -11).
        _hang_lantern(cx, floor_y, ceil_y, room_h, is_hidden, palette, decor_tex, decor_rects[5], furnishings, glows)

    # 3b. Forged sanctuary alcove votive-bell brackets flanking the shrine arch (z = -11).
    _add_alcove_votive_brackets(cx, floor_y, room_h, left_lim, right_lim, palette, furnishings)

    # 4. Ceremonial stone plinth + draped fringed crimson-gold carpet, tallow candles & incense censers (z = -1).
    var rug_left := maxf(left_lim + 8.0, cx - 98.0)
    var rug_right := minf(right_lim - 8.0, cx + 98.0)
    if site.has("paired_npc_pos"):
        var npx: float = (site.paired_npc_pos as Vector2).x
        rug_left = maxf(left_lim + 8.0, minf(cx, npx) - 82.0)
        rug_right = minf(right_lim - 8.0, maxf(cx, npx) + 82.0)
    _add_floor_dressing(cx, rug_left, rug_right, floor_y, palette, plat_tex, ceremonial_rect, carpets, glows, int(shrine_id.hash()), shrine_id)


func _build_npc_diorama(
    site: Dictionary,
    palette: Dictionary,
    decor_tex: Texture2D,
    decor_rects: Array[Rect2],
    plat_tex: Texture2D,
    corbel_rect: Rect2,
    inter_tex: Texture2D,
    backstage: PropBatchLayer,
    furnishings: PropBatchLayer,
    carpets: CarpetCandleLayer,
    glows: WarmGlowLayer
) -> void:
    var cx: float = site.pos.x
    var floor_y: float = site.floor_y
    var left_lim: float = site.span_left
    var right_lim: float = site.span_right
    var ceil_y: float = site.ceil_y
    var room_h := maxf(135.0, floor_y - ceil_y)
    var npc_id := String(site.id)
    var role := String(site.role)
    var near_shrine := int(site.near_shrine_idx) >= 0
    var shrine_dx := float(site.near_shrine_dx)
    var tight_pair := near_shrine and shrine_dx < 115.0
    var h_scale := clampf(room_h / 300.0, 0.62, 1.0) * (0.80 if tight_pair else 0.94)
    var outward := 1.0
    if right_lim - cx < cx - left_lim:
        outward = -1.0

    if decor_tex != null and decor_rects.size() >= 6:
        var archetype := _npc_archetype(npc_id, role)
        match archetype:
            "smith":
                # Overhead twin iron crane hooks + brass emblem/wheel + wax-dripping copper-bound tool chest.
                var crane_h := clampf(198.0 * h_scale, 118.0, 215.0)
                var crane_top := maxf(ceil_y - 4.0, floor_y - maxf(188.0, crane_h + 62.0))
                _append_top_quad(backstage.quads, decor_tex, decor_rects[2 if theme_id == "rain_foundry" else 0],
                    cx + outward * 14.0, crane_top, crane_h, outward < 0.0, 0.90)
                if not tight_pair:
                    var emblem_idx := 3 if theme_id == "rain_foundry" else (4 if theme_id == "moss_cavern" else 2)
                    _append_grounded_quad(backstage.quads, decor_tex, decor_rects[emblem_idx],
                        cx - outward * 18.0, floor_y + 2.0, 188.0 * h_scale, false,
                        Color(0.95, 0.94, 0.90, 0.88), Color(0.52, 0.54, 0.58, 0.92))
                if inter_tex != null:
                    _place_side_prop(furnishings.quads, inter_tex, INTERACTABLE_REGIONS["chest_closed"],
                        cx, floor_y + 2.0, 68.0, outward * 64.0, left_lim, right_lim, false, 0.95)
            "scholar":
                # Row of towering 3-tier Gothic bookcases + 4-candle open-codex tall lectern.
                if not tight_pair:
                    _append_grounded_quad(backstage.quads, decor_tex, decor_rects[4],
                        cx - 38.0, floor_y + 2.0, 232.0 * h_scale, false,
                        Color(0.96, 0.94, 0.92, 0.92), Color(0.56, 0.52, 0.60, 0.95))
                    if cx + 68.0 <= right_lim - 42.0:
                        _append_grounded_quad(backstage.quads, decor_tex, decor_rects[4],
                            cx + 68.0, floor_y + 2.0, 224.0 * h_scale, true,
                            Color(0.92, 0.90, 0.90, 0.88), Color(0.52, 0.49, 0.58, 0.93))
                else:
                    _place_side_prop(backstage.quads, decor_tex, decor_rects[4],
                        cx, floor_y + 2.0, 206.0 * h_scale, outward * 54.0, left_lim, right_lim, false, 0.90)
                _place_side_prop(furnishings.quads, decor_tex, decor_rects[3],
                    cx, floor_y + 2.0, 126.0 * h_scale, outward * 62.0, left_lim, right_lim, outward < 0.0, 0.95)
                if npc_id.contains("scribe") or npc_id.contains("archivist"):
                    if inter_tex != null:
                        _place_side_prop(furnishings.quads, inter_tex, INTERACTABLE_REGIONS["chest_closed"],
                            cx, floor_y + 2.0, 62.0, -outward * 68.0, left_lim, right_lim, true, 0.93)
            "gardener":
                # Warm copper-lantern wooden bench (rest_root, pure visual) + floral iron arch / ginkgo shrine & bellflowers.
                if not tight_pair:
                    var main_idx := 3 if (npc_id.contains("singer") or npc_id.contains("prisoner")) else (0 if theme_id == "string_greenhouse" else 1)
                    _append_grounded_quad(backstage.quads, decor_tex, decor_rects[main_idx],
                        cx, floor_y + 2.0, 236.0 * h_scale, false,
                        Color(0.96, 0.97, 0.93, 0.90), Color(0.52, 0.58, 0.52, 0.94))
                if inter_tex != null and not npc_id.contains("prisoner"):
                    _place_side_prop(furnishings.quads, inter_tex, INTERACTABLE_REGIONS["rest_root"],
                        cx, floor_y + 2.0, 108.0 * clampf(h_scale, 0.78, 1.0), outward * 56.0, left_lim, right_lim, outward < 0.0, 0.94)
                var flora_idx := 4 if theme_id == "string_greenhouse" else 3
                _place_side_prop(furnishings.quads, decor_tex, decor_rects[flora_idx],
                    cx, floor_y + 2.0, 124.0 * h_scale, -outward * 64.0, left_lim, right_lim, false, 0.92)
            "merchant":
                # Merchant stall: gothic lancet/shield backdrop + wax-dripping copper-bound chest + lantern/flowers.
                if not tight_pair:
                    var back_idx := 2 if theme_id == "string_greenhouse" else (3 if theme_id == "rain_foundry" else 1)
                    _append_grounded_quad(backstage.quads, decor_tex, decor_rects[back_idx],
                        cx, floor_y + 2.0, 224.0 * h_scale, false,
                        Color(0.96, 0.95, 0.92, 0.90), Color(0.54, 0.54, 0.58, 0.94))
                if inter_tex != null:
                    _place_side_prop(furnishings.quads, inter_tex, INTERACTABLE_REGIONS["chest_closed"],
                        cx, floor_y + 2.0, 70.0, outward * 58.0, left_lim, right_lim, outward < 0.0, 0.96)
                if theme_id == "string_greenhouse":
                    _place_side_prop(furnishings.quads, decor_tex, decor_rects[4],
                        cx, floor_y + 2.0, 118.0 * h_scale, -outward * 60.0, left_lim, right_lim, true, 0.91)
            "vigil":
                # Knight / Flagbearer / Guide / Sister: war banners, cracked bell, obsidian stele & rope barrier.
                if not tight_pair:
                    var mon_idx := 2 if npc_id.contains("knight") else (0 if npc_id.contains("flag") else 1)
                    if mon_idx in [0, 2] and theme_id == "obsidian_pilgrim":
                        _append_top_quad(backstage.quads, decor_tex, decor_rects[mon_idx],
                            cx, floor_y - 236.0 * h_scale, 212.0 * h_scale, false, 0.90)
                    else:
                        _append_grounded_quad(backstage.quads, decor_tex, decor_rects[mon_idx],
                            cx, floor_y + 2.0, 228.0 * h_scale, false,
                            Color(0.96, 0.92, 0.92, 0.90), Color(0.52, 0.48, 0.56, 0.94))
                var side_idx := 4 if theme_id == "obsidian_pilgrim" else 3
                _place_side_prop(furnishings.quads, decor_tex, decor_rects[side_idx],
                    cx, floor_y + 2.0, 146.0 * h_scale, outward * 62.0, left_lim, right_lim, false, 0.92)
                if theme_id == "obsidian_pilgrim" and (npc_id.contains("flag") or npc_id.contains("knight")):
                    _place_side_prop(backstage.quads, decor_tex, decor_rects[3],
                        cx, floor_y + 2.0, 118.0 * h_scale, -outward * 58.0, left_lim, right_lim, true, 0.88)
            _:
                # Watcher / Echo / Sacristan: bone crown canopy / bone throne / stele pillars & rib thickets.
                if not tight_pair:
                    var crown_idx := 3 if (theme_id == "silent_crown" and (npc_id.contains("echo") or npc_id.contains("tongue"))) else (1 if theme_id == "silent_crown" else 3)
                    _append_grounded_quad(backstage.quads, decor_tex, decor_rects[crown_idx],
                        cx, floor_y + 2.0, 224.0 * h_scale, false,
                        Color(0.96, 0.96, 0.98, 0.91), Color(0.54, 0.56, 0.64, 0.95))
                    if npc_id.contains("echo") and theme_id == "silent_crown":
                        _append_top_quad(backstage.quads, decor_tex, decor_rects[0],
                            cx, floor_y - 268.0 * h_scale, 196.0 * h_scale, false, 0.88)
                var rib_idx := 4 if theme_id == "silent_crown" else 3
                _place_side_prop(furnishings.quads, decor_tex, decor_rects[rib_idx],
                    cx, floor_y + 2.0, 142.0 * h_scale, outward * 60.0, left_lim, right_lim, outward < 0.0, 0.90)

        # Standalone NPCs (not tightly sharing a shrine's chandelier & carpet) get their own overhead lantern & rug!
        if not near_shrine or shrine_dx >= 175.0:
            _hang_lantern(cx, floor_y, ceil_y, room_h, true, palette, decor_tex, decor_rects[5], furnishings, glows)
            var n_left := maxf(left_lim + 8.0, cx - 78.0)
            var n_right := minf(right_lim - 8.0, cx + 78.0)
            _add_floor_dressing(cx, n_left, n_right, floor_y, palette, plat_tex, corbel_rect, carpets, glows, int(npc_id.hash()), "")


func _npc_archetype(npc_id: String, role: String) -> String:
    if npc_id.contains("smith") or npc_id.contains("foreman") or npc_id.contains("cartographer") or npc_id.contains("apprentice") or npc_id.contains("canal_child"):
        return "smith"
    if theme_id == "salt_archive" or npc_id.contains("librarian") or npc_id.contains("reader") or npc_id.contains("scribe") or npc_id.contains("archivist"):
        return "scholar"
    if npc_id.contains("vendor") or npc_id.contains("sluice_nun") or role.contains("vendor"):
        return "merchant"
    if npc_id.contains("gardener") or npc_id.contains("pilgrim") and theme_id == "moss_cavern" or npc_id.contains("singer") or npc_id.contains("prisoner") or npc_id.contains("scout"):
        return "gardener"
    if theme_id == "obsidian_pilgrim":
        return "vigil"
    return "watcher"


func _hang_lantern(
    cx: float,
    floor_y: float,
    ceil_y: float,
    room_h: float,
    compact: bool,
    palette: Dictionary,
    decor_tex: Texture2D,
    lantern_rect: Rect2,
    furnishings: PropBatchLayer,
    glows: WarmGlowLayer
) -> void:
    var lamp_h := clampf(room_h * (0.42 if compact else 0.48), 86.0, 148.0 if compact else 168.0)
    var max_bottom := floor_y - (94.0 if compact else 104.0)
    var ideal_top := maxf(ceil_y + 4.0, floor_y - (232.0 if compact else 258.0))
    var lamp_top := minf(ideal_top, max_bottom - lamp_h)
    _append_top_quad(furnishings.quads, decor_tex, lantern_rect, cx, lamp_top, lamp_h, false, 0.96)
    var chain_top := minf(ceil_y - 4.0, lamp_top - 10.0)
    if lamp_top - chain_top > 6.0:
        var top_p := Vector2(cx, chain_top)
        var bot_p := Vector2(cx, lamp_top + 6.0)
        furnishings.chains.append({
            "top": top_p,
            "bottom": bot_p,
            "color": palette.chain,
            "hi": palette.chain_hi,
            "bounds": Rect2(cx - 8.0, chain_top - 4.0, 16.0, (bot_p.y - chain_top) + 8.0),
        })
        furnishings.brackets.append({
            "kind": "ceiling_rosette",
            "pos": Vector2(cx, chain_top + 4.0),
            "color": palette.chain,
            "hi": palette.chain_hi,
            "gold": palette.rug_gold,
            "silk": palette.rug_body,
            "bounds": Rect2(cx - 18.0, chain_top - 4.0, 36.0, 22.0),
        })
    furnishings.brackets.append({
        "kind": "lantern_collar",
        "pos": Vector2(cx, lamp_top + 4.0),
        "color": palette.chain,
        "hi": palette.chain_hi,
        "gold": palette.rug_gold,
        "silk": palette.rug_body,
        "bounds": Rect2(cx - 14.0, lamp_top - 6.0, 28.0, 16.0),
    })
    var bulb_pos := Vector2(cx, lamp_top + lamp_h * 0.66)
    var glow_col: Color = palette.glow
    var rx := 156.0 if compact else 196.0
    var ry := 124.0 if compact else 156.0
    glows.pools.append({
        "rect": Rect2(bulb_pos - Vector2(rx, ry), Vector2(rx * 2.0, ry * 2.0)),
        "color": glow_col,
        "shrine_id": "",
    })
    light_anchors.append({
        "position": bulb_pos,
        "radius": 280.0 if compact else 340.0,
        "color": palette.warmth,
    })


func _add_alcove_votive_brackets(
    cx: float,
    floor_y: float,
    room_h: float,
    left_lim: float,
    right_lim: float,
    palette: Dictionary,
    furnishings: PropBatchLayer
) -> void:
    var bracket_y := floor_y - clampf(room_h * 0.42, 88.0, 122.0)
    for side: float in [-1.0, 1.0]:
        var target_x := cx + side * 78.0
        var clamped_x := clampf(target_x, left_lim + 20.0, right_lim - 20.0)
        if absf(clamped_x - cx) < 42.0:
            continue
        var inward := -side
        var pos := Vector2(clamped_x, bracket_y)
        furnishings.brackets.append({
            "kind": "alcove",
            "pos": pos,
            "dir": inward,
            "color": palette.chain,
            "hi": palette.chain_hi,
            "gold": palette.rug_gold,
            "silk": palette.rug_body,
            "bounds": Rect2(pos - Vector2(28.0, 20.0), Vector2(56.0, 48.0)),
        })


func _add_floor_dressing(
    cx: float,
    rug_left: float,
    rug_right: float,
    floor_y: float,
    palette: Dictionary,
    plat_tex: Texture2D,
    slab_rect: Rect2,
    carpets: CarpetCandleLayer,
    glows: WarmGlowLayer,
    seed_val: int,
    shrine_id: String = ""
) -> void:
    var span := rug_right - rug_left
    if span < 38.0:
        return
    if plat_tex != null and slab_rect.has_area():
        var dais_w := clampf(span + 22.0, 64.0, 250.0)
        var dais_h := 20.0
        var dl := maxf(rug_left - 8.0, cx - dais_w * 0.5)
        var dr := minf(rug_right + 8.0, cx + dais_w * 0.5)
        if dr - dl >= 48.0:
            _append_rect_quad(carpets.slabs, plat_tex, Rect2(slab_rect.position.x + 18.0, slab_rect.position.y, maxf(32.0, slab_rect.size.x - 36.0), minf(68.0, slab_rect.size.y)),
                Rect2(dl, floor_y - 2.0, dr - dl, dais_h), false,
                Color(0.86, 0.84, 0.82, 0.88), Color(0.38, 0.36, 0.40, 0.92))
    carpets.carpets.append({
        "left": rug_left,
        "right": rug_right,
        "floor_y": floor_y,
        "body": palette.rug_body,
        "deep": palette.rug_deep,
        "gold": palette.rug_gold,
        "bounds": Rect2(rug_left - 12.0, floor_y - 8.0, span + 24.0, 32.0),
    })
    var flame_col: Color = palette.warmth
    var amber_col: Color = palette.get("amber_halo", Color(flame_col.r, flame_col.g * 0.72, flame_col.b * 0.42, 0.36))
    var candle_offsets: Array[float] = [rug_left + 12.0, rug_right - 12.0]
    for ci in candle_offsets.size():
        var candle_x := candle_offsets[ci]
        var parity := posmod(seed_val + ci * 7, 3)
        var h0 := 9.5 + float(parity) * 1.5
        var h1 := 15.0 + float((parity + 1) % 2) * 2.2
        var h2 := 8.0 + float((parity + 2) % 3) * 1.4
        var c_pos := Vector2(candle_x, floor_y - 1.5)
        carpets.candles.append({
            "pos": c_pos,
            "shrine_id": shrine_id,
            "wax": palette.wax,
            "flame": Color(flame_col.r, flame_col.g, flame_col.b, 0.94),
            "amber_halo": amber_col,
            "bronze": palette.chain,
            "bronze_hi": palette.chain_hi,
            "phase": float(posmod(seed_val + ci * 19, 31)) * 0.21,
            "bounds": Rect2(c_pos - Vector2(20.0, 36.0), Vector2(40.0, 44.0)),
            "sticks": [
                {"dx": -5.0, "h": h0, "w": 3.8, "drip": h0 * 0.46, "drip_side": -1.0},
                {"dx": 0.2, "h": h1, "w": 4.4, "drip": h1 * 0.52, "drip_side": 1.0},
                {"dx": 5.2, "h": h2, "w": 3.5, "drip": h2 * 0.42, "drip_side": 1.0},
            ],
        })
    if not shrine_id.is_empty():
        var incense_col: Color = palette.get("incense", Color(0.90, 0.90, 0.86, 0.36))
        var censer_offset := clampf(span * 0.28, 24.0, 52.0)
        for ci in 2:
            var side := -1.0 if ci == 0 else 1.0
            var cen_x := clampf(cx + side * censer_offset, rug_left + 22.0, rug_right - 22.0)
            var cen_pos := Vector2(cen_x, floor_y - 1.2)
            carpets.censers.append({
                "pos": cen_pos,
                "shrine_id": shrine_id,
                "bronze": palette.chain,
                "bronze_hi": palette.chain_hi,
                "gold": palette.rug_gold,
                "ember": palette.warmth,
                "incense": incense_col,
                "phase": float(posmod(seed_val + ci * 13 + 5, 29)) * 0.24,
                "bounds": Rect2(cen_pos - Vector2(22.0, 68.0), Vector2(44.0, 74.0)),
            })
    var floor_glow: Color = palette.glow
    glows.pools.append({
        "rect": Rect2(Vector2(cx - span * 0.65, floor_y - 76.0), Vector2(span * 1.3, 108.0)),
        "color": Color(floor_glow.r, floor_glow.g, floor_glow.b, floor_glow.a * 0.72),
        "shrine_id": shrine_id,
    })


func _try_flank_pair(
    quads: Array[Dictionary],
    tex: Texture2D,
    src: Rect2,
    cx: float,
    floor_y: float,
    target_h: float,
    ideal_offset: float,
    left_lim: float,
    right_lim: float,
    alpha: float
) -> bool:
    if not src.has_area():
        return false
    var w := src.size.x * (target_h / src.size.y)
    var half_w := w * 0.5
    var lx := maxf(left_lim + half_w * 0.72, cx - ideal_offset)
    var rx := minf(right_lim - half_w * 0.72, cx + ideal_offset)
    if cx - lx < 58.0 or rx - cx < 58.0:
        return false
    _append_grounded_quad(quads, tex, src, lx, floor_y, target_h, false,
        Color(0.92, 0.91, 0.90, alpha), Color(0.50, 0.49, 0.54, alpha + 0.03))
    _append_grounded_quad(quads, tex, src, rx, floor_y, target_h, true,
        Color(0.92, 0.91, 0.90, alpha), Color(0.50, 0.49, 0.54, alpha + 0.03))
    return true


func _try_flank_single(
    quads: Array[Dictionary],
    tex: Texture2D,
    src: Rect2,
    cx: float,
    floor_y: float,
    target_h: float,
    ideal_offset: float,
    left_lim: float,
    right_lim: float,
    alpha: float
) -> void:
    _place_side_prop(quads, tex, src, cx, floor_y, target_h, ideal_offset, left_lim, right_lim, false, alpha)


func _place_side_prop(
    quads: Array[Dictionary],
    tex: Texture2D,
    src: Rect2,
    cx: float,
    floor_y: float,
    target_h: float,
    signed_offset: float,
    left_lim: float,
    right_lim: float,
    flip_h: bool,
    alpha: float
) -> void:
    if tex == null or not src.has_area():
        return
    var w := src.size.x * (target_h / src.size.y)
    var half_w := w * 0.5
    var min_x := left_lim + half_w * 0.76
    var max_x := right_lim - half_w * 0.76
    if max_x < min_x:
        return
    var px := clampf(cx + signed_offset, min_x, max_x)
    if absf(px - cx) < 28.0:
        var alt := clampf(cx - signed_offset, min_x, max_x)
        if absf(alt - cx) > absf(px - cx):
            px = alt
    _append_grounded_quad(quads, tex, src, px, floor_y, target_h, flip_h,
        Color(0.97, 0.95, 0.92, alpha), Color(0.56, 0.54, 0.58, minf(1.0, alpha + 0.03)))


func _append_grounded_quad(
    quads: Array[Dictionary],
    tex: Texture2D,
    src: Rect2,
    center_x: float,
    bottom_y: float,
    height: float,
    flip_h: bool,
    top_col: Color,
    bot_col: Color
) -> void:
    if tex == null or not src.has_area() or height <= 1.0:
        return
    var width := src.size.x * (height / src.size.y)
    var dest := Rect2(center_x - width * 0.5, bottom_y - height, width, height)
    _append_rect_quad(quads, tex, src, dest, flip_h, top_col, bot_col)


func _append_top_quad(
    quads: Array[Dictionary],
    tex: Texture2D,
    src: Rect2,
    center_x: float,
    top_y: float,
    height: float,
    flip_h: bool,
    alpha: float
) -> void:
    if tex == null or not src.has_area() or height <= 1.0:
        return
    var width := src.size.x * (height / src.size.y)
    var dest := Rect2(center_x - width * 0.5, top_y, width, height)
    _append_rect_quad(quads, tex, src, dest, flip_h,
        Color(0.84, 0.84, 0.88, alpha), Color(1.0, 0.96, 0.90, alpha))


func _append_rect_quad(
    quads: Array[Dictionary],
    tex: Texture2D,
    src: Rect2,
    dest: Rect2,
    flip_h: bool,
    top_col: Color,
    bot_col: Color
) -> void:
    var tsize := Vector2(tex.get_size())
    if tsize.x <= 0.0 or tsize.y <= 0.0:
        return
    var hx := 0.5 / tsize.x
    var hy := 0.5 / tsize.y
    var u0 := (src.position.x / tsize.x) + hx
    var v0 := (src.position.y / tsize.y) + hy
    var u1 := (src.end.x / tsize.x) - hx
    var v1 := (src.end.y / tsize.y) - hy
    if flip_h:
        var tmp := u0
        u0 = u1
        u1 = tmp
    quads.append({
        "tex": tex,
        "bounds": dest,
        "pts": PackedVector2Array([
            dest.position,
            Vector2(dest.end.x, dest.position.y),
            dest.end,
            Vector2(dest.position.x, dest.end.y),
        ]),
        "uvs": PackedVector2Array([
            Vector2(u0, v0),
            Vector2(u1, v0),
            Vector2(u1, v1),
            Vector2(u0, v1),
        ]),
        "cols": PackedColorArray([top_col, top_col, bot_col, bot_col]),
    })


func _platform_variant_rect(manifest: Dictionary, variant_id: int) -> Rect2:
    var variants: Array = manifest.get("variants", [])
    if variant_id >= 0 and variant_id < variants.size() and variants[variant_id] is Dictionary:
        var r: Array = (variants[variant_id] as Dictionary).get("region", [])
        if r.size() == 4:
            return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
    return Rect2()


func _probe_site(chapter: Dictionary, pos: Vector2) -> Dictionary:
    var best_floor := INF
    var span_left := pos.x - 120.0
    var span_right := pos.x + 120.0
    for plat in chapter.get("platforms", []):
        if not (plat is Dictionary):
            continue
        var role := String(plat.get("collision_role", "")).to_lower()
        if role == "decorative" or role == "no_collision":
            continue
        var r: Array = plat.get("rect", [])
        if r.size() != 4:
            continue
        var x := float(r[0])
        var y := float(r[1])
        var w := float(r[2])
        if pos.x >= x - 24.0 and pos.x <= x + w + 24.0 and y >= pos.y - 18.0 and y <= pos.y + 120.0:
            if y < best_floor:
                best_floor = y
                span_left = x
                span_right = x + w
    for form in chapter.get("terrain", []):
        if not (form is Dictionary):
            continue
        var pts: Array = form.get("surface", [])
        if pts.size() < 2:
            continue
        for i in range(pts.size() - 1):
            var p0: Array = pts[i]
            var p1: Array = pts[i + 1]
            if p0.size() < 2 or p1.size() < 2:
                continue
            var x0 := float(p0[0])
            var y0 := float(p0[1])
            var x1 := float(p1[0])
            var y1 := float(p1[1])
            var lx := minf(x0, x1)
            var rx := maxf(x0, x1)
            if pos.x >= lx - 12.0 and pos.x <= rx + 12.0 and rx > lx + 0.01:
                var u := clampf((pos.x - x0) / (x1 - x0), 0.0, 1.0)
                var sy := lerpf(y0, y1, u)
                if sy >= pos.y - 18.0 and sy <= pos.y + 120.0 and sy < best_floor:
                    best_floor = sy
                    span_left = float(pts[0][0])
                    span_right = float(pts[pts.size() - 1][0])
                    if span_left > span_right:
                        var t := span_left
                        span_left = span_right
                        span_right = t
    var cave: Dictionary = chapter.get("cave_world", {})
    for sr in cave.get("solid_rects", []):
        if not (sr is Array) or sr.size() < 4:
            continue
        var sx := float(sr[0])
        var sy := float(sr[1])
        var sw := float(sr[2])
        if pos.x >= sx - 12.0 and pos.x <= sx + sw + 12.0 and sy >= pos.y - 18.0 and sy <= pos.y + 120.0:
            if sy < best_floor:
                best_floor = sy
                span_left = sx
                span_right = sx + sw
    if not is_finite(best_floor):
        best_floor = pos.y + 40.0

    var best_ceil := -INF
    for sr in cave.get("solid_rects", []):
        if not (sr is Array) or sr.size() < 4:
            continue
        var sx := float(sr[0])
        var sy := float(sr[1])
        var sw := float(sr[2])
        var sh := float(sr[3])
        var bot := sy + sh
        if pos.x >= sx - 8.0 and pos.x <= sx + sw + 8.0 and bot <= best_floor - 110.0 and bot >= best_floor - 880.0:
            if bot > best_ceil:
                best_ceil = bot
    if not is_finite(best_ceil):
        for room in chapter.get("map_rooms", []):
            if not (room is Dictionary):
                continue
            var box: Array = room.get("layout_rect", [])
            if box.size() == 4:
                var rx := float(box[0])
                var ry := float(box[1])
                var rw := float(box[2])
                var rh := float(box[3])
                if pos.x >= rx and pos.x <= rx + rw and pos.y >= ry and pos.y <= ry + rh:
                    best_ceil = ry
                    break
    if not is_finite(best_ceil):
        best_ceil = best_floor - 320.0

    return {
        "pos": pos,
        "floor_y": best_floor,
        "span_left": span_left,
        "span_right": span_right,
        "ceil_y": best_ceil,
    }


static func _material_for_theme(theme: String, palette: Dictionary) -> ShaderMaterial:
    if _prop_materials.has(theme):
        return _prop_materials[theme] as ShaderMaterial
    var mat := ShaderMaterial.new()
    mat.shader = PROP_SHADER
    mat.set_shader_parameter("shadow_tint", palette.shadow)
    mat.set_shader_parameter("warmth_tint", palette.warmth)
    mat.set_shader_parameter("depth_shade", 0.20)
    mat.set_shader_parameter("warmth_strength", 0.22)
    mat.set_shader_parameter("contrast_power", 1.12)
    _prop_materials[theme] = mat
    return mat


static func _shared_additive_material() -> CanvasItemMaterial:
    if _additive_material == null:
        _additive_material = CanvasItemMaterial.new()
        _additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    return _additive_material


static func _shared_glow_texture() -> GradientTexture2D:
    if _glow_texture == null:
        var grad := Gradient.new()
        grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
        grad.offsets = PackedFloat32Array([0.0, 0.16, 0.36, 0.62, 0.84, 1.0])
        grad.colors = PackedColorArray([
            Color(1.0, 0.93, 0.68, 0.72),
            Color(1.0, 0.78, 0.42, 0.48),
            Color(0.94, 0.60, 0.26, 0.25),
            Color(0.76, 0.40, 0.16, 0.09),
            Color(0.60, 0.30, 0.11, 0.02),
            Color(0.54, 0.26, 0.10, 0.0),
        ])
        _glow_texture = GradientTexture2D.new()
        _glow_texture.width = 128
        _glow_texture.height = 128
        _glow_texture.fill = GradientTexture2D.FILL_RADIAL
        _glow_texture.fill_from = Vector2(0.5, 0.5)
        _glow_texture.fill_to = Vector2(1.0, 0.5)
        _glow_texture.gradient = grad
    return _glow_texture
