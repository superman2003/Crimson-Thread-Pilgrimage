extends Node2D
## In-world obsidian-bronze plaques and single-line velvet proximity capsules.
const COORD := preload("res://scripts/world_coordinates.gd")
const RELIC_ART_PATH := "res://scripts/world_relic_wayfinding_art.gd"
static var _relic_art_present := -1

static func _relic_art() -> Variant:
    if _relic_art_present == -1:
        _relic_art_present = 1 if ResourceLoader.exists(RELIC_ART_PATH) else 0
    if _relic_art_present == 0:
        return null
    return load(RELIC_ART_PATH)
const INK := Color(0.86, 0.79, 0.66, 0.94)
const CAPTION_INK := Color(0.91, 0.85, 0.74, 0.96)
const OBSIDIAN_SLATE := Color(0.06, 0.06, 0.08, 0.86)
const OBSIDIAN_CORE := Color(0.03, 0.04, 0.05, 0.92)
const OBSIDIAN_VELVET := Color(0.05, 0.05, 0.07, 0.88)
const BRONZE_RIM := Color(0.55, 0.43, 0.28, 0.84)
const BRONZE_HI := Color(0.78, 0.64, 0.42, 0.92)
const BRONZE_MUTED := Color(0.38, 0.30, 0.21, 0.74)
const IRON_MOUNT := Color(0.13, 0.12, 0.14, 0.90)
const IRON_HI := Color(0.31, 0.30, 0.33, 0.84)
const BASALT_PLINTH := Color(0.11, 0.12, 0.13, 0.92)
const BASALT_EDGE := Color(0.28, 0.27, 0.25, 0.84)
const LANTERN_EMBER := Color(0.90, 0.62, 0.26, 0.30)
const LANTERN_CORE := Color(0.98, 0.82, 0.46, 0.56)
const RELIEF_SHADOW := Color(0.03, 0.03, 0.04, 0.72)
const LOCK_AMBER := Color(0.86, 0.63, 0.32, 0.94)
const DISTANT_SIGN_ALPHA := 0.63
## Same layer the proximity pictograms of shrines and people use.
const CAPTION_Z := 20
# Local to the player's feet. Includes the doll's hood, hands and landing pose.
const PLAYER_CLEARANCE := Rect2(-45, -106, 90, 115)
const CAPTION_MARGIN := 6.0
var host: Node
var area: Area2D
var symbol := "rest"
var direction := Vector2.RIGHT
var physical_sign := false
var interact_to_enter := false
var nearby := false
var gate_state := "open"
var key_hint := ""
var mount := "post"
var interaction_caption := ""
var caption_lift := 0.0
var _last_state: Array = []
var _last_actor_anchor := Vector2.INF
var _last_sign_anchor := Vector2.INF
var _prompt_box: StyleBoxFlat
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")

static func caption_for(kind: String, label: String, key: String, recorded: bool=false, service: String="", access: String="open") -> String:
    var clean:=""
    for character in label:
        var code:=character.unicode_at(0)
        if code>=32 and code!=127:clean+=character
    clean=clean.strip_edges()
    var action: String={"save_point":"安坐","lever":"操作","npc":"交谈","world_portal":"通行","boss_gate":"钟门","death_cache":"找回","challenge_shrine":"查看挑战","hunt_track":"观察踪迹","ending_gate":"查看"}.get(kind,"互动")
    if kind == "world_portal" and access != "open":
        action = "查看门闩" if access == "far_side" else "查看通行条件"
    if kind=="history":
        action="重读旧物" if recorded else "观察旧物"
        if not recorded:clean=""
    if kind=="npc" and service in ["map","shop"]:action="查看报价"
    var binding := String(TranslationServer.translate(key))
    var verb := String(TranslationServer.translate(action))
    if clean.is_empty():
        return "%s · %s" % [binding, verb]
    # Look up the whole name before trimming it to the width of a sign.
    var name_text := String(TranslationServer.translate(clean))
    name_text = name_text.left(48 if name_text != clean else 24)
    return String(TranslationServer.translate("%s · %s：%s")) % [binding, verb, name_text]

static func region_symbol(region: String) -> String:
    for pair in [["ch01", "bell"], ["ch02", "forge"], ["ch03", "book"],
            ["ch04", "leaf"], ["ch05", "crystal"], ["ch06", "crown"]]:
        if region.contains(pair[0]):
            return pair[1]
    return "passage"

func configure_portal(data: Dictionary, region: String) -> void:
    symbol = region_symbol(String(data.get("target_config_id", "")))
    physical_sign = true
    interact_to_enter = bool(data.get("interact_to_enter", false))
    # Authored clearance for a caption that crosses a nearby playable route.
    # Move only the caption, never the bronze mounting or interaction point.
    caption_lift = clampf(float(data.get("sign_caption_lift", 0.0)), 0.0, 240.0)
    mount = String(data.get("sign_mount", ["stone", "wall", "lantern"][posmod(String(data.get("id", "")).hash(), 3)]))
    var start := COORD.to_world(region, Vector2(data.position[0], data.position[1]))
    var spawn: Array = data.get("target_spawn", [0, 0])
    var end := COORD.to_world(String(data.get("target_config_id", "")), Vector2(spawn[0], spawn[1]))
    if start.is_finite() and end.is_finite():
        var delta := end - start
        direction = Vector2(signf(delta.x), 0) if absf(delta.x) >= absf(delta.y) else Vector2(0, signf(delta.y))
    queue_redraw()

