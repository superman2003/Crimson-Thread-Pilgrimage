extends RefCounted
## Static-cached loader and slice/9-patch renderer for the 6 P1 hand-drawn
## reliquary HUD, button, and item-icon patch sheets (C-003..C-006, C-008, C-035).
## Uses ResourceLoader.exists() + LFS pointer guards so isolated sandboxes without
## hydrated LFS assets gracefully return null and fall back to procedural drawing
## with zero runtime errors and zero extra Control nodes.

const SHEET_HUD_PLATE_PANEL := "res://assets/ui/hud/hud_plate_and_panel_9patch.png"
const SHEET_HEALTH_VESSELS := "res://assets/ui/hud/hud_health_vessel_states.png"
const SHEET_SILK_SPOOL := "res://assets/ui/hud/hud_silk_spool_gauge.png"
const SHEET_CREST_SLOTS := "res://assets/ui/hud/hud_crest_and_tactical_slots.png"
const SHEET_BUTTON_9PATCH := "res://assets/ui/common/pilgrimage_button_9patch.png"
const SHEET_MISSING_ITEMS := "res://assets/sprites/original_items/missing_items_and_ui_icons_patch.png"

const ALL_SHEETS: Array[String] = [
	SHEET_HUD_PLATE_PANEL,
	SHEET_HEALTH_VESSELS,
	SHEET_SILK_SPOOL,
	SHEET_CREST_SLOTS,
	SHEET_BUTTON_9PATCH,
	SHEET_MISSING_ITEMS,
]

# C-003 (512x256, 2x1, cell 256x256)
const HUD_PLATE_PANEL_RECTS := {
	"panel": Rect2(23.0, 21.0, 211.0, 214.0),
	"hud_plate": Rect2(277.0, 73.0, 214.0, 111.0),
}

# C-004 (256x64, 4x1, cell 64x64)
const HEALTH_VESSEL_RECTS := {
	"full": Rect2(12.0, 8.0, 40.0, 49.0),
	"empty": Rect2(76.0, 8.0, 40.0, 49.0),
	"critical": Rect2(140.0, 6.0, 40.0, 52.0),
	"armor": Rect2(204.0, 7.0, 40.0, 50.0),
}

# C-005 (512x128, custom regions + exact content rects)
const SILK_SPOOL_RECTS := {
	"spool": Rect2(33.0, 11.0, 63.0, 106.0),
	"gauge": Rect2(149.0, 47.0, 214.0, 34.0),
	"fill": Rect2(149.0, 105.0, 198.0, 15.0),
	"threshold_lit": Rect2(406.0, 38.0, 21.0, 52.0),
	"threshold_dim": Rect2(470.0, 38.0, 21.0, 52.0),
}

# C-006 (512x128, 4x1, cell 128x128)
const CREST_SLOT_RECTS := {
	"crest": Rect2(20.0, 11.0, 89.0, 106.0),
	"skill": Rect2(151.0, 11.0, 82.0, 106.0),
	"tool": Rect2(269.0, 11.0, 102.0, 106.0),
	"active": Rect2(398.0, 11.0, 100.0, 106.0),
}

# C-008 (512x256, 2x2, cell 256x128)
const BUTTON_9PATCH_RECTS := {
	"normal": Rect2(22.0, 17.0, 213.0, 95.0),
	"focus": Rect2(278.0, 17.0, 213.0, 95.0),
	"pressed": Rect2(21.0, 144.0, 214.0, 96.0),
	"disabled": Rect2(277.0, 144.0, 214.0, 96.0),
}

# C-035 (640x384, 5x3, cell 128x128)
const PATCH_ICON_RECTS := {
	"silent_mark_moss": Rect2(11.0, 12.0, 106.0, 104.0),
	"pollen_filter": Rect2(139.0, 21.0, 106.0, 86.0),
	"burned_banner_ash": Rect2(270.0, 11.0, 100.0, 106.0),
	"final_charm_crimson_loop": Rect2(407.0, 11.0, 83.0, 106.0),
	"salt_page_1_3": Rect2(523.0, 17.0, 106.0, 94.0),
	"greenhouse_song_page": Rect2(11.0, 141.0, 106.0, 102.0),
	"seventh_name_parts": Rect2(139.0, 141.0, 106.0, 102.0),
	"tri_pin": Rect2(267.0, 141.0, 106.0, 103.0),
	"spike_sphere": Rect2(395.0, 143.0, 106.0, 98.0),
	"guide_flag": Rect2(527.0, 139.0, 98.0, 106.0),
	"resin_coin": Rect2(11.0, 274.0, 106.0, 92.0),
	"bone_heart": Rect2(149.0, 267.0, 87.0, 106.0),
	"bronze_key": Rect2(286.0, 267.0, 69.0, 106.0),
	"exit_arch": Rect2(398.0, 267.0, 101.0, 106.0),
	"arrow_right": Rect2(523.0, 277.0, 106.0, 87.0),
}

