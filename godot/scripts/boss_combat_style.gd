extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
const BLINK_LANDING := preload("res://scripts/enemy_blink_landing.gd")
## Authored attack identities share collision primitives, not identical patterns.
static var catalog: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_combat_styles.json"))

static func apply(kind: String, profile: Dictionary) -> Dictionary:
    var style: Dictionary=catalog.bosses.get(kind,{})
    if style.is_empty():return profile
    var known:=false
    for command in profile.get("attacks",[]):
        if style.moves.has(String(command.get("id",""))):known=true
    if not known:return profile
    var result:=profile.duplicate(true)
    result.merge(style.profile,true);result.combat_identity=style.identity
    for command in result.get("attacks",[]):command.merge(style.moves.get(String(command.get("id","")),{}),true)
    return result

static func remember(actor: Node, delta: float, target: Node2D) -> void:
    if actor.kind!="silent_pilgrim_commander" or target==null:return
    actor.boss_history_clock+=delta
    if actor.boss_history_clock<.15:return
    actor.boss_history_clock=0.0
    actor.boss_target_history.append(target.global_position-Vector2(0,42))
    while actor.boss_target_history.size()>9:actor.boss_target_history.pop_front()

static func floor_point(actor: Node2D, x: float, fallback_y: float) -> Vector2:
    var terrain: Node=LEVEL_HOST.of(actor).get("chapter_terrain")
    if terrain!=null:
        var floor_y: float=terrain.floor_height(x,fallback_y,210)
        if is_finite(floor_y):fallback_y=floor_y
    return Vector2(x,fallback_y-5)

static func blink_destination(actor: Node2D, command: Dictionary) -> Vector2:
    return BLINK_LANDING.destination(actor, command, 155.0)

static func combo_stage(command: Dictionary, progress: float) -> Dictionary:
    var beats: Array=command.get("combo_beats",[])
    var width:=float(command.get("combo_beat_width",.17))
    var previous:=0.0
    for i in beats.size():
        var start:=float(beats[i]);var end:=minf(1.0,start+width)
        if progress<start:return {"key":"prepare"+str(i),"phase":"windup","index":i,"start":previous,"end":start,"contact":false}
        if progress<end:return {"key":"strike"+str(i),"phase":"active","index":i,"start":start,"end":end,"contact":true}
        previous=end
    return {"key":"settle","phase":"recover","index":beats.size(),"start":previous,"end":1.0,"contact":false}

