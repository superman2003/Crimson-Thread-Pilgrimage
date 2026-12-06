extends Node2D
## Builds rich multi-plane hand-drawn architectural dioramas behind all 20 rest
## shrines and 25 NPCs from already-resident decor_atlas.png, platform_atlas.png
## and original_interactables/atlas.png (zero ART.textures growth, zero Area2D child mutation).

const PROP_SHADER := preload("res://shaders/sanctuary_prop.gdshader")
const INTERACTABLES_ATLAS_PATH := "res://assets/sprites/original_interactables/atlas.png"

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
    },
}

static var _prop_materials: Dictionary = {}
static var _additive_material: CanvasItemMaterial
static var _glow_texture: GradientTexture2D

var theme_id := "moss_cavern"
var light_anchors: Array[Dictionary] = []
var _site_count := 0


class PropBatchLayer extends Node2D:
    var quads: Array[Dictionary] = []
    var chains: Array[Dictionary] = []

    func _draw() -> void:
        for ch: Dictionary in chains:
            var p0: Vector2 = ch.top
            var p1: Vector2 = ch.bottom
            var col: Color = ch.color
            var hi: Color = ch.hi
            draw_line(p0, p1, col, 3.6, true)
            draw_line(p0 + Vector2(-1.0, 0.0), p1 + Vector2(-1.0, 0.0), hi, 1.2, true)
            var span := p1.y - p0.y
            var links := clampi(int(floor(span / 16.0)), 1, 28)
            for i in links:
                var ly := lerpf(p0.y + 6.0, p1.y - 6.0, (float(i) + 0.5) / float(links))
                draw_circle(Vector2(p0.x, ly), 2.5, col, false, 1.4, true)
        for q: Dictionary in quads:
            var tex: Texture2D = q.tex
            if tex == null:
                continue
            draw_polygon(q.pts, q.cols, q.uvs, tex)


