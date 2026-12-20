extends RefCounted
## WP-R21-4: Static-cached loader, exact manifest slice registry, and GLES3-safe
## drawing helpers for the 6 P1 hand-drawn Pantheon Hall, Wishboard/Alchemy,
## and Ending Theater sprite sheets (C-022..C-027, 29 slices total).
##
## Hard guarantees:
## - Zero hard static PNG loading (uses 8-byte PNG magic guard +
##   `ResourceLoader.load` with `Image.load_png_from_buffer` local fallback).
## - Caches missing/unhydrated sheets so isolated sandboxes without hydrated LFS
##   fall back gracefully to procedural drawing with zero Godot errors.
## - Exposes `set_fallback_override(bool)` for deterministic fallback verification.
## - Connects `tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)` so
##   OpenGL3 `--verbose` exits with zero Leaked instances / resources still in use.
## - Godot 4.6 negative-width in-place flip invariant: never adds `pos += size`.
## - Zero `antialiased = true` draw calls and zero Particle2D nodes.

const PNG_MAGIC := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

const SHEET_BOSS_STATUES := "res://assets/ui/pantheon/boss_statue_altars_6.png"
const SHEET_TRIAL_MEDALS_BINDINGS := "res://assets/ui/pantheon/trial_medals_and_oath_bindings.png"
const SHEET_SANCTUARY_ARENA_ARCH := "res://assets/ui/pantheon/midrush_sanctuary_and_arena_arch.png"
const SHEET_WISHBOARD_SEALS := "res://assets/ui/menus/wishboard_parchment_and_6seals.png"
const SHEET_ALCHEMY_BALANCE_TRAY := "res://assets/ui/menus/alchemy_brass_balance_tray.png"
const SHEET_ENDING_ROSETTES_FOLIO := "res://assets/ui/menus/ending_theater_rosettes_and_folio.png"

const ALL_SHEETS: Array[String] = [
	SHEET_BOSS_STATUES,
	SHEET_TRIAL_MEDALS_BINDINGS,
	SHEET_SANCTUARY_ARENA_ARCH,
	SHEET_WISHBOARD_SEALS,
	SHEET_ALCHEMY_BALANCE_TRAY,
	SHEET_ENDING_ROSETTES_FOLIO,
]

const SHEET_EXPECTED_SIZES := {
	SHEET_BOSS_STATUES: Vector2i(1536, 256),
	SHEET_TRIAL_MEDALS_BINDINGS: Vector2i(512, 256),
	SHEET_SANCTUARY_ARENA_ARCH: Vector2i(1024, 384),
	SHEET_WISHBOARD_SEALS: Vector2i(768, 384),
	SHEET_ALCHEMY_BALANCE_TRAY: Vector2i(512, 256),
	SHEET_ENDING_ROSETTES_FOLIO: Vector2i(1024, 384),
}

# C-022 (1536x256, 6x1, cell 256x256, pivot [128, 235]) - 6 slices
const BOSS_STATUE_RECTS := {
	"matriarch": Rect2(44.0, 31.0, 168.0, 204.0),
	"smith": Rect2(303.0, 35.0, 163.0, 200.0),
	"judge": Rect2(557.0, 28.0, 166.0, 207.0),
	"bishop": Rect2(808.0, 24.0, 176.0, 211.0),
	"bride": Rect2(1067.0, 21.0, 171.0, 214.0),
	"gatekeeper": Rect2(1316.0, 22.0, 184.0, 213.0),
}

# C-023 (512x256, 4x2, cell 128x128, pivot [64, 64]) - 8 slices
const TRIAL_MEDAL_RECTS := {
	"socket": Rect2(17.0, 11.0, 94.0, 106.0),
	"bronze": Rect2(145.0, 11.0, 94.0, 106.0),
	"silver": Rect2(273.0, 11.0, 95.0, 106.0),
	"gold": Rect2(398.0, 11.0, 101.0, 106.0),
}

