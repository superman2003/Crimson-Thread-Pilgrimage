extends RefCounted
## Selection and continued pull use exactly the same streamed path contract.
const LEVEL_HOST := preload("res://scripts/level_host.gd")

static func available(anchor: Variant) -> bool:
    return is_instance_valid(anchor) and anchor is Node2D and anchor.is_inside_tree() and not anchor.is_queued_for_deletion() and anchor.is_visible_in_tree() and anchor.global_position.is_finite() and bool(anchor.get_meta("grapple_enabled", true))
static func clear(player: CharacterBody2D, anchor: Node2D) -> bool:
    if not available(anchor) or not player.is_inside_tree(): return false
    var start := player.global_position + Vector2(0, -42)
    var finish := anchor.global_position
    if not start.is_finite(): return false
    var level := player.get_parent()
    if level.has_method("_ensure_collision_segment"): level._ensure_collision_segment(start, finish)
    if level.has_method("_rock_ray_hit") and not level._rock_ray_hit(start, finish).is_empty(): return false
    var query := PhysicsRayQueryParameters2D.create(start, finish, player.collision_mask, [player.get_rid()])
    query.collide_with_areas = false
    var obstruction := player.get_world_2d().direct_space_state.intersect_ray(query)
    return obstruction.is_empty() or obstruction.get("collider") == anchor
static func preferred(score: float, anchor: Node2D, best_score: float, best: Node2D) -> bool:
    if not is_finite(score): return false
    if not is_instance_valid(best): return true
    return score < best_score if not is_equal_approx(score, best_score) else String(anchor.get_path()) < String(best.get_path())


static func enemy_available(enemy: Variant) -> bool:
    if not is_instance_valid(enemy) or not (enemy is Node2D) or not enemy.is_inside_tree() or enemy.is_queued_for_deletion() or not enemy.is_visible_in_tree():
        return false
    var node := enemy as Node2D
    if not node.global_position.is_finite() or not node.has_method("take_hit"):
        return false
    if bool(node.get_meta("harpoon_disabled", false)) or node.has_meta("seal_training_target") or node.has_meta("tool_training_target"):
        return false
    var raw_dying: Variant = node.get("dying")
    if raw_dying is bool and raw_dying:
        return false
    var raw_dead: Variant = node.get("dead")
    if raw_dead is bool and raw_dead:
        return false
    var raw_hp: Variant = node.get("hp")
    if (raw_hp is int or raw_hp is float) and float(raw_hp) <= 0.0:
        return false
    if node.has_method("world_residency_active") and not bool(node.world_residency_active()):
        return false
    if node.has_meta("world_residency_active") and not bool(node.get_meta("world_residency_active", true)):
        return false
    return true


static func enemy_aim_point(enemy: Node2D) -> Vector2:
    if enemy.has_method("get_hurtbox_rect"):
        var box: Rect2 = enemy.get_hurtbox_rect()
        if box.has_area() and box.get_center().is_finite():
            return box.get_center()
    return enemy.global_position


static func _gate_world_rect(gate: Node2D) -> Rect2:
    for child in gate.get_children():
        if child is CollisionShape2D and not (child as CollisionShape2D).disabled and (child as CollisionShape2D).shape is RectangleShape2D:
            var size: Vector2 = ((child as CollisionShape2D).shape as RectangleShape2D).size
            return Rect2((child as CollisionShape2D).global_position - size * 0.5, size)
    if gate.has_meta("gate_size") and gate.get_meta("gate_size") is Vector2:
        var meta_size: Vector2 = gate.get_meta("gate_size")
        return Rect2(gate.global_position - meta_size * 0.5, meta_size)
    return Rect2()


static func _segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
    if not rect.has_area():
        return false
    var padded := rect.grow(2.0)
    if padded.has_point(a) or padded.has_point(b):
        return true
    var tl := padded.position
    var tr := Vector2(padded.end.x, padded.position.y)
    var br := padded.end
    var bl := Vector2(padded.position.x, padded.end.y)
    return Geometry2D.segment_intersects_segment(a, b, tl, tr) != null \
        or Geometry2D.segment_intersects_segment(a, b, tr, br) != null \
        or Geometry2D.segment_intersects_segment(a, b, br, bl) != null \
        or Geometry2D.segment_intersects_segment(a, b, bl, tl) != null


static func _blocked_by_locked_gate(player: Node, start: Vector2, finish: Vector2) -> bool:
    if not player.is_inside_tree():
        return true
    var checked: Dictionary = {}
    var candidates: Array = []
    var host := LEVEL_HOST.of(player)
    if is_instance_valid(host) and host.get("locked_gate_bodies") is Dictionary:
        candidates.append_array((host.locked_gate_bodies as Dictionary).values())
    var parent := player.get_parent()
    if is_instance_valid(parent) and parent != host and parent.get("locked_gate_bodies") is Dictionary:
        candidates.append_array((parent.locked_gate_bodies as Dictionary).values())
    for group_name in ["locked_gate", "phase_gate"]:
        candidates.append_array(player.get_tree().get_nodes_in_group(group_name))
    for item in candidates:
        if not is_instance_valid(item) or not (item is Node2D):
            continue
        var gate := item as Node2D
        var gid := gate.get_instance_id()
        if checked.has(gid) or gate.is_queued_for_deletion() or not gate.is_inside_tree() or not gate.is_visible_in_tree():
            continue
        checked[gid] = true
        if _segment_hits_rect(start, finish, _gate_world_rect(gate)):
            return true
    return false


static func enemy_clear(player: CharacterBody2D, enemy: Node2D) -> bool:
    if not enemy_available(enemy) or not player.is_inside_tree():
        return false
    var start := player.global_position + Vector2(0.0, -42.0)
    var aim_finish := enemy_aim_point(enemy)
    var pos_finish := enemy.global_position
    if not start.is_finite() or not aim_finish.is_finite() or not pos_finish.is_finite():
        return false
    var level := player.get_parent()
    if is_instance_valid(level):
        if level.has_method("_ensure_collision_segment"):
            level._ensure_collision_segment(start, aim_finish)
            if not aim_finish.is_equal_approx(pos_finish):
                level._ensure_collision_segment(start, pos_finish)
        if level.has_method("_rock_ray_hit"):
            if not level._rock_ray_hit(start, aim_finish).is_empty():
                return false
    if _blocked_by_locked_gate(player, start, aim_finish) or _blocked_by_locked_gate(player, start, pos_finish):
        return false
    var world := player.get_world_2d()
    if world == null or world.direct_space_state == null:
        return false
    var exclude: Array[RID] = [player.get_rid()]
    if enemy is PhysicsBody2D:
        exclude.append((enemy as PhysicsBody2D).get_rid())
    var raw_ground_body: Variant = enemy.get("ground_body")
    if raw_ground_body is CollisionObject2D and is_instance_valid(raw_ground_body):
        exclude.append((raw_ground_body as CollisionObject2D).get_rid())
    var mask: int = int(player.collision_mask) | 1
    var query := PhysicsRayQueryParameters2D.create(start, aim_finish, mask, exclude)
    query.collide_with_areas = false
    query.collide_with_bodies = true
    var obstruction := world.direct_space_state.intersect_ray(query)
    if not obstruction.is_empty() and obstruction.get("collider") != enemy:
        return false
    return true
