extends Node2D

const FIRST_COURT := preload("res://scripts/first_court_presentation.gd")
const GEOMETRY := preload("res://scripts/world_collision_geometry.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const TERRAIN_SURFACE_BY_THEME := {
    "moss_cavern": {"ground": "moss_stone", "bridge": "bronze_bridge"},
    "rain_foundry": {"ground": "wet_metal", "bridge": "wet_metal"},
    "salt_archive": {"ground": "salt_marble", "bridge": "vellum_bridge"},
    "string_greenhouse": {"ground": "greenhouse_loam", "bridge": "glassvine_bridge"},
    "obsidian_pilgrim": {"ground": "obsidian_basalt", "bridge": "ember_bridge"},
    "silent_crown": {"ground": "crown_bone", "bridge": "void_bridge"},
}
## Ch2~Ch6 slope contour hues aligned to flat_map_art.ACCENTS; Ch1 keeps FIRST_COURT.edge_color verbatim.
const CONTOUR_COLORS := {
    "moss_cavern": FIRST_COURT.BASE_EDGE,
    "rain_foundry": Color(0.61, 0.69, 0.67, 0.56),
    "salt_archive": Color(0.84, 0.77, 0.67, 0.56),
    "string_greenhouse": Color(0.64, 0.78, 0.54, 0.54),
    "obsidian_pilgrim": Color(0.76, 0.58, 0.56, 0.58),
    "silent_crown": Color(0.74, 0.78, 0.88, 0.58),
}
const CONTOUR_SHADOW_COLOR := Color(0.03, 0.04, 0.05, 0.42)


static func contour_color_for(theme: String, region: String, surface_name: String) -> Color:
    if region == FIRST_COURT.REGION or theme == "moss_cavern":
        return FIRST_COURT.edge_color(region, surface_name)
    return Color(CONTOUR_COLORS.get(theme, FIRST_COURT.BASE_EDGE))
var prefetch: RefCounted
var region_id := ""

const ROCK := preload("res://scripts/world_rock_material.gd")
var material_theme := "moss_cavern"
const ART := preload("res://scripts/hand_drawn_assets.gd")
var landforms: Array = []
var regions: Array = []
var walk_distance := 0.0
var ramp_count := 0
var one_way_spans: Dictionary = {}
var all_one_way: Dictionary = {}
var terrain_materials: Dictionary = {}
var collision_regions: Array[Dictionary] = []
const CHUNK_SIZE := 1024.0
const LOAD_MARGIN := 320.0
const KEEP_MARGIN := 900.0
const STREAM_BUDGET_US := 2000
var streaming := false
var visual_chunks: Dictionary = {}
var resident_chunks: Dictionary = {}
var streamed_loads := 0
var streamed_releases := 0
var view_bounds := Rect2()
# Collision geometry is immutable; only its tree-owned polygon nodes retire.
var collision_streaming := false
var collision_records: Array[Dictionary] = []
var resident_collisions: Dictionary = {}
var collision_pins: Dictionary = {}
var collision_holds: Dictionary = {}
var support_rects: Dictionary = {}
var critical_bounds := Rect2()
var collision_sync_until := 0
var collision_loads := 0
var collision_releases := 0
var collision_closed := false
const COLLISION_HALF := Vector2(960, 768)
const COLLISION_PRELOAD := 640.0
const COLLISION_KEEP := 1280.0


