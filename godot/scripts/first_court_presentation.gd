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
const SHRINE_WARMTH_NODE := "ShrineWarmth"
const SHRINE_PALETTES := {
    "moss_cavern": {
        "tint": Color(1.00, 1.00, 1.00),
        "unlit_halo": Color(0.81, 0.63, 0.35, 0.40),
        "lit_halo": Color(0.96, 0.73, 0.38, 0.70),
        "unlit_alpha": 0.57,
        "lit_alpha": 0.90,
    },
    "rain_foundry": {
        "tint": Color(1.00, 0.84, 0.68),
        "unlit_halo": Color(0.82, 0.56, 0.36, 0.40),
        "lit_halo": Color(0.98, 0.69, 0.42, 0.72),
        "unlit_alpha": 0.55,
        "lit_alpha": 0.90,
    },
    "salt_archive": {
        "tint": Color(1.00, 0.95, 0.80),
        "unlit_halo": Color(0.86, 0.76, 0.54, 0.38),
        "lit_halo": Color(0.98, 0.88, 0.62, 0.70),
        "unlit_alpha": 0.52,
        "lit_alpha": 0.88,
    },
    "string_greenhouse": {
        "tint": Color(0.98, 0.94, 0.70),
        "unlit_halo": Color(0.82, 0.72, 0.38, 0.40),
        "lit_halo": Color(0.96, 0.84, 0.44, 0.72),
        "unlit_alpha": 0.56,
        "lit_alpha": 0.90,
    },
    "obsidian_pilgrim": {
        "tint": Color(1.00, 0.78, 0.66),
        "unlit_halo": Color(0.84, 0.52, 0.42, 0.42),
        "lit_halo": Color(0.98, 0.65, 0.50, 0.74),
        "unlit_alpha": 0.58,
        "lit_alpha": 0.92,
    },
    "silent_crown": {
        "tint": Color(0.98, 0.86, 0.76),
        "unlit_halo": Color(0.82, 0.64, 0.50, 0.40),
        "lit_halo": Color(0.96, 0.78, 0.60, 0.72),
        "unlit_alpha": 0.54,
        "lit_alpha": 0.90,
    },
}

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
        lamp.position = Vector2(lerpf(float(span[0]), float(span[1]), float(LAMP_FRACTIONS[id])), float(rect[1]))
        lamp.z_index = -3
        cues.add_child(lamp)


static func shrine_palette(theme_id: String) -> Dictionary:
    return SHRINE_PALETTES.get(theme_id, SHRINE_PALETTES["moss_cavern"])


static func shrine_warmth_node(area: Area2D) -> Sprite2D:
    if area == null:
        return null
    var first := area.get_node_or_null("FirstBellWarmth") as Sprite2D
    if first != null:
        return first
    return area.get_node_or_null(SHRINE_WARMTH_NODE) as Sprite2D


static func has_shrine_warmth(area: Area2D) -> bool:
    return shrine_warmth_node(area) != null


static func configure_shrine(area: Area2D, theme_id: String = "moss_cavern", region_id: String = REGION, hidden: bool = false) -> void:
    var expected_name := "FirstBellWarmth" if region_id == REGION and String(area.name) == SHRINE else SHRINE_WARMTH_NODE
    var light := shrine_warmth_node(area)
    if light == null:
        light = Sprite2D.new()
        light.texture = warm_light_texture()
        light.position = Vector2(0, -38)
        light.z_index = -7
        area.add_child(light)
    light.name = expected_name
    light.scale = Vector2(1.85, 1.42) if hidden else Vector2(2.1, 1.6)
    var resolved_theme := theme_id if SHRINE_PALETTES.has(theme_id) else "moss_cavern"
    area.set_meta("shrine_warmth_theme", resolved_theme)
    area.set_meta("shrine_warmth_hidden", hidden)
    area.modulate.a = 1.0
    set_shrine_lit(area, bool(area.get_meta("activated", false)))


static func set_shrine_lit(area: Area2D, lit: bool) -> void:
    var light := shrine_warmth_node(area)
    if light == null:
        return
    var theme_id := String(area.get_meta("shrine_warmth_theme", "moss_cavern"))
    var hidden := bool(area.get_meta("shrine_warmth_hidden", area.get_meta("hidden", false)))
    var palette := shrine_palette(theme_id)
    var tint: Color = palette.tint
    var alpha := float(palette.lit_alpha) if lit else float(palette.unlit_alpha)
    if hidden:
        alpha = clampf(alpha - (0.04 if lit else 0.09), 0.36, 0.92)
    light.modulate = Color(tint.r, tint.g, tint.b, alpha)
    area.modulate.a = 1.0
    var ring := area.get_node_or_null("SavePointHalo") as Line2D
    if ring != null:
        var halo: Color = palette.lit_halo if lit else palette.unlit_halo
        if hidden:
            halo.a = clampf(halo.a - (0.04 if lit else 0.06), 0.28, 0.80)
        ring.default_color = halo
        ring.scale = Vector2.ONE
        ring.modulate.a = 1.0


static var _warm_light: GradientTexture2D
static func warm_light_texture() -> Texture2D:
    if _warm_light != null:
        return _warm_light
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.63, 1.0])
    gradient.colors = PackedColorArray([Color(0.98, 0.69, 0.32, 0.54), Color(0.78, 0.50, 0.21, 0.28),
        Color(0.57, 0.33, 0.15, 0.08), Color(0.57, 0.33, 0.15, 0.0)])
    _warm_light = GradientTexture2D.new()
    _warm_light.width = 128
    _warm_light.height = 128
    _warm_light.fill = GradientTexture2D.FILL_RADIAL
    _warm_light.fill_from = Vector2(0.5, 0.5)
    _warm_light.fill_to = Vector2(1.0, 0.5)
    _warm_light.gradient = gradient
    return _warm_light


class PathLamp extends Node2D:
    var glow_texture: Texture2D

    func _ready() -> void:
        var light := Sprite2D.new()
        light.texture = glow_texture
        light.scale = Vector2(0.54, 0.45)
        light.position = Vector2(0, -20)
        light.z_index = -1
        add_child(light)

    func _draw() -> void:
        var iron := Color(0.10, 0.10, 0.08)
        var bronze := Color(0.39, 0.31, 0.18)
        draw_line(Vector2(-8, -1), Vector2(8, -1), iron, 5.0, true)
        draw_line(Vector2(0, -2), Vector2(0, -17), bronze, 3.0, true)
        draw_colored_polygon(PackedVector2Array([Vector2(-7, -19), Vector2(-5, -29),
            Vector2(5, -29), Vector2(7, -19), Vector2(0, -16)]), iron)
        draw_line(Vector2(-6, -28), Vector2(6, -28), bronze, 2.0, true)
        draw_colored_polygon(PackedVector2Array([Vector2(-3, -20), Vector2(0, -27),
            Vector2(3, -20), Vector2(0, -18)]), Color(0.98, 0.77, 0.40))
