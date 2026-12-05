extends Control
## Resolution-independent engraved copper, name tags, and stitched folio edges.
const MOTION := preload("res://scripts/decorative_motion.gd")
var kind := "frame"
var hp := 0
var maximum := 1
var seal_id := "crimson"
## kind "thresholds": marks on the thread meter (U03). Costs of 0 draw nothing.
var energy := 0
var heal_cost := 0
var skill_cost := 0
var hurt := false
## kind "boss_trail" / "boss_frame" / "area_banner": decorative HUD state.
var hp_ratio := 1.0
var trail_ratio := 1.0
var phase_marks: PackedFloat32Array = PackedFloat32Array([0.55])
var banner_accent := Color("c85450")
const FOLIO := preload("res://assets/ui/inscription/v2/folio.png")
const NEEDLE := preload("res://assets/ui/inscription/v2/needle_seal.svg")
const COPPER := Color("b29168")
const GOLD := Color("bca07a")
const THREAD := Color("c85450")
const BONE := Color("e8d7b8")
const INK := Color("091719")
const EMPTY_NEEDLE := Color("152326")
const TRACK_BG := Color("20262a")
const ANIM_FRAME_SECONDS := 1.0 / 30.0
const DAMAGE_FLASH_SECONDS := 0.28
const HEAL_FLASH_SECONDS := 0.35
const THRESHOLD_FLASH_SECONDS := 0.40

var _health_initialized := false
var _damage_timers: Dictionary = {}
var _heal_timers: Dictionary = {}
var _thresholds_initialized := false
var _prev_heal_lit := false
var _prev_skill_lit := false
var _heal_flash_timer := 0.0
var _skill_flash_timer := 0.0
var _pulse_elapsed := 0.0
var _motion_clock := 0.0
var _last_drawn_active := false
var _motion_redraws := 0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    resized.connect(queue_redraw)

func sync_health(next_hp: int, next_maximum: int) -> void:
    var clamped_hp := maxi(0, next_hp)
    var clamped_max := maxi(1, next_maximum)
    if _health_initialized and MOTION.enabled:
        if clamped_hp < hp:
            for index in range(clamped_hp, mini(hp, clamped_max)):
                _damage_timers[index] = DAMAGE_FLASH_SECONDS
                _heal_timers.erase(index)
        elif clamped_hp > hp:
            for index in range(hp, mini(clamped_hp, clamped_max)):
                _heal_timers[index] = HEAL_FLASH_SECONDS
                _damage_timers.erase(index)
    elif not MOTION.enabled:
        _damage_timers.clear()
        _heal_timers.clear()
    var changed := hp != clamped_hp or maximum != clamped_max or not _health_initialized
    hp = clamped_hp
    maximum = clamped_max
    _health_initialized = true
    if changed:
        queue_redraw()

func sync_thresholds(next_energy: int, next_heal_cost: int, next_skill_cost: int, next_maximum: int, next_hurt: bool = false) -> void:
    var clamped_max := maxi(1, next_maximum)
    var next_heal_lit := next_heal_cost > 0 and next_energy >= next_heal_cost
    var next_skill_lit := next_skill_cost > 0 and next_energy >= next_skill_cost
    if _thresholds_initialized and MOTION.enabled:
        if next_heal_lit and not _prev_heal_lit:
            _heal_flash_timer = THRESHOLD_FLASH_SECONDS
        if next_skill_lit and not _prev_skill_lit:
            _skill_flash_timer = THRESHOLD_FLASH_SECONDS
    elif not MOTION.enabled:
        _heal_flash_timer = 0.0
        _skill_flash_timer = 0.0
    var changed := energy != next_energy or heal_cost != next_heal_cost or skill_cost != next_skill_cost or maximum != clamped_max or hurt != next_hurt or not _thresholds_initialized
    energy = next_energy
    heal_cost = next_heal_cost
    skill_cost = next_skill_cost
    maximum = clamped_max
    hurt = next_hurt
    _prev_heal_lit = next_heal_lit
    _prev_skill_lit = next_skill_lit
    _thresholds_initialized = true
    if changed:
        queue_redraw()

func has_active_motion() -> bool:
    if not MOTION.enabled:
        return false
    if kind == "health":
        return hp == 1 or not _damage_timers.is_empty() or not _heal_timers.is_empty()
    if kind == "thresholds":
        var state := threshold_state()
        var breathing := hurt and energy > 0 and bool(state.heal_lit)
        return breathing or _heal_flash_timer > 0.0 or _skill_flash_timer > 0.0
    return false

