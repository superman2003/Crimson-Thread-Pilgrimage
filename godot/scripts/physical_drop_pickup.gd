extends Node2D
## Pooled battlefield resin beads and shell-shard splinters with parabolic bounce,
## ground friction, clink SFX, pilgrim_braid wide-radius magnetism, and room-exit auto-absorb.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const LEVEL_PICKUPS := preload("res://scripts/level_pickups.gd")
const LEVEL_AUDIO := preload("res://scripts/level_audio.gd")
const RELIC_ART := preload("res://scripts/world_relic_wayfinding_art.gd")

const POOL_NODE_NAME := "PhysicalDropPool"
const POOL_CAPACITY := 16
const SHELL_SHARDS_ITEM := "shell_shards"
const SHELL_SHARDS_CAP := 400
const DROP_GROUP := &"physical_drop_pickup"

const GRAVITY := 780.0
const BOUNCE_DAMPING := 0.46
const WALL_DAMPING := 0.55
const FLOOR_FRICTION := 420.0
const AIR_DRAG := 34.0
const PICKUP_RADIUS := 46.0
const MAGNET_RADIUS := 340.0
const MAGNET_POP_DELAY := 0.14
const PICKUP_POP_DELAY := 0.06
const MAX_LIFETIME := 9.0
const MAGNET_TRAIL_MAX := 7

var level_ref: WeakRef = null
var active_drop := false
var drop_kind := "resin" # "resin" or "shard"
var drop_amount := 1
var velocity := Vector2.ZERO
var age := 0.0
var resting_on_floor := false
var magnet_locked := false
var magnet_speed := 520.0
var bounce_count := 0
var spin_phase := 0.0
var floor_hint_y := 0.0
var has_floor_hint := false
var magnet_heading := Vector2.ZERO
var magnet_trail: PackedVector2Array = PackedVector2Array()


static func _ensure_pool(level: Node) -> Node2D:
    if not is_instance_valid(level) or not level.is_inside_tree() or level.is_queued_for_deletion():
        return null
    var existing := level.get_node_or_null(POOL_NODE_NAME) as Node2D
    if existing != null and is_instance_valid(existing):
        return existing
    var pool := Node2D.new()
    pool.name = POOL_NODE_NAME
    pool.z_as_relative = false
    pool.z_index = mini(58, POLICY.SECONDARY_MAX_Z)
    level.add_child(pool)
    var script_res: Script = load("res://scripts/physical_drop_pickup.gd")
    for idx in range(POOL_CAPACITY):
        var item := Node2D.new()
        item.name = "DropSlot_%02d" % idx
        item.set_script(script_res)
        item.visible = false
        item.set_physics_process(false)
        item.z_as_relative = false
        item.z_index = mini(58, POLICY.SECONDARY_MAX_Z)
        pool.add_child(item)
    return pool


static func _secondary_saturated(level: Node) -> bool:
    if not is_instance_valid(level) or not level.is_inside_tree():
        return true
    var active_units := 0
    for accent in level.get_tree().get_nodes_in_group(POLICY.SECONDARY_GROUP):
        if not accent.is_queued_for_deletion():
            active_units += int(accent.get_meta("secondary_units", 1))
    return active_units >= POLICY.MAX_SECONDARY_UNITS


static func player_has_magnet(level: Node) -> bool:
    if not is_instance_valid(level) or level.get("build_system") == null:
        return false
    var passives: Variant = level.build_system.state.get("passives", [])
    return passives is Array and passives.has("pilgrim_braid")


