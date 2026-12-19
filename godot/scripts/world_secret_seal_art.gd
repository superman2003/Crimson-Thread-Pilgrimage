extends RefCounted
## WP-R20-3: Cached hand-drawn sprite sheet loader and exact manifest slice lookup
## for the 23 P0 world secret, ability-seal, and ending-gate atlases (A-026..A-048).
## Automatically detects unhydrated Git LFS pointers or missing files without
## emitting Godot load errors, returning empty slices so callers safely fall back
## to procedural rendering. Auto-releases cached textures on SceneTree exit.

const PNG_MAGIC := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]

const SECRET_WALL_SPECS := {
	"moss_stone": {
		"id": "A-026",
		"chapter": "ch01",
		"path": "res://assets/sprites/world/secrets/breakable_wall_ch01_moss.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["intact", "cracked", "broken", "cleared"],
		"content": [
			Rect2(23.0, 21.0, 83.0, 214.0),
			Rect2(149.0, 21.0, 87.0, 214.0),
			Rect2(276.0, 21.0, 88.0, 214.0),
			Rect2(404.0, 21.0, 88.0, 214.0),
		],
	},
	"rusted_iron": {
		"id": "A-027",
		"chapter": "ch02",
		"path": "res://assets/sprites/world/secrets/breakable_wall_ch02_foundry.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["intact", "cracked", "broken", "cleared"],
		"content": [
			Rect2(11.0, 58.0, 106.0, 177.0),
			Rect2(139.0, 58.0, 106.0, 177.0),
			Rect2(267.0, 58.0, 106.0, 177.0),
			Rect2(395.0, 57.0, 106.0, 178.0),
		],
	},
	"bookshelf_seam": {
		"id": "A-028",
		"chapter": "ch03",
		"path": "res://assets/sprites/world/secrets/breakable_wall_ch03_archive.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["intact", "cracked", "broken", "cleared"],
		"content": [
			Rect2(12.0, 40.0, 105.0, 195.0),
			Rect2(140.0, 40.0, 105.0, 195.0),
			Rect2(268.0, 40.0, 105.0, 195.0),
			Rect2(395.0, 40.0, 106.0, 195.0),
		],
	},
	"gnarled_bark": {
		"id": "A-029",
		"chapter": "ch04",
		"path": "res://assets/sprites/world/secrets/breakable_wall_ch04_greenhouse.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["intact", "cracked", "broken", "cleared"],
		"content": [
			Rect2(11.0, 50.0, 106.0, 185.0),
			Rect2(139.0, 50.0, 106.0, 185.0),
			Rect2(267.0, 50.0, 106.0, 185.0),
			Rect2(395.0, 51.0, 106.0, 184.0),
		],
	},
	"obsidian_brick": {
		"id": "A-030",
		"chapter": "ch05",
		"path": "res://assets/sprites/world/secrets/breakable_wall_ch05_obsidian.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["intact", "cracked", "broken", "cleared"],
		"content": [
			Rect2(18.0, 21.0, 93.0, 214.0),
			Rect2(146.0, 21.0, 92.0, 214.0),
			Rect2(274.0, 21.0, 92.0, 214.0),
			Rect2(402.0, 21.0, 93.0, 214.0),
		],
	},
	"crown_filigree": {
		"id": "A-031",
		"chapter": "ch06",
		"path": "res://assets/sprites/world/secrets/breakable_wall_ch06_crown.png",
		"size": Vector2i(512, 256),
		"grid": Vector2i(4, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["intact", "cracked", "broken", "cleared"],
		"content": [
			Rect2(11.0, 32.0, 106.0, 203.0),
			Rect2(139.0, 32.0, 106.0, 203.0),
			Rect2(267.0, 32.0, 106.0, 203.0),
			Rect2(395.0, 32.0, 106.0, 203.0),
		],
	},
}

const CLUE_SEAM_SPECS := {
	"moss": {
		"id": "A-032",
		"chapter": "ch01",
		"path": "res://assets/sprites/world/secrets/clue_seam_ch01_moss.png",
		"size": Vector2i(128, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"content": [Rect2(38.0, 21.0, 52.0, 214.0)],
	},
	"steam": {
		"id": "A-033",
		"chapter": "ch02",
		"path": "res://assets/sprites/world/secrets/clue_seam_ch02_foundry.png",
		"size": Vector2i(128, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"content": [Rect2(48.0, 21.0, 32.0, 214.0)],
	},
	"paper": {
		"id": "A-034",
		"chapter": "ch03",
		"path": "res://assets/sprites/world/secrets/clue_seam_ch03_archive.png",
		"size": Vector2i(128, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"content": [Rect2(25.0, 21.0, 79.0, 214.0)],
	},
	"root": {
		"id": "A-035",
		"chapter": "ch04",
		"path": "res://assets/sprites/world/secrets/clue_seam_ch04_greenhouse.png",
		"size": Vector2i(128, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"content": [Rect2(34.0, 21.0, 60.0, 214.0)],
	},
	"ash": {
		"id": "A-036",
		"chapter": "ch05",
		"path": "res://assets/sprites/world/secrets/clue_seam_ch05_obsidian.png",
		"size": Vector2i(128, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"content": [Rect2(38.0, 21.0, 52.0, 214.0)],
	},
	"thread": {
		"id": "A-037",
		"chapter": "ch06",
		"path": "res://assets/sprites/world/secrets/clue_seam_ch06_crown.png",
		"size": Vector2i(128, 256),
		"grid": Vector2i(1, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 128.0),
		"content": [Rect2(29.0, 21.0, 71.0, 214.0)],
	},
}

const ABILITY_SEAL_SPECS := {
	"thread_dash": {
		"id": "A-038",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_thread_dash.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 73.0, 106.0, 162.0),
			Rect2(139.0, 73.0, 106.0, 162.0),
		],
	},
	"silk_wall_grip": {
		"id": "A-039",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_silk_wall_grip.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 23.0, 106.0, 212.0),
			Rect2(139.0, 23.0, 106.0, 212.0),
		],
	},
	"echo_hook": {
		"id": "A-040",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_echo_hook.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 55.0, 106.0, 180.0),
			Rect2(139.0, 55.0, 106.0, 180.0),
		],
	},
	"double_thread_jump": {
		"id": "A-041",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_double_jump.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(13.0, 21.0, 103.0, 214.0),
			Rect2(141.0, 21.0, 103.0, 214.0),
		],
	},
	"bell_guard": {
		"id": "A-042",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_bell_guard.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 73.0, 106.0, 162.0),
			Rect2(139.0, 73.0, 106.0, 162.0),
		],
	},
	"thorn_downstrike": {
		"id": "A-043",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_thorn_downstrike.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 77.0, 106.0, 158.0),
			Rect2(139.0, 77.0, 106.0, 158.0),
		],
	},
	"lantern_phase": {
		"id": "A-044",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_lantern_phase.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 88.0, 106.0, 147.0),
			Rect2(139.0, 88.0, 106.0, 147.0),
		],
	},
	"crown_resonance": {
		"id": "A-045",
		"path": "res://assets/sprites/world/ability_seals/seal_gate_crown_resonance.png",
		"size": Vector2i(256, 256),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(128, 256),
		"pivot": Vector2(64.0, 235.0),
		"labels": ["sealed", "unlocked"],
		"content": [
			Rect2(11.0, 50.0, 106.0, 185.0),
			Rect2(139.0, 50.0, 106.0, 185.0),
		],
	},
}

