extends RefCounted
## Cached loader and exact manifest-aligned slice helper for WP-R20-4 hand-drawn
## world sprite sheets (A-052..A-057 and A-070..A-074):
## - Death silk cocoon & three-tier collectible pedestals (A-052..A-055)
## - Boss seal bell-gate & optional challenge props (A-056..A-057)
## - Wayfinding mounts & 32 emblems sheet (A-070..A-071)
## - Seal training plinth, tool training marionette & physical drops (A-072..A-074)
##
## Safe under isolated/sandboxed runs without hydrated LFS PNGs: verifies PNG
## magic bytes before invoking ResourceLoader/Image so unhydrated LFS pointers
## never emit Godot ERROR logs and callers gracefully fall back to procedural art.

const SHEET_SPECS := {
	"A-052": {
		"path": "res://assets/sprites/world/relics/death_silk_cocoon.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"labels": ["idle_1", "idle_2", "idle_3", "unravel"],
		"content": [
			Rect2(33.0, 59.0, 63.0, 139.0),
			Rect2(158.0, 59.0, 69.0, 139.0),
			Rect2(276.0, 59.0, 88.0, 139.0),
			Rect2(395.0, 59.0, 106.0, 139.0),
		],
	},
	"A-053": {
		"path": "res://assets/sprites/world/relics/pedestal_tier1_ability_loom.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(256, 256),
		"pivot": Vector2(128.0, 235.0),
		"labels": ["loom"],
		"content": [
			Rect2(33.0, 21.0, 190.0, 214.0),
		],
	},
	"A-054": {
		"path": "res://assets/sprites/world/relics/pedestal_tier2_capacity_cage.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["closed", "open"],
		"content": [
			Rect2(29.0, 49.0, 70.0, 186.0),
			Rect2(139.0, 49.0, 106.0, 186.0),
		],
	},
	"A-055": {
		"path": "res://assets/sprites/world/relics/pedestal_tier3_relic_plinth.png",
		"size": Vector2i(128, 192),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 192),
		"pivot": Vector2(64.0, 176.0),
		"labels": ["plinth"],
		"content": [
			Rect2(11.0, 44.0, 106.0, 132.0),
		],
	},
	"A-056": {
		"path": "res://assets/sprites/world/mechanisms/boss_seal_bell_gate.png",
		"size": Vector2i(512, 384),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(256, 384),
		"pivot": Vector2(128.0, 353.0),
		"labels": ["sealed", "open"],
		"content": [
			Rect2(21.0, 137.0, 214.0, 216.0),
			Rect2(277.0, 137.0, 214.0, 216.0),
		],
	},
	"A-057": {
		"path": "res://assets/sprites/world/mechanisms/optional_challenge_props.png",
		"size": Vector2i(512, 128),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 128),
		"pivot": Vector2(64.0, 117.0),
		"labels": ["echo", "hunt", "courier", "trail"],
		"content": [
			Rect2(27.0, 11.0, 75.0, 106.0),
			Rect2(139.0, 25.0, 106.0, 92.0),
			Rect2(286.0, 11.0, 68.0, 106.0),
			Rect2(399.0, 11.0, 98.0, 106.0),
		],
	},
	"A-070": {
		"path": "res://assets/sprites/world/wayfinding/wayfinding_mounts.png",
		"size": Vector2i(512, 128),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 128),
		"pivots": [
			Vector2(64.0, 117.0),
			Vector2(11.0, 64.0),
			Vector2(64.0, 11.0),
			Vector2(64.0, 117.0),
		],
		"labels": ["plinth", "wall", "hanger", "post"],
		"content": [
			Rect2(34.0, 11.0, 60.0, 106.0),
			Rect2(139.0, 11.0, 100.0, 106.0),
			Rect2(293.0, 11.0, 55.0, 106.0),
			Rect2(423.0, 11.0, 51.0, 106.0),
		],
	},
	"A-071": {
		"path": "res://assets/sprites/world/wayfinding/wayfinding_emblems_sheet.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(8, 4),
		"cell": Vector2i(64, 64),
		"pivot": Vector2(32.0, 32.0),
		"labels": [
			"bell", "anvil", "folio", "leaf", "crystal", "crown", "arch", "padlock",
			"arrow_left", "arrow_up", "arrow_right", "arrow_down", "ability_seal", "bonfire", "map", "satchel",
			"speech_bell", "lever", "key", "shrine", "lantern", "loom", "spool", "wax_seal",
			"compass", "boot", "needle", "chain", "gear", "target", "flag", "knot",
		],
		"content": [
			Rect2(7.0, 6.0, 51.0, 52.0),
			Rect2(71.0, 6.0, 50.0, 52.0),
			Rect2(136.0, 6.0, 49.0, 52.0),
			Rect2(200.0, 6.0, 48.0, 52.0),
			Rect2(264.0, 6.0, 49.0, 52.0),
			Rect2(327.0, 6.0, 50.0, 52.0),
			Rect2(394.0, 6.0, 44.0, 52.0),
			Rect2(454.0, 6.0, 52.0, 52.0),
			Rect2(6.0, 71.0, 52.0, 51.0),
			Rect2(72.0, 70.0, 49.0, 52.0),
			Rect2(134.0, 71.0, 52.0, 51.0),
			Rect2(199.0, 70.0, 50.0, 52.0),
			Rect2(263.0, 70.0, 51.0, 52.0),
			Rect2(326.0, 70.0, 52.0, 52.0),
			Rect2(390.0, 70.0, 52.0, 52.0),
			Rect2(454.0, 71.0, 52.0, 50.0),
			Rect2(6.0, 136.0, 52.0, 49.0),
			Rect2(71.0, 134.0, 50.0, 52.0),
			Rect2(135.0, 134.0, 51.0, 52.0),
			Rect2(199.0, 134.0, 51.0, 52.0),
			Rect2(262.0, 134.0, 52.0, 52.0),
			Rect2(326.0, 134.0, 52.0, 52.0),
			Rect2(391.0, 134.0, 51.0, 52.0),
			Rect2(454.0, 134.0, 52.0, 52.0),
			Rect2(6.0, 198.0, 52.0, 52.0),
			Rect2(71.0, 198.0, 51.0, 52.0),
			Rect2(135.0, 198.0, 51.0, 52.0),
			Rect2(199.0, 198.0, 50.0, 52.0),
			Rect2(263.0, 198.0, 51.0, 52.0),
			Rect2(326.0, 199.0, 52.0, 51.0),
			Rect2(390.0, 200.0, 52.0, 49.0),
			Rect2(455.0, 198.0, 50.0, 52.0),
		],
	},
	"A-072": {
		"path": "res://assets/sprites/world/training/seal_training_plinth.png",
		"size": Vector2i(512, 192),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 192),
		"pivot": Vector2(64.0, 176.0),
		"labels": ["rest", "recoil", "snared", "reweave"],
		"content": [
			Rect2(27.0, 18.0, 73.0, 158.0),
			Rect2(139.0, 19.0, 97.0, 157.0),
			Rect2(292.0, 18.0, 63.0, 158.0),
			Rect2(411.0, 18.0, 72.0, 158.0),
		],
	},
	"A-073": {
		"path": "res://assets/sprites/world/training/tool_training_marionette.png",
		"size": Vector2i(512, 192),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 192),
		"pivot": Vector2(64.0, 176.0),
		"labels": ["rest", "lured", "tripped", "rebound"],
		"content": [
			Rect2(30.0, 28.0, 62.0, 148.0),
			Rect2(152.0, 31.0, 71.0, 145.0),
			Rect2(270.0, 31.0, 103.0, 145.0),
			Rect2(414.0, 28.0, 62.0, 148.0),
		],
	},
	"A-074": {
		"path": "res://assets/sprites/world/pickups/physical_drop_pickups.png",
		"size": Vector2i(384, 128),
		"grid": Vector2i(3, 1),
		"cell": Vector2i(128, 128),
		"pivot": Vector2(64.0, 64.0),
		"labels": ["resin", "shell", "chime"],
		"content": [
			Rect2(35.0, 11.0, 58.0, 106.0),
			Rect2(154.0, 11.0, 77.0, 106.0),
			Rect2(267.0, 13.0, 106.0, 102.0),
		],
	},
}

