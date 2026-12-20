extends RefCounted
## Static-cached loader and slice/9-patch renderer for the 5 P1 hand-drawn
## parchment cartography, compass, beacon, marker/pin, and route-cue sheets
## (C-013..C-017).
## Guards every load with 8-byte PNG magic verification, supports
## ResourceLoader.load with Image.load_png_from_buffer fallback for locally
## unimported files, caches missing entries, exposes set_fallback_override()
## for deterministic fallback validation, and attaches a one-shot cleanup on
## tree.root.tree_exiting so OpenGL3 --verbose exits with zero leaked instances.

const SHEET_FRAME_COMPASS := "res://assets/ui/map/cartography_frame_and_compass_rose.png"
const SHEET_ROOM_PARCHMENT := "res://assets/ui/map/map_room_parchment_tiles.png"
const SHEET_COMPASS_COCOON := "res://assets/ui/map/map_compass_and_cocoon_beacon.png"
const SHEET_MARKERS_PINS := "res://assets/ui/map/map_markers_and_pins_sheet.png"
const SHEET_ROUTE_ARROW_SEAL := "res://assets/ui/map/map_route_arrow_and_gate_seal.png"

const ALL_SHEETS: Array[String] = [
	SHEET_FRAME_COMPASS,
	SHEET_ROOM_PARCHMENT,
	SHEET_COMPASS_COCOON,
	SHEET_MARKERS_PINS,
	SHEET_ROUTE_ARROW_SEAL,
]

const EXPECTED_SIZES := {
	SHEET_FRAME_COMPASS: Vector2i(1024, 512),
	SHEET_ROOM_PARCHMENT: Vector2i(512, 256),
	SHEET_COMPASS_COCOON: Vector2i(256, 128),
	SHEET_MARKERS_PINS: Vector2i(512, 128),
	SHEET_ROUTE_ARROW_SEAL: Vector2i(256, 64),
}

const PNG_MAGIC := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

# C-013 (1024x512, 2x1, cell 512x512)
const FRAME_COMPASS_RECTS := {
	"frame": Rect2(41.0, 57.0, 430.0, 398.0),
	"compass": Rect2(563.0, 41.0, 410.0, 430.0),
}

# C-014 (512x256, 4x2, cell 128x128)
const ROOM_TILE_RECTS := {
	"parchment": Rect2(11.0, 14.0, 106.0, 100.0),
	"explored": Rect2(139.0, 12.0, 106.0, 105.0),
	"dashed": Rect2(267.0, 12.0, 106.0, 104.0),
	"hatched": Rect2(395.0, 12.0, 106.0, 105.0),
	"current_nw": Rect2(11.0, 139.0, 106.0, 106.0),
	"current_ne": Rect2(139.0, 139.0, 106.0, 106.0),
	"current_sw": Rect2(267.0, 139.0, 106.0, 106.0),
	"current_se": Rect2(395.0, 139.0, 106.0, 106.0),
}
const ROOM_PARCHMENT_REPEAT_RECT := Rect2(29.0, 32.0, 70.0, 64.0)

# C-015 (256x128, 2x1, cell 128x128)
const BEACON_RECTS := {
	"compass": Rect2(17.0, 11.0, 94.0, 106.0),
	"cocoon": Rect2(159.0, 11.0, 66.0, 106.0),
}

# C-016 (512x128, 8x2, cell 64x64)
const MARKER_PIN_RECTS := {
	"shrine": Rect2(10.0, 6.0, 45.0, 52.0),
	"artisan": Rect2(73.0, 6.0, 47.0, 52.0),
	"cartographer": Rect2(137.0, 6.0, 46.0, 52.0),
	"shop": Rect2(200.0, 6.0, 48.0, 52.0),
	"boss": Rect2(264.0, 6.0, 49.0, 52.0),
	"shortcut": Rect2(326.0, 6.0, 52.0, 52.0),
	"seal": Rect2(393.0, 6.0, 47.0, 52.0),
	"secret": Rect2(455.0, 6.0, 51.0, 52.0),
	"star_pin": Rect2(13.0, 70.0, 39.0, 52.0),
	"danger_pin": Rect2(77.0, 70.0, 39.0, 52.0),
	"return_pin": Rect2(141.0, 70.0, 39.0, 52.0),
	"empty_pin": Rect2(200.0, 70.0, 49.0, 52.0),
	"star_active": Rect2(265.0, 70.0, 47.0, 52.0),
	"danger_active": Rect2(329.0, 70.0, 47.0, 52.0),
	"return_active": Rect2(393.0, 70.0, 47.0, 52.0),
	"empty_active": Rect2(456.0, 70.0, 49.0, 52.0),
}

