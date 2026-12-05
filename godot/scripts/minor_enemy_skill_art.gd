extends RefCounted
## Authored danger pixels only. Combat clocks, geometry and damage stay in Enemy.
const POLICY := preload("res://scripts/combat_visual_policy.gd")
const ART := preload("res://scripts/hand_drawn_assets.gd")
const MANIFEST := "res://assets/vfx/minor_enemy_skills/manifest.json"
const HAZARD_TYPES := ["beam", "pool", "rootline"]
const RANGED_MUZZLE_OFFSET := Vector2(18.0, -22.0)
static var data: Dictionary = {}

static func ranged_muzzle_offset(dir: int) -> Vector2:
    return Vector2(float(dir) * RANGED_MUZZLE_OFFSET.x, RANGED_MUZZLE_OFFSET.y)

static func registry() -> Dictionary:
    if data.is_empty() and FileAccess.file_exists(MANIFEST):
        data = ART.manifest(MANIFEST)
    return data

static func matches(actor: Node, command: Dictionary) -> bool:
    if not is_instance_valid(actor) or bool(actor.get("is_boss")): return false
    var entry: Dictionary = registry().get("commands", {}).get(String(command.get("id", "")), {})
    return not entry.is_empty() and String(entry.get("kind", "")) == String(actor.get("kind"))

static func texture_path(kind: String) -> String:
    return String(registry().get("creatures", {}).get(kind, {}).get("texture", ""))

static func prepare(actor: Node) -> void:
    if bool(actor.get("is_boss")): return
    var path := texture_path(String(actor.get("kind")))
    if not path.is_empty():
        # Called during detached prefab preparation, after the world's threaded
        # character-art warm job. Direct demo fixtures may load during setup.
        actor.minor_skill_texture = ART.texture(path)

static func ready_for(actor: Node, command: Dictionary) -> bool:
    return matches(actor, command) and actor.get("minor_skill_texture") != null

static func clear(actor: Node, warnings_only: bool = false) -> void:
    for child in actor.get_children():
        if child.has_meta("minor_enemy_skill_art") and (not warnings_only or child.get_meta("minor_enemy_skill_art") == "warning"):
            child.visible = false
            child.queue_free()

static func spawn(actor: Node2D, command: Dictionary, mode: String) -> bool:
    if not ready_for(actor, command): return false
    var entry: Dictionary = registry().commands[String(command.id)]
    if mode == "execution":
        clear(actor, true)
        # Projectiles, waves, pools, roots and beams already have authored v1
        # execution art on their independent damaging effect objects.
        if not entry.has("execution"): return true
    elif String(command.get("type", "")) in HAZARD_TYPES:
        # One warning per actual ground mark/channel, never a fake caster disc.
        return true
    if not entry.has(mode): return false
    var source: Dictionary = entry[mode]
    var mark := SkillVisual.new()
    mark.name = "MinorEnemySkill_" + mode
    mark.set_meta("minor_enemy_skill_art", mode)
    mark.actor_ref = weakref(actor)
    mark.command = command.duplicate(true)
    mark.mode = mode
    mark.entry = source
    mark.direction = int(actor.attack_direction)
    mark.texture = actor.minor_skill_texture
    mark.paint = paint
    # A primary attack silhouette is danger communication, not an optional
    # cosmetic accent; crowd decoration budgets must never hide these cues.
    POLICY.place_danger(mark, mode == "warning")
    actor.add_child(mark)
    return true

static func spawn_departure(actor: Node2D, command: Dictionary) -> void:
    if not ready_for(actor,command): return
    var entry: Dictionary = registry().commands[String(command.id)]
    if not entry.has("execution"): return
    var mark := SkillVisual.new()
    mark.name = "MinorEnemyBlinkDeparture"
    mark.set_meta("minor_enemy_skill_art", "execution")
    mark.actor_ref = weakref(actor)
    mark.command = command.duplicate(true)
    mark.mode = "execution"
    mark.entry = entry.execution
    mark.direction = int(actor.attack_direction)
    mark.texture = actor.minor_skill_texture
    mark.paint = paint
    if not POLICY.attach_contact(actor,mark): return
    mark.top_level = true
    mark.global_position = actor.global_position

