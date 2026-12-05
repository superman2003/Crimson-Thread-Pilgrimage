extends RefCounted
const LEVEL_HOST := preload("res://scripts/level_host.gd")
## Active-world residency for low-risk, reconstructible interactions. Stateful
## portals, map sellers, gates, exits, enemies and bosses remain world-owned.
const HALF := Vector2(1280.0, 900.0)
const KEEP_MARGIN := 1100.0
const BUDGET_US := 2000
const MAX_BUILD_PER_FRAME := 2
const MAX_RELEASE_PER_FRAME := 2
const FIELDS := {"npcs": "npc", "save_points": "save_point", "interactives": "interaction"}
const MAP_SELLERS_PATH := "res://data/cartography_sellers.json"
const ENDING_WATCH_FLAGS := ["ending_chosen", "ending_a_done", "ending_b_done", "ending_c_done"]
const EVIDENCE_WATCH_FLAGS := ["true_ending_testimony_complete", "testimony_01", "testimony_02", "testimony_03", "testimony_04", "testimony_05", "testimony_06"]
static var _cached_seller_ids: Dictionary = {}
static var _seller_ids_loaded := false
var records: Dictionary = {}
var resident: Dictionary = {}
var pending_build: Array[String] = []
var pending_release: Array[String] = []
var npc_world_state_keys: Array[String] = []
var npc_watched_flags: Array[String] = []
var npc_flag_snapshot: Dictionary = {}
var npc_positions_dirty := false
var npc_position_refreshes := 0
var generation := -1
var host_instance_id := 0
var builds := 0
var releases := 0
var max_owned := 0
var last_frame_builds := 0
var last_frame_releases := 0
var critical_builds := 0
var warm_bypass_builds := 0
var warm_frame := -1
var warm_frame_builds := 0
var warm_frame_started_usec := 0
var last_window := Rect2()
var closed := false
var building_key := ""
var current_checkpoint_id := ""
var excluded_map_sellers := 0
var excluded_workshops := 0
var enemy_records: Dictionary = {}
var enemy_actors: Dictionary = {}
var enemy_builds := 0
var enemy_releases := 0
var enemy_arrival_suspensions := 0
var enemy_builds_this_frame := 0
var enemy_releases_this_frame := 0
const MAX_ENEMY_ACTIVATIONS_PER_FRAME := 4
const MAX_ENEMY_DEACTIVATIONS_PER_FRAME := 4

static func _seller_ids() -> Dictionary:
	if not _seller_ids_loaded:
		_cached_seller_ids.clear()
		var seller_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_SELLERS_PATH))
		if seller_data is Dictionary:
			for seller in seller_data.values():
				if seller is Dictionary:
					var seller_id := String(seller.get("npc_id", ""))
					if not seller_id.is_empty(): _cached_seller_ids[seller_id] = true
		_seller_ids_loaded = true
	return _cached_seller_ids

func _flag_watch_value(flags: Dictionary, flag: String) -> Variant:
	var val: Variant = flags.get(flag)
	if flag == "ending_chosen":
		return String(val) if val != null else ""
	return val != null and bool(val)

func _index_npc_world_states(host: Node) -> void:
	npc_world_state_keys.clear()
	npc_watched_flags.clear()
	npc_flag_snapshot.clear()
	npc_positions_dirty = false
	if host.get("world_mode") != true or host.get("world_narrative") == null:
		return
	var entries: Variant = host.world_narrative.get("entries")
	if not (entries is Dictionary):
		return
	var watched: Dictionary = {}
	for key in records:
		var record: Dictionary = records[key]
		if record.kind != "npc":
			continue
		var entry: Variant = entries.get(record.id)
		if not (entry is Dictionary):
			continue
		var states: Variant = entry.get("world_states")
		if not (states is Array) or states.is_empty():
			continue
		npc_world_state_keys.append(String(key))
		for flag in ENDING_WATCH_FLAGS:
			watched[flag] = true
		for state_value in states:
			if not (state_value is Dictionary):
				continue
			var state: Dictionary = state_value
			for list_key in ["flags_all", "flags_none", "flags_any"]:
				for flag_value in state.get(list_key, []):
					var flag := String(flag_value)
					if not flag.is_empty():
						watched[flag] = true
			if int(state.get("evidence_min", 0)) > 0:
				for flag in EVIDENCE_WATCH_FLAGS:
					watched[flag] = true
	if npc_world_state_keys.is_empty():
		return
	var flags: Dictionary = host.story_flags if host.get("story_flags") is Dictionary else {}
	for flag_key in watched.keys():
		var flag := String(flag_key)
		npc_watched_flags.append(flag)
		npc_flag_snapshot[flag] = _flag_watch_value(flags, flag)

