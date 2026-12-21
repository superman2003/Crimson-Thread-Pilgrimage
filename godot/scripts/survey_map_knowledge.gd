extends RefCounted
## Pure knowledge and map-marker rules shared by regional and world maps.
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const CHANT_BEACON_RANGE := 950.0

static func public_room(room: Dictionary) -> bool:
	return String(room.get("kind","")) not in ["secret","reward","treasure","exit"] and not bool(room.get("hidden",false)) and not String(room.get("id","")).begins_with("upgrade_")

## Describes map height, never the player's location or whether a door is open.
static func room_context(config: Dictionary, flags: Dictionary, region: String, room_id: String) -> String:
	var journals: Variant=flags.get(JOURNAL.KEY,{})
	if not journals is Dictionary:return ""
	var journal: Variant=journals.get(region,{})
	if not journal is Dictionary or not journal.get("owned") is bool or not journal.owned:return ""
	var notes: Variant=journal.get("charted",{})
	if not notes is Dictionary:notes={}
	var known: Dictionary={}
	for room in config.get("map_rooms",[]):
		var id:=String(room.get("id",""))
		var charted:=false
		for key in notes:
			if key is String and (key==id or key.begins_with(id+"@")) and notes[key] is bool and notes[key]:charted=true
		if public_room(room) or charted:known[id]=room
	if not known.has(room_id):return ""
	var source: Dictionary=known[room_id]
	var source_rect:=_room_rect(source)
	var parts: Array[String]=[String(source.get("name",room_id))]
	var seen: Dictionary={}
	for link in config.get("connections",[]):
		var a:=String(link.get("from",""))
		var b:=String(link.get("to",""))
		var target:=b if a==room_id else a if b==room_id else ""
		if target==room_id or not known.has(target) or seen.has(target):continue
		seen[target]=true
		var rect:=_room_rect(known[target])
		if rect.size==Vector2.ZERO or source_rect.size==Vector2.ZERO:continue
		var difference:=rect.get_center().y-source_rect.get_center().y
		var direction:="↑ 图上较高" if difference < -64.0 else "↓ 图上较低" if difference > 64.0 else "↔ 相近高度"
		parts.append(direction+"："+String(known[target].get("name",target)))
	return " · ".join(parts)+"\n邻接不表示道路已开放；门与捷径状态请看各自标记。"

static func owner_room(config: Dictionary, area: Rect2) -> Dictionary:
	var center := area.get_center()
	var best: Dictionary = {}
	var best_area := INF
	for room in config.get("map_rooms", []):
		var rect: Rect2 = _room_rect(room)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0: continue
		# The whole feature must belong to a room. A center-only lookup leaks
		# features that straddle a nested room boundary.
		if rect.encloses(area) and rect.get_area() < best_area:
			best = room
			best_area = rect.get_area()
		if room.has("survey_extensions"):
			for extra in JOURNAL.extension_rects(room):
				if extra.encloses(area) and extra.get_area() < best_area:
					best = room
					best_area = extra.get_area()
	return best

static func visible(flags: Dictionary, region_id: String, config: Dictionary, area: Rect2) -> bool:
	if not JOURNAL.owned(flags, region_id): return false
	var room := owner_room(config, area)
	# In a large room only the charted sections show their features.
	return not room.is_empty() and JOURNAL.charted_at(flags, region_id, room, area.get_center())

static func gate_open(gate: Dictionary, inventory: Dictionary, flags: Dictionary) -> bool:
	var ability := String(gate.get("required_ability", ""))
	if ability.is_empty(): return false
	var action := String(gate.get("requires_action", ""))
	if not action.is_empty():
		var unlock_id := String(gate.get("permanent_action_unlock_id", gate.get("id", "")))
		return not unlock_id.is_empty() and bool(flags.get("action_gate_" + unlock_id, false))
	return int(inventory.get(ability, 0)) > 0

static func marker_text(gate: Dictionary, inventory: Dictionary, flags: Dictionary) -> String:
	return "▢" if gate_open(gate, inventory, flags) else "▣"

