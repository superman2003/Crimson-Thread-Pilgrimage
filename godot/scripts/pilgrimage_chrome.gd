extends Control
## Resolution-independent engraved copper, name tags, and stitched folio edges.
const MOTION := preload("res://scripts/decorative_motion.gd")
const RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")
const TITLE_MENU_ART_PATH := "res://scripts/ui_title_menu_art.gd"
static var _title_menu_art_present := -1

static func _title_menu_art() -> Variant:
    if _title_menu_art_present == -1:
        _title_menu_art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
    if _title_menu_art_present == 0:
        return null
    return load(TITLE_MENU_ART_PATH)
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
const COLD_IRON := Color("768690")
const SILVER_EDGE := Color("ccd7dd")
const DARK_IRON := Color("10191d")
const FORGED_SLATE := Color("1e2c32")
const BRASS := Color("c59c5b")
const BRASS_DARK := Color("4a3820")
const SILK_SHADOW := Color("491d22")
const SILK_GLINT := Color("f2baa6")
const ANIM_FRAME_SECONDS := 1.0 / 30.0
const DAMAGE_FLASH_SECONDS := 0.28
const HEAL_FLASH_SECONDS := 0.35
const THRESHOLD_FLASH_SECONDS := 0.40
const SPOOL_SPIN_SECONDS := 0.24

var spool_coils := 0
var spool_angle := 0.0
var _spool_initialized := false
var _spool_spin_timer := 0.0
var _spool_spin_from := 0.0
var _spool_spin_target := 0.0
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
var last_title_art_used := false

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

func sync_spool(next_energy: int, next_maximum: int, next_seal_id: String = "crimson") -> void:
    var clamped_max := maxi(1, next_maximum)
    var clamped_energy := clampi(next_energy, 0, clamped_max)
    var next_coils := 0 if clamped_energy <= 0 else clampi(int(ceil(float(clamped_energy) / float(clamped_max) * 6.0)), 1, 6)
    var target_angle := float(clamped_energy) * 0.085
    if not _spool_initialized:
        _spool_initialized = true
        energy = clamped_energy
        maximum = clamped_max
        seal_id = next_seal_id
        spool_coils = next_coils
        spool_angle = target_angle
        _spool_spin_timer = 0.0
        queue_redraw()
        return
    var changed := clamped_energy != energy or clamped_max != maximum or next_seal_id != seal_id or next_coils != spool_coils
    if MOTION.enabled and clamped_energy != energy:
        _spool_spin_from = spool_angle
        _spool_spin_target = target_angle
        _spool_spin_timer = SPOOL_SPIN_SECONDS
    elif not MOTION.enabled:
        spool_angle = target_angle
        _spool_spin_timer = 0.0
    elif changed and _spool_spin_timer <= 0.0:
        spool_angle = target_angle
    energy = clamped_energy
    maximum = clamped_max
    seal_id = next_seal_id
    spool_coils = next_coils
    if changed:
        queue_redraw()

func spool_spin_active() -> bool:
    return _spool_spin_timer > 0.0

func has_active_motion() -> bool:
    if not MOTION.enabled:
        return false
    if kind == "hud":
        return _spool_spin_timer > 0.0
    if kind == "health":
        return hp == 1 or not _damage_timers.is_empty() or not _heal_timers.is_empty()
    if kind == "thresholds":
        var state := threshold_state()
        var breathing := hurt and energy > 0 and bool(state.heal_lit)
        return breathing or _heal_flash_timer > 0.0 or _skill_flash_timer > 0.0
    if kind == "boss_trail":
        return clampf(trail_ratio, 0.0, 1.0) > clampf(hp_ratio, 0.0, 1.0) + 0.001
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
        var had_transient := not _damage_timers.is_empty() or not _heal_timers.is_empty() or _heal_flash_timer > 0.0 or _skill_flash_timer > 0.0 or _spool_spin_timer > 0.0 or _last_drawn_active
        _damage_timers.clear()
        _heal_timers.clear()
        _heal_flash_timer = 0.0
        _skill_flash_timer = 0.0
        if _spool_spin_timer > 0.0:
            _spool_spin_timer = 0.0
            spool_angle = float(energy) * 0.085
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
    if kind == "hud":
        if _spool_spin_timer > 0.0:
            _spool_spin_timer = maxf(0.0, _spool_spin_timer - step)
            var prog := clampf(1.0 - _spool_spin_timer / SPOOL_SPIN_SECONDS, 0.0, 1.0)
            spool_angle = lerpf(_spool_spin_from, _spool_spin_target, 1.0 - pow(1.0 - prog, 3.0))
            if _spool_spin_timer <= 0.0:
                spool_angle = _spool_spin_target
                finished_any = true
    elif kind == "health":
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
    draw_polyline(PackedVector2Array([c+Vector2(0,-radius),c+Vector2(radius*.65,0),c+Vector2(0,radius),c-Vector2(radius*.65,0),c+Vector2(0,-radius)]),tint,1.0)

func _filled_diamond(c: Vector2, radius: float, tint: Color) -> void:
    draw_colored_polygon(PackedVector2Array([c+Vector2(0,-radius),c+Vector2(radius*.68,0),c+Vector2(0,radius),c-Vector2(radius*.68,0)]),tint)

func _starburst(c: Vector2, radius: float, alpha: float) -> void:
    var outer := Color(GOLD, alpha * 0.92)
    var core := Color(THREAD, alpha * 0.85)
    var diag := radius * 0.56
    draw_line(c - Vector2(radius, 0.0), c + Vector2(radius, 0.0), outer, 1.3)
    draw_line(c - Vector2(0.0, radius), c + Vector2(0.0, radius), outer, 1.3)
    draw_line(c - Vector2(diag, diag), c + Vector2(diag, diag), core, 1.0)
    draw_line(c + Vector2(-diag, diag), c + Vector2(diag, -diag), core, 1.0)
    _filled_diamond(c, maxf(2.0, radius * 0.34), Color(BONE, alpha * 0.95))

func _thread(points: PackedVector2Array) -> void:
    var shadow := PackedVector2Array()
    for pt in points:
        shadow.append(pt + Vector2(0.0, 1.3))
    draw_polyline(shadow, Color(INK, 0.58), 2.1)
    draw_polyline(points, SILK_SHADOW, 1.65)
    draw_polyline(points, THREAD, 0.85)

func _octagon_points(c: Vector2, r: float, closed: bool = true) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in 8:
        var a := -PI * 0.375 + float(i) * (TAU / 8.0)
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    if closed and not pts.is_empty():
        pts.append(pts[0])
    return pts

func _rivet(c: Vector2, r: float = 1.8, lit: bool = false) -> void:
    draw_circle(c + Vector2(0.4, 0.6), r + 0.4, Color(INK, 0.65))
    draw_circle(c, r, GOLD if lit else COLD_IRON)
    draw_circle(c - Vector2(r * 0.32, r * 0.32), maxf(0.65, r * 0.42), BONE if lit else SILVER_EDGE)

func _compass(center: Vector2, radius: float) -> void:
    var tint := Color(COPPER,.32)
    draw_arc(center,radius,0,TAU,48,tint,1.0)
    draw_arc(center,radius*.64,0,TAU,40,tint,1.0)
    draw_line(center-Vector2(radius+9,0),center+Vector2(radius+9,0),tint,1.0)
    draw_line(center-Vector2(0,radius+9),center+Vector2(0,radius+9),tint,1.0)
    _diamond(center,6,Color(COPPER,.7))

