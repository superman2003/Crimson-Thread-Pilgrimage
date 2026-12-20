extends RefCounted
## WP-R21-5: Static-cached loader and exact manifest slice/3-patch renderer for the
## 8 P1 hand-drawn achievement, save reliquary, settings calibrator, expedition,
## atlas directory, practice rack, and sanctum sub-dialog sheets (C-011, C-028..C-034).
## Validates 8-byte PNG headers so unhydrated Git LFS pointers or missing assets
## gracefully fall back to procedural drawing with zero Godot errors and zero extra
## Control nodes. Supports ResourceLoader.load + Image.load_png_from_buffer local
## fallback and auto-releases caches on SceneTree root.tree_exiting.

const PNG_MAGIC: Array[int] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
const TINT_WHITE := Color(1.0, 1.0, 1.0, 1.0)

const SHEET_ACHIEVEMENT_PLAQUE := "res://assets/ui/menus/achievement_plaque_and_seal.png"
const SHEET_SAVE_LOCKETS := "res://assets/ui/menus/save_lockets_and_bellroad_arch.png"
const SHEET_SETTINGS_CALIBRATOR := "res://assets/ui/menus/settings_calibrator_and_stick_gauge.png"
const SHEET_EXPEDITION_ASTROLABE := "res://assets/ui/menus/expedition_itinerary_and_astrolabe.png"
const SHEET_ATLAS_GLYPHS := "res://assets/ui/menus/atlas_directory_8_glyphs.png"
const SHEET_PRACTICE_RACK := "res://assets/ui/menus/practice_12course_medallion_rack.png"
const SHEET_DIFFICULTY_PRISM := "res://assets/ui/menus/difficulty_oath_and_display_prism.png"
const SHEET_INQUIRY_RECEIPT := "res://assets/ui/menus/inquiry_folio_and_receipt_header.png"

const ALL_SHEETS: Array[String] = [
	SHEET_ACHIEVEMENT_PLAQUE,
	SHEET_SAVE_LOCKETS,
	SHEET_SETTINGS_CALIBRATOR,
	SHEET_EXPEDITION_ASTROLABE,
	SHEET_ATLAS_GLYPHS,
	SHEET_PRACTICE_RACK,
	SHEET_DIFFICULTY_PRISM,
	SHEET_INQUIRY_RECEIPT,
]

# C-011 (512x256, 3 custom regions: banner / locked / earned)
const ACHIEVEMENT_RECTS := {
	"banner": Rect2(51.0, 11.0, 411.0, 106.0),
	"locked": Rect2(80.0, 146.0, 97.0, 93.0),
	"earned": Rect2(335.0, 139.0, 98.0, 106.0),
}

# C-028 (1024x256, 4 custom regions: empty / active / selected / arch)
const SAVE_BELLROAD_RECTS := {
	"empty": Rect2(23.0, 22.0, 130.0, 213.0),
	"active": Rect2(192.0, 21.0, 128.0, 214.0),
	"selected": Rect2(360.0, 21.0, 128.0, 214.0),
	"arch": Rect2(553.0, 33.0, 430.0, 191.0),
}

# C-029 (768x384, 3 custom regions: rail / tuning_fork / stick)
const SETTINGS_CALIBRATOR_RECTS := {
	"rail": Rect2(48.0, 31.0, 416.0, 322.0),
	"tuning_fork": Rect2(560.0, 16.0, 161.0, 160.0),
	"stick": Rect2(560.0, 208.0, 161.0, 160.0),
}

# C-030 (1024x256, 2 custom regions: itinerary / astrolabe)
const EXPEDITION_ASTROLABE_RECTS := {
	"itinerary": Rect2(237.0, 9.0, 551.0, 94.0),
	"astrolabe": Rect2(214.0, 139.0, 596.0, 106.0),
}

