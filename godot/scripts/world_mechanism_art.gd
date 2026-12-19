extends RefCounted
## Cached hand-drawn atlas registry & pivot-aligned drawing helper for WP-R20-1
## P0 world mechanisms (A-001..A-012):
##   - A-001..A-003: Six-biome CaveLift cab, overhead pulley sheave + counterweight, transit lantern
##   - A-004..A-009: Six-chapter PogoBell aerial downslash bounce bells (3-state idle/strike/settle)
##   - A-010..A-012: PhysicalShortcutGate portcullis, drop bridge, and legacy side ratchet arch
##
## Every cell, content rect, pivot, and label mirrors `art_requests/missing_art_v1/manifest.json`.
## Loading is cached (both hits and misses) with safe LFS-pointer detection so isolated sandboxes
## without hydrated PNGs gracefully degrade to the original procedural draw passes with zero errors.

const ASSET_IDS: PackedStringArray = [
	"A-001", "A-002", "A-003",
	"A-004", "A-005", "A-006", "A-007", "A-008", "A-009",
	"A-010", "A-011", "A-012",
]

const BIOME_ORDER: PackedStringArray = [
	"moss_cavern",
	"rain_foundry",
	"salt_archive",
	"string_greenhouse",
	"obsidian_pilgrim",
	"silent_crown",
]

const POGO_KIND_TO_ASSET := {
	"bell_clapper": "A-004",
	"valve_lantern": "A-005",
	"archive_censer": "A-006",
	"thorn_bud": "A-007",
	"ember_brazier": "A-008",
	"crown_chime": "A-009",
}

