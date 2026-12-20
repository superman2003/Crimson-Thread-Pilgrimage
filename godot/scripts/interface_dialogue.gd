extends RefCounted
## The dialogue panel: speaker, topics and wish topics, and reading position memory.
## Moved out of pilgrimage_interface.gd unchanged in behaviour; it keeps one-line
## methods of the same names, so callers and validations are unaffected.
const ART := preload("res://scripts/hand_drawn_assets.gd")
const TYPE := preload("res://scripts/ui_type_scale.gd")
const TITLE_MENU_ART_PATH := "res://scripts/ui_title_menu_art.gd"
const SPEAKER_TITLE_WIDTH := 740.0
const TITLE_CONTROL_GAP := 12.0
const PORTRAIT_WELL_RECT := Rect2(Vector2(18.0, 16.0), Vector2(188.0, 220.0))
const DIVIDER_RULE_Y := 88.5
const DIVIDER_RULE_X0 := 221.0
const DIVIDER_RULE_X1 := 1075.0

const PAL_TARNISHED_BRASS := Color("a88754")
const PAL_BRASS_DARK := Color("4c3920")
const PAL_GOLD_HIGHLIGHT := Color("dec088")
const PAL_COPPER := Color("b29168")
const PAL_VELLUM := Color("d6c39c")
const PAL_VELLUM_STITCH := Color("8d7755")
const PAL_CANDLE_GLOW := Color("e8a148")
const PAL_CANDLE_CORE := Color("f8d99a")
const PAL_THREAD := Color("c85450")
const PAL_CRIMSON_DARK := Color("5a1d22")
const PAL_OBSIDIAN := Color("091317")

