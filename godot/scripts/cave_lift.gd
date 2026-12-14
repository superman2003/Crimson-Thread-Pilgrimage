extends Node2D
## Call from either landing with F; travel on a physical moving basket.

var scene: Node2D
var x := 0.0
var top_y := 0.0
var bottom_y := 0.0
var speed := 300.0
# Optional boarding guidance for a shaft with a solid overhang on its left.
var left_boarding_reach := INF
var target_y := 0.0
var basket: AnimatableBody2D
var moving := false
var obstructed := false
var last_request_text := ""
var prompt: Label
var landing_prompts: Array[Label]=[]
const PROMPTS=preload("res://scripts/input_prompt_bindings.gd")
const LEVEL_INTERACTION := preload("res://scripts/level_interaction.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
static var _cached_global_font: Font = null

static func _global_font() -> Font:
    if _cached_global_font == null:
        _cached_global_font = load("res://assets/fonts/GlobalTypeface.otf") as Font
    return _cached_global_font
const RIDER_HALF_WIDTH := 82.0
const EMPTY_RECALL_SPEED_SCALE := 1.6
const KEY_CACHE_REFRESH_MSEC := 250
var recall_trip := false
var _cached_interact_key := ""
var _cached_controller_device := -2
var _cached_key_check_msec := -1000
var _last_prompt_state: Array = []
var theme_id := "moss_cavern"
var cab_art: Node2D

const LIFT_PALETTES := {
    "moss_cavern": {
        "dark": Color(0.07, 0.11, 0.09, 0.96),
        "frame": Color(0.20, 0.27, 0.22, 0.95),
        "metal": Color(0.42, 0.40, 0.26, 0.94),
        "trim": Color(0.64, 0.60, 0.39, 0.92),
        "cable": Color(0.35, 0.36, 0.27, 0.88),
        "lamp": Color(0.95, 0.80, 0.44, 0.86),
    },
    "rain_foundry": {
        "dark": Color(0.06, 0.10, 0.13, 0.96),
        "frame": Color(0.18, 0.28, 0.31, 0.95),
        "metal": Color(0.34, 0.48, 0.51, 0.94),
        "trim": Color(0.68, 0.52, 0.35, 0.92),
        "cable": Color(0.32, 0.44, 0.47, 0.88),
        "lamp": Color(0.76, 0.94, 0.92, 0.86),
    },
    "salt_archive": {
        "dark": Color(0.12, 0.10, 0.15, 0.96),
        "frame": Color(0.36, 0.33, 0.32, 0.95),
        "metal": Color(0.62, 0.56, 0.44, 0.94),
        "trim": Color(0.84, 0.76, 0.56, 0.92),
        "cable": Color(0.66, 0.58, 0.40, 0.88),
        "lamp": Color(0.98, 0.90, 0.68, 0.86),
    },
    "string_greenhouse": {
        "dark": Color(0.07, 0.12, 0.09, 0.96),
        "frame": Color(0.22, 0.25, 0.17, 0.95),
        "metal": Color(0.36, 0.48, 0.32, 0.94),
        "trim": Color(0.62, 0.74, 0.45, 0.92),
        "cable": Color(0.35, 0.45, 0.27, 0.88),
        "lamp": Color(0.90, 0.96, 0.62, 0.86),
    },
    "obsidian_pilgrim": {
        "dark": Color(0.07, 0.06, 0.10, 0.96),
        "frame": Color(0.19, 0.17, 0.24, 0.95),
        "metal": Color(0.34, 0.30, 0.39, 0.94),
        "trim": Color(0.78, 0.46, 0.28, 0.92),
        "cable": Color(0.29, 0.26, 0.34, 0.90),
        "lamp": Color(0.98, 0.62, 0.30, 0.88),
    },
    "silent_crown": {
        "dark": Color(0.08, 0.10, 0.15, 0.96),
        "frame": Color(0.28, 0.31, 0.40, 0.95),
        "metal": Color(0.60, 0.64, 0.74, 0.94),
        "trim": Color(0.84, 0.36, 0.44, 0.92),
        "cable": Color(0.68, 0.65, 0.58, 0.88),
        "lamp": Color(0.92, 0.94, 1.00, 0.88),
    },
}


## Six-biome architectural elevator cab mounted on MovingBasket while keeping
## the exact 132x22 physical deck collision box at [(-66,0) .. (66,22)].
class LiftCabArt extends Node2D:
    var cab_theme_id := "moss_cavern"
    var pal: Dictionary = {
        "dark": Color(0.07, 0.11, 0.09, 0.96),
        "frame": Color(0.20, 0.27, 0.22, 0.95),
        "metal": Color(0.42, 0.40, 0.26, 0.94),
        "trim": Color(0.64, 0.60, 0.39, 0.92),
        "cable": Color(0.35, 0.36, 0.27, 0.88),
        "lamp": Color(0.95, 0.80, 0.44, 0.86),
    }

    func _init() -> void:
        set_process(false)
        set_physics_process(false)

    func configure(palette_data: Dictionary, theme_value: String = "moss_cavern") -> void:
        pal = palette_data
        cab_theme_id = theme_value
        queue_redraw()

    func _draw() -> void:
        var dark: Color = pal.dark
        var frame: Color = pal.frame
        var metal: Color = pal.metal
        var trim: Color = pal.trim
        var lamp: Color = pal.lamp

        # 1. Overhead suspension crown yoke & twin cable clevis rings (y = -74 .. -54)
        draw_line(Vector2(-46.0, -68.0), Vector2(46.0, -68.0), dark, 6.5, true)
        draw_line(Vector2(-44.0, -69.5), Vector2(44.0, -69.5), trim, 1.8, true)
        var crown_arch := PackedVector2Array([
            Vector2(-60.0, -54.0),
            Vector2(-44.0, -68.0),
            Vector2(0.0, -74.0),
            Vector2(44.0, -68.0),
            Vector2(60.0, -54.0),
        ])
        draw_polyline(crown_arch, dark, 5.5, true)
        draw_polyline(crown_arch, metal, 2.6, true)
        for hx: float in [-42.0, 42.0]:
            draw_circle(Vector2(hx, -71.0), 4.8, dark)
            draw_arc(Vector2(hx, -71.0), 4.2, 0.0, TAU, 14, trim, 1.8, true)

        # Small warm cab lantern suspended under crown center
        draw_line(Vector2(0.0, -72.0), Vector2(0.0, -63.0), dark, 2.0, true)
        draw_circle(Vector2(0.0, -58.0), 9.5, Color(lamp.r, lamp.g, lamp.b, 0.20))
        draw_colored_polygon(PackedVector2Array([
            Vector2(-4.5, -62.0), Vector2(4.5, -62.0),
            Vector2(3.2, -54.0), Vector2(-3.2, -54.0),
        ]), dark)
        draw_circle(Vector2(0.0, -58.0), 2.8, lamp)

        # 2. Side corner stanchions & low open-entry ornate balustrades (free side entry!)
        for side: float in [-1.0, 1.0]:
            var post_x := side * 60.0
            draw_line(Vector2(post_x, -56.0), Vector2(post_x, 0.0), dark, 5.2, true)
            draw_line(Vector2(post_x - side * 0.8, -55.0), Vector2(post_x - side * 0.8, 0.0), metal, 2.2, true)
            # Waist-high carved/wrought side guard rail with open center doorway
            var inner_x := side * 32.0
            draw_line(Vector2(post_x, -26.0), Vector2(inner_x, -26.0), dark, 4.2, true)
            draw_line(Vector2(post_x, -27.0), Vector2(inner_x, -27.0), trim, 1.6, true)
            draw_line(Vector2(inner_x, -26.0), Vector2(inner_x, 0.0), dark, 3.6, true)
            # Filigree balusters inside side panel
            for b_i in 2:
                var bx := lerpf(inner_x, post_x, 0.34 + float(b_i) * 0.34)
                draw_line(Vector2(bx, -25.0), Vector2(bx, 0.0), metal, 1.8, true)
                draw_circle(Vector2(bx, -13.0), 2.0, trim)
            # Upper corner knee gusset
            draw_line(Vector2(post_x, -42.0), Vector2(side * 46.0, -66.0), metal, 2.2, true)

        # 3. Structural 132x22 physical deck fascia [(-66, 0) .. (66, 22)] + docking buffers
        draw_rect(Rect2(-66.0, 0.0, 132.0, 22.0), dark)
        draw_rect(Rect2(-64.0, 2.0, 128.0, 17.5), frame)
        # Top walkable tread plate
        draw_line(Vector2(-66.0, 1.2), Vector2(66.0, 1.2), trim, 2.6, true)
        draw_line(Vector2(-65.0, 20.8), Vector2(65.0, 20.8), metal.darkened(0.18), 2.2, true)
        # Deck truss divisions & rivets
        for dx: float in [-44.0, -22.0, 0.0, 22.0, 44.0]:
            draw_line(Vector2(dx, 3.0), Vector2(dx, 19.0), dark, 2.0, true)
            draw_circle(Vector2(dx + 11.0 if dx < 44.0 else -55.0, 11.0), 1.8, trim)
        # Underside spring buffer shoes at y = 22..27 (pure visual below collider)
        for shoe_x: float in [-48.0, 48.0]:
            draw_rect(Rect2(shoe_x - 8.0, 21.5, 16.0, 4.5), dark)
            draw_line(Vector2(shoe_x - 6.0, 25.5), Vector2(shoe_x + 6.0, 25.5), metal, 1.8, true)
        INK_ART.draw_lift_cab_ink_details(self, cab_theme_id, pal)


func configure(data: Dictionary, owner_scene: Node2D) -> void:
    name = String(data.id)
    scene = owner_scene
    if is_instance_valid(owner_scene) and owner_scene.has_method("_art_theme_id"):
        theme_id = String(owner_scene._art_theme_id())
    else:
        theme_id = "moss_cavern"
    x=float(data.x); top_y=float(data.top_y); bottom_y=float(data.bottom_y)
    speed=float(data.get("speed",300))
    left_boarding_reach = float(data.get("left_boarding_reach", INF))
    target_y=bottom_y
    basket=AnimatableBody2D.new()
    basket.name="MovingBasket"
    basket.collision_layer=1
    basket.collision_mask=0
    basket.sync_to_physics=false
    basket.position=Vector2(x,bottom_y)
    var collision:=CollisionShape2D.new()
    var shape:=RectangleShape2D.new()
    shape.size=Vector2(132,22)
    collision.position=Vector2(0,11)
    collision.shape=shape
    basket.add_child(collision)
    cab_art = LiftCabArt.new()
    cab_art.name = "LiftCabArt"
    cab_art.configure(LIFT_PALETTES.get(theme_id, LIFT_PALETTES["moss_cavern"]), theme_id)
    basket.add_child(cab_art)
    add_child(basket)
    var typeface := _global_font()
    prompt=Label.new()
    if typeface != null:
        prompt.add_theme_font_override("font",typeface)
    prompt.add_theme_font_size_override("font_size",15)
    prompt.position=Vector2(-48,-100)
    prompt.z_index = 4
    basket.add_child(prompt)
    for y in [top_y,bottom_y]:
        var label:=Label.new()
        if typeface != null:
            label.add_theme_font_override("font",typeface)
        label.add_theme_font_size_override("font_size",15)
        label.position=Vector2(x+110,y-95);label.custom_minimum_size=Vector2(260,60)
        add_child(label);landing_prompts.append(label)
    _refresh_prompts()
    queue_redraw()


func counterweight_y() -> float:
    var span := maxf(1.0, bottom_y - top_y)
    var cab_y := basket.position.y if is_instance_valid(basket) else bottom_y
    var progress := clampf((bottom_y - cab_y) / span, 0.0, 1.0)
    return lerpf(top_y - 24.0, bottom_y - 36.0, progress)


func _draw() -> void:
    var pal: Dictionary = LIFT_PALETTES.get(theme_id, LIFT_PALETTES["moss_cavern"])
    var dark: Color = pal.dark
    var frame: Color = pal.frame
    var metal: Color = pal.metal
    var trim: Color = pal.trim
    var cable: Color = pal.cable
    var lamp: Color = pal.lamp

    var head_y := top_y - 122.0
    var pit_y := bottom_y + 28.0
    var cab_y := basket.position.y if is_instance_valid(basket) else bottom_y
    var yoke_y := maxf(head_y + 18.0, cab_y - 71.0)

    # 1. Recessed twin shaft guide rails + periodic cross-ties
    var rail_back := Color(dark.r, dark.g, dark.b, 0.62)
    var rail_edge := Color(metal.r, metal.g, metal.b, 0.42)
    for rx: float in [x - 66.0, x + 66.0]:
        draw_line(Vector2(rx, head_y), Vector2(rx, pit_y), rail_back, 6.0, true)
        draw_line(Vector2(rx - 1.2, head_y), Vector2(rx - 1.2, pit_y), rail_edge, 1.5, true)
    var tie_y := head_y + 64.0
    while tie_y < pit_y - 36.0:
        draw_line(Vector2(x - 66.0, tie_y), Vector2(x - 54.0, tie_y), rail_back, 3.0, true)
        draw_line(Vector2(x + 54.0, tie_y), Vector2(x + 66.0, tie_y), rail_back, 3.0, true)
        tie_y += 160.0

    # 2. Overhead headframe girder & twin grooved pulley sheaves + counterweight sheave
    var cw_x := x + 76.0
    draw_rect(Rect2(x - 78.0, head_y - 10.0, 168.0, 14.0), dark)
    draw_rect(Rect2(x - 75.0, head_y - 8.0, 162.0, 9.5), frame)
    draw_line(Vector2(x - 78.0, head_y - 10.0), Vector2(x + 90.0, head_y - 10.0), trim, 2.0, true)

    var wheel_angle := cab_y * 0.045
    for sx: float in [x - 42.0, x + 42.0]:
        _draw_pulley_wheel(Vector2(sx, head_y + 4.0), 15.0, wheel_angle, dark, metal, trim)
    _draw_pulley_wheel(Vector2(cw_x, head_y + 4.0), 11.5, -wheel_angle * 1.25, dark, metal, trim)

    # 3. Taut twin hoist cables/chains from overhead sheaves to cab crown yoke
    for cx: float in [x - 42.0, x + 42.0]:
        draw_line(Vector2(cx, head_y + 6.0), Vector2(cx, yoke_y), dark, 4.0, true)
        draw_line(Vector2(cx - 0.6, head_y + 6.0), Vector2(cx - 0.6, yoke_y), cable, 1.8, true)
        var link_y := head_y + 18.0
        while link_y < yoke_y - 8.0:
            draw_line(Vector2(cx - 2.2, link_y), Vector2(cx + 2.2, link_y), trim, 1.3, true)
            link_y += 22.0

    # 4. Opposite-moving cast-iron / stone counterweight block along cw_x
    var cw_y := counterweight_y()
    draw_line(Vector2(cw_x, head_y + 6.0), Vector2(cw_x, cw_y - 22.0), dark, 3.0, true)
    draw_line(Vector2(cw_x, head_y + 6.0), Vector2(cw_x, cw_y - 22.0), cable, 1.4, true)
    draw_arc(Vector2(cw_x, cw_y - 20.0), 3.6, 0.0, TAU, 10, trim, 1.6, true)
    draw_rect(Rect2(cw_x - 9.5, cw_y - 17.0, 19.0, 34.0), dark)
    draw_rect(Rect2(cw_x - 7.5, cw_y - 15.0, 15.0, 30.0), frame)
    for band_off: float in [-8.0, 0.0, 8.0]:
        draw_line(Vector2(cw_x - 8.5, cw_y + band_off), Vector2(cw_x + 8.5, cw_y + band_off), metal, 2.0, true)
    draw_line(Vector2(cw_x - 6.5, cw_y - 14.0), Vector2(cw_x - 6.5, cw_y + 14.0), trim, 1.4, true)
    INK_ART.draw_lift_shaft_ink_details(self, theme_id, x, head_y, cw_x, cw_y, wheel_angle, pal)

    # 5. Bottom pit docking buffer plinth
    draw_rect(Rect2(x - 68.0, bottom_y + 22.0, 136.0, 7.0), dark)
    draw_line(Vector2(x - 66.0, bottom_y + 22.5), Vector2(x + 66.0, bottom_y + 22.5), metal, 2.0, true)
    for bx: float in [x - 48.0, x + 48.0]:
        draw_rect(Rect2(bx - 7.0, bottom_y + 17.0, 14.0, 6.0), frame)
        draw_line(Vector2(bx - 6.0, bottom_y + 17.5), Vector2(bx + 6.0, bottom_y + 17.5), trim, 1.8, true)

    # 6. Upper & lower station call-bell posts with docked indicator lamp
    for landing_y: float in [top_y, bottom_y]:
        var post_x := x + 95.0
        var docked := absf(cab_y - landing_y) < 4.0 and not moving
        draw_line(Vector2(post_x, landing_y - 68.0), Vector2(post_x, landing_y), dark, 5.0, true)
        draw_line(Vector2(post_x - 1.0, landing_y - 66.0), Vector2(post_x - 1.0, landing_y), metal, 2.0, true)
        draw_rect(Rect2(post_x - 8.0, landing_y - 5.0, 16.0, 5.5), dark)
        # Bracket arm + call bell / indicator housing
        draw_line(Vector2(post_x, landing_y - 60.0), Vector2(post_x - 13.0, landing_y - 60.0), dark, 3.6, true)
        var bell_c := Vector2(post_x - 12.0, landing_y - 47.0)
        if docked:
            draw_circle(bell_c, 13.0, Color(lamp.r, lamp.g, lamp.b, 0.22))
        draw_circle(bell_c, 8.5, dark)
        draw_arc(bell_c, 7.5, 0.0, TAU, 16, trim if docked else metal, 2.0, true)
        draw_circle(bell_c, 3.2, lamp if docked else trim.darkened(0.25))


func _draw_pulley_wheel(center: Vector2, radius: float, angle: float, dark: Color, metal: Color, trim: Color) -> void:
    draw_circle(center, radius + 1.8, dark)
    draw_arc(center, radius, 0.0, TAU, 24, metal, 3.4, true)
    draw_arc(center, radius - 2.0, 0.0, TAU, 20, trim, 1.2, true)
    for s_i in 4:
        var dir := Vector2.from_angle(angle + float(s_i) * PI * 0.5)
        draw_line(center - dir * (radius - 2.5), center + dir * (radius - 2.5), metal, 1.8, true)
    draw_circle(center, 3.6, dark)
    draw_circle(center, 2.0, trim)

func _active_speed() -> float:
    return speed * EMPTY_RECALL_SPEED_SCALE if (moving and recall_trip) else speed

func travel_seconds() -> float:
    var active := _active_speed()
    return absf(target_y-basket.position.y)/active if basket!=null and active>0 else 0.0

func _is_player_riding(player: CharacterBody2D, basket_y: float, step_y: float = 0.0) -> bool:
    if not is_instance_valid(player):
        return false
    var vertical_tolerance := maxf(8.0, absf(step_y) + 6.0)
    return absf(player.global_position.x - x) <= RIDER_HALF_WIDTH \
        and absf(player.global_position.y - basket_y) <= vertical_tolerance \
        and player.velocity.y >= 0.0

func is_player_riding(player: Node2D = null) -> bool:
    var rider: Node2D = player if player != null else (scene.player as Node2D if is_instance_valid(scene) else null)
    if not is_instance_valid(basket) or not (rider is CharacterBody2D):
        return false
    return _is_player_riding(rider as CharacterBody2D, basket.position.y)

func interaction_distance_sq(from: Vector2) -> float:
    if not is_instance_valid(basket) or not from.is_finite() or _paused_for_context():
        return INF
    var on_basket := absf(from.x - x) < 100.0 and absf(from.y - basket.position.y) < 110.0
    var at_landing := absf(from.x - x) < 160.0 and (absf(from.y - top_y) < 120.0 or absf(from.y - bottom_y) < 120.0)
    if not on_basket and not at_landing:
        return INF
    var best := INF
    if on_basket:
        best = from.distance_squared_to(Vector2(x, basket.position.y))
    if at_landing:
        best = minf(best, from.distance_squared_to(Vector2(x, top_y)))
        best = minf(best, from.distance_squared_to(Vector2(x, bottom_y)))
    return best

func _play_lift_sfx(audio_key: String, volume_db: float = -8.0) -> void:
    if is_instance_valid(scene) and scene.has_method("_play_sfx"):
        scene._play_sfx(audio_key, volume_db)

func _paused_for_context() -> bool:
    if not is_instance_valid(scene) or not is_instance_valid(scene.player):return true
    var overlay: Variant=scene.get("active_overlay")
    var loading: Variant=scene.get("world_loading")
    var hp: Variant=scene.player.get("hp")
    return (overlay is String and not overlay.is_empty()) or loading==true or (hp!=null and float(hp)<=0)

func _interact_key_label(allow_cache: bool) -> String:
    var now := Time.get_ticks_msec()
    var device: int = PROMPTS.controller_device
    if not allow_cache or _cached_interact_key.is_empty() or device != _cached_controller_device or now - _cached_key_check_msec >= KEY_CACHE_REFRESH_MSEC:
        _cached_interact_key = PROMPTS.action_label("interact")
        _cached_controller_device = device
        _cached_key_check_msec = now
    return _cached_interact_key

func _refresh_prompts(allow_key_cache: bool = false) -> void:
    if not is_instance_valid(prompt) or not is_instance_valid(scene) or not is_instance_valid(scene.player):return
    var key := _interact_key_label(allow_key_cache)
    var paused := _paused_for_context()
    var eta_tenths := int(round(travel_seconds() * 10.0)) if moving else -1
    var at_top := is_equal_approx(basket.position.y, top_y)
    var going_up := is_equal_approx(target_y, top_y)
    var player_pos: Vector2 = scene.player.global_position
    var vis_top := player_pos.distance_squared_to(Vector2(x, top_y)) < 230.0 * 230.0
    var vis_bot := player_pos.distance_squared_to(Vector2(x, bottom_y)) < 230.0 * 230.0
    var suppressed := not moving and scene.has_method("interaction_target") and LEVEL_INTERACTION.cached_interaction_target(scene) != null
    var recenter := not moving and _needs_recenter(player_pos)
    var state := [key, moving, obstructed, paused, eta_tenths, at_top, going_up, vis_top, vis_bot, suppressed, recenter]
    if state == _last_prompt_state:
        return
    _last_prompt_state = state
    var direction := "上行" if going_up else "下行"
    var status := "%s · 约%.1f秒" % [direction, travel_seconds()] if moving else "通道受阻，清空笼顶后重试" if obstructed else "上层" if at_top else "下层"
    if recenter:
        status = "向右站到笼中心"
    if moving and paused:
        status = "暂停 · 关闭界面后继续"
    elif obstructed and not going_up:
        status = "下行受阻，移到笼中央再试"
    var next_prompt := status if moving else key + " · 升降笼 · " + status
    prompt.visible = moving or not suppressed
    if prompt.text != next_prompt:
        prompt.text = next_prompt
    var landing_text := ("升降笼 · " + status) if moving else key + " · 呼叫升降笼\n" + status
    for index in landing_prompts.size():
        var label := landing_prompts[index]
        var next_visible := (vis_top if index == 0 else vis_bot) and (moving or not suppressed)
        if label.visible != next_visible:
            label.visible = next_visible
        if label.text != landing_text:
            label.text = landing_text

func _physics_process(delta: float) -> void:
    if not is_instance_valid(basket) or not is_instance_valid(scene) or not is_instance_valid(scene.player):return
    _refresh_prompts(true)
    if not moving or _paused_for_context() or not is_finite(delta) or delta<=0:return
    var player: CharacterBody2D=scene.player
    var previous:=basket.position.y
    var probe_step:=_active_speed()*delta
    # Test the actual rider body against terrain before carrying it. Ignore only
    # this basket during the sweep; it must remain physical ground afterwards.
    var riding:=_is_player_riding(player,previous,probe_step)
    if riding and recall_trip:
        recall_trip=false
    var next:=move_toward(previous,target_y,_active_speed()*delta)
    var motion:=Vector2(0,next-previous)
    if riding:
        var already_excepted:=basket in player.get_collision_exceptions()
        if not already_excepted:player.add_collision_exception_with(basket)
        # If a rider walks left during ascent, stop short enough of the
        # overhang that the rider can still step back into the open lane.
        var probe := motion
        if motion.y < 0.0 and _needs_recenter(player.global_position):
            probe.y -= 14.0
        var blocked:=player.test_move(player.global_transform,probe)
        if not already_excepted:player.remove_collision_exception_with(basket)
        if blocked:
            moving=false;recall_trip=false;obstructed=true
            last_request_text="下行受阻，移到笼中央再试" if motion.y > 0.0 else "升降笼通道受阻；清空笼顶或离开笼沿后重试。"
            _play_lift_sfx("ui_menu_cancel",-7.0)
            _refresh_prompts(true);return
    basket.position.y=next
    if riding:player.global_position+=motion
    if not is_equal_approx(next,previous):
        queue_redraw()
    if is_equal_approx(next,target_y):
        moving=false;recall_trip=false
        _play_lift_sfx("lever_latch",-8.0)
        queue_redraw()
    _refresh_prompts(true)

func _needs_recenter(from: Vector2) -> bool:
    return from.x < x - left_boarding_reach and absf(from.x - x) < 100.0 \
        and absf(from.y - basket.position.y) < 110.0

func request(from: Vector2) -> bool:
    if not is_instance_valid(basket) or not from.is_finite() or _paused_for_context():return false
    var on_basket:=absf(from.x-x)<100 and absf(from.y-basket.position.y)<110
    var at_landing:=absf(from.x-x)<160 and (absf(from.y-top_y)<120 or absf(from.y-bottom_y)<120)
    if not on_basket and not at_landing:return false
    if moving:
        last_request_text="升降笼正在%s，约%.1f秒后抵达；不会因重复呼叫突然折返。" % ["上行" if is_equal_approx(target_y,top_y) else "下行",travel_seconds()]
        return true
    if on_basket and _needs_recenter(from):
        last_request_text = "向右站到笼中心，再启动升降笼。"
        _refresh_prompts()
        return true
    if on_basket:
        if is_equal_approx(basket.position.y,bottom_y):target_y=top_y
        elif is_equal_approx(basket.position.y,top_y):target_y=bottom_y
        # A mid-shaft obstruction keeps its requested destination on retry.
    else:target_y=top_y if absf(from.y-top_y)<absf(from.y-bottom_y) else bottom_y
    moving=not is_equal_approx(target_y,basket.position.y);obstructed=false
    var rider_on_board := is_instance_valid(scene) and scene.player is CharacterBody2D and _is_player_riding(scene.player, basket.position.y)
    recall_trip = moving and not on_basket and not rider_on_board
    if moving:
        _play_lift_sfx("lever",-8.0)
        _play_lift_sfx("lever_latch",-10.0)
    last_request_text="升降笼%s，约%.1f秒后抵达。可在途中跳离。" % ["上行" if is_equal_approx(target_y,top_y) else "下行",travel_seconds()] if moving else "升降笼已在这一层，进入笼内可前往另一层。"
    _refresh_prompts()
    return true
