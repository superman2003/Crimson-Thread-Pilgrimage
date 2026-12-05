extends RefCounted
## Steady warm shrine beacons shared across all six pilgrimage regions.
## Keeps regional color temperature harmonized without blinking or pulse loops.

const FIRST_COURT_REGION := "demo_ch01_moss_bell_court"
const FIRST_BELL_SHRINE := "save_first_bell"
const FIRST_BELL_WARMTH_NODE := "FirstBellWarmth"
const SHRINE_WARMTH_NODE := "ShrineWarmth"
## Above ground rock strata (z=-5..-2) so lower glow spills softly across floor
## stone without hard clipping, while staying strictly behind the player (z=0)
## and the shrine's pedestal/halo/bell layers (z=5..8).
const SHRINE_WARMTH_Z := -1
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

static var _warm_light: GradientTexture2D
static var _warm_light_material: CanvasItemMaterial


static func warm_light_material() -> CanvasItemMaterial:
    if _warm_light_material == null:
        _warm_light_material = CanvasItemMaterial.new()
        _warm_light_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    return _warm_light_material


static func shrine_palette(theme_id: String) -> Dictionary:
    return SHRINE_PALETTES.get(theme_id, SHRINE_PALETTES["moss_cavern"])


static func expected_warmth_name(area: Area2D, region_id: String = FIRST_COURT_REGION) -> String:
    if area != null and region_id == FIRST_COURT_REGION and String(area.name) == FIRST_BELL_SHRINE:
        return FIRST_BELL_WARMTH_NODE
    return SHRINE_WARMTH_NODE


static func shrine_warmth_node(area: Area2D) -> Sprite2D:
    if area == null:
        return null
    var first := area.get_node_or_null(FIRST_BELL_WARMTH_NODE) as Sprite2D
    if first != null:
        return first
    return area.get_node_or_null(SHRINE_WARMTH_NODE) as Sprite2D


static func has_shrine_warmth(area: Area2D) -> bool:
    return shrine_warmth_node(area) != null


static func configure_shrine(area: Area2D, theme_id: String = "moss_cavern", region_id: String = FIRST_COURT_REGION, hidden: bool = false) -> void:
    var expected_name := expected_warmth_name(area, region_id)
    var light := shrine_warmth_node(area)
    if light == null:
        light = Sprite2D.new()
        light.texture = warm_light_texture()
        light.position = Vector2(0, -38)
        area.add_child(light)
    light.name = expected_name
    light.material = warm_light_material()
    light.z_index = SHRINE_WARMTH_Z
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