func _sync_npc_positions_if_needed(host: Node) -> void:
	if npc_world_state_keys.is_empty():
		npc_positions_dirty = false
		return
	var flags: Dictionary = host.story_flags if host.get("story_flags") is Dictionary else {}
	var changed := npc_positions_dirty
	if not changed:
		for flag in npc_watched_flags:
			if _flag_watch_value(flags, flag) != npc_flag_snapshot.get(flag):
				changed = true
				break
	if not changed:
		return
	for flag in npc_watched_flags:
		npc_flag_snapshot[flag] = _flag_watch_value(flags, flag)
	npc_positions_dirty = false
	npc_position_refreshes += 1
	for key in npc_world_state_keys:
		if not records.has(key):
			continue
		var record: Dictionary = records[key]
		var authored: Array = record.data.position
		var fallback := Vector2(float(authored[0]), float(authored[1]))
		record.position = host._world_npc_residency_position(record.id, fallback)
		var actor: Variant = resident.get(key)
		if is_instance_valid(actor):
			actor.position = record.position

func configure(host: Node, config: Dictionary, next_generation: int, focus: Vector2) -> void:
	shutdown()
	closed = false
	generation = next_generation
	host_instance_id = host.get_instance_id()
	var seller_ids := _seller_ids()
	for field in FIELDS:
		var category: String = FIELDS[field]
		for data_value in config.get(field, []):
			if not data_value is Dictionary: continue
			var data: Dictionary = data_value
			var kind := String(data.get("kind", "")) if category == "interaction" else category
			if kind not in ["npc", "save_point", "lever"]: continue
			var id := String(data.get("id", ""))
			var position: Variant = data.get("position", [])
			if id.is_empty() or not position is Array or position.size() < 2: continue
			if kind == "npc" and seller_ids.has(id):
				excluded_map_sellers += 1
				continue
			# These IDs are the exact proximity checks in _near_workstation().
			# Crafting depends on their physical presence as workshop anchors.
			if kind == "npc" and id in ["npc_rain_smith_liu", "npc_threadsmith_apprentice", "npc_beeswax_vendor"]:
				excluded_workshops += 1
				continue
			var key := kind + ":" + id
			var point := Vector2(float(position[0]), float(position[1]))
			if kind == "npc":
				point = host._world_npc_residency_position(id, point)
			records[key] = {"kind": kind, "id": id, "data": data.duplicate(true), "position": point}
			var actor := LEVEL_HOST.find(host, NodePath(id)) as Area2D
			if actor != null: resident[key] = actor
	for data_value in config.get("enemy_spawns", []):
		if not data_value is Dictionary: continue
		var data: Dictionary = data_value
		var id := String(data.get("id", ""))
		var position: Variant = data.get("position", [])
		if id.is_empty() or not position is Array or position.size() < 2: continue
		enemy_records[id] = {"data": data.duplicate(true), "position": Vector2(float(position[0]), float(position[1]))}
	_index_npc_world_states(host)
	_update_window(host, focus, Vector2.ZERO, 0.0)
	_refresh_queues(host, focus)
	max_owned = maxi(max_owned, resident.size())

func update(host: Node, focus: Vector2, velocity: Vector2, delta: float) -> void:
	last_frame_builds = 0
	last_frame_releases = 0
	enemy_builds_this_frame = 0
	enemy_releases_this_frame = 0
	if closed or host_instance_id != host.get_instance_id() or generation != host.world_loader.generation or not focus.is_finite() or not velocity.is_finite(): return
	_update_window(host, focus, velocity, delta)
	_refresh_queues(host, focus)
	_update_enemy_residency(host)
	var started := Time.get_ticks_usec()
	while not pending_release.is_empty() and last_frame_releases < MAX_RELEASE_PER_FRAME:
		if Time.get_ticks_usec() - started >= BUDGET_US: break
		var key: String = pending_release.pop_front()
		if not resident.has(key): continue
		if not is_instance_valid(resident[key]):
			resident.erase(key)
			continue
		var actor: Area2D = resident[key]
		if _must_hold(host, key, actor): continue
		if not host._release_resident_interaction(records[key].kind, records[key].id, actor): continue
		resident.erase(key)
		last_frame_releases += 1
		releases += 1
	while not pending_build.is_empty() and last_frame_builds < MAX_BUILD_PER_FRAME:
		if Time.get_ticks_usec() - started >= BUDGET_US: break
		var key: String = pending_build.pop_front()
		if resident.has(key) or not records.has(key): continue
		var record: Dictionary = records[key]
		building_key = key
		var actor: Area2D = host._build_resident_interaction(record.kind, record.data)
		building_key = ""
		if actor == null: continue
		resident[key] = actor
		last_frame_builds += 1
		builds += 1
	max_owned = maxi(max_owned, resident.size())

