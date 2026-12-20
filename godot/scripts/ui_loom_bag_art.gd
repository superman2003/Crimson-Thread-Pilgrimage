extends RefCounted
## Static-cached loader and slice renderer for the 4 P1 Crest Loom, Bag Specimen
## Stage, and Illuminated Journal Folio hand-drawn sprite sheets (C-018..C-021).
## Verifies the 8-byte PNG magic header before loading so unhydrated Git LFS
## pointers or missing files return null cleanly without Godot loader errors,
## falling back to Image.load_png_from_buffer() for un-imported local PNGs.
## Auto-releases cached textures on SceneTree root tree_exiting for leak-free shutdown.

const PNG_MAGIC: Array[int] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

const SHEET_CREST_MANDALAS := "res://assets/ui/build/crest_loom_mandalas_3.png"
const SHEET_CREST_SOCKETS := "res://assets/ui/build/crest_socket_bezels_and_locks.png"
const SHEET_BAG_STAGE := "res://assets/ui/menus/bag_specimen_stage_and_signets.png"
const SHEET_JOURNAL_FOLIO := "res://assets/ui/menus/journal_folio_decorations.png"

const ALL_SHEETS: Array[String] = [
	SHEET_CREST_MANDALAS,
	SHEET_CREST_SOCKETS,
	SHEET_BAG_STAGE,
	SHEET_JOURNAL_FOLIO,
]

const SHEET_EXPECTED_SIZES := {
	SHEET_CREST_MANDALAS: Vector2i(1536, 512),
	SHEET_CREST_SOCKETS: Vector2i(640, 256),
	SHEET_BAG_STAGE: Vector2i(512, 512),
	SHEET_JOURNAL_FOLIO: Vector2i(512, 512),
}

# C-018 (1536x512, 3x1, cell 512x512, pivot [256, 256])
const MANDALA_RECTS := {
	"crimson": Rect2(41.0, 44.0, 430.0, 425.0),
	"bronze": Rect2(553.0, 42.0, 430.0, 428.0),
	"salt": Rect2(1065.0, 44.0, 430.0, 424.0),
}

# C-019 (640x256, 5x2, cell 128x128, pivot [64, 64])
const SOCKET_RECTS := {
	"arch": Rect2(14.0, 11.0, 101.0, 106.0),
	"diamond": Rect2(139.0, 11.0, 106.0, 106.0),
	"octagon": Rect2(267.0, 11.0, 106.0, 106.0),
	"circle": Rect2(395.0, 12.0, 106.0, 105.0),
	"padlock": Rect2(523.0, 19.0, 106.0, 90.0),
	"arch_lit": Rect2(13.0, 139.0, 102.0, 106.0),
	"diamond_lit": Rect2(140.0, 139.0, 105.0, 106.0),
	"octagon_lit": Rect2(267.0, 139.0, 106.0, 106.0),
	"circle_lit": Rect2(395.0, 140.0, 106.0, 105.0),
	"chain": Rect2(523.0, 184.0, 106.0, 17.0),
}
const CHAIN_TILE_RECT := Rect2(573.0, 184.0, 27.0, 17.0)

# C-020 (512x512, 7 regions: stage, counter, 5 category signets)
const BAG_STAGE_RECTS := {
	"stage": Rect2(32.0, 21.0, 193.0, 214.0),
	"counter": Rect2(277.0, 89.0, 214.0, 78.0),
	"all": Rect2(15.0, 311.0, 82.0, 83.0),
	"relic": Rect2(115.0, 310.0, 83.0, 84.0),
	"material": Rect2(215.0, 310.0, 83.0, 84.0),
	"tool": Rect2(315.0, 311.0, 82.0, 83.0),
	"quest": Rect2(414.0, 310.0, 84.0, 84.0),
}

# C-021 (512x512, 9 regions: 4 corners, quill header, 3 wax seals, silk bookmark)
const JOURNAL_FOLIO_RECTS := {
	"top_left": Rect2(11.0, 21.0, 106.0, 86.0),
	"top_right": Rect2(142.0, 21.0, 101.0, 86.0),
	"bottom_left": Rect2(271.0, 31.0, 99.0, 66.0),
	"bottom_right": Rect2(400.0, 32.0, 97.0, 65.0),
	"quill": Rect2(31.0, 149.0, 322.0, 87.0),
	"testimony": Rect2(14.0, 270.0, 101.0, 101.0),
	"quest": Rect2(143.0, 270.0, 99.0, 101.0),
	"guardian": Rect2(267.0, 269.0, 106.0, 102.0),
	"bookmark": Rect2(413.0, 159.0, 71.0, 322.0),
}
const QUILL_DIVIDER_SUBRECT := Rect2(108.0, 196.0, 245.0, 32.0)

