extends RefCounted
## Static-cached loader and crisp slice / multi-patch renderer for the 6 P1
## hand-drawn Title, Pause, Dialogue, Banner, Boss-Bar, and Danger Warning sheets:
##   - C-001: res://assets/ui/title/title_theater_frame_layers.png (1280x720, 1 slice)
##   - C-002: res://assets/ui/title/title_crest_divider_cursor.png (512x256, 3 slices)
##   - C-007: res://assets/ui/hud/banners_and_boss_bar_frame.png (1024x256, 3 slices)
##   - C-009: res://assets/ui/menus/pause_reliquary_frame.png (512x512, 2 slices)
##   - C-010: res://assets/ui/menus/dialogue_portrait_and_nameplate.png (512x256, 3 slices)
##   - C-012: res://assets/ui/hud/danger_warning_banner.png (512x128, 1 slice)
##
## Strictly validates the 8-byte PNG signature before loading so isolated
## sandboxes without hydrated Git LFS assets return null with zero Godot errors
## and fall back cleanly to procedural rendering. Supports both imported .ctex
## (ResourceLoader.load) and unimported local PNG (Image.load_png_from_buffer),
## caches misses, exposes set_fallback_override() for validation, and connects
## root.tree_exiting to clear_caches() for leak-free OpenGL3 --verbose shutdown.

const PNG_MAGIC := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

const SHEET_TITLE_THEATER := "res://assets/ui/title/title_theater_frame_layers.png"
const SHEET_TITLE_CREST := "res://assets/ui/title/title_crest_divider_cursor.png"
const SHEET_BANNERS_BOSS := "res://assets/ui/hud/banners_and_boss_bar_frame.png"
const SHEET_PAUSE_RELIQUARY := "res://assets/ui/menus/pause_reliquary_frame.png"
const SHEET_DIALOGUE_PORTRAIT := "res://assets/ui/menus/dialogue_portrait_and_nameplate.png"
const SHEET_DANGER_BANNER := "res://assets/ui/hud/danger_warning_banner.png"

const ALL_SHEETS: Array[String] = [
	SHEET_TITLE_THEATER,
	SHEET_TITLE_CREST,
	SHEET_BANNERS_BOSS,
	SHEET_PAUSE_RELIQUARY,
	SHEET_DIALOGUE_PORTRAIT,
	SHEET_DANGER_BANNER,
]

const SHEET_EXPECTED_SIZES := {
	SHEET_TITLE_THEATER: Vector2i(1280, 720),
	SHEET_TITLE_CREST: Vector2i(512, 256),
	SHEET_BANNERS_BOSS: Vector2i(1024, 256),
	SHEET_PAUSE_RELIQUARY: Vector2i(512, 512),
	SHEET_DIALOGUE_PORTRAIT: Vector2i(512, 256),
	SHEET_DANGER_BANNER: Vector2i(512, 128),
}

# C-001 (1280x720, 1x1, content excludes transparent packing margins)
const TITLE_THEATER_RECTS := {
	"frame": Rect2(115.0, 58.0, 1051.0, 604.0),
}

# C-002 (512x256, custom regions: crest / cursor / divider)
const TITLE_CREST_RECTS := {
	"crest": Rect2(67.0, 13.0, 122.0, 134.0),
	"cursor": Rect2(341.0, 40.0, 86.0, 80.0),
	"divider": Rect2(41.0, 212.0, 430.0, 40.0),
}

# C-007 (1024x256, custom regions: area / boss / victory)
const BANNERS_BOSS_RECTS := {
	"area": Rect2(208.0, 7.0, 609.0, 66.0),
	"boss": Rect2(232.0, 88.0, 560.0, 80.0),
	"victory": Rect2(175.0, 183.0, 674.0, 66.0),
}

# C-009 (512x512, custom regions: frame / cursor)
const PAUSE_RELIQUARY_RECTS := {
	"frame": Rect2(67.0, 95.0, 250.0, 322.0),
	"cursor": Rect2(395.0, 219.0, 106.0, 74.0),
}