static func frame_for(progress: float, count: int = 3) -> int:
    return clampi(int(clampf(progress, 0, 1) * count), 0, maxi(0, count - 1))

static func source_rect(entry: Dictionary, frame: int) -> Rect2:
    var frames: Array = entry.get("frames", [])
    if frames.is_empty(): return Rect2()
    var r: Array = frames[clampi(frame, 0, frames.size() - 1)].atlas_rect
    return Rect2(r[0], r[1], r[2], r[3])

static func paint(host: Node2D, texture: Texture2D, entry: Dictionary, frame: int, center: Vector2, footprint: Vector2, direction: int, opacity: float = 1.0, angle: float = 0.0) -> void:
    var source := source_rect(entry, frame)
    if source.size == Vector2.ZERO or footprint.x <= 0 or footprint.y <= 0: return
    var size := footprint * (192.0 / 160.0)
    host.draw_set_transform(center, angle, Vector2(-1 if direction < 0 else 1, 1))
    host.draw_texture_rect_region(texture, Rect2(-size * .5, size), source, Color(1, 1, 1, opacity))
    host.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

static func hazard_entry(effect: Node) -> Dictionary:
    if not is_instance_valid(effect.get("owner_actor")): return {}
    var actor: Node = effect.owner_actor
    var command := {"id": String(effect.minor_command_id)}
    if not ready_for(actor, command): return {}
    var entry: Dictionary = registry().commands[command.id]
    var extra := _hazard_extra(effect)
    var source: Dictionary = extra.get("warning", entry.get("hazard_warning", entry.get("warning", {})))
    var topology := String(source.get("topology", ""))
    var required := "eruption" if effect.effect_kind == "eruption" else String(effect.effect_kind)
    return source if topology == required else {}

static func _hazard_extra(effect: Node) -> Dictionary:
    if effect.effect_kind != "pool": return {}
    var key := "wax_trail" if effect.minor_command_id == "wax_charge" else "pipe_impact" if effect.minor_command_id == "pipe_mortar" else ""
    return registry().get("extras", {}).get(key, {})

static func draw_hazard_execution(host: Node2D) -> bool:
    if host.effect_kind != "pool" or not is_instance_valid(host.owner_actor): return false
    if not ready_for(host.owner_actor, {"id":String(host.minor_command_id)}): return false
    var extra := _hazard_extra(host)
    var entry: Dictionary = extra.get("execution", {})
    if entry.is_empty(): return false
    var progress: float = (host.age-host.arm_delay)/maxf(.001,host.duration-host.arm_delay)
    paint(host,host.owner_actor.minor_skill_texture,entry,frame_for(progress,entry.frames.size()),Vector2.ZERO,Vector2.ONE*host.radius*2,1)
    return true

static func start_support(actor: Node2D) -> bool:
    if actor.kind != "ash_banner_imp" or actor.minor_skill_texture == null: return false
    var entries: Dictionary = registry().get("extras", {}).get("support", {})
    if not entries.has("channel") or not entries.has("link"): return false
    var mark := SupportVisual.new()
    mark.name = "MinorEnemySupportChannel"
    mark.set_meta("minor_enemy_skill_art", "support")
    mark.actor_ref = weakref(actor)
    mark.entries = entries
    mark.texture = actor.minor_skill_texture
    mark.paint = paint
    mark.paint_link = draw_link
    POLICY.place_danger(mark,true)
    actor.add_child(mark)
    return true

static func release_support(actor: Node2D, ally: Node2D) -> void:
    if actor.kind != "ash_banner_imp" or actor.minor_skill_texture == null: return
    var entry: Dictionary = registry().get("extras", {}).get("support", {}).get("release", {})
    if entry.is_empty(): return
    var mark := SupportRelease.new()
    mark.name = "MinorEnemySupportRelease"
    mark.set_meta("minor_enemy_support_release", true)
    mark.ally_ref = weakref(ally)
    mark.entry = entry
    mark.texture = actor.minor_skill_texture
    mark.paint = paint
    # The restored HP is already committed. Its release motes are cosmetic.
    if not POLICY.attach_contact(ally,mark): return
    mark.position = Vector2(0,-40)