const OATH_BINDING_RECTS := {
	"needle": Rect2(14.0, 139.0, 101.0, 106.0),
	"shell": Rect2(142.0, 139.0, 101.0, 106.0),
	"silk": Rect2(270.0, 139.0, 101.0, 106.0),
	"tool": Rect2(397.0, 139.0, 103.0, 106.0),
}

# C-024 (1024x384, 2 regions: [0,0,640,384] & [640,0,384,384], pivots [320,353] & [192,353]) - 2 slices
const SANCTUARY_ARENA_RECTS := {
	"sanctuary": Rect2(141.0, 31.0, 359.0, 322.0),
	"arena": Rect2(702.0, 31.0, 261.0, 322.0),
}

# C-025 (768x384, 7 regions: notice + 6 regional wax seals) - 7 slices
const WISHBOARD_NOTICE_RECT := Rect2(56.0, 31.0, 272.0, 322.0)

const WISHBOARD_SEAL_RECTS := {
	"moss": Rect2(398.0, 41.0, 101.0, 110.0),
	"foundry": Rect2(524.0, 42.0, 105.0, 108.0),
	"archive": Rect2(654.0, 41.0, 101.0, 110.0),
	"greenhouse": Rect2(398.0, 233.0, 101.0, 111.0),
	"obsidian": Rect2(523.0, 233.0, 106.0, 111.0),
	"crown": Rect2(653.0, 234.0, 102.0, 109.0),
}

# C-026 (512x256, 2x1, cell 256x256, pivot [128, 128]) - 2 slices
const ALCHEMY_TRAY_RECTS := {
	"balance": Rect2(32.0, 21.0, 193.0, 214.0),
	"tray": Rect2(277.0, 37.0, 214.0, 183.0),
}

# C-027 (1024x384, 4 regions: 3 stained-glass rosettes + manuscript divider) - 4 slices
const ENDING_ROSETTE_RECTS := {
	"resound": Rect2(151.0, 21.0, 211.0, 214.0),
	"sever": Rect2(407.0, 23.0, 210.0, 210.0),
	"rewrite": Rect2(663.0, 21.0, 211.0, 214.0),
}

const ENDING_DIVIDER_RECT := Rect2(82.0, 274.0, 860.0, 92.0)

static var _sheet_cache: Dictionary = {}
static var _missing_cache: Dictionary = {}
static var _atlas_cache: Dictionary = {}
static var _fallback_override := false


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
	if file.get_length() < 24:
		return false
	var head := file.get_buffer(8)
	if head.size() < 8:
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
	if not DirAccess.dir_exists_absolute("res://.godot/imported"):
		return false
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var cfg := FileAccess.get_file_as_string(import_path)
	var marker := 'path="'
	var idx := cfg.find(marker)
	if idx < 0:
		return false
	var start := idx + marker.length()
	var end := cfg.find('"', start)
	if end <= start:
		return false
	var ctex_path := cfg.substr(start, end - start)
	return ctex_path.begins_with("res://.godot/imported/") and FileAccess.file_exists(ctex_path)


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
		if not _has_png_magic(path):
			_missing_cache[path] = true
			return null
		if _has_imported_ctex(path) and ResourceLoader.exists(path):
			loaded = ResourceLoader.load(path, "Texture2D") as Texture2D
		if loaded == null:
			var raw := FileAccess.get_file_as_bytes(path)
			if raw.size() >= 24:
				var img := Image.new()
				if img.load_png_from_buffer(raw) == OK and not img.is_empty():
					loaded = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		loaded = ResourceLoader.load(path, "Texture2D") as Texture2D

	if loaded != null and loaded.get_width() > 0 and loaded.get_height() > 0:
		_ensure_exit_cleanup()
		_sheet_cache[path] = loaded
		return loaded
	_missing_cache[path] = true
	return null


static func has_sheet(path: String) -> bool:
	return load_sheet(path) != null


static func boss_statues_sheet() -> Texture2D:
	return load_sheet(SHEET_BOSS_STATUES)


static func trial_medals_bindings_sheet() -> Texture2D:
	return load_sheet(SHEET_TRIAL_MEDALS_BINDINGS)


static func sanctuary_arena_arch_sheet() -> Texture2D:
	return load_sheet(SHEET_SANCTUARY_ARENA_ARCH)


