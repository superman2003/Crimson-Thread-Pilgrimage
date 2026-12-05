extends Node2D
## Call from either landing with F; travel on a physical moving basket.

var scene: Node2D
var x := 0.0
var top_y := 0.0
var bottom_y := 0.0
var speed := 300.0
var target_y := 0.0
var basket: AnimatableBody2D
var moving := false
var obstructed := false
var last_request_text := ""
var prompt: Label
var landing_prompts: Array[Label]=[]
const PROMPTS=preload("res://scripts/input_prompt_bindings.gd")
const LEVEL_INTERACTION := preload("res://scripts/level_interaction.gd")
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

func configure(data: Dictionary, owner_scene: Node2D) -> void:
    name = String(data.id)
    scene = owner_scene
    x=float(data.x); top_y=float(data.top_y); bottom_y=float(data.bottom_y)
    speed=float(data.get("speed",300))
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
    var floor_panel:=Polygon2D.new()
    floor_panel.polygon=PackedVector2Array([Vector2(-66,0),Vector2(66,0),Vector2(66,22),Vector2(-66,22)])
    floor_panel.color=Color("667968")
    basket.add_child(floor_panel)
    var rim:=Line2D.new()
    rim.points=PackedVector2Array([Vector2(-61,-62),Vector2(-61,0),Vector2(61,0),Vector2(61,-62)])
    rim.width=5;rim.default_color=Color("9ba47e")
    basket.add_child(rim)
    add_child(basket)
    var typeface := _global_font()
    prompt=Label.new()
    if typeface != null:
        prompt.add_theme_font_override("font",typeface)
    prompt.add_theme_font_size_override("font_size",15)
    prompt.position=Vector2(-48,-100)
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

func _draw() -> void:
    draw_line(Vector2(x-50,top_y-110),Vector2(x-50,bottom_y+25),Color(.22,.30,.29),3)
    draw_line(Vector2(x+50,top_y-110),Vector2(x+50,bottom_y+25),Color(.22,.30,.29),3)
    for y in [top_y,bottom_y]:
        draw_circle(Vector2(x+95,y-45),12,Color("a1b288"))
        draw_line(Vector2(x+95,y-62),Vector2(x+95,y-28),Color("dce4c5"),3)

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
    var state := [key, moving, obstructed, paused, eta_tenths, at_top, going_up, vis_top, vis_bot, suppressed]
    if state == _last_prompt_state:
        return
    _last_prompt_state = state
    var direction := "上行" if going_up else "下行"
    var status := "%s · 约%.1f秒" % [direction, travel_seconds()] if moving else "通道受阻，清空笼顶后重试" if obstructed else "上层" if at_top else "下层"
    if moving and paused:
        status = "暂停 · 关闭界面后继续"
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
        var blocked:=player.test_move(player.global_transform,motion)
        if not already_excepted:player.remove_collision_exception_with(basket)
        if blocked:
            moving=false;recall_trip=false;obstructed=true
            last_request_text="升降笼通道受阻；清空笼顶或离开笼沿后重试。"
            _play_lift_sfx("ui_menu_cancel",-7.0)
            _refresh_prompts(true);return
    basket.position.y=next
    if riding:player.global_position+=motion
    if is_equal_approx(next,target_y):
        moving=false;recall_trip=false
        _play_lift_sfx("lever_latch",-8.0)
    _refresh_prompts(true)

func request(from: Vector2) -> bool:
    if not is_instance_valid(basket) or not from.is_finite() or _paused_for_context():return false
    var on_basket:=absf(from.x-x)<100 and absf(from.y-basket.position.y)<110
    var at_landing:=absf(from.x-x)<160 and (absf(from.y-top_y)<120 or absf(from.y-bottom_y)<120)
    if not on_basket and not at_landing:return false
    if moving:
        last_request_text="升降笼正在%s，约%.1f秒后抵达；不会因重复呼叫突然折返。" % ["上行" if is_equal_approx(target_y,top_y) else "下行",travel_seconds()]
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
