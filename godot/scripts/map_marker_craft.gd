extends RefCounted
## Forged brass-and-bone cartography medallions, pulsing silk-cocoon remnant
## beacon, and engraved sanctuary/artisan/cartographer/gate/pin micro-glyphs.
## Rendered via a single persistent MOUSE_FILTER_IGNORE Control overlay on
## SurveyMapView so open stationary maps allocate 0 new child nodes.

const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const SURFACE := preload("res://scripts/survey_map_surface.gd")
const JOURNAL := preload("res://scripts/pilgrimage_cartography.gd")
const PINS := preload("res://scripts/map_player_pins.gd")
const SURVEY := preload("res://scripts/cartography_runtime.gd")
const ATLAS := preload("res://scripts/world_atlas.gd")
const COORD := preload("res://scripts/world_coordinates.gd")
const CARTOGRAPHY_ART_PATH := "res://scripts/ui_cartography_art.gd"

const OVERLAY_NAME := "MapMarkerCraftOverlay"
const CARTOGRAPHER_SELLERS_PATH := "res://data/cartography_sellers.json"
const BUILD_CATALOG_PATH := "res://data/build_catalog.json"

## Named cartography palette constants (zero inline literal UI colors).
const INK_SHADOW := Color(0.03, 0.05, 0.06, 0.54)
const DIAL_INK := Color("121d1f")
const BRASS_DARK := Color("4f3a23")
const BRASS_MID := Color("c69d5c")
const BRASS_BRIGHT := Color("f3dfb2")
const HALO_GOLD := Color("f0cf88")
const BONE_IVORY := Color("efe5d0")
const BONE_SHADE := Color("b6a78c")
const SILK_CRIMSON := Color("c83432")
const SILK_BRIGHT := Color("f58b7a")
const COCOON_CORE := Color("6e1f27")
const COCOON_THREAD := Color("d65044")
const REMNANT_GOLD := SURFACE.REMNANT
const SHRINE_BRONZE := Color("cca262")
const SHRINE_DARK := Color("241e18")
const PORTAL_GOLD := Color("dfc086")
const BOSS_CRIMSON := Color("a53a36")
const ARTISAN_COPPER := Color("c97b4c")
const ARTISAN_STEEL := Color("d7ddd8")
const SCROLL_VELLUM := Color("e8d8b7")
const GATE_IRON := Color("332d29")
const GATE_CLOSED := SURFACE.CLOSED
const GATE_OPEN_GOLD := Color("e5c37a")
const HAZARD_CRIMSON := SURFACE.HAZARD
const PIN_BEZEL := Color("251e18")
const PIN_SPECULAR := Color("f7ecd2")

static func classify_npc_marker(npc: Dictionary) -> String:
	return Overlay.classify_npc_marker(npc)


