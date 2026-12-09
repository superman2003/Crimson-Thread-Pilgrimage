extends RefCounted
## Procedural hand-inked silk-doll v2 acrobatics cel baker (384x384 canvas, foot baseline y ≈ 279).
## Gameplay loads shipped clips on first use; the deterministic painter below is for the offline bake.

const CANVAS_SIZE := 384
const CENTER_X := 188.0
const FOOT_BASELINE_Y := 279.0

const INK_OUTLINE := Color(0.10, 0.08, 0.08, 0.97)
const MASK_LIT := Color(0.95, 0.91, 0.85, 1.0)
const MASK_MID := Color(0.83, 0.76, 0.67, 1.0)
const MASK_SHADOW := Color(0.61, 0.52, 0.44, 1.0)
const VISOR_DARK := Color(0.15, 0.11, 0.09, 1.0)
const EYE_GLOW := Color(1.0, 0.76, 0.24, 0.95)
const EYE_CORE := Color(1.0, 0.96, 0.74, 1.0)

const TUNIC_LIT := Color(0.82, 0.73, 0.64, 1.0)
const TUNIC_MID := Color(0.72, 0.63, 0.54, 1.0)
const TUNIC_SHADOW := Color(0.53, 0.44, 0.37, 1.0)

const COWL_LIT := Color(0.32, 0.37, 0.38, 1.0)
const COWL_MID := Color(0.23, 0.27, 0.29, 1.0)
const COWL_SHADOW := Color(0.15, 0.18, 0.20, 1.0)

const CRIMSON_LIT := Color(0.91, 0.23, 0.31, 1.0)
const CRIMSON_MID := Color(0.76, 0.15, 0.22, 1.0)
const CRIMSON_SHADOW := Color(0.50, 0.08, 0.13, 1.0)

const BOOT_LIT := Color(0.33, 0.25, 0.20, 1.0)
const BOOT_SHADOW := Color(0.19, 0.14, 0.11, 1.0)

const NEEDLE_SPECULAR := Color(0.96, 0.98, 1.0, 1.0)
const NEEDLE_SILVER := Color(0.76, 0.81, 0.88, 1.0)
const NEEDLE_SHADOW := Color(0.52, 0.57, 0.65, 1.0)
const HILT_BRONZE := Color(0.68, 0.50, 0.30, 1.0)

const ANIMATION_SPECS := {
	"sprint_loop": {"frames": 8, "fps": 20.0, "loop": true, "crest_dep": false},
	"skid_brake": {"frames": 4, "fps": 24.0, "loop": false, "crest_dep": false},
	"skid_backflip": {"frames": 6, "fps": 18.0, "loop": false, "crest_dep": false},
	"dive_slash_43": {"frames": 5, "fps": 20.0, "loop": false, "crest_dep": false},
	"dive_vault_flip": {"frames": 5, "fps": 18.0, "loop": false, "crest_dep": false},
	"harpoon_throw": {"frames": 4, "fps": 22.0, "loop": false, "crest_dep": false},
	"harpoon_zip": {"frames": 4, "fps": 24.0, "loop": true, "crest_dep": false},
	"combo_finisher_3": {"frames": 6, "fps": 18.0, "loop": false, "crest_dep": true},
	"crest_flourish": {"frames": 4, "fps": 16.0, "loop": false, "crest_dep": true},
	"shrine_sit_enter": {"frames": 3, "fps": 14.0, "loop": false, "crest_dep": false},
	"shrine_sit_loop": {"frames": 4, "fps": 5.5, "loop": true, "crest_dep": false},
	"shrine_sit_stand": {"frames": 3, "fps": 16.0, "loop": false, "crest_dep": false},
}

const ANIMATION_ORDER := [
	"sprint_loop",
	"skid_brake",
	"skid_backflip",
	"dive_slash_43",
	"dive_vault_flip",
	"harpoon_throw",
	"harpoon_zip",
	"combo_finisher_3",
	"crest_flourish",
	"shrine_sit_enter",
	"shrine_sit_loop",
	"shrine_sit_stand",
]

const BAKED_DIR := "res://assets/sprites/player/thread_doll_v2/baked"

static var _clip_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}
static var _exit_hooked: bool = false


static func normalize_crest_variant(raw_crest: String) -> String:
	var key := raw_crest.strip_edges().to_lower()
	if key in ["bell", "reaper"]:
		return "reaper"
	if key in ["salt", "wanderer", "scholar"]:
		return "wanderer"
	return "beast"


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
	_frames_cache.clear()
	_clip_cache.clear()
	_exit_hooked = false


static func total_animation_frame_budget() -> int:
	var total := 0
	for anim_name in ANIMATION_ORDER:
		total += int(ANIMATION_SPECS[anim_name].frames)
	return total


static func _ensure_shell_frames(crest_variant: String) -> SpriteFrames:
	_ensure_exit_cleanup_hook()
	var variant := normalize_crest_variant(crest_variant)
	if _frames_cache.has(variant) and is_instance_valid(_frames_cache[variant]):
		return _frames_cache[variant] as SpriteFrames
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for anim_name in ANIMATION_ORDER:
		var spec: Dictionary = ANIMATION_SPECS[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(spec.fps))
		frames.set_animation_loop(anim_name, bool(spec.loop))
	_frames_cache[variant] = frames
	return frames


static func get_lazy_frames(crest_variant: String, anim_name: StringName) -> SpriteFrames:
	var variant := normalize_crest_variant(crest_variant)
	var frames := _ensure_shell_frames(variant)
	ensure_animation(frames, String(anim_name), variant)
	return frames


static func get_sprite_frames(crest_variant: String = "beast") -> SpriteFrames:
	var variant := normalize_crest_variant(crest_variant)
	var frames := _ensure_shell_frames(variant)
	for anim_name in ANIMATION_ORDER:
		ensure_animation(frames, anim_name, variant)
	return frames


static func ensure_animation(frames: SpriteFrames, anim_name: String, crest_variant: String = "beast") -> void:
	if frames == null or not ANIMATION_SPECS.has(anim_name):
		return
	var spec: Dictionary = ANIMATION_SPECS[anim_name]
	var count := int(spec.frames)
	if frames.has_animation(anim_name) and frames.get_frame_count(anim_name) == count:
		return
	if not frames.has_animation(anim_name):
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(spec.fps))
		frames.set_animation_loop(anim_name, bool(spec.loop))
	else:
		frames.clear(anim_name)
	var variant := normalize_crest_variant(crest_variant) if bool(spec.crest_dep) else "shared"
	var clip := _load_baked_clip(anim_name, variant, count)
	if clip == null:
		return
	for idx in count:
		frames.add_frame(anim_name, clip.get_frame_texture(anim_name, idx), clip.get_frame_duration(anim_name, idx))


static func _load_baked_clip(anim_name: String, palette: String, expected_count: int) -> SpriteFrames:
	_ensure_exit_cleanup_hook()
	var key := "%s_%s" % [anim_name, palette]
	if _clip_cache.has(key):
		return _clip_cache[key] as SpriteFrames
	var path := BAKED_DIR.path_join(key + ".res")
	var clip := ResourceLoader.load(path, "SpriteFrames") as SpriteFrames if ResourceLoader.exists(path, "SpriteFrames") else null
	if clip == null or not clip.has_animation(anim_name) or clip.get_frame_count(anim_name) != expected_count:
		push_error("Missing or incomplete baked hero clip: " + path)
		_clip_cache[key] = null
		return null
	_clip_cache[key] = clip
	return clip