static func _credit_drop_value(level: Node, kind: String, amount: int, play_sfx: bool) -> void:
    if not is_instance_valid(level) or amount <= 0:
        return
    if kind == "shard":
        var current := maxi(0, int(level.inventory_counts.get(SHELL_SHARDS_ITEM, 0)))
        var added := clampi(amount, 0, maxi(0, SHELL_SHARDS_CAP - current))
        if added > 0 and level.has_method("_add_inventory_item"):
            level._add_inventory_item(SHELL_SHARDS_ITEM, added, false)
        if play_sfx and level.is_inside_tree() and not level.is_queued_for_deletion():
            var pitch := LEVEL_PICKUPS.advance_coin_pickup_pitch(level) * 1.12
            LEVEL_AUDIO.play_sfx(level, "pickup", -9.0, "", clampf(pitch, 0.85, 1.65))
    else:
        if level.has_method("_add_currency"):
            level._add_currency(amount)
        if play_sfx:
            LEVEL_PICKUPS._play_currency_pickup_sfx(level)
    if play_sfx and level.has_method("_refresh_hud"):
        level._refresh_hud()


static func spawn_drop(level: Node, origin: Vector2, kind: String, amount: int, initial_velocity: Vector2) -> Node2D:
    if not is_instance_valid(level) or amount <= 0 or not origin.is_finite():
        return null
    var pool := _ensure_pool(level)
    if pool == null:
        _credit_drop_value(level, kind, amount, false)
        return null
    var slot_node: Node2D = null
    for child in pool.get_children():
        if child is Node2D and not bool(child.get("active_drop")):
            slot_node = child
            break
    if slot_node == null:
        # Pool full: immediately settle oldest active drop so zero value is ever lost.
        for child in pool.get_children():
            if child is Node2D and bool(child.get("active_drop")):
                child._collect(false)
                slot_node = child
                break
    if slot_node == null:
        _credit_drop_value(level, kind, amount, false)
        return null
    slot_node._activate(level, origin, kind, amount, initial_velocity)
    return slot_node


static func spawn_enemy_burst(level: Node, origin: Vector2, is_elite: bool = false, is_boss: bool = false) -> int:
    if not is_instance_valid(level) or not level.is_inside_tree() or not origin.is_finite():
        return 0
    var saturated := _secondary_saturated(level)
    var resin_count := 4 if is_boss else (3 if is_elite else 2)
    var shard_count := 0 if is_boss else (3 if is_elite else 2)
    if saturated:
        var settled_resin := maxi(0, resin_count - 1)
        var settled_shard := maxi(0, shard_count - 1)
        if settled_resin > 0:
            _credit_drop_value(level, "resin", settled_resin, false)
        if settled_shard > 0:
            _credit_drop_value(level, "shard", settled_shard, false)
        resin_count = mini(resin_count, 1)
        shard_count = mini(shard_count, 1)
    var spawned := 0
    var total := resin_count + shard_count
    for index in range(total):
        var kind := "resin" if index < resin_count else "shard"
        var spread := -1.0 if total <= 1 else (-1.0 + 2.0 * float(index) / float(total - 1))
        var vx := spread * (135.0 if is_elite or is_boss else 105.0) + float((index % 3) - 1) * 18.0
        var vy := -245.0 - float(index % 3) * 34.0
        var node := spawn_drop(level, origin + Vector2(spread * 8.0, -18.0), kind, 1, Vector2(vx, vy))
        if node != null:
            spawned += 1
    return spawned


static func absorb_all(level: Node) -> int:
    if not is_instance_valid(level):
        return 0
    var pool := level.get_node_or_null(POOL_NODE_NAME)
    if pool == null:
        return 0
    var absorbed := 0
    for child in pool.get_children():
        if child is Node2D and bool(child.get("active_drop")):
            child._collect(false)
            absorbed += 1
    if absorbed > 0 and level.has_method("_refresh_hud"):
        level._refresh_hud()
    return absorbed


static func clear_all(level: Node) -> void:
    if not is_instance_valid(level):
        return
    var pool := level.get_node_or_null(POOL_NODE_NAME)
    if pool == null:
        return
    for child in pool.get_children():
        if child is Node2D and bool(child.get("active_drop")):
            child._deactivate()


static func active_count(level: Node) -> int:
    if not is_instance_valid(level):
        return 0
    var pool := level.get_node_or_null(POOL_NODE_NAME)
    if pool == null:
        return 0
    var count := 0
    for child in pool.get_children():
        if child is Node2D and bool(child.get("active_drop")):
            count += 1
    return count


