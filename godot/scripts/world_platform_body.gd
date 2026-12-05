extends RefCounted
## Shared exact geometry factory. Detached bodies have no active-world owner.
## Controlled footstep_surface whitelist mapped from authored platform/terrain materials.
const FOOTSTEP_SURFACE_BY_MATERIAL := {
    "moss_stone": "moss_stone",
    "boss_stone": "moss_stone",
    "bronze_bridge": "bronze_bridge",
    "rain_stone": "rain_stone",
    "wet_metal": "wet_metal",
    "foundry_boss": "wet_metal",
    "sluice_bridge": "sluice_bridge",
    "salt_marble": "salt_marble",
    "archive_boss": "salt_marble",
    "vellum_bridge": "vellum_bridge",
    "greenhouse_loam": "greenhouse_loam",
    "root_boss": "greenhouse_loam",
    "glassvine_bridge": "glassvine_bridge",
    "obsidian_basalt": "obsidian_basalt",
    "pilgrim_boss": "obsidian_basalt",
    "ember_bridge": "ember_bridge",
    "crown_bone": "crown_bone",
    "core_boss": "crown_bone",
    "void_bridge": "void_bridge",
}
const BRIDGE_FOOTSTEP_SURFACES := {
    "bronze_bridge": true,
    "sluice_bridge": true,
    "vellum_bridge": true,
    "glassvine_bridge": true,
    "ember_bridge": true,
    "void_bridge": true,
}

static func footstep_surface_for_material(material: String) -> String:
    return String(FOOTSTEP_SURFACE_BY_MATERIAL.get(material.strip_edges().to_lower(), ""))

static func is_bridge_footstep_surface(surface: String) -> bool:
    return BRIDGE_FOOTSTEP_SURFACES.has(surface)

static func apply_footstep_surface(body: StaticBody2D, material: String) -> String:
    if not is_instance_valid(body):
        return ""
    var surface := footstep_surface_for_material(material)
    if not surface.is_empty():
        body.set_meta("footstep_surface", surface)
    elif body.has_meta("footstep_surface"):
        body.remove_meta("footstep_surface")
    return surface

static func create(node_name: String, rect: Rect2, collision_role: String, material: String = "") -> StaticBody2D:
    var body := StaticBody2D.new()
    body.name = node_name
    body.position = rect.get_center()
    var role := collision_role.to_lower()
    if role == "ungrippable_wall":
        body.set_meta("wall_grip_disabled", true)
    if role in ["wall", "ungrippable_wall", "ceiling"]:
        body.set_meta("ledge_mantle_disabled", true)
    if role not in ["decorative", "no_collision"]:
        var shape := CollisionShape2D.new()
        var rectangle := RectangleShape2D.new()
        rectangle.size = rect.size
        shape.shape = rectangle
        if role == "one_way":
            shape.one_way_collision = true
            shape.one_way_collision_margin = 2.0
        body.add_child(shape)
        if not material.is_empty():
            apply_footstep_surface(body, material)
    return body