static func bake_cel_image(anim_name: String, frame_idx: int, crest_variant: String = "beast") -> Image:
	var img := Image.create(CANVAS_SIZE, CANVAS_SIZE, false, Image.FORMAT_RGBA8)
	var spec: Dictionary = ANIMATION_SPECS.get(anim_name, {"frames": 1})
	var total := maxi(1, int(spec.frames))
	var clamped_idx := clampi(frame_idx, 0, total - 1)
	var pose := _build_pose(anim_name, clamped_idx, total, crest_variant)
	_render_pose(img, pose)
	return img


static func _crest_palette(crest_variant: String) -> Dictionary:
	match normalize_crest_variant(crest_variant):
		"reaper":
			return {
				"cape_lit": Color(0.86, 0.24, 0.24, 1.0),
				"cape_mid": Color(0.66, 0.14, 0.17, 1.0),
				"cape_shadow": Color(0.42, 0.08, 0.11, 1.0),
				"accent": Color(0.95, 0.76, 0.32, 0.96),
				"slash_outer": Color(0.95, 0.72, 0.28, 0.92),
				"slash_inner": Color(1.0, 0.96, 0.84, 0.98),
				"arc_radius": 98.0,
				"arc_span": 2.65,
				"cloak_flare": 1.34,
			}
		"wanderer":
			return {
				"cape_lit": Color(0.85, 0.22, 0.30, 1.0),
				"cape_mid": Color(0.68, 0.14, 0.22, 1.0),
				"cape_shadow": Color(0.45, 0.08, 0.14, 1.0),
				"accent": Color(0.88, 0.94, 1.0, 0.96),
				"slash_outer": Color(0.72, 0.86, 0.98, 0.92),
				"slash_inner": Color(0.98, 0.99, 1.0, 0.99),
				"arc_radius": 90.0,
				"arc_span": 2.05,
				"cloak_flare": 0.92,
			}
		_:
			return {
				"cape_lit": CRIMSON_LIT,
				"cape_mid": CRIMSON_MID,
				"cape_shadow": CRIMSON_SHADOW,
				"accent": Color(0.94, 0.24, 0.33, 0.96),
				"slash_outer": Color(0.92, 0.18, 0.28, 0.94),
				"slash_inner": Color(1.0, 0.94, 0.90, 0.98),
				"arc_radius": 84.0,
				"arc_span": 2.35,
				"cloak_flare": 1.18,
			}