# C-017 (256x64, 4x1, cell 64x64)
const ROUTE_CUE_RECTS := {
	"arrow": Rect2(6.0, 8.0, 52.0, 48.0),
	"node": Rect2(70.0, 25.0, 52.0, 14.0),
	"locked": Rect2(137.0, 6.0, 46.0, 52.0),
	"ability": Rect2(198.0, 6.0, 52.0, 52.0),
}

# Gentle mineral watercolor base tints for the 6 chapters so C-014 parchment
# harmonizes with dark slate-vellum cartography while preserving high contrast
# for light parchment ink (#dfcfb0), brass markers, and room labels.
const CHAPTER_TINTS := {
	"demo_ch01_moss_bell_court": Color(0.42, 0.56, 0.45, 1.0),
	"demo_ch02_rain_foundry_canal": Color(0.37, 0.51, 0.58, 1.0),
	"demo_ch03_saltwhite_archive": Color(0.53, 0.54, 0.49, 1.0),
	"demo_ch04_broken_string_greenhouse": Color(0.46, 0.55, 0.39, 1.0),
	"demo_ch05_obsidian_pilgrim_road": Color(0.54, 0.43, 0.38, 1.0),
	"demo_ch06_silent_crown_core": Color(0.57, 0.51, 0.39, 1.0),
}
const DEFAULT_CHAPTER_TINT := Color(0.45, 0.54, 0.47, 1.0)
const SECRET_PATINA_TINT := Color(0.60, 0.46, 0.40, 1.0)
const CURRENT_CORNER_GOLD := Color(0.98, 0.90, 0.72, 0.86)

static var _sheet_cache: Dictionary = {}
static var _atlas_cache: Dictionary = {}
static var _fallback_override := false


static func set_fallback_override(enabled: bool) -> void:
	_fallback_override = enabled


static func is_fallback_override() -> bool:
	return _fallback_override


static func clear_caches() -> void:
	_sheet_cache.clear()
	_atlas_cache.clear()


static func has_png_magic(path: String) -> bool:
	if path.is_empty() or not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var length := file.get_length()
	if length < 24:
		return false
	var head := file.get_buffer(8)
	if head.size() != 8:
		return false
	for i in 8:
		if int(head[i]) != int(PNG_MAGIC[i]):
			return false
	return true


static func _ensure_exit_cleanup() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and not tree.root.tree_exiting.is_connected(clear_caches):
		tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)


static func _has_imported_ctex(path: String) -> bool:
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
		return _sheet_cache[path] as Texture2D
	var has_source := FileAccess.file_exists(path)
	var loaded: Texture2D = null
	if has_source:
		if not has_png_magic(path):
			_sheet_cache[path] = null
			return null
		if _has_imported_ctex(path) and ResourceLoader.exists(path):
			loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
		if loaded == null:
			var bytes := FileAccess.get_file_as_bytes(path)
			if bytes.size() >= 24:
				var img := Image.new()
				if img.load_png_from_buffer(bytes) == OK and img.get_width() > 0 and img.get_height() > 0:
					loaded = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		# Exported .pck builds strip raw .png sources and retain .import + .ctex.
		loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
	if loaded != null and (loaded.get_width() <= 0 or loaded.get_height() <= 0):
		loaded = null
	_sheet_cache[path] = loaded
	if loaded != null:
		_ensure_exit_cleanup()
	return loaded


static func has_sheet(path: String) -> bool:
	return load_sheet(path) != null


static func frame_compass_sheet() -> Texture2D:
	return load_sheet(SHEET_FRAME_COMPASS)


static func room_parchment_sheet() -> Texture2D:
	return load_sheet(SHEET_ROOM_PARCHMENT)


static func compass_cocoon_sheet() -> Texture2D:
	return load_sheet(SHEET_COMPASS_COCOON)


static func markers_pins_sheet() -> Texture2D:
	return load_sheet(SHEET_MARKERS_PINS)


static func route_arrow_seal_sheet() -> Texture2D:
	return load_sheet(SHEET_ROUTE_ARROW_SEAL)


static func slice_texture(path: String, key: String, region: Rect2) -> Texture2D:
	if _fallback_override or path.is_empty() or key.is_empty():
		return null
	var cache_key := path + "::" + key
	if _atlas_cache.has(cache_key):
		return _atlas_cache[cache_key] as Texture2D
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


static func beacon_slice_texture(key: String) -> Texture2D:
	if not BEACON_RECTS.has(key):
		return null
	return slice_texture(SHEET_COMPASS_COCOON, key, BEACON_RECTS[key] as Rect2)


static func marker_pin_texture(key: String) -> Texture2D:
	if not MARKER_PIN_RECTS.has(key):
		return null
	return slice_texture(SHEET_MARKERS_PINS, key, MARKER_PIN_RECTS[key] as Rect2)


