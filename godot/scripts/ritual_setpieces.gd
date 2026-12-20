extends Node2D
## 《绯线巡礼》 ceremonial highlight ritual setpieces controller:
##   A. Bell Shrine repose: gentle 1.08x camera breathing zoom-in (instant smooth 1.0x return
##      on any move/jump/attack/menu input), warm chamber ritual halo, carved bronze bell-glyph
##      filigree, tallow-gold harmonic rings, memory echo threads, rising crimson-silk filament
##      motes, and optional PlayerAcrobaticsRig.set_shrine_repose synergy.
##   B. Weaver-altar obsidian crimson radial silk silhouette awakening (1.35s CanvasLayer
##      bloom on first core pilgrimage ability pickup or Seal repair; non-blocking, early fade
##      on move/jump/close, silent during save/load restore).
##   C. Boss combat calligraphy scroll & vermilion seal stamp (1.4s non-blocking fade on arena
##      lock) + Boss defeat B&W inverted silhouette flash (guarded by flash_enabled), crimson
##      silk beam burst, and persistent zero-collision DefeatedBossHusk with rising soul wisps.

const LEVEL_HOST := preload("res://scripts/level_host.gd")
const DECORATIVE_MOTION := preload("res://scripts/decorative_motion.gd")
const FONT := preload("res://assets/fonts/GlobalTypeface.otf")
const ORIGINAL_ART := preload("res://scripts/hand_drawn_assets.gd")
const TITLE_MENU_ART_PATH := "res://scripts/ui_title_menu_art.gd"
static var _title_menu_art_present := -1

static func _title_menu_art() -> Variant:
	if _title_menu_art_present == -1:
		_title_menu_art_present = 1 if ResourceLoader.exists(TITLE_MENU_ART_PATH, "Script") else 0
	if _title_menu_art_present == 0:
		return null
	return load(TITLE_MENU_ART_PATH)

const CONTROLLER_NAME := "RitualSetpieces"
const OVERLAY_CANVAS_NAME := "RitualOverlayCanvas"
const HUSK_NODE_NAME := "DefeatedBossHusk"
const HUSK_GROUP := "defeated_boss_husk"
const SEEN_ABILITIES_META := &"_ritual_seen_abilities"
const SEEN_SEALS_META := &"_ritual_seen_seals"
const PROGRESS_SEEDED_META := &"_ritual_progress_seeded"

const SHRINE_ZOOM_TARGET := 1.08
const SHRINE_DUST_DURATION := 2.40
const SHRINE_MOTE_COUNT := 20
const WEAVER_DURATION := 1.35
const BOSS_CALLIGRAPHY_DURATION := 1.40
const BOSS_DEFEAT_BEAM_DURATION := 0.78
const BOSS_INVERT_FLASH_DURATION := 0.16

## Top-level UI text colour palette constants (strictly required by tools/test_ui_text_colors.py).
const PAL_IVORY := Color(0.95, 0.90, 0.81, 1.0)
const PAL_GOLD := Color(0.93, 0.77, 0.45, 1.0)
const PAL_CRIMSON := Color(0.90, 0.22, 0.31, 1.0)
const PAL_SEAL_IVORY := Color(0.98, 0.95, 0.89, 1.0)
const PAL_MUTED_GOLD := Color(0.78, 0.67, 0.50, 1.0)
const PAL_INK_SHADOW := Color(0.03, 0.02, 0.03, 0.92)

const CORE_ABILITIES := [
	"thread_dash",
	"silk_wall_grip",
	"echo_hook",
	"double_thread_jump",
	"bell_guard",
	"thorn_downstrike",
	"lantern_phase",
	"crown_resonance",
]

const ABILITY_DEFAULT_NAMES := {
	"thread_dash": "绯线冲刺",
	"silk_wall_grip": "丝壁攀附",
	"echo_hook": "回声钩索",
	"double_thread_jump": "双线跃",
	"bell_guard": "钟壳格挡",
	"thorn_downstrike": "棘线下劈",
	"lantern_phase": "灯影相位",
	"crown_resonance": "王冠共鸣",
}

const SEAL_DEFAULT_NAMES := {
	"crimson": "缝名契印",
	"bell": "司铸契印",
	"salt": "校录契印",
}

const BOSS_CALLIGRAPHY_SUBTITLES := {
	"rust_crown_guardian": "第一巡礼域守门者  ·  静默钟庭",
	"sunken_hammer_smith": "第二巡礼域守门者  ·  沉雨铜渠",
	"saltwhite_contract_judge": "第三巡礼域守门者  ·  盐晶书塔",
	"broken_string_gardener": "第四巡礼域守门者  ·  断弦花穹",
	"silent_pilgrim_commander": "第五巡礼域守门者  ·  黑曜古道",
	"silent_crown_core": "终末巡礼域守门者  ·  无声王座",
}

const INTERRUPT_ACTIONS := [
	"move_left",
	"move_right",
	"jump",
	"dash",
	"attack",
	"skill_1",
	"tool_cast",
	"hook",
	"bell_guard",
	"lantern_phase",
	"crown_resonance",
]


