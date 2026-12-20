extends Node2D
## Registered physical connector network. World-coordinate endpoints remain
## fixed. The destination is built hidden while the player walks (W00 stage 4)
## and takes over at the terminal without a loading screen; if that build is
## unavailable the terminal falls back to the ordinary budgeted region load.
const COORDINATES := preload("res://scripts/world_coordinates.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const PLATFORM_BODY := preload("res://scripts/world_platform_body.gd")
const ROCK := preload("res://scripts/world_rock_material.gd")
const SUPPORT_SHADER := preload("res://shaders/passage_support.gdshader")
const DECOR_ATLAS := "res://assets/sprites/flat_maps/moss_cavern/decor_atlas.png"
# Whole authored ornaments from the existing moss atlas, not generated outlines.
const SUPPORT_REGION := Rect2(96, 652, 249, 566)
const LANTERN_REGION := Rect2(984, 627, 144, 576)
const PATH := "res://data/world_passages.json"
const TRANSIT_LAYER := 64
# CaveWorld (+12) and its trim (+13) must both sit behind the tube floor
# (-5) while the source remains on screen. Sibling order alone cannot do it.
const FROZEN_ROCK_OFFSET := 20
static var definitions: Array = []
static var connections: Dictionary = {}
static var connection_generation := -1
var active := false
var settling := false
var retry_blocked := false
var failed_departure_action := ""
var host: Node
var source_id := ""
var source_point := Vector2.ZERO
var destination_point := Vector2.ZERO
var destination_id := ""
var destination_config_path := ""
var route: Dictionary = {}
var frozen: Array[Dictionary] = []
var original_mask := 0
var original_layer := 0
var sync_until := 0
var support_material: ShaderMaterial
var rear_wall: Node2D
var ornament_texture: Texture2D
const WAYFINDING := preload("res://scripts/world_wayfinding.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const BELLWAY_GROUP := &"bellway_station_rig"
const CUE_CLEAR_DISTANCE := 96.0
var source_portal_id := ""
var source_unlock_shortcut_id := ""
var _bellway_departed_this_request := false
var suppressed_caption: Node2D
var suppressed_caption_visible := false
var passage_cue: Node2D
var cue_entry_point := Vector2.ZERO
var terminal_world_point := Vector2.ZERO
var previous_position := Vector2.ZERO
var travelled := 0.0
var return_progress := -30.0
var last_result: Dictionary = {}
var landing_support_key := ""
var arrival_token: RefCounted
var arrival_previous_player_mode: ProcessMode = Node.PROCESS_MODE_INHERIT
## Passages whose destination is built while walking: all six physical connectors.
const STAGED_PASSAGES := ["moss_rain_drainpipe", "rain_archive_conduit", "archive_obsidian_gallery",
    "obsidian_crown_causeway", "greenhouse_crown_roots", "obsidian_rain_supply_conduit"]
## Fixtures that test the terminal fallback load turn the hidden build off.
var staging_enabled := true
var staged := false
var staged_wait_frames := 0
var staged_wait_started := 0


class BellwayLanternDriver extends Node:
    func _process(delta: float) -> void:
        var parent := get_parent()
        if is_instance_valid(parent) and parent.has_method("step_lantern"):
            parent.call("step_lantern", delta)


class BellwayStationRig extends Node2D:
    const GIMMICK_ART_PATH := "res://scripts/world_gimmick_art.gd"
    const RESONANCE_DURATION := 0.52
    const CHIME_SFX := "res://assets/audio/sfx/generated/env_shrine_wrap.ogg"
    const BRONZE_DARK := Color("#1c1714")
    const BRONZE_MID := Color("#7d623f")
    const BRONZE_HI := Color("#cfa968")
    const FILIGREE_BRASS := Color("#b69052")
    const RAIL_IRON := Color("#23272e")
    const RAIL_GLINT := Color("#5b6673")
    const CLAMP_IRON := Color("#2e2624")
    const CORD_CRIMSON := Color("#b84349")
    const SEAL_CRIMSON_DARK := Color("#6e1f26")
    const SEAL_AMBER := Color("#d9923b")
    const WAVE_GOLD := Color(0.95, 0.80, 0.46, 0.78)
    const DUST_GOLD := Color(1.0, 0.89, 0.58, 0.90)
    const LANTERN_GLOW_OUTER := Color(0.98, 0.66, 0.24, 0.13)
    const LANTERN_GLOW_MID := Color(0.99, 0.76, 0.34, 0.22)
    const LANTERN_GLOW_INNER := Color(1.0, 0.86, 0.50, 0.36)
    const LANTERN_CORE := Color(1.0, 0.93, 0.70, 0.96)
    const LANTERN_DIM := Color("#46382c")
    const ARCH_SHADOW := Color(0.05, 0.045, 0.045, 0.54)
    const VISUAL_BOUNDS := Rect2(-76.0, -106.0, 152.0, 156.0)
    const DRAW_CULL_MARGIN := 260.0
    static var _gimmick_art_present := -1

    static func _gimmick_art() -> Variant:
        if _gimmick_art_present == -1:
            _gimmick_art_present = 1 if ResourceLoader.exists(GIMMICK_ART_PATH) else 0
        if _gimmick_art_present == 0:
            return null
        return load(GIMMICK_ART_PATH)

    var portal_id := ""
    var region_id := ""
    var target_region_id := ""
    var station_title := "钟道铜铃站台"
    var station_open := true
    var compact_when_latched := false
    var resonance_timer := 0.0
    var resonance_count := 0
    var lantern_phase := 0.0
    var lantern_sway_angle := 0.0
    var last_draw_culled := false
    var last_art_draws := 0
    var _lantern_seed := 0.7
    var _lantern_motion: RefCounted
    var _lantern_bounds: Array[Rect2] = [VISUAL_BOUNDS]
    var _lantern_driver: Node
    var portal_area: Area2D

    func _init() -> void:
        z_index = -2
        add_to_group(BELLWAY_GROUP)

    func _ready() -> void:
        set_process(false)
        set_physics_process(false)
        if _lantern_driver == null:
            _lantern_driver = BellwayLanternDriver.new()
            _lantern_driver.name = "LanternMotionDriver"
            add_child(_lantern_driver)
        sync_from_portal()

    func get_visual_bounds() -> Rect2:
        return VISUAL_BOUNDS

    func _is_bounds_onscreen(margin: float = DRAW_CULL_MARGIN) -> bool:
        if not is_inside_tree():
            return true
        var vp := get_viewport_rect()
        if not vp.has_area():
            return true
        var canvas := get_global_transform_with_canvas()
        if not canvas.is_finite():
            return true
        return vp.grow(margin).intersects(canvas * VISUAL_BOUNDS)

    func configure_station(area: Area2D, host_region: String, pdata: Dictionary) -> void:
        portal_area = area
        portal_id = String(pdata.get("id", area.name))
        region_id = host_region
        target_region_id = String(pdata.get("target_config_id", ""))
        station_title = "钟道铜铃站台 · " + String(pdata.get("label", "旧通路"))
        compact_when_latched = pdata.get("room_id") == "entry_bell" and pdata.has("requires_shortcut")
        _lantern_seed = 0.55 + fposmod(float(abs(portal_id.hash() % 628)) * 0.01, TAU)
        area.set_meta("bellway_station", true)
        area.set_meta("bellway_title", station_title)
        var wf := area.get_node_or_null("Wayfinding") as CanvasItem
        if wf != null and not wf.draw.is_connected(sync_from_portal):
            wf.draw.connect(sync_from_portal)
        sync_from_portal()

    func sync_from_portal() -> void:
        if not is_instance_valid(portal_area):
            return
        var status: Variant = portal_area.get_meta("route_status", {})
        var next_open := bool(status.get("open", true)) if status is Dictionary else true
        if next_open != station_open:
            station_open = next_open
            # The two return links at spawn are only 80px apart. Keep their
            # feet on the sill and leave triggers and prompt anchors full size.
            var factor := 0.5 if compact_when_latched and not station_open else 1.0
            scale = Vector2.ONE * factor
            position.y = 40.0 * (1.0 - factor)
            queue_redraw()

    func step_lantern(delta: float) -> void:
        if last_draw_culled and _is_bounds_onscreen():
            queue_redraw()
        if not DECORATIVE_MOTION.enabled:
            if not is_zero_approx(lantern_sway_angle):
                lantern_sway_angle = 0.0
                queue_redraw()
            return
        if _lantern_motion == null:
            _lantern_motion = DECORATIVE_MOTION.new()
        if not _lantern_motion.step(self, delta, _lantern_bounds):
            return
        lantern_phase = _lantern_motion.elapsed
        var base_amp := 0.115 if station_open else 0.028
        var chime_kick := (resonance_timer / RESONANCE_DURATION) * 0.09 if resonance_timer > 0.0 else 0.0
        lantern_sway_angle = sin(lantern_phase * 1.65 + _lantern_seed) * (base_amp + chime_kick)
        queue_redraw()

    func ring_departure(level: Node = null) -> void:
        resonance_timer = RESONANCE_DURATION
        resonance_count += 1
        set_process(true)
        queue_redraw()
        var host_node := level if level != null and is_instance_valid(level) else LEVEL_HOST.of(self)
        if host_node != null:
            if ResourceLoader.exists("res://scripts/level_audio.gd"):
                var level_audio: Variant = load("res://scripts/level_audio.gd")
                if level_audio != null:
                    level_audio.play_sfx(host_node, "shrine_wrap", -9.5, CHIME_SFX, 1.12)
            var player_node: Node = host_node.get("player")
            if player_node != null and is_instance_valid(player_node) and player_node.has_method("_add_trauma"):
                player_node.call("_add_trauma", 0.10)

    func _process(delta: float) -> void:
        resonance_timer = maxf(0.0, resonance_timer - maxf(delta, 0.0))
        queue_redraw()
        if resonance_timer <= 0.0:
            set_process(false)

    func _draw() -> void:
        if not _is_bounds_onscreen():
            last_draw_culled = true
            last_art_draws = 0
            return
        last_draw_culled = false
        last_art_draws = 0
        var floor_y := 40.0
        var arch_top := -76.0
        var col_x := 35.0
        var capital_y := arch_top + 18.0
        var effective_sway := 0.0 if not DECORATIVE_MOTION.enabled else lantern_sway_angle

        # 1. Hand-Drawn Wrought-Bronze Bellway Station Arch & Chime Bell (A-025) with safe procedural fallback
        draw_rect(Rect2(-col_x - 36.0, floor_y - 1.5, (col_x + 36.0) * 2.0, 3.0), ARCH_SHADOW)
        var arch_w := 148.0
        var arch_h := arch_w * (322.0 / 411.0)
        var arch_rect := Rect2(-arch_w * 0.5, floor_y - arch_h, arch_w, arch_h)
        var arch_tint := Color.WHITE if station_open else Color(0.76, 0.75, 0.78, 0.98)
        if resonance_timer > 0.0:
            var p_glow := resonance_timer / RESONANCE_DURATION
            arch_tint = Color(arch_tint.r + p_glow * 0.14, arch_tint.g + p_glow * 0.08, arch_tint.b, arch_tint.a)
        var gimmick_art: Variant = _gimmick_art()
        var station_art_drawn: bool = gimmick_art != null and bool(gimmick_art.draw_slice(self, "bellway_station_rig", "main", arch_rect, arch_tint))
        if station_art_drawn:
            last_art_draws += 1
        else:
            var shaft_h := (floor_y - 12.0) - capital_y
            for side: float in [-1.0, 1.0]:
                var rx := side * col_x
                # Stepped gothic stone-and-bronze pedestal plinth
                draw_rect(Rect2(rx - 9.5, floor_y - 6.0, 19.0, 6.0), BRONZE_DARK)
                draw_rect(Rect2(rx - 7.5, floor_y - 12.0, 15.0, 7.0), RAIL_IRON)
                draw_rect(Rect2(rx - 9.5, floor_y - 6.8, 19.0, 1.5), BRONZE_MID)
                draw_rect(Rect2(rx - 7.5, floor_y - 12.8, 15.0, 1.6), BRONZE_HI)
                # Fluted wrought-bronze column shaft (iron core + twin bronze flutes + glint)
                draw_rect(Rect2(rx - 3.6, capital_y, 7.2, shaft_h), BRONZE_DARK)
                draw_rect(Rect2(rx - 2.4, capital_y, 4.8, shaft_h), RAIL_IRON)
                draw_rect(Rect2(rx - side * 1.6 - 0.8, capital_y + 1.0, 1.6, shaft_h - 2.0), BRONZE_MID)
                draw_rect(Rect2(rx + side * 1.4 - 0.55, capital_y + 1.0, 1.1, shaft_h - 2.0), RAIL_GLINT)
                # Mid-shaft banded bronze collar ring & rivets
                for band_y: float in [6.0, -28.0]:
                    draw_rect(Rect2(rx - 5.2, band_y - 2.2, 10.4, 4.4), BRONZE_DARK)
                    draw_rect(Rect2(rx - 4.6, band_y - 0.8, 9.2, 1.6), BRONZE_HI)
                # Sculpted gothic column capital
                var cap_poly := PackedVector2Array([
                    Vector2(rx - 4.5, capital_y + 5.0),
                    Vector2(rx + 4.5, capital_y + 5.0),
                    Vector2(rx + 8.0, capital_y - 1.5),
                    Vector2(rx - 8.0, capital_y - 1.5),
                ])
                draw_colored_polygon(cap_poly, BRONZE_DARK.lerp(BRONZE_MID, 0.55))
                draw_polyline(PackedVector2Array([cap_poly[0], cap_poly[1], cap_poly[2], cap_poly[3], cap_poly[0]]), BRONZE_DARK, 1.6, false)
                draw_rect(Rect2(rx - 8.0, capital_y - 2.3, 16.0, 1.7), BRONZE_HI)

                # Gothic filigree spandrels nestled symmetrically in the upper arch corners
                var sp_outer := Vector2(rx, capital_y - 1.0)
                var sp_top := Vector2(side * 14.0, arch_top + 1.5)
                var sp_inner := Vector2(side * 25.0, capital_y + 10.0)
                draw_line(sp_outer, sp_inner, BRONZE_DARK, 3.0, false)
                draw_line(sp_outer, sp_inner, FILIGREE_BRASS, 1.4, false)
                draw_line(sp_inner, Vector2(rx, capital_y + 17.0), BRONZE_MID, 1.3, false)
                var scroll_c := Vector2(side * 27.5, capital_y + 6.5)
                draw_arc(scroll_c, 5.2, 0.0, TAU, 10, BRONZE_DARK, 2.4, false)
                draw_arc(scroll_c, 5.2, 0.0, TAU, 10, FILIGREE_BRASS, 1.2, false)
                draw_circle(scroll_c, 1.5, BRONZE_HI)
                var upper_scroll := Vector2(side * 22.0, arch_top + 10.0)
                draw_arc(upper_scroll, 3.6, 0.0, TAU, 8, FILIGREE_BRASS, 1.15, false)
                draw_line(sp_top, upper_scroll, Color(FILIGREE_BRASS.r, FILIGREE_BRASS.g, FILIGREE_BRASS.b, 0.72), 1.0, false)

            # Pointed Gothic Ogive Arch Crown & Finial Spire
            var outer_arch := PackedVector2Array([
                Vector2(-col_x, capital_y),
                Vector2(-31.0, arch_top + 7.0),
                Vector2(-19.0, arch_top - 2.0),
                Vector2(0.0, arch_top - 11.0),
                Vector2(19.0, arch_top - 2.0),
                Vector2(31.0, arch_top + 7.0),
                Vector2(col_x, capital_y),
            ])
            draw_polyline(outer_arch, BRONZE_DARK, 8.2, false)
            draw_polyline(outer_arch, RAIL_IRON, 5.6, false)
            draw_polyline(outer_arch, BRONZE_MID, 2.8, false)
            var inner_arch := PackedVector2Array([
                Vector2(-col_x + 4.5, capital_y),
                Vector2(-26.0, arch_top + 9.0),
                Vector2(-15.0, arch_top + 2.5),
                Vector2(0.0, arch_top - 4.5),
                Vector2(15.0, arch_top + 2.5),
                Vector2(26.0, arch_top + 9.0),
                Vector2(col_x - 4.5, capital_y),
            ])
            draw_polyline(inner_arch, FILIGREE_BRASS, 1.4, false)
            var spire_poly := PackedVector2Array([
                Vector2(-5.5, arch_top - 10.0),
                Vector2(0.0, arch_top - 21.0),
                Vector2(5.5, arch_top - 10.0),
            ])
            draw_colored_polygon(spire_poly, BRONZE_MID)
            draw_polyline(PackedVector2Array([spire_poly[0], spire_poly[1], spire_poly[2], spire_poly[0]]), BRONZE_DARK, 1.6, false)
            draw_circle(Vector2(0.0, arch_top - 10.0), 3.4, BRONZE_DARK)
            draw_circle(Vector2(0.0, arch_top - 10.0), 1.9, BRONZE_HI if station_open else SEAL_AMBER)

            # Engraved wrought-bronze transom crossbar & central suspension boss
            draw_rect(Rect2(-col_x + 2.0, capital_y - 3.7, (col_x - 2.0) * 2.0, 4.4), BRONZE_DARK)
            draw_rect(Rect2(-col_x + 3.0, capital_y - 2.4, (col_x - 3.0) * 2.0, 1.8), BRONZE_HI)
            draw_circle(Vector2(0.0, capital_y - 1.5), 4.2, BRONZE_DARK)
            draw_circle(Vector2(0.0, capital_y - 1.5), 2.3, BRONZE_HI)

            # Engraved Bellway Station nameplate on left column
            var plate_c := Vector2(-col_x, -12.0)
            draw_rect(Rect2(plate_c.x - 11.5, plate_c.y - 8.5, 23.0, 17.0), BRONZE_DARK)
            draw_rect(Rect2(plate_c.x - 11.5, plate_c.y - 8.5, 23.0, 17.0), BRONZE_HI if station_open else SEAL_AMBER, false, 1.5)
            draw_rect(Rect2(plate_c.x - 7.0, plate_c.y - 3.6, 14.0, 1.3), BRONZE_HI)
            draw_rect(Rect2(plate_c.x - 5.5, plate_c.y + 1.8, 11.0, 1.3), BRONZE_MID)
            for rv: Vector2 in [Vector2(-9.0, -6.0), Vector2(9.0, -6.0), Vector2(-9.0, 6.0), Vector2(9.0, 6.0)]:
                draw_rect(Rect2(plate_c + rv - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), BRONZE_HI)

        # 3. Gently swaying warm amber station lantern on forged right-column scroll bracket
        var lantern_anchor_x := (col_x + 12.0) if station_art_drawn else col_x
        var lantern_pivot := Vector2(lantern_anchor_x + 12.5, capital_y + 4.0)
        draw_polyline(PackedVector2Array([
            Vector2(lantern_anchor_x, capital_y + 15.0),
            Vector2(lantern_anchor_x + 6.0, capital_y + 7.5),
            lantern_pivot,
        ]), BRONZE_DARK, 3.8, false)
        draw_polyline(PackedVector2Array([
            Vector2(lantern_anchor_x, capital_y + 15.0),
            Vector2(lantern_anchor_x + 6.0, capital_y + 7.5),
            lantern_pivot,
        ]), RAIL_GLINT, 1.5, false)
        draw_arc(Vector2(lantern_anchor_x + 5.5, capital_y + 11.5), 3.0, 0.0, TAU, 8, FILIGREE_BRASS, 1.1, false)
        draw_circle(lantern_pivot, 2.2, BRONZE_DARK)
        draw_circle(lantern_pivot, 1.2, BRONZE_HI)

        var l_down := Vector2(0.0, 1.0).rotated(effective_sway)
        var l_right := Vector2(1.0, 0.0).rotated(effective_sway)
        var cap_top := lantern_pivot + l_down * 5.0
        var glass_c := lantern_pivot + l_down * 13.5
        var lan_bot := lantern_pivot + l_down * 20.5

        if station_open:
            var glow_pulse := (0.92 + 0.08 * sin(lantern_phase * 2.6 + _lantern_seed)) if DECORATIVE_MOTION.enabled else 1.0
            draw_circle(glass_c, 34.0 * glow_pulse, LANTERN_GLOW_OUTER)
            draw_circle(glass_c, 21.0 * glow_pulse, LANTERN_GLOW_MID)
            draw_circle(glass_c, 11.5 * glow_pulse, LANTERN_GLOW_INNER)

        # Lantern hanging stem, gothic roof hood, bronze rib cage & warm amber glass
        draw_line(lantern_pivot, cap_top, BRONZE_DARK, 2.6, false)
        draw_line(lantern_pivot, cap_top, BRONZE_MID, 1.2, false)
        var glass_poly := PackedVector2Array([
            cap_top + l_down * 3.0 - l_right * 4.5,
            cap_top + l_down * 3.0 + l_right * 4.5,
            lan_bot - l_down * 2.5 + l_right * 3.5,
            lan_bot - l_down * 2.5 - l_right * 3.5,
        ])
        draw_colored_polygon(glass_poly, SEAL_AMBER if station_open else LANTERN_DIM)
        if station_open:
            draw_circle(glass_c, 3.0, LANTERN_CORE)
        else:
            draw_circle(glass_c, 1.3, Color(SEAL_AMBER.r, SEAL_AMBER.g, SEAL_AMBER.b, 0.35))
        draw_polyline(PackedVector2Array([glass_poly[0], glass_poly[1], glass_poly[2], glass_poly[3], glass_poly[0]]), BRONZE_DARK, 1.7, false)
        draw_line(cap_top + l_down * 3.0, lan_bot - l_down * 2.5, BRONZE_DARK, 1.3, false)
        var hood_poly := PackedVector2Array([
            cap_top,
            cap_top + l_down * 3.6 + l_right * 6.8,
            cap_top + l_down * 3.6 - l_right * 6.8,
        ])
        draw_colored_polygon(hood_poly, BRONZE_MID)
        draw_polyline(PackedVector2Array([hood_poly[0], hood_poly[1], hood_poly[2], hood_poly[0]]), BRONZE_DARK, 1.5, false)
        draw_line(lan_bot - l_down * 2.5 - l_right * 4.2, lan_bot - l_down * 2.5 + l_right * 4.2, BRONZE_HI if station_open else BRONZE_MID, 1.6, false)
        draw_circle(lan_bot, 2.0, BRONZE_DARK)
        draw_circle(lan_bot, 1.0, BRONZE_HI)

        # 4. Fallback procedural chime bell & pull-cord (skipped when hand-drawn A-025 art already draws them)
        var bell_pivot := Vector2(0.0, capital_y - 1.5)
        if not station_art_drawn:
            var swing := 0.0
            if resonance_timer > 0.0:
                var p := 1.0 - (resonance_timer / RESONANCE_DURATION)
                swing = sin(p * TAU * 3.0) * 0.30 * (1.0 - p)
            var bell_tip := bell_pivot + Vector2(0.0, 19.0).rotated(swing)
            var bell_col := BRONZE_HI if station_open else BRONZE_MID.darkened(0.22)
            draw_rect(Rect2(bell_pivot.x - 1.6, bell_pivot.y, 3.2, 5.0), BRONZE_DARK)
            draw_rect(Rect2(bell_pivot.x - 0.8, bell_pivot.y, 1.6, 5.0), BRONZE_MID)
            var bell_poly := PackedVector2Array([
                bell_pivot + Vector2(-5.2, 5.0).rotated(swing),
                bell_pivot + Vector2(5.2, 5.0).rotated(swing),
                bell_pivot + Vector2(8.0, 11.5).rotated(swing),
                bell_pivot + Vector2(11.5, 18.5).rotated(swing),
                bell_pivot + Vector2(-11.5, 18.5).rotated(swing),
                bell_pivot + Vector2(-8.0, 11.5).rotated(swing),
            ])
            draw_colored_polygon(bell_poly, BRONZE_DARK.lerp(bell_col, 0.72))
            draw_polyline(PackedVector2Array([bell_poly[0], bell_poly[1], bell_poly[2], bell_poly[3], bell_poly[4], bell_poly[5], bell_poly[0]]), BRONZE_DARK, 2.0, false)
            draw_line(bell_pivot + Vector2(-9.5, 16.5).rotated(swing), bell_pivot + Vector2(9.5, 16.5).rotated(swing), bell_col, 1.7, false)
            draw_circle(bell_tip + Vector2(0.0, 2.6).rotated(swing * 1.35), 2.8, BRONZE_DARK)
            draw_circle(bell_tip + Vector2(0.0, 2.6).rotated(swing * 1.35), 1.8, bell_col if station_open else SEAL_AMBER)

            # Crimson silk pull-cord draped beside right column
            draw_polyline(PackedVector2Array([
                Vector2(24.0, capital_y - 1.5),
                Vector2(26.5, -24.0),
                Vector2(25.0, -3.0),
            ]), BRONZE_DARK, 3.0, false)
            draw_polyline(PackedVector2Array([
                Vector2(24.0, capital_y - 1.5),
                Vector2(26.5, -24.0),
                Vector2(25.0, -3.0),
            ]), CORD_CRIMSON, 1.7, false)
            draw_circle(Vector2(25.0, -2.0), 3.0, BRONZE_DARK)
            draw_circle(Vector2(25.0, -2.0), 1.8, BRONZE_HI)

        if not station_open:
            # Heavy forged bronze acoustic mute-clamp locked across the station chime bell
            var clamp_y := -22.0 if station_art_drawn else (bell_pivot.y + 13.5)
            for jaw_side: float in [-1.0, 1.0]:
                var jaw_x := jaw_side * 12.5
                draw_rect(Rect2(jaw_x - 3.0, clamp_y - 6.0, 6.0, 11.0), BRONZE_DARK)
                draw_rect(Rect2(jaw_x - 2.0, clamp_y - 5.0, 4.0, 9.0), CLAMP_IRON)
                draw_rect(Rect2(jaw_x - 1.3, clamp_y - 1.3, 2.6, 2.6), BRONZE_MID)
            draw_rect(Rect2(-14.5, clamp_y - 3.2, 29.0, 6.4), BRONZE_DARK)
            draw_rect(Rect2(-13.2, clamp_y - 2.0, 26.4, 4.0), BRONZE_MID)
            draw_rect(Rect2(-4.2, clamp_y - 4.0, 8.4, 8.0), BRONZE_DARK)
            draw_rect(Rect2(-2.8, clamp_y - 2.6, 5.6, 5.2), SEAL_AMBER)

            # Crossed crimson seal cords lashed across the locked archway with center wax medallion
            var seal_top_l := Vector2(-col_x + 3.0, -26.0)
            var seal_top_r := Vector2(col_x - 3.0, -26.0)
            var seal_bot_l := Vector2(-col_x + 3.0, 14.0)
            var seal_bot_r := Vector2(col_x - 3.0, 14.0)
            var seal_center := Vector2(0.0, -6.0)
            for seg: Array in [[seal_top_l, seal_bot_r], [seal_top_r, seal_bot_l]]:
                draw_line(seg[0], seg[1], SEAL_CRIMSON_DARK, 3.8, false)
                draw_line(seg[0], seg[1], CORD_CRIMSON, 1.9, false)
            draw_circle(seal_center, 6.5, BRONZE_DARK)
            draw_circle(seal_center, 4.8, CORD_CRIMSON)
            draw_circle(seal_center, 2.5, SEAL_AMBER)

        # 5. Layered concentric harmonic bell-wave rings & drifting golden bell-dust motes on departure chime
        var wave_origin := Vector2(0.0, -24.0) if station_art_drawn else (bell_pivot + Vector2(0.0, 14.0))
        if resonance_timer > 0.0:
            var progress := 1.0 - (resonance_timer / RESONANCE_DURATION)
            for ring_idx in range(4):
                var ring_p := clampf(progress * 1.32 - float(ring_idx) * 0.18, 0.0, 1.0)
                if ring_p <= 0.0 or ring_p >= 1.0:
                    continue
                var radius := lerpf(12.0, 78.0, ring_p)
                var alpha := (1.0 - ring_p) * (0.82 if ring_idx % 2 == 0 else 0.56)
                var width := lerpf(2.6, 1.2, ring_p)
                var col := Color(WAVE_GOLD.r, WAVE_GOLD.g, WAVE_GOLD.b, alpha)
                if ring_idx % 2 == 0:
                    draw_arc(wave_origin, radius, -PI * 0.84, -PI * 0.16, 14, col, width, false)
                    draw_arc(wave_origin, radius, PI * 0.16, PI * 0.84, 14, col, width, false)
                else:
                    draw_arc(wave_origin, radius, 0.0, TAU, 20, Color(DUST_GOLD.r, DUST_GOLD.g, DUST_GOLD.b, alpha * 0.62), width * 0.85, false)
            # Drifting golden bell-dust motes blooming gently outward & upward during 0.52s chime
            for mote_i in range(12):
                var mp := clampf(progress * 1.18 - float(mote_i % 4) * 0.07, 0.0, 1.0)
                if mp <= 0.0 or mp >= 1.0:
                    continue
                var angle := float(mote_i) * (TAU / 12.0) + mp * 0.45
                var radial := lerpf(10.0, 48.0 + float((mote_i * 7) % 19), mp)
                var mote_pos := wave_origin + Vector2.from_angle(angle) * radial + Vector2(sin(mp * TAU + float(mote_i)) * 4.0, -mp * 22.0)
                var ma := sin(mp * PI) * 0.88
                var mrad := lerpf(2.5, 1.2, mp)
                draw_circle(mote_pos, mrad * 2.1, Color(WAVE_GOLD.r, WAVE_GOLD.g, WAVE_GOLD.b, ma * 0.30))
                draw_circle(mote_pos, mrad, Color(DUST_GOLD.r, DUST_GOLD.g, DUST_GOLD.b, ma))
        elif station_open and DECORATIVE_MOTION.enabled:
            var breath := 0.18 + 0.09 * sin(lantern_phase * 2.1 + _lantern_seed)
            var subtle := Color(WAVE_GOLD.r, WAVE_GOLD.g, WAVE_GOLD.b, breath)
            draw_arc(wave_origin, 16.5, -PI * 0.28, PI * 0.28, 8, subtle, 1.35, false)
            draw_arc(wave_origin, 16.5, PI * 0.72, PI * 1.28, 8, subtle, 1.35, false)

static func routes() -> Array:
    if definitions.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        definitions = parsed.get("passages", []) if parsed is Dictionary else []
    return definitions.duplicate(true)

static func endpoint(region: String, portal: String) -> Dictionary:
    var current_generation := ROUTES.cached_generation()
    if current_generation < 0:
        return {}
    if connection_generation != current_generation:
        definitions.clear()
        connections.clear()
        connection_generation = current_generation
    if connections.is_empty():
        for passage in routes():
            for side in ["a", "b"]:
                var data: Dictionary = passage[side]
                var other: Dictionary = passage["b" if side == "a" else "a"]
                connections[String(data.region) + ":" + String(data.portal)] = {
                    "passage": passage, "source": data, "target": other,
                    "source_portal": ROUTES.cached_portal(String(data.region), String(data.portal)),
                    "target_portal": ROUTES.cached_portal(String(other.region), String(other.portal))}
    return connections.get(region + ":" + portal, {}).duplicate(true)

static func glyph(region: String, portal: String) -> String:
    var link := endpoint(region, portal)
    if link.is_empty(): return "F"
    var a: Array = link.source_portal.position
    var b: Array = link.target_portal.position
    var source := COORDINATES.to_world(region, Vector2(a[0],a[1]))
    var target := COORDINATES.to_world(String(link.target.region),Vector2(b[0],b[1]))
    return "→" if target.x > source.x else "←"

static func mouth_definition(portal_id: String, region_id: String = "") -> Dictionary:
    if portal_id.is_empty():
        return {}
    for passage in routes():
        for side in ["a", "b"]:
            var data: Dictionary = passage.get(side, {})
            if String(data.get("portal", "")) == portal_id and (region_id.is_empty() or String(data.get("region", "")) == region_id):
                return data.duplicate(true)
    return {}


static func is_bellway_station(region_id: String, data: Dictionary) -> bool:
    var portal_id := String(data.get("id", ""))
    if portal_id.is_empty():
        return false
    if not mouth_definition(portal_id, region_id).is_empty():
        return false
    var target_region := String(data.get("target_config_id", ""))
    if not target_region.is_empty() and not region_id.is_empty() and target_region != region_id:
        return true
    return not portal_id.begins_with("upgrade_")


func bind(owner_host: Node) -> void:
    host = owner_host
    name = "WorldPassage"
    z_index = 0
    sync_region_portals()


func _enter_tree() -> void:
    var tree := get_tree()
    if tree != null and not tree.node_added.is_connected(_on_scene_node_added):
        tree.node_added.connect(_on_scene_node_added)


func _exit_tree() -> void:
    var tree := get_tree()
    if tree != null and tree.node_added.is_connected(_on_scene_node_added):
        tree.node_added.disconnect(_on_scene_node_added)
    # Disconnect even on removal without freeing. The loader independently
    # owns cancellation and completion after the passage leaves the tree.
    _release_arrival_token()


func _on_scene_node_added(node: Node) -> void:
    if node is Area2D and host != null and is_instance_valid(host) and String(node.get_meta("kind", "")) == "world_portal":
        if LEVEL_HOST.of(node) == host:
            _configure_portal_area(node as Area2D)


func sync_region_portals() -> void:
    if host == null or not is_instance_valid(host):
        return
    for child in LEVEL_HOST.children(host):
        if child is Area2D and String(child.get_meta("kind", "")) == "world_portal":
            _configure_portal_area(child as Area2D)


func _configure_portal_area(area: Area2D) -> void:
    if area == null or not is_instance_valid(area) or host == null or not is_instance_valid(host):
        return
    var pdata: Dictionary = area.get_meta("world_portal_data", {})
    if pdata.is_empty():
        return
    var region_id := String(host.config.get("id", "")) if host.get("config") is Dictionary else ""
    var portal_id := String(pdata.get("id", area.name))
    var mouth := mouth_definition(portal_id, region_id)
    if not mouth.is_empty():
        if bool(mouth.get("interact_to_enter", false)) and not bool(pdata.get("interact_to_enter", false)):
            var updated := pdata.duplicate(true)
            updated["interact_to_enter"] = true
            area.set_meta("world_portal_data", updated)
            var wf := area.get_node_or_null("Wayfinding")
            if wf != null:
                wf.interact_to_enter = true
                wf._last_state = []
                wf.queue_redraw()
            var status: Variant = area.get_meta("route_status", {})
            if not (status is Dictionary) or bool(status.get("open", true)):
                var shell: Variant = host.get("ui_shell")
                var key: String = shell._short_binding("interact") if shell != null and is_instance_valid(shell) and shell.has_method("_short_binding") else "F"
                area.set_meta("interaction_label", String(updated.get("label", "旧通路")) + " · %s 通行" % key)
        return
    if is_bellway_station(region_id, pdata):
        var rig := area.get_node_or_null("BellwayStationRig") as BellwayStationRig
        if rig == null:
            rig = BellwayStationRig.new()
            rig.name = "BellwayStationRig"
            area.add_child(rig)
        rig.configure_station(area, region_id, pdata)


func _trigger_active_bellway_departure() -> void:
    if host == null or not is_instance_valid(host):
        return
    var chosen: Area2D = host.get("nearby_interactable") as Area2D
    if chosen == null or not is_instance_valid(chosen) or String(chosen.get_meta("kind", "")) != "world_portal":
        var player_node: Node2D = host.get("player") as Node2D
        if player_node != null and is_instance_valid(player_node):
            var best_d := 160.0
            for child in LEVEL_HOST.children(host):
                if child is Area2D and String(child.get_meta("kind", "")) == "world_portal":
                    var d := player_node.global_position.distance_to((child as Area2D).global_position)
                    if d < best_d:
                        best_d = d
                        chosen = child as Area2D
    if chosen != null and is_instance_valid(chosen):
        var rig := chosen.get_node_or_null("BellwayStationRig") as BellwayStationRig
        if rig != null:
            rig.ring_departure(host)


static func _commit_arrival_shortcut(host_node: Node, shortcut_id: String) -> void:
    if shortcut_id.is_empty() or host_node == null or not is_instance_valid(host_node):
        return
    var flag_key := "world_shortcut_" + shortcut_id
    if not bool(host_node.story_flags.get(flag_key, false)):
        host_node.story_flags[flag_key] = true
        if host_node.has_method("_refresh_world_portals"):
            host_node._refresh_world_portals()
        if host_node.has_method("_save_world"):
            host_node._save_world()

func _release_arrival_token() -> void:
    if arrival_token != null and arrival_token.completed.is_connected(_finish_arrival):
        arrival_token.completed.disconnect(_finish_arrival)
    arrival_token = null

func try_walk_entry() -> void:
    if host != null and is_instance_valid(host) and bool(host.get("world_portal_request_pending")):
        if not _bellway_departed_this_request:
            _bellway_departed_this_request = true
            _trigger_active_bellway_departure()
        return
    _bellway_departed_this_request = false
    if active or settling or host.world_loading or host.chapter_transitioning or host.world_portal_request_pending or not host.active_overlay.is_empty() or host.player.hp <= 0:
        return
    # The parent checks mouths before Player consumes jump input. Respect the
    # same-frame jump intent rather than admitting a still-grounded body first.
    if Input.is_action_pressed("jump"):
        return
    if not failed_departure_action.is_empty():
        if Input.is_action_pressed(failed_departure_action):
            return
        failed_departure_action = ""
    if not ROUTES.cache_is_current():
        host.world_loader.request_manifest_refresh(host)
        return
    for passage in routes():
        for side in ["a", "b"]:
            var data: Dictionary = passage[side]
            if String(data.region) != String(host.config.id):
                continue
            var link := endpoint(String(data.region), String(data.portal))
            var portal: Dictionary = link.get("source_portal", {})
            # A connector on a through route needs a deliberate turn at the sign.
            if portal.is_empty() or bool(portal.get("interact_to_enter", false)) or bool(data.get("interact_to_enter", false)):
                continue
            if not ROUTES.access(portal, host.inventory_counts, host.story_flags).open:
                continue
            var start := Vector2(portal.position[0], portal.position[1])
            var other: Dictionary = passage["b" if side == "a" else "a"]
            var target_portal: Dictionary = link.target_portal
            var target := COORDINATES.to_local(String(data.region), COORDINATES.to_world(String(other.region), Vector2(target_portal.position[0], target_portal.position[1])))
            var direction := signf(target.x - start.x)
            var key: String = "move_right" if direction > 0 else "move_left"
            # A deliberate step through the mouth; standing at it does not travel.
            if host.player.global_position.distance_to(start) < 52 and Input.is_action_pressed(key) and host.player.is_on_floor():
                begin(String(data.portal))
                return

func begin(portal_id: String) -> bool:
    if active or settling or host.world_loading or host.chapter_transitioning or host.world_portal_request_pending or host.world_loader.phase != "idle" or host.player.hp <= 0 or host.player.death_timer > 0:
        return false
    if not ROUTES.cache_is_current():
        host.world_loader.request_manifest_refresh(host)
        return false
    var connection := endpoint(String(host.config.id), portal_id)
    if connection.is_empty():
        return false
    var portal: Dictionary = connection.source_portal
    for candidate in host.config.get("interactives", []):
        if String(candidate.get("id", "")) == portal_id:
            portal = candidate
            break
    if host.player.global_position.distance_to(Vector2(portal.position[0], portal.position[1])) > 100:
        return false
    var status := ROUTES.access(portal, host.inventory_counts, host.story_flags)
    if not status.open:
        host._toast(String(status.hint))
        return false
    destination_id = String(connection.target.region)
    var target: Dictionary = connection.target_portal
    var target_config_path := ROUTES.cached_config_path(destination_id)
    if target.is_empty() or not target.get("position", []) is Array or target.position.size() < 2:
        host._toast("旧路目标入口记录无效。")
        return false
    var entry := Vector2(float(target.position[0]), float(target.position[1]))
    if target_config_path.is_empty() or not entry.is_finite() or not FileAccess.file_exists(target_config_path):
        host._toast("旧路目标区域暂不可用。")
        return false
    # Keep the admitted path so terminal preflight can refresh a stale manifest
    # before validating this destination against the newly published routes.
    destination_config_path = target_config_path
    route = connection.passage.duplicate(true)
    source_id = String(host.config.id)
    source_point = Vector2(portal.position[0], portal.position[1])
    destination_point = COORDINATES.to_local(source_id, COORDINATES.to_world(destination_id, entry))
    # Directional mouth entry may begin up to 52px before the marker. Measure
    # reversal from that actual entry as well, so a normal forward approach
    # cannot be mistaken for an immediate walk back out of the connector.
    var direction := signf(destination_point.x - source_point.x)
    return_progress = minf(-30.0, direction * (host.player.global_position.x - source_point.x) - 30.0)
    # Cancel geometry-bound actions and settle heal refunds before checkpointing.
    var speed: Vector2 = host.player.velocity
    host.player.prepare_region_handoff()
    host._close_overlays()
    if not host.world_loader.checkpoint_departure(host):
        # Walking tests the mouth every physics frame. Retry on the next
        # deliberate step instead of repeating failed writes while held.
        failed_departure_action = "move_right" if direction > 0 else "move_left"
        host.player.velocity = speed
        host._toast(host.world_loader.last_error)
        return false
    failed_departure_action = ""
    source_portal_id = portal_id
    source_unlock_shortcut_id = String(portal.get("unlock_shortcut_id", ""))
    original_layer = host.player.collision_layer
    original_mask = host.player.collision_mask
    host.player.collision_layer = TRANSIT_LAYER
    host.player.collision_mask = TRANSIT_LAYER
    host.player.velocity = speed
    _freeze_current_region()
    _draw_above_region()
    _build_tube()
    retry_blocked = false
    active = true
    _show_direction_cue()
    host.world_loading = true # source Area signals and saves remain inert
    staged = staging_enabled and String(route.get("id", "")) in STAGED_PASSAGES and host.world_loader.phase == "idle"
    staged_wait_frames = 0
    if staged:
        # Runs across the frames of the walk; the terminal checks its phase.
        host.world_loader.stage_region_async(host, destination_config_path, entry)
    sync_until = Engine.get_physics_frames() + 1
    previous_position = host.player.global_position
    travelled = 0
    last_result = {}
    _camera_bounds()
    host.player.reset_camera_after_arrival()
    return true

func _build_tube() -> void:
    var a := source_point if source_point.x < destination_point.x else destination_point
    var b := destination_point if source_point.x < destination_point.x else source_point
    var floor_a := a + Vector2(0, 40)
    var floor_b := b + Vector2(0, 40)
    var dx := b.x - a.x
    var horizontal := absf(dx) >= 1.0
    var length := absf(dx) if horizontal else 1.0
    var slope := (floor_b.y - floor_a.y) / length if horizontal else 0.0
    var cap_a := floor_a - Vector2(96, 96 * slope)
    var cap_b := floor_b + Vector2(96, 96 * slope)
    var theme := String(route.get("material", "moss_cavern"))
    var stone_material := ROCK.for_theme(theme)
    support_material = ShaderMaterial.new()
    support_material.shader = SUPPORT_SHADER
    support_material.set_shader_parameter("stone_atlas", stone_material.get_shader_parameter("stone_atlas"))
    support_material.set_shader_parameter("tile_size", stone_material.get_shader_parameter("tile_size"))
    rear_wall = Node2D.new()
    rear_wall.name = "PassageRearWall"
    rear_wall.z_index = -20
    add_child(rear_wall)
    var backdrop := ROCK.face(rear_wall, PackedVector2Array([a + Vector2(-640, -600), b + Vector2(640, -600), b + Vector2(640, 500), a + Vector2(-640, 500)]), theme)
    backdrop.color = Color(0.24, 0.32, 0.30)
    backdrop.z_index = -5
    var body := StaticBody2D.new()
    body.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
    body.collision_layer = TRANSIT_LAYER
    body.collision_mask = 0
    add_child(body)
    # Two continuous polygon faces, one material throughout each structure.
    for points in [PackedVector2Array([cap_a, cap_b, cap_b + Vector2(0,400), cap_a + Vector2(0,400)]),
        PackedVector2Array([cap_a + Vector2(0,-580), cap_b + Vector2(0,-580), cap_b + Vector2(0,-260), cap_a + Vector2(0,-260)])]:
        var collision := CollisionPolygon2D.new()
        collision.polygon = points
        body.add_child(collision)
    # Independent authored silhouettes; collision polygons remain authoritative.
    var edge_a := floor_a-Vector2(640,640*slope)
    var edge_b := floor_b+Vector2(640,640*slope)
    var floor_face := ROCK.authored_edge(self,edge_a,edge_b,theme,false)
    floor_face.z_index = -5
    var ceiling_face := ROCK.authored_edge(self,edge_a-Vector2(0,260),edge_b-Vector2(0,260),theme,true)
    ceiling_face.z_index = -5
    for point in [cap_a + Vector2(0,-130), cap_b + Vector2(0,-130)]:
        var cap := CollisionShape2D.new()
        var shape := RectangleShape2D.new()
        shape.size = Vector2(16, 260)
        cap.shape = shape
        cap.position = point
        body.add_child(cap)
    for index in range(int(maxf(0.0, dx) / 640.0) + 1):
        var x := a.x + index * 640.0
        var t := clampf((x - a.x) / length, 0.0, 1.0) if horizontal else 0.0
        var y := lerpf(floor_a.y, floor_b.y, t)
        # Raised rear-wall foot, separated from the playable foreground lane.
        _painted_ornament("MossWallPilaster_%d" % index, SUPPORT_REGION,
            Vector2(x, y - 52), 208.0, "support", true)
        if horizontal and x + 320.0 < b.x:
            var lamp_t := clampf((x + 320.0 - a.x) / length, 0.0, 1.0)
            var lamp_y := lerpf(floor_a.y, floor_b.y, lamp_t)
            _painted_ornament("DrainpipeLantern_%d" % index, LANTERN_REGION,
                Vector2(x + 320.0, lamp_y - 246), 98.0, "lantern", false)
    # Continuous rear-wall plinth covers the pilaster feet 56px above the lane.
    var plinth := ROCK.face(rear_wall, PackedVector2Array([
        edge_a + Vector2(0,-56), edge_b + Vector2(0,-56),
        edge_b, edge_a]), theme)
    plinth.name = "RearWallPlinth"
    plinth.color = Color(0.19, 0.25, 0.23)
    plinth.z_index = 2
    # Sideways travel ends here; rear-wall ornaments are never entrances.
    var direction := 1.0 if destination_point.x >= source_point.x else -1.0
    _endpoint_marker(source_point, source_id, -direction)
    _endpoint_marker(destination_point, destination_id, direction)
    _build_landing_support()

func _build_landing_support() -> void:
    landing_support_key = ""
    # Borrow only numeric geometry from a published, matching landing lease.
    # The detached cached body remains owned by prefetch until normal adoption.
    var pref: RefCounted = host.world_prefetch
    if pref == null or not pref.synchronize_route_cache():
        return
    if not pref.configs.has(destination_id) or not pref.entities.has(destination_id):
        return
    var cache: Dictionary = pref.configs[destination_id]
    var request: Dictionary = pref.desired.get(destination_id, {})
    var record: Dictionary = pref.entities[destination_id]
    var target := COORDINATES.to_local(destination_id, COORDINATES.to_world(source_id, destination_point))
    if cache.get("prepared", {}).is_empty() or request.is_empty() or cache.get("stamp", -1) != FileAccess.get_modified_time(String(request.get("path", ""))):
        return
    if not target.is_finite() or record.get("entry", Vector2.INF).distance_to(target) > 1.0 or request.get("entry", Vector2.INF).distance_to(target) > 1.0:
        return
    var window := Rect2(target - Vector2(128, 80), Vector2(256, 240))
    var offset := COORDINATES.to_local(source_id, COORDINATES.to_world(destination_id, Vector2.ZERO))
    for key in record.collisions:
        if not String(key).begins_with("terrain:"):
            continue
        var data: Dictionary = record.collisions[key].data
        if not Geometry2D.is_point_in_polygon(target + Vector2(0, 50), data.polygon):
            continue
        var clips := Geometry2D.intersect_polygons(data.polygon, PackedVector2Array([window.position, Vector2(window.end.x, window.position.y), window.end, Vector2(window.position.x, window.end.y)]))
        if clips.is_empty():
            continue
        var support := StaticBody2D.new()
        support.name = "PassageLanding"
        support.position = offset
        support.collision_layer = TRANSIT_LAYER
        support.collision_mask = 0
        for clip in clips:
            var shape := CollisionPolygon2D.new()
            shape.polygon = clip
            # Clipping an otherwise continuous floor creates artificial vertical
            # cut edges. During transit only its landing face participates: a
            # subpixel tube slope must not catch the player on that cut edge.
            # Normal adoption retains the destination's original solid geometry.
            shape.one_way_collision = true
            shape.one_way_collision_margin = 2.0
            support.add_child(shape)
        support.set_meta("passage_landing_support", true)
        add_child(support)
        landing_support_key = String(key)
        return
    for key in record.bodies:
        var data: Dictionary = record.bodies[key].data
        if String(data.get("collision_role", "")) in ["decorative", "no_collision"]:
            continue
        var value: Array = data.rect
        var bounds := Rect2(value[0], value[1], value[2], value[3])
        if not bounds.has_point(target + Vector2(0, 50)):
            continue
        var support := PLATFORM_BODY.create("PassageLanding", bounds.intersection(window), String(data.get("collision_role", "")), String(data.get("material", "")))
        support.position += offset
        support.collision_layer = TRANSIT_LAYER
        support.collision_mask = 0
        for shape in support.get_children():
            if shape is CollisionShape2D:
                shape.one_way_collision = true
                shape.one_way_collision_margin = 2.0
        support.set_meta("passage_landing_support", true)
        add_child(support)
        landing_support_key = String(key)
        return

func _endpoint_marker(point: Vector2, region_id: String, direction: float) -> void:
    var marker := WAYFINDING.new()
    marker.name = "Endpoint_" + region_id
    marker.symbol = WAYFINDING.region_symbol(region_id)
    marker.physical_sign = true
    marker.mount = "lantern" if region_id.contains("ch02") else "stone"
    marker.direction = Vector2(direction, 0)
    marker.position = point + Vector2(-160 * direction, 56)
    marker.z_index = -3
    add_child(marker)

func _painted_ornament(node_name: String, region: Rect2, anchor: Vector2,
        height: float, kind: String, bottom_anchor: bool) -> void:
    if ornament_texture == null:
        ornament_texture = load(DECOR_ATLAS) as Texture2D
    if ornament_texture == null:
        push_error("Missing painted drainpipe ornaments")
        return
    var frame := AtlasTexture.new()
    frame.atlas = ornament_texture
    frame.region = region
    frame.filter_clip = true
    var sprite := Sprite2D.new()
    sprite.name = node_name
    sprite.texture = frame
    sprite.centered = false
    # Recessed wall ornament; preserve the authored aspect ratio.
    sprite.scale = Vector2.ONE * height / region.size.y
    sprite.position = anchor - Vector2(region.size.x * sprite.scale.x * 0.5,
        height if bottom_anchor else 0.0)
    # Child of the rear wall, behind its plinth and the entire gameplay plane.
    sprite.z_index = 1
    if kind == "support":
        sprite.material = support_material
    else:
        sprite.modulate = Color(0.42, 0.50, 0.37)
    sprite.set_meta("passage_ornament", kind)
    sprite.set_meta("original_map_asset", DECOR_ATLAS)
    rear_wall.add_child(sprite)

static func is_text_free_cue(cue: Node2D) -> bool:
    if cue == null or not cue.physical_sign or cue.interact_to_enter or cue.is_processing():
        return false
    if not cue.interaction_caption.is_empty() or not cue.key_hint.is_empty():
        return false
    for child in cue.get_children():
        if child is Label or child is CanvasLayer:
            return false
    return true


func _entry_direction() -> Vector2:
    var delta := destination_point - source_point
    if absf(delta.x) >= absf(delta.y):
        return Vector2(1.0 if delta.x >= 0.0 else -1.0, 0.0)
    return Vector2(0.0, 1.0 if delta.y >= 0.0 else -1.0)


## Replace the frozen portal caption with one temporary bronze sign. Passage
## guidance stays in-world and readable without a HUD or a specific device.
func _show_direction_cue() -> void:
    if is_instance_valid(passage_cue):
        remove_child(passage_cue)
        passage_cue.queue_free()
        passage_cue = null
    cue_entry_point = host.player.global_position
    var entry_dir := _entry_direction()
    var offset := entry_dir * 104.0
    var delta := destination_point - source_point
    if entry_dir.x != 0.0 and absf(delta.x) > 0.001:
        offset.y = offset.x * (delta.y / delta.x)
    var sign := WAYFINDING.new()
    sign.name = "PassageEntryCue"
    sign.symbol = WAYFINDING.region_symbol(destination_id)
    sign.physical_sign = true
    sign.mount = "wall"
    sign.direction = entry_dir
    sign.position = cue_entry_point + offset + Vector2(0.0, 1.0)
    sign.z_index = WAYFINDING.CAPTION_Z
    add_child(sign)
    # This sign is not an interactable and has no source area to poll.
    sign.set_process(false)
    passage_cue = sign


func _update_direction_cue(player_position: Vector2) -> void:
    if not is_instance_valid(passage_cue) or not passage_cue.visible:
        return
    var entry_dir := _entry_direction()
    if (player_position - cue_entry_point).dot(entry_dir) >= CUE_CLEAR_DISTANCE:
        passage_cue.hide()


func _camera_bounds() -> void:
    var left := floori(minf(source_point.x, destination_point.x) - 640)
    var right := ceili(maxf(source_point.x, destination_point.x) + 640)
    var top := floori(minf(source_point.y, destination_point.y) - 560)
    var bottom := ceili(maxf(source_point.y, destination_point.y) + 440)
    host.player.configure_camera_focus(Rect2(left, top, right - left, bottom - top))

func step() -> void:
    if not active or settling:
        return
    var point: Vector2 = host.player.global_position
    travelled += point.distance_to(previous_position)
    previous_position = point
    _update_direction_cue(point)
    var direction := signf(destination_point.x - source_point.x)
    if retry_blocked and (absf(point.x - destination_point.x) > 128 or Input.is_action_just_pressed("move_right" if direction > 0 else "move_left")):
        retry_blocked = false
    if Input.is_action_just_pressed("close_overlay"):
        # The same edge may still be visible to the host's idle input pass.
        host.world_passage_close_consumed = true
        _return_to_source(true)
    elif host.player.hp <= 0 or point.y > maxf(source_point.y, destination_point.y) + 80:
        _return_to_source(true)
    elif direction * (point.x - source_point.x) < return_progress:
        _return_to_source(false)
    elif not retry_blocked and direction * (point.x - destination_point.x) >= 0:
        settling = true
        _arrive()

func _arrive() -> void:
    var world_point := COORDINATES.to_world(source_id, host.player.global_position)
    terminal_world_point = world_point
    var entry := COORDINATES.to_local(destination_id, world_point)
    if staged and host.world_loader.phase in ["staging", "staged"]:
        _arrive_staged(entry)
        return
    staged = false
    # Keep the tube until target construction commits. The source remains the
    # saved checkpoint on cancellation/error; no half-built destination is saved.
    # Keep the player on TRANSIT collision and the host input gate closed while
    # the loader performs its budgeted target preflight. No source handoff occurs
    # until that preflight succeeds.
    host.world_loading = true
    # Keep the terminal position fixed while the loader validates/builds. Input
    # held towards the exit cannot move the body off the finite tube during IO.
    arrival_previous_player_mode = host.player.process_mode
    host.player.process_mode = Node.PROCESS_MODE_DISABLED
    arrival_token = host.world_loader.request_passage_transition(host, destination_config_path, entry, source_point)
    if arrival_token == null or arrival_token.finished:
        _finish_arrival()
        return
    # A synchronous signal preserves the loader's atomic publishing boundary,
    # even while the host is disabled. No scene-owned coroutine retains token.
    arrival_token.completed.connect(_finish_arrival, CONNECT_ONE_SHOT)

## The hidden destination takes over. Until its build has finished the player
## stands at the terminal; the wait is counted so it can be measured.
func _arrive_staged(entry: Vector2) -> void:
    host.world_loading = true
    arrival_previous_player_mode = host.player.process_mode
    host.player.process_mode = Node.PROCESS_MODE_DISABLED
    staged_wait_started = Time.get_ticks_usec()
    _await_staged(weakref(self), host.world_loader, entry)


## Static so no coroutine is owned by the passage node: a freed passage or host
## simply ends the wait. Loader frames are woken by its shutdown.
static func _await_staged(passage_ref: WeakRef, loader: RefCounted, entry: Vector2) -> void:
    var tree: SceneTree = Engine.get_main_loop()
    while loader.phase == "staging" and not loader.shutting_down:
        var waiting: Variant = passage_ref.get_ref()
        if waiting == null:
            return
        waiting.staged_wait_frames += 1
        await loader._frame_signal(tree)
    var passage: Variant = passage_ref.get_ref()
    if passage == null or loader.shutting_down or not passage.is_inside_tree() or passage.is_queued_for_deletion() or not is_instance_valid(passage.host) or not passage.host.is_inside_tree() or passage.host.is_queued_for_deletion():
        return
    _handover_staged(passage_ref, entry)


static func _handover_staged(passage_ref: WeakRef, entry: Vector2) -> void:
    var passage: Variant = passage_ref.get_ref()
    if passage == null or not passage.is_inside_tree() or passage.is_queued_for_deletion() or not is_instance_valid(passage.host) or not passage.host.is_inside_tree() or passage.host.is_queued_for_deletion():
        return
    var host_node: Node = passage.host
    var loader: RefCounted = host_node.world_loader
    var waited_usec: int = Time.get_ticks_usec() - int(passage.staged_wait_started)
    if loader.phase != "staged":
        # The hidden build failed: load the destination the ordinary way.
        passage.staged = false
        host_node.player.process_mode = passage.arrival_previous_player_mode
        passage._arrive()
        return
    var ok: bool = await loader.handover_staged_async(host_node, entry)
    passage = passage_ref.get_ref()
    if passage == null or loader.shutting_down or not passage.is_inside_tree() or passage.is_queued_for_deletion() or not is_instance_valid(host_node) or not host_node.is_inside_tree() or host_node.is_queued_for_deletion():
        return
    loader.last_transition["terminal_wait_frames"] = passage.staged_wait_frames
    loader.last_transition["terminal_wait_usec"] = waited_usec
    host_node.player.process_mode = passage.arrival_previous_player_mode
    if not ok:
        passage.staged = false
        passage._arrive()
        return
    var world_point: Vector2 = passage.terminal_world_point
    var arrival_shortcut: String = passage.source_unlock_shortcut_id
    passage.last_result = {"arrived": true, "distance": passage.travelled, "world_position": world_point, "landing_support": passage.landing_support_key,
        "staged": true, "terminal_wait_frames": passage.staged_wait_frames}
    host_node.player.collision_layer = passage.original_layer
    host_node.player.collision_mask = passage.original_mask
    passage._clear()
    _commit_arrival_shortcut(host_node, arrival_shortcut)
    passage.sync_region_portals()
    host_node._configure_player_camera()
    host_node.player.reset_camera_after_arrival()


func _finish_arrival() -> void:
    var ok: bool = arrival_token != null and arrival_token.succeeded
    _release_arrival_token()
    if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(host) or not host.is_inside_tree() or host.is_queued_for_deletion() or (host.world_loader != null and host.world_loader.shutting_down):
        return
    var world_point := terminal_world_point
    host.player.process_mode = arrival_previous_player_mode
    if ok:
        var arrival_shortcut := source_unlock_shortcut_id
        last_result = {"arrived": true, "distance": travelled, "world_position": world_point, "landing_support": landing_support_key}
        # The loader snapshots collision after preflight, which is TRANSIT while
        # riding the passage. Restore the source player's normal collision at
        # the same non-yielding arrival boundary before retiring the tube.
        host.player.collision_layer = original_layer
        host.player.collision_mask = original_mask
        _clear()
        _commit_arrival_shortcut(host, arrival_shortcut)
        sync_region_portals()
        host._configure_player_camera()
        host.player.reset_camera_after_arrival()
    else:
        # Existing loader restores source state. Resume the physical terminal so
        # the player can walk back or retry without skipping the connector.
        var still_frozen := false
        for record in frozen:
            if is_instance_valid(record.node):
                still_frozen = true
        if not still_frozen:
            _freeze_current_region()
        host.player.global_position = COORDINATES.to_local(source_id, world_point)
        host.player.collision_layer = TRANSIT_LAYER
        host.player.collision_mask = TRANSIT_LAYER
        host.world_loading = true
        settling = false
        retry_blocked = true
        # Move only one step inward to avoid immediately retrying a cancelled load.
        host.player.global_position.x -= signf(destination_point.x - source_point.x) * 32
        sync_until = Engine.get_physics_frames() + 1
        _camera_bounds()
        host.player.reset_camera_after_arrival()

## The source region stops simulating but stays on screen behind the tube, so
## walking into a mouth keeps the room in view (W00 stage 6). Only what would
## read as wrong when frozen is hidden: the HUD/dialog layers and enemies.
func _freeze_current_region() -> void:
    _suppress_source_portal_caption()
    frozen.clear()
    var wall := LEVEL_HOST.find(host, "CaveVerticalWallDressing")
    # Region nodes one by one: the persistent container itself is never frozen,
    # so the destination built into it starts live, as fresh host children did.
    for node in LEVEL_HOST.children(host):
        if node == self or node == host.player or node == host.get("world_cinema_grade"):
            continue
        var record := {"node": node, "mode": node.process_mode}
        node.process_mode = Node.PROCESS_MODE_DISABLED
        if node is CanvasLayer or ((node is CanvasItem) and _hidden_in_transit(node)):
            record["visible"] = node.visible
            node.visible = false
        elif node == host.cave_world or node == wall:
            record["z_index"] = node.z_index
            node.z_index -= FROZEN_ROCK_OFFSET
        frozen.append(record)


func _suppress_source_portal_caption() -> void:
    _restore_source_portal_caption()
    if source_portal_id.is_empty():
        return
    var portal := LEVEL_HOST.find(host, NodePath(source_portal_id))
    var wayfinding := portal.get_node_or_null("Wayfinding") as Node2D if portal != null else null
    if wayfinding == null:
        return
    wayfinding.nearby = false
    wayfinding.key_hint = ""
    wayfinding.interaction_caption = ""
    wayfinding._last_state = []
    wayfinding.self_modulate.a = float(wayfinding.distant_sign_alpha()) if wayfinding.has_method("distant_sign_alpha") else WAYFINDING.DISTANT_SIGN_ALPHA
    wayfinding.queue_redraw()
    var caption := wayfinding.get_node_or_null("Caption") as Node2D
    if caption == null and wayfinding.has_method("_caption_layer"):
        caption = wayfinding._caption_layer() as Node2D
    if is_instance_valid(caption):
        suppressed_caption = caption
        suppressed_caption_visible = caption.visible
        caption.hide()
        caption.queue_redraw()


func _restore_source_portal_caption() -> void:
    if is_instance_valid(suppressed_caption):
        suppressed_caption.visible = suppressed_caption_visible
        suppressed_caption.queue_redraw()
    suppressed_caption = null
    suppressed_caption_visible = false


static func _hidden_in_transit(node: Node) -> bool:
    return node.is_in_group("enemy") or node.is_in_group("boss") or node.is_in_group("hostile_attack") or node.is_in_group("player_combat_effect") or node.is_in_group("player_snare_field")


## The tube draws over the frozen room at its mouth, and under the player.
func _draw_above_region() -> void:
    var region: Node = host.region_root
    if is_instance_valid(region) and get_index() < region.get_index():
        host.move_child(self, region.get_index())

func _return_to_source(cancelled: bool) -> void:
    host.player.prepare_region_handoff()
    if staged:
        staged = false
        host.world_loader.cancel_staging()
    if cancelled:
        host.player.global_position = source_point
    for record in frozen:
        var node: Variant = record.node
        if is_instance_valid(node):
            node.process_mode = record.mode
            if record.has("visible"):
                node.visible = bool(record.visible)
            if record.has("z_index"):
                node.z_index = int(record.z_index)
    host.player.collision_layer = original_layer
    host.player.collision_mask = original_mask
    host.world_loading = false
    last_result = {"arrived": false, "cancelled": cancelled, "distance": travelled}
    _clear()
    host._configure_player_camera()
    host.player.reset_camera_after_arrival()
    host.nearby_interactable = null
    host._save_world()

func _clear() -> void:
    _release_arrival_token()
    active = false
    settling = false
    frozen.clear()
    _restore_source_portal_caption()
    source_portal_id = ""
    source_unlock_shortcut_id = ""
    passage_cue = null
    cue_entry_point = Vector2.ZERO
    ornament_texture = null
    support_material = null
    rear_wall = null
    landing_support_key = ""
    for child in get_children():
        remove_child(child)
        child.queue_free()
