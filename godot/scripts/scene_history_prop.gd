extends Area2D
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Small in-world artifacts extend the existing copper/ink linework props.
## Fixed authored population; no particle nodes, colliders or navigation pins.
const FONT_PATH := "res://assets/fonts/GlobalTypeface.otf"
static var _cached_font: Font
static var _font_checked := false

static func _caption_font() -> Font:
    if not _font_checked:
        _font_checked = true
        if ResourceLoader.exists(FONT_PATH):
            _cached_font = load(FONT_PATH) as Font
    return _cached_font
const INK := Color("322e2b")
const COPPER := Color("a78155")
const COPPER_DARK := Color("5e472f")
const PAPER := Color("d8c9aa")
const PALE := Color("8caaa1")
const PATINA_DARK := Color("263d39")
const PATINA_RIM := Color("76a196")
const PLINTH_SHADOW := Color(0.04, 0.04, 0.05, 0.44)
const WHISPER_GOLD := Color(0.95, 0.84, 0.56, 0.58)
const WHISPER_CORE := Color(1.0, 0.94, 0.78, 0.86)
const CAPSULE_VELVET := Color(0.05, 0.05, 0.07, 0.90)
const CAPSULE_RIM := Color(0.68, 0.53, 0.34, 0.86)
const CAPSULE_ARCHIVED_RIM := Color(0.45, 0.62, 0.56, 0.80)
const CAPSULE_SHADOW := Color(0.02, 0.02, 0.03, 0.46)
const FOCUS_CORNER := Color(0.80, 0.63, 0.39, 0.88)
const FOCUS_STEM := Color(0.80, 0.63, 0.39, 0.70)
const VIEW_CULL_MARGIN := 180.0
const LOCAL_DRAW_BOUNDS := Rect2(-56.0, -56.0, 112.0, 96.0)
# Explicit paths keep all twelve sheets visible to the export audit.
const RELIC_SHEETS := {
    "bell_mold": "res://assets/sprites/world/history/relic_01_bell_mold.png",
    "pledge_scar": "res://assets/sprites/world/history/relic_02_pledge_scar.png",
    "pump_manifold": "res://assets/sprites/world/history/relic_03_pump_manifold.png",
    "reversed_badges": "res://assets/sprites/world/history/relic_04_reversed_badges.png",
    "book_press": "res://assets/sprites/world/history/relic_05_book_press.png",
    "scraped_page": "res://assets/sprites/world/history/relic_06_scraped_page.png",
    "graft_bench": "res://assets/sprites/world/history/relic_07_graft_bench.png",
    "grafted_collar": "res://assets/sprites/world/history/relic_08_grafted_collar.png",
    "name_spool": "res://assets/sprites/world/history/relic_09_name_spool.png",
    "rewritten_muster": "res://assets/sprites/world/history/relic_10_rewritten_muster.png",
    "lock_comb": "res://assets/sprites/world/history/relic_11_lock_comb.png",
    "swallowed_key": "res://assets/sprites/world/history/relic_12_swallowed_key.png",
}
const ART_LOADER := "res://scripts/world_secret_seal_art.gd"
const COURT_MOLD := "ch01_moss_bell_court_daily"
const MOLD_SCALE := 0.75
var _illustrations: Array[Texture2D] = []
var _caption_icon: TextureRect
var entry: Dictionary = {}
var seen := false
var elapsed := 0.0
var motion:=preload("res://scripts/decorative_motion.gd").new()
var inspection_focused := false
const CAPTION_ORIGIN := Vector2(-114, -76)
const INSPECTION_FRAME := Rect2(-130, -108, 260, 180)
var inspection_caption: Label
var _caption_pill: StyleBoxFlat
var _drawn_onscreen := false
var _last_draw_primitives := 0