static func wishboard_seals_sheet() -> Texture2D:
	return load_sheet(SHEET_WISHBOARD_SEALS)


static func alchemy_balance_tray_sheet() -> Texture2D:
	return load_sheet(SHEET_ALCHEMY_BALANCE_TRAY)


static func ending_rosettes_folio_sheet() -> Texture2D:
	return load_sheet(SHEET_ENDING_ROSETTES_FOLIO)


static func slice_texture(path: String, key: String, region: Rect2) -> Texture2D:
	if _fallback_override or path.is_empty():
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


static func resolve_boss_statue_key(bout_id: String, arena_theme: String = "") -> String:
	var low_id := bout_id.strip_edges().to_lower()
	if BOSS_STATUE_RECTS.has(low_id):
		return low_id
	match low_id:
		"boss_01":
			return "matriarch"
		"boss_02", "c2_b01":
			return "smith"
		"boss_03", "c3_b01":
			return "judge"
		"boss_04", "c4_b01":
			return "bishop"
		"boss_05", "c5_b01":
			return "bride"
		"boss_06", "c6_b01":
			return "gatekeeper"
	var low_theme := arena_theme.strip_edges().to_lower()
	match low_theme:
		"moss":
			return "matriarch"
		"copper", "foundry", "rain":
			return "smith"
		"salt", "archive":
			return "judge"
		"fiber", "greenhouse":
			return "bishop"
		"obsidian":
			return "bride"
		"crown":
			return "gatekeeper"
	return ""


static func resolve_trial_medal_key(tier_id: String, earned: bool = true) -> String:
	if not earned:
		return "socket"
	var low := tier_id.strip_edges().to_lower()
	if TRIAL_MEDAL_RECTS.has(low):
		return low
	match low:
		"attuned":
			return "bronze"
		"ascended":
			return "silver"
		"radiant":
			return "gold"
	return "socket"


static func resolve_binding_key(binding_id: String) -> String:
	var low := binding_id.strip_edges().to_lower()
	if OATH_BINDING_RECTS.has(low):
		return low
	if low == "craft":
		return "tool"
	return ""


static func resolve_wish_seal_key(region_key: Variant) -> String:
	if typeof(region_key) == TYPE_INT:
		match int(region_key):
			1:
				return "moss"
			2:
				return "foundry"
			3:
				return "archive"
			4:
				return "greenhouse"
			5:
				return "obsidian"
			6:
				return "crown"
		return ""
	var low := String(region_key).strip_edges().to_lower()
	if WISHBOARD_SEAL_RECTS.has(low):
		return low
	if low.contains("ch01") or low.contains("moss"):
		return "moss"
	if low.contains("ch02") or low.contains("rain") or low.contains("foundry"):
		return "foundry"
	if low.contains("ch03") or low.contains("salt") or low.contains("archive"):
		return "archive"
	if low.contains("ch04") or low.contains("greenhouse") or low.contains("broken_string"):
		return "greenhouse"
	if low.contains("ch05") or low.contains("obsidian"):
		return "obsidian"
	if low.contains("ch06") or low.contains("crown"):
		return "crown"
	return ""


static func resolve_ending_rosette_key(ending_id: String) -> String:
	var low := ending_id.strip_edges().to_lower()
	if ENDING_ROSETTE_RECTS.has(low):
		return low
	if low == "ending_a":
		return "resound"
	if low == "ending_b":
		return "sever"
	return "rewrite"


static func boss_statue_rect(bout_id: String, arena_theme: String = "") -> Rect2:
	var key := resolve_boss_statue_key(bout_id, arena_theme)
	return BOSS_STATUE_RECTS.get(key, Rect2()) as Rect2


static func trial_medal_rect(tier_id: String, earned: bool = true) -> Rect2:
	var key := resolve_trial_medal_key(tier_id, earned)
	return TRIAL_MEDAL_RECTS.get(key, Rect2()) as Rect2


