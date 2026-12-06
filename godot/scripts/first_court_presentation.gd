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
    static var _lamp_additive_material: CanvasItemMaterial
    var glow_texture: Texture2D
    var glow_material: CanvasItemMaterial
    var flame_lean := 0.0
    var _flame_vel := 0.0
    var _motion := DECORATIVE_MOTION.new()

    func _ready() -> void:
        var light := Sprite2D.new()
        light.texture = glow_texture
        if glow_material != null:
            light.material = glow_material
        else:
            if _lamp_additive_material == null:
                _lamp_additive_material = CanvasItemMaterial.new()
                _lamp_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
            light.material = _lamp_additive_material
        light.scale = Vector2(0.54, 0.45)
        light.position = Vector2(0, -20)
        light.z_index = -1
        add_child(light)

    func apply_wind_impulse(dir_x: float, strength: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            return
        _flame_vel = clampf(_flame_vel + dir_x * strength * 16.0, -32.0, 32.0)

    func _process(delta: float) -> void:
        if not DECORATIVE_MOTION.enabled:
            if flame_lean != 0.0 or _flame_vel != 0.0:
                flame_lean = 0.0
                _flame_vel = 0.0
                queue_redraw()
            return
        if absf(flame_lean) < 0.01 and absf(_flame_vel) < 0.01:
            return
        var prev_elapsed := _motion.elapsed
        if not _motion.step(self, delta):
            return
        var dt := maxf(_motion.elapsed - prev_elapsed, 1.0 / 30.0)
        var acc := -46.0 * flame_lean - 6.8 * _flame_vel
        _flame_vel += acc * dt
        flame_lean = clampf(flame_lean + _flame_vel * dt, -4.2, 4.2)
        if absf(flame_lean) < 0.01 and absf(_flame_vel) < 0.01:
            flame_lean = 0.0
            _flame_vel = 0.0
        queue_redraw()

    func _draw() -> void:
        var iron := Color(0.10, 0.10, 0.08)
        var bronze := Color(0.39, 0.31, 0.18)
        draw_line(Vector2(-8, -1), Vector2(8, -1), iron, 5.0, true)
        draw_line(Vector2(0, -2), Vector2(0, -17), bronze, 3.0, true)
        draw_colored_polygon(PackedVector2Array([Vector2(-7, -19), Vector2(-5, -29),
            Vector2(5, -29), Vector2(7, -19), Vector2(0, -16)]), iron)
        draw_line(Vector2(-6, -28), Vector2(6, -28), bronze, 2.0, true)
        var lean := flame_lean if DECORATIVE_MOTION.enabled else 0.0
        draw_colored_polygon(PackedVector2Array([Vector2(-3, -20), Vector2(lean, -27 - absf(lean) * 0.25),
            Vector2(3, -20), Vector2(0, -18)]), Color(0.98, 0.77, 0.40))
