extends RefCounted
## An index of already inked places. No player position or travel operation.
const FLOORS = preload("res://scripts/map_floor_labels.gd")
const JOURNAL = preload("res://scripts/pilgrimage_cartography.gd")
const KNOWLEDGE = preload("res://scripts/survey_map_knowledge.gd")
const PINS = preload("res://scripts/map_player_pins.gd")
const SURVEY = preload("res://scripts/cartography_runtime.gd")
const ROUTES := preload("res://scripts/world_routes.gd")
const PASSAGE := preload("res://scripts/world_passage.gd")
const LANGUAGE := preload("res://scripts/ui_language.gd")

static func records(configs: Dictionary, flags: Dictionary, inventory: Dictionary, opened: Dictionary, region_names: Dictionary = {}) -> Array:
    var result: Array = []
    var safe := flags.duplicate(true)
    for region in configs:
        var journals: Variant = safe.get(JOURNAL.KEY,{})
        if not journals is Dictionary or not journals.get(region) is Dictionary:continue
        var journal: Dictionary = journals[region]
        if not journal.get("owned") is bool or not journal.owned:continue
        var config: Dictionary = configs[region]
        var known := {}
        var anchors := {}
        for room in config.get("map_rooms",[]):
            if not JOURNAL.charted_any(safe,region,room):continue
            var point := _room_anchor(config,safe,region,room)
            if not point.is_finite():continue
            known[String(room.id)] = room
            anchors[String(room.id)]=point
        for id in known:
            result.append(_record("room",id,region,config,known[id],anchors[id],_known_neighbors(config,known,id)))
        var markers: Array = KNOWLEDGE.marker_records(config,safe,region,inventory)
        markers.append_array(KNOWLEDGE.shortcut_records(config,safe,region,opened))
        for marker in markers:
            if not known.has(marker.room_id):continue
            var point: Vector2 = marker.rect.get_center()
            if not PINS.allowed(safe,region,config,point):continue
            var room: Dictionary = known[marker.room_id]
            var item := _record(String(marker.kind),String(marker.id),region,config,room,point,String(marker.tooltip))
            item.title = {"hazard":"已知危险","gate":"能力门","shortcut":"捷径"}.get(marker.kind,marker.kind) + " · " + String(room.get("name",room.id))
            result.append(item)
        if not region_names.is_empty():
            result.append_array(_cross_region_exits(config, region, region_names, safe, inventory))
    for pin in PINS.visible(safe,configs):
        var config: Dictionary = configs[pin.region_id]
        var point := Vector2(pin.position[0],pin.position[1])
        var room := PINS.owner(config,point)
        var item := _record("pin",str(pin.id),pin.region_id,config,room,point,"玩家自己的已知标记；查看不会移动角色。")
        item.title = "%s图钉 #%d · %s" % [PINS.NAMES[PINS.KINDS.find(pin.kind)],int(pin.id),String(room.get("name",room.id))]
        result.append(item)
    result.append_array(preload("res://scripts/hidden_clue_notes.gd").map_records(ROUTES.cached_hidden_clues(),configs,flags))
    return result

static func _cross_region_exits(config: Dictionary, region: String, region_names: Dictionary,
        flags: Dictionary, inventory: Dictionary) -> Array[Dictionary]:
    var exits: Array[Dictionary] = []
    for portal in config.get("interactives", []):
        var target := String(portal.get("target_config_id", ""))
        if portal.get("kind") != "world_portal" or target == region or not region_names.has(target):
            continue
        var id := String(portal.id)
        var point := Vector2(portal.position[0], portal.position[1])
        var room := PINS.owner(config, point)
        if room.is_empty() or not JOURNAL.charted_at(flags, region, room, point):
            continue
        var physical := PASSAGE.endpoint(region, id)
        var label := String(portal.get("label", "跨区出口")).get_slice(" → ", 0)
        var passage_name := String(physical.get("passage", {}).get("label", label))
        var access := ROUTES.access(portal, inventory, flags)
        var status := "已通" if access.open else "暂不可通 · %s" % String(access.label)
        # A physical passage mouth can require interaction even when the
        # original portal record does not; live world travel applies the override.
        var interact := physical.is_empty() or bool(portal.get("interact_to_enter", false)) \
            or bool(physical.get("source", {}).get("interact_to_enter", false))
        var instruction := "靠近入口后互动" if interact else "沿入口方向步行"
        var detail := "%s\n%s\n%s" % [String(room.get("name", room.id)), status, instruction]
        var item := _record("exit", id, region, config, room, point, detail)
        item.title = "%s → %s" % [passage_name, region_names[target]]
        exits.append(item)
    return exits