static func gate_tooltip(gate: Dictionary, inventory: Dictionary, flags: Dictionary) -> String:
	var title:=String(gate.get("required_ability_name",gate.get("required_ability","能力门")))
	if gate_open(gate,inventory,flags):return title+" · 已接通"
	if int(inventory.get(String(gate.get("required_ability","")),0))<=0:return title+" · 尚未取得"
	var instruction:=preload("res://scripts/authored_control_hints.gd").gate_instruction(String(gate.get("requires_action","")))
	return title+(" · "+instruction if not instruction.is_empty() else " · 已有能力，寻找通路")

static func marker_records(config: Dictionary, flags: Dictionary, region_id: String, inventory: Dictionary) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	for hazard in config.get("hazards", []):
		var rect := _data_rect(hazard)
		if visible(flags, region_id, config, rect):
			var room := owner_room(config, rect)
			records.append({"kind":"hazard", "id":String(hazard.get("id", "")), "rect":rect, "room_id":String(room.id), "text":"!", "tooltip":String(hazard.get("name", "危险"))})
	for gate in config.get("locked_gates", []):
		var rect := _data_rect(gate)
		if visible(flags, region_id, config, rect):
			var room := owner_room(config, rect)
			records.append({"kind":"gate", "id":String(gate.get("id", "")), "rect":rect, "room_id":String(room.id), "text":marker_text(gate, inventory, flags), "tooltip":gate_tooltip(gate,inventory,flags)})
	return records

## Lever shortcuts are dynamic doors: the map shows whether each charted lever
## has been pulled, and names the two rooms it joins.
static func shortcut_records(config: Dictionary, flags: Dictionary, region_id: String, opened: Dictionary) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	var names := {}
	# Only shortcut endpoints need labels; avoid segment construction for every
	# large unrelated room each time either map redraws.
	var relevant := {}
	for connection in config.get("connections", []):
		if connection is Dictionary and not String(connection.get("shortcut_id", "")).is_empty():
			relevant[String(connection.get("from", ""))] = true
			relevant[String(connection.get("to", ""))] = true
	for room in config.get("map_rooms", []):
		if relevant.has(String(room.get("id", ""))) and JOURNAL.charted_any(flags,region_id,room):names[String(room.get("id", ""))] = String(room.get("name", room.get("id", "")))
	for lever in config.get("interactives", []):
		var shortcut := String(lever.get("shortcut_id", ""))
		if shortcut.is_empty() or String(lever.get("kind", "")) != "lever": continue
		var position: Array = lever.get("position", [])
		if position.size() < 2: continue
		var rect := Rect2(float(position[0]) - 8.0, float(position[1]) - 8.0, 16.0, 16.0)
		if not visible(flags, region_id, config, rect): continue
		var joins := ""
		for connection in config.get("connections", []):
			if connection is Dictionary and String(connection.get("shortcut_id", "")) == shortcut:
				joins = "%s ⇄ %s" % [names.get(String(connection.get("from", "")), "未补绘邻室"), names.get(String(connection.get("to", "")), "未补绘邻室")]
		var is_open := opened.has(shortcut)
		var room := owner_room(config, rect)
		records.append({"kind":"shortcut", "id":shortcut, "rect":rect, "room_id":String(room.get("id", "")), "open":is_open,
			"text":"⇆" if is_open else "⊣", "tooltip":("捷径已接通：" if is_open else "捷径未接通，拉杆在此：") + joins})
	return records

## Returns the cartographer's trunk-route skeleton hint without disclosing any secret room.
static func trunk_hint(seller: Dictionary, config: Dictionary = {}) -> String:
	var authored: Variant = seller.get("trunk_hint", "")
	if authored is String and not String(authored).strip_edges().is_empty():
		return String(authored)
	var names: Array[String] = []
	for room in config.get("map_rooms", []):
		if not (room is Dictionary) or not public_room(room):
			continue
		var rname := String(room.get("name", room.get("id", "")))
		if not rname.is_empty() and not names.has(rname):
			names.append(rname)
			if names.size() >= 3:
				break
	return " → ".join(names)

