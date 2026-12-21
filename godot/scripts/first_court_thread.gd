extends Node2D
## The two step lamps mark a place to try a real thread skill. The route
## observes accepted actions, never spends thread or supplies another attack.
const MOTION := preload("res://scripts/decorative_motion.gd")
const ART := preload("res://scripts/world_secret_seal_art.gd")
const SHEET := "res://assets/sprites/world/landmarks/ch01_first_court_pathlamps.png"
const LIT_FLAG := "first_court_lamps_lit"
const LAMP_A := "BrambleLamp_entry_step_a"
const LAMP_B := "BrambleLamp_entry_step_b"
const BRASS := Color("deae66")
const INK := Color("251820")
const SILK := Color("ef394e")
const CORE := Color("ffe3a0")

var level: Node
var start: Node2D
var end: Node2D
var lit := false
var spent := 0
var recovered := 0
var response := ""
var _motion := MOTION.new()
var _length := Vector2.ZERO
var _progress := 0.0
var threshold := Vector2.INF
var _skill_revision := -1
var _skill: Dictionary = {}

func setup(host: Node, lamps: Node2D) -> void:
    level = host
    name = "FirstThread"
    start = lamps.get_node(LAMP_A)
    end = lamps.get_node(LAMP_B)
    position = lamps.position + start.position
    _length = end.position - start.position
    z_index = -4
    lamps.get_parent().add_child(self)
    var sheet := ART.load_texture(SHEET)
    if sheet != null and sheet.get_size() == Vector2(384, 256):
        start.lantern_sheet = sheet
        end.lantern_sheet = sheet
    # Mark where a fresh encounter can start. No invisible wall or collider.
    for spawn: Dictionary in level.config.get("enemy_spawns", []):
        if spawn.get("encounter_role") != "first_readable_duel":
            continue
        var margin := float(spawn.encounter_profile.get("leash_attack_margin", 42.0))
        for platform: Dictionary in level.config.platforms:
            if platform.id == spawn.platform_id:
                threshold = Vector2(float(spawn.position[0]) - float(spawn.leash_radius) - margin, platform.rect[1])
                break
        break
    lit = bool(level.story_flags.get(LIT_FLAG, false))
    _set_light(1.0 if lit else 0.0)
    set_process(false)
    level.player.skill_cast.connect(_on_cast)
    level.player.melee_thread_returned.connect(_on_return)

func _active() -> bool:
    # A prefetched neighbour and the current region can share one player.
    return is_inside_tree() and level.flat_map_art == get_parent() and not level.world_loading \
        and not level.chapter_transitioning and level.active_overlay.is_empty() \
        and level.player.hp > 0 and not (is_instance_valid(level.world_passage) and level.world_passage.active)

func at_lamps(point: Vector2) -> bool:
    var offset := point - position
    var height := _length.y * clampf(offset.x / _length.x, 0.0, 1.0)
    return offset.x >= -80.0 and offset.x <= _length.x + 55.0 and absf(offset.y - height) < 134.0

func lamp_lesson() -> String:
    if level.build_system == null or level.active_save_point_id != "start":
        return ""
    var system: RefCounted = level.build_system
    if _skill_revision != system.state_revision:
        _skill = system.selected_skill()
        _skill_revision = system.state_revision
    var cost := int(_skill.get("energy_cost", 0))
    if cost <= 0 or level.player.energy < cost or float(system.cooldowns.get(_skill.id, 0.0)) > 0.0:
        return ""
    var key: String = level.ui_shell._short_binding("skill_1")
    if key == "未设置":
        return ""
    return "按 %s 施放%s，花 %d 绯线点亮苔灯。" % [key, _skill.name, cost]

func approaching_duel(point: Vector2) -> bool:
    return point.x >= position.x + _length.x - 12.0 and point.y >= position.y - 132.0