static func _build_pose(anim_name: String, idx: int, total: int, crest_variant: String) -> Dictionary:
	var u := float(idx) / float(maxi(1, total - 1))
	var cyc := float(idx) / float(maxi(1, total))
	var pal := _crest_palette(crest_variant)
	var p := {
		"anim": anim_name,
		"idx": idx,
		"u": u,
		"cyc": cyc,
		"pal": pal,
		"pelvis": Vector2(CENTER_X, 250.0),
		"body_lean": 0.0,
		"head_offset": Vector2(4.0, -48.0),
		"head_tilt": 0.0,
		"eye_squint": 0.0,
		"foot_l": Vector2(CENTER_X - 13.0, FOOT_BASELINE_Y),
		"foot_r": Vector2(CENTER_X + 13.0, FOOT_BASELINE_Y),
		"foot_l_angle": 0.0,
		"foot_r_angle": 0.0,
		"seated": false,
		"tucked": 0.0,
		"cloak_angle": 2.85,
		"cloak_flare": 1.0,
		"wave_phase": cyc * TAU,
		"needle_origin": Vector2(CENTER_X + 20.0, 240.0),
		"needle_angle": -0.35,
		"needle_len": 54.0,
		"hand_front": Vector2(CENTER_X + 14.0, 242.0),
		"hand_back": Vector2(CENTER_X - 8.0, 243.0),
		"sparks": false,
		"dive_cone": false,
		"harpoon_line": 0.0,
		"speed_lines": 0.0,
		"slash_arc": 0.0,
		"slash_angle": 0.0,
		"flourish_ring": 0.0,
	}

	match anim_name:
		"sprint_loop":
			var stride_ang := cyc * TAU
			var bob := sin(stride_ang * 2.0) * 3.2
			var c_l := cos(stride_ang)
			var c_r := cos(stride_ang + PI)
			var lift_l := maxf(0.0, sin(stride_ang)) * 12.0
			var lift_r := maxf(0.0, sin(stride_ang + PI)) * 12.0
			if idx == 0 or idx == 4:
				lift_l = 0.0 if idx == 0 else lift_l
				lift_r = 0.0 if idx == 4 else lift_r
			p.pelvis = Vector2(CENTER_X + 4.0, 252.0 + bob)
			p.body_lean = 0.44 + 0.04 * sin(stride_ang * 2.0)
			p.head_offset = Vector2(16.0, -43.0 + bob * 0.4)
			p.head_tilt = 0.24
			p.foot_l = Vector2(CENTER_X + c_l * 24.0, FOOT_BASELINE_Y - lift_l)
			p.foot_r = Vector2(CENTER_X + c_r * 24.0, FOOT_BASELINE_Y - lift_r)
			if idx in [1, 5]:
				# Ensure crisp planted sole contact across sprint stance frames
				if idx == 1:
					p.foot_l.y = FOOT_BASELINE_Y
				else:
					p.foot_r.y = FOOT_BASELINE_Y
			p.foot_l_angle = -c_l * 0.28
			p.foot_r_angle = -c_r * 0.28
			p.cloak_angle = 3.04 + 0.06 * sin(stride_ang)
			p.cloak_flare = 1.32
			p.needle_origin = Vector2(CENTER_X - 6.0, 244.0 + bob)
			p.needle_angle = 2.86 + 0.05 * cos(stride_ang)
			p.needle_len = 58.0
			p.hand_front = Vector2(CENTER_X + 12.0, 240.0 + bob)
			p.hand_back = Vector2(CENTER_X - 4.0, 243.0 + bob)
			p.speed_lines = 0.45

		"skid_brake":
			var slide := lerpf(0.0, 6.0, u)
			p.pelvis = Vector2(CENTER_X - 6.0 + slide * 0.4, 254.0 + u * 2.5)
			p.body_lean = lerpf(-0.36, -0.52, sin(u * PI * 0.85))
			p.head_offset = Vector2(-8.0, -45.0)
			p.head_tilt = -0.18
			p.foot_l = Vector2(CENTER_X - 18.0, FOOT_BASELINE_Y)
			p.foot_r = Vector2(CENTER_X + 16.0 + slide * 0.5, FOOT_BASELINE_Y)
			p.foot_l_angle = -0.18
			p.foot_r_angle = 0.22
			p.cloak_angle = 0.25 + u * 0.35
			p.cloak_flare = 1.25
			p.wave_phase = u * PI * 1.6
			# Brace silver needle tip down onto ground (y = 279) scraping sparks
			var hand_pt := Vector2(CENTER_X + 8.0, 244.0)
			var tip_pt := Vector2(CENTER_X + 44.0 + float(idx) * 2.5, FOOT_BASELINE_Y)
			p.needle_origin = hand_pt
			p.needle_angle = (tip_pt - hand_pt).angle()
			p.needle_len = hand_pt.distance_to(tip_pt)
			p.hand_front = hand_pt
			p.hand_back = Vector2(CENTER_X - 14.0, 242.0)
			p.sparks = true

		"skid_backflip":
			var somersault_angles := [-0.35, -1.35, -2.65, -3.95, -5.15, -6.05]
			var arc_y := [242.0, 214.0, 196.0, 198.0, 216.0, 234.0]
			var tuck_vals := [0.25, 0.85, 1.0, 0.92, 0.50, 0.15]
			var ang: float = float(somersault_angles[idx])
			var tuck: float = float(tuck_vals[idx])
			var center := Vector2(CENTER_X, float(arc_y[idx]))
			p.pelvis = center + Vector2(0.0, 8.0).rotated(ang)
			p.body_lean = ang
			p.tucked = tuck
			p.head_offset = Vector2(4.0, -42.0 + tuck * 8.0).rotated(ang)
			p.head_tilt = ang * 0.95
			var leg_r := lerpf(26.0, 15.0, tuck)
			p.foot_l = p.pelvis + Vector2(-9.0, leg_r).rotated(ang - 0.25)
			p.foot_r = p.pelvis + Vector2(9.0, leg_r).rotated(ang + 0.22)
			p.foot_l_angle = ang
			p.foot_r_angle = ang + 0.2
			p.cloak_angle = ang + 2.65
			p.cloak_flare = 1.30
			p.wave_phase = float(idx) * 1.15
			p.needle_origin = center + Vector2(14.0, -2.0).rotated(ang)
			p.needle_angle = ang - 0.55
			p.needle_len = 56.0
			p.hand_front = p.needle_origin
			p.hand_back = center + Vector2(-10.0, 4.0).rotated(ang)
			p.flourish_ring = 0.55 if idx in [1, 2, 3, 4] else 0.0

		"dive_slash_43":
			var dive_rad := deg_to_rad(43.0)
			if idx == 0:
				# Frame 0: crisp midair coil before 43° commitment
				p.pelvis = Vector2(CENTER_X - 8.0, 222.0)
				p.body_lean = 0.32
				p.head_offset = Vector2(10.0, -44.0)
				p.head_tilt = 0.36
				p.foot_l = Vector2(CENTER_X - 20.0, 244.0)
				p.foot_r = Vector2(CENTER_X - 6.0, 248.0)
				p.cloak_angle = -2.45
				p.cloak_flare = 1.18
				p.needle_origin = Vector2(CENTER_X + 6.0, 214.0)
				p.needle_angle = dive_rad - 0.18
				p.needle_len = 60.0
				p.hand_front = p.needle_origin
				p.hand_back = Vector2(CENTER_X - 8.0, 218.0)
			else:
				var thrust := float(idx - 1) / 3.0
				var shift := Vector2(cos(dive_rad), sin(dive_rad)) * lerpf(-4.0, 10.0, thrust)
				var base_c := Vector2(CENTER_X - 4.0, 228.0) + shift
				p.pelvis = base_c
				p.body_lean = dive_rad + 0.34
				p.head_offset = Vector2(20.0, -34.0)
				p.head_tilt = dive_rad * 0.78
				p.foot_l = base_c + Vector2(-24.0, -14.0 - float(idx % 2) * 3.0)
				p.foot_r = base_c + Vector2(-16.0, -6.0 + float(idx % 2) * 3.0)
				p.foot_l_angle = dive_rad + 0.4
				p.foot_r_angle = dive_rad + 0.5
				p.cloak_angle = dive_rad + PI + 0.08 * sin(float(idx) * 1.9)
				p.cloak_flare = 1.42
				p.wave_phase = float(idx) * 1.45
				p.needle_origin = base_c + Vector2(16.0, 8.0)
				p.needle_angle = dive_rad
				p.needle_len = 68.0 if idx in [1, 2, 3] else 60.0
				p.hand_front = p.needle_origin
				p.hand_back = base_c + Vector2(4.0, 2.0)
				p.dive_cone = idx in [1, 2, 3]

		"dive_vault_flip":
			var vault_angles := [-0.55, -1.85, -3.25, -4.65, -5.95]
			var vault_y := [236.0, 210.0, 194.0, 206.0, 224.0]
			var vang: float = float(vault_angles[idx])
			var vcenter := Vector2(CENTER_X, float(vault_y[idx]))
			var vtuck := sin(u * PI) * 0.78
			p.pelvis = vcenter + Vector2(0.0, 7.0).rotated(vang)
			p.body_lean = vang
			p.tucked = vtuck
			p.head_offset = Vector2(6.0, -43.0 + vtuck * 6.0).rotated(vang)
			p.head_tilt = vang * 0.9
			p.foot_l = p.pelvis + Vector2(-10.0, 21.0 - vtuck * 6.0).rotated(vang - 0.3)
			p.foot_r = p.pelvis + Vector2(10.0, 21.0 - vtuck * 6.0).rotated(vang + 0.3)
			p.foot_l_angle = vang
			p.foot_r_angle = vang
			p.cloak_angle = vang + 2.45
			p.cloak_flare = 1.46
			p.wave_phase = float(idx) * 1.35
			p.needle_origin = vcenter + Vector2(16.0, 0.0).rotated(vang)
			p.needle_angle = vang + 0.35
			p.needle_len = 58.0
			p.hand_front = p.needle_origin
			p.hand_back = vcenter + Vector2(-12.0, 4.0).rotated(vang)
			p.flourish_ring = 0.72 if idx in [1, 2, 3] else 0.30

		"harpoon_throw":
			# Archer bow-draw -> explosive silk-harpoon hurl
			if idx == 0:
				p.pelvis = Vector2(CENTER_X - 8.0, 251.0)
				p.body_lean = -0.24
				p.head_offset = Vector2(-2.0, -47.0)
				p.head_tilt = -0.08
				p.foot_l = Vector2(CENTER_X - 22.0, FOOT_BASELINE_Y)
				p.foot_r = Vector2(CENTER_X + 12.0, FOOT_BASELINE_Y)
				p.cloak_angle = 2.95
				p.cloak_flare = 1.12
				p.needle_origin = Vector2(CENTER_X - 12.0, 232.0)
				p.needle_angle = -0.06
				p.needle_len = 62.0
				p.hand_front = Vector2(CENTER_X + 16.0, 232.0)
				p.hand_back = Vector2(CENTER_X - 14.0, 233.0)
				p.harpoon_line = 0.25
			elif idx == 1:
				p.pelvis = Vector2(CENTER_X - 12.0, 250.0)
				p.body_lean = -0.34
				p.head_offset = Vector2(-4.0, -47.0)
				p.head_tilt = -0.10
				p.foot_l = Vector2(CENTER_X - 24.0, FOOT_BASELINE_Y)
				p.foot_r = Vector2(CENTER_X + 14.0, FOOT_BASELINE_Y)
				p.cloak_angle = 3.05
				p.cloak_flare = 1.24
				p.needle_origin = Vector2(CENTER_X - 18.0, 230.0)
				p.needle_angle = -0.04
				p.needle_len = 64.0
				p.hand_front = Vector2(CENTER_X + 20.0, 230.0)
				p.hand_back = Vector2(CENTER_X - 20.0, 231.0)
				p.harpoon_line = 0.45
			else:
				var reach := float(idx - 1) * 0.5
				p.pelvis = Vector2(CENTER_X + 8.0 + reach * 6.0, 250.0)
				p.body_lean = 0.36 + reach * 0.08
				p.head_offset = Vector2(16.0, -45.0)
				p.head_tilt = 0.18
				p.foot_l = Vector2(CENTER_X - 18.0, FOOT_BASELINE_Y)
				p.foot_r = Vector2(CENTER_X + 22.0, FOOT_BASELINE_Y)
				p.cloak_angle = 3.02
				p.cloak_flare = 1.35
				p.needle_origin = Vector2(CENTER_X + 42.0 + reach * 24.0, 230.0)
				p.needle_angle = -0.02
				p.needle_len = 66.0
				p.hand_front = Vector2(CENTER_X + 26.0, 232.0)
				p.hand_back = Vector2(CENTER_X + 4.0, 238.0)
				p.harpoon_line = 0.85 + reach * 0.15

		"harpoon_zip":
			var zip_wave := cyc * TAU
			var zip_bob := sin(zip_wave) * 2.0
			p.pelvis = Vector2(CENTER_X + 6.0, 232.0 + zip_bob)
			p.body_lean = 0.72
			p.head_offset = Vector2(24.0, -34.0 + zip_bob * 0.5)
			p.head_tilt = 0.42
			p.foot_l = Vector2(CENTER_X - 28.0, 244.0 + sin(zip_wave) * 2.5)
			p.foot_r = Vector2(CENTER_X - 18.0, 249.0 - sin(zip_wave) * 2.5)
			p.foot_l_angle = 0.78
			p.foot_r_angle = 0.74
			p.cloak_angle = PI + 0.04 * sin(zip_wave)
			p.cloak_flare = 1.52
			p.wave_phase = zip_wave * 1.5
			p.needle_origin = Vector2(CENTER_X + 28.0, 226.0 + zip_bob)
			p.needle_angle = 0.0
			p.needle_len = 66.0
			p.hand_front = Vector2(CENTER_X + 26.0, 227.0 + zip_bob)
			p.hand_back = Vector2(CENTER_X + 10.0, 231.0 + zip_bob)
			p.harpoon_line = 1.0
			p.speed_lines = 0.95

		"combo_finisher_3":
			var flare_mul := float(pal.cloak_flare)
			var swing_angles := [2.55, 1.85, -0.45, -1.65, -2.45, -0.25]
			var leans := [-0.28, -0.16, 0.42, 0.34, 0.18, 0.06]
			var lunge_x := [-8.0, -4.0, 12.0, 16.0, 10.0, 3.0]
			var sx: float = float(lunge_x[idx])
			p.pelvis = Vector2(CENTER_X + sx, 251.0)
			p.body_lean = float(leans[idx])
			p.head_offset = Vector2(6.0 + float(leans[idx]) * 24.0, -46.0)
			p.head_tilt = float(leans[idx]) * 0.65
			p.foot_l = Vector2(CENTER_X - 18.0 + sx * 0.5, FOOT_BASELINE_Y)
			p.foot_r = Vector2(CENTER_X + 18.0 + sx * 0.8, FOOT_BASELINE_Y)
			p.cloak_angle = 2.95 - float(leans[idx]) * 0.45
			p.cloak_flare = (1.15 + (0.32 if idx in [2, 3] else 0.08)) * flare_mul
			p.wave_phase = float(idx) * 1.15
			var n_ang: float = float(swing_angles[idx])
			p.needle_origin = Vector2(CENTER_X + sx + cos(n_ang) * 18.0, 234.0 + sin(n_ang) * 12.0)
			p.needle_angle = n_ang
			p.needle_len = 66.0 if normalize_crest_variant(crest_variant) != "wanderer" else 74.0
			p.hand_front = p.needle_origin
			p.hand_back = Vector2(CENTER_X + sx - 8.0, 240.0)
			if idx in [2, 3, 4]:
				p.slash_arc = 1.0 if idx == 2 else (0.82 if idx == 3 else 0.42)
				p.slash_angle = -0.12 if idx == 2 else (-0.48 if idx == 3 else -0.78)

		"crest_flourish":
			var twirl := cyc * TAU
			var sway_x := sin(twirl) * 4.0
			p.pelvis = Vector2(CENTER_X + sway_x * 0.5, 249.0 - sin(u * PI) * 3.0)
			p.body_lean = sin(twirl) * 0.14
			p.head_offset = Vector2(4.0 + sway_x * 0.6, -48.0)
			p.head_tilt = sin(twirl) * 0.10
			p.foot_l = Vector2(CENTER_X - 11.0, FOOT_BASELINE_Y)
			p.foot_r = Vector2(CENTER_X + 11.0, FOOT_BASELINE_Y)
			p.cloak_angle = 2.75 + 0.35 * sin(twirl)
			p.cloak_flare = 1.28 * float(pal.cloak_flare)
			p.wave_phase = twirl
			p.needle_origin = Vector2(CENTER_X + cos(twirl - 0.8) * 18.0, 230.0 + sin(twirl - 0.8) * 10.0)
			p.needle_angle = -1.2 + float(idx) * 0.75
			p.needle_len = 58.0
			p.hand_front = p.needle_origin
			p.hand_back = Vector2(CENTER_X - 12.0, 236.0)
			p.flourish_ring = 0.95 - 0.15 * absf(u - 0.5)

		"shrine_sit_enter":
			var sit_t := (float(idx) + 1.0) / float(total)
			p.seated = sit_t > 0.6
			p.pelvis = Vector2(CENTER_X, lerpf(250.0, 263.0, sit_t))
			p.body_lean = lerpf(0.0, 0.08, sit_t)
			p.head_offset = Vector2(4.0, lerpf(-48.0, -41.0, sit_t))
			p.head_tilt = lerpf(0.0, 0.22, sit_t)
			p.eye_squint = lerpf(0.25, 0.88, sit_t)
			p.foot_l = Vector2(CENTER_X - lerpf(12.0, 8.0, sit_t), FOOT_BASELINE_Y)
			p.foot_r = Vector2(CENTER_X + lerpf(12.0, 10.0, sit_t), FOOT_BASELINE_Y)
			p.cloak_angle = 2.65
			p.cloak_flare = lerpf(1.0, 0.82, sit_t)
			p.wave_phase = sit_t * 1.2
			p.needle_origin = Vector2(CENTER_X + lerpf(18.0, 6.0, sit_t), lerpf(242.0, 260.0, sit_t))
			p.needle_angle = lerpf(-0.35, 0.24, sit_t)
			p.needle_len = 52.0
			p.hand_front = Vector2(CENTER_X + 8.0, lerpf(242.0, 258.0, sit_t))
			p.hand_back = Vector2(CENTER_X - 6.0, lerpf(243.0, 258.0, sit_t))

		"shrine_sit_loop":
			var breath := sin(cyc * TAU)
			p.seated = true
			p.pelvis = Vector2(CENTER_X, 263.5 - breath * 1.4)
			p.body_lean = 0.09 - breath * 0.02
			p.head_offset = Vector2(5.0, -40.5 - breath * 1.6)
			p.head_tilt = 0.24 - breath * 0.03
			p.eye_squint = 0.92
			p.foot_l = Vector2(CENTER_X - 8.0, FOOT_BASELINE_Y)
			p.foot_r = Vector2(CENTER_X + 10.0, FOOT_BASELINE_Y)
			p.cloak_angle = 2.60 + breath * 0.05
			p.cloak_flare = 0.80 + breath * 0.04
			p.wave_phase = cyc * TAU
			p.needle_origin = Vector2(CENTER_X + 5.0, 261.0 - breath * 0.8)
			p.needle_angle = 0.25 + breath * 0.02
			p.needle_len = 52.0
			p.hand_front = Vector2(CENTER_X + 8.0, 258.5 - breath * 1.0)
			p.hand_back = Vector2(CENTER_X - 5.0, 259.0 - breath * 1.0)

		"shrine_sit_stand":
			var stand_t := (float(idx) + 1.0) / float(total)
			p.seated = stand_t < 0.45
			p.pelvis = Vector2(CENTER_X, lerpf(263.0, 250.0, stand_t))
			p.body_lean = lerpf(0.08, 0.0, stand_t)
			p.head_offset = Vector2(4.0, lerpf(-41.0, -48.0, stand_t))
			p.head_tilt = lerpf(0.22, 0.0, stand_t)
			p.eye_squint = lerpf(0.85, 0.0, stand_t)
			p.foot_l = Vector2(CENTER_X - lerpf(8.0, 12.0, stand_t), FOOT_BASELINE_Y)
			p.foot_r = Vector2(CENTER_X + lerpf(10.0, 12.0, stand_t), FOOT_BASELINE_Y)
			p.cloak_angle = 2.75
			p.cloak_flare = lerpf(0.82, 1.0, stand_t)
			p.wave_phase = stand_t * 1.5
			p.needle_origin = Vector2(CENTER_X + lerpf(6.0, 19.0, stand_t), lerpf(260.0, 241.0, stand_t))
			p.needle_angle = lerpf(0.24, -0.34, stand_t)
			p.needle_len = 54.0
			p.hand_front = Vector2(CENTER_X + lerpf(8.0, 14.0, stand_t), lerpf(258.0, 242.0, stand_t))
			p.hand_back = Vector2(CENTER_X - 7.0, lerpf(258.0, 243.0, stand_t))

	return p


