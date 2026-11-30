extends RefCounted
## Selection fixtures use production room/focus objects; no camera movement claim.
const ROOMS := preload("res://scripts/room_camera.gd")
const FOCUS := preload("res://scripts/camera_focus.gd")

func run(check: Callable) -> void:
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

    _drop_preview(check, rooms, focus)


func _drop_preview(check: Callable, rooms: RefCounted, focus: RefCounted) -> void:
    focus.region_bounds = Rect2(0,0,7000,7000)
    # Use the shipped per-room data; the two physical edges are independently
    # anchored to sw_top and pt01. An unchanged camera fails both clearances.
    for fixture in [
        ["demo_ch01_moss_bell_court","bellbone_station",Vector2(2200,3160),Vector2(2354,3268),3268.0],
        ["demo_ch02_rain_foundry_canal","flume_crawl",Vector2(3760,1378),Vector2(3420,1700),1822.0]
    ]:
        var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % fixture[0]))
        var id: String = fixture[1]
        rooms.configure(cfg.map_rooms,focus)
        var room: Dictionary = {}
        for entry in cfg.map_rooms:
            if entry.id == id: room = entry
        var raw: Array = room.camera_bounds
        var ordinary := Rect2(raw[0],raw[1],raw[2],raw[3])
        rooms.update(focus,fixture[2])
        check.call(rooms.current.get("id","") == id and rooms.display_bounds == ordinary,"%s distant approach keeps the authored view" % id)
        rooms.update(focus,fixture[3],1.0/60)
        check.call(rooms.current.get("id","") == id and rooms.display_bounds.end.y > ordinary.end.y and rooms.display_bounds.end.y < ordinary.end.y + 24.0,"%s preview is eased without changing room ownership" % id)
        for tick in 60:
            rooms.update(focus,fixture[3],1.0/60)
        check.call(rooms.display_bounds.end.y >= float(fixture[4]) + 48.0 and rooms.display_bounds.position == ordinary.position and rooms.display_bounds.size.x == ordinary.size.x,"%s reveals the physical landing edge plus bottom margin, not the other edges" % id)
        focus.push_lock("boss_arena",Rect2(0,0,5000,5000),100,true,true)
        rooms.update(focus,fixture[3],1.0/60)
        check.call(focus.active_lock == "boss_arena","%s preview never overrides an event lock" % id)
        focus.remove_lock("boss_arena")
        for tick in 90:
            rooms.update(focus,fixture[2],1.0/60)
        check.call(rooms.current.get("id","") == id and rooms.display_bounds.is_equal_approx(ordinary),"%s leaving preview restores the unmodified limits" % id)
    rooms.configure([
        {"id":"invalid","layout_rect":[0,0,400,400],"camera_bounds":[0,0,600,600],
            "camera_drop_preview":[0,0,0,900]}
    ],focus)
    rooms.update(focus,Vector2(50,50))
    check.call(rooms.display_bounds == Rect2(0,0,600,600),"Invalid preview rectangles do not change authored limits")
