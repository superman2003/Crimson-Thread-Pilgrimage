extends RefCounted
## Steady warm shrine beacons shared across all six pilgrimage regions.
## Keeps regional color temperature harmonized without blinking or pulse loops,
## using a two-stage golden-ivory core -> amber mid-wash -> zero-edge radial spill.

const FIRST_COURT_REGION := "demo_ch01_moss_bell_court"
const FIRST_BELL_SHRINE := "save_first_bell"
const FIRST_BELL_WARMTH_NODE := "FirstBellWarmth"
const SHRINE_WARMTH_NODE := "ShrineWarmth"
## Above ground rock strata (z=-5..-2) so lower glow spills softly across floor
## stone without hard clipping, while staying strictly behind the player (z=0)
## and the shrine's pedestal/halo/bell layers (z=5..8).
const SHRINE_WARMTH_Z := -1

const WARM_LIGHT_SIZE := 256
const WARM_LIGHT_OFFSETS := [0.0, 0.10, 0.22, 0.38, 0.58, 0.80, 1.0]
const WARM_LIGHT_COLORS := [
    Color(1.00, 0.94, 0.74, 0.68), # Stage 1: luminous golden-ivory sanctuary core
    Color(1.00, 0.84, 0.50, 0.54), # Stage 1: warm gold inner pedestal bloom
    Color(0.96, 0.68, 0.33, 0.37), # Transition shoulder into painterly amber wash
    Color(0.86, 0.52, 0.22, 0.21), # Stage 2: amber mid-wash spilling across floor rock
    Color(0.70, 0.38, 0.16, 0.095), # Stage 2: soft atmospheric spread
    Color(0.54, 0.28, 0.12, 0.024), # Outer feathering tail
    Color(0.46, 0.24, 0.10, 0.00), # Zero-hard-edge outer extinction
]

const UNLIT_SCALE := Vector2(1.92, 1.46)
const LIT_SCALE := Vector2(2.26, 1.72)
const HIDDEN_UNLIT_SCALE := Vector2(1.70, 1.30)
const HIDDEN_LIT_SCALE := Vector2(1.96, 1.50)

const SHRINE_PALETTES := {
    "moss_cavern": {
        "tint": Color(1.00, 1.00, 1.00),
        "unlit_halo": Color(0.81, 0.63, 0.35, 0.38),
        "lit_halo": Color(0.96, 0.75, 0.40, 0.72),
        "unlit_alpha": 0.48,
        "lit_alpha": 0.92,
    },
    "rain_foundry": {
        "tint": Color(1.00, 0.84, 0.68),
        "unlit_halo": Color(0.82, 0.56, 0.36, 0.38),
        "lit_halo": Color(0.98, 0.71, 0.44, 0.74),
        "unlit_alpha": 0.48,
        "lit_alpha": 0.92,
    },
    "salt_archive": {
        "tint": Color(1.00, 0.95, 0.80),
        "unlit_halo": Color(0.86, 0.76, 0.54, 0.36),
        "lit_halo": Color(0.98, 0.89, 0.64, 0.72),
        "unlit_alpha": 0.46,
        "lit_alpha": 0.90,
    },
    "string_greenhouse": {
        "tint": Color(0.98, 0.94, 0.70),
        "unlit_halo": Color(0.82, 0.72, 0.38, 0.38),
        "lit_halo": Color(0.96, 0.85, 0.46, 0.74),
        "unlit_alpha": 0.48,
        "lit_alpha": 0.92,
    },
    "obsidian_pilgrim": {
        "tint": Color(1.00, 0.78, 0.66),
        "unlit_halo": Color(0.84, 0.52, 0.42, 0.40),
        "lit_halo": Color(0.98, 0.66, 0.52, 0.76),
        "unlit_alpha": 0.50,
        "lit_alpha": 0.94,
    },
    "silent_crown": {
        "tint": Color(0.98, 0.86, 0.76),
        "unlit_halo": Color(0.82, 0.64, 0.50, 0.38),
        "lit_halo": Color(0.96, 0.79, 0.62, 0.74),
        "unlit_alpha": 0.47,
        "lit_alpha": 0.92,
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
    else:
        light.texture = warm_light_texture()
    light.name = expected_name
    light.material = warm_light_material()
    light.z_index = SHRINE_WARMTH_Z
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
        alpha = clampf(alpha - (0.04 if lit else 0.08), 0.36, 0.94)
    light.modulate = Color(tint.r, tint.g, tint.b, alpha)
    if hidden:
        light.scale = HIDDEN_LIT_SCALE if lit else HIDDEN_UNLIT_SCALE
    else:
        light.scale = LIT_SCALE if lit else UNLIT_SCALE
    area.modulate.a = 1.0
    var ring := area.get_node_or_null("SavePointHalo") as Line2D
    if ring != null:
        var halo: Color = palette.lit_halo if lit else palette.unlit_halo
        if hidden:
            halo.a = clampf(halo.a - (0.04 if lit else 0.06), 0.28, 0.80)
        ring.default_color = halo
        ring.scale = Vector2.ONE
        ring.modulate.a = 1.0
    _notify_sanctuary_diorama(area, lit)


static func _notify_sanctuary_diorama(area: Area2D, lit: bool) -> void:
    if not is_instance_valid(area):
        return
    var parent := area.get_parent()
    if not is_instance_valid(parent):
        return
    var flat := parent.get_node_or_null("FlatMapArt")
    if not is_instance_valid(flat):
        return
    var diorama := flat.get_node_or_null("WorldSanctuaryDiorama")
    if is_instance_valid(diorama) and diorama.has_method("set_shrine_lit"):
        diorama.set_shrine_lit(String(area.name), lit)


static func warm_light_texture() -> Texture2D:
    if _warm_light != null:
        return _warm_light
    var gradient := Gradient.new()
    gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
    gradient.offsets = PackedFloat32Array(WARM_LIGHT_OFFSETS)
    gradient.colors = PackedColorArray(WARM_LIGHT_COLORS)
    _warm_light = GradientTexture2D.new()
    _warm_light.width = WARM_LIGHT_SIZE
    _warm_light.height = WARM_LIGHT_SIZE
    _warm_light.fill = GradientTexture2D.FILL_RADIAL
    _warm_light.fill_from = Vector2(0.5, 0.5)
    _warm_light.fill_to = Vector2(1.0, 0.5)
    _warm_light.gradient = gradient
    return _warm_light