func adopt_enemy(actor: Area2D) -> void:
	if closed or not is_instance_valid(actor) or bool(actor.get("is_boss")): return
	var id := String(actor.get("spawn_id"))
	if id.is_empty(): return
	var flags := {"process_mode": actor.process_mode, "visible": actor.visible,
		"monitoring": actor.monitoring, "monitorable": actor.monitorable,
		"collision_layer": actor.collision_layer, "collision_mask": actor.collision_mask}
	actor.set_meta("world_residency_active", true)
	enemy_records[id] = {"data": enemy_records.get(id, {}).get("data", {}).duplicate(true), "position": actor.position}
	enemy_actors[id] = {"actor": actor, "flags": flags, "active": true}

func _update_enemy_residency(host: Node) -> void:
	var activate: Array[String] = []
	var deactivate: Array[String] = []
	var keep_window := last_window.grow(KEEP_MARGIN)
	for id_value in enemy_actors.keys():
		var id := String(id_value)
		var entry: Dictionary = enemy_actors[id]
		var actor: Variant = entry.get("actor")
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			enemy_actors.erase(id)
			continue
		if bool(actor.get("dying")):
			continue
		if last_window.has_point(actor.position):
			if not bool(entry.active): activate.append(id)
		elif bool(entry.active) and not keep_window.has_point(actor.position) and _enemy_can_suspend(actor):
			deactivate.append(id)
	if activate.size() > 1:
		activate.sort_custom(func(a, b): return enemy_actors[a].actor.position.distance_squared_to(last_window.get_center()) < enemy_actors[b].actor.position.distance_squared_to(last_window.get_center()))
	if deactivate.size() > 1:
		deactivate.sort_custom(func(a, b): return enemy_actors[b].actor.position.distance_squared_to(last_window.get_center()) < enemy_actors[a].actor.position.distance_squared_to(last_window.get_center()))
	for id in activate.slice(0, MAX_ENEMY_ACTIVATIONS_PER_FRAME):
		_set_enemy_active(id, true)
		enemy_builds_this_frame += 1
		enemy_builds += 1
	for id in deactivate.slice(0, MAX_ENEMY_DEACTIVATIONS_PER_FRAME):
		_set_enemy_active(id, false)
		enemy_releases_this_frame += 1
		enemy_releases += 1

func _enemy_can_suspend(actor: Area2D) -> bool:
	if String(actor.get("state")) in ["windup", "active", "dying"]: return false
	var effects: Variant = actor.get("owned_attack_effects")
	if effects is Array:
		for effect in effects:
			if is_instance_valid(effect) and not effect.is_queued_for_deletion(): return false
	return true

func _set_enemy_active(id: String, active: bool) -> void:
	if not enemy_actors.has(id): return
	var entry: Dictionary = enemy_actors[id]
	var actor: Variant = entry.get("actor")
	if not is_instance_valid(actor) or bool(entry.active) == active: return
	var flags: Dictionary = entry.flags
	if active:
		actor.process_mode = int(flags.process_mode)
		actor.show()
		actor.collision_layer = int(flags.collision_layer)
		actor.collision_mask = int(flags.collision_mask)
		actor.monitoring = bool(flags.monitoring)
		actor.monitorable = bool(flags.monitorable)
		actor.set_meta("world_residency_active", true)
	else:
		# Keep the actor in its canonical group for resets, saves and state cleanup;
		# attack/target consumers consult the residency flag before acting on it.
		if String(actor.get("state")) == "support" and actor.has_method("_finish_support"):
			actor._finish_support()
		actor.monitoring = false
		actor.monitorable = false
		actor.hide()
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		actor.set_meta("world_residency_active", false)
	entry.active = active

