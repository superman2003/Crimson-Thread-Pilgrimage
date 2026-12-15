extends Node2D
## Deterministic six-biome hand-inked surface ecology and stone/metal/bone coping rims.
## Pure batch _draw() on two childless Node2D layers (back z=-1 over WalkableContour,
## front z=13 skimming player ankles): zero Polygon2D, zero colliders, 30 Hz DecorativeMotion.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")

const BUCKET_WIDTH := 512.0
const CULL_QUANTUM := 128.0
const CULL_MARGIN := 112.0
const MOTIF_PADDING := 36.0
const CAVE_GRID := 256.0
const RUSH_RADIUS_X := 56.0
const RUSH_RADIUS_Y := 52.0
const SPRING_STIFFNESS := 48.0
const SPRING_DAMPING := 7.0
const BREEZE_REDRAW_INTERVAL := 1.0 / 12.0

enum {
    KIND_MOSS_FERN = 0,
    KIND_MOSS_CLOVER = 1,
    KIND_MOSS_PEBBLE = 2,
    KIND_MOSS_BELL_SHARD = 3,
    KIND_MOSS_MYCENA = 4,
    KIND_FOUNDRY_RIVET_PLATE = 10,
    KIND_FOUNDRY_HEX_BOLT = 11,
    KIND_FOUNDRY_GRATE_TEETH = 12,
    KIND_FOUNDRY_PIPE_STUB = 13,
    KIND_FOUNDRY_PUDDLE = 14,
    KIND_ARCHIVE_VELLUM_PAGE = 20,
    KIND_ARCHIVE_CANDLE_STUB = 21,
    KIND_ARCHIVE_SALT_CLUSTER = 22,
    KIND_ARCHIVE_MOLDING = 23,
    KIND_GREENHOUSE_TENDRIL = 30,
    KIND_GREENHOUSE_BELLFLOWER = 31,
    KIND_GREENHOUSE_PETAL_DRIFT = 32,
    KIND_GREENHOUSE_ROOT_KNOT = 33,
    KIND_OBSIDIAN_BASALT_TEETH = 40,
    KIND_OBSIDIAN_BROKEN_HALBERD = 41,
    KIND_OBSIDIAN_EMBER_ASH = 42,
    KIND_OBSIDIAN_CHARRED_POST = 43,
    KIND_CROWN_BONE_THORNS = 50,
    KIND_CROWN_SILVER_NEEDLES = 51,
    KIND_CROWN_CRIMSON_SILK = 52,
}

const BIOME_PALETTES := {
    "moss_cavern": {
        "ink": Color(0.035, 0.055, 0.048, 0.94),
        "coping_dark": Color(0.11, 0.16, 0.14, 0.92),
        "coping_mid": Color(0.18, 0.26, 0.21, 0.90),
        "coping_rim": Color(0.50, 0.64, 0.41, 0.82),
        "foliage_dark": Color(0.11, 0.21, 0.15, 0.95),
        "foliage_mid": Color(0.24, 0.39, 0.25, 0.94),
        "foliage_lit": Color(0.56, 0.71, 0.42, 0.90),
        "accent_body": Color(0.36, 0.31, 0.19, 0.93),
        "accent_lit": Color(0.76, 0.65, 0.38, 0.88),
        "glow": Color(0.54, 0.88, 0.78, 0.78),
    },
    "rain_foundry": {
        "ink": Color(0.032, 0.048, 0.060, 0.95),
        "coping_dark": Color(0.11, 0.15, 0.18, 0.93),
        "coping_mid": Color(0.19, 0.25, 0.29, 0.91),
        "coping_rim": Color(0.49, 0.65, 0.72, 0.82),
        "foliage_dark": Color(0.13, 0.18, 0.21, 0.95),
        "foliage_mid": Color(0.24, 0.31, 0.35, 0.94),
        "foliage_lit": Color(0.56, 0.72, 0.79, 0.88),
        "accent_body": Color(0.40, 0.28, 0.19, 0.93),
        "accent_lit": Color(0.73, 0.56, 0.36, 0.86),
        "glow": Color(0.58, 0.82, 0.92, 0.52),
    },
    "salt_archive": {
        "ink": Color(0.055, 0.046, 0.062, 0.94),
        "coping_dark": Color(0.19, 0.17, 0.21, 0.92),
        "coping_mid": Color(0.31, 0.28, 0.32, 0.90),
        "coping_rim": Color(0.76, 0.71, 0.61, 0.82),
        "foliage_dark": Color(0.42, 0.37, 0.31, 0.95),
        "foliage_mid": Color(0.73, 0.67, 0.56, 0.94),
        "foliage_lit": Color(0.92, 0.88, 0.79, 0.92),
        "accent_body": Color(0.58, 0.20, 0.24, 0.92),
        "accent_lit": Color(0.86, 0.84, 0.93, 0.90),
        "glow": Color(0.95, 0.78, 0.45, 0.72),
    },
    "string_greenhouse": {
        "ink": Color(0.038, 0.058, 0.044, 0.94),
        "coping_dark": Color(0.14, 0.18, 0.13, 0.92),
        "coping_mid": Color(0.25, 0.28, 0.19, 0.90),
        "coping_rim": Color(0.55, 0.69, 0.41, 0.84),
        "foliage_dark": Color(0.13, 0.24, 0.16, 0.95),
        "foliage_mid": Color(0.28, 0.45, 0.27, 0.94),
        "foliage_lit": Color(0.62, 0.78, 0.45, 0.90),
        "accent_body": Color(0.66, 0.36, 0.44, 0.94),
        "accent_lit": Color(0.93, 0.72, 0.77, 0.92),
        "glow": Color(0.95, 0.85, 0.56, 0.80),
    },
    "obsidian_pilgrim": {
        "ink": Color(0.036, 0.030, 0.044, 0.95),
        "coping_dark": Color(0.12, 0.10, 0.14, 0.93),
        "coping_mid": Color(0.21, 0.18, 0.24, 0.91),
        "coping_rim": Color(0.53, 0.44, 0.54, 0.80),
        "foliage_dark": Color(0.13, 0.11, 0.16, 0.96),
        "foliage_mid": Color(0.25, 0.22, 0.29, 0.94),
        "foliage_lit": Color(0.57, 0.50, 0.62, 0.88),
        "accent_body": Color(0.54, 0.16, 0.19, 0.93),
        "accent_lit": Color(0.94, 0.47, 0.24, 0.88),
        "glow": Color(0.98, 0.52, 0.22, 0.78),
    },
    "silent_crown": {
        "ink": Color(0.038, 0.044, 0.064, 0.95),
        "coping_dark": Color(0.16, 0.18, 0.24, 0.92),
        "coping_mid": Color(0.30, 0.33, 0.41, 0.90),
        "coping_rim": Color(0.76, 0.79, 0.88, 0.84),
        "foliage_dark": Color(0.36, 0.39, 0.48, 0.95),
        "foliage_mid": Color(0.66, 0.69, 0.77, 0.94),
        "foliage_lit": Color(0.91, 0.92, 0.96, 0.92),
        "accent_body": Color(0.56, 0.12, 0.20, 0.93),
        "accent_lit": Color(0.88, 0.26, 0.35, 0.90),
        "glow": Color(0.84, 0.88, 0.98, 0.76),
    },
}

class StaticBackLayer extends Node2D:
    var controller: Node2D

    func _draw() -> void:
        if is_instance_valid(controller):
            controller._draw_static_back_canvas(self)


class FrontFoliageLayer extends Node2D:
    var controller: Node2D

    func _draw() -> void:
        if is_instance_valid(controller):
            controller._draw_front_canvas(self)


static var _software_gl_cached := -1


static func _is_software_gl() -> bool:
    if _software_gl_cached < 0:
        var adapter := RenderingServer.get_video_adapter_name().to_lower()
        var sw := false
        for token in ["llvmpipe", "lavapipe", "softpipe", "swiftshader", "d3d12 warp", "software"]:
            if adapter.contains(token):
                sw = true
                break
        _software_gl_cached = 1 if sw else 0
    return _software_gl_cached == 1


var theme_id := "moss_cavern"
var palette: Dictionary = BIOME_PALETTES["moss_cavern"]
var static_back_layer: StaticBackLayer
var front_layer: FrontFoliageLayer
var _use_aa := true
var _spring_redraw_accum := 0.0
var clock := MOTION.new()
var elapsed := 0.0
var _cull_bounds := Rect2()
var _content_bounds := Rect2()
var _cave_grid: Dictionary = {}
var _cave_rects: Array[Rect2] = []

var coping_pieces: Array[Dictionary] = []
var coping_buckets: Dictionary = {}
var clusters: Array[Dictionary] = []
var static_back_buckets: Dictionary = {}
var back_buckets: Dictionary = {}
var front_buckets: Dictionary = {}
var _sway_buckets: Dictionary = {}
var bend_angles := PackedFloat32Array()
var bend_velocities := PackedFloat32Array()
var _awake_indices: Array[int] = []
var _prev_player_pos := Vector2.ZERO
var _has_prev_player := false
var _breeze_redraw_accum := 0.0
var _has_visible_sway := false
var _has_visible_front := false


static func normalize_theme(raw_theme: String) -> String:
    if raw_theme == "moss_bell" or raw_theme.is_empty():
        return "moss_cavern"
    return raw_theme if BIOME_PALETTES.has(raw_theme) else "moss_cavern"