static func spawn(actor: Node2D, command: Dictionary, warning: bool) -> bool:
    if not actor.is_boss:return false
    var pattern:=String(command.get("boss_pattern",""))
    var origin:=actor.global_position+Vector2(actor.attack_direction*18,-22)
    var count:=int(command.get("shot_count",1))
    var windup:=float(command.get("windup",.8)) if warning else 0.0
    var life:=float(command.get("hazard_life",.7))
    match pattern:
        "canopy_scythe":
            preload("res://scripts/boss_overhaul_rust_crown_guardian.gd").on_style_spawn(actor,command,warning)
            return false
        "canopy_rain":
            preload("res://scripts/boss_overhaul_rust_crown_guardian.gd").on_style_spawn(actor,command,warning)
            for i in count:
                actor._effect("projectile",origin+Vector2(0,-24),Vector2(actor.attack_direction*(50+i*29),-float(command.get("projectile_speed",145))-i*9),command,0,2.8)
            return true
        "canopy_pulses":
            return preload("res://scripts/boss_overhaul_rust_crown_guardian.gd").spawn_canopy_pulses(actor,command)
        "crown_alternating_wheels":
            for i in count:
                var side: int=-1 if i%2==0 else 1
                var speed:=float(command.get("projectile_speed",180))+floori(i/2)*float(command.get("speed_step",0))
                actor._effect("wave",actor.global_position+Vector2(0,24),Vector2(side*speed,0),command,floori(i/2)*.24,2.5)
            return true
        "canopy_root_chase":
            preload("res://scripts/boss_overhaul_rust_crown_guardian.gd").on_style_spawn(actor,command,warning)
            for i in count:
                var x:=lerpf(actor.global_position.x,actor.attack_target.x,float(i+1)/count)
                actor._effect("eruption",floor_point(actor,x,actor.global_position.y+40),Vector2.ZERO,command,windup+float(command.get("warning",.55))+i*.17,life)
            return true
        "scissor_pincer", "scissor_reversal":
            preload("res://scripts/boss_overhaul_sunken_hammer_smith.gd").on_style_spawn(actor,command,warning)
            return false
        "scissor_crosscut":
            var shears_ctrl:=preload("res://scripts/boss_overhaul_sunken_hammer_smith.gd")
            shears_ctrl.on_style_spawn(actor,command,warning)
            var heading: Vector2=shears_ctrl.compute_crosscut_heading(actor)
            actor._effect("beam",origin,heading,command,windup,life)
            return true
        "scissor_knot_row":
            preload("res://scripts/boss_overhaul_sunken_hammer_smith.gd").on_style_spawn(actor,command,warning)
            # This is one simultaneous release. Keep every hazard visible, but
            # don't let the first wound's knockback collect the entire row.
            if count <= 0:
                return true
            var wound_receipt: Array[bool] = [false]
            var radius := float(command.get("radius", 32.0))
            var spacing := float(command.get("spacing", 125.0))
            var dir := -1.0 if actor.attack_direction < 0 else 1.0
            var ideal_start: float = actor.global_position.x + dir * 100.0
            var span := _arena_hazard_bounds(actor, radius)
            var fit_count := count
            var start_x := ideal_start
            var end_x := ideal_start + dir * spacing * float(maxi(0, count - 1))
            if is_finite(span.x) and is_finite(span.y):
                var low := span.x
                var high := span.y
                var edge := high if dir > 0.0 else low
                var forward_origin := clampf(actor.global_position.x + dir * radius, low, high)
                var band_low := minf(forward_origin, edge)
                var band_high := maxf(forward_origin, edge)
                var available_forward := maxf(0.0, (edge - forward_origin) * dir)
                # Keep adjacent pool hit circles (radius + 23px each) from fusing into a solid wall
                # and never push knots behind the Boss when facing a wall.
                var min_sep := minf(spacing, maxf((radius + 23.0) * 2.0, radius * 2.0))
                if count > 1:
                    fit_count = mini(count, 1 + int(floor(available_forward / maxf(1.0, min_sep))))
                start_x = clampf(ideal_start, band_low, band_high)
                end_x = clampf(start_x + dir * spacing * float(maxi(0, fit_count - 1)), band_low, band_high)
                if fit_count > 1:
                    var min_span := minf(available_forward, float(fit_count - 1) * min_sep)
                    if absf(end_x - start_x) < min_span:
                        start_x = clampf(end_x - dir * min_span, band_low, band_high)
            for i in fit_count:
                var x: float = start_x if fit_count <= 1 else lerpf(start_x, end_x, float(i) / float(fit_count - 1))
                var knot: Node2D=actor._effect("pool",floor_point(actor,x,actor.global_position.y+40),Vector2.ZERO,command,windup+float(command.get("warning",.65)),life)
                if knot!=null:knot.shared_wound_receipt=wound_receipt
            return true
        "garden_staggered_roots":
            var wound_receipt: Array[bool] = [false]
            load("res://scripts/boss_overhaul_broken_string_gardener.gd").notify_style_spawn(actor, command, warning)
            var radius := float(command.get("radius", 25.0))
            var spacing := float(command.get("spacing", 120.0))
            var order := [0, 3, 1, 2]
            var lane_count := mini(count, order.size())
            var lane_xs: Array[float] = []
            for lane in range(order.size()):
                lane_xs.append(actor.attack_target.x + (float(lane) - 1.5) * spacing)
            lane_xs = _fit_ordered_span(lane_xs, _arena_hazard_bounds(actor, radius), maxf(radius * 2.0, 50.0))
            for step in lane_count:
                var lane: int = order[step]
                var root: Node2D = actor._effect("eruption", floor_point(actor, lane_xs[lane], actor.attack_target.y + 42.0), Vector2.ZERO, command, windup + float(command.get("warning", .65)) + step * .2, life)
                if root != null:
                    root.shared_wound_receipt = wound_receipt
            return true
        "garden_side_cage":
            var wound_receipt: Array[bool] = [false]
            load("res://scripts/boss_overhaul_broken_string_gardener.gd").notify_style_spawn(actor, command, warning)
            var radius := float(command.get("radius", 32.0))
            var cage_xs := _fit_side_cage(actor.attack_target.x, [-240.0, -125.0, 125.0, 240.0], _arena_hazard_bounds(actor, radius), maxf(radius * 2.0, 64.0))
            for x: float in cage_xs:
                var pool: Node2D = actor._effect("pool", floor_point(actor, x, actor.attack_target.y + 42.0), Vector2.ZERO, command, windup + float(command.get("warning", .85)), life)
                if pool != null:
                    pool.shared_wound_receipt = wound_receipt
            return true
        "duel_parry", "duel_thrust", "duel_overhead", "duel_three_beats":
            load("res://scripts/boss_overhaul_saltwhite_contract_judge.gd").ensure_attached(actor)
            return false
        "mirror_position_echo":
            var wound_receipt: Array[bool] = [false]
            var radius := float(command.get("radius", 31.0))
            var history: Array = actor.boss_attack_history
            var raw_xs: Array[float] = []
            var raw_ys: Array[float] = []
            for i in count:
                var position: Vector2 = history[maxi(0, history.size() - 1 - i * 2)] if not history.is_empty() else actor.attack_target + Vector2((i - 1) * float(command.get("spacing", 135)), 0)
                raw_xs.append(position.x)
                raw_ys.append(position.y)
            var prefer_dir := -1.0 if actor.attack_direction >= 0 else 1.0
            var resolved_xs := _separate_points(raw_xs, _arena_hazard_bounds(actor, radius), maxf(radius * 2.0, 62.0), prefer_dir)
            for i in count:
                var echo_pool: Node2D = actor._effect("pool", floor_point(actor, resolved_xs[i], raw_ys[i] + 42.0), Vector2.ZERO, command, windup + float(command.get("warning", .85)) + i * .22, life)
                if echo_pool != null:
                    echo_pool.shared_wound_receipt = wound_receipt
            return true
        "mirror_committed_shift":
            preload("res://scripts/boss_skill_art.gd").spawn_departure(actor,command)
            var blink_receipt: Array[bool] = [false]
            actor.boss_blink_wound_receipt = blink_receipt
            var mirror_shot := BLINK_LANDING.arrive_and_fire(actor, command, actor.boss_blink_destination, 290.0, 2.2)
            if mirror_shot != null:
                mirror_shot.shared_wound_receipt = actor.boss_blink_wound_receipt
            preload("res://scripts/boss_overhaul_silent_pilgrim_commander.gd").notify_spawn(actor, command, warning)
            return true
        "mirror_crescent", "mirror_low_skim":
            preload("res://scripts/boss_overhaul_silent_pilgrim_commander.gd").notify_spawn(actor, command, warning)
            return false
        "crown_gate_corridor":
            var remote:=command.duplicate(true);remote.remote_origin=true
            for offset: float in [-145.0,145.0]:
                var x:=clampf(actor.attack_target.x+offset,actor.arena_min_x+22,actor.arena_max_x-22)
                var floor:=floor_point(actor,x,actor.global_position.y+40)
                actor._effect("beam",floor-Vector2(0,float(command.get("beam_length",210))),Vector2.DOWN,remote,windup,life)
            preload("res://scripts/boss_overhaul_silent_crown_core.gd").notify_spawn(actor, command, warning)
            return true
        "crown_key_cleave", "crown_returning_keys":
            preload("res://scripts/boss_overhaul_silent_crown_core.gd").notify_spawn(actor, command, warning)
            return false
    return false

