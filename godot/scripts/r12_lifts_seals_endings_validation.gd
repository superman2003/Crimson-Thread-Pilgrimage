extends SceneTree
## WP-R12-5 validation:
## - Six-biome CaveLift rotating crown & tension pulley sheaves, exact inverse
##   counterweight travel, swaying transit lantern, 0.22s arrival latch gleam,
##   exact 132x22 physical deck collider (zero extra colliders), and reduced motion.
## - Eight distinct hand-crafted AbilityGateSign engraved seal reliefs inside an
##   octagonal bronze medallion while preserving NEAR = 112.0 & caption mutex.
## - Three monumental Silent Crown EndingGateCraft destiny portals with distinct
##   heraldry and exact elapsed freeze under overlays, world_loading, death, and
##   reduced motion.

const CAVE_LIFT := preload("res://scripts/cave_lift.gd")
const GATE_SIGN := preload("res://scripts/ability_gate_sign.gd")
const ENDING_GATES := preload("res://scripts/ending_gates.gd")
const MOTION := preload("res://scripts/decorative_motion.gd")
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const INK_ART := preload("res://scripts/world_structural_ink_art.gd")
const AUDIO_RETIREMENT := preload("res://scripts/audio_retirement.gd")

const BIOMES := [
    "moss_cavern",
    "rain_foundry",
    "salt_archive",
    "string_greenhouse",
    "obsidian_pilgrim",
    "silent_crown",
]

const EIGHT_ABILITIES := [
    "thread_dash",
    "silk_wall_grip",
    "echo_hook",
    "double_thread_jump",
    "thorn_downstrike",
    "lantern_phase",
    "crown_resonance",
    "bell_guard",
]

var checks := 0
var failures: Array[String] = []


class RiderStub extends CharacterBody2D:
    var hp := 5


class HostStub extends Node2D:
    var player: RiderStub
    var active_overlay := ""
    var world_loading := false
    var chapter_transitioning := false
    var theme := "moss_cavern"
    var current_target: Node = null
    var inventory_counts: Dictionary = {}
    var sfx_played: Array[String] = []

    func _init() -> void:
        player = RiderStub.new()
        player.collision_layer = 2
        player.collision_mask = 1
        var col := CollisionShape2D.new()
        var shape := RectangleShape2D.new()
        shape.size = Vector2(34.0, 80.0)
        col.shape = shape
        col.position = Vector2(0.0, -40.0)
        player.add_child(col)
        add_child(player)

    func _art_theme_id() -> String:
        return theme

    func _play_sfx(key: String, _db: float = -7.0) -> void:
        sfx_played.append(key)


class SignHostStub extends HostStub:
    func interaction_target() -> Node:
        return current_target


func _initialize() -> void:
    call_deferred("_run")


func _check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)
        push_error("R12_LIFTS_SEALS_ENDINGS FAIL: " + label)


func _count_colliders(node: Node) -> int:
    var total := 1 if (node is CollisionShape2D or node is CollisionPolygon2D) else 0
    for child in node.get_children():
        total += _count_colliders(child)
    return total