func damage_flash_active() -> bool:
    return not _damage_timers.is_empty()

func heal_flash_active() -> bool:
    return not _heal_timers.is_empty()

func threshold_flash_active() -> bool:
    return _heal_flash_timer > 0.0 or _skill_flash_timer > 0.0

## 30Hz throttled cosmetic HUD tick. Consumes zero redraws while idle or under reduced motion.
func tick_motion(delta: float) -> bool:
    if not MOTION.enabled:
        var had_transient := not _damage_timers.is_empty() or not _heal_timers.is_empty() or _heal_flash_timer > 0.0 or _skill_flash_timer > 0.0 or _last_drawn_active
        _damage_timers.clear()
        _heal_timers.clear()
        _heal_flash_timer = 0.0
        _skill_flash_timer = 0.0
        _motion_clock = 0.0
        _last_drawn_active = false
        if had_transient:
            queue_redraw()
            return true
        return false
    var active := has_active_motion()
    if not active:
        _motion_clock = 0.0
        if _last_drawn_active:
            _last_drawn_active = false
            queue_redraw()
            return true
        return false
    if not is_finite(delta) or delta <= 0.0:
        return false
    var step := minf(delta, 0.1)
    _pulse_elapsed += step
    _last_drawn_active = true
    var finished_any := false
    if kind == "health":
        for key in _damage_timers.keys():
            var next_val := float(_damage_timers[key]) - step
            if next_val <= 0.0:
                _damage_timers.erase(key)
                finished_any = true
            else:
                _damage_timers[key] = next_val
        for key in _heal_timers.keys():
            var next_val := float(_heal_timers[key]) - step
            if next_val <= 0.0:
                _heal_timers.erase(key)
                finished_any = true
            else:
                _heal_timers[key] = next_val
    elif kind == "thresholds":
        if _heal_flash_timer > 0.0:
            _heal_flash_timer = maxf(0.0, _heal_flash_timer - step)
            if _heal_flash_timer <= 0.0:
                finished_any = true
        if _skill_flash_timer > 0.0:
            _skill_flash_timer = maxf(0.0, _skill_flash_timer - step)
            if _skill_flash_timer <= 0.0:
                finished_any = true
    _motion_clock += step
    if finished_any or _motion_clock >= ANIM_FRAME_SECONDS:
        if _motion_clock >= ANIM_FRAME_SECONDS:
            _motion_clock = fmod(_motion_clock, ANIM_FRAME_SECONDS)
        _motion_redraws += 1
        queue_redraw()
        return true
    return false

func _diamond(c: Vector2, radius: float, tint: Color = COPPER) -> void:
    draw_polyline(PackedVector2Array([c+Vector2(0,-radius),c+Vector2(radius*.65,0),c+Vector2(0,radius),c-Vector2(radius*.65,0),c+Vector2(0,-radius)]),tint,1.0,true)

func _filled_diamond(c: Vector2, radius: float, tint: Color) -> void:
    draw_colored_polygon(PackedVector2Array([c+Vector2(0,-radius),c+Vector2(radius*.68,0),c+Vector2(0,radius),c-Vector2(radius*.68,0)]),tint)

func _starburst(c: Vector2, radius: float, alpha: float) -> void:
    var outer := Color(GOLD, alpha * 0.92)
    var core := Color(THREAD, alpha * 0.85)
    var diag := radius * 0.56
    draw_line(c - Vector2(radius, 0.0), c + Vector2(radius, 0.0), outer, 1.3, true)
    draw_line(c - Vector2(0.0, radius), c + Vector2(0.0, radius), outer, 1.3, true)
    draw_line(c - Vector2(diag, diag), c + Vector2(diag, diag), core, 1.0, true)
    draw_line(c + Vector2(-diag, diag), c + Vector2(diag, -diag), core, 1.0, true)
    _filled_diamond(c, maxf(2.0, radius * 0.34), Color(BONE, alpha * 0.95))

func _thread(points: PackedVector2Array) -> void:
    draw_polyline(points,Color("51272a"),1.6,true)
    draw_polyline(points,THREAD,.7,true)