class CarpetCandleLayer extends Node2D:
    var slabs: Array[Dictionary] = []
    var carpets: Array[Dictionary] = []
    var candles: Array[Dictionary] = []

    func _draw() -> void:
        for s: Dictionary in slabs:
            var tex: Texture2D = s.tex
            if tex != null:
                draw_polygon(s.pts, s.cols, s.uvs, tex)
        for rug: Dictionary in carpets:
            _draw_carpet(rug)
        for c: Dictionary in candles:
            _draw_candle_cluster(c)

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
        draw_line(Vector2(left - 4.0, y + 2.5), Vector2(right + 4.0, y + 2.5), Color(0.02, 0.02, 0.03, 0.62), 5.0, true)
        # Main woven sanctuary runner sitting atop the stone tread.
        draw_colored_polygon(PackedVector2Array([
            Vector2(left, y - 3.2),
            Vector2(right, y - 3.2),
            Vector2(right + 3.0, y + 2.2),
            Vector2(left - 3.0, y + 2.2),
        ]), body)
        draw_line(Vector2(left + 2.0, y - 2.6), Vector2(right - 2.0, y - 2.6), gold, 1.7, true)
        draw_line(Vector2(left + 6.0, y - 0.6), Vector2(right - 6.0, y - 0.6), Color(gold, 0.52), 1.1, true)
        # Draped central ceremonial valence hanging 11px over the front stone lip.
        var drape_half := clampf(w * 0.34, 24.0, 96.0)
        var cx := (left + right) * 0.5
        var dl := cx - drape_half
        var dr := cx + drape_half
        var drop := 11.5
        draw_colored_polygon(PackedVector2Array([
            Vector2(dl - 3.0, y + 1.5),
            Vector2(dr + 3.0, y + 1.5),
            Vector2(dr, y + drop + 2.5),
            Vector2(dl, y + drop + 2.5),
        ]), Color(0.02, 0.02, 0.04, 0.54))
        var valence := PackedVector2Array([
            Vector2(dl, y + 0.5),
            Vector2(dr, y + 0.5),
            Vector2(dr - 3.0, y + drop - 1.5),
            Vector2(cx + drape_half * 0.45, y + drop + 1.5),
            Vector2(cx, y + drop - 2.2),
            Vector2(cx - drape_half * 0.45, y + drop + 1.5),
            Vector2(dl + 3.0, y + drop - 1.5),
        ])
        draw_colored_polygon(valence, deep)
        draw_colored_polygon(PackedVector2Array([
            Vector2(dl + 3.0, y + 1.0),
            Vector2(dr - 3.0, y + 1.0),
            Vector2(dr - 6.0, y + drop - 2.6),
            Vector2(dl + 6.0, y + drop - 2.6),
        ]), body)
        draw_polyline(PackedVector2Array([
            Vector2(dl + 2.0, y + 1.2),
            Vector2(dl + 5.0, y + drop - 2.0),
            Vector2(cx, y + drop - 3.2),
            Vector2(dr - 5.0, y + drop - 2.0),
            Vector2(dr - 2.0, y + 1.2),
        ]), gold, 1.5, true)
        # Embroidered center diamond & golden fringe tassels along the draped hem.
        draw_colored_polygon(PackedVector2Array([
            Vector2(cx, y + 2.2),
            Vector2(cx + 5.5, y + 5.6),
            Vector2(cx, y + 9.0),
            Vector2(cx - 5.5, y + 5.6),
        ]), Color(gold, 0.82))
        var tassel_count := clampi(int(floor((dr - dl) / 14.0)), 3, 13)
        for ti in tassel_count:
            var tx := lerpf(dl + 5.0, dr - 5.0, float(ti) / float(maxi(1, tassel_count - 1)))
            var ty := y + drop - 1.2 + (1.4 if ti % 2 == 1 else 0.0)
            draw_line(Vector2(tx, ty - 1.5), Vector2(tx, ty + 3.8), gold, 1.5, true)

    func _draw_candle_cluster(cluster: Dictionary) -> void:
        var origin: Vector2 = cluster.pos
        var wax: Color = cluster.wax
        var flame: Color = cluster.flame
        var ink := Color(0.06, 0.05, 0.07, 0.92)
        var specs: Array = cluster.sticks
        # Melted wax puddle on the stone/carpet edge.
        draw_colored_polygon(PackedVector2Array([
            origin + Vector2(-11.0, 0.8),
            origin + Vector2(-5.0, -1.4),
            origin + Vector2(6.0, -1.4),
            origin + Vector2(11.5, 0.8),
            origin + Vector2(4.0, 2.4),
            origin + Vector2(-6.0, 2.2),
        ]), Color(wax.darkened(0.12), 0.90))
        for st: Dictionary in specs:
            var sx := origin.x + float(st.dx)
            var h := float(st.h)
            var w := float(st.w)
            var top_y := origin.y - h
            draw_rect(Rect2(sx - w * 0.5 - 0.8, top_y - 0.8, w + 1.6, h + 1.2), ink)
            draw_rect(Rect2(sx - w * 0.5, top_y, w, h), wax)
            draw_line(Vector2(sx, top_y), Vector2(sx, top_y - 2.2), ink, 1.1, true)
            # Warm teardrop candle flame.
            draw_colored_polygon(PackedVector2Array([
                Vector2(sx - 2.3, top_y - 2.6),
                Vector2(sx, top_y - 8.2),
                Vector2(sx + 2.3, top_y - 2.6),
                Vector2(sx, top_y - 1.2),
            ]), flame)
            draw_circle(Vector2(sx, top_y - 3.6), 1.2, Color(1.0, 0.97, 0.84, 0.95), true, -1.0, true)


class WarmGlowLayer extends Node2D:
    var glow_tex: Texture2D
    var pools: Array[Dictionary] = []

    func _draw() -> void:
        if glow_tex == null:
            return
        for p: Dictionary in pools:
            var rect: Rect2 = p.rect
            var tint: Color = p.color
            draw_texture_rect(glow_tex, rect, false, tint)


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