func _activate(level: Node, origin: Vector2, kind: String, amount: int, initial_velocity: Vector2) -> void:
    level_ref = weakref(level)
    active_drop = true
    drop_kind = kind
    drop_amount = maxi(1, amount)
    velocity = initial_velocity
    age = 0.0
    resting_on_floor = false
    magnet_locked = false
    magnet_speed = 520.0
    bounce_count = 0
    spin_phase = fmod(absf(origin.x * 0.13 + origin.y * 0.07), TAU)
    floor_hint_y = origin.y
    has_floor_hint = false
    magnet_heading = Vector2.ZERO
    magnet_trail.clear()
    global_position = origin
    visible = true
    set_physics_process(true)
    if not is_in_group(DROP_GROUP):
        add_to_group(DROP_GROUP)
    queue_redraw()


func _deactivate() -> void:
    active_drop = false
    magnet_locked = false
    resting_on_floor = false
    has_floor_hint = false
    magnet_heading = Vector2.ZERO
    magnet_trail.clear()
    velocity = Vector2.ZERO
    visible = false
    set_physics_process(false)
    if is_in_group(DROP_GROUP):
        remove_from_group(DROP_GROUP)


func _collect(play_sfx: bool = true) -> void:
    if not active_drop:
        return
    var level := level_ref.get_ref() as Node if level_ref != null else null
    var kind := drop_kind
    var amount := drop_amount
    _deactivate()
    if is_instance_valid(level):
        _credit_drop_value(level, kind, amount, play_sfx)


func _physics_process(delta: float) -> void:
    if not active_drop or not is_finite(delta) or delta <= 0.0:
        return
    var level := level_ref.get_ref() as Node if level_ref != null else null
    if not is_instance_valid(level) or level.is_queued_for_deletion():
        _deactivate()
        return
    age += delta
    if age >= MAX_LIFETIME:
        _collect(false)
        return
    var player: Node2D = level.get("player") as Node2D
    if is_instance_valid(player) and int(player.get("hp")) > 0:
        var target_pos := player.global_position + Vector2(0.0, -30.0)
        var dist := global_position.distance_to(target_pos)
        if age >= PICKUP_POP_DELAY and dist <= PICKUP_RADIUS:
            _collect(true)
            return
        if age >= MAGNET_POP_DELAY and (magnet_locked or (player_has_magnet(level) and dist <= MAGNET_RADIUS)):
            magnet_locked = true
            resting_on_floor = false
            magnet_speed = minf(980.0, magnet_speed + 860.0 * delta)
            var to_player := target_pos - global_position
            if to_player.length_squared() > 0.0001:
                magnet_heading = to_player.normalized()
            if magnet_trail.is_empty() or magnet_trail[magnet_trail.size() - 1].distance_squared_to(global_position) >= 9.0:
                magnet_trail.append(global_position)
                while magnet_trail.size() > MAGNET_TRAIL_MAX:
                    magnet_trail.remove_at(0)
            var step := magnet_speed * delta
            if to_player.length() <= maxf(PICKUP_RADIUS * 0.85, step):
                global_position = target_pos
                _collect(true)
                return
            global_position += to_player.normalized() * step
            queue_redraw()
            return
    if not resting_on_floor:
        velocity.y = minf(velocity.y + GRAVITY * delta, 680.0)
        velocity.x = move_toward(velocity.x, 0.0, AIR_DRAG * delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, FLOOR_FRICTION * delta)
        velocity.y = 0.0
    var start := global_position
    var finish := start + velocity * delta
    if start.distance_squared_to(finish) > 0.0001 and is_inside_tree():
        if level.has_method("_ensure_collision_segment"):
            level._ensure_collision_segment(start, finish)
        var exclude: Array[RID] = []
        if is_instance_valid(player) and player is CollisionObject2D:
            exclude.append((player as CollisionObject2D).get_rid())
        var query := PhysicsRayQueryParameters2D.create(start, finish, 1, exclude)
        query.collide_with_areas = false
        var hit := get_world_2d().direct_space_state.intersect_ray(query)
        if level.has_method("_rock_ray_hit"):
            var rock: Dictionary = level._rock_ray_hit(start, finish)
            if not rock.is_empty() and (hit.is_empty() or start.distance_squared_to(rock.position) < start.distance_squared_to(hit.position)):
                hit = rock
        if not hit.is_empty():
            var normal: Vector2 = hit.get("normal", Vector2.UP)
            global_position = Vector2(hit.position) + normal * 3.0
            if normal.y < -0.55:
                floor_hint_y = float(hit.position.y)
                has_floor_hint = true
                var impact_speed := absf(velocity.y)
                if impact_speed > 95.0 and bounce_count < 3:
                    velocity.y = -impact_speed * BOUNCE_DAMPING
                    velocity.x *= 0.78
                    bounce_count += 1
                    if bounce_count == 1 and level.has_method("_play_sfx_random"):
                        level._play_sfx_random(["pickup_coins_1", "pickup_coins_2"], -16.0)
                else:
                    velocity.y = 0.0
                    resting_on_floor = true
                    floor_hint_y = global_position.y + 3.0
            else:
                velocity.x = -velocity.x * WALL_DAMPING
        else:
            global_position = finish
            if resting_on_floor:
                floor_hint_y = global_position.y + 3.0
                has_floor_hint = true
                # Verify floor still beneath when sliding horizontally
                var floor_check := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 8.0), 1, exclude)
                floor_check.collide_with_areas = false
                if get_world_2d().direct_space_state.intersect_ray(floor_check).is_empty():
                    resting_on_floor = false
                    has_floor_hint = false
    queue_redraw()