## Pure _draw() Node2D (z_index = -6, zero Polygon2D children) feathering the
## hard horizontal bottom cut (y + depth) of ChapterTerrain landforms into
## ragged biome-matched sub-strata, shadow skirts, and hanging rubble/roots.
class TerrainUnderskirt extends Node2D:
    const SKIRT_PALETTES := {
        "moss_cavern": {
            "core": Color(0.06, 0.10, 0.08, 0.90),
            "mid": Color(0.11, 0.17, 0.13, 0.56),
            "tooth": Color(0.15, 0.22, 0.17, 0.84),
            "accent": Color(0.32, 0.43, 0.27, 0.62),
        },
        "rain_foundry": {
            "core": Color(0.05, 0.09, 0.12, 0.92),
            "mid": Color(0.10, 0.17, 0.20, 0.58),
            "tooth": Color(0.14, 0.22, 0.25, 0.86),
            "accent": Color(0.52, 0.40, 0.28, 0.60),
        },
        "salt_archive": {
            "core": Color(0.11, 0.09, 0.13, 0.88),
            "mid": Color(0.22, 0.20, 0.22, 0.54),
            "tooth": Color(0.30, 0.28, 0.27, 0.84),
            "accent": Color(0.68, 0.62, 0.48, 0.58),
        },
        "string_greenhouse": {
            "core": Color(0.06, 0.10, 0.07, 0.90),
            "mid": Color(0.14, 0.15, 0.10, 0.56),
            "tooth": Color(0.20, 0.19, 0.13, 0.85),
            "accent": Color(0.40, 0.50, 0.28, 0.64),
        },
        "obsidian_pilgrim": {
            "core": Color(0.06, 0.05, 0.08, 0.92),
            "mid": Color(0.12, 0.10, 0.16, 0.58),
            "tooth": Color(0.16, 0.14, 0.20, 0.88),
            "accent": Color(0.62, 0.36, 0.22, 0.52),
        },
        "silent_crown": {
            "core": Color(0.07, 0.08, 0.13, 0.90),
            "mid": Color(0.17, 0.19, 0.26, 0.56),
            "tooth": Color(0.25, 0.28, 0.36, 0.84),
            "accent": Color(0.64, 0.66, 0.76, 0.58),
        },
    }

    const VIEW_MARGIN := 192.0
    const VIEW_QUANTUM := 256.0

    var skirt_theme := "moss_cavern"
    var strips: Array[Dictionary] = []
    var view_bounds := Rect2()
    var has_view := false

    func _init() -> void:
        z_index = -6
        set_process(false)
        set_physics_process(false)

    func _notification(what: int) -> void:
        if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
            has_view = false
            queue_redraw()

    func _process(_delta: float) -> void:
        if not is_visible_in_tree() or strips.is_empty():
            return
        if _update_view_bounds():
            queue_redraw()

    func _update_view_bounds() -> bool:
        var vp := get_viewport()
        if vp == null:
            return false
        var size := get_viewport_rect().size
        if size.x <= 0.0 or size.y <= 0.0:
            return false
        var xform := get_global_transform_with_canvas()
        if absf(xform.determinant()) <= 0.0001:
            return false
        var inverse := xform.affine_inverse()
        var bounds := Rect2(inverse * Vector2.ZERO, Vector2.ZERO)
        bounds = bounds.expand(inverse * Vector2(size.x, 0.0))
        bounds = bounds.expand(inverse * size)
        bounds = bounds.expand(inverse * Vector2(0.0, size.y))
        bounds = bounds.grow(VIEW_MARGIN)
        var start := (bounds.position / VIEW_QUANTUM).floor() * VIEW_QUANTUM
        var finish := (bounds.end / VIEW_QUANTUM).ceil() * VIEW_QUANTUM
        var snapped := Rect2(start, finish - start)
        if has_view and snapped == view_bounds:
            return false
        view_bounds = snapped
        has_view = true
        return true

    static func _hash01(a: int, b: int) -> float:
        var h := (a * 374761393 + b * 668265263) & 0x7fffffff
        h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
        return float(h & 0xffff) / 65535.0

    func configure(landform_list: Array, theme_name: String) -> void:
        skirt_theme = theme_name
        strips.clear()
        has_view = false
        for data in landform_list:
            if not (data is Dictionary):
                continue
            var surface: Array = data.get("surface", [])
            if surface.size() < 2:
                continue
            var depth := float(data.get("depth", 104.0))
            if depth < 10.0:
                continue
            var pts := PackedVector2Array()
            var min_x := INF
            var max_x := -INF
            var min_y := INF
            var max_y := -INF
            for p in surface:
                if p is Array and p.size() >= 2:
                    var pt := Vector2(float(p[0]), float(p[1]) + depth)
                    pts.append(pt)
                    min_x = minf(min_x, pt.x)
                    max_x = maxf(max_x, pt.x)
                    min_y = minf(min_y, pt.y)
                    max_y = maxf(max_y, pt.y)
            if pts.size() >= 2:
                var skirt_h := clampf(depth * 0.56, 16.0, 60.0)
                strips.append({
                    "bottom": pts,
                    "depth": depth,
                    "seed": absi(int(String(data.get("id", "ground")).hash())),
                    "bounds": Rect2(min_x - 8.0, min_y - 8.0, (max_x - min_x) + 16.0, (max_y - min_y) + skirt_h * 1.3 + 20.0),
                })
        set_process(not strips.is_empty())
        queue_redraw()

    func _draw() -> void:
        if strips.is_empty() or not is_visible_in_tree():
            return
        if not has_view:
            _update_view_bounds()
        var pal: Dictionary = SKIRT_PALETTES.get(skirt_theme, SKIRT_PALETTES["moss_cavern"])
        var c_core: Color = pal.core
        var c_mid: Color = pal.mid
        var c_clear := Color(c_core.r, c_core.g, c_core.b, 0.0)
        var c_tooth: Color = pal.tooth
        var c_accent: Color = pal.accent
        var cull_x0 := view_bounds.position.x - 16.0
        var cull_x1 := view_bounds.end.x + 16.0

        for strip in strips:
            if has_view and not view_bounds.intersects(strip.bounds):
                continue
            var bottom: PackedVector2Array = strip.bottom
            var depth := float(strip.depth)
            var seed_val := int(strip.seed)
            var skirt_h := clampf(depth * 0.56, 16.0, 60.0)
            var mid_h := skirt_h * 0.46
            for i in range(bottom.size() - 1):
                var a := bottom[i]
                var b := bottom[i + 1]
                if b.x <= a.x + 1.0:
                    continue
                if has_view and (b.x < cull_x0 or a.x > cull_x1):
                    continue
                var seg_w := b.x - a.x
                var sub_count := maxi(1, ceili(seg_w / 68.0))
                for s in range(sub_count):
                    var t0 := float(s) / float(sub_count)
                    var t1 := float(s + 1) / float(sub_count)
                    var p0 := a.lerp(b, t0)
                    var p1 := a.lerp(b, t1)
                    if has_view and (p1.x < cull_x0 or p0.x > cull_x1):
                        continue
                    var r0 := _hash01(seed_val + i * 31, s)
                    var r1 := _hash01(seed_val + i * 31, s + 1)
                    var r_mid := _hash01(seed_val + i * 17 + 5, s * 3)
                    var y_off0 := mid_h * (0.72 + r0 * 0.56)
                    var y_off1 := mid_h * (0.72 + r1 * 0.56)
                    var fade0 := skirt_h * (0.80 + r0 * 0.45)
                    var fade1 := skirt_h * (0.80 + r1 * 0.45)

                    # Upper overlap (-6px inside HandPaintedStratum) to mid wavy band
                    var upper_quad := PackedVector2Array([
                        p0 + Vector2(0.0, -6.0),
                        p1 + Vector2(0.0, -6.0),
                        p1 + Vector2(0.0, y_off1),
                        p0 + Vector2(0.0, y_off0),
                    ])
                    draw_polygon(upper_quad, PackedColorArray([c_core, c_core, c_mid, c_mid]))

                    # Lower mid-band to alpha=0 feathered wash
                    var lower_quad := PackedVector2Array([
                        p0 + Vector2(0.0, y_off0),
                        p1 + Vector2(0.0, y_off1),
                        p1 + Vector2(0.0, fade1),
                        p0 + Vector2(0.0, fade0),
                    ])
                    draw_polygon(lower_quad, PackedColorArray([c_mid, c_mid, c_clear, c_clear]))

                    # Ragged sub-stratum stone tooth / biome pendant breaking the straight cut
                    var pm := p0.lerp(p1, 0.35 + r_mid * 0.30)
                    var tooth_drop := clampf(skirt_h * (0.30 + r_mid * 0.36), 8.0, 28.0)
                    var half_tw := minf((p1.x - p0.x) * 0.38, 18.0 + r0 * 10.0)
                    var tooth := PackedVector2Array([
                        Vector2(maxf(p0.x, pm.x - half_tw), pm.y - 4.0),
                        Vector2(minf(p1.x, pm.x + half_tw), pm.y - 4.0),
                        Vector2(pm.x + (r0 - 0.5) * 6.0, pm.y + tooth_drop),
                    ])
                    draw_colored_polygon(tooth, c_tooth)
                    if r_mid > 0.54:
                        var tip := tooth[2]
                        draw_line(tip + Vector2(0.0, -2.0), tip + Vector2((r1 - 0.5) * 4.0, 9.0), c_accent, 1.8)

