extends RefCounted
## First-court presentation pilot. These cues describe existing contacts and
## landmarks; they never supply geometry, alter AI clocks, or gate progression.

const REGION := "demo_ch01_moss_bell_court"
const ROOMS := ["entry_bell", "moss_descent", "first_bell_shrine"]
const SHRINE := "save_first_bell"
const PLAYER_META := &"first_court_presentation"
const ROUTE_SURFACES := ["terrain_root_road_0_0", "terrain_root_road_0_1",
    "terrain_root_road_0_2", "terrain_root_road_0_3"]
const LAMP_FRACTIONS := {"start_ground": 0.88, "entry_step_a": 0.49,
    "entry_step_b": 0.45, "md_step": 0.32}
const BASE_EDGE := Color(0.79, 0.75, 0.58, 0.47)
const ROUTE_EDGE := Color(0.88, 0.83, 0.60, 0.72)
const SHRINE_PRESENTATION_PATH := "res://scripts/shrine_presentation.gd"
const SHRINE_WARMTH_NODE := "ShrineWarmth"
const SHRINE_WARMTH_Z := -1
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")

static var _shrine_presentation_script: Variant = null
static var _shrine_presentation_loaded := false
static var _fallback_warm_light: GradientTexture2D
static var _additive_light_material: CanvasItemMaterial


static func additive_light_material() -> CanvasItemMaterial:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null and shrine_mod.has_method("warm_light_material"):
        return shrine_mod.warm_light_material()
    if _additive_light_material == null:
        _additive_light_material = CanvasItemMaterial.new()
        _additive_light_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    return _additive_light_material


static func _shrine_presentation() -> Variant:
    if not _shrine_presentation_loaded:
        _shrine_presentation_loaded = true
        if ResourceLoader.exists(SHRINE_PRESENTATION_PATH, "Script"):
            _shrine_presentation_script = load(SHRINE_PRESENTATION_PATH)
    return _shrine_presentation_script

static func applies(region: String, room: String) -> bool:
    return region == REGION and room in ROOMS


static func hud_active(level: Node) -> bool:
    return is_instance_valid(level) and "world_mode" in level and level.world_mode \
        and "current_room_id" in level and applies(String(level.config.get("id", "")), String(level.current_room_id))


static func update_room(level: Node, room: String) -> void:
    if not level.world_mode:
        return
    var active := applies(String(level.config.get("id", "")), room)
    if active != bool(level.player.get_meta(PLAYER_META, false)):
        level.player.set_meta(PLAYER_META, active)
    if is_instance_valid(level.flat_map_art):
        level.flat_map_art.set_opening_backdrop(active)


static func edge_color(region: String, surface: String) -> Color:
    return ROUTE_EDGE if region == REGION and surface in ROUTE_SURFACES else BASE_EDGE


static func add_route_art(backdrop: Node2D, chapter: Dictionary) -> void:
    var cues := Node2D.new()
    cues.name = "OpeningRouteLamps"
    backdrop.add_child(cues)
    # Small planted lamps sit to the rear of the existing safe exit/landing
    # edges. No lamp stands at a pit lip or marks a speculative branch.
    for platform: Dictionary in chapter.get("platforms", []):
        var id := String(platform.get("id", ""))
        if not LAMP_FRACTIONS.has(id):
            continue
        var rect: Array = platform.get("rect", [])
        var span: Array = platform.get("terrain_flat_span", [])
        if rect.size() != 4 or span.size() != 2:
            continue
        var lamp := PathLamp.new()
        lamp.name = "BrambleLamp_" + id
        lamp.glow_texture = warm_light_texture()
        lamp.glow_material = additive_light_material()
        lamp.position = Vector2(lerpf(float(span[0]), float(span[1]), float(LAMP_FRACTIONS[id])), float(rect[1]))
        lamp.z_index = -3
        cues.add_child(lamp)


## Backward-compatible shrine presentation forwards; authoritative logic lives
## in res://scripts/shrine_presentation.gd so all 20 shrines are decoupled from
## the first-court pilot while sparse contracts without shrine_presentation.gd
## remain safe.
static func shrine_palette(theme_id: String) -> Dictionary:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null:
        return shrine_mod.shrine_palette(theme_id)
    return {
        "tint": Color(1.00, 1.00, 1.00),
        "unlit_halo": Color(0.81, 0.63, 0.35, 0.40),
        "lit_halo": Color(0.96, 0.73, 0.38, 0.70),
        "unlit_alpha": 0.57,
        "lit_alpha": 0.90,
    }


