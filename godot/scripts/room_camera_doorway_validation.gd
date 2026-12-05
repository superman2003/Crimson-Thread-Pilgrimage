extends RefCounted
## Selection fixtures use production room/focus objects; no camera movement claim.
const ROOMS := preload("res://scripts/room_camera.gd")
const FOCUS := preload("res://scripts/camera_focus.gd")

func run(check: Callable, require_campaign_data := false) -> void:
    var focus := FOCUS.new()
    focus.region_bounds = Rect2(0,0,5000,3000)
    var rooms := ROOMS.new()
    for size in [Vector2(32,400),Vector2(400,32),Vector2(48,48),Vector2(8,8)]:
        var trigger := Rect2(Vector2(600,400),size)
        rooms.configure([
            {"id":"hall","layout_rect":[0,0,2000,2000],"camera_bounds":[0,0,2100,2100]},
            {"id":"narrow","visit_rects":[[600,400,size.x,size.y]],"camera_bounds":[400,200,1000,600]}
        ],focus)
        rooms.update(focus,Vector2(500,500))
        check.call(rooms.current.id=="hall","Narrow fixture starts in surrounding hall %s" % size)
        rooms.update(focus,trigger.position+Vector2.ONE,1.0/60)
        check.call(rooms.current.id=="hall","Entry edge retains doorway hysteresis %s" % size)
        rooms.update(focus,trigger.get_center(),1.0/60)
        check.call(rooms.current.id=="narrow","Thin trigger has a reachable decisive interior %s" % size)
        check.call(rooms.display_bounds.position.x>0 and rooms.display_bounds.position.x<400,"Thin room keeps eased limits %s" % size)
        rooms.update(focus,Vector2(trigger.end.x+8,trigger.get_center().y),1.0/60)
        check.call(rooms.current.id=="narrow","Exit edge retains current narrow view %s" % size)
        rooms.update(focus,Vector2(trigger.end.x+30,trigger.get_center().y),1.0/60)
        check.call(rooms.current.id=="hall","Leaving narrow room restores hall %s" % size)
    rooms.configure([],focus)
    check.call(rooms.current.is_empty() and not focus.locks.has(ROOMS.LOCK_ID),"Narrow room state is cleared on region reset")

    _drop_preview(check, rooms, focus, require_campaign_data)
    _seam_and_arrival_rules(check, rooms, focus)
    _six_region_doorway_and_lift_coverage(check, rooms, focus, require_campaign_data)


