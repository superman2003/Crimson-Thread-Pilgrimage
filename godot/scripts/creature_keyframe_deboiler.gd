extends RefCounted
## Traditional hand-drawn 2s/3s keyframe quantization & combat anticipation-hold
## deboiler for all 46 creature species (40 regular + 6 bosses).
##
## Design invariants:
## - Never mutates SpriteFrames frame counts, frame weights, speed_scale, or
##   character_loop_entries.json.
## - Never overrides paused sprites, turn/brake transition gestures, hurt/death
##   reactions, or non-physics test fixtures calling set_frame_and_progress().
## - During active live stepping (_physics_process):
##   * Patrol / Idle: crisp 12.0–15.0 Hz staircase sampling onto authored even
##     key-pose drawings (eliminating 36–72 Hz AI in-between jelly boiling).
##   * Windup: rapid ease-out coil into extreme key-pose Anticipation Hold across
##     the final 40% of windup tension before strike release.
##   * Active: zero-delay first-beat snap onto primary burst strike frame, then
##     crisp 15.0 Hz key-pose follow-through.
##   * Recover: damped 12.5 Hz stepped settle back to guard/idle.

const MIN_PATROL_HZ := 12.0
const MAX_PATROL_HZ := 15.0
const WINDUP_COIL_HZ := 14.0
const ACTIVE_FOLLOW_HZ := 15.0
const RECOVER_SETTLE_HZ := 12.5
const ANTICIPATION_HOLD_START := 0.60
const ACTIVE_BURST_HOLD_END := 0.28

const PASSTHROUGH_CLIPS := {
	"turn": true,
	"brake": true,
	"hurt": true,
	"death": true,
	"dead": true,
	"hit": true,
	"phase": true,
}

var step_hz := 12.5
var _loop_clock := 0.0
var _entry_phase := 0.0
var _tracked_anim: StringName = &""
var _pose_role := ""
var _phase_duration := 0.30
var _phase_elapsed := 0.0
var _anticipation_hold := false
var _active_burst_snap := false
var _applying := false
var _locked_process_frame := -1
var _locked_anim: StringName = &""
var _locked_frame := -1
var _quantized_frame := 0
var _distinct_steps := 0


func attach(actor: Node) -> void:
	if actor == null or actor.get("animated_sprite") == null:
		return
	var sprite := actor.get("animated_sprite") as AnimatedSprite2D
	if sprite == null:
		return
	var cb := Callable(self, "_on_sprite_frame_changed").bind(actor)
	if not sprite.frame_changed.is_connected(cb):
		sprite.frame_changed.connect(cb)
	step_hz = compute_patrol_step_hz(actor, "idle")
	actor.set("deboil_step_hz", step_hz)


static func strip_direction_suffix(anim_name: String) -> String:
	return anim_name.trim_suffix("_left").trim_suffix("_right")


static func compute_patrol_step_hz(actor: Node, anim_base: String) -> float:
	var is_boss := bool(actor.get("is_boss"))
	var weight := String(actor.get("weight_class"))
	var loco := String(actor.get("locomotion"))
	var base_hz := 12.5
	if anim_base in ["walk", "move", "backstep"]:
		if is_boss or weight == "heavy":
			base_hz = 12.5
		elif loco == "flight" or weight == "light":
			base_hz = 14.5
		else:
			base_hz = 13.5
		var sprite := actor.get("animated_sprite") as AnimatedSprite2D
		var rate_scale := sprite.speed_scale if sprite != null else 1.0
		# Modulate subtly with actual stride speed while staying strictly within 12–15 Hz.
		base_hz = clampf(base_hz * lerpf(0.94, 1.04, clampf((rate_scale - 0.5) / 1.0, 0.0, 1.0)), MIN_PATROL_HZ, MAX_PATROL_HZ)
	else:
		if is_boss or weight == "heavy":
			base_hz = 12.0
		elif loco == "flight":
			base_hz = 13.5
		elif weight == "light":
			base_hz = 13.0
		else:
			base_hz = 12.5
	return clampf(base_hz, MIN_PATROL_HZ, MAX_PATROL_HZ)


static func keyframe_stride_for_count(count: int) -> int:
	if count >= 28:
		return 4
	if count >= 8:
		return 2
	return 1


static func snap_to_key_index(raw_index: int, count: int, stride: int) -> int:
	if count <= 1:
		return 0
	if stride <= 1:
		return clampi(raw_index, 0, count - 1)
	var max_even := ((count - 1) / stride) * stride
	var snapped := (clampi(raw_index, 0, count - 1) / stride) * stride
	return clampi(snapped, 0, max_even)


