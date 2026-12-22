extends Node2D
## Copper plates, a folded skiff and the two sides of a damaged muster roll.
## Reuse the shipped prop sheets at their native aspect. No collision geometry.
const ART := preload("res://scripts/world_secret_seal_art.gd")
const LIGHT := preload("res://scripts/first_court_presentation.gd")
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")
const RACK := "res://assets/sprites/world/history/relic_04_reversed_badges.png"
const PRESS := "res://assets/sprites/world/history/relic_06_scraped_page.png"
const PULLEY := "res://assets/sprites/world/mechanisms/cave_lift_pulley_counterweight.png"
const ENGINE := "res://assets/sprites/world/history/relic_03_pump_manifold.png"
const TROUGH := "res://assets/sprites/world/landmarks/ch02_foundry_service_rig.png"
const INK := Color("241623")
const SILK := Color("db263a")
const GOLD := Color("eab778")
const PAPER := Color("fff0c1")
const TIDE := Color("8aebe5")

func _type(text: String, center: Vector2, size_px: int, color: Color, outline := true) -> void:
    var at := center + Vector2(-110, size_px * 0.36)
    if outline:
        draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, 220, size_px, 4, INK)
    draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, 220, size_px, color)

func _sheet(path: String, origin: Vector2, source: Rect2, factor := 1.0, tint := Color.WHITE) -> void:
    var texture := ART.load_texture(path)
    if texture:
        draw_texture_rect_region(texture, Rect2(origin, source.size * factor), source, tint)

func _light(at: Vector2, radius: float) -> void:
    var extent := Vector2.ONE * radius
    draw_texture_rect(LIGHT.warm_light_texture(), Rect2(at - extent, extent * 2.0), false)

func draw_knot(at: Vector2, factor := 1.0) -> void:
    draw_set_transform(at, -0.16, Vector2.ONE * factor)
    var thread := PackedVector2Array([Vector2(-8, 19), Vector2(0, 0), Vector2(-11, -7), Vector2(-9, 0),
        Vector2(0, 2), Vector2(9, -6), Vector2(11, -1), Vector2(0, 1), Vector2(6, 15)])
    draw_polyline(thread, INK, 5, true)
    draw_polyline(thread, SILK.darkened(0.22), 3, true)
    draw_polyline(thread, Color("f57e54"), 0.88, true)
    draw_circle(Vector2.ZERO, 4, INK)
    draw_circle(Vector2.ZERO, 3, GOLD)
    draw_circle(Vector2(-1, -1), 1, PAPER)
    draw_set_transform(Vector2.ZERO)

func _chain(x: float, start: float, end: float, phase := 0.0) -> void:
    draw_line(Vector2(x, start), Vector2(x, end), INK, 3)
    var y := start + fposmod(phase, 9.0)
    while y < end - 4:
        draw_line(Vector2(x - 1, y), Vector2(x - 1, y + 4), GOLD.darkened(0.4), 1.5)
        draw_line(Vector2(x + 1, y + 1), Vector2(x + 1, y + 4), GOLD.darkened(0.6), 1.0)
        y += 9

func draw_wheel(at: Vector2, working: bool, time: float) -> void:
    var angle := time * 1.6 if working else 0.0
    _chain(at.x, at.y - 72, at.y - 4)
    _chain(at.x - 34, at.y + 8, at.y + 106, angle * 33.0)
    _chain(at.x + 31, at.y + 8, at.y + 142, -angle * 33.0)
    if working:
        _light(at + Vector2(0, 10), 84)
    _sheet(PULLEY, at + Vector2(-64, -75), Rect2(0, 0, 256, 256), 0.5, Color.WHITE if working else Color("adbcbd"))
    # The two cord markers follow opposite sides of the chain over the rim.
    var center := at + Vector2(-1, 9)
    for i in 6:
        var ray := Vector2.from_angle(angle + i * TAU / 6.0)
        draw_line(center + ray * 8, center + ray * 26, INK, 5, true)
        draw_line(center + ray * 8, center + ray * 26, GOLD.darkened(0.18) if working else Color("665448"), 2, true)
        draw_circle(center + ray * 27, 2.1, PAPER if working else GOLD.darkened(0.6))
    draw_circle(center, 7.0, INK)
    draw_circle(center, 4, GOLD if working else Color("604941"))
    draw_knot(center + Vector2.from_angle(angle) * 32, 0.75)
    _sheet(PULLEY, at + Vector2(-55, 70 + sin(angle) * 16), Rect2(256, 0, 256, 256), 0.17)