static func draw_link(host: Node2D, texture: Texture2D, entry: Dictionary, frame: int, start: Vector2, finish: Vector2, thickness: float) -> void:
    var length := start.distance_to(finish)
    if length <= .001: return
    var source := source_rect(entry,frame)
    source = Rect2(source.position+Vector2(16,16),Vector2(160,160))
    var width := 40.0
    host.draw_set_transform(start,start.angle_to_point(finish),Vector2.ONE)
    for index in range(ceili(length/width)):
        var x := index*width
        var span := minf(width,length-x)
        var clipped := Rect2(source.position,Vector2(source.size.x*span/width,source.size.y))
        host.draw_texture_rect_region(texture,Rect2(x,-thickness*.5,span,thickness),clipped)
    host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func draw_hazard_warning(host: Node2D) -> bool:
    if host.effect_kind not in ["beam", "pool", "eruption"]: return false
    var entry := hazard_entry(host)
    if entry.is_empty(): return false
    var texture: Texture2D = host.owner_actor.minor_skill_texture
    var frame := frame_for(host.age / maxf(.001,host.arm_delay), entry.frames.size())
    if host.effect_kind == "beam":
        if host.length <= 0: return true
        var source := source_rect(entry, frame)
        # The registered central material is a continuous tile. Clip the final
        # source/destination pair, so no warning extends through an obstruction.
        source = Rect2(source.position + Vector2(16,16), Vector2(160,160))
        var tile_width: float = maxf(48, host.radius * 6)
        var count := ceili(host.length / tile_width)
        var axis: Vector2 = host.heading.normalized() if host.heading.length_squared() > .0001 else Vector2.RIGHT
        host.draw_set_transform(Vector2.ZERO, axis.angle(), Vector2.ONE)
        for index in range(count):
            var x := index * tile_width
            var width: float = minf(tile_width, host.length - x)
            var clipped := Rect2(source.position, Vector2(source.size.x * width / tile_width, source.size.y))
            host.draw_texture_rect_region(texture, Rect2(x,-host.radius,width,host.radius*2), clipped)
        host.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
    else:
        var height: float = host.radius * 2 if host.effect_kind == "pool" else host.radius * .8
        var center := Vector2.ZERO if host.effect_kind == "pool" else Vector2(0,5-height*.5)
        paint(host, texture, entry, frame, center, Vector2(host.radius*2,height), 1)
        if host.effect_kind == "eruption" and host.minor_command_id == "minor_elite_rally":
            _draw_rally_spear_warning(host)
    return true

# The spear line can extend over a ledge. The existing footprint shows where
# each spear starts, but not that it rises into the space above that footprint.
# Draw at the effect's true origin even in midair; do not snap to a lower floor.
static func _draw_rally_spear_warning(host: Node2D) -> void:
    var imminent := 1.0 - clampf((host.arm_delay - host.age) / 0.24, 0.0, 1.0)
    var ink := Color(0.99, 0.74, 0.36, lerpf(0.51, 0.88, imminent))
    var shadow := Color(0.14, 0.07, 0.06, lerpf(0.57, 0.84, imminent))
    var tip := Vector2(0, -76)
    var tail := Vector2(0, -7)
    var fork := PackedVector2Array([tip + Vector2(-7, 13), tip, tip + Vector2(7, 13)])
    host.draw_line(tail, tip, shadow, 4.0, true)
    host.draw_polyline(fork, shadow, 4.0, true)
    host.draw_line(tail, tip, ink, 1.8, true)
    host.draw_polyline(fork, ink, 1.8, true)