static func _arena_hazard_bounds(actor: Node2D, radius: float) -> Vector2:
    var arena_min := float(actor.arena_min_x)
    var arena_max := float(actor.arena_max_x)
    if not (is_finite(arena_min) and is_finite(arena_max)) or arena_min >= arena_max:
        return Vector2(-INF, INF)
    var low := minf(arena_min, arena_max) + radius
    var high := maxf(arena_min, arena_max) - radius
    if low > high:
        var mid := (arena_min + arena_max) * 0.5
        return Vector2(mid, mid)
    return Vector2(low, high)

static func _fit_ordered_span(xs: Array[float], bounds: Vector2, min_gap: float) -> Array[float]:
    var result: Array[float] = xs.duplicate()
    var count := result.size()
    if count == 0:
        return result
    var bounded := is_finite(bounds.x) and is_finite(bounds.y)
    if not bounded:
        return result
    var low := bounds.x
    var high := bounds.y
    if count == 1:
        result[0] = clampf(result[0], low, high)
        return result
    var span := result[count - 1] - result[0]
    var usable := maxf(0.0, high - low)
    if span > usable or span < minf(usable, float(count - 1) * min_gap):
        var step := usable / float(count - 1)
        for i in count:
            result[i] = low + step * float(i)
        return result
    var shift := 0.0
    if result[0] < low:
        shift = low - result[0]
    elif result[count - 1] > high:
        shift = high - result[count - 1]
    for i in count:
        result[i] = clampf(result[i] + shift, low, high)
    return result