func _process(_delta: float) -> void:
    if not is_instance_valid(host) or not is_instance_valid(area) or host.is_queued_for_deletion() or area.is_queued_for_deletion():
        nearby=false;key_hint="";interaction_caption="";visible=false
        set_process(false)
        return
    var kind:=String(area.get_meta("kind", ""))
    # The bell has already started this fight. Suppress only its floating
    # decoration, leaving the bell itself, input and post-fight claim intact.
    var active_trial_bell: bool = kind == "challenge_shrine" and not host.active_challenge_id.is_empty() and area.get_meta("challenge_id", "") == host.active_challenge_id
    # Use the same chosen object/range as interaction, not a larger hint radius.
    nearby = not active_trial_bell and area.is_visible_in_tree() and host.interaction_target(area) == area
    if kind == "npc":
        symbol = "map" if area.has_meta("map_seller_region") else "shop" if area.has_meta("shop_items") or area.has_meta("shop") else "talk"
    key_hint = host.ui_shell._short_binding("interact") if nearby and is_instance_valid(host.ui_shell) else ""
    var recorded:=false
    if kind=="history" and area.get("seen") is bool:recorded=bool(area.get("seen"))
    interaction_caption=caption_for(kind,String(area.get_meta("label","")),key_hint,recorded,symbol,gate_state) if nearby and not key_hint.is_empty() else ""
    if nearby:
        host._show_first_interaction_hint(area)
    # Off-route plaques remain discoverable across every region without
    # outshining the active prompt. Only the sign artwork is dimmed when
    # compact HUD is enabled; the caption has its own layer.
    var next_alpha := distant_sign_alpha() if physical_sign and not nearby else 1.0
    if self_modulate.a != next_alpha:
        self_modulate.a = next_alpha
    var next_visible := physical_sign or nearby
    if visible != next_visible:
        visible = next_visible
    var plaque_band := int(roundf(_proximity_gain() * 12.0)) if physical_sign else 12
    var caption_band := int(roundf(_caption_alpha() * 12.0)) if nearby else 0
    # The actor and the camera can move within the same opacity band.
    if nearby and not _defers_to_parent_caption() and is_instance_valid(host.get("player")):
        var actor_anchor: Vector2 = host.player.get_global_transform_with_canvas().origin
        var sign_anchor := get_global_transform_with_canvas().origin
        if actor_anchor != _last_actor_anchor or sign_anchor != _last_sign_anchor:
            _last_actor_anchor = actor_anchor
            _last_sign_anchor = sign_anchor
            _caption_layer().queue_redraw()
    if _last_state.size() == 10 \
            and _last_state[0] == symbol and _last_state[1] == nearby and _last_state[2] == gate_state \
            and _last_state[3] == key_hint and _last_state[4] == interaction_caption \
            and _last_state[5] == mount and _last_state[6] == physical_sign and _last_state[7] == scale \
            and _last_state[8] == plaque_band and _last_state[9] == caption_band:
        return
    _last_state = [symbol, nearby, gate_state, key_hint, interaction_caption, mount, physical_sign, scale, plaque_band, caption_band]
    queue_redraw()

func _compact_hud_enabled() -> bool:
    if is_instance_valid(host):
        var shell: Variant = host.get("ui_shell")
        if shell is Object and is_instance_valid(shell):
            var prefs: Variant = shell.get("accessibility")
            if prefs is Dictionary:
                return bool(prefs.get("compact_hud", true))
    return true

func distant_sign_alpha() -> float:
    return DISTANT_SIGN_ALPHA if physical_sign and _compact_hud_enabled() else 1.0

func _player_distance() -> float:
    if not is_instance_valid(host):
        return NAN
    var player_node: Variant = host.get("player")
    if player_node is Node2D and is_instance_valid(player_node):
        var origin := area.global_position if is_instance_valid(area) else global_position
        return (player_node as Node2D).global_position.distance_to(origin)
    return NAN

func _proximity_gain() -> float:
    if nearby:
        return 1.0
    var d := _player_distance()
    if not is_finite(d):
        return 1.0
    return lerpf(0.58, 1.0, clampf((135.0 - d) / 20.0, 0.0, 1.0))

func _caption_alpha() -> float:
    var d := _player_distance()
    if not is_finite(d):
        return 1.0
    return clampf((148.0 - d) / 33.0, 0.24, 1.0)

func _defers_to_parent_caption() -> bool:
    return is_instance_valid(area) and area.get("inspection_caption") is Control

func _sign_center() -> Vector2:
    if physical_sign:
        return Vector2(0.0, -44.0 if mount == "lantern" else -36.0 if mount == "wall" else -28.0)
    return Vector2(0.0, -66.0)