func _compass(center: Vector2, radius: float) -> void:
    var tint := Color(COPPER,.32)
    draw_arc(center,radius,0,TAU,48,tint,1,true)
    draw_arc(center,radius*.64,0,TAU,40,tint,1,true)
    draw_line(center-Vector2(radius+9,0),center+Vector2(radius+9,0),tint,1,true)
    draw_line(center-Vector2(0,radius+9),center+Vector2(0,radius+9),tint,1,true)
    _diamond(center,6,Color(COPPER,.7))

func _health() -> void:
    var spacing := minf(37.0,(size.x-20)/maxf(1.0,maximum))
    var previous := Vector2(0,10)
    var low_hp_pulse := (0.5 + 0.5 * sin(_pulse_elapsed * TAU * 1.3)) if MOTION.enabled else 0.5
    for index in maximum:
        var damage_ratio := clampf(float(_damage_timers.get(index, 0.0)) / DAMAGE_FLASH_SECONDS, 0.0, 1.0) if MOTION.enabled else 0.0
        var heal_ratio := clampf(float(_heal_timers.get(index, 0.0)) / HEAL_FLASH_SECONDS, 0.0, 1.0) if MOTION.enabled else 0.0
        var jitter := Vector2.ZERO
        if damage_ratio > 0.0:
            jitter = Vector2(sin(damage_ratio * 42.0 + float(index) * 1.9) * 2.4 * damage_ratio, cos(damage_ratio * 34.0) * 1.1 * damage_ratio)
        var center := Vector2(13+index*spacing,23) + jitter
        var eye := center+Vector2(0,-12)
        var strand := PackedVector2Array()
        for step in 13:
            var t := float(step)/12.0
            strand.append(previous.lerp(eye,t)+Vector2(0,sin(t*PI)*5))
        _thread(strand)
        previous=eye
        var silhouette := PackedVector2Array([center+Vector2(0,-20),center+Vector2(8,-14),center+Vector2(8,11),center+Vector2(0,21),center+Vector2(-8,12),center+Vector2(-8,-14)])
        var alive := index<hp
        var fill_tint := BONE if alive else EMPTY_NEEDLE
        if alive and heal_ratio > 0.0:
            var ripple_prog := 1.0 - heal_ratio
            fill_tint = BONE.lerp(GOLD, sin(ripple_prog * PI) * 0.85)
        elif not alive and damage_ratio > 0.0:
            fill_tint = EMPTY_NEEDLE.lerp(BONE, damage_ratio * 0.45)
        if alive and hp == 1:
            var halo := PackedVector2Array([center+Vector2(0,-22.5),center+Vector2(10.0,-15.2),center+Vector2(10.0,12.2),center+Vector2(0,23.2),center+Vector2(-10.0,13.2),center+Vector2(-10.0,-15.2),center+Vector2(0,-22.5)])
            draw_polyline(halo, Color(THREAD, 0.18 + 0.48 * low_hp_pulse), 1.2 + 0.9 * low_hp_pulse, true)
        draw_colored_polygon(silhouette, fill_tint)
        silhouette.append(silhouette[0])
        var outline_tint := Color(THREAD, 0.72 + 0.28 * low_hp_pulse) if hp <= 1 and alive else Color(COPPER, .6)
        var outline_width := (1.0 + 0.75 * low_hp_pulse) if hp <= 1 and alive else 0.6
        if alive and heal_ratio > 0.0:
            outline_tint = GOLD
            outline_width = 1.2
        draw_polyline(silhouette, outline_tint, outline_width, true)
        if alive:
            for grain in 28:
                var gx := float((grain*17+index*5)%13)-6
                var gy := float((grain*11+index*3)%29)-13
                draw_line(center+Vector2(gx,gy),center+Vector2(gx+1,gy+2),Color(.28,.22,.15,.12),.6,true)
            if heal_ratio > 0.0:
                var ripple_prog := 1.0 - heal_ratio
                var ripple_radius := lerpf(6.0, 21.0, ripple_prog)
                _diamond(center, ripple_radius, Color(GOLD, heal_ratio * 0.85))
                draw_arc(center, ripple_radius * 0.72, 0.0, TAU, 20, Color(BONE, heal_ratio * 0.55), 1.0, true)
        draw_circle(eye,2.7,INK)
        draw_arc(eye,3.0,0,TAU,16,COPPER,.8,true)
        draw_line(center+Vector2(2,-6),center+Vector2(1,14),Color(.3,.24,.17,.35),.5,true)
        if not alive:
            draw_polyline(PackedVector2Array([center+Vector2(-3,-8),center+Vector2(3,-2),center+Vector2(-2,4),center+Vector2(3,10)]),INK,2,true)
            if damage_ratio > 0.0:
                var crack := PackedVector2Array([center+Vector2(-4,-9),center+Vector2(3.5,-2),center+Vector2(-2.5,4.5),center+Vector2(4,11)])
                draw_polyline(crack, Color(THREAD, damage_ratio * 0.95), 1.4 + damage_ratio * 1.1, true)
                draw_line(center + Vector2(-6.0, -4.0), center + Vector2(-11.0 * damage_ratio - 5.0, -7.0), Color(THREAD, damage_ratio * 0.72), 1.0, true)
                draw_line(center + Vector2(6.0, 3.0), center + Vector2(10.0 * damage_ratio + 5.0, 6.0), Color(THREAD, damage_ratio * 0.72), 1.0, true)
    _thread(PackedVector2Array([previous,previous+Vector2(12,4),previous+Vector2(23,1)]))