func _health() -> void:
    var spacing := minf(37.0,(size.x-20)/maxf(1.0,maximum))
    var previous := Vector2(0,11)
    var low_hp_pulse := (0.5 + 0.5 * sin(_pulse_elapsed * TAU * 1.3)) if MOTION.enabled else 0.5
    var vessel_sheet: Texture2D = RELIQUARY_ART.health_vessel_sheet()
    for index in maximum:
        var damage_ratio := clampf(float(_damage_timers.get(index, 0.0)) / DAMAGE_FLASH_SECONDS, 0.0, 1.0) if MOTION.enabled else 0.0
        var heal_ratio := clampf(float(_heal_timers.get(index, 0.0)) / HEAL_FLASH_SECONDS, 0.0, 1.0) if MOTION.enabled else 0.0
        var jitter := Vector2.ZERO
        if damage_ratio > 0.0:
            jitter = Vector2(sin(damage_ratio * 42.0 + float(index) * 1.9) * 2.4 * damage_ratio, cos(damage_ratio * 34.0) * 1.1 * damage_ratio)
        var center := Vector2(13+index*spacing,24) + jitter
        var eye := center+Vector2(0,-12)
        # Forged silver-iron rack suspension hook above each vessel.
        draw_line(Vector2(center.x, 2.0), eye - Vector2(0.0, 2.5), Color(DARK_IRON, 0.78), 2.2)
        draw_line(Vector2(center.x - 0.3, 2.0), eye - Vector2(0.3, 2.5), Color(COLD_IRON, 0.72), 1.0)
        var strand := PackedVector2Array()
        for step in 13:
            var t := float(step)/12.0
            strand.append(previous.lerp(eye,t)+Vector2(0,sin(t*PI)*4.6))
        _thread(strand)
        if index < hp:
            draw_polyline(strand, Color(SILK_GLINT, 0.34), 0.45)
        previous=eye
        var alive := index < hp
        if vessel_sheet != null:
            var state_key := "empty" if not alive else ("critical" if hp == 1 else "full")
            var src: Rect2 = RELIQUARY_ART.HEALTH_VESSEL_RECTS[state_key] as Rect2
            var vh := 37.0
            var vw := minf(vh * (src.size.x / maxf(1.0, src.size.y)), maxf(14.0, spacing - 3.0))
            var dst := Rect2(center.x - vw * 0.5, center.y - vh * 0.5 + 1.0, vw, vh)
            if alive and hp == 1:
                draw_arc(center + Vector2(0.0, 1.0), vw * 0.54, 0.0, TAU, 24, Color(THREAD, 0.22 + 0.48 * low_hp_pulse), 1.2 + 0.8 * low_hp_pulse)
            var sprite_tint := Color.WHITE
            if not alive and damage_ratio > 0.0:
                sprite_tint = Color(1.0 + damage_ratio * 0.35, 1.0 - damage_ratio * 0.35, 1.0 - damage_ratio * 0.35, 1.0)
            draw_texture_rect_region(vessel_sheet, dst, src, sprite_tint)
            if alive and heal_ratio > 0.0:
                var ripple_prog := 1.0 - heal_ratio
                var armor_src: Rect2 = RELIQUARY_ART.HEALTH_VESSEL_RECTS["armor"] as Rect2
                draw_texture_rect_region(vessel_sheet, dst, armor_src, Color(1.0, 0.96, 0.84, sin(ripple_prog * PI) * 0.88))
                var ripple_radius := lerpf(6.0, 21.0, ripple_prog)
                _diamond(center, ripple_radius, Color(GOLD, heal_ratio * 0.85))
                draw_arc(center, ripple_radius * 0.72, 0.0, TAU, 20, Color(BONE, heal_ratio * 0.55), 1.0)
            elif not alive and damage_ratio > 0.0:
                var crack := PackedVector2Array([center+Vector2(-4,-9),center+Vector2(3.5,-2),center+Vector2(-2.5,4.5),center+Vector2(4,11)])
                draw_polyline(crack, Color(THREAD, damage_ratio * 0.95), 1.4 + damage_ratio * 1.1)
                draw_line(center + Vector2(-6.0, -4.0), center + Vector2(-11.0 * damage_ratio - 5.0, -7.0), Color(THREAD, damage_ratio * 0.72), 1.0)
                draw_line(center + Vector2(6.0, 3.0), center + Vector2(10.0 * damage_ratio + 5.0, 6.0), Color(THREAD, damage_ratio * 0.72), 1.0)
            continue
        var drop_shadow := PackedVector2Array([center+Vector2(1.2,-18.4),center+Vector2(9.2,-12.4),center+Vector2(9.2,12.6),center+Vector2(1.2,22.6),center+Vector2(-6.8,13.6),center+Vector2(-6.8,-12.4)])
        draw_colored_polygon(drop_shadow, Color(INK, 0.56))
        var silhouette := PackedVector2Array([center+Vector2(0,-20),center+Vector2(8,-14),center+Vector2(8,11),center+Vector2(0,21),center+Vector2(-8,12),center+Vector2(-8,-14)])
        var fill_tint := BONE if alive else EMPTY_NEEDLE
        if alive and heal_ratio > 0.0:
            var ripple_prog := 1.0 - heal_ratio
            fill_tint = BONE.lerp(GOLD, sin(ripple_prog * PI) * 0.85)
        elif not alive and damage_ratio > 0.0:
            fill_tint = EMPTY_NEEDLE.lerp(BONE, damage_ratio * 0.45)
        if alive and hp == 1:
            var halo := PackedVector2Array([center+Vector2(0,-22.5),center+Vector2(10.0,-15.2),center+Vector2(10.0,12.2),center+Vector2(0,23.2),center+Vector2(-10.0,13.2),center+Vector2(-10.0,-15.2),center+Vector2(0,-22.5)])
            draw_polyline(halo, Color(THREAD, 0.18 + 0.48 * low_hp_pulse), 1.2 + 0.9 * low_hp_pulse)
        draw_colored_polygon(silhouette, fill_tint)
        # Carved ivory / slate diagonal bevel facets for sculptural relief.
        var left_bevel := PackedVector2Array([center+Vector2(0,-19.2),center+Vector2(-1.4,-13.0),center+Vector2(-1.8,11.5),center+Vector2(-7.1,11.2),center+Vector2(-7.1,-13.4)])
        var right_bevel := PackedVector2Array([center+Vector2(0,-19.2),center+Vector2(7.1,-13.4),center+Vector2(7.1,10.4),center+Vector2(1.6,12.0),center+Vector2(1.3,-13.0)])
        if alive:
            draw_colored_polygon(left_bevel, Color(1.0, 0.97, 0.90, 0.34))
            draw_colored_polygon(right_bevel, Color(DARK_IRON, 0.19))
        else:
            draw_colored_polygon(left_bevel, Color(COLD_IRON, 0.14))
            draw_colored_polygon(right_bevel, Color(INK, 0.34))
        silhouette.append(silhouette[0])
        var outline_tint := Color(THREAD, 0.72 + 0.28 * low_hp_pulse) if hp <= 1 and alive else (Color(SILVER_EDGE, 0.68) if alive else Color(COLD_IRON, 0.48))
        var outline_width := (1.0 + 0.75 * low_hp_pulse) if hp <= 1 and alive else 0.85
        if alive and heal_ratio > 0.0:
            outline_tint = GOLD
            outline_width = 1.25
        draw_polyline(silhouette, outline_tint, outline_width)
        if alive:
            for grain in 20:
                var gx := float((grain*17+index*5)%13)-6
                var gy := float((grain*11+index*3)%29)-13
                draw_line(center+Vector2(gx,gy),center+Vector2(gx+1,gy+2),Color(.28,.22,.15,.10),.55)
            if heal_ratio > 0.0:
                var ripple_prog := 1.0 - heal_ratio
                var ripple_radius := lerpf(6.0, 21.0, ripple_prog)
                _diamond(center, ripple_radius, Color(GOLD, heal_ratio * 0.85))
                draw_arc(center, ripple_radius * 0.72, 0.0, TAU, 20, Color(BONE, heal_ratio * 0.55), 1.0)
        # Cold-iron needle-eye collar ring with crimson silk pass-through shadow.
        draw_circle(eye + Vector2(0.4, 0.7), 3.7, Color(INK, 0.62))
        draw_circle(eye, 3.4, FORGED_SLATE)
        draw_circle(eye, 2.3, INK)
        draw_arc(eye, 3.4, 0.0, TAU, 18, COLD_IRON if not alive else SILVER_EDGE, 0.9)
        draw_arc(eye, 3.4, PI * 1.05, PI * 1.88, 10, BONE if alive else COLD_IRON, 0.8)
        if alive:
            draw_line(eye + Vector2(-2.2, 0.3), eye + Vector2(2.2, -0.3), THREAD, 1.1)
        draw_line(center+Vector2(0,-5.5),center+Vector2(0,15.5),Color(DARK_IRON, 0.28 if alive else 0.45),0.65)
        if not alive:
            draw_polyline(PackedVector2Array([center+Vector2(-3,-8),center+Vector2(3,-2),center+Vector2(-2,4),center+Vector2(3,10)]),INK,2.0)
            if damage_ratio > 0.0:
                var crack := PackedVector2Array([center+Vector2(-4,-9),center+Vector2(3.5,-2),center+Vector2(-2.5,4.5),center+Vector2(4,11)])
                draw_polyline(crack, Color(THREAD, damage_ratio * 0.95), 1.4 + damage_ratio * 1.1)
                draw_line(center + Vector2(-6.0, -4.0), center + Vector2(-11.0 * damage_ratio - 5.0, -7.0), Color(THREAD, damage_ratio * 0.72), 1.0)
                draw_line(center + Vector2(6.0, 3.0), center + Vector2(10.0 * damage_ratio + 5.0, 6.0), Color(THREAD, damage_ratio * 0.72), 1.0)
    _thread(PackedVector2Array([previous,previous+Vector2(12,4),previous+Vector2(23,1)]))

