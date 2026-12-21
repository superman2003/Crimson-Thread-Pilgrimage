extends Node2D
## A shared landmark at the two mouths of the first physical passage.
## The existing Wayfinding sign owns the key, arrow and route state.
const ART := preload("res://scripts/world_secret_seal_art.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const PIPE := "res://assets/sprites/flat_maps/rain_foundry/decor_atlas.png"
const IRON := "res://assets/sprites/world/landmarks/ch02_foundry_service_rig.png"
const BOUNDS := Rect2(-50, -318, 100, 360)
const WATER := Color("86e5dc")
const HIGHLIGHT := Color("cafff3")
const DROPS := [-16.0, 4.0, 21.0]
var pipe: Texture2D
var iron: Texture2D
var clock := MOTION.new()

func _ready() -> void:
    name = "BellDrainpipe"
    z_index = -4
    pipe = ART.load_texture(PIPE)
    iron = ART.load_texture(IRON)
    if pipe == null or pipe.get_size() != Vector2(1254, 1254):
        visible = false
        set_process(false)

func _process(delta: float) -> void:
    if clock.step(self, delta, [BOUNDS]):
        queue_redraw()

func _draw() -> void:
    if pipe == null:
        return
    # A vertical, leaking cast-iron riser. The standing lane stays open below.
    draw_texture_rect_region(pipe, Rect2(-30, -307, 60, 260), Rect2(628, 12, 150, 648))
    if iron != null and iron.get_size() == Vector2(512, 384):
        draw_texture_rect_region(iron, Rect2(-49, -318, 98, 51), Rect2(354, 154, 146, 76))
    # Four inset slats and thin concentric ripples mark the drain at foot level.
    draw_rect(Rect2(-33, 36, 66, 5), Color("0d1e21"))
    draw_line(Vector2(-33, 36), Vector2(33, 36), Color("598688"), 1.5)
    for offset in [-24, -8, 8, 24]:
        draw_line(Vector2(offset - 2, 36), Vector2(offset + 2, 40), Color("84988f"), 2.0)
    for i in DROPS.size():
        var t := fmod(clock.elapsed * 0.77 + i / 3.0, 1.0)
        var x: float = DROPS[i]
        if t < 0.72:
            var tip := Vector2(x, lerpf(-54, 36, pow(t / 0.72, 2)))
            draw_line(tip - Vector2(0, 3 + 11 * t), tip, Color(WATER, 0.65), 1.5)
            draw_circle(tip, 1.3, HIGHLIGHT)
        else:
            var spread := (t - 0.72) / 0.28
            draw_set_transform(Vector2(x, 35), 0, Vector2(1, 0.23))
            draw_arc(Vector2.ZERO, 3 + 10 * spread, 0, TAU, 16, Color(WATER, 1.0 - spread))
            draw_set_transform(Vector2.ZERO)