# C-010 (512x256, custom regions: portrait / speaker / divider)
const DIALOGUE_PORTRAIT_RECTS := {
	"portrait": Rect2(34.0, 21.0, 189.0, 214.0),
	"speaker": Rect2(277.0, 64.0, 214.0, 65.0),
	"divider": Rect2(277.0, 179.0, 214.0, 26.0),
}

# C-012 (512x128, 1x1, content excludes transparent packing margins)
const DANGER_BANNER_RECTS := {
	"banner": Rect2(67.0, 11.0, 378.0, 106.0),
}

# Exact 13-slice manifest mirror (art_requests/missing_art_v1/manifest.json).
const ALL_SLICE_SPECS := [
	{"id": "C-001", "sheet": SHEET_TITLE_THEATER, "label": "frame", "region": Rect2(0.0, 0.0, 1280.0, 720.0), "content": Rect2(115.0, 58.0, 1051.0, 604.0), "pivot": Vector2(640.0, 360.0)},
	{"id": "C-002", "sheet": SHEET_TITLE_CREST, "label": "crest", "region": Rect2(0.0, 0.0, 256.0, 160.0), "content": Rect2(67.0, 13.0, 122.0, 134.0), "pivot": Vector2(128.0, 80.0)},
	{"id": "C-002", "sheet": SHEET_TITLE_CREST, "label": "cursor", "region": Rect2(320.0, 32.0, 128.0, 96.0), "content": Rect2(341.0, 40.0, 86.0, 80.0), "pivot": Vector2(64.0, 48.0)},
	{"id": "C-002", "sheet": SHEET_TITLE_CREST, "label": "divider", "region": Rect2(0.0, 208.0, 512.0, 48.0), "content": Rect2(41.0, 212.0, 430.0, 40.0), "pivot": Vector2(256.0, 24.0)},
	{"id": "C-007", "sheet": SHEET_BANNERS_BOSS, "label": "area", "region": Rect2(0.0, 0.0, 1024.0, 80.0), "content": Rect2(208.0, 7.0, 609.0, 66.0), "pivot": Vector2(512.0, 40.0)},
	{"id": "C-007", "sheet": SHEET_BANNERS_BOSS, "label": "boss", "region": Rect2(0.0, 80.0, 1024.0, 96.0), "content": Rect2(232.0, 88.0, 560.0, 80.0), "pivot": Vector2(512.0, 48.0)},
	{"id": "C-007", "sheet": SHEET_BANNERS_BOSS, "label": "victory", "region": Rect2(0.0, 176.0, 1024.0, 80.0), "content": Rect2(175.0, 183.0, 674.0, 66.0), "pivot": Vector2(512.0, 40.0)},
	{"id": "C-009", "sheet": SHEET_PAUSE_RELIQUARY, "label": "frame", "region": Rect2(0.0, 64.0, 384.0, 384.0), "content": Rect2(67.0, 95.0, 250.0, 322.0), "pivot": Vector2(192.0, 192.0)},
	{"id": "C-009", "sheet": SHEET_PAUSE_RELIQUARY, "label": "cursor", "region": Rect2(384.0, 192.0, 128.0, 128.0), "content": Rect2(395.0, 219.0, 106.0, 74.0), "pivot": Vector2(64.0, 64.0)},
	{"id": "C-010", "sheet": SHEET_DIALOGUE_PORTRAIT, "label": "portrait", "region": Rect2(0.0, 0.0, 256.0, 256.0), "content": Rect2(34.0, 21.0, 189.0, 214.0), "pivot": Vector2(128.0, 128.0)},
	{"id": "C-010", "sheet": SHEET_DIALOGUE_PORTRAIT, "label": "speaker", "region": Rect2(256.0, 32.0, 256.0, 128.0), "content": Rect2(277.0, 64.0, 214.0, 65.0), "pivot": Vector2(128.0, 64.0)},
	{"id": "C-010", "sheet": SHEET_DIALOGUE_PORTRAIT, "label": "divider", "region": Rect2(256.0, 160.0, 256.0, 64.0), "content": Rect2(277.0, 179.0, 214.0, 26.0), "pivot": Vector2(128.0, 32.0)},
	{"id": "C-012", "sheet": SHEET_DANGER_BANNER, "label": "banner", "region": Rect2(0.0, 0.0, 512.0, 128.0), "content": Rect2(67.0, 11.0, 378.0, 106.0), "pivot": Vector2(256.0, 64.0)},
]

