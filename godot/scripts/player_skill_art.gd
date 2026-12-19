extends RefCounted
## Presentation only. Skill costs, movement, damage and control remain outside.
## Renders authored 8-cel skill frames plus zero-GC procedural C04 branch silk-thread filigree overlays.
const POLICY:=preload("res://scripts/combat_visual_policy.gd")
const ATLAS:=preload("res://assets/vfx/player_skills/player_skills.png")
const FAMILIES:=["needle","shockwave","snare"]
const WIDTHS:={"needle":24.0,"shockwave":60.0,"snare":72.0}
const CELL:=192.0
const REDUCED_MAX_ALPHA:=0.40

const IVORY_CORE:=Color(1.0,0.97,0.90,1.0)
const CREST_THREADS:={
    "crimson":Color(0.97,0.22,0.33,1.0),
    "bell":Color(0.96,0.75,0.34,1.0),
    "salt":Color(0.78,0.91,1.0,1.0),
}

static var _quad:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
static var _hex_outer:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
static var _hex_inner:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
static var _rib_pts:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])

static func family_for(payload:Dictionary)->String:
    if not bool(payload.get("skill_effect",false)):return ""
    return String({"projectile":"needle","wave":"shockwave","snare_field":"snare"}.get(String(payload.get("kind","")),""))

static func active_frame(family:String,seconds:float)->int:
    if family=="needle":return int(maxf(0,seconds)*14)%4
    var fps:=24.0 if family=="shockwave" else 12.0
    var frame:=int(maxf(0,seconds)*fps)
    return frame if frame<2 else 2+(frame-2)%4

static func atlas_rect(family:String,frame:int)->Rect2:
    var row:=FAMILIES.find(family)
    if row<0 or frame<0 or frame>7:return Rect2()
    return Rect2(frame*CELL,row*CELL,CELL,CELL)

static func is_reduced_flash_for(host:Node2D)->bool:
    if host==null or not is_instance_valid(host):return false
    var host_a11y:Variant=host.get_meta("accessibility",{})
    if host_a11y is Dictionary and not bool((host_a11y as Dictionary).get("flash_enabled",true)):
        return true
    var owner:Variant=host.get("owner_player")
    if owner is Node and is_instance_valid(owner):
        var p:=owner as Node
        if p.has_method("_reduced_flash_enabled") and bool(p.call("_reduced_flash_enabled")):
            return true
        var prefs:Variant=p.get_meta("accessibility",{})
        if prefs is Dictionary and not bool((prefs as Dictionary).get("flash_enabled",true)):
            return true
        var feel_node:Variant=p.get("feel")
        if feel_node is Object and is_instance_valid(feel_node) and feel_node.get("_flash_enabled")==false:
            return true
    if host.is_inside_tree():
        var a11y:=host.get_tree().root.get_node_or_null("AccessibilityState")
        if a11y!=null and (a11y.get("reduced_flash")==true or a11y.get("flash_enabled")==false):
            return true
    return false

static func should_draw_filigree(host:Node2D)->bool:
    if host==null or not is_instance_valid(host) or host is Terminal:
        return false
    var owner:Variant=host.get("owner_player")
    if owner is Node and is_instance_valid(owner) and (owner as Node).has_method("_crest"):
        return true
    var payload:Variant=host.get("payload")
    if payload is Dictionary:
        var d:=payload as Dictionary
        if d.has("branch") or d.has("variant") or d.has("crest_id") or bool(d.get("filigree_overlay",false)) or bool(d.get("empowered",false)) or not String(d.get("practice_skill_id","")).is_empty():
            return true
    return false

static func resolve_crest(host:Node2D)->String:
    if host!=null and is_instance_valid(host):
        var payload:Variant=host.get("payload")
        if payload is Dictionary and (payload as Dictionary).has("crest_id"):
            var explicit:=String((payload as Dictionary).get("crest_id","crimson"))
            if CREST_THREADS.has(explicit):return explicit
        var owner:Variant=host.get("owner_player")
        if owner is Node and is_instance_valid(owner):
            var p:=owner as Node
            if p.has_method("_crest"):
                var c:=String(p.call("_crest"))
                if CREST_THREADS.has(c):return c
    return "crimson"