class DialoguePortraitFrame extends Control:
    const ANIM_STEP := 1.0 / 30.0
    var portrait_ref: WeakRef
    var speaker_ref: WeakRef
    var candle_glow_active := false
    var candle_glow_strength := 0.0
    var last_draw_used_art := false
    var _art_present := -1
    var _phase := 0.0
    var _redraw_accum := 0.0

    func _art() -> Variant:
        if _art_present == -1:
            _art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
        if _art_present == 0:
            return null
        return load(TITLE_MENU_ART_PATH)

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        focus_mode = Control.FOCUS_NONE
        resized.connect(queue_redraw)
        visibility_changed.connect(sync_portrait_state)

    func _motion_enabled() -> bool:
        if ResourceLoader.exists("res://scripts/decorative_motion.gd", "Script"):
            var motion_script: Variant = load("res://scripts/decorative_motion.gd")
            if motion_script is Script:
                var enabled_val: Variant = motion_script.get("enabled")
                if enabled_val is bool:
                    return enabled_val
        return true

    func sync_portrait_state() -> void:
        var portrait: Variant = portrait_ref.get_ref() if portrait_ref != null else null
        var has_tex := is_instance_valid(portrait) and portrait is TextureRect and (portrait as TextureRect).texture != null
        var motion_on := _motion_enabled()
        var next_strength := 0.0
        if has_tex:
            if motion_on:
                next_strength = 0.90 + 0.10 * sin(_phase * 3.8)
            else:
                next_strength = 0.92
                _phase = 0.0
                _redraw_accum = 0.0
        else:
            _phase = 0.0
            _redraw_accum = 0.0
        var changed := has_tex != candle_glow_active or not is_equal_approx(next_strength, candle_glow_strength)
        candle_glow_active = has_tex
        candle_glow_strength = next_strength
        if changed:
            queue_redraw()

    func _process(delta: float) -> void:
        if not is_visible_in_tree():
            if candle_glow_active:
                sync_portrait_state()
            return
        var portrait: Variant = portrait_ref.get_ref() if portrait_ref != null else null
        var has_tex := is_instance_valid(portrait) and portrait is TextureRect and (portrait as TextureRect).texture != null
        if not has_tex:
            if candle_glow_active or not is_zero_approx(candle_glow_strength):
                candle_glow_active = false
                candle_glow_strength = 0.0
                _phase = 0.0
                _redraw_accum = 0.0
                queue_redraw()
            return
        if not _motion_enabled():
            var changed := not candle_glow_active or not is_equal_approx(candle_glow_strength, 0.92)
            candle_glow_active = true
            candle_glow_strength = 0.92
            _phase = 0.0
            _redraw_accum = 0.0
            if changed:
                queue_redraw()
            return
        var step_dt := clampf(delta, 0.0, 0.1)
        _phase += step_dt
        _redraw_accum += step_dt
        var was_inactive := not candle_glow_active
        candle_glow_active = true
        candle_glow_strength = 0.90 + 0.10 * sin(_phase * 3.8)
        if was_inactive or _redraw_accum >= ANIM_STEP:
            _redraw_accum = fmod(_redraw_accum, ANIM_STEP)
            queue_redraw()

    func _draw_diamond(center: Vector2, rx: float, ry: float, fill: Color, rim: Color) -> void:
        var pts := PackedVector2Array([
            center + Vector2(0.0, -ry),
            center + Vector2(rx, 0.0),
            center + Vector2(0.0, ry),
            center + Vector2(-rx, 0.0),
        ])
        draw_colored_polygon(pts, fill)
        var loop := PackedVector2Array(pts)
        loop.append(pts[0])
        draw_polyline(loop, rim, 0.9, true)

    func _draw_stitched_matting(mat: Rect2) -> void:
        # Subtle recessed vellum inner mat border.
        draw_rect(mat, Color(PAL_VELLUM, 0.42), false, 1.0, true)
        draw_rect(mat.grow(-2.0), Color(PAL_BRASS_DARK, 0.65), false, 0.85, true)
        # Hand-stitched folio dashes along all four inner vellum edges.
        var stitch_tint := Color(PAL_VELLUM_STITCH, 0.62)
        var inset := 3.5
        var dash := 3.6
        var stride := 9.0
        var x := mat.position.x + 12.0
        while x + dash <= mat.end.x - 12.0:
            draw_line(Vector2(x, mat.position.y + inset), Vector2(x + dash, mat.position.y + inset), stitch_tint, 0.8, true)
            draw_line(Vector2(x, mat.end.y - inset), Vector2(x + dash, mat.end.y - inset), stitch_tint, 0.8, true)
            x += stride
        var y := mat.position.y + 12.0
        while y + dash <= mat.end.y - 12.0:
            draw_line(Vector2(mat.position.x + inset, y), Vector2(mat.position.x + inset, y + dash), stitch_tint, 0.8, true)
            draw_line(Vector2(mat.end.x - inset, y), Vector2(mat.end.x - inset, y + dash), stitch_tint, 0.8, true)
            y += stride

    func _draw_candle_underglow(well: Rect2, strength: float) -> void:
        var s := clampf(strength, 0.0, 1.0)
        if s <= 0.01:
            return
        var mid_x := well.position.x + well.size.x * 0.5
        var sill_y := well.end.y - 12.0
        # Soft layered warm candle-rim wash along the portrait stage sill (never obscures the face).
        var layers := [
            [Vector2(well.size.x * 0.44, 24.0), 0.10],
            [Vector2(well.size.x * 0.34, 16.0), 0.14],
            [Vector2(well.size.x * 0.22, 9.0), 0.19],
        ]
        for layer in layers:
            var rx: float = layer[0].x
            var ry: float = layer[0].y
            var alpha: float = float(layer[1]) * s
            var fan := PackedVector2Array()
            var segs := 18
            for i in segs + 1:
                var a := PI + (float(i) / float(segs)) * PI
                fan.append(Vector2(mid_x + cos(a) * rx, sill_y + 8.0 + sin(a) * ry))
            draw_colored_polygon(fan, Color(PAL_CANDLE_GLOW, alpha))
        # Subtle warm amber bounce light along the lower-left and lower-right matting bevels.
        var rim_alpha := 0.24 * s
        draw_line(Vector2(well.position.x + 3.0, well.end.y - 52.0), Vector2(well.position.x + 3.0, well.end.y - 4.0), Color(PAL_CANDLE_GLOW, rim_alpha), 1.4, true)
        draw_line(Vector2(well.end.x - 3.0, well.end.y - 52.0), Vector2(well.end.x - 3.0, well.end.y - 4.0), Color(PAL_CANDLE_GLOW, rim_alpha), 1.4, true)
        draw_line(Vector2(well.position.x + 12.0, well.end.y - 4.0), Vector2(well.end.x - 12.0, well.end.y - 4.0), Color(PAL_CANDLE_CORE, 0.34 * s), 1.5, true)
        # Warm taper reflection bead seated on the brass pedestal sill.
        draw_circle(Vector2(mid_x, sill_y + 2.5), 4.5, Color(PAL_CANDLE_GLOW, 0.22 * s))
        draw_circle(Vector2(mid_x, sill_y + 2.5), 1.9, Color(PAL_CANDLE_CORE, 0.72 * s))

    func _draw_gothic_corner_filigree(well: Rect2) -> void:
        # Outer tarnished-brass bevel border framing the portrait well.
        draw_rect(well, PAL_TARNISHED_BRASS, false, 1.5, true)
        draw_line(well.position, Vector2(well.end.x, well.position.y), Color(PAL_GOLD_HIGHLIGHT, 0.72), 1.0, true)
        draw_line(Vector2(well.position.x, well.end.y), well.end, Color(PAL_BRASS_DARK, 0.90), 1.3, true)
        # Ornate gothic corner filigree brackets at all 4 corners.
        var arm := 18.0
        var cusp := 7.0
        var corners := [
            [well.position, Vector2(1.0, 1.0)],
            [Vector2(well.end.x, well.position.y), Vector2(-1.0, 1.0)],
            [Vector2(well.position.x, well.end.y), Vector2(1.0, -1.0)],
            [well.end, Vector2(-1.0, -1.0)],
        ]
        for entry in corners:
            var origin: Vector2 = entry[0]
            var dir: Vector2 = entry[1]
            var p_h := origin + Vector2(dir.x * arm, 0.0)
            var p_v := origin + Vector2(0.0, dir.y * arm)
            var p_in := origin + Vector2(dir.x * cusp, dir.y * cusp)
            # Corner gusset triangle & gilded outer L-bracket.
            var gusset := PackedVector2Array([
                origin,
                origin + Vector2(dir.x * 11.0, 0.0),
                p_in,
                origin + Vector2(0.0, dir.y * 11.0),
            ])
            draw_colored_polygon(gusset, Color(PAL_OBSIDIAN, 0.78))
            draw_polyline(PackedVector2Array([p_v, origin, p_h]), PAL_GOLD_HIGHLIGHT, 1.8, true)
            # Delicate gothic pointed filigree scroll arching inward.
            draw_polyline(PackedVector2Array([
                origin + Vector2(dir.x * 12.0, dir.y * 2.5),
                p_in,
                origin + Vector2(dir.x * 2.5, dir.y * 12.0),
            ]), PAL_TARNISHED_BRASS, 1.1, true)
            draw_line(origin + Vector2(dir.x * 2.0, dir.y * 2.0), p_in + dir * 2.0, Color(PAL_GOLD_HIGHLIGHT, 0.78), 0.9, true)
            draw_circle(p_in - dir * 2.2, 1.4, PAL_GOLD_HIGHLIGHT)
        # Top-center gothic arch finial crowning the portrait well.
        var mid_x := well.position.x + well.size.x * 0.5
        var top_y := well.position.y
        draw_polyline(PackedVector2Array([
            Vector2(mid_x - 24.0, top_y),
            Vector2(mid_x - 10.0, top_y - 4.0),
            Vector2(mid_x, top_y - 7.5),
            Vector2(mid_x + 10.0, top_y - 4.0),
            Vector2(mid_x + 24.0, top_y),
        ]), PAL_TARNISHED_BRASS, 1.2, true)
        _draw_diamond(Vector2(mid_x, top_y - 1.0), 4.0, 3.0, PAL_CRIMSON_DARK, PAL_GOLD_HIGHLIGHT)
        draw_circle(Vector2(mid_x, top_y - 1.0), 1.3, PAL_THREAD)
        # Carved pedestal sill hairline beneath the portrait image (y = 215 inside well).
        var ped_y := well.end.y - 21.0
        draw_line(Vector2(well.position.x + 8.0, ped_y), Vector2(well.end.x - 8.0, ped_y), Color(PAL_TARNISHED_BRASS, 0.65), 1.0, true)
        _draw_diamond(Vector2(mid_x, ped_y), 4.2, 2.5, PAL_OBSIDIAN, PAL_GOLD_HIGHLIGHT)
        draw_circle(Vector2(mid_x, ped_y), 1.15, PAL_THREAD if candle_glow_active else PAL_COPPER)

    func _draw_calligraphic_divider() -> void:
        # Delicate engraved copper-and-crimson-knot horizontal divider rule between
        # dialogue_identity (y=57..85) and dialogue_scroll (y=93..233).
        var y := DIVIDER_RULE_Y
        var x0 := DIVIDER_RULE_X0
        var x1 := minf(DIVIDER_RULE_X1, size.x - 24.0)
        if x1 <= x0 + 60.0:
            return
        var knot_x := x0 + 28.0
        # Primary engraved copper rule + gentle warm upper highlight along the speaker side.
        draw_line(Vector2(x0 + 6.0, y), Vector2(knot_x - 8.0, y), Color(PAL_COPPER, 0.85), 1.1, true)
        draw_line(Vector2(knot_x + 8.0, y), Vector2(x1 - 8.0, y), Color(PAL_COPPER, 0.68), 1.0, true)
        draw_line(Vector2(knot_x + 10.0, y - 0.9), Vector2(minf(x1 - 40.0, x0 + 420.0), y - 0.9), Color(PAL_GOLD_HIGHLIGHT, 0.34), 0.75, true)
        # Left calligraphic quill anchor & flanking copper diamond beads.
        _draw_diamond(Vector2(x0 + 3.0, y), 3.0, 2.2, PAL_OBSIDIAN, PAL_GOLD_HIGHLIGHT)
        _draw_diamond(Vector2(knot_x - 12.0, y), 2.2, 1.8, PAL_OBSIDIAN, PAL_COPPER)
        _draw_diamond(Vector2(knot_x + 12.0, y), 2.2, 1.8, PAL_OBSIDIAN, PAL_COPPER)
        # Focal crimson silk knot seated gracefully along the rule.
        var kc := Vector2(knot_x, y)
        draw_line(kc + Vector2(-7.5, -2.2), kc + Vector2(7.5, 2.2), Color(PAL_THREAD, 0.86), 1.15, true)
        draw_line(kc + Vector2(-7.5, 2.2), kc + Vector2(7.5, -2.2), Color(PAL_THREAD, 0.86), 1.15, true)
        _draw_diamond(kc, 5.2, 3.0, PAL_CRIMSON_DARK, PAL_THREAD)
        draw_circle(kc, 1.35, PAL_GOLD_HIGHLIGHT)
        # Right calligraphic terminal finial.
        _draw_diamond(Vector2(x1 - 4.0, y), 3.0, 2.2, PAL_OBSIDIAN, PAL_COPPER)

    func _draw_speaker_nameplate_art(art: Variant, sheet: Texture2D) -> void:
        var name_x := 221.0
        var name_w := SPEAKER_TITLE_WIDTH
        var spk: Variant = speaker_ref.get_ref() if speaker_ref != null else null
        if is_instance_valid(spk) and spk is Control:
            var sc := spk as Control
            if sc.size.x > 40.0:
                name_x = sc.position.x
                name_w = sc.size.x
        var src: Rect2 = art.DIALOGUE_PORTRAIT_RECTS["speaker"] as Rect2
        var dst_h := 40.0
        var scale_y := dst_h / maxf(1.0, src.size.y)
        var dst_x := name_x - 11.0
        var max_w := maxf(180.0, minf(name_w + 22.0, size.x - dst_x - 16.0))
        var dst := Rect2(dst_x, 17.0, max_w, dst_h)
        # Keep left/right Gothic endcaps compact (11px) so speaker glyph 0 at name_x sits cleanly on dark velvet.
        art.draw_five_patch_h(
            self,
            sheet,
            src,
            dst,
            36.0, 30.0, 36.0,
            11.0, 30.0 * scale_y, 11.0,
            Color.WHITE
        )

    func _draw_divider_art(art: Variant, sheet: Texture2D) -> void:
        var y := DIVIDER_RULE_Y
        var x0 := DIVIDER_RULE_X0
        var x1 := minf(DIVIDER_RULE_X1, size.x - 24.0)
        if x1 <= x0 + 60.0:
            return
        var src: Rect2 = art.DIALOGUE_PORTRAIT_RECTS["divider"] as Rect2
        var dst_h := 14.0
        var scale_y := dst_h / maxf(1.0, src.size.y)
        art.draw_five_patch_h(
            self,
            sheet,
            src,
            Rect2(x0, y - dst_h * 0.5, x1 - x0, dst_h),
            28.0, 38.0, 28.0,
            28.0 * scale_y, 38.0 * scale_y, 28.0 * scale_y,
            Color.WHITE
        )

    func _draw() -> void:
        if size.x <= 240.0 or size.y <= 240.0:
            return
        var well := PORTRAIT_WELL_RECT
        var mat := well.grow(-3.0)
        if candle_glow_active:
            _draw_candle_underglow(well, candle_glow_strength)
        var art: Variant = _art()
        var sheet: Texture2D = art.dialogue_portrait_sheet() as Texture2D if art != null else null
        if sheet != null:
            last_draw_used_art = true
            art.draw_dialogue_portrait_frame(self, Rect2(10.0, 8.0, 200.0, 232.0), Color.WHITE)
            _draw_speaker_nameplate_art(art, sheet)
            _draw_divider_art(art, sheet)
            return
        last_draw_used_art = false
        _draw_stitched_matting(mat)
        _draw_gothic_corner_filigree(well)
        _draw_calligraphic_divider()