class SkillVisual extends Node2D:
    var actor_ref: WeakRef
    var command: Dictionary
    var mode := "warning"
    var entry: Dictionary
    var direction := 1
    var texture: Texture2D
    var paint: Callable

    func _valid(actor: Node) -> bool:
        if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.dying or not actor.world_residency_active(): return false
        return String(actor.active_attack.get("id", "")) == String(command.get("id", "")) and actor.state == ("windup" if mode == "warning" else "active")

    func _process(_delta: float) -> void:
        var actor: Node = actor_ref.get_ref()
        if not _valid(actor):
            visible = false
            queue_free()
            return
        queue_redraw()

    func dive_warning_heading(actor: Node) -> Vector2:
        if mode != "warning" or String(command.get("type", "")) != "dive":
            return Vector2.ZERO
        # Every authored dive cel points down-forward. Use the actor's live
        # global_position so the tell stays aligned with the actual release
        # origin while the flyer hovers during windup.
        var delta: Vector2 = actor.attack_target - actor.global_position
        if not delta.is_finite() or delta.length_squared() < 1.0:
            return Vector2.ZERO
        return delta.normalized()

    func source_warning_placement(actor: Node) -> Transform2D:
        var fallback := Transform2D(0.0, Vector2(direction * 24, -28))
        var heading := dive_warning_heading(actor)
        if heading.is_zero_approx():
            return fallback
        var authored := Vector2(direction, 1.0)
        return Transform2D(authored.angle_to(heading), Vector2(0, -28) + heading * 24.0)

    func _is_fan_warning() -> bool:
        if mode != "warning":
            return false
        var attack_type := String(command.get("type", ""))
        var count := int(command.get("shot_count", 1))
        if count < 2:
            return false
        return attack_type == "fan" or (attack_type == "projectile" and command.has("spread"))

    func _muzzle_offset() -> Vector2:
        return Vector2(float(direction) * RANGED_MUZZLE_OFFSET.x, RANGED_MUZZLE_OFFSET.y)

    func _fan_spread() -> float:
        var spread := float(command.get("spread", 0.5))
        return spread if is_finite(spread) else 0.5

    func fan_warning_heading(actor: Node) -> Vector2:
        if not _is_fan_warning():
            return Vector2.ZERO
        # Match the real fan muzzle and precommitted led target, not the sprite.
        # Nominal starting heading only: gravity or terrain can bend/stop a shot.
        var muzzle: Vector2 = actor.global_position + _muzzle_offset()
        var aim: Vector2 = actor.attack_target - muzzle
        if not aim.is_finite() or aim.length_squared() < 1.0:
            return Vector2.ZERO
        return aim.normalized()

    func fan_warning_angles() -> PackedFloat32Array:
        var angles := PackedFloat32Array()
        if not _is_fan_warning():
            return angles
        var count := int(command.get("shot_count", 1))
        var spread := _fan_spread()
        if absf(spread) <= 0.001:
            angles.append(0.0)
        elif count <= 5:
            for index in range(count):
                angles.append((float(index) / float(maxi(1, count - 1)) - 0.5) * spread)
        elif count % 2 == 0:
            var inner := spread * (0.5 / float(count - 1))
            angles.append(-spread * 0.5)
            angles.append(-inner)
            angles.append(inner)
            angles.append(spread * 0.5)
        else:
            angles.append(-spread * 0.5)
            angles.append(0.0)
            angles.append(spread * 0.5)
        return angles

    func fan_warning_color(reduced: bool = false) -> Color:
        var blockable := bool(command.get("blockable", true))
        var pigment := Color("#f2bd73") if blockable else Color("#f08256")
        pigment.a = 0.87 if reduced else 0.73
        return pigment

    func _draw_fan_warning(actor: Node, reduced: bool) -> void:
        var heading := fan_warning_heading(actor)
        if heading.is_zero_approx():
            return
        var angles := fan_warning_angles()
        if angles.is_empty():
            return
        var muzzle := _muzzle_offset()
        var half_spread := absf(_fan_spread()) * 0.5
        var pigment := fan_warning_color(reduced)
        var shadow := Color(0.08, 0.04, 0.03, 0.65)
        # Keep the original charge cel. Short strokes near the muzzle show the
        # committed spread angles and safe gaps, not rays or guaranteed landings.
        var starts := PackedVector2Array()
        var ends := PackedVector2Array()
        for angle in angles:
            var edge_ratio := clampf(absf(angle) / maxf(0.001, half_spread), 0.0, 1.0) if half_spread > 0.001 else 0.0
            var reach := lerpf(60.0, 47.0, edge_ratio) if angles.size() > 2 else 54.0
            var strand := heading.rotated(angle)
            starts.append(muzzle + strand * 24.0)
            ends.append(muzzle + strand * reach)
        for index in range(starts.size()):
            draw_line(starts[index], ends[index], shadow, 4.0, true)
        for index in range(starts.size()):
            draw_line(starts[index], ends[index], pigment, 2.0, true)

    func _draw() -> void:
        var actor: Node = actor_ref.get_ref()
        if not _valid(actor): return
        var progress: float = 1.0-actor.state_timer/maxf(.001,float(command.get("windup",.5))) if mode == "warning" else actor.attack_elapsed/maxf(.001,float(command.get("active",.24)))
        if mode=="execution" and command.has("combo_beats"):
            var beat:=preload("res://scripts/boss_combat_style.gd").combo_stage(command,progress)
            if not bool(beat.contact):return
            progress=(progress-float(beat.start))/maxf(.001,float(beat.end)-float(beat.start))
            direction=int(actor.attack_direction)
        var frame := clampi(int(clampf(progress,0,1)*entry.frames.size()),0,entry.frames.size()-1)
        var strike: Rect2 = actor.contact_attack_rect(command)
        var footprint := strike.size
        var center: Vector2 = to_local(strike.get_center())
        var angle := 0.0
        if String(entry.get("topology", "")) == "source":
            # Local charge/displacement cues do not promise a projectile path,
            # a future landing target or an arena-sized damaging area.
            var size: float = clampf(float(actor.get_meta("spawn_visual_height",70)) * .6,34,62)
            footprint = Vector2(size,size)
            var placement := source_warning_placement(actor)
            center = placement.origin
            angle = placement.get_rotation()
        var reduced := _is_reduced_flash(get_tree())
        if reduced and mode == "warning": frame = mini(1,entry.frames.size()-1)
        var opacity := .8 if reduced else 1.0
        if mode == "warning" and String(command.get("id", "")) == "bailiff_elite_sweep":
            # The original windup reads like a landed blow at small scales.
            # Keep the charge ink restrained; its two quiet tips describe the
            # centered contact width, not a one-direction or full-room strike.
            opacity = .31 if reduced else .39
            _draw_bailiff_sweep_edges(strike, reduced, progress)
        paint.call(self,texture,entry,frame,center,footprint,direction,opacity,angle)
        _draw_fan_warning(actor, reduced)

    static var _reduced_flash_frame := -1
    static var _reduced_flash_tree_id := 0
    static var _reduced_flash_value := false
    static var _cached_player_ref: WeakRef = null

    static func _is_reduced_flash(tree: SceneTree) -> bool:
        if tree == null:
            return false
        var frame := Engine.get_physics_frames()
        var tree_id := tree.get_instance_id()
        var cached_player: Node = _cached_player_ref.get_ref() as Node if _cached_player_ref != null else null
        var player_valid := is_instance_valid(cached_player) and not cached_player.is_queued_for_deletion() and cached_player.is_inside_tree() and cached_player.get_tree() == tree and cached_player.is_in_group("player")
        if player_valid:
            _reduced_flash_value = not bool(cached_player.get_meta("accessibility", {}).get("flash_enabled", true))
            return _reduced_flash_value
        if frame == _reduced_flash_frame and tree_id == _reduced_flash_tree_id and cached_player == null and tree.get_node_count_in_group("player") == 0:
            return false
        var player := tree.get_first_node_in_group("player")
        _cached_player_ref = weakref(player) if player != null else null
        _reduced_flash_value = not bool(player.get_meta("accessibility", {}).get("flash_enabled", true)) if player != null else false
        _reduced_flash_frame = frame
        _reduced_flash_tree_id = tree_id
        return _reduced_flash_value

    func _draw_bailiff_sweep_edges(strike: Rect2, reduced: bool, progress: float) -> void:
        var alpha := .73 if reduced else lerpf(.52,.83,smoothstep(.12,.86,progress))
        var ink := Color(.96,.50,.28,alpha)
        var shadow := Color(.13,.07,.06,.65)
        var y := strike.end.y - 9.0
        for side: float in [-1.0,1.0]:
            var x := strike.position.x if side < 0 else strike.end.x
            var tip := to_local(Vector2(x,y))
            var stroke := PackedVector2Array([tip+Vector2(-side*13,0),tip,tip+Vector2(0,-9)])
            draw_polyline(stroke,shadow,4.0,true)
            draw_polyline(stroke,ink,2.0,true)