static var _sheet_cache: Dictionary = {}
static var _atlas_cache: Dictionary = {}
static var _load_attempts: Dictionary = {}
static var _fallback_override := false
static var _exit_hooked := false


static func set_fallback_override(enabled: bool) -> void:
	_fallback_override = enabled


static func is_fallback_override() -> bool:
	return _fallback_override


static func load_attempt_count(path: String) -> int:
	return int(_load_attempts.get(path, 0))


static func clear_caches() -> void:
	_sheet_cache.clear()
	_atlas_cache.clear()
	_load_attempts.clear()
	_exit_hooked = false


static func _ensure_exit_cleanup() -> void:
	if _exit_hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and not tree.root.tree_exiting.is_connected(clear_caches):
		tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)
		_exit_hooked = true


static func _has_png_magic(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var header := file.get_buffer(8)
	file.close()
	if header.size() != 8:
		return false
	for idx in 8:
		if int(header[idx]) != int(PNG_MAGIC[idx]):
			return false
	return true


static func _imported_ctex_exists(path: String) -> bool:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(import_path) != OK:
		return false
	var ctex := String(cfg.get_value("remap", "path", ""))
	return not ctex.is_empty() and FileAccess.file_exists(ctex)


static func load_sheet(path: String) -> Texture2D:
	if _fallback_override or path.is_empty():
		return null
	if _sheet_cache.has(path):
		var cached: Variant = _sheet_cache[path]
		if cached == null:
			return null
		if cached is Texture2D and is_instance_valid(cached):
			return cached as Texture2D
		_sheet_cache.erase(path)

	_load_attempts[path] = int(_load_attempts.get(path, 0)) + 1
	var loaded: Texture2D = null
	var has_source_file := FileAccess.file_exists(path)
	if has_source_file:
		# Verify 8-byte PNG signature before handing off so unhydrated Git LFS
		# pointers in isolated sandboxes never trigger ResourceLoader ERROR logs.
		if not _has_png_magic(path):
			_sheet_cache[path] = null
			return null
		if _imported_ctex_exists(path) and ResourceLoader.exists(path, "Texture2D"):
			loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
		if loaded == null:
			var raw := FileAccess.get_file_as_bytes(path)
			if raw.size() >= 8:
				var img := Image.new()
				if img.load_png_from_buffer(raw) == OK and not img.is_empty():
					loaded = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path, "Texture2D"):
		# Exported PCK path where raw .png files are stripped and remapped to .ctex.
		loaded = ResourceLoader.load(path, "Texture2D") as Texture2D

	if loaded != null and (loaded.get_width() <= 0 or loaded.get_height() <= 0):
		loaded = null
	_sheet_cache[path] = loaded
	if loaded != null:
		_ensure_exit_cleanup()
	return loaded


static func has_sheet(path: String) -> bool:
	return load_sheet(path) != null


static func title_theater_sheet() -> Texture2D:
	return load_sheet(SHEET_TITLE_THEATER)


static func title_crest_sheet() -> Texture2D:
	return load_sheet(SHEET_TITLE_CREST)


static func banners_boss_sheet() -> Texture2D:
	return load_sheet(SHEET_BANNERS_BOSS)


static func pause_reliquary_sheet() -> Texture2D:
	return load_sheet(SHEET_PAUSE_RELIQUARY)


static func dialogue_portrait_sheet() -> Texture2D:
	return load_sheet(SHEET_DIALOGUE_PORTRAIT)


static func danger_banner_sheet() -> Texture2D:
	return load_sheet(SHEET_DANGER_BANNER)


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
	_ensure_exit_cleanup()
	_atlas_cache[cache_key] = atlas
	return atlas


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