func warm_enemy_arrival(host: Node, focus: Vector2) -> void:
	if closed or host_instance_id != host.get_instance_id(): return
	_update_window(host, focus, Vector2.ZERO, 0.0)
	# All camera-window enemies are critical arrival work: activate them before
	# world_loading is cleared so no visible encounter frame is skipped.
	var keep_window := last_window.grow(KEEP_MARGIN)
	for id_value in enemy_actors.keys():
		var id := String(id_value)
		var actor: Variant = enemy_actors[id].get("actor")
		if not is_instance_valid(actor): continue
		if last_window.has_point(actor.position):
			_set_enemy_active(id, true)
		elif not keep_window.has_point(actor.position) and bool(enemy_actors[id].active) and _enemy_can_suspend(actor):
			_set_enemy_active(id, false)
			enemy_releases += 1
			enemy_arrival_suspensions += 1

func all_enemy_actors() -> Array[Area2D]:
	var result: Array[Area2D] = []
	var seen: Dictionary = {}
	for entry in enemy_actors.values():
		var actor: Variant = entry.get("actor")
		if is_instance_valid(actor) and not seen.has(actor.get_instance_id()):
			result.append(actor)
			seen[actor.get_instance_id()] = true
	return result

func clear_enemy_actors() -> void:
	for id_value in enemy_actors.keys():
		var actor: Variant = enemy_actors[id_value].get("actor")
		if is_instance_valid(actor):
			if actor.has_method("_cancel_attack_effects"): actor._cancel_attack_effects()
			actor.queue_free()
	enemy_actors.clear()

func _update_window(host: Node, focus: Vector2, velocity: Vector2, delta: float) -> void:
	var local_focus: Vector2 = host.to_local(focus)
	var sweep := velocity * clampf(delta, 0.0, 0.25)
	var critical := Rect2(local_focus - HALF, HALF * 2.0).expand(local_focus + sweep - HALF).expand(local_focus + sweep + HALF)
	var viewport: Vector2 = host.get_viewport_rect().size
	var zoom := Vector2.ONE
	if is_instance_valid(host.player):
		var camera := host.player.get_node_or_null("Camera2D") as Camera2D
		if camera != null: zoom = camera.zoom
	var half_view := Vector2(maxf(HALF.x, viewport.x / maxf(0.25, zoom.x) + 256.0), maxf(HALF.y, viewport.y / maxf(0.25, zoom.y) + 256.0))
	last_window = critical.merge(Rect2(local_focus - half_view, half_view * 2.0))

func _refresh_queues(host: Node, focus: Vector2) -> void:
	var keep: Rect2 = last_window.grow(KEEP_MARGIN)
	current_checkpoint_id = String(host.active_save_point_id)
	_sync_npc_positions_if_needed(host)
	pending_build.clear()
	pending_release.clear()
	for key in records:
		var record: Dictionary = records[key]
		var actor: Area2D
		if resident.has(key) and is_instance_valid(resident[key]):
			actor = resident[key]
		else:
			resident.erase(key)
		if record.kind != "npc" and is_instance_valid(actor):
			record.position = actor.position
		var local_point: Vector2 = record.position
		if (last_window.has_point(local_point) or (record.kind == "save_point" and String(host.active_save_point_id) == record.id)) and (actor == null or not is_instance_valid(actor)):
			pending_build.append(key)
		elif not keep.has_point(local_point) and actor != null and is_instance_valid(actor) and not _must_hold(host, key, actor):
			pending_release.append(key)
	if pending_build.size() > 1 or pending_release.size() > 1:
		var local_focus: Vector2 = host.to_local(focus)
		if pending_build.size() > 1:
			pending_build.sort_custom(func(a, b): return records[a].position.distance_squared_to(local_focus) < records[b].position.distance_squared_to(local_focus))
		if pending_release.size() > 1:
			pending_release.sort_custom(func(a, b): return records[b].position.distance_squared_to(local_focus) < records[a].position.distance_squared_to(local_focus))

func _must_hold(host: Node, key: String, actor: Area2D) -> bool:
	if actor == host.nearby_interactable: return true
	if String(host.active_overlay) == "dialogue" and is_instance_valid(host.ui_shell) and host.ui_shell.dialogue_area == actor: return true
	if key.begins_with("save_point:") and String(host.active_save_point_id) == String(records[key].id): return true
	if is_instance_valid(host.ui_shell) and host.ui_shell.dialogue_area == actor: return true
	return host.player != null and is_instance_valid(host.player) and host.player.global_position.distance_to(actor.global_position) <= 190.0