static func route_cue_texture(key: String) -> Texture2D:
	if not ROUTE_CUE_RECTS.has(key):
		return null
	return slice_texture(SHEET_ROUTE_ARROW_SEAL, key, ROUTE_CUE_RECTS[key] as Rect2)


static func chapter_room_tint(region_id: String, state: String = "explored") -> Color:
	var base: Color = CHAPTER_TINTS.get(region_id, DEFAULT_CHAPTER_TINT)
	match state:
		"draft", "uncharted":
			return Color(base.r * 0.72, base.g * 0.74, base.b * 0.78, 0.28)
		"hidden", "secret":
			var mix := base.lerp(SECRET_PATINA_TINT, 0.42)
			return Color(mix.r, mix.g, mix.b, 0.42)
		"current":
			var bright := base.lerp(CURRENT_CORNER_GOLD, 0.65)
			return Color(bright.r, bright.g, bright.b, 0.84)
		"light_vellum_draft":
			var soft_d := base.lerp(Color(0.84, 0.78, 0.66, 1.0), 0.70)
			return Color(soft_d.r, soft_d.g, soft_d.b, 0.36)
		"light_vellum_explored":
			var soft_e := base.lerp(Color(0.88, 0.80, 0.65, 1.0), 0.64)
			return Color(soft_e.r, soft_e.g, soft_e.b, 0.48)
		_:
			return Color(base.r, base.g, base.b, 0.38)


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
) -> void:
	if canvas == null or tex == null or dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return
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


## Renders C-013 parchment scroll frame around dst without stretching the top
## crimson wax seal pediment or bottom brass filigree clasp, keeping the interior
## 100% transparent so rooms and markers remain crisp.
static func draw_scroll_frame(
	canvas: CanvasItem,
	dst: Rect2,
	modulate: Color = Color(0.92, 0.87, 0.78, 0.62)
) -> bool:
	var tex := frame_compass_sheet()
	if canvas == null or tex == null or dst.size.x < 64.0 or dst.size.y < 64.0:
		return false
	var src: Rect2 = FRAME_COMPASS_RECTS["frame"]
	var src_l := 52.0
	var src_r := 52.0
	var src_t := 108.0
	var src_b := 80.0
	var src_mid_x0 := 148.0
	var src_mid_x1 := 282.0
	var src_mid_w := src_mid_x1 - src_mid_x0
	var src_rail_l_w := src_mid_x0 - src_l
	var src_rail_r_w := (src.size.x - src_r) - src_mid_x1

	var scale := clampf(minf(dst.size.x / 1108.0, dst.size.y / 462.0) * 0.28, 0.16, 0.30)
	var dl := src_l * scale
	var dr := src_r * scale
	var dt := src_t * scale
	var db := src_b * scale
	var d_mid_w := src_mid_w * scale

	if dst.size.x < dl + dr + d_mid_w + 16.0 or dst.size.y < dt + db + 16.0:
		draw_nine_patch(canvas, tex, src, dst, src_l, src_t, src_r, src_b, dl, dt, dr, db, modulate, 0.0)
		return true

	var d_rail_w := (dst.size.x - dl - dr - d_mid_w) * 0.5
	var s_cols := [
		[src.position.x, src_l],
		[src.position.x + src_l, src_rail_l_w],
		[src.position.x + src_mid_x0, src_mid_w],
		[src.position.x + src_mid_x1, src_rail_r_w],
		[src.end.x - src_r, src_r],
	]
	var d_cols := [
		[dst.position.x, dl],
		[dst.position.x + dl, d_rail_w],
		[dst.position.x + dl + d_rail_w, d_mid_w],
		[dst.position.x + dl + d_rail_w + d_mid_w, d_rail_w],
		[dst.end.x - dr, dr],
	]

	# Top border (5 columns preserving wax-seal pediment aspect ratio).
	for i in 5:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(d_cols[i][0], dst.position.y, d_cols[i][1], dt),
			Rect2(s_cols[i][0], src.position.y, s_cols[i][1], src_t),
			modulate
		)
	# Bottom border (5 columns preserving center brass finial aspect ratio).
	for i in 5:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(d_cols[i][0], dst.end.y - db, d_cols[i][1], db),
			Rect2(s_cols[i][0], src.end.y - src_b, s_cols[i][1], src_b),
			modulate
		)
	# Left and right side rails only (interior remains transparent).
	var s_side_h := src.size.y - src_t - src_b
	var d_side_h := dst.size.y - dt - db
	if s_side_h > 0.5 and d_side_h > 0.5:
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.position.x, dst.position.y + dt, dl, d_side_h),
			Rect2(src.position.x, src.position.y + src_t, src_l, s_side_h),
			modulate
		)
		canvas.draw_texture_rect_region(
			tex,
			Rect2(dst.end.x - dr, dst.position.y + dt, dr, d_side_h),
			Rect2(src.end.x - src_r, src.position.y + src_t, src_r, s_side_h),
			modulate
		)
	return true