## Symmetric 5-segment horizontal patch: preserves left endcap, central emblem,
## and right endcap without stretching while bridging straight rails between them.
static func draw_five_patch_h(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	src_l: float,
	src_c: float,
	src_r: float,
	dst_l: float,
	dst_c: float,
	dst_r: float,
	modulate: Color = Color.WHITE
) -> int:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return 0
	var sl := maxf(0.0, src_l)
	var sr := maxf(0.0, src_r)
	var sc := clampf(src_c, 0.0, maxf(0.0, src.size.x - sl - sr))
	var s_rem := maxf(0.0, src.size.x - sl - sr - sc)
	var s_ml := s_rem * 0.5
	var s_mr := s_rem - s_ml

	var dl := maxf(0.0, dst_l)
	var dc := maxf(0.0, dst_c)
	var dr := maxf(0.0, dst_r)
	var fixed_sum := dl + dc + dr
	if fixed_sum > dst.size.x:
		var sx := dst.size.x / maxf(0.001, fixed_sum)
		dl *= sx
		dc *= sx
		dr *= sx
	var d_rem := maxf(0.0, dst.size.x - dl - dc - dr)
	var d_ml := d_rem * 0.5
	var d_mr := d_rem - d_ml

	var sx0 := src.position.x
	var sx1 := sx0 + sl
	var sx2 := sx1 + s_ml
	var sx3 := sx2 + sc
	var sx4 := sx3 + s_mr

	var dx0 := dst.position.x
	var dx1 := dx0 + dl
	var dx2 := dx1 + d_ml
	var dx3 := dx2 + dc
	var dx4 := dx3 + d_mr

	var s_cols := [[sx0, sl], [sx1, s_ml], [sx2, sc], [sx3, s_mr], [sx4, sr]]
	var d_cols := [[dx0, dl], [dx1, d_ml], [dx2, dc], [dx3, d_mr], [dx4, dr]]
	var drawn := 0
	for i in 5:
		var sw: float = s_cols[i][1]
		var dw: float = d_cols[i][1]
		if sw <= 0.25 or dw <= 0.25:
			continue
		canvas.draw_texture_rect_region(
			tex,
			Rect2(d_cols[i][0], dst.position.y, dw, dst.size.y),
			Rect2(s_cols[i][0], src.position.y, sw, src.size.y),
			modulate
		)
		drawn += 1
	return drawn


static func draw_nine_patch(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	src_l: float,
	src_t: float,
	src_r: float,
	src_b: float,
	dst_l: float,
	dst_t: float,
	dst_r: float,
	dst_b: float,
	modulate: Color = Color.WHITE,
	center_alpha: float = 1.0
) -> int:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return 0
	var sl := clampf(src_l, 0.0, src.size.x * 0.45)
	var sr := clampf(src_r, 0.0, src.size.x * 0.45)
	var st := clampf(src_t, 0.0, src.size.y * 0.45)
	var sb := clampf(src_b, 0.0, src.size.y * 0.45)
	var dl := maxf(0.0, dst_l)
	var dr := maxf(0.0, dst_r)
	var dt := maxf(0.0, dst_t)
	var db := maxf(0.0, dst_b)
	if dl + dr > dst.size.x:
		var sx := dst.size.x / maxf(0.001, dl + dr)
		dl *= sx
		dr *= sx
	if dt + db > dst.size.y:
		var sy := dst.size.y / maxf(0.001, dt + db)
		dt *= sy
		db *= sy

	var sx0 := src.position.x
	var sx1 := src.position.x + sl
	var sx2 := src.end.x - sr
	var sy0 := src.position.y
	var sy1 := src.position.y + st
	var sy2 := src.end.y - sb
	var smw := maxf(0.0, sx2 - sx1)
	var smh := maxf(0.0, sy2 - sy1)

	var dx0 := dst.position.x
	var dx1 := dst.position.x + dl
	var dx2 := dst.end.x - dr
	var dy0 := dst.position.y
	var dy1 := dst.position.y + dt
	var dy2 := dst.end.y - db
	var dmw := maxf(0.0, dx2 - dx1)
	var dmh := maxf(0.0, dy2 - dy1)

	var s_cols := [[sx0, sl], [sx1, smw], [sx2, sr]]
	var d_cols := [[dx0, dl], [dx1, dmw], [dx2, dr]]
	var s_rows := [[sy0, st], [sy1, smh], [sy2, sb]]
	var d_rows := [[dy0, dt], [dy1, dmh], [dy2, db]]

	var drawn := 0
	for r in 3:
		var sr_h: float = s_rows[r][1]
		var dr_h: float = d_rows[r][1]
		if sr_h <= 0.25 or dr_h <= 0.25:
			continue
		for c in 3:
			if r == 1 and c == 1 and center_alpha <= 0.001:
				continue
			var sc_w: float = s_cols[c][1]
			var dc_w: float = d_cols[c][1]
			if sc_w <= 0.25 or dc_w <= 0.25:
				continue
			var tint := modulate if not (r == 1 and c == 1) else Color(modulate.r, modulate.g, modulate.b, modulate.a * center_alpha)
			canvas.draw_texture_rect_region(
				tex,
				Rect2(d_cols[c][0], d_rows[r][0], dc_w, dr_h),
				Rect2(s_cols[c][0], s_rows[r][0], sc_w, sr_h),
				tint
			)
			drawn += 1
	return drawn