func draw_muster(working: bool, knotted: bool, heard: bool, copied: bool, home: bool, badge: bool, rubbing: bool, call_line: String, time: float) -> void:
    _chain(-62, -162, -50)
    _chain(62, -162, -50)
    var center := Vector2(0, 17)
    if home or working:
        _light(center, 106)
    var origin := Vector2(-96, -66)
    if home or badge:
        _sheet(RACK, origin, Rect2(0, 0, 192, 114))
    else:
        # Leave the middle hook genuinely empty, even on a non-speaking pass.
        for part in [Rect2(0, 0, 192, 51), Rect2(0, 51, 80, 63), Rect2(111, 51, 81, 63)]:
            _sheet(RACK, origin + part.position, part)
    if copied or rubbing:
        _chain(114, -150, -28)
        draw_leaf(Vector2(114, 12), copied, false)
    if home:
        for entry in [["时岚", -32], ["阿禾", 0], ["舟九", 31]]:
            var label := String(entry[0])
            for i in 2:
                _type(label[i], Vector2(entry[1], 10 + i * 17), 15, PAPER)
        draw_knot(Vector2(0, -17), 0.8)
    elif knotted or heard or badge:
        draw_knot(Vector2(0, -17), 1.0)
        draw_line(Vector2(0, -15), center, SILK, 2.0, true)
        _type("禾" if heard else "木", center, 22, PAPER)
    else:
        draw_arc(Vector2(0, -12), 5, -0.5, 3.6, 12, GOLD, 2, true)
    for x in [-64, 64]:
        draw_circle(Vector2(x, 46), 5.0, INK)
        draw_circle(Vector2(x, 46), 3.2, GOLD.darkened(0.28))
    if not call_line.is_empty():
        var caption := String(TranslationServer.translate(call_line))
        draw_rect(Rect2(-81, 50, 162, 25), Color("251b19ec"))
        for y in [50, 75]:
            draw_line(Vector2(-81, y), Vector2(81, y), GOLD.darkened(0.28), 1.3)
        _type(caption, Vector2(0, 62), 13 if caption.length() > 12 else 16, PAPER)
    if working:
        var clip := Vector2(114, -71)
        _chain(clip.x, -162, clip.y - 10)
        _sheet(PULLEY, clip - Vector2(36, 47), Rect2(0, 0, 256, 256), 0.28)
        draw_circle(clip + Vector2.from_angle(time * 1.6) * 15, 2.8, PAPER)

func draw_pump(working: bool, outlet: bool, time: float) -> void:
    var at := Vector2(-77, -65) if outlet else Vector2(-94, -73)
    var size := 0.86 if outlet else 1.0
    var beat := sin(time * 4.0) if working else 0.0
    _sheet(ENGINE, at, Rect2(192 if beat > 0.0 else 0, 0, 192, 160), size, Color.WHITE if working else Color("9aaaad"))
    var gauge := at + Vector2(91, 79) * size
    var needle := Vector2.from_angle(-1.2 + beat * 0.48 if working else 2.35) * 16 * size
    if working:
        _light(gauge, 40)
    draw_line(gauge, gauge + needle, SILK if working else INK, 2.2, true)
    draw_circle(gauge, 3, INK)
    for i in 3:
        var lip := at + Vector2(163, 69 + 24 * i) * size
        draw_circle(lip, 2, TIDE if working else Color("393e3d"))
        if working:
            for j in 7:
                var u := fposmod(time * 1.5 + j / 7.0 + i * 0.21, 1.0)
                var drop := lip + Vector2(16 * u, (75 - i * 17) * u * u)
                draw_line(drop, drop + Vector2(1, 3 + 4 * u), Color(TIDE, 1.0 - u * u), 2.0, true)

static func _jet(t: float) -> Vector2:
    return Vector2(17 + t * 144, -376 * t + 276 * t * t)

