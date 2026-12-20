extends RefCounted
## Cached loader and manifest-exact slice registry for the 13 P0 hand-drawn
## spatial kinetic gimmick & Bellway station sprite sheets (A-013 through A-025).
##
## Features:
##   - Exact sheet dimensions, cell/custom regions, content bounds, pivots, and
##     repeatable tile regions synchronized with `art_requests/missing_art_v1/manifest.json`.
##   - Safe runtime fallback: returns `null` / `false` cleanly (zero Godot errors)
##     when an image is missing, unhydrated (LFS pointer), or `force_fallback` is set.
##   - Automatic cache release on `SceneTree.root.tree_exiting` so headless and
##     OpenGL3 validation runs finish with zero leaked instances or resources.

static var force_fallback: bool = false
static var _textures: Dictionary = {}
static var _load_attempted: Dictionary = {}
static var _shutdown_hooked: bool = false

const SHEET_ORDER: Array[String] = [
	"resonance_bell_gate",
	"swinging_bell_platform",
	"foundry_steam_vent",
	"foundry_float_pontoon",
	"flip_plate",
	"archive_sliding_bookcase",
	"archive_counterweight_scale",
	"greenhouse_bloom_platform",
	"greenhouse_silk_catapult",
	"obsidian_funicular_carriage",
	"crown_clockwork_conveyor_pendulum",
	"crown_phase_bridge_gale_vent",
	"bellway_station_rig",
]