static func oath_binding_rect(binding_id: String) -> Rect2:
	var key := resolve_binding_key(binding_id)
	return OATH_BINDING_RECTS.get(key, Rect2()) as Rect2


static func wish_seal_rect(region_key: Variant) -> Rect2:
	var key := resolve_wish_seal_key(region_key)
	return WISHBOARD_SEAL_RECTS.get(key, Rect2()) as Rect2


static func ending_rosette_rect(ending_id: String) -> Rect2:
	var key := resolve_ending_rosette_key(ending_id)
	return ENDING_ROSETTE_RECTS.get(key, Rect2()) as Rect2


static func fit_rect_in_box(src_size: Vector2, box: Rect2, align_x: float = 0.5, align_y: float = 0.5) -> Rect2:
	if src_size.x <= 0.0 or src_size.y <= 0.0 or box.size.x <= 0.0 or box.size.y <= 0.0:
		return Rect2()
	var scale_f := minf(box.size.x / src_size.x, box.size.y / src_size.y)
	var out_size := src_size * scale_f
	var offset := Vector2(
		(box.size.x - out_size.x) * clampf(align_x, 0.0, 1.0),
		(box.size.y - out_size.y) * clampf(align_y, 0.0, 1.0)
	)
	return Rect2(box.position + offset, out_size)


static func draw_slice_fit(
	canvas: CanvasItem,
	tex: Texture2D,
	src: Rect2,
	box: Rect2,
	modulate: Color = Color.WHITE,
	align_x: float = 0.5,
	align_y: float = 0.5,
	flip_h: bool = false
) -> bool:
	if canvas == null or tex == null or src.size.x <= 0.0 or src.size.y <= 0.0:
		return false
	var dst := fit_rect_in_box(src.size, box, align_x, align_y)
	if dst.size.x <= 0.5 or dst.size.y <= 0.5:
		return false
	if flip_h:
		# Godot 4.6 negative-width draw_texture_rect_region flips in place inside [pos.x, pos.x + w].
		dst = Rect2(dst.position, Vector2(-dst.size.x, dst.size.y))
	canvas.draw_texture_rect_region(tex, dst, src, modulate)
	return true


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


static func draw_ending_divider(
	canvas: CanvasItem,
	tex: Texture2D,
	dst: Rect2,
	modulate: Color = Color.WHITE
) -> int:
	if canvas == null or tex == null or dst.size.x <= 1.0 or dst.size.y <= 1.0:
		return 0
	var src := ENDING_DIVIDER_RECT
	var scale_y := dst.size.y / src.size.y
	var cap_src_w := 108.0
	var rod_src_w := 212.0
	var mid_src_w := 220.0
	var cap_dst_w := cap_src_w * scale_y
	var mid_dst_w := mid_src_w * scale_y
	var fixed_w := cap_dst_w * 2.0 + mid_dst_w
	if dst.size.x <= fixed_w + 2.0:
		return 1 if draw_slice_fit(canvas, tex, src, dst, modulate, 0.5, 0.5) else 0
	var rod_dst_w := (dst.size.x - fixed_w) * 0.5
	var x := dst.position.x
	var y := dst.position.y
	var h := dst.size.y
	var sx := src.position.x
	var sy := src.position.y
	var sh := src.size.y
	canvas.draw_texture_rect_region(tex, Rect2(x, y, cap_dst_w, h), Rect2(sx, sy, cap_src_w, sh), modulate)
	x += cap_dst_w
	canvas.draw_texture_rect_region(tex, Rect2(x, y, rod_dst_w, h), Rect2(sx + cap_src_w, sy, rod_src_w, sh), modulate)
	x += rod_dst_w
	canvas.draw_texture_rect_region(tex, Rect2(x, y, mid_dst_w, h), Rect2(sx + cap_src_w + rod_src_w, sy, mid_src_w, sh), modulate)
	x += mid_dst_w
	canvas.draw_texture_rect_region(tex, Rect2(x, y, rod_dst_w, h), Rect2(sx + cap_src_w + rod_src_w + mid_src_w, sy, rod_src_w, sh), modulate)
	x += rod_dst_w
	canvas.draw_texture_rect_region(tex, Rect2(x, y, cap_dst_w, h), Rect2(src.end.x - cap_src_w, sy, cap_src_w, sh), modulate)
	return 5