## Symmetric 5x3 ornate patch: keeps all 4 corners and top/bottom center Gothic
## crests completely unstretched while scaling straight rails and interior fill.
static func draw_five_by_three_patch(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	dst: Rect2,
	src_l: float,
	src_c: float,
	src_r: float,
	src_t: float,
	src_b: float,
	dst_l: float,
	dst_c: float,
	dst_r: float,
	dst_t: float,
	dst_b: float,
	modulate: Color = Color.WHITE,
	center_alpha: float = 1.0
) -> int:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return 0
	var sl := maxf(0.0, src_l)
	var sr := maxf(0.0, src_r)
	var sc := clampf(src_c, 0.0, maxf(0.0, src.size.x - sl - sr))
	var s_rem_x := maxf(0.0, src.size.x - sl - sr - sc)
	var s_ml := s_rem_x * 0.5
	var s_mr := s_rem_x - s_ml
	var st := clampf(src_t, 0.0, src.size.y * 0.45)
	var sb := clampf(src_b, 0.0, src.size.y * 0.45)
	var s_mh := maxf(0.0, src.size.y - st - sb)

	var dl := maxf(0.0, dst_l)
	var dc := maxf(0.0, dst_c)
	var dr := maxf(0.0, dst_r)
	if dl + dc + dr > dst.size.x:
		var sx := dst.size.x / maxf(0.001, dl + dc + dr)
		dl *= sx
		dc *= sx
		dr *= sx
	var d_rem_x := maxf(0.0, dst.size.x - dl - dc - dr)
	var d_ml := d_rem_x * 0.5
	var d_mr := d_rem_x - d_ml

	var dt := maxf(0.0, dst_t)
	var db := maxf(0.0, dst_b)
	if dt + db > dst.size.y:
		var sy := dst.size.y / maxf(0.001, dt + db)
		dt *= sy
		db *= sy
	var d_mh := maxf(0.0, dst.size.y - dt - db)

	var sx0 := src.position.x
	var sx1 := sx0 + sl
	var sx2 := sx1 + s_ml
	var sx3 := sx2 + sc
	var sx4 := sx3 + s_mr

	var dx0 := dst.position.x
	var dx1 := dx0 + dl
	var dx2 := dx1 + d_ml
	var dx3 := dx2 + dc
	var dx4 := dx3 + d_mr

	var sy0 := src.position.y
	var sy1 := sy0 + st
	var sy2 := src.end.y - sb

	var dy0 := dst.position.y
	var dy1 := dy0 + dt
	var dy2 := dst.end.y - db

	var s_cols := [[sx0, sl], [sx1, s_ml], [sx2, sc], [sx3, s_mr], [sx4, sr]]
	var d_cols := [[dx0, dl], [dx1, d_ml], [dx2, dc], [dx3, d_mr], [dx4, dr]]
	var s_rows := [[sy0, st], [sy1, s_mh], [sy2, sb]]
	var d_rows := [[dy0, dt], [dy1, d_mh], [dy2, db]]

	var drawn := 0
	for r in 3:
		var sr_h: float = s_rows[r][1]
		var dr_h: float = d_rows[r][1]
		if sr_h <= 0.25 or dr_h <= 0.25:
			continue
		for c in 5:
			var is_center := (r == 1 and c >= 1 and c <= 3)
			if is_center and center_alpha <= 0.001:
				continue
			var sc_w: float = s_cols[c][1]
			var dc_w: float = d_cols[c][1]
			if sc_w <= 0.25 or dc_w <= 0.25:
				continue
			var tint := modulate if not is_center else Color(modulate.r, modulate.g, modulate.b, modulate.a * center_alpha)
			canvas.draw_texture_rect_region(
				tex,
				Rect2(d_cols[c][0], d_rows[r][0], dc_w, dr_h),
				Rect2(s_cols[c][0], s_rows[r][0], sc_w, sr_h),
				tint
			)
			drawn += 1
	return drawn


