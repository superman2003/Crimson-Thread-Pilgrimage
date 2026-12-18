extends RefCounted
## Presentation only. Damage, control, placement and lifetimes belong to the tool.
## Renders authored 256x256 tool frames plus zero-GC metallic specular glints, taut silk guidelines,
## and grounded settle micro-details within combat_visual_policy budgets and reduced-flash caps.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_tools/player_tools.png")
const FAMILIES := ["shard", "mine", "fog", "lure"]
const ALL_CRAFT_TOOLS := ["shard", "mine", "fog", "lure", "tri_pin", "spike_sphere"]
const CELL := 256.0
const REDUCED_MAX_ALPHA := 0.40

const SPECULAR_IVORY := Color(1.0, 0.97, 0.90, 1.0)
const METALLIC_BRONZE := Color(0.95, 0.78, 0.44, 1.0)
const SILK_CRIMSON := Color(0.94, 0.24, 0.33, 1.0)
const SALT_SHEEN := Color(0.82, 0.92, 1.0, 1.0)

static var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _hex := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _overlay_draw_counts: Dictionary = {}

static func overlay_draw_count(tool_id: String) -> int:
    return int(_overlay_draw_counts.get(tool_id, 0))

static func family_for(payload: Dictionary) -> String:
    if bool(payload.get("skill_effect", false)):
        return ""
    var id := String(payload.get("id", ""))
    return id if FAMILIES.has(id) else ""

static func active_frame(family: String, seconds: float, landed: bool = false, warning: float = .35) -> int:
    var tick := int(maxf(0, seconds) * 12)
    if family == "shard":
        return (2 if warning > .175 else 3) if landed else tick % 2
    if family == "mine":
        return 0 if tick == 0 else 1 + (tick - 1) % 2
    if family == "fog":
        return tick if tick < 2 else 2 + (tick - 2) % 4
    return 0

static func atlas_rect(family: String, frame: int) -> Rect2:
    var row := FAMILIES.find(family)
    if row < 0 or frame < 0 or frame >= (4 if family == "lure" else 8):
        return Rect2()
    return Rect2(frame * CELL, row * CELL, CELL, CELL)

static func is_reduced_flash_for(host: Node2D) -> bool:
    if host == null or not is_instance_valid(host):
        return false
    var host_a11y: Variant = host.get_meta("accessibility", {})
    if host_a11y is Dictionary and not bool((host_a11y as Dictionary).get("flash_enabled", true)):
        return true
    var owner: Variant = host.get("owner_player")
    if owner is Node and is_instance_valid(owner):
        var p := owner as Node
        if p.has_method("_reduced_flash_enabled") and bool(p.call("_reduced_flash_enabled")):
            return true
        var prefs: Variant = p.get_meta("accessibility", {})
        if prefs is Dictionary and not bool((prefs as Dictionary).get("flash_enabled", true)):
            return true
        var feel_node: Variant = p.get("feel")
        if feel_node is Object and is_instance_valid(feel_node) and feel_node.get("_flash_enabled") == false:
            return true
    if host.is_inside_tree():
        var a11y := host.get_tree().root.get_node_or_null("AccessibilityState")
        if a11y != null and (a11y.get("reduced_flash") == true or a11y.get("flash_enabled") == false):
            return true
    return false

static func should_draw_craft_overlay(host: Node2D) -> bool:
    if host == null or not is_instance_valid(host) or host is Terminal:
        return false
    var owner: Variant = host.get("owner_player")
    if owner is Node and is_instance_valid(owner) and (owner as Node).has_method("_crest"):
        return true
    var payload: Variant = host.get("payload")
    if payload is Dictionary:
        var d := payload as Dictionary
        if d.has("crest_id") or bool(d.get("craft_overlay", false)):
            return true
    return false

static func craft_profile(host: Node2D, tool_id: String) -> Dictionary:
    var enabled := should_draw_craft_overlay(host) and ALL_CRAFT_TOOLS.has(tool_id)
    var reduced := is_reduced_flash_for(host)
    return {
        "enabled": enabled,
        "tool_id": tool_id,
        "reduced_flash": reduced,
        "max_alpha": REDUCED_MAX_ALPHA if reduced else 0.88,
    }

static func _craft_col(base: Color, raw_alpha: float, reduced: bool) -> Color:
    var cap := REDUCED_MAX_ALPHA if reduced else 0.90
    return Color(base.r, base.g, base.b, clampf(minf(cap, raw_alpha), 0.0, 1.0))

static func _draw_glint_diamond(host: Node2D, center: Vector2, angle: float, half_len: float, half_w: float, col: Color) -> void:
    var ux := Vector2(cos(angle), sin(angle))
    var uy := Vector2(-ux.y, ux.x)
    _quad[0] = center + ux * half_len
    _quad[1] = center + uy * half_w
    _quad[2] = center - ux * half_len
    _quad[3] = center - uy * half_w
    host.draw_colored_polygon(_quad, col)