func configure(config: Dictionary, theme: String, enable_streaming: bool = false, initial_focus: Vector2 = Vector2.ZERO, enable_collision_streaming: bool = false) -> void:
    prepare_config(config, theme, enable_streaming, enable_collision_streaming)
    for value in landforms:
        _build_landform(value)
    if streaming:
        warm_focus(initial_focus)


## Metadata first; the host may then admit one landform at a time.
func prepare_config(config: Dictionary, theme: String, enable_streaming: bool = false, enable_collision_streaming: bool = false) -> void:
    name = "ChapterTerrain"
    material_theme = theme
    streaming = enable_streaming
    collision_streaming = enable_collision_streaming
    landforms = config.get("terrain", [])
    if not region_id.is_empty():
        var existing_skirt := get_node_or_null("TerrainUnderskirt") as TerrainUnderskirt
        if existing_skirt == null and not landforms.is_empty():
            var skirt := TerrainUnderskirt.new()
            skirt.name = "TerrainUnderskirt"
            skirt.configure(landforms, theme)
            add_child(skirt)
        elif existing_skirt != null:
            existing_skirt.configure(landforms, theme)
    var directory := "res://assets/sprites/flat_maps/" + theme + "/"
    var data := ART.manifest(directory + "manifest.json")
    regions = data.get("terrain_regions", [])
    terrain_materials.clear()
    for platform in config.get("platforms", []):
        var terrain_id := String(platform.get("terrain_id", ""))
        if terrain_id.is_empty():
            continue
        var platform_surface := PLATFORM_BODY.footstep_surface_for_material(String(platform.get("material", "")))
        if not platform_surface.is_empty():
            if not terrain_materials.has(terrain_id) or PLATFORM_BODY.is_bridge_footstep_surface(platform_surface):
                terrain_materials[terrain_id] = platform_surface
        var support: Array = platform.get("rect", [])
        if support.size() == 4:
            support_rects[String(platform.get("id", ""))] = Rect2(support[0], support[1], support[2], support[3])
        var one_way := String(platform.get("collision_role", "")) == "one_way"
        all_one_way[terrain_id] = bool(all_one_way.get(terrain_id, true)) and one_way
        if one_way:
            var rect: Array = platform.get("rect", [])
            if rect.size() == 4:
                if not one_way_spans.has(terrain_id):
                    one_way_spans[terrain_id] = []
                one_way_spans[terrain_id].append([float(rect[0]), float(rect[0]) + float(rect[2])])

