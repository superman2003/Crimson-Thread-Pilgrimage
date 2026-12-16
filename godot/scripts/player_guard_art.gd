extends RefCounted
## Cosmetic only: actual guard duration, side and hit resolution stay in Player.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_guard/player_guard.png")
const FAMILIES := ["raise", "block", "perfect"]
const CELL := 192.0

const PAL_INK := Color("091719")
const PAL_BRONZE_DEEP := Color("3b2c1a")
const PAL_BRONZE := Color("b4874b")
const PAL_BRONZE_COLD := Color("7e94a0")
const PAL_BRONZE_ICE := Color("c6dce4")
const PAL_GOLD := Color("f0cf7b")
const PAL_IVORY := Color("fbf1d8")
const PAL_RIM_DARK := Color("201b14")

static func frame_rect(family: String, frame: int) -> Rect2:
    var row := FAMILIES.find(family)
    return Rect2(frame * CELL, row * CELL, CELL, CELL) if row >= 0 and frame >= 0 and frame < 6 else Rect2()

static func paint(host: Node2D, family: String, frame: int, direction: int, alpha: float) -> void:
    var size := 112.0 if family == "raise" else (104.0 if family == "perfect" else 80.0)
    host.draw_set_transform(Vector2.ZERO, 0, Vector2(-1 if direction < 0 else 1, 1))
    host.draw_texture_rect_region(ATLAS, Rect2(4, -size / 2, size, size), frame_rect(family, frame), Color(1, 1, 1, alpha))
    host.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

static func clear(player: Node) -> void:
    for node in player.get_children():
        if node.has_meta("player_guard_art"):
            node.visible = false
            node.queue_free()

static func start(player: Node2D) -> Node2D:
    clear(player)
    var node := GuardVisual.new()
    node.family = "raise"
    return _attach(player, node, false)

static func blocked(player: Node2D, perfect: bool) -> Node2D:
    clear(player)
    var node := GuardVisual.new()
    node.family = "perfect" if perfect else "block"
    return _attach(player, node, true)

static func _attach(player: Node2D, node: GuardVisual, contact: bool) -> Node2D:
    node.name = "PlayerGuardArt_" + node.family
    node.set_meta("player_guard_art", true)
    node.owner_ref = weakref(player)
    node.direction = player.facing
    node.reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
    if node.reduced:
        node.frame = 3 if contact else 2
        node.opacity = .55 if contact else .65
    node.paint_frame = paint
    node.position = Vector2(0, -42)
    node.z_index = POLICY.BLADE_Z
    var admitted := POLICY.attach_contact(player, node) if contact else POLICY.attach_secondary(player, node, &"state", player)
    return node if admitted else null