static func _fit_side_cage(center_x: float, offsets: Array[float], bounds: Vector2, min_gap: float) -> Array[float]:
    var raw: Array[float] = []
    if offsets.is_empty():
        return raw
    for offset: float in offsets:
        raw.append(center_x + offset)
    var bounded := is_finite(bounds.x) and is_finite(bounds.y)
    if not bounded:
        return raw
    var low := bounds.x
    var high := bounds.y
    var target_count := raw.size()
    var kept: Array[float] = []
    for x: float in raw:
        if x >= low - 0.01 and x <= high + 0.01:
            kept.append(clampf(x, low, high))
    if kept.size() == target_count:
        return kept
    var safe_half := INF
    for offset: float in offsets:
        var dist := absf(offset)
        if dist > 0.0:
            safe_half = minf(safe_half, dist)
    if not is_finite(safe_half):
        safe_half = 125.0
    var west_space := maxf(0.0, center_x - low)
    var east_space := maxf(0.0, high - center_x)
    var open_dir := 1.0 if east_space >= west_space else -1.0
    var cramped_dir := -open_dir
    # Keep authored pools that still fit on the cramped side and compress the
    # remainder across the open span so the central safe exit around center_x stays intact.
    var placed: Array[float] = []
    for x: float in kept:
        if (x - center_x) * cramped_dir > 0.0:
            placed.append(x)
    var open_count := target_count - placed.size()
    var open_start := maxf(low, center_x + safe_half) if open_dir > 0.0 else minf(high, center_x - safe_half)
    var open_edge := high if open_dir > 0.0 else low
    var open_span := (open_edge - open_start) * open_dir
    if open_span >= -0.01 and (open_count <= 1 or open_span >= float(open_count - 1) * min_gap - 0.01):
        var step := 115.0 if open_count <= 1 else minf(115.0, maxf(0.0, open_span) / float(open_count - 1))
        for i in open_count:
            placed.append(clampf(open_start + open_dir * step * float(i), low, high))
        placed.sort()
        return placed
    return _separate_points(raw, bounds, min_gap, open_dir)

static func _separate_points(raw_xs: Array[float], bounds: Vector2, min_gap: float, prefer_dir: float) -> Array[float]:
    var count := raw_xs.size()
    if count == 0:
        return []
    var bounded := is_finite(bounds.x) and is_finite(bounds.y)
    var low := bounds.x if bounded else -INF
    var high := bounds.y if bounded else INF
    var gap := min_gap
    if bounded and count > 1:
        gap = minf(min_gap, maxf(0.0, high - low) / float(count - 1))
    var placed: Array[float] = []
    for i in count:
        var desired := clampf(raw_xs[i], low, high) if bounded else raw_xs[i]
        if not _has_gap_conflict(desired, placed, gap):
            placed.append(desired)
            continue
        var options: Array[float] = []
        for p: float in placed:
            for mult: int in [1, 2, 3]:
                var left_opt := p - gap * float(mult)
                var right_opt := p + gap * float(mult)
                if not bounded or (left_opt >= low - 0.01 and left_opt <= high + 0.01):
                    options.append(clampf(left_opt, low, high) if bounded else left_opt)
                if not bounded or (right_opt >= low - 0.01 and right_opt <= high + 0.01):
                    options.append(clampf(right_opt, low, high) if bounded else right_opt)
        if bounded:
            options.append(low)
            options.append(high)
        var best := desired
        var found := false
        var best_score := INF
        for opt: float in options:
            if _has_gap_conflict(opt, placed, gap):
                continue
            var dist := absf(opt - desired)
            var tie := 0.0 if signf(opt - desired) == prefer_dir else 0.001
            var score := dist + tie
            if not found or score < best_score:
                found = true
                best_score = score
                best = opt
        if not found and bounded:
            # Maximise clearance inside a tightly constrained arena.
            var best_clearance := -1.0
            for k in range(count * 2 + 1):
                var probe := lerpf(low, high, float(k) / float(count * 2))
                var clearance := INF
                for p: float in placed:
                    clearance = minf(clearance, absf(probe - p))
                if clearance > best_clearance:
                    best_clearance = clearance
                    best = probe
        placed.append(best)
    return placed

static func _has_gap_conflict(x: float, placed: Array[float], gap: float) -> bool:
    for p: float in placed:
        if absf(x - p) < gap - 0.01:
            return true
    return false