static var _sheet_cache: Dictionary = {}
static var _missing_cache: Dictionary = {}
static var _atlas_cache: Dictionary = {}
static var _fallback_override: bool = false


static func set_fallback_override(enabled: bool) -> void:
	_fallback_override = enabled


static func is_fallback_override() -> bool:
	return _fallback_override


static func clear_caches() -> void:
	_sheet_cache.clear()
	_missing_cache.clear()
	_atlas_cache.clear()


static func _has_png_magic(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var head := file.get_buffer(8)
	file.close()
	if head.size() != 8:
		return false
	for idx in 8:
		if int(head[idx]) != int(PNG_MAGIC[idx]):
			return false
	return true


static func _has_imported_ctex(path: String) -> bool:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(import_path) != OK:
		return false
	var dest := String(cfg.get_value("remap", "path", ""))
	return not dest.is_empty() and FileAccess.file_exists(dest)


static func _ensure_exit_cleanup() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and not tree.root.tree_exiting.is_connected(clear_caches):
		tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)


static func load_sheet(path: String) -> Texture2D:
	if _fallback_override or path.is_empty():
		return null
	if _sheet_cache.has(path):
		var cached: Variant = _sheet_cache[path]
		if cached is Texture2D and is_instance_valid(cached):
			return cached as Texture2D
		_sheet_cache.erase(path)
	if _missing_cache.has(path):
		return null
	var loaded: Texture2D = null
	var has_source := FileAccess.file_exists(path)
	if has_source:
		# Guard against unhydrated Git LFS text pointers and malformed files.
		if not _has_png_magic(path):
			_missing_cache[path] = true
			return null
		if _has_imported_ctex(path) and ResourceLoader.exists(path):
			loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
		if loaded == null:
			var raw := FileAccess.get_file_as_bytes(path)
			if raw.size() > 8:
				var img := Image.new()
				if img.load_png_from_buffer(raw) == OK and not img.is_empty():
					loaded = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		# Exported PCK path where only imported .ctex remaps are bundled.
		loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
	if loaded != null and loaded.get_width() > 0 and loaded.get_height() > 0:
		_sheet_cache[path] = loaded
		_ensure_exit_cleanup()
		return loaded
	_missing_cache[path] = true
	return null


static func has_sheet(path: String) -> bool:
	return load_sheet(path) != null


static func crest_mandalas_sheet() -> Texture2D:
	return load_sheet(SHEET_CREST_MANDALAS)


static func crest_sockets_sheet() -> Texture2D:
	return load_sheet(SHEET_CREST_SOCKETS)


static func bag_stage_sheet() -> Texture2D:
	return load_sheet(SHEET_BAG_STAGE)


static func journal_folio_sheet() -> Texture2D:
	return load_sheet(SHEET_JOURNAL_FOLIO)


static func slice_texture(path: String, key: String, region: Rect2) -> Texture2D:
	if _fallback_override:
		return null
	var cache_key := path + "::" + key
	if _atlas_cache.has(cache_key):
		var cached: Variant = _atlas_cache[cache_key]
		if cached is Texture2D and is_instance_valid(cached):
			return cached as Texture2D
		_atlas_cache.erase(cache_key)
	var sheet := load_sheet(path)
	if sheet == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	atlas.filter_clip = true
	_atlas_cache[cache_key] = atlas
	_ensure_exit_cleanup()
	return atlas


static func seal_to_mandala_key(seal_id: String) -> String:
	match seal_id.strip_edges().to_lower():
		"bell", "bronze":
			return "bronze"
		"salt":
			return "salt"
		_:
			return "crimson"


static func family_to_socket_key(family_id: String, lit: bool = false) -> String:
	var base := "arch"
	match family_id.strip_edges().to_lower():
		"tool":
			base = "diamond"
		"combat_accessory":
			base = "octagon"
		"travel_accessory":
			base = "circle"
		_:
			base = "arch"
	return base + "_lit" if lit else base


static func category_to_signet_key(category: String) -> String:
	match category.strip_edges():
		"织具", "tools", "tool":
			return "tool"
		"遗物", "relics", "relic":
			return "relic"
		"材料", "materials", "material":
			return "material"
		"要物", "旅记", "quest", "journal":
			return "quest"
		_:
			return "all"


static func wax_seal_to_key(wax_seal_kind: String) -> String:
	match wax_seal_kind.strip_edges().to_lower():
		"testimony_collected", "testimony":
			return "testimony"
		"bestiary_boss", "bestiary_defeated", "guardian":
			return "guardian"
		_:
			return "quest"


static func is_reduced_flash(node: Node) -> bool:
	var cur := node
	while cur != null and is_instance_valid(cur):
		if cur.has_method("get_accessibility"):
			return not bool(cur.call("get_accessibility", "flash_enabled", true))
		if "accessibility" in cur:
			var acc: Variant = cur.get("accessibility")
			if acc is Dictionary:
				return not bool((acc as Dictionary).get("flash_enabled", true))
		cur = cur.get_parent()
	return false