func threshold_state() -> Dictionary:
    return {"heal_lit":heal_cost>0 and energy>=heal_cost,"skill_lit":skill_cost>0 and energy>=skill_cost,
        "heal_x":size.x*float(heal_cost)/maxf(1.0,float(maximum)),"skill_x":size.x*float(skill_cost)/maxf(1.0,float(maximum))}

## Forged double-layer bronze/iron silk conduit with braided crimson silk
## filaments and forged diamond clasps for heal & thread-skill thresholds.
func _thresholds() -> void:
    var span := maxf(1.0,float(maximum))
    var mid := 6.5
    var state := threshold_state()
    var fill_ratio := clampf(float(energy) / span, 0.0, 1.0)
    var fill_x := size.x * fill_ratio
    var spool_sheet: Texture2D = RELIQUARY_ART.silk_spool_sheet()
    if spool_sheet != null:
        RELIQUARY_ART.draw_three_patch_h(
            self,
            spool_sheet,
            RELIQUARY_ART.SILK_SPOOL_RECTS["gauge"] as Rect2,
            Rect2(-4.0, mid - 6.5, size.x + 8.0, 13.0),
            28.0, 28.0, 16.0, 16.0,
            Color.WHITE
        )
        if fill_x > 2.0:
            var fill_src: Rect2 = RELIQUARY_ART.SILK_SPOOL_RECTS["fill"] as Rect2
            var draw_w := maxf(2.0, fill_x - 2.0)
            draw_texture_rect_region(
                spool_sheet,
                Rect2(1.0, mid - 3.1, draw_w, 6.2),
                Rect2(fill_src.position.x, fill_src.position.y, maxf(4.0, fill_src.size.x * fill_ratio), fill_src.size.y),
                Color.WHITE
            )
            _filled_diamond(Vector2(clampf(fill_x, 2.0, size.x - 1.5), mid), 2.0, SILK_GLINT if energy < maximum else BONE)
    else:
        # Outer recessed silver-iron conduit channel framing thread_bar (y=85..90 -> local y=4..9).
        draw_rect(Rect2(Vector2(0.0, mid - 3.6), Vector2(size.x, 7.2)), Color(DARK_IRON, 0.78))
        draw_line(Vector2(0.0, mid - 3.6), Vector2(size.x, mid - 3.6), Color(COLD_IRON, 0.86), 1.05)
        draw_line(Vector2(1.0, mid - 4.4), Vector2(size.x - 1.0, mid - 4.4), Color(SILVER_EDGE, 0.44), 0.65)
        draw_line(Vector2(0.0, mid + 3.6), Vector2(size.x, mid + 3.6), Color(COLD_IRON, 0.68), 1.0)
        draw_line(Vector2(1.0, mid + 4.5), Vector2(size.x - 1.0, mid + 4.5), Color(INK, 0.65), 1.0)
        # Multi-ply twisted crimson silk strands along the filled core.
        if fill_x > 3.0:
            var strand_a := PackedVector2Array()
            var strand_b := PackedVector2Array()
            var steps := maxi(3, int(fill_x / 5.0))
            for i in steps + 1:
                var x := minf(fill_x, float(i) * (fill_x / float(steps)))
                var wave := sin(x * 0.28) * 1.35
                strand_a.append(Vector2(x, mid + wave))
                strand_b.append(Vector2(x, mid - wave))
            draw_polyline(strand_b, Color(SILK_SHADOW, 0.58), 1.1)
            draw_polyline(strand_a, Color(SILK_GLINT, 0.62), 0.85)
            draw_line(Vector2(1.0, mid - 0.6), Vector2(maxf(1.5, fill_x - 1.0), mid - 0.6), Color(BONE, 0.30), 0.65)
            _filled_diamond(Vector2(clampf(fill_x, 2.0, size.x - 1.5), mid), 2.1, SILK_GLINT if energy < maximum else BONE)
        # Forged silver-iron end-cap clasps on both ends of the conduit.
        _filled_diamond(Vector2(1.0, mid), 3.6, FORGED_SLATE)
        _diamond(Vector2(1.0, mid), 3.8, SILVER_EDGE)
        _filled_diamond(Vector2(size.x - 1.0, mid), 3.6, FORGED_SLATE)
        _diamond(Vector2(size.x - 1.0, mid), 3.8, SILVER_EDGE if energy >= maximum else COLD_IRON)
    var breathing := hurt and energy > 0 and bool(state.heal_lit)
    if breathing:
        var tip_x := clampf(size.x * float(energy) / span, 2.0, size.x - 1.0)
        var breath := (0.5 + 0.5 * sin(_pulse_elapsed * TAU * 1.15)) if MOTION.enabled else 0.35
        var glow_tint := GOLD if energy >= maximum else THREAD.lerp(GOLD, 0.45)
        var glow_alpha := 0.16 + 0.30 * breath
        draw_rect(Rect2(Vector2(maxf(0.0, tip_x - 14.0), mid - 3.0), Vector2(minf(16.0, size.x - maxf(0.0, tip_x - 14.0)), 6.0)), Color(glow_tint, glow_alpha * 0.55))
        _filled_diamond(Vector2(tip_x, mid), 2.4 + 1.0 * breath, Color(BONE, 0.40 + 0.45 * breath))
    if heal_cost>0:
        var x := clampf(size.x*float(heal_cost)/span,2.0,size.x-2.0)
        var lit: bool = state.heal_lit
        var buckle_c := Vector2(x, mid)
        if spool_sheet != null:
            var mark_src: Rect2 = RELIQUARY_ART.SILK_SPOOL_RECTS["threshold_lit" if lit else "threshold_dim"] as Rect2
            draw_texture_rect_region(spool_sheet, Rect2(x - 4.5, mid - 9.5, 9.0, 19.0), mark_src, Color.WHITE)
        else:
            draw_line(Vector2(x, mid - 5.4), Vector2(x, mid + 5.4), BONE if lit else Color(COLD_IRON, 0.65), 1.5 if lit else 1.0)
            _filled_diamond(buckle_c, 3.4 if lit else 2.8, GOLD if lit else FORGED_SLATE)
            _diamond(buckle_c, 3.8 if lit else 3.0, BONE if lit else Color(SILVER_EDGE, 0.55))
        if _heal_flash_timer > 0.0 and MOTION.enabled:
            var t := clampf(_heal_flash_timer / THRESHOLD_FLASH_SECONDS, 0.0, 1.0)
            _starburst(buckle_c, lerpf(5.0, 12.5, 1.0 - t), t)
    if skill_cost>0:
        var x := clampf(size.x*float(skill_cost)/span,3.0,size.x-3.0)
        var c := Vector2(x,mid-5.2)
        var lit: bool = state.skill_lit
        if spool_sheet != null:
            var skill_src: Rect2 = RELIQUARY_ART.SILK_SPOOL_RECTS["threshold_lit" if lit else "threshold_dim"] as Rect2
            draw_texture_rect_region(spool_sheet, Rect2(x - 3.4, c.y - 6.8, 6.8, 13.6), skill_src, Color(1.0, 0.92, 0.85, 0.98) if lit else Color(0.84, 0.88, 0.92, 0.84))
        else:
            var diamond := PackedVector2Array([c+Vector2(0,-3.6),c+Vector2(2.8,0),c+Vector2(0,3.6),c+Vector2(-2.8,0)])
            draw_colored_polygon(diamond, THREAD if lit else FORGED_SLATE)
            if lit:
                _filled_diamond(c, 1.6, BONE)
            diamond.append(diamond[0])
            draw_polyline(diamond, GOLD if lit else Color(COLD_IRON, 0.68), 0.9)
        if _skill_flash_timer > 0.0 and MOTION.enabled:
            var t := clampf(_skill_flash_timer / THRESHOLD_FLASH_SECONDS, 0.0, 1.0)
            _starburst(c, lerpf(5.0, 13.0, 1.0 - t), t)