# C-031 (512x128, 8x2 grid, cell 64x64: 8 normal + 8 lit atlas directory glyphs)
const ATLAS_GLYPH_RECTS := {
	"all": Rect2(7.0, 7.0, 50.0, 51.0),
	"room": Rect2(76.0, 7.0, 41.0, 51.0),
	"gate": Rect2(139.0, 7.0, 42.0, 51.0),
	"shortcut": Rect2(200.0, 7.0, 48.0, 50.0),
	"hazard": Rect2(266.0, 7.0, 44.0, 51.0),
	"pin": Rect2(332.0, 7.0, 41.0, 51.0),
	"clue": Rect2(394.0, 8.0, 45.0, 49.0),
	"exit": Rect2(460.0, 7.0, 41.0, 50.0),
	"all_lit": Rect2(7.0, 71.0, 51.0, 51.0),
	"room_lit": Rect2(76.0, 70.0, 41.0, 52.0),
	"gate_lit": Rect2(139.0, 71.0, 42.0, 51.0),
	"shortcut_lit": Rect2(200.0, 71.0, 49.0, 51.0),
	"hazard_lit": Rect2(266.0, 71.0, 45.0, 51.0),
	"pin_lit": Rect2(331.0, 71.0, 42.0, 51.0),
	"clue_lit": Rect2(394.0, 71.0, 45.0, 51.0),
	"exit_lit": Rect2(460.0, 70.0, 41.0, 52.0),
}

# C-032 (1024x192, 4 custom regions: rack / locked / learned / mastery)
const PRACTICE_RACK_RECTS := {
	"rack": Rect2(268.0, 11.0, 489.0, 106.0),
	"locked": Rect2(422.0, 136.0, 52.0, 49.0),
	"learned": Rect2(486.0, 136.0, 52.0, 49.0),
	"mastery": Rect2(550.0, 136.0, 52.0, 49.0),
}

# C-033 (1024x256, 1x2 grid, cell 1024x128: oath / prism)
const DIFFICULTY_PRISM_RECTS := {
	"oath": Rect2(330.0, 11.0, 364.0, 106.0),
	"prism": Rect2(309.0, 139.0, 407.0, 106.0),
}

# Sub-seal crops inside C-033 oath triptych for individual gentle/standard/harsh bays.
const DIFFICULTY_OATH_SEAL_SUBRECTS := {
	"gentle": Rect2(364.0, 14.0, 96.0, 100.0),
	"standard": Rect2(464.0, 11.0, 96.0, 106.0),
	"harsh": Rect2(566.0, 14.0, 96.0, 100.0),
}

# C-034 (1024x256, 1x2 grid, cell 1024x128: inquiry / receipt)
const INQUIRY_RECEIPT_RECTS := {
	"inquiry": Rect2(216.0, 11.0, 592.0, 106.0),
	"receipt": Rect2(194.0, 139.0, 636.0, 106.0),
}

const SHEET_METADATA: Array[Dictionary] = [
	{"id": "C-011", "path": SHEET_ACHIEVEMENT_PLAQUE, "size": Vector2i(512, 256), "rects": ACHIEVEMENT_RECTS},
	{"id": "C-028", "path": SHEET_SAVE_LOCKETS, "size": Vector2i(1024, 256), "rects": SAVE_BELLROAD_RECTS},
	{"id": "C-029", "path": SHEET_SETTINGS_CALIBRATOR, "size": Vector2i(768, 384), "rects": SETTINGS_CALIBRATOR_RECTS},
	{"id": "C-030", "path": SHEET_EXPEDITION_ASTROLABE, "size": Vector2i(1024, 256), "rects": EXPEDITION_ASTROLABE_RECTS},
	{"id": "C-031", "path": SHEET_ATLAS_GLYPHS, "size": Vector2i(512, 128), "rects": ATLAS_GLYPH_RECTS},
	{"id": "C-032", "path": SHEET_PRACTICE_RACK, "size": Vector2i(1024, 192), "rects": PRACTICE_RACK_RECTS},
	{"id": "C-033", "path": SHEET_DIFFICULTY_PRISM, "size": Vector2i(1024, 256), "rects": DIFFICULTY_PRISM_RECTS},
	{"id": "C-034", "path": SHEET_INQUIRY_RECEIPT, "size": Vector2i(1024, 256), "rects": INQUIRY_RECEIPT_RECTS},
]