static func _render_pose(img: Image, p: Dictionary) -> void:
	var pal: Dictionary = p.pal
	var pelvis: Vector2 = p.pelvis
	var lean: float = float(p.body_lean)
	var neck := pelvis + Vector2(0.0, -23.0).rotated(lean)
	var head_center := pelvis + (p.head_offset as Vector2)

	# 1. Background motion effects (flourish silk mandala, speed lines, harpoon taut thread)
	if float(p.speed_lines) > 0.01:
		_draw_speed_lines(img, pelvis, float(p.speed_lines), float(p.wave_phase))
	if float(p.flourish_ring) > 0.01:
		_draw_flourish_silk_ring(img, pelvis + Vector2(0.0, -14.0), float(p.flourish_ring), float(p.wave_phase), pal.accent)
	if float(p.harpoon_line) > 0.01:
		_draw_harpoon_silk_line(img, p.needle_origin, float(p.needle_angle), float(p.harpoon_line))

	# 2. Trailing crimson silk ribbons & inner crimson cape folds
	_draw_crimson_ribbons(img, neck, float(p.cloak_angle), float(p.cloak_flare), float(p.wave_phase), pal.cape_lit, pal.accent)
	_draw_billowing_cape(img, neck, lean, float(p.cloak_angle), float(p.cloak_flare), float(p.wave_phase), pal.cape_lit, pal.cape_mid, pal.cape_shadow, false)

	# 3. Back boot/leg & back cloth hand
	_draw_boot_leg(img, pelvis + Vector2(-4.0, 2.0).rotated(lean), p.foot_l, float(p.foot_l_angle), bool(p.seated), true)
	_draw_cloth_mitten(img, p.hand_back, 6.2, true)

	# 4. Lower pleated bone-linen tunic skirt
	_draw_linen_tunic(img, neck, pelvis, lean, bool(p.seated), float(p.tucked))

	# 5. Front boot/leg
	_draw_boot_leg(img, pelvis + Vector2(5.0, 2.0).rotated(lean), p.foot_r, float(p.foot_r_angle), bool(p.seated), false)

	# 6. Weathered slate-crimson outer shoulder mantle + knotted crimson flower brooch
	_draw_billowing_cape(img, neck, lean, float(p.cloak_angle), float(p.cloak_flare) * 0.82, float(p.wave_phase) + 0.5, COWL_LIT, COWL_MID, COWL_SHADOW, true)
	_draw_crimson_brooch(img, neck + Vector2(10.0, 3.0).rotated(lean * 0.5))

	# 7. Bone-white mask crown, cloth hood, top-knot & glowing amber visor eye
	_draw_doll_head(img, head_center, float(p.head_tilt), float(p.eye_squint))

	# 8. Silver-bright bone needle & front cloth hand
	_draw_bone_needle(img, p.needle_origin, float(p.needle_angle), float(p.needle_len), pal.accent)
	_draw_cloth_mitten(img, p.hand_front, 7.0, false)

	# 9. Foreground action effects (full-moon slash arc, 43° dive wind cone, skid ground sparks)
	if float(p.slash_arc) > 0.01:
		_draw_full_moon_slash(img, pelvis + Vector2(6.0, -16.0), float(p.slash_angle), float(pal.arc_radius), float(pal.arc_span), float(p.slash_arc), pal.slash_outer, pal.slash_inner)
	if bool(p.dive_cone):
		_draw_dive_wind_cone(img, p.needle_origin, float(p.needle_angle), float(p.needle_len), float(p.wave_phase))
	if bool(p.sparks):
		var tip: Vector2 = (p.needle_origin as Vector2) + Vector2.RIGHT.rotated(float(p.needle_angle)) * float(p.needle_len)
		_draw_skid_sparks(img, Vector2(tip.x, FOOT_BASELINE_Y), int(p.idx))