func _tone(base: Color, gain: float, alpha_scale: float = 1.0) -> Color:
    var shade := lerpf(0.72, 1.0, gain)
    return Color(base.r * shade, base.g * shade, base.b * shade, base.a * lerpf(0.68, 1.0, gain) * alpha_scale)

func _plaque_polygon(c: Vector2, w: float, h: float, chamfer: float) -> PackedVector2Array:
    return PackedVector2Array([
        c + Vector2(-w + chamfer, -h),
        c + Vector2(w - chamfer, -h),
        c + Vector2(w, -h + chamfer),
        c + Vector2(w, h - chamfer),
        c + Vector2(w - chamfer, h),
        c + Vector2(-w + chamfer, h),
        c + Vector2(-w, h - chamfer),
        c + Vector2(-w, -h + chamfer),
    ])

func mount_craft_profile() -> Dictionary:
    return {
        "mount": mount,
        "physical_sign": physical_sign,
        "plaque_rivets": 4,
        "has_filigree_brackets": true,
        "has_gate_crossbar": gate_state != "open",
        "gate_state": gate_state,
        "symbol": symbol,
        "antialiased": false,
    }

func _draw_mount_art(c: Vector2, gain: float) -> bool:
    var art: Variant = _relic_art()
    if art == null:
        return false
    var tint := _tone(Color.WHITE, gain)
    var mount_idx: int = int(art.mount_index_for(mount))
    if mount == "stone" or mount == "plinth":
        return bool(art.draw_anchored(self, "A-070", mount_idx, Vector2(c.x, 30.0), Vector2(0.86, 0.90), tint, true))
    if mount == "lantern" or mount == "hanger":
        return bool(art.draw_anchored(self, "A-070", mount_idx, Vector2(c.x, c.y - 39.5), Vector2(0.72, 0.72), tint, true))
    if mount == "post":
        return bool(art.draw_anchored(self, "A-070", mount_idx, Vector2(c.x - 10.0, 30.0), Vector2(0.96, 0.90), tint, true))
    return bool(art.draw_anchored(self, "A-070", mount_idx, Vector2(c.x - 42.0, c.y - 9.0), Vector2(0.66, 0.66), tint, true))