class WeaverAwakeningLayer extends Control:
	var owner_rituals: Node2D = null
	var header_label: Label = null
	var title_label: Label = null
	var subtitle_label: Label = null

	func _init() -> void:
		name = "WeaverAwakeningOverlay"
		position = Vector2.ZERO
		size = Vector2(1280.0, 720.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

		header_label = Label.new()
		header_label.name = "WeaverHeaderLabel"
		header_label.position = Vector2(340.0, 442.0)
		header_label.size = Vector2(600.0, 24.0)
		header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header_label.add_theme_font_override(&"font", FONT)
		header_label.add_theme_font_size_override(&"font_size", 15)
		header_label.add_theme_color_override(&"font_color", PAL_CRIMSON)
		header_label.add_theme_color_override(&"font_shadow_color", PAL_INK_SHADOW)
		add_child(header_label)

		title_label = Label.new()
		title_label.name = "WeaverTitleLabel"
		title_label.position = Vector2(290.0, 468.0)
		title_label.size = Vector2(700.0, 44.0)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_label.add_theme_font_override(&"font", FONT)
		title_label.add_theme_font_size_override(&"font_size", 32)
		title_label.add_theme_color_override(&"font_color", PAL_IVORY)
		title_label.add_theme_color_override(&"font_shadow_color", PAL_INK_SHADOW)
		add_child(title_label)

		subtitle_label = Label.new()
		subtitle_label.name = "WeaverSubtitleLabel"
		subtitle_label.position = Vector2(290.0, 516.0)
		subtitle_label.size = Vector2(700.0, 24.0)
		subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		subtitle_label.add_theme_font_override(&"font", FONT)
		subtitle_label.add_theme_font_size_override(&"font_size", 16)
		subtitle_label.add_theme_color_override(&"font_color", PAL_GOLD)
		subtitle_label.add_theme_color_override(&"font_shadow_color", PAL_INK_SHADOW)
		add_child(subtitle_label)

	func _draw() -> void:
		if is_instance_valid(owner_rituals):
			owner_rituals._draw_weaver_overlay(self)


class BossCalligraphyLayer extends Control:
	var owner_rituals: Node2D = null
	var title_label: Label = null
	var subtitle_label: Label = null
	var seal_label: Label = null
	var last_calligraphy_used_art: bool = false

	func _init() -> void:
		name = "BossCalligraphyScroll"
		position = Vector2(650.0, 456.0)
		size = Vector2(560.0, 112.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		visible = false

		title_label = Label.new()
		title_label.name = "CalligraphyTitleLabel"
		title_label.position = Vector2(28.0, 14.0)
		title_label.size = Vector2(436.0, 48.0)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_label.add_theme_font_override(&"font", FONT)
		title_label.add_theme_font_size_override(&"font_size", 36)
		title_label.add_theme_color_override(&"font_color", PAL_IVORY)
		title_label.add_theme_color_override(&"font_shadow_color", PAL_INK_SHADOW)
		add_child(title_label)

		subtitle_label = Label.new()
		subtitle_label.name = "CalligraphySubtitleLabel"
		subtitle_label.position = Vector2(28.0, 66.0)
		subtitle_label.size = Vector2(436.0, 26.0)
		subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		subtitle_label.add_theme_font_override(&"font", FONT)
		subtitle_label.add_theme_font_size_override(&"font_size", 16)
		subtitle_label.add_theme_color_override(&"font_color", PAL_GOLD)
		subtitle_label.add_theme_color_override(&"font_shadow_color", PAL_INK_SHADOW)
		add_child(subtitle_label)

		seal_label = Label.new()
		seal_label.name = "CalligraphySealStampLabel"
		seal_label.position = Vector2(482.0, 24.0)
		seal_label.size = Vector2(54.0, 54.0)
		seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		seal_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		seal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal_label.add_theme_font_override(&"font", FONT)
		seal_label.add_theme_font_size_override(&"font_size", 14)
		seal_label.add_theme_color_override(&"font_color", PAL_SEAL_IVORY)
		seal_label.text = "守门印"
		add_child(seal_label)

	func _draw() -> void:
		if is_instance_valid(owner_rituals):
			owner_rituals._draw_boss_calligraphy(self)


class BossDefeatFlashLayer extends Control:
	var owner_rituals: Node2D = null

	func _init() -> void:
		name = "BossDefeatImpactOverlay"
		position = Vector2.ZERO
		size = Vector2(1280.0, 720.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _draw() -> void:
		if is_instance_valid(owner_rituals):
			owner_rituals._draw_boss_defeat_overlay(self)


class DefeatedBossHuskNode extends Node2D:
	const WISP_COUNT := 10
	var boss_kind: String = "rust_crown_guardian"
	var boss_name: String = ""
	var husk_texture: Texture2D = null
	var husk_scale: float = 0.72
	var husk_flip_h: bool = false
	var elapsed: float = 0.0
	var settle_progress: float = 0.0
	var _motion := DECORATIVE_MOTION.new()
	var _last_motion_enabled: bool = true
	var _wisp_phase := PackedFloat32Array()
	var _wisp_offset_x := PackedFloat32Array()
	var _wisp_speed := PackedFloat32Array()
	var _wisp_height := PackedFloat32Array()
	var _wisp_radius := PackedFloat32Array()

	func _init() -> void:
		name = HUSK_NODE_NAME
		z_index = -1
		_last_motion_enabled = DECORATIVE_MOTION.enabled
		_wisp_phase.resize(WISP_COUNT)
		_wisp_offset_x.resize(WISP_COUNT)
		_wisp_speed.resize(WISP_COUNT)
		_wisp_height.resize(WISP_COUNT)
		_wisp_radius.resize(WISP_COUNT)

	func configure(snapshot: Dictionary) -> void:
		boss_kind = String(snapshot.get("kind", "rust_crown_guardian"))
		boss_name = String(snapshot.get("boss_name", ""))
		var tex: Variant = snapshot.get("texture", null)
		husk_texture = tex as Texture2D if tex is Texture2D else null
		husk_scale = clampf(float(snapshot.get("visual_scale", 0.72)), 0.25, 2.2)
		husk_flip_h = bool(snapshot.get("flip_h", false))
		var floor_pos: Vector2 = snapshot.get("floor_position", Vector2.ZERO)
		position = floor_pos
		set_meta("boss_kind", boss_kind)
		set_meta("boss_name", boss_name)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("husk|" + boss_kind + "|" + str(int(floor_pos.x)))
		for i in WISP_COUNT:
			_wisp_phase[i] = float(i) / float(WISP_COUNT)
			_wisp_offset_x[i] = rng.randf_range(-52.0, 52.0)
			_wisp_speed[i] = rng.randf_range(0.24, 0.44)
			_wisp_height[i] = rng.randf_range(46.0, 96.0)
			_wisp_radius[i] = rng.randf_range(2.0, 4.2)

	func _ready() -> void:
		add_to_group(HUSK_GROUP)
		queue_redraw()

	func active_wisp_count() -> int:
		return WISP_COUNT

	func _process(delta: float) -> void:
		if not is_finite(delta) or delta <= 0.0 or not is_inside_tree():
			return
		var host := LEVEL_HOST.of(self)
		if is_instance_valid(host) and not bool(host.get("demo_complete")) and bool(host.get("boss_spawned")):
			queue_free()
			return
		var redraw := false
		if settle_progress < 1.0:
			settle_progress = minf(1.0, settle_progress + minf(delta, 0.1) * 4.2)
			redraw = true
		if DECORATIVE_MOTION.enabled != _last_motion_enabled:
			_last_motion_enabled = DECORATIVE_MOTION.enabled
			redraw = true
		if _motion.step(self, delta):
			elapsed = _motion.elapsed
			redraw = true
		if redraw:
			queue_redraw()

	func _draw() -> void:
		var settle := 1.0 - pow(1.0 - clampf(settle_progress, 0.0, 1.0), 3.0)
		var drop_y := (1.0 - settle) * -10.0

		# 1. Grounded arena ash, contact shadow pool & faint tallow-gold chamber ritual halo (z=-1).
		draw_set_transform(Vector2(0.0, -2.0), 0.0, Vector2(1.0, 0.24))
		draw_circle(Vector2.ZERO, 86.0, Color(0.92, 0.72, 0.36, 0.08))
		draw_circle(Vector2.ZERO, 74.0, Color(0.02, 0.02, 0.03, 0.62))
		draw_circle(Vector2.ZERO, 48.0, Color(0.08, 0.04, 0.05, 0.45))
		draw_arc(Vector2.ZERO, 66.0, 0.0, TAU, 36, Color(0.88, 0.66, 0.34, 0.20), 1.3)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 2. Severed crimson silk threads draped across the arena stone around the husk.
		var dir_sign := -1.0 if husk_flip_h else 1.0
		for strand_i in 5:
			var sx := (-56.0 + float(strand_i) * 27.0) * dir_sign
			var arch_h := 12.0 + float(strand_i % 3) * 7.0
			draw_line(
				Vector2(sx * 0.42, -14.0 + drop_y),
				Vector2(sx, -1.0),
				Color(0.68, 0.16, 0.23, 0.56),
				1.6
			)
			draw_arc(
				Vector2(sx * 0.7, -2.0),
				arch_h,
				PI,
				TAU,
				12,
				Color(0.86, 0.24, 0.32, 0.34),
				1.2
			)

		# 2b. Gossamer ascending memory echo threads drifting above the fallen shell.
		var motion_k := 1.0 if DECORATIVE_MOTION.enabled else 0.0
		for echo_i in 3:
			var ex := (-32.0 + float(echo_i) * 32.0) * dir_sign
			var echo_h := 54.0 + float(echo_i % 2) * 18.0
			var pts := PackedVector2Array()
			for seg_i in 6:
				var u := float(seg_i) / 5.0
				var sw := sin(elapsed * 1.6 * motion_k + float(echo_i) * 1.7 + u * 3.8) * (3.5 * u)
				pts.append(Vector2(ex + sw, -18.0 - u * echo_h + drop_y))
			var echo_col := Color(0.92, 0.30, 0.38, 0.30) if echo_i == 1 else Color(0.95, 0.79, 0.46, 0.24)
			draw_polyline(pts, echo_col, 1.15)
			draw_circle(pts[4], 1.6, Color(echo_col.r, echo_col.g, echo_col.b, echo_col.a * 1.6))

		# 3. Fallen weathered boss shell silhouette (uses real frame texture when present + hand-inked husk armor).
		var tilt := 0.19 * dir_sign * settle
		if husk_texture != null:
			var tex_size := husk_texture.get_size()
			if tex_size.x > 0.0 and tex_size.y > 0.0:
				var draw_scale := Vector2((-1.0 if husk_flip_h else 1.0) * husk_scale, husk_scale * 0.86)
				var anchor := Vector2(0.0, -tex_size.y * husk_scale * 0.36 + drop_y + 8.0)
				draw_set_transform(anchor, tilt, draw_scale)
				draw_texture(husk_texture, -tex_size * 0.5, Color(0.36, 0.33, 0.36, 0.94))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Hand-drawn fractured carapace / fallen crown relic shell anchored to floor.
		var shell_ink := Color(0.05, 0.04, 0.06, 0.94)
		var shell_body := Color(0.21, 0.19, 0.22, 0.92)
		var shell_rim := Color(0.52, 0.46, 0.42, 0.78)
		var fissure := Color(0.90, 0.28, 0.32, 0.58)
		if boss_kind == "sunken_hammer_smith":
			shell_body = Color(0.20, 0.23, 0.25, 0.92)
			shell_rim = Color(0.64, 0.48, 0.34, 0.80)
		elif boss_kind == "saltwhite_contract_judge":
			shell_body = Color(0.30, 0.28, 0.27, 0.92)
			shell_rim = Color(0.76, 0.71, 0.60, 0.80)
		elif boss_kind == "broken_string_gardener":
			shell_body = Color(0.18, 0.23, 0.17, 0.92)
			shell_rim = Color(0.60, 0.56, 0.34, 0.80)
		elif boss_kind == "silent_pilgrim_commander":
			shell_body = Color(0.17, 0.15, 0.20, 0.93)
			shell_rim = Color(0.68, 0.46, 0.42, 0.82)
		elif boss_kind == "silent_crown_core":
			shell_body = Color(0.22, 0.24, 0.31, 0.93)
			shell_rim = Color(0.76, 0.78, 0.88, 0.82)

		var carapace := PackedVector2Array([
			Vector2(-48.0, -2.0 + drop_y),
			Vector2(-38.0, -28.0 + drop_y),
			Vector2(-12.0, -42.0 + drop_y),
			Vector2(20.0, -38.0 + drop_y),
			Vector2(44.0, -19.0 + drop_y),
			Vector2(52.0, -2.0 + drop_y),
		])
		draw_colored_polygon(carapace, shell_body)
		draw_polyline(PackedVector2Array([
			carapace[0], carapace[1], carapace[2], carapace[3], carapace[4], carapace[5], carapace[0]
		]), shell_ink, 2.6)
		draw_polyline(PackedVector2Array([carapace[1], carapace[2], carapace[3], carapace[4]]), shell_rim, 1.8)
		# Fractured crown horns & glowing ember fissure lines on the fallen shell.
		draw_line(Vector2(-18.0, -40.0 + drop_y), Vector2(-26.0, -56.0 + drop_y), shell_rim, 3.0)
		draw_line(Vector2(4.0, -40.0 + drop_y), Vector2(10.0, -58.0 + drop_y), shell_rim, 2.8)
		draw_line(Vector2(22.0, -34.0 + drop_y), Vector2(34.0, -47.0 + drop_y), shell_rim, 2.4)
		draw_polyline(PackedVector2Array([
			Vector2(-8.0, -36.0 + drop_y),
			Vector2(-2.0, -22.0 + drop_y),
			Vector2(8.0, -11.0 + drop_y),
		]), fissure, 1.8)

		# 4. Gently rising residual soul-glimmer wisps (袅袅升腾的余魂微光).
		for i in WISP_COUNT:
			var cycle := fposmod(_wisp_phase[i] + elapsed * _wisp_speed[i], 1.0)
			var wy := -14.0 - cycle * _wisp_height[i] + drop_y
			var sway := sin(elapsed * 2.1 * motion_k + float(i) * 1.37) * (6.0 + cycle * 10.0)
			var wx := _wisp_offset_x[i] + sway
			var fade := sin(cycle * PI)
			var r := _wisp_radius[i] * (0.72 + 0.35 * (1.0 - cycle))
			var core_col := Color(0.98, 0.91, 0.74, 0.56 * fade) if (i % 3 != 0) else Color(0.94, 0.36, 0.44, 0.50 * fade)
			var halo_col := Color(core_col.r, core_col.g, core_col.b, core_col.a * 0.34)
			draw_circle(Vector2(wx, wy), r * 2.1, halo_col)
			draw_circle(Vector2(wx, wy), r, core_col)
			if fade > 0.25:
				draw_line(
					Vector2(wx, wy + r),
					Vector2(wx - sway * 0.18, wy + r + 8.0 * fade),
					Color(core_col.r, core_col.g, core_col.b, core_col.a * 0.42),
					1.1
				)


var level_ref: WeakRef = null
var overlay_canvas: CanvasLayer = null
var weaver_layer: WeaverAwakeningLayer = null
var calligraphy_layer: BossCalligraphyLayer = null
var defeat_flash_layer: BossDefeatFlashLayer = null

# Setpiece A state (Bell Shrine repose)
var shrine_repose_active: bool = false
var shrine_zoom_multiplier: float = 1.0
var shrine_repose_count: int = 0
var _base_camera_zoom: Vector2 = Vector2.ZERO
var _camera_zoom_owned: bool = false
var _shrine_world_origin: Vector2 = Vector2.ZERO
var _shrine_player_origin: Vector2 = Vector2.ZERO
var _shrine_dust_timer: float = 0.0
var _shrine_breath_clock: float = 0.0
var _shrine_acrobatics_engaged: bool = false
var _mote_angles := PackedFloat32Array()
var _mote_radii := PackedFloat32Array()
var _mote_speeds := PackedFloat32Array()
var _mote_sizes := PackedFloat32Array()

# Setpiece B state (Weaver Awakening)
var weaver_awakening_active: bool = false
var weaver_dismissing: bool = false
var weaver_trigger_count: int = 0
var last_weaver_id: String = ""
var last_weaver_kind: String = ""
var last_weaver_used_flash: bool = false
var _weaver_elapsed: float = 0.0
var _weaver_dismiss_alpha: float = 1.0
var _weaver_player_origin: Vector2 = Vector2.ZERO
var _weaver_flash_allowed: bool = true

# Setpiece C state (Boss Calligraphy & Boss Defeat Finale)
var boss_calligraphy_active: bool = false
var boss_calligraphy_count: int = 0
var last_calligraphy_boss_name: String = ""
var _calligraphy_elapsed: float = 0.0

var boss_defeat_active: bool = false
var boss_defeat_count: int = 0
var last_defeat_used_inverted_flash: bool = false
var inverted_flash_peak_alpha: float = 0.0
var _defeat_elapsed: float = 0.0
var _defeat_flash_allowed: bool = true
var _defeat_boss_screen_pos: Vector2 = Vector2(780.0, 410.0)
var _defeat_player_screen_pos: Vector2 = Vector2(460.0, 430.0)
var _defeat_world_origin: Vector2 = Vector2.ZERO
var _last_motion_enabled: bool = true
var _last_canvas_origin: Vector2 = Vector2.INF


func _init() -> void:
	name = CONTROLLER_NAME
	z_index = 16
	_last_motion_enabled = DECORATIVE_MOTION.enabled
	_mote_angles.resize(SHRINE_MOTE_COUNT)
	_mote_radii.resize(SHRINE_MOTE_COUNT)
	_mote_speeds.resize(SHRINE_MOTE_COUNT)
	_mote_sizes.resize(SHRINE_MOTE_COUNT)
	for i in SHRINE_MOTE_COUNT:
		var ratio := float(i) / float(SHRINE_MOTE_COUNT)
		_mote_angles[i] = ratio * TAU
		_mote_radii[i] = 18.0 + float(i % 5) * 12.5
		_mote_speeds[i] = 34.0 + float((i * 7) % 6) * 8.5
		_mote_sizes[i] = 1.8 + float(i % 3) * 0.85


func _ready() -> void:
	_ensure_overlay_layers()
	_sync_canvas_visibility()


func _exit_tree() -> void:
	_release_shrine_camera_immediate()
	_set_acrobatics_repose(false)


func _ensure_overlay_layers() -> void:
	if overlay_canvas == null or not is_instance_valid(overlay_canvas):
		overlay_canvas = CanvasLayer.new()
		overlay_canvas.name = OVERLAY_CANVAS_NAME
		overlay_canvas.layer = 38
		add_child(overlay_canvas)
	if defeat_flash_layer == null or not is_instance_valid(defeat_flash_layer):
		defeat_flash_layer = BossDefeatFlashLayer.new()
		defeat_flash_layer.owner_rituals = self
		overlay_canvas.add_child(defeat_flash_layer)
	if weaver_layer == null or not is_instance_valid(weaver_layer):
		weaver_layer = WeaverAwakeningLayer.new()
		weaver_layer.owner_rituals = self
		overlay_canvas.add_child(weaver_layer)
	if calligraphy_layer == null or not is_instance_valid(calligraphy_layer):
		calligraphy_layer = BossCalligraphyLayer.new()
		calligraphy_layer.owner_rituals = self
		overlay_canvas.add_child(calligraphy_layer)


func _sync_canvas_visibility() -> void:
	if is_instance_valid(overlay_canvas):
		var region_visible := is_inside_tree() and is_visible_in_tree()
		var any_overlay := weaver_awakening_active or boss_calligraphy_active or boss_defeat_active
		overlay_canvas.visible = region_visible and any_overlay


static func ensure(level: Node) -> Node2D:
	if not is_instance_valid(level):
		return null
	var host := LEVEL_HOST.region_parent(level)
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null(CONTROLLER_NAME) as Node2D
	if existing != null and is_instance_valid(existing):
		existing.set("level_ref", weakref(level))
		if existing.has_method("_ensure_overlay_layers"):
			existing._ensure_overlay_layers()
		return existing
	var instance := new()
	instance.level_ref = weakref(level)
	host.add_child(instance)
	instance._ensure_overlay_layers()
	return instance


static func find_controller(level: Node) -> Node2D:
	if not is_instance_valid(level):
		return null
	var host := LEVEL_HOST.region_parent(level)
	if is_instance_valid(host):
		var found := host.get_node_or_null(CONTROLLER_NAME) as Node2D
		if found != null:
			return found
	return LEVEL_HOST.find(level, CONTROLLER_NAME) as Node2D


static func is_flash_enabled(level: Node) -> bool:
	if is_instance_valid(level):
		var has_ui_acc := false
		var ui: Variant = level.get("ui_shell")
		if ui is Node and is_instance_valid(ui):
			var ui_acc: Variant = ui.get("accessibility")
			if ui_acc is Dictionary:
				has_ui_acc = true
				if not bool((ui_acc as Dictionary).get("flash_enabled", true)):
					return false
		var player: Variant = level.get("player")
		if player is Node and is_instance_valid(player) and player.has_meta("accessibility"):
			var p_acc: Variant = player.get_meta("accessibility", {})
			if p_acc is Dictionary:
				var p_dict := p_acc as Dictionary
				if (not has_ui_acc or p_dict.size() <= 4) and not bool(p_dict.get("flash_enabled", true)):
					return false
	return true


static func _is_live_region_ready(level: Node) -> bool:
	if not is_instance_valid(level) or not level.is_inside_tree():
		return false
	if bool(level.get("world_loading")) or bool(level.get("chapter_transitioning")):
		return false
	if &"initial_region_ready" in level and not bool(level.get("initial_region_ready")):
		return false
	var loader: Variant = level.get("world_loader")
	if loader != null:
		if String(loader.get("phase")) != "idle":
			return false
		if loader.has_method("staging_building") and bool(loader.staging_building()):
			return false
	return true


static func capture_progress_snapshot(level: Node) -> Dictionary:
	var abilities := {}
	var seals := {}
	if not is_instance_valid(level):
		return {"abilities": abilities, "seals": seals}
	var counts: Variant = level.get("inventory_counts")
	if counts is Dictionary:
		for ability_id in CORE_ABILITIES:
			if int(counts.get(ability_id, 0)) > 0:
				abilities[ability_id] = true
	var unlocked_ab: Variant = level.get("unlocked_abilities")
	if unlocked_ab is Dictionary:
		for ability_id in CORE_ABILITIES:
			if unlocked_ab.has(ability_id):
				abilities[ability_id] = true
	var build_sys: Variant = level.get("build_system")
	if build_sys != null and build_sys.get("state") is Dictionary:
		var bstate: Dictionary = build_sys.state
		for crest_id in bstate.get("unlocked_crests", []):
			var cid := String(crest_id)
			# "crimson" starts unlocked by default before its mechanism is repaired;
			# count a crest when non-default ("bell", "salt") or when its mechanism is repaired.
			if cid != "crimson" and not cid.is_empty():
				seals["crest:" + cid] = cid
		for mech_id in bstate.get("mechanisms", []):
			var mid := String(mech_id)
			if not mid.is_empty():
				seals["seal:" + mid] = mid
	return {"abilities": abilities, "seals": seals}


static func _sync_seeded_progress_meta(level: Node, snapshot: Dictionary) -> void:
	if not is_instance_valid(level):
		return
	level.set_meta(SEEN_ABILITIES_META, (snapshot.get("abilities", {}) as Dictionary).duplicate())
	level.set_meta(SEEN_SEALS_META, (snapshot.get("seals", {}) as Dictionary).duplicate())
	level.set_meta(PROGRESS_SEEDED_META, true)


static func observe_build_and_ability_progress(level: Node) -> void:
	if not is_instance_valid(level):
		return
	var current := capture_progress_snapshot(level)
	if not _is_live_region_ready(level) or not bool(level.get_meta(PROGRESS_SEEDED_META, false)):
		_sync_seeded_progress_meta(level, current)
		return
	var seen_abilities: Dictionary = level.get_meta(SEEN_ABILITIES_META, {})
	var seen_seals: Dictionary = level.get_meta(SEEN_SEALS_META, {})
	var cur_abilities: Dictionary = current.get("abilities", {})
	var cur_seals: Dictionary = current.get("seals", {})
	var new_ability := ""
	for aid in CORE_ABILITIES:
		if cur_abilities.has(aid) and not seen_abilities.has(aid):
			new_ability = aid
			break
	var new_seal := ""
	for skey in cur_seals.keys():
		if not seen_seals.has(skey):
			new_seal = String(cur_seals[skey])
			break
	_sync_seeded_progress_meta(level, current)
	if not new_ability.is_empty():
		play_weaver_awakening(level, new_ability, "", "", "ability")
	elif not new_seal.is_empty():
		play_weaver_awakening(level, new_seal, "", "", "seal")


static func trigger_from_progress_delta(level: Node, before_snapshot: Dictionary) -> void:
	if not is_instance_valid(level) or not _is_live_region_ready(level):
		observe_build_and_ability_progress(level)
		return
	var current := capture_progress_snapshot(level)
	var before_abilities: Dictionary = before_snapshot.get("abilities", {})
	var before_seals: Dictionary = before_snapshot.get("seals", {})
	var seen_abilities: Dictionary = level.get_meta(SEEN_ABILITIES_META, before_abilities)
	var seen_seals: Dictionary = level.get_meta(SEEN_SEALS_META, before_seals)
	var cur_abilities: Dictionary = current.get("abilities", {})
	var cur_seals: Dictionary = current.get("seals", {})
	var new_ability := ""
	for aid in CORE_ABILITIES:
		if cur_abilities.has(aid) and not before_abilities.has(aid) and not seen_abilities.has(aid):
			new_ability = aid
			break
	var new_seal := ""
	for skey in cur_seals.keys():
		if not before_seals.has(skey) and not seen_seals.has(skey):
			new_seal = String(cur_seals[skey])
			break
	_sync_seeded_progress_meta(level, current)
	if not new_ability.is_empty():
		play_weaver_awakening(level, new_ability, "", "", "ability")
	elif not new_seal.is_empty():
		play_weaver_awakening(level, new_seal, "", "", "seal")


static func play_shrine_repose(level: Node, area: Area2D) -> Node2D:
	if not is_instance_valid(level) or not is_instance_valid(area):
		return null
	var ctrl := ensure(level)
	if ctrl != null:
		ctrl._start_shrine_repose(level, area)
	return ctrl


static func play_weaver_awakening(level: Node, item_or_seal_id: String, title_override: String = "", subtitle_override: String = "", kind: String = "ability") -> Node2D:
	if not is_instance_valid(level) or item_or_seal_id.is_empty():
		return null
	var ctrl := ensure(level)
	if ctrl != null:
		ctrl._start_weaver_awakening(level, item_or_seal_id, title_override, subtitle_override, kind)
	return ctrl


static func play_boss_calligraphy_intro(level: Node) -> Node2D:
	if not is_instance_valid(level) or bool(level.get("demo_complete")):
		return null
	var ctrl := ensure(level)
	if ctrl != null:
		ctrl._start_boss_calligraphy_intro(level)
	return ctrl


static func dismiss_boss_calligraphy_intro(level: Node) -> void:
	var ctrl := find_controller(level)
	if ctrl != null and ctrl.has_method("_stop_boss_calligraphy_intro"):
		ctrl._stop_boss_calligraphy_intro()


static func capture_boss_defeat_snapshot(level: Node, spawn_id: String, kind: String) -> Dictionary:
	var snap := {
		"spawn_id": spawn_id,
		"kind": kind,
		"boss_name": "",
		"origin": Vector2.ZERO,
		"floor_position": Vector2.ZERO,
		"visual_scale": 0.72,
		"flip_h": false,
		"texture": null,
	}
	if not is_instance_valid(level):
		return snap
	var boss_cfg: Dictionary = level.config.get("boss", {}) if level.config is Dictionary else {}
	if snap.kind.is_empty():
		snap["kind"] = String(boss_cfg.get("kind", "rust_crown_guardian"))
	if level.has_method("_boss_display_name"):
		snap["boss_name"] = String(level._boss_display_name(boss_cfg))
	var origin := Vector2.ZERO
	var clearance := float(boss_cfg.get("clearance", 40.0))
	var actor: Variant = level.get("boss_actor")
	if actor is Node2D and is_instance_valid(actor):
		var actor_node := actor as Node2D
		origin = actor_node.global_position
		var g_clear: Variant = actor_node.get("ground_clearance")
		if g_clear is float or g_clear is int:
			clearance = float(g_clear)
		var v_scale: Variant = actor_node.get("visual_scale")
		if (v_scale is float or v_scale is int) and float(v_scale) > 0.05:
			snap["visual_scale"] = float(v_scale)
		var anim_sprite: Variant = actor_node.get("animated_sprite")
		if anim_sprite is AnimatedSprite2D and is_instance_valid(anim_sprite):
			var aspr := anim_sprite as AnimatedSprite2D
			snap["flip_h"] = aspr.flip_h
			if aspr.sprite_frames != null:
				var anim_name: StringName = aspr.animation
				if not aspr.sprite_frames.has_animation(anim_name) and aspr.sprite_frames.has_animation(&"idle"):
					anim_name = &"idle"
				if aspr.sprite_frames.has_animation(anim_name) and aspr.sprite_frames.get_frame_count(anim_name) > 0:
					var frame_idx := clampi(aspr.frame, 0, aspr.sprite_frames.get_frame_count(anim_name) - 1)
					snap["texture"] = aspr.sprite_frames.get_frame_texture(anim_name, frame_idx)
		if snap["texture"] == null:
			var spr: Variant = actor_node.get("sprite")
			if spr is Sprite2D and is_instance_valid(spr):
				snap["flip_h"] = (spr as Sprite2D).flip_h
				snap["texture"] = (spr as Sprite2D).texture
	else:
		var pos_arr: Variant = boss_cfg.get("position", [600.0, 480.0])
		if pos_arr is Array and pos_arr.size() >= 2:
			origin = Vector2(float(pos_arr[0]), float(pos_arr[1]))
	if snap["texture"] == null:
		var manifest_path := ORIGINAL_ART.character_manifest("original_creatures", String(snap["kind"]))
		var manifest: Dictionary = ORIGINAL_ART.manifest(manifest_path)
		if not manifest.is_empty():
			var tex := ORIGINAL_ART.frame(manifest)
			if tex != null:
				snap["texture"] = tex
			var m_scale := float(manifest.get("visual_scale", 0.0))
			if m_scale > 0.05:
				snap["visual_scale"] = m_scale
	snap["origin"] = origin
	var floor_y := _resolve_arena_floor_y(level, origin, clearance)
	snap["floor_position"] = Vector2(origin.x, floor_y)
	return snap


static func _resolve_arena_floor_y(level: Node, origin: Vector2, clearance: float) -> float:
	var expected_y := origin.y + clearance
	var best_y := expected_y
	var best_dist := INF
	if is_instance_valid(level) and level.get("config") is Dictionary:
		for platform in level.config.get("platforms", []):
			if not (platform is Dictionary):
				continue
			var rect_arr: Variant = (platform as Dictionary).get("rect", [])
			if not (rect_arr is Array) or rect_arr.size() < 4:
				continue
			var rx := float(rect_arr[0])
			var ry := float(rect_arr[1])
			var rw := float(rect_arr[2])
			var rh := float(rect_arr[3])
			if rw <= 0.0 or rh <= 0.0 or rh > 110.0:
				continue
			if origin.x < rx - 24.0 or origin.x > rx + rw + 24.0:
				continue
			var dist := absf(ry - expected_y)
			if dist < best_dist and ry >= origin.y - 16.0:
				best_dist = dist
				best_y = ry
	return best_y


static func play_boss_defeat_finale(level: Node, snapshot: Dictionary) -> Node2D:
	if not is_instance_valid(level):
		return null
	var ctrl := ensure(level)
	if ctrl != null:
		ctrl._start_boss_defeat_finale(level, snapshot)
	return ctrl


func _level() -> Node:
	if level_ref != null:
		var lv: Variant = level_ref.get_ref()
		if lv is Node and is_instance_valid(lv):
			return lv as Node
	return LEVEL_HOST.of(self)


func _player() -> Node2D:
	var lv := _level()
	if not is_instance_valid(lv):
		return null
	var p: Variant = lv.get("player")
	return p as Node2D if p is Node2D and is_instance_valid(p) else null


func _player_camera() -> Camera2D:
	var p := _player()
	if p == null:
		return null
	return p.get_node_or_null("Camera2D") as Camera2D


func _set_acrobatics_repose(active: bool) -> void:
	var p := _player()
	if p != null:
		var rig := p.get_node_or_null("PlayerAcrobaticsRig")
		if rig != null and rig.has_method("set_shrine_repose"):
			rig.set_shrine_repose(active)
	_shrine_acrobatics_engaged = active


func _capture_base_camera_zoom(cam: Camera2D) -> void:
	if not is_instance_valid(cam):
		return
	if not _camera_zoom_owned or _base_camera_zoom == Vector2.ZERO:
		_base_camera_zoom = cam.zoom
		_camera_zoom_owned = true


func _apply_camera_zoom_multiplier(mult: float) -> void:
	var cam := _player_camera()
	if not is_instance_valid(cam) or not _camera_zoom_owned or _base_camera_zoom == Vector2.ZERO:
		return
	shrine_zoom_multiplier = mult
	if is_equal_approx(mult, 1.0):
		shrine_zoom_multiplier = 1.0
		cam.zoom = _base_camera_zoom
		_camera_zoom_owned = false
	else:
		cam.zoom = _base_camera_zoom * mult
	var p := _player()
	if p != null and &"camera_focus" in p and p.get("camera_focus") != null:
		p.camera_focus.apply_limits(cam)


func _release_shrine_camera_immediate() -> void:
	shrine_repose_active = false
	if _camera_zoom_owned and _base_camera_zoom != Vector2.ZERO:
		var cam := _player_camera()
		if is_instance_valid(cam):
			cam.zoom = _base_camera_zoom
			var p := _player()
			if p != null and &"camera_focus" in p and p.get("camera_focus") != null:
				p.camera_focus.apply_limits(cam)
	shrine_zoom_multiplier = 1.0
	_camera_zoom_owned = false


func _start_shrine_repose(level: Node, area: Area2D) -> void:
	level_ref = weakref(level)
	_shrine_world_origin = area.global_position
	var p := _player()
	_shrine_player_origin = p.global_position if p != null else area.global_position
	shrine_repose_active = true
	shrine_repose_count += 1
	_shrine_dust_timer = SHRINE_DUST_DURATION
	_shrine_breath_clock = 0.0
	var cam := _player_camera()
	if is_instance_valid(cam):
		_capture_base_camera_zoom(cam)
	_set_acrobatics_repose(true)
	# Never lock player input during shrine repose.
	queue_redraw()


func _start_weaver_awakening(level: Node, key_id: String, title_override: String, subtitle_override: String, kind: String) -> void:
	level_ref = weakref(level)
	_ensure_overlay_layers()
	var resolved_title := title_override
	if resolved_title.is_empty():
		if kind == "seal":
			if level.get("build_system") != null and level.build_system.catalog.get("crests", {}).has(key_id):
				resolved_title = String(level.build_system.catalog.crests[key_id].get("name", SEAL_DEFAULT_NAMES.get(key_id, key_id)))
			else:
				resolved_title = String(SEAL_DEFAULT_NAMES.get(key_id, key_id))
		else:
			if ABILITY_DEFAULT_NAMES.has(key_id):
				resolved_title = String(ABILITY_DEFAULT_NAMES[key_id])
			elif level.has_method("_item_display_name"):
				resolved_title = String(level._item_display_name(key_id))
			else:
				resolved_title = key_id
	var resolved_header := "古契重铸觉醒" if kind == "seal" else "巡礼技艺觉醒"
	var resolved_subtitle := subtitle_override
	if resolved_subtitle.is_empty():
		resolved_subtitle = "绯线织坛  ·  古契机括重铸" if kind == "seal" else "绯线织坛  ·  巡礼技艺铭刻"

	weaver_awakening_active = true
	weaver_dismissing = false
	weaver_trigger_count += 1
	last_weaver_id = key_id
	last_weaver_kind = kind
	_weaver_flash_allowed = is_flash_enabled(level)
	last_weaver_used_flash = _weaver_flash_allowed
	_weaver_elapsed = 0.0
	_weaver_dismiss_alpha = 1.0
	var p := _player()
	_weaver_player_origin = p.global_position if p != null else Vector2.ZERO

	if is_instance_valid(weaver_layer):
		weaver_layer.header_label.text = resolved_header
		weaver_layer.title_label.text = resolved_title
		weaver_layer.subtitle_label.text = resolved_subtitle
		weaver_layer.modulate.a = 1.0
		weaver_layer.visible = true
		weaver_layer.queue_redraw()
	_sync_canvas_visibility()


func _start_boss_calligraphy_intro(level: Node) -> void:
	level_ref = weakref(level)
	_ensure_overlay_layers()
	var boss_cfg: Dictionary = level.config.get("boss", {}) if level.get("config") is Dictionary else {}
	var boss_kind := String(boss_cfg.get("kind", "rust_crown_guardian"))
	var b_name := String(level._boss_display_name(boss_cfg)) if level.has_method("_boss_display_name") else String(boss_cfg.get("name", "苔钟守母"))
	var sub := String(BOSS_CALLIGRAPHY_SUBTITLES.get(boss_kind, "绯线巡礼  ·  钟门守御"))

	boss_calligraphy_active = true
	boss_calligraphy_count += 1
	last_calligraphy_boss_name = b_name
	_calligraphy_elapsed = 0.0
	if is_instance_valid(calligraphy_layer):
		calligraphy_layer.title_label.text = b_name
		calligraphy_layer.subtitle_label.text = sub
		calligraphy_layer.modulate.a = 1.0
		calligraphy_layer.visible = true
		calligraphy_layer.queue_redraw()
	_sync_canvas_visibility()


func _stop_boss_calligraphy_intro() -> void:
	boss_calligraphy_active = false
	_calligraphy_elapsed = 0.0
	if is_instance_valid(calligraphy_layer):
		calligraphy_layer.visible = false
	_sync_canvas_visibility()


func _start_boss_defeat_finale(level: Node, snapshot: Dictionary) -> void:
	level_ref = weakref(level)
	_ensure_overlay_layers()
	_stop_boss_calligraphy_intro()

	_defeat_flash_allowed = is_flash_enabled(level)
	last_defeat_used_inverted_flash = _defeat_flash_allowed
	inverted_flash_peak_alpha = 0.94 if _defeat_flash_allowed else 0.0
	boss_defeat_active = true
	boss_defeat_count += 1
	_defeat_elapsed = 0.0

	var origin: Vector2 = snapshot.get("origin", Vector2.ZERO)
	_defeat_world_origin = origin
	_defeat_boss_screen_pos = _world_to_screen(origin + Vector2(0.0, -48.0), Vector2(760.0, 390.0))
	var p := _player()
	var p_world := p.global_position + Vector2(0.0, -42.0) if p != null else origin + Vector2(-180.0, -42.0)
	_defeat_player_screen_pos = _world_to_screen(p_world, Vector2(480.0, 410.0))

	if is_instance_valid(defeat_flash_layer):
		defeat_flash_layer.visible = true
		defeat_flash_layer.modulate.a = 1.0
		defeat_flash_layer.queue_redraw()

	_spawn_or_replace_boss_husk(level, snapshot)
	_sync_canvas_visibility()
	queue_redraw()


func _spawn_or_replace_boss_husk(level: Node, snapshot: Dictionary) -> Node2D:
	var host := LEVEL_HOST.region_parent(level)
	if not is_instance_valid(host):
		return null
	var old_husk := host.get_node_or_null(HUSK_NODE_NAME)
	if old_husk != null:
		host.remove_child(old_husk)
		old_husk.free()
	var husk := DefeatedBossHuskNode.new()
	husk.configure(snapshot)
	host.add_child(husk)
	return husk


func _world_to_screen(world_pos: Vector2, fallback: Vector2) -> Vector2:
	var vp := get_viewport()
	if vp != null and world_pos.is_finite():
		var screen_pt := vp.get_canvas_transform() * world_pos
		if screen_pt.is_finite():
			return Vector2(clampf(screen_pt.x, 80.0, 1200.0), clampf(screen_pt.y, 80.0, 640.0))
	return fallback


func _player_interrupt_detected(origin: Vector2, check_close_key: bool, grace_elapsed: float = 1.0) -> bool:
	var lv := _level()
	if is_instance_valid(lv):
		var overlay: Variant = lv.get("active_overlay")
		if overlay is String and not overlay.is_empty():
			return true
	if check_close_key and InputMap.has_action("close_overlay") and (Input.is_action_just_pressed("close_overlay") or Input.is_action_pressed("close_overlay")):
		return true
	for act in ["jump", "dash", "attack", "skill_1", "tool_cast", "hook"]:
		if InputMap.has_action(act) and (Input.is_action_just_pressed(act) or Input.is_action_pressed(act)):
			return true
	if grace_elapsed >= 0.08:
		for move_act in ["move_left", "move_right"]:
			if InputMap.has_action(move_act) and Input.is_action_pressed(move_act):
				return true
	else:
		for move_act in ["move_left", "move_right"]:
			if InputMap.has_action(move_act) and Input.is_action_just_pressed(move_act):
				return true
	var p := _player()
	if p != null:
		var vel: Variant = p.get("velocity")
		if vel is Vector2:
			if grace_elapsed >= 0.06 and absf(vel.x) > 16.0:
				return true
			if absf(vel.y) > 32.0:
				return true
		if float(p.get("dash_timer") if p.get("dash_timer") != null else 0.0) > 0.0:
			return true
		if float(p.get("attack_timer") if p.get("attack_timer") != null else 0.0) > 0.0:
			return true
		var dist_tol := 6.0 if grace_elapsed >= 0.06 else 22.0
		if origin.is_finite() and p.global_position.distance_squared_to(origin) > dist_tol * dist_tol:
			return true
	return false


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var dt := minf(delta, 0.1)
	var need_world_redraw := false
	if DECORATIVE_MOTION.enabled != _last_motion_enabled:
		_last_motion_enabled = DECORATIVE_MOTION.enabled
		need_world_redraw = true
	if _shrine_dust_timer > 0.0 or boss_defeat_active:
		var canvas_origin := get_global_transform_with_canvas().origin
		if canvas_origin.is_finite() and (not _last_canvas_origin.is_finite() or canvas_origin.distance_squared_to(_last_canvas_origin) > 1.0):
			_last_canvas_origin = canvas_origin
			need_world_redraw = true

	# --- Setpiece A: Shrine Repose & 1.08x Camera Breathing Zoom ---
	if shrine_repose_active or _camera_zoom_owned or _shrine_dust_timer > 0.0:
		var p := _player()
		if p != null and p.global_position.distance_squared_to(_shrine_player_origin) > 52.0 * 52.0:
			# Teleported / respawned elsewhere: restore exact camera zoom immediately.
			_release_shrine_camera_immediate()
			_set_acrobatics_repose(false)
			_shrine_dust_timer = 0.0
			need_world_redraw = true
		else:
			if shrine_repose_active and _player_interrupt_detected(_shrine_player_origin, true, 1.0):
				shrine_repose_active = false
				_set_acrobatics_repose(false)
			if shrine_repose_active:
				_shrine_breath_clock += dt
				var breath := sin(_shrine_breath_clock * 2.1) * 0.0035 if DECORATIVE_MOTION.enabled else 0.0
				var desired := SHRINE_ZOOM_TARGET + breath
				var next_mult := lerpf(shrine_zoom_multiplier, desired, 1.0 - exp(-dt * 6.5))
				_apply_camera_zoom_multiplier(next_mult)
			elif _camera_zoom_owned:
				var next_mult := move_toward(shrine_zoom_multiplier, 1.0, dt * 1.45)
				next_mult = lerpf(next_mult, 1.0, 1.0 - exp(-dt * 14.0))
				if absf(next_mult - 1.0) <= 0.0008:
					next_mult = 1.0
				_apply_camera_zoom_multiplier(next_mult)
			if _shrine_dust_timer > 0.0:
				var decay_mult := 1.0 if shrine_repose_active else 2.2
				_shrine_dust_timer = maxf(0.0, _shrine_dust_timer - dt * decay_mult)
				need_world_redraw = true

	# --- Setpiece B: Weaver Altar Crimson Radial Awakening (1.35s) ---
	if weaver_awakening_active:
		_weaver_elapsed += dt
		if not weaver_dismissing and _player_interrupt_detected(_weaver_player_origin, true, _weaver_elapsed):
			weaver_dismissing = true
		if weaver_dismissing:
			_weaver_dismiss_alpha = move_toward(_weaver_dismiss_alpha, 0.0, dt * 5.4)
		if _weaver_elapsed >= WEAVER_DURATION or _weaver_dismiss_alpha <= 0.001:
			weaver_awakening_active = false
			weaver_dismissing = false
			if is_instance_valid(weaver_layer):
				weaver_layer.visible = false
		elif is_instance_valid(weaver_layer):
			var env_alpha := 1.0
			if _weaver_elapsed < 0.16:
				env_alpha = clampf(_weaver_elapsed / 0.16, 0.0, 1.0)
			elif _weaver_elapsed > WEAVER_DURATION - 0.34:
				env_alpha = clampf((WEAVER_DURATION - _weaver_elapsed) / 0.34, 0.0, 1.0)
			weaver_layer.modulate.a = env_alpha * _weaver_dismiss_alpha
			weaver_layer.queue_redraw()

	# --- Setpiece C1: Boss Calligraphy Nameplate & Seal Stamp (1.40s) ---
	if boss_calligraphy_active:
		_calligraphy_elapsed += dt
		if _calligraphy_elapsed >= BOSS_CALLIGRAPHY_DURATION:
			_stop_boss_calligraphy_intro()
		elif is_instance_valid(calligraphy_layer):
			var alpha := 1.0
			var slide_x := 0.0
			if _calligraphy_elapsed < 0.22:
				var u := clampf(_calligraphy_elapsed / 0.22, 0.0, 1.0)
				var ease_u := 1.0 - pow(1.0 - u, 3.0)
				alpha = ease_u
				if DECORATIVE_MOTION.enabled:
					slide_x = (1.0 - ease_u) * 26.0
			elif _calligraphy_elapsed > BOSS_CALLIGRAPHY_DURATION - 0.40:
				var u := clampf((_calligraphy_elapsed - (BOSS_CALLIGRAPHY_DURATION - 0.40)) / 0.40, 0.0, 1.0)
				alpha = 1.0 - u * u
				if DECORATIVE_MOTION.enabled:
					slide_x = u * 12.0
			calligraphy_layer.position.x = 650.0 + slide_x
			calligraphy_layer.modulate.a = alpha
			calligraphy_layer.queue_redraw()

	# --- Setpiece C2: Boss Defeat B&W Inverted Flash & Crimson Silk Beams ---
	if boss_defeat_active:
		_defeat_elapsed += dt
		if _defeat_elapsed >= BOSS_DEFEAT_BEAM_DURATION:
			boss_defeat_active = false
			if is_instance_valid(defeat_flash_layer):
				defeat_flash_layer.visible = false
			need_world_redraw = true
		else:
			if is_instance_valid(defeat_flash_layer):
				defeat_flash_layer.queue_redraw()
			need_world_redraw = true

	_sync_canvas_visibility()
	if need_world_redraw:
		queue_redraw()


func _draw() -> void:
	# World-space Setpiece A: Bell Shrine repose ritual halo, bronze bell-glyph filigree,
	# tallow-gold harmonic rings, memory echo threads, and rising crimson-silk filament motes.
	if _shrine_dust_timer > 0.0:
		var prog := clampf(1.0 - _shrine_dust_timer / SHRINE_DUST_DURATION, 0.0, 1.0)
		var env := sin(clampf(prog * 1.15, 0.0, 1.0) * PI)
		var center := _shrine_world_origin + Vector2(0.0, -24.0)
		var motion_scale := 1.0 if DECORATIVE_MOTION.enabled else 0.0
		var t_sec := prog * SHRINE_DUST_DURATION * motion_scale
		var pulse := 1.0 + sin(_shrine_breath_clock * 2.4) * 0.04 * motion_scale

		# 1. Warm chamber ritual halo & inscribed sanctum floor bezel.
		var halo_c := _shrine_world_origin + Vector2(0.0, -26.0)
		draw_circle(halo_c, 92.0 * pulse, Color(0.95, 0.77, 0.42, env * 0.075))
		draw_circle(halo_c, 56.0 * pulse, Color(0.91, 0.28, 0.36, env * 0.065))
		draw_set_transform(_shrine_world_origin + Vector2(0.0, -2.0), 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 36, Color(0.93, 0.76, 0.42, env * 0.34), 1.4)
		for tick_i in 8:
			var ta := float(tick_i) * TAU / 8.0 + t_sec * 0.14
			var td := Vector2.from_angle(ta)
			draw_line(td * 58.0, td * 69.0, Color(0.96, 0.82, 0.48, env * 0.42), 1.3)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 2. Subtle carved bronze bell-glyph filigree hovering above shrine crown.
		var glyph_c := _shrine_world_origin + Vector2(0.0, -44.0)
		var bronze_col := Color(0.84, 0.67, 0.38, env * 0.46)
		var bronze_hi := Color(0.98, 0.88, 0.60, env * 0.56)
		var bell_outline := PackedVector2Array([
			glyph_c + Vector2(-18.0, 14.0),
			glyph_c + Vector2(-13.0, -6.0),
			glyph_c + Vector2(0.0, -22.0),
			glyph_c + Vector2(13.0, -6.0),
			glyph_c + Vector2(18.0, 14.0),
			glyph_c + Vector2(-18.0, 14.0),
		])
		draw_polyline(bell_outline, bronze_col, 1.5)
		draw_arc(glyph_c, 26.0 * pulse, -PI * 0.82, -PI * 0.18, 16, bronze_hi, 1.15)
		draw_arc(glyph_c, 26.0 * pulse, PI * 0.18, PI * 0.82, 16, bronze_col, 1.15)
		var eye_pts := PackedVector2Array([
			glyph_c + Vector2(0.0, -10.0),
			glyph_c + Vector2(6.5, 0.0),
			glyph_c + Vector2(0.0, 10.0),
			glyph_c + Vector2(-6.5, 0.0),
			glyph_c + Vector2(0.0, -10.0),
		])
		draw_polyline(eye_pts, bronze_hi, 1.2)
		draw_circle(glyph_c, 2.2, Color(0.93, 0.28, 0.36, env * 0.68))

		# 3. Staggered warm tallow-gold harmonic rings & acoustic overtone hairlines.
		for r_idx in 3:
			var r_prog := clampf((prog - float(r_idx) * 0.12) / 0.72, 0.0, 1.0)
			if r_prog <= 0.0 or r_prog >= 1.0:
				continue
			var radius := lerpf(18.0, 142.0 + float(r_idx) * 22.0, 1.0 - pow(1.0 - r_prog, 2.2))
			var r_alpha := (1.0 - r_prog) * 0.66
			var ring_col := Color(0.96, 0.81, 0.44, r_alpha) if r_idx != 1 else Color(0.92, 0.30, 0.38, r_alpha * 0.84)
			var overtone_col := Color(0.99, 0.90, 0.64, r_alpha * 0.42)
			var ring_pos := _shrine_world_origin + Vector2(0.0, -6.0 - r_prog * 22.0)
			draw_set_transform(ring_pos, 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, ring_col, lerpf(2.8, 1.1, r_prog))
			draw_arc(Vector2.ZERO, maxf(8.0, radius - 6.0), 0.0, TAU, 32, overtone_col, 1.0)
			for b_i in 4:
				var ba := float(b_i) * PI * 0.5 + r_prog * 1.4 * motion_scale
				draw_circle(Vector2.from_angle(ba) * radius, 2.2, overtone_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 4. Delicate ascending memory echo threads weaving around the bell shrine.
		for th_i in 4:
			var base_x := _shrine_world_origin.x + (-46.0 + float(th_i) * 30.6)
			var th_h := 88.0 + float(th_i % 2) * 26.0
			var th_pts := PackedVector2Array()
			for s_i in 7:
				var u := float(s_i) / 6.0
				var sw := sin(t_sec * 2.2 + float(th_i) * 1.65 + u * 4.2) * (5.0 * u)
				th_pts.append(Vector2(base_x + sw, _shrine_world_origin.y - 6.0 - u * th_h))
			var th_col := Color(0.93, 0.27, 0.36, env * 0.42) if (th_i % 2 == 0) else Color(0.97, 0.82, 0.48, env * 0.38)
			draw_polyline(th_pts, th_col, 1.15)
			draw_circle(th_pts[5], 1.8, Color(th_col.r, th_col.g, th_col.b, env * 0.72))

		# 5. Rising tallow-gold embers & delicate crimson-silk filament motes.
		for i in SHRINE_MOTE_COUNT:
			var ang := _mote_angles[i] + t_sec * (0.95 if i % 2 == 0 else -0.75)
			var rad := _mote_radii[i] + sin(t_sec * 2.4 + float(i)) * 7.0
			var lift := fposmod(float(i) * 11.0 + t_sec * _mote_speeds[i], 124.0)
			var mx := center.x + cos(ang) * rad
			var my := _shrine_world_origin.y - 4.0 - lift
			var height_fade := sin(clampf(lift / 124.0, 0.0, 1.0) * PI)
			var alpha := env * height_fade * 0.86
			if alpha <= 0.02:
				continue
			var is_crimson := (i % 3 == 0)
			var m_col := Color(0.94, 0.28, 0.36, alpha) if is_crimson else Color(0.99, 0.84, 0.46, alpha)
			var sz := _mote_sizes[i]
			draw_circle(Vector2(mx, my), sz * 2.1, Color(m_col.r, m_col.g, m_col.b, alpha * 0.28))
			draw_circle(Vector2(mx, my), sz, m_col)
			if is_crimson:
				var tail := PackedVector2Array([
					Vector2(mx, my),
					Vector2(mx - cos(ang) * 3.2, my + 5.2),
					Vector2(mx - cos(ang) * 6.0, my + 11.5),
				])
				draw_polyline(tail, Color(m_col.r, m_col.g, m_col.b, alpha * 0.56), 1.15)
			else:
				var glint := sz * 1.9
				draw_line(Vector2(mx - glint, my), Vector2(mx + glint, my), Color(1.0, 0.95, 0.78, alpha * 0.55), 1.0)
				draw_line(Vector2(mx, my - glint), Vector2(mx, my + glint), Color(1.0, 0.95, 0.78, alpha * 0.55), 1.0)

	# World-space Setpiece C2: Piercing crimson silk light beams radiating from defeated boss.
	if boss_defeat_active and _defeat_world_origin.is_finite():
		var b_prog := clampf(_defeat_elapsed / BOSS_DEFEAT_BEAM_DURATION, 0.0, 1.0)
		var beam_fade := 1.0 - b_prog * b_prog
		var hub := _defeat_world_origin + Vector2(0.0, -38.0)
		draw_arc(hub, lerpf(16.0, 168.0, 1.0 - pow(1.0 - b_prog, 2.2)), 0.0, TAU, 36, Color(0.96, 0.80, 0.46, beam_fade * 0.55), lerpf(2.6, 1.0, b_prog))
		for b_i in 12:
			var angle := float(b_i) * TAU / 12.0 + 0.19 * sin(float(b_i) * 2.3)
			var dir := Vector2.from_angle(angle)
			var inner := 12.0 + b_prog * 44.0
			var outer := lerpf(90.0, 320.0 + float(b_i % 3) * 58.0, 1.0 - pow(1.0 - b_prog, 2.4))
			var col := Color(0.93, 0.22, 0.31, beam_fade * 0.78) if (b_i % 3 != 0) else Color(0.98, 0.84, 0.52, beam_fade * 0.72)
			draw_line(hub + dir * inner, hub + dir * outer, col, lerpf(3.8, 1.1, b_prog))


func _draw_weaver_overlay(canvas: Control) -> void:
	var vp_size := canvas.size if canvas.size.x > 0.0 else Vector2(1280.0, 720.0)
	var center := Vector2(vp_size.x * 0.5, vp_size.y * 0.41)
	var prog := clampf(_weaver_elapsed / WEAVER_DURATION, 0.0, 1.0)
	var spin := (_weaver_elapsed if DECORATIVE_MOTION.enabled else 0.35)

	# 1. Deep Weaver-sanctum obsidian backdrop veil + optional ignition flash (guarded by flash_enabled).
	canvas.draw_rect(Rect2(Vector2.ZERO, vp_size), Color(0.02, 0.01, 0.025, 0.80))
	if _weaver_flash_allowed and _weaver_elapsed < 0.085:
		var f_a := (1.0 - _weaver_elapsed / 0.085) * 0.46
		canvas.draw_rect(Rect2(Vector2.ZERO, vp_size), Color(0.98, 0.88, 0.90, f_a))

	# 2. Radiating crimson silk loom filaments (24 needles across the dark sanctum).
	var burst_ease := 1.0 - pow(1.0 - clampf(prog * 2.6, 0.0, 1.0), 3.0)
	for i in 24:
		var ang := float(i) * TAU / 24.0 + spin * (0.22 if i % 2 == 0 else -0.14)
		var dir := Vector2.from_angle(ang)
		var r_in := 36.0 + float(i % 3) * 10.0
		var r_out := lerpf(110.0, 390.0 + float(i % 4) * 48.0, burst_ease)
		var is_gold := (i % 4 == 0)
		var strand_col := Color(0.95, 0.78, 0.42, 0.58) if is_gold else Color(0.91, 0.19, 0.29, 0.74)
		var w := 2.4 if is_gold else (2.8 if i % 2 == 0 else 1.4)
		canvas.draw_line(center + dir * r_in, center + dir * r_out, strand_col, w)

	# 3. Concentric Weaver sacred silk rings, memory-echo catenary loops & needle-eye geometric mandala.
	var outer_r := lerpf(72.0, 134.0, burst_ease)
	var inner_r := lerpf(46.0, 88.0, burst_ease)
	canvas.draw_circle(center, outer_r + 16.0, Color(0.94, 0.76, 0.42, 0.08))
	canvas.draw_circle(center, outer_r + 12.0, Color(0.54, 0.08, 0.15, 0.22))
	canvas.draw_circle(center, inner_r, Color(0.03, 0.015, 0.025, 0.94))
	canvas.draw_arc(center, outer_r, 0.0, TAU, 64, Color(0.91, 0.21, 0.31, 0.88), 2.8)
	canvas.draw_arc(center, outer_r - 9.0, 0.0, TAU, 56, Color(0.95, 0.78, 0.44, 0.64), 1.4)
	canvas.draw_arc(center, inner_r, 0.0, TAU, 48, Color(0.93, 0.25, 0.34, 0.90), 2.2)

	for p_i in 8:
		var a0 := float(p_i) * TAU / 8.0 - spin * 0.45
		var a1 := float(p_i + 1) * TAU / 8.0 - spin * 0.45
		var p_tip := center + Vector2.from_angle(a0) * (outer_r + 16.0)
		var p_l := center + Vector2.from_angle(a0 - 0.11) * inner_r
		var p_r := center + Vector2.from_angle(a0 + 0.11) * inner_r
		canvas.draw_polyline(PackedVector2Array([p_l, p_tip, p_r]), Color(0.95, 0.79, 0.45, 0.74), 1.6)
		# Delicate memory-echo silk catenary thread linking adjacent ritual points.
		var p_next := center + Vector2.from_angle(a1) * (outer_r + 16.0)
		var p_mid := center + Vector2.from_angle((a0 + a1) * 0.5) * (outer_r + 4.0)
		canvas.draw_polyline(PackedVector2Array([p_tip, p_mid, p_next]), Color(0.92, 0.26, 0.34, 0.40), 1.1)
		canvas.draw_circle(p_tip, 2.4, Color(0.98, 0.86, 0.56, 0.86))

	# 4. Crisp obsidian-and-crimson Weaver pilgrim silhouette crest at the center of the loom ring.
	var crest_halo := Color(0.92, 0.20, 0.30, 0.86)
	canvas.draw_circle(center, 44.0, crest_halo)
	var cloak_poly := PackedVector2Array([
		center + Vector2(0.0, -34.0),
		center + Vector2(14.0, -14.0),
		center + Vector2(24.0, 26.0),
		center + Vector2(6.0, 18.0),
		center + Vector2(0.0, 30.0),
		center + Vector2(-6.0, 18.0),
		center + Vector2(-24.0, 26.0),
		center + Vector2(-14.0, -14.0),
	])
	canvas.draw_colored_polygon(cloak_poly, Color(0.03, 0.02, 0.03, 0.98))
	# Horned Weaver crown & diagonal sewing needle slash across silhouette.
	canvas.draw_polyline(PackedVector2Array([
		center + Vector2(-13.0, -40.0),
		center + Vector2(-5.0, -24.0),
		center + Vector2(0.0, -28.0),
		center + Vector2(5.0, -24.0),
		center + Vector2(13.0, -40.0),
	]), Color(0.03, 0.02, 0.03, 0.98), 4.2)
	canvas.draw_line(center + Vector2(-46.0, 18.0), center + Vector2(48.0, -22.0), Color(0.98, 0.92, 0.80, 0.94), 2.4)

	# 5. Unfurling Weaver inscription scroll banner behind the labels (y = 432..552).
	var scroll_w := lerpf(240.0, 660.0, burst_ease)
	var scroll_rect := Rect2(vp_size.x * 0.5 - scroll_w * 0.5, 434.0, scroll_w, 116.0)
	canvas.draw_rect(scroll_rect, Color(0.035, 0.022, 0.032, 0.92))
	canvas.draw_line(
		Vector2(scroll_rect.position.x - 18.0, scroll_rect.position.y),
		Vector2(scroll_rect.end.x + 18.0, scroll_rect.position.y),
		Color(0.91, 0.22, 0.31, 0.88),
		2.2
	)
	canvas.draw_line(
		Vector2(scroll_rect.position.x + 22.0, scroll_rect.position.y + 4.0),
		Vector2(scroll_rect.end.x - 22.0, scroll_rect.position.y + 4.0),
		Color(0.94, 0.78, 0.44, 0.62),
		1.2
	)
	canvas.draw_line(
		Vector2(scroll_rect.position.x - 18.0, scroll_rect.end.y),
		Vector2(scroll_rect.end.x + 18.0, scroll_rect.end.y),
		Color(0.91, 0.22, 0.31, 0.88),
		2.2
	)
	for side: float in [-1.0, 1.0]:
		var sx := scroll_rect.position.x if side < 0.0 else scroll_rect.end.x
		canvas.draw_line(
			Vector2(sx, scroll_rect.position.y - 8.0),
			Vector2(sx, scroll_rect.end.y + 8.0),
			Color(0.94, 0.78, 0.44, 0.84),
			2.4
		)
		canvas.draw_circle(Vector2(sx, scroll_rect.position.y - 10.0), 3.6, Color(0.94, 0.78, 0.44, 0.90))
		canvas.draw_circle(Vector2(sx, scroll_rect.end.y + 10.0), 3.6, Color(0.94, 0.78, 0.44, 0.90))
		canvas.draw_line(
			Vector2(sx, scroll_rect.end.y + 13.0),
			Vector2(sx + side * 4.0, scroll_rect.end.y + 26.0),
			Color(0.90, 0.22, 0.31, 0.74),
			1.8
		)


func _draw_boss_calligraphy(scroll: Control) -> void:
	var w := scroll.size.x
	var h := scroll.size.y
	var unroll := clampf(_calligraphy_elapsed / 0.22, 0.0, 1.0)
	var sweep := 1.0 - pow(1.0 - unroll, 3.0)

	# 1. Hand-drawn Sumi-e tapered ink brush stroke banner + dry-brush feibai bristles.
	var left_x := lerpf(w - 90.0, 12.0, sweep)
	var brush_poly := PackedVector2Array([
		Vector2(left_x, 22.0),
		Vector2(left_x + 36.0, 10.0),
		Vector2(w - 14.0, 6.0),
		Vector2(w - 4.0, 52.0),
		Vector2(w - 18.0, h - 10.0),
		Vector2(left_x + 48.0, h - 14.0),
		Vector2(left_x - 10.0, 64.0),
	])
	scroll.draw_colored_polygon(brush_poly, Color(0.035, 0.030, 0.038, 0.88))
	scroll.draw_polyline(
		PackedVector2Array([brush_poly[1], brush_poly[2], brush_poly[3], brush_poly[4]]),
		Color(0.86, 0.70, 0.40, 0.28),
		1.2
	)
	# Feibai dry-brush ink streaks trailing off the left edge.
	for bristle_i in 5:
		var by := 18.0 + float(bristle_i) * 18.0
		var b_len := (26.0 + float((bristle_i * 3) % 4) * 14.0) * sweep
		scroll.draw_line(
			Vector2(left_x + 8.0, by),
			Vector2(left_x - b_len, by + float(bristle_i - 2) * 1.6),
			Color(0.04, 0.035, 0.045, 0.64 - float(bristle_i) * 0.08),
			4.6 - float(bristle_i) * 0.5
		)

	# 2. C-007 hand-drawn gilded bronze banner framing (upper scroll rim & lower victory filigree crest).
	var art: Variant = _title_menu_art()
	var banner_sheet: Texture2D = art.banners_boss_sheet() as Texture2D if art != null else null
	var span_w := maxf(0.0, 452.0 - left_x)
	if banner_sheet != null and span_w > 24.0:
		if scroll is BossCalligraphyLayer:
			(scroll as BossCalligraphyLayer).last_calligraphy_used_art = true
		var area_src: Rect2 = art.BANNERS_BOSS_RECTS["area"] as Rect2
		var top_h := 24.0
		var top_w := minf(span_w, top_h * (area_src.size.x / maxf(1.0, area_src.size.y)) * 1.65)
		scroll.draw_texture_rect_region(
			banner_sheet,
			Rect2(466.0 - top_w, -10.0, top_w, top_h),
			area_src,
			Color(0.92, 0.80, 0.72, 0.78 * sweep)
		)
		var victory_src: Rect2 = art.BANNERS_BOSS_RECTS["victory"] as Rect2
		var crest_h := 26.0
		var crest_w := minf(span_w, crest_h * (victory_src.size.x / maxf(1.0, victory_src.size.y)))
		var crest_x := clampf(248.0 - crest_w * 0.5, left_x + 12.0, 466.0 - crest_w)
		scroll.draw_texture_rect_region(
			banner_sheet,
			Rect2(crest_x, h - 22.0, crest_w, crest_h),
			victory_src,
			Color(1.0, 0.96, 0.90, 0.92 * sweep)
		)
	elif scroll is BossCalligraphyLayer:
		(scroll as BossCalligraphyLayer).last_calligraphy_used_art = false

	# 3. Crimson silk divider line & gold calligraphy hairlines.
	scroll.draw_line(
		Vector2(left_x + 28.0, 62.0),
		Vector2(466.0, 62.0),
		Color(0.88, 0.21, 0.29, 0.86),
		2.0
	)
	scroll.draw_line(
		Vector2(left_x + 56.0, 65.5),
		Vector2(466.0, 65.5),
		Color(0.93, 0.77, 0.44, 0.48),
		1.0
	)

	# 3. Hand-carved vermilion hanko seal stamp (副标题印章) & silk cord tassel on the right.
	var seal_rect := Rect2(482.0, 24.0, 54.0, 54.0)
	scroll.draw_rect(seal_rect.grow(2.0), Color(0.18, 0.04, 0.05, 0.72))
	scroll.draw_rect(seal_rect, Color(0.76, 0.14, 0.18, 0.94))
	scroll.draw_rect(seal_rect.grow(-3.0), Color(0.98, 0.94, 0.86, 0.86), false, 1.6)
	scroll.draw_line(
		Vector2(seal_rect.position.x + 6.0, seal_rect.get_center().y),
		Vector2(seal_rect.end.x - 6.0, seal_rect.get_center().y),
		Color(0.98, 0.94, 0.86, 0.34),
		1.0
	)
	var tassel_x := seal_rect.get_center().x
	scroll.draw_line(
		Vector2(tassel_x, seal_rect.end.y + 2.0),
		Vector2(tassel_x, seal_rect.end.y + 18.0),
		Color(0.88, 0.20, 0.28, 0.82),
		2.0
	)
	scroll.draw_circle(Vector2(tassel_x, seal_rect.end.y + 5.0), 2.2, Color(0.94, 0.78, 0.44, 0.88))


func _draw_boss_defeat_overlay(canvas: Control) -> void:
	var vp_size := canvas.size if canvas.size.x > 0.0 else Vector2(1280.0, 720.0)
	var b_pos := _defeat_boss_screen_pos

	# Phase 1 (0 .. 0.16s): High-contrast B&W inverted silhouette freeze-flash (ONLY when flash_enabled == true).
	if _defeat_flash_allowed and _defeat_elapsed < BOSS_INVERT_FLASH_DURATION:
		var f_ratio := 1.0 - clampf(_defeat_elapsed / BOSS_INVERT_FLASH_DURATION, 0.0, 1.0)
		var bg_alpha := 0.94 * pow(f_ratio, 0.65)
		canvas.draw_rect(Rect2(Vector2.ZERO, vp_size), Color(0.97, 0.96, 0.94, bg_alpha))

		var ink := Color(0.02, 0.02, 0.03, bg_alpha)
		# Stark black radial impact slash lines around defeated boss.
		for s_i in 18:
			var ang := float(s_i) * TAU / 18.0 + 0.11
			var dir := Vector2.from_angle(ang)
			var r0 := 68.0 + float(s_i % 3) * 18.0
			var r1 := 680.0
			canvas.draw_line(b_pos + dir * r0, b_pos + dir * r1, ink, 3.6 if s_i % 2 == 0 else 1.8)

		# Boss inverted black impact silhouette + white fracture slash across its core.
		var boss_sil := PackedVector2Array([
			b_pos + Vector2(-62.0, 46.0),
			b_pos + Vector2(-54.0, -34.0),
			b_pos + Vector2(-24.0, -76.0),
			b_pos + Vector2(18.0, -72.0),
			b_pos + Vector2(56.0, -28.0),
			b_pos + Vector2(64.0, 46.0),
		])
		canvas.draw_colored_polygon(boss_sil, ink)
		canvas.draw_line(b_pos + Vector2(-96.0, 28.0), b_pos + Vector2(104.0, -36.0), Color(0.99, 0.98, 0.96, bg_alpha), 5.5)

		# Protagonist inverted black silhouette in striking stance.
		var p_pos := _defeat_player_screen_pos
		var hero_sil := PackedVector2Array([
			p_pos + Vector2(0.0, -34.0),
			p_pos + Vector2(16.0, -8.0),
			p_pos + Vector2(24.0, 28.0),
			p_pos + Vector2(-22.0, 28.0),
			p_pos + Vector2(-14.0, -10.0),
		])
		canvas.draw_colored_polygon(hero_sil, ink)

	# Phase 2 (0 .. 0.78s): Screen-spanning crimson silk beam burst (safe & smooth even when flash_enabled == false).
	var beam_prog := clampf(_defeat_elapsed / BOSS_DEFEAT_BEAM_DURATION, 0.0, 1.0)
	var beam_alpha := (1.0 - beam_prog * beam_prog) * (0.82 if _defeat_flash_allowed else 0.46)
	for i in 16:
		var ang := float(i) * TAU / 16.0 + 0.14
		var dir := Vector2.from_angle(ang)
		var inner := 16.0 + beam_prog * 70.0
		var outer := lerpf(140.0, 780.0, 1.0 - pow(1.0 - beam_prog, 2.5))
		var col := Color(0.92, 0.20, 0.30, beam_alpha) if (i % 4 != 0) else Color(0.97, 0.81, 0.46, beam_alpha * 0.85)
		canvas.draw_line(b_pos + dir * inner, b_pos + dir * outer, col, lerpf(4.4, 1.2, beam_prog))
	var main_ring_r := lerpf(24.0, 260.0, 1.0 - pow(1.0 - beam_prog, 2.2))
	canvas.draw_arc(
		b_pos,
		main_ring_r,
		0.0,
		TAU,
		48,
		Color(0.92, 0.22, 0.31, beam_alpha * 0.75),
		lerpf(3.4, 1.0, beam_prog)
	)
	canvas.draw_arc(
		b_pos,
		maxf(12.0, main_ring_r * 0.78),
		0.0,
		TAU,
		40,
		Color(0.97, 0.82, 0.48, beam_alpha * 0.48),
		lerpf(1.8, 0.8, beam_prog)
	)