static var _sheet_cache: Dictionary = {}
static var _missing_cache: Dictionary = {}
static var _atlas_cache: Dictionary = {}
static var _fallback_override: bool = false
static var _exit_hooked: bool = false


static func set_fallback_override(enabled: bool) -> void:
	_fallback_override = enabled


static func is_fallback_override() -> bool:
	return _fallback_override


static func clear_caches() -> void:
	_sheet_cache.clear()
	_missing_cache.clear()
	_atlas_cache.clear()
	_exit_hooked = false


static func _ensure_exit_cleanup() -> void:
	if _exit_hooked:
		return
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null and not tree.root.tree_exiting.is_connected(clear_caches):
			tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)
			_exit_hooked = true


static func _has_png_magic(bytes: PackedByteArray) -> bool:
	if bytes.size() < 8:
		return false
	for idx in 8:
		if int(bytes[idx]) != PNG_MAGIC[idx]:
			return false
	return true


static func _is_valid_png_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var header := file.get_buffer(8)
	file.close()
	return _has_png_magic(header)


static func _imported_ctex_exists(path: String) -> bool:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(import_path) != OK:
		return false
	var remapped := String(cfg.get_value("remap", "path", ""))
	return not remapped.is_empty() and FileAccess.file_exists(remapped)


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
		# Guard against unhydrated Git LFS text pointers or truncated files.
		if not _is_valid_png_file(path):
			_missing_cache[path] = true
			return null
		if _imported_ctex_exists(path) and ResourceLoader.exists(path):
			loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
		if loaded == null:
			var raw := FileAccess.get_file_as_bytes(path)
			if _has_png_magic(raw):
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


static func achievement_sheet() -> Texture2D:
	return load_sheet(SHEET_ACHIEVEMENT_PLAQUE)


static func save_bellroad_sheet() -> Texture2D:
	return load_sheet(SHEET_SAVE_LOCKETS)


static func settings_calibrator_sheet() -> Texture2D:
	return load_sheet(SHEET_SETTINGS_CALIBRATOR)


static func expedition_astrolabe_sheet() -> Texture2D:
	return load_sheet(SHEET_EXPEDITION_ASTROLABE)


static func atlas_glyphs_sheet() -> Texture2D:
	return load_sheet(SHEET_ATLAS_GLYPHS)


static func practice_rack_sheet() -> Texture2D:
	return load_sheet(SHEET_PRACTICE_RACK)


static func difficulty_prism_sheet() -> Texture2D:
	return load_sheet(SHEET_DIFFICULTY_PRISM)


static func inquiry_receipt_sheet() -> Texture2D:
	return load_sheet(SHEET_INQUIRY_RECEIPT)


static func slice_atlas(path: String, key: String, region: Rect2) -> AtlasTexture:
	if _fallback_override or path.is_empty() or key.is_empty():
		return null
	var cache_key := path + "::" + key
	if _atlas_cache.has(cache_key):
		var cached: Variant = _atlas_cache[cache_key]
		if cached is AtlasTexture and is_instance_valid(cached):
			return cached as AtlasTexture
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


static func achievement_seal_icon(earned: bool) -> AtlasTexture:
	var key := "earned" if earned else "locked"
	return slice_atlas(SHEET_ACHIEVEMENT_PLAQUE, key, ACHIEVEMENT_RECTS[key] as Rect2)


static func save_locket_icon(state_key: String) -> AtlasTexture:
	var resolved := state_key if SAVE_BELLROAD_RECTS.has(state_key) else "empty"
	return slice_atlas(SHEET_SAVE_LOCKETS, resolved, SAVE_BELLROAD_RECTS[resolved] as Rect2)