func _is_reduced_flash() -> bool:
    var level := level_ref.get_ref() as Node if level_ref != null else null
    if is_instance_valid(level):
        var player: Variant = level.get("player")
        if is_instance_valid(player):
            if not bool(player.get_meta("accessibility", {}).get("flash_enabled", true)):
                return true
    return false


func ground_shadow_metrics() -> Dictionary:
    if not active_drop or magnet_locked or not has_floor_hint:
        return {"visible": false, "offset_y": 0.0, "rx": 0.0, "alpha": 0.0}
    var offset_y := 4.8 if resting_on_floor else clampf(floor_hint_y - global_position.y, 4.8, 36.0)
    var height_t := clampf((offset_y - 4.8) / 31.2, 0.0, 1.0)
    var base_rx := 6.0 if drop_kind == "resin" else 5.4
    return {
        "visible": true,
        "offset_y": offset_y,
        "rx": lerpf(base_rx, base_rx * 0.48, height_t),
        "alpha": lerpf(0.42, 0.14, height_t),
    }


func _draw_magnet_ribbon(reduced: bool) -> void:
    var spine := PackedVector2Array()
    for pt in magnet_trail:
        spine.append(pt - global_position)
    if spine.is_empty():
        var back := -magnet_heading if not magnet_heading.is_zero_approx() else Vector2(-1.0, 0.0)
        spine.append(back * 22.0)
        spine.append(back * 11.0)
    elif spine.size() == 1:
        var delta_v := spine[0]
        var back := delta_v.normalized() if delta_v.length_squared() > 1.0 else (-magnet_heading if not magnet_heading.is_zero_approx() else Vector2(-1.0, 0.0))
        spine.insert(0, back * maxf(18.0, delta_v.length() + 10.0))
    spine.append(Vector2.ZERO)
    var seg_count := spine.size() - 1
    var alpha_cap := 0.34 if reduced else 1.0
    const SILK_CRIMSON := Color("#c82644")
    const SILK_GOLD := Color("#ffd166")
    const SILK_IVORY := Color("#fff5d6")
    for idx in range(seg_count):
        var frac := float(idx + 1) / float(seg_count)
        var p0 := spine[idx]
        var p1 := spine[idx + 1]
        draw_line(p0, p1, Color(SILK_CRIMSON.r, SILK_CRIMSON.g, SILK_CRIMSON.b, minf(alpha_cap, 0.78 * frac)), lerpf(0.7, 4.6, frac))
        draw_line(p0, p1, Color(SILK_GOLD.r, SILK_GOLD.g, SILK_GOLD.b, minf(alpha_cap, 0.88 * frac)), lerpf(0.4, 2.3, frac))
        if idx >= seg_count - 2:
            draw_line(p0, p1, Color(SILK_IVORY.r, SILK_IVORY.g, SILK_IVORY.b, minf(alpha_cap, 0.92 * frac)), 1.0)
    # Two tiny silk-sheen sparkles trailing along the pull ribbon.
    if seg_count >= 2:
        var m0 := spine[maxi(0, seg_count - 2)].lerp(spine[seg_count - 1], 0.45)
        draw_circle(m0, 1.4, Color(SILK_GOLD.r, SILK_GOLD.g, SILK_GOLD.b, minf(alpha_cap, 0.80)))