static func build_dialogue(ui: Node) -> void:
    ui.dialogue=ui._panel(ui,"",Vector2(72,374),Vector2(1136,300))
    ui.dialogue.name="DialogueOverlay"
    ui.dialogue.get_child(0).kind="dialogue"
    ui._well(ui.dialogue,Vector2(18,16),Vector2(188,220))
    ui.dialogue_portrait=preload("res://scripts/npc_dialogue_portrait.gd").new()
    ui.dialogue_portrait.position=Vector2(23,21)
    ui.dialogue_portrait.size=Vector2(173,191)
    ui.dialogue_portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    ui.dialogue_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    ui.dialogue_portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.dialogue.add_child(ui.dialogue_portrait)
    var portrait_frame := DialoguePortraitFrame.new()
    portrait_frame.name = "DialoguePortraitFrame"
    portrait_frame.position = Vector2.ZERO
    portrait_frame.size = ui.dialogue.size
    portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    portrait_frame.portrait_ref = weakref(ui.dialogue_portrait)
    ui.dialogue.add_child(portrait_frame)
    ui.dialogue_name=ui._label(ui.dialogue,"",Vector2(221,19),Vector2(SPEAKER_TITLE_WIDTH,37),TYPE.DISPLAY,ui.GOLD)
    ui.dialogue_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    portrait_frame.speaker_ref = weakref(ui.dialogue_name)
    ui.dialogue_name.resized.connect(portrait_frame.queue_redraw)
    ui.dialogue_identity=ui._label(ui.dialogue,"",Vector2(221,57),Vector2(770,28),14,ui.MUTED)
    ui.dialogue_scroll=ScrollContainer.new()
    ui.dialogue_scroll.position=Vector2(221,93)
    ui.dialogue_scroll.size=Vector2(854,140)
    ui.dialogue_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    ui.dialogue_scroll.focus_mode=Control.FOCUS_ALL
    ui.dialogue.add_child(ui.dialogue_scroll)
    # Keep the reading focus outside the scrolled text and out of hit testing.
    var focus_mark:=ColorRect.new()
    focus_mark.name="DialogueReadingFocus"
    focus_mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
    focus_mark.color=ui.GOLD
    focus_mark.position=ui.dialogue_scroll.position-Vector2(9,0)
    focus_mark.size=Vector2(3,ui.dialogue_scroll.size.y)
    focus_mark.hide()
    ui.dialogue.add_child(focus_mark)
    ui.dialogue_scroll.focus_entered.connect(focus_mark.show)
    ui.dialogue_scroll.focus_exited.connect(focus_mark.hide)
    ui.dialogue_body=ui._label(ui.dialogue_scroll,"",Vector2.ZERO,Vector2(854,140),int(ui.accessibility["subtitle_size"]),ui.IVORY)
    ui.dialogue_body.add_theme_font_override("font",ui.FONT)
    ui.dialogue_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    ui.dialogue_body.custom_minimum_size=Vector2(825,0)
    ui.dialogue_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    ui.dialogue_hint=ui._label(ui.dialogue,ui._dialogue_binding_hint(),Vector2(24,242),Vector2(180,50),TYPE.CAPTION,ui.MUTED)
    ui.dialogue_hint.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    ui.dialogue_hint.mouse_filter=Control.MOUSE_FILTER_PASS
    ui.dialogue_continue_button=ui._button(ui.dialogue,"继续交谈",Vector2(221,250),Vector2(147,34),func():
        if is_instance_valid(ui.dialogue_area):
            if ui.level.world_mode:ui.level._try_interact()
            else:ui.level._talk_to_npc(ui.dialogue_area))
    ui.dialogue_route_button=ui._button(ui.dialogue,"问问道路",Vector2(380,250),Vector2(147,34),func():ui._topic("route"))
    ui.dialogue_quest_button=ui._button(ui.dialogue,"询问心愿",Vector2(540,250),Vector2(147,34),func():ui._topic("wish"))
    ui.dialogue_inquiry_button=ui._button(ui.dialogue,"追问线索",Vector2(886,22),Vector2(148,32),ui._open_narrative_inquiries)
    ui.dialogue_inquiry_button.add_theme_font_size_override("font_size",TYPE.CONTROL)
    ui.dialogue_inquiry_button.clip_text=true
    ui.dialogue_inquiry_button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    var route_details: Button=ui._button(ui.dialogue,"详细路线",Vector2(734,22),Vector2(144,32),func():
        if not is_instance_valid(ui.dialogue_area):return
        var button: Button=ui.dialogue.get_node("DialogueRouteDetails")
        show_route_details(ui,not bool(button.get_meta("expanded",false))))
    route_details.name="DialogueRouteDetails"
    route_details.add_theme_font_size_override("font_size",TYPE.CONTROL)
    route_details.clip_text=true
    route_details.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    route_details.hide()
    var reader:=preload("res://scripts/dialogue_reader.gd").new()
    reader.name="DialogueReader"
    reader.position=Vector2(696,250)
    ui.dialogue.add_child(reader)
    reader.configure(ui.dialogue_body,ui.dialogue_scroll,func():
        if not ui.dialogue.is_visible_in_tree() or not is_instance_valid(ui.dialogue_area) or ui.level==null or not is_instance_valid(ui.level) or String(ui.level.active_overlay)!="dialogue":return
        ui.level.subtitle_elapsed=ui.level.subtitle_seconds
        ui.dialogue_body.visible_characters=-1)