static func boat_position(time: float, working: bool, moving: bool, collected: bool) -> Vector2:
    if not working:
        return Vector2(17 + sin(time * 1.4) * 22, sin(time * 2.3) * 1.6)
    if collected and (not moving or time > 8.0):
        return Vector2(149, 94 + sin(time * 2) * 1.3)
    if not moving:
        return Vector2(283, -108)
    # A surge lifts the skiff over the lip before the upper trough takes it
    # to the badge. A fresh boat comes out at the inlet on the next stroke.
    var cycle := time if collected else fposmod(time, 7.6)
    if cycle < 2.5:
        return _jet(clampf((cycle - 0.5) * 0.5, 0.0, 1.0))
    if collected and cycle > 6.0:
        var drop := (cycle - 6.0) * 0.5
        return Vector2(283 - 134 * drop, -108 + 202 * drop * drop)
    var run := smoothstep(2.5, 5.8, cycle)
    return Vector2(161 + 122 * run, -100 - 8 * run + sin(time * 2.7) * 1.7)

func _skiff(at: Vector2, tied: bool, angle: float) -> void:
    draw_set_transform(at, angle)
    var hull := PackedVector2Array([Vector2(-27, -14), Vector2(-7, -10), Vector2(4, -26),
        Vector2(11, -11), Vector2(27, -15), Vector2(13, 0), Vector2(-12, 0), Vector2(-27, -14)])
    draw_colored_polygon(hull, PAPER)
    draw_colored_polygon(PackedVector2Array([hull[0], hull[5], hull[6]]), Color("d2a671"))
    draw_colored_polygon(PackedVector2Array([hull[2], hull[3], Vector2(1, -7)]), GOLD)
    draw_polyline(hull, INK, 2, true)
    draw_line(Vector2(-13, -10), Vector2(11, -3), Color("97724c"), 1.3, true)
    draw_set_transform(Vector2.ZERO)
    if tied:
        draw_knot(at + Vector2(-18, -9), 0.55)

func _backflow(time: float) -> void:
    var water := PackedVector2Array()
    var edge := PackedVector2Array()
    for i in 37:
        var center := _jet(i / 36.0)
        water.append(center + Vector2(1.6 * sin(time * 5 - i * 0.7), 4))
        edge.append(center + Vector2(-3, 1.8 * sin(i - time * 5)))
    draw_polyline(water, Color("115464a0"), 15, true)
    draw_polyline(water, Color("53cde279"), 9, true)
    draw_polyline(edge, Color("a2f8fbb0"), 1.6, true)
    for i in 20:
        var u := fposmod(time * 0.68 + i * 0.05, 1.0)
        var p := _jet(u) + Vector2(12 * sin(i * 6.6), 10 * cos(i * 8.4))
        draw_circle(p, 1.3 + 0.7 * sin(i), Color(TIDE, sin(u * PI)))
    for i in 8:
        var u := fposmod(time * 0.4 + i * 0.125, 1.0)
        var p := Vector2(157 + 139 * u, -98 - 8 * u + sin(i) * 2)
        draw_line(p, p + Vector2(10, -1), Color(TIDE, 0.8 * sin(u * PI)), 1.8, true)

func draw_canal(at: Vector2, working: bool, badge: bool, tied: bool, time: float) -> void:
    _sheet(TROUGH, Vector2(-44, 2), Rect2(348, 153, 162, 82), 0.61)
    draw_line(Vector2(-36, 2), Vector2(50, 2), Color("2d96ab99"), 7.0, true)
    draw_line(Vector2(-31, 0), Vector2(51, 0), TIDE, 1.5, true)
    if working:
        _backflow(time)
        _light(Vector2(330, -132), 63)
    # The upper pickup is always reachable. Only the impression behind the
    # water is obscured, so a player who came early still finds the old notch.
    var mark := Vector2(323, -164)
    _chain(mark.x, mark.y - 165, mark.y - 16)
    _sheet(RACK, mark - Vector2(23, 41), Rect2(80, 41, 31, 71), 1.45)
    if working or badge:
        _type("禾", mark + Vector2(0, 13), 22, PAPER)
        draw_knot(mark - Vector2(0, 18), 0.66)
        if badge:
            draw_arc(mark + Vector2(0, 12), 23, 0.3, 2.8, 14, GOLD, 2, true)
    if not working:
        for i in 7:
            var p := mark + Vector2(-26 + i * 9, -61)
            draw_line(p, p + Vector2(-3, 105), Color("338fb292"), 9.0)
            var ripple := p + Vector2(-2, fposmod(time * 50 + i * 25, 91))
            draw_line(ripple, ripple + Vector2(-1, 11), Color("acf4fd96"), 1.8)
    for i in 3:
        var span := 21.0 + i * 5
        draw_arc(at + Vector2(0, -span + 2 + i * 3), span, 0.7, 2.44, 10, Color(TIDE, 0.85 - i * 0.2), 1.6, true)
    _skiff(at, tied, -0.35 if at.y < -6 and at.y > -82 else sin(time * 2.5) * 0.06)

