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
            rooms.update(focus, Vector2(2404, 3268))
            var before_edge: float = rooms.display_bounds.end.y
            rooms.update(focus, Vector2(2463, 3268))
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
    rooms.configure([
        {"id":"invalid","layout_rect":[0,0,400,400],"camera_bounds":[0,0,600,600],
            "camera_drop_preview":[0,0,0,900]}
    ],focus)
    rooms.update(focus,Vector2(50,50))
    check.call(rooms.display_bounds == Rect2(0,0,600,600),"Invalid preview rectangles do not change authored limits")