func _housing(c: Vector2, _wide: bool = true) -> void:
    var gain := _proximity_gain()
    if _draw_mount_art(c, gain):
        return
    var w := 20.0
    var h := 9.5
    var slate := _tone(OBSIDIAN_SLATE, gain)
    var core := _tone(OBSIDIAN_CORE, gain)
    var rim := _tone(BRONZE_RIM, gain)
    var hi := _tone(BRONZE_HI, gain, 0.82)
    var muted := _tone(BRONZE_MUTED, gain)
    var iron := _tone(IRON_MOUNT, gain)
    var iron_hi := _tone(IRON_HI, gain)
    if mount == "lantern":
        # Compact wrought-bronze sanctuary lantern cage with warm amber inner core & lower finial spike.
        var stem_top := c.y - h - 15.0
        draw_arc(Vector2(c.x, stem_top + 2.2), 2.2, 0.0, TAU, 10, rim, 1.3)
        draw_line(Vector2(c.x, stem_top + 4.4), Vector2(c.x, c.y - h - 4.2), iron, 2.2)
        draw_line(Vector2(c.x - 0.6, stem_top + 4.8), Vector2(c.x - 0.6, c.y - h - 4.4), iron_hi, 1.0)
        var hood := PackedVector2Array([
            c + Vector2(-w - 3.2, -h + 0.4),
            c + Vector2(-w + 4.0, -h - 3.0),
            c + Vector2(-4.5, -h - 4.6),
            c + Vector2(4.5, -h - 4.6),
            c + Vector2(w - 4.0, -h - 3.0),
            c + Vector2(w + 3.2, -h + 0.4),
        ])
        draw_colored_polygon(hood, iron)
        draw_polyline(hood, rim, 1.2)
        draw_line(c + Vector2(-w + 4.5, -h - 2.6), c + Vector2(w - 4.5, -h - 2.6), hi, 1.0)
        # Warm sanctuary amber core behind the lantern cage mullions.
        draw_rect(Rect2(c - Vector2(w + 1.8, h - 1.2), Vector2((w + 1.8) * 2.0, (h - 1.2) * 2.0)), _tone(LANTERN_EMBER, gain))
        for side in [-1.0, 1.0]:
            var slit_x: float = c.x + side * (w + 1.0)
            draw_line(Vector2(slit_x, c.y - h + 2.0), Vector2(slit_x, c.y + h - 2.0), _tone(LANTERN_CORE, gain), 1.6)
            var rail_x: float = c.x + side * (w + 2.6)
            draw_line(Vector2(rail_x, c.y - h), Vector2(rail_x, c.y + h + 2.2), rim, 1.4)
            draw_line(Vector2(c.x + side * w, c.y), Vector2(rail_x, c.y), muted, 1.1)
        # Stepped lower drip collar and tapered bronze finial spike.
        var collar := PackedVector2Array([
            c + Vector2(-w - 2.6, h),
            c + Vector2(w + 2.6, h),
            c + Vector2(w - 4.5, h + 2.6),
            c + Vector2(-w + 4.5, h + 2.6),
        ])
        draw_colored_polygon(collar, iron)
        draw_line(c + Vector2(-w - 2.4, h + 0.6), c + Vector2(w + 2.4, h + 0.6), rim, 1.2)
        var finial := PackedVector2Array([
            c + Vector2(-3.0, h + 2.6),
            c + Vector2(3.0, h + 2.6),
            c + Vector2(0.0, h + 9.4),
        ])
        draw_colored_polygon(finial, rim)
        draw_line(c + Vector2(0.0, h + 3.0), c + Vector2(0.0, h + 8.6), hi, 1.0)
    elif mount == "stone":
        # Chiseled stepped basalt plinth supporting the chamfered obsidian tablet.
        var feet := 30.0
        var basalt := _tone(BASALT_PLINTH, gain)
        var basalt_edge := _tone(BASALT_EDGE, gain)
        var pillar := PackedVector2Array([
            c + Vector2(-w * 0.56, h),
            c + Vector2(w * 0.56, h),
            Vector2(c.x + w * 0.64, feet - 7.5),
            Vector2(c.x - w * 0.64, feet - 7.5),
        ])
        draw_colored_polygon(pillar, basalt)
        var step_mid := PackedVector2Array([
            Vector2(c.x - w * 0.74, feet - 7.5),
            Vector2(c.x + w * 0.74, feet - 7.5),
            Vector2(c.x + w * 0.78, feet - 3.6),
            Vector2(c.x - w * 0.78, feet - 3.6),
        ])
        draw_colored_polygon(step_mid, iron)
        var step_base := PackedVector2Array([
            Vector2(c.x - w * 0.88, feet - 3.6),
            Vector2(c.x + w * 0.88, feet - 3.6),
            Vector2(c.x + w * 0.92, feet),
            Vector2(c.x - w * 0.92, feet),
        ])
        draw_colored_polygon(step_base, basalt)
        var pillar_edge := pillar.duplicate()
        pillar_edge.append(pillar[0])
        draw_polyline(pillar_edge, basalt_edge, 1.2)
        draw_line(Vector2(c.x - w * 0.74, feet - 7.5), Vector2(c.x + w * 0.74, feet - 7.5), muted, 1.2)
        draw_line(Vector2(c.x - w * 0.88, feet - 3.6), Vector2(c.x + w * 0.88, feet - 3.6), basalt_edge, 1.2)
        draw_line(c + Vector2(-w * 0.60, h + 1.2), c + Vector2(w * 0.60, h + 1.2), rim, 1.3)
        draw_line(c + Vector2(-w * 0.16, h + 2.8), Vector2(c.x - w * 0.18, feet - 8.5), core, 1.1)
    elif mount == "post":
        draw_line(Vector2(c.x, 30.0), c + Vector2(0.0, h), iron, 4.4)
        draw_line(Vector2(c.x - 1.2, 30.0), c + Vector2(-1.2, h), iron_hi, 1.1)
        draw_line(c + Vector2(-3.4, h + 2.0), c + Vector2(3.4, h + 2.0), rim, 1.5)
    else:
        # Forged iron cantilever arm with scroll volute brace & two hanging chain links.
        var wx := c.x - w - 15.0
        var arm_y := c.y - h - 5.2
        draw_line(Vector2(wx, c.y - h - 7.4), Vector2(wx, c.y + 5.6), iron, 3.2)
        draw_line(Vector2(wx + 1.1, c.y - h - 6.8), Vector2(wx + 1.1, c.y + 5.0), iron_hi, 1.0)
        for bolt_y in [c.y - h - 5.2, c.y + 3.4]:
            draw_circle(Vector2(wx, bolt_y), 1.3, rim)
        draw_line(Vector2(wx, arm_y), Vector2(c.x + w * 0.56, arm_y), iron, 2.4)
        draw_line(Vector2(wx + 1.0, arm_y - 0.8), Vector2(c.x + w * 0.54, arm_y - 0.8), iron_hi, 1.0)
        draw_arc(Vector2(c.x + w * 0.56 + 1.6, arm_y + 1.6), 2.0, -PI * 0.5, PI * 0.9, 8, rim, 1.2)
        # Scroll volute brace tucked under the cantilever shoulder.
        draw_polyline(PackedVector2Array([
            Vector2(wx + 1.4, c.y + 3.0),
            Vector2(wx + 6.4, c.y - 3.6),
            Vector2(c.x - w * 0.56, arm_y + 0.6),
        ]), muted, 1.5)
        draw_arc(Vector2(wx + 6.2, c.y - 5.8), 2.8, 0.2, TAU * 0.82, 9, rim, 1.15)
        # Hanging chain links suspending the bronze plaque from the cantilever arm.
        for lx in [c.x - w * 0.46, c.x + w * 0.42]:
            draw_line(Vector2(lx, arm_y + 0.8), Vector2(lx, c.y - h), rim, 1.6)
            draw_circle(Vector2(lx, arm_y + 2.4), 1.35, iron_hi)
            draw_circle(Vector2(lx, c.y - h - 0.4), 1.15, hi)
    # Chamfered obsidian tablet with recessed core bezel & 4 bronze corner rivets.
    var plate := _plaque_polygon(c, w, h, 2.8)
    draw_colored_polygon(plate, slate)
    var inner_plate := _plaque_polygon(c, w - 2.1, h - 1.9, 1.8)
    draw_colored_polygon(inner_plate, core)
    var border := plate.duplicate()
    border.append(plate[0])
    draw_polyline(border, rim, 1.5)
    var inner_border := inner_plate.duplicate()
    inner_border.append(inner_plate[0])
    draw_polyline(inner_border, muted, 1.0)
    draw_line(c + Vector2(-w + 4.0, -h + 1.3), c + Vector2(w - 4.0, -h + 1.3), hi, 1.0)
    for rivet in [
        Vector2(-w + 3.4, -h + 2.7),
        Vector2(w - 3.4, -h + 2.7),
        Vector2(-w + 3.4, h - 2.7),
        Vector2(w - 3.4, h - 2.7),
    ]:
        draw_circle(c + rivet, 1.35, iron)
        draw_circle(c + rivet, 0.8, hi)