func draw_leaf(at: Vector2, signed_copy: bool, reverse: bool) -> void:
    _sheet(PRESS, at - Vector2(40, 46), Rect2(34, 9, 124, 141), 0.65)
    _type(String(TranslationServer.translate("阿禾")), at + Vector2(3, -10), 18, INK, false)
    if not signed_copy:
        draw_line(at + Vector2(-27, -3), at + Vector2(31, -12), Color("a42c22"), 1.8, true)
    if reverse:
        var legend := String(TranslationServer.translate("子承"))
        _type(legend, at + Vector2(1, 11), 10 if legend.length() > 2 else 14, Color("6d141c"), false)
    if signed_copy:
        draw_knot(at + Vector2(22, 18), 0.65)

func _candle(at: Vector2, time: float) -> void:
    _light(at + Vector2(0, -27), 68 + 3 * sin(time * 3))
    draw_line(at, at - Vector2(0, 19), INK, 11)
    draw_line(at, at - Vector2(0, 18), PAPER, 8)
    draw_line(at + Vector2(-10, 0), at + Vector2(10, 0), INK, 4)
    draw_line(at + Vector2(-9, -2), at + Vector2(9, -2), GOLD, 2)
    var fire := at - Vector2(0, 25)
    draw_circle(fire, 5, Color("ed8d40"))
    draw_line(fire, fire + Vector2(sin(time * 5) * 2, -9), GOLD, 4, true)
    draw_circle(fire, 2.7, Color.WHITE)

func _counterseal(pan: Vector2) -> void:
    # Hang a narrow counterfoil from the raised pan. Its chain runs through
    # the centre of the pan, so the writing needs to hang below the brass.
    var top := pan + Vector2(0, 57)
    draw_line(top, top + Vector2(0, 16), INK, 3)
    var tag := Rect2(top + Vector2(-36, 12), Vector2(72, 32))
    draw_rect(tag.grow(3), INK)
    draw_rect(tag.grow(1), GOLD)
    draw_rect(tag, Color("702224"))
    draw_rect(tag.grow(-3), Color("bf8057"), false, 1)
    var legend := String(TranslationServer.translate("子承"))
    _type(legend, tag.get_center(), 10 if legend.length() > 2 else 18, PAPER, false)

func draw_archive(slid: bool, seconds: float, kept: bool, reverse: bool, weighing: bool, pan: Vector2, time: float) -> void:
    # z = -2. The solid shelf itself occludes the sheet until the player
    # moves it. Warm light and loose leaves point back up from both ledges.
    var at := Vector2(66, 56)
    if slid:
        if seconds > 0.0:
            _light(at, 86)
            draw_leaf(at, false, false)
        else:
            _sheet(PRESS, at - Vector2(62, 52), Rect2(0, 0, 192, 160), 0.65, Color("b7aca9"))
    _candle(Vector2(-1, 199), time)
    _candle(Vector2(146, 246), time + 1.0)
    for i in 4:
        var u := fposmod(time * 0.25 + i * 0.25, 1.0)
        var leaf := Vector2(112 - u * 105 + sin(u * TAU * 1.5) * 27, 105 + u * 93)
        draw_set_transform(leaf, sin(u * 13) * 0.68)
        draw_rect(Rect2(-8, -4, 17, 9), INK)
        draw_rect(Rect2(-7, -3, 15, 7), PAPER)
        draw_line(Vector2(-5, 1), Vector2(5, 0), Color("7a252a"), 1.5, true)
        draw_set_transform(Vector2.ZERO)
    if kept and seconds <= 0.0:
        draw_leaf(Vector2(112, 202), false, reverse)
    if weighing and reverse:
        _counterseal(pan)