const ENDING_GATE_SPECS := {
	"ending_a": {
		"id": "A-046",
		"path": "res://assets/sprites/world/endings/ending_gate_resound_bells.png",
		"size": Vector2i(512, 384),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(256, 384),
		"pivot": Vector2(128.0, 353.0),
		"labels": ["inactive", "ready"],
		"content": [
			Rect2(21.0, 101.0, 214.0, 252.0),
			Rect2(277.0, 101.0, 214.0, 252.0),
		],
	},
	"ending_b": {
		"id": "A-047",
		"path": "res://assets/sprites/world/endings/ending_gate_sever_crown.png",
		"size": Vector2i(512, 384),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(256, 384),
		"pivot": Vector2(128.0, 353.0),
		"labels": ["inactive", "ready"],
		"content": [
			Rect2(21.0, 117.0, 214.0, 236.0),
			Rect2(277.0, 117.0, 214.0, 236.0),
		],
	},
	"ending_c": {
		"id": "A-048",
		"path": "res://assets/sprites/world/endings/ending_gate_rewrite_loom.png",
		"size": Vector2i(512, 384),
		"grid": Vector2i(2, 1),
		"cell": Vector2i(256, 384),
		"pivot": Vector2(128.0, 353.0),
		"labels": ["inactive", "ready"],
		"content": [
			Rect2(21.0, 101.0, 214.0, 252.0),
			Rect2(277.0, 101.0, 214.0, 252.0),
		],
	},
}