func threshold_state() -> Dictionary:
    return {"heal_lit":heal_cost>0 and energy>=heal_cost,"skill_lit":skill_cost>0 and energy>=skill_cost,
        "heal_x":size.x*float(heal_cost)/maxf(1.0,float(maximum)),"skill_x":size.x*float(skill_cost)/maxf(1.0,float(maximum))}

## Heal threshold as a notch through the meter, the active thread art's cost as
## a diamond above it; each lights once the current thread pays for it.
func _thresholds() -> void:
    var span := maxf(1.0,float(maximum))
    var mid := size.y*.5+2.0
    var state := threshold_state()
    var breathing := hurt and energy > 0 and bool(state.heal_lit)
    if breathing:
        var tip_x := clampf(size.x * float(energy) / span, 2.0, size.x - 1.0)
        var breath := (0.5 + 0.5 * sin(_pulse_elapsed * TAU * 1.15)) if MOTION.enabled else 0.35
        var glow_tint := GOLD if energy >= maximum else THREAD.lerp(GOLD, 0.45)
        var glow_alpha := 0.16 + 0.30 * breath
        draw_rect(Rect2(Vector2(maxf(0.0, tip_x - 14.0), mid - 3.0), Vector2(minf(16.0, size.x - maxf(0.0, tip_x - 14.0)), 6.0)), Color(glow_tint, glow_alpha * 0.55))
        _filled_diamond(Vector2(tip_x, mid), 2.2 + 1.0 * breath, Color(BONE, 0.35 + 0.45 * breath))
    if heal_cost>0:
        var x := clampf(size.x*float(heal_cost)/span,1.0,size.x-1.0)
        var lit: bool = state.heal_lit
        draw_line(Vector2(x,mid-5),Vector2(x,mid+5),BONE if lit else Color(COPPER,.5),1.6 if lit else 1.0,true)
        if _heal_flash_timer > 0.0 and MOTION.enabled:
            var t := clampf(_heal_flash_timer / THRESHOLD_FLASH_SECONDS, 0.0, 1.0)
            _starburst(Vector2(x, mid), lerpf(5.0, 12.5, 1.0 - t), t)
    if skill_cost>0:
        var x := clampf(size.x*float(skill_cost)/span,3.0,size.x-3.0)
        var c := Vector2(x,mid-6)
        var diamond := PackedVector2Array([c+Vector2(0,-3.5),c+Vector2(2.6,0),c+Vector2(0,3.5),c+Vector2(-2.6,0)])
        var lit: bool = state.skill_lit
        if lit:draw_colored_polygon(diamond,THREAD)
        diamond.append(diamond[0])
        draw_polyline(diamond,THREAD if lit else Color(COPPER,.6),.8,true)
        if _skill_flash_timer > 0.0 and MOTION.enabled:
            var t := clampf(_skill_flash_timer / THRESHOLD_FLASH_SECONDS, 0.0, 1.0)
            _starburst(c, lerpf(5.0, 13.0, 1.0 - t), t)