func warm_focus(focus: Vector2) -> void:
    warm_collision_focus(focus)
    refresh_visual_chunks(Rect2(focus - Vector2(1280, 900), Vector2(2560, 1800)), true)

func _build_landform(data: Dictionary) -> void:
    var surface: Array = data.get("surface", [])
    if surface.size() < 2:
        return
    var depth := float(data.get("depth", 104))
    var body := StaticBody2D.new()
    body.name = String(data.get("id", "Ground"))
    body.set_meta("landform_kind", String(data.get("kind", "ground")))
    body.set_meta("terrain_surface", surface)
    # Only whitelisted physical surface tags override or confirm the chapter's footstep family.
    var footstep_surface := _resolve_footstep_surface(data)
    if not footstep_surface.is_empty():
        body.set_meta("footstep_surface", footstep_surface)
    if collision_streaming:
        body.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
    add_child(body)
    var spans: Array = one_way_spans.get(String(body.name), [])
    if bool(all_one_way.get(String(body.name), false)):
        spans = [[float(surface[0][0]), float(surface[-1][0])]]
    _build_collision_sections(body, surface, depth, spans)
    for i in range(surface.size()-1):
        var a := Vector2(float(surface[i][0]),float(surface[i][1]))
        var b := Vector2(float(surface[i+1][0]),float(surface[i+1][1]))
        if b.x <= a.x:
            continue
        walk_distance += b.x-a.x
        if absf(b.y-a.y)>1:
            ramp_count += 1
        var count := maxi(1,ceili((b.x-a.x)/270.0))
        for piece in range(count):
            var left := a.lerp(b,float(piece)/count)
            var right := a.lerp(b,float(piece+1)/count)
            if streaming:
                _register_visual_face(body,left,right,depth)
            else:
                _textured_face(body,left,right,depth)
    if streaming:
        return
    var edge := Line2D.new()
    edge.name = "WalkableContour"
    edge.width = 1.4
    edge.default_color = contour_color_for(material_theme, region_id, String(body.name))
    var shadow: Line2D = null
    if region_id != FIRST_COURT.REGION and material_theme != "moss_cavern":
        shadow = Line2D.new()
        shadow.name = "WalkableContourShadow"
        shadow.width = 2.2
        shadow.default_color = CONTOUR_SHADOW_COLOR
        shadow.z_index = -2
    for point in surface:
        var pt := Vector2(float(point[0]), float(point[1]))
        edge.add_point(pt)
        if shadow != null:
            shadow.add_point(pt + Vector2(0.0, 1.8))
    edge.z_index = -1
    if shadow != null:
        body.add_child(shadow)
    body.add_child(edge)