func _hud_crest_and_spool() -> void:
    # Organic tapered ink vignette behind crest, bone rack, and silk conduit (zero rectangular box).
    var crest_c := Vector2(37.5, 41.5)
    var spool_c := Vector2(37.5, 87.5)
    draw_circle(crest_c + Vector2(2.0, 3.0), 34.0, Color(INK, 0.34))
    draw_circle(spool_c + Vector2(1.5, 2.0), 17.5, Color(INK, 0.36))
    for band in 18:
        var t := float(band) / 18.0
        var bx := lerpf(52.0, size.x - 10.0, t)
        var bw := (size.x - 62.0) / 18.0 + 1.5
        var fade := pow(1.0 - t, 1.55)
        draw_rect(Rect2(bx, 11.0, bw, 36.0), Color(INK, 0.22 * fade))
        draw_rect(Rect2(bx, 74.0, bw, 22.0), Color(INK, 0.20 * fade))
    # C-003 hand-drawn forged-bronze HUD reliquary plate behind the top-left HUD bar.
    var plate_sheet: Texture2D = RELIQUARY_ART.hud_plate_panel_sheet()
    if plate_sheet != null:
        RELIQUARY_ART.draw_three_patch_h(
            self,
            plate_sheet,
            RELIQUARY_ART.HUD_PLATE_PANEL_RECTS["hud_plate"] as Rect2,
            Rect2(4.0, 4.0, size.x - 4.0, size.y - 6.0),
            64.0, 46.0, 66.0, 44.0,
            Color(1.0, 0.98, 0.95, 0.84)
        )
    # Forged cold-iron bone-needle rack crossbeam & diagonal gusset strut.
    var beam_y := 16.5
    var beam_end := minf(size.x - 28.0, 298.0)
    draw_line(Vector2(61.0, 33.0), Vector2(88.0, beam_y), Color(DARK_IRON, 0.85), 2.8)
    draw_line(Vector2(61.0, 33.0), Vector2(88.0, beam_y), Color(COLD_IRON, 0.68), 1.1)
    draw_line(Vector2(60.0, beam_y + 1.0), Vector2(beam_end, beam_y + 1.0), Color(INK, 0.72), 3.4)
    draw_line(Vector2(60.0, beam_y), Vector2(beam_end, beam_y), COLD_IRON, 1.8)
    draw_line(Vector2(62.0, beam_y - 1.0), Vector2(beam_end - 6.0, beam_y - 1.0), Color(SILVER_EDGE, 0.58), 0.75)
    # Gothic spearhead finial at the right end of the bone-needle rack.
    var spear := PackedVector2Array([
        Vector2(beam_end - 2.0, beam_y - 3.2),
        Vector2(beam_end + 8.5, beam_y),
        Vector2(beam_end - 2.0, beam_y + 3.2),
        Vector2(beam_end + 1.2, beam_y)
    ])
    draw_colored_polygon(spear, COLD_IRON)
    draw_polyline(PackedVector2Array([spear[0], spear[1], spear[2], spear[0]]), SILVER_EDGE, 0.75)
    _rivet(Vector2(88.0, beam_y), 1.6, false)
    # Forged iron saddle bridge linking the Crest Medallion down to the Silk Spool Drum.
    var saddle := PackedVector2Array([
        Vector2(crest_c.x - 11.0, 67.0),
        Vector2(crest_c.x + 11.0, 67.0),
        Vector2(spool_c.x + 14.5, spool_c.y - 3.0),
        Vector2(spool_c.x - 14.5, spool_c.y - 3.0)
    ])
    draw_colored_polygon(saddle, FORGED_SLATE)
    draw_line(Vector2(crest_c.x - 11.0, 67.0), Vector2(spool_c.x - 14.5, spool_c.y - 3.0), COLD_IRON, 1.0)
    draw_line(Vector2(crest_c.x + 11.0, 67.0), Vector2(spool_c.x + 14.5, spool_c.y - 3.0), COLD_IRON, 1.0)
    # C-006 hand-drawn circular bronze Crest Talisman Mount (or procedural octagonal bezel fallback).
    var crest_sheet: Texture2D = RELIQUARY_ART.crest_slots_sheet()
    if crest_sheet != null:
        draw_circle(crest_c, 23.0, Color(DARK_IRON, 0.92))
        draw_texture_rect_region(
            crest_sheet,
            Rect2(crest_c.x - 32.0, crest_c.y - 38.0, 64.0, 76.0),
            RELIQUARY_ART.CREST_SLOT_RECTS["crest"] as Rect2,
            Color.WHITE
        )
    else:
        # Top & side Gothic spurs on the Crest Talisman Mount.
        var crown_spur := PackedVector2Array([crest_c + Vector2(-5.2, -28.0), crest_c + Vector2(0.0, -36.5), crest_c + Vector2(5.2, -28.0)])
        draw_colored_polygon(crown_spur, COLD_IRON)
        draw_polyline(PackedVector2Array([crown_spur[0], crown_spur[1], crown_spur[2]]), SILVER_EDGE, 0.85)
        var left_spur := PackedVector2Array([crest_c + Vector2(-28.0, -4.5), crest_c + Vector2(-35.0, 0.0), crest_c + Vector2(-28.0, 4.5)])
        draw_colored_polygon(left_spur, COLD_IRON)
        draw_polyline(PackedVector2Array([left_spur[0], left_spur[1], left_spur[2]]), SILVER_EDGE, 0.8)
        # Double-layer octagonal riveted cold-iron Crest Talisman bezel.
        var outer_oct := _octagon_points(crest_c, 29.8, false)
        var inner_oct := _octagon_points(crest_c, 25.4, false)
        draw_colored_polygon(outer_oct, Color(FORGED_SLATE, 0.94))
        draw_colored_polygon(inner_oct, Color(DARK_IRON, 0.92))
        draw_polyline(_octagon_points(crest_c, 29.8, true), COLD_IRON, 1.45)
        var upper_oct := PackedVector2Array([outer_oct[5], outer_oct[6], outer_oct[7], outer_oct[0], outer_oct[1]])
        draw_polyline(upper_oct, Color(SILVER_EDGE, 0.80), 1.0)
        draw_polyline(_octagon_points(crest_c, 25.4, true), Color(SILVER_EDGE, 0.45), 0.85)
        draw_arc(crest_c, 22.8, 0.0, TAU, 36, Color(BRASS, 0.52), 0.9)
        for i in 8:
            var ra := -PI * 0.375 + float(i) * (TAU / 8.0)
            _rivet(crest_c + Vector2(cos(ra), sin(ra)) * 27.5, 1.55, i == 0 or i == 7)
    # Taut crimson silk feed strand from the Silk Spool Drum through a brass tension eyelet into thread_bar (80, 87.5).
    var eyelet := Vector2(68.5, 87.5)
    var has_silk := spool_coils > 0 and energy > 0
    var feed_pts := PackedVector2Array([spool_c + Vector2(8.5, -8.2), Vector2(56.0, 84.5), eyelet, Vector2(80.0, 87.5)])
    draw_polyline(feed_pts, Color(INK, 0.70), 2.6)
    draw_polyline(feed_pts, THREAD if has_silk else Color(SILK_SHADOW, 0.65), 1.35 if has_silk else 0.9)
    if has_silk:
        draw_polyline(feed_pts, Color(SILK_GLINT, 0.55), 0.55)
    draw_circle(eyelet, 3.2, FORGED_SLATE)
    draw_arc(eyelet, 3.2, 0.0, TAU, 16, BRASS if has_silk else COLD_IRON, 1.0)
    draw_circle(eyelet, 1.3, THREAD if has_silk else INK)
    # Precision-carved Rotating Crimson Silk Spool Drum (C-005 hand-drawn spool or procedural drum fallback).
    var spool_sheet: Texture2D = RELIQUARY_ART.silk_spool_sheet()
    var spool_r := 14.4
    if spool_sheet != null:
        var spool_tint := Color.WHITE if has_silk else Color(0.66, 0.68, 0.72, 0.92)
        draw_texture_rect_region(
            spool_sheet,
            Rect2(spool_c.x - 11.0, spool_c.y - 18.0, 22.0, 36.0),
            RELIQUARY_ART.SILK_SPOOL_RECTS["spool"] as Rect2,
            spool_tint
        )
        # Dynamic rotating brass wind indicator & live coil glint reflecting spool_angle / spool_coils.
        var spoke_dir := Vector2(cos(spool_angle), sin(spool_angle))
        draw_line(spool_c - spoke_dir * 6.5, spool_c + spoke_dir * 6.5, Color(GOLD if has_silk else COLD_IRON, 0.72), 1.0)
        draw_circle(spool_c, 2.8, BRASS_DARK)
        draw_circle(spool_c, 2.0, BRASS if has_silk else COLD_IRON)
        draw_circle(spool_c - Vector2(0.5, 0.5), 0.9, BONE)
    else:
        draw_circle(spool_c + Vector2(0.8, 1.4), spool_r + 1.2, Color(INK, 0.72))
        draw_circle(spool_c, spool_r, DARK_IRON)
        # Concentric wound crimson silk coils (0..6 rings linked to energy / max_energy).
        if spool_coils > 0:
            var fill_frac := clampf(float(energy) / maxf(1.0, float(maximum)), 0.0, 1.0)
            var max_coil_r := lerpf(5.6, 12.2, fill_frac)
            draw_circle(spool_c, max_coil_r, SILK_SHADOW)
            for ring in spool_coils:
                var rt := (float(ring) + 1.0) / float(maxi(1, spool_coils))
                var cr := lerpf(4.8, max_coil_r, rt)
                var ring_tint := THREAD.lerp(SILK_GLINT, 0.24 * rt)
                draw_arc(spool_c, cr, 0.0, TAU, 28, ring_tint, 1.05)
                var sheen_a := spool_angle * 0.65 + float(ring) * 0.55 - PI * 0.72
                draw_arc(spool_c, cr, sheen_a, sheen_a + 1.05, 10, Color(SILK_GLINT, 0.68), 0.9)
        # Open-work rotating silver-brass spool flange spokes & rim.
        for spoke in 6:
            var sa := spool_angle + float(spoke) * (TAU / 6.0)
            var dir := Vector2(cos(sa), sin(sa))
            draw_line(spool_c + dir * 4.0, spool_c + dir * (spool_r - 1.2), Color(INK, 0.65), 2.1)
            draw_line(spool_c + dir * 4.0, spool_c + dir * (spool_r - 1.2), Color(BRASS if spoke % 2 == 0 else COLD_IRON, 0.88), 1.05)
            draw_circle(spool_c + dir * (spool_r - 2.1), 1.05, SILVER_EDGE if spoke % 2 == 1 else GOLD)
        draw_arc(spool_c, spool_r, 0.0, TAU, 32, COLD_IRON, 1.5)
        draw_arc(spool_c, spool_r, PI * 1.08, PI * 1.92, 16, Color(SILVER_EDGE, 0.85), 1.05)
        draw_arc(spool_c, spool_r - 2.0, 0.0, TAU, 28, Color(BRASS, 0.55), 0.75)
        # Central chased brass axle pin.
        draw_circle(spool_c, 4.1, BRASS_DARK)
        draw_circle(spool_c, 3.2, BRASS)
        draw_circle(spool_c - Vector2(0.7, 0.7), 1.3, BONE)