func _draw() -> void:
    if physical_sign:
        var c := _sign_center()
        var gain := _proximity_gain()
        var glyph_col := _tone(INK, gain)
        var relief_shadow := _tone(RELIEF_SHADOW, gain)
        var brass_hi := _tone(BRONZE_HI, gain, 0.94)
        var brass_rim := _tone(BRONZE_RIM, gain)
        var art_tint := _tone(Color.WHITE, gain)
        var art: Variant = _relic_art()
        _housing(c, true)
        var glyph_pos := c + Vector2(-8.2, 0.0)
        var drew_glyph: bool = art != null and bool(art.draw_centered(self, "A-071", int(art.emblem_index_for(symbol)), glyph_pos, Vector2(15.0, 15.0), art_tint, true))
        if not drew_glyph:
            _draw_icon_on(self, symbol, glyph_pos + Vector2(0.0, 0.8), 0.36, relief_shadow, 1.9)
            _draw_icon_on(self, symbol, glyph_pos, 0.36, glyph_col, 1.65)
        if interact_to_enter:
            var pass_pos := c + Vector2(8.6, 0.0)
            var drew_pass: bool = art != null and bool(art.draw_centered(self, "A-071", int(art.emblem_index_for("passage")), pass_pos, Vector2(14.5, 14.5), art_tint, true))
            if not drew_pass:
                _draw_icon_on(self, "passage", pass_pos + Vector2(0.0, 0.8), 0.34, relief_shadow, 1.8)
                _draw_icon_on(self, "passage", pass_pos, 0.34, glyph_col, 1.55)
        else:
            var dir := direction.normalized() if direction.length_squared() > 0.0001 else Vector2.RIGHT
            var arrow_c := c + Vector2(8.8, 0.0)
            var drew_dir: bool = art != null and bool(art.draw_centered(self, "A-071", int(art.direction_emblem_index(dir)), arrow_c, Vector2(14.5, 14.5), art_tint, true))
            if not drew_dir:
                # Directional forged brass pointer arrowhead (convex beveled facets).
                var normal := Vector2(-dir.y, dir.x)
                var tail := arrow_c - dir * 5.6
                var tip := arrow_c + dir * 6.0
                var notch := tip - dir * 3.7
                var wing_a := tip - dir * 5.4 + normal * 3.5
                var wing_b := tip - dir * 5.4 - normal * 3.5
                draw_line(tail, notch, brass_rim, 1.8)
                draw_line(tail - normal * 2.0, tail + normal * 2.0, brass_hi, 1.3)
                draw_colored_polygon(PackedVector2Array([tip, wing_a, notch]), brass_hi)
                draw_colored_polygon(PackedVector2Array([tip, notch, wing_b]), brass_rim)
                draw_polyline(PackedVector2Array([tip, wing_a, notch, wing_b, tip]), glyph_col, 1.1)
        if gate_state != "open":
            # Corner-recessed seal medallion + iron padlock crossbar emblem.
            var badge := c + Vector2(18.0, -8.0)
            var lock_col := _tone(LOCK_AMBER, gain, 0.96)
            var iron := _tone(IRON_MOUNT, gain, 0.96)
            draw_line(badge + Vector2(-7.2, 1.6), badge + Vector2(7.2, 1.6), iron, 3.0)
            draw_line(badge + Vector2(-6.8, 1.2), badge + Vector2(6.8, 1.2), brass_rim, 1.1)
            draw_circle(badge + Vector2(-6.6, 1.6), 1.15, lock_col)
            draw_circle(badge + Vector2(6.6, 1.6), 1.15, lock_col)
            var gate_kind := "lock" if gate_state == "far_side" else "ability"
            var drew_gate: bool = art != null and bool(art.draw_centered(self, "A-071", int(art.emblem_index_for(gate_kind)), badge, Vector2(12.5, 12.5), _tone(Color.WHITE, gain, 0.98), true))
            if not drew_gate:
                var seal_poly := _plaque_polygon(badge, 5.2, 5.2, 1.7)
                draw_colored_polygon(seal_poly, _tone(OBSIDIAN_CORE, gain, 0.98))
                var seal_edge := seal_poly.duplicate()
                seal_edge.append(seal_poly[0])
                draw_polyline(seal_edge, lock_col, 1.25)
                _draw_icon_on(self, gate_kind, badge, 0.22, lock_col, 1.35)
    _caption_layer().queue_redraw()