func _ready() -> void:
    _load_illustrations()
    # The first mold is installed after the apprentice and shrine. Draw on
    # their plane so the two halves remain visible, still behind the player.
    z_index = -1 if entry.get("id") == COURT_MOLD else -2
    collision_layer=0
    collision_mask=1
    add_to_group("interactable")
    if String(entry.get("role",""))=="witness":visible=false
    inspection_caption=Label.new()
    inspection_caption.name="InspectionCaption"
    inspection_caption.z_as_relative=false
    inspection_caption.z_index=20
    inspection_caption.position=CAPTION_ORIGIN
    inspection_caption.size=Vector2(228,24)
    inspection_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    inspection_caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    inspection_caption.clip_text=true
    inspection_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var caption_font := _caption_font()
    if caption_font != null:
        inspection_caption.add_theme_font_override("font",caption_font)
    inspection_caption.add_theme_font_size_override("font_size",14)
    inspection_caption.add_theme_color_override("font_color",PAPER)
    _caption_pill=StyleBoxFlat.new()
    _caption_pill.bg_color=CAPSULE_VELVET
    _caption_pill.border_color=CAPSULE_ARCHIVED_RIM if seen else CAPSULE_RIM
    _caption_pill.set_border_width_all(1)
    _caption_pill.set_corner_radius_all(8)
    _caption_pill.shadow_color=CAPSULE_SHADOW
    _caption_pill.shadow_size=2
    _caption_pill.shadow_offset=Vector2(0,1)
    _caption_pill.content_margin_left=10
    _caption_pill.content_margin_right=10
    _caption_pill.content_margin_top=1
    _caption_pill.content_margin_bottom=1
    inspection_caption.add_theme_stylebox_override("normal",_caption_pill)
    if not _illustrations.is_empty():
        # The player can stand directly in front of the small plinth.
        _caption_icon = TextureRect.new()
        _caption_icon.position = Vector2(9, 1)
        _caption_icon.size = Vector2(26, 22)
        _caption_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _caption_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        _caption_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _caption_icon.texture = _illustrations.front()
        inspection_caption.add_child(_caption_icon)
    inspection_caption.visible=false
    add_child(inspection_caption)
    set_process(true)
    var collision := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size=Vector2(100,80)
    collision.shape=shape
    add_child(collision)

func _load_illustrations() -> void:
    var look := String(entry.get("look", ""))
    if not RELIC_SHEETS.has(look) or not ResourceLoader.exists(ART_LOADER, "Script"):
        return
    var sheet: Texture2D = load(ART_LOADER).load_texture(RELIC_SHEETS[look])
    var count := 2 if look == "pump_manifold" else 1
    if sheet == null or sheet.get_size() != Vector2(192 * count, 160):
        return
    for i in count:
        var frame := AtlasTexture.new()
        frame.atlas = sheet
        frame.region = Rect2(192 * i, 0, 192, 160)
        frame.filter_clip = true
        _illustrations.append(frame)

func inspection_portrait() -> Texture2D:
    if _illustrations.is_empty():
        return null
    return _illustrations[int(elapsed * 1.4) % _illustrations.size()]

func _sync_caption_frame() -> void:
    if _caption_pill != null:
        var desired := CAPSULE_ARCHIVED_RIM if seen else CAPSULE_RIM
        if _caption_pill.border_color != desired:
            _caption_pill.border_color = desired

func _display_caption_text(host: Node) -> String:
    var base := String(TranslationServer.translate(inspection_text())) if seen == false else inspection_text()
    if is_instance_valid(host):
        var shell: Variant = host.get("ui_shell")
        if shell is Object and is_instance_valid(shell) and shell.has_method("_short_binding"):
            var binding := String(shell._short_binding("interact"))
            if not binding.is_empty():
                return "%s · %s" % [String(TranslationServer.translate(binding)), base]
    return base

func _is_onscreen() -> bool:
    if not is_inside_tree():
        return true
    var vp := get_viewport_rect()
    if not vp.has_area():
        return true
    var xform := get_global_transform_with_canvas()
    if not xform.is_finite():
        return true
    var p0 := xform * LOCAL_DRAW_BOUNDS.position
    var p1 := xform * Vector2(LOCAL_DRAW_BOUNDS.end.x, LOCAL_DRAW_BOUNDS.position.y)
    var p2 := xform * LOCAL_DRAW_BOUNDS.end
    var p3 := xform * Vector2(LOCAL_DRAW_BOUNDS.position.x, LOCAL_DRAW_BOUNDS.end.y)
    var bounds := Rect2(p0, Vector2.ZERO).expand(p1).expand(p2).expand(p3)
    return vp.grow(VIEW_CULL_MARGIN).intersects(bounds)