func _needle_rays(c: Vector2, rx: float, ry: float, tint: Color) -> void:
    # Four-way filigree needle starburst spikes on N/S/E/W socket points.
    var north := PackedVector2Array([c + Vector2(-2.2, -ry + 2.0), c + Vector2(0.0, -ry - 4.5), c + Vector2(2.2, -ry + 2.0)])
    var south := PackedVector2Array([c + Vector2(-2.0, ry - 2.0), c + Vector2(0.0, ry + 4.0), c + Vector2(2.0, ry - 2.0)])
    var west := PackedVector2Array([c + Vector2(-rx + 2.0, -2.0), c + Vector2(-rx - 4.2, 0.0), c + Vector2(-rx + 2.0, 2.0)])
    var east := PackedVector2Array([c + Vector2(rx - 2.0, -2.0), c + Vector2(rx + 4.2, 0.0), c + Vector2(rx - 2.0, 2.0)])
    for spike in [north, south, west, east]:
        draw_colored_polygon(spike, tint)

func _tactical_socket() -> void:
    var parent_ctrl := get_parent()
    var slot_idx := int(parent_ctrl.get_meta("tactical_slot", 0)) if parent_ctrl != null else 0
    var is_skill := slot_idx < 2
    var active := bool(parent_ctrl.get_meta("inscription_active", false)) if parent_ctrl != null else false
    var ready := bool(parent_ctrl.get_meta("slot_ready", false)) if parent_ctrl != null else false
    var lit := active and ready
    var sc := Vector2(34.0, 26.5)
    # Feathered whisper-shadow band behind the bottom item name (no rectangle box!).
    for i in 16:
        var u := (float(i) + 0.5) / 16.0
        var w := sin(u * PI)
        var slice_x := 2.0 + float(i) * ((size.x - 4.0) / 16.0)
        draw_rect(Rect2(slice_x, 55.0, (size.x - 4.0) / 16.0 + 1.0, 19.0), Color(INK, (0.50 if active else 0.34) * w * w))
    draw_line(Vector2(14.0, 54.5), Vector2(size.x - 14.0, 54.5), Color(GOLD if lit else (BRASS if not is_skill else COLD_IRON), 0.55 if active else 0.28), 0.75)
    var slot_sheet: Texture2D = RELIQUARY_ART.crest_slots_sheet()
    if slot_sheet != null:
        if is_skill:
            draw_circle(sc + Vector2(0.0, 2.0), 19.5, Color(DARK_IRON, 0.90))
            var skill_tint := Color(1.10, 1.05, 0.96, 1.0) if lit else (Color(0.95, 0.93, 0.92, 0.96) if active else Color(0.74, 0.76, 0.80, 0.88))
            draw_texture_rect_region(
                slot_sheet,
                Rect2(sc.x - 23.5, sc.y - 27.5, 47.0, 55.0),
                RELIQUARY_ART.CREST_SLOT_RECTS["skill"] as Rect2,
                skill_tint
            )
            if lit:
                draw_arc(sc, 19.2, 0.0, TAU, 24, Color(THREAD, 0.62), 0.9)
                _needle_rays(sc, 23.0, 25.0, GOLD)
        else:
            var inner_rhom := PackedVector2Array([
                sc + Vector2(0.0, -20.0),
                sc + Vector2(20.0, 0.0),
                sc + Vector2(0.0, 20.0),
                sc + Vector2(-20.0, 0.0)
            ])
            draw_colored_polygon(inner_rhom, Color(DARK_IRON, 0.92))
            var slot_key := "active" if lit else "tool"
            var tool_tint := Color.WHITE if lit else (Color(0.96, 0.94, 0.90, 0.96) if active else Color(0.74, 0.76, 0.80, 0.88))
            draw_texture_rect_region(
                slot_sheet,
                Rect2(sc.x - 27.5, sc.y - 27.5, 55.0, 55.0),
                RELIQUARY_ART.CREST_SLOT_RECTS[slot_key] as Rect2,
                tool_tint
            )
    elif is_skill:
        # Skill slots (0..1): Gothic Pointed-Arch Cold-Iron Silk Crest Socket.
        var arch := PackedVector2Array([
            sc + Vector2(0.0, -25.5),
            sc + Vector2(12.5, -19.5),
            sc + Vector2(22.5, -8.5),
            sc + Vector2(24.5, 5.5),
            sc + Vector2(19.0, 18.0),
            sc + Vector2(0.0, 25.5),
            sc + Vector2(-19.0, 18.0),
            sc + Vector2(-24.5, 5.5),
            sc + Vector2(-22.5, -8.5),
            sc + Vector2(-12.5, -19.5)
        ])
        var arch_shadow := PackedVector2Array()
        var arch_inner := PackedVector2Array()
        for pt in arch:
            arch_shadow.append(pt + Vector2(1.2, 1.8))
            arch_inner.append(sc + (pt - sc) * 0.84)
        draw_colored_polygon(arch_shadow, Color(INK, 0.62))
        draw_colored_polygon(arch, Color(FORGED_SLATE if active else DARK_IRON, 0.90))
        draw_colored_polygon(arch_inner, Color(DARK_IRON, 0.92))
        var arch_closed := arch.duplicate()
        arch_closed.append(arch[0])
        var inner_closed := arch_inner.duplicate()
        inner_closed.append(arch_inner[0])
        var rim_main := GOLD if lit else (THREAD if active else Color(COLD_IRON, 0.74))
        var rim_sub := THREAD if lit else Color(SILVER_EDGE, 0.52 if active else 0.34)
        draw_polyline(arch_closed, rim_main, 1.45 if lit else 1.1)
        draw_polyline(inner_closed, rim_sub, 0.95 if lit else 0.75)
        draw_arc(sc, 16.8, 0.0, TAU, 28, Color(GOLD if lit else COLD_IRON, 0.62 if lit else 0.30), 0.85)
        if lit:
            draw_arc(sc, 19.2, 0.0, TAU, 28, Color(THREAD, 0.68), 0.9)
            _needle_rays(sc, 24.5, 25.5, GOLD)
            _filled_diamond(sc + Vector2(0.0, -25.5), 2.8, BONE)
        _rivet(sc + Vector2(-22.5, -8.5), 1.35, lit)
        _rivet(sc + Vector2(22.5, -8.5), 1.35, lit)
    else:
        # Tool slots (2..3): 45-degree Forged Brass Mechanical Rhombus Socket.
        var rx := 26.0
        var ry := 25.5
        var cut := 4.5
        var rhombus := PackedVector2Array([
            sc + Vector2(-cut * 0.5, -ry + cut * 0.5),
            sc + Vector2(0.0, -ry),
            sc + Vector2(cut * 0.5, -ry + cut * 0.5),
            sc + Vector2(rx - cut * 0.5, -cut * 0.5),
            sc + Vector2(rx, 0.0),
            sc + Vector2(rx - cut * 0.5, cut * 0.5),
            sc + Vector2(cut * 0.5, ry - cut * 0.5),
            sc + Vector2(0.0, ry),
            sc + Vector2(-cut * 0.5, ry - cut * 0.5),
            sc + Vector2(-rx + cut * 0.5, cut * 0.5),
            sc + Vector2(-rx, 0.0),
            sc + Vector2(-rx + cut * 0.5, -cut * 0.5)
        ])
        var rhom_shadow := PackedVector2Array()
        for pt in rhombus:
            rhom_shadow.append(pt + Vector2(1.2, 1.8))
        var inner_rhom := PackedVector2Array([
            sc + Vector2(0.0, -ry * 0.80),
            sc + Vector2(rx * 0.80, 0.0),
            sc + Vector2(0.0, ry * 0.80),
            sc + Vector2(-rx * 0.80, 0.0)
        ])
        draw_colored_polygon(rhom_shadow, Color(INK, 0.64))
        draw_colored_polygon(rhombus, Color(BRASS_DARK if active else DARK_IRON, 0.90))
        draw_colored_polygon(inner_rhom, Color(DARK_IRON, 0.92))
        var rhom_closed := rhombus.duplicate()
        rhom_closed.append(rhombus[0])
        var inner_closed := inner_rhom.duplicate()
        inner_closed.append(inner_rhom[0])
        var brass_main := GOLD if lit else (BRASS if active else Color(COPPER, 0.68))
        var brass_sub := BONE if lit else Color(BRASS, 0.48 if active else 0.30)
        draw_polyline(rhom_closed, brass_main, 1.45 if lit else 1.1)
        draw_polyline(inner_closed, brass_sub, 0.95 if lit else 0.75)
        draw_polyline(_octagon_points(sc, 14.8, true), Color(BRASS, 0.44 if active else 0.24), 0.75)
        if lit:
            _needle_rays(sc, rx, ry, GOLD)
            _filled_diamond(sc + Vector2(0.0, -ry), 2.5, BONE)
        _rivet(sc + Vector2(0.0, -ry + 3.2), 1.3, lit)
        _rivet(sc + Vector2(rx - 3.2, 0.0), 1.3, lit)
        _rivet(sc + Vector2(0.0, ry - 3.2), 1.3, lit)
        _rivet(sc + Vector2(-rx + 3.2, 0.0), 1.3, lit)
    # Chased brass micro-nameplate at bottom-right of socket for keybind / stock readout.
    var tag := Rect2(28.0, 36.0, 66.0, 17.0)
    var tag_poly := PackedVector2Array([
        Vector2(tag.position.x + 4.0, tag.position.y),
        Vector2(tag.end.x - 4.0, tag.position.y),
        Vector2(tag.end.x, tag.position.y + 4.0),
        Vector2(tag.end.x, tag.end.y - 4.0),
        Vector2(tag.end.x - 4.0, tag.end.y),
        Vector2(tag.position.x + 4.0, tag.end.y),
        Vector2(tag.position.x, tag.end.y - 4.0),
        Vector2(tag.position.x, tag.position.y + 4.0)
    ])
    draw_colored_polygon(tag_poly, Color(DARK_IRON, 0.94))
    var tag_closed := tag_poly.duplicate()
    tag_closed.append(tag_poly[0])
    draw_polyline(tag_closed, GOLD if lit else Color(BRASS, 0.74 if active else 0.50), 1.0 if lit else 0.8)
    draw_circle(Vector2(tag.position.x + 2.4, tag.get_center().y), 0.9, GOLD if lit else BRASS)
    draw_circle(Vector2(tag.end.x - 2.4, tag.get_center().y), 0.9, GOLD if lit else BRASS)