static func resolve_branch(host:Node2D,family:String)->String:
    if host==null or not is_instance_valid(host):return ""
    var payload:Variant=host.get("payload")
    if payload is Dictionary:
        var d:=payload as Dictionary
        if d.has("branch"):
            var explicit_b:=String(d.get("branch",""))
            return explicit_b if explicit_b in ["a","b"] else ""
        if d.has("variant"):
            var explicit_v:=String(d.get("variant",""))
            return explicit_v if explicit_v in ["a","b"] else ""
    var owner:Variant=host.get("owner_player")
    if owner is Node and is_instance_valid(owner):
        var p:=owner as Node
        var active_sk:Variant=p.get("active_skill")
        if active_sk is Dictionary:
            var ad:=active_sk as Dictionary
            if String(ad.get("id",""))==family and ad.has("branch"):
                var ab:=String(ad.get("branch",""))
                return ab if ab in ["a","b"] else ""
        var bs:Variant=p.get("build_system")
        if bs is Object and is_instance_valid(bs) and bs.has_method("skill_branch"):
            var bb:=String(bs.call("skill_branch",family))
            return bb if bb in ["a","b"] else ""
        var sel_sk:Variant=p.get("selected_skill")
        if sel_sk is Dictionary:
            var sd:=sel_sk as Dictionary
            if String(sd.get("id",""))==family and sd.has("branch"):
                var sb:=String(sd.get("branch",""))
                return sb if sb in ["a","b"] else ""
    if payload is Dictionary:
        var pd:=payload as Dictionary
        var rng:=float(pd.get("range",-1.0))
        var dmg:=int(pd.get("damage",-1))
        var dur:=float(pd.get("duration",-1.0))
        var stg:=float(pd.get("stagger",0.0))
        if family=="needle":
            if rng>=520.0 and rng<5000.0:return "a"
            if (rng>0.0 and rng<=320.0) or dmg>=4:return "b"
        elif family=="shockwave":
            if rng>=220.0 and rng<5000.0:return "a"
            if stg>=0.35 or (rng>0.0 and rng<=135.0):return "b"
        elif family=="snare":
            if dur>=1.7 and dur<4.5:return "a"
            if dmg>=3 or (dur>0.0 and dur<=1.05):return "b"
    return ""

static func filigree_profile(host:Node2D,family:String)->Dictionary:
    var enabled:=should_draw_filigree(host)
    var reduced:=is_reduced_flash_for(host)
    var branch:=resolve_branch(host,family) if enabled else ""
    var crest:=resolve_crest(host)
    return {
        "enabled":enabled,
        "family":family,
        "branch":branch,
        "crest":crest,
        "reduced_flash":reduced,
        "max_alpha":REDUCED_MAX_ALPHA if reduced else 0.90,
    }

static func _filigree_col(base:Color,raw_alpha:float,reduced:bool)->Color:
    var cap:=REDUCED_MAX_ALPHA if reduced else 0.92
    return Color(base.r,base.g,base.b,clampf(minf(cap,raw_alpha),0.0,1.0))

static func _draw_diamond(host:Node2D,center:Vector2,angle:float,half_len:float,half_w:float,col:Color)->void:
    var ux:=Vector2(cos(angle),sin(angle))
    var uy:=Vector2(-ux.y,ux.x)
    _quad[0]=center+ux*half_len
    _quad[1]=center+uy*half_w
    _quad[2]=center-ux*half_len
    _quad[3]=center-uy*half_w
    host.draw_colored_polygon(_quad,col)