func _resolve_footstep_surface(data: Dictionary) -> String:
    var explicit := String(data.get("footstep_surface", ""))
    if not explicit.is_empty():
        return PLATFORM_BODY.footstep_surface_for_material(explicit)
    var material := String(data.get("material", ""))
    if not material.is_empty():
        return PLATFORM_BODY.footstep_surface_for_material(material)
    var linked_surface := String(terrain_materials.get(String(data.get("id", "")), ""))
    if not linked_surface.is_empty():
        return linked_surface
    var theme_surfaces: Dictionary = TERRAIN_SURFACE_BY_THEME.get(material_theme, {})
    if String(data.get("kind", "ground")).to_lower() == "bridge":
        return String(theme_surfaces.get("bridge", ""))
    return String(theme_surfaces.get("ground", ""))

func _register_visual_face(body: StaticBody2D, left: Vector2, right: Vector2, depth: float) -> void:
    var points := PackedVector2Array([left, right, right + Vector2(0, depth), left + Vector2(0, depth)])
    var center := (left + right) * 0.5
    var key := "%s:%d:%d" % [body.name, floori(center.x / CHUNK_SIZE), floori(center.y / CHUNK_SIZE)]
    var bounds := Rect2(points[0], Vector2.ZERO)
    for point in points:
        bounds = bounds.expand(point)
    if not visual_chunks.has(key):
        visual_chunks[key] = {"parent": body, "bounds": bounds, "faces": []}
    visual_chunks[key].bounds = visual_chunks[key].bounds.merge(bounds)
    visual_chunks[key].faces.append(points)

func _process(_delta: float) -> void:
    if not streaming:
        return
    var inverse := get_global_transform_with_canvas().affine_inverse()
    var screen := get_viewport_rect()
    var first := inverse * screen.position
    var bounds := Rect2(first, Vector2.ZERO)
    for point in [Vector2(screen.end.x, screen.position.y), screen.end, Vector2(screen.position.x, screen.end.y)]:
        bounds = bounds.expand(inverse * point)
    refresh_visual_chunks(bounds)

func refresh_visual_chunks(bounds: Rect2, eager: bool = false) -> void:
    if not streaming or not bounds.has_area():
        return
    view_bounds = bounds
    var load_bounds := bounds.grow(LOAD_MARGIN)
    var keep_bounds := bounds.grow(KEEP_MARGIN)
    for key in resident_chunks.keys():
        if not keep_bounds.intersects(visual_chunks[key].bounds):
            var node: Node = resident_chunks[key]
            node.get_parent().remove_child(node)
            node.free()
            resident_chunks.erase(key)
            streamed_releases += 1
    var pending: Array = []
    for key in visual_chunks:
        if not resident_chunks.has(key) and load_bounds.intersects(visual_chunks[key].bounds):
            pending.append(key)
    if pending.size() > 1:
        pending.sort_custom(func(a, b): return visual_chunks[a].bounds.get_center().distance_squared_to(bounds.get_center()) < visual_chunks[b].bounds.get_center().distance_squared_to(bounds.get_center()))
    var started := Time.get_ticks_usec()
    var created := 0
    for key in pending:
        if not eager and (created >= 2 or Time.get_ticks_usec() - started >= STREAM_BUDGET_US):
            break
        var record: Dictionary = visual_chunks[key]
        var chunk := Node2D.new()
        chunk.name = "TerrainVisualChunk"
        chunk.set_meta("stream_chunk_id", key)
        record.parent.add_child(chunk)
        for points in record.faces:
            var face := ROCK.stratum(chunk,points[0],points[1],points[3].y-points[0].y,material_theme)
            face.name = "HandPaintedStratum"
            face.z_index = -5
        # Reassemble consecutive top edges without drawing joins across gaps.
        var edge: Line2D = null
        var shadow: Line2D = null
        var use_shadow := region_id != FIRST_COURT.REGION and material_theme != "moss_cavern"
        var edge_col := contour_color_for(material_theme, region_id, String(record.parent.name))
        for points in record.faces:
            if edge == null or not edge.get_point_position(edge.get_point_count() - 1).is_equal_approx(points[0]):
                if use_shadow:
                    shadow = Line2D.new()
                    shadow.name = "WalkableContourShadow"
                    shadow.width = 2.2
                    shadow.default_color = CONTOUR_SHADOW_COLOR
                    shadow.z_index = -2
                    chunk.add_child(shadow)
                    shadow.add_point(points[0] + Vector2(0.0, 1.8))
                edge = Line2D.new()
                edge.name = "WalkableContour"
                edge.width = 1.4
                edge.default_color = edge_col
                edge.z_index = -1
                chunk.add_child(edge)
                edge.add_point(points[0])
            edge.add_point(points[1])
            if shadow != null:
                shadow.add_point(points[1] + Vector2(0.0, 1.8))
        resident_chunks[key] = chunk
        streamed_loads += 1
        created += 1