func last_draw_primitive_count() -> int:
    return _last_draw_primitives

func draw_bounds_rect() -> Rect2:
    return LOCAL_DRAW_BOUNDS

func _process(delta: float) -> void:
    var host:=LEVEL_HOST.of(self)
    if String(entry.get("role",""))=="witness":
        var witness_visible := String(host.get("current_room_id"))==String(entry.get("room_id",""))
        if visible != witness_visible:
            visible = witness_visible
    var overlay: Variant=host.get("active_overlay")
    var focused: bool=visible and host.has_method("interaction_target") and (overlay==null or overlay=="") and host.interaction_target(self)==self
    if focused!=inspection_focused:
        inspection_focused=focused
        queue_redraw()
    if inspection_caption.visible != focused:
        inspection_caption.visible=focused
    if focused:
        _sync_caption_frame()
        var next_text := _display_caption_text(host)
        if inspection_caption.text != next_text:
            inspection_caption.text = next_text
        if _caption_icon != null:
            var font := inspection_caption.get_theme_font("font")
            var size := inspection_caption.get_theme_font_size("font_size")
            var width := font.get_string_size(inspection_caption.atr(next_text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
            _caption_icon.visible = (inspection_caption.size.x - width) * 0.5 >= _caption_icon.get_rect().end.x + 4.0
        var player_node: Variant = host.get("player") if is_instance_valid(host) else null
        if player_node is Node2D and is_instance_valid(player_node):
            var rect := Rect2(CAPTION_ORIGIN, inspection_caption.size)
            inspection_caption.position = preload("res://scripts/hud_occlusion.gd").clear_player(
                self, rect, player_node, INSPECTION_FRAME).position
            var d := (player_node as Node2D).global_position.distance_to(global_position)
            inspection_caption.modulate.a = clampf((148.0 - d) / 33.0, 0.24, 1.0)
        else:
            inspection_caption.modulate.a = 1.0
    var onscreen := _is_onscreen()
    if onscreen != _drawn_onscreen:
        queue_redraw()
    var needs_motion := (not seen) or String(entry.get("look",""))=="pump_manifold"
    if needs_motion and motion.step(self,delta):
        elapsed=motion.elapsed
        queue_redraw()

func accessible_from(player: CharacterBody2D) -> bool:
    if not is_instance_valid(player) or not player.is_inside_tree() or not is_inside_tree() or not is_visible_in_tree():return false
    if player.get_world_2d()!=get_world_2d() or player.global_position.distance_to(global_position)>180:return false
    var start:=player.global_position-Vector2(0,42)
    var query := PhysicsRayQueryParameters2D.create(start,global_position,1,[player.get_rid()])
    return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func mark_seen() -> void:
    seen=true
    _sync_caption_frame()
    if is_instance_valid(inspection_caption):
        inspection_caption.text=_display_caption_text(LEVEL_HOST.of(self) if is_inside_tree() else null)
    queue_redraw()

func inspection_text() -> String:
    if seen:return "已记下 · "+String(entry.get("title","此处的痕迹"))
    return "观察留在此处的痕迹" if String(entry.get("role",""))=="witness" else "观察旧物"

func stroke(points: Array,color: Color=COPPER,width: float=2.0) -> void:
    draw_polyline(PackedVector2Array(points),color,width,false)
    _last_draw_primitives += 1

func key_at(at: Vector2,color: Color) -> void:
    draw_arc(at,7,0,TAU,14,color,2,false)
    _last_draw_primitives += 1
    stroke([at+Vector2(6,0),at+Vector2(25,0),at+Vector2(25,7),at+Vector2(19,7)],color)

func _draw() -> void:
    _drawn_onscreen = _is_onscreen()
    if not _drawn_onscreen:
        _last_draw_primitives = 0
        return
    _last_draw_primitives = 0
    if entry.get("id") == COURT_MOLD:
        # The two neighbours are 90 units apart. Fit the 96-unit base into
        # that space, pivoting on the floor. Keep the prompt and hit area 1:1.
        draw_set_transform(Vector2(0, 32 * (1.0 - MOLD_SCALE)), 0, Vector2.ONE * MOLD_SCALE)
    # 1. Gothic four-corner brass caliper vignette & vertical pointer stem up to InspectionCaption.
    if inspection_focused:
        for side in [-1,1]:
            stroke([Vector2(side*36.0,-36.0),Vector2(side*45.0,-36.0),Vector2(side*45.0,-27.0)],FOCUS_CORNER,1.6)
            stroke([Vector2(side*36.0,28.0),Vector2(side*45.0,28.0),Vector2(side*45.0,19.0)],FOCUS_CORNER,1.6)
        draw_multiline(PackedVector2Array([
            Vector2(-48.0,-36.0),Vector2(-48.0,-32.5),
            Vector2(48.0,-36.0),Vector2(48.0,-32.5),
            Vector2(-48.0,28.0),Vector2(-48.0,24.5),
            Vector2(48.0,28.0),Vector2(48.0,24.5),
        ]),FOCUS_STEM,1.2,false)
        draw_line(Vector2(0.0,-37.0),Vector2(0.0,-52.0),FOCUS_STEM,1.4,false)
        draw_colored_polygon(PackedVector2Array([
            Vector2(0.0,-40.0),Vector2(3.0,-37.0),Vector2(0.0,-34.0),Vector2(-3.0,-37.0),
        ]),FOCUS_CORNER)
        draw_line(Vector2(-12.0,-51.5),Vector2(12.0,-51.5),FOCUS_CORNER,1.4,false)
        _last_draw_primitives += 4
    # 2. Etched copper/stone relic plinth shadow & subtle double-filigree base plate.
    # The foot reaches the authored floor, 32 pixels below this interaction anchor.
    draw_rect(Rect2(-48.0,30.0,96.0,5.0),PLINTH_SHADOW)
    draw_rect(Rect2(-44.0,25.0,88.0,7.0),INK)
    _last_draw_primitives += 2
    stroke([Vector2(-44.0,25.0),Vector2(-29.0,23.0),Vector2(18.0,25.0),Vector2(44.0,24.0)],COPPER)
    draw_multiline(PackedVector2Array([
        Vector2(-46.0,31.0),Vector2(46.0,31.0),
        Vector2(-37.0,28.0),Vector2(37.0,28.0),
    ]),COPPER_DARK if seen else COPPER,1.3,false)
    var rivet_col := PATINA_RIM if seen else PAPER
    draw_circle(Vector2(-40.0,28.0),1.4,rivet_col)
    draw_circle(Vector2(40.0,28.0),1.4,rivet_col)
    _last_draw_primitives += 3
    # 3. Unread warm parchment-gold whisper halo behind relic silhouette.
    var whisper_breath := 0.5 + 0.5 * sin(elapsed * 2.1)
    if not seen:
        draw_arc(
            Vector2(0.0,-4.0),34.0,-PI*0.82,-PI*0.18,14,
            Color(WHISPER_GOLD.r,WHISPER_GOLD.g,WHISPER_GOLD.b,0.16+0.12*whisper_breath),1.4,false
        )
        _last_draw_primitives += 1
    # 4. Authored relic body silhouette (all 12 facility & witness artifacts).
    var look := String(entry.get("look","")) if _illustrations.is_empty() else "painted"
    match look:
        "painted":
            draw_texture_rect(inspection_portrait(), Rect2(-44, -46, 88, 73.33), false)
            _last_draw_primitives += 1
        "bell_mold":
            for side in [-1,1]:
                var offset := float(side)*22
                draw_rect(Rect2(offset-17,-29,34,52),INK)
                _last_draw_primitives += 1
                stroke([Vector2(offset-15,20),Vector2(offset-12,-15),Vector2(offset,-27),Vector2(offset+12,-15),Vector2(offset+15,20)],COPPER,3)
                draw_line(Vector2(offset-12,6),Vector2(offset+12,6),PAPER,2,false)
                _last_draw_primitives += 1
            draw_line(Vector2(-5,-10),Vector2(5,-10),PALE,2,false)
            _last_draw_primitives += 1
        "pump_manifold":
            draw_rect(Rect2(-29,-31,58,54),INK)
            _last_draw_primitives += 1
            for row in 3:
                var y := float(row)*16-22
                stroke([Vector2(-44,y),Vector2(-14,y),Vector2(-7,y+8),Vector2(44,y+8)],COPPER,4)
            draw_arc(Vector2(0,-11),14,0,TAU,20,PAPER,2,false)
            var arm := Vector2.from_angle(sin(elapsed*.6)*.3)*12
            draw_line(-arm+Vector2(0,-11),arm+Vector2(0,-11),PAPER,2,false)
            _last_draw_primitives += 2
        "book_press":
            for x in [-34,34]:
                draw_line(Vector2(x,24),Vector2(x,-30),COPPER,4,false)
                _last_draw_primitives += 1
            for y in [-22,-8]:
                draw_rect(Rect2(-39,y,78,8),INK)
                draw_line(Vector2(-39,y),Vector2(39,y),COPPER,2,false)
                _last_draw_primitives += 2
            var pages := PackedVector2Array()
            for row in 3:
                pages.append(Vector2(-26,7+row*4))
                pages.append(Vector2(26,5+row*4))
            draw_multiline(pages,PAPER,2,false)
            draw_line(Vector2(-42,25),Vector2(42,25),COPPER,3,false)
            _last_draw_primitives += 2
        "graft_bench":
            draw_rect(Rect2(-41,5,82,17),INK)
            _last_draw_primitives += 1
            stroke([Vector2(-42,5),Vector2(-32,-1),Vector2(37,1),Vector2(42,5)],COPPER,3)
            var wraps := PackedVector2Array()
            for index in 4:
                var x := -28.0+index*18
                stroke([Vector2(x,10),Vector2(x-3,-8),Vector2(x+4,-27)],PALE,3)
                wraps.append(Vector2(x-6,-9))
                wraps.append(Vector2(x+6,-11))
            draw_multiline(wraps,PAPER,2,false)
            _last_draw_primitives += 1
        "name_spool":
            draw_multiline(PackedVector2Array([
                Vector2(-34,25),Vector2(-34,-28),
                Vector2(34,25),Vector2(34,-28),
            ]),COPPER,3,false)
            draw_circle(Vector2.ZERO,25,INK)
            draw_arc(Vector2.ZERO,25,0,TAU,24,COPPER,3,false)
            var spokes := PackedVector2Array()
            for index in 6:
                var direction := Vector2.from_angle(index*TAU/6)
                spokes.append(direction*11)
                spokes.append(direction*21)
            draw_multiline(spokes,PAPER,4,false)
            draw_line(Vector2(-29,-31),Vector2(28,-29),COPPER,2,false)
            _last_draw_primitives += 5
        "lock_comb":
            draw_rect(Rect2(-42,-29,84,52),INK)
            _last_draw_primitives += 1
            for row in 3:
                var y := -20.0+row*16
                key_at(Vector2(-26,y),PAPER)
                stroke([Vector2(3,y),Vector2(30,y),Vector2(35,18)],COPPER)
            draw_circle(Vector2(35,18),5,PALE)
            _last_draw_primitives += 1
        "pledge_scar":
            draw_rect(Rect2(-33,-32,66,57),INK)
            _last_draw_primitives += 1
            stroke([Vector2(-17,-16),Vector2(-10,-24),Vector2(0,-16),Vector2(10,-24),Vector2(17,-16),Vector2(0,0),Vector2(-17,-16)],PAPER)
            for x in [-24,0,24]:stroke([Vector2(0,0),Vector2(x,9),Vector2(x,18)],COPPER)
        "reversed_badges":
            stroke([Vector2(-40,-23),Vector2(39,-23)],COPPER,3)
            var hangers := PackedVector2Array()
            var marks := PackedVector2Array()
            for index in 3:
                var x := -26.0+index*26
                hangers.append(Vector2(x,-23))
                hangers.append(Vector2(x,-12))
                draw_rect(Rect2(x-10,-11,20,31),INK)
                draw_rect(Rect2(x-10,-11,20,31),COPPER,false,2)
                _last_draw_primitives += 2
                for row in 3:
                    marks.append(Vector2(x-5,-4+row*7))
                    marks.append(Vector2(x+3,(-3 if index==1 else -4)+row*7))
            draw_multiline(hangers,PAPER,2,false)
            draw_multiline(marks,PAPER,1,false)
            _last_draw_primitives += 2
        "scraped_page":
            draw_colored_polygon(PackedVector2Array([Vector2(-37,-23),Vector2(31,-29),Vector2(40,18),Vector2(-31,24)]),PAPER)
            var ink_lines := PackedVector2Array()
            for row in 5:
                ink_lines.append(Vector2(-23,-15+row*7))
                ink_lines.append(Vector2(25,-18+row*7))
            draw_multiline(ink_lines,INK,2,false)
            draw_line(Vector2(-10,-14),Vector2(7,0),COPPER,5,false)
            draw_line(Vector2(-10,-14),Vector2(7,0),PAPER,2,false)
            _last_draw_primitives += 4
        "grafted_collar":
            stroke([Vector2(-35,28),Vector2(-19,10),Vector2(-10,-25),Vector2(0,-33),Vector2(12,-22),Vector2(19,10),Vector2(36,28)],PALE,7)
            var bands := PackedVector2Array()
            for y in [-12,0,12]:
                bands.append(Vector2(-18,y))
                bands.append(Vector2(20,y-3))
            draw_multiline(bands,COPPER,5,false)
            draw_line(Vector2(18,-4),Vector2(42,-22),PAPER,2,false)
            _last_draw_primitives += 2
        "rewritten_muster":
            draw_rect(Rect2(-35,-29,70,54),INK)
            var rows_paper := PackedVector2Array()
            var rows_strike := PackedVector2Array()
            for row in 5:
                var y := -19.0+row*9
                rows_paper.append(Vector2(-26,y))
                rows_paper.append(Vector2(25,y))
                if row%2==0:
                    rows_strike.append(Vector2(-29,y-3))
                    rows_strike.append(Vector2(27,y+3))
            draw_multiline(rows_paper,PAPER,2,false)
            draw_multiline(rows_strike,COPPER,2,false)
            draw_circle(Vector2(24,17),4,COPPER)
            _last_draw_primitives += 4
        "swallowed_key":
            draw_arc(Vector2(2,-2),28,.2,TAU-.25,22,COPPER,4,false)
            _last_draw_primitives += 1
            key_at(Vector2(-23,-1),PAPER)
            var teeth := PackedVector2Array()
            for x in [-14,3,20]:
                teeth.append(Vector2(x,-27))
                teeth.append(Vector2(x+2,-20))
            draw_multiline(teeth,PALE,3,false)
            _last_draw_primitives += 1
    # 5. Unread warm parchment-gold whisper motes vs calm archived verdigris-copper patina seal.
    if seen:
        draw_circle(Vector2(32.0,17.0),7.5,PATINA_DARK)
        draw_arc(Vector2(32.0,17.0),7.5,0.0,TAU,14,PATINA_RIM,1.5,false)
        _last_draw_primitives += 2
        stroke([Vector2(28.0,17.0),Vector2(31.0,20.5),Vector2(37.0,13.5)],PALE,2.0)
    else:
        for mote_idx in 2:
            var cycle := fmod(elapsed * 0.28 + float(mote_idx) * 0.52, 1.0)
            var mx := (-17.0 if mote_idx == 0 else 19.0) + sin(elapsed * 1.4 + float(mote_idx) * 2.4) * 3.5
            var my := lerpf(-6.0, -33.0, cycle)
            var ma := sin(cycle * PI) * (0.66 if inspection_focused else 0.46)
            if ma > 0.03:
                draw_circle(Vector2(mx, my), 2.4, Color(WHISPER_GOLD.r, WHISPER_GOLD.g, WHISPER_GOLD.b, ma * 0.45))
                draw_circle(Vector2(mx, my), 1.1, Color(WHISPER_CORE.r, WHISPER_CORE.g, WHISPER_CORE.b, ma))
                _last_draw_primitives += 2
