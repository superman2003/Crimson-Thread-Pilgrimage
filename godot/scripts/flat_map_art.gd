extends Node2D
## Original side-view sprites, independent parallax and preserved platform caps.

const ROCK := preload("res://scripts/world_rock_material.gd")
const ARCHIVE_ATRIUM := preload("res://scripts/archive_atrium_art.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const ATMOSPHERE_MOTES := preload("res://scripts/world_atmosphere_motes.gd")
const ROOT := "res://assets/sprites/flat_maps/"
const INKS := {"moss_cavern": "173c3f", "rain_foundry": "183744", "salt_archive": "564c62", "string_greenhouse": "224939", "obsidian_pilgrim": "382f46", "silent_crown": "303953"}
const VEIL_ALPHAS := {"moss_cavern": 0.12, "rain_foundry": 0.14, "salt_archive": 0.12, "string_greenhouse": 0.13, "obsidian_pilgrim": 0.14, "silent_crown": 0.13}
const OBSIDIAN_SWITCHBACK := preload("res://scripts/obsidian_switchback_art.gd")
## V03: per theme, the atlas slices that read as the same ordinary ground ledge
## (chosen by eye per atlas; slot numbers do not mean the same thing across themes).
## Bridges, bronze sluices and boss floors keep their single slice.
const LEDGE_FAMILIES := {"moss_cavern": [0, 2, 3, 9], "rain_foundry": [0, 2, 3, 4, 10], "salt_archive": [0, 2, 4, 9], "string_greenhouse": [0, 2, 5, 9], "obsidian_pilgrim": [0, 2, 3, 9], "silent_crown": [0, 2, 9, 10]}
const ACCENTS := {"moss_cavern": "8eab79", "rain_foundry": "9c9980", "salt_archive": "baa794", "string_greenhouse": "94b57e", "obsidian_pilgrim": "a2747a", "silent_crown": "a6aec3"}
## A3: per-theme visual tokens for pass-through one-way ledges (bright walkable
## top rim, cantilevered bracket end-caps, and material-aware openwork underside).
const ONE_WAY_RIMS := {"moss_cavern": "c7dc9f", "rain_foundry": "cfd4b8", "salt_archive": "e6d6bc", "string_greenhouse": "d2e6a4", "obsidian_pilgrim": "dbb3ad", "silent_crown": "d8e0f0"}
const ONE_WAY_BRACKETS := {"moss_cavern": "6b7e57", "rain_foundry": "79847c", "salt_archive": "8d7c6c", "string_greenhouse": "6d8759", "obsidian_pilgrim": "7a5960", "silent_crown": "7c879f"}
const ONE_WAY_DIALECT_TRUSS := "truss"
const ONE_WAY_DIALECT_ORGANIC := "organic"
## A4: near-layer decoration occlusion fade parameters (smooth local retreat
## around the player or active combat enemies; instant local clarity settle
## without smooth fade animation or distant ghosting under reduced motion).
const NEAR_FADE_RADIUS := 96.0
const NEAR_OCCLUDED_SCALE := 0.26
const NEAR_REDUCED_MOTION_SCALE := 0.45
const NEAR_FADE_OUT_SPEED := 5.0
const NEAR_FADE_IN_SPEED := 3.2
const NEAR_UPDATE_INTERVAL := 1.0 / 30.0
const NEAR_FOCUS_MOVE_EPSILON := 2.0
const NEAR_FOCUS_MOVE_EPSILON_SQ := NEAR_FOCUS_MOVE_EPSILON * NEAR_FOCUS_MOVE_EPSILON
const NEAR_VIEWPORT_MARGIN := 256.0
const PLAYER_OCCLUSION_OFFSET := Vector2(0, -40)
const PLAYER_OCCLUSION_HALF := Vector2(24, 48)
const ENEMY_CALM_DECISIONS := {"patrol": true, "return": true, "lurk": true, "hold_post": true, "return_post": true}
const ENEMY_ACTIVE_STATES := {"windup": true, "active": true, "recover": true, "support": true}
const ENEMY_WINDUP_STATES := {"windup": true, "active": true}
const ENEMY_CAP_DYING := 1
const ENEMY_CAP_STATE := 2
const ENEMY_CAP_IS_BOSS := 4
const ENEMY_CAP_ENGAGE := 8
const ENEMY_CAP_DECISION := 16
## V03: viewports the "expand" stretch produces from the 1280x720 base: 16:9,
## 64:27 ultrawide, 16:10 and 4:3. Parallax layouts cover every one of them.
const VIEWPORTS := [Vector2(1280, 720), Vector2(1706, 720), Vector2(1280, 800), Vector2(1280, 960)]
## Player.tscn camera zoom.
const CAMERA_ZOOM := 1.25
## main_level._configure_player_camera() limits around the region rect.
const CAMERA_LIMIT_MIN := Vector2(-40, -120)
const CAMERA_LIMIT_MAX_MARGIN := Vector2(80, 70)
const ORNAMENT_CELL := Vector2(1280, 720)
var theme := "moss_cavern"
var region_id := ""
var region_size := Vector2(4096, 720)
var manifest: Dictionary = {}
var platform_styles: Dictionary = {}
var texture_cache: Dictionary = {}
var ornament_materials: Dictionary = {}
var _opening_backdrop := false
var _opening_tween: Tween
var _backdrop_layers: Array[CanvasItem] = []
var _atmospheric_veil: Polygon2D
var atmosphere_motes: Node2D
var _near_layer: Parallax2D
var _near_occluders: Array[NearOccluder] = []
var _near_update_accum := 0.0
var _near_has_snapshot := false
var _near_transitioning := false
var _near_last_motion_enabled := true
var _near_last_focus_count := -1
var _near_last_combat_sig := -1
var _near_last_canvas_origin := Vector2(INF, INF)
var _near_last_canvas_scale := Vector2.ZERO
var _near_last_viewport_size := Vector2.ZERO
var _near_short_circuit_skips := 0
var _near_eval_count := 0
var _focus_world: PackedVector2Array = PackedVector2Array()
var _focus_screen: PackedVector2Array = PackedVector2Array()
var _focus_near: PackedVector2Array = PackedVector2Array()
var _focus_half: PackedVector2Array = PackedVector2Array()
var _last_focus_world: PackedVector2Array = PackedVector2Array()
var _last_focus_half: PackedVector2Array = PackedVector2Array()
var _offscreen_focus_indices: PackedInt32Array = PackedInt32Array()
var _focus_count := 0
var _focus_combat_sig := 0
var _cached_host_id := 0
var _host_has_loading := false
var _host_has_transition := false
var _host_has_overlay := false
var _host_has_player := false
var _cached_player_id := 0
var _player_has_hp := false
var _enemy_script_caps: Dictionary = {}
## Shared by every region build so a rebuild never recompiles it.
static var ornament_shader: Shader
static var backdrop_fade_shader: Shader


class NearOccluder extends RefCounted:
    var node: Sprite2D
    var base_alpha := 1.0
    var parallax: Parallax2D
    var factor := 1.0
    var size := Vector2.ZERO
    var half := Vector2.ZERO


func configure(theme_id: String, chapter: Dictionary) -> void:
    name = "FlatMapArt"
    theme = theme_id
    region_id = String(chapter.get("id", ""))
    _near_layer = null
    _atmospheric_veil = null
    atmosphere_motes = null
    _near_occluders.clear()
    _near_update_accum = 0.0
    _near_has_snapshot = false
    _near_transitioning = false
    _near_last_motion_enabled = DECORATIVE_MOTION.enabled
    _near_last_focus_count = -1
    _near_last_combat_sig = -1
    _near_last_canvas_origin = Vector2(INF, INF)
    _near_last_canvas_scale = Vector2.ZERO
    _near_last_viewport_size = Vector2.ZERO
    _near_short_circuit_skips = 0
    _near_eval_count = 0
    var world: Dictionary = chapter.get("world", {})
    region_size = Vector2(float(world.get("width", 4096.0)), float(world.get("height", 720.0)))
    var file := FileAccess.open(ROOT + theme + "/manifest.json", FileAccess.READ)
    if file != null:
        var parsed = JSON.parse_string(file.get_as_text())
        if parsed is Dictionary:
            manifest = parsed
    ornament_materials.clear()
    _backdrop_layers.clear()
    for platform in chapter.get("platforms", []):
        platform_styles[String(platform.get("id", ""))] = platform.get("art", {})
    _background_layers()
    _room_landmarks(chapter)
    ARCHIVE_ATRIUM.attach_depth(self, chapter)
    atmosphere_motes = ATMOSPHERE_MOTES.new()
    atmosphere_motes.configure(theme, chapter)
    add_child(atmosphere_motes)
    SANCTUARY_DIORAMA.attach(self, theme, chapter, manifest)
    FOREGROUND_OCCLUDERS.attach(self, theme, chapter, manifest)


const SANCTUARY_DIORAMA := preload("res://scripts/world_sanctuary_diorama.gd")
const FOREGROUND_OCCLUDERS := preload("res://scripts/world_foreground_occluders.gd")
const BACKDROP_TINTS := {
    "moss_cavern": Color(0.86, 0.91, 0.91, 1.0),
    "rain_foundry": Color(0.86, 0.91, 0.94, 1.0),
    "salt_archive": Color(0.88, 0.86, 0.91, 1.0),
    "string_greenhouse": Color(0.80, 0.88, 0.84, 1.0),
    "obsidian_pilgrim": Color(0.88, 0.84, 0.91, 1.0),
    "silent_crown": Color(0.88, 0.90, 0.96, 1.0),
}
const AERIAL_SILHOUETTES := {
    "moss_cavern": Color(0.08, 0.18, 0.19, 1.0),
    "rain_foundry": Color(0.08, 0.16, 0.22, 1.0),
    "salt_archive": Color(0.18, 0.15, 0.23, 1.0),
    "string_greenhouse": Color(0.09, 0.19, 0.14, 1.0),
    "obsidian_pilgrim": Color(0.15, 0.11, 0.19, 1.0),
    "silent_crown": Color(0.11, 0.14, 0.22, 1.0),
}
## Semantic anchor class for all 36 decor_atlas.png slices (0=ceiling-hung, 1=grounded, 2=wall/mid).
const DECOR_ANCHOR_MODES := {
    "moss_cavern": [0, 1, 0, 1, 1, 0],
    "rain_foundry": [2, 0, 0, 1, 1, 0],
    "salt_archive": [1, 0, 1, 1, 1, 0],
    "string_greenhouse": [1, 0, 2, 1, 1, 0],
    "obsidian_pilgrim": [0, 1, 0, 1, 1, 0],
    "silent_crown": [0, 1, 0, 1, 1, 0],
}


## Layer-local rect a Parallax2D layer shows while the camera roams the whole
## region at one viewport size. Godot's Parallax2D offsets the layer by the
## unzoomed screen position (centre - viewport/2), so a view's left edge lands at
## scroll * (centre - viewport/2) + viewport/2 - view/2 in layer space (measured
## in the formal World; `parallax_layout` checks it against the engine).
static func parallax_window(region: Vector2, scroll: Vector2, viewport: Vector2) -> Rect2:
    var half := viewport / (2.0 * CAMERA_ZOOM)
    var low := CAMERA_LIMIT_MIN + half
    var high := (region + CAMERA_LIMIT_MAX_MARGIN - half).max(low)
    var shift := viewport * 0.5 - half
    var start := scroll * (low - viewport * 0.5) + shift
    var finish := scroll * (high - viewport * 0.5) + shift + half * 2.0
    return Rect2(start, finish - start)


## Union of parallax_window() over every supported viewport.
static func parallax_reach(region: Vector2, scroll: Vector2) -> Rect2:
    var reach := parallax_window(region, scroll, VIEWPORTS[0])
    for viewport in VIEWPORTS:
        reach = reach.merge(parallax_window(region, scroll, viewport))
    return reach


func ready_for_platforms() -> bool:
    return manifest.get("variants", []).size() == 12


func _texture(path: String) -> Texture2D:
    if texture_cache.has(path):
        return texture_cache[path] as Texture2D
    var texture: Texture2D
    if ResourceLoader.exists(path):
        texture = load(path) as Texture2D
    else:
        var image := Image.load_from_file(path)
        if image != null and not image.is_empty():
            texture = ImageTexture.create_from_image(image)
    texture_cache[path] = texture
    return texture


func _background_layers() -> void:
    var texture := _texture(ROOT + theme + "/background.png")
    if texture == null:
        return
    var layer := Parallax2D.new()
    layer.name = "PaintedBackdrop"
    layer.scroll_scale = Vector2(0.075, 0.06)
    layer.z_index = -116
    # Cover both horizontal and vertical parallax_reach within [1.0, 1.25] so no
    # viewport ever wraps across top/bottom UV borders or exposes dark seam lines.
    var reach := parallax_reach(region_size, layer.scroll_scale)
    var needed_x := ceilf(reach.size.x + 4.0) / float(texture.get_width())
    var needed_y := maxf(960.0, ceilf(reach.size.y + 20.0)) / float(texture.get_height())
    var scale_value := clampf(maxf(1.0, maxf(needed_x, needed_y)), 1.0, 1.25)
    var tile_size := Vector2(texture.get_size()) * scale_value
    var origin := reach.get_center() - tile_size * 0.5
    layer.repeat_size = Vector2(tile_size.x * 2, tile_size.y)
    layer.repeat_times = 3
    if backdrop_fade_shader == null:
        backdrop_fade_shader = Shader.new()
        backdrop_fade_shader.code = "shader_type canvas_item; uniform vec4 edge_color : source_color; uniform float tone_gamma = 1.18; uniform float tone_gain = 1.08; varying vec4 tint_color; void vertex() { tint_color = COLOR; } void fragment() { vec2 half_texel = TEXTURE_PIXEL_SIZE * 0.5; vec2 safe_uv = clamp(UV, half_texel, vec2(1.0) - half_texel); vec4 tex = texture(TEXTURE, safe_uv); vec3 rich = pow(max(tex.rgb, vec3(0.0)), vec3(tone_gamma)) * tone_gain; float fade = smoothstep(0.0, 0.018, safe_uv.y) * smoothstep(0.0, 0.018, 1.0 - safe_uv.y); COLOR = vec4(mix(edge_color.rgb, rich, fade), tex.a) * tint_color; }"
    var shader_material := ShaderMaterial.new()
    shader_material.shader = backdrop_fade_shader
    shader_material.set_shader_parameter("edge_color", Color(INKS.get(theme, "173c3f")))
    shader_material.set_shader_parameter("tone_gamma", 1.22 if theme == "string_greenhouse" else 1.15)
    shader_material.set_shader_parameter("tone_gain", 1.05 if theme == "string_greenhouse" else 1.10)
    var backdrop_tint: Color = BACKDROP_TINTS.get(theme, Color(0.86, 0.90, 0.92, 1.0))
    for i in range(2):
        var sprite := Sprite2D.new()
        sprite.texture = texture
        sprite.centered = false
        sprite.position = origin + Vector2(float(i) * tile_size.x, 0)
        sprite.scale = Vector2.ONE * scale_value
        sprite.flip_h = i == 1
        sprite.modulate = backdrop_tint
        sprite.material = shader_material
        layer.add_child(sprite)
    add_child(layer)
    _backdrop_layers.append(layer)
    for i in range(2):
        var ornaments := Parallax2D.new()
        ornaments.name = "FlatMiddleDistance" if i == 0 else "FlatNearEdges"
        ornaments.scroll_scale = Vector2(0.24, 0.20) if i == 0 else Vector2(0.55, 0.40)
        # The period now exceeds every view, so one copy on each side is enough.
        ornaments.repeat_times = 1
        ornaments.z_index = -109 if i == 0 else -101
        _scatter_ornaments(ornaments, i, 0.46 if i == 0 else 0.64)
        add_child(ornaments)
        _backdrop_layers.append(ornaments)
        if i == 1:
            _near_layer = ornaments
    var veil := Polygon2D.new()
    veil.name = "AtmosphericVeil"
    veil.polygon = PackedVector2Array([
        Vector2(-480, -320),
        Vector2(region_size.x + 480, -320),
        Vector2(region_size.x + 480, region_size.y + 320),
        Vector2(-480, region_size.y + 320),
    ])
    veil.color = Color(Color(INKS.get(theme, "173c3f")), float(VEIL_ALPHAS.get(theme, 0.13)))
    veil.z_index = -96
    add_child(veil)
    _atmospheric_veil = veil


## Change only the backdrop recipients. Terrain, silhouettes, hazards and
## gameplay objects keep their original material and brightness.
func set_opening_backdrop(active: bool) -> void:
    if active == _opening_backdrop or _backdrop_layers.size() != 3:
        return
    _opening_backdrop = active
    if _opening_tween != null and _opening_tween.is_valid():
        _opening_tween.kill()
    var targets := [Color(0.73, 0.82, 0.86), Color(0.90, 0.93, 0.96, 0.68),
        Color(0.80, 0.86, 0.89, 0.62)]
    _opening_tween = create_tween().set_parallel()
    for i in _backdrop_layers.size():
        _opening_tween.tween_property(_backdrop_layers[i], "modulate", targets[i] if active else Color.WHITE, 0.33)
    if is_instance_valid(_atmospheric_veil):
        _opening_tween.tween_property(_atmospheric_veil, "modulate:a", 0.0 if active else 1.0, 0.33)


func _decor_anchor_mode(theme_name: String, variant: int) -> int:
    var modes: Array = DECOR_ANCHOR_MODES.get(theme_name, [0, 1, 0, 1, 1, 0])
    if modes.is_empty():
        return 1
    return int(modes[posmod(variant, modes.size())])


## V03: one ornament per ORNAMENT_CELL, jittered deterministically by region and
## layer over a repeat period wider than everything the layer can show, while
## anchoring ceiling-hung pieces to the upper band and altars/bookcases to the base.
func _scatter_ornaments(layer: Parallax2D, layer_index: int, opacity: float) -> void:
    var reach := parallax_reach(region_size, layer.scroll_scale)
    var columns := int(ceil(reach.size.x / ORNAMENT_CELL.x)) + 1
    var rows := int(ceil(reach.size.y / ORNAMENT_CELL.y)) + 1
    layer.repeat_size = Vector2(columns, rows) * ORNAMENT_CELL
    var random := RandomNumberGenerator.new()
    random.seed = hash("%s|%s|%d" % [theme, region_id, layer_index])
    var count := maxi(manifest.get("decorations", []).size(), 1)
    var previous_row: Array = []
    for row in rows:
        var current_row: Array = []
        for column in columns:
            var variant := random.randi_range(0, count - 1)
            # Neighbouring cells never repeat the same ornament side by side or stacked.
            for attempt in 4:
                if count < 3 or (variant != (current_row[column - 1] if column > 0 else -1) and variant != (previous_row[column] if row > 0 else -1)):
                    break
                variant = random.randi_range(0, count - 1)
            current_row.append(variant)
            var size_value := Vector2(random.randf_range(240, 320), random.randf_range(350, 460))
            var art := ornament(size_value, variant)
            var drawn_size := size_value
            # ornament() ties the flip to the seed's parity; choose it independently.
            if art is Sprite2D:
                art.flip_h = random.randi_range(0, 1) == 1
                drawn_size = art.region_rect.size * art.scale
            var free := (ORNAMENT_CELL - drawn_size).max(Vector2.ZERO)
            var x_pad := minf(4.0, free.x * 0.5)
            var y_pad := minf(4.0, free.y * 0.5)
            var x_off := lerpf(x_pad, maxf(x_pad, free.x - x_pad), random.randf())
            var y_roll := random.randf()
            var mode := _decor_anchor_mode(theme, variant)
            var y_off := y_pad
            if mode == 0:
                y_off = lerpf(y_pad, minf(maxf(y_pad, 28.0), maxf(y_pad, free.y - y_pad)), y_roll)
            elif mode == 2:
                y_off = lerpf(maxf(y_pad, free.y * 0.18), maxf(y_pad, minf(free.y - y_pad, free.y * 0.56)), y_roll)
            else:
                y_off = lerpf(maxf(y_pad, free.y - minf(28.0, free.y * 0.5)), maxf(y_pad, free.y - y_pad), y_roll)
            art.position = reach.position + Vector2(column, row) * ORNAMENT_CELL + Vector2(x_off, y_off)
            art.modulate = Color(0.88, 0.91, 0.95, opacity) if layer_index == 0 else Color(0.92, 0.94, 0.97, opacity)
            layer.add_child(art)
            if layer_index == 1:
                _register_near_occluder(art, opacity, layer)
        previous_row = current_row


func ornament(size_value: Vector2, seed_number: int) -> Node2D:
    var decorations: Array = manifest.get("decorations", [])
    if decorations.is_empty():
        return Node2D.new()
    var index := posmod(seed_number, decorations.size())
    var region: Array = decorations[index].get("region", [])
    var texture := _texture(ROOT + theme + "/decor_atlas.png")
    if texture == null or region.size() != 4:
        return Node2D.new()
    var sprite := Sprite2D.new()
    sprite.texture = texture
    sprite.centered = false
    sprite.region_enabled = true
    sprite.region_filter_clip_enabled = true
    sprite.region_rect = Rect2(region[0], region[1], region[2], region[3])
    sprite.scale = Vector2.ONE * minf(size_value.x / float(region[2]), size_value.y / float(region[3]))
    sprite.flip_h = posmod(seed_number, 2) == 1
    sprite.material = _ornament_feather(index, texture, sprite.region_rect)
    sprite.set_meta("decoration_variant", index)
    return sprite


## Clamp UV strictly inside region_uv with minimal border soften (eliminating hard
## rectangular crop boxes) and grade mid/near ornaments into cohesive aerial depth.
func _ornament_feather(index: int, texture: Texture2D, region: Rect2) -> ShaderMaterial:
    if ornament_materials.has(index):
        return ornament_materials[index]
    if ornament_shader == null:
        ornament_shader = Shader.new()
        ornament_shader.code = "shader_type canvas_item; uniform vec4 region_uv; uniform vec4 aerial_tint : source_color = vec4(0.10, 0.16, 0.20, 1.0); uniform float aerial_mix = 0.48; uniform float feather = 0.018; varying vec4 tint_color; void vertex() { tint_color = COLOR; } void fragment() { vec2 half_texel = TEXTURE_PIXEL_SIZE * 0.5; vec2 safe_uv = clamp(UV, region_uv.xy + half_texel, region_uv.zw - half_texel); vec2 t = clamp((safe_uv - region_uv.xy) / max(region_uv.zw - region_uv.xy, vec2(0.0001)), vec2(0.0), vec2(1.0)); vec2 edge = min(t, 1.0 - t); vec4 tex = texture(TEXTURE, safe_uv); float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114)); vec3 silhouette = mix(tex.rgb * 0.86, aerial_tint.rgb * mix(0.65, 1.45, luma), aerial_mix); COLOR = vec4(silhouette, tex.a) * tint_color; COLOR.a *= smoothstep(0.0, feather, edge.x) * smoothstep(0.0, feather, edge.y); }"
    var material := ShaderMaterial.new()
    material.shader = ornament_shader
    var size := Vector2(texture.get_size())
    material.set_shader_parameter("region_uv", Vector4(region.position.x / size.x, region.position.y / size.y, region.end.x / size.x, region.end.y / size.y))
    material.set_shader_parameter("aerial_tint", AERIAL_SILHOUETTES.get(theme, Color(0.08, 0.18, 0.19, 1.0)))
    material.set_shader_parameter("aerial_mix", 0.46)
    ornament_materials[index] = material
    return material


func _room_landmarks(chapter: Dictionary) -> void:
    for room in chapter.get("map_rooms", []):
        var data: Dictionary = room.get("landmark_art", {})
        if data.is_empty():
            continue
        var point: Array = data.get("position", [0, 0])
        var dimensions: Array = data.get("size", [250, 360])
        var variant := int(data.get("variant", String(room.get("id", "")).hash()))
        var art := ornament(Vector2(dimensions[0], dimensions[1]), variant)
        art.name = "Landmark_" + String(room.get("id", ""))
        art.position = Vector2(point[0], point[1])
        var base_alpha := clampf(float(data.get("opacity", 0.56)), 0.0, 1.0)
        art.modulate = Color(0.92, 0.94, 0.97, base_alpha)
        art.z_index = -84
        var motif := String(data.get("motif", ""))
        if not motif.is_empty():
            art.set_meta("landmark_motif", motif)
        add_child(art)
        _register_near_occluder(art, base_alpha, null)


func add_environment_ornament(data: Dictionary) -> void:
    var block_id := String(data.get("id", ""))
    if block_id.contains("back_wall"):
        return
    var rect: Array = data.get("rect", [])
    if rect.size() < 4:
        return
    var dimensions := Vector2(minf(float(rect[2]), 840), minf(float(rect[3]), 1100))
    var art := ornament(dimensions, int(block_id.hash()))
    art.name = block_id
    art.position = Vector2(rect[0], rect[1]) + (Vector2(rect[2], rect[3]) - dimensions) * 0.5
    art.z_index = -110
    art.modulate = Color(0.88, 0.91, 0.95, 0.42)
    add_child(art)


func _process(delta: float) -> void:
    if _near_occluders.is_empty():
        return
    if not is_finite(delta) or delta <= 0.0:
        return
    _near_update_accum += minf(delta, 0.1)
    if _near_update_accum + 0.00001 < NEAR_UPDATE_INTERVAL:
        return
    var step := _near_update_accum
    _near_update_accum = 0.0
    update_near_occlusion(step)


func _register_near_occluder(art: Node2D, base_alpha: float, parallax: Parallax2D) -> void:
    if not (art is Sprite2D):
        return
    var sprite := art as Sprite2D
    sprite.set_meta("near_fade_base_alpha", base_alpha)
    sprite.set_meta("near_fade_factor", 1.0)
    var entry := NearOccluder.new()
    entry.node = sprite
    entry.base_alpha = base_alpha
    entry.parallax = parallax
    entry.factor = 1.0
    entry.size = sprite.region_rect.size * sprite.scale
    entry.half = entry.size * 0.5
    _near_occluders.append(entry)


func update_near_occlusion(delta: float) -> void:
    if _near_occluders.is_empty() or not is_inside_tree() or not is_visible_in_tree():
        return
    var host := LEVEL_HOST.of(self)
    if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
        return
    if _host_pauses_near_occlusion(host):
        return
    var motion_enabled := DECORATIVE_MOTION.enabled
    if motion_enabled and (not is_finite(delta) or delta <= 0.0):
        return
    if not is_finite(delta) or delta < 0.0:
        return
    var step := minf(delta, 0.1)
    _collect_occlusion_foci(host)
    var vp := get_viewport()
    var screen_rect := get_viewport_rect()
    var viewport_size := screen_rect.size
    var canvas_xform := vp.get_canvas_transform() if vp != null else Transform2D.IDENTITY
    var canvas_origin := canvas_xform.origin
    var canvas_scale := canvas_xform.get_scale()
    if _can_short_circuit_occlusion(motion_enabled, canvas_origin, canvas_scale, viewport_size):
        _near_short_circuit_skips += 1
        return
    _near_eval_count += 1
    var has_world_view := vp != null and viewport_size.x > 0.0 and viewport_size.y > 0.0 and absf(canvas_xform.determinant()) > 0.0001
    var world_view_rect := Rect2()
    if has_world_view:
        var inv_canvas := canvas_xform.affine_inverse()
        var w_tl := inv_canvas * screen_rect.position
        var w_tr := inv_canvas * Vector2(screen_rect.end.x, screen_rect.position.y)
        var w_bl := inv_canvas * Vector2(screen_rect.position.x, screen_rect.end.y)
        var w_br := inv_canvas * screen_rect.end
        world_view_rect = Rect2(w_tl, Vector2.ZERO).expand(w_tr).expand(w_bl).expand(w_br).grow(NEAR_VIEWPORT_MARGIN)
    _offscreen_focus_indices.clear()
    if has_world_view:
        for fi in _focus_count:
            var f_half := _focus_half[fi]
            var f_world := _focus_world[fi]
            var f_rect := Rect2(f_world - f_half, f_half * 2.0).grow(NEAR_FADE_RADIUS)
            if not world_view_rect.encloses(f_rect):
                _offscreen_focus_indices.append(fi)
    var has_near_xform := false
    var to_near_layer := Transform2D.IDENTITY
    var near_period := Vector2.ZERO
    var near_view_center := Vector2.ZERO
    var near_view_half := Vector2.ZERO
    if is_instance_valid(_near_layer) and _near_layer.get_child_count() > 0:
        var first := _near_layer.get_child(0) as Node2D
        if is_instance_valid(first):
            var layer_xform: Transform2D = first.get_global_transform_with_canvas() * first.transform.affine_inverse()
            if absf(layer_xform.determinant()) > 0.0001:
                has_near_xform = true
                to_near_layer = layer_xform.affine_inverse()
                near_period = _near_layer.repeat_size
                var n_tl := to_near_layer * screen_rect.position
                var n_tr := to_near_layer * Vector2(screen_rect.end.x, screen_rect.position.y)
                var n_bl := to_near_layer * Vector2(screen_rect.position.x, screen_rect.end.y)
                var n_br := to_near_layer * screen_rect.end
                var near_view_rect := Rect2(n_tl, Vector2.ZERO).expand(n_tr).expand(n_bl).expand(n_br).grow(NEAR_VIEWPORT_MARGIN)
                near_view_center = near_view_rect.get_center()
                near_view_half = near_view_rect.size * 0.5
    if has_near_xform:
        if _focus_near.size() < _focus_count:
            _focus_near.resize(_focus_count)
        for fi in _focus_count:
            _focus_near[fi] = to_near_layer * _focus_screen[fi]
    var any_transitioning := false
    var has_offscreen_foci := not _offscreen_focus_indices.is_empty()
    for entry in _near_occluders:
        var node := entry.node
        if not is_instance_valid(node):
            continue
        var art_half := entry.half
        var current_factor := entry.factor
        var min_dist := INF
        if entry.parallax != null:
            if not has_near_xform:
                continue
            var center := node.position + art_half
            var diff_view := near_view_center - center
            if near_period.x > 0.0:
                diff_view.x = fposmod(diff_view.x + near_period.x * 0.5, near_period.x) - near_period.x * 0.5
            if near_period.y > 0.0:
                diff_view.y = fposmod(diff_view.y + near_period.y * 0.5, near_period.y) - near_period.y * 0.5
            var in_view := absf(diff_view.x) <= near_view_half.x + art_half.x and absf(diff_view.y) <= near_view_half.y + art_half.y
            if in_view:
                for fi in _focus_count:
                    var diff := _focus_near[fi] - center
                    if near_period.x > 0.0:
                        diff.x = fposmod(diff.x + near_period.x * 0.5, near_period.x) - near_period.x * 0.5
                    if near_period.y > 0.0:
                        diff.y = fposmod(diff.y + near_period.y * 0.5, near_period.y) - near_period.y * 0.5
                    var half_sum := art_half + _focus_half[fi]
                    var dx := maxf(absf(diff.x) - half_sum.x, 0.0)
                    var dy := maxf(absf(diff.y) - half_sum.y, 0.0)
                    var dist := sqrt(dx * dx + dy * dy)
                    if dist < min_dist:
                        min_dist = dist
            elif has_offscreen_foci:
                for idx in _offscreen_focus_indices:
                    var diff := _focus_near[idx] - center
                    if near_period.x > 0.0:
                        diff.x = fposmod(diff.x + near_period.x * 0.5, near_period.x) - near_period.x * 0.5
                    if near_period.y > 0.0:
                        diff.y = fposmod(diff.y + near_period.y * 0.5, near_period.y) - near_period.y * 0.5
                    var half_sum := art_half + _focus_half[idx]
                    var dx := maxf(absf(diff.x) - half_sum.x, 0.0)
                    var dy := maxf(absf(diff.y) - half_sum.y, 0.0)
                    var dist := sqrt(dx * dx + dy * dy)
                    if dist < min_dist:
                        min_dist = dist
            elif is_equal_approx(current_factor, 1.0):
                continue
        else:
            var gpos := node.global_position
            var in_view := not has_world_view or world_view_rect.intersects(Rect2(gpos, entry.size))
            var center := gpos + art_half
            if in_view:
                for fi in _focus_count:
                    var diff := _focus_world[fi] - center
                    var half_sum := art_half + _focus_half[fi]
                    var dx := maxf(absf(diff.x) - half_sum.x, 0.0)
                    var dy := maxf(absf(diff.y) - half_sum.y, 0.0)
                    var dist := sqrt(dx * dx + dy * dy)
                    if dist < min_dist:
                        min_dist = dist
            elif has_offscreen_foci:
                for idx in _offscreen_focus_indices:
                    var diff := _focus_world[idx] - center
                    var half_sum := art_half + _focus_half[idx]
                    var dx := maxf(absf(diff.x) - half_sum.x, 0.0)
                    var dy := maxf(absf(diff.y) - half_sum.y, 0.0)
                    var dist := sqrt(dx * dx + dy * dy)
                    if dist < min_dist:
                        min_dist = dist
            elif is_equal_approx(current_factor, 1.0):
                continue
        var target_factor := 1.0
        var next_factor := 1.0
        if motion_enabled:
            var weight := 0.0 if min_dist >= NEAR_FADE_RADIUS else 1.0 - smoothstep(0.0, NEAR_FADE_RADIUS, min_dist)
            target_factor = lerpf(1.0, NEAR_OCCLUDED_SCALE, weight)
            var speed := NEAR_FADE_OUT_SPEED if target_factor < current_factor else NEAR_FADE_IN_SPEED
            next_factor = move_toward(current_factor, target_factor, step * speed)
            if not is_equal_approx(next_factor, target_factor):
                any_transitioning = true
        else:
            # Reduced motion removes smooth fade transitions while preserving
            # full authored opacity on distant landmarks; only direct focal
            # overlap takes an immediate static clarity reduction.
            target_factor = NEAR_REDUCED_MOTION_SCALE if min_dist <= 0.0 else 1.0
            next_factor = target_factor
        var next_alpha := entry.base_alpha * next_factor
        if not is_equal_approx(next_factor, current_factor) or not is_equal_approx(node.modulate.a, next_alpha):
            entry.factor = next_factor
            node.modulate.a = next_alpha
            node.set_meta("near_fade_factor", next_factor)
    _record_occlusion_snapshot(motion_enabled, any_transitioning, canvas_origin, canvas_scale, viewport_size)


func _can_short_circuit_occlusion(motion_enabled: bool, canvas_origin: Vector2, canvas_scale: Vector2, viewport_size: Vector2) -> bool:
    if not _near_has_snapshot or _near_transitioning:
        return false
    if motion_enabled != _near_last_motion_enabled:
        return false
    if _focus_count != _near_last_focus_count or _focus_combat_sig != _near_last_combat_sig:
        return false
    if canvas_origin.distance_squared_to(_near_last_canvas_origin) > NEAR_FOCUS_MOVE_EPSILON_SQ:
        return false
    if not canvas_scale.is_equal_approx(_near_last_canvas_scale) or not viewport_size.is_equal_approx(_near_last_viewport_size):
        return false
    for i in _focus_count:
        if _focus_world[i].distance_squared_to(_last_focus_world[i]) > NEAR_FOCUS_MOVE_EPSILON_SQ:
            return false
        if not _focus_half[i].is_equal_approx(_last_focus_half[i]):
            return false
    return true


func _record_occlusion_snapshot(motion_enabled: bool, any_transitioning: bool, canvas_origin: Vector2, canvas_scale: Vector2, viewport_size: Vector2) -> void:
    _near_has_snapshot = true
    _near_transitioning = any_transitioning
    _near_last_motion_enabled = motion_enabled
    _near_last_focus_count = _focus_count
    _near_last_combat_sig = _focus_combat_sig
    _near_last_canvas_origin = canvas_origin
    _near_last_canvas_scale = canvas_scale
    _near_last_viewport_size = viewport_size
    if _last_focus_world.size() < _focus_count:
        _last_focus_world.resize(_focus_count)
        _last_focus_half.resize(_focus_count)
    for i in _focus_count:
        _last_focus_world[i] = _focus_world[i]
        _last_focus_half[i] = _focus_half[i]


func _host_pauses_near_occlusion(host: Node) -> bool:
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
        var player: Variant = h.player
        if is_instance_valid(player):
            var pid: int = player.get_instance_id()
            if _cached_player_id != pid:
                _cached_player_id = pid
                _player_has_hp = &"hp" in player
            if _player_has_hp:
                var hp: Variant = player.hp
                if (hp is int or hp is float) and float(hp) <= 0.0:
                    return true
    return false


func _enemy_caps(enemy: Node) -> int:
    var scr: Variant = enemy.get_script()
    var key: int = scr.get_instance_id() if scr is Script else 0
    if _enemy_script_caps.has(key):
        return int(_enemy_script_caps[key])
    var mask := 0
    if scr is Script:
        if &"dying" in enemy:
            mask |= ENEMY_CAP_DYING
        if &"state" in enemy:
            mask |= ENEMY_CAP_STATE
        if &"is_boss" in enemy:
            mask |= ENEMY_CAP_IS_BOSS
        if &"engage_announced" in enemy:
            mask |= ENEMY_CAP_ENGAGE
        if &"last_ai_decision" in enemy:
            mask |= ENEMY_CAP_DECISION
    _enemy_script_caps[key] = mask
    return mask


func _push_focus(world_pos: Vector2, screen_pos: Vector2, half_size: Vector2) -> void:
    var idx := _focus_count
    if idx >= _focus_world.size():
        var next_cap := maxi(4, _focus_world.size() * 2)
        _focus_world.resize(next_cap)
        _focus_screen.resize(next_cap)
        _focus_half.resize(next_cap)
    _focus_world[idx] = world_pos
    _focus_screen[idx] = screen_pos
    _focus_half[idx] = half_size
    _focus_count = idx + 1


func _collect_occlusion_foci(host: Node) -> void:
    _focus_count = 0
    _focus_combat_sig = 0
    if is_instance_valid(host) and _host_has_player:
        var h: Variant = host
        var player: Variant = h.player
        if player is Node2D and is_instance_valid(player) and player.is_visible_in_tree():
            var p_node := player as Node2D
            _push_focus(
                p_node.global_position + PLAYER_OCCLUSION_OFFSET,
                p_node.get_global_transform_with_canvas() * PLAYER_OCCLUSION_OFFSET,
                PLAYER_OCCLUSION_HALF
            )
    var tree := get_tree()
    if tree == null:
        return
    var has_host := is_instance_valid(host)
    for enemy in tree.get_nodes_in_group("enemy"):
        if not (enemy is Node2D):
            continue
        var e_node := enemy as Node2D
        if not is_instance_valid(e_node) or e_node.is_queued_for_deletion() or not e_node.visible:
            continue
        if has_host and not LEVEL_HOST.owns(host, e_node):
            continue
        if e_node.has_meta("world_residency_active") and not bool(e_node.get_meta("world_residency_active", true)):
            continue
        var caps := _enemy_caps(e_node)
        var e: Variant = e_node
        if (caps & ENEMY_CAP_DYING) != 0 and bool(e.dying):
            continue
        var state_name := String(e.state) if (caps & ENEMY_CAP_STATE) != 0 else ""
        var is_boss := (caps & ENEMY_CAP_IS_BOSS) != 0 and bool(e.is_boss)
        var active := is_boss or ENEMY_ACTIVE_STATES.has(state_name)
        if not active and (caps & ENEMY_CAP_ENGAGE) != 0 and bool(e.engage_announced):
            var decision := String(e.last_ai_decision) if (caps & ENEMY_CAP_DECISION) != 0 else ""
            active = not ENEMY_CALM_DECISIONS.has(decision)
        if not active:
            continue
        var windup := ENEMY_WINDUP_STATES.has(state_name)
        var windup_pad := 24.0 if windup else 0.0
        var half := (Vector2(68.0, 76.0) if is_boss else Vector2(42.0, 48.0)) + Vector2(windup_pad, windup_pad * 0.75)
        _push_focus(
            e_node.global_position,
            e_node.get_global_transform_with_canvas().origin,
            half
        )
        _focus_combat_sig = _focus_combat_sig * 31 + e_node.get_instance_id() * 2 + (1 if windup else 0)


static func is_one_way_platform(parent: Node) -> bool:
    if parent == null:
        return false
    for child in parent.get_children():
        if child is CollisionShape2D and not child.disabled and child.one_way_collision:
            return true
        if child is CollisionPolygon2D and not child.disabled and child.one_way_collision:
            return true
    return false


static func one_way_dialect_for(material_name: String) -> String:
    var lower := material_name.strip_edges().to_lower()
    for token in ["vine", "branch", "root", "wood", "timber", "bough", "canopy"]:
        if lower.contains(token):
            return ONE_WAY_DIALECT_ORGANIC
    return ONE_WAY_DIALECT_TRUSS


func add_platform_visual(parent: Node2D, dimensions: Vector2, material_name: String) -> bool:
    if not ready_for_platforms():
        return false
    var variants: Array = manifest.get("variants", [])
    var style: Dictionary = platform_styles.get(String(parent.name), {})
    # Legacy per-tile variants mixed soil, masonry and roots inside one step.
    # Select the complete platform by material, with an explicit whole-object override.
    var choice := platform_choice(theme, String(parent.name), material_name, style)
    var family_variant := int(choice.family)
    var index := posmod(int(choice.variant), variants.size())
    var variant: Dictionary = variants[index]
    var texture := _texture(ROOT + theme + "/platform_atlas.png")
    var region: Array = variant.get("region", [])
    if texture == null or region.size() != 4:
        return false
    var one_way := is_one_way_platform(parent)
    var source := Rect2(region[0], region[1], region[2], region[3])
    var top_offset := float(variant.get("walk_y", 0))
    var draw_source := source
    var y_scale := clampf((dimensions.y + 30) / maxf(source.size.y - top_offset, 1), 0.40, 0.90)
    var sprite_alpha := 1.0
    if one_way:
        # Keep only the slim walkable deck strip so one-way ledges never look
        # like thick solid slabs hanging beneath the collision box.
        var deck_depth := maxf(dimensions.y * 1.6, 40.0)
        draw_source = Rect2(source.position, Vector2(source.size.x, minf(source.size.y, top_offset + deck_depth)))
        y_scale = clampf(minf(dimensions.y * 0.56, 13.0) / maxf(draw_source.size.y - top_offset, 1.0), 0.22, 0.42)
        sprite_alpha = 0.86
    var top := -dimensions.y * 0.5
    var flip := bool(choice.flip)
    parent.set_meta("platform_art_variant", index)
    parent.set_meta("platform_art_flip", flip)
    parent.set_meta("platform_art_asset", ROOT + theme + "/platform_atlas.png")
    parent.set_meta("platform_art_body_variants", [index])
    parent.set_meta("platform_one_way_visual", one_way)
    if dimensions.x <= draw_source.size.x:
        _slice(parent, "Material", texture, draw_source, Vector2(-dimensions.x * 0.5, top - top_offset * y_scale), Vector2(dimensions.x / draw_source.size.x, y_scale), flip, sprite_alpha)
    else:
        var cap_width := minf(90, draw_source.size.x * 0.22)
        var left_rect := Rect2(draw_source.position, Vector2(cap_width, draw_source.size.y))
        var right_rect := Rect2(draw_source.position + Vector2(draw_source.size.x - cap_width, 0), Vector2(cap_width, draw_source.size.y))
        _slice(parent, "Material", texture, right_rect if flip else left_rect, Vector2(-dimensions.x * 0.5, top - top_offset * y_scale), Vector2(1, y_scale), flip, sprite_alpha)
        var cursor := -dimensions.x * 0.5 + cap_width
        var segment := 0
        var body_variants: Array = [index]
        while cursor < dimensions.x * 0.5 - cap_width:
            var middle_variant: Dictionary = variants[posmod(int(body_variants[segment % body_variants.size()]), variants.size())]
            var r: Array = middle_variant.get("region", region)
            var middle_source := Rect2(r[0], r[1], r[2], r[3])
            var middle_cap := minf(90, middle_source.size.x * 0.22)
            var body_width := middle_source.size.x - middle_cap * 2
            var body_top := float(middle_variant.get("walk_y", 0))
            var middle_draw_height := middle_source.size.y
            var body_scale := clampf((dimensions.y + 30) / maxf(middle_source.size.y - body_top, 1), 0.40, 0.90)
            if one_way:
                var body_depth := maxf(dimensions.y * 1.6, 40.0)
                middle_draw_height = minf(middle_source.size.y, body_top + body_depth)
                body_scale = clampf(minf(dimensions.y * 0.56, 13.0) / maxf(middle_draw_height - body_top, 1.0), 0.22, 0.42)
            var draw_width := minf(body_width, dimensions.x * 0.5 - cap_width - cursor)
            _slice(parent, "PlatformBody%02d" % segment, texture, Rect2(middle_source.position + Vector2(middle_cap, 0), Vector2(body_width, middle_draw_height)), Vector2(cursor, top - body_top * body_scale), Vector2(draw_width / body_width, body_scale), flip, sprite_alpha)
            cursor += draw_width
            segment += 1
        _slice(parent, "PlatformRightCap", texture, left_rect if flip else right_rect, Vector2(dimensions.x * 0.5 - cap_width, top - top_offset * y_scale), Vector2(1, y_scale), flip, sprite_alpha)
    if not one_way and (dimensions.y > 140 or material_name.contains("wall") or material_name.contains("gate")):
        var half := dimensions * 0.5
        var fill := ROCK.face(parent,PackedVector2Array([Vector2(-half.x,-half.y+14),Vector2(half.x,-half.y+14),Vector2(half.x,half.y),Vector2(-half.x,half.y)]),theme)
        fill.z_index = -5
    OBSIDIAN_SWITCHBACK.attach_tread(parent, region_id, dimensions)
    if not one_way and family_variant == 2 and not material_name.contains("gate") and not material_name.contains("wall"):
        var half := dimensions*0.5
        var body := ROCK.face(parent,PackedVector2Array([Vector2(-half.x,-half.y+minf(12,half.y)),Vector2(half.x,-half.y+minf(12,half.y)),Vector2(half.x,half.y-minf(12,half.y)),Vector2(-half.x,half.y-minf(12,half.y))]),theme)
        body.z_index = -2
        for ceiling in [false,true]:
            var y := half.y if ceiling else -half.y
            var rim := ROCK.surface_rim(parent,Vector2(-half.x,y),Vector2(half.x,y),theme,ceiling,minf(half.y,96))
            rim.z_index = -1
    var edge := Line2D.new()
    edge.name = "WalkableEdge"
    edge.points = PackedVector2Array([Vector2(-dimensions.x * 0.5, top), Vector2(dimensions.x * 0.5, top)])
    edge.width = 2.4 if one_way else 1.5
    edge.default_color = Color(ONE_WAY_RIMS.get(theme, ACCENTS.get(theme, "8eab79")), 0.94) if one_way else Color(ACCENTS.get(theme, "8eab79"), 0.65)
    edge.antialiased = true
    edge.z_index = -1 if one_way else -2
    parent.add_child(edge)
    if one_way:
        var dialect := one_way_dialect_for(material_name)
        var grammar := OneWayLedgeGrammar.new()
        grammar.name = "OneWayLedgeGrammar"
        grammar.dimensions = dimensions
        grammar.theme_id = theme
        grammar.material_name = material_name
        grammar.dialect = dialect
        grammar.z_index = -2
        parent.add_child(grammar)
        parent.set_meta("platform_one_way_dialect", dialect)
    ARCHIVE_ATRIUM.attach_tread(parent, region_id, dimensions)
    return true


## One whole slice and one orientation per platform, stable across rebuilds
## (streaming residency recreates platforms by id). An explicit material_* style
## wins; otherwise ordinary ledges pick from the theme family by id and keep the
## authored whole-platform flip_h when the level data has one. Other families
## stay unflipped unless material_flip_h says otherwise.
static func platform_choice(theme_id: String, platform_id: String, material_name: String, style: Dictionary = {}) -> Dictionary:
    var family := material_variant_for(material_name)
    var variant := family
    if style.has("material_variant"):
        variant = int(style.material_variant)
    elif family == 2:
        var options: Array = LEDGE_FAMILIES.get(theme_id, [2])
        variant = int(options[posmod((platform_id + "|slice").hash(), options.size())])
    var flip := false
    if style.get("material_flip_h") is bool:
        flip = style.material_flip_h
    elif family == 2:
        # Bridges, sluices and boss floors keep their single unflipped art;
        # only ordinary ledges take the authored flip_h or an id-derived one.
        flip = style.flip_h if style.get("flip_h") is bool else posmod((platform_id + "|flip").hash(), 2) == 1
    return {"family": family, "variant": variant, "flip": flip}


static func material_variant_for(material_name: String) -> int:
    if material_name.contains("boss"):
        return 11
    if material_name.contains("bronze") or material_name.contains("sluice"):
        return 7
    if material_name.contains("bridge"):
        return 6
    return 2


func _slice(parent: Node2D, node_name: String, texture: Texture2D, region: Rect2, offset: Vector2, dimensions: Vector2, flip: bool, alpha: float = 1.0) -> void:
    var sprite := Sprite2D.new()
    sprite.name = node_name
    sprite.texture = texture
    sprite.centered = false
    sprite.region_enabled = true
    sprite.region_filter_clip_enabled = true
    sprite.region_rect = region
    sprite.position = offset
    sprite.scale = dimensions
    sprite.flip_h = flip
    sprite.modulate.a = alpha
    sprite.z_index = -3
    sprite.set_meta("original_map_asset", ROOT + theme + "/platform_atlas.png")
    parent.add_child(sprite)


## A3 visual grammar for one-way pass-through ledges: crisp contact shadow
## beneath the single WalkableEdge top rim plus material-aware openwork
## underside (industrial cantilevered V-truss for stone/metal shelves; light
## translucent organic ribs for vine/branch canopies so TreeCrownBranchFlex
## never collides with heavy steel trusses).
class OneWayLedgeGrammar extends Node2D:
    var dimensions := Vector2.ZERO
    var theme_id := "moss_cavern"
    var material_name := ""
    var dialect := ONE_WAY_DIALECT_TRUSS

    func resolved_dialect() -> String:
        if not dialect.is_empty():
            return dialect
        var lower := material_name.strip_edges().to_lower()
        for token in ["vine", "branch", "root", "wood", "timber", "bough", "canopy"]:
            if lower.contains(token):
                return ONE_WAY_DIALECT_ORGANIC
        return ONE_WAY_DIALECT_TRUSS

    func uses_industrial_truss() -> bool:
        return resolved_dialect() == ONE_WAY_DIALECT_TRUSS

    ## WalkableEdge (at y = top, z = -1) is the sole walkable top highlight;
    ## OneWayLedgeGrammar never draws a duplicate top rim line.
    func draws_top_rim() -> bool:
        return false

    func underside_depth() -> float:
        if dimensions.y <= 2.0:
            return 0.0
        if not uses_industrial_truss():
            return minf(7.2, dimensions.y - 4.0) + 1.4
        return minf(14.5, dimensions.y - 2.0)

    func _draw() -> void:
        if dimensions.x <= 4.0 or dimensions.y <= 2.0:
            return
        var half := dimensions * 0.5
        var left := -half.x
        var right := half.x
        var top := -half.y
        var bottom := half.y
        var ink := Color(INKS.get(theme_id, "173c3f"), 0.92).darkened(0.45)
        var rim := Color(ONE_WAY_RIMS.get(theme_id, "c7dc9f"), 0.95)
        var bracket := Color(ONE_WAY_BRACKETS.get(theme_id, "6b7e57"), 0.90)
        var cap_span := minf(12.0, half.x * 0.42)
        if not uses_industrial_truss():
            _draw_organic_underside(left, right, top, bottom, half, ink, rim, bracket, cap_span)
            return
        _draw_truss_underside(left, right, top, bottom, half, ink, rim, bracket, cap_span)

    func _draw_organic_underside(left: float, right: float, top: float, bottom: float, half: Vector2, ink: Color, rim: Color, bracket: Color, cap_span: float) -> void:
        var deck_bottom := minf(top + 7.2, bottom - 4.0)
        var tip_bottom := deck_bottom + 1.4
        # Soft contact shadow right below WalkableEdge (no duplicate bright top line).
        draw_line(Vector2(left + 2.0, top + 2.2), Vector2(right - 2.0, top + 2.2), Color(ink, 0.58), 2.0, true)
        # Lightweight translucent dappled-light underside ribs; stays strictly
        # above TreeCrownBranchFlex's hanging vine arc (y_base ~ top + 12.1).
        var span_left := left + cap_span
        var span_right := right - cap_span
        if span_right - span_left >= 12.0:
            var dash := 11.0
            var gap := 10.0
            var cursor := span_left + 1.5
            while cursor < span_right - 1.5:
                var seg_end := minf(cursor + dash, span_right - 1.5)
                draw_line(Vector2(cursor, deck_bottom), Vector2(seg_end, deck_bottom), Color(ink, 0.44), 1.6, true)
                draw_line(Vector2(cursor + 1.0, deck_bottom - 0.7), Vector2(seg_end - 1.0, deck_bottom - 0.7), Color(rim, 0.36), 1.0, true)
                cursor += dash + gap
            var vein_count := maxi(2, int(floor((span_right - span_left) / 34.0)))
            var vein_step := (span_right - span_left) / float(vein_count)
            for i in vein_count:
                var x0 := span_left + (float(i) + 0.35) * vein_step
                var x1 := minf(x0 + 7.0, span_right - 1.0)
                draw_line(Vector2(x0, top + 3.0), Vector2(x1, deck_bottom - 0.4), Color(bracket, 0.42), 1.1, true)
        # Compact tapered vine end-tips (no angular steel brackets or rivets).
        for side: float in [-1.0, 1.0]:
            var outer: float = side * half.x
            var inner: float = outer - side * cap_span
            var mid_x: float = outer - side * (cap_span * 0.55)
            draw_polyline(PackedVector2Array([
                Vector2(outer - side * 1.0, top + 1.8),
                Vector2(mid_x, tip_bottom),
                Vector2(inner, deck_bottom - 0.5),
            ]), Color(ink, 0.62), 2.0, true)
            draw_polyline(PackedVector2Array([
                Vector2(outer - side * 1.5, top + 1.6),
                Vector2(mid_x, tip_bottom - 0.8),
                Vector2(inner, deck_bottom - 1.0),
            ]), Color(bracket, 0.68), 1.2, true)

    func _draw_truss_underside(left: float, right: float, top: float, bottom: float, half: Vector2, ink: Color, rim: Color, bracket: Color, cap_span: float) -> void:
        var deck_bottom := minf(top + 8.5, bottom - 4.0)
        var rail_y := minf(top + 14.5, bottom - 2.0)
        var strut := Color(ONE_WAY_RIMS.get(theme_id, "c7dc9f"), 0.52)
        # Crisp dark contact shadow directly under WalkableEdge (no duplicate top rim).
        draw_line(Vector2(left + 1.0, top + 2.5), Vector2(right - 1.0, top + 2.5), ink, 2.6, true)
        # Openwork perforated underside: broken bottom slots and light V-truss ribs.
        var span_left := left + cap_span
        var span_right := right - cap_span
        if span_right - span_left >= 12.0:
            var dash := 9.0
            var gap := 9.0
            var cursor := span_left + 2.0
            while cursor < span_right - 2.0:
                var seg_end := minf(cursor + dash, span_right - 2.0)
                draw_line(Vector2(cursor, rail_y), Vector2(seg_end, rail_y), ink, 2.4, true)
                draw_line(Vector2(cursor, rail_y - 0.8), Vector2(seg_end, rail_y - 0.8), strut, 1.2, true)
                cursor += dash + gap
            var truss_count := maxi(2, int(floor((span_right - span_left) / 26.0)))
            var truss_step := (span_right - span_left) / float(truss_count)
            for i in truss_count:
                var x0 := span_left + float(i) * truss_step
                var xm := x0 + truss_step * 0.5
                var x1 := x0 + truss_step
                draw_polyline(PackedVector2Array([Vector2(x0, deck_bottom), Vector2(xm, rail_y), Vector2(x1, deck_bottom)]), ink, 2.6, true)
                draw_polyline(PackedVector2Array([Vector2(x0, deck_bottom), Vector2(xm, rail_y - 0.5), Vector2(x1, deck_bottom)]), bracket, 1.4, true)
        # Tapered cantilevered bracket end-caps on both sides.
        for side: float in [-1.0, 1.0]:
            var outer: float = side * half.x
            var inner: float = outer - side * cap_span
            var brace_end: float = outer - side * minf(cap_span + 6.0, half.x * 0.72)
            var cap := PackedVector2Array([
                Vector2(outer, top + 1.4),
                Vector2(inner, top + 1.4),
                Vector2(outer - side * (cap_span * 0.76), rail_y),
                Vector2(outer - side * (cap_span * 0.22), deck_bottom + 2.5),
                Vector2(outer, top + 4.5),
            ])
            draw_colored_polygon(cap, ink)
            draw_polyline(PackedVector2Array([Vector2(outer, top + 1.6), Vector2(inner, top + 1.6), Vector2(outer - side * (cap_span * 0.76), rail_y)]), bracket, 1.8, true)
            draw_line(Vector2(outer - side * (cap_span * 0.28), deck_bottom + 2.0), Vector2(brace_end, rail_y + 0.8), bracket, 1.8, true)
            draw_circle(Vector2(outer - side * (cap_span * 0.48), top + minf(6.0, dimensions.y * 0.28)), 1.6, rim, true, -1.0, true)
