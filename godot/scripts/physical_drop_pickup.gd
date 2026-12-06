extends Node2D
## Pooled battlefield resin beads and shell-shard splinters with parabolic bounce,
## ground friction, clink SFX, pilgrim_braid wide-radius magnetism, and room-exit auto-absorb.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const LEVEL_PICKUPS := preload("res://scripts/level_pickups.gd")
const LEVEL_AUDIO := preload("res://scripts/level_audio.gd")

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
            else:
                velocity.x = -velocity.x * WALL_DAMPING
        else:
            global_position = finish
            if resting_on_floor:
                # Verify floor still beneath when sliding horizontally
                var floor_check := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 8.0), 1, exclude)
                floor_check.collide_with_areas = false
                if get_world_2d().direct_space_state.intersect_ray(floor_check).is_empty():
                    resting_on_floor = false
    queue_redraw()


func _draw() -> void:
    if not active_drop:
        return
    var shimmer := 0.85 + 0.15 * sin(age * 9.0 + spin_phase)
    if drop_kind == "shard":
        var ang := spin_phase + (age * 5.0 if not resting_on_floor else 0.35)
        var d1 := Vector2(cos(ang), sin(ang))
        var d2 := Vector2(-d1.y, d1.x)
        var pts := PackedVector2Array([
            d1 * 6.5,
            d2 * 4.0,
            -d1 * 5.5,
            -d2 * 3.5,
        ])
        draw_colored_polygon(pts, Color(0.84, 0.88, 0.93, 0.96))
        draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.98, 0.99, 1.0, shimmer), 1.3)
    else:
        draw_circle(Vector2.ZERO, 5.2, Color(0.93, 0.68, 0.22, 0.96))
        draw_circle(Vector2(-1.4, -1.5), 2.1, Color(1.0, 0.93, 0.68, shimmer))
        draw_arc(Vector2.ZERO, 5.4, 0.0, TAU, 16, Color(0.58, 0.34, 0.08, 0.90), 1.2)