## The sign itself may hang behind the actors (a portal plate is scenery), but
## the key and caption must stay readable when somebody stands in front of it.
class Caption extends Node2D:
    var pill_rect := Rect2()

    func _draw() -> void:
        pill_rect = Rect2()
        (get_parent() as Node2D).call("_draw_caption", self)

func _caption_layer() -> Node2D:
    var layer := get_node_or_null("Caption") as Node2D
    if layer == null:
        layer = Caption.new()
        layer.name = "Caption"
        layer.z_as_relative = false
        layer.z_index = CAPTION_Z
        add_child(layer)
    layer.position.y = -caption_lift
    return layer

# Keep the sign's authored anchor and collision intact. Lay out only its text
# in viewport space so scaled signs and the history label keep the same gap.
static func clear_player(canvas: CanvasItem, rect: Rect2, player: Node2D, local_frame := Rect2()) -> Rect2:
    if not is_instance_valid(player) or not canvas.is_inside_tree() or not player.is_inside_tree():
        return rect
    var transform := canvas.get_global_transform_with_canvas()
    var projected := transform * rect
    var body := player.get_global_transform_with_canvas() * PLAYER_CLEARANCE
    var view := canvas.get_viewport_rect().grow(-CAPTION_MARGIN)
    if local_frame.has_area():
        # A relic has a smaller authored frame. Its caption fits above a
        # standing player, or below the feet when crossing the plinth in air.
        var frame := view.intersection(transform * local_frame)
        if frame.size.x >= projected.size.x and frame.size.y >= body.size.y + 2.0 * projected.size.y:
            view = frame
    # Keep room for either placement even when the camera zooms out.
    var gap := (view.size.y - body.size.y - 2.0 * projected.size.y) * 0.5
    body = body.grow(clampf(gap, 0.0, CAPTION_MARGIN))
    var original := projected.position
    projected.position.x = clampf(original.x, view.position.x, maxf(view.position.x, view.end.x - projected.size.x))
    projected.position.y = clampf(original.y, view.position.y, maxf(view.position.y, view.end.y - projected.size.y))
    if projected.intersects(body):
        var above := body.position.y - projected.size.y
        projected.position.y = above if above >= view.position.y else body.end.y
    rect.position += transform.affine_inverse().basis_xform(projected.position - original)
    return rect