static func draw_filigree_overlay(host:Node2D,family:String,direction:int,alpha:float=1.0)->void:
    var reduced:=is_reduced_flash_for(host)
    var branch:=resolve_branch(host,family)
    var crest:=resolve_crest(host)
    var thread_col:Color=CREST_THREADS.get(crest,CREST_THREADS["crimson"])
    var raw_elapsed:Variant=host.get("elapsed")
    var t:=float(raw_elapsed) if (raw_elapsed is float or raw_elapsed is int) else 0.0
    var payload:Variant=host.get("payload")
    var empowered:=bool((payload as Dictionary).get("empowered",false)) if payload is Dictionary else false
    var base_a:=alpha*(0.36 if reduced else (0.86 if empowered else 0.76))

    if family=="needle":
        var dir_sign:=-1.0 if direction<0 else 1.0
        host.draw_set_transform(Vector2.ZERO,0.0,Vector2(dir_sign,1.0))
        var tail_len:=42.0 if branch=="a" else (24.0 if branch=="b" else 31.0)
        var tip_x:=16.0 if branch=="a" else 13.0
        var wave:=0.0 if reduced else sin(t*36.0)*1.6
        host.draw_line(Vector2(-tail_len,wave),Vector2(tip_x,0.0),_filigree_col(thread_col,base_a*0.88,reduced),2.4 if branch=="b" else 1.6,true)
        if not reduced:
            host.draw_line(Vector2(-tail_len*0.62,wave*0.5),Vector2(tip_x+2.0,0.0),_filigree_col(IVORY_CORE,base_a*0.94,false),1.05,true)
        if branch=="a":
            # C04 Branch A (远针): streamlined twin aerodynamic long-flight guide filaments + forward range star
            for side in [-1.0,1.0]:
                host.draw_line(Vector2(-tail_len*0.88,side*4.2),Vector2(tip_x-2.0,side*0.8),_filigree_col(thread_col,base_a*0.68,reduced),1.15,true)
            if not reduced:
                _draw_diamond(host,Vector2(tip_x+2.0,0.0),0.0,8.5,1.4,_filigree_col(IVORY_CORE,base_a*0.95,false))
                _draw_diamond(host,Vector2(tip_x+2.0,0.0),PI*0.5,5.5,1.0,_filigree_col(thread_col,base_a*0.85,false))
        elif branch=="b":
            # C04 Branch B (重针): heavy double-barbed spindle core + wide tension cords
            for side in [-1.0,1.0]:
                host.draw_line(Vector2(-18.0,side*6.4),Vector2(tip_x,0.0),_filigree_col(thread_col,base_a*0.86,reduced),1.8,true)
            _draw_diamond(host,Vector2(4.0,0.0),0.0,11.5,3.4,_filigree_col(thread_col,base_a*0.78,reduced))
            if not reduced:
                _draw_diamond(host,Vector2(6.0,0.0),0.0,8.0,1.8,_filigree_col(IVORY_CORE,base_a*0.92,false))
        else:
            if not reduced:
                _draw_diamond(host,Vector2(tip_x,0.0),0.0,6.2,1.2,_filigree_col(IVORY_CORE,base_a*0.88,false))
                _draw_diamond(host,Vector2(tip_x,0.0),PI*0.5,4.2,0.95,_filigree_col(thread_col,base_a*0.78,false))
        host.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
        return

    if family=="shockwave":
        var dir_sign:=-1.0 if direction<0 else 1.0
        host.draw_set_transform(Vector2.ZERO,0.0,Vector2(dir_sign,1.0))
        var pulse:=0.0 if reduced else sin(t*28.0)*2.0
        # Expanding woven harmonic silk-ribs arching with the ground shockwave
        var rib_count:=3 if branch=="b" else 2
        var reach_boost:=8.0 if branch=="a" else (-3.0 if branch=="b" else 0.0)
        for r_idx in range(rib_count):
            var rx:=14.0+float(r_idx)*8.5+reach_boost+pulse*0.5
            var ry_top:=-36.0-float(r_idx)*4.0
            _rib_pts[0]=Vector2(-12.0+float(r_idx)*3.0,2.0)
            _rib_pts[1]=Vector2(rx*0.45,ry_top*0.48)
            _rib_pts[2]=Vector2(rx,ry_top*0.85)
            _rib_pts[3]=Vector2(rx*0.62,ry_top)
            _rib_pts[4]=Vector2(-4.0,ry_top*0.92)
            var rib_col:=IVORY_CORE if (r_idx==0 and not reduced) else thread_col
            var rib_w:=2.2 if (branch=="b" and r_idx==1) else 1.45
            host.draw_polyline(_rib_pts,_filigree_col(rib_col,base_a*(0.88-0.18*float(r_idx)),reduced),rib_w,true)
        # Ground-skimming silk runner line
        var runner_end:=34.0 if branch=="a" else 24.0
        host.draw_line(Vector2(-24.0,3.0),Vector2(runner_end,3.0),_filigree_col(thread_col,base_a*0.82,reduced),1.8,true)
        if branch=="a":
            # C04 Branch A (远波): extended forward chevron silk guides
            host.draw_line(Vector2(10.0,-26.0),Vector2(34.0,-15.0),_filigree_col(IVORY_CORE if not reduced else thread_col,base_a*0.82,reduced),1.4,true)
            host.draw_line(Vector2(34.0,-15.0),Vector2(14.0,-3.0),_filigree_col(IVORY_CORE if not reduced else thread_col,base_a*0.82,reduced),1.4,true)
        elif branch=="b":
            # C04 Branch B (震晕): resonant bell-stagger shock arc + radial concussive tines
            host.draw_arc(Vector2(2.0,-16.0),26.0,-1.05,0.85,16,_filigree_col(CREST_THREADS["bell"],base_a*0.88,reduced),2.3,true)
            if not reduced:
                for k in range(3):
                    var ang:=-0.75+float(k)*0.55
                    var d:=Vector2(cos(ang),sin(ang))
                    host.draw_line(Vector2(2.0,-16.0)+d*18.0,Vector2(2.0,-16.0)+d*31.0,_filigree_col(IVORY_CORE,base_a*0.86,false),1.35,true)
        host.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
        return

    if family=="snare":
        var center:=Vector2(0.0,-18.0)
        var rot:=0.0 if reduced else t*1.35
        var outer_r:=31.0 if branch=="a" else (27.0 if branch=="b" else 28.0)
        for i in range(6):
            var ang:=rot+float(i)*(TAU/6.0)
            _hex_outer[i]=center+Vector2(cos(ang),sin(ang)*0.78)*outer_r
        _hex_outer[6]=_hex_outer[0]
        host.draw_polyline(_hex_outer,_filigree_col(thread_col,base_a*0.86,reduced),1.75,true)
        # Taut cross-lattice binding threads
        for i in range(3):
            host.draw_line(_hex_outer[i],_hex_outer[i+3],_filigree_col(thread_col,base_a*0.54,reduced),1.1,true)
        if branch=="a":
            # C04 Branch A (久缚): nested counter-rotating inner hex seal + grounded anchor pins
            for i in range(6):
                var ang2:=-rot*0.8+PI/6.0+float(i)*(TAU/6.0)
                _hex_inner[i]=center+Vector2(cos(ang2),sin(ang2)*0.78)*(outer_r*0.58)
            _hex_inner[6]=_hex_inner[0]
            host.draw_polyline(_hex_inner,_filigree_col(IVORY_CORE if not reduced else thread_col,base_a*0.80,reduced),1.35,true)
        elif branch=="b":
            # C04 Branch B (缚刺): 6 aggressive inward/outward barbed needle thorns along the hex vertices
            for i in range(6):
                var v_pt:=_hex_outer[i]
                var to_c:=(center-v_pt).normalized()
                var barb_col:=IVORY_CORE if not reduced else thread_col
                _draw_diamond(host,v_pt+to_c*4.5,to_c.angle(),7.0,1.9,_filigree_col(barb_col,base_a*0.90,reduced))
        elif not reduced:
            for i in range(0,6,2):
                _draw_diamond(host,_hex_outer[i],rot,3.6,1.3,_filigree_col(IVORY_CORE,base_a*0.82,false))