static func draw_compass_rose(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	modulate: Color = Color(0.95, 0.90, 0.80, 0.56)
) -> bool:
	var tex := frame_compass_sheet()
	if canvas == null or tex == null or radius <= 1.0:
		return false
	var src: Rect2 = FRAME_COMPASS_RECTS["compass"]
	var h := radius * 2.0
	var w := h * (src.size.x / maxf(1.0, src.size.y))
	canvas.draw_texture_rect_region(
		tex,
		Rect2(center.x - w * 0.5, center.y - h * 0.5, w, h),
		src,
		modulate
	)
	return true


static func draw_room_tile(
	canvas: CanvasItem,
	tile_key: String,
	dst: Rect2,
	modulate: Color = Color.WHITE,
	corner_px: float = 10.0
) -> bool:
	var tex := room_parchment_sheet()
	if canvas == null or tex == null or not ROOM_TILE_RECTS.has(tile_key):
		return false
	if dst.size.x <= 1.0 or dst.size.y <= 1.0:
		return false
	var src: Rect2 = ROOM_TILE_RECTS[tile_key]
	if tile_key == "parchment" or dst.size.x < 14.0 or dst.size.y < 14.0:
		var use_src: Rect2 = ROOM_TILE_RECTS["parchment"] if (dst.size.x < 14.0 or dst.size.y < 14.0) else src
		canvas.draw_texture_rect_region(tex, dst, use_src, modulate)
		return true
	var dst_edge := clampf(corner_px, 4.0, minf(dst.size.x, dst.size.y) * 0.36)
	draw_nine_patch(
		canvas, tex, src, dst,
		22.0, 22.0, 22.0, 22.0,
		dst_edge, dst_edge, dst_edge, dst_edge,
		modulate, 1.0
	)
	return true


## Draws the 4 gilded corner clasps from C-014 current_nw/ne/sw/se around dst
## without obscuring the room interior, text, or markers.
static func draw_current_room_corners(
	canvas: CanvasItem,
	dst: Rect2,
	modulate: Color = CURRENT_CORNER_GOLD
) -> bool:
	var tex := room_parchment_sheet()
	if canvas == null or tex == null or dst.size.x < 10.0 or dst.size.y < 10.0:
		return false
	var corner_src := 34.0
	var corner_dst := clampf(minf(dst.size.x, dst.size.y) * 0.34, 6.0, 18.0)
	var nw: Rect2 = ROOM_TILE_RECTS["current_nw"]
	var ne: Rect2 = ROOM_TILE_RECTS["current_ne"]
	var sw: Rect2 = ROOM_TILE_RECTS["current_sw"]
	var se: Rect2 = ROOM_TILE_RECTS["current_se"]
	canvas.draw_texture_rect_region(
		tex,
		Rect2(dst.position.x, dst.position.y, corner_dst, corner_dst),
		Rect2(nw.position.x, nw.position.y, corner_src, corner_src),
		modulate
	)
	canvas.draw_texture_rect_region(
		tex,
		Rect2(dst.end.x - corner_dst, dst.position.y, corner_dst, corner_dst),
		Rect2(ne.end.x - corner_src, ne.position.y, corner_src, corner_src),
		modulate
	)
	canvas.draw_texture_rect_region(
		tex,
		Rect2(dst.position.x, dst.end.y - corner_dst, corner_dst, corner_dst),
		Rect2(sw.position.x, sw.end.y - corner_src, corner_src, corner_src),
		modulate
	)
	canvas.draw_texture_rect_region(
		tex,
		Rect2(dst.end.x - corner_dst, dst.end.y - corner_dst, corner_dst, corner_dst),
		Rect2(se.end.x - corner_src, se.end.y - corner_src, corner_src, corner_src),
		modulate
	)
	return true


## Draws a centered slice with optional in-place horizontal flip (Godot 4.6
## negative width flips in place without shifting position) and optional rotation
## that always restores draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE).
static func draw_centered_slice(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	center: Vector2,
	target_height: float,
	modulate: Color = Color.WHITE,
	flip_h: bool = false,
	rotation_rad: float = 0.0
) -> bool:
	if canvas == null or tex == null or target_height <= 0.5 or src.size.x <= 0.5 or src.size.y <= 0.5:
		return false
	var h := target_height
	var w := h * (src.size.x / src.size.y)
	var draw_w := -w if flip_h else w
	if not is_zero_approx(rotation_rad):
		canvas.draw_set_transform(center, rotation_rad, Vector2.ONE)
		canvas.draw_texture_rect_region(tex, Rect2(-w * 0.5, -h * 0.5, draw_w, h), src, modulate)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect_region(tex, Rect2(center.x - w * 0.5, center.y - h * 0.5, draw_w, h), src, modulate)
	return true