static func show_speaker(ui: Node, area: Area2D) -> void:
    if is_instance_valid(ui.dialogue_area) and ui.dialogue_area != area:
        speaker_motion(ui, ui.dialogue_area,false)
    ui.dialogue_area=area
    set_route_details_visible(ui,false)
    ui.dialogue_scroll.scroll_vertical=0
    ui.dialogue_reading_key=dialogue_reading_key(ui, area,ui.dialogue_body.text)
    var reading = ui.dialogue_reading.restore(ui.dialogue_reading_key)
    if not reading.is_empty():ui._restore_dialogue_scroll(ui.dialogue_reading_key,int(reading.scroll))
    var history := String(area.get_meta("kind",""))=="history"
    ui.dialogue_continue_button.text="记入旅记" if history else "继续交谈"
    ui.dialogue_route_button.visible=not history
    ui.dialogue_quest_button.visible=not history
    ui.dialogue_inquiry_button.visible=not history and ui.level.world_mode and not preload("res://scripts/narrative_inquiries.gd").available(String(area.get_meta("npc_id","")),ui.level.inventory_counts,ui.level.story_flags).is_empty()
    _update_speaker_title_width(ui)
    ui.dialogue_hint.text=ui._dialogue_binding_hint()
    ui.dialogue_hint.tooltip_text=ui.dialogue_hint.text
    var topics: Dictionary=area.get_meta("dialogue_topics",{})
    var quest: Dictionary=topics.get("quest",{})
    ui.dialogue_quest_button.text="询问心愿"
    if not quest.is_empty():
        var required:=String(quest.get("item",""))
        if ui.level.wish_offering_available(required) and not bool(ui.level.story_flags.get(String(quest.get("complete_flag","")),false)):
            ui.dialogue_quest_button.text="预览交付"
        elif bool(ui.level.story_flags.get(String(quest.get("complete_flag","")),false)):
            ui.dialogue_quest_button.text="回访心愿"
    speaker_motion(ui, area,true)
    ui.dialogue_portrait.call("bind_speaker", area, ART.item("moss_lens") if history else ART.portrait(String(area.get_meta("npc_id",""))))
    var portrait_frame: Node = ui.dialogue.get_node_or_null("DialoguePortraitFrame")
    if is_instance_valid(portrait_frame) and portrait_frame.has_method("sync_portrait_state"):
        portrait_frame.call("sync_portrait_state")