func _drop_preview(check: Callable, rooms: RefCounted, focus: RefCounted, require_campaign_data: bool) -> void:
    focus.region_bounds = Rect2(0,0,7000,7000)
    # The isolated contract has no campaign assets. Run the same geometry
    # assertions there, and use the actual authored rooms in a full checkout.
    for fixture in [
        ["demo_ch01_moss_bell_court", {"id":"bellbone_station", "visit_rects":[[2020,3010,420,250]], "camera_bounds":[2020,2664,420,576], "camera_drop_preview":[2220,3050,340,335]}, Vector2(2200,3160), Vector2(2354,3268),3268.0],
        ["demo_ch02_rain_foundry_canal", {"id":"flume_crawl", "visit_rects":[[3200,1030,740,676]], "camera_bounds":[3180,830,800,940], "camera_drop_preview":[3240,1510,340,382]}, Vector2(3760,1378), Vector2(3420,1700),1822.0]
    ]:
        var room: Dictionary = fixture[1]
        var id: String = room.id
        var path := "res://data/%s.json" % fixture[0]
        var source_rooms: Array = [room]
        var landing_y := float(fixture[4])
        var has_campaign_data := FileAccess.file_exists(path)
        if require_campaign_data:
            check.call(has_campaign_data, "%s full camera run reads authored campaign data" % id)
            if not has_campaign_data:
                continue
        if has_campaign_data:
            var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
            if not cfg is Dictionary or not cfg.get("map_rooms") is Array:
                check.call(false, "%s campaign room data is readable" % id)
                continue
            source_rooms = cfg.map_rooms
            if id == "flume_crawl":
                var tread: Dictionary = {}
                for platform in cfg.get("platforms", []):
                    if platform.get("id") == "pt01":
                        tread = platform
                        break
                var rect: Array = tread.get("rect", [])
                check.call(rect.size() == 4, "%s full camera run reads the physical pt01 tread" % id)
                if rect.size() != 4:
                    continue
                landing_y = float(rect[1])
            room = {}
            for entry in source_rooms:
                if entry.id == id:
                    room = entry
                    break
            if not room.has("camera_bounds"):
                check.call(false, "%s has an authored camera room" % id)
                continue
        rooms.configure(source_rooms,focus)
        var raw: Array = room.camera_bounds
        var ordinary := Rect2(raw[0],raw[1],raw[2],raw[3])
        rooms.update(focus,fixture[2])
        check.call(rooms.current.get("id","") == id and rooms.display_bounds == ordinary,"%s distant approach keeps the authored view" % id)
        rooms.update(focus,fixture[3],1.0/60)
        check.call(rooms.current.get("id","") == id and rooms.display_bounds.end.y > ordinary.end.y and rooms.display_bounds.end.y < ordinary.end.y + 24.0,"%s preview is eased without changing room ownership" % id)
        for tick in 60:
            rooms.update(focus,fixture[3],1.0/60)
        check.call(rooms.display_bounds.end.y >= landing_y + 48.0 and rooms.display_bounds.position == ordinary.position and rooms.display_bounds.size.x == ordinary.size.x,"%s reveals the physical landing edge plus bottom margin, not the other edges" % id)
        if id == "bellbone_station":
            for tick in 180:
                rooms.update(focus, Vector2(2404, 3268), 1.0 / 60.0)
            var before_edge: float = rooms.display_bounds.end.y
            for tick in 180:
                rooms.update(focus, Vector2(2463, 3268), 1.0 / 60.0)
            check.call(rooms.current.get("id", "") == id and is_equal_approx(rooms.display_bounds.end.y, before_edge),
                "bellbone preview does not pull up along sw_top before room handoff")
        focus.push_lock("boss_arena",Rect2(0,0,5000,5000),100,true,true)
        rooms.update(focus,fixture[3],1.0/60)
        check.call(focus.active_lock == "boss_arena","%s preview never overrides an event lock" % id)
        focus.remove_lock("boss_arena")
        for tick in 90:
            rooms.update(focus,fixture[2],1.0/60)
        check.call(rooms.current.get("id","") == id and rooms.display_bounds.is_equal_approx(ordinary),"%s leaving preview restores the unmodified limits" % id)
        if id == "flume_crawl" and has_campaign_data:
            # Follow the actual flume-to-pump drop: by pt01 the camera should
            # have handed off, not remain clamped to the flume preview.
            rooms.update(focus, fixture[3], 1.0/60)
            var tread_point := Vector2(3375, landing_y)
            for tick in range(1, 25):
                rooms.update(focus, (fixture[3] as Vector2).lerp(tread_point, float(tick) / 24.0), 1.0/60)
            check.call(rooms.current.get("id", "") == "pump_atrium" and rooms.display_bounds.end.y >= landing_y + 48.0,
                "Pump camera owns the physical landing and preserves bottom room at its actual contact point")
    _six_region_drop_previews(check, rooms, focus, require_campaign_data)
    rooms.configure([
        {"id":"invalid","layout_rect":[0,0,400,400],"camera_bounds":[0,0,600,600],
            "camera_drop_preview":[0,0,0,900]}
    ],focus)
    rooms.update(focus,Vector2(50,50))
    check.call(rooms.display_bounds == Rect2(0,0,600,600),"Invalid preview rectangles do not change authored limits")


