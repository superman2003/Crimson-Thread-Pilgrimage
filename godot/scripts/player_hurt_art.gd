extends RefCounted
## Accepted damage and the Player's existing death/reveal clocks own these cosmetics.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ATLAS := preload("res://assets/vfx/player_hurt/player_hurt.png")
const FAMILIES := ["hurt_snap","death_unweave","respawn_weave"]
const COUNTS := [6,8,8]

const PAL_INK := Color("091719")
const PAL_PORCELAIN := Color("f2e6cf")
const PAL_PORCELAIN_SHADE := Color("bfb099")
const PAL_CRIMSON_DEEP := Color("691824")
const PAL_CRIMSON := Color("e24b52")
const PAL_CRIMSON_GLINT := Color("ffcab8")
const PAL_GOLD := Color("f0ce7a")
const PAL_IVORY := Color("fbf2dc")

static func frame_rect(family:String,frame:int) -> Rect2:
    var row:=FAMILIES.find(family)
    return Rect2(frame*192,row*192,192,192) if row>=0 and frame>=0 and frame<COUNTS[row] else Rect2()

static func paint(host:Node2D,family:String,frame:int,direction:int,alpha:float) -> void:
    var size:=94.0 if family=="hurt_snap" else (124.0 if family=="death_unweave" else 118.0)
    host.draw_set_transform(Vector2.ZERO,0,Vector2(direction,1))
    host.draw_texture_rect_region(ATLAS,Rect2(-size/2,-size/2,size,size),frame_rect(family,frame),Color(1,1,1,alpha))
    host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func clear(player:Node) -> void:
    if player.is_inside_tree():
        for node in player.get_tree().get_nodes_in_group(POLICY.SECONDARY_GROUP):
            if node.has_meta("player_hurt_art") and node.owner_ref.get_ref()==player:
                node.visible=false;node.queue_free()
    else:
        for node in player.get_children():
            if node.has_meta("player_hurt_art"):node.visible=false;node.queue_free()

static func hurt(player:Node2D,source_position:Vector2) -> Node2D:
    var away:=signi(player.global_position.x-source_position.x)
    return _attach(player,"hurt_snap",away if away!=0 else -player.facing)

static func died(player:Node2D) -> Node2D:return _attach(player,"death_unweave",player.facing)
static func respawned(player:Node2D) -> Node2D:return _attach(player,"respawn_weave",player.facing)

static func _attach(player:Node2D,family:String,direction:int) -> Node2D:
    if not player.is_inside_tree() or player.is_queued_for_deletion():return null
    clear(player)
    var node:=HurtVisual.new()
    node.set_meta("player_hurt_art",true);node.name="PlayerHurtArt_"+family
    node.owner_ref=weakref(player);node.family=family;node.direction=direction;node.paint_frame=paint
    node.timer_total=float(player.death_timer) if family=="death_unweave" else (float(player.respawn_reveal_timer) if family=="respawn_weave" else .25)
    node.z_index=75
    node.reduced=not bool(player.get_meta("accessibility",{}).get("flash_enabled",true));node.update_opacity()
    if node.reduced:node.frame=3
    # Hurt is a world hit anchor, matching the old detached thread sparks.
    var host:Node=player.get_parent() if family=="hurt_snap" else player
    if not POLICY.attach_secondary(host,node,&"state",player):return null
    if family=="hurt_snap":node.global_position=player.global_position+Vector2(0,-34)
    else:node.position=Vector2(0,-42)
    return node