func art_slice_index() -> int:
    if drop_kind == "shard" or drop_kind == "shell":
        return 1
    if drop_kind == "chime" or drop_kind == "energy" or drop_kind == "coin":
        return 2
    return 0


func _draw_hand_drawn_drop(reduced: bool, shimmer: float) -> bool:
    var slice_idx := art_slice_index()
    var halo_col := Color(0.78, 0.88, 0.96, 1.0) if slice_idx == 1 else (Color(0.86, 0.70, 0.42, 1.0) if slice_idx == 2 else Color(0.94, 0.46, 0.22, 1.0))
    var halo_a := minf(0.16, 0.16 * shimmer) if reduced else (0.24 * shimmer)
    var draw_rot := 0.0
    var draw_size := Vector2(11.0, 19.0)
    if slice_idx == 1:
        draw_rot = spin_phase + (age * 6.5 if not resting_on_floor else 0.35)
        draw_size = Vector2(14.0, 19.0)
    elif slice_idx == 2:
        draw_rot = sin(spin_phase + age * 4.8) * (0.24 if not resting_on_floor else 0.06)
        draw_size = Vector2(17.0, 16.5)
    else:
        draw_rot = sin(spin_phase + age * 4.2) * (0.26 if not resting_on_floor else 0.04)
        draw_size = Vector2(11.0, 19.0)
    if not RELIC_ART.has_sheet("A-074"):
        return false
    draw_circle(Vector2.ZERO, 7.6, Color(halo_col.r, halo_col.g, halo_col.b, halo_a))
    var tint := Color(1.0, 1.0, 1.0, 1.0) if reduced else Color(0.95 + 0.08 * shimmer, 0.95 + 0.08 * shimmer, 0.94 + 0.06 * shimmer, 1.0)
    draw_set_transform(Vector2.ZERO, draw_rot, Vector2.ONE)
    var drawn := RELIC_ART.draw_centered(self, "A-074", slice_idx, Vector2.ZERO, draw_size, tint, true)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    return drawn