func streaming_snapshot() -> Dictionary:
    var total_faces := 0
    var resident_faces := 0
    for key in visual_chunks:
        total_faces += visual_chunks[key].faces.size()
        if resident_chunks.has(key):
            resident_faces += visual_chunks[key].faces.size()
    return {"enabled": streaming, "chunks": visual_chunks.size(), "resident": resident_chunks.size(),
        "faces": total_faces, "resident_faces": resident_faces,
        "loaded": streamed_loads, "released": streamed_releases,
        "collision_regions": collision_regions.size()}

func _build_collision_sections(body: StaticBody2D, surface: Array, depth: float, spans: Array) -> void:
    var sections := GEOMETRY.terrain_sections(surface, depth, spans)
    for section_index in range(sections.size()):
        var data: Dictionary = sections[section_index]
        collision_regions.append({"bounds": data.bounds, "polygon": data.polygon})
        var index := collision_records.size()
        collision_records.append({"bounds": data.bounds, "polygon": data.polygon,
            "parent": body, "one_way": data.one_way, "cache_key": "%s:%d" % [body.name, section_index]})
        if not collision_streaming:
            _create_collision(index)

func _create_collision(index: int) -> void:
    if collision_closed or resident_collisions.has(index):
        return
    var record: Dictionary = collision_records[index]
    var data := {"bounds": record.bounds, "polygon": record.polygon, "one_way": record.one_way}
    var node: CollisionPolygon2D = prefetch.take_collision(region_id, "terrain", record.cache_key, data) if prefetch != null else null
    if node == null:
        node = GEOMETRY.terrain_polygon(data)
    record.parent.add_child(node)
    resident_collisions[index] = node
    collision_loads += 1

func hold_collision_support(platform_id: String) -> void:
    if not collision_streaming or collision_closed or not support_rects.has(platform_id):
        return
    var bounds: Rect2 = support_rects[platform_id].grow(8)
    for index in range(collision_records.size()):
        if bounds.intersects(collision_records[index].bounds):
            collision_holds[index] = true
            _create_collision(index)

func warm_collision_focus(focus: Vector2) -> void:
    update_collision_window(focus, Vector2.ZERO, 0, true)

func update_collision_window(focus: Vector2, velocity: Vector2, delta: float, eager: bool = false) -> void:
    if not collision_streaming or collision_closed or not focus.is_finite() or not velocity.is_finite():
        return
    var point := to_local(focus)
    var sweep := velocity * clampf(delta, 0, 0.25)
    critical_bounds = Rect2(point - COLLISION_HALF, COLLISION_HALF * 2).expand(point + sweep - COLLISION_HALF).expand(point + sweep + COLLISION_HALF)
    var frame := Engine.get_physics_frames()
    for index in collision_pins.keys():
        if int(collision_pins[index]) < frame:
            collision_pins.erase(index)
    for index in range(collision_records.size()):
        if critical_bounds.intersects(collision_records[index].bounds) and not resident_collisions.has(index):
            _create_collision(index)
            collision_sync_until = frame + 1
    var keep := critical_bounds.grow(COLLISION_KEEP)
    var started := Time.get_ticks_usec()
    var count := 0
    for index in resident_collisions.keys():
        if not collision_holds.has(index) and not collision_pins.has(index) and not keep.intersects(collision_records[index].bounds):
            if not eager and (count >= 2 or (count > 0 and Time.get_ticks_usec() - started >= STREAM_BUDGET_US)):
                break
            var node: Node = resident_collisions[index]
            node.get_parent().remove_child(node)
            node.free()
            resident_collisions.erase(index)
            collision_releases += 1
            count += 1
    var pending: Array[int] = []
    for index in range(collision_records.size()):
        if not resident_collisions.has(index) and critical_bounds.grow(COLLISION_PRELOAD).intersects(collision_records[index].bounds):
            pending.append(index)
    if pending.size() > 1:
        pending.sort_custom(func(a, b): return collision_records[a].bounds.get_center().distance_squared_to(point) < collision_records[b].bounds.get_center().distance_squared_to(point))
    started = Time.get_ticks_usec()
    count = 0
    for index in pending:
        if not eager and (count >= 2 or (count > 0 and Time.get_ticks_usec() - started >= STREAM_BUDGET_US)):
            break
        _create_collision(index)
        count += 1