func configure(art: Node2D, theme: String, chapter: Dictionary, manifest: Dictionary) -> void:
    theme_id = theme if THEME_PALETTES.has(theme) else "moss_cavern"
    light_anchors.clear()
    _site_count = 0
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
    backstage.z_as_relative = false
    backstage.z_index = -14
    backstage.material = prop_mat
    add_child(backstage)

    var furnishings := PropBatchLayer.new()
    furnishings.name = "SanctuaryFurnishings"
    furnishings.z_as_relative = false
    furnishings.z_index = -11
    furnishings.material = prop_mat
    add_child(furnishings)

    var carpets := CarpetCandleLayer.new()
    carpets.name = "SanctuaryCarpets"
    carpets.z_as_relative = false
    carpets.z_index = -1
    add_child(carpets)

    var glows := WarmGlowLayer.new()
    glows.name = "SanctuaryWarmGlow"
    glows.z_as_relative = false
    glows.z_index = -1
    glows.material = _shared_additive_material()
    glows.glow_tex = _shared_glow_texture()
    add_child(glows)

    var shrine_sites: Array[Dictionary] = []
    for raw_save in chapter.get("save_points", []):
        if not (raw_save is Dictionary):
            continue
        var pos_arr: Array = raw_save.get("position", [])
        if pos_arr.size() < 2:
            continue
        var save_pos := Vector2(float(pos_arr[0]), float(pos_arr[1]))
        var site := _probe_site(chapter, save_pos)
        site["id"] = String(raw_save.get("id", "save_point"))
        site["hidden"] = raw_save.get("hidden") == true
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

    # 4. Ceremonial stone plinth + draped fringed crimson-gold carpet & wax candles (z = -1).
    var rug_left := maxf(left_lim + 8.0, cx - 98.0)
    var rug_right := minf(right_lim - 8.0, cx + 98.0)
    if site.has("paired_npc_pos"):
        var npx: float = (site.paired_npc_pos as Vector2).x
        rug_left = maxf(left_lim + 8.0, minf(cx, npx) - 82.0)
        rug_right = minf(right_lim - 8.0, maxf(cx, npx) + 82.0)
    _add_floor_dressing(cx, rug_left, rug_right, floor_y, palette, plat_tex, ceremonial_rect, carpets, glows, int(String(site.id).hash()))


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
            _add_floor_dressing(cx, n_left, n_right, floor_y, palette, plat_tex, corbel_rect, carpets, glows, int(npc_id.hash()))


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
        furnishings.chains.append({
            "top": Vector2(cx, chain_top),
            "bottom": Vector2(cx, lamp_top + 6.0),
            "color": palette.chain,
            "hi": palette.chain_hi,
        })
    var bulb_pos := Vector2(cx, lamp_top + lamp_h * 0.66)
    var glow_col: Color = palette.glow
    var rx := 156.0 if compact else 196.0
    var ry := 124.0 if compact else 156.0
    glows.pools.append({
        "rect": Rect2(bulb_pos - Vector2(rx, ry), Vector2(rx * 2.0, ry * 2.0)),
        "color": glow_col,
    })
    light_anchors.append({
        "position": bulb_pos,
        "radius": 280.0 if compact else 340.0,
        "color": palette.warmth,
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
    seed_val: int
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
    })
    var flame_col: Color = palette.warmth
    var candle_offsets: Array[float] = [rug_left + 12.0, rug_right - 12.0]
    for ci in candle_offsets.size():
        var candle_x := candle_offsets[ci]
        var parity := posmod(seed_val + ci * 7, 3)
        carpets.candles.append({
            "pos": Vector2(candle_x, floor_y - 1.5),
            "wax": palette.wax,
            "flame": Color(flame_col.r, flame_col.g, flame_col.b, 0.94),
            "sticks": [
                {"dx": -4.6, "h": 9.0 + float(parity) * 1.5, "w": 3.8},
                {"dx": 0.4, "h": 14.5 + float((parity + 1) % 2) * 2.0, "w": 4.4},
                {"dx": 5.0, "h": 7.5 + float((parity + 2) % 3) * 1.2, "w": 3.4},
            ],
        })
    var floor_glow: Color = palette.glow
    glows.pools.append({
        "rect": Rect2(Vector2(cx - span * 0.65, floor_y - 76.0), Vector2(span * 1.3, 108.0)),
        "color": Color(floor_glow.r, floor_glow.g, floor_glow.b, floor_glow.a * 0.72),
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
        grad.offsets = PackedFloat32Array([0.0, 0.28, 0.65, 1.0])
        grad.colors = PackedColorArray([
            Color(1.0, 0.88, 0.56, 0.72),
            Color(0.96, 0.66, 0.30, 0.34),
            Color(0.76, 0.42, 0.16, 0.09),
            Color(0.60, 0.30, 0.10, 0.0),
        ])
        _glow_texture = GradientTexture2D.new()
        _glow_texture.width = 128
        _glow_texture.height = 128
        _glow_texture.fill = GradientTexture2D.FILL_RADIAL
        _glow_texture.fill_from = Vector2(0.5, 0.5)
        _glow_texture.fill_to = Vector2(1.0, 0.5)
        _glow_texture.gradient = grad
    return _glow_texture