func warm_arrival(host: Node, focus: Vector2) -> void:
	if closed or host_instance_id != host.get_instance_id(): return
	# Arrival and respawn readiness is critical work. It may exceed the normal
	# frame admission cap; the snapshot reports these builds separately.
	_update_window(host, focus, Vector2.ZERO, 0.0)
	_refresh_queues(host, focus)
	# Call before publishing a newly assembled region so every interaction in
	# the camera/arrival window is already present when input becomes available.
	var warmed := 0
	var frame := Engine.get_process_frames()
	if frame != warm_frame:
		warm_frame = frame
		warm_frame_builds = 0
		warm_frame_started_usec = Time.get_ticks_usec()
	while not pending_build.is_empty():
		var key: String = pending_build.pop_front()
		if resident.has(key) or not records.has(key): continue
		var record: Dictionary = records[key]
		var bypass_admission := warm_frame_builds >= MAX_BUILD_PER_FRAME or Time.get_ticks_usec() - warm_frame_started_usec >= BUDGET_US
		building_key = key
		var actor: Area2D = host._build_resident_interaction(record.kind, record.data)
		building_key = ""
		if actor == null: continue
		resident[key] = actor
		builds += 1
		warmed += 1
		warm_frame_builds += 1
		critical_builds += 1
		if bypass_admission: warm_bypass_builds += 1
	max_owned = maxi(max_owned, resident.size())

func should_defer(kind: String, data: Dictionary, host: Node) -> bool:
	if closed: return false
	var key := kind + ":" + String(data.get("id", ""))
	if building_key == key or not records.has(key): return false
	var point: Vector2 = records[key].position
	if kind == "save_point" and String(host.active_save_point_id) == String(data.get("id", "")): return false
	return not last_window.has_point(point)

func adopt(kind: String, id: String, actor: Area2D) -> void:
	var key := kind + ":" + id
	if records.has(key) and is_instance_valid(actor):
		resident[key] = actor
		max_owned = maxi(max_owned, resident.size())

func refresh_actor_position(kind: String, id: String, position: Vector2) -> void:
	var key := kind + ":" + id
	if records.has(key) and position.is_finite(): records[key].position = position

func snapshot() -> Dictionary:
	var live := 0
	var visible_candidates := 0
	var visible_resident := 0
	for key in resident:
		if is_instance_valid(resident[key]):
			live += 1
			if last_window.has_point(records[key].position): visible_resident += 1
	for record in records.values():
		if last_window.has_point(record.position): visible_candidates += 1
	var checkpoint_resident := true
	for key in records:
		if records[key].kind == "save_point" and String(records[key].id) == current_checkpoint_id:
			checkpoint_resident = resident.has(key) and is_instance_valid(resident[key])
			break
	return {"authored": records.size(), "eligible": records.size(), "resident": live,
		"excluded_map_sellers": excluded_map_sellers, "excluded_workshops": excluded_workshops,
		"window_eligible": visible_candidates, "window_resident": visible_resident,
		"window_ready": visible_resident >= visible_candidates,
		"checkpoint_id": current_checkpoint_id, "checkpoint_resident": checkpoint_resident,
		"arrival_ready": visible_resident >= visible_candidates and checkpoint_resident,
		"pending_build": pending_build.size(), "pending_release": pending_release.size(),
		"builds": builds, "releases": releases, "max_owned": max_owned,
		"last_frame_builds": last_frame_builds, "last_frame_releases": last_frame_releases,
		"normal_max_operations": MAX_BUILD_PER_FRAME + MAX_RELEASE_PER_FRAME,
		"critical_builds": critical_builds, "warm_bypass_builds": warm_bypass_builds,
		"generation": generation, "window": last_window,
		"enemy_authored": enemy_records.size(), "enemy_tracked": enemy_actors.size(),
		"enemy_active": _count_enemy_active(), "enemy_suspended": enemy_actors.size() - _count_enemy_active(),
		"enemy_activations": enemy_builds, "enemy_deactivations": enemy_releases,
		"enemy_arrival_suspensions": enemy_arrival_suspensions,
		"enemy_last_frame_activations": enemy_builds_this_frame,
		"enemy_last_frame_deactivations": enemy_releases_this_frame,
		"enemy_frame_activation_limit": MAX_ENEMY_ACTIVATIONS_PER_FRAME,
		"enemy_frame_deactivation_limit": MAX_ENEMY_DEACTIVATIONS_PER_FRAME}

func _count_enemy_active() -> int:
	var count := 0
	for entry in enemy_actors.values():
		if bool(entry.get("active", false)): count += 1
	return count

func shutdown() -> void:
	closed = true
	host_instance_id = 0
	records.clear()
	resident.clear()
	pending_build.clear()
	pending_release.clear()
	npc_world_state_keys.clear()
	npc_watched_flags.clear()
	npc_flag_snapshot.clear()
	npc_positions_dirty = false
	enemy_records.clear()
	enemy_actors.clear()