static func _draw_linen_tunic(img: Image, neck: Vector2, pelvis: Vector2, lean: float, seated: bool, tucked: float) -> void:
	var spread_w := 24.0 if not seated else 28.0
	var skirt_len := lerpf(21.0, 13.0, tucked) if not seated else 15.0
	var hem_center := pelvis + Vector2(0.0, skirt_len).rotated(lean)
	var perp := Vector2(1.0, 0.0).rotated(lean * 0.7)
	var poly := PackedVector2Array([
		neck + perp * -11.0,
		neck + perp * 12.0,
		hem_center + perp * spread_w,
		hem_center + perp * (spread_w * 0.35) + Vector2(0.0, 3.0).rotated(lean),
		hem_center + perp * (-spread_w * 0.25) + Vector2(0.0, 2.0).rotated(lean),
		hem_center + perp * -spread_w,
	])
	_fill_shaded_poly(img, poly, TUNIC_SHADOW, TUNIC_MID, TUNIC_LIT, true)
	# Subtle crimson pilgrim stitch seal on tunic hem
	var seal_c := hem_center + perp * 4.0 + Vector2(0.0, -6.0).rotated(lean)
	_stamp_disc(img, seal_c, 3.2, Color(0.76, 0.24, 0.24, 0.55))
	_stroke_poly_ink(img, poly, 1.55)


static func _draw_boot_leg(img: Image, hip: Vector2, foot: Vector2, foot_angle: float, seated: bool, is_back: bool) -> void:
	var lit := BOOT_LIT.darkened(0.16) if is_back else BOOT_LIT
	var shd := BOOT_SHADOW.darkened(0.14) if is_back else BOOT_SHADOW
	if seated:
		var fold := Vector2(foot.x, FOOT_BASELINE_Y - 4.5)
		var sole_poly := PackedVector2Array([
			hip + Vector2(-5.0, 0.0),
			hip + Vector2(6.0, 0.0),
			Vector2(fold.x + 11.0, FOOT_BASELINE_Y - 3.0),
			Vector2(fold.x + 10.0, FOOT_BASELINE_Y + 0.5),
			Vector2(fold.x - 9.0, FOOT_BASELINE_Y + 0.5),
			Vector2(fold.x - 10.0, FOOT_BASELINE_Y - 4.0),
		])
		_fill_shaded_poly(img, sole_poly, shd, shd.lerp(lit, 0.55), lit, false)
		_stroke_poly_ink(img, sole_poly, 1.45)
		return
	var dir := (foot - hip)
	var dist := maxf(4.0, dir.length())
	var nrm := Vector2(-dir.y, dir.x) / dist
	var toe := Vector2(10.5, 0.0).rotated(foot_angle)
	var heel := Vector2(-7.5, 0.0).rotated(foot_angle)
	var up := Vector2(0.0, -6.5).rotated(foot_angle)
	var boot_base := foot
	if absf(foot.y - FOOT_BASELINE_Y) < 1.5 and absf(foot_angle) < 0.32:
		# Flat grounded sole support right on y ≈ 279
		var poly_grounded := PackedVector2Array([
			hip - nrm * 5.8,
			hip + nrm * 5.8,
			Vector2(foot.x + 6.5, foot.y - 7.0),
			Vector2(foot.x + 10.5, FOOT_BASELINE_Y - 1.5),
			Vector2(foot.x + 9.5, FOOT_BASELINE_Y + 0.6),
			Vector2(foot.x - 8.5, FOOT_BASELINE_Y + 0.6),
			Vector2(foot.x - 8.5, foot.y - 6.0),
		])
		_fill_shaded_poly(img, poly_grounded, shd, shd.lerp(lit, 0.5), lit, false)
		_stroke_poly_ink(img, poly_grounded, 1.5)
	else:
		var poly_air := PackedVector2Array([
			hip - nrm * 5.5,
			hip + nrm * 5.5,
			boot_base + up + toe * 0.7,
			boot_base + toe,
			boot_base + heel,
			boot_base + up + heel * 0.8,
		])
		_fill_shaded_poly(img, poly_air, shd, shd.lerp(lit, 0.5), lit, false)
		_stroke_poly_ink(img, poly_air, 1.5)