func _feathered_band(max_alpha: float) -> void:
    var bands := 32
    var slice_w := size.x / float(bands)
    for i in bands:
        var u := (float(i) + 0.5) / float(bands)
        var weight := sin(u * PI)
        weight = weight * weight
        draw_rect(Rect2(float(i) * slice_w, 0.0, slice_w + 1.0, size.y), Color(INK, max_alpha * weight))

func _area_banner() -> void:
    _feathered_band(0.58)
    var mid_x := size.x * 0.5
    var rule_y := clampf(size.y * 0.60, 40.0, size.y - 24.0)
    var half_span := minf(size.x * 0.42, 300.0)
    draw_line(Vector2(mid_x - half_span, rule_y - 2.0), Vector2(mid_x - 16.0, rule_y - 2.0), Color(COPPER, 0.72), 1.0, true)
    draw_line(Vector2(mid_x + 16.0, rule_y - 2.0), Vector2(mid_x + half_span, rule_y - 2.0), Color(COPPER, 0.72), 1.0, true)
    draw_line(Vector2(mid_x - half_span * 0.68, rule_y + 2.0), Vector2(mid_x - 12.0, rule_y + 2.0), Color(COPPER, 0.42), 0.9, true)
    draw_line(Vector2(mid_x + 12.0, rule_y + 2.0), Vector2(mid_x + half_span * 0.68, rule_y + 2.0), Color(COPPER, 0.42), 0.9, true)
    _diamond(Vector2(mid_x - half_span, rule_y - 2.0), 4.0, Color(COPPER, 0.8))
    _diamond(Vector2(mid_x + half_span, rule_y - 2.0), 4.0, Color(COPPER, 0.8))
    _diamond(Vector2(mid_x, rule_y), 6.5, Color(COPPER, 0.9))
    _filled_diamond(Vector2(mid_x, rule_y), 2.8, banner_accent)

func _boss_trail() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), TRACK_BG)
    var clamped_hp := clampf(hp_ratio, 0.0, 1.0)
    var clamped_trail := clampf(trail_ratio, clamped_hp, 1.0)
    if clamped_trail > clamped_hp + 0.001:
        var left_x := clamped_hp * size.x
        var width := maxf(1.0, (clamped_trail - clamped_hp) * size.x)
        draw_rect(Rect2(left_x, 0.0, width, size.y), GOLD)
        draw_line(Vector2(left_x + width, 0.0), Vector2(left_x + width, size.y), BONE, 1.4, true)

func _boss_frame() -> void:
    var pad_x := 12.0
    var pad_y := 7.0
    var inner_w := maxf(8.0, size.x - pad_x * 2.0)
    var inner_h := maxf(4.0, size.y - pad_y * 2.0)
    var outer := Rect2(pad_x - 2.0, pad_y - 2.0, inner_w + 4.0, inner_h + 4.0)
    draw_rect(outer, Color(COPPER, 0.85), false, 1.1, true)
    draw_line(Vector2(pad_x - 10.0, size.y * 0.5), Vector2(pad_x - 2.0, size.y * 0.5), Color(COPPER, 0.72), 1.0, true)
    draw_line(Vector2(pad_x + inner_w + 2.0, size.y * 0.5), Vector2(pad_x + inner_w + 10.0, size.y * 0.5), Color(COPPER, 0.72), 1.0, true)
    _diamond(Vector2(pad_x - 7.0, size.y * 0.5), 4.2, Color(COPPER, 0.88))
    _diamond(Vector2(pad_x + inner_w + 7.0, size.y * 0.5), 4.2, Color(COPPER, 0.88))
    for mark in phase_marks:
        var ratio := clampf(float(mark), 0.05, 0.95)
        var x := pad_x + inner_w * ratio
        var uncrossed := hp_ratio > ratio
        var notch_tint := BONE if uncrossed else Color(COPPER, 0.52)
        draw_line(Vector2(x, pad_y - 4.0), Vector2(x, pad_y + inner_h + 4.0), notch_tint, 1.4 if uncrossed else 1.0, true)
        _diamond(Vector2(x, pad_y - 5.0), 2.5, GOLD if uncrossed else Color(COPPER, 0.45))

