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
const MECH_ART := preload("res://scripts/world_mechanism_art.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const CROWN_PULLEY_RADIUS := 18.0
const SIDE_PULLEY_RADIUS := 15.0
const COUNTERWEIGHT_PULLEY_RADIUS := 11.5
const BOTTOM_TENSION_RADIUS := 11.0
const DOCK_GLEAM_DURATION := 0.22
const CAB_ART_SCALE := Vector2(0.80, 0.80)
const CAB_ART_ANCHOR := Vector2(0.0, 24.0)
const LANTERN_ART_PIVOT := Vector2(0.0, -82.0)
const LANTERN_ART_SCALE := Vector2(0.28, 0.28)
const SHEAVE_ART_SCALE := Vector2(0.36, 0.36)
const SHEAVE_WHEEL_CENTER_OFFSET := Vector2(0.0, -18.0)
const COUNTERWEIGHT_ART_SCALE := Vector2(0.28, 0.28)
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
var _used_hand_drawn_shaft := false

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
    var lantern_angle := 0.0
    var lantern_velocity := 0.0
    var lantern_phase := 0.0
    var lantern_glow_boost := 0.0
    var is_moving := false
    var dock_gleam_timer := 0.0
    var dock_dust_enabled := true
    var _used_hand_drawn_cab := false
    var _used_hand_drawn_lantern := false

    func _init() -> void:
        set_process(false)
        set_physics_process(false)

    func cab_biome_index() -> int:
        return MECH_ART.biome_index(cab_theme_id)

    func lantern_frame_index() -> int:
        return 1 if (is_moving or lantern_glow_boost > 0.25) else 0

    func configure(palette_data: Dictionary, theme_value: String = "moss_cavern") -> void:
        pal = palette_data
        cab_theme_id = theme_value
        queue_redraw()

    func trigger_dock_gleam() -> void:
        dock_gleam_timer = DOCK_GLEAM_DURATION
        dock_dust_enabled = DECORATIVE_MOTION.enabled
        is_moving = false
        if DECORATIVE_MOTION.enabled:
            lantern_velocity += -0.65 if lantern_angle >= 0.0 else 0.65
        else:
            lantern_angle = 0.0
            lantern_velocity = 0.0
            lantern_glow_boost = 0.0
        queue_redraw()

    func settle_for_reduced_motion() -> void:
        if DECORATIVE_MOTION.enabled:
            return
        var changed := (not is_zero_approx(lantern_angle)) or (not is_zero_approx(lantern_velocity)) or dock_dust_enabled
        lantern_angle = 0.0
        lantern_velocity = 0.0
        dock_dust_enabled = false
        if changed:
            queue_redraw()

    func step_motion(delta: float, moving_now: bool, move_dir: float, recall_now: bool) -> bool:
        if not is_finite(delta) or delta <= 0.0:
            return false
        var dt := minf(delta, 0.1)
        var changed := is_moving != moving_now
        is_moving = moving_now
        if dock_gleam_timer > 0.0:
            dock_gleam_timer = maxf(0.0, dock_gleam_timer - dt)
            changed = true
        if not DECORATIVE_MOTION.enabled:
            if not is_zero_approx(lantern_angle) or not is_zero_approx(lantern_velocity) or dock_dust_enabled:
                changed = true
            lantern_angle = 0.0
            lantern_velocity = 0.0
            dock_dust_enabled = false
            var steady_glow := 0.65 if moving_now else 0.0
            if not is_equal_approx(lantern_glow_boost, steady_glow):
                lantern_glow_boost = steady_glow
                changed = true
        else:
            var target_glow := 1.0 if moving_now else 0.0
            var next_glow := move_toward(lantern_glow_boost, target_glow, dt * (3.6 if moving_now else 2.8))
            if not is_equal_approx(next_glow, lantern_glow_boost):
                lantern_glow_boost = next_glow
                changed = true
            if moving_now:
                lantern_phase += dt * (4.8 if recall_now else 3.6)
                var target_angle := sin(lantern_phase) * 0.19 + clampf(move_dir, -1.0, 1.0) * 0.045
                var accel := (target_angle - lantern_angle) * 28.0 - lantern_velocity * 6.8
                lantern_velocity += accel * dt
                lantern_angle = clampf(lantern_angle + lantern_velocity * dt, -0.34, 0.34)
                changed = true
            elif absf(lantern_angle) > 0.002 or absf(lantern_velocity) > 0.004:
                var accel := -lantern_angle * 42.0 - lantern_velocity * 9.0
                lantern_velocity += accel * dt
                lantern_angle = clampf(lantern_angle + lantern_velocity * dt, -0.34, 0.34)
                if absf(lantern_angle) < 0.002 and absf(lantern_velocity) < 0.004:
                    lantern_angle = 0.0
                    lantern_velocity = 0.0
                changed = true
            else:
                lantern_angle = 0.0
                lantern_velocity = 0.0
        if changed:
            queue_redraw()
        return changed

    func _draw() -> void:
        var dark: Color = pal.dark
        var frame: Color = pal.frame
        var metal: Color = pal.metal
        var trim: Color = pal.trim
        var lamp: Color = pal.lamp

        if MECH_ART.draw_slice(self, "A-001", cab_biome_index(), CAB_ART_ANCHOR, CAB_ART_SCALE):
            _used_hand_drawn_cab = true
            INK_ART._record_pass("lift_cab", INK_ART.canonical_biome(cab_theme_id))
        else:
            _used_hand_drawn_cab = false
            _draw_procedural_cab(dark, frame, metal, trim, lamp)
        _draw_swaying_transit_lantern(dark, metal, trim, lamp)
        _draw_dock_latch_gleam(trim, lamp)

    func _draw_procedural_cab(dark: Color, frame: Color, metal: Color, trim: Color, lamp: Color) -> void:
        # 1. Overhead suspension crown yoke & twin cable clevis rings (y = -74 .. -54)
        draw_line(Vector2(-46.0, -68.0), Vector2(46.0, -68.0), dark, 6.5, false)
        draw_line(Vector2(-44.0, -69.5), Vector2(44.0, -69.5), trim, 1.8, false)
        var crown_arch := PackedVector2Array([
            Vector2(-60.0, -54.0),
            Vector2(-44.0, -68.0),
            Vector2(0.0, -74.0),
            Vector2(44.0, -68.0),
            Vector2(60.0, -54.0),
        ])
        draw_polyline(crown_arch, dark, 5.5, false)
        draw_polyline(crown_arch, metal, 2.6, false)
        for hx: float in [-42.0, 42.0]:
            draw_circle(Vector2(hx, -71.0), 4.8, dark)
            draw_arc(Vector2(hx, -71.0), 4.2, 0.0, TAU, 14, trim, 1.8, false)

        # Crown canopy housing glow base under crown center
        draw_line(Vector2(0.0, -72.0), Vector2(0.0, -63.0), dark, 2.0, false)
        var canopy_glow_r := lerpf(9.5, 13.5, lantern_glow_boost)
        var canopy_glow_a := lerpf(0.18, 0.30, lantern_glow_boost)
        draw_circle(Vector2(0.0, -58.0), canopy_glow_r, Color(lamp.r, lamp.g, lamp.b, canopy_glow_a))
        draw_colored_polygon(PackedVector2Array([
            Vector2(-4.5, -62.0), Vector2(4.5, -62.0),
            Vector2(3.2, -54.0), Vector2(-3.2, -54.0),
        ]), dark)
        draw_circle(Vector2(0.0, -58.0), 2.8, lamp)

        # 2. Side corner stanchions & low open-entry ornate balustrades (free side entry!)
        for side: float in [-1.0, 1.0]:
            var post_x := side * 60.0
            draw_line(Vector2(post_x, -56.0), Vector2(post_x, 0.0), dark, 5.2, false)
            draw_line(Vector2(post_x - side * 0.8, -55.0), Vector2(post_x - side * 0.8, 0.0), metal, 2.2, false)
            # Waist-high carved/wrought side guard rail with open center doorway
            var inner_x := side * 32.0
            draw_line(Vector2(post_x, -26.0), Vector2(inner_x, -26.0), dark, 4.2, false)
            draw_line(Vector2(post_x, -27.0), Vector2(inner_x, -27.0), trim, 1.6, false)
            draw_line(Vector2(inner_x, -26.0), Vector2(inner_x, 0.0), dark, 3.6, false)
            # Filigree balusters inside side panel
            for b_i in 2:
                var bx := lerpf(inner_x, post_x, 0.34 + float(b_i) * 0.34)
                draw_line(Vector2(bx, -25.0), Vector2(bx, 0.0), metal, 1.8, false)
                draw_circle(Vector2(bx, -13.0), 2.0, trim)
            # Upper corner knee gusset
            draw_line(Vector2(post_x, -42.0), Vector2(side * 46.0, -66.0), metal, 2.2, false)

        # 3. Structural 132x22 physical deck fascia [(-66, 0) .. (66, 22)] + docking buffers
        draw_rect(Rect2(-66.0, 0.0, 132.0, 22.0), dark)
        draw_rect(Rect2(-64.0, 2.0, 128.0, 17.5), frame)
        # Top walkable tread plate
        draw_line(Vector2(-66.0, 1.2), Vector2(66.0, 1.2), trim, 2.6, false)
        draw_line(Vector2(-65.0, 20.8), Vector2(65.0, 20.8), metal.darkened(0.18), 2.2, false)
        # Deck truss divisions & rivets
        for dx: float in [-44.0, -22.0, 0.0, 22.0, 44.0]:
            draw_line(Vector2(dx, 3.0), Vector2(dx, 19.0), dark, 2.0, false)
            draw_circle(Vector2(dx + 11.0 if dx < 44.0 else -55.0, 11.0), 1.8, trim)
        # Underside spring buffer shoes & brass docking latch lugs at y = 22..27 (pure visual below collider)
        for shoe_x: float in [-48.0, 48.0]:
            draw_rect(Rect2(shoe_x - 8.0, 21.5, 16.0, 4.5), dark)
            draw_line(Vector2(shoe_x - 6.0, 25.5), Vector2(shoe_x + 6.0, 25.5), metal, 1.8, false)
            draw_line(Vector2(shoe_x - 9.5, 22.5), Vector2(shoe_x - 6.0, 22.5), trim, 1.5, false)
            draw_line(Vector2(shoe_x + 6.0, 22.5), Vector2(shoe_x + 9.5, 22.5), trim, 1.5, false)
        _draw_biome_cab_craft(dark, metal, trim, lamp)
        INK_ART.draw_lift_cab_ink_details(self, cab_theme_id, pal)

    func _draw_biome_cab_craft(dark: Color, metal: Color, trim: Color, lamp: Color) -> void:
        match cab_theme_id:
            "rain_foundry":
                # Riveted copper pressure tubes along upper corners
                for side: float in [-1.0, 1.0]:
                    draw_line(Vector2(side * 54.0, -58.0), Vector2(side * 46.0, -68.0), trim, 2.4, false)
                    draw_circle(Vector2(side * 54.0, -58.0), 3.0, dark)
                    draw_arc(Vector2(side * 54.0, -58.0), 2.4, 0.0, TAU, 10, lamp, 1.2, false)
            "salt_archive":
                # Twin alabaster astrolabe rings flanking crown yoke
                for side: float in [-1.0, 1.0]:
                    draw_arc(Vector2(side * 24.0, -70.0), 5.0, 0.0, TAU, 14, trim, 1.4, false)
                    draw_circle(Vector2(side * 24.0, -70.0), 1.6, lamp)
            "string_greenhouse":
                # Gilded botanical scroll curls above side balustrades
                for side: float in [-1.0, 1.0]:
                    draw_arc(Vector2(side * 46.0, -31.0), 4.5, PI * 0.1, PI * 1.4, 10, trim, 1.5, false)
            "obsidian_pilgrim":
                # Forged iron ember-louvers across the deck fascia & spire barbs
                for side: float in [-1.0, 1.0]:
                    draw_colored_polygon(PackedVector2Array([
                        Vector2(side * 60.0, -56.0), Vector2(side * 64.0, -64.0), Vector2(side * 55.0, -59.0)
                    ]), metal)
                draw_line(Vector2(-18.0, 11.0), Vector2(18.0, 11.0), Color(lamp.r, lamp.g, lamp.b, 0.45), 2.0, false)
            "silent_crown":
                # Triple-pointed filigree crown crest & twin crimson silk tassels
                draw_polyline(PackedVector2Array([
                    Vector2(-18.0, -73.0), Vector2(-10.0, -82.0), Vector2(0.0, -76.0),
                    Vector2(10.0, -82.0), Vector2(18.0, -73.0)
                ]), trim, 1.8, false)
                for side: float in [-1.0, 1.0]:
                    draw_line(Vector2(side * 34.0, -68.0), Vector2(side * 34.0, -58.0), trim, 1.8, false)
            _:
                # Moss cavern antique bronze bell-ears atop corner posts
                for side: float in [-1.0, 1.0]:
                    draw_arc(Vector2(side * 57.0, -56.0), 4.2, PI, TAU, 10, trim, 1.5, false)

    func _draw_swaying_transit_lantern(dark: Color, metal: Color, trim: Color, lamp: Color) -> void:
        var angle := lantern_angle if DECORATIVE_MOTION.enabled else 0.0
        var axis := Vector2(sin(angle), cos(angle))
        var lantern_tex := MECH_ART.asset_texture("A-003")
        if lantern_tex != null:
            _used_hand_drawn_lantern = true
            var pivot := LANTERN_ART_PIVOT if _used_hand_drawn_cab else Vector2(0.0, -53.2)
            var halo_center := pivot + axis * 15.5
            var lit_strength := clampf(lantern_glow_boost, 0.0, 1.0)
            if is_moving and not DECORATIVE_MOTION.enabled:
                lit_strength = maxf(lit_strength, 0.65)
            if lit_strength > 0.05:
                var outer_r := lerpf(11.0, 21.0, lit_strength)
                var inner_r := lerpf(6.0, 11.5, lit_strength)
                draw_circle(halo_center, outer_r, Color(lamp.r, lamp.g, lamp.b, 0.22 * lit_strength))
                draw_circle(halo_center, inner_r, Color(lamp.r, lamp.g, lamp.b, 0.36 * lit_strength))
            draw_set_transform(pivot, -angle, Vector2.ONE)
            var frame_idx := lantern_frame_index()
            if lit_strength > 0.05 and lit_strength < 0.95 and DECORATIVE_MOTION.enabled:
                MECH_ART.draw_slice(self, "A-003", 0, Vector2.ZERO, LANTERN_ART_SCALE)
                MECH_ART.draw_slice(self, "A-003", 1, Vector2.ZERO, LANTERN_ART_SCALE, Color(1.0, 1.0, 1.0, lit_strength))
            else:
                MECH_ART.draw_slice(self, "A-003", frame_idx, Vector2.ZERO, LANTERN_ART_SCALE)
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            return

        _used_hand_drawn_lantern = false
        var pivot := Vector2(0.0, -53.2)
        var perp := Vector2(axis.y, -axis.x)
        var top_cap := pivot + axis * 2.4
        var center := pivot + axis * 7.8
        var bottom_cap := pivot + axis * 12.6

        # Warm transit halo that swells softly while the lift is moving
        var outer_r := lerpf(10.5, 19.0, lantern_glow_boost)
        var outer_a := lerpf(0.11, 0.24, lantern_glow_boost)
        var inner_r := lerpf(5.6, 9.6, lantern_glow_boost)
        var inner_a := lerpf(0.24, 0.44, lantern_glow_boost)
        draw_circle(center, outer_r, Color(lamp.r, lamp.g, lamp.b, outer_a))
        draw_circle(center, inner_r, Color(lamp.r, lamp.g, lamp.b, inner_a))

        # Forged brass gimbal ring and suspension link
        draw_arc(pivot, 2.2, 0.0, TAU, 10, trim, 1.3, false)
        draw_line(pivot, top_cap, dark, 1.8, false)

        # Swaying hexagonal brass-and-glass transit lantern cage
        var cage := PackedVector2Array([
            top_cap - perp * 3.4,
            top_cap + perp * 3.4,
            center + perp * 4.5,
            bottom_cap + perp * 2.6,
            bottom_cap - perp * 2.6,
            center - perp * 4.5,
        ])
        draw_colored_polygon(cage, Color(dark.r, dark.g, dark.b, 0.92))
        var glass := PackedVector2Array([
            top_cap + axis * 1.4 - perp * 2.4,
            top_cap + axis * 1.4 + perp * 2.4,
            bottom_cap - axis * 1.2 + perp * 1.9,
            bottom_cap - axis * 1.2 - perp * 1.9,
        ])
        var glass_col := lamp.lightened(0.18 * lantern_glow_boost)
        draw_colored_polygon(glass, Color(glass_col.r, glass_col.g, glass_col.b, lerpf(0.72, 0.94, lantern_glow_boost)))
        draw_polyline(cage, trim, 1.25, false)
        draw_line(cage[cage.size() - 1], cage[0], trim, 1.25, false)
        draw_line(top_cap + axis * 0.6, bottom_cap - axis * 0.6, dark, 1.1, false)
        draw_circle(center, lerpf(1.7, 2.5, lantern_glow_boost), Color(1.0, 0.98, 0.88, 0.96))
        draw_line(bottom_cap, bottom_cap + axis * 2.8, metal, 1.5, false)

    func _draw_dock_latch_gleam(trim: Color, lamp: Color) -> void:
        if dock_gleam_timer <= 0.0:
            return
        var progress := 1.0 - clampf(dock_gleam_timer / DOCK_GLEAM_DURATION, 0.0, 1.0)
        var gleam := sin(progress * PI)
        if gleam <= 0.01:
            return
        var brass_hi := trim.lightened(0.35)
        var flash_col := Color(lamp.r, lamp.g, lamp.b, 0.88 * gleam)
        var star_col := Color(brass_hi.r, brass_hi.g, brass_hi.b, 0.92 * gleam)
        for shoe_x: float in [-48.0, 48.0]:
            var c := Vector2(shoe_x, 22.0)
            draw_circle(c, 5.0 + 4.5 * gleam, Color(lamp.r, lamp.g, lamp.b, 0.24 * gleam))
            # Crisp brass latch-lock glint cross at deck shoe
            var hx := 9.0 + 6.0 * gleam
            var hy := 4.5 + 3.0 * gleam
            draw_line(c + Vector2(-hx, 0.0), c + Vector2(hx, 0.0), star_col, 2.0, false)
            draw_line(c + Vector2(0.0, -hy), c + Vector2(0.0, hy), flash_col, 1.6, false)
            draw_circle(c, 2.4 * gleam + 0.8, Color(1.0, 0.98, 0.86, 0.90 * gleam))
            if dock_dust_enabled:
                var side_dir := -1.0 if shoe_x < 0.0 else 1.0
                var dust_a := (1.0 - progress) * 0.42
                var dust_col := Color(trim.r, trim.g, trim.b, dust_a)
                for puff_i in 3:
                    var t := progress * (1.0 + float(puff_i) * 0.28)
                    var px := shoe_x + side_dir * (5.0 + 13.0 * t)
                    var py := 23.0 - (1.8 + float(puff_i) * 2.2) * progress
                    var pr := maxf(1.0, (3.2 - float(puff_i) * 0.6) * (0.65 + 0.7 * progress))
                    draw_circle(Vector2(px, py), pr, dust_col)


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


func pulley_wheel_angle(radius: float = CROWN_PULLEY_RADIUS) -> float:
    var cab_y := basket.position.y if is_instance_valid(basket) else bottom_y
    return cab_y / maxf(1.0, radius)


func counterweight_y() -> float:
    var cab_y := basket.position.y if is_instance_valid(basket) else bottom_y
    var low_y := minf(top_y, bottom_y)
    var high_y := maxf(top_y, bottom_y)
    return clampf(top_y + bottom_y - cab_y, low_y, high_y)


func dock_gleam_remaining() -> float:
    return cab_art.dock_gleam_timer if is_instance_valid(cab_art) else 0.0


func _draw() -> void:
    var pal: Dictionary = LIFT_PALETTES.get(theme_id, LIFT_PALETTES["moss_cavern"])
    var dark: Color = pal.dark
    var frame: Color = pal.frame
    var metal: Color = pal.metal
    var trim: Color = pal.trim
    var cable: Color = pal.cable
    var lamp: Color = pal.lamp

    var has_cab_art := MECH_ART.asset_texture("A-001") != null
    var has_shaft_art := MECH_ART.asset_texture("A-002") != null
    _used_hand_drawn_shaft = has_shaft_art

    var head_y := top_y - (148.0 if has_cab_art else 122.0)
    var pit_y := bottom_y + 28.0
    var cab_y := basket.position.y if is_instance_valid(basket) else bottom_y
    var yoke_y := maxf(head_y + (12.0 if has_cab_art else 18.0), cab_y - (140.0 if has_cab_art else 71.0))
    var cable_half_span := 38.4 if has_cab_art else 42.0
    var cw_x := x + 76.0

    # 1. Recessed twin shaft guide rails + counterweight guide channel + periodic cross-ties
    var rail_back := Color(dark.r, dark.g, dark.b, 0.62)
    var rail_edge := Color(metal.r, metal.g, metal.b, 0.42)
    for rx: float in [x - 66.0, x + 66.0]:
        draw_line(Vector2(rx, head_y), Vector2(rx, pit_y), rail_back, 6.0, false)
        draw_line(Vector2(rx - 1.2, head_y), Vector2(rx - 1.2, pit_y), rail_edge, 1.5, false)
    # Dedicated wrought-iron counterweight guide rails behind/beside the cab shaft
    var cw_rail_half := 15.0 if has_shaft_art else 10.5
    for cwr: float in [cw_x - cw_rail_half, cw_x + cw_rail_half]:
        draw_line(Vector2(cwr, head_y + 6.0), Vector2(cwr, bottom_y + 22.0), Color(dark.r, dark.g, dark.b, 0.56), 3.0, false)
        draw_line(Vector2(cwr, head_y + 6.0), Vector2(cwr, bottom_y + 22.0), Color(metal.r, metal.g, metal.b, 0.34), 1.0, false)
    var tie_y := head_y + 64.0
    while tie_y < pit_y - 36.0:
        draw_line(Vector2(x - 66.0, tie_y), Vector2(x - 54.0, tie_y), rail_back, 3.0, false)
        draw_line(Vector2(x + 54.0, tie_y), Vector2(x + 66.0, tie_y), rail_back, 3.0, false)
        draw_line(Vector2(cw_x - cw_rail_half, tie_y), Vector2(cw_x + cw_rail_half, tie_y), Color(dark.r, dark.g, dark.b, 0.44), 2.0, false)
        tie_y += 160.0

    # 2. Overhead headframe girder, central Rotating Crown Pulley Sheave Wheel & side sheaves
    var crown_center := Vector2(x, head_y - 14.0)
    var crown_angle := pulley_wheel_angle(CROWN_PULLEY_RADIUS)
    var side_angle := pulley_wheel_angle(SIDE_PULLEY_RADIUS)
    var cw_angle := -pulley_wheel_angle(COUNTERWEIGHT_PULLEY_RADIUS)
    var tension_angle := -pulley_wheel_angle(BOTTOM_TENSION_RADIUS)

    if has_shaft_art:
        # Upright hand-drawn Gothic cast-iron crown bracket cradling the bronze pulley wheel,
        # paired with rotating spoke glints driven directly by `pulley_wheel_angle(CROWN_PULLEY_RADIUS)`.
        MECH_ART.draw_slice(self, "A-002", 0, crown_center + SHEAVE_WHEEL_CENTER_OFFSET, SHEAVE_ART_SCALE)
        var wheel_axle := crown_center + Vector2(0.0, -4.3)
        var spoke_r := CROWN_PULLEY_RADIUS * 0.78
        for s_i in 3:
            var dir := Vector2.from_angle(crown_angle + float(s_i) * PI / 3.0)
            draw_line(wheel_axle - dir * spoke_r, wheel_axle + dir * spoke_r, Color(trim.r, trim.g, trim.b, 0.42), 1.5, false)
        draw_circle(wheel_axle, 3.0, dark)
        draw_circle(wheel_axle, 1.6, trim)
    else:
        # Arched cast-iron headframe crown housing cradling the overhead crown sheave
        var crown_hood := PackedVector2Array([
            Vector2(x - 32.0, head_y - 8.0),
            Vector2(x - 24.0, head_y - 30.0),
            Vector2(x, head_y - 37.0),
            Vector2(x + 24.0, head_y - 30.0),
            Vector2(x + 32.0, head_y - 8.0),
        ])
        draw_colored_polygon(crown_hood, Color(dark.r, dark.g, dark.b, 0.88))
        draw_polyline(crown_hood, metal, 2.2, false)
        _draw_biome_headframe_ornament(x, head_y, dark, metal, trim, lamp)
        _draw_pulley_wheel(crown_center, CROWN_PULLEY_RADIUS, crown_angle, dark, metal, trim, 6)

    # Overhead headframe cross-girder & taut horizontal drive-cable run over crown wheel
    draw_rect(Rect2(x - 78.0, head_y - 10.0, 168.0, 14.0), dark)
    draw_rect(Rect2(x - 75.0, head_y - 8.0, 162.0, 9.5), frame)
    draw_line(Vector2(x - 78.0, head_y - 10.0), Vector2(x + 90.0, head_y - 10.0), trim, 2.0, false)
    draw_line(Vector2(x - cable_half_span, head_y - 10.0), Vector2(x - 16.0, head_y - 26.0), cable, 2.2, false)
    draw_line(Vector2(x + 16.0, head_y - 26.0), Vector2(x + cable_half_span, head_y - 10.0), cable, 2.2, false)
    draw_line(Vector2(x + cable_half_span, head_y - 8.0), Vector2(cw_x, head_y - 6.0), cable, 1.8, false)

    for sx: float in [x - cable_half_span, x + cable_half_span]:
        _draw_pulley_wheel(Vector2(sx, head_y + 4.0), SIDE_PULLEY_RADIUS, side_angle, dark, metal, trim, 4)
    _draw_pulley_wheel(Vector2(cw_x, head_y + 4.0), COUNTERWEIGHT_PULLEY_RADIUS, cw_angle, dark, metal, trim, 4)

    # 3. Taut twin hoist cables/chains from overhead sheaves to cab crown yoke
    for cx: float in [x - cable_half_span, x + cable_half_span]:
        draw_line(Vector2(cx, head_y + 6.0), Vector2(cx, yoke_y), dark, 4.0, false)
        draw_line(Vector2(cx - 0.6, head_y + 6.0), Vector2(cx - 0.6, yoke_y), cable, 1.8, false)
        var link_y := head_y + 18.0
        while link_y < yoke_y - 8.0:
            draw_line(Vector2(cx - 2.2, link_y), Vector2(cx + 2.2, link_y), trim, 1.3, false)
            link_y += 22.0

    # 4. Opposite-moving wrought-iron counterweight block along cw_x (y = top_y + bottom_y - basket.y)
    var cw_y := counterweight_y()
    var tension_center := Vector2(cw_x, bottom_y + 18.0)
    if has_shaft_art:
        var cw_top_ring := cw_y - 25.0
        var cw_bot := cw_y + 29.0
        draw_line(Vector2(cw_x, head_y + 6.0), Vector2(cw_x, cw_top_ring), dark, 3.0, false)
        draw_line(Vector2(cw_x, head_y + 6.0), Vector2(cw_x, cw_top_ring), cable, 1.4, false)
        if cw_bot < tension_center.y - 6.0:
            draw_line(Vector2(cw_x, cw_bot), Vector2(cw_x, tension_center.y - 6.0), dark, 2.6, false)
            draw_line(Vector2(cw_x, cw_bot), Vector2(cw_x, tension_center.y - 6.0), cable, 1.2, false)
        MECH_ART.draw_slice(self, "A-002", 1, Vector2(cw_x, cw_y), COUNTERWEIGHT_ART_SCALE)
        INK_ART._record_pass("lift_shaft", INK_ART.canonical_biome(theme_id))
    else:
        draw_line(Vector2(cw_x, head_y + 6.0), Vector2(cw_x, cw_y - 22.0), dark, 3.0, false)
        draw_line(Vector2(cw_x, head_y + 6.0), Vector2(cw_x, cw_y - 22.0), cable, 1.4, false)
        draw_arc(Vector2(cw_x, cw_y - 20.0), 3.6, 0.0, TAU, 10, trim, 1.6, false)
        # Side guide shoes clamping counterweight to its guide channel
        for sy_off: float in [-12.0, 12.0]:
            draw_line(Vector2(cw_x - 11.5, cw_y + sy_off), Vector2(cw_x + 11.5, cw_y + sy_off), trim, 2.2, false)
        draw_rect(Rect2(cw_x - 9.5, cw_y - 17.0, 19.0, 34.0), dark)
        draw_rect(Rect2(cw_x - 7.5, cw_y - 15.0, 15.0, 30.0), frame)
        for band_off: float in [-8.0, 0.0, 8.0]:
            draw_line(Vector2(cw_x - 8.5, cw_y + band_off), Vector2(cw_x + 8.5, cw_y + band_off), metal, 2.0, false)
        draw_line(Vector2(cw_x - 6.5, cw_y - 14.0), Vector2(cw_x - 6.5, cw_y + 14.0), trim, 1.4, false)
        # Lower tension tail-cable from counterweight bottom shackle around bottom tension guide wheel
        if cw_y + 17.0 < tension_center.y - 6.0:
            draw_arc(Vector2(cw_x, cw_y + 19.5), 3.0, 0.0, TAU, 10, trim, 1.4, false)
            draw_line(Vector2(cw_x, cw_y + 21.0), Vector2(cw_x, tension_center.y - 6.0), dark, 2.6, false)
            draw_line(Vector2(cw_x, cw_y + 21.0), Vector2(cw_x, tension_center.y - 6.0), cable, 1.2, false)
        INK_ART.draw_lift_shaft_ink_details(self, theme_id, x, head_y, cw_x, cw_y, crown_angle, pal)

    # 5. Bottom pit docking buffer plinth & Bottom Tension Guide Wheel assembly
    draw_rect(Rect2(x - 68.0, bottom_y + 22.0, 158.0, 7.0), dark)
    draw_line(Vector2(x - 66.0, bottom_y + 22.5), Vector2(x + 88.0, bottom_y + 22.5), metal, 2.0, false)
    draw_line(Vector2(x + 48.0, bottom_y + 25.0), Vector2(cw_x, bottom_y + 25.0), cable, 1.6, false)
    for bx: float in [x - 48.0, x + 48.0]:
        draw_rect(Rect2(bx - 7.0, bottom_y + 17.0, 14.0, 6.0), frame)
        draw_line(Vector2(bx - 6.0, bottom_y + 17.5), Vector2(bx + 6.0, bottom_y + 17.5), trim, 1.8, false)
        _draw_pulley_wheel(Vector2(bx, bottom_y + 25.5), 7.5, pulley_wheel_angle(7.5), dark, metal, trim, 4)
    # Dedicated bottom tension guide wheel under the counterweight shaft
    draw_rect(Rect2(cw_x - 13.0, bottom_y + 12.0, 26.0, 15.0), Color(dark.r, dark.g, dark.b, 0.85))
    _draw_pulley_wheel(tension_center, BOTTOM_TENSION_RADIUS, tension_angle, dark, metal, trim, 4)

    # 6. Upper & lower station call-bell posts, docking rail pawls & docked indicator lamp
    var dock_flash := sin((1.0 - clampf(dock_gleam_remaining() / DOCK_GLEAM_DURATION, 0.0, 1.0)) * PI) if dock_gleam_remaining() > 0.0 else 0.0
    for landing_y: float in [top_y, bottom_y]:
        var post_x := x + 95.0
        var docked := absf(cab_y - landing_y) < 4.0 and not moving
        # Mechanical docking pawl brackets mounted along shaft rails at each landing
        for side: float in [-1.0, 1.0]:
            var pawl_x := x + side * 66.0
            draw_rect(Rect2(pawl_x - 4.0, landing_y + 16.0, 8.0, 7.0), dark)
            draw_line(Vector2(pawl_x - side * 4.0, landing_y + 19.5), Vector2(pawl_x + side * 2.0, landing_y + 19.5), trim if docked else metal, 2.0, false)
            if docked and dock_flash > 0.05:
                draw_circle(Vector2(pawl_x - side * 3.0, landing_y + 19.5), 5.5 * dock_flash, Color(lamp.r, lamp.g, lamp.b, 0.45 * dock_flash))
        draw_line(Vector2(post_x, landing_y - 68.0), Vector2(post_x, landing_y), dark, 5.0, false)
        draw_line(Vector2(post_x - 1.0, landing_y - 66.0), Vector2(post_x - 1.0, landing_y), metal, 2.0, false)
        draw_rect(Rect2(post_x - 8.0, landing_y - 5.0, 16.0, 5.5), dark)
        # Bracket arm + call bell / indicator housing
        draw_line(Vector2(post_x, landing_y - 60.0), Vector2(post_x - 13.0, landing_y - 60.0), dark, 3.6, false)
        var bell_c := Vector2(post_x - 12.0, landing_y - 47.0)
        if docked:
            draw_circle(bell_c, 13.0 + 3.0 * dock_flash, Color(lamp.r, lamp.g, lamp.b, 0.22 + 0.18 * dock_flash))
        draw_circle(bell_c, 8.5, dark)
        draw_arc(bell_c, 7.5, 0.0, TAU, 16, trim if docked else metal, 2.0, false)
        draw_circle(bell_c, 3.2, lamp if docked else trim.darkened(0.25))


func _draw_biome_headframe_ornament(cx: float, head_y: float, dark: Color, metal: Color, trim: Color, lamp: Color) -> void:
    match theme_id:
        "rain_foundry":
            # Copper boiler pressure dial & twin exhaust stacks on headframe
            for side: float in [-1.0, 1.0]:
                draw_rect(Rect2(cx + side * 56.0 - 4.0, head_y - 24.0, 8.0, 14.0), dark)
                draw_line(Vector2(cx + side * 56.0, head_y - 24.0), Vector2(cx + side * 56.0, head_y - 10.0), trim, 2.0, false)
        "salt_archive":
            # Fluted salt-alabaster obelisk finials above side sheaves
            for side: float in [-1.0, 1.0]:
                draw_colored_polygon(PackedVector2Array([
                    Vector2(cx + side * 42.0 - 5.0, head_y - 10.0),
                    Vector2(cx + side * 42.0, head_y - 26.0),
                    Vector2(cx + side * 42.0 + 5.0, head_y - 10.0),
                ]), metal)
        "string_greenhouse":
            # Hanging botanical ironwork vine scrolls under girder eaves
            for side: float in [-1.0, 1.0]:
                draw_arc(Vector2(cx + side * 58.0, head_y - 12.0), 6.0, PI, TAU, 12, trim, 1.6, false)
        "obsidian_pilgrim":
            # Forged obsidian censer spikes flanking the crown housing
            for side: float in [-1.0, 1.0]:
                draw_colored_polygon(PackedVector2Array([
                    Vector2(cx + side * 34.0, head_y - 10.0),
                    Vector2(cx + side * 44.0, head_y - 28.0),
                    Vector2(cx + side * 46.0, head_y - 10.0),
                ]), dark)
                draw_line(Vector2(cx + side * 34.0, head_y - 10.0), Vector2(cx + side * 44.0, head_y - 28.0), trim, 1.4, false)
        "silent_crown":
            # Silent Crown tri-spire crest over the central pulley wheel
            draw_polyline(PackedVector2Array([
                Vector2(cx - 20.0, head_y - 32.0), Vector2(cx - 12.0, head_y - 44.0),
                Vector2(cx, head_y - 50.0), Vector2(cx + 12.0, head_y - 44.0),
                Vector2(cx + 20.0, head_y - 32.0),
            ]), trim, 2.0, false)
            draw_circle(Vector2(cx, head_y - 50.0), 2.4, lamp)
        _:
            # Moss cavern antique bronze bell-cap crest atop crown housing
            draw_arc(Vector2(cx, head_y - 36.0), 7.0, PI, TAU, 12, trim, 1.8, false)


func _draw_pulley_wheel(center: Vector2, radius: float, angle: float, dark: Color, metal: Color, trim: Color, spokes: int = 4) -> void:
    draw_circle(center, radius + 1.8, dark)
    draw_arc(center, radius, 0.0, TAU, 24, metal, 3.4, false)
    draw_arc(center, radius - 2.0, 0.0, TAU, 20, trim, 1.2, false)
    for s_i in spokes:
        var dir := Vector2.from_angle(angle + float(s_i) * PI / float(spokes))
        draw_line(center - dir * (radius - 2.5), center + dir * (radius - 2.5), metal, 1.8, false)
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
    if not is_finite(delta) or delta<=0:return
    if _paused_for_context():
        if is_instance_valid(cab_art):
            cab_art.settle_for_reduced_motion()
        return
    if not moving:
        if is_instance_valid(cab_art):
            var had_gleam: bool = cab_art.dock_gleam_timer > 0.0
            cab_art.step_motion(delta, false, 0.0, false)
            if had_gleam:
                queue_redraw()
        return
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
            if is_instance_valid(cab_art):
                cab_art.step_motion(delta, false, 0.0, false)
            _refresh_prompts(true);return
    basket.position.y=next
    if riding:player.global_position+=motion
    if not is_equal_approx(next,previous):
        queue_redraw()
    if is_equal_approx(next,target_y):
        moving=false;recall_trip=false
        _play_lift_sfx("lever_latch",-8.0)
        if is_instance_valid(cab_art):
            cab_art.trigger_dock_gleam()
        queue_redraw()
    elif is_instance_valid(cab_art):
        var move_dir := -1.0 if motion.y < 0.0 else (1.0 if motion.y > 0.0 else 0.0)
        cab_art.step_motion(delta, true, move_dir, recall_trip)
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
