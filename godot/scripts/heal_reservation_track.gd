extends Control
## This is the already-paid channel's split, never another available-thread bar.
## Red = interruption loss; gold = refundable now; grey = capacity overflow.
const READOUT = preload("res://scripts/heal_resource_readout.gd")
const RELIQUARY_ART = preload("res://scripts/ui_reliquary_art.gd")
var state: Dictionary = {}

static func segments(snapshot: Dictionary, extent: float) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var reserved := READOUT.whole(snapshot.get("reserved", 0))
    if not bool(snapshot.get("active", false)) or reserved <= 0 or not is_finite(extent) or extent <= 0:
        return result
    var loss := mini(reserved, READOUT.whole(snapshot.get("loss", 0)))
    var returned := mini(reserved - loss, READOUT.whole(snapshot.get("returned", 0)))
    var overflow := reserved - loss - returned
    var offset := 0.0
    var parts := [{"kind":"loss", "amount":loss},
        {"kind":"return", "amount":returned}, {"kind":"capacity", "amount":overflow}]
    for part in parts:
        if int(part.amount) <= 0:
            continue
        var width := extent * float(part.amount) / float(reserved)
        result.append({"kind":part.kind, "amount":part.amount,
            "rect":Rect2(offset, 0, width, 4)})
        offset += width
    return result

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    position = Vector2(30, 236)
    size = Vector2(300, 4)
    visible = false

func update_snapshot(snapshot: Dictionary, obscured: bool) -> void:
    var next_visible := bool(snapshot.get("active", false)) and not obscured and int(snapshot.get("reserved", 0)) > 0
    visible = next_visible
    if state == snapshot:
        return
    state = snapshot.duplicate(true)
    queue_redraw()

func _draw() -> void:
    var parts := segments(state, size.x)
    if parts.is_empty():
        return
    var w := size.x
    var h := maxf(4.0, size.y)
    var mid_y := h * 0.5
    # Forged obsidian trough and aged-brass bezel rails (kept within compact HUD margin,
    # strictly clearing HealReservationReadout above y=233).
    var spool_sheet: Texture2D = RELIQUARY_ART.silk_spool_sheet()
    if spool_sheet != null:
        RELIQUARY_ART.draw_three_patch_h(
            self,
            spool_sheet,
            RELIQUARY_ART.SILK_SPOOL_RECTS["gauge"] as Rect2,
            Rect2(-5.0, -2.0, w + 10.0, h + 4.0),
            28.0, 28.0, 12.0, 12.0,
            Color(0.95, 0.92, 0.88, 0.92)
        )
    draw_rect(Rect2(-2.0, -1.5, w + 4.0, h + 3.0), Color(0.07, 0.06, 0.08, 0.72 if spool_sheet != null else 0.92))
    draw_rect(Rect2(0.0, 0.0, w, h), Color(0.11, 0.09, 0.11, 0.96))
    draw_line(Vector2(-1.5, -1.0), Vector2(w + 1.5, -1.0), Color("967a4d"), 1.0)
    draw_line(Vector2(-1.5, h + 1.0), Vector2(w + 1.5, h + 1.0), Color("594529"), 1.0)
    var palette := {
        "loss": [Color("cf464a"), Color("f2938c"), Color("63181d")],
        "return": [Color("d9b879"), Color("fae8bc"), Color("614a24")],
        "capacity": [Color("6b7a73"), Color("b8c7bf"), Color("2f3834")],
    }
    var fill_src: Rect2 = RELIQUARY_ART.SILK_SPOOL_RECTS["fill"] as Rect2
    for idx in range(parts.size()):
        var part: Dictionary = parts[idx]
        var rect: Rect2 = part.rect
        var tones: Array = palette[part.kind]
        draw_rect(rect, tones[0])
        if spool_sheet != null and part.kind == "loss" and rect.size.x >= 4.0:
            var frac := clampf(rect.size.x / maxf(1.0, w), 0.05, 1.0)
            draw_texture_rect_region(
                spool_sheet,
                rect,
                Rect2(fill_src.position.x, fill_src.position.y, maxf(4.0, fill_src.size.x * frac), fill_src.size.y),
                Color(1.0, 0.88, 0.86, 0.42)
            )
        draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 1.0), Color(tones[1], 0.78))
        draw_rect(Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 1.0), Color(tones[2], 0.88))
        # Boundaries and segment roles remain readable without depending only on colour.
        if part.kind == "capacity":
            var x := rect.position.x + 3.0
            while x < rect.end.x:
                draw_line(Vector2(x, rect.position.y), Vector2(maxf(rect.position.x, x - 3.0), rect.end.y), Color("e3e9e2"), 1.0)
                x += 6.0
        elif part.kind == "loss" and rect.size.x >= 12.0:
            var tick_x := rect.position.x + 8.0
            while tick_x < rect.end.x - 3.0:
                draw_line(Vector2(tick_x, rect.position.y + 1.0), Vector2(tick_x, rect.end.y - 1.0), Color(tones[2], 0.65), 1.0)
                tick_x += 10.0
    # Forged brass junction divider clasps between segments.
    for idx in range(1, parts.size()):
        var jx: float = (parts[idx].rect as Rect2).position.x
        draw_rect(Rect2(jx - 1.5, -1.5, 3.0, h + 3.0), Color(0.08, 0.06, 0.09, 0.96))
        draw_colored_polygon(PackedVector2Array([
            Vector2(jx, -2.0), Vector2(jx + 1.6, mid_y), Vector2(jx, h + 2.0), Vector2(jx - 1.6, mid_y),
        ]), Color("ebd091"))
        draw_line(Vector2(jx, -1.0), Vector2(jx, h + 1.0), Color("fff2cc"), 1.0)
    # Forged needle-finial endcaps (left eyelet collar, right lancet tip).
    var brass := Color("c9a66b")
    var brass_hi := Color("f7e4b5")
    var dark_rim := Color(0.09, 0.07, 0.10, 0.96)
    draw_colored_polygon(PackedVector2Array([
        Vector2(-6.0, mid_y), Vector2(-1.0, -2.0), Vector2(1.0, mid_y), Vector2(-1.0, h + 2.0),
    ]), dark_rim)
    draw_colored_polygon(PackedVector2Array([
        Vector2(-4.8, mid_y), Vector2(-1.0, -1.2), Vector2(0.4, mid_y), Vector2(-1.0, h + 1.2),
    ]), brass)
    draw_line(Vector2(-3.2, mid_y), Vector2(-0.6, mid_y), dark_rim, 1.0)
    draw_colored_polygon(PackedVector2Array([
        Vector2(w + 6.0, mid_y), Vector2(w + 1.0, -2.0), Vector2(w - 1.0, mid_y), Vector2(w + 1.0, h + 2.0),
    ]), dark_rim)
    draw_colored_polygon(PackedVector2Array([
        Vector2(w + 4.8, mid_y), Vector2(w + 1.0, -1.2), Vector2(w - 0.4, mid_y), Vector2(w + 1.0, h + 1.2),
    ]), brass)
    draw_line(Vector2(w + 0.5, mid_y - 0.5), Vector2(w + 3.4, mid_y - 0.5), brass_hi, 1.0)
    var progress := clampf(float(state.get("progress", 0.0)), 0.0, 1.0)
    if progress > 0.01 and progress < 0.99:
        var px := progress * w
        draw_colored_polygon(PackedVector2Array([
            Vector2(px, 0.5), Vector2(px - 2.2, -2.2), Vector2(px + 2.2, -2.2),
        ]), brass_hi)
