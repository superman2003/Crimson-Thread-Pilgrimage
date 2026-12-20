extends Button
## Native Button interaction with a chamfered copper outline, threaded focus,
## and post-ready armed forged-metal tactile UI micro-acoustics.
const RELIQUARY_ART := preload("res://scripts/ui_reliquary_art.gd")
const COPPER := Color("a88a62")
const THREAD := Color("c85450")
const GOLD_FILIGREE := Color("c7a46b")
const SILVER_MIST := Color("c3cfd6")
const BONE_GLINT := Color("ead8b7")
const OBSIDIAN_WELL := Color("0d171b")

var _automatic_tooltip := ""
var _reveal_pending := false
var _audio_armed := false
var _ready_frame := -1
var _visible_since_frame := -1
var _was_visible_in_tree := false

func _ready() -> void:
	_ready_frame = Engine.get_process_frames()
	_was_visible_in_tree = is_visible_in_tree()
	_visible_since_frame = _ready_frame if _was_visible_in_tree else -1
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_entered.connect(_request_focus_reveal)
	focus_entered.connect(_on_tactile_focus_entered)
	focus_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	resized.connect(queue_redraw)
	theme_changed.connect(queue_redraw)
	# Ellipsized labels retain their complete wording for mouse and keyboard.
	resized.connect(_refresh_overflow_hint)
	minimum_size_changed.connect(_refresh_overflow_hint)
	_refresh_overflow_hint()
	call_deferred("_arm_tactile_audio")

func _arm_tactile_audio() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_was_visible_in_tree = is_visible_in_tree()
	if _was_visible_in_tree and _visible_since_frame < 0:
		_visible_since_frame = Engine.get_process_frames()
	_audio_armed = true

func _active_audio_director() -> AudioDirector:
	var director := AudioDirector.instance
	if director == null or not is_instance_valid(director) or not director.is_inside_tree() or director.is_queued_for_deletion():
		return null
	return director

func _can_emit_tactile_cue(require_settled_visibility: bool) -> bool:
	if not _audio_armed or disabled or bool(get_meta("ui_audio_muted", false)):
		return false
	if not is_inside_tree() or not is_visible_in_tree() or is_queued_for_deletion():
		return false
	var tree := get_tree()
	if tree == null or tree.root == null or tree.root.is_queued_for_deletion():
		return false
	var frame := Engine.get_process_frames()
	if frame <= _ready_frame:
		return false
	if require_settled_visibility and (_visible_since_frame < 0 or frame <= _visible_since_frame):
		return false
	return true

func _on_tactile_focus_entered() -> void:
	if not _can_emit_tactile_cue(true):
		return
	var vp := get_viewport()
	if vp == null or vp.gui_get_focus_owner() != self:
		return
	var director := _active_audio_director()
	if director != null:
		director.play_ui_cue("focus")

func _pressed() -> void:
	if not _can_emit_tactile_cue(false):
		return
	var director := _active_audio_director()
	if director == null:
		return
	var cue_kind := String(get_meta("ui_cue_kind", ""))
	if cue_kind.is_empty():
		cue_kind = "medallion" if bool(get_meta("hud_medallion", false)) else "press"
	director.play_ui_cue(cue_kind)

func _request_focus_reveal() -> void:
	if _reveal_pending:return
	_reveal_pending=true
	call_deferred("_reveal_focus")

func _reveal_focus() -> void:
	_reveal_pending=false
	if not is_inside_tree() or not is_visible_in_tree() or is_queued_for_deletion() or not has_focus():return
	var ancestor:=get_parent()
	while ancestor!=null:
		if ancestor is ScrollContainer:
			# Respect nested scroll ownership, including controls in grid cells.
			ancestor.ensure_control_visible(self)
		if ancestor is Window:break
		ancestor=ancestor.get_parent()