static func draw_craft_overlay(host: Node2D, tool_id: String, direction: int, alpha: float = 1.0) -> void:
    _overlay_draw_counts[tool_id] = int(_overlay_draw_counts.get(tool_id, 0)) + 1
    var reduced := is_reduced_flash_for(host)
    var raw_elapsed: Variant = host.get("elapsed")
    var t := float(raw_elapsed) if (raw_elapsed is float or raw_elapsed is int) else 0.0
    var base_a := alpha * (0.34 if reduced else 0.78)
    var dir_sign := -1.0 if direction < 0 else 1.0

    if tool_id == "shard":
        var is_landed: bool = bool(host.get("landed"))
        if not is_landed:
            var bvel: Variant = host.get("ballistic_velocity")
            var wake := (-((bvel as Vector2).normalized()) * 18.0) if (bvel is Vector2 and not (bvel as Vector2).is_zero_approx()) else Vector2(-dir_sign * 16.0, 6.0)
            host.draw_line(wake, Vector2(-dir_sign * 2.0, -2.0), _craft_col(SILK_CRIMSON, base_a * 0.84, reduced), 1.5, false)
            if not reduced:
                _draw_glint_diamond(host, Vector2(dir_sign * 4.0, -5.0), 0.35, 4.8, 1.25, _craft_col(SPECULAR_IVORY, base_a * 0.90, false))
                _draw_glint_diamond(host, Vector2(dir_sign * 4.0, -5.0), 0.35 + PI * 0.5, 3.2, 0.95, _craft_col(METALLIC_BRONZE, base_a * 0.82, false))
        else:
            var raw_warn: Variant = host.get("warning_timer")
            var warn_u := clampf(1.0 - (float(raw_warn) if (raw_warn is float or raw_warn is int) else 0.2) / 0.35, 0.0, 1.0)
            var settle_r := lerpf(18.0, 10.5, warn_u)
            # Grounded settle collar & tightening fuse silk ring
            host.draw_arc(Vector2(0.0, -4.0), settle_r, 0.0, TAU, 18, _craft_col(METALLIC_BRONZE, base_a * 0.85, reduced), 1.5, false)
            host.draw_line(Vector2(-11.0, 0.0), Vector2(11.0, 0.0), _craft_col(SILK_CRIMSON, base_a * 0.72, reduced), 1.4, false)
        return

    if tool_id == "mine":
        # Grounded settle anchor pitons + taut horizontal tripwire silk guidelines + metallic spike specular glint
        host.draw_line(Vector2(-24.0, -3.0), Vector2(24.0, -3.0), _craft_col(SILK_CRIMSON, base_a * 0.82, reduced), 1.3, false)
        host.draw_line(Vector2(-15.0, 3.0), Vector2(-15.0, -3.0), _craft_col(METALLIC_BRONZE, base_a * 0.78, reduced), 1.5, false)
        host.draw_line(Vector2(15.0, 3.0), Vector2(15.0, -3.0), _craft_col(METALLIC_BRONZE, base_a * 0.78, reduced), 1.5, false)
        if not reduced:
            var glint_pulse := 0.75 + 0.25 * sin(t * 10.0)
            _draw_glint_diamond(host, Vector2(0.0, -15.0), PI * 0.5, 5.2, 1.3, _craft_col(SPECULAR_IVORY, base_a * glint_pulse, false))
            _draw_glint_diamond(host, Vector2(0.0, -15.0), 0.0, 3.4, 0.95, _craft_col(METALLIC_BRONZE, base_a * 0.80 * glint_pulse, false))
        return

    if tool_id == "fog":
        # Subtle translucent hexagonal salt-mist refraction facets + grounded flask settle base (strictly low alpha)
        var fog_a := minf(0.16 if reduced else 0.24, base_a * 0.55)
        host.draw_arc(Vector2(0.0, 12.0), 22.0, 0.15, PI - 0.15, 14, _craft_col(SALT_SHEEN, fog_a, reduced), 1.3, false)
        var offsets := [Vector2(-34.0, -16.0), Vector2(28.0, -24.0), Vector2(6.0, 4.0)]
        for idx in range(3):
            var drift := Vector2.ZERO if reduced else Vector2(sin(t * 2.4 + float(idx) * 2.1) * 4.0, cos(t * 1.9 + float(idx)) * 3.0)
            var c := Vector2(offsets[idx]) + drift
            var r := 6.5 + float(idx % 2) * 2.0
            for k in range(6):
                var ang := float(k) * (TAU / 6.0) + (0.0 if reduced else t * 0.5)
                _hex[k] = c + Vector2(cos(ang), sin(ang)) * r
            _hex[6] = _hex[0]
            host.draw_polyline(_hex, _craft_col(SALT_SHEEN, fog_a, reduced), 1.05, false)
        return

    if tool_id == "lure":
        # Taut silk suspension thread + bronze clapper metallic specular glint + grounded acoustic ring
        host.draw_line(Vector2(0.0, -28.0), Vector2(0.0, -10.0), _craft_col(SILK_CRIMSON, base_a * 0.86, reduced), 1.4, false)
        host.draw_arc(Vector2(0.0, -4.0), 14.0, -0.75, 0.75, 10, _craft_col(METALLIC_BRONZE, base_a * 0.78, reduced), 1.3, false)
        host.draw_arc(Vector2(0.0, -4.0), 14.0, PI - 0.75, PI + 0.75, 10, _craft_col(METALLIC_BRONZE, base_a * 0.78, reduced), 1.3, false)
        if not reduced:
            _draw_glint_diamond(host, Vector2(3.0, -8.0), 0.0, 4.6, 1.2, _craft_col(SPECULAR_IVORY, base_a * 0.92, false))
        return

    if tool_id == "tri_pin":
        var flight_dir := Vector2(dir_sign, 0.0)
        if host.has_method("_tri_pin_flight_dir"):
            flight_dir = host.call("_tri_pin_flight_dir")
        if flight_dir.is_zero_approx():
            flight_dir = Vector2(dir_sign, 0.0)
        var ang := flight_dir.angle()
        host.draw_line(-flight_dir * 26.0, -flight_dir * 6.0, _craft_col(SILK_CRIMSON, base_a * 0.85, reduced), 1.5, false)
        if not reduced:
            _draw_glint_diamond(host, flight_dir * 14.0, ang, 6.2, 1.3, _craft_col(SPECULAR_IVORY, base_a * 0.95, false))
        return

    if tool_id == "spike_sphere":
        var settled: bool = bool(host.get("_deploy_settled"))
        var radius := 16.5 if settled else 14.0
        host.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 18, _craft_col(SILK_CRIMSON, base_a * 0.72, reduced), 1.25, false)
        if not reduced:
            _draw_glint_diamond(host, Vector2(0.0, -5.0), 0.0, 4.8, 1.2, _craft_col(SPECULAR_IVORY, base_a * 0.90, false))