static func speaker_motion(ui: Node, area, talking: bool) -> void:
    if not is_instance_valid(area): return
    var sprite := area.get_node_or_null("FriendlyFamilySprite") as AnimatedSprite2D
    if sprite==null: return
    var method := &"begin_conversation" if talking else &"end_conversation"
    if sprite.has_method(method): sprite.call(method)
    else: sprite.play(&"talk" if talking else &"idle")
    var listener: Node2D = ui.level.get("player") as Node2D if is_instance_valid(ui.level) else null
    if talking and sprite.has_method("face_listener") and is_instance_valid(listener):
        sprite.call("face_listener", listener.global_position.x)


static func open_narrative_inquiries(ui: Node) -> void:
    if not preload("res://scripts/narrative_inquiries.gd").can_talk(ui,ui.dialogue_area):return
    if not is_instance_valid(ui.narrative_inquiry_desk):
        ui.narrative_inquiry_desk=preload("res://scripts/narrative_inquiry_desk.gd").new()
        ui.add_child(ui.narrative_inquiry_desk)
        ui.register_text_entry_window(ui.narrative_inquiry_desk)
    ui.narrative_inquiry_desk.open(ui,ui.dialogue_area)


static func topic(ui: Node, key: String) -> void:
    if not is_instance_valid(ui.dialogue_area):return
    if ui.level.world_mode and key == "wish":
        var topics: Dictionary = ui.dialogue_area.get_meta("dialogue_topics", {})
        var quest: Dictionary = topics.get("quest", {})
        if not quest.is_empty():
            var quote: Dictionary = ui.level.quote_wish_topic(quest,ui.dialogue_area)
            if not quote.get("ok",false):ui.level._toast(String(quote.reason));return
            if quote.delivered:
                if not is_instance_valid(ui.wish_confirmation):
                    ui.wish_confirmation=preload("res://scripts/wish_confirmation.gd").new()
                    ui.dialogue.add_child(ui.wish_confirmation)
                    ui.wish_confirmation.setup(ui)
                    ui.register_text_entry_window(ui.wish_confirmation)
                    ui.dialogue.visibility_changed.connect(func():
                        if not ui.dialogue.visible and is_instance_valid(ui.wish_confirmation):ui.wish_confirmation.hide())
                ui.wish_confirmation.open(ui.dialogue_area,quest,quote)
                return
        ui._commit_wish_topic(quest,ui.dialogue_area)
        return
    if ui.level.world_mode:
        ui.level._commit_world_dialogue()
        # A route/wish answer is not an unread final line from the story round.
        ui.dialogue_area.set_meta("world_line_committed",true)
        ui.dialogue_area.set_meta("world_displayed_index",-1)
    var topics: Dictionary=ui.dialogue_area.get_meta("dialogue_topics",{})
    var line:=String(topics.get(key,"你若愿意听，我们就再坐一会儿。"))
    if key=="wish":
        var quest: Dictionary=topics.get("quest",{})
        if not quest.is_empty():
            var required:=String(quest.get("item",""))
            var flag:=String(quest.get("complete_flag",""))
            if ui.level.wish_offering_available(required) and not bool(ui.level.story_flags.get(flag,false)):
                ui.level._set_story_flag(flag)
                if bool(quest.get("consume",false)):
                    ui.level.inventory_counts[required]=int(ui.level.inventory_counts[required])-1
                    if int(ui.level.inventory_counts[required])<=0:ui.level.inventory_counts.erase(required)
                    if ui.level.inventory_materials.has(required):
                        ui.level.inventory_materials[required]=maxi(0,int(ui.level.inventory_materials[required])-1)
                        if int(ui.level.inventory_materials[required])==0:ui.level.inventory_materials.erase(required)
                var reward:=String(quest.get("reward",""))
                if not reward.is_empty():ui.level._add_inventory_item(reward,1,true)
                line=String(quest.get("thanks","我会记住你带回的消息。"))
            else:
                ui.level._set_story_flag(String(quest.get("accept_flag","")))
    if key!="route" or not show_route_details(ui,false):
        ui.level._show_dialogue(ui.dialogue_area,line)
    if ui.level.world_mode:ui.level._save_world()