static var _textures: Dictionary = {}
static var _unavailable: Dictionary = {}
static var _exit_hooked: bool = false
static var force_fallback: bool = false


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
	_textures.clear()
	_unavailable.clear()
	_exit_hooked = false


static func set_force_fallback(enabled: bool) -> void:
	force_fallback = enabled


static func _is_valid_png_file(path: String) -> bool:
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


static func load_texture(path: String) -> Texture2D:
	if force_fallback or path.is_empty():
		return null
	if _textures.has(path):
		var cached: Variant = _textures[path]
		if cached is Texture2D and is_instance_valid(cached):
			return cached as Texture2D
		_textures.erase(path)
	if _unavailable.has(path):
		return null
	var tex: Texture2D = null
	var has_source_file := FileAccess.file_exists(path)
	if has_source_file:
		# Guard against unhydrated Git LFS text pointers so isolated contracts
		# without LFS fall back cleanly with zero Godot image-loader errors.
		if not _is_valid_png_file(path):
			_unavailable[path] = true
			return null
		if DirAccess.dir_exists_absolute("res://.godot/imported") and ResourceLoader.exists(path):
			tex = ResourceLoader.load(path, "Texture2D") as Texture2D
		if tex == null:
			var img := Image.new()
			if img.load(ProjectSettings.globalize_path(path)) == OK and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		# Exported PCK path where only imported .ctex remaps are bundled.
		tex = ResourceLoader.load(path, "Texture2D") as Texture2D
	if tex != null and tex.get_width() > 0 and tex.get_height() > 0:
		_ensure_exit_cleanup_hook()
		_textures[path] = tex
		return tex
	_unavailable[path] = true
	return null


static func normalize_wall_kind(key: String) -> String:
	if SECRET_WALL_SPECS.has(key):
		return key
	var low := key.to_lower()
	if low.contains("ch02") or low.contains("foundry") or low.contains("iron") or low.contains("rain"):
		return "rusted_iron"
	if low.contains("ch03") or low.contains("archive") or low.contains("book") or low.contains("salt"):
		return "bookshelf_seam"
	if low.contains("ch04") or low.contains("greenhouse") or low.contains("bark") or low.contains("root"):
		return "gnarled_bark"
	if low.contains("ch05") or low.contains("obsidian") or low.contains("pilgrim"):
		return "obsidian_brick"
	if low.contains("ch06") or low.contains("crown") or low.contains("filigree"):
		return "crown_filigree"
	return "moss_stone"


static func normalize_clue_kind(key: String) -> String:
	if CLUE_SEAM_SPECS.has(key):
		return key
	var low := key.to_lower()
	if low.contains("ch02") or low.contains("foundry") or low.contains("steam"):
		return "steam"
	if low.contains("ch03") or low.contains("archive") or low.contains("paper"):
		return "paper"
	if low.contains("ch04") or low.contains("greenhouse") or low.contains("root"):
		return "root"
	if low.contains("ch05") or low.contains("obsidian") or low.contains("ash"):
		return "ash"
	if low.contains("ch06") or low.contains("crown") or low.contains("thread"):
		return "thread"
	return "moss"


static func normalize_ability_id(ability_id: String) -> String:
	if ABILITY_SEAL_SPECS.has(ability_id):
		return ability_id
	if ability_id == "double_jump":
		return "double_thread_jump"
	return ""


static func normalize_ending_id(ending_id: String) -> String:
	if ENDING_GATE_SPECS.has(ending_id):
		return ending_id
	return "ending_c"