static func _known_neighbors(config: Dictionary, known: Dictionary, id: String) -> String:
    var lines: Array[String]=["已补绘房间 · "+String(known[id].get("name",id))]
    var seen:={}
    for connection in config.get("connections",[]):
        var a:=String(connection.get("from",""));var b:=String(connection.get("to",""))
        var target:=b if a==id else a if b==id else ""
        if not known.has(target) or target==id or seen.has(target):continue
        seen[target]=true
        var delta:=SURVEY.room_rect(known[target]).get_center().y-SURVEY.room_rect(known[id]).get_center().y
        lines.append(("↑ 较高" if delta < -64 else "↓ 较低" if delta > 64 else "↔ 同高")+"："+String(known[target].get("name",target)))
    lines.append("只列已补绘邻室；邻接不代表道路已经开放。")
    return "\n".join(lines)

static func _room_anchor(config: Dictionary, flags: Dictionary, region: String, room: Dictionary) -> Vector2:
    for part in JOURNAL.charted_parts(flags,region,room):
        for ratio in [Vector2(0.5,0.5),Vector2(0.25,0.25),Vector2(0.75,0.75)]:
            var point: Vector2 = part.position + part.size * ratio
            var owner := PINS.owner(config,point)
            if not owner.is_empty() and owner.id == room.id and PINS.allowed(flags,region,config,point):return point
    return Vector2.INF

static func _record(kind: String, id: String, region: String, config: Dictionary, room: Dictionary, point: Vector2, detail: String) -> Dictionary:
    return FLOORS.annotate({"key":kind+":"+region+":"+id,"kind":kind,"region":region,"region_name":String(config.get("chapter_name",region)),
        "room_id":String(room.get("id","")),"title":String(room.get("name",room.get("id",""))),"point":point,"detail":detail}, room)

static func regions(rows: Array) -> Array[Dictionary]:
    # The directory only receives public rows; never enumerate the world atlas.
    var known := {}
    for row in rows:
        if not known.has(String(row.region)):
            known[String(row.region)] = {"id":String(row.region),"name":String(row.region_name)}
    var result: Array[Dictionary] = []
    for row in known.values():result.append(row)
    result.sort_custom(func(a: Dictionary, b: Dictionary):return a.id < b.id)
    return result

static func search(rows: Array, query: String, kind: String = "all", region: String = "", clue_state: String = "") -> Array:
    var result: Array = []
    var tokens := query.left(64).to_lower().strip_edges().split(" ",false)
    for row in rows:
        if not clue_state.is_empty() and (row.get("kind","")!="clue" or row.get("clue_state","")!=clue_state):continue
        if not region.is_empty() and row.region != region:continue
        if kind != "all" and row.kind != kind:continue
        var fields: Array[String] = [String(row.title), String(row.region_name),
            String(row.detail), String(row.get("floor_name", ""))]
        var text := " ".join(fields).to_lower()
        if not tokens.is_empty() and row.kind == "exit" and TranslationServer.get_locale() == "en":
            for field in fields:
                text += " " + LANGUAGE.text(field).to_lower()
        var matches := true
        for token in tokens:
            if not text.contains(token):matches=false;break
        if matches:result.append(row)
    return result

static func arrange(rows: Array, mode: int = 0) -> Array:
    var result:=rows.duplicate(true)
    if mode not in [1,2,3]:return result
    result.sort_custom(func(a: Dictionary,b: Dictionary):
        var first:=String(a.get("region_name","")) if mode==1 else String(a.get("kind","")) if mode==2 else ""
        var second:=String(b.get("region_name","")) if mode==1 else String(b.get("kind","")) if mode==2 else ""
        if first!=second:return first.naturalnocasecmp_to(second)<0
        var order:=String(a.get("title","")).naturalnocasecmp_to(String(b.get("title","")))
        return order<0 if order!=0 else String(a.get("key",""))<String(b.get("key","")))
    return result

static func counts(rows: Array) -> Dictionary:
    var result:={}
    for row in rows:
        var kind:=String(row.get("kind",""))
        result[kind]=int(result.get(kind,0))+1
    return result