func _draw_caption(canvas: Caption) -> void:
    if not nearby or key_hint.is_empty() or _defers_to_parent_caption():
        return
    var text_scale := 1.0 / maxf(0.1, minf(scale.x, scale.y))
    canvas.self_modulate.a = _caption_alpha()
    var font := FONT
    var font_size := ceili(14.0 * text_scale)
    var width := font.get_string_size(interaction_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    var icon_slot := 16.0 * text_scale
    var pad_x := 11.0 * text_scale
    var pill_h := 22.0 * text_scale
    var pill_w := width + icon_slot + pad_x * 2.0
    var center_y := (_sign_center().y - 26.0 * text_scale) if physical_sign else -66.0
    var pill_rect := Rect2(Vector2(-pill_w * 0.5, center_y - pill_h * 0.5), Vector2(pill_w, pill_h))
    if is_instance_valid(host):
        pill_rect = clear_player(canvas, pill_rect, host.get("player") as Node2D)
    canvas.pill_rect = pill_rect
    center_y = pill_rect.get_center().y
    canvas.draw_style_box(_key_box(), pill_rect)
    var stroke_w := maxf(1.0, 1.1 * text_scale)
    var fine_w := maxf(1.0, 0.9 * text_scale)
    # Recessed top/bottom velvet filigree hairlines.
    var rail_inset := 8.0 * text_scale
    var inner_y := 2.2 * text_scale
    canvas.draw_line(
        Vector2(pill_rect.position.x + rail_inset, pill_rect.position.y + inner_y),
        Vector2(pill_rect.end.x - rail_inset, pill_rect.position.y + inner_y),
        BRONZE_MUTED, fine_w
    )
    canvas.draw_line(
        Vector2(pill_rect.position.x + rail_inset, pill_rect.end.y - inner_y),
        Vector2(pill_rect.end.x - rail_inset, pill_rect.end.y - inner_y),
        BRONZE_MUTED, fine_w
    )
    # Double-filigree corner brackets embracing the velvet capsule.
    var outer_arm := 5.6 * text_scale
    var inner_arm := 3.0 * text_scale
    var step_in := 2.2 * text_scale
    for sx in [-1.0, 1.0]:
        for sy in [-1.0, 1.0]:
            var cx: float = pill_rect.position.x if sx < 0.0 else pill_rect.end.x
            var cy: float = pill_rect.position.y if sy < 0.0 else pill_rect.end.y
            var corner := Vector2(cx - sx * 1.2 * text_scale, cy - sy * 1.2 * text_scale)
            canvas.draw_polyline(PackedVector2Array([
                corner + Vector2(0.0, -sy * outer_arm),
                corner,
                corner + Vector2(-sx * outer_arm, 0.0),
            ]), BRONZE_HI, stroke_w)
            var inner_corner := corner + Vector2(-sx * step_in, -sy * step_in)
            canvas.draw_polyline(PackedVector2Array([
                inner_corner + Vector2(0.0, -sy * inner_arm),
                inner_corner,
                inner_corner + Vector2(-sx * inner_arm, 0.0),
            ]), BRONZE_RIM, fine_w)
    # Side diamond filigree finials on the capsule flanks.
    var tick := 3.6 * text_scale
    var stud := 1.8 * text_scale
    for side in [-1.0, 1.0]:
        var edge_x: float = pill_rect.get_center().x + float(side) * pill_w * 0.5
        canvas.draw_line(Vector2(edge_x, center_y), Vector2(edge_x + float(side) * tick, center_y), BRONZE_HI, stroke_w)
        canvas.draw_colored_polygon(PackedVector2Array([
            Vector2(edge_x, center_y - stud),
            Vector2(edge_x + stud, center_y),
            Vector2(edge_x, center_y + stud),
            Vector2(edge_x - stud, center_y),
        ]), BRONZE_HI)
    var icon_center := Vector2(pill_rect.position.x + pad_x + 5.2 * text_scale, center_y)
    var cap_icon_dim := 13.5 * text_scale
    var cap_art: Variant = _relic_art()
    var drew_cap_icon: bool = cap_art != null and bool(cap_art.draw_centered(canvas, "A-071", int(cap_art.emblem_index_for(symbol)), icon_center, Vector2(cap_icon_dim, cap_icon_dim), Color.WHITE, true))
    if not drew_cap_icon:
        _draw_icon_on(canvas, symbol, icon_center, 0.34 * text_scale, BRONZE_HI, maxf(1.2, 1.45 * text_scale))
    var divider_x := pill_rect.position.x + pad_x + 12.2 * text_scale
    canvas.draw_line(Vector2(divider_x, center_y - 5.2 * text_scale), Vector2(divider_x, center_y + 5.2 * text_scale), BRONZE_RIM, maxf(1.0, text_scale))
    canvas.draw_circle(Vector2(divider_x, center_y - 5.6 * text_scale), 1.0 * text_scale, BRONZE_HI)
    canvas.draw_circle(Vector2(divider_x, center_y + 5.6 * text_scale), 1.0 * text_scale, BRONZE_HI)
    var baseline_y := center_y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5 - 0.5 * text_scale
    var anchor := Vector2(pill_rect.position.x + pad_x + icon_slot, baseline_y)
    canvas.draw_string(font, anchor, interaction_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CAPTION_INK)

func _key_box() -> StyleBoxFlat:
    if _prompt_box != null:
        return _prompt_box
    var box := StyleBoxFlat.new()
    box.bg_color = OBSIDIAN_VELVET
    box.border_color = BRONZE_RIM
    box.set_border_width_all(1)
    box.set_corner_radius_all(10)
    _prompt_box = box
    return box

func _stroke_on(canvas: CanvasItem, points: Array, center: Vector2, scale_value: float, color: Color, width: float) -> void:
    var path := PackedVector2Array()
    for point in points:
        path.append(center + Vector2(point[0], point[1]) * scale_value)
    canvas.draw_polyline(path, color, width)

func _stroke(points: Array, center: Vector2, scale_value: float) -> void:
    _stroke_on(self, points, center, scale_value, INK, 1.8)

func _icon(kind: String, c: Vector2, s: float) -> void:
    _draw_icon_on(self, kind, c, s, INK, 1.8)

func _draw_icon_on(canvas: CanvasItem, kind: String, c: Vector2, s: float, color: Color, width: float) -> void:
    var fine := maxf(1.0, width * 0.78)
    match kind:
        "rest":
            _stroke_on(canvas, [[-11,10],[-13,0],[-5,-9],[-3,0],[4,-15],[11,-3],[12,5],[5,11],[-11,10]], c, s, color, width)
            _stroke_on(canvas, [[-4,7],[-3,-1],[2,-7],[5,2],[2,7]], c, s, color, fine)
            _stroke_on(canvas, [[-15,15],[15,15]], c, s, color, width)
            _stroke_on(canvas, [[-9,12],[9,12]], c, s, color, fine)
        "bell":
            _stroke_on(canvas, [[-3,-12],[-3,-15],[3,-15],[3,-12]], c, s, color, fine)
            _stroke_on(canvas, [[-13,9],[-9,3],[-8,-8],[-4,-12],[4,-12],[8,-8],[9,3],[13,9],[-13,9]], c, s, color, width)
            _stroke_on(canvas, [[-9,5],[9,5]], c, s, color, fine)
            _stroke_on(canvas, [[0,9],[0,13]], c, s, color, fine)
            canvas.draw_circle(c + Vector2(0.0, 13.5) * s, maxf(1.0, 2.2 * s), color)
        "forge":
            _stroke_on(canvas, [[-15,-3],[14,-3],[8,2],[5,9],[11,13],[-11,13],[-5,9],[-7,2],[-15,-3]], c, s, color, width)
            _stroke_on(canvas, [[-10,-3],[-14,-6],[-8,-3]], c, s, color, fine)
            _stroke_on(canvas, [[0,-7],[4,-15]], c, s, color, width)
            _stroke_on(canvas, [[-5,-10],[-2,-14]], c, s, color, fine)
        "book", "map":
            _stroke_on(canvas, [[-14,-11],[-2,-8],[0,-5],[2,-8],[14,-11],[14,10],[2,13],[0,10],[-2,13],[-14,10],[-14,-11]], c, s, color, width)
            _stroke_on(canvas, [[0,-5],[0,10]], c, s, color, fine)
            if kind == "map":
                _stroke_on(canvas, [[-10,3],[-5,-2],[4,4],[10,-2]], c, s, color, fine)
                canvas.draw_circle(c + Vector2(10.0, -2.0) * s, maxf(1.0, 1.8 * s), color)
            else:
                _stroke_on(canvas, [[-10,-4],[-4,-2]], c, s, color, fine)
                _stroke_on(canvas, [[4,-2],[10,-4]], c, s, color, fine)
                _stroke_on(canvas, [[-10,3],[-4,5]], c, s, color, fine)
        "leaf":
            _stroke_on(canvas, [[-13,13],[-12,-2],[-5,-11],[13,-13],[11,5],[2,12],[-12,12],[9,-9]], c, s, color, width)
            _stroke_on(canvas, [[-4,4],[-6,-3]], c, s, color, fine)
            _stroke_on(canvas, [[1,-1],[7,-1]], c, s, color, fine)
        "crystal":
            _stroke_on(canvas, [[0,-15],[12,-3],[8,13],[-8,13],[-12,-3],[0,-15],[0,13]], c, s, color, width)
            _stroke_on(canvas, [[-12,-3],[0,2],[12,-3]], c, s, color, fine)
            _stroke_on(canvas, [[-6,-9],[0,-4],[6,-9]], c, s, color, fine)
        "crown":
            _stroke_on(canvas, [[-13,12],[-15,-9],[-6,0],[0,-15],[6,0],[15,-9],[13,12],[-13,12]], c, s, color, width)
            _stroke_on(canvas, [[-12,7],[12,7]], c, s, color, fine)
            canvas.draw_circle(c + Vector2(0.0, -3.5) * s, maxf(1.0, 2.0 * s), color)
        "lock":
            _stroke_on(canvas, [[-10,0],[-10,13],[10,13],[10,0],[-10,0],[-7,0],[-7,-9],[0,-13],[7,-9],[7,0]], c, s, color, width)
            _stroke_on(canvas, [[0,4],[0,9]], c, s, color, fine)
        "ability":
            _stroke_on(canvas, [[0,-14],[11,0],[0,14],[-11,0],[0,-14]], c, s, color, width)
            _stroke_on(canvas, [[0,-7],[0,7]], c, s, color, fine)
            _stroke_on(canvas, [[-5,0],[5,0]], c, s, color, fine)
        "lever":
            _stroke_on(canvas, [[-12,13],[12,13],[5,7],[-5,7],[-12,13]], c, s, color, width)
            _stroke_on(canvas, [[0,7],[9,-12]], c, s, color, width)
            canvas.draw_circle(c + Vector2(9.0, -12.0) * s, maxf(1.0, 2.0 * s), color)
        "shop":
            _stroke_on(canvas, [[-12,-5],[-10,13],[10,13],[12,-5],[-12,-5],[-6,-5],[-6,-12],[6,-12],[6,-5]], c, s, color, width)
            _stroke_on(canvas, [[-6,4],[6,4]], c, s, color, fine)
        "talk":
            _stroke_on(canvas, [[-14,-11],[14,-11],[14,7],[0,7],[-8,14],[-8,7],[-14,7],[-14,-11]], c, s, color, width)
            _stroke_on(canvas, [[-8,-3],[8,-3]], c, s, color, fine)
        _:
            _stroke_on(canvas, [[-11,13],[-11,-4],[0,-14],[11,-4],[11,13]], c, s, color, width)
            _stroke_on(canvas, [[-14,13],[14,13]], c, s, color, fine)
            _stroke_on(canvas, [[0,-14],[0,-8]], c, s, color, fine)