static func draw_frame(host: Node2D, family: String, frame: int, direction: int, alpha: float = 1) -> bool:
    var source := atlas_rect(family, frame)
    if source.size == Vector2.ZERO:
        return false
    var width := (20.0 if frame < 4 else 150.0) if family == "shard" else float({"mine": 72, "fog": 260, "lure": 40}[family])
    var factor := width / (64.0 if family == "shard" and frame < 4 else 128.0)
    var bottom := family in ["mine", "lure"] or family == "shard" and frame in [2, 3]
    var anchor := Vector2(128, 192 if bottom else 128)
    var offset := Vector2(0, 6 if family == "mine" else 42 if family == "lure" else 0)
    # A 260px cloud must not hide actors under its original opaque painted core.
    var draw_alpha := alpha * (.45 if family == "fog" else 1.0)
    host.draw_set_transform(Vector2.ZERO, 0, Vector2(-1 if direction < 0 and family == "shard" else 1, 1))
    host.draw_texture_rect_region(ATLAS, Rect2(offset - anchor * factor, Vector2.ONE * CELL * factor), source, Color(1, 1, 1, draw_alpha))
    host.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
    if should_draw_craft_overlay(host):
        draw_craft_overlay(host, family, direction, alpha)
    return true

static func terminal_frames(family: String, reason: String) -> Vector2i:
    if family == "shard" and reason == "trigger":
        return Vector2i(4, 4)
    if family == "mine":
        if reason == "trigger": return Vector2i(3, 5)
        if reason == "expiry": return Vector2i(6, 2)
    if family == "fog" and reason == "expiry":
        return Vector2i(6, 2)
    if family == "lure" and reason == "ring":
        return Vector2i(0, 4)
    return Vector2i.ZERO

static func spawn_terminal(host: Node, point: Vector2, family: String, direction: int, reason: String) -> Node2D:
    var frames := terminal_frames(family, reason)
    if frames.y == 0:
        return null
    var mark := Terminal.new()
    mark.name = "PlayerToolTerminalVfx"
    mark.family = family
    mark.direction = direction
    mark.first = frames.x
    mark.count = frames.y
    mark.paint = draw_frame
    if not POLICY.attach_contact(host, mark):
        return null
    mark.global_position = point
    return mark

class Terminal extends Node2D:
    var family := ""
    var direction := 1
    var first := 0
    var count := 0
    var age := 0.0
    var sampled := false
    var paint: Callable
    func _process(delta: float) -> void:
        if is_queued_for_deletion(): return
        if not sampled: sampled = true
        else: age += maxf(0, delta)
        if age >= count / 16.0:
            queue_free()
            return
        queue_redraw()
    func _draw() -> void:
        paint.call(self, family, first + clampi(int(age * 16), 0, count - 1), direction, clampf((count / 16.0 - age) * 16, 0, 1))