const SHEETS: Dictionary = {
	"resonance_bell_gate": {
		"id": "A-013",
		"path": "res://assets/sprites/world/gimmicks/resonance_bell_gate.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"slices": {
			"mother_bell": {
				"region": Rect2(0, 0, 256, 256),
				"content": Rect2(48, 21, 160, 214),
				"pivot": Vector2(128, 235),
				"manifest": true,
			},
			"sound_gate": {
				"region": Rect2(256, 0, 256, 256),
				"content": Rect2(300, 21, 169, 214),
				"pivot": Vector2(128, 235),
				"manifest": true,
			},
		},
	},
	"swinging_bell_platform": {
		"id": "A-014",
		"path": "res://assets/sprites/world/gimmicks/swinging_bell_platform.png",
		"size": Vector2i(256, 384),
		"grid": Vector2i(1, 1),
		"slices": {
			"main": {
				"region": Rect2(0, 0, 256, 384),
				"content": Rect2(27, 31, 202, 322),
				"pivot": Vector2(128, 31),
				"manifest": true,
			},
			"anchor": {
				"region": Rect2(50, 31, 156, 72),
				"content": Rect2(50, 31, 156, 72),
				"pivot": Vector2(78, 36),
				"manifest": false,
			},
			"chain_tile": {
				"region": Rect2(109, 191, 38, 30),
				"content": Rect2(109, 191, 38, 30),
				"pivot": Vector2(19, 15),
				"manifest": true,
			},
			"deck": {
				"region": Rect2(27, 250, 202, 103),
				"content": Rect2(27, 250, 202, 103),
				"pivot": Vector2(101, 33),
				"manifest": false,
			},
		},
	},
	"foundry_steam_vent": {
		"id": "A-015",
		"path": "res://assets/sprites/world/gimmicks/foundry_steam_vent.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"slices": {
			"vent": {
				"region": Rect2(0, 0, 256, 256),
				"content": Rect2(21, 30, 214, 205),
				"pivot": Vector2(128, 235),
				"manifest": true,
			},
			"steam": {
				"region": Rect2(256, 0, 256, 256),
				"content": Rect2(328, 21, 112, 214),
				"pivot": Vector2(128, 235),
				"manifest": true,
			},
		},
	},
	"foundry_float_pontoon": {
		"id": "A-016",
		"path": "res://assets/sprites/world/gimmicks/foundry_float_pontoon.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(1, 1),
		"slices": {
			"main": {
				"region": Rect2(0, 0, 384, 192),
				"content": Rect2(31, 74, 322, 102),
				"pivot": Vector2(192, 176),
				"manifest": true,
			},
		},
	},
	"flip_plate": {
		"id": "A-017",
		"path": "res://assets/sprites/world/gimmicks/flip_plate.png",
		"size": Vector2i(384, 128),
		"grid": Vector2i(3, 1),
		"slices": {
			"ready": {
				"region": Rect2(0, 0, 128, 128),
				"content": Rect2(11, 36, 106, 57),
				"pivot": Vector2(64, 64),
				"manifest": true,
			},
			"warning": {
				"region": Rect2(128, 0, 128, 128),
				"content": Rect2(140, 33, 105, 62),
				"pivot": Vector2(64, 64),
				"manifest": true,
			},
			"flipped": {
				"region": Rect2(256, 0, 128, 128),
				"content": Rect2(283, 17, 74, 95),
				"pivot": Vector2(64, 64),
				"manifest": true,
			},
		},
	},
	"archive_sliding_bookcase": {
		"id": "A-018",
		"path": "res://assets/sprites/world/gimmicks/archive_sliding_bookcase.png",
		"size": Vector2i(256, 384),
		"grid": Vector2i(1, 1),
		"slices": {
			"main": {
				"region": Rect2(0, 0, 256, 384),
				"content": Rect2(51, 31, 154, 322),
				"pivot": Vector2(128, 353),
				"manifest": true,
			},
		},
	},
	"archive_counterweight_scale": {
		"id": "A-019",
		"path": "res://assets/sprites/world/gimmicks/archive_counterweight_scale.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"slices": {
			"pulley": {
				"region": Rect2(0, 0, 256, 256),
				"content": Rect2(21, 35, 214, 187),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
			"platform": {
				"region": Rect2(256, 0, 256, 256),
				"content": Rect2(279, 21, 210, 214),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
		},
	},
	"greenhouse_bloom_platform": {
		"id": "A-020",
		"path": "res://assets/sprites/world/gimmicks/greenhouse_bloom_platform.png",
		"size": Vector2i(512, 192),
		"grid": Vector2i(4, 1),
		"slices": {
			"bud": {
				"region": Rect2(0, 0, 128, 192),
				"content": Rect2(46, 78, 37, 98),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
			"opening": {
				"region": Rect2(128, 0, 128, 192),
				"content": Rect2(159, 80, 66, 96),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
			"bloom": {
				"region": Rect2(256, 0, 128, 192),
				"content": Rect2(267, 97, 106, 79),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
			"folding": {
				"region": Rect2(384, 0, 128, 192),
				"content": Rect2(417, 86, 62, 90),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
		},
	},
	"greenhouse_silk_catapult": {
		"id": "A-021",
		"path": "res://assets/sprites/world/gimmicks/greenhouse_silk_catapult.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"slices": {
			"ready": {
				"region": Rect2(0, 0, 128, 192),
				"content": Rect2(11, 104, 106, 72),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
			"tension": {
				"region": Rect2(128, 0, 128, 192),
				"content": Rect2(139, 104, 106, 72),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
			"rebound": {
				"region": Rect2(256, 0, 128, 192),
				"content": Rect2(267, 104, 106, 72),
				"pivot": Vector2(64, 176),
				"manifest": true,
			},
		},
	},
	"obsidian_funicular_carriage": {
		"id": "A-022",
		"path": "res://assets/sprites/world/gimmicks/obsidian_funicular_carriage.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"slices": {
			"carriage": {
				"region": Rect2(0, 0, 256, 256),
				"content": Rect2(21, 24, 214, 208),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
			"rack_rail": {
				"region": Rect2(256, 0, 256, 256),
				"content": Rect2(277, 102, 214, 53),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
			"rack_rail_tile": {
				"region": Rect2(311, 102, 146, 53),
				"content": Rect2(311, 102, 146, 53),
				"pivot": Vector2(73, 26),
				"manifest": true,
			},
		},
	},
	"crown_clockwork_conveyor_pendulum": {
		"id": "A-023",
		"path": "res://assets/sprites/world/gimmicks/crown_clockwork_conveyor_pendulum.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"slices": {
			"conveyor": {
				"region": Rect2(0, 0, 256, 256),
				"content": Rect2(21, 53, 214, 151),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
			"pendulum": {
				"region": Rect2(256, 0, 256, 256),
				"content": Rect2(312, 21, 144, 214),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
			"pendulum_pivot": {
				"region": Rect2(312, 21, 70, 96),
				"content": Rect2(312, 21, 70, 96),
				"pivot": Vector2(39, 54),
				"manifest": false,
			},
			"pendulum_perch": {
				"region": Rect2(382, 150, 74, 85),
				"content": Rect2(382, 150, 74, 85),
				"pivot": Vector2(37, 52),
				"manifest": false,
			},
		},
	},
	"crown_phase_bridge_gale_vent": {
		"id": "A-024",
		"path": "res://assets/sprites/world/gimmicks/crown_phase_bridge_gale_vent.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(0, 0),
		"slices": {
			"phase_ghost": {
				"region": Rect2(0, 0, 256, 128),
				"content": Rect2(21, 26, 214, 77),
				"pivot": Vector2(128, 64),
				"manifest": true,
			},
			"phase_solid": {
				"region": Rect2(0, 128, 256, 128),
				"content": Rect2(21, 148, 214, 89),
				"pivot": Vector2(128, 64),
				"manifest": true,
			},
			"wind_vent": {
				"region": Rect2(256, 0, 256, 256),
				"content": Rect2(277, 26, 214, 204),
				"pivot": Vector2(128, 128),
				"manifest": true,
			},
		},
	},
	"bellway_station_rig": {
		"id": "A-025",
		"path": "res://assets/sprites/world/mechanisms/bellway_station_rig.png",
		"size": Vector2i(512, 384),
		"grid": Vector2i(1, 1),
		"slices": {
			"main": {
				"region": Rect2(0, 0, 512, 384),
				"content": Rect2(51, 31, 411, 322),
				"pivot": Vector2(256, 353),
				"manifest": true,
			},
		},
	},
}


static func _ensure_shutdown_hook() -> void:
	if _shutdown_hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and is_instance_valid(tree.root):
		if not tree.root.tree_exiting.is_connected(clear_cache):
			tree.root.tree_exiting.connect(clear_cache, CONNECT_ONE_SHOT)
		_shutdown_hooked = true


static func clear_cache() -> void:
	_textures.clear()
	_load_attempted.clear()
	_shutdown_hooked = false


static func all_sheet_keys() -> Array[String]:
	return SHEET_ORDER.duplicate()


static func sheet_spec(sheet_key: String) -> Dictionary:
	return SHEETS.get(sheet_key, {}) as Dictionary


static func sheet_path(sheet_key: String) -> String:
	var spec := sheet_spec(sheet_key)
	return String(spec.get("path", ""))


static func slice_names(sheet_key: String) -> Array[String]:
	var spec := sheet_spec(sheet_key)
	var slices: Variant = spec.get("slices", {})
	var out: Array[String] = []
	if slices is Dictionary:
		for k in (slices as Dictionary).keys():
			out.append(String(k))
	return out


static func slice_rect(sheet_key: String, slice_name: String = "main", use_content: bool = true) -> Rect2:
	var spec := sheet_spec(sheet_key)
	var slices: Variant = spec.get("slices", {})
	if not (slices is Dictionary):
		return Rect2()
	var entry: Variant = (slices as Dictionary).get(slice_name, {})
	if not (entry is Dictionary):
		return Rect2()
	var key := "content" if use_content else "region"
	var rect_val: Variant = (entry as Dictionary).get(key, Rect2())
	return rect_val as Rect2 if rect_val is Rect2 else Rect2()


static func slice_pivot(sheet_key: String, slice_name: String = "main") -> Vector2:
	var spec := sheet_spec(sheet_key)
	var slices: Variant = spec.get("slices", {})
	if not (slices is Dictionary):
		return Vector2.ZERO
	var entry: Variant = (slices as Dictionary).get(slice_name, {})
	if not (entry is Dictionary):
		return Vector2.ZERO
	var piv: Variant = (entry as Dictionary).get("pivot", Vector2.ZERO)
	return piv as Vector2 if piv is Vector2 else Vector2.ZERO


static func _has_valid_png_header(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 24:
		return false
	var header := f.get_buffer(8)
	return header.size() == 8 \
		and header[0] == 137 and header[1] == 80 and header[2] == 78 and header[3] == 71 \
		and header[4] == 13 and header[5] == 10 and header[6] == 26 and header[7] == 10


static func _has_imported_ctex(path: String) -> bool:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var text := FileAccess.get_file_as_string(import_path)
	var marker := "path=\""
	var start := text.find(marker)
	if start < 0:
		return false
	start += marker.length()
	var finish := text.find("\"", start)
	if finish <= start:
		return false
	var ctex_path := text.substr(start, finish - start)
	return not ctex_path.is_empty() and FileAccess.file_exists(ctex_path)


static func texture(sheet_key: String) -> Texture2D:
	if force_fallback:
		return null
	var path := sheet_path(sheet_key)
	if path.is_empty():
		return null
	if _textures.has(path):
		return _textures[path] as Texture2D
	if _load_attempted.has(path):
		return null
	_load_attempted[path] = true
	_ensure_shutdown_hook()

	var loaded: Texture2D = null
	var has_raw_png := _has_valid_png_header(path)
	var can_use_imported := _has_imported_ctex(path) or OS.has_feature("standalone")

	# Prefer Godot's imported CompressedTexture2D when present & raw asset is not an LFS pointer.
	if can_use_imported and (has_raw_png or not FileAccess.file_exists(path)):
		if ResourceLoader.exists(path, "Texture2D"):
			loaded = ResourceLoader.load(path, "Texture2D") as Texture2D

	# Fallback to direct PNG buffer decode when running locally before `--import`.
	if loaded == null and has_raw_png:
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK and not img.is_empty():
				loaded = ImageTexture.create_from_image(img)

	if loaded != null and loaded.get_width() > 0 and loaded.get_height() > 0:
		_textures[path] = loaded
		return loaded
	return null


static func draw_slice(
	canvas: CanvasItem,
	sheet_key: String,
	slice_name: String,
	dest_rect: Rect2,
	modulate: Color = Color.WHITE,
	flip_h: bool = false,
	flip_v: bool = false,
	use_content: bool = true
) -> bool:
	if canvas == null or dest_rect.size.x <= 0.0 or dest_rect.size.y <= 0.0:
		return false
	var tex := texture(sheet_key)
	if tex == null:
		return false
	var src := slice_rect(sheet_key, slice_name, use_content)
	if not src.has_area():
		return false
	var draw_dest := dest_rect
	# Godot 4.6 draw_texture_rect_region flips UVs in-place inside [position, position + abs(size)]
	# when size.x / size.y is negative; do not shift position by +size.
	if flip_h:
		draw_dest.size.x = -draw_dest.size.x
	if flip_v:
		draw_dest.size.y = -draw_dest.size.y
	canvas.draw_texture_rect_region(tex, draw_dest, src, modulate, false)
	return true


static func draw_rotated_slice(
	canvas: CanvasItem,
	sheet_key: String,
	slice_name: String,
	anchor_pos: Vector2,
	angle: float,
	local_rect: Rect2,
	modulate: Color = Color.WHITE,
	flip_h: bool = false,
	use_content: bool = true
) -> bool:
	if canvas == null or local_rect.size.x <= 0.0 or local_rect.size.y <= 0.0:
		return false
	var tex := texture(sheet_key)
	if tex == null:
		return false
	var src := slice_rect(sheet_key, slice_name, use_content)
	if not src.has_area():
		return false
	var draw_dest := local_rect
	# Godot 4.6 draw_texture_rect_region flips UVs in-place when size.x is negative.
	if flip_h:
		draw_dest.size.x = -draw_dest.size.x
	canvas.draw_set_transform(anchor_pos, angle, Vector2.ONE)
	canvas.draw_texture_rect_region(tex, draw_dest, src, modulate, false)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


static func draw_tiled_segment(
	canvas: CanvasItem,
	sheet_key: String,
	slice_name: String,
	from_pt: Vector2,
	to_pt: Vector2,
	thickness: float,
	axis_along: String = "x",
	modulate: Color = Color.WHITE
) -> int:
	if canvas == null or thickness <= 0.5:
		return 0
	var span := to_pt - from_pt
	var total := span.length()
	if total < 2.0:
		return 0
	var tex := texture(sheet_key)
	if tex == null:
		return 0
	var src := slice_rect(sheet_key, slice_name, true)
	if not src.has_area():
		return 0

	var drawn := 0
	if axis_along == "y":
		var tile_len := maxf(6.0, thickness * (src.size.y / maxf(1.0, src.size.x)))
		var rot := span.angle() - PI * 0.5
		canvas.draw_set_transform(from_pt, rot, Vector2.ONE)
		var cursor := 0.0
		while cursor < total - 0.5:
			var remain := total - cursor
			var seg_len := minf(tile_len, remain)
			var frac := seg_len / tile_len
			var sub_src := Rect2(src.position.x, src.position.y, src.size.x, maxf(1.0, src.size.y * frac))
			var dest := Rect2(-thickness * 0.5, cursor, thickness, seg_len)
			canvas.draw_texture_rect_region(tex, dest, sub_src, modulate, false)
			cursor += seg_len
			drawn += 1
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var tile_len := maxf(8.0, thickness * (src.size.x / maxf(1.0, src.size.y)))
		var rot := span.angle()
		canvas.draw_set_transform(from_pt, rot, Vector2.ONE)
		var cursor := 0.0
		while cursor < total - 0.5:
			var remain := total - cursor
			var seg_len := minf(tile_len, remain)
			var frac := seg_len / tile_len
			var sub_src := Rect2(src.position.x, src.position.y, maxf(1.0, src.size.x * frac), src.size.y)
			var dest := Rect2(cursor, -thickness * 0.5, seg_len, thickness)
			canvas.draw_texture_rect_region(tex, dest, sub_src, modulate, false)
			cursor += seg_len
			drawn += 1
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return drawn