static func _draw_billowing_cape(
	img: Image,
	neck: Vector2,
	lean: float,
	cloak_angle: float,
	flare: float,
	wave_phase: float,
	lit_col: Color,
	mid_col: Color,
	shd_col: Color,
	outer_cowl: bool
) -> void:
	var base_len := (48.0 if outer_cowl else 64.0) * flare
	var dir := Vector2.RIGHT.rotated(cloak_angle)
	var perp := Vector2(-dir.y, dir.x)
	var w1 := sin(wave_phase) * 7.5 * flare
	var w2 := cos(wave_phase + 1.1) * 9.0 * flare
	var shoulder_front := neck + Vector2(11.0, 2.0).rotated(lean * 0.5)
	var shoulder_top := neck + Vector2(-8.0, -5.0).rotated(lean * 0.4)
	var tip_upper := neck + dir * (base_len * 0.95) + perp * (-14.0 * flare + w1)
	var notch := neck + dir * (base_len * 0.68) + perp * (1.0 + w1 * 0.4)
	var tip_lower := neck + dir * (base_len * 1.06) + perp * (15.0 * flare + w2)
	var hem_front := neck + Vector2(8.0, 16.0 if outer_cowl else 22.0).rotated(lean * 0.6)
	var poly := PackedVector2Array([
		shoulder_top,
		shoulder_front,
		hem_front,
		tip_lower,
		notch,
		tip_upper,
	])
	_fill_shaded_poly(img, poly, shd_col, mid_col, lit_col, false)
	if outer_cowl:
		# Hand-stitched crimson thread dashes along cowl hem
		for s in range(4):
			var st := float(s + 1) / 5.0
			var sp := hem_front.lerp(tip_lower, st) + Vector2(0.0, -2.0)
			_stamp_disc(img, sp, 1.2, Color(0.86, 0.34, 0.24, 0.85))
	_stroke_poly_ink(img, poly, 1.55)


static func _draw_crimson_ribbons(img: Image, neck: Vector2, cloak_angle: float, flare: float, wave_phase: float, ribbon_col: Color, accent_col: Color) -> void:
	var dir := Vector2.RIGHT.rotated(cloak_angle)
	var perp := Vector2(-dir.y, dir.x)
	for r_idx in range(2):
		var length := (76.0 if r_idx == 0 else 58.0) * clampf(flare, 0.85, 1.55)
		var phase_off := float(r_idx) * 1.7
		var p0 := neck + Vector2(-6.0, -2.0 + float(r_idx) * 5.0)
		var p1 := p0 + dir * (length * 0.36) + perp * (sin(wave_phase + phase_off) * 12.0 - 8.0 + float(r_idx) * 10.0)
		var p2 := p0 + dir * (length * 0.72) + perp * (cos(wave_phase + phase_off + 0.8) * 15.0 - 4.0 + float(r_idx) * 12.0)
		var p3 := p0 + dir * length + perp * (sin(wave_phase * 1.2 + phase_off + 1.8) * 14.0 + float(r_idx) * 8.0)
		var col := ribbon_col if r_idx == 0 else ribbon_col.lerp(accent_col, 0.45)
		_draw_bezier_ribbon(img, p0, p1, p2, p3, 3.1 if r_idx == 0 else 2.3, 0.9, col, INK_OUTLINE)


static func _draw_crimson_brooch(img: Image, center: Vector2) -> void:
	for k in range(4):
		var ang := float(k) * PI * 0.5 + 0.4
		var petal := center + Vector2(cos(ang), sin(ang)) * 3.4
		_stamp_disc(img, petal, 3.4, INK_OUTLINE)
		_stamp_disc(img, petal, 2.3, CRIMSON_LIT if k < 2 else CRIMSON_MID)
	_stamp_disc(img, center, 2.0, Color(0.96, 0.62, 0.42, 1.0))


static func _draw_doll_head(img: Image, center: Vector2, tilt: float, eye_squint: float) -> void:
	# 1. Twin knotted cloth buns behind crown
	var knot_base := center + Vector2(-22.0, -22.0).rotated(tilt)
	for b in range(2):
		var bpos := knot_base + Vector2(float(b) * 11.0 - 4.0, -float(b) * 5.0).rotated(tilt)
		var br := 10.5 if b == 1 else 9.0
		_stamp_disc(img, bpos, br + 1.6, INK_OUTLINE)
		_stamp_disc(img, bpos, br, MASK_SHADOW.lerp(MASK_MID, 0.55))
		_stamp_disc(img, bpos + Vector2(1.5, -2.0).rotated(tilt), br * 0.65, MASK_LIT)

	# 2. Dark visor cavity + glowing warm amber-gold eye slit
	var visor_c := center + Vector2(12.0, 5.0).rotated(tilt)
	var visor_poly := PackedVector2Array([
		visor_c + Vector2(-14.0, -7.0).rotated(tilt),
		visor_c + Vector2(14.0, -5.0).rotated(tilt),
		visor_c + Vector2(11.0, 9.0).rotated(tilt),
		visor_c + Vector2(-12.0, 8.0).rotated(tilt),
	])
	_fill_shaded_poly(img, visor_poly, VISOR_DARK, VISOR_DARK, VISOR_DARK.lightened(0.08), false)
	_stroke_poly_ink(img, visor_poly, 1.4)

	var eye_l := visor_c + Vector2(-2.0, 1.5).rotated(tilt)
	var eye_r := visor_c + Vector2(11.5, 0.5).rotated(tilt)
	var eye_thick := lerpf(2.6, 0.95, clampf(eye_squint, 0.0, 1.0))
	_draw_tapered_segment(img, eye_l, eye_r, eye_thick + 1.6, eye_thick + 0.8, Color(EYE_GLOW.r, EYE_GLOW.g, EYE_GLOW.b, 0.45))
	_draw_tapered_segment(img, eye_l, eye_r, eye_thick, eye_thick * 0.65, EYE_GLOW)
	_draw_tapered_segment(img, eye_l.lerp(eye_r, 0.2), eye_l.lerp(eye_r, 0.82), eye_thick * 0.55, eye_thick * 0.4, EYE_CORE)

	# 3. Sculpted Bone-White Mask Crown & Pilgrim Cloth Hood (thread_doll_v1 signature silhouette)
	var hood_poly := PackedVector2Array([
		center + Vector2(-31.0, 6.0).rotated(tilt),
		center + Vector2(-24.0, -16.0).rotated(tilt),
		center + Vector2(-6.0, -28.0).rotated(tilt),
		center + Vector2(15.0, -24.0).rotated(tilt),
		center + Vector2(29.0, -7.0).rotated(tilt),
		center + Vector2(27.0, -1.0).rotated(tilt),
		center + Vector2(7.0, 2.0).rotated(tilt),
		center + Vector2(-10.0, 14.0).rotated(tilt),
		center + Vector2(-25.0, 13.0).rotated(tilt),
	])
	_fill_shaded_poly(img, hood_poly, MASK_SHADOW, MASK_MID, MASK_LIT, true)
	# Bone-white brow crown crest highlight & stitched hood seam
	var seam_a := center + Vector2(11.0, -22.0).rotated(tilt)
	var seam_b := center + Vector2(-9.0, 8.0).rotated(tilt)
	_draw_tapered_segment(img, seam_a, seam_b, 1.3, 1.1, INK_OUTLINE)
	for t_i in range(4):
		var st := float(t_i + 1) / 5.0
		var sp := seam_a.lerp(seam_b, st)
		var sn := Vector2(2.4, 1.2).rotated(tilt)
		_draw_tapered_segment(img, sp - sn, sp + sn, 0.9, 0.9, INK_OUTLINE)
	_stroke_poly_ink(img, hood_poly, 1.7)