func _six_region_drop_previews(check: Callable, rooms: RefCounted, focus: RefCounted, require_campaign_data: bool) -> void:
    # Authored blind-drop previews across all six chapters: distant approach stays
    # unmodified, drop lip eases smoothly to reveal the landing + 48px margin,
    # event locks still outrank exploration framing, and dropping hands off cleanly.
    var cases := [
        ["demo_ch01_moss_bell_court", "moss_descent", "overgrowth_gate", Vector2(1415, 3692), Vector2(1020, 3612), Vector2(660, 3900)],
        ["demo_ch01_moss_bell_court", "court_hub", "cistern_shaft", Vector2(2620, 3892), Vector2(3015, 3892), Vector2(3100, 4160)],
        ["demo_ch01_moss_bell_court", "cistern_shaft", "cistern_ring", Vector2(3100, 4160), Vector2(3100, 4620), Vector2(3100, 4830)],
        ["demo_ch01_moss_bell_court", "cistern_ring", "fake_moss_grotto", Vector2(3150, 4830), Vector2(3710, 5120), Vector2(3440, 5420)],
        ["demo_ch01_moss_bell_court", "tangle_maze", "vine_well", Vector2(1200, 4240), Vector2(1660, 4320), Vector2(1850, 4460)],
        ["demo_ch01_moss_bell_court", "maze_respite", "broken_branch_altar", Vector2(1640, 5120), Vector2(1350, 5120), Vector2(1330, 5332)],
        ["demo_ch01_moss_bell_court", "belfry_mid", "bell_marrow_cell", Vector2(3900, 910), Vector2(4100, 910), Vector2(4090, 1210)],
        ["demo_ch02_rain_foundry_canal", "pump_atrium", "well_b", Vector2(2640, 3320), Vector2(3020, 3320), Vector2(3130, 3560)],
        ["demo_ch02_rain_foundry_canal", "riser_shrine", "bellbone_wl_station", Vector2(1560, 2344), Vector2(1950, 2440), Vector2(2200, 2620)],
        ["demo_ch02_rain_foundry_canal", "hook_gallery", "valve_overlook", Vector2(5600, 1640), Vector2(4810, 2190), Vector2(4830, 2470)],
        ["demo_ch02_rain_foundry_canal", "silt_vault", "drowned_archive_pod", Vector2(4500, 4530), Vector2(3840, 4360), Vector2(3440, 4760)],
        ["demo_ch03_saltwhite_archive", "spine_chute", "sealed_stacks", Vector2(5550, 986), Vector2(5490, 1550), Vector2(5100, 1876)],
        ["demo_ch03_saltwhite_archive", "mezz_reading_ledges", "candle_mezzanine", Vector2(1700, 1718), Vector2(2280, 1980), Vector2(1540, 2240)],
        ["demo_ch04_broken_string_greenhouse", "canopy_west", "tree_crown", Vector2(2680, 918), Vector2(3320, 920), Vector2(3290, 1292)],
        ["demo_ch04_broken_string_greenhouse", "tree_heart", "root_vault", Vector2(3120, 1602), Vector2(2700, 1602), Vector2(2530, 1982)],
        ["demo_ch04_broken_string_greenhouse", "trellis_corner", "vine_ascent", Vector2(4795, 1006), Vector2(5360, 1186), Vector2(5335, 1468)],
        ["demo_ch05_obsidian_pilgrim_road", "mirror_pool", "cable_descent", Vector2(4860, 700), Vector2(5340, 700), Vector2(5720, 1130)],
        ["demo_ch05_obsidian_pilgrim_road", "banner_bridge", "pilgrim_camp", Vector2(710, 1300), Vector2(480, 1600), Vector2(380, 1910)],
        ["demo_ch06_silent_crown_core", "echo_rain", "echo_string", Vector2(4600, 1180), Vector2(4960, 1300), Vector2(4760, 1452)],
        ["demo_ch06_silent_crown_core", "ring_east", "core_shaft", Vector2(3820, 1810), Vector2(3130, 1930), Vector2(2900, 2078)],
        ["demo_ch06_silent_crown_core", "core_shaft", "bell_tongue_vault", Vector2(2900, 2078), Vector2(2920, 2660), Vector2(2760, 2900)],
    ]
    var loaded := {}
    for entry in cases:
        var chapter: String = entry[0]
        var src_id: String = entry[1]
        var dst_id: String = entry[2]
        var approach: Vector2 = entry[3]
        var drop_lip: Vector2 = entry[4]
        var landing: Vector2 = entry[5]
        var path := "res://data/%s.json" % chapter
        if not loaded.has(chapter):
            if not FileAccess.file_exists(path):
                if require_campaign_data:
                    check.call(false, "%s campaign file exists for six-region drop preview check" % chapter)
                loaded[chapter] = []
            else:
                var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
                loaded[chapter] = cfg.map_rooms if (cfg is Dictionary and cfg.get("map_rooms") is Array) else []
        var source_rooms: Array = loaded[chapter]
        if source_rooms.is_empty():
            continue
        var room := {}
        for item in source_rooms:
            if item is Dictionary and String(item.get("id", "")) == src_id:
                room = item
                break
        var label := "%s:%s->%s" % [chapter.substr(5, 4), src_id, dst_id]
        check.call(room.get("camera_bounds", []).size() == 4 and room.get("camera_drop_preview", []).size() == 4,
            "%s authors camera_bounds and camera_drop_preview" % label)
        if room.get("camera_bounds", []).size() != 4 or room.get("camera_drop_preview", []).size() != 4:
            continue
        rooms.configure(source_rooms, focus)
        var raw: Array = room.camera_bounds
        var ordinary := Rect2(raw[0], raw[1], raw[2], raw[3])
        rooms.update(focus, approach)
        check.call(rooms.current.get("id", "") == src_id and rooms.display_bounds.is_equal_approx(ordinary),
            "%s distant approach keeps ordinary framing" % label)
        rooms.update(focus, drop_lip, 1.0 / 60.0)
        check.call(rooms.current.get("id", "") == src_id and rooms.display_bounds.end.y > ordinary.end.y and rooms.display_bounds.end.y < float(room.camera_drop_preview[1]) + float(room.camera_drop_preview[3]),
            "%s drop lip eases preview without changing room ownership" % label)
        for tick in 60:
            rooms.update(focus, drop_lip, 1.0 / 60.0)
        check.call(rooms.display_bounds.end.y >= landing.y + 48.0 and rooms.display_bounds.position.is_equal_approx(ordinary.position) and is_equal_approx(rooms.display_bounds.size.x, ordinary.size.x),
            "%s converged preview reveals landing plus 48px bottom margin without shifting other edges" % label)
        focus.push_lock("boss_arena", Rect2(0, 0, 7000, 7000), 100, true, true)
        rooms.update(focus, drop_lip, 1.0 / 60.0)
        check.call(focus.active_lock == "boss_arena", "%s preview respects higher-priority event lock" % label)
        focus.remove_lock("boss_arena")
        for tick in 90:
            rooms.update(focus, approach, 1.0 / 60.0)
        check.call(rooms.current.get("id", "") == src_id and rooms.display_bounds.is_equal_approx(ordinary),
            "%s retreating to approach restores ordinary framing" % label)
        rooms.update(focus, drop_lip)
        for tick in range(1, 25):
            rooms.update(focus, drop_lip.lerp(landing, float(tick) / 24.0), 1.0 / 60.0)
        check.call(rooms.current.get("id", "") == dst_id and rooms.display_bounds.end.y >= landing.y + 48.0,
            "%s dropping hands off to target room with landing visible" % label)