static func shrine_warmth_node(area: Area2D) -> Sprite2D:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null:
        return shrine_mod.shrine_warmth_node(area)
    if area == null:
        return null
    var first := area.get_node_or_null("FirstBellWarmth") as Sprite2D
    if first != null:
        return first
    return area.get_node_or_null(SHRINE_WARMTH_NODE) as Sprite2D


static func has_shrine_warmth(area: Area2D) -> bool:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null:
        return shrine_mod.has_shrine_warmth(area)
    return shrine_warmth_node(area) != null


static func configure_shrine(area: Area2D, theme_id: String = "moss_cavern", region_id: String = REGION, hidden: bool = false) -> void:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null:
        shrine_mod.configure_shrine(area, theme_id, region_id, hidden)
        return
    var expected_name := "FirstBellWarmth" if region_id == REGION and String(area.name) == SHRINE else SHRINE_WARMTH_NODE
    var light := shrine_warmth_node(area)
    if light == null:
        light = Sprite2D.new()
        light.texture = warm_light_texture()
        light.position = Vector2(0, -38)
        area.add_child(light)
    light.name = expected_name
    light.material = additive_light_material()
    light.z_index = SHRINE_WARMTH_Z
    light.scale = Vector2(1.85, 1.42) if hidden else Vector2(2.1, 1.6)
    area.set_meta("shrine_warmth_theme", theme_id)
    area.set_meta("shrine_warmth_hidden", hidden)
    area.modulate.a = 1.0
    set_shrine_lit(area, bool(area.get_meta("activated", false)))


static func set_shrine_lit(area: Area2D, lit: bool) -> void:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null:
        shrine_mod.set_shrine_lit(area, lit)
        return
    var light := shrine_warmth_node(area)
    if light == null:
        return
    light.modulate = Color(1.0, 1.0, 1.0, 0.90 if lit else 0.57)
    area.modulate.a = 1.0


static func warm_light_texture() -> Texture2D:
    var shrine_mod: Variant = _shrine_presentation()
    if shrine_mod != null:
        return shrine_mod.warm_light_texture()
    if _fallback_warm_light != null:
        return _fallback_warm_light
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.63, 1.0])
    gradient.colors = PackedColorArray([Color(0.98, 0.69, 0.32, 0.54), Color(0.78, 0.50, 0.21, 0.28),
        Color(0.57, 0.33, 0.15, 0.08), Color(0.57, 0.33, 0.15, 0.0)])
    _fallback_warm_light = GradientTexture2D.new()
    _fallback_warm_light.width = 128
    _fallback_warm_light.height = 128
    _fallback_warm_light.fill = GradientTexture2D.FILL_RADIAL
    _fallback_warm_light.fill_from = Vector2(0.5, 0.5)
    _fallback_warm_light.fill_to = Vector2(1.0, 0.5)
    _fallback_warm_light.gradient = gradient
    return _fallback_warm_light