static func bellroad_arch_icon() -> AtlasTexture:
	return slice_atlas(SHEET_SAVE_LOCKETS, "arch", SAVE_BELLROAD_RECTS["arch"] as Rect2)


static func atlas_glyph_rect(kind: String, lit: bool) -> Rect2:
	var key := ("%s_lit" % kind) if lit else kind
	if ATLAS_GLYPH_RECTS.has(key):
		return ATLAS_GLYPH_RECTS[key] as Rect2
	return ATLAS_GLYPH_RECTS["all_lit" if lit else "all"] as Rect2


static func practice_medallion_rect(state: String) -> Rect2:
	if state == "completed":
		return PRACTICE_RACK_RECTS["mastery"] as Rect2
	if state == "unlocked":
		return PRACTICE_RACK_RECTS["learned"] as Rect2
	return PRACTICE_RACK_RECTS["locked"] as Rect2


static func difficulty_oath_seal_rect(tier_id: String) -> Rect2:
	if DIFFICULTY_OATH_SEAL_SUBRECTS.has(tier_id):
		return DIFFICULTY_OATH_SEAL_SUBRECTS[tier_id] as Rect2
	return DIFFICULTY_OATH_SEAL_SUBRECTS["standard"] as Rect2


static func fit_rect(src: Rect2, dst: Rect2, pad: float = 0.0) -> Rect2:
	var avail_w := maxf(0.0, dst.size.x - pad * 2.0)
	var avail_h := maxf(0.0, dst.size.y - pad * 2.0)
	if avail_w <= 0.5 or avail_h <= 0.5 or src.size.x <= 0.5 or src.size.y <= 0.5:
		return Rect2()
	var scale := minf(avail_w / src.size.x, avail_h / src.size.y)
	var draw_w := src.size.x * scale
	var draw_h := src.size.y * scale
	var pos := Vector2(
		dst.position.x + (dst.size.x - draw_w) * 0.5,
		dst.position.y + (dst.size.y - draw_h) * 0.5
	)
	return Rect2(pos, Vector2(draw_w, draw_h))


static func draw_slice_fit(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	modulate: Color = TINT_WHITE,
	pad: float = 0.0
) -> int:
	if canvas == null or tex == null:
		return 0
	var fitted := fit_rect(src, dst, pad)
	if fitted.size.x <= 0.5 or fitted.size.y <= 0.5:
		return 0
	canvas.draw_texture_rect_region(tex, fitted, src, modulate)
	return 1


static func draw_slice_direct(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	modulate: Color = TINT_WHITE
) -> int:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return 0
	if src.size.x <= 0.5 or src.size.y <= 0.5:
		return 0
	canvas.draw_texture_rect_region(tex, dst, src, modulate)
	return 1


static func draw_three_patch_h(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	src_l: float,
	src_r: float,
	dst_l: float,
	dst_r: float,
	modulate: Color = TINT_WHITE
) -> int:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return 0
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
	var drawn := 0
	if dl > 0.25 and sl > 0.25:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x, dst.position.y, dl, dst.size.y),
			Rect2(src.position.x, src.position.y, sl, src.size.y),
			modulate
		)
		drawn += 1
	if dm_w > 0.25 and sm_w > 0.25:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x + dl, dst.position.y, dm_w, dst.size.y),
			Rect2(src.position.x + sl, src.position.y, sm_w, src.size.y),
			modulate
		)
		drawn += 1
	if dr > 0.25 and sr > 0.25:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x + dl + dm_w, dst.position.y, dr, dst.size.y),
			Rect2(src.end.x - sr, src.position.y, sr, src.size.y),
			modulate
		)
		drawn += 1
	return drawn


static func all_sheet_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for entry in SHEET_METADATA:
		specs.append(entry.duplicate(true))
	return specs