class Overlay extends Control:
	static var _npc_catalog_loaded := false
	static var _artisan_ids: Dictionary = {}
	static var _cartographer_ids: Dictionary = {}
	static var _art_script_present := -1

	static func _art() -> Variant:
		if _art_script_present == -1:
			_art_script_present = 1 if ResourceLoader.exists(CARTOGRAPHY_ART_PATH) else 0
		if _art_script_present == 0:
			return null
		return load(CARTOGRAPHY_ART_PATH)

	static func _ensure_npc_catalog() -> void:
		if _npc_catalog_loaded:
			return
		_npc_catalog_loaded = true
		if FileAccess.file_exists(CARTOGRAPHER_SELLERS_PATH):
			var parsed_sellers: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARTOGRAPHER_SELLERS_PATH))
			if parsed_sellers is Dictionary:
				for entry in parsed_sellers.values():
					if entry is Dictionary:
						var npc_id := String(entry.get("npc_id", ""))
						if not npc_id.is_empty():
							_cartographer_ids[npc_id] = true
		if FileAccess.file_exists(BUILD_CATALOG_PATH):
			var parsed_catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_CATALOG_PATH))
			_collect_artisan_ids(parsed_catalog)

	static func _collect_artisan_ids(value: Variant) -> void:
		if value is Dictionary:
			var artisan: Variant = value.get("artisan", "")
			if artisan is String and not String(artisan).is_empty():
				_artisan_ids[String(artisan)] = true
			for child in value.values():
				if child is Dictionary or child is Array:
					_collect_artisan_ids(child)
		elif value is Array:
			for item in value:
				if item is Dictionary or item is Array:
					_collect_artisan_ids(item)

	static func classify_npc_marker(npc: Dictionary) -> String:
		_ensure_npc_catalog()
		var npc_id := String(npc.get("id", ""))
		var role := String(npc.get("role", ""))
		if _cartographer_ids.has(npc_id) or role == "cartographer":
			return "cartographer"
		if _artisan_ids.has(npc_id) or role in ["threadsmith", "rain_smith", "artisan"]:
			return "artisan"
		return ""

	static func _is_region_owned_readonly(flags: Dictionary, region_id: String) -> bool:
		var journals: Variant = flags.get(JOURNAL.KEY, null)
		if not (journals is Dictionary):
			return false
		var journal: Variant = journals.get(region_id, null)
		return journal is Dictionary and journal.get("owned") is bool and bool(journal.get("owned"))

	static func _is_point_charted_readonly(flags: Dictionary, region_id: String, config: Dictionary, point: Vector2) -> bool:
		if not _is_region_owned_readonly(flags, region_id):
			return false
		var room := PINS.owner(config, point)
		if room.is_empty():
			return false
		return JOURNAL.charted_at(flags, region_id, room, point)

	static func _pin_kind_for_label(marker: Label) -> int:
		if marker.has_theme_color_override("font_color"):
			var col := marker.get_theme_color("font_color")
			for idx in SURFACE.PIN_KINDS.size():
				if col.is_equal_approx(SURFACE.PIN_KINDS[idx]):
					return idx
		var trimmed := marker.text.strip_edges()
		for idx in PINS.SYMBOLS.size():
			if trimmed.begins_with(String(PINS.SYMBOLS[idx])):
				return idx
		return 0

	static func _with_alpha(color: Color, alpha: float) -> Color:
		return Color(color.r, color.g, color.b, clampf(alpha, 0.0, 1.0))
	var elapsed := 0.0
	var redraw_clock := 0.0
	var active_redraw_count := 0
	var draw_calls := 0
	var selected_pin_id := 0
	var reduced_flash_enabled := false
	var last_compass_art_drawn := false
	var last_cocoon_art_drawn := false
	var last_badge_art_count := 0
	var last_pin_art_count := 0

	var compass_marker: Dictionary = {}
	var remnant_marker: Dictionary = {}
	var shrine_markers: Array[Dictionary] = []
	var npc_markers: Array[Dictionary] = []
	var gate_markers: Array[Dictionary] = []
	var pin_markers: Array[Dictionary] = []

	var _host_ref: WeakRef
	var _bound_content_ref: WeakRef
	var _dirty := true
	var _post_sync_verify := false
	var _last_motion_enabled := true
	var _last_facing := 1
	var _last_filter_mode := "all"

	func _ready() -> void:
		name = OVERLAY_NAME
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		tooltip_text = ""
		_last_motion_enabled = DECORATIVE_MOTION.enabled

	func _exit_tree() -> void:
		_unbind_content()

	func bind_content(target: Control) -> void:
		var current: Variant = _bound_content_ref.get_ref() if _bound_content_ref != null else null
		if current == target:
			return
		_unbind_content()
		if not is_instance_valid(target):
			return
		_bound_content_ref = weakref(target)
		if not target.child_entered_tree.is_connected(_on_content_mutated):
			target.child_entered_tree.connect(_on_content_mutated)
		if not target.child_exiting_tree.is_connected(_on_content_mutated):
			target.child_exiting_tree.connect(_on_content_mutated)
		_dirty = true

	func _unbind_content() -> void:
		if _bound_content_ref == null:
			return
		var current: Variant = _bound_content_ref.get_ref()
		_bound_content_ref = null
		if not is_instance_valid(current):
			return
		var ctrl := current as Control
		if ctrl == null:
			return
		if ctrl.child_entered_tree.is_connected(_on_content_mutated):
			ctrl.child_entered_tree.disconnect(_on_content_mutated)
		if ctrl.child_exiting_tree.is_connected(_on_content_mutated):
			ctrl.child_exiting_tree.disconnect(_on_content_mutated)

	func _on_content_mutated(_child: Node) -> void:
		_dirty = true
		_post_sync_verify = true
		queue_redraw()

	func set_host(level: Node) -> void:
		if is_instance_valid(level):
			_host_ref = weakref(level)

	func _resolve_host() -> Node:
		if _host_ref != null:
			var candidate: Variant = _host_ref.get_ref()
			if is_instance_valid(candidate) and not (candidate as Node).is_queued_for_deletion():
				return candidate as Node
		return null

	func has_animated_markers() -> bool:
		return not compass_marker.is_empty() or not remnant_marker.is_empty()

	func _host_blocks_motion() -> bool:
		var host := _resolve_host()
		if host == null:
			return false
		if bool(host.get("world_loading")):
			return true
		if bool(host.get("chapter_transitioning")):
			return true
		return false

	func freeze_motion() -> void:
		redraw_clock = 0.0

	func _read_host_preferences(host: Node) -> void:
		var next_reduced := false
		var next_pin := 0
		if host != null:
			var ui_shell: Variant = host.get("ui_shell")
			if is_instance_valid(ui_shell) and ui_shell.has_method("get_accessibility"):
				next_reduced = (not bool(ui_shell.get_accessibility("flash_enabled", true))) or bool(ui_shell.get_accessibility("reduced_flash", false))
			var panel_node: Variant = host.get("map_panel")
			if is_instance_valid(panel_node) and panel_node is Node:
				var pin_list := (panel_node as Node).get_node_or_null("PlayerPinToolbar/PinList") as OptionButton
				if pin_list != null:
					var sid := pin_list.get_selected_id()
					if sid > 0:
						next_pin = sid
		if next_reduced != reduced_flash_enabled or next_pin != selected_pin_id:
			reduced_flash_enabled = next_reduced
			selected_pin_id = next_pin
			queue_redraw()

	func step_motion(delta: float) -> bool:
		var view := get_parent()
		if is_instance_valid(view):
			var content_node: Variant = view.get("content")
			if content_node is Control:
				bind_content(content_node as Control)
		var host := _resolve_host()
		if host != null:
			_read_host_preferences(host)
			var next_filter := String(host.get_meta("map_marker_filter", "all"))
			if next_filter != _last_filter_mode:
				_last_filter_mode = next_filter
				_dirty = true
			var player_node: Variant = host.get("player")
			if is_instance_valid(player_node):
				var fval: Variant = player_node.get("facing")
				var next_facing := -1 if (fval is int or fval is float) and int(fval) < 0 else 1
				if next_facing != _last_facing:
					_last_facing = next_facing
					if not compass_marker.is_empty():
						compass_marker["facing"] = next_facing
						queue_redraw()
		if _dirty:
			sync_from_view(host, true)
		var motion_enabled := DECORATIVE_MOTION.enabled
		if motion_enabled != _last_motion_enabled:
			_last_motion_enabled = motion_enabled
			redraw_clock = 0.0
			if not motion_enabled and has_animated_markers() and is_visible_in_tree():
				queue_redraw()
			return false
		if not motion_enabled or not is_finite(delta) or delta <= 0.0:
			redraw_clock = 0.0
			return false
		if not is_visible_in_tree() or not can_process() or not has_animated_markers() or _host_blocks_motion():
			redraw_clock = 0.0
			return false
		var advance := minf(delta, 0.1)
		elapsed += advance
		redraw_clock += advance
		if redraw_clock < DECORATIVE_MOTION.FRAME_SECONDS:
			return false
		redraw_clock = fmod(redraw_clock, DECORATIVE_MOTION.FRAME_SECONDS)
		active_redraw_count += 1
		queue_redraw()
		return true

	func sync_from_view(level_hint: Node = null, request_redraw: bool = true) -> void:
		if is_instance_valid(level_hint):
			_host_ref = weakref(level_hint)
		_dirty = false
		compass_marker = {}
		remnant_marker = {}
		shrine_markers.clear()
		npc_markers.clear()
		gate_markers.clear()
		pin_markers.clear()

		var view := get_parent()
		if not is_instance_valid(view):
			return
		var content_variant: Variant = view.get("content")
		if not (content_variant is Control) or not is_instance_valid(content_variant):
			return
		var content_node := content_variant as Control
		bind_content(content_node)

		var host := _resolve_host()
		_read_host_preferences(host)
		_last_filter_mode = String(host.get_meta("map_marker_filter", "all")) if host != null else "all"
		var facing := 1
		if host != null:
			var player_node: Variant = host.get("player")
			if is_instance_valid(player_node):
				var fval: Variant = player_node.get("facing")
				if (fval is int or fval is float) and int(fval) < 0:
					facing = -1
		_last_facing = facing

		var pin_visibility_by_id: Dictionary = {}
		var pin_labels: Array[Label] = []

		for child in content_node.get_children():
			if not is_instance_valid(child) or child.is_queued_for_deletion():
				continue
			if not (child is Label):
				continue
			var label := child as Label
			var child_name := String(label.name)

			if child_name.begins_with("PlayerMapPin_"):
				var pid := int(label.get_meta("pin_id", 0))
				if pid > 0:
					pin_visibility_by_id[pid] = label.visible
				pin_labels.append(label)
				continue

			if not label.visible:
				continue

			if child_name == "SurveyPlayerMarker" or child_name == "WorldSurveyPlayer":
				var anchor := label.position + Vector2(6.0, 9.0)
				if anchor.is_finite():
					compass_marker = {
						"anchor": anchor,
						"facing": facing,
						"world_view": child_name == "WorldSurveyPlayer",
					}
			elif child_name == "DeathRecoveryMarker":
				var raw_anchor: Variant = label.get_meta("death_cache_anchor", label.position + Vector2(10.0, 14.0))
				var anchor: Vector2 = raw_anchor if raw_anchor is Vector2 and raw_anchor.is_finite() else (label.position + Vector2(10.0, 14.0))
				remnant_marker = {
					"anchor": anchor,
					"currency": int(label.get_meta("death_cache_currency", 0)),
				}
			elif child_name.begins_with("SurveyPin_"):
				var anchor := label.position + Vector2(6.0, 9.0)
				var glyph := label.text.strip_edges()
				var kind := "shrine" if glyph == "◎" else ("portal" if glyph == "◇" else "boss_gate")
				shrine_markers.append({"kind": kind, "anchor": anchor, "id": child_name})
			elif child_name.begins_with("WorldRouteState_"):
				if label.text.strip_edges() == "◇":
					shrine_markers.append({"kind": "portal", "anchor": label.position + Vector2(6.0, 9.0), "id": child_name})
			elif child_name.begins_with("SurveyGate_") or child_name.begins_with("WorldGate_"):
				var offset := Vector2(7.0, 10.0) if child_name.begins_with("Survey") else Vector2(6.0, 9.0)
				var is_open := label.text.strip_edges() == "▢"
				gate_markers.append({
					"kind": "gate_open" if is_open else "gate_locked",
					"anchor": label.position + offset,
					"id": child_name,
				})
			elif child_name.begins_with("SurveyShortcut_") or child_name.begins_with("WorldShortcut_"):
				var offset := Vector2(7.0, 10.0) if child_name.begins_with("Survey") else Vector2(6.0, 9.0)
				var is_open := label.text.strip_edges() == "⇆"
				gate_markers.append({
					"kind": "shortcut_open" if is_open else "shortcut_closed",
					"anchor": label.position + offset,
					"id": child_name,
				})
			elif child_name.begins_with("SurveyHazard_") or child_name.begins_with("WorldHazard_"):
				var offset := Vector2(7.0, 10.0) if child_name.begins_with("Survey") else Vector2(6.0, 9.0)
				gate_markers.append({
					"kind": "hazard",
					"anchor": label.position + offset,
					"id": child_name,
				})
			elif child_name.begins_with("SurveyArtisan_"):
				npc_markers.append({"kind": "artisan", "anchor": label.position + Vector2(6.0, 9.0), "id": child_name})
			elif child_name.begins_with("SurveyCartographer_"):
				npc_markers.append({"kind": "cartographer", "anchor": label.position + Vector2(6.0, 9.0), "id": child_name})

		for pin_label in pin_labels:
			var shown := pin_label.visible
			if pin_label.has_meta("joined_into"):
				var host_pin_id := int(pin_label.get_meta("joined_into", 0))
				shown = bool(pin_visibility_by_id.get(host_pin_id, false))
			if not shown:
				continue
			var anchor_val: Variant = pin_label.get_meta("map_anchor", pin_label.position + Vector2(8.0, 12.0))
			if not (anchor_val is Vector2) or not (anchor_val as Vector2).is_finite():
				continue
			var kind_idx := _pin_kind_for_label(pin_label)
			pin_markers.append({
				"anchor": anchor_val as Vector2,
				"kind_index": kind_idx,
				"kind": String(PINS.KINDS[kind_idx]),
				"pin_id": int(pin_label.get_meta("pin_id", 0)),
			})

		_append_charted_npc_markers(host, content_node)

		if request_redraw:
			_post_sync_verify = true
			queue_redraw()

	func _append_charted_npc_markers(host: Node, content_node: Control) -> void:
		if host == null or not bool(host.get("world_mode")):
			return
		var filter_mode := String(host.get_meta("map_marker_filter", "all"))
		if filter_mode != "all":
			return
		var flags_variant: Variant = host.get("story_flags")
		if not (flags_variant is Dictionary):
			return
		var flags := flags_variant as Dictionary
		var paper := Rect2(Vector2.ZERO, content_node.size)
		if paper.size.x <= 0.0 or paper.size.y <= 0.0:
			return

		if bool(host.get("world_map_view")):
			if not content_node.has_meta("world_atlas_frame"):
				return
			var layout_variant: Variant = content_node.get_meta("world_atlas_frame")
			if not (layout_variant is Dictionary):
				return
			var layout := layout_variant as Dictionary
			for region_key in ATLAS.configurations.keys():
				var region_id := String(region_key)
				if not _is_region_owned_readonly(flags, region_id):
					continue
				var cfg_variant: Variant = ATLAS.configurations.get(region_id, {})
				if not (cfg_variant is Dictionary):
					continue
				var cfg := cfg_variant as Dictionary
				for npc_variant in cfg.get("npcs", []):
					if not (npc_variant is Dictionary):
						continue
					var npc := npc_variant as Dictionary
					var npc_kind := classify_npc_marker(npc)
					if npc_kind.is_empty():
						continue
					var raw_pos: Variant = npc.get("position", [])
					if not (raw_pos is Array) or (raw_pos as Array).size() < 2:
						continue
					var local_pt := Vector2(float(raw_pos[0]), float(raw_pos[1]))
					if not _is_point_charted_readonly(flags, region_id, cfg, local_pt):
						continue
					var projected := ATLAS.project(COORD.to_world(region_id, local_pt), layout)
					if projected.is_finite() and paper.has_point(projected):
						npc_markers.append({
							"kind": npc_kind,
							"anchor": projected,
							"id": region_id + ":" + String(npc.get("id", "")),
						})
			return

		var cfg_variant: Variant = host.get("config")
		if not (cfg_variant is Dictionary):
			return
		var cfg := cfg_variant as Dictionary
		var region_id := String(cfg.get("id", ""))
		if region_id.is_empty() or not _is_region_owned_readonly(flags, region_id):
			return
		if not host.has_method("_map_world_to_overlay"):
			return
		var bounds := SURVEY.region_bounds(host)
		if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
			return
		for npc_variant in cfg.get("npcs", []):
			if not (npc_variant is Dictionary):
				continue
			var npc := npc_variant as Dictionary
			var npc_kind := classify_npc_marker(npc)
			if npc_kind.is_empty():
				continue
			var raw_pos: Variant = npc.get("position", [])
			if not (raw_pos is Array) or (raw_pos as Array).size() < 2:
				continue
			var local_pt := Vector2(float(raw_pos[0]), float(raw_pos[1]))
			if not _is_point_charted_readonly(flags, region_id, cfg, local_pt):
				continue
			var projected: Vector2 = host._map_world_to_overlay(local_pt, bounds, content_node.size)
			if projected.is_finite() and paper.has_point(projected):
				npc_markers.append({
					"kind": npc_kind,
					"anchor": projected,
					"id": String(npc.get("id", "")),
				})

	func craft_summary() -> Dictionary:
		var shrine_count := 0
		var portal_count := 0
		var boss_gate_count := 0
		for item in shrine_markers:
			var k := String(item.get("kind", ""))
			if k == "shrine":
				shrine_count += 1
			elif k == "portal":
				portal_count += 1
			else:
				boss_gate_count += 1
		var artisan_count := 0
		var cartographer_count := 0
		for item in npc_markers:
			if String(item.get("kind", "")) == "artisan":
				artisan_count += 1
			else:
				cartographer_count += 1
		var gate_count := 0
		var shortcut_count := 0
		var hazard_count := 0
		for item in gate_markers:
			var k := String(item.get("kind", ""))
			if k.begins_with("gate_"):
				gate_count += 1
			elif k.begins_with("shortcut_"):
				shortcut_count += 1
			else:
				hazard_count += 1
		var pin_kinds: Array[String] = []
		for item in pin_markers:
			var pk := String(item.get("kind", ""))
			if not pin_kinds.has(pk):
				pin_kinds.append(pk)
		return {
			"has_compass": not compass_marker.is_empty(),
			"compass_facing": int(compass_marker.get("facing", 0)),
			"compass_anchor": compass_marker.get("anchor", Vector2.ZERO),
			"has_remnant": not remnant_marker.is_empty(),
			"remnant_anchor": remnant_marker.get("anchor", Vector2.ZERO),
			"shrine_count": shrine_count,
			"portal_count": portal_count,
			"boss_gate_count": boss_gate_count,
			"artisan_count": artisan_count,
			"cartographer_count": cartographer_count,
			"gate_count": gate_count,
			"shortcut_count": shortcut_count,
			"hazard_count": hazard_count,
			"pin_count": pin_markers.size(),
			"pin_kinds": pin_kinds,
			"elapsed": elapsed,
			"active_redraw_count": active_redraw_count,
			"draw_calls": draw_calls,
			"motion_enabled": DECORATIVE_MOTION.enabled,
			"selected_pin_id": selected_pin_id,
			"reduced_flash": reduced_flash_enabled,
			"compass_art_drawn": last_compass_art_drawn,
			"cocoon_art_drawn": last_cocoon_art_drawn,
			"badge_art_count": last_badge_art_count,
			"pin_art_count": last_pin_art_count,
		}

	func _draw() -> void:
		draw_calls += 1
		last_compass_art_drawn = false
		last_cocoon_art_drawn = false
		last_badge_art_count = 0
		last_pin_art_count = 0
		var view := get_parent()
		if not is_instance_valid(view):
			return
		var content_variant: Variant = view.get("content")
		if not (content_variant is Control) or not is_instance_valid(content_variant):
			return
		var content_node := content_variant as Control
		if _dirty or _post_sync_verify:
			_post_sync_verify = false
			sync_from_view(null, false)

		var art: Variant = _art()
		var origin := content_node.position
		var zoom_val := maxf(float(view.get("zoom")), 1.0)
		var view_rect := Rect2(Vector2.ZERO, size).grow(36.0)
		var s := clampf(lerpf(1.0, zoom_val, 0.32), 1.0, 1.72)

		for item in gate_markers:
			var pt := origin + (item.anchor as Vector2) * zoom_val
			if view_rect.has_point(pt):
				_draw_gate_medallion(pt, String(item.kind), s, art)

		for item in shrine_markers:
			var pt := origin + (item.anchor as Vector2) * zoom_val
			if view_rect.has_point(pt):
				_draw_sanctuary_medallion(pt, String(item.kind), s, art)

		for item in npc_markers:
			var pt := origin + (item.anchor as Vector2) * zoom_val
			if view_rect.has_point(pt):
				_draw_npc_medallion(pt, String(item.kind), s, art)

		for item in pin_markers:
			var pt := origin + (item.anchor as Vector2) * zoom_val
			if view_rect.has_point(pt):
				var pid := int(item.get("pin_id", 0))
				var is_active := pid > 0 and pid == selected_pin_id
				_draw_player_pin_medallion(pt, int(item.kind_index), s, is_active, art)

		if not remnant_marker.is_empty():
			var pt := origin + (remnant_marker.anchor as Vector2) * zoom_val
			if view_rect.has_point(pt):
				_draw_remnant_cocoon_beacon(pt, s, art)

		if not compass_marker.is_empty():
			var pt := origin + (compass_marker.anchor as Vector2) * zoom_val
			if view_rect.has_point(pt):
				_draw_bell_bone_compass(pt, int(compass_marker.get("facing", 1)), s, art)

	func _draw_bell_bone_compass(center: Vector2, facing: int, s: float, art: Variant = null) -> void:
		var pulse := (0.5 + 0.5 * sin(elapsed * 2.6)) if (DECORATIVE_MOTION.enabled and not reduced_flash_enabled) else 0.35
		var halo_scale := 0.55 if reduced_flash_enabled else 1.0
		var halo_r := (12.8 + pulse * 2.8) * s
		var wash_r := (15.0 + pulse * 3.6) * s
		draw_circle(center, wash_r, _with_alpha(HALO_GOLD, (0.08 + pulse * 0.07) * halo_scale))
		var beacon_sheet: Texture2D = art.compass_cocoon_sheet() if art != null else null
		if beacon_sheet != null:
			draw_arc(center, halo_r, 0.0, TAU, 36, _with_alpha(HALO_GOLD, (0.30 + pulse * 0.24) * halo_scale), 1.1)
			draw_circle(center + Vector2(1.4, 2.0) * s, 10.5 * s, INK_SHADOW)
			var src: Rect2 = art.BEACON_RECTS["compass"]
			var flip_west := facing < 0
			art.draw_centered_slice(self, beacon_sheet, src, center, 30.0 * s, Color.WHITE, flip_west, 0.0)
			last_compass_art_drawn = true
			return
		draw_arc(center, halo_r, 0.0, TAU, 36, _with_alpha(HALO_GOLD, (0.34 + pulse * 0.28) * halo_scale), 1.15, true)
		for tick_idx in 4:
			var ang := float(tick_idx) * PI * 0.5
			var dir_v := Vector2(cos(ang), sin(ang))
			draw_line(center + dir_v * (halo_r - 1.5 * s), center + dir_v * (halo_r + 2.0 * s), _with_alpha(BRASS_BRIGHT, 0.52 + pulse * 0.25), 1.1, true)

		# Ink drop-shadow on map parchment.
		var shadow_c := center + Vector2(1.5, 2.2) * s
		draw_circle(shadow_c, 9.2 * s, INK_SHADOW)

		# Forged brass bezel and deep dial face.
		draw_circle(center, 8.6 * s, BRASS_DARK)
		draw_circle(center, 7.5 * s, BRASS_MID)
		draw_circle(center, 5.9 * s, DIAL_INK)
		draw_arc(center, 7.6 * s, -2.55, -0.55, 16, _with_alpha(BRASS_BRIGHT, 0.85), 1.2, true)
		for deg_idx in 8:
			var deg_ang := float(deg_idx) * PI * 0.25
			var dv := Vector2(cos(deg_ang), sin(deg_ang))
			var inner_r := 4.4 * s if deg_idx % 2 == 0 else 4.9 * s
			draw_line(center + dv * inner_r, center + dv * (5.8 * s), _with_alpha(BRASS_MID, 0.72), 1.0, true)

		# 4-point carved bell-bone cardinal star bezel (lit + shaded facets).
		var star_outer := 11.4 * s
		var star_waist := 2.9 * s
		for point_idx in 4:
			var a := float(point_idx) * PI * 0.5
			var tip := center + Vector2(cos(a), sin(a)) * star_outer
			var left_w := center + Vector2(cos(a - PI * 0.25), sin(a - PI * 0.25)) * star_waist
			var right_w := center + Vector2(cos(a + PI * 0.25), sin(a + PI * 0.25)) * star_waist
			draw_colored_polygon(PackedVector2Array([center, tip, left_w]), BONE_IVORY)
			draw_colored_polygon(PackedVector2Array([center, right_w, tip]), BONE_SHADE)
			draw_polyline(PackedVector2Array([left_w, tip, right_w]), BRASS_DARK, 1.0, true)

		# Directional facing needle pointer (East for +1, West for -1).
		var fwd := Vector2(1.0 if facing >= 0 else -1.0, 0.0)
		var perp := Vector2(0.0, 1.0)
		var needle_tip := center + fwd * (14.4 * s)
		var needle_tail := center - fwd * (7.8 * s)
		var needle_l := center + perp * (2.3 * s)
		var needle_r := center - perp * (2.3 * s)
		draw_colored_polygon(PackedVector2Array([needle_tip + Vector2(1.0, 1.4) * s, needle_l + Vector2(1.0, 1.4) * s, needle_tail + Vector2(1.0, 1.4) * s, needle_r + Vector2(1.0, 1.4) * s]), _with_alpha(INK_SHADOW, 0.42))
		draw_colored_polygon(PackedVector2Array([needle_tip, needle_l, center, needle_r]), SILK_CRIMSON)
		draw_colored_polygon(PackedVector2Array([needle_tip, center, needle_r]), SILK_BRIGHT)
		draw_colored_polygon(PackedVector2Array([needle_tail, needle_l, center, needle_r]), BONE_IVORY)
		draw_polyline(PackedVector2Array([needle_tip, needle_l, needle_tail, needle_r, needle_tip]), BRASS_DARK, 1.0, true)

		# Crimson silk center jewel cabochon.
		draw_circle(center, 3.3 * s, BRASS_DARK)
		draw_circle(center, 2.55 * s, SILK_CRIMSON)
		draw_circle(center + Vector2(-0.75, -0.75) * s, 0.9 * s, SILK_BRIGHT)

	func _draw_remnant_cocoon_beacon(center: Vector2, s: float, art: Variant = null) -> void:
		var ripple_scale := 0.58 if reduced_flash_enabled else 1.0
		var beacon_sheet: Texture2D = art.compass_cocoon_sheet() if art != null else null
		if beacon_sheet != null:
			if DECORATIVE_MOTION.enabled and not reduced_flash_enabled:
				for wave in 2:
					var phase := fmod(elapsed * 0.55 + float(wave) * 0.5, 1.0)
					var ripple_r := lerpf(8.5 * s, 21.0 * s, phase)
					var ripple_alpha := (1.0 - phase) * (1.0 - phase) * 0.48 * ripple_scale
					draw_arc(center, ripple_r, 0.0, TAU, 32, _with_alpha(REMNANT_GOLD, ripple_alpha), 1.2)
			else:
				draw_arc(center, 13.5 * s, 0.0, TAU, 32, _with_alpha(REMNANT_GOLD, 0.36 * ripple_scale), 1.15)
			draw_circle(center + Vector2(1.2, 1.8) * s, 8.2 * s, INK_SHADOW)
			var src: Rect2 = art.BEACON_RECTS["cocoon"]
			var breath := (0.5 + 0.5 * sin(elapsed * 2.4)) if (DECORATIVE_MOTION.enabled and not reduced_flash_enabled) else 0.0
			var tint := Color(1.0, 0.96 + 0.04 * breath, 0.92 + 0.08 * breath, 1.0)
			art.draw_centered_slice(self, beacon_sheet, src, center, 28.0 * s, tint, false, 0.0)
			last_cocoon_art_drawn = true
			return
		# Subtle expanding amber-gold locator ripple rings (static when motion disabled).
		if DECORATIVE_MOTION.enabled and not reduced_flash_enabled:
			for wave in 2:
				var phase := fmod(elapsed * 0.55 + float(wave) * 0.5, 1.0)
				var ripple_r := lerpf(7.5 * s, 21.0 * s, phase)
				var ripple_alpha := (1.0 - phase) * (1.0 - phase) * 0.56 * ripple_scale
				draw_arc(center, ripple_r, 0.0, TAU, 32, _with_alpha(REMNANT_GOLD, ripple_alpha), 1.35, true)
		else:
			draw_arc(center, 13.5 * s, 0.0, TAU, 32, _with_alpha(REMNANT_GOLD, 0.42 * ripple_scale), 1.25, true)

		# Twin suspension micro-thread ticks above & below the cocoon.
		var top_end := center + Vector2(0.0, -12.4 * s)
		var bot_end := center + Vector2(0.0, 11.4 * s)
		draw_line(top_end, center + Vector2(0.0, -6.6 * s), _with_alpha(REMNANT_GOLD, 0.85), 1.15, true)
		draw_line(center + Vector2(0.0, 6.6 * s), bot_end, _with_alpha(COCOON_THREAD, 0.80), 1.1, true)
		draw_line(top_end + Vector2(-3.2 * s, 1.4 * s), top_end + Vector2(3.2 * s, 1.4 * s), REMNANT_GOLD, 1.1, true)
		draw_line(bot_end + Vector2(-2.6 * s, -1.2 * s), bot_end + Vector2(2.6 * s, -1.2 * s), COCOON_THREAD, 1.0, true)

		# Ink drop-shadow + woven crimson-gold silk cocoon silhouette.
		var rx := 4.8 * s
		var ry := 7.0 * s
		var shadow_poly := _spindle_polygon(center + Vector2(1.2, 1.8) * s, rx, ry)
		draw_colored_polygon(shadow_poly, INK_SHADOW)

		var cocoon_poly := _spindle_polygon(center, rx, ry)
		draw_colored_polygon(cocoon_poly, COCOON_CORE)
		var closed_rim := cocoon_poly.duplicate()
		closed_rim.append(cocoon_poly[0])
		draw_polyline(closed_rim, REMNANT_GOLD, 1.35, true)

		# Diagonal crisscross crimson & gold silk thread wraps.
		draw_line(center + Vector2(-3.3, -2.5) * s, center + Vector2(3.3, 1.8) * s, REMNANT_GOLD, 1.1, true)
		draw_line(center + Vector2(3.3, -2.5) * s, center + Vector2(-3.3, 1.8) * s, COCOON_THREAD, 1.1, true)
		draw_line(center + Vector2(-2.7, 2.2) * s, center + Vector2(2.6, 4.4) * s, REMNANT_GOLD, 1.0, true)
		draw_line(center + Vector2(2.7, -4.4) * s, center + Vector2(-2.6, -2.2) * s, COCOON_THREAD, 1.0, true)
		# Central radiant silk knot bead.
		draw_circle(center, 2.0 * s, REMNANT_GOLD)
		draw_circle(center + Vector2(-0.5, -0.5) * s, 0.75 * s, PIN_SPECULAR)

	func _draw_sanctuary_medallion(center: Vector2, kind: String, s: float, art: Variant = null) -> void:
		var shadow_c := center + Vector2(1.1, 1.6) * s
		var badge_sheet: Texture2D = art.markers_pins_sheet() if art != null else null
		if badge_sheet != null:
			var slice_key := "shrine" if kind == "shrine" else ("shop" if kind == "portal" else "boss")
			draw_circle(shadow_c, 7.6 * s, INK_SHADOW)
			art.draw_centered_slice(self, badge_sheet, art.MARKER_PIN_RECTS[slice_key], center, 19.5 * s, Color.WHITE)
			last_badge_art_count += 1
			return
		if kind == "shrine":
			# Engraved bronze bell arch micro-medallion.
			draw_circle(shadow_c, 6.8 * s, INK_SHADOW)
			draw_circle(center, 6.6 * s, BRASS_DARK)
			draw_circle(center, 5.7 * s, SHRINE_DARK)
			draw_arc(center, 5.9 * s, 0.0, TAU, 24, SHRINE_BRONZE, 1.15, true)
			# Miniature gothic arch + suspended bronze bell silhouette.
			var arch := PackedVector2Array([
				center + Vector2(-3.4, 3.6) * s,
				center + Vector2(-3.4, -0.8) * s,
				center + Vector2(-1.8, -3.4) * s,
				center + Vector2(0.0, -4.4) * s,
				center + Vector2(1.8, -3.4) * s,
				center + Vector2(3.4, -0.8) * s,
				center + Vector2(3.4, 3.6) * s,
			])
			draw_polyline(arch, _with_alpha(BRASS_BRIGHT, 0.72), 1.0, true)
			var bell := PackedVector2Array([
				center + Vector2(0.0, -3.0) * s,
				center + Vector2(1.7, -1.6) * s,
				center + Vector2(2.6, 2.0) * s,
				center + Vector2(-2.6, 2.0) * s,
				center + Vector2(-1.7, -1.6) * s,
			])
			draw_colored_polygon(bell, SHRINE_BRONZE)
			draw_circle(center + Vector2(0.0, 2.7) * s, 0.95 * s, BRASS_BRIGHT)
		elif kind == "portal":
			# Engraved brass lozenge archway medallion.
			var r := 6.6 * s
			var shadow_d := _diamond_polygon(shadow_c, r)
			draw_colored_polygon(shadow_d, INK_SHADOW)
			var outer := _diamond_polygon(center, r)
			draw_colored_polygon(outer, DIAL_INK)
			var rim := outer.duplicate()
			rim.append(outer[0])
			draw_polyline(rim, PORTAL_GOLD, 1.3, true)
			var inner := _diamond_polygon(center, 3.2 * s)
			var inner_rim := inner.duplicate()
			inner_rim.append(inner[0])
			draw_polyline(inner_rim, BRASS_BRIGHT, 1.0, true)
		else:
			# Boss gate crimson-iron seal medallion.
			draw_circle(shadow_c, 6.6 * s, INK_SHADOW)
			draw_circle(center, 6.4 * s, DIAL_INK)
			draw_arc(center, 6.2 * s, 0.0, TAU, 24, BOSS_CRIMSON, 1.3, true)
			var d := 3.2 * s
			draw_line(center + Vector2(-d, -d), center + Vector2(d, d), SILK_BRIGHT, 1.4, true)
			draw_line(center + Vector2(d, -d), center + Vector2(-d, d), SILK_BRIGHT, 1.4, true)

	func _draw_npc_medallion(center: Vector2, kind: String, s: float, art: Variant = null) -> void:
		var shadow_c := center + Vector2(1.1, 1.6) * s
		var badge_sheet: Texture2D = art.markers_pins_sheet() if art != null else null
		if badge_sheet != null:
			var slice_key := "artisan" if kind == "artisan" else ("shop" if kind == "shop" else "cartographer")
			draw_circle(shadow_c, 7.6 * s, INK_SHADOW)
			art.draw_centered_slice(self, badge_sheet, art.MARKER_PIN_RECTS[slice_key], center, 19.5 * s, Color.WHITE)
			last_badge_art_count += 1
			return
		draw_circle(shadow_c, 6.8 * s, INK_SHADOW)
		if kind == "artisan":
			# Forged copper-and-iron disc with crossed forge-hammer & thread-needle.
			draw_circle(center, 6.6 * s, BRASS_DARK)
			draw_circle(center, 5.7 * s, DIAL_INK)
			draw_arc(center, 5.9 * s, 0.0, TAU, 24, ARTISAN_COPPER, 1.25, true)
			# Crossed hammer handle + anvil/hammer head (top-left to bottom-right).
			draw_line(center + Vector2(-2.9, -2.5) * s, center + Vector2(3.1, 3.3) * s, ARTISAN_COPPER, 1.5, true)
			var head := PackedVector2Array([
				center + Vector2(-4.1, -1.6) * s,
				center + Vector2(-1.6, -4.1) * s,
				center + Vector2(-0.5, -3.0) * s,
				center + Vector2(-3.0, -0.5) * s,
			])
			draw_colored_polygon(head, ARTISAN_STEEL)
			# Crossed fine sewing needle (top-right to bottom-left) + crimson knot.
			draw_line(center + Vector2(3.4, -3.4) * s, center + Vector2(-3.4, 3.4) * s, BONE_IVORY, 1.2, true)
			draw_circle(center + Vector2(2.6, -2.6) * s, 1.0 * s, BRASS_BRIGHT)
			draw_circle(center, 1.15 * s, SILK_CRIMSON)
		else:
			# Cartographer compass-scroll micro-medallion.
			draw_circle(center, 6.6 * s, BRASS_DARK)
			draw_circle(center, 5.7 * s, DIAL_INK)
			draw_arc(center, 5.9 * s, 0.0, TAU, 24, BRASS_MID, 1.2, true)
			# Miniature rolled vellum scroll sheet + brass end rods.
			var scroll_rect := Rect2(center + Vector2(-3.8, -2.6) * s, Vector2(7.6, 5.2) * s)
			draw_rect(scroll_rect, SCROLL_VELLUM, true)
			draw_rect(scroll_rect, BRASS_DARK, false, 1.0)
			draw_line(center + Vector2(-4.2, -3.2) * s, center + Vector2(-4.2, 3.2) * s, BRASS_BRIGHT, 1.35, true)
			draw_line(center + Vector2(4.2, -3.2) * s, center + Vector2(4.2, 3.2) * s, BRASS_BRIGHT, 1.35, true)
			# Tiny 4-point compass rose etched on the scroll.
			draw_line(center + Vector2(0.0, -2.0) * s, center + Vector2(0.0, 2.0) * s, BRASS_DARK, 1.0, true)
			draw_line(center + Vector2(-2.0, 0.0) * s, center + Vector2(2.0, 0.0) * s, BRASS_DARK, 1.0, true)
			draw_circle(center, 0.9 * s, SILK_CRIMSON)

	func _draw_gate_medallion(center: Vector2, kind: String, s: float, art: Variant = null) -> void:
		var shadow_c := center + Vector2(1.0, 1.5) * s
		var badge_sheet: Texture2D = art.markers_pins_sheet() if art != null else null
		if badge_sheet != null:
			var slice_key := "secret"
			var tint := Color.WHITE
			if kind == "gate_locked":
				slice_key = "seal"
			elif kind == "gate_open" or kind == "shortcut_open":
				slice_key = "shortcut"
				tint = Color(1.0, 0.97, 0.88, 1.0)
			elif kind == "shortcut_closed":
				slice_key = "shortcut"
				tint = Color(0.68, 0.62, 0.56, 0.90)
			draw_circle(shadow_c, 7.2 * s, INK_SHADOW)
			art.draw_centered_slice(self, badge_sheet, art.MARKER_PIN_RECTS[slice_key], center, 18.5 * s, tint)
			last_badge_art_count += 1
			return
		if kind == "gate_locked":
			# Forged iron portcullis / lock micro-medallion.
			var half := Vector2(5.6, 5.8) * s
			draw_rect(Rect2(shadow_c - half, half * 2.0), INK_SHADOW, true)
			var plate := Rect2(center - half, half * 2.0)
			draw_rect(plate, GATE_IRON, true)
			draw_rect(plate, BRASS_MID, false, 1.2)
			for bar_x in [-2.6, 0.0, 2.6]:
				draw_line(center + Vector2(bar_x, -4.4) * s, center + Vector2(bar_x, 4.4) * s, ARTISAN_STEEL, 1.15, true)
			draw_line(center + Vector2(-4.4, 0.2) * s, center + Vector2(4.4, 0.2) * s, BRASS_BRIGHT, 1.35, true)
			draw_circle(center + Vector2(0.0, 0.2) * s, 1.3 * s, BRASS_DARK)
			draw_circle(center + Vector2(0.0, 0.2) * s, 0.7 * s, BRASS_BRIGHT)
		elif kind == "gate_open" or kind == "shortcut_open":
			# Open twin-arrows passage medallion.
			draw_circle(shadow_c, 6.2 * s, INK_SHADOW)
			draw_circle(center, 6.0 * s, DIAL_INK)
			draw_arc(center, 5.8 * s, 0.0, TAU, 24, GATE_OPEN_GOLD, 1.15, true)
			# Upper right-pointing arrow & lower left-pointing arrow.
			var y_top := center.y - 1.6 * s
			var y_bot := center.y + 1.6 * s
			draw_line(Vector2(center.x - 3.6 * s, y_top), Vector2(center.x + 3.4 * s, y_top), BRASS_BRIGHT, 1.2, true)
			draw_polyline(PackedVector2Array([
				Vector2(center.x + 1.6 * s, y_top - 1.5 * s),
				Vector2(center.x + 3.6 * s, y_top),
				Vector2(center.x + 1.6 * s, y_top + 1.5 * s),
			]), BRASS_BRIGHT, 1.15, true)
			draw_line(Vector2(center.x + 3.6 * s, y_bot), Vector2(center.x - 3.4 * s, y_bot), GATE_OPEN_GOLD, 1.2, true)
			draw_polyline(PackedVector2Array([
				Vector2(center.x - 1.6 * s, y_bot - 1.5 * s),
				Vector2(center.x - 3.6 * s, y_bot),
				Vector2(center.x - 1.6 * s, y_bot + 1.5 * s),
			]), GATE_OPEN_GOLD, 1.15, true)
		elif kind == "shortcut_closed":
			# Closed barred-latch shortcut medallion.
			draw_circle(shadow_c, 5.8 * s, INK_SHADOW)
			draw_circle(center, 5.6 * s, GATE_IRON)
			draw_arc(center, 5.5 * s, 0.0, TAU, 20, GATE_CLOSED, 1.15, true)
			draw_line(center + Vector2(1.4, -3.4) * s, center + Vector2(1.4, 3.4) * s, GATE_CLOSED, 1.5, true)
			draw_line(center + Vector2(-3.4, 0.0) * s, center + Vector2(1.4, 0.0) * s, BRASS_MID, 1.35, true)
		else:
			# Charted hazard thorn-ward crimson diamond.
			var r := 6.0 * s
			draw_colored_polygon(_diamond_polygon(shadow_c, r), INK_SHADOW)
			var diamond := _diamond_polygon(center, r)
			draw_colored_polygon(diamond, DIAL_INK)
			var rim := diamond.duplicate()
			rim.append(diamond[0])
			draw_polyline(rim, HAZARD_CRIMSON, 1.3, true)
			draw_line(center + Vector2(0.0, -2.8) * s, center + Vector2(0.0, 0.9) * s, SILK_BRIGHT, 1.4, true)
			draw_circle(center + Vector2(0.0, 2.7) * s, 0.85 * s, SILK_BRIGHT)

	func _draw_player_pin_medallion(center: Vector2, kind_index: int, s: float, is_active: bool = false, art: Variant = null) -> void:
		var badge_sheet: Texture2D = art.markers_pins_sheet() if art != null else null
		if badge_sheet != null:
			var pin_key: String = PINS.art_key_for_index(kind_index, is_active)
			var target_h := (23.0 if is_active else 19.5) * s
			var pin_tint := Color(0.92, 0.90, 0.86, 1.0) if (is_active and reduced_flash_enabled) else Color.WHITE
			draw_circle(center + Vector2(1.2, 2.0) * s, (6.8 if is_active else 5.8) * s, INK_SHADOW)
			art.draw_centered_slice(self, badge_sheet, art.MARKER_PIN_RECTS[pin_key], center + Vector2(0.0, -1.5 * s), target_h, pin_tint)
			last_pin_art_count += 1
			return
		var safe_idx := clampi(kind_index, 0, SURFACE.PIN_KINDS.size() - 1)
		var enamel: Color = SURFACE.PIN_KINDS[safe_idx]
		var shadow_c := center + Vector2(1.3, 2.0) * s
		# Drop shadow + forged tack point anchored strictly at authored map_anchor.
		draw_circle(shadow_c, 5.6 * s, INK_SHADOW)
		var tack := PackedVector2Array([
			center + Vector2(-1.6, 3.8) * s,
			center + Vector2(1.6, 3.8) * s,
			center + Vector2(0.0, 7.6) * s,
		])
		draw_colored_polygon(tack, BRASS_DARK)
		draw_line(center + Vector2(0.0, 4.2) * s, center + Vector2(0.0, 7.4) * s, BRASS_BRIGHT, 0.9, true)

		# Embossed metallic/wax pin head bezel.
		draw_circle(center, 5.7 * s, PIN_BEZEL)
		draw_circle(center, 4.7 * s, enamel)
		draw_arc(center, 4.9 * s, 0.0, TAU, 24, BRASS_MID, 1.1, true)
		draw_arc(center, 4.1 * s, -2.5, -0.65, 12, _with_alpha(PIN_SPECULAR, 0.78), 1.1, true)

		# Distinct tiny engraved micro-emblem per PIN_KINDS entry.
		if safe_idx == 0:
			# "goal": 4-point brass star emboss.
			draw_line(center + Vector2(0.0, -2.6) * s, center + Vector2(0.0, 2.6) * s, PIN_SPECULAR, 1.15, true)
			draw_line(center + Vector2(-2.6, 0.0) * s, center + Vector2(2.6, 0.0) * s, PIN_SPECULAR, 1.15, true)
			draw_circle(center, 1.0 * s, BRASS_BRIGHT)
		elif safe_idx == 1:
			# "warning": crimson lacquer vertical exclamation glint.
			draw_line(center + Vector2(0.0, -2.4) * s, center + Vector2(0.0, 0.6) * s, PIN_SPECULAR, 1.35, true)
			draw_circle(center + Vector2(0.0, 2.1) * s, 0.75 * s, PIN_SPECULAR)
		else:
			# "return": slate-steel curved return arc + arrowhead.
			draw_arc(center + Vector2(0.2, 0.2) * s, 2.2 * s, -2.2, 1.2, 12, PIN_SPECULAR, 1.15, true)
			draw_polyline(PackedVector2Array([
				center + Vector2(-2.3, -1.9) * s,
				center + Vector2(-1.1, -1.2) * s,
				center + Vector2(-1.5, -2.7) * s,
			]), PIN_SPECULAR, 1.05, true)

	static func _diamond_polygon(center: Vector2, radius: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -radius),
			center + Vector2(radius, 0.0),
			center + Vector2(0.0, radius),
			center + Vector2(-radius, 0.0),
		])

	static func _spindle_polygon(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
		return PackedVector2Array([
			center + Vector2(0.0, -ry),
			center + Vector2(rx * 0.78, -ry * 0.48),
			center + Vector2(rx, 0.0),
			center + Vector2(rx * 0.78, ry * 0.48),
			center + Vector2(0.0, ry),
			center + Vector2(-rx * 0.78, ry * 0.48),
			center + Vector2(-rx, 0.0),
			center + Vector2(-rx * 0.78, -ry * 0.48),
		])


static func ensure_overlay(view: Control) -> Overlay:
	if not is_instance_valid(view):
		return null
	var existing := view.get_node_or_null(OVERLAY_NAME) as Overlay
	if existing != null:
		existing.size = view.size
		if existing.get_index() != view.get_child_count() - 1:
			view.move_child(existing, view.get_child_count() - 1)
		return existing
	var overlay := Overlay.new()
	overlay.position = Vector2.ZERO
	overlay.size = view.size
	view.add_child(overlay)
	return overlay
