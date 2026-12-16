extends RefCounted
## Presentation only. The Player owns the paid reservation and every settlement.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_heal/player_heal.png")
const FAMILIES := ["channel", "complete", "interrupt"]
const COUNTS := [8, 6, 6]

const PAL_INK := Color("091719")
const PAL_IVORY := Color("f7ecd6")
const PAL_GOLD := Color("f0cf7b")
const PAL_CRIMSON_DEEP := Color("631823")
const PAL_CRIMSON := Color("e45258")
const PAL_CRIMSON_GLINT := Color("ffd4c2")
const PAL_BELL_DEEP := Color("593e18")
const PAL_BELL := Color("e6b860")
const PAL_BELL_GLINT := Color("fff0c2")
const PAL_SALT_DEEP := Color("1c4d5b")
const PAL_SALT := Color("84e4ee")
const PAL_SALT_GLINT := Color("e6fbff")

static func frame_rect(family: String, frame: int) -> Rect2:
    var row := FAMILIES.find(family)
    return Rect2(frame * 192, row * 192, 192, 192) if row >= 0 and frame >= 0 and frame < COUNTS[row] else Rect2()

static func resolve_crest_id(player: Node) -> String:
    return HealVisual._resolve_crest_id(player)

static func paint(host: Node2D, family: String, frame: int, direction: int, alpha: float, scale_factor: float = 1.0) -> void:
    var size := (108.0 if family == "channel" else 112.0) * scale_factor
    host.draw_set_transform(Vector2.ZERO,0,Vector2(direction,1))
    host.draw_texture_rect_region(ATLAS,Rect2(-size/2,-size/2,size,size),frame_rect(family,frame),Color(1,1,1,alpha))
    host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func clear(player: Node) -> void:
    for node in player.get_children():
        if node.has_meta("player_heal_art"):
            node.visible = false
            node.queue_free()

static func start(player: Node2D) -> Node2D: return _attach(player,"channel")
static func completed(player: Node2D) -> Node2D: return _attach(player,"complete")
static func interrupted(player: Node2D) -> Node2D: return _attach(player,"interrupt")

static func _attach(player: Node2D, family: String) -> Node2D:
    clear(player)
    var node := HealVisual.new()
    node.set_meta("player_heal_art",true)
    node.name = "PlayerHealArt_" + family
    node.family = family
    node.owner_ref = weakref(player)
    node.reservation = player.heal_reservation_generation
    node.direction = player.facing
    node.crest_id = resolve_crest_id(player)
    node.position = Vector2(0,-42)
    node.z_index = 45
    node.paint_frame = paint
    node.reduced = not bool(player.get_meta("accessibility",{}).get("flash_enabled",true))
    node.update_opacity()
    if node.reduced: node.frame = 2 if family == "channel" else 3
    return node if POLICY.attach_secondary(player,node,&"state",player) else null