const SPECS := {
	"A-001": {
		"path": "res://assets/sprites/world/mechanisms/cave_lift_cab_biomes.png",
		"size": Vector2i(1536, 256),
		"grid": Vector2i(6, 1),
		"cell": Vector2(256.0, 256.0),
		"pivot": Vector2(128.0, 235.0),
		"labels": ["moss_cavern", "rain_foundry", "salt_archive", "string_greenhouse", "obsidian_pilgrim", "silent_crown"],
		"content": [
			Rect2(46.0, 22.0, 165.0, 213.0),
			Rect2(302.0, 22.0, 165.0, 213.0),
			Rect2(559.0, 22.0, 163.0, 213.0),
			Rect2(813.0, 21.0, 166.0, 214.0),
			Rect2(1070.0, 21.0, 165.0, 214.0),
			Rect2(1326.0, 21.0, 165.0, 214.0),
		],
	},
	"A-002": {
		"path": "res://assets/sprites/world/mechanisms/cave_lift_pulley_counterweight.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2(256.0, 256.0),
		"pivot": Vector2(128.0, 128.0),
		"labels": ["sheave", "counterweight"],
		"content": [
			Rect2(40.0, 21.0, 176.0, 214.0),
			Rect2(325.0, 21.0, 119.0, 214.0),
		],
	},
	"A-003": {
		"path": "res://assets/sprites/world/mechanisms/cave_lift_lantern.png",
		"size": Vector2i(256, 128),
		"grid": Vector2i(2, 1),
		"cell": Vector2(128.0, 128.0),
		"pivot": Vector2(64.0, 11.0),
		"labels": ["unlit", "lit"],
		"content": [
			Rect2(40.0, 11.0, 49.0, 106.0),
			Rect2(168.0, 11.0, 49.0, 106.0),
		],
	},
	"A-004": {
		"path": "res://assets/sprites/world/pogo/pogo_ch01_bell_clapper.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"cell": Vector2(128.0, 192.0),
		"pivot": Vector2(64.0, 16.0),
		"labels": ["idle", "strike", "settle"],
		"content": [
			Rect2(33.0, 16.0, 62.0, 121.0),
			Rect2(166.0, 16.0, 79.0, 118.0),
			Rect2(291.0, 16.0, 70.0, 120.0),
		],
	},
	"A-005": {
		"path": "res://assets/sprites/world/pogo/pogo_ch02_valve_lantern.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"cell": Vector2(128.0, 192.0),
		"pivot": Vector2(64.0, 16.0),
		"labels": ["idle", "strike", "settle"],
		"content": [
			Rect2(28.0, 16.0, 73.0, 160.0),
			Rect2(156.0, 16.0, 88.0, 160.0),
			Rect2(284.0, 16.0, 73.0, 160.0),
		],
	},
	"A-006": {
		"path": "res://assets/sprites/world/pogo/pogo_ch03_archive_censer.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"cell": Vector2(128.0, 192.0),
		"pivot": Vector2(64.0, 16.0),
		"labels": ["idle", "strike", "settle"],
		"content": [
			Rect2(27.0, 16.0, 68.0, 154.0),
			Rect2(139.0, 16.0, 106.0, 146.0),
			Rect2(278.0, 16.0, 74.0, 154.0),
		],
	},
	"A-007": {
		"path": "res://assets/sprites/world/pogo/pogo_ch04_thorn_bud.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"cell": Vector2(128.0, 192.0),
		"pivot": Vector2(64.0, 16.0),
		"labels": ["idle", "strike", "settle"],
		"content": [
			Rect2(36.0, 16.0, 56.0, 141.0),
			Rect2(139.0, 16.0, 106.0, 144.0),
			Rect2(292.0, 16.0, 56.0, 141.0),
		],
	},
	"A-008": {
		"path": "res://assets/sprites/world/pogo/pogo_ch05_ember_brazier.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"cell": Vector2(128.0, 192.0),
		"pivot": Vector2(64.0, 16.0),
		"labels": ["idle", "strike", "settle"],
		"content": [
			Rect2(22.0, 16.0, 84.0, 160.0),
			Rect2(149.0, 16.0, 86.0, 160.0),
			Rect2(278.0, 16.0, 85.0, 160.0),
		],
	},
	"A-009": {
		"path": "res://assets/sprites/world/pogo/pogo_ch06_crown_chime.png",
		"size": Vector2i(384, 192),
		"grid": Vector2i(3, 1),
		"cell": Vector2(128.0, 192.0),
		"pivot": Vector2(64.0, 16.0),
		"labels": ["idle", "strike", "settle"],
		"content": [
			Rect2(38.0, 16.0, 53.0, 137.0),
			Rect2(139.0, 16.0, 100.0, 133.0),
			Rect2(293.0, 16.0, 54.0, 136.0),
		],
	},
	"A-010": {
		"path": "res://assets/sprites/world/mechanisms/shortcut_portcullis.png",
		"size": Vector2i(256, 384),
		"grid": Vector2i(2, 1),
		"cell": Vector2(128.0, 384.0),
		"pivot": Vector2(64.0, 353.0),
		"labels": ["closed", "raised"],
		"content": [
			Rect2(19.0, 31.0, 90.0, 322.0),
			Rect2(147.0, 31.0, 91.0, 322.0),
		],
	},
	"A-011": {
		"path": "res://assets/sprites/world/mechanisms/shortcut_drop_bridge.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2(256.0, 256.0),
		"pivot": Vector2(91.0, 202.0),
		"labels": ["raised", "lowered"],
		"content": [
			Rect2(21.0, 33.0, 135.0, 202.0),
			Rect2(277.0, 33.0, 214.0, 202.0),
		],
	},
	"A-012": {
		"path": "res://assets/sprites/world/mechanisms/shortcut_ratchet_arch.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2(128.0, 256.0),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["locked", "released"],
		"content": [
			Rect2(11.0, 75.0, 106.0, 160.0),
			Rect2(139.0, 75.0, 106.0, 160.0),
		],
	},
}

const PNG_MAGIC_BYTES := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

static var _texture_cache: Dictionary = {}
static var _load_attempts: Dictionary = {}
static var _fallback_forced: bool = false
static var _exit_hooked: bool = false


static func _ensure_exit_cleanup_hook() -> void:
	if _exit_hooked:
		return
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null and not tree.root.tree_exiting.is_connected(clear_caches):
			tree.root.tree_exiting.connect(clear_caches, CONNECT_ONE_SHOT)
			_exit_hooked = true


static func clear_caches() -> void:
	_texture_cache.clear()
	_load_attempts.clear()
	_exit_hooked = false


static func set_fallback_forced(value: bool) -> void:
	_fallback_forced = value


static func is_fallback_forced() -> bool:
	return _fallback_forced


static func load_attempt_count(path: String) -> int:
	return int(_load_attempts.get(path, 0))


static func spec_for(asset_id: String) -> Dictionary:
	return SPECS.get(asset_id, {})


static func canonical_biome(theme_value: String) -> String:
	var low := theme_value.to_lower()
	if low.contains("rain") or low.contains("foundry") or low.contains("ch02"):
		return "rain_foundry"
	if low.contains("salt") or low.contains("archive") or low.contains("ch03"):
		return "salt_archive"
	if low.contains("greenhouse") or low.contains("string") or low.contains("ch04"):
		return "string_greenhouse"
	if low.contains("obsidian") or low.contains("pilgrim") or low.contains("ch05"):
		return "obsidian_pilgrim"
	if low.contains("crown") or low.contains("ch06"):
		return "silent_crown"
	return "moss_cavern"