static func show_route_details(ui: Node, expanded: bool) -> bool:
    var area: Area2D=ui.dialogue_area
    if not is_instance_valid(area):return false
    var topics: Dictionary=area.get_meta("dialogue_topics",{})
    var full:=String(topics.get("route",""))
    var short:=String(topics.get("route_short","")).strip_edges()
    if full.strip_edges().is_empty() or short.is_empty() or short==full.strip_edges():return false
    var button: Button=ui.dialogue.get_node("DialogueRouteDetails")
    var keep_focus:=button.has_focus()
    ui.level._show_dialogue(area,full if expanded else short)
    button.text="简要路线" if expanded else "详细路线"
    button.set_meta("expanded",expanded)
    set_route_details_visible(ui,true)
    if keep_focus:button.grab_focus()
    return true


static func _update_speaker_title_width(ui: Node) -> void:
    var right_edge: float = ui.dialogue_name.position.x + SPEAKER_TITLE_WIDTH
    var route_btn := ui.dialogue.get_node_or_null("DialogueRouteDetails") as Control
    if route_btn != null and route_btn.visible:
        right_edge = minf(right_edge, route_btn.position.x - TITLE_CONTROL_GAP)
    if is_instance_valid(ui.dialogue_inquiry_button) and ui.dialogue_inquiry_button.visible:
        right_edge = minf(right_edge, ui.dialogue_inquiry_button.position.x - TITLE_CONTROL_GAP)
    ui.dialogue_name.size.x = maxf(180.0, right_edge - ui.dialogue_name.position.x)
    var portrait_frame: Node = ui.dialogue.get_node_or_null("DialoguePortraitFrame")
    if is_instance_valid(portrait_frame) and portrait_frame is Control:
        (portrait_frame as Control).queue_redraw()