class PathLamp extends Node2D:
    const INK := Color(0.07, 0.07, 0.06, 0.92)
    const IRON := Color(0.13, 0.14, 0.12, 1.0)
    const IRON_HI := Color(0.24, 0.25, 0.22, 1.0)
    const BRONZE := Color(0.46, 0.36, 0.21, 1.0)
    const PATINA := Color(0.32, 0.44, 0.36, 0.92)
    const STONE := Color(0.26, 0.28, 0.24, 1.0)
    const STONE_HI := Color(0.40, 0.43, 0.36, 1.0)
    const MOSS := Color(0.34, 0.48, 0.29, 0.95)
    const GLASS_WARM := Color(0.88, 0.56, 0.22, 0.58)
    const GLASS_CORE := Color(0.98, 0.74, 0.36, 0.78)
    const EMBER_CORE := Color(1.00, 0.92, 0.68, 0.98)

    static var _lamp_additive_material: CanvasItemMaterial
    var glow_texture: Texture2D
    var glow_material: CanvasItemMaterial
    var lantern_sheet: Texture2D
    var brightness := 1.0
    var light: Sprite2D
    var flame_lean := 0.0
    var _flame_vel := 0.0
    var _ember_phase := 0.0
    var _motion := DECORATIVE_MOTION.new()
    var _redraw_requests := 0
    var _last_primitive_count := 0

    func _ready() -> void:
        light = Sprite2D.new()
        light.texture = glow_texture
        if glow_material != null:
            light.material = glow_material
        else:
            if _lamp_additive_material == null:
                _lamp_additive_material = CanvasItemMaterial.new()
                _lamp_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
            light.material = _lamp_additive_material
        light.scale = Vector2(0.54, 0.45)
        light.position = Vector2(0, -22)
        light.z_index = -1
        add_child(light)

    func kindle(amount: float) -> void:
        brightness = amount
        if lantern_sheet != null:
            light.scale = Vector2(1.08, 1.16)
            light.position.y = -38.0
        else:
            self_modulate = Color("698680").lerp(Color.WHITE, amount)
        light.modulate.a = 0.9 * amount
        queue_redraw()

    func apply_wind_impulse(dir_x: float, strength: float) -> void:
        if not DECORATIVE_MOTION.enabled or brightness <= 0.0:
            return
        _flame_vel = clampf(_flame_vel + dir_x * strength * 16.0, -32.0, 32.0)

    func _process(delta: float) -> void:
        if brightness <= 0.0:
            return
        if not DECORATIVE_MOTION.enabled:
            if flame_lean != 0.0 or _flame_vel != 0.0 or _ember_phase != 0.0:
                flame_lean = 0.0
                _flame_vel = 0.0
                _ember_phase = 0.0
                _redraw_requests += 1
                queue_redraw()
            return
        var prev_elapsed := _motion.elapsed
        if not _motion.step(self, delta):
            return
        var dt := maxf(_motion.elapsed - prev_elapsed, 1.0 / 30.0)
        _ember_phase = fmod(_ember_phase + dt * 4.4, TAU)
        if absf(flame_lean) >= 0.01 or absf(_flame_vel) >= 0.01:
            var acc := -46.0 * flame_lean - 6.8 * _flame_vel
            _flame_vel += acc * dt
            flame_lean = clampf(flame_lean + _flame_vel * dt, -4.2, 4.2)
            if absf(flame_lean) < 0.01 and absf(_flame_vel) < 0.01:
                flame_lean = 0.0
                _flame_vel = 0.0
        _redraw_requests += 1
        queue_redraw()

    func _draw() -> void:
        _last_primitive_count = 0
        var active_motion := DECORATIVE_MOTION.enabled
        var lean := flame_lean if active_motion else 0.0
        var flicker := (0.5 + 0.5 * sin(_ember_phase + position.x * 0.03)) if active_motion else 0.5
        if lantern_sheet != null:
            # B-038. Both painted housings share a foot at (64, 235).
            var cell := 128.0 if brightness >= 0.5 else 0.0
            draw_texture_rect_region(lantern_sheet, Rect2(-21.76, -79.9, 43.52, 87.04), Rect2(cell, 0, 128, 256))
            _last_primitive_count = 1
            if brightness > 0.0:
                var base := Vector2(0, -34)
                var tip := Vector2(lean * 0.7, -43 - 2 * flicker)
                draw_colored_polygon(PackedVector2Array([base + Vector2(-2, 0), tip, base + Vector2(2, 0)]), Color(EMBER_CORE, brightness))
                _last_primitive_count += 1
            return
        # 1. Carved moss-stone plinth with beveled highlight & lichen shoulders
        var plinth := PackedVector2Array([Vector2(-9.5, 0.5), Vector2(-8.0, -4.5), Vector2(8.0, -4.5), Vector2(9.5, 0.5)])
        draw_colored_polygon(plinth, STONE)
        draw_colored_polygon(PackedVector2Array([Vector2(-8.0, -4.5), Vector2(7.0, -4.5), Vector2(5.5, -2.5), Vector2(-6.5, -2.5)]), STONE_HI)
        draw_colored_polygon(PackedVector2Array([Vector2(-8.4, -3.5), Vector2(-5.2, -5.2), Vector2(-2.5, -4.0), Vector2(-6.0, -2.6)]), MOSS)
        draw_colored_polygon(PackedVector2Array([Vector2(3.6, -4.2), Vector2(7.8, -5.0), Vector2(8.6, -3.2), Vector2(4.8, -2.8)]), MOSS)
        draw_polyline(PackedVector2Array([plinth[0], plinth[1], plinth[2], plinth[3], plinth[0]]), INK, 1.2, false)
        _last_primitive_count += 5
        # 2. Fluted patina-bronze stem with base collar & upper capital brackets
        draw_colored_polygon(PackedVector2Array([Vector2(-2.6, -4.2), Vector2(-1.9, -16.8), Vector2(1.9, -16.8), Vector2(2.6, -4.2)]), IRON)
        draw_line(Vector2(-0.8, -4.6), Vector2(-0.6, -16.4), BRONZE, 1.4, false)
        draw_line(Vector2(0.8, -4.6), Vector2(0.6, -16.4), PATINA, 1.1, false)
        draw_line(Vector2(-4.4, -5.0), Vector2(4.4, -5.0), BRONZE, 2.0, false)
        draw_line(Vector2(-4.0, -15.6), Vector2(4.0, -15.6), BRONZE, 1.8, false)
        draw_polyline(PackedVector2Array([Vector2(-1.8, -12.5), Vector2(-5.0, -15.0), Vector2(-3.8, -16.8)]), IRON_HI, 1.3, false)
        draw_polyline(PackedVector2Array([Vector2(1.8, -12.5), Vector2(5.0, -15.0), Vector2(3.8, -16.8)]), IRON_HI, 1.3, false)
        _last_primitive_count += 7
        # 3. Riveted hexagonal lantern cage with warm glass facets
        var cage := PackedVector2Array([Vector2(-5.4, -17.0), Vector2(-7.8, -23.5), Vector2(-5.8, -30.2), Vector2(5.8, -30.2), Vector2(7.8, -23.5), Vector2(5.4, -17.0)])
        draw_colored_polygon(cage, IRON)
        var glass_a := 0.56 + flicker * 0.16
        draw_colored_polygon(PackedVector2Array([Vector2(-4.4, -18.2), Vector2(-6.4, -23.5), Vector2(-4.8, -29.0), Vector2(4.8, -29.0), Vector2(6.4, -23.5), Vector2(4.4, -18.2)]), Color(GLASS_WARM.r, GLASS_WARM.g, GLASS_WARM.b, glass_a))
        draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -18.6), Vector2(-3.4, -23.6), Vector2(-2.4, -28.6), Vector2(2.4, -28.6), Vector2(3.4, -23.6), Vector2(2.5, -18.6)]), Color(GLASS_CORE.r, GLASS_CORE.g, GLASS_CORE.b, 0.72 + flicker * 0.18))
        _last_primitive_count += 3
        # 4. Ember-wick cup & flickering multi-layer flame core
        draw_line(Vector2(-2.6, -18.4), Vector2(2.6, -18.4), IRON, 1.8, false)
        var flame_tip_y := -27.4 - absf(lean) * 0.25 - (flicker - 0.5) * 1.4
        draw_colored_polygon(PackedVector2Array([
            Vector2(-3.0, -20.2), Vector2(-2.2 + lean * 0.45, -24.0),
            Vector2(lean, flame_tip_y),
            Vector2(2.2 + lean * 0.45, -24.0), Vector2(3.0, -20.2), Vector2(0.0, -18.6),
        ]), Color(0.98, 0.74, 0.34, 0.94))
        draw_colored_polygon(PackedVector2Array([
            Vector2(-1.4, -20.2), Vector2(lean * 0.65, flame_tip_y + 2.4),
            Vector2(1.4, -20.2), Vector2(0.0, -19.2),
        ]), EMBER_CORE)
        _last_primitive_count += 3
        # 5. Wrought-iron mullions, bronze riveted cornice bands, pitched roof hood & finial ring
        draw_line(Vector2(-2.8, -17.6), Vector2(-3.6, -23.5), IRON, 1.3, false)
        draw_line(Vector2(-3.6, -23.5), Vector2(-2.8, -29.6), IRON, 1.3, false)
        draw_line(Vector2(2.8, -17.6), Vector2(3.6, -23.5), IRON, 1.3, false)
        draw_line(Vector2(3.6, -23.5), Vector2(2.8, -29.6), IRON, 1.3, false)
        draw_polyline(PackedVector2Array([cage[0], cage[1], cage[2], cage[3], cage[4], cage[5], cage[0]]), INK, 1.4, false)
        draw_line(Vector2(-6.2, -17.2), Vector2(6.2, -17.2), BRONZE, 1.8, false)
        draw_line(Vector2(-7.2, -30.2), Vector2(7.2, -30.2), BRONZE, 2.0, false)
        for rx in [-5.2, 0.0, 5.2]:
            draw_circle(Vector2(rx, -30.2), 0.9, PATINA)
            _last_primitive_count += 1
        var hood := PackedVector2Array([Vector2(-8.6, -30.2), Vector2(-4.4, -33.6), Vector2(0.0, -35.6), Vector2(4.4, -33.6), Vector2(8.6, -30.2)])
        draw_colored_polygon(hood, IRON)
        draw_line(Vector2(-7.4, -30.8), Vector2(0.0, -34.8), IRON_HI, 1.1, false)
        draw_polyline(PackedVector2Array([hood[0], hood[1], hood[2], hood[3], hood[4], hood[0]]), INK, 1.2, false)
        draw_arc(Vector2(0.0, -37.8), 2.1, 0.0, TAU, 14, BRONZE, 1.5, false)
        draw_arc(Vector2(0.0, -37.8), 2.8, 0.0, TAU, 14, INK, 0.9, false)
        _last_primitive_count += 12