class HealVisual extends Node2D:
    var owner_ref: WeakRef
    var reservation := 0
    var family := "channel"
    var direction := 1
    var crest_id := "crimson"
    var frame := 0
    var opacity := 0.5
    var progress := 0.0
    var draw_scale := 1.0
    var age := 0.0
    var sampled := false
    var reduced := false
    var paint_frame: Callable

    static func _resolve_crest_id(player: Node) -> String:
        if not is_instance_valid(player):
            return "crimson"
        if "build_system" in player:
            var bs: Variant = player.get("build_system")
            if bs != null and "state" in bs:
                var st: Variant = bs.get("state")
                if st is Dictionary:
                    var crest := String(st.get("crest", ""))
                    if crest in ["crimson", "bell", "salt"]:
                        return crest
        if "build_profile" in player:
            var prof: Variant = player.get("build_profile")
            if prof is Dictionary:
                var crest := String(prof.get("crest_id", ""))
                if crest in ["crimson", "bell", "salt"]:
                    return crest
        return "crimson"

    static func _crest_palette(id: String) -> Dictionary:
        if id == "bell":
            return {"deep": PAL_BELL_DEEP, "main": PAL_BELL, "glint": PAL_BELL_GLINT}
        if id == "salt":
            return {"deep": PAL_SALT_DEEP, "main": PAL_SALT, "glint": PAL_SALT_GLINT}
        return {"deep": PAL_CRIMSON_DEEP, "main": PAL_CRIMSON, "glint": PAL_CRIMSON_GLINT}

    func update_opacity() -> void:
        if family == "channel":
            if reduced:
                opacity = 0.34
                draw_scale = 1.0
            else:
                opacity = lerpf(0.48, 0.76, progress)
                draw_scale = lerpf(1.08, 0.94, progress)
        else:
            opacity = 0.4 if reduced else 0.75
            draw_scale = 1.0

    func valid_owner(player: Node) -> bool:
        if not is_instance_valid(player) or player.is_queued_for_deletion() or player.death_timer > 0: return false
        return family != "channel" or (player.heal_timer > 0 and player.heal_reserved_cost > 0 and player.heal_reservation_generation == reservation)

    func _process(delta: float) -> void:
        var player: Node = owner_ref.get_ref()
        if not valid_owner(player):
            visible = false; queue_free(); return
        reduced = not bool(player.get_meta("accessibility",{}).get("flash_enabled",true))
        crest_id = _resolve_crest_id(player)
        var step := minf(maxf(0.0, delta), 0.032) if is_finite(delta) else 0.0
        if family == "channel":
            progress = clampf(1.0 - player.heal_timer / maxf(player.heal_duration, 0.01), 0.0, 1.0)
            update_opacity()
            frame = 2 if reduced else (mini(1,int(progress/.075)) if progress < .15 else (2 + int((progress-.15)/.7*8)%4 if progress < .85 else 6 + mini(1,int((progress-.85)/.075))))
        else:
            update_opacity()
            if sampled: age += step
            else: sampled = true
            var duration := .30 if family == "complete" else .24
            if age >= duration: visible = false; queue_free(); return
            progress = clampf(age / duration, 0.0, 1.0)
            frame = 3 if reduced else mini(5,int(age*6/duration))
            opacity *= clampf((duration-age)/.08,0,1)
        queue_redraw()

    func _draw_helix_ribbon(pal: Dictionary, phase_offset: float, is_front: bool, alpha: float) -> void:
        var main_tint: Color = pal["main"]
        var glint_tint: Color = pal["glint"]
        var deep_tint: Color = pal["deep"]
        var tighten := lerpf(1.0, 0.46, progress)
        var rx := 40.0 * tighten
        var ry := lerpf(42.0, 29.0, progress)
        var spin := progress * TAU * 1.45 + phase_offset
        var pts := PackedVector2Array()
        var steps := 14
        for i in steps + 1:
            var u := float(i) / float(steps)
            var t := lerpf(-1.0, 1.0, u)
            var env := sin(u * PI)
            # Converging figure-eight / double-helix Bind ribbon around the silhouette.
            var ang := u * TAU * 1.15 + spin
            var x := sin(ang) * rx * (0.45 + 0.55 * env) * float(direction)
            var y := t * ry + sin(ang * 2.0) * 5.0 * tighten
            pts.append(Vector2(x, y))
        if is_front:
            draw_polyline(pts, Color(main_tint, alpha * 0.78), 2.2)
            draw_polyline(pts, Color(glint_tint, alpha * 0.90), 1.05)
        else:
            draw_polyline(pts, Color(deep_tint, alpha * 0.65), 3.0)
            draw_polyline(pts, Color(main_tint, alpha * 0.48), 1.4)

    func _draw_suture_needles(pal: Dictionary, alpha: float) -> void:
        var main_tint: Color = pal["main"]
        var glint_tint: Color = pal["glint"]
        var orbit_r := lerpf(44.0, 20.0, progress)
        var base_spin := progress * TAU * 1.25 * float(direction)
        for i in 4:
            var ang := base_spin + float(i) * (PI * 0.5) + 0.35
            var pos := Vector2(cos(ang) * orbit_r, sin(ang) * orbit_r * 0.76)
            var inward := (-pos).normalized()
            var perp := Vector2(-inward.y, inward.x)
            var tip := pos + inward * 8.5
            var tail := pos - inward * 6.5
            var needle := PackedVector2Array([tip, pos + perp * 2.1, tail, pos - perp * 2.1])
            draw_colored_polygon(needle, Color(PAL_IVORY, alpha * 0.92))
            draw_line(tail, tail - inward * 9.0, Color(main_tint, alpha * 0.72), 1.1)
            draw_line(pos, tip, Color(glint_tint, alpha * 0.95), 1.0)

    func _draw_bind_back(pal: Dictionary) -> void:
        var main_tint: Color = pal["main"]
        var deep_tint: Color = pal["deep"]
        if reduced:
            # Calm low-alpha static suture ring without bright flash.
            var r := 29.0 if family == "channel" else 32.0
            draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(main_tint, opacity * 0.40), 1.6)
            draw_arc(Vector2.ZERO, r * 0.74, 0.0, TAU, 20, Color(PAL_IVORY, opacity * 0.24), 1.0)
            return
        if family == "channel":
            var cocoon_r := lerpf(36.0, 22.0, progress)
            draw_arc(Vector2.ZERO, cocoon_r, 0.0, TAU, 24, Color(deep_tint, opacity * 0.34), 2.4)
            _draw_helix_ribbon(pal, PI, false, opacity)
        elif family == "complete":
            var ease_out := 1.0 - pow(1.0 - progress, 2.5)
            var ring_r := lerpf(18.0, 52.0, ease_out)
            draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(main_tint, opacity * 0.55), 3.0)
        else:
            # Interrupt: broken collapsing ring shards behind the torn cel.
            var spread := lerpf(24.0, 38.0, progress)
            for k in 3:
                var start_a := float(k) * (TAU / 3.0) + 0.25 + progress * 0.4
                draw_arc(Vector2.ZERO, spread, start_a, start_a + 1.15, 10, Color(PAL_CRIMSON_DEEP, opacity * 0.60), 2.0)

    func _draw_bind_front(pal: Dictionary) -> void:
        if reduced:
            return
        var main_tint: Color = pal["main"]
        var glint_tint: Color = pal["glint"]
        if family == "channel":
            _draw_helix_ribbon(pal, 0.0, true, opacity)
            _draw_suture_needles(pal, opacity)
            # Tightening horizontal silk-tension cinch ring around the cocoon core.
            var cinch_r := lerpf(34.0, 15.5, progress)
            var cinch_a := opacity * lerpf(0.45, 0.92, progress)
            draw_arc(Vector2.ZERO, cinch_r, 0.0, TAU, 24, Color(glint_tint, cinch_a), 1.2)
        elif family == "complete":
            var ease_out := 1.0 - pow(1.0 - progress, 2.5)
            var ring_r := lerpf(16.0, 54.0, ease_out)
            var fade := 1.0 - progress
            # Expanding silk-weave mend ring with 4 cardinal suture diamond clasps.
            draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(PAL_GOLD, opacity * 0.88), 1.8)
            draw_arc(Vector2.ZERO, ring_r * 0.80, 0.0, TAU, 24, Color(PAL_IVORY, opacity * 0.65), 1.1)
            for i in 4:
                var a := float(i) * (PI * 0.5)
                var c := Vector2(cos(a), sin(a)) * ring_r
                var ds := 3.6 * (0.55 + 0.45 * fade)
                var dia := PackedVector2Array([c + Vector2(0, -ds), c + Vector2(ds * 0.7, 0), c + Vector2(0, ds), c + Vector2(-ds * 0.7, 0)])
                draw_colored_polygon(dia, Color(PAL_IVORY, opacity * 0.92))
            # Crisp ivory-gold suture cross-flare peaking on Bind completion.
            var flare_h := lerpf(42.0, 16.0, progress)
            var flare_v := lerpf(54.0, 20.0, progress)
            var w := lerpf(4.2, 1.4, progress)
            var h_spike := PackedVector2Array([Vector2(-flare_h, 0), Vector2(0, -w), Vector2(flare_h, 0), Vector2(0, w)])
            var v_spike := PackedVector2Array([Vector2(0, -flare_v), Vector2(w, 0), Vector2(0, flare_v), Vector2(-w, 0)])
            draw_colored_polygon(h_spike, Color(PAL_GOLD, opacity * 0.82))
            draw_colored_polygon(v_spike, Color(PAL_IVORY, opacity * 0.92))
            var diag := flare_h * 0.52
            draw_line(Vector2(-diag, -diag), Vector2(diag, diag), Color(glint_tint, opacity * 0.72), 1.2)
            draw_line(Vector2(-diag, diag), Vector2(diag, -diag), Color(glint_tint, opacity * 0.72), 1.2)
        else:
            # Interrupt: snapped frayed crimson thread splinters recoiling outward.
            var dir_x := float(direction)
            for i in 6:
                var ang := (float(i) / 6.0) * TAU + 0.32 * dir_x
                var radial := Vector2(cos(ang), sin(ang))
                var perp := Vector2(-radial.y, radial.x)
                var start_r := lerpf(12.0, 26.0, progress)
                var end_r := lerpf(26.0, 56.0, progress)
                var kink := (1.0 if i % 2 == 0 else -1.0) * lerpf(6.0, 3.0, progress)
                var p0 := radial * start_r
                var p1 := radial * ((start_r + end_r) * 0.5) + perp * kink
                var p2 := radial * end_r - perp * (kink * 0.4)
                draw_polyline(PackedVector2Array([p0, p1, p2]), Color(PAL_CRIMSON, opacity * 0.92), 1.8)
                draw_polyline(PackedVector2Array([p0, p1]), Color(PAL_CRIMSON_GLINT, opacity * 0.75), 0.9)
            for j in 4:
                var sang := float(j) * (PI * 0.5) + 0.65
                var sc := Vector2(cos(sang), sin(sang)) * lerpf(16.0, 46.0, progress)
                var shard := PackedVector2Array([sc + Vector2(0, -3.2), sc + Vector2(2.4, 0), sc + Vector2(0, 3.2), sc + Vector2(-2.4, 0)])
                draw_colored_polygon(shard, Color(PAL_CRIMSON_GLINT, opacity * 0.82))

    func _draw() -> void:
        var player: Node = owner_ref.get_ref()
        if not valid_owner(player):
            return
        var pal := _crest_palette(crest_id)
        _draw_bind_back(pal)
        paint_frame.call(self,family,frame,direction,opacity,draw_scale)
        _draw_bind_front(pal)