## Pure distance & room-aware acoustic/visual sensing for an unpurchased region's cartographer.
static func chant_proximity(player_pos: Vector2, seller_pos: Vector2, flags: Dictionary, region_id: String, in_seller_room: bool = false, max_range: float = CHANT_BEACON_RANGE) -> Dictionary:
	var owned := JOURNAL.owned(flags, region_id)
	if not player_pos.is_finite() or not seller_pos.is_finite() or not is_finite(max_range) or max_range <= 0.0:
		return {
			"active": false,
			"owned": owned,
			"distance": INF,
			"max_range": max_range,
			"in_range": false,
			"in_seller_room": false,
			"strength": 0.0,
			"direction": Vector2.ZERO,
			"band": "silent",
		}
	var dist := player_pos.distance_to(seller_pos)
	var in_range := dist <= max_range
	var active := (not owned) and (in_range or in_seller_room)
	var raw_strength := clampf(1.0 - dist / max_range, 0.0, 1.0)
	var strength := 0.0 if not active else (maxf(0.24, raw_strength) if in_seller_room else raw_strength)
	var dir := (seller_pos - player_pos).normalized() if dist > 0.001 else Vector2.ZERO
	var band := "silent"
	if active:
		band = "close" if dist <= 280.0 else ("clear" if dist <= 620.0 else "faint")
	return {
		"active": active,
		"owned": owned,
		"distance": dist,
		"max_range": max_range,
		"in_range": in_range,
		"in_seller_room": in_seller_room,
		"strength": strength,
		"direction": dir,
		"band": band,
	}

## Public/charted trunk connections for the hand-drawn parchment draft; never leaks unvisited hidden rooms.
static func draft_trunk_links(config: Dictionary, flags: Dictionary, region_id: String) -> Array[Dictionary]:
	var links: Array[Dictionary] = []
	if not JOURNAL.owned(flags, region_id):
		return links
	var known_rects: Dictionary = {}
	for room in config.get("map_rooms", []):
		if not (room is Dictionary):
			continue
		var rid := String(room.get("id", ""))
		if rid.is_empty():
			continue
		if public_room(room) or JOURNAL.charted(flags, region_id, rid):
			var r := _room_rect(room)
			if r.size.x > 0.0 and r.size.y > 0.0:
				known_rects[rid] = r
	var seen := {}
	for conn in config.get("connections", []):
		if not (conn is Dictionary):
			continue
		var a := String(conn.get("from", ""))
		var b := String(conn.get("to", ""))
		if a.is_empty() or b.is_empty() or a == b:
			continue
		if not known_rects.has(a) or not known_rects.has(b):
			continue
		var pair_key := (a + "|" + b) if a < b else (b + "|" + a)
		if seen.has(pair_key):
			continue
		seen[pair_key] = true
		var ra: Rect2 = known_rects[a]
		var rb: Rect2 = known_rects[b]
		var ca := ra.get_center()
		var cb := rb.get_center()
		var dir := (cb - ca).normalized() if ca.distance_to(cb) > 0.01 else Vector2.RIGHT
		var p_from := _rect_border_point(ra, dir)
		var p_to := _rect_border_point(rb, -dir)
		links.append({
			"from": a,
			"to": b,
			"from_point": p_from,
			"to_point": p_to,
			"is_shortcut": not String(conn.get("shortcut_id", "")).is_empty(),
		})
	return links

static func _rect_border_point(rect: Rect2, dir: Vector2) -> Vector2:
	var c := rect.get_center()
	var half := rect.size * 0.5
	var sx := INF if absf(dir.x) < 0.0001 else half.x / absf(dir.x)
	var sy := INF if absf(dir.y) < 0.0001 else half.y / absf(dir.y)
	var t := minf(sx, sy)
	return c + dir * (t if is_finite(t) else 0.0)

static func _room_rect(room: Dictionary) -> Rect2:
	var value: Array = room.get("layout_rect", room.get("play_rect", []))
	return Rect2(value[0], value[1], value[2], value[3]) if value.size() >= 4 else Rect2()

static func _data_rect(data: Dictionary) -> Rect2:
	var value: Array = data.get("rect", [])
	return Rect2(value[0], value[1], value[2], value[3]) if value.size() >= 4 else Rect2()