func _seam_and_arrival_rules(check: Callable, rooms: RefCounted, focus: RefCounted) -> void:
    focus.region_bounds = Rect2(0, 0, 5000, 3000)
    rooms.configure([
        {"id": "hall", "layout_rect": [0, 1000, 1000, 600], "camera_bounds": [0, 800, 1000, 800]},
        {"id": "side", "layout_rect": [1060, 1000, 1000, 600], "camera_bounds": [1060, 920, 1000, 800]}
    ], focus)
    rooms.update(focus, Vector2(500, 1300))
    var hall_bounds: Rect2 = rooms.display_bounds
    rooms.update(focus, Vector2(1030, 1300), 1.0 / 60.0)
    check.call(rooms.current.get("id", "") == "hall" and focus.locks.has(ROOMS.LOCK_ID) and rooms.display_bounds == hall_bounds,
        "Short doorway seam retains last valid room framing instead of releasing to region bounds")
    rooms.update(focus, Vector2(1120, 1300), 1.0 / 60.0)
    check.call(rooms.current.get("id", "") == "side" and rooms.display_bounds.position.y > 800.0 and rooms.display_bounds.position.y < 920.0,
        "Entering next room after a seam preserves eased framing transition")

    rooms.configure([
        {"id": "hall", "layout_rect": [0, 1000, 1000, 600], "camera_bounds": [0, 800, 1000, 800]},
        {"id": "side", "layout_rect": [1000, 1000, 1000, 600], "camera_bounds": [1000, 920, 1000, 800]}
    ], focus)
    rooms.update(focus, Vector2(500, 1300))
    rooms.update(focus, Vector2(1008, 1300))
    check.call(rooms.current.get("id", "") == "side" and rooms.display_bounds == Rect2(1000, 920, 1000, 800),
        "Instant arrival within EDGE_MARGIN of previous room resolves destination cleanly")
    rooms.update(focus, Vector2(4500, 2500))
    check.call(rooms.current.is_empty() and not focus.locks.has(ROOMS.LOCK_ID),
        "Instant arrival outside authored rooms still releases room lock")
    rooms.configure([], focus)