static func set_route_details_visible(ui: Node, visible: bool) -> void:
    var button: Button=ui.dialogue.get_node("DialogueRouteDetails")
    button.visible=visible
    if not visible:button.set_meta("expanded",false)
    _update_speaker_title_width(ui)

static func commit_wish_topic(ui: Node, quest: Dictionary, area: Area2D) -> bool:
    if not is_instance_valid(area) or ui.dialogue_area != area:return false
    var result: Dictionary = ui.level.perform_wish_topic(quest,area)
    if not result.get("ok",false):ui.level._toast(String(result.get("reason","心愿尚未确认，请重试。")));return false
    area.set_meta("world_line_committed",true)
    area.set_meta("world_displayed_index",-1)
    var topics: Dictionary = area.get_meta("dialogue_topics",{})
    var line := String(quest.get("thanks","我会记住你带回的消息。")) if result.get("delivered",false) else String(topics.get("wish","你若愿意听，我们就再坐一会儿。"))
    ui.level._show_dialogue(area,line)
    return true


static func dialogue_reading_key(ui: Node, area: Area2D,line: String) -> String:
    return "%s|%s|%s|%d|%s" % [String(ui.level.config.get("id","")),String(area.get_meta("npc_id",area.name)),String(area.get_meta("dialogue_state","")),int(area.get_meta("world_displayed_index",-1)),line.sha256_text()]