func _feathered_band(max_alpha: float) -> void:
    var bands := 32
    var slice_w := size.x / float(bands)
    for i in bands:
        var u := (float(i) + 0.5) / float(bands)
        var weight := sin(u * PI)
        weight = weight * weight
        draw_rect(Rect2(float(i) * slice_w, 0.0, slice_w + 1.0, size.y), Color(INK, max_alpha * weight))

func _area_banner() -> void:
    _feathered_band(0.64)
    var mid_x := size.x * 0.5
    var rule_y := clampf(size.y * 0.60, 40.0, size.y - 24.0)
    var half_span := minf(size.x * 0.42, 300.0)
    var art: Variant = _title_menu_art()
    var banner_sheet: Texture2D = art.banners_boss_sheet() as Texture2D if art != null else null
    if banner_sheet != null:
        last_title_art_used = true
        var src: Rect2 = art.BANNERS_BOSS_RECTS["area"] as Rect2
        var fit_scale := minf((size.x - 12.0) / maxf(1.0, src.size.x), (size.y - 4.0) / maxf(1.0, src.size.y))
        var draw_w := src.size.x * fit_scale
        var draw_h := src.size.y * fit_scale
        var is_boss_accent := banner_accent.r > banner_accent.g + 0.18
        var tint := Color(0.90, 0.72, 0.70, 0.92) if is_boss_accent else Color(0.84, 0.78, 0.72, 0.90)
        draw_texture_rect_region(
            banner_sheet,
            Rect2(mid_x - draw_w * 0.5, (size.y - draw_h) * 0.5, draw_w, draw_h),
            src,
            tint
        )
        # Feathered smoked-ink text bed over the central parchment band so ivory title & gold subtitle retain high contrast.
        var veil_w := minf(draw_w * 0.72, half_span * 1.95)
        var veil_x0 := mid_x - veil_w * 0.5
        var veil_bands := 20
        var v_slice := veil_w / float(veil_bands)
        for i in veil_bands:
            var u := (float(i) + 0.5) / float(veil_bands)
            var w := sin(u * PI)
            draw_rect(Rect2(veil_x0 + float(i) * v_slice, 6.0, v_slice + 1.0, maxf(4.0, size.y - 12.0)), Color(INK, 0.56 * w * w))
        _diamond(Vector2(mid_x, rule_y), 6.0, Color(COPPER, 0.88))
        _filled_diamond(Vector2(mid_x, rule_y), 2.6, banner_accent)
        return
    last_title_art_used = false
    draw_line(Vector2(mid_x - half_span, rule_y - 2.0), Vector2(mid_x - 16.0, rule_y - 2.0), Color(COPPER, 0.72), 1.0)
    draw_line(Vector2(mid_x + 16.0, rule_y - 2.0), Vector2(mid_x + half_span, rule_y - 2.0), Color(COPPER, 0.72), 1.0)
    draw_line(Vector2(mid_x - half_span * 0.68, rule_y + 2.0), Vector2(mid_x - 12.0, rule_y + 2.0), Color(COPPER, 0.42), 0.9)
    draw_line(Vector2(mid_x + 12.0, rule_y + 2.0), Vector2(mid_x + half_span * 0.68, rule_y + 2.0), Color(COPPER, 0.42), 0.9)
    _diamond(Vector2(mid_x - half_span, rule_y - 2.0), 4.0, Color(COPPER, 0.8))
    _diamond(Vector2(mid_x + half_span, rule_y - 2.0), 4.0, Color(COPPER, 0.8))
    _diamond(Vector2(mid_x, rule_y), 6.5, Color(COPPER, 0.9))
    _filled_diamond(Vector2(mid_x, rule_y), 2.8, banner_accent)