## Renders C-007:boss as an open-aperture Gothic bronze frame (left/right bell
## finials, top thorny crown bezel, bottom pendant arcade bezel) so the live
## ProgressBar and wound-burn afterglow remain 100% unobstructed inside the bar.
static func draw_boss_bar_frame(
	canvas: CanvasItem,
	pad_x: float,
	pad_y: float,
	inner_w: float,
	inner_h: float,
	modulate: Color = Color.WHITE
) -> int:
	var sheet := banners_boss_sheet()
	if canvas == null or sheet == null or inner_w <= 8.0 or inner_h <= 2.0:
		return 0
	var src: Rect2 = BANNERS_BOSS_RECTS["boss"] as Rect2
	# Measured content coordinates inside C-007:boss (560x80 at 232,88):
	#   left bell finial:  x=0..68   (68px)
	#   bar aperture:      x=68..492 (424px), y=32..43 (11px)
	#   right bell finial: x=492..560 (68px)
	#   top crown bezel:   y=0..32   (32px)
	#   bottom arcade:     y=43..80  (37px)
	var ox := src.position.x
	var oy := src.position.y
	var top_h := 16.0
	var bot_h := 18.5
	var total_h := top_h + inner_h + bot_h
	var bell_w := 68.0 * (total_h / src.size.y)
	var y_top := pad_y - top_h
	var y_bot := pad_y + inner_h
	var drawn := 0

	# Top thorny Gothic crown bezel (above live HP fill).
	canvas.draw_texture_rect_region(
		sheet,
		Rect2(pad_x, y_top, inner_w, top_h),
		Rect2(ox + 68.0, oy, 424.0, 32.0),
		modulate
	)
	drawn += 1
	# Bottom bronze bezel & hanging phase-pendant arcade (below live HP fill).
	canvas.draw_texture_rect_region(
		sheet,
		Rect2(pad_x, y_bot, inner_w, bot_h),
		Rect2(ox + 68.0, oy + 43.0, 424.0, 37.0),
		modulate
	)
	drawn += 1
	# Left Gothic bronze bell-tower finial.
	canvas.draw_texture_rect_region(
		sheet,
		Rect2(pad_x - bell_w, y_top, bell_w, total_h),
		Rect2(ox, oy, 68.0, src.size.y),
		modulate
	)
	drawn += 1
	# Right Gothic bronze bell-tower finial.
	canvas.draw_texture_rect_region(
		sheet,
		Rect2(pad_x + inner_w, y_top, bell_w, total_h),
		Rect2(ox + 492.0, oy, 68.0, src.size.y),
		modulate
	)
	drawn += 1
	return drawn