func ensure_collision_segment(from: Vector2, to: Vector2) -> void:
    if not collision_streaming or collision_closed or not from.is_finite() or not to.is_finite():
        return
    var bounds := Rect2(to_local(from), Vector2.ZERO).expand(to_local(to)).grow(16)
    for index in range(collision_records.size()):
        if bounds.intersects(collision_records[index].bounds):
            _create_collision(index)
            collision_pins[index] = Engine.get_physics_frames() + 2

func terrain_ray_hit(from: Vector2, to: Vector2) -> Dictionary:
    if not collision_streaming or collision_closed or not from.is_finite() or not to.is_finite():
        return {}
    var start := to_local(from)
    var finish := to_local(to)
    var ray_bounds := Rect2(start, Vector2.ZERO).expand(finish)
    var nearest := INF
    var hit := Vector2.ZERO
    for record in collision_regions:
        # A horizontal sweep can touch a polygon exactly at its edge.
        if not ray_bounds.intersects(record.bounds, true):
            continue
        var polygon: PackedVector2Array = record.polygon
        # Physics ray queries exclude inside starts by default. Only edges count.
        if Geometry2D.is_point_in_polygon(start, polygon):
            continue
        for i in range(polygon.size()):
            var contact: Variant = Geometry2D.segment_intersects_segment(start, finish, polygon[i], polygon[(i + 1) % polygon.size()])
            if contact != null and start.distance_squared_to(contact) < nearest:
                nearest = start.distance_squared_to(contact)
                hit = contact
    return {} if not is_finite(nearest) else {"position": to_global(hit), "authored_static": true}

func critical_collision_ready() -> bool:
    return not collision_streaming or Engine.get_physics_frames() >= collision_sync_until

func collision_snapshot() -> Dictionary:
    return {"enabled": collision_streaming, "authored": collision_records.size(), "resident": resident_collisions.size(), "held": collision_holds.size(), "pins": collision_pins.size(), "loads": collision_loads, "releases": collision_releases}

func close_collisions() -> void:
    collision_closed = true
    prefetch = null
    resident_collisions.clear()
    collision_pins.clear()
    collision_holds.clear()
    collision_records.clear()
    support_rects.clear()

func _exit_tree() -> void:
    close_collisions()

func intersects_rect(rect: Rect2) -> bool:
    var corners := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
    for region in collision_regions:
        if rect.intersects(region["bounds"]) and not Geometry2D.intersect_polygons(corners, region["polygon"]).is_empty():
            return true
    return false

func _textured_face(parent: Node, left: Vector2, right: Vector2, depth: float) -> void:
    var panel := ROCK.stratum(parent,left,right,depth,material_theme)
    panel.name = "HandPaintedStratum"
    panel.z_index = -5


func floor_height(x: float, reference_y: float, tolerance: float = 180.0) -> float:
    var nearest := INF
    var distance := tolerance
    for data in landforms:
        var surface: Array = data.get("surface", [])
        for i in range(surface.size()-1):
            var a: Array = surface[i]
            var b: Array = surface[i+1]
            if x<float(a[0]) or x>float(b[0]) or float(b[0])<=float(a[0]):
                continue
            var y := lerpf(float(a[1]),float(b[1]),(x-float(a[0]))/(float(b[0])-float(a[0])))
            if absf(y-reference_y)<distance:
                distance=absf(y-reference_y)
                nearest=y
    return nearest