func _draw() -> void:
    if not active_drop:
        return
    var reduced := _is_reduced_flash()
    var shimmer := 0.86 if reduced else (0.82 + 0.18 * sin(age * 9.5 + spin_phase))
    if magnet_locked:
        _draw_magnet_ribbon(reduced)
    else:
        var shadow := ground_shadow_metrics()
        if bool(shadow.visible):
            draw_set_transform(Vector2(0.0, float(shadow.offset_y)), 0.0, Vector2(1.0, 0.34))
            draw_circle(Vector2.ZERO, float(shadow.rx), Color(0.07, 0.08, 0.11, float(shadow.alpha)))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if _draw_hand_drawn_drop(reduced, shimmer):
        return
    if drop_kind == "shard":
        var ang := spin_phase + (age * 6.5 if not resting_on_floor else 0.35)
        var d1 := Vector2(cos(ang), sin(ang))
        var d2 := Vector2(-d1.y, d1.x)
        var facet_flip := 0.5 if reduced else (0.5 + 0.5 * sin(ang * 2.0))
        var tip := d1 * 7.2
        var right_wing := d2 * 4.2 + d1 * 0.8
        var tail := -d1 * 5.8
        var left_wing := -d2 * 3.6 - d1 * 0.6
        var outline := PackedVector2Array([
            tip * 1.16,
            right_wing * 1.18,
            tail * 1.16,
            left_wing * 1.18,
        ])
        draw_colored_polygon(outline, Color("#18202a"))
        var lit_face := PackedVector2Array([tip, right_wing, tail])
        var shade_face := PackedVector2Array([tip, tail, left_wing])
        var lit_col := Color("#c6d6e6").lerp(Color("#f4fbff"), facet_flip * 0.72)
        var shade_col := Color("#65788e").lerp(Color("#9ab0c7"), facet_flip * 0.45)
        draw_colored_polygon(lit_face, lit_col)
        draw_colored_polygon(shade_face, shade_col)
        # Sharp metallic-chitin spine glint & tip sparkle.
        draw_line(tail * 0.75, tip * 0.92, Color(0.98, 0.99, 1.0, 0.55 + 0.40 * facet_flip), 1.35)
        draw_polyline(PackedVector2Array([tip, right_wing, tail, left_wing, tip]), Color(0.95, 0.98, 1.0, shimmer * 0.88), 1.15)
        if facet_flip > 0.62 and not reduced:
            var glint_pos := tip * 0.55 + right_wing * 0.28
            draw_line(glint_pos - Vector2(3.2, 0.0), glint_pos + Vector2(3.2, 0.0), Color(1.0, 1.0, 1.0, 0.90), 1.1)
            draw_line(glint_pos - Vector2(0.0, 3.2), glint_pos + Vector2(0.0, 3.2), Color(1.0, 1.0, 1.0, 0.90), 1.1)
    else:
        var rot := spin_phase + (age * 4.2 if not resting_on_floor else 0.25)
        var axis := Vector2(cos(rot), sin(rot))
        var perp := Vector2(-axis.y, axis.x)
        var halo_a := minf(0.16, 0.16 * shimmer) if reduced else (0.24 * shimmer)
        draw_circle(Vector2.ZERO, 7.6, Color(0.94, 0.46, 0.22, halo_a))
        # Dark obsidian-ink bead contour & rich amber-crimson body.
        draw_circle(Vector2.ZERO, 6.0, Color("#241412"))
        draw_circle(Vector2.ZERO, 5.1, Color("#b83e1f"))
        # Multi-facet amber-crimson & honey-gold rosary planes.
        var amber_facet := PackedVector2Array([
            Vector2.ZERO,
            axis * 4.6,
            (axis * 0.55 + perp * 0.82) * 4.8,
            perp * 4.2,
        ])
        draw_colored_polygon(amber_facet, Color("#de7226"))
        var gold_facet := PackedVector2Array([
            Vector2(-0.5, -0.5),
            Vector2(-4.4, -1.8),
            Vector2(-1.8, -4.6),
            Vector2(2.2, -3.4),
        ])
        draw_colored_polygon(gold_facet, Color("#f6b846"))
        # Warm crimson-ruby lower rim bounce & crisp ivory-gold specular highlight.
        draw_arc(Vector2.ZERO, 4.2, 0.45, 2.35, 10, Color(0.96, 0.26, 0.36, 0.78), 1.35)
        draw_circle(Vector2(-1.6, -1.8), 1.85, Color(1.0, 0.95, 0.74, shimmer))
        if not reduced:
            draw_circle(Vector2(-2.1, -2.2), 0.9, Color(1.0, 0.99, 0.92, 0.96))
        # Subtle rosary string eye dot at center-bottom.
        draw_circle(Vector2(0.8, 1.2), 0.85, Color("#3a1914"))
        draw_arc(Vector2.ZERO, 5.2, 0.0, TAU, 16, Color(0.56, 0.24, 0.10, 0.90), 1.1)