func _refresh_overflow_hint() -> void:
	if not is_inside_tree():return
	if not tooltip_text.is_empty() and tooltip_text!=_automatic_tooltip:return
	var font:=get_theme_font("font")
	var font_size:=get_theme_font_size("font_size")
	var box:=get_theme_stylebox("normal")
	if font==null:return
	var pad:=box.get_minimum_size().x if box!=null else 0.0
	var available:=maxf(0.0,size.x-pad)
	var displayed:=atr(text)
	var width:=font.get_string_size(displayed,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	if width>available and not displayed.is_empty():
		_automatic_tooltip=text
		tooltip_text=_automatic_tooltip
	else:
		tooltip_text=""
		_automatic_tooltip=""

func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_overflow_hint()
		queue_redraw()
	elif what==NOTIFICATION_VISIBILITY_CHANGED:
		var now_visible := is_inside_tree() and is_visible_in_tree()
		if now_visible and not _was_visible_in_tree:
			_visible_since_frame = Engine.get_process_frames()
		elif not now_visible:
			_visible_since_frame = -1
		_was_visible_in_tree = now_visible
	elif what==NOTIFICATION_EXIT_TREE:
		_audio_armed = false
		_was_visible_in_tree = false
		_visible_since_frame = -1

func _draw_hud_medallion(active: bool) -> void:
	var slot := int(get_meta("medallion_slot", 0))
	var mid_y := size.y * 0.5
	var mc := Vector2(9.5, mid_y)
	var line_y := size.y - 2.0
	var rim := GOLD_FILIGREE if active else Color(COPPER, 0.72)
	var glyph := BONE_GLINT if active else Color(SILVER_MIST, 0.86)
	if active:
		var bands := 10
		var span_w := maxf(8.0, size.x - 4.0)
		for i in bands:
			var u := (float(i) + 0.5) / float(bands)
			var w := sin(u * PI)
			draw_rect(Rect2(2.0 + float(i) * (span_w / float(bands)), 2.0, span_w / float(bands) + 1.0, size.y - 4.0), Color(OBSIDIAN_WELL, 0.42 * w * w))
	# Delicate dark-gold lozenge cradle hairline (replaces heavy grey engineering rectangle).
	draw_line(Vector2(16.5, line_y), Vector2(size.x - 5.0, line_y), Color(THREAD if active else COPPER, 0.78 if active else 0.34), 0.9 if active else 0.65)
	if active:
		var lc := Vector2((16.5 + size.x - 5.0) * 0.5, line_y)
		draw_polyline(PackedVector2Array([lc + Vector2(0, -2.2), lc + Vector2(2.2, 0), lc + Vector2(0, 2.2), lc - Vector2(2.2, 0), lc + Vector2(0, -2.2)]), GOLD_FILIGREE, 0.8)
	# 12px forged diamond micro-medallion on the left.
	var r := 5.8
	var diamond_fill := PackedVector2Array([mc + Vector2(0, -r), mc + Vector2(r, 0), mc + Vector2(0, r), mc + Vector2(-r, 0)])
	draw_colored_polygon(diamond_fill, Color(OBSIDIAN_WELL, 0.84))
	var diamond_rim := PackedVector2Array([mc + Vector2(0, -r), mc + Vector2(r, 0), mc + Vector2(0, r), mc + Vector2(-r, 0), mc + Vector2(0, -r)])
	draw_polyline(diamond_rim, rim, 1.0 if active else 0.8)
	if slot == 0:
		# Build: bone-needle & seal ring.
		draw_arc(mc, 2.3, 0.0, TAU, 14, Color(THREAD if active else COPPER, 0.85), 0.8)
		draw_line(mc + Vector2(-3.1, 3.1), mc + Vector2(3.1, -3.1), glyph, 1.0)
	elif slot == 1:
		# Pack: reliquary clasp & buckle pin.
		draw_arc(mc + Vector2(0.0, 0.5), 2.7, PI, TAU, 12, glyph, 0.85)
		draw_rect(Rect2(mc - Vector2(2.6, 0.2), Vector2(5.2, 3.0)), glyph, false, 0.8)
		draw_circle(mc + Vector2(0.0, 1.2), 0.85, THREAD if active else GOLD_FILIGREE)
	elif slot == 2:
		# Map: four-point compass star.
		draw_line(mc - Vector2(3.4, 0.0), mc + Vector2(3.4, 0.0), glyph, 0.85)
		draw_line(mc - Vector2(0.0, 3.4), mc + Vector2(0.0, 3.4), glyph, 0.85)
		draw_circle(mc, 1.15, THREAD if active else GOLD_FILIGREE)
	else:
		# Settings: sanctuary tuning bell.
		draw_arc(mc - Vector2(0.0, 0.6), 2.3, PI, TAU, 12, glyph, 0.9)
		draw_line(mc + Vector2(-2.3, -0.6), mc + Vector2(-2.9, 2.0), glyph, 0.85)
		draw_line(mc + Vector2(2.3, -0.6), mc + Vector2(2.9, 2.0), glyph, 0.85)
		draw_line(mc + Vector2(-3.1, 2.0), mc + Vector2(3.1, 2.0), glyph, 0.85)
		draw_circle(mc + Vector2(0.0, 3.1), 0.85, GOLD_FILIGREE)

func _draw() -> void:
	var normal_box := get_theme_stylebox("normal")
	var normal := normal_box as StyleBoxFlat
	var selected := normal != null and (normal.border_width_left >= 2 or normal.border_width_bottom >= 2)
	var active := not disabled and (is_hovered() or has_focus() or selected)
	if bool(get_meta("hud_medallion", false)):
		_draw_hud_medallion(active)
		return
	var tint := THREAD if active else Color(COPPER, 0.55 if not disabled else 0.18)
	if bool(get_meta("inscription_tab", false)):
		var y := size.y - 3.0
		draw_line(Vector2(10.0, y), Vector2(size.x - 10.0, y), tint, 0.65)
		if active:
			var c := Vector2(size.x * 0.5, y)
			draw_polyline(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 0), c + Vector2(0, 4), c - Vector2(3, 0), c + Vector2(0, -4)]), tint, 0.75)
		return
	var button_sheet: Texture2D = RELIQUARY_ART.button_9patch_sheet()
	if button_sheet != null:
		var has_tex_bg := normal_box is StyleBoxTexture
		var draw_mode := get_draw_mode()
		var state_key := "disabled" if disabled else ("pressed" if draw_mode == BaseButton.DRAW_PRESSED else ("focus" if active else "normal"))
		if active or not has_tex_bg:
			var dst_x := minf(10.0, size.x * 0.22)
			var dst_y := minf(7.0, size.y * 0.26)
			var bezel_alpha := 0.96 if active else (0.72 if disabled else 0.86)
			RELIQUARY_ART.draw_nine_patch(
				self,
				button_sheet,
				RELIQUARY_ART.BUTTON_9PATCH_RECTS[state_key] as Rect2,
				Rect2(Vector2.ZERO, size),
				22.0, 16.0, 22.0, 16.0,
				dst_x, dst_y, dst_x, dst_y,
				Color(1.0, 1.0, 1.0, bezel_alpha),
				0.0
			)
		if active:
			var cut := minf(9.0, size.y * 0.21)
			draw_line(Vector2(cut + 8.0, size.y - 4.0), Vector2(size.x - cut - 8.0, size.y - 4.0), Color(THREAD, 0.24), 0.7)
			var c := Vector2(3.0, size.y * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(0, 6)]), Color("0a181a"))
			draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(0, 6), c + Vector2(-4, 0)]), THREAD, 1.0)
			draw_line(Vector2(size.x - 17.0, 5.0), Vector2(size.x - 7.0, 21.0), BONE_GLINT, 1.0)
			draw_line(Vector2(size.x - 17.0, 5.0), Vector2(size.x - 14.0, 14.0), COPPER, 1.0)
		return
	var cut := minf(9.0, size.y * 0.21)
	var edge := PackedVector2Array([Vector2(cut, 1), Vector2(size.x - cut, 1), Vector2(size.x - 1, cut), Vector2(size.x - 1, size.y - cut), Vector2(size.x - cut, size.y - 1), Vector2(cut, size.y - 1), Vector2(1, size.y - cut), Vector2(1, cut), Vector2(cut, 1)])
	draw_polyline(edge, tint, 0.7)
	if active:
		draw_line(Vector2(cut + 8.0, size.y - 4.0), Vector2(size.x - cut - 8.0, size.y - 4.0), Color(THREAD, 0.18), 0.7)
		var c := Vector2(3.0, size.y * 0.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(0, 6)]), Color("0a181a"))
		draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(0, 6), c + Vector2(-4, 0)]), THREAD, 1.0)
		# A needle in the margin leaves the label and native focus navigation clear.
		draw_line(Vector2(size.x - 17.0, 5.0), Vector2(size.x - 7.0, 21.0), BONE_GLINT, 1.0)
		draw_line(Vector2(size.x - 17.0, 5.0), Vector2(size.x - 14.0, 14.0), COPPER, 1.0)