static func draw_ending_divider_wing(
	canvas: CanvasItem,
	tex: Texture2D,
	dst: Rect2,
	right_wing: bool,
	modulate: Color = Color.WHITE
) -> int:
	if canvas == null or tex == null or dst.size.x <= 2.0 or dst.size.y <= 1.0:
		return 0
	var src := ENDING_DIVIDER_RECT
	var scale_y := dst.size.y / src.size.y
	var cap_src_w := 108.0
	var rod_src_w := 212.0
	var cap_dst_w := minf(cap_src_w * scale_y, dst.size.x * 0.45)
	var rod_dst_w := maxf(0.0, dst.size.x - cap_dst_w)
	var y := dst.position.y
	var h := dst.size.y
	var sy := src.position.y
	var sh := src.size.y
	var drawn := 0
	if not right_wing:
		canvas.draw_texture_rect_region(tex, Rect2(dst.position.x, y, cap_dst_w, h), Rect2(src.position.x, sy, cap_src_w, sh), modulate)
		drawn += 1
		if rod_dst_w > 0.5:
			canvas.draw_texture_rect_region(tex, Rect2(dst.position.x + cap_dst_w, y, rod_dst_w, h), Rect2(src.position.x + cap_src_w, sy, rod_src_w, sh), modulate)
			drawn += 1
	else:
		if rod_dst_w > 0.5:
			canvas.draw_texture_rect_region(tex, Rect2(dst.position.x, y, rod_dst_w, h), Rect2(src.end.x - cap_src_w - rod_src_w, sy, rod_src_w, sh), modulate)
			drawn += 1
		canvas.draw_texture_rect_region(tex, Rect2(dst.position.x + rod_dst_w, y, cap_dst_w, h), Rect2(src.end.x - cap_src_w, sy, cap_src_w, sh), modulate)
		drawn += 1
	return drawn


static func all_slice_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for key in ["matriarch", "smith", "judge", "bishop", "bride", "gatekeeper"]:
		specs.append({"id": "C-022", "sheet": SHEET_BOSS_STATUES, "label": key, "rect": BOSS_STATUE_RECTS[key]})
	for key in ["socket", "bronze", "silver", "gold"]:
		specs.append({"id": "C-023", "sheet": SHEET_TRIAL_MEDALS_BINDINGS, "label": key, "rect": TRIAL_MEDAL_RECTS[key]})
	for key in ["needle", "shell", "silk", "tool"]:
		specs.append({"id": "C-023", "sheet": SHEET_TRIAL_MEDALS_BINDINGS, "label": key, "rect": OATH_BINDING_RECTS[key]})
	for key in ["sanctuary", "arena"]:
		specs.append({"id": "C-024", "sheet": SHEET_SANCTUARY_ARENA_ARCH, "label": key, "rect": SANCTUARY_ARENA_RECTS[key]})
	specs.append({"id": "C-025", "sheet": SHEET_WISHBOARD_SEALS, "label": "notice", "rect": WISHBOARD_NOTICE_RECT})
	for key in ["moss", "foundry", "archive", "greenhouse", "obsidian", "crown"]:
		specs.append({"id": "C-025", "sheet": SHEET_WISHBOARD_SEALS, "label": key, "rect": WISHBOARD_SEAL_RECTS[key]})
	for key in ["balance", "tray"]:
		specs.append({"id": "C-026", "sheet": SHEET_ALCHEMY_BALANCE_TRAY, "label": key, "rect": ALCHEMY_TRAY_RECTS[key]})
	for key in ["resound", "sever", "rewrite"]:
		specs.append({"id": "C-027", "sheet": SHEET_ENDING_ROSETTES_FOLIO, "label": key, "rect": ENDING_ROSETTE_RECTS[key]})
	specs.append({"id": "C-027", "sheet": SHEET_ENDING_ROSETTES_FOLIO, "label": "divider", "rect": ENDING_DIVIDER_RECT})
	return specs
