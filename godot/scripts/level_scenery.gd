extends RefCounted
const FIRST_COURT := preload("res://scripts/first_court_presentation.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Region backdrop layers, cave and terrain backgrounds, and the platform/hazard visuals drawn over collision.
## Moved out of main_level.gd unchanged in behaviour; the level keeps one-line
## methods of the same names, so callers and validations are unaffected.
const CAVE_WORLD_SCRIPT := preload("res://scripts/cave_world.gd")
const FLAT_MAP_ART_SCRIPT := preload("res://scripts/flat_map_art.gd")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const TERRAIN_SCRIPT := preload("res://scripts/chapter_terrain.gd")
const FOUNDRY_SERVICE_ART := preload("res://scripts/rain_foundry_service_art.gd")
const REACTIVE_FLORA_SCRIPT := preload("res://scripts/world_reactive_flora.gd")
const SURFACE_FOLIAGE_SCRIPT := preload("res://scripts/world_surface_foliage.gd")
const SURFACE_VFX_SCRIPT := preload("res://scripts/world_surface_vfx.gd")
const FOREGROUND_FRAME_SCRIPT := preload("res://scripts/world_foreground_frame.gd")
const LIGHTING_ATMOSPHERE_SCRIPT := preload("res://scripts/world_lighting_atmosphere.gd")
const CONTACT_SHADOWS_SCRIPT := preload("res://scripts/world_contact_shadows.gd")
const AMBIENT_CRITTERS_SCRIPT := preload("res://scripts/world_ambient_critters.gd")
const KINETIC_PROPS_SCRIPT := preload("res://scripts/world_kinetic_props.gd")

static func background(level: Node) -> void:
    for job in level._background_jobs():
        level.callv(job.method, job.args)


static func background_jobs(level: Node) -> Array:
    var jobs: Array = [
        {"method": "_background_base", "args": []},
        {"method": "_background_art", "args": []},
        {"method": "_background_terrain_metadata", "args": []}]
    for landform in level.config.get("terrain", []):
        jobs.append({"method": "_background_landform", "args": [landform]})
    jobs.append({"method": "_background_terrain_warm", "args": []})
    jobs.append({"method": "_background_cave", "args": []})
    jobs.append({"method": "_background_cave_surface", "args": []})
    jobs.append({"method": "_background_shade", "args": []})
    return jobs


static func background_base(level: Node) -> void:
    var bg := Polygon2D.new()
    bg.polygon = PackedVector2Array([Vector2(-300, -200), Vector2(level.world_width + 300, -200),
        Vector2(level.world_width + 300, level.world_height + 220), Vector2(-300, level.world_height + 220)])
    bg.color = theme_background_color(level)
    bg.z_index = -120
    LEVEL_HOST.region_parent(level).add_child(bg)


static func background_art(level: Node) -> void:
    level.flat_map_art = FLAT_MAP_ART_SCRIPT.new()
    LEVEL_HOST.region_parent(level).add_child(level.flat_map_art)
    level.flat_map_art.configure(level._art_theme_id(), level.config)
    if level.world_mode and String(level.config.get("id", "")) == FIRST_COURT.REGION:
        FIRST_COURT.add_route_art(level.flat_map_art, level.config)


static func background_terrain_metadata(level: Node) -> void:
    level.chapter_terrain = TERRAIN_SCRIPT.new()
    LEVEL_HOST.region_parent(level).add_child(level.chapter_terrain)
    level.chapter_terrain.prefetch = level.world_prefetch if level.world_mode else null
    level.chapter_terrain.region_id = String(level.config.get("id", ""))
    level.chapter_terrain.prepare_config(level.config, level._art_theme_id(), level.world_mode, level.world_mode)
    if level.world_mode and is_instance_valid(level.flat_map_art):
        FOUNDRY_SERVICE_ART.attach(level.flat_map_art, level.config)


static func background_landform(level: Node, data: Dictionary) -> void:
    level.chapter_terrain._build_landform(data)


static func background_terrain_warm(level: Node) -> void:
    if level.world_mode:
        level.chapter_terrain.warm_focus(level.entry_spawn_override if level.entry_spawn_override_enabled else level.active_spawn)


static func background_cave(level: Node) -> void:
    if level.world_mode and is_instance_valid(level.flat_map_art):
        preload("res://scripts/crown_runback_art.gd").attach(level.flat_map_art, level.config)
    preload("res://scripts/kinetic_obsidian_crown.gd").attach(LEVEL_HOST.region_parent(level), level.config, level._art_theme_id())
    if not level.config.get("cave_world", {}).is_empty():
        level.cave_world = CAVE_WORLD_SCRIPT.new()
        LEVEL_HOST.region_parent(level).add_child(level.cave_world)
        level.cave_world.prefetch = level.world_prefetch if level.world_mode else null
        level.cave_world.region_id = String(level.config.get("id", ""))
        level.cave_world.configure(level.config, level._art_theme_id(), level, level.world_mode, level.entry_spawn_override if level.entry_spawn_override_enabled else level.active_spawn, true)


static func background_cave_surface(level: Node) -> void:
    if level.cave_world != null and is_instance_valid(level.cave_world):
        level.cave_world.finish_surface()
    if level.world_mode and is_instance_valid(level.chapter_terrain) and is_instance_valid(level.flat_map_art):
        preload("res://scripts/greenhouse_rootrun_art.gd").attach(level.chapter_terrain, level.flat_map_art, level.config)
    preload("res://scripts/kinetic_archive_greenhouse.gd").attach(LEVEL_HOST.region_parent(level), level.config, level._art_theme_id())


static func background_shade(level: Node) -> void:
    var shade := Polygon2D.new()
    shade.polygon = PackedVector2Array([Vector2(-300, -200), Vector2(level.world_width + 300, -200),
        Vector2(level.world_width + 300, level.world_height + 220), Vector2(-300, level.world_height + 220)])
    shade.color = Color(0, 0, 0, 0.025)
    shade.z_index = -94
    LEVEL_HOST.region_parent(level).add_child(shade)
    if level.world_mode and is_instance_valid(level.chapter_terrain) and is_instance_valid(level.flat_map_art):
        preload("res://scripts/obsidian_switchback_art.gd").attach(level.chapter_terrain, level.flat_map_art, level.config)
    var region_host := LEVEL_HOST.region_parent(level)
    var theme_id: String = level._art_theme_id()
    var foliage_focus := Vector2.ZERO
    var has_foliage_focus := false
    if "entry_spawn_override_enabled" in level and bool(level.entry_spawn_override_enabled) and "entry_spawn_override" in level:
        foliage_focus = level.entry_spawn_override
        has_foliage_focus = true
    elif "active_spawn" in level and level.active_spawn is Vector2:
        foliage_focus = level.active_spawn
        has_foliage_focus = true
    SURFACE_FOLIAGE_SCRIPT.attach(region_host, level.config, theme_id, foliage_focus, has_foliage_focus)
    preload("res://scripts/kinetic_gimmicks.gd").attach(region_host, level.config, theme_id)
    var surface_vfx := SURFACE_VFX_SCRIPT.new()
    surface_vfx.configure(theme_id, level.config)
    region_host.add_child(surface_vfx)
    var flora := REACTIVE_FLORA_SCRIPT.new()
    flora.configure(theme_id, level.config)
    region_host.add_child(flora)
    var motes: Node2D = level.flat_map_art.get_node_or_null("WorldAtmosphereMotes") as Node2D if is_instance_valid(level.flat_map_art) else null
    flora.bind_peers(surface_vfx, motes, level.flat_map_art if is_instance_valid(level.flat_map_art) else null)
    var contact_shadows := CONTACT_SHADOWS_SCRIPT.new()
    contact_shadows.configure(theme_id, level.config)
    region_host.add_child(contact_shadows)
    var lighting_atmos := LIGHTING_ATMOSPHERE_SCRIPT.new()
    lighting_atmos.configure(theme_id, level.config)
    region_host.add_child(lighting_atmos)
    var foreground_frame := FOREGROUND_FRAME_SCRIPT.new()
    foreground_frame.configure(theme_id, level.config)
    region_host.add_child(foreground_frame)
    AMBIENT_CRITTERS_SCRIPT.attach(region_host, level.config, theme_id)
    KINETIC_PROPS_SCRIPT.attach(region_host, level.config, theme_id)
    preload("res://scripts/planar_water_reflections.gd").attach(region_host, level.config, theme_id)


static func theme_background_color(level: Node) -> Color:
    var theme: String = level._art_theme_id()
    if theme == "rain_foundry":
        return Color(0.065, 0.078, 0.080)
    if theme == "salt_archive":
        return Color(0.075, 0.070, 0.058)
    if theme == "string_greenhouse":
        return Color(0.043, 0.068, 0.052)
    if theme == "obsidian_pilgrim":
        return Color(0.052, 0.047, 0.052)
    if theme == "silent_crown":
        return Color(0.040, 0.045, 0.062)
    return Color(0.055, 0.065, 0.072)


static func background_layer(level: Node, node_name: String, sprite_key: String, z_value: int, tint: Color = Color.WHITE) -> void:
    var sprite := Sprite2D.new()
    sprite.name = node_name
    sprite.texture = level._load_texture_resource(level.SPRITES[sprite_key])
    sprite.centered = false
    sprite.position = Vector2(-180, -40)
    if sprite.texture != null and sprite.texture.get_width() > 0 and sprite.texture.get_height() > 0:
        sprite.scale = Vector2(1.12, 1.12)
        if sprite_key == "bg_far":
            sprite.position = Vector2(760, -50)
            sprite.modulate = Color(0.75, 0.88, 0.82, 0.42) * tint
        elif sprite_key == "bg_mid":
            sprite.position = Vector2(1700, -35)
            sprite.modulate = Color(0.70, 0.94, 0.82, 0.34) * tint
        elif sprite_key == "bg_near":
            sprite.position = Vector2(-120, -320)
            sprite.scale = Vector2(0.36, 0.36)
            sprite.modulate = Color(0.76, 0.98, 0.80, 0.46) * tint
        else:
            sprite.modulate = tint
    sprite.z_index = z_value
    LEVEL_HOST.region_parent(level).add_child(sprite)


static func platform(level: Node, node_name: String, rect: Rect2, color: Color, material: String = "moss_stone", collision_role: String = "", warmed: StaticBody2D = null) -> StaticBody2D:
    var body: StaticBody2D = warmed if warmed != null else PLATFORM_BODY.create(node_name, rect, collision_role, material)
    if collision_role.to_lower() not in ["decorative", "no_collision"]:
        PLATFORM_BODY.apply_footstep_surface(body, material)
    if level.flat_map_art != null and level.flat_map_art.ready_for_platforms():
        level.flat_map_art.add_platform_visual(body,rect.size,material)
    else:
        add_platform_readability_base(level, body,rect.size,material,color)
    LEVEL_HOST.region_parent(level).add_child(body)
    return body


static func add_platform_readability_base(level: Node, parent: Node, size_value: Vector2, material: String, fallback_color: Color) -> void:
    var body_color: Color = platform_body_color(level, material, fallback_color)
    var edge_color: Color = platform_edge_color(level, material)
    add_platform_plate(level, parent, Vector2(0, 6.0), size_value + Vector2(10.0, 18.0), body_color, -6)
    add_platform_plate(level, parent, Vector2(0, -size_value.y * 0.5 + 4.0), Vector2(size_value.x + 12.0, 8.0), edge_color, -2)
    add_platform_plate(level, parent, Vector2(0, size_value.y * 0.5 - 3.0), Vector2(size_value.x + 8.0, 5.0), Color(0.015, 0.026, 0.024, 0.82), -2)


static func platform_body_color(level: Node, material: String, fallback_color: Color) -> Color:
    var theme: String = level._art_theme_id()
    var color := Color(0.15, 0.22, 0.18, 0.98)
    if theme == "rain_foundry":
        color = Color(0.19, 0.24, 0.24, 0.98)
    elif theme == "salt_archive":
        color = Color(0.26, 0.23, 0.20, 0.98)
    elif theme == "string_greenhouse":
        color = Color(0.17, 0.24, 0.17, 0.98)
    elif theme == "obsidian_pilgrim":
        color = Color(0.19, 0.17, 0.20, 0.98)
    elif theme == "silent_crown":
        color = Color(0.20, 0.21, 0.27, 0.98)
    if material.contains("wall") or material.contains("gate"):
        color = color.darkened(0.18)
    return color


static func platform_edge_color(level: Node, material: String) -> Color:
    var theme: String = level._art_theme_id()
    if theme == "rain_foundry":
        return Color(0.44, 0.61, 0.60, 0.96)
    if theme == "salt_archive":
        return Color(0.72, 0.63, 0.44, 0.96)
    if theme == "string_greenhouse":
        return Color(0.44, 0.62, 0.34, 0.96)
    if theme == "obsidian_pilgrim":
        return Color(0.52, 0.40, 0.36, 0.96)
    if theme == "silent_crown":
        return Color(0.59, 0.62, 0.75, 0.96)
    return Color(0.45, 0.60, 0.33, 0.96)


static func add_platform_plate(level: Node, parent: Node, local_center: Vector2, plate_size: Vector2, plate_color: Color, z_value: int) -> Polygon2D:
    var plate := Polygon2D.new()
    var half := plate_size * 0.5
    plate.polygon = PackedVector2Array([
        local_center + Vector2(-half.x, -half.y),
        local_center + Vector2(half.x, -half.y),
        local_center + Vector2(half.x, half.y),
        local_center + Vector2(-half.x, half.y)
    ])
    plate.color = plate_color
    plate.z_index = z_value
    parent.add_child(plate)
    return plate


static func hazard(level: Node, _data: Dictionary) -> void:
    # Legacy level data cannot recreate graphics, colliders or damage triggers.
    pass


static func add_hazard_visual(level: Node, _area: Area2D, _kind: String, _size: Vector2) -> void:
    pass


static func apply_original_prop(level: Node, sprite: Sprite2D, key: String, height: float) -> void:
    var props = ORIGINAL_ART.manifest("res://assets/sprites/original_interactables/manifest.json")
    var texture = ORIGINAL_ART.frame(props.get(key,{}))
    if texture==null:return
    sprite.texture=texture
    sprite.scale=Vector2.ONE*(height/texture.get_height())
    sprite.position=Vector2(0,40-height*.5)
    sprite.modulate=Color.WHITE