func _verify_cave_lifts() -> void:
    INK_ART.reset_diagnostics()
    var saved_motion := MOTION.enabled
    MOTION.enabled = true

    var host := HostStub.new()
    root.add_child(host)
    host.player.global_position = Vector2(360.0, 420.0)

    for biome: String in BIOMES:
        host.theme = biome
        var lift: Node2D = CAVE_LIFT.new()
        host.add_child(lift)
        lift.configure({"id": "r12_lift_" + biome, "x": 360.0, "top_y": 140.0, "bottom_y": 420.0, "speed": 280.0}, host)
        lift.set_physics_process(false)

        # 1. Exact 132x22 physical deck collider and zero extra colliders across the lift subtree.
        var basket: AnimatableBody2D = lift.basket
        var total_colliders := _count_colliders(lift)
        var deck_col: CollisionShape2D = null
        for child in basket.get_children():
            if child is CollisionShape2D:
                deck_col = child as CollisionShape2D
        var deck_rect := deck_col.shape as RectangleShape2D if deck_col != null else null
        _check(total_colliders == 1 and deck_rect != null and deck_rect.size == Vector2(132.0, 22.0) and deck_col.position == Vector2(0.0, 11.0),
            "%s lift keeps exact 132x22 deck collider at (0, 11) with zero extra colliders" % biome)

        var cab_art: Node2D = basket.get_node_or_null("LiftCabArt") as Node2D
        _check(cab_art != null and cab_art.get_child_count() == 0,
            "%s LiftCabArt mounts with zero child nodes" % biome)

        # 2. Deterministic pulley wheel rotation & exact inverse counterweight formula (top_y + bottom_y - basket.y).
        for sample_y: float in [420.0, 310.0, 220.0, 140.0]:
            basket.position.y = sample_y
            var expected_cw: float = lift.top_y + lift.bottom_y - sample_y
            var expected_crown_ang: float = sample_y / CAVE_LIFT.CROWN_PULLEY_RADIUS
            var expected_bottom_ang: float = sample_y / CAVE_LIFT.BOTTOM_TENSION_RADIUS
            _check(is_equal_approx(lift.counterweight_y(), expected_cw),
                "%s counterweight y=%.1f matches inverse top_y+bottom_y-basket.y=%.1f" % [biome, lift.counterweight_y(), expected_cw])
            _check(is_equal_approx(lift.pulley_wheel_angle(CAVE_LIFT.CROWN_PULLEY_RADIUS), expected_crown_ang)
                and is_equal_approx(lift.pulley_wheel_angle(CAVE_LIFT.BOTTOM_TENSION_RADIUS), expected_bottom_ang),
                "%s pulley wheel angles advance deterministically with basket.position.y=%.1f" % [biome, sample_y])
        basket.position.y = 420.0
        lift.queue_redraw()
        await process_frame
        await process_frame
        _check(int(INK_ART.biome_pass_records.get("lift_cab:" + biome, 0)) >= 1
            and int(INK_ART.biome_pass_records.get("lift_shaft:" + biome, 0)) >= 1,
            "%s lift executes both cab and shaft architectural draw passes" % biome)

        # 3. Transit lantern sway, arrival latch gleam on docking at top_y and bottom_y, and reduced-motion settle.
        if biome == "silent_crown":
            host.player.global_position = Vector2(360.0, 420.0)
            host.player.velocity = Vector2.ZERO
            _check(lift.request(host.player.global_position) and lift.moving,
                "silent_crown lift starts upward service")
            var peak_sway := 0.0
            var peak_glow := 0.0
            var docked_top := false
            for _step in 80:
                lift._physics_process(0.02)
                if lift.moving:
                    peak_sway = maxf(peak_sway, absf(float(cab_art.lantern_angle)))
                    peak_glow = maxf(peak_glow, float(cab_art.lantern_glow_boost))
                else:
                    docked_top = true
                    break
            _check(docked_top and is_equal_approx(basket.position.y, lift.top_y),
                "silent_crown lift docks cleanly at top_y")
            _check(peak_sway > 0.02 and peak_glow > 0.4,
                "transit lantern sways (%.3f) and swells warm glow (%.2f) while moving" % [peak_sway, peak_glow])
            _check(is_equal_approx(lift.dock_gleam_remaining(), CAVE_LIFT.DOCK_GLEAM_DURATION),
                "docking at top_y triggers exact 0.22s brass latch-lock gleam")
            await process_frame
            # Step beyond 0.22s so latch gleam decays and lantern damps smoothly to vertical rest.
            for _settle in 60:
                lift._physics_process(0.04)
            _check(is_zero_approx(lift.dock_gleam_remaining()) and is_zero_approx(float(cab_art.lantern_angle)),
                "dock latch gleam expires cleanly and lantern damps back to 0.0 vertical rest")

            # Descend to bottom_y and confirm docking gleam fires at lower landing too.
            _check(lift.request(host.player.global_position) and lift.moving,
                "silent_crown lift starts downward service")
            var docked_bottom := false
            for _step_d in 80:
                lift._physics_process(0.02)
                if not lift.moving:
                    docked_bottom = true
                    break
            _check(docked_bottom and is_equal_approx(basket.position.y, lift.bottom_y)
                and is_equal_approx(lift.dock_gleam_remaining(), CAVE_LIFT.DOCK_GLEAM_DURATION),
                "docking at bottom_y triggers exact 0.22s brass latch-lock gleam")

            # Reduced motion: lantern angle MUST immediately settle and stay strictly 0.0 even while moving.
            _check(lift.request(host.player.global_position) and lift.moving,
                "silent_crown lift starts transit for reduced-motion check")
            lift._physics_process(0.08)
            _check(absf(float(cab_art.lantern_angle)) > 0.005,
                "lantern builds sway prior to reduced-motion toggle")
            MOTION.enabled = false
            for _rm in 8:
                lift._physics_process(0.04)
                _check(is_zero_approx(float(cab_art.lantern_angle)),
                    "DECORATIVE_MOTION.enabled = false holds cab transit lantern angle at exact 0.0")
            MOTION.enabled = true

        lift.queue_free()
        await process_frame

    host.queue_free()
    await process_frame
    MOTION.enabled = saved_motion