func _any_zone_contains(rooms: RefCounted, point: Vector2) -> bool:
    for zone in rooms.zones:
        for rect in zone.get("triggers", []):
            if rect.has_point(point):
                return true
    return false


func _direct_gap_info(a: Rect2, b: Rect2) -> Dictionary:
    if a.end.x < b.position.x or b.end.x < a.position.x:
        var gx1 := a.end.x if a.end.x < b.position.x else b.end.x
        var gx2 := b.position.x if a.end.x < b.position.x else a.position.x
        var oy1 := maxf(a.position.y, b.position.y)
        var oy2 := minf(a.end.y, b.end.y)
        if oy1 <= oy2:
            return {"rect": Rect2(gx1, oy1, gx2 - gx1, oy2 - oy1), "horizontal": true, "span": gx2 - gx1}
    if a.end.y < b.position.y or b.end.y < a.position.y:
        var gy1 := a.end.y if a.end.y < b.position.y else b.end.y
        var gy2 := b.position.y if a.end.y < b.position.y else a.position.y
        var ox1 := maxf(a.position.x, b.position.x)
        var ox2 := minf(a.end.x, b.end.x)
        if ox1 <= ox2:
            return {"rect": Rect2(ox1, gy1, ox2 - ox1, gy2 - gy1), "horizontal": false, "span": gy2 - gy1}
    return {}