const WAYFINDING_SYMBOL_TO_EMBLEM := {
	"bell": "bell",
	"forge": "anvil",
	"anvil": "anvil",
	"book": "folio",
	"folio": "folio",
	"leaf": "leaf",
	"crystal": "crystal",
	"crown": "crown",
	"passage": "arch",
	"arch": "arch",
	"lock": "padlock",
	"padlock": "padlock",
	"arrow_left": "arrow_left",
	"arrow_up": "arrow_up",
	"arrow_right": "arrow_right",
	"arrow_down": "arrow_down",
	"ability": "ability_seal",
	"ability_seal": "ability_seal",
	"rest": "bonfire",
	"bonfire": "bonfire",
	"save_point": "bonfire",
	"map": "map",
	"shop": "satchel",
	"satchel": "satchel",
	"talk": "speech_bell",
	"speech_bell": "speech_bell",
	"npc": "speech_bell",
	"lever": "lever",
	"key": "key",
	"bell_key": "key",
	"shrine": "shrine",
	"challenge_shrine": "shrine",
	"lantern": "lantern",
	"loom": "loom",
	"workshop": "loom",
	"spool": "spool",
	"build": "spool",
	"wax_seal": "wax_seal",
	"ending_gate": "wax_seal",
	"history": "wax_seal",
	"compass": "compass",
	"atlas": "compass",
	"boot": "boot",
	"hunt_track": "boot",
	"needle": "needle",
	"combat": "needle",
	"chain": "chain",
	"shortcut": "chain",
	"gear": "gear",
	"mechanism": "gear",
	"target": "target",
	"training": "target",
	"flag": "flag",
	"trial": "flag",
	"knot": "knot",
	"death_cache": "knot",
}