class SupportVisual extends Node2D:
    var actor_ref: WeakRef
    var entries: Dictionary
    var texture: Texture2D
    var paint: Callable
    var paint_link: Callable

    func _ally(actor: Node) -> Node2D:
        if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.dying or not actor.world_residency_active() or actor.state != "support": return null
        var ally: Node2D = actor.support_target.get_ref() as Node2D if actor.support_target != null else null
        return ally if is_instance_valid(ally) and not ally.is_queued_for_deletion() and actor._support_ally_valid(ally) else null

    func _process(_delta: float) -> void:
        if _ally(actor_ref.get_ref()) == null:
            visible = false
            queue_free()
            return
        queue_redraw()

    func _draw() -> void:
        var actor: Node = actor_ref.get_ref()
        var ally := _ally(actor)
        if ally == null: return
        var progress: float = 1.0-actor.state_timer/actor.SUPPORT_WINDUP
        var frame := clampi(int(clampf(progress,0,1)*entries.channel.frames.size()),0,entries.channel.frames.size()-1)
        paint.call(self,texture,entries.channel,frame,Vector2(0,-48),Vector2(44,44),int(actor.attack_direction))
        paint_link.call(self,texture,entries.link,frame,Vector2(0,-48),to_local(ally.global_position+Vector2(0,-54)),6.0)