func _six_region_doorway_and_lift_coverage(check: Callable, rooms: RefCounted, focus: RefCounted, require_campaign_data: bool) -> void:
    focus.region_bounds = Rect2(0, 0, 10000, 10000)
    var chapters := [
        "demo_ch01_moss_bell_court",
        "demo_ch02_rain_foundry_canal",
        "demo_ch03_saltwhite_archive",
        "demo_ch04_broken_string_greenhouse",
        "demo_ch05_obsidian_pilgrim_road",
        "demo_ch06_silent_crown_core",
    ]
    for chapter in chapters:
        var path := "res://data/%s.json" % chapter
        if not FileAccess.file_exists(path):
            if require_campaign_data:
                check.call(false, "%s exists for doorway/lift coverage check" % chapter)
            continue
        var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
        if not cfg is Dictionary or not cfg.get("map_rooms") is Array:
            check.call(false, "%s is readable for doorway/lift coverage check" % chapter)
            continue
        var source_rooms: Array = cfg.map_rooms
        rooms.configure(source_rooms, focus)
        var room_map := {}
        for item in source_rooms:
            if item is Dictionary and item.has("id"):
                room_map[String(item.id)] = item
        var doorway_gaps: Array[String] = []
        var seen := {}
        for conn in cfg.get("connections", []):
            if not conn is Dictionary:
                continue
            var a_id := String(conn.get("from", ""))
            var b_id := String(conn.get("to", ""))
            if not room_map.has(a_id) or not room_map.has(b_id):
                continue
            var pair := "%s|%s" % ([a_id, b_id] if a_id < b_id else [b_id, a_id])
            if seen.has(pair):
                continue
            seen[pair] = true
            var a_raw: Array = room_map[a_id].get("visit_rects", [room_map[a_id].get("layout_rect", [])])[0]
            var b_raw: Array = room_map[b_id].get("visit_rects", [room_map[b_id].get("layout_rect", [])])[0]
            if a_raw.size() != 4 or b_raw.size() != 4:
                continue
            var a_rect := Rect2(a_raw[0], a_raw[1], a_raw[2], a_raw[3])
            var b_rect := Rect2(b_raw[0], b_raw[1], b_raw[2], b_raw[3])
            var info := _direct_gap_info(a_rect, b_rect)
            if info.is_empty():
                continue
            var gap: Rect2 = info.rect
            var span := float(info.span)
            if span <= 24.0 or span > 250.0:
                continue
            var horizontal := bool(info.horizontal)
            var mid := gap.get_center()
            if not _any_zone_contains(rooms, mid):
                doorway_gaps.append("%s<->%s@%s" % [a_id, b_id, mid])
                continue
            var start_pt := Vector2(gap.position.x - 10.0, mid.y) if horizontal else Vector2(mid.x, gap.position.y - 10.0)
            var end_pt := Vector2(gap.end.x + 10.0, mid.y) if horizontal else Vector2(mid.x, gap.end.y + 10.0)
            rooms.update(focus, start_pt)
            for step in range(1, 11):
                rooms.update(focus, start_pt.lerp(end_pt, float(step) / 10.0), 1.0 / 60.0)
                if rooms.current.is_empty() or not focus.locks.has(ROOMS.LOCK_ID) or not rooms.display_bounds.has_area():
                    doorway_gaps.append("%s<->%s@step%d" % [a_id, b_id, step])
                    break
        check.call(doorway_gaps.is_empty(), "%s direct doorways have continuous visit_rects and zero camera decouple (%s)" % [chapter.substr(5, 4), ",".join(doorway_gaps)])

        var lift_gaps: Array[String] = []
        for lift in cfg.get("cave_lifts", []):
            if not lift is Dictionary:
                continue
            var lift_id := String(lift.get("id", "lift"))
            var lx := float(lift.get("x", 0.0))
            var y_min := minf(float(lift.get("top_y", 0.0)), float(lift.get("bottom_y", 0.0)))
            var y_max := maxf(float(lift.get("top_y", 0.0)), float(lift.get("bottom_y", 0.0)))
            rooms.update(focus, Vector2(lx, y_min))
            var y := y_min
            while y <= y_max + 0.5:
                var pt := Vector2(lx, minf(y, y_max))
                if not _any_zone_contains(rooms, pt):
                    lift_gaps.append("%s@y=%.0f" % [lift_id, pt.y])
                    break
                rooms.update(focus, pt, 1.0 / 60.0)
                if rooms.current.is_empty() or not focus.locks.has(ROOMS.LOCK_ID) or not rooms.display_bounds.has_area():
                    lift_gaps.append("%s@decouple_y=%.0f" % [lift_id, pt.y])
                    break
                y += 20.0
        check.call(lift_gaps.is_empty(), "%s lift shafts have continuous visit_rects and zero camera decouple (%s)" % [chapter.substr(5, 4), ",".join(lift_gaps)])
    rooms.configure([], focus)