const WAYFINDING_MOUNT_TO_INDEX := {
	"stone": 0,
	"plinth": 0,
	"wall": 1,
	"lantern": 2,
	"hanger": 2,
	"post": 3,
}

static var force_fallback := false
static var _texture_cache: Dictionary = {}
static var _missing_cache: Dictionary = {}
static var _cleanup_hooked := false


static func _ensure_exit_cleanup() -> void:
	if _cleanup_hooked:
		return
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null and is_instance_valid(tree.root):
			_cleanup_hooked = true
			tree.root.tree_exiting.connect(clear_cache, CONNECT_ONE_SHOT)


static func clear_cache() -> void:
	_texture_cache.clear()
	_missing_cache.clear()
	_cleanup_hooked = false


static func sheet_keys() -> PackedStringArray:
	return PackedStringArray([
		"A-052", "A-053", "A-054", "A-055", "A-056", "A-057",
		"A-070", "A-071", "A-072", "A-073", "A-074",
	])


static func sheet_spec(key: String) -> Dictionary:
	return SHEET_SPECS.get(key, {})


static func sheet_path(key: String) -> String:
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	return String(spec.get("path", ""))


static func slice_count(key: String) -> int:
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	if spec.is_empty():
		return 0
	var grid: Vector2i = spec.get("grid", Vector2i.ONE)
	return maxi(0, grid.x * grid.y)


static func label_index(key: String, label: String, fallback_index: int = 0) -> int:
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	if spec.is_empty():
		return fallback_index
	var labels: Array = spec.get("labels", [])
	var idx := labels.find(label)
	if idx >= 0:
		return idx
	return clampi(fallback_index, 0, maxi(0, slice_count(key) - 1))


static func cell_rect(key: String, index: int) -> Rect2:
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	if spec.is_empty():
		return Rect2()
	var grid: Vector2i = spec.get("grid", Vector2i.ONE)
	var cell: Vector2i = spec.get("cell", Vector2i.ZERO)
	var total := maxi(1, grid.x * grid.y)
	var clamped := clampi(index, 0, total - 1)
	var col := clamped % maxi(1, grid.x)
	var row := clamped / maxi(1, grid.x)
	return Rect2(float(col * cell.x), float(row * cell.y), float(cell.x), float(cell.y))


static func content_rect(key: String, index: int) -> Rect2:
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	if spec.is_empty():
		return Rect2()
	var contents: Array = spec.get("content", [])
	if index >= 0 and index < contents.size() and contents[index] is Rect2:
		return contents[index] as Rect2
	return cell_rect(key, index)


static func pivot_for(key: String, index: int = 0) -> Vector2:
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	if spec.is_empty():
		return Vector2.ZERO
	if spec.has("pivots"):
		var pivots: Array = spec.get("pivots", [])
		if index >= 0 and index < pivots.size() and pivots[index] is Vector2:
			return pivots[index] as Vector2
	if spec.has("pivot") and spec.get("pivot") is Vector2:
		return spec.get("pivot") as Vector2
	var cell: Vector2i = spec.get("cell", Vector2i.ZERO)
	return Vector2(float(cell.x) * 0.5, float(cell.y) * 0.5)


static func mount_index_for(mount_name: String) -> int:
	return int(WAYFINDING_MOUNT_TO_INDEX.get(mount_name.to_lower(), 1))


static func emblem_index_for(symbol_kind: String) -> int:
	var canonical := String(WAYFINDING_SYMBOL_TO_EMBLEM.get(symbol_kind.to_lower(), "arch"))
	return label_index("A-071", canonical, 6)


static func direction_emblem_index(dir: Vector2) -> int:
	if absf(dir.x) >= absf(dir.y):
		return label_index("A-071", "arrow_left" if dir.x < 0.0 else "arrow_right", 10)
	return label_index("A-071", "arrow_up" if dir.y < 0.0 else "arrow_down", 11)