func _on_cast(_id: String) -> void:
    if lit or not _active() or level.current_room_id != "entry_bell" or not at_lamps(level.player.position):
        return
    var paid := int(level.player.active_skill.get("energy_cost", 0))
    if paid <= 0:
        return
    # Persist the light with the next normal world save. It has no effect on
    # checkpoint selection, exploration counters, skill practice or progression.
    lit = true
    level.story_flags[LIT_FLAG] = true
    spent = paid
    response = "苔灯亮了。线术消耗了 %d 绯线。" % spent
    if _animate():
        set_process(true)
    else:
        _set_light(1.0)

func _on_return(amount: int) -> void:
    if amount <= 0 or not _active() or level.current_room_id != "moss_descent":
        return
    var ui: Node = level.ui_shell
    if not ui.accessibility.get("tutorial_hints", true) or ui.has_active_feedback():
        return
    # A second hit can fill the remaining point. Update the same lesson,
    # but don't bring it back on every later visit to the corridor.
    if level.story_flags.get("tutorial_action_seen_reclaim", false) and (ui.opening_lesson_stage != "reclaim" or ui.toast_age >= 5.5):
        return
    recovered += amount
    response = "挥刃已收回 %d 绯线。受伤后可用绯线缝补。" % recovered

func _animate() -> bool:
    return MOTION.enabled and bool(level.ui_shell.accessibility.get("flash_enabled", true))

func _set_light(progress: float) -> void:
    _progress = progress
    for i in 2:
        var strength := smoothstep(0.54 * i, 0.46 + 0.54 * i, progress)
        var lamp := start if i == 0 else end
        lamp.kindle(strength)
    queue_redraw()

func _process(delta: float) -> void:
    if not _animate() or level.flat_map_art != get_parent() or level.current_room_id != "entry_bell":
        _set_light(1.0)
        set_process(false)
        return
    var bounds := Rect2(-50, -100, _length.x + 100, _length.y + 130)
    if _motion.step(self, delta, [bounds]):
        _set_light(minf(1.0, _motion.elapsed / 0.68))
        if _progress >= 1.0:
            set_process(false)

func _point(t: float) -> Vector2:
    # The silk hangs between the two real finials, well before the open shaft.
    var top := -70.0 if start.lantern_sheet != null else -40.0
    return _length * t + Vector2(0, top + 4.0 * t * (1.0 - t) * 9.0)

func _draw() -> void:
    if threshold.is_finite() and start.lantern_sheet != null:
        draw_texture_rect_region(start.lantern_sheet, Rect2(threshold - position - Vector2(19.2, 70.5), Vector2(38.4, 76.8)), Rect2(256, 0, 128, 256))
    var cord := PackedVector2Array()
    var bright := PackedVector2Array()
    for i in 25:
        var t := i / 24.0
        cord.append(_point(t))
        if t < _progress:
            bright.append(cord[i])
    draw_polyline(cord, INK, 3.0)
    draw_polyline(cord, Color("995843"), 1.1)
    if not bright.is_empty():
        bright.append(_point(_progress))
        draw_polyline(bright, SILK, 2.4)
        draw_polyline(bright, CORE, 0.9)
    # Little drop-shaped bobbins are visible even in reduced motion.
    for i in 3:
        var t := 0.25 * (i + 1)
        var at := _point(t)
        var awake := _progress >= t
        var tip := at + Vector2(0, 13 if i == 1 else 8)
        draw_line(at, tip, INK, 3.0)
        draw_line(at, tip, BRASS, 1.0)
        var gem := PackedVector2Array([tip + Vector2(0, -5), tip + Vector2(3, 0), tip + Vector2(0, 5), tip + Vector2(-3, 0)])
        draw_colored_polygon(gem, SILK if awake else INK)
        gem.append(gem[0])
        draw_polyline(gem, CORE if awake else BRASS, 1.1)
        if awake:
            draw_circle(tip, 1.6, CORE)
    if _progress > 0.0 and _progress < 1.0:
        var ember := _point(_progress)
        draw_circle(ember, 7, Color(1.0, 0.30, 0.13, 0.35))
        draw_circle(ember, 3, CORE)