func is_anticipation_hold(actor: Node) -> bool:
	if actor == null:
		return false
	if String(actor.get("state")) != "windup":
		return false
	if bool(actor.get("pose_holding_charge")):
		return true
	return _anticipation_hold


func is_active_burst_snap(actor: Node) -> bool:
	if actor == null or String(actor.get("state")) != "active":
		return false
	return _active_burst_snap


func quantized_frame() -> int:
	return _quantized_frame


func distinct_step_count() -> int:
	return _distinct_steps


func on_set_animation(actor: Node, animation_name: String, restart: bool) -> void:
	if actor == null:
		return
	var base := strip_direction_suffix(animation_name)
	if PASSTHROUGH_CLIPS.has(base):
		_clear_render_lock()
		_anticipation_hold = false
		_active_burst_snap = false
		return
	var sprite := actor.get("animated_sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim := sprite.animation
	if anim != _tracked_anim or restart:
		_tracked_anim = anim
		_loop_clock = 0.0
		var count := maxi(1, sprite.sprite_frames.get_frame_count(anim))
		_entry_phase = clampf(float(sprite.frame) / float(count), 0.0, 0.999)
		_quantized_frame = sprite.frame
	if base in ["idle", "walk", "move", "backstep", "ready_settle"]:
		_pose_role = ""
		_anticipation_hold = false
		_active_burst_snap = false
		step_hz = compute_patrol_step_hz(actor, base)
		actor.set("deboil_step_hz", step_hz)


func on_pose_sprite(actor: Node, pose_name: String, command: Dictionary = {}) -> void:
	if actor == null:
		return
	_clear_render_lock()
	_anticipation_hold = false
	_active_burst_snap = false
	_phase_elapsed = 0.0
	if pose_name in ["windup", "active", "recover"]:
		_pose_role = pose_name
		var cmd_dur := float(command.get(pose_name, -1.0))
		var timer_dur := float(actor.get("state_timer")) if actor.get("state_timer") != null else 0.30
		if cmd_dur > 0.0:
			_phase_duration = maxf(0.04, cmd_dur)
		elif is_finite(timer_dur) and timer_dur > 0.0:
			_phase_duration = maxf(0.04, timer_dur)
		else:
			_phase_duration = 0.30
		match pose_name:
			"windup":
				step_hz = WINDUP_COIL_HZ
			"active":
				step_hz = ACTIVE_FOLLOW_HZ
			"recover":
				step_hz = RECOVER_SETTLE_HZ
		actor.set("deboil_step_hz", step_hz)
	else:
		_pose_role = ""
		var base := strip_direction_suffix(pose_name)
		if not PASSTHROUGH_CLIPS.has(base):
			step_hz = compute_patrol_step_hz(actor, base)
			actor.set("deboil_step_hz", step_hz)
	var sprite := actor.get("animated_sprite") as AnimatedSprite2D
	if sprite != null and sprite.sprite_frames != null:
		_tracked_anim = sprite.animation
		_loop_clock = 0.0
		var count := maxi(1, sprite.sprite_frames.get_frame_count(sprite.animation))
		_entry_phase = clampf(float(sprite.frame) / float(count), 0.0, 0.999)
		_quantized_frame = sprite.frame


func _clear_render_lock() -> void:
	_locked_process_frame = -1
	_locked_anim = &""
	_locked_frame = -1


func _eligible(actor: Node) -> bool:
	if actor == null or not bool(actor.get("original_visual")):
		return false
	if bool(actor.get("dying")) or actor.is_queued_for_deletion() or bool(actor.get("combat_visuals_paused")):
		return false
	if actor.has_method("world_residency_active") and not bool(actor.call("world_residency_active")):
		return false
	if float(actor.get("phase_pause")) > 0.0 or float(actor.get("hurt_pose_timer")) > 0.0:
		return false
	var transitions: Variant = actor.get("motion_transitions")
	if transitions != null and not StringName(transitions.get("active")).is_empty():
		return false
	var sprite := actor.get("animated_sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return false
	var anim := sprite.animation
	if not sprite.sprite_frames.has_animation(anim):
		return false
	var base := strip_direction_suffix(String(anim))
	if PASSTHROUGH_CLIPS.has(base):
		return false
	if not sprite.is_playing() and not bool(actor.get("pose_holding_charge")):
		return false
	return sprite.sprite_frames.get_frame_count(anim) >= 2


func step(actor: Node, delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or not _eligible(actor):
		if actor != null and String(actor.get("state")) != "windup":
			_anticipation_hold = false
		if actor != null and String(actor.get("state")) != "active":
			_active_burst_snap = false
		_clear_render_lock()
		return

	var sprite := actor.get("animated_sprite") as AnimatedSprite2D
	var frames := sprite.sprite_frames
	var anim := sprite.animation
	var count := frames.get_frame_count(anim)
	var base := strip_direction_suffix(String(anim))
	var actor_state := String(actor.get("state"))

	if anim != _tracked_anim:
		_tracked_anim = anim
		_loop_clock = 0.0
		_entry_phase = clampf(float(sprite.frame) / float(count), 0.0, 0.999)

	var target_frame := sprite.frame
	if actor_state == "windup":
		_active_burst_snap = false
		target_frame = _compute_windup_frame(actor, sprite, count, delta)
	elif actor_state == "active":
		_anticipation_hold = false
		if _pose_role == "windup":
			target_frame = _compute_windup_frame(actor, sprite, count, delta)
		else:
			target_frame = _compute_active_frame(actor, count, delta)
	elif actor_state == "recover":
		_anticipation_hold = false
		_active_burst_snap = false
		target_frame = _compute_recover_frame(actor, count, delta)
	else:
		_anticipation_hold = false
		_active_burst_snap = false
		target_frame = _compute_patrol_loop_frame(actor, sprite, anim, base, count, delta)

	target_frame = clampi(target_frame, 0, count - 1)
	if target_frame != _quantized_frame:
		_distinct_steps += 1
		_quantized_frame = target_frame

	actor.set("deboil_step_hz", step_hz)
	_apply_quantized_frame(sprite, anim, target_frame)


func _compute_patrol_loop_frame(
	actor: Node,
	sprite: AnimatedSprite2D,
	anim: StringName,
	base: String,
	count: int,
	delta: float
) -> int:
	step_hz = compute_patrol_step_hz(actor, base)
	var rate_scale := clampf(absf(sprite.speed_scale), 0.20, 2.50)
	_loop_clock += delta * rate_scale
	var natural_sec := float(actor.call("_animation_seconds", String(anim))) if actor.has_method("_animation_seconds") else (float(count) / maxf(1.0, frames_fps(sprite, anim)))
	natural_sec = maxf(0.08, natural_sec)
	# Quantize elapsed time onto the 12–15 Hz hand-drawn 2s/3s hold grid.
	var quantized_t: float = floorf(_loop_clock * step_hz + 0.0001) / step_hz
	var cycle_u: float = fposmod(_entry_phase + quantized_t / natural_sec, 1.0)
	var stride: int = keyframe_stride_for_count(count)
	var key_slots: int = maxi(1, ceili(float(count) / float(stride)))
	var slot: int = clampi(floori(cycle_u * float(key_slots)), 0, key_slots - 1)
	return clampi(slot * stride, 0, count - 1)


static func frames_fps(sprite: AnimatedSprite2D, anim: StringName) -> float:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return 12.0
	return maxf(1.0, sprite.sprite_frames.get_animation_speed(anim))


func _phase_progress(actor: Node, phase_key: String, delta: float) -> float:
	_phase_elapsed += delta
	var cmd: Dictionary = actor.get("active_attack") if actor.get("active_attack") is Dictionary else {}
	var total := _phase_duration
	if _pose_role == phase_key and cmd.has(phase_key):
		total = maxf(0.04, float(cmd.get(phase_key, total)))
	var loop_anim := String(actor.get("pose_loop_animation"))
	var loop_at := float(actor.get("pose_loop_at")) if actor.get("pose_loop_at") != null else 0.0
	var st := float(actor.get("state_timer")) if actor.get("state_timer") != null else -1.0
	if not loop_anim.is_empty() and total > loop_at and loop_at > 0.0:
		var seg := maxf(0.04, total - loop_at)
		var seg_elapsed := clampf(total - st, 0.0, seg) if is_finite(st) and st >= 0.0 else minf(_phase_elapsed, seg)
		return clampf(seg_elapsed / seg, 0.0, 1.0)
	if is_finite(st) and st >= 0.0 and total >= st - 0.001:
		return clampf((total - st) / maxf(0.04, total), 0.0, 1.0)
	return clampf(_phase_elapsed / maxf(0.04, total), 0.0, 1.0)


func _compute_windup_frame(actor: Node, sprite: AnimatedSprite2D, count: int, delta: float) -> int:
	step_hz = WINDUP_COIL_HZ
	if bool(actor.get("pose_holding_charge")):
		_anticipation_hold = true
		return sprite.frame
	var anim_str := strip_direction_suffix(String(sprite.animation))
	if anim_str == "charge" or anim_str.ends_with("_charge"):
		_anticipation_hold = true
		var stride_charge := keyframe_stride_for_count(count)
		return snap_to_key_index(count - 1, count, stride_charge)
	var u := _phase_progress(actor, "windup", delta)
	var stride := keyframe_stride_for_count(count)
	var hold_frame := snap_to_key_index(count - 1, count, stride) if count >= 6 else (count - 1)
	if u >= ANTICIPATION_HOLD_START:
		_anticipation_hold = true
		return hold_frame
	_anticipation_hold = false
	var coil_t: float = clampf(u / ANTICIPATION_HOLD_START, 0.0, 1.0)
	# Quantize coil clock at 14 Hz with fast ease-out pull-back toward extreme key pose.
	var coil_steps: float = maxf(2.0, floorf(maxf(0.08, _phase_duration * ANTICIPATION_HOLD_START) * WINDUP_COIL_HZ))
	var q_coil: float = floorf(coil_t * coil_steps) / coil_steps
	var eased: float = 1.0 - pow(1.0 - q_coil, 1.65)
	var pre_hold_max: int = maxi(0, hold_frame - stride)
	var raw_idx: int = roundi(eased * float(pre_hold_max))
	return snap_to_key_index(raw_idx, count, stride)


func _compute_active_frame(actor: Node, count: int, delta: float) -> int:
	step_hz = ACTIVE_FOLLOW_HZ
	var u: float = _phase_progress(actor, "active", delta)
	var stride: int = keyframe_stride_for_count(count)
	# First-beat instant strike burst snap: hold primary release keyframe 0 cleanly.
	if u < ACTIVE_BURST_HOLD_END:
		_active_burst_snap = true
		return 0
	_active_burst_snap = false
	var follow_t: float = clampf((u - ACTIVE_BURST_HOLD_END) / maxf(0.05, 1.0 - ACTIVE_BURST_HOLD_END), 0.0, 1.0)
	var follow_dur: float = maxf(0.06, _phase_duration * (1.0 - ACTIVE_BURST_HOLD_END))
	var follow_steps: float = maxf(2.0, floorf(follow_dur * ACTIVE_FOLLOW_HZ))
	var q_follow: float = minf(1.0, floorf(follow_t * follow_steps + 0.0001) / follow_steps)
	var eased: float = 1.0 - pow(1.0 - q_follow, 1.35)
	var raw_idx: int = maxi(stride if count > stride else 1, roundi(eased * float(count - 1)))
	return snap_to_key_index(raw_idx, count, stride)


func _compute_recover_frame(actor: Node, count: int, delta: float) -> int:
	step_hz = RECOVER_SETTLE_HZ
	var u: float = _phase_progress(actor, "recover", delta)
	var stride: int = keyframe_stride_for_count(count)
	var settle_steps: float = maxf(2.0, floorf(maxf(0.08, _phase_duration) * RECOVER_SETTLE_HZ))
	var q_settle: float = minf(1.0, floorf(u * settle_steps + 0.0001) / settle_steps)
	var eased: float = 1.0 - pow(1.0 - q_settle, 1.28)
	var raw_idx: int = roundi(eased * float(count - 1))
	return snap_to_key_index(raw_idx, count, stride)


func _apply_quantized_frame(sprite: AnimatedSprite2D, anim: StringName, target_frame: int) -> void:
	_locked_process_frame = Engine.get_process_frames()
	_locked_anim = anim
	_locked_frame = target_frame
	if sprite.frame == target_frame and sprite.frame_progress <= 0.001:
		return
	_applying = true
	sprite.set_frame_and_progress(target_frame, 0.0)
	_applying = false


func _on_sprite_frame_changed(actor: Node) -> void:
	if _applying or actor == null or not is_instance_valid(actor):
		return
	if not actor.is_physics_processing():
		return
	if Engine.get_process_frames() != _locked_process_frame or _locked_frame < 0:
		return
	if bool(actor.get("dying")) or bool(actor.get("combat_visuals_paused")) or float(actor.get("hurt_pose_timer")) > 0.0:
		return
	var transitions: Variant = actor.get("motion_transitions")
	if transitions != null and not StringName(transitions.get("active")).is_empty():
		return
	var sprite := actor.get("animated_sprite") as AnimatedSprite2D
	if sprite == null or sprite.animation != _locked_anim:
		return
	if sprite.frame == _locked_frame:
		return
	_applying = true
	sprite.set_frame_and_progress(_locked_frame, 0.0)
	_applying = false