func _verify_ability_gate_signs() -> void:
    var saved_motion := MOTION.enabled
    MOTION.enabled = true
    _check(is_equal_approx(GATE_SIGN.NEAR, 112.0),
        "AbilityGateSign preserves exact NEAR = 112.0 radius")
    _check(GATE_SIGN.GLYPHS.size() == 8,
        "AbilityGateSign registers all 8 core abilities")

    var seen_signatures: Dictionary = {}
    for ability_id: String in EIGHT_ABILITIES:
        _check(GATE_SIGN.GLYPHS.has(ability_id),
            "AbilityGateSign.GLYPHS contains %s" % ability_id)
        var geom: Dictionary = GATE_SIGN.glyph_geometry(ability_id, 0.76)
        var prim_count: int = geom.polygons.size() + geom.polylines.size() + geom.lines.size() + geom.arcs.size() + geom.circles.size()
        _check(prim_count >= 4,
            "AbilityGateSign heraldic relief for %s contains rich non-empty procedural geometry (%d primitives)" % [ability_id, prim_count])
        var sig := JSON.stringify({
            "p": str(geom.polygons),
            "pl": str(geom.polylines),
            "l": str(geom.lines),
            "a": str(geom.arcs),
            "c": str(geom.circles),
        })
        seen_signatures[sig] = ability_id
    _check(seen_signatures.size() == 8,
        "all 8 ability seal reliefs have pairwise distinct procedural geometry (%d/8)" % seen_signatures.size())

    var host := SignHostStub.new()
    root.add_child(host)
    var target_stub := Node2D.new()
    host.add_child(target_stub)
    var sign: Node2D = GATE_SIGN.new()
    sign.host = host
    sign.ability_name = "绯线冲刺"
    sign.position = Vector2(260.0, 220.0)
    host.add_child(sign)
    sign.set_process(false)

    # Render each of the 8 abilities live both distant (>112px) and near (<=112px) to exercise _draw().
    for ability_id: String in EIGHT_ABILITIES:
        sign.ability = ability_id
        host.current_target = null
        host.player.global_position = sign.global_position + Vector2(130.0, 0.0)
        sign._process(0.05)
        _check(not sign.nearby, "%s sign remains recessed outside 112px" % ability_id)
        host.player.global_position = sign.global_position + Vector2(-80.0, 20.0)
        sign._process(0.05)
        _check(sign.nearby and not sign.is_caption_suppressed(),
            "%s sign awakens inside 112px without active interaction target" % ability_id)
        sign.queue_redraw()
        await process_frame

    # Shimmer clock advances while nearby & clear, and freezes cleanly under reduced motion.
    var shimmer_start := float(sign.get("_shimmer_elapsed"))
    sign._process(0.06)
    var shimmer_live := float(sign.get("_shimmer_elapsed"))
    _check(shimmer_live > shimmer_start,
        "awakened octagonal seal filigree advances shimmer when DECORATIVE_MOTION is enabled")
    MOTION.enabled = false
    sign._process(0.08)
    _check(is_equal_approx(float(sign.get("_shimmer_elapsed")), shimmer_live),
        "DECORATIVE_MOTION.enabled = false freezes seal shimmer cleanly")
    MOTION.enabled = true

    # Single-caption mutual exclusion when an interaction target owns the prompt.
    host.current_target = target_stub
    sign._process(0.05)
    _check(sign.nearby and sign.is_caption_suppressed(),
        "active interaction target suppresses AbilityGateSign caption cleanly")
    host.current_target = null
    sign._process(0.05)
    _check(sign.nearby and not sign.is_caption_suppressed(),
        "clearing interaction target restores AbilityGateSign caption")

    host.queue_free()
    await process_frame
    MOTION.enabled = saved_motion