func boss_trail_state() -> Dictionary:
    var clamped_hp := clampf(hp_ratio, 0.0, 1.0)
    var clamped_trail := clampf(trail_ratio, clamped_hp, 1.0)
    var burn_span := maxf(0.0, clamped_trail - clamped_hp)
    var active := burn_span > 0.001
    return {
        "active": active,
        "hp_ratio": clamped_hp,
        "trail_ratio": clamped_trail,
        "burn_span": burn_span,
        "left_x": clamped_hp * size.x,
        "width": maxf(1.0, burn_span * size.x) if active else 0.0,
    }

func boss_phase_locket_states() -> Array[Dictionary]:
    var pad_x := 12.0
    var inner_w := maxf(8.0, size.x - pad_x * 2.0)
    var out: Array[Dictionary] = []
    for mark in phase_marks:
        var ratio := clampf(float(mark), 0.05, 0.95)
        var x := pad_x + inner_w * ratio
        var sealed := hp_ratio > ratio
        out.append({
            "ratio": ratio,
            "x": x,
            "sealed": sealed,
            "fractured": not sealed,
            "state": "sealed" if sealed else "fractured",
        })
    return out

func _boss_trail() -> void:
    # Deep obsidian recessed bevel track with subtle inner top shadow & engraved quarter ticks.
    draw_rect(Rect2(Vector2.ZERO, size), DARK_IRON)
    if size.y > 2.0:
        draw_rect(Rect2(Vector2(0.0, 1.0), Vector2(size.x, size.y - 2.0)), TRACK_BG)
    else:
        draw_rect(Rect2(Vector2.ZERO, size), TRACK_BG)
    var art: Variant = _title_menu_art()
    var banner_sheet: Texture2D = art.banners_boss_sheet() as Texture2D if art != null else null
    if banner_sheet != null and size.x > 4.0 and size.y > 1.0:
        last_title_art_used = true
        var boss_src: Rect2 = art.BANNERS_BOSS_RECTS["boss"] as Rect2
        draw_texture_rect_region(
            banner_sheet,
            Rect2(0.0, 0.5, size.x, maxf(1.0, size.y - 1.0)),
            Rect2(boss_src.position.x + 72.0, boss_src.position.y + 33.0, 416.0, 9.0),
            Color(0.30, 0.22, 0.24, 0.68)
        )
    else:
        last_title_art_used = false
    draw_line(Vector2(0.0, 0.6), Vector2(size.x, 0.6), Color(INK, 0.84), 1.2)
    if size.y >= 4.0:
        draw_line(Vector2(0.0, 1.6), Vector2(size.x, 1.6), Color(INK, 0.38), 0.85)
        draw_line(Vector2(0.0, size.y - 0.55), Vector2(size.x, size.y - 0.55), Color(COLD_IRON, 0.24), 0.8)
    for q_idx in [1, 2, 3]:
        var qx := size.x * (float(q_idx) * 0.25)
        draw_line(Vector2(qx, 1.0), Vector2(qx, size.y - 1.0), Color(INK, 0.38), 0.75)
    # Luminous white-gold-to-crimson Wound-Burn Afterglow Gradient with bright ivory cleavage edge.
    var st := boss_trail_state()
    if bool(st.active):
        var left_x := float(st.left_x)
        var width := float(st.width)
        var slices := clampi(int(ceil(width / 3.0)), 4, 24)
        var slice_w := width / float(slices)
        var hot_gold := BONE.lerp(GOLD, 0.26)
        for i in slices:
            var u := (float(i) + 0.5) / float(slices)
            var band_col: Color
            if u < 0.48:
                band_col = hot_gold.lerp(BRASS, u / 0.48)
            else:
                band_col = BRASS.lerp(THREAD, (u - 0.48) / 0.52)
            var sx := left_x + float(i) * slice_w
            var sw := minf(slice_w + 0.6, left_x + width - sx)
            draw_rect(Rect2(sx, 0.0, maxf(0.5, sw), size.y), band_col)
        if size.y >= 4.0:
            var glint_y := size.y * 0.30
            draw_line(Vector2(left_x, glint_y), Vector2(left_x + width, glint_y), Color(BONE, 0.58), 0.9)
        draw_line(Vector2(left_x, 0.0), Vector2(left_x, size.y), BONE, 1.5)
        draw_line(Vector2(left_x + width, 0.0), Vector2(left_x + width, size.y), BONE.lerp(GOLD, 0.28), 1.35)

func _boss_frame() -> void:
    var pad_x := 12.0
    var pad_y := 7.0
    var inner_w := maxf(8.0, size.x - pad_x * 2.0)
    var inner_h := maxf(4.0, size.y - pad_y * 2.0)
    var mid_y := size.y * 0.5
    var left_edge := pad_x - 2.6
    var right_edge := pad_x + inner_w + 2.6
    var top_edge := pad_y - 2.6
    var bot_edge := pad_y + inner_h + 2.6

    var art: Variant = _title_menu_art()
    var drew_boss_art: int = int(art.draw_boss_bar_frame(self, pad_x, pad_y, inner_w, inner_h, Color.WHITE)) if art != null else 0
    if drew_boss_art > 0:
        last_title_art_used = true
    else:
        last_title_art_used = false
        # 1. Soft feathered ink relief shadow behind the forged bezel (no opaque box).
        for band in 20:
            var u := (float(band) + 0.5) / 20.0
            var w := sin(u * PI)
            var slice_w := (inner_w + 18.0) / 20.0
            var bx := pad_x - 9.0 + float(band) * slice_w
            draw_rect(Rect2(bx, top_edge - 1.2, slice_w + 0.8, (bot_edge - top_edge) + 3.2), Color(INK, 0.42 * w))
        # 2. Forged cold-iron & antique-copper double-bevel Gothic Boss Frame + top specular hairline.
        var iron_outer := Rect2(left_edge, top_edge, right_edge - left_edge, bot_edge - top_edge)
        var copper_inner := Rect2(pad_x - 1.2, pad_y - 1.2, inner_w + 2.4, inner_h + 2.4)
        draw_rect(iron_outer.grow(0.9), Color(INK, 0.78), false, 1.8)
        draw_rect(iron_outer, Color(COLD_IRON, 0.90), false, 1.3)
        draw_rect(copper_inner, Color(COPPER, 0.88), false, 1.05)
        draw_line(Vector2(left_edge + 5.0, top_edge - 0.4), Vector2(right_edge - 5.0, top_edge - 0.4), Color(SILVER_EDGE, 0.64), 0.75)
        draw_line(Vector2(pad_x + 2.0, pad_y - 1.3), Vector2(pad_x + inner_w - 2.0, pad_y - 1.3), Color(BONE, 0.30), 0.65)

        # 3. Riveted corner brackets wrapping all 4 corners of the bezel.
        var arm_x := 8.5
        var arm_y := 3.8
        for sx: float in [-1.0, 1.0]:
            var cx := left_edge if sx < 0.0 else right_edge
            var dx := -sx
            for sy: float in [-1.0, 1.0]:
                var cy := top_edge if sy < 0.0 else bot_edge
                var dy := -sy
                var bracket := PackedVector2Array([
                    Vector2(cx, cy + dy * arm_y),
                    Vector2(cx, cy),
                    Vector2(cx + dx * arm_x, cy),
                ])
                draw_polyline(bracket, Color(SILVER_EDGE if sy < 0.0 else COPPER, 0.86), 1.35)
                _rivet(Vector2(cx + dx * 2.2, cy + dy * 1.6), 1.2, sy < 0.0 and hp_ratio > 0.0)

        # 4. Ornamental left/right spear-finial filigree wings.
        for side: float in [-1.0, 1.0]:
            var root_x := left_edge if side < 0.0 else right_edge
            var spear := PackedVector2Array([
                Vector2(root_x, mid_y - 3.4),
                Vector2(root_x + side * 7.5, mid_y - 1.7),
                Vector2(root_x + side * 16.5, mid_y),
                Vector2(root_x + side * 7.5, mid_y + 1.7),
                Vector2(root_x, mid_y + 3.4),
            ])
            draw_colored_polygon(spear, FORGED_SLATE)
            var spear_rim := spear.duplicate()
            spear_rim.append(spear[0])
            draw_polyline(spear_rim, Color(SILVER_EDGE, 0.82), 0.85)
            draw_polyline(PackedVector2Array([
                Vector2(root_x + side * 1.2, mid_y - 3.6),
                Vector2(root_x + side * 6.4, mid_y - 5.6),
                Vector2(root_x + side * 10.6, mid_y - 3.0),
            ]), Color(COPPER, 0.82), 0.95)
            draw_polyline(PackedVector2Array([
                Vector2(root_x + side * 1.2, mid_y + 3.6),
                Vector2(root_x + side * 6.4, mid_y + 5.6),
                Vector2(root_x + side * 10.6, mid_y + 3.0),
            ]), Color(COPPER, 0.76), 0.95)
            var jewel_c := Vector2(root_x + side * 5.2, mid_y)
            _filled_diamond(jewel_c, 3.0, BRASS_DARK)
            _diamond(jewel_c, 3.3, GOLD)
            _filled_diamond(jewel_c, 1.3, BONE)

    # 5. Phase Locket Medallions at each phase_marks ratio (intact sealed gold/bone vs fractured split-diamond copper crest).
    for locket: Dictionary in boss_phase_locket_states():
        var x := float(locket.x)
        var sealed := bool(locket.sealed)
        var top_c := Vector2(x, pad_y - 3.6)
        var bot_c := Vector2(x, pad_y + inner_h + 3.3)
        if sealed:
            draw_line(Vector2(x + 0.7, pad_y - 3.2), Vector2(x + 0.7, pad_y + inner_h + 3.2), Color(INK, 0.72), 2.4)
            draw_line(Vector2(x, pad_y - 3.2), Vector2(x, pad_y + inner_h + 3.2), BONE, 1.45)
            draw_circle(top_c + Vector2(0.0, 0.5), 4.3, Color(INK, 0.74))
            _filled_diamond(top_c, 3.8, GOLD)
            _filled_diamond(top_c, 1.9, BONE)
            _diamond(top_c, 4.0, BONE)
            _filled_diamond(bot_c, 2.2, GOLD)
            _diamond(bot_c, 2.4, Color(BONE, 0.82))
        else:
            draw_line(Vector2(x, pad_y - 2.4), Vector2(x, pad_y + inner_h + 2.4), Color(DARK_IRON, 0.86), 2.0)
            draw_line(Vector2(x - 1.1, pad_y - 2.0), Vector2(x - 1.1, pad_y + inner_h + 2.0), Color(COPPER, 0.44), 0.85)
            draw_line(Vector2(x + 1.1, pad_y - 2.0), Vector2(x + 1.1, pad_y + inner_h + 2.0), Color(COPPER, 0.44), 0.85)
            var left_shard := PackedVector2Array([
                top_c + Vector2(-1.4, -3.5),
                top_c + Vector2(-4.3, 0.0),
                top_c + Vector2(-1.4, 3.4),
                top_c + Vector2(-2.1, 0.0),
            ])
            var right_shard := PackedVector2Array([
                top_c + Vector2(1.4, -3.4),
                top_c + Vector2(4.3, 0.0),
                top_c + Vector2(1.4, 3.5),
                top_c + Vector2(2.1, 0.0),
            ])
            draw_colored_polygon(left_shard, Color(BRASS_DARK, 0.90))
            draw_colored_polygon(right_shard, Color(BRASS_DARK, 0.90))
            draw_polyline(PackedVector2Array([left_shard[0], left_shard[1], left_shard[2], left_shard[3], left_shard[0]]), Color(COPPER, 0.76), 0.9)
            draw_polyline(PackedVector2Array([right_shard[0], right_shard[1], right_shard[2], right_shard[3], right_shard[0]]), Color(COPPER, 0.76), 0.9)
            draw_line(top_c + Vector2(-0.8, -3.0), top_c + Vector2(0.8, 3.0), Color(THREAD, 0.65), 0.95)
            _diamond(bot_c, 1.9, Color(COPPER, 0.42))