static func attach(parent: Node, config: Dictionary, raw_theme: String, initial_focus: Vector2 = Vector2.ZERO, has_initial_focus: bool = false) -> Node2D:
    var static_back := parent.get_node_or_null("SurfaceCopingStatic") as StaticBackLayer
    if static_back == null:
        var stale_static := parent.get_node_or_null("SurfaceCopingStatic")
        if stale_static != null:
            parent.remove_child(stale_static)
            stale_static.free()
        static_back = StaticBackLayer.new()
        static_back.name = "SurfaceCopingStatic"
        static_back.z_index = -1
        static_back.set_process(false)
        parent.add_child(static_back)
    var back := parent.get_node_or_null("SurfaceFoliageBack") as Node2D
    if back == null or not ("front_layer" in back):
        if back != null:
            parent.remove_child(back)
            back.free()
        back = new()
        back.name = "SurfaceFoliageBack"
        back.z_index = -1
        parent.add_child(back)
    static_back.controller = back
    back.static_back_layer = static_back
    var front := parent.get_node_or_null("SurfaceFoliageFront") as FrontFoliageLayer
    if front == null:
        var stale := parent.get_node_or_null("SurfaceFoliageFront")
        if stale != null:
            parent.remove_child(stale)
            stale.free()
        front = FrontFoliageLayer.new()
        front.name = "SurfaceFoliageFront"
        front.z_as_relative = false
        front.z_index = 13
        front.set_process(false)
        parent.add_child(front)
    front.controller = back
    back.front_layer = front
    back.configure(config, raw_theme, initial_focus, has_initial_focus)
    return back


func configure(config: Dictionary, raw_theme: String, initial_focus: Vector2 = Vector2.ZERO, has_initial_focus: bool = false) -> void:
    theme_id = normalize_theme(raw_theme)
    palette = BIOME_PALETTES[theme_id]
    _use_aa = not _is_software_gl()
    elapsed = 0.0
    _breeze_redraw_accum = 0.0
    _spring_redraw_accum = 0.0
    _has_visible_sway = false
    _has_visible_front = false
    _cull_bounds = Rect2()
    _content_bounds = Rect2()
    _has_prev_player = false
    coping_pieces.clear()
    coping_buckets.clear()
    clusters.clear()
    static_back_buckets.clear()
    back_buckets.clear()
    front_buckets.clear()
    _sway_buckets.clear()
    _awake_indices.clear()
    _index_cave_solids(config.get("cave_world", {}).get("solid_rects", []))

    var bridge_terrains: Dictionary = {}
    var terrain_has_solid: Dictionary = {}
    for plat in config.get("platforms", []):
        if not plat is Dictionary or not plat.has("terrain_id"):
            continue
        var tid := String(plat.get("terrain_id", ""))
        if tid.is_empty():
            continue
        var role := String(plat.get("collision_role", "floor")).to_lower()
        if role == "one_way":
            bridge_terrains[tid] = true
        else:
            terrain_has_solid[tid] = true

    var span_index := 0
    for form in config.get("terrain", []):
        if not form is Dictionary:
            continue
        var tid := String(form.get("id", ""))
        var kind := String(form.get("kind", "ground")).to_lower()
        var pure_bridge := (kind == "bridge" or bridge_terrains.has(tid)) and not terrain_has_solid.has(tid)
        if pure_bridge:
            continue
        var surface: Array = form.get("surface", [])
        for i in range(surface.size() - 1):
            var a := Vector2(float(surface[i][0]), float(surface[i][1]))
            var b := Vector2(float(surface[i + 1][0]), float(surface[i + 1][1]))
            if b.x <= a.x + 12.0:
                continue
            _populate_span(a, b, _hash_str(tid) + float(i) * 19.37 + float(span_index) * 3.1, true)
            span_index += 1

    for plat in config.get("platforms", []):
        if not plat is Dictionary or plat.has("terrain_id"):
            continue
        var role := String(plat.get("collision_role", "floor")).to_lower()
        if role in ["one_way", "ceiling", "wall", "decorative", "no_collision"]:
            continue
        var pid := String(plat.get("id", "")).to_lower()
        var mat := String(plat.get("material", "moss_stone")).to_lower()
        if _excluded_platform(pid, mat):
            continue
        var rect: Array = plat.get("rect", [])
        if rect.size() != 4:
            continue
        var w := float(rect[2])
        var h := float(rect[3])
        if w < 56.0 or h < 12.0 or w < h * 0.85:
            continue
        var inset := minf(10.0, w * 0.14)
        var left := Vector2(float(rect[0]) + inset, float(rect[1]))
        var right := Vector2(float(rect[0]) + w - inset, float(rect[1]))
        if right.x <= left.x + 16.0:
            continue
        _populate_span(left, right, _hash_str(pid) + float(span_index) * 7.13, false)
        span_index += 1

    bend_angles.resize(clusters.size())
    bend_angles.fill(0.0)
    bend_velocities.resize(clusters.size())
    bend_velocities.fill(0.0)
    if has_initial_focus:
        refresh_view(Rect2(initial_focus - Vector2(640, 360), Vector2(1280, 720)))
        return
    var start: Array = config.get("player_start", [320, 320])
    if start.size() >= 2:
        var focus := Vector2(float(start[0]), float(start[1]))
        refresh_view(Rect2(focus - Vector2(640, 360), Vector2(1280, 720)))
    else:
        queue_redraw()
        if is_instance_valid(static_back_layer):
            static_back_layer.queue_redraw()
        if is_instance_valid(front_layer):
            front_layer.queue_redraw()


func _excluded_platform(pid: String, mat: String) -> bool:
    for token in ["wall", "gate", "roof", "ceiling", "blocker", "seal", "bridge"]:
        if pid.contains(token) or mat.contains(token):
            return true
    return false


func _index_cave_solids(raw_rects: Array) -> void:
    _cave_grid.clear()
    _cave_rects.clear()
    for item in raw_rects:
        if not item is Array or item.size() != 4:
            continue
        var r := Rect2(float(item[0]), float(item[1]), float(item[2]), float(item[3]))
        if not r.has_area():
            continue
        var idx := _cave_rects.size()
        _cave_rects.append(r)
        var x0 := floori(r.position.x / CAVE_GRID)
        var x1 := floori(r.end.x / CAVE_GRID)
        var y0 := floori(r.position.y / CAVE_GRID)
        var y1 := floori(r.end.y / CAVE_GRID)
        for gx in range(x0, x1 + 1):
            for gy in range(y0, y1 + 1):
                var key := Vector2i(gx, gy)
                if not _cave_grid.has(key):
                    _cave_grid[key] = PackedInt32Array()
                _cave_grid[key].append(idx)


func _is_buried_in_cave(point: Vector2) -> bool:
    var key := Vector2i(floori(point.x / CAVE_GRID), floori(point.y / CAVE_GRID))
    if not _cave_grid.has(key):
        return false
    var cell: PackedInt32Array = _cave_grid[key]
    for idx in cell:
        if _cave_rects[idx].has_point(point):
            return true
    return false


func _hash1(x: float, y: float) -> float:
    return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)


func _hash_str(s: String) -> float:
    var acc := 17.31
    for i in range(s.length()):
        acc = fposmod(acc * 31.7 + float(s.unicode_at(i)) * 0.137, 997.0)
    return acc


func _populate_span(a: Vector2, b: Vector2, seed_base: float, include_coping: bool) -> void:
    var delta := b - a
    var length := delta.length()
    if length < 16.0:
        return
    var tangent := delta / length
    var normal := Vector2(tangent.y, -tangent.x)
    var slope := absf(delta.y / maxf(delta.x, 1.0))

    if include_coping:
        var cursor := 0.0
        var step_idx := 0
        while cursor < length - 8.0:
            var h1 := _hash1(seed_base + float(step_idx) * 1.7, a.y * 0.05)
            var piece_w := minf(lerpf(24.0, 44.0, h1), length - cursor)
            if piece_w < 10.0:
                break
            var mid := a + tangent * (cursor + piece_w * 0.5)
            if not _is_buried_in_cave(mid + normal * 6.0):
                var piece := {
                    "pos": mid,
                    "tangent": tangent,
                    "normal": normal,
                    "half_w": piece_w * 0.5,
                    "lift": lerpf(1.6, 3.8, _hash1(seed_base, float(step_idx) * 3.9 + 2.1)),
                    "sink": lerpf(2.4, 5.2, _hash1(seed_base + 5.0, float(step_idx) * 2.3)),
                    "seed": h1,
                }
                var c_idx := coping_pieces.size()
                coping_pieces.append(piece)
                var bucket := floori(mid.x / BUCKET_WIDTH)
                if not coping_buckets.has(bucket):
                    coping_buckets[bucket] = PackedInt32Array()
                coping_buckets[bucket].append(c_idx)
                _expand_content_bounds(mid)
            cursor += piece_w + lerpf(1.5, 6.5, _hash1(seed_base + 9.4, float(step_idx) * 4.1))
            step_idx += 1

    var spacing := 25.0 if include_coping else 32.0
    var pos_cursor := lerpf(8.0, 20.0, _hash1(seed_base, 1.17))
    var idx := 0
    while pos_cursor < length - 8.0:
        var r0 := _hash1(seed_base + float(idx) * 2.71, 3.13)
        var r1 := _hash1(seed_base + float(idx) * 5.39, 7.91)
        var r2 := _hash1(seed_base + float(idx) * 8.17, 13.47)
        var world_pt := a + tangent * pos_cursor
        if not _is_buried_in_cave(world_pt + normal * 12.0):
            var spec := _pick_motif(r0, r1, r2, slope, include_coping)
            var cluster_idx := clusters.size()
            var is_front := int(spec.layer) == 1
            clusters.append({
                "pos": world_pt,
                "tangent": tangent,
                "normal": normal,
                "kind": int(spec.kind),
                "layer": int(spec.layer),
                "scale": float(spec.scale),
                "flip": -1.0 if r2 < 0.5 else 1.0,
                "phase": r1 * TAU,
                "sway_amp": float(spec.sway_amp),
                "sway_freq": float(spec.sway_freq),
                "reactive": bool(spec.reactive),
                "seed": r0,
            })
            var bucket_key := floori(world_pt.x / BUCKET_WIDTH)
            var is_dynamic := float(spec.sway_amp) > 0.0 or bool(spec.reactive) or int(spec.kind) == KIND_OBSIDIAN_EMBER_ASH
            var target_map := front_buckets if is_front else (back_buckets if is_dynamic else static_back_buckets)
            if not target_map.has(bucket_key):
                target_map[bucket_key] = PackedInt32Array()
            target_map[bucket_key].append(cluster_idx)
            if float(spec.sway_amp) > 0.0 or int(spec.kind) == KIND_OBSIDIAN_EMBER_ASH:
                _sway_buckets[bucket_key] = true
            _expand_content_bounds(world_pt)
        pos_cursor += spacing * lerpf(0.68, 1.42, r1)
        idx += 1