## Renders C-009:frame onto the PausePanel reliquary using crisp unstretched
## Gothic corners, straight bronze rails, obsidian velvet center fill, and an
## unstretched crowning Gothic arch + circular red wax seal centered at top.
static func draw_pause_reliquary_frame(
	canvas: CanvasItem,
	dst: Rect2,
	modulate: Color = Color.WHITE
) -> int:
	var sheet := pause_reliquary_sheet()
	if canvas == null or sheet == null or dst.size.x <= 48.0 or dst.size.y <= 48.0:
		return 0
	var src: Rect2 = PAUSE_RELIQUARY_RECTS["frame"] as Rect2
	# Measured content coordinates inside C-009:frame (250x322 at 67,95):
	#   body starts at y=50..322 (272px tall); top straight rail at y=74..108,
	#   bottom corners+rail at y=268..322, left rail x=0..42, right rail x=208..250,
	#   top crown + circular red wax seal x=64..186, y=0..92 (keeping seal circular).
	var ox := src.position.x
	var oy := src.position.y
	var drawn := 0

	# 1. Obsidian velvet interior texture fill (pure velvet block x=44..206, y=132..268).
	var inset_x := 8.0
	var inset_y := 6.0
	var inner_dst := Rect2(
		dst.position.x + inset_x,
		dst.position.y + inset_y,
		maxf(4.0, dst.size.x - inset_x * 2.0),
		maxf(4.0, dst.size.y - inset_y * 2.0)
	)
	canvas.draw_texture_rect_region(
		sheet,
		inner_dst,
		Rect2(ox + 44.0, oy + 132.0, 162.0, 136.0),
		modulate
	)
	drawn += 1

	# 2. Outer forged-bronze Gothic frame body with uniform border scale so every
	#    horizontal rail seamlessly meets the 4 corners, top Gothic crown + wax seal,
	#    and bottom bronze finial with zero distortion and zero overlap over Heading.
	var border_scale := 0.60
	var body_dst := Rect2(
		dst.position.x - 10.0,
		dst.position.y - 20.0,
		dst.size.x + 20.0,
		dst.size.y + 38.0
	)
	var corner_w := minf(42.0 * border_scale * 1.35, body_dst.size.x * 0.22)
	var top_h := 62.0 * border_scale
	var bot_h := 56.0 * border_scale
	var mid_h := maxf(4.0, body_dst.size.y - top_h - bot_h)

	# 4 crisp Gothic corners (top corners cover y=50..112, bottom cover y=266..322).
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.position.x, body_dst.position.y, corner_w, top_h), Rect2(ox, oy + 50.0, 42.0, 62.0), modulate)
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.end.x - corner_w, body_dst.position.y, corner_w, top_h), Rect2(ox + 208.0, oy + 50.0, 42.0, 62.0), modulate)
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.position.x, body_dst.end.y - bot_h, corner_w, bot_h), Rect2(ox, oy + 266.0, 42.0, 56.0), modulate)
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.end.x - corner_w, body_dst.end.y - bot_h, corner_w, bot_h), Rect2(ox + 208.0, oy + 266.0, 42.0, 56.0), modulate)
	drawn += 4

	# Left & right straight bronze vertical rails (y=112..164 avoids mid-stud stretching).
	var rail_w := corner_w * (28.0 / 42.0)
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.position.x, body_dst.position.y + top_h, rail_w, mid_h), Rect2(ox, oy + 112.0, 28.0, 52.0), modulate)
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.end.x - rail_w, body_dst.position.y + top_h, rail_w, mid_h), Rect2(ox + 222.0, oy + 112.0, 28.0, 52.0), modulate)
	drawn += 2

	# Bottom horizontal rails flanking the crisp unstretched bottom-center finial.
	var bot_finial_w := minf(98.0 * border_scale * 1.15, body_dst.size.x * 0.24)
	var bot_rail_w := maxf(0.0, (body_dst.size.x - corner_w * 2.0 - bot_finial_w) * 0.5)
	if bot_rail_w > 0.5:
		canvas.draw_texture_rect_region(sheet, Rect2(body_dst.position.x + corner_w, body_dst.end.y - bot_h, bot_rail_w, bot_h), Rect2(ox + 42.0, oy + 266.0, 34.0, 56.0), modulate)
		canvas.draw_texture_rect_region(sheet, Rect2(body_dst.end.x - corner_w - bot_rail_w, body_dst.end.y - bot_h, bot_rail_w, bot_h), Rect2(ox + 174.0, oy + 266.0, 34.0, 56.0), modulate)
		drawn += 2
	canvas.draw_texture_rect_region(sheet, Rect2(body_dst.position.x + (body_dst.size.x - bot_finial_w) * 0.5, body_dst.end.y - bot_h, bot_finial_w, bot_h), Rect2(ox + 76.0, oy + 266.0, 98.0, 56.0), modulate)
	drawn += 1

	# Top horizontal rails flanking the crisp unstretched Gothic crown + circular red wax seal.
	# Source crown covers y=0..100 (x=64..186); y=50..100 aligns seamlessly with top rail y=50..112.
	var crown_w := 122.0 * border_scale
	var crown_h := 100.0 * border_scale
	var top_rail_w := maxf(0.0, (body_dst.size.x - corner_w * 2.0 - crown_w) * 0.5)
	if top_rail_w > 0.5:
		canvas.draw_texture_rect_region(sheet, Rect2(body_dst.position.x + corner_w, body_dst.position.y, top_rail_w, top_h), Rect2(ox + 42.0, oy + 50.0, 22.0, 62.0), modulate)
		canvas.draw_texture_rect_region(sheet, Rect2(body_dst.end.x - corner_w - top_rail_w, body_dst.position.y, top_rail_w, top_h), Rect2(ox + 186.0, oy + 50.0, 22.0, 62.0), modulate)
		drawn += 2
	var crown_top_y := body_dst.position.y - 50.0 * border_scale
	canvas.draw_texture_rect_region(
		sheet,
		Rect2(dst.position.x + (dst.size.x - crown_w) * 0.5, crown_top_y, crown_w, crown_h),
		Rect2(ox + 64.0, oy, 122.0, 100.0),
		modulate
	)
	drawn += 1
	return drawn