func _win_banner() -> void:
    _feathered_band(0.76)
    var mid_x := size.x * 0.5
    var half_span := minf(size.x * 0.44, 430.0)
    var art: Variant = _title_menu_art()
    var banner_sheet: Texture2D = art.banners_boss_sheet() as Texture2D if art != null else null
    if banner_sheet != null:
        last_title_art_used = true
        var src: Rect2 = art.BANNERS_BOSS_RECTS["victory"] as Rect2
        var crest_w := minf(size.x * 0.56, 480.0)
        var crest_h := crest_w * (src.size.y / maxf(1.0, src.size.x))
        draw_texture_rect_region(
            banner_sheet,
            Rect2(mid_x - crest_w * 0.5, -crest_h * 0.56, crest_w, crest_h),
            src,
            Color.WHITE
        )
        draw_line(Vector2(mid_x - half_span * 0.82, size.y - 5.0), Vector2(mid_x + half_span * 0.82, size.y - 5.0), Color(COPPER, 0.58), 1.0)
        _diamond(Vector2(mid_x - half_span * 0.82, size.y - 5.0), 3.4, Color(COPPER, 0.74))
        _diamond(Vector2(mid_x + half_span * 0.82, size.y - 5.0), 3.4, Color(COPPER, 0.74))
        _diamond(Vector2(mid_x, size.y - 5.0), 4.2, GOLD)
        return
    last_title_art_used = false
    draw_line(Vector2(mid_x - half_span, 5.0), Vector2(mid_x + half_span, 5.0), Color(COPPER, 0.62), 1.0)
    draw_line(Vector2(mid_x - half_span * 0.82, size.y - 5.0), Vector2(mid_x + half_span * 0.82, size.y - 5.0), Color(COPPER, 0.52), 1.0)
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
                draw_arc(c-Vector2(0,d*.42),d*.48,PI,TAU,48,BONE,1.2)
                draw_polyline(PackedVector2Array([c+Vector2(-d*.48,-d*.42),c+Vector2(-d*.62,d*.58),c+Vector2(-d*.8,d*.73),c+Vector2(d*.8,d*.73),c+Vector2(d*.62,d*.58),c+Vector2(d*.48,-d*.42)]),BONE,1.2)
                draw_circle(c+Vector2(0,d*.88),5,COPPER)
            else:
                draw_rect(Rect2(c-Vector2(55,77),Vector2(110,154)),BONE,false,1.0)
                for y in range(-52,60,23):draw_line(c+Vector2(-32,y),c+Vector2(33,y),COPPER,.8)
        return
    if kind=="tactical":
        _tactical_socket()
        return
    if kind=="location":
        var y := size.y*.5
        draw_line(Vector2(0,y),Vector2(69,y),Color(COPPER,.6),1.0)
        draw_line(Vector2(size.x-69,y),Vector2(size.x,y),Color(COPPER,.6),1.0)
        _diamond(Vector2(54,y),6)
        _diamond(Vector2(size.x-54,y),6)
        draw_line(Vector2(size.x*.5-47,size.y-3),Vector2(size.x*.5+47,size.y-3),Color(COPPER,.4),1.0)
        _diamond(Vector2(size.x*.5,size.y-3),4)
        return
    if kind=="well":
        draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.025,.025,.13))
        draw_line(Vector2(0,0),Vector2(0,size.y),Color(COPPER,.28),.7)
        _diamond(Vector2(0,12),3,Color(COPPER,.6))
        return
    if kind=="hud":
        _hud_crest_and_spool()
        return
    draw_texture_rect(FOLIO,Rect2(Vector2.ZERO,size),false)
    var panel_sheet: Texture2D = RELIQUARY_ART.hud_plate_panel_sheet()
    if panel_sheet != null and kind in ["frame", "map", "dialogue"]:
        var border_px := minf(24.0, minf(size.x, size.y) * 0.22)
        RELIQUARY_ART.draw_nine_patch(
            self,
            panel_sheet,
            RELIQUARY_ART.HUD_PLATE_PANEL_RECTS["panel"] as Rect2,
            Rect2(Vector2.ZERO, size),
            36.0, 36.0, 36.0, 36.0,
            border_px, border_px, border_px, border_px,
            Color(1.0, 0.98, 0.94, 0.86),
            0.0
        )
    if kind in ["frame","map"]:
        var y := 70.0 if kind=="map" else 94.0
        draw_line(Vector2(30,y),Vector2(size.x-30,y),Color(COPPER,.45),.7)
        draw_line(Vector2(30,y),Vector2(171,y),Color(COPPER,.7),.7)
        _diamond(Vector2(180,y),5)
        _diamond(Vector2(size.x-32,y),3)