func _verify_ending_gates() -> void:
    var saved_motion := MOTION.enabled
    MOTION.enabled = true

    var host := HostStub.new()
    root.add_child(host)
    var region_root := Node2D.new()
    region_root.name = "Region"
    region_root.set_meta(LEVEL_HOST.META, host)
    host.add_child(region_root)

    var tints := {
        "ending_a": Color(1.0, 0.84, 0.38, 0.92),
        "ending_b": Color(1.0, 0.42, 0.46, 0.92),
        "ending_c": Color(0.52, 0.95, 1.0, 0.92),
    }
    var expected_kinds := {
        "ending_a": "sealed_bell_crown",
        "ending_b": "severed_crown_arch",
        "ending_c": "woven_loom_crown",
    }

    var seen_kinds: Dictionary = {}
    var seen_motifs: Dictionary = {}
    var seen_keystones: Dictionary = {}
    var seen_silhouettes: Dictionary = {}
    var seen_crowns: Dictionary = {}
    var crafts: Array[Node2D] = []

    for index in 3:
        var ending_id: String = ["ending_a", "ending_b", "ending_c"][index]
        var area := Area2D.new()
        area.name = "r12_gate_" + ending_id
        area.position = Vector2(200.0 + float(index) * 180.0, 220.0)
        region_root.add_child(area)
        var glow := Line2D.new()
        glow.name = "EndingGateGlow"
        area.add_child(glow)
        var craft: Node2D = ENDING_GATES.EndingGateCraft.new()
        craft.name = "EndingGateCraft"
        craft.set_process(false)
        craft.configure(ending_id, tints[ending_id], glow)
        area.add_child(craft)
        crafts.append(craft)

        _check(craft.get_child_count() == 0,
            "%s EndingGateCraft stays a zero-child procedural craft node" % ending_id)
        _check(LEVEL_HOST.of(craft) == host,
            "%s EndingGateCraft resolves host via region_root ancestor chain" % ending_id)
        _check(not ("emblem_segments" in craft),
            "%s EndingGateCraft avoids unused test-only emblem_segments property" % ending_id)

        var profile: Dictionary = craft.heraldry_profile()
        _check(String(craft.craft_kind) == expected_kinds[ending_id]
            and String(profile.get("craft_kind", "")) == expected_kinds[ending_id],
            "%s preserves expected craft_kind %s" % [ending_id, expected_kinds[ending_id]])
        seen_kinds[String(craft.craft_kind)] = true
        seen_motifs[String(profile.get("arch_motif", ""))] = true
        seen_keystones[String(profile.get("keystone_kind", ""))] = true
        seen_silhouettes[str(craft.silhouette_polygon)] = true
        seen_crowns[str(craft.crown_points)] = true

    await process_frame
    await process_frame

    _check(seen_kinds.size() == 3 and seen_motifs.size() == 3 and seen_keystones.size() == 3,
        "all 3 Silent Crown destiny gates differentiate craft kind, arch motif, and heraldic keystone")
    _check(seen_silhouettes.size() == 3 and seen_crowns.size() == 3,
        "all 3 Silent Crown destiny gates have pairwise distinct silhouette and crown contours")

    # Verify elapsed advances live and freezes identically under overlay / world_loading / death / reduced motion.
    for craft: Node2D in crafts:
        var eid := String(craft.ending)
        craft._process(0.05)
        var live_elapsed := float(craft.elapsed)
        _check(live_elapsed > 0.0, "%s advances elapsed when visible and unpaused" % eid)

        for overlay: String in ["map", "ending_story", "settings"]:
            host.active_overlay = overlay
            craft._process(0.08)
            _check(is_equal_approx(float(craft.elapsed), live_elapsed),
                "%s freezes elapsed while %s overlay is open" % [eid, overlay])
        host.active_overlay = ""

        host.world_loading = true
        craft._process(0.08)
        _check(is_equal_approx(float(craft.elapsed), live_elapsed),
            "%s freezes elapsed during world_loading" % eid)
        host.world_loading = false

        host.player.hp = 0
        craft._process(0.08)
        _check(is_equal_approx(float(craft.elapsed), live_elapsed),
            "%s freezes elapsed when player is dead (hp <= 0)" % eid)
        host.player.hp = 5

        MOTION.enabled = false
        craft._process(0.25)
        _check(is_equal_approx(float(craft.elapsed), live_elapsed),
            "%s freezes elapsed under DECORATIVE_MOTION.enabled = false" % eid)
        MOTION.enabled = true

        craft._process(0.05)
        _check(float(craft.elapsed) > live_elapsed,
            "%s resumes elapsed cleanly once clear" % eid)

    await process_frame
    host.queue_free()
    await process_frame
    MOTION.enabled = saved_motion


func _run() -> void:
    await _verify_cave_lifts()
    await _verify_ability_gate_signs()
    await _verify_ending_gates()
    AUDIO_RETIREMENT.retire_tree(root)
    await process_frame
    _check(await AUDIO_RETIREMENT.drain(self, 2000), "audio retirement drains cleanly before exit")
    if failures.is_empty():
        print("R12_LIFTS_SEALS_ENDINGS_VALIDATION_PASS checks=%d" % checks)
        call_deferred("quit", 0)
    else:
        print("R12_LIFTS_SEALS_ENDINGS_VALIDATION_FAIL checks=%d failures=%d" % [checks, failures.size()])
        call_deferred("quit", 1)