## Renders C-010:portrait as a hollow Gothic brass portrait frame (transparent
## center so NPC portrait renders cleanly inside) plus an unstretched bottom
## candle sill overlay so the flame never distorts.
static func draw_dialogue_portrait_frame(
	canvas: CanvasItem,
	dst: Rect2,
	modulate: Color = Color.WHITE
) -> int:
	var sheet := dialogue_portrait_sheet()
	if canvas == null or sheet == null or dst.size.x <= 40.0 or dst.size.y <= 40.0:
		return 0
	var src: Rect2 = DIALOGUE_PORTRAIT_RECTS["portrait"] as Rect2
	var drawn := draw_nine_patch(
		canvas,
		sheet,
		src,
		dst,
		35.0, 49.0, 37.0, 45.0,
		16.0, 18.0, 16.0, 22.0,
		modulate,
		0.0
	)
	# Crisp aspect-faithful bottom candle sill emblem centered over the lower rim.
	var candle_src := Rect2(src.position.x + 71.0, src.position.y + 169.0, 47.0, 45.0)
	var candle_h := 24.0
	var candle_w := candle_h * (candle_src.size.x / candle_src.size.y)
	canvas.draw_texture_rect_region(
		sheet,
		Rect2(dst.position.x + (dst.size.x - candle_w) * 0.5, dst.end.y - candle_h, candle_w, candle_h),
		candle_src,
		modulate
	)
	drawn += 1
	return drawn


## Renders C-012 danger warning banner via a 5x3 ornate patch so thorny crimson
## silk endcaps and central Gothic spires stay sharp across 1..3 caption lines.
static func draw_danger_warning_banner(
	canvas: CanvasItem,
	dst: Rect2,
	modulate: Color = Color.WHITE
) -> int:
	var sheet := danger_banner_sheet()
	if canvas == null or sheet == null or dst.size.x <= 24.0 or dst.size.y <= 12.0:
		return 0
	var src: Rect2 = DANGER_BANNER_RECTS["banner"] as Rect2
	var end_w := minf(42.0, dst.size.x * 0.14)
	var mid_crest_w := minf(52.0, dst.size.x * 0.16)
	var top_h := minf(16.0, dst.size.y * 0.24)
	var bot_h := minf(16.0, dst.size.y * 0.24)
	return draw_five_by_three_patch(
		canvas,
		sheet,
		src,
		dst,
		84.0, 90.0, 84.0, 38.0, 38.0,
		end_w, mid_crest_w, end_w, top_h, bot_h,
		modulate,
		1.0
	)