class SupportRelease extends Node2D:
    var ally_ref: WeakRef
    var _player_ref: WeakRef = null
    var entry: Dictionary
    var texture: Texture2D
    var paint: Callable
    var age := 0.0
    var sampled := false
    const DURATION := .24

    func _cached_player(tree: SceneTree) -> Node:
        if tree == null:
            return null
        var cached: Node = _player_ref.get_ref() as Node if _player_ref != null else null
        if is_instance_valid(cached) and not cached.is_queued_for_deletion() and cached.is_inside_tree() and cached.get_tree() == tree and cached.is_in_group("player"):
            return cached
        var found := tree.get_first_node_in_group("player")
        _player_ref = weakref(found) if found != null else null
        return found

    func _process(delta: float) -> void:
        var ally: Node = ally_ref.get_ref()
        if not is_instance_valid(ally) or ally.is_queued_for_deletion() or ally.dying or not ally.world_residency_active():
            visible = false
            queue_free()
            return
        var player := _cached_player(get_tree())
        if player != null and player.get("ui_input_locked") == true: return
        if sampled: age += maxf(0,delta)
        else: sampled = true
        if age >= DURATION:
            queue_free()
            return
        queue_redraw()

    func _draw() -> void:
        var ally: Node = ally_ref.get_ref()
        if not is_instance_valid(ally) or ally.is_queued_for_deletion() or ally.dying or not ally.world_residency_active(): return
        var frame := clampi(int(age/DURATION*entry.frames.size()),0,entry.frames.size()-1)
        paint.call(self,texture,entry,frame,Vector2.ZERO,Vector2(48,48),1,clampf((DURATION-age)/.06,0,1))
