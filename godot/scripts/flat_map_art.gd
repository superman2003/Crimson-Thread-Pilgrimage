extends Node2D
## Original side-view sprites, independent parallax and preserved platform caps.

const ROCK := preload("res://scripts/world_rock_material.gd")
const ARCHIVE_ATRIUM := preload("res://scripts/archive_atrium_art.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const ROOT := "res://assets/sprites/flat_maps/"
const INKS := {"moss_cavern": "173c3f", "rain_foundry": "183744", "salt_archive": "564c62", "string_greenhouse": "224939", "obsidian_pilgrim": "382f46", "silent_crown": "303953"}
const OBSIDIAN_SWITCHBACK := preload("res://scripts/obsidian_switchback_art.gd")
## V03: per theme, the atlas slices that read as the same ordinary ground ledge
## (chosen by eye per atlas; slot numbers do not mean the same thing across themes).
## Bridges, bronze sluices and boss floors keep their single slice.
const LEDGE_FAMILIES := {"moss_cavern": [0, 2, 3, 9], "rain_foundry": [0, 2, 3, 4, 10], "salt_archive": [0, 2, 4, 9], "string_greenhouse": [0, 2, 5, 9], "obsidian_pilgrim": [0, 2, 3, 9], "silent_crown": [0, 2, 9, 10]}
const ACCENTS := {"moss_cavern": "8eab79", "rain_foundry": "9c9980", "salt_archive": "baa794", "string_greenhouse": "94b57e", "obsidian_pilgrim": "a2747a", "silent_crown": "a6aec3"}
## A3: per-theme visual tokens for pass-through one-way ledges (bright walkable
## top rim, cantilevered bracket end-caps, and openwork underside struts).
const ONE_WAY_RIMS := {"moss_cavern": "c7dc9f", "rain_foundry": "cfd4b8", "salt_archive": "e6d6bc", "string_greenhouse": "d2e6a4", "obsidian_pilgrim": "dbb3ad", "silent_crown": "d8e0f0"}
const ONE_WAY_BRACKETS := {"moss_cavern": "6b7e57", "rain_foundry": "79847c", "salt_archive": "8d7c6c", "string_greenhouse": "6d8759", "obsidian_pilgrim": "7a5960", "silent_crown": "7c879f"}
## A4: near-layer decoration occlusion fade parameters (smooth local retreat
## around the player or active combat enemies; steady quiet state when reduced
## motion is enabled).
const NEAR_FADE_RADIUS := 96.0
const NEAR_OCCLUDED_SCALE := 0.26
const NEAR_REDUCED_MOTION_SCALE := 0.45
const NEAR_FADE_OUT_SPEED := 5.0
const NEAR_FADE_IN_SPEED := 3.2
const PLAYER_OCCLUSION_OFFSET := Vector2(0, -40)
const PLAYER_OCCLUSION_HALF := Vector2(24, 48)
const ENEMY_CALM_DECISIONS := ["patrol", "return", "lurk", "hold_post", "return_post"]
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
var _near_layer: Parallax2D
var _near_occluders: Array[Dictionary] = []
var _near_reduced_applied := false
## Shared by every region build so a rebuild never recompiles it.
static var ornament_shader: Shader


func configure(theme_id: String, chapter: Dictionary) -> void:
    name = "FlatMapArt"
    theme = theme_id
    region_id = String(chapter.get("id", ""))
    _near_layer = null
    _near_occluders.clear()
    _near_reduced_applied = false
    var world: Dictionary = chapter.get("world", {})
    region_size = Vector2(float(world.get("width", 4096.0)), float(world.get("height", 720.0)))
    var file := FileAccess.open(ROOT + theme + "/manifest.json", FileAccess.READ)
    if file != null:
        var parsed = JSON.parse_string(file.get_as_text())
        if parsed is Dictionary:
            manifest = parsed
    for platform in chapter.get("platforms", []):
        platform_styles[String(platform.get("id", ""))] = platform.get("art", {})
    _background_layers()
    _room_landmarks(chapter)
    ARCHIVE_ATRIUM.attach_depth(self, chapter)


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
    # V03: the second copy is mirrored so the plain repeat has no hard edge, but
    # each join is then a visible symmetry axis. Size and place the unmirrored
    # copy so everything the region can show (any supported viewport) stays
    # inside it; the mirrored copy only remains for views wider than those.
    var reach := parallax_reach(region_size, layer.scroll_scale)
    var main_view := parallax_window(region_size, layer.scroll_scale, VIEWPORTS[0])
    var scale_value := maxf(maxf(1.0, 960.0 / float(texture.get_height())), ceilf(reach.size.x + 2.0) / float(texture.get_width()))
    var tile_size := Vector2(texture.get_size()) * scale_value
    # Vertically the 16:9 view is centred on the painting (taller views reach the faded edges).
    var origin := Vector2(reach.get_center().x - tile_size.x * 0.5, main_view.get_center().y - tile_size.y * 0.5)
    layer.repeat_size = Vector2(tile_size.x * 2, tile_size.y)
    layer.repeat_times = 3
    var fade := Shader.new()
    fade.code = "shader_type canvas_item; uniform vec4 edge_color : source_color; varying vec4 tint_color; void vertex() { tint_color = COLOR; } void fragment() { vec4 tex = texture(TEXTURE, UV); float fade = smoothstep(0.0, 0.08, UV.y) * smoothstep(0.0, 0.08, 1.0 - UV.y); COLOR = mix(edge_color, tex, fade) * tint_color; }"
    var shader_material := ShaderMaterial.new()
    shader_material.shader = fade
    shader_material.set_shader_parameter("edge_color", Color(INKS.get(theme, "173c3f")))
    for i in range(2):
        var sprite := Sprite2D.new()
        sprite.texture = texture
        sprite.centered = false
        sprite.position = origin + Vector2(float(i) * tile_size.x, 0)
        sprite.scale = Vector2.ONE * scale_value
        sprite.flip_h = i == 1
        sprite.modulate = Color(0.60, 0.64, 0.65, 1)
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
        _scatter_ornaments(ornaments, i, 0.21 if i == 0 else 0.33)
        add_child(ornaments)
        _backdrop_layers.append(ornaments)
        if i == 1:
            _near_layer = ornaments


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


## V03: the layers used to repeat four evenly spaced ornaments every 2560x1440,
## so the same row came round as the camera crossed a region. Now one ornament
## per ORNAMENT_CELL (the same density), jittered by a seed from region and
## layer, over a repeat period wider than everything the layer can show in the
## region: normal play never sees the arrangement twice. Rebuilds are identical.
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
            # ornament() ties the flip to the seed's parity; choose it independently.
            if art is Sprite2D:
                art.flip_h = random.randi_range(0, 1) == 1
            var free := (ORNAMENT_CELL - size_value).max(Vector2.ZERO)
            art.position = reach.position + Vector2(column, row) * ORNAMENT_CELL + Vector2(random.randf() * free.x, random.randf() * free.y)
            art.modulate.a = opacity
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


## V03: several atlas cells cut their art at the cell border (the moss arch's
## base, ginkgo leaves on the right edge), which showed as a straight hard line
## wherever the ornament stood. Fade every ornament out over its outer 7%.
func _ornament_feather(index: int, texture: Texture2D, region: Rect2) -> ShaderMaterial:
    if ornament_materials.has(index):
        return ornament_materials[index]
    if ornament_shader == null:
        ornament_shader = Shader.new()
        ornament_shader.code = "shader_type canvas_item; uniform vec4 region_uv; uniform float feather = 0.07; varying vec4 tint_color; void vertex() { tint_color = COLOR; } void fragment() { vec2 t = (UV - region_uv.xy) / (region_uv.zw - region_uv.xy); vec2 edge = min(t, 1.0 - t); vec4 tex = texture(TEXTURE, UV); COLOR = tex * tint_color; COLOR.a *= smoothstep(0.0, feather, edge.x) * smoothstep(0.0, feather, edge.y); }"
    var material := ShaderMaterial.new()
    material.shader = ornament_shader
    var size := Vector2(texture.get_size())
    material.set_shader_parameter("region_uv", Vector4(region.position.x / size.x, region.position.y / size.y, region.end.x / size.x, region.end.y / size.y))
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
        var base_alpha := clampf(float(data.get("opacity", 0.42)), 0.0, 1.0)
        art.modulate.a = base_alpha
        art.z_index = -84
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
    art.modulate.a = 0.25
    add_child(art)


func _process(delta: float) -> void:
    update_near_occlusion(delta)


func _register_near_occluder(art: Node2D, base_alpha: float, parallax: Parallax2D) -> void:
    if not (art is Sprite2D):
        return
    art.set_meta("near_fade_base_alpha", base_alpha)
    art.set_meta("near_fade_factor", 1.0)
    _near_occluders.append({"node": art, "base_alpha": base_alpha, "parallax": parallax, "factor": 1.0})


func update_near_occlusion(delta: float) -> void:
    if _near_occluders.is_empty() or not is_inside_tree() or not is_visible_in_tree():
        return
    var host := LEVEL_HOST.of(self)
    if is_instance_valid(host) and not LEVEL_HOST.owns(host, self):
        return
    if _host_pauses_near_occlusion(host):
        return
    if not DECORATIVE_MOTION.enabled:
        if not _near_reduced_applied:
            for entry in _near_occluders:
                var node := entry.node as Sprite2D
                if not is_instance_valid(node):
                    continue
                entry.factor = NEAR_REDUCED_MOTION_SCALE
                node.modulate.a = float(entry.base_alpha) * NEAR_REDUCED_MOTION_SCALE
                node.set_meta("near_fade_factor", NEAR_REDUCED_MOTION_SCALE)
            _near_reduced_applied = true
        return
    _near_reduced_applied = false
    if not is_finite(delta) or delta <= 0.0:
        return
    var step := minf(delta, 0.1)
    var foci := _collect_occlusion_foci(host)
    var has_near_xform := false
    var to_near_layer := Transform2D.IDENTITY
    var near_period := Vector2.ZERO
    if is_instance_valid(_near_layer) and _near_layer.get_child_count() > 0:
        var first := _near_layer.get_child(0) as Node2D
        if is_instance_valid(first):
            var layer_xform: Transform2D = first.get_global_transform_with_canvas() * first.transform.affine_inverse()
            if absf(layer_xform.determinant()) > 0.0001:
                has_near_xform = true
                to_near_layer = layer_xform.affine_inverse()
                near_period = _near_layer.repeat_size
    if has_near_xform:
        for focus in foci:
            focus["near"] = to_near_layer * (focus.screen as Vector2)
    for entry in _near_occluders:
        var node := entry.node as Sprite2D
        if not is_instance_valid(node):
            continue
        var art_size := node.region_rect.size * node.scale
        var art_half := art_size * 0.5
        var min_dist := INF
        if entry.parallax != null:
            if has_near_xform:
                var center := node.position + art_half
                for focus in foci:
                    var diff: Vector2 = (focus.near as Vector2) - center
                    if near_period.x > 0.0:
                        diff.x = fposmod(diff.x + near_period.x * 0.5, near_period.x) - near_period.x * 0.5
                    if near_period.y > 0.0:
                        diff.y = fposmod(diff.y + near_period.y * 0.5, near_period.y) - near_period.y * 0.5
                    var half_sum: Vector2 = art_half + (focus.half as Vector2)
                    var dist := Vector2(maxf(absf(diff.x) - half_sum.x, 0.0), maxf(absf(diff.y) - half_sum.y, 0.0)).length()
                    min_dist = minf(min_dist, dist)
        else:
            var center := node.global_position + art_half
            for focus in foci:
                var diff: Vector2 = (focus.world as Vector2) - center
                var half_sum: Vector2 = art_half + (focus.half as Vector2)
                var dist := Vector2(maxf(absf(diff.x) - half_sum.x, 0.0), maxf(absf(diff.y) - half_sum.y, 0.0)).length()
                min_dist = minf(min_dist, dist)
        var weight := 0.0 if min_dist >= NEAR_FADE_RADIUS else 1.0 - smoothstep(0.0, NEAR_FADE_RADIUS, min_dist)
        var target_factor := lerpf(1.0, NEAR_OCCLUDED_SCALE, weight)
        var current_factor := float(entry.factor)
        var speed := NEAR_FADE_OUT_SPEED if target_factor < current_factor else NEAR_FADE_IN_SPEED
        var next_factor := move_toward(current_factor, target_factor, step * speed)
        var next_alpha := float(entry.base_alpha) * next_factor
        if not is_equal_approx(next_factor, current_factor) or not is_equal_approx(node.modulate.a, next_alpha):
            entry.factor = next_factor
            node.modulate.a = next_alpha
            node.set_meta("near_fade_factor", next_factor)


func _host_pauses_near_occlusion(host: Node) -> bool:
    if not is_instance_valid(host) or host.is_queued_for_deletion():
        return false
    for flag in ["world_loading", "chapter_transitioning"]:
        if flag in host and host.get(flag) == true:
            return true
    if "active_overlay" in host:
        var overlay: Variant = host.get("active_overlay")
        if overlay is String and not overlay.is_empty():
            return true
    if "player" in host:
        var player: Variant = host.get("player")
        if is_instance_valid(player) and "hp" in player:
            var hp: Variant = player.get("hp")
            if (hp is int or hp is float) and float(hp) <= 0.0:
                return true
    return false


func _collect_occlusion_foci(host: Node) -> Array[Dictionary]:
    var foci: Array[Dictionary] = []
    if is_instance_valid(host) and "player" in host:
        var player: Variant = host.get("player")
        if player is Node2D and is_instance_valid(player) and player.is_visible_in_tree():
            var p_node := player as Node2D
            foci.append({
                "world": p_node.global_position + PLAYER_OCCLUSION_OFFSET,
                "screen": p_node.get_global_transform_with_canvas() * PLAYER_OCCLUSION_OFFSET,
                "half": PLAYER_OCCLUSION_HALF,
            })
    var tree := get_tree()
    if tree != null:
        for enemy in tree.get_nodes_in_group("enemy"):
            if not (enemy is Node2D):
                continue
            if is_instance_valid(host) and not LEVEL_HOST.owns(host, enemy):
                continue
            if not _is_combat_active_enemy(enemy):
                continue
            var e_node := enemy as Node2D
            var is_boss := "is_boss" in e_node and bool(e_node.get("is_boss"))
            var state_name := String(e_node.get("state")) if "state" in e_node else ""
            var windup_pad := 24.0 if state_name in ["windup", "active"] else 0.0
            var half := (Vector2(68.0, 76.0) if is_boss else Vector2(42.0, 48.0)) + Vector2(windup_pad, windup_pad * 0.75)
            foci.append({
                "world": e_node.global_position,
                "screen": e_node.get_global_transform_with_canvas().origin,
                "half": half,
            })
    return foci


static func _is_combat_active_enemy(enemy: Node) -> bool:
    if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
        return false
    if enemy is CanvasItem and not enemy.visible:
        return false
    if enemy.has_meta("world_residency_active") and not bool(enemy.get_meta("world_residency_active", true)):
        return false
    if "dying" in enemy and bool(enemy.get("dying")):
        return false
    var state_name := String(enemy.get("state")) if "state" in enemy else ""
    if state_name in ["windup", "active", "recover", "support"]:
        return true
    if "is_boss" in enemy and bool(enemy.get("is_boss")):
        return true
    if "engage_announced" in enemy and bool(enemy.get("engage_announced")):
        var decision := String(enemy.get("last_ai_decision")) if "last_ai_decision" in enemy else ""
        if decision not in ENEMY_CALM_DECISIONS:
            return true
    return false


static func is_one_way_platform(parent: Node) -> bool:
    if parent == null:
        return false
    for child in parent.get_children():
        if child is CollisionShape2D and not child.disabled and child.one_way_collision:
            return true
    return false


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
    edge.z_index = -2
    parent.add_child(edge)
    if one_way:
        var grammar := OneWayLedgeGrammar.new()
        grammar.name = "OneWayLedgeGrammar"
        grammar.dimensions = dimensions
        grammar.theme_id = theme
        grammar.z_index = -1
        parent.add_child(grammar)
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


## A3 visual grammar for one-way pass-through ledges: bright walkable top rim,
## cantilevered end-cap brackets, and perforated openwork underside so players
## distinguish jump-through shelves from solid ceilings without altering collision.
class OneWayLedgeGrammar extends Node2D:
    var dimensions := Vector2.ZERO
    var theme_id := "moss_cavern"

    func _draw() -> void:
        if dimensions.x <= 4.0 or dimensions.y <= 2.0:
            return
        var half := dimensions * 0.5
        var left := -half.x
        var right := half.x
        var top := -half.y
        var bottom := half.y
        var deck_bottom := minf(top + 8.5, bottom - 4.0)
        var rail_y := minf(top + 14.5, bottom - 2.0)
        var ink := Color(INKS.get(theme_id, "173c3f"), 0.92).darkened(0.45)
        var rim := Color(ONE_WAY_RIMS.get(theme_id, "c7dc9f"), 0.95)
        var bracket := Color(ONE_WAY_BRACKETS.get(theme_id, "6b7e57"), 0.90)
        var strut := Color(ONE_WAY_RIMS.get(theme_id, "c7dc9f"), 0.52)
        var cap_span := minf(12.0, half.x * 0.42)
        # Walkable top lip: crisp dark contact shadow beneath a bright walkable top edge.
        draw_line(Vector2(left + 1.0, top + 3.0), Vector2(right - 1.0, top + 3.0), ink, 3.2, true)
        draw_line(Vector2(left + 2.0, top + 0.8), Vector2(right - 2.0, top + 0.8), rim, 2.4, true)
        if dimensions.x >= 32.0:
            draw_line(Vector2(left + cap_span, top + 2.4), Vector2(right - cap_span, top + 2.4), Color(rim, 0.44), 1.0, true)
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
                Vector2(outer, top + 0.5),
                Vector2(inner, top + 0.5),
                Vector2(outer - side * (cap_span * 0.76), rail_y),
                Vector2(outer - side * (cap_span * 0.22), deck_bottom + 2.5),
                Vector2(outer, top + 4.5),
            ])
            draw_colored_polygon(cap, ink)
            draw_polyline(PackedVector2Array([Vector2(outer, top + 1.0), Vector2(inner, top + 1.0), Vector2(outer - side * (cap_span * 0.76), rail_y)]), bracket, 1.8, true)
            draw_line(Vector2(outer - side * (cap_span * 0.28), deck_bottom + 2.0), Vector2(brace_end, rail_y + 0.8), bracket, 1.8, true)
            draw_circle(Vector2(outer - side * (cap_span * 0.48), top + minf(6.0, dimensions.y * 0.28)), 1.6, rim, true, -1.0, true)