func _win_banner() -> void:
    _feathered_band(0.72)
    var mid_x := size.x * 0.5
    var half_span := minf(size.x * 0.44, 430.0)
    draw_line(Vector2(mid_x - half_span, 5.0), Vector2(mid_x + half_span, 5.0), Color(COPPER, 0.62), 1.0, true)
    draw_line(Vector2(mid_x - half_span * 0.82, size.y - 5.0), Vector2(mid_x + half_span * 0.82, size.y - 5.0), Color(COPPER, 0.52), 1.0, true)
    _diamond(Vector2(mid_x - half_span, 5.0), 3.8, Color(COPPER, 0.78))
    _diamond(Vector2(mid_x + half_span, 5.0), 3.8, Color(COPPER, 0.78))
    _diamond(Vector2(mid_x, 5.0), 5.0, GOLD)
    _diamond(Vector2(mid_x, size.y - 5.0), 4.0, Color(COPPER, 0.72))

func _draw() -> void:
    if size.x<4 or size.y<4:return
    if kind=="health":
        _health()
        return
    if kind=="thresholds":
        _thresholds()
        return
    if kind=="area_banner":
        _area_banner()
        return
    if kind=="boss_trail":
        _boss_trail()
        return
    if kind=="boss_frame":
        _boss_frame()
        return
    if kind=="win_banner":
        _win_banner()
        return
    if kind=="seal_art":
        if seal_id=="crimson":
            draw_texture_rect(NEEDLE,Rect2(Vector2.ZERO,size),false)
        else:
            var c := size*.5
            _compass(c,minf(size.x,size.y)*.38)
            if seal_id=="bell":
                var d := minf(size.x,size.y)*.32
                draw_arc(c-Vector2(0,d*.42),d*.48,PI,TAU,48,BONE,1.2,true)
                draw_polyline(PackedVector2Array([c+Vector2(-d*.48,-d*.42),c+Vector2(-d*.62,d*.58),c+Vector2(-d*.8,d*.73),c+Vector2(d*.8,d*.73),c+Vector2(d*.62,d*.58),c+Vector2(d*.48,-d*.42)]),BONE,1.2,true)
                draw_circle(c+Vector2(0,d*.88),5,COPPER)
            else:
                draw_rect(Rect2(c-Vector2(55,77),Vector2(110,154)),BONE,false,1.0)
                for y in range(-52,60,23):draw_line(c+Vector2(-32,y),c+Vector2(33,y),COPPER,.8,true)
        return
    if kind=="tactical":
        var active := bool(get_parent().get_meta("inscription_active",false))
        var tint := THREAD if active else Color(COPPER,.65)
        var edge := PackedVector2Array([Vector2(8,1),Vector2(size.x-9,1),Vector2(size.x-1,9),Vector2(size.x-1,size.y-8),Vector2(size.x-8,size.y-1),Vector2(1,size.y-1),Vector2(1,8),Vector2(8,1)])
        draw_polyline(edge,tint,.7,true)
        if active:_diamond(Vector2(1,9),4,THREAD)
        return
    if kind=="location":
        var y := size.y*.5
        draw_line(Vector2(0,y),Vector2(69,y),Color(COPPER,.6),1,true)
        draw_line(Vector2(size.x-69,y),Vector2(size.x,y),Color(COPPER,.6),1,true)
        _diamond(Vector2(54,y),6)
        _diamond(Vector2(size.x-54,y),6)
        draw_line(Vector2(size.x*.5-47,size.y-3),Vector2(size.x*.5+47,size.y-3),Color(COPPER,.4),1,true)
        _diamond(Vector2(size.x*.5,size.y-3),4)
        return
    if kind=="well":
        draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.025,.025,.13))
        draw_line(Vector2(0,0),Vector2(0,size.y),Color(COPPER,.28),.7,true)
        _diamond(Vector2(0,12),3,Color(COPPER,.6))
        return
    if kind=="hud":
        for i in 24:
            draw_rect(Rect2(size.x*float(i)/24,0,size.x/24+1,size.y),Color(.01,.025,.028,.35*(1.0-float(i)/24)))
        return
    draw_texture_rect(FOLIO,Rect2(Vector2.ZERO,size),false)
    if kind in ["frame","map"]:
        var y := 70.0 if kind=="map" else 94.0
        draw_line(Vector2(30,y),Vector2(size.x-30,y),Color(COPPER,.45),.7,true)
        draw_line(Vector2(30,y),Vector2(171,y),Color(COPPER,.7),.7,true)
        _diamond(Vector2(180,y),5)
        _diamond(Vector2(size.x-32,y),3)