static func draw_slice_centered(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	center: Vector2,
	target_size: Vector2,
	modulate: Color = Color.WHITE,
	rotation_rad: float = 0.0
) -> void:
	if canvas == null or tex == null or target_size.x <= 0.5 or target_size.y <= 0.5:
		return
	if absf(rotation_rad) > 0.0001:
		canvas.draw_set_transform(center, rotation_rad, Vector2.ONE)
		canvas.draw_texture_rect_region(tex, Rect2(-target_size * 0.5, target_size), src, modulate)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect_region(tex, Rect2(center - target_size * 0.5, target_size), src, modulate)


static func draw_three_patch_h(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	src_l: float,
	src_r: float,
	dst_l: float,
	dst_r: float,
	modulate: Color = Color.WHITE
) -> void:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return
	var sl := clampf(src_l, 0.0, src.size.x * 0.45)
	var sr := clampf(src_r, 0.0, src.size.x * 0.45)
	var dl := maxf(0.0, dst_l)
	var dr := maxf(0.0, dst_r)
	if dl + dr > dst.size.x:
		var scale_x := dst.size.x / maxf(0.001, dl + dr)
		dl *= scale_x
		dr *= scale_x
	var sm_w := maxf(0.0, src.size.x - sl - sr)
	var dm_w := maxf(0.0, dst.size.x - dl - dr)
	if dl > 0.25 and sl > 0.25:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x, dst.position.y, dl, dst.size.y),
			Rect2(src.position.x, src.position.y, sl, src.size.y),
			modulate
		)
	if dm_w > 0.25 and sm_w > 0.25:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x + dl, dst.position.y, dm_w, dst.size.y),
			Rect2(src.position.x + sl, src.position.y, sm_w, src.size.y),
			modulate
		)
	if dr > 0.25 and sr > 0.25:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x + dl + dm_w, dst.position.y, dr, dst.size.y),
			Rect2(src.end.x - sr, src.position.y, sr, src.size.y),
			modulate
		)


static func draw_tiled_chain(
	canvas: CanvasItem,
	tex: Texture2D,
	tile_src: Rect2,
	a: Vector2,
	b: Vector2,
	thickness: float,
	modulate: Color = Color.WHITE
) -> void:
	if canvas == null or tex == null or thickness <= 0.5 or tile_src.size.y <= 0.5:
		return
	var delta := b - a
	var span := delta.length()
	if span < 4.0:
		return
	var angle := delta.angle()
	var step_len := maxf(6.0, thickness * (tile_src.size.x / tile_src.size.y))
	var half_t := thickness * 0.5
	canvas.draw_set_transform(a, angle, Vector2.ONE)
	var cursor := 0.0
	while cursor < span - 0.5:
		var seg := minf(step_len, span - cursor)
		var frac := clampf(seg / step_len, 0.05, 1.0)
		var sub_src := Rect2(tile_src.position.x, tile_src.position.y, maxf(1.0, tile_src.size.x * frac), tile_src.size.y)
		canvas.draw_texture_rect_region(tex, Rect2(cursor, -half_t, seg, thickness), sub_src, modulate)
		cursor += seg
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func all_sheet_specs() -> Array[Dictionary]:
	return [
		{
			"id": "C-018",
			"path": SHEET_CREST_MANDALAS,
			"size": SHEET_EXPECTED_SIZES[SHEET_CREST_MANDALAS],
			"rects": MANDALA_RECTS,
			"labels": ["crimson", "bronze", "salt"],
		},
		{
			"id": "C-019",
			"path": SHEET_CREST_SOCKETS,
			"size": SHEET_EXPECTED_SIZES[SHEET_CREST_SOCKETS],
			"rects": SOCKET_RECTS,
			"labels": ["arch", "diamond", "octagon", "circle", "padlock", "arch_lit", "diamond_lit", "octagon_lit", "circle_lit", "chain"],
		},
		{
			"id": "C-020",
			"path": SHEET_BAG_STAGE,
			"size": SHEET_EXPECTED_SIZES[SHEET_BAG_STAGE],
			"rects": BAG_STAGE_RECTS,
			"labels": ["stage", "counter", "all", "relic", "material", "tool", "quest"],
		},
		{
			"id": "C-021",
			"path": SHEET_JOURNAL_FOLIO,
			"size": SHEET_EXPECTED_SIZES[SHEET_JOURNAL_FOLIO],
			"rects": JOURNAL_FOLIO_RECTS,
			"labels": ["top_left", "top_right", "bottom_left", "bottom_right", "quill", "testimony", "quest", "guardian", "bookmark"],
		},
	]