static func _draw_cloth_mitten(img: Image, center: Vector2, radius: float, is_back: bool) -> void:
	var lit := TUNIC_LIT.darkened(0.14) if is_back else MASK_LIT
	var mid := TUNIC_MID.darkened(0.14) if is_back else TUNIC_LIT
	_stamp_disc(img, center, radius + 1.5, INK_OUTLINE)
	_stamp_disc(img, center, radius, mid)
	_stamp_disc(img, center + Vector2(-1.2, -1.6), radius * 0.62, lit)


static func _draw_bone_needle(img: Image, origin: Vector2, angle: float, length: float, accent_col: Color) -> void:
	var dir := Vector2.RIGHT.rotated(angle)
	var perp := Vector2(-dir.y, dir.x)
	var pommel := origin - dir * 11.0
	var guard := origin + dir * 5.0
	var tip := origin + dir * length

	# Pommel eyelet silk loop
	var tail_end := pommel - dir * 10.0 + perp * 5.0
	_draw_tapered_segment(img, pommel, tail_end, 1.8, 0.8, accent_col)
	_stamp_disc(img, pommel, 3.6, INK_OUTLINE)
	_stamp_disc(img, pommel, 2.2, HILT_BRONZE)

	# Bronze grip & cross-collar
	_draw_tapered_segment(img, pommel, guard, 4.4, 4.8, INK_OUTLINE)
	_draw_tapered_segment(img, pommel, guard, 2.8, 3.2, HILT_BRONZE)

	# Tapered silver-bright bone needle blade with ink outline & specular spine
	var blade_poly := PackedVector2Array([
		guard + perp * -4.2,
		guard + dir * (length * 0.28) + perp * -3.1,
		tip,
		guard + dir * (length * 0.28) + perp * 3.1,
		guard + perp * 4.2,
	])
	_fill_shaded_poly(img, blade_poly, NEEDLE_SHADOW, NEEDLE_SILVER, NEEDLE_SPECULAR, false)
	_stroke_poly_ink(img, blade_poly, 1.35)
	_draw_tapered_segment(img, guard + dir * 2.0, tip - dir * 2.0, 1.5, 0.6, NEEDLE_SPECULAR)


static func _draw_full_moon_slash(
	img: Image,
	center: Vector2,
	mid_angle: float,
	radius: float,
	span: float,
	intensity: float,
	outer_col: Color,
	inner_col: Color
) -> void:
	var steps := 36
	var start_a := mid_angle - span * 0.5
	var prev_outer := Vector2.ZERO
	var prev_inner := Vector2.ZERO
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var ang := start_a + span * u
		var env := sin(u * PI)
		var thick := (15.0 * intensity) * pow(maxf(0.0, env), 0.72)
		var r_out := radius + thick * 0.45
		var r_in := radius - thick * 0.55
		var dir := Vector2(cos(ang), sin(ang))
		var p_out := center + dir * r_out
		var p_in := center + dir * r_in
		if i > 0 and thick > 0.6:
			var seg_poly := PackedVector2Array([prev_in_pt(prev_inner), prev_outer, p_out, p_in])
			var c_out := Color(outer_col.r, outer_col.g, outer_col.b, outer_col.a * intensity * clampf(env * 1.25, 0.2, 1.0))
			var c_in := Color(inner_col.r, inner_col.g, inner_col.b, inner_col.a * intensity * clampf(env * 1.3, 0.25, 1.0))
			_fill_shaded_poly(img, seg_poly, c_out, c_out.lerp(c_in, 0.55), c_in, false)
			_draw_tapered_segment(img, prev_outer, p_outer_clamped(p_out), 1.3 * env, 1.3 * env, Color(0.12, 0.08, 0.10, 0.72 * intensity))
		prev_outer = p_out
		prev_inner = p_in


static func prev_in_pt(v: Vector2) -> Vector2:
	return v


static func p_outer_clamped(v: Vector2) -> Vector2:
	return v


static func _draw_dive_wind_cone(img: Image, origin: Vector2, angle: float, length: float, phase: float) -> void:
	var dir := Vector2.RIGHT.rotated(angle)
	var perp := Vector2(-dir.y, dir.x)
	var tip := origin + dir * (length + 8.0)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var wing: Vector2 = tip - dir * 56.0 + perp * (side * (18.0 + sin(phase) * 3.0))
		_draw_tapered_segment(img, tip, wing, 2.4, 0.7, Color(1.0, 0.95, 0.92, 0.86))
		var inner_wing: Vector2 = tip - dir * 42.0 + perp * (side * 9.5)
		_draw_tapered_segment(img, tip - dir * 4.0, inner_wing, 1.8, 0.6, Color(0.92, 0.22, 0.31, 0.78))


static func _draw_harpoon_silk_line(img: Image, origin: Vector2, angle: float, reach_ratio: float) -> void:
	var dir := Vector2.RIGHT.rotated(angle)
	var far := origin + dir * lerpf(72.0, 156.0, clampf(reach_ratio, 0.0, 1.0))
	far.x = clampf(far.x, 8.0, float(CANVAS_SIZE - 8))
	far.y = clampf(far.y, 8.0, float(CANVAS_SIZE - 8))
	_draw_tapered_segment(img, origin, far, 3.2, 2.0, Color(0.90, 0.22, 0.31, 0.48))
	_draw_tapered_segment(img, origin, far, 1.5, 1.1, Color(1.0, 0.96, 0.90, 0.95))


static func _draw_speed_lines(img: Image, center: Vector2, strength: float, phase: float) -> void:
	var offsets := [Vector2(-42.0, -28.0), Vector2(-54.0, -8.0), Vector2(-38.0, 12.0)]
	for i in range(offsets.size()):
		var jitter := sin(phase + float(i) * 2.1) * 8.0
		var a: Vector2 = center + (offsets[i] as Vector2) + Vector2(jitter, 0.0)
		var b := a - Vector2(36.0 * strength + float(i) * 8.0, 0.0)
		var col := Color(1.0, 0.94, 0.88, 0.42 * strength) if i != 1 else Color(0.91, 0.23, 0.31, 0.48 * strength)
		_draw_tapered_segment(img, a, b, 1.6, 0.5, col)


static func _draw_flourish_silk_ring(img: Image, center: Vector2, strength: float, phase: float, accent: Color) -> void:
	var steps := 28
	var prev := Vector2.ZERO
	for i in range(steps + 1):
		var t := float(i) / float(steps) * TAU + phase * 0.6
		var pt := center + Vector2(cos(t) * 44.0, sin(t * 2.0) * 18.0 - 6.0 * cos(t))
		if i > 0:
			var a_mul := (0.35 + 0.65 * (0.5 + 0.5 * sin(t + phase))) * strength
			_draw_tapered_segment(img, prev, pt, 2.1, 1.5, Color(accent.r, accent.g, accent.b, a_mul * 0.82))
		prev = pt