func _pick_motif(r0: float, r1: float, r2: float, slope: float, is_landform: bool) -> Dictionary:
    var front := (r2 > 0.74) if is_landform else (r2 > 0.82)
    match theme_id:
        "moss_cavern":
            if r0 < 0.30:
                return {"kind": KIND_MOSS_FERN, "layer": 1 if front else 0, "scale": lerpf(0.82, 1.24, r1) * (0.78 if front else 1.0), "sway_amp": 0.085, "sway_freq": lerpf(1.4, 2.1, r1), "reactive": true}
            elif r0 < 0.58:
                return {"kind": KIND_MOSS_CLOVER, "layer": 1 if front else 0, "scale": lerpf(0.85, 1.22, r1) * (0.82 if front else 1.0), "sway_amp": 0.075, "sway_freq": lerpf(1.6, 2.4, r1), "reactive": true}
            elif r0 < 0.76:
                return {"kind": KIND_MOSS_PEBBLE, "layer": 0, "scale": lerpf(0.85, 1.25, r1), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            elif r0 < 0.88:
                return {"kind": KIND_MOSS_BELL_SHARD, "layer": 0, "scale": lerpf(0.85, 1.15, r1), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            else:
                return {"kind": KIND_MOSS_MYCENA, "layer": 1 if (front and r1 > 0.4) else 0, "scale": lerpf(0.84, 1.18, r1), "sway_amp": 0.045, "sway_freq": lerpf(1.1, 1.6, r1), "reactive": true}
        "rain_foundry":
            if r0 < 0.27:
                return {"kind": KIND_FOUNDRY_RIVET_PLATE, "layer": 1 if (front and r1 > 0.55) else 0, "scale": lerpf(0.86, 1.22, r1), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            elif r0 < 0.49:
                return {"kind": KIND_FOUNDRY_HEX_BOLT, "layer": 0, "scale": lerpf(0.85, 1.20, r1), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            elif r0 < 0.70:
                return {"kind": KIND_FOUNDRY_GRATE_TEETH, "layer": 0, "scale": lerpf(0.88, 1.20, r1), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            elif r0 < 0.86 or slope >= 0.08:
                return {"kind": KIND_FOUNDRY_PIPE_STUB, "layer": 1 if front else 0, "scale": lerpf(0.84, 1.18, r1) * (0.82 if front else 1.0), "sway_amp": 0.035, "sway_freq": 1.7, "reactive": true}
            else:
                return {"kind": KIND_FOUNDRY_PUDDLE, "layer": 0, "scale": lerpf(0.90, 1.35, r1), "sway_amp": 0.04, "sway_freq": 1.9, "reactive": true}
        "salt_archive":
            if r0 < 0.36:
                return {"kind": KIND_ARCHIVE_VELLUM_PAGE, "layer": 1 if front else 0, "scale": lerpf(0.85, 1.25, r1) * (0.85 if front else 1.0), "sway_amp": 0.07, "sway_freq": lerpf(1.3, 2.0, r1), "reactive": true}
            elif r0 < 0.56:
                return {"kind": KIND_ARCHIVE_CANDLE_STUB, "layer": 0, "scale": lerpf(0.84, 1.20, r1), "sway_amp": 0.03, "sway_freq": 2.3, "reactive": true}
            elif r0 < 0.80:
                return {"kind": KIND_ARCHIVE_SALT_CLUSTER, "layer": 1 if (front and r1 > 0.45) else 0, "scale": lerpf(0.85, 1.24, r1) * (0.80 if front else 1.0), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            else:
                return {"kind": KIND_ARCHIVE_MOLDING, "layer": 0, "scale": lerpf(0.88, 1.22, r1), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
        "string_greenhouse":
            if r0 < 0.32:
                return {"kind": KIND_GREENHOUSE_TENDRIL, "layer": 1 if front else 0, "scale": lerpf(0.85, 1.26, r1) * (0.80 if front else 1.0), "sway_amp": 0.095, "sway_freq": lerpf(1.4, 2.2, r1), "reactive": true}
            elif r0 < 0.60:
                return {"kind": KIND_GREENHOUSE_BELLFLOWER, "layer": 1 if front else 0, "scale": lerpf(0.84, 1.22, r1) * (0.80 if front else 1.0), "sway_amp": 0.085, "sway_freq": lerpf(1.3, 1.9, r1), "reactive": true}
            elif r0 < 0.82:
                return {"kind": KIND_GREENHOUSE_PETAL_DRIFT, "layer": 1 if (front and r1 > 0.5) else 0, "scale": lerpf(0.88, 1.26, r1), "sway_amp": 0.05, "sway_freq": 1.8, "reactive": true}
            else:
                return {"kind": KIND_GREENHOUSE_ROOT_KNOT, "layer": 0, "scale": lerpf(0.86, 1.22, r1), "sway_amp": 0.04, "sway_freq": 1.5, "reactive": true}
        "obsidian_pilgrim":
            if r0 < 0.34:
                return {"kind": KIND_OBSIDIAN_BASALT_TEETH, "layer": 1 if (front and r1 > 0.45) else 0, "scale": lerpf(0.85, 1.25, r1) * (0.80 if front else 1.0), "sway_amp": 0.0, "sway_freq": 0.0, "reactive": false}
            elif r0 < 0.58:
                return {"kind": KIND_OBSIDIAN_BROKEN_HALBERD, "layer": 1 if (front and r1 > 0.6) else 0, "scale": lerpf(0.85, 1.20, r1) * (0.82 if front else 1.0), "sway_amp": 0.08, "sway_freq": lerpf(1.7, 2.5, r1), "reactive": true}
            elif r0 < 0.80:
                return {"kind": KIND_OBSIDIAN_EMBER_ASH, "layer": 0, "scale": lerpf(0.88, 1.28, r1), "sway_amp": 0.04, "sway_freq": 1.6, "reactive": true}
            else:
                return {"kind": KIND_OBSIDIAN_CHARRED_POST, "layer": 0, "scale": lerpf(0.86, 1.18, r1), "sway_amp": 0.03, "sway_freq": 1.4, "reactive": true}
        _:
            if r0 < 0.38:
                return {"kind": KIND_CROWN_BONE_THORNS, "layer": 1 if front else 0, "scale": lerpf(0.85, 1.25, r1) * (0.80 if front else 1.0), "sway_amp": 0.055, "sway_freq": lerpf(1.2, 1.8, r1), "reactive": true}
            elif r0 < 0.68:
                return {"kind": KIND_CROWN_SILVER_NEEDLES, "layer": 1 if (front and r1 > 0.45) else 0, "scale": lerpf(0.85, 1.22, r1) * (0.82 if front else 1.0), "sway_amp": 0.04, "sway_freq": 1.5, "reactive": true}
            else:
                return {"kind": KIND_CROWN_CRIMSON_SILK, "layer": 1 if front else 0, "scale": lerpf(0.88, 1.26, r1), "sway_amp": 0.09, "sway_freq": lerpf(1.5, 2.3, r1), "reactive": true}


func distinct_motif_kinds() -> Array[int]:
    var seen: Dictionary = {}
    for c in clusters:
        seen[int(c.kind)] = true
    var out: Array[int] = []
    for k in seen.keys():
        out.append(int(k))
    out.sort()
    return out


func sloped_cluster_count() -> int:
    var count := 0
    for c in clusters:
        var n: Vector2 = c.normal
        if absf(n.x) > 0.02:
            count += 1
    return count


func layer_cluster_count(target_layer: int) -> int:
    var count := 0
    for c in clusters:
        if int(c.layer) == target_layer:
            count += 1
    return count


func max_active_bend() -> float:
    var peak := 0.0
    for idx in _awake_indices:
        peak = maxf(peak, absf(bend_angles[idx]))
    return peak


func refresh_view(explicit_world_bounds: Rect2 = Rect2()) -> void:
    var raw := explicit_world_bounds
    if not raw.has_area():
        if not is_inside_tree():
            return
        raw = _compute_world_viewport()
    if not raw.has_area():
        return
    # Software GL replays cached drawing commands every frame. Keep the same
    # overscan as hardware GL instead of submitting several adjacent floors.
    var grown := raw.grow(CULL_MARGIN)
    var start := (grown.position / CULL_QUANTUM).floor() * CULL_QUANTUM
    var finish := (grown.end / CULL_QUANTUM).ceil() * CULL_QUANTUM
    var quantized := Rect2(start, finish - start)
    if quantized == _cull_bounds:
        return
    _cull_bounds = quantized
    _refresh_bucket_flags(_cull_bounds)
    if _has_visible_content(_cull_bounds):
        position = _cull_bounds.get_center()
    _breeze_redraw_accum = 0.0
    queue_redraw()
    if is_instance_valid(static_back_layer):
        static_back_layer.queue_redraw()
    if is_instance_valid(front_layer):
        front_layer.queue_redraw()


func _refresh_bucket_flags(bounds: Rect2) -> void:
    _has_visible_sway = false
    _has_visible_front = false
    if not bounds.has_area() or not _content_bounds.has_area() or not bounds.intersects(_content_bounds):
        return
    var b0 := floori(bounds.position.x / BUCKET_WIDTH)
    var b1 := floori(bounds.end.x / BUCKET_WIDTH)
    for b in range(b0, b1 + 1):
        if _sway_buckets.has(b):
            _has_visible_sway = true
        if front_buckets.has(b):
            _has_visible_front = true


func _compute_world_viewport() -> Rect2:
    if not is_inside_tree():
        return Rect2()
    var vp := get_viewport()
    if vp == null:
        return Rect2()
    var screen := get_viewport_rect()
    if not screen.has_area():
        return Rect2()
    var xform := vp.get_canvas_transform()
    if absf(xform.determinant()) <= 0.0001:
        return Rect2()
    var inv := xform.affine_inverse()
    var p0 := inv * screen.position
    var bounds := Rect2(p0, Vector2.ZERO)
    for corner in [Vector2(screen.end.x, screen.position.y), screen.end, Vector2(screen.position.x, screen.end.y)]:
        bounds = bounds.expand(inv * corner)
    return bounds


func _expand_content_bounds(pt: Vector2) -> void:
    var box := Rect2(pt - Vector2(28.0, 28.0), Vector2(56.0, 56.0))
    _content_bounds = _content_bounds.merge(box) if _content_bounds.has_area() else box


func _has_visible_content(bounds: Rect2) -> bool:
    if not bounds.has_area() or not _content_bounds.has_area() or not bounds.intersects(_content_bounds):
        return false
    var b0 := floori(bounds.position.x / BUCKET_WIDTH)
    var b1 := floori(bounds.end.x / BUCKET_WIDTH)
    for b in range(b0, b1 + 1):
        if back_buckets.has(b) or static_back_buckets.has(b) or front_buckets.has(b) or coping_buckets.has(b):
            return true
    return false


func _process(delta: float) -> void:
    var host := LEVEL_HOST.of(self)
    if is_instance_valid(host) and LEVEL_HOST.container(host) != null and not LEVEL_HOST.owns(host, self):
        return
    refresh_view()
    if not _has_visible_content(_cull_bounds):
        clock.redraw_clock = 0.0
        _breeze_redraw_accum = 0.0
        return
    var vp_rect := get_viewport_rect()
    if vp_rect.has_area():
        var canvas_pt := get_global_transform_with_canvas().origin
        if not canvas_pt.is_finite() or not vp_rect.grow(120.0).has_point(canvas_pt):
            position = _cull_bounds.get_center()
            queue_redraw()
            if is_instance_valid(static_back_layer):
                static_back_layer.queue_redraw()
    if not clock.step(self, delta):
        return
    var step_dt := clampf(clock.elapsed - elapsed, 0.0, 0.1)
    elapsed = clock.elapsed
    _step_player_interaction(step_dt)
    var had_awake := not _awake_indices.is_empty()
    _step_spring_bends(step_dt)
    var sw_gl := not _use_aa
    if had_awake or not _awake_indices.is_empty():
        _breeze_redraw_accum = 0.0
        if sw_gl:
            _spring_redraw_accum += step_dt
            if _spring_redraw_accum + 0.0001 < 0.25 and not _awake_indices.is_empty():
                return
            _spring_redraw_accum = 0.0
        queue_redraw()
        if _has_visible_front and is_instance_valid(front_layer):
            front_layer.queue_redraw()
        return
    if not _has_visible_sway:
        return
    var breeze_interval := 0.45 if sw_gl else BREEZE_REDRAW_INTERVAL
    _breeze_redraw_accum += step_dt
    if _breeze_redraw_accum + 0.0001 < breeze_interval:
        return
    _breeze_redraw_accum = fmod(_breeze_redraw_accum, breeze_interval)
    queue_redraw()
    if _has_visible_front and is_instance_valid(front_layer):
        front_layer.queue_redraw()


func _step_player_interaction(step_dt: float) -> void:
    var host := LEVEL_HOST.of(self)
    if not is_instance_valid(host):
        return
    var player_var: Variant = host.get("player")
    if not (player_var is Node2D) or not is_instance_valid(player_var):
        _has_prev_player = false
        return
    var player := player_var as Node2D
    if player.get("ui_input_locked") == true:
        _has_prev_player = false
        return
    var ppos := player.global_position
    if not ppos.is_finite():
        return
    var vel := Vector2.ZERO
    var raw_vel: Variant = player.get("velocity")
    if raw_vel is Vector2:
        vel = raw_vel
    if vel.length_squared() < 1.0 and _has_prev_player and step_dt > 0.001:
        var moved := ppos - _prev_player_pos
        if moved.length() < 180.0:
            vel = moved / step_dt
    _prev_player_pos = ppos
    _has_prev_player = true

    var sword_active := false
    var atk_shape := player.get_node_or_null("AttackHitbox/CollisionShape2D") as CollisionShape2D
    if atk_shape != null and not atk_shape.disabled:
        sword_active = true

    var speed_x := absf(vel.x)
    if speed_x < 60.0 and not sword_active:
        return

    var b0 := floori((ppos.x - RUSH_RADIUS_X) / BUCKET_WIDTH)
    var b1 := floori((ppos.x + RUSH_RADIUS_X) / BUCKET_WIDTH)
    for bucket_map in [back_buckets, front_buckets]:
        for b in range(b0, b1 + 1):
            if not bucket_map.has(b):
                continue
            var indices: PackedInt32Array = bucket_map[b]
            for idx in indices:
                var c: Dictionary = clusters[idx]
                if not bool(c.reactive):
                    continue
                var cpos: Vector2 = c.pos
                var dx := cpos.x - ppos.x
                var dy := cpos.y - ppos.y
                if absf(dx) > RUSH_RADIUS_X or absf(dy) > RUSH_RADIUS_Y:
                    continue
                var dist := sqrt(dx * dx + dy * dy * 1.15)
                if dist >= RUSH_RADIUS_X:
                    continue
                var prox := 1.0 - dist / RUSH_RADIUS_X
                var dir := signf(vel.x) if speed_x >= 60.0 else (signf(dx) if absf(dx) > 2.0 else 1.0)
                var strength := clampf(speed_x / 285.0, 0.55, 2.05) if speed_x >= 60.0 else 1.45
                var target_bend := clampf(dir * 0.44 * strength * (0.40 + 0.60 * prox), -0.68, 0.68)
                var impulse := (target_bend - bend_angles[idx]) * 19.0
                if absf(impulse) > 0.02:
                    if is_zero_approx(bend_angles[idx]) and is_zero_approx(bend_velocities[idx]):
                        _awake_indices.append(idx)
                    bend_velocities[idx] = clampf(bend_velocities[idx] + impulse * minf(step_dt * 12.0, 1.0), -9.5, 9.5)
                    bend_angles[idx] = clampf(lerpf(bend_angles[idx], target_bend, minf(step_dt * 14.0, 0.72)), -0.70, 0.70)


func _step_spring_bends(step_dt: float) -> void:
    if _awake_indices.is_empty() or step_dt <= 0.0:
        return
    var i := _awake_indices.size() - 1
    while i >= 0:
        var idx := _awake_indices[i]
        var angle := bend_angles[idx]
        var vel := bend_velocities[idx]
        var acc := -SPRING_STIFFNESS * angle - SPRING_DAMPING * vel
        vel += acc * step_dt
        angle = clampf(angle + vel * step_dt, -0.72, 0.72)
        if absf(angle) < 0.003 and absf(vel) < 0.012:
            bend_angles[idx] = 0.0
            bend_velocities[idx] = 0.0
            _awake_indices.remove_at(i)
        else:
            bend_angles[idx] = angle
            bend_velocities[idx] = vel
        i -= 1


func _active_draw_bounds() -> Rect2:
    if _cull_bounds.has_area():
        return _cull_bounds
    var live := _compute_world_viewport()
    return live.grow(CULL_MARGIN) if live.has_area() else Rect2(-1000, -1000, 3200, 2400)


func _fill_poly(canvas: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
    var count := pts.size()
    if count < 3:
        return
    var twice_area := 0.0
    for i in range(count):
        var a := pts[i]
        var b := pts[(i + 1) % count]
        twice_area += a.x * b.y - b.x * a.y
    if absf(twice_area) <= 0.45:
        return
    canvas.draw_colored_polygon(pts, col)


func _draw_static_back_canvas(canvas: CanvasItem) -> void:
    var bounds := _active_draw_bounds()
    var b0 := floori(bounds.position.x / BUCKET_WIDTH)
    var b1 := floori(bounds.end.x / BUCKET_WIDTH)
    var visible_centers := bounds.grow(MOTIF_PADDING)
    var ref_y := bounds.get_center().y

    for b in range(b0, b1 + 1):
        if not coping_buckets.has(b) and not static_back_buckets.has(b):
            continue
        var bucket_origin := Vector2(float(b) * BUCKET_WIDTH + BUCKET_WIDTH * 0.5, ref_y)
        canvas.draw_set_transform(bucket_origin, 0.0, Vector2.ONE)
        if coping_buckets.has(b):
            var c_list: PackedInt32Array = coping_buckets[b]
            for c_idx in c_list:
                var piece: Dictionary = coping_pieces[c_idx]
                var p: Vector2 = piece.pos
                if visible_centers.has_point(p):
                    _draw_coping_piece(canvas, piece, bucket_origin)
        if static_back_buckets.has(b):
            var s_list: PackedInt32Array = static_back_buckets[b]
            for idx in s_list:
                var c: Dictionary = clusters[idx]
                var p: Vector2 = c.pos
                if visible_centers.has_point(p):
                    _draw_cluster(canvas, c, 0.0, bucket_origin)
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
    var bounds := _active_draw_bounds()
    var b0 := floori(bounds.position.x / BUCKET_WIDTH)
    var b1 := floori(bounds.end.x / BUCKET_WIDTH)
    var visible_centers := bounds.grow(MOTIF_PADDING)
    var ref_y := bounds.get_center().y

    for b in range(b0, b1 + 1):
        if not back_buckets.has(b):
            continue
        var bucket_origin := Vector2(float(b) * BUCKET_WIDTH + BUCKET_WIDTH * 0.5, ref_y)
        draw_set_transform(bucket_origin - position, 0.0, Vector2.ONE)
        var list: PackedInt32Array = back_buckets[b]
        for idx in list:
            var c: Dictionary = clusters[idx]
            var p: Vector2 = c.pos
            if visible_centers.has_point(p):
                _draw_cluster(self, c, bend_angles[idx], bucket_origin)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_front_canvas(canvas: CanvasItem) -> void:
    var bounds := _active_draw_bounds()
    var b0 := floori(bounds.position.x / BUCKET_WIDTH)
    var b1 := floori(bounds.end.x / BUCKET_WIDTH)
    var visible_centers := bounds.grow(MOTIF_PADDING)
    var ref_y := bounds.get_center().y
    for b in range(b0, b1 + 1):
        if front_buckets.has(b):
            var bucket_origin := Vector2(float(b) * BUCKET_WIDTH + BUCKET_WIDTH * 0.5, ref_y)
            canvas.draw_set_transform(bucket_origin, 0.0, Vector2.ONE)
            var list: PackedInt32Array = front_buckets[b]
            for idx in list:
                var c: Dictionary = clusters[idx]
                var p: Vector2 = c.pos
                if visible_centers.has_point(p):
                    _draw_cluster(canvas, c, bend_angles[idx], bucket_origin)
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_coping_piece(canvas: CanvasItem, piece: Dictionary, local_origin: Vector2) -> void:
    var p: Vector2 = piece.pos - local_origin
    var t: Vector2 = piece.tangent
    var n: Vector2 = piece.normal
    var hw: float = piece.half_w
    var lift: float = piece.lift
    var sink: float = piece.sink
    var s: float = piece.seed
    var ink: Color = palette.ink
    var dark: Color = palette.coping_dark
    var mid: Color = palette.coping_mid
    var rim: Color = palette.coping_rim

    var p0 := p - t * hw + n * (lift * (0.72 + 0.35 * s))
    var p1 := p - t * (hw * 0.25) + n * lift
    var p2 := p + t * (hw * 0.35) + n * (lift * (1.05 - 0.25 * s))
    var p3 := p + t * hw + n * (lift * 0.68)
    var p4 := p + t * (hw * 0.94) - n * (sink * (0.85 + 0.25 * s))
    var p5 := p - t * (hw * 0.94) - n * sink
    var poly := PackedVector2Array([p0, p1, p2, p3, p4, p5])
    _fill_poly(canvas, poly, dark)
    var upper := PackedVector2Array([p0, p1, p2, p3, p + t * (hw * 0.82) - n * (sink * 0.28), p - t * (hw * 0.82) - n * (sink * 0.32)])
    _fill_poly(canvas, upper, mid)
    canvas.draw_polyline(PackedVector2Array([p0, p1, p2, p3]), rim, 1.35, _use_aa)
    canvas.draw_polyline(PackedVector2Array([p0, p1, p2, p3, p4, p5, p0]), ink, 1.55, _use_aa)
    if theme_id == "rain_foundry" and s > 0.35:
        canvas.draw_circle(p - t * (hw * 0.58) - n * 0.8, 1.5, ink)
        canvas.draw_circle(p + t * (hw * 0.58) - n * 0.8, 1.5, ink)
    elif theme_id == "silent_crown" and s > 0.45:
        canvas.draw_line(p - t * (hw * 0.5) - n * 1.2, p + t * (hw * 0.4) - n * 2.2, palette.accent_body, 1.2, _use_aa)


func _pt(c: Dictionary, lx: float, ly: float, sway: float, local_origin: Vector2) -> Vector2:
    var origin: Vector2 = c.pos - local_origin
    var t: Vector2 = c.tangent
    var n: Vector2 = c.normal
    var sc: float = c.scale
    var fl: float = c.flip
    if absf(sway) <= 0.0005:
        return origin + t * (lx * sc * fl) - n * (ly * sc)
    var h := maxf(0.0, -ly) * sc
    var flex := sway * (0.55 + 0.45 * clampf(h / 18.0, 0.0, 1.4))
    var f2 := flex * flex
    var bx := lx * sc * fl + flex * (1.0 - 0.1666667 * f2) * h
    var by := ly * sc * (1.0 - 0.1922 * f2)
    return origin + t * bx - n * by


func _inked_blade(canvas: CanvasItem, c: Dictionary, sway: float, x0: float, tip_x: float, tip_y: float, half_w: float, fill: Color, rim: Color, local_origin: Vector2) -> void:
    var ink: Color = palette.ink
    var root_l := _pt(c, x0 - half_w, 0.6, sway * 0.1, local_origin)
    var root_r := _pt(c, x0 + half_w, 0.6, sway * 0.1, local_origin)
    var mid_l := _pt(c, lerpf(x0 - half_w, tip_x, 0.48) - half_w * 0.45, tip_y * 0.52, sway * 0.55, local_origin)
    var mid_r := _pt(c, lerpf(x0 + half_w, tip_x, 0.48) + half_w * 0.35, tip_y * 0.48, sway * 0.55, local_origin)
    var tip := _pt(c, tip_x, tip_y, sway, local_origin)
    var poly := PackedVector2Array([root_l, mid_l, tip, mid_r, root_r])
    _fill_poly(canvas, poly, fill)
    canvas.draw_polyline(PackedVector2Array([root_l, mid_l, tip]), rim, 1.2, _use_aa)
    canvas.draw_polyline(PackedVector2Array([root_l, mid_l, tip, mid_r, root_r]), ink, 1.45, _use_aa)


func _draw_cluster(canvas: CanvasItem, c: Dictionary, bend: float, local_origin: Vector2) -> void:
    var sway := bend
    var amp: float = c.sway_amp
    if amp > 0.0:
        sway += sin(elapsed * float(c.sway_freq) + float(c.phase)) * amp
    var t_vec: Vector2 = c.tangent
    var n_vec: Vector2 = c.normal
    var sc_val: float = c.scale
    var fl_val: float = c.flip
    var ink: Color = palette.ink
    var f_dark: Color = palette.foliage_dark
    var f_mid: Color = palette.foliage_mid
    var f_lit: Color = palette.foliage_lit
    var a_body: Color = palette.accent_body
    var a_lit: Color = palette.accent_lit
    var glow: Color = palette.glow
    var is_front := int(c.layer) == 1
    var front_scale := 0.72 if is_front else 1.0

    match int(c.kind):
        KIND_MOSS_FERN:
            for frond in [[-3.5, -9.5, -18.0 * front_scale, f_dark], [0.0, 5.5, -22.0 * front_scale, f_mid], [3.2, 11.0, -14.5 * front_scale, f_dark]]:
                var bx := float(frond[0])
                var tx := float(frond[1])
                var ty := float(frond[2])
                var col: Color = frond[3]
                var p0 := _pt(c, bx, 0.5, 0.0, local_origin)
                var p1 := _pt(c, lerpf(bx, tx, 0.45), ty * 0.52, sway * 0.55, local_origin)
                var p2 := _pt(c, tx, ty, sway, local_origin)
                for k in range(1, 4):
                    var u := float(k) / 4.0
                    var stem_p := p0.lerp(p1, u * 1.4) if u < 0.5 else p1.lerp(p2, (u - 0.5) * 2.0)
                    var pin_len := (4.8 - float(k) * 0.85) * sc_val
                    for side: float in [-1.0, 1.0]:
                        var leaf_tip: Vector2 = stem_p + t_vec * (side * pin_len * fl_val) + n_vec * (pin_len * 0.45)
                        var leaf_base: Vector2 = stem_p - n_vec * 1.1
                        _fill_poly(canvas, PackedVector2Array([stem_p + n_vec * 1.1, leaf_tip, leaf_base]), col)
                        canvas.draw_line(stem_p, leaf_tip, f_lit if side < 0.0 else ink, 1.15, _use_aa)
                canvas.draw_polyline(PackedVector2Array([p0, p1, p2]), ink, 1.65, _use_aa)
                canvas.draw_line(p1, p2, f_lit, 1.1, _use_aa)

        KIND_MOSS_CLOVER:
            _inked_blade(canvas, c, sway * 0.9, -4.5, -9.5, -13.0 * front_scale, 1.9, f_dark, f_mid, local_origin)
            _inked_blade(canvas, c, sway * 1.1, 3.8, 8.8, -11.5 * front_scale, 1.8, f_dark, f_lit, local_origin)
            for stalk in [[-1.5, -2.5, -14.5 * front_scale], [2.2, 4.8, -10.5 * front_scale]]:
                var base := _pt(c, float(stalk[0]), 0.6, 0.0, local_origin)
                var head := _pt(c, float(stalk[1]), float(stalk[2]), sway, local_origin)
                canvas.draw_line(base, head, ink, 1.6, _use_aa)
                var r := 2.5 * sc_val
                for ang: float in [-0.85, 0.0, 0.85]:
                    var dir: Vector2 = (n_vec * cos(ang) + t_vec * sin(ang)) * r
                    var center: Vector2 = head + dir * 0.85
                    canvas.draw_circle(center, r * 0.78, ink)
                    canvas.draw_circle(center, r * 0.56, f_mid)
                canvas.draw_circle(head + n_vec * (r * 0.9), r * 0.34, f_lit)

        KIND_MOSS_PEBBLE:
            for st in [[-5.0, 5.2, 3.8, f_dark], [2.2, 6.4, 4.6, f_mid], [7.2, 3.8, 2.9, f_dark]]:
                var cx := float(st[0])
                var rw := float(st[1])
                var rh := float(st[2])
                var st_col: Color = st[3]
                var stone_poly := PackedVector2Array([
                    _pt(c, cx - rw, 1.0, 0.0, local_origin),
                    _pt(c, cx - rw * 0.75, -rh * 0.82, 0.0, local_origin),
                    _pt(c, cx + rw * 0.15, -rh, 0.0, local_origin),
                    _pt(c, cx + rw * 0.85, -rh * 0.62, 0.0, local_origin),
                    _pt(c, cx + rw, 1.0, 0.0, local_origin),
                ])
                _fill_poly(canvas, stone_poly, st_col)
                canvas.draw_polyline(PackedVector2Array([stone_poly[1], stone_poly[2], stone_poly[3]]), f_lit, 1.35, _use_aa)
                canvas.draw_polyline(PackedVector2Array([stone_poly[0], stone_poly[1], stone_poly[2], stone_poly[3], stone_poly[4]]), ink, 1.55, _use_aa)

        KIND_MOSS_BELL_SHARD:
            var bell := PackedVector2Array([
                _pt(c, -6.5, 1.2, 0.0, local_origin),
                _pt(c, -4.8, -6.5, 0.0, local_origin),
                _pt(c, -1.2, -9.8, 0.0, local_origin),
                _pt(c, 3.4, -8.4, 0.0, local_origin),
                _pt(c, 6.2, 1.0, 0.0, local_origin),
                _pt(c, 1.4, -1.8, 0.0, local_origin),
                _pt(c, -0.8, 1.2, 0.0, local_origin),
            ])
            _fill_poly(canvas, bell, a_body)
            canvas.draw_polyline(PackedVector2Array([bell[1], bell[2], bell[3]]), a_lit, 1.45, _use_aa)
            canvas.draw_polyline(PackedVector2Array([bell[0], bell[1], bell[2], bell[3], bell[4], bell[5], bell[6]]), ink, 1.6, _use_aa)
            var loop_c := _pt(c, 0.8, -10.8, 0.0, local_origin)
            canvas.draw_arc(loop_c, 1.9 * sc_val, 0.0, TAU, 8, ink, 1.4, _use_aa)
            _inked_blade(canvas, c, sway, -6.2, -9.4, -10.5, 1.5, f_mid, f_lit, local_origin)

        KIND_MOSS_MYCENA:
            for cap_spec in [[-3.4, -4.8, -11.0 * front_scale, 3.6], [1.8, 3.2, -15.0 * front_scale, 4.6]]:
                var st0 := _pt(c, float(cap_spec[0]), 0.8, 0.0, local_origin)
                var st1 := _pt(c, lerpf(float(cap_spec[0]), float(cap_spec[1]), 0.5), float(cap_spec[2]) * 0.5, sway * 0.5, local_origin)
                var top := _pt(c, float(cap_spec[1]), float(cap_spec[2]), sway, local_origin)
                var cw := float(cap_spec[3])
                canvas.draw_polyline(PackedVector2Array([st0, st1, top]), ink, 2.1, _use_aa)
                canvas.draw_polyline(PackedVector2Array([st0, st1, top]), f_lit, 0.95, _use_aa)
                var cap := PackedVector2Array([
                    _pt(c, float(cap_spec[1]) - cw, float(cap_spec[2]) + 1.2, sway, local_origin),
                    _pt(c, float(cap_spec[1]) - cw * 0.45, float(cap_spec[2]) - cw * 0.72, sway, local_origin),
                    _pt(c, float(cap_spec[1]) + cw * 0.45, float(cap_spec[2]) - cw * 0.72, sway, local_origin),
                    _pt(c, float(cap_spec[1]) + cw, float(cap_spec[2]) + 1.2, sway, local_origin),
                ])
                canvas.draw_circle(top, cw * sc_val * 1.35, Color(glow, 0.18))
                _fill_poly(canvas, cap, f_dark)
                canvas.draw_line(cap[0], cap[3], glow, 1.6, _use_aa)
                canvas.draw_polyline(PackedVector2Array([cap[0], cap[1], cap[2], cap[3], cap[0]]), ink, 1.45, _use_aa)

        KIND_FOUNDRY_RIVET_PLATE:
            var h := -6.2 * front_scale
            var plate := PackedVector2Array([
                _pt(c, -11.5, 1.5, 0.0, local_origin),
                _pt(c, -9.8, h, 0.0, local_origin),
                _pt(c, 9.8, h, 0.0, local_origin),
                _pt(c, 11.5, 1.5, 0.0, local_origin),
            ])
            _fill_poly(canvas, plate, f_dark)
            _fill_poly(canvas, PackedVector2Array([plate[1], plate[2], _pt(c, 8.8, h * 0.42, 0.0, local_origin), _pt(c, -8.8, h * 0.42, 0.0, local_origin)]), f_mid)
            canvas.draw_line(plate[1], plate[2], f_lit, 1.4, _use_aa)
            canvas.draw_polyline(PackedVector2Array([plate[0], plate[1], plate[2], plate[3], plate[0]]), ink, 1.6, _use_aa)
            for rx: float in [-6.4, 0.0, 6.4]:
                var rc := _pt(c, rx, h * 0.5, 0.0, local_origin)
                canvas.draw_circle(rc, 1.9 * sc_val, ink)
                canvas.draw_circle(rc + n_vec * 0.4, 1.0 * sc_val, a_lit)

        KIND_FOUNDRY_HEX_BOLT:
            for bx: float in [-4.5, 4.2]:
                var bh := -6.8 if bx < 0.0 else -4.8
                var hex := PackedVector2Array([
                    _pt(c, bx - 3.6, 1.0, 0.0, local_origin),
                    _pt(c, bx - 3.6, bh * 0.65, 0.0, local_origin),
                    _pt(c, bx - 1.6, bh, 0.0, local_origin),
                    _pt(c, bx + 1.6, bh, 0.0, local_origin),
                    _pt(c, bx + 3.6, bh * 0.65, 0.0, local_origin),
                    _pt(c, bx + 3.6, 1.0, 0.0, local_origin),
                ])
                _fill_poly(canvas, hex, f_mid)
                canvas.draw_polyline(PackedVector2Array([hex[1], hex[2], hex[3], hex[4]]), f_lit, 1.3, _use_aa)
                canvas.draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5]]), ink, 1.5, _use_aa)
                var stud_a := _pt(c, bx - 1.1, bh, 0.0, local_origin)
                var stud_b := _pt(c, bx + 1.1, bh - 2.8, 0.0, local_origin)
                canvas.draw_line(stud_a, stud_b, ink, 2.2, _use_aa)
                canvas.draw_line(stud_a, stud_b, a_body, 1.1, _use_aa)

        KIND_FOUNDRY_GRATE_TEETH:
            var frame := PackedVector2Array([
                _pt(c, -12.0, 2.2, 0.0, local_origin),
                _pt(c, -12.0, -3.2, 0.0, local_origin),
                _pt(c, 12.0, -3.2, 0.0, local_origin),
                _pt(c, 12.0, 2.2, 0.0, local_origin),
            ])
            _fill_poly(canvas, frame, ink)
            for gx: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
                var tooth := PackedVector2Array([
                    _pt(c, gx - 1.3, 1.8, 0.0, local_origin),
                    _pt(c, gx - 1.3, -3.6, 0.0, local_origin),
                    _pt(c, gx + 1.3, -3.6, 0.0, local_origin),
                    _pt(c, gx + 1.3, 1.8, 0.0, local_origin),
                ])
                _fill_poly(canvas, tooth, f_mid)
                canvas.draw_line(tooth[1], tooth[2], f_lit, 1.3, _use_aa)
            canvas.draw_polyline(PackedVector2Array([frame[0], frame[1], frame[2], frame[3], frame[0]]), ink, 1.5, _use_aa)

        KIND_FOUNDRY_PIPE_STUB:
            var h := -12.5 * front_scale
            var pipe := PackedVector2Array([
                _pt(c, -4.6, 1.2, 0.0, local_origin),
                _pt(c, -3.2, h, 0.0, local_origin),
                _pt(c, 4.2, h + 3.2, 0.0, local_origin),
                _pt(c, 4.8, 1.2, 0.0, local_origin),
            ])
            _fill_poly(canvas, pipe, a_body)
            canvas.draw_line(pipe[0], pipe[1], a_lit, 1.5, _use_aa)
            canvas.draw_polyline(PackedVector2Array([pipe[0], pipe[1], pipe[2], pipe[3]]), ink, 1.65, _use_aa)
            canvas.draw_line(pipe[1], pipe[2], ink, 2.6, _use_aa)
            var collar_l := _pt(c, -5.8, -2.6 * front_scale, 0.0, local_origin)
            var collar_r := _pt(c, 6.0, -2.6 * front_scale, 0.0, local_origin)
            canvas.draw_line(collar_l, collar_r, ink, 3.2, _use_aa)
            canvas.draw_line(collar_l, collar_r, f_lit, 1.3, _use_aa)
            _inked_blade(canvas, c, sway, 6.2, 9.5, -9.0 * front_scale, 1.3, f_dark, glow, local_origin)

        KIND_FOUNDRY_PUDDLE:
            var ripple := sin(sway * 3.0) * 2.2
            var pud := PackedVector2Array([
                _pt(c, -15.0, 0.5, 0.0, local_origin),
                _pt(c, -8.0 + ripple, -1.6, 0.0, local_origin),
                _pt(c, 7.5 + ripple, -1.6, 0.0, local_origin),
                _pt(c, 15.0, 0.5, 0.0, local_origin),
                _pt(c, 6.0, 1.8, 0.0, local_origin),
                _pt(c, -6.0, 1.8, 0.0, local_origin),
            ])
            _fill_poly(canvas, pud, Color(f_dark, 0.78))
            canvas.draw_line(_pt(c, -9.5 + ripple, -0.6, 0.0, local_origin), _pt(c, 3.5 + ripple, -0.6, 0.0, local_origin), glow, 1.45, _use_aa)
            canvas.draw_line(_pt(c, 5.5 + ripple * 0.6, -0.5, 0.0, local_origin), _pt(c, 10.5 + ripple * 0.6, -0.5, 0.0, local_origin), Color(f_lit, 0.72), 1.2, _use_aa)
            canvas.draw_polyline(PackedVector2Array([pud[0], pud[1], pud[2], pud[3]]), Color(ink, 0.72), 1.2, _use_aa)

        KIND_ARCHIVE_VELLUM_PAGE:
            var lift := -6.8 * front_scale - absf(sway) * 3.5
            var page := PackedVector2Array([
                _pt(c, -9.5, 0.8, 0.0, local_origin),
                _pt(c, -5.2, lift, sway, local_origin),
                _pt(c, 6.8, lift * 0.72, sway * 0.85, local_origin),
                _pt(c, 9.8, 0.6, 0.0, local_origin),
                _pt(c, 1.5, 1.8, 0.0, local_origin),
            ])
            _fill_poly(canvas, page, f_mid)
            _fill_poly(canvas, PackedVector2Array([page[0], page[1], page[2], _pt(c, 0.0, lift * 0.25, sway * 0.4, local_origin)]), f_lit)
            canvas.draw_line(_pt(c, -3.5, lift * 0.58, sway * 0.7, local_origin), _pt(c, 3.5, lift * 0.48, sway * 0.7, local_origin), Color(f_dark, 0.75), 1.0, _use_aa)
            canvas.draw_polyline(PackedVector2Array([page[0], page[1], page[2], page[3], page[4], page[0]]), ink, 1.45, _use_aa)
            canvas.draw_circle(_pt(c, 3.8, lift * 0.35, sway * 0.5, local_origin), 1.5 * sc_val, a_body)

        KIND_ARCHIVE_CANDLE_STUB:
            var saucer_l := _pt(c, -6.2, 0.8, 0.0, local_origin)
            var saucer_r := _pt(c, 6.2, 0.8, 0.0, local_origin)
            canvas.draw_line(saucer_l, saucer_r, ink, 3.0, _use_aa)
            canvas.draw_line(saucer_l, saucer_r, f_dark, 1.5, _use_aa)
            for cd in [[-2.4, -9.5, 2.2], [2.2, -6.2, 1.9]]:
                var cx := float(cd[0])
                var ch := float(cd[1])
                var cw := float(cd[2])
                var body := PackedVector2Array([
                    _pt(c, cx - cw, 0.6, 0.0, local_origin),
                    _pt(c, cx - cw * 0.88, ch, 0.0, local_origin),
                    _pt(c, cx + cw * 0.88, ch + 1.1, 0.0, local_origin),
                    _pt(c, cx + cw, 0.6, 0.0, local_origin),
                ])
                _fill_poly(canvas, body, f_lit)
                canvas.draw_line(body[2], body[3], f_mid, 1.3, _use_aa)
                canvas.draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3]]), ink, 1.45, _use_aa)
                var wick := _pt(c, cx, ch - 2.0, sway * 0.6, local_origin)
                canvas.draw_line(_pt(c, cx, ch + 0.4, 0.0, local_origin), wick, ink, 1.2, _use_aa)
            if float(c.seed) > 0.22:
                var flame := _pt(c, -2.4, -12.6, sway * 1.2, local_origin)
                canvas.draw_circle(flame, 3.4 * sc_val, Color(glow, 0.22))
                canvas.draw_circle(flame, 1.3 * sc_val, glow)

        KIND_ARCHIVE_SALT_CLUSTER:
            for cr in [[-4.8, -8.2, -13.0 * front_scale, 2.3], [0.2, 2.4, -17.5 * front_scale, 2.8], [4.4, 8.2, -11.5 * front_scale, 2.1]]:
                var bx := float(cr[0])
                var tx := float(cr[1])
                var ty := float(cr[2])
                var hw := float(cr[3])
                var shard := PackedVector2Array([
                    _pt(c, bx - hw, 1.0, 0.0, local_origin),
                    _pt(c, lerpf(bx - hw, tx, 0.72), ty * 0.82, 0.0, local_origin),
                    _pt(c, tx, ty, 0.0, local_origin),
                    _pt(c, lerpf(bx + hw, tx, 0.68), ty * 0.76, 0.0, local_origin),
                    _pt(c, bx + hw, 1.0, 0.0, local_origin),
                ])
                _fill_poly(canvas, shard, a_lit)
                _fill_poly(canvas, PackedVector2Array([shard[2], shard[3], shard[4], _pt(c, bx, 1.0, 0.0, local_origin)]), f_mid)
                canvas.draw_line(_pt(c, bx, 0.8, 0.0, local_origin), shard[2], Color.WHITE, 1.1, _use_aa)
                canvas.draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[4]]), ink, 1.45, _use_aa)

        KIND_ARCHIVE_MOLDING:
            var block := PackedVector2Array([
                _pt(c, -11.0, 2.0, 0.0, local_origin),
                _pt(c, -10.2, -4.5, 0.0, local_origin),
                _pt(c, -6.0, -6.2, 0.0, local_origin),
                _pt(c, 6.0, -6.2, 0.0, local_origin),
                _pt(c, 10.2, -4.5, 0.0, local_origin),
                _pt(c, 11.0, 2.0, 0.0, local_origin),
            ])
            _fill_poly(canvas, block, palette.coping_mid)
            canvas.draw_polyline(PackedVector2Array([block[1], block[2], block[3], block[4]]), f_lit, 1.5, _use_aa)
            canvas.draw_line(_pt(c, -7.5, -2.4, 0.0, local_origin), _pt(c, 7.5, -2.4, 0.0, local_origin), ink, 1.25, _use_aa)
            canvas.draw_polyline(PackedVector2Array([block[0], block[1], block[2], block[3], block[4], block[5], block[0]]), ink, 1.55, _use_aa)

        KIND_GREENHOUSE_TENDRIL:
            _inked_blade(canvas, c, sway * 0.9, -4.0, -9.2, -13.5 * front_scale, 2.0, f_dark, f_mid, local_origin)
            var p0 := _pt(c, 0.0, 0.8, 0.0, local_origin)
            var p1 := _pt(c, 2.5, -8.5 * front_scale, sway * 0.45, local_origin)
            var p2 := _pt(c, 6.8, -16.5 * front_scale, sway * 0.85, local_origin)
            var p3 := _pt(c, 3.6, -20.0 * front_scale, sway, local_origin)
            var p4 := _pt(c, 1.2, -17.2 * front_scale, sway * 1.05, local_origin)
            var p5 := _pt(c, 3.4, -15.4 * front_scale, sway * 1.05, local_origin)
            var vine := PackedVector2Array([p0, p1, p2, p3, p4, p5])
            canvas.draw_polyline(vine, ink, 2.9, _use_aa)
            canvas.draw_polyline(vine, f_mid, 1.5, _use_aa)
            canvas.draw_polyline(PackedVector2Array([p2, p3, p4]), f_lit, 1.1, _use_aa)

        KIND_GREENHOUSE_BELLFLOWER:
            _inked_blade(canvas, c, sway * 0.85, -3.8, -8.6, -12.0 * front_scale, 2.0, f_dark, f_lit, local_origin)
            var s0 := _pt(c, 0.0, 0.8, 0.0, local_origin)
            var s1 := _pt(c, 2.4, -10.5 * front_scale, sway * 0.55, local_origin)
            var s2 := _pt(c, 6.6, -17.5 * front_scale, sway, local_origin)
            var s3 := _pt(c, 8.8, -14.2 * front_scale, sway * 1.1, local_origin)
            canvas.draw_polyline(PackedVector2Array([s0, s1, s2, s3]), ink, 2.2, _use_aa)
            canvas.draw_polyline(PackedVector2Array([s0, s1, s2]), f_mid, 1.1, _use_aa)
            var bell := PackedVector2Array([
                s3,
                s3 + t_vec * (-3.4 * sc_val * fl_val) - n_vec * (4.8 * sc_val),
                s3 - n_vec * (6.2 * sc_val),
                s3 + t_vec * (3.2 * sc_val * fl_val) - n_vec * (4.4 * sc_val),
            ])
            _fill_poly(canvas, bell, a_body)
            canvas.draw_polyline(PackedVector2Array([bell[0], bell[1], bell[2]]), a_lit, 1.3, _use_aa)
            canvas.draw_polyline(PackedVector2Array([bell[0], bell[1], bell[2], bell[3], bell[0]]), ink, 1.4, _use_aa)
            canvas.draw_circle(bell[2] - n_vec * 0.6, 1.2 * sc_val, glow)

        KIND_GREENHOUSE_PETAL_DRIFT:
            for pt_spec in [[-7.2, -1.8, 3.2, a_body], [-1.8, -3.2, 3.6, a_lit], [4.2, -2.2, 3.0, a_body], [8.5, -1.2, 2.5, f_lit]]:
                var lift := -absf(sway) * 4.2
                var pc := _pt(c, float(pt_spec[0]), float(pt_spec[1]) + lift, sway * 0.9, local_origin)
                var pw := float(pt_spec[2]) * sc_val
                var pcol: Color = pt_spec[3]
                var petal := PackedVector2Array([
                    pc - t_vec * pw,
                    pc + n_vec * (pw * 0.62),
                    pc + t_vec * pw,
                    pc - n_vec * (pw * 0.45),
                ])
                _fill_poly(canvas, petal, pcol)
                canvas.draw_polyline(PackedVector2Array([petal[0], petal[1], petal[2], petal[3], petal[0]]), ink, 1.25, _use_aa)

        KIND_GREENHOUSE_ROOT_KNOT:
            var arch := PackedVector2Array([
                _pt(c, -11.5, 2.0, 0.0, local_origin),
                _pt(c, -6.8, -6.2, 0.0, local_origin),
                _pt(c, 0.5, -7.8, 0.0, local_origin),
                _pt(c, 6.8, -5.0, 0.0, local_origin),
                _pt(c, 11.5, 2.0, 0.0, local_origin),
                _pt(c, 5.2, -1.5, 0.0, local_origin),
                _pt(c, -4.8, -2.0, 0.0, local_origin),
            ])
            _fill_poly(canvas, arch, palette.coping_mid)
            canvas.draw_polyline(PackedVector2Array([arch[1], arch[2], arch[3]]), f_lit, 1.35, _use_aa)
            canvas.draw_polyline(PackedVector2Array([arch[0], arch[1], arch[2], arch[3], arch[4], arch[5], arch[6], arch[0]]), ink, 1.6, _use_aa)
            _inked_blade(canvas, c, sway, 1.0, 4.2, -14.5, 1.6, f_mid, f_lit, local_origin)

        KIND_OBSIDIAN_BASALT_TEETH:
            for col_spec in [[-5.6, -10.5 * front_scale, 2.6, f_dark], [-0.4, -16.5 * front_scale, 3.1, f_mid], [5.0, -12.0 * front_scale, 2.5, f_dark]]:
                var cx := float(col_spec[0])
                var ch := float(col_spec[1])
                var hw := float(col_spec[2])
                var scol: Color = col_spec[3]
                var shard := PackedVector2Array([
                    _pt(c, cx - hw, 1.2, 0.0, local_origin),
                    _pt(c, cx - hw * 0.92, ch * 0.78, 0.0, local_origin),
                    _pt(c, cx - hw * 0.15, ch, 0.0, local_origin),
                    _pt(c, cx + hw * 0.92, ch * 0.68, 0.0, local_origin),
                    _pt(c, cx + hw, 1.2, 0.0, local_origin),
                ])
                _fill_poly(canvas, shard, scol)
                canvas.draw_polyline(PackedVector2Array([shard[1], shard[2], shard[3]]), f_lit, 1.3, _use_aa)
                canvas.draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[4]]), ink, 1.55, _use_aa)

        KIND_OBSIDIAN_BROKEN_HALBERD:
            var h := -21.0 * front_scale
            var base := _pt(c, -2.5, 1.4, 0.0, local_origin)
            var tip := _pt(c, 5.2, h, 0.0, local_origin)
            canvas.draw_line(base, tip, ink, 2.8, _use_aa)
            canvas.draw_line(base, tip, f_mid, 1.3, _use_aa)
            var blade := PackedVector2Array([
                _pt(c, 2.8, h * 0.62, 0.0, local_origin),
                _pt(c, -2.6, h * 0.78, 0.0, local_origin),
                _pt(c, 5.2, h, 0.0, local_origin),
                _pt(c, 4.2, h * 0.56, 0.0, local_origin),
            ])
            _fill_poly(canvas, blade, f_lit)
            canvas.draw_polyline(PackedVector2Array([blade[0], blade[1], blade[2], blade[3], blade[0]]), ink, 1.45, _use_aa)
            var knot := _pt(c, 3.0, h * 0.58, 0.0, local_origin)
            var r_mid: Vector2 = knot + t_vec * ((6.5 + sin(sway) * 6.0) * sc_val * fl_val) - n_vec * (3.2 * sc_val)
            var r_tip: Vector2 = knot + t_vec * ((12.5 + sin(sway) * 9.5) * sc_val * fl_val) - n_vec * ((6.8 - absf(sway) * 2.5) * sc_val)
            var ribbon := PackedVector2Array([knot, r_mid + n_vec * 1.8, r_tip, r_mid - n_vec * 1.6])
            _fill_poly(canvas, ribbon, a_body)
            canvas.draw_polyline(PackedVector2Array([ribbon[0], ribbon[1], ribbon[2], ribbon[3], ribbon[0]]), ink, 1.35, _use_aa)

        KIND_OBSIDIAN_EMBER_ASH:
            var mound := PackedVector2Array([
                _pt(c, -12.5, 1.2, 0.0, local_origin),
                _pt(c, -6.5, -4.8, 0.0, local_origin),
                _pt(c, 1.5, -6.2, 0.0, local_origin),
                _pt(c, 7.8, -3.8, 0.0, local_origin),
                _pt(c, 12.5, 1.2, 0.0, local_origin),
            ])
            _fill_poly(canvas, mound, f_dark)
            _fill_poly(canvas, PackedVector2Array([mound[1], mound[2], mound[3], _pt(c, 0.0, -1.2, 0.0, local_origin)]), f_mid)
            canvas.draw_polyline(PackedVector2Array([mound[0], mound[1], mound[2], mound[3], mound[4]]), ink, 1.5, _use_aa)
            var pulse := 0.72 + 0.28 * sin(elapsed * 2.4 + float(c.phase))
            for em in [[-3.2, -2.2, 1.4], [2.6, -3.1, 1.7], [5.4, -1.5, 1.1]]:
                var ep := _pt(c, float(em[0]), float(em[1]), 0.0, local_origin)
                canvas.draw_circle(ep, float(em[2]) * 2.4 * sc_val, Color(glow, 0.20 * pulse))
                canvas.draw_circle(ep, float(em[2]) * sc_val, Color(a_lit, 0.90 * pulse))

        KIND_OBSIDIAN_CHARRED_POST:
            var post := PackedVector2Array([
                _pt(c, -4.4, 1.4, 0.0, local_origin),
                _pt(c, -3.8, -14.5, 0.0, local_origin),
                _pt(c, 0.6, -17.2, 0.0, local_origin),
                _pt(c, 4.0, -13.0, 0.0, local_origin),
                _pt(c, 4.6, 1.4, 0.0, local_origin),
            ])
            _fill_poly(canvas, post, f_dark)
            _fill_poly(canvas, PackedVector2Array([post[1], post[2], post[3], _pt(c, 1.5, -3.0, 0.0, local_origin)]), f_mid)
            canvas.draw_polyline(PackedVector2Array([post[1], post[2], post[3]]), f_lit, 1.3, _use_aa)
            canvas.draw_polyline(PackedVector2Array([post[0], post[1], post[2], post[3], post[4]]), ink, 1.6, _use_aa)
            canvas.draw_line(_pt(c, -4.1, -8.2, 0.0, local_origin), _pt(c, 4.2, -7.4, 0.0, local_origin), a_body, 1.8, _use_aa)

        KIND_CROWN_BONE_THORNS:
            _inked_blade(canvas, c, sway * 0.7, -5.2, -9.8, -14.5 * front_scale, 1.9, f_mid, f_lit, local_origin)
            _inked_blade(canvas, c, sway, 0.0, 2.8, -19.5 * front_scale, 2.2, f_mid, f_lit, local_origin)
            _inked_blade(canvas, c, sway * 0.85, 4.8, 9.6, -13.0 * front_scale, 1.8, f_dark, f_lit, local_origin)

        KIND_CROWN_SILVER_NEEDLES:
            for nd in [[-4.0, -8.5, -16.0 * front_scale], [1.6, 6.8, -20.5 * front_scale], [5.2, 9.8, -11.5 * front_scale]]:
                var bpt := _pt(c, float(nd[0]), 1.0, 0.0, local_origin)
                var tpt := _pt(c, float(nd[1]), float(nd[2]), sway * 0.65, local_origin)
                canvas.draw_line(bpt, tpt, ink, 2.5, _use_aa)
                canvas.draw_line(bpt, tpt, f_lit, 1.2, _use_aa)
                var eye := bpt.lerp(tpt, 0.76)
                canvas.draw_circle(eye, 1.6 * sc_val, ink)
                canvas.draw_circle(eye, 0.8 * sc_val, glow)

        KIND_CROWN_CRIMSON_SILK:
            var l0 := _pt(c, -12.0, 0.6, 0.0, local_origin)
            var l1 := _pt(c, -3.5, -3.4 * front_scale, sway * 0.6, local_origin)
            var l2 := _pt(c, 4.2, -1.2, sway * 0.3, local_origin)
            var l3 := _pt(c, 12.0, 0.6, 0.0, local_origin)
            var silk := PackedVector2Array([l0, l1, l2, l3])
            canvas.draw_polyline(silk, ink, 2.6, _use_aa)
            canvas.draw_polyline(silk, a_body, 1.5, _use_aa)
            canvas.draw_line(l0, l1, a_lit, 0.95, _use_aa)
            _inked_blade(canvas, c, sway * 1.15, -2.0, 3.6, -12.5 * front_scale, 1.2, a_body, a_lit, local_origin)
            _inked_blade(canvas, c, sway * 0.95, 4.5, 8.8, -9.5 * front_scale, 1.1, f_mid, f_lit, local_origin)