static func _build_slice(spec: Dictionary, frame_index: int) -> Dictionary:
	var path := String(spec.get("path", ""))
	var tex := load_texture(path)
	if tex == null:
		return {}
	var content_rects: Array = spec.get("content", [])
	if content_rects.is_empty():
		return {}
	var idx := clampi(frame_index, 0, content_rects.size() - 1)
	var region: Rect2 = content_rects[idx]
	var tex_w := float(tex.get_width())
	var tex_h := float(tex.get_height())
	if region.position.x < 0.0 or region.position.y < 0.0 or region.end.x > tex_w + 0.5 or region.end.y > tex_h + 0.5:
		return {}
	var labels: Array = spec.get("labels", [])
	var label := String(labels[idx]) if idx < labels.size() else ""
	var cell: Vector2i = spec.get("cell", Vector2i(int(region.size.x), int(region.size.y)))
	var pivot: Vector2 = spec.get("pivot", Vector2(float(cell.x) * 0.5, float(cell.y) * 0.5))
	return {
		"id": String(spec.get("id", "")),
		"path": path,
		"texture": tex,
		"region": region,
		"cell": cell,
		"pivot": pivot,
		"frame": idx,
		"label": label,
	}


static func secret_wall_slice(material_kind: String, stage: int) -> Dictionary:
	var norm := normalize_wall_kind(material_kind)
	var spec: Dictionary = SECRET_WALL_SPECS.get(norm, {})
	if spec.is_empty():
		return {}
	return _build_slice(spec, clampi(stage, 0, 3))


static func clue_seam_slice(kind: String) -> Dictionary:
	var norm := normalize_clue_kind(kind)
	var spec: Dictionary = CLUE_SEAM_SPECS.get(norm, {})
	if spec.is_empty():
		return {}
	return _build_slice(spec, 0)


static func ability_seal_slice(ability_id: String, unlocked: bool) -> Dictionary:
	var norm := normalize_ability_id(ability_id)
	if norm.is_empty():
		return {}
	var spec: Dictionary = ABILITY_SEAL_SPECS.get(norm, {})
	if spec.is_empty():
		return {}
	return _build_slice(spec, 1 if unlocked else 0)


static func ending_gate_slice(ending_id: String, ready: bool) -> Dictionary:
	var norm := normalize_ending_id(ending_id)
	var spec: Dictionary = ENDING_GATE_SPECS.get(norm, {})
	if spec.is_empty():
		return {}
	return _build_slice(spec, 1 if ready else 0)


static func has_secret_wall_art(material_kind: String) -> bool:
	return not secret_wall_slice(material_kind, 0).is_empty()


static func has_clue_seam_art(kind: String) -> bool:
	return not clue_seam_slice(kind).is_empty()


static func has_ability_seal_art(ability_id: String) -> bool:
	return not ability_seal_slice(ability_id, false).is_empty()


static func has_ending_gate_art(ending_id: String) -> bool:
	return not ending_gate_slice(ending_id, false).is_empty()


static func all_asset_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for key in ["moss_stone", "rusted_iron", "bookshelf_seam", "gnarled_bark", "obsidian_brick", "crown_filigree"]:
		var item: Dictionary = SECRET_WALL_SPECS[key].duplicate(true)
		item["category"] = "secret_wall"
		item["key"] = key
		specs.append(item)
	for key in ["moss", "steam", "paper", "root", "ash", "thread"]:
		var item: Dictionary = CLUE_SEAM_SPECS[key].duplicate(true)
		item["category"] = "clue_seam"
		item["key"] = key
		specs.append(item)
	for key in ["thread_dash", "silk_wall_grip", "echo_hook", "double_thread_jump", "bell_guard", "thorn_downstrike", "lantern_phase", "crown_resonance"]:
		var item: Dictionary = ABILITY_SEAL_SPECS[key].duplicate(true)
		item["category"] = "ability_seal"
		item["key"] = key
		specs.append(item)
	for key in ["ending_a", "ending_b", "ending_c"]:
		var item: Dictionary = ENDING_GATE_SPECS[key].duplicate(true)
		item["category"] = "ending_gate"
		item["key"] = key
		specs.append(item)
	return specs