const PATCH_ICON_ALIASES := {
	"hud_key": "bronze_key",
	"hud_heart": "bone_heart",
	"hud_coin": "resin_coin",
	"relic_tool_tri_pin": "tri_pin",
	"relic_tool_spike_sphere": "spike_sphere",
	"salt_page_1": "salt_page_1_3",
	"salt_page_2": "salt_page_1_3",
	"salt_page_3": "salt_page_1_3",
	"seventh_name_part_1": "seventh_name_parts",
	"seventh_name_part_2": "seventh_name_parts",
	"seventh_name_part_3": "seventh_name_parts",
	"seventh_name_part_4": "seventh_name_parts",
	"seventh_name_part_5": "seventh_name_parts",
}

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


static func _is_lfs_pointer(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var length := file.get_length()
	if length < 24 or length > 256:
		return false
	var head := file.get_buffer(mini(40, length)).get_string_from_ascii()
	return head.begins_with("version https://git-lfs.")


static func _ensure_exit_cleanup() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null and not tree.root.tree_exiting.is_connected(clear_caches):
		tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)


static func load_sheet(path: String) -> Texture2D:
	if _fallback_override or path.is_empty():
		return null
	if _sheet_cache.has(path):
		return _sheet_cache[path] as Texture2D
	if _is_lfs_pointer(path):
		_sheet_cache[path] = null
		return null
	var loaded: Texture2D = null
	if ResourceLoader.exists(path):
		loaded = ResourceLoader.load(path) as Texture2D
	if loaded != null and (loaded.get_width() <= 0 or loaded.get_height() <= 0):
		loaded = null
	_sheet_cache[path] = loaded
	if loaded != null:
		_ensure_exit_cleanup()
	return loaded


static func has_sheet(path: String) -> bool:
	return load_sheet(path) != null


static func hud_plate_panel_sheet() -> Texture2D:
	return load_sheet(SHEET_HUD_PLATE_PANEL)


static func health_vessel_sheet() -> Texture2D:
	return load_sheet(SHEET_HEALTH_VESSELS)


static func silk_spool_sheet() -> Texture2D:
	return load_sheet(SHEET_SILK_SPOOL)


static func crest_slots_sheet() -> Texture2D:
	return load_sheet(SHEET_CREST_SLOTS)


static func button_9patch_sheet() -> Texture2D:
	return load_sheet(SHEET_BUTTON_9PATCH)


static func missing_items_sheet() -> Texture2D:
	return load_sheet(SHEET_MISSING_ITEMS)


static func slice_texture(path: String, key: String, region: Rect2) -> Texture2D:
	if _fallback_override:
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
	return atlas


static func patch_icon_texture(icon_id: String) -> Texture2D:
	if icon_id.is_empty():
		return null
	var resolved := String(PATCH_ICON_ALIASES.get(icon_id, icon_id))
	if not PATCH_ICON_RECTS.has(resolved):
		return null
	return slice_texture(SHEET_MISSING_ITEMS, resolved, PATCH_ICON_RECTS[resolved] as Rect2)


static func tool_patch_icon_texture(tool_id: String) -> Texture2D:
	if tool_id != "tri_pin" and tool_id != "spike_sphere":
		return null
	return patch_icon_texture(tool_id)


static func make_button_stylebox(
	state: String,
	content_l: float = 10.0,
	content_t: float = 4.0,
	content_r: float = 10.0,
	content_b: float = 4.0,
	modulate_tint: Color = Color.WHITE
) -> StyleBoxTexture:
	if not BUTTON_9PATCH_RECTS.has(state):
		return null
	var sheet := button_9patch_sheet()
	if sheet == null:
		return null
	var box := StyleBoxTexture.new()
	box.texture = sheet
	box.region_rect = BUTTON_9PATCH_RECTS[state] as Rect2
	box.texture_margin_left = 22.0
	box.texture_margin_right = 22.0
	box.texture_margin_top = 13.0
	box.texture_margin_bottom = 13.0
	box.content_margin_left = content_l
	box.content_margin_top = content_t
	box.content_margin_right = content_r
	box.content_margin_bottom = content_b
	box.modulate_color = modulate_tint
	return box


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