static func biome_index(theme_value: String) -> int:
	var idx := BIOME_ORDER.find(canonical_biome(theme_value))
	return idx if idx >= 0 else 0


static func pogo_asset_id(kind: String) -> String:
	return String(POGO_KIND_TO_ASSET.get(kind, "A-004"))


static func _imported_ctex_exists(path: String) -> bool:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(import_path) != OK:
		return false
	var ctex := String(cfg.get_value("remap", "path", ""))
	return not ctex.is_empty() and FileAccess.file_exists(ctex)


static func _file_has_png_header(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var header := f.get_buffer(8)
	f.close()
	if header.size() != 8:
		return false
	for i in range(8):
		if int(header[i]) != int(PNG_MAGIC_BYTES[i]):
			return false
	return true


static func texture(path: String) -> Texture2D:
	if _fallback_forced or path.is_empty():
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	_ensure_exit_cleanup_hook()
	_load_attempts[path] = int(_load_attempts.get(path, 0)) + 1

	var result: Texture2D = null
	var has_ctex := _imported_ctex_exists(path)
	var has_png := _file_has_png_header(path)
	if ResourceLoader.exists(path) and (has_ctex or has_png or not FileAccess.file_exists(path)):
		result = ResourceLoader.load(path, "Texture2D") as Texture2D
	if result == null and has_png:
		var raw := Image.load_from_file(path)
		if raw != null and raw.get_width() > 0 and raw.get_height() > 0:
			result = ImageTexture.create_from_image(raw)
	if result != null and (result.get_width() <= 0 or result.get_height() <= 0):
		result = null
	_texture_cache[path] = result
	return result


static func asset_texture(asset_id: String) -> Texture2D:
	var spec := spec_for(asset_id)
	if spec.is_empty():
		return null
	return texture(String(spec.get("path", "")))


static func cell_src_rect(spec: Dictionary, index: int) -> Rect2:
	var content: Array = spec.get("content", [])
	if content.is_empty():
		return Rect2()
	var clamped := clampi(index, 0, content.size() - 1)
	return content[clamped] as Rect2


static func cell_origin(spec: Dictionary, index: int) -> Vector2:
	var grid: Vector2i = spec.get("grid", Vector2i(1, 1))
	var cell: Vector2 = spec.get("cell", Vector2(256.0, 256.0))
	var cols := maxi(1, grid.x)
	var col := index % cols
	var row := int(index / cols)
	return Vector2(float(col) * cell.x, float(row) * cell.y)


static func dest_rect_at_pivot(spec: Dictionary, index: int, anchor: Vector2, scale_vec: Vector2 = Vector2.ONE) -> Rect2:
	var src := cell_src_rect(spec, index)
	var pivot: Vector2 = spec.get("pivot", Vector2.ZERO)
	var sheet_pivot := cell_origin(spec, index) + pivot
	var rel_tl := src.position - sheet_pivot
	return Rect2(
		anchor + Vector2(rel_tl.x * scale_vec.x, rel_tl.y * scale_vec.y),
		Vector2(src.size.x * scale_vec.x, src.size.y * scale_vec.y)
	)


static func draw_slice(
	canvas: CanvasItem,
	asset_id: String,
	index: int,
	anchor: Vector2,
	scale_vec: Vector2 = Vector2.ONE,
	modulate: Color = Color.WHITE
) -> bool:
	if canvas == null:
		return false
	var spec := spec_for(asset_id)
	if spec.is_empty():
		return false
	var tex := texture(String(spec.get("path", "")))
	if tex == null:
		return false
	var src := cell_src_rect(spec, index)
	if not src.has_area():
		return false
	var dest := dest_rect_at_pivot(spec, index, anchor, scale_vec)
	canvas.draw_texture_rect_region(tex, dest, src, modulate, false, true)
	return true


static func draw_subregion(
	canvas: CanvasItem,
	asset_id: String,
	src: Rect2,
	dest: Rect2,
	modulate: Color = Color.WHITE
) -> bool:
	if canvas == null or not src.has_area() or not dest.has_area():
		return false
	var spec := spec_for(asset_id)
	if spec.is_empty():
		return false
	var tex := texture(String(spec.get("path", "")))
	if tex == null:
		return false
	canvas.draw_texture_rect_region(tex, dest, src, modulate, false, true)
	return true