static func dialogue_reading_state(ui: Node, area: Area2D,line: String) -> Dictionary:
    return ui.dialogue_reading.restore(dialogue_reading_key(ui, area,line))


static func forget_dialogue_reading(ui: Node) -> void:
    ui.dialogue_reading.forget(ui.dialogue_reading_key)


static func restore_dialogue_scroll(ui: Node, key: String,value: int) -> void:
    if not ui.is_inside_tree() or ui.is_queued_for_deletion():return
    if ui.pending_dialogue_restore.is_valid() and ui.get_tree().process_frame.is_connected(ui.pending_dialogue_restore):
        ui.get_tree().process_frame.disconnect(ui.pending_dialogue_restore)
    ui.pending_dialogue_restore=ui._apply_dialogue_scroll.bind(key,value,ui.reading_session_generation)
    ui.get_tree().process_frame.connect(ui.pending_dialogue_restore,CONNECT_ONE_SHOT)


static func apply_dialogue_scroll(ui: Node, key: String,value: int,request_generation: int) -> void:
    ui.pending_dialogue_restore=Callable()
    if request_generation != ui.reading_session_generation or ui.is_queued_for_deletion():return
    if not is_instance_valid(ui.dialogue) or not is_instance_valid(ui.dialogue_scroll):return
    if ui.is_inside_tree() and key==ui.dialogue_reading_key and ui.dialogue.visible and is_instance_valid(ui.dialogue_area):
        ui.dialogue_scroll.scroll_vertical=value


static func remember_dialogue_reading(ui: Node) -> void:
    if ui.dialogue_reading_key.is_empty() or not is_instance_valid(ui.level) or not ui.level.get("world_mode"):
        return
    if not is_instance_valid(ui.dialogue_area) or not is_instance_valid(ui.dialogue_body) or not is_instance_valid(ui.dialogue_scroll):
        return
    var committed:=bool(ui.dialogue_area.get_meta("world_line_committed",false)) and int(ui.dialogue_area.get_meta("world_displayed_index",-1))>=0
    ui.dialogue_reading.capture(ui.dialogue_reading_key,ui.dialogue_body.get_total_character_count(),ui.dialogue_body.visible_characters,ui.dialogue_scroll.scroll_vertical,committed)


static func close_dialogue(ui: Node) -> void:
    remember_dialogue_reading(ui)
    speaker_motion(ui, ui.dialogue_area,false)
    if is_instance_valid(ui.dialogue_portrait): ui.dialogue_portrait.call("release_speaker")
    if is_instance_valid(ui.dialogue):
        var portrait_frame: Node = ui.dialogue.get_node_or_null("DialoguePortraitFrame")
        if is_instance_valid(portrait_frame) and portrait_frame.has_method("sync_portrait_state"):
            portrait_frame.call("sync_portrait_state")
    var director: Node = ui.level.get("audio_director") as Node if is_instance_valid(ui.level) else null
    if is_instance_valid(director) and director.has_method("stop_npc_voice"): director.call("stop_npc_voice")
    ui.dialogue_area=null
    ui.dialogue_reading_key=""