class GuardVisual extends Node2D:
    # Strictly front-facing crescent hemisphere (< PI, NEVER a 360-degree full ring).
    const ARC_HALF_SPAN := 1.12
    const WARD_ORIGIN := Vector2(10.0, 0.0)

    var owner_ref: WeakRef
    var family := "raise"
    var direction := 1
    var age := 0.0
    var sampled := false
    var frame := 0
    var opacity := 1.0
    var reduced := false
    var progress := 0.0
    var paint_frame: Callable

    func hemisphere_span_rad() -> float:
        return ARC_HALF_SPAN * 2.0

    func _process(delta: float) -> void:
        var player: Node = owner_ref.get_ref()
        if not is_instance_valid(player) or player.is_queued_for_deletion() or player.death_timer > 0:
            visible = false
            queue_free()
            return
        var step := minf(maxf(0.0, delta), 0.032) if is_finite(delta) else 0.0
        if sampled: age += step
        else: sampled = true
        reduced = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true))
        if family == "raise":
            direction = player.facing
            if player.guard_timer <= 0:
                visible = false
                queue_free()
                return
            var elapsed: float = player.guard_initial_duration - player.guard_timer
            progress = clampf(elapsed / maxf(0.01, float(player.guard_initial_duration)), 0.0, 1.0)
            frame = 2 if reduced else (mini(3, int(elapsed * 30)) if player.guard_timer >= .05 else 4 + mini(1, int((.05 - player.guard_timer) * 40)))
            opacity = .65 if reduced else .9
        else:
            var duration := .22 if family == "perfect" else .18
            if age >= duration:
                queue_free()
                return
            progress = clampf(age / duration, 0.0, 1.0)
            frame = 3 if reduced else mini(5, int(age * 6 / duration))
            opacity = (.55 if reduced else .9) * clampf((duration - age) / .06, 0, 1)
        queue_redraw()

    func _crescent_polygon(origin: Vector2, inner_r: float, outer_r: float, half_span: float, segments: int = 12) -> PackedVector2Array:
        var pts := PackedVector2Array()
        for i in segments + 1:
            var u := float(i) / float(segments)
            var a := lerpf(-half_span, half_span, u)
            var taper := sin(u * PI)
            var r := lerpf(inner_r + 1.5, outer_r, 0.25 + 0.75 * taper)
            pts.append(origin + Vector2(cos(a), sin(a)) * r)
        for i in range(segments, -1, -1):
            var u := float(i) / float(segments)
            var a := lerpf(-half_span, half_span, u)
            pts.append(origin + Vector2(cos(a), sin(a)) * inner_r)
        return pts

    func _draw_ward_back(draw_dir: int) -> void:
        var sx := -1.0 if draw_dir < 0 else 1.0
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
        var base_r := 38.0 if family == "raise" else (41.0 if family == "perfect" else 35.0)
        var inner_r := base_r - 10.5
        # Forged directional bronze crescent ward body strictly on the facing hemisphere.
        var body_tint := PAL_BRONZE_DEEP if family != "block" else PAL_RIM_DARK
        var body_alpha := opacity * (0.28 if reduced else 0.44)
        var crescent := _crescent_polygon(WARD_ORIGIN, inner_r, base_r, ARC_HALF_SPAN, 12)
        draw_colored_polygon(crescent, Color(body_tint, body_alpha))
        # Forged concentric acoustic ribs strictly within the facing crescent.
        var rib_tint := PAL_GOLD if family == "perfect" else (PAL_BRONZE_COLD if family == "block" else PAL_BRONZE)
        draw_arc(WARD_ORIGIN, inner_r + 3.0, -ARC_HALF_SPAN * 0.88, ARC_HALF_SPAN * 0.88, 16, Color(rib_tint, opacity * 0.52), 1.3)
        draw_arc(WARD_ORIGIN, base_r - 3.2, -ARC_HALF_SPAN * 0.92, ARC_HALF_SPAN * 0.92, 16, Color(rib_tint, opacity * 0.62), 1.4)
        if not reduced:
            if family == "block":
                # Cold-bronze directional impact ripple expanding strictly on the front hemisphere.
                var ripple_r := lerpf(32.0, 54.0, 1.0 - pow(1.0 - progress, 2.2))
                draw_arc(WARD_ORIGIN, ripple_r, -ARC_HALF_SPAN * 0.95, ARC_HALF_SPAN * 0.95, 18, Color(PAL_BRONZE_COLD, opacity * 0.78), 2.2)
                draw_arc(WARD_ORIGIN, ripple_r * 0.86, -ARC_HALF_SPAN * 0.82, ARC_HALF_SPAN * 0.82, 16, Color(PAL_BRONZE_ICE, opacity * 0.55), 1.2)
            elif family == "perfect":
                # Twin auric bell-resonance overtone arcs strictly on the facing hemisphere.
                var ease_out := 1.0 - pow(1.0 - progress, 2.4)
                var outer_wave := lerpf(34.0, 62.0, ease_out)
                var inner_wave := lerpf(26.0, 49.0, ease_out)
                draw_arc(WARD_ORIGIN, outer_wave, -ARC_HALF_SPAN, ARC_HALF_SPAN, 20, Color(PAL_GOLD, opacity * 0.85), 2.6)
                draw_arc(WARD_ORIGIN, inner_wave, -ARC_HALF_SPAN * 0.90, ARC_HALF_SPAN * 0.90, 18, Color(PAL_IVORY, opacity * 0.74), 1.6)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    func _draw_ward_front(draw_dir: int) -> void:
        var sx := -1.0 if draw_dir < 0 else 1.0
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
        var base_r := 38.0 if family == "raise" else (41.0 if family == "perfect" else 35.0)
        var rim_tint := PAL_GOLD if family == "perfect" else (PAL_BRONZE_ICE if family == "block" else PAL_BRONZE)
        var hi_tint := PAL_IVORY if family == "perfect" else (PAL_BRONZE_ICE if family == "block" else PAL_GOLD)

        # Forged outer bronze crescent rim & crown highlight strictly on facing hemisphere.
        draw_arc(WARD_ORIGIN, base_r, -ARC_HALF_SPAN, ARC_HALF_SPAN, 20, Color(rim_tint, opacity * (0.65 if reduced else 0.92)), 2.0)
        draw_arc(WARD_ORIGIN, base_r + 1.4, -0.58, 0.58, 12, Color(hi_tint, opacity * (0.45 if reduced else 0.85)), 1.2)

        # 5 runic rim notches & forged acoustic ribs spaced along the facing crescent.
        for i in 5:
            var a := lerpf(-0.88, 0.88, float(i) / 4.0)
            var dir := Vector2(cos(a), sin(a))
            var perp := Vector2(-dir.y, dir.x)
            var inner_p := WARD_ORIGIN + dir * (base_r - 7.5)
            var outer_p := WARD_ORIGIN + dir * (base_r + 3.2)
            draw_line(inner_p, outer_p, Color(hi_tint if i == 2 else rim_tint, opacity * (0.62 if reduced else 0.88)), 1.4 if i == 2 else 1.1)
            if i != 2:
                var chev_tip := WARD_ORIGIN + dir * (base_r + 5.0)
                draw_polyline(PackedVector2Array([outer_p + perp * 2.4, chev_tip, outer_p - perp * 2.4]), Color(rim_tint, opacity * 0.72), 1.0)

        # Central forged bell-boss diamond at the nose of the facing shield.
        var boss := WARD_ORIGIN + Vector2(base_r + 0.5, 0.0)
        var b_sz := 4.4 if family == "perfect" else 3.4
        var boss_poly := PackedVector2Array([boss + Vector2(0, -b_sz), boss + Vector2(b_sz * 0.85, 0), boss + Vector2(0, b_sz), boss + Vector2(-b_sz * 0.85, 0)])
        draw_colored_polygon(boss_poly, Color(hi_tint, opacity * (0.70 if reduced else 0.95)))

        if not reduced:
            if family == "block":
                # Cold-bronze deflection streaks glancing forward/up/down off the bell boss.
                for k: float in [-1.0, 0.0, 1.0]:
                    var r_ang: float = k * 0.58
                    var r_dir := Vector2(cos(r_ang), sin(r_ang))
                    var s0 := boss + r_dir * lerpf(2.0, 10.0, progress)
                    var s1 := boss + r_dir * lerpf(11.0, 26.0, progress)
                    draw_line(s0, s1, Color(PAL_BRONZE_ICE, opacity * 0.88), 1.5)
            elif family == "perfect":
                # Brilliant auric bell-resonance directional cross-flare anchored at the front boss.
                var v_len := lerpf(48.0, 18.0, progress)
                var h_fwd := lerpf(38.0, 14.0, progress)
                var h_back := lerpf(16.0, 6.0, progress)
                var w := lerpf(4.4, 1.5, progress)
                var v_flare := PackedVector2Array([boss + Vector2(0, -v_len), boss + Vector2(w, 0), boss + Vector2(0, v_len), boss + Vector2(-w, 0)])
                var h_flare := PackedVector2Array([boss + Vector2(-h_back, 0), boss + Vector2(0, -w), boss + Vector2(h_fwd, 0), boss + Vector2(0, w)])
                draw_colored_polygon(h_flare, Color(PAL_GOLD, opacity * 0.88))
                draw_colored_polygon(v_flare, Color(PAL_IVORY, opacity * 0.95))
                # Diagonal forward harmonic chimes (stay strictly on the front side of the shield).
                for sy: float in [-1.0, 1.0]:
                    var diag_dir := Vector2(0.74, sy * 0.67)
                    draw_line(boss + diag_dir * 4.0, boss + diag_dir * lerpf(28.0, 12.0, progress), Color(PAL_GOLD, opacity * 0.82), 1.4)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    func _draw() -> void:
        var player: Node = owner_ref.get_ref()
        if not is_instance_valid(player) or player.death_timer > 0 or (family == "raise" and player.guard_timer <= 0):
            return
        var draw_dir: int = player.facing if family == "raise" else direction
        _draw_ward_back(draw_dir)
        paint_frame.call(self, family, frame, draw_dir, opacity)
        _draw_ward_front(draw_dir)
