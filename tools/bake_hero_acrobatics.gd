extends SceneTree
## Offline only. Run with Godot 4.6.1 and --headless --path godot --script <this file> -- <output directory>.
const CELS := preload("res://scripts/hero_acrobatics_cels.gd")
const VARIANTS := ["beast", "reaper", "wanderer"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Pass one output directory after --.")
		quit(2)
		return
	var output := ProjectSettings.globalize_path(args[0])
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Cannot create cel output directory: " + output)
		quit(2)
		return
	var clips := 0
	var count := 0
	for clip in CELS.ANIMATION_ORDER:
		var spec: Dictionary = CELS.ANIMATION_SPECS[clip]
		var palettes: Array = VARIANTS if spec.crest_dep else ["shared"]
		for palette in palettes:
			var bank := SpriteFrames.new()
			bank.remove_animation(&"default")
			bank.add_animation(clip)
			bank.set_animation_speed(clip, spec.fps)
			bank.set_animation_loop(clip, spec.loop)
			for frame_idx in int(spec.frames):
				var image := CELS.bake_cel_image(clip, frame_idx, palette)
				bank.add_frame(clip, ImageTexture.create_from_image(image))
				count += 1
			var dest := output.path_join("%s_%s.res" % [clip, palette])
			var err := ResourceSaver.save(bank, dest, ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				push_error("Could not save %s: %s" % [dest, error_string(err)])
				quit(2)
				return
			clips += 1
	print("HERO_CELS_BAKED clips=%d frames=%d" % [clips, count])
	quit(0)