class HurtVisual extends Node2D:
    var owner_ref:WeakRef
    var family:="hurt_snap"
    var direction:=1
    var timer_total:=.25
    var frame:=0
    var opacity:=.8
    var age:=0.0
    var progress:=0.0
    var sampled:=false
    var reduced:=false
    var paint_frame:Callable

    func update_opacity() -> void:opacity=(.4 if reduced else .8) if family=="hurt_snap" else (.35 if reduced else .65)

    func valid_owner(player:Node) -> bool:
        if not is_instance_valid(player) or player.is_queued_for_deletion():return false
        if family=="death_unweave":return player.death_timer>0
        if family=="respawn_weave":return player.death_timer<=0 and player.respawn_reveal_timer>0 and player.hp>0
        return player.death_timer<=0 and player.hp>0

    func _process(delta:float) -> void:
        var player:Node=owner_ref.get_ref()
        if not valid_owner(player):visible=false;queue_free();return
        reduced=not bool(player.get_meta("accessibility",{}).get("flash_enabled",true));update_opacity()
        var step:=minf(maxf(0.0,delta),0.032) if is_finite(delta) else 0.0
        if family=="hurt_snap":
            if sampled:age+=step
            else:sampled=true
            if age>=.25:visible=false;queue_free();return
            progress=clampf(age/.25,0.0,1.0)
            frame=3 if reduced else mini(5,int(age*6/.25))
            opacity*=clampf((.25-age)/.06,0,1)
        else:
            var remaining:float=player.death_timer if family=="death_unweave" else player.respawn_reveal_timer
            progress=clampf(1.0-remaining/maxf(.001,timer_total),0.0,1.0)
            frame=3 if reduced else mini(7,int(progress*8))
        queue_redraw()

    func _draw_hurt_snap(p: float) -> void:
        var dir_x := -1.0 if direction < 0 else 1.0
        if reduced:
            # Calm static low-alpha mask crack chevron along recoil direction.
            draw_polyline(PackedVector2Array([Vector2(-6.0 * dir_x, -12.0), Vector2(8.0 * dir_x, 0.0), Vector2(-6.0 * dir_x, 12.0)]), Color(PAL_CRIMSON, opacity * 0.60), 1.6)
            return
        var ease_out := 1.0 - pow(1.0 - p, 2.4)
        # Hairline porcelain mask fracture near impact origin fading swiftly.
        if p < 0.65:
            var crack_a := opacity * (1.0 - p / 0.65)
            draw_polyline(PackedVector2Array([Vector2(-4.0 * dir_x, -14.0), Vector2(2.0 * dir_x, -4.0), Vector2(-3.0 * dir_x, 3.0), Vector2(4.0 * dir_x, 13.0)]), Color(PAL_INK, crack_a * 0.85), 2.4)
            draw_polyline(PackedVector2Array([Vector2(-4.0 * dir_x, -14.0), Vector2(2.0 * dir_x, -4.0), Vector2(-3.0 * dir_x, 3.0), Vector2(4.0 * dir_x, 13.0)]), Color(PAL_PORCELAIN, crack_a * 0.90), 1.1)
        # 5 directional porcelain mask-shards flying outward along recoil vector.
        var shard_angles := [-0.88, -0.42, 0.04, 0.44, 0.82]
        for i in shard_angles.size():
            var ang: float = shard_angles[i]
            var vel := Vector2(cos(ang) * dir_x, sin(ang))
            var dist := lerpf(10.0, 48.0 + float(i % 2) * 10.0, ease_out)
            var sc := vel * dist + Vector2(0.0, 6.0 * p * p)
            var rot := ang + p * (2.6 if i % 2 == 0 else -2.2) * dir_x
            var c_r := cos(rot)
            var s_r := sin(rot)
            var sz := lerpf(5.8, 3.4, p)
            var pts := PackedVector2Array([
                sc + Vector2(-sz * c_r, -sz * s_r),
                sc + Vector2(sz * 0.85 * c_r - sz * 0.55 * s_r, sz * 0.85 * s_r + sz * 0.55 * c_r),
                sc + Vector2(sz * 0.35 * c_r + sz * 0.65 * s_r, sz * 0.35 * s_r - sz * 0.65 * c_r),
            ])
            draw_colored_polygon(pts, Color(PAL_PORCELAIN if i % 2 == 0 else PAL_PORCELAIN_SHADE, opacity * 0.92))
            pts.append(pts[0])
            draw_polyline(pts, Color(PAL_INK, opacity * 0.75), 0.9)
        # 4 snapped crimson-silk recoil whip vectors trailing outward.
        var whip_angles := [-0.62, -0.18, 0.24, 0.64]
        for j in whip_angles.size():
            var wa: float = whip_angles[j]
            var wdir := Vector2(cos(wa) * dir_x, sin(wa))
            var wperp := Vector2(-wdir.y, wdir.x)
            var d0 := lerpf(8.0, 22.0, ease_out)
            var d1 := lerpf(24.0, 56.0, ease_out)
            var kink := (5.5 if j % 2 == 0 else -5.5) * (1.0 - 0.5 * p)
            var p0 := wdir * d0
            var p1 := wdir * ((d0 + d1) * 0.52) + wperp * kink
            var p2 := wdir * d1 - wperp * (kink * 0.45)
            draw_polyline(PackedVector2Array([p0, p1, p2]), Color(PAL_CRIMSON, opacity * 0.92), 1.9)
            draw_polyline(PackedVector2Array([p0, p1]), Color(PAL_CRIMSON_GLINT, opacity * 0.72), 0.95)

    func _draw_death_unweave(p: float) -> void:
        # Unravelling upward crimson-ivory thread wisps along the real death clock.
        var effective_p := 0.45 if reduced else p
        var wisp_count := 4 if reduced else 6
        var alpha_scale := 0.55 if reduced else 0.92
        for i in wisp_count:
            var lane := lerpf(-22.0, 22.0, float(i) / float(maxi(1, wisp_count - 1)))
            var rise := lerpf(8.0, 62.0, effective_p) + float(i % 3) * 6.0
            var base_y := lerpf(22.0, -4.0, effective_p)
            var pts := PackedVector2Array()
            for step_i in 6:
                var u := float(step_i) / 5.0
                var y := base_y - rise * u
                var sway := sin(u * PI * 2.0 + effective_p * 5.0 + float(i) * 1.3) * (5.5 + 3.5 * u)
                var x := lane * (1.0 - 0.25 * effective_p) + sway
                pts.append(Vector2(x, y))
            var tint := PAL_CRIMSON if i % 2 == 0 else PAL_PORCELAIN
            draw_polyline(pts, Color(tint, opacity * alpha_scale), 1.5 if i % 2 == 0 else 1.1)
            if not reduced:
                var tip := pts[pts.size() - 1]
                var knot := PackedVector2Array([tip + Vector2(0, -2.6), tip + Vector2(2.0, 0), tip + Vector2(0, 2.6), tip + Vector2(-2.0, 0)])
                draw_colored_polygon(knot, Color(PAL_CRIMSON_GLINT if i % 2 == 0 else PAL_IVORY, opacity * 0.85))

    func _draw_respawn_weave(p: float) -> void:
        # Converging golden-crimson loom threads re-knitting the silhouette.
        var effective_p := 0.55 if reduced else p
        var ease_in_out := effective_p * effective_p * (3.0 - 2.0 * effective_p)
        var alpha_scale := 0.52 if reduced else 0.92
        var span_x := lerpf(46.0, 8.0, ease_in_out)
        # Vertical outer warp guides closing around silhouette.
        for side: float in [-1.0, 1.0]:
            var wx: float = side * span_x
            draw_line(Vector2(wx, -36.0), Vector2(wx, 34.0), Color(PAL_GOLD, opacity * alpha_scale * 0.55), 1.1)
        # 6 converging shuttle loom threads re-knitting torso horizontally & diagonally.
        var strand_count := 4 if reduced else 6
        for i in strand_count:
            var y := lerpf(-28.0, 26.0, float(i) / float(maxi(1, strand_count - 1)))
            var side := -1.0 if i % 2 == 0 else 1.0
            var outer_x := side * lerpf(54.0, 14.0, ease_in_out)
            var inner_x := -side * lerpf(4.0, 10.0, ease_in_out)
            var arch := sin(effective_p * PI) * (6.0 if i % 2 == 0 else -6.0)
            var mid := Vector2((outer_x + inner_x) * 0.5, y + arch)
            var tint := PAL_GOLD if i % 2 == 0 else PAL_CRIMSON
            draw_polyline(PackedVector2Array([Vector2(outer_x, y - 4.0 * side), mid, Vector2(inner_x, y)]), Color(tint, opacity * alpha_scale), 1.5)
            if not reduced:
                draw_line(mid, Vector2(inner_x, y), Color(PAL_IVORY, opacity * 0.80), 0.9)
        # Central re-knitted suture diamond tightening as reveal finishes.
        if not reduced:
            var d_r := lerpf(11.0, 4.5, ease_in_out)
            var core := PackedVector2Array([Vector2(0, -d_r), Vector2(d_r * 0.72, 0), Vector2(0, d_r), Vector2(-d_r * 0.72, 0)])
            draw_colored_polygon(core, Color(PAL_GOLD, opacity * 0.65))
            core.append(core[0])
            draw_polyline(core, Color(PAL_IVORY, opacity * 0.92), 1.1)

    func _draw() -> void:
        var player:Node=owner_ref.get_ref()
        if not valid_owner(player):
            return
        var p := progress
        if family == "death_unweave":
            p = clampf(1.0 - float(player.death_timer) / maxf(0.001, timer_total), 0.0, 1.0)
        elif family == "respawn_weave":
            p = clampf(1.0 - float(player.respawn_reveal_timer) / maxf(0.001, timer_total), 0.0, 1.0)
        if family == "death_unweave":
            # Subtle base collapse arc behind cel.
            draw_arc(Vector2(0.0, 18.0), lerpf(26.0, 10.0, 0.45 if reduced else p), 0.0, TAU, 20, Color(PAL_CRIMSON_DEEP, opacity * 0.42), 1.6)
        elif family == "respawn_weave":
            draw_arc(Vector2.ZERO, lerpf(38.0, 16.0, 0.55 if reduced else p), 0.0, TAU, 24, Color(PAL_GOLD, opacity * 0.36), 1.4)
        paint_frame.call(self,family,frame,direction,opacity)
        if family == "hurt_snap":
            _draw_hurt_snap(p)
        elif family == "death_unweave":
            _draw_death_unweave(p)
        else:
            _draw_respawn_weave(p)