static func _draw_skid_sparks(img: Image, ground_pt: Vector2, idx: int) -> void:
	var dirs := [Vector2(-18.0, -14.0), Vector2(-28.0, -22.0), Vector2(-12.0, -26.0), Vector2(10.0, -12.0)]
	for i in range(dirs.size()):
		var scale_f := 0.75 + 0.22 * float((idx + i) % 3)
		var d: Vector2 = (dirs[i] as Vector2) * scale_f
		var p0 := ground_pt + Vector2(float(i - 1) * 2.0, -1.0)
		var p1 := p0 + d
		_draw_tapered_segment(img, p0, p1, 2.2, 0.7, Color(1.0, 0.56, 0.20, 0.92))
		_draw_tapered_segment(img, p0, p0.lerp(p1, 0.55), 1.4, 0.8, Color(1.0, 0.95, 0.68, 0.98))


static func _draw_bezier_ribbon(
	img: Image,
	p0: Vector2,
	p1: Vector2,
	p2: Vector2,
	p3: Vector2,
	r_start: float,
	r_end: float,
	fill_col: Color,
	ink_col: Color
) -> void:
	var steps := 22
	var prev := p0
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		var cur := omt * omt * omt * p0 + 3.0 * omt * omt * t * p1 + 3.0 * omt * t * t * p2 + t * t * t * p3
		var r0 := lerpf(r_start, r_end, float(i - 1) / float(steps))
		var r1 := lerpf(r_start, r_end, t)
		_draw_tapered_segment(img, prev, cur, r0 + 1.25, r1 + 1.05, ink_col)
		prev = cur
	prev = p0
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		var cur := omt * omt * omt * p0 + 3.0 * omt * omt * t * p1 + 3.0 * omt * t * t * p2 + t * t * t * p3
		var r0 := lerpf(r_start, r_end, float(i - 1) / float(steps))
		var r1 := lerpf(r_start, r_end, t)
		_draw_tapered_segment(img, prev, cur, r0, r1, fill_col)
		prev = cur


static func _fill_shaded_poly(
	img: Image,
	poly: PackedVector2Array,
	shd_col: Color,
	mid_col: Color,
	lit_col: Color,
	cloth_grain: bool
) -> void:
	var n := poly.size()
	if n < 3:
		return
	var min_y := float(CANVAS_SIZE)
	var max_y := 0.0
	for pt in poly:
		min_y = minf(min_y, pt.y)
		max_y = maxf(max_y, pt.y)
	var y0 := clampi(int(floor(min_y)), 0, CANVAS_SIZE - 1)
	var y1 := clampi(int(ceil(max_y)), 0, CANVAS_SIZE - 1)
	var span_h := maxf(1.0, max_y - min_y)
	var xs: Array[float] = []
	for y in range(y0, y1 + 1):
		xs.clear()
		var scan_y := float(y) + 0.5
		var prev := poly[n - 1]
		for i in range(n):
			var cur := poly[i]
			if (cur.y <= scan_y and prev.y > scan_y) or (prev.y <= scan_y and cur.y > scan_y):
				var frac := (scan_y - cur.y) / (prev.y - cur.y)
				xs.append(cur.x + frac * (prev.x - cur.x))
			prev = cur
		xs.sort()
		var v_ratio := clampf((scan_y - min_y) / span_h, 0.0, 1.0)
		var pair_idx := 0
		while pair_idx + 1 < xs.size():
			var xa := clampi(int(floor(xs[pair_idx])), 0, CANVAS_SIZE - 1)
			var xb := clampi(int(ceil(xs[pair_idx + 1])), 0, CANVAS_SIZE - 1)
			var total_w := xb - xa + 1
			if total_w > 0:
				var c_shd := shd_col.darkened(0.05 * v_ratio)
				var c_mid := mid_col.darkened(0.04 * v_ratio)
				var c_lit := lit_col.darkened(0.03 * v_ratio)
				if cloth_grain and ((y & 3) == 1):
					c_mid = c_mid.darkened(0.03)
				if c_mid.a >= 0.995 and total_w >= 6:
					var w_shd := maxi(1, int(float(total_w) * 0.28))
					var w_lit := maxi(1, int(float(total_w) * 0.26))
					var w_mid := maxi(1, total_w - w_shd - w_lit)
					img.fill_rect(Rect2i(xa, y, w_shd, 1), c_shd)
					img.fill_rect(Rect2i(xa + w_shd, y, w_mid, 1), c_mid)
					img.fill_rect(Rect2i(xa + w_shd + w_mid, y, total_w - w_shd - w_mid, 1), c_lit)
				else:
					for x in range(xa, xb + 1):
						var u_x := float(x - xa) / float(maxi(1, total_w - 1))
						var col := c_shd if u_x < 0.28 else (c_mid if u_x < 0.74 else c_lit)
						_blend_px(img, x, y, col)
			pair_idx += 2


static func _stroke_poly_ink(img: Image, poly: PackedVector2Array, base_radius: float) -> void:
	var n := poly.size()
	if n < 2:
		return
	for i in range(n):
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var r_a := base_radius * (0.92 if (i & 1) == 0 else 1.08)
		var r_b := base_radius * (1.08 if (i & 1) == 0 else 0.92)
		_draw_tapered_segment(img, a, b, r_a, r_b, INK_OUTLINE)


static func _draw_tapered_segment(img: Image, a: Vector2, b: Vector2, r_a: float, r_b: float, col: Color) -> void:
	var dist := a.distance_to(b)
	var steps := maxi(1, int(ceil(dist / 0.9)))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		_stamp_disc(img, a.lerp(b, t), lerpf(r_a, r_b, t), col)


static func _stamp_disc(img: Image, center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.05 or col.a <= 0.005:
		return
	var reach := radius + 0.65
	var x0 := clampi(int(floor(center.x - reach)), 0, CANVAS_SIZE - 1)
	var x1 := clampi(int(ceil(center.x + reach)), 0, CANVAS_SIZE - 1)
	var y0 := clampi(int(floor(center.y - reach)), 0, CANVAS_SIZE - 1)
	var y1 := clampi(int(ceil(center.y + reach)), 0, CANVAS_SIZE - 1)
	var r_inner := maxf(0.0, radius - 0.55)
	var r_inner_sq := r_inner * r_inner
	var r_outer_sq := reach * reach
	var denom := maxf(0.001, reach - r_inner)
	for y in range(y0, y1 + 1):
		var dy := float(y) + 0.5 - center.y
		var dy2 := dy * dy
		for x in range(x0, x1 + 1):
			var dx := float(x) + 0.5 - center.x
			var d2 := dx * dx + dy2
			if d2 >= r_outer_sq:
				continue
			var alpha := col.a
			if d2 > r_inner_sq:
				var d := sqrt(d2)
				alpha *= clampf((reach - d) / denom, 0.0, 1.0)
			_blend_px(img, x, y, Color(col.r, col.g, col.b, alpha))


static func _blend_px(img: Image, x: int, y: int, src: Color) -> void:
	if src.a <= 0.004:
		return
	if src.a >= 0.996:
		img.set_pixel(x, y, src)
		return
	var dst := img.get_pixel(x, y)
	if dst.a <= 0.004:
		img.set_pixel(x, y, src)
		return
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.0001:
		return
	var inv := 1.0 - src.a
	img.set_pixel(
		x,
		y,
		Color(
			(src.r * src.a + dst.r * dst.a * inv) / out_a,
			(src.g * src.a + dst.g * dst.a * inv) / out_a,
			(src.b * src.a + dst.b * dst.a * inv) / out_a,
			out_a
		)
	)
