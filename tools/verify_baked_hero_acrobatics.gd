extends SceneTree
const CELS := preload("res://scripts/hero_acrobatics_cels.gd")
const PALETTES := ["beast", "reaper", "wanderer"]
func _initialize() -> void:
	call_deferred("verify")
func require_true(ok: bool, what: String) -> bool:
	if not ok:
		push_error(what)
		quit(2)
	return ok
func verify() -> void:
	if not require_true(CELS._clip_cache.is_empty(), "Cold cache was not empty"):return
	var cels := 0
	var resources := 0
	for clip in CELS.ANIMATION_ORDER:
		var spec: Dictionary = CELS.ANIMATION_SPECS[clip]
		var last: Texture2D
		for variant in PALETTES:
			var pal: String = variant if spec.crest_dep else "shared"
			var path := CELS.BAKED_DIR.path_join("%s_%s.res" % [clip, pal])
			var old_size: int = CELS._clip_cache.size()
			var start := Time.get_ticks_usec()
			var bank: SpriteFrames = CELS.get_lazy_frames(variant, clip)
			var load_ms := (Time.get_ticks_usec()-start)/1000.0
			var first := bank.get_frame_texture(clip, 0)
			if not require_true(FileAccess.file_exists(path) and first != null and first.resource_path.begins_with(path), "Missing exported path " + path):return
			if not require_true(int(spec.frames)==bank.get_frame_count(clip) and is_equal_approx(float(spec.fps),bank.get_animation_speed(clip)) and bool(spec.loop)==bank.get_animation_loop(clip), "Changed metadata " + path):return
			if pal=="shared" and last!=null:
				if not require_true(first==last and CELS._clip_cache.size()==old_size,"Shared texture was not shared " + path):return
			else:
				if not require_true(CELS._clip_cache.size()==old_size+1,"Load was not lazy " + path):return
				for i in int(spec.frames):
					var img:=bank.get_frame_texture(clip,i).get_image()
					var expected:=CELS.bake_cel_image(clip,i,pal)
					if not require_true(img.get_size()==expected.get_size() and img.get_format()==expected.get_format() and img.get_data()==expected.get_data(), "Cel image mismatch %s[%d]" % [path,i]):return
					cels+=1
				resources+=1
				print("QA BANK ", path, " load_ms=",load_ms)
			last=first
	if not require_true(cels==76 and resources==16 and CELS._clip_cache.size()==16,"Unexpected cel-bank size"):return
	CELS.clear_caches()
	if not require_true(CELS._clip_cache.is_empty() and CELS._frames_cache.is_empty(),"Clear did not release cached clips"):return
	print("QA CELS ",cels," ",resources)
	quit()