static func draw_frame(host:Node2D,family:String,frame:int,direction:int,alpha:float=1.0)->bool:
    var source:=atlas_rect(family,frame)
    if source.size==Vector2.ZERO:return false
    var factor:=float(WIDTHS[family])/(64.0 if family=="needle" else 96.0)
    var anchor:=Vector2(96,96) if family=="needle" else Vector2(96,144)
    var floor:=Vector2.ZERO if family=="needle" else Vector2(0,42 if family=="shockwave" else 6)
    host.draw_set_transform(Vector2.ZERO,0,Vector2(-1 if direction<0 and family!="snare" else 1,1))
    host.draw_texture_rect_region(ATLAS,Rect2(floor-anchor*factor,Vector2.ONE*CELL*factor),source,Color(1,1,1,alpha))
    host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    if should_draw_filigree(host):
        draw_filigree_overlay(host,family,direction,alpha)
    return true

static func spawn_terminal(host:Node,point:Vector2,family:String,direction:int,reason:String)->Node2D:
    if not FAMILIES.has(family):return null
    if family=="needle" and reason not in ["hit","wall"]:return null
    if family!="needle" and reason not in ["expiry","wall"]:return null
    var mark:=Terminal.new();mark.name="PlayerSkillTerminalVfx";mark.family=family;mark.direction=direction;mark.paint=draw_frame
    if not POLICY.attach_contact(host,mark):return null
    mark.global_position=point
    return mark

class Terminal extends Node2D:
    var family:=""
    var direction:=1
    var age:=0.0
    var sampled:=false
    var paint:Callable
    func _process(delta:float)->void:
        if is_queued_for_deletion():return
        if not sampled:sampled=true
        else:age+=maxf(0,delta)
        var duration:=.2 if family=="needle" else 2.0/12
        if age>=duration:queue_free();return
        queue_redraw()
    func _draw()->void:
        var first:=4 if family=="needle" else 6
        var count:=4 if family=="needle" else 2
        var fps:=20.0 if family=="needle" else 12.0
        var duration:=count/fps
        paint.call(self,family,first+clampi(int(age*fps),0,count-1),direction,clampf((duration-age)*fps,0,1))