static func _has_valid_png_header(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	if file.get_length() < 24:
		return false
	var sig := file.get_buffer(8)
	return sig.size() == 8 and sig[0] == 0x89 and sig[1] == 0x50 and sig[2] == 0x4E and sig[3] == 0x47


static func texture_for(key: String) -> Texture2D:
	if force_fallback:
		return null
	if _texture_cache.has(key):
		var cached: Variant = _texture_cache[key]
		if cached is Texture2D:
			return cached as Texture2D
	if _missing_cache.has(key):
		return null
	var spec: Dictionary = SHEET_SPECS.get(key, {})
	if spec.is_empty():
		_missing_cache[key] = true
		return null
	var path := String(spec.get("path", ""))
	if path.is_empty():
		_missing_cache[key] = true
		return null

	var has_raw := FileAccess.file_exists(path)
	if has_raw and not _has_valid_png_header(path):
		# Unhydrated Git LFS pointer on disk — never pass to ResourceLoader so zero
		# Godot ERROR lines are logged in isolated/sandboxed runs.
		_missing_cache[key] = true
		return null

	var tex: Texture2D = null
	if ResourceLoader.exists(path, "Texture2D"):
		tex = ResourceLoader.load(path, "Texture2D") as Texture2D
	if tex == null and has_raw:
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)

	if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
		_missing_cache[key] = true
		return null

	_texture_cache[key] = tex
	_ensure_exit_cleanup()
	return tex


static func has_sheet(key: String) -> bool:
	return texture_for(key) != null


static func draw_slice(
	canvas: CanvasItem,
	key: String,
	index: int,
	dst_rect: Rect2,
	modulate: Color = Color.WHITE,
	use_content: bool = true
) -> bool:
	if canvas == null or not is_instance_valid(canvas):
		return false
	var tex := texture_for(key)
	if tex == null:
		return false
	var src := content_rect(key, index) if use_content else cell_rect(key, index)
	if src.size.x <= 0.0 or src.size.y <= 0.0:
		return false
	canvas.draw_texture_rect_region(tex, dst_rect, src, modulate)
	return true


static func draw_anchored(
	canvas: CanvasItem,
	key: String,
	index: int,
	anchor: Vector2,
	scale_vec: Vector2 = Vector2.ONE,
	modulate: Color = Color.WHITE,
	use_content: bool = true
) -> bool:
	if canvas == null or not is_instance_valid(canvas):
		return false
	var tex := texture_for(key)
	if tex == null:
		return false
	var cell := cell_rect(key, index)
	var src := content_rect(key, index) if use_content else cell
	if src.size.x <= 0.0 or src.size.y <= 0.0:
		return false
	var sheet_pivot := cell.position + pivot_for(key, index)
	var rel_tl := src.position - sheet_pivot
	var sx := absf(scale_vec.x)
	var sy := absf(scale_vec.y)
	if sx <= 0.0001 or sy <= 0.0001:
		return false
	var w := src.size.x * sx
	var h := src.size.y * sy
	if scale_vec.x < 0.0:
		# Godot 4 draw_texture_rect_region with negative width flips H inside [dst_x, dst_x + w].
		var dst_x := anchor.x - (rel_tl.x + src.size.x) * sx
		var dst_y := anchor.y + rel_tl.y * sy
		canvas.draw_texture_rect_region(tex, Rect2(dst_x, dst_y, -w, h), src, modulate)
	else:
		var dst_x := anchor.x + rel_tl.x * sx
		var dst_y := anchor.y + rel_tl.y * sy
		canvas.draw_texture_rect_region(tex, Rect2(dst_x, dst_y, w, h), src, modulate)
	return true


static func draw_centered(
	canvas: CanvasItem,
	key: String,
	index: int,
	center: Vector2,
	size_vec: Vector2,
	modulate: Color = Color.WHITE,
	use_content: bool = true,
	flip_h: bool = false
) -> bool:
	if canvas == null or not is_instance_valid(canvas):
		return false
	var tex := texture_for(key)
	if tex == null:
		return false
	var src := content_rect(key, index) if use_content else cell_rect(key, index)
	if src.size.x <= 0.0 or src.size.y <= 0.0:
		return false
	if flip_h:
		var dst := Rect2(center.x - size_vec.x * 0.5, center.y - size_vec.y * 0.5, -size_vec.x, size_vec.y)
		canvas.draw_texture_rect_region(tex, dst, src, modulate)
	else:
		var dst := Rect2(center - size_vec * 0.5, size_vec)
		canvas.draw_texture_rect_region(tex, dst, src, modulate)
	return true
