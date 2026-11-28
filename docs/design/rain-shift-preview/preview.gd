extends Control
## Standalone visual prototype. It neither reads nor writes campaign data.
const DURATION := 11.0
const INK := Color("#102326")
const DARK := Color("#0e1a1d")
const COPPER := Color("#b89d72")
const PAPER := Color("#f4eddb")
const MUTED := Color("#cabd9f")
const RED := Color("#e99191")
const SURFACE := Color("#6ba6a0")
const LINES := [
	["工人 · 回响", "工头？这边还有人。"],
	["工头 · 回响", "厂里只认两声。第三声，不算。"],
]
const TOPICS := [
	"先别扶我。涨潮我站得稳，退潮反倒要学着站。",
	"看第三盏管灯。水涨的时候，干沿还露着一截。\n踩那儿，别踩亮的地方。",
	"找着工牌就翻个面。正面是厂里的号，背面是他们自己刻的名字。",
	"这回我把名字朝外。谁回来，自己取。我不替他们销号。",
]

var elapsed := 0.0
var view := 0
var playing := false
var quiet := false
var heading: Label
var speaker: Label
var body: Label
var clock_text: Label
var actions: HBoxContainer
var primary: Button
var play_button: Button
var leave_button: Button
var dialogue_button: Button
var topic_box: HBoxContainer
var theme_toggle: CheckButton
var panel_style: StyleBoxFlat
var window_style: StyleBoxFlat

func _ready() -> void:
	var skin := Theme.new()
	skin.default_font_size = 19
	skin.set_color("font_color", "Button", PAPER)
	skin.set_color("font_hover_color", "Button", PAPER)
	skin.set_color("font_pressed_color", "Button", PAPER)
	skin.set_stylebox("normal", "Button", _style(INK, Color("#766754")))
	skin.set_stylebox("hover", "Button", _style(Color("#244143"), COPPER))
	skin.set_stylebox("pressed", "Button", _style(Color("#513137"), RED))
	skin.set_stylebox("focus", "Button", _style(Color.TRANSPARENT, RED, 2))
	theme = skin
	panel_style = _style(Color("#15272a"), Color("#726651"))
	window_style = _style(Color("#294c4f"), Color("#b09670"), 2)
	_label("绯线巡礼  /  铸雨渠", Vector2(64, 36), 19, PAPER)
	_label("DESIGN PROTOTYPE    •    02", Vector2(64, 67), 12, MUTED)
	theme_toggle = CheckButton.new()
	theme_toggle.text = "减少动态"
	theme_toggle.position = Vector2(1058, 36)
	theme_toggle.toggled.connect(func(on: bool) -> void: quiet = on; queue_redraw())
	add_child(theme_toggle)
	heading = _label("", Vector2(64, 103), 41, PAPER)
	clock_text = _label("", Vector2(1011, 110), 16, MUTED)
	speaker = _label("", Vector2(135, 492), 17, COPPER)
	body = _label("", Vector2(135, 524), 23, PAPER)
	body.size = Vector2(1008, 72)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	actions = HBoxContainer.new()
	actions.position = Vector2(135, 617)
	actions.add_theme_constant_override("separation", 14)
	add_child(actions)
	primary = _button(actions, "听潮 · 播放回响", _start)
	play_button = _button(actions, "暂停", _pause)
	leave_button = _button(actions, "跳过", _exit_memory)
	dialogue_button = _button(actions, "看工头对白", _dialogue)
	topic_box = HBoxContainer.new()
	topic_box.position = Vector2(135, 617)
	topic_box.add_theme_constant_override("separation", 14)
	add_child(topic_box)
	_button(topic_box, "初见", func() -> void: _topic(0))
	_button(topic_box, "问问道路", func() -> void: _topic(1))
	_button(topic_box, "问问心愿", func() -> void: _topic(2))
	_button(topic_box, "交付后", func() -> void: _topic(3))
	_button(topic_box, "返回听潮台", _entrance)
	_entrance()

func _style(fill: Color, edge: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(3)
	style.content_margin_left = 15.0
	style.content_margin_right = 15.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	return style

func _button(parent: Control, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _label(line: String, at: Vector2, points: int, ink: Color) -> Label:
	var title := Label.new()
	title.text = line
	title.position = at
	title.add_theme_font_size_override("font_size", points)
	title.add_theme_color_override("font_color", ink)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	return title

func _entrance() -> void:
	view = 0
	elapsed = 0.0
	playing = false
	heading.text = "下班钟"
	speaker.text = "听潮暗室  /  可选回响"
	body.text = "桌上的工牌还湿着。玻璃后面，第三盏管灯没熄。"
	_controls()
	primary.grab_focus()

func _start() -> void:
	view = 1
	elapsed = 0.0
	playing = true
	heading.text = "最后一班"
	_controls()
	leave_button.grab_focus()
	_captions()

func _pause() -> void:
	playing = not playing
	play_button.text = "继续" if not playing else "暂停"

func _exit_memory() -> void:
	var skipped := elapsed < DURATION
	_entrance()
	speaker.text = "已跳过回响" if skipped else "回响结束  /  可重看"
	body.text = "闸门落下时，里面还有人。第三声钟响，没人登记。"
	primary.text = "重看回响"

func _dialogue() -> void:
	view = 2
	playing = false
	elapsed = 0.0
	heading.text = "工牌朝外"
	_topic(0)
	_controls()
	topic_box.get_child(0).grab_focus()

func _topic(index: int) -> void:
	speaker.text = "半沉工头  /  " + ["初见", "问路", "心愿", "交付后（预览）"][index]
	body.text = TOPICS[index]

func _controls() -> void:
	actions.visible = view != 2
	topic_box.visible = view == 2
	primary.visible = view == 0
	play_button.visible = view == 1
	leave_button.visible = view == 1
	dialogue_button.visible = view == 0
	play_button.text = "暂停"
	clock_text.visible = view == 1
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if view == 1:
			_exit_memory()
		elif view == 2:
			_entrance()
		else:
			return
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not playing or view != 1:
		return
	elapsed = minf(DURATION, elapsed + delta)
	if is_equal_approx(elapsed, DURATION):
		_exit_memory()
		return
	_captions()
	queue_redraw()

func _captions() -> void:
	clock_text.text = "%04.1f / 11.0 s" % elapsed
	if elapsed >= 8.5:
		speaker.text = LINES[1][0]
		body.text = LINES[1][1]
	elif elapsed >= 2.0 and elapsed < 5.0:
		speaker.text = LINES[0][0]
		body.text = LINES[0][1]
	else:
		speaker.text = "回响"
		body.text = "两下铜响。" if elapsed < 2.0 else "铁闸落下。一枚工牌滑进水里。"

func _poly(points: Array[Vector2], ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), ink)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), DARK)
	for row in 64:
		var y := 141.0 + row * 5.0
		var gradient := float(row) / 63.0
		draw_rect(Rect2(0, y, 1280, 5), Color("#183439").lerp(Color("#396666"), gradient))
	for i in 9:
		var x := float(i * 182 - 70)
		var shade := Color("#2f5355") if i % 2 == 0 else Color("#305c5d")
		draw_rect(Rect2(x, 218, 58, 234), shade)
		draw_arc(Vector2(x + 29, 226), 87, PI, TAU, 36, shade, 21, true)
	for i in 4:
		var x := 84.0 + i * 393.0
		draw_rect(Rect2(x, 143, 34, 290), Color("#20383c"))
		draw_rect(Rect2(x + 2, 162, 4, 251), Color("#4a6261"))
		for ring in 4:
			draw_rect(Rect2(x - 3, 174 + ring * 58, 40, 4), Color("#61675b"))
	var t := elapsed
	if quiet:
		t = 0.0 if elapsed < 2.0 else (3.3 if elapsed < 5.0 else (6.8 if elapsed < 8.5 else 9.2))
	var recent := view == 1 and elapsed < 8.5
	var win := Rect2(540, 177, 368, 230)
	draw_style_box(window_style, win)
	draw_rect(win.grow(-9), Color("#213f44"))
	draw_arc(Vector2(724, 263), 131, PI, TAU, 40, Color("#917957"), 3, true)
	var water_y := 386.0
	if recent:
		water_y = 386.0 - 101.0 * clampf((t - 2.0) / 3.0, 0.0, 1.0)
	for i in 3:
		var lamp := Vector2(602 + i * 121, 230)
		var on := i == 2 or (recent and ((i == 0 and t < 0.9) or (i == 1 and t < 1.7)))
		if on:
			for radius in [47, 34, 22]:
				draw_circle(lamp, radius, Color(0.92, 0.72, 0.36, 0.09))
		draw_line(lamp - Vector2(0, 32), lamp - Vector2(0, 12), COPPER, 2, true)
		draw_circle(lamp, 10, Color("#ffe0a0") if on else Color("#456364"))
	if recent and t >= 2.0:
		for i in 3:
			_hand(Vector2(635 + i * 83, 294 + sin(i * 2.0) * 19), Color("#101f25"))
	draw_rect(Rect2(551, water_y, 346, 397 - water_y), Color(0.24, 0.49, 0.48, 0.63))
	draw_line(Vector2(551, water_y), Vector2(897, water_y), Color("#82c0b2"), 2, true)
	if recent and t >= 5.0:
		var bottom := lerpf(192, 396, clampf((t - 5.0) / 1.7, 0.0, 1.0))
		draw_rect(Rect2(552, 189, 344, bottom - 189), Color("#314242"))
		for bar in 7:
			if 192 + bar * 28 <= bottom:
				draw_line(Vector2(553, 192 + bar * 28), Vector2(895, 192 + bar * 28), Color("#657068"), 1, true)
		draw_line(Vector2(551, bottom), Vector2(897, bottom), COPPER, 3, true)
	var badge_y := lerpf(267, 438, clampf((t - 5.5) / 2.8, 0.0, 1.0)) if recent else 438.0
	if not recent or t >= 5.5:
		_badge(Vector2(743, badge_y))
	_poly([Vector2(0, 430), Vector2(240, 399), Vector2(412, 435), Vector2(842, 449), Vector2(1067, 394), Vector2(1280, 426), Vector2(1280, 486), Vector2(0, 486)], Color("#182f32"))
	draw_line(Vector2(85, 442), Vector2(989, 443), Color("#7b9f93"), 1, true)
	_poly([Vector2(0, 467), Vector2(325, 443), Vector2(821, 455), Vector2(1112, 438), Vector2(1280, 463), Vector2(1280, 720), Vector2(0, 720)], DARK)
	if not quiet:
		for i in 66:
			var x := fposmod(i * 91.7 - t * 43.0, 1301.0)
			var y := 151.0 + fposmod(i * 47.1 + t * 145.0, 270.0)
			draw_line(Vector2(x, y), Vector2(x - 6, y + 18), Color(0.72, 0.86, 0.82, 0.19), 1, true)
	if view == 2:
		_foreman(Vector2(389, 378))
	else:
		_pilgrim(Vector2(372, 419))
	draw_style_box(panel_style, Rect2(97, 475, 1087, 202))
	draw_line(Vector2(113, 496), Vector2(113, 593), Color("#ac6868"), 2, true)
	draw_line(Vector2(64, 90), Vector2(1216, 90), Color("#6d6250"), 1, true)

func _hand(at: Vector2, ink: Color) -> void:
	draw_circle(at + Vector2(0, 16), 19, ink)
	draw_line(at + Vector2(0, 20), at + Vector2(8, 68), ink, 15, true)
	for i in 4:
		draw_line(at + Vector2(-14 + i * 9, 13), at + Vector2(-18 + i * 10, -16 - 5 * (i % 2)), ink, 7, true)

func _badge(at: Vector2) -> void:
	var metal := Color("#bb8e65")
	_poly([at + Vector2(-13, -4), at + Vector2(-7, -10), at + Vector2(13, -8), at + Vector2(15, 7), at + Vector2(-12, 10)], metal)
	draw_circle(at + Vector2(-6, -3), 2, DARK)
	draw_line(at + Vector2(0, 0), at + Vector2(10, -2), Color("#463b34"), 1, true)

func _pilgrim(at: Vector2) -> void:
	_poly([at + Vector2(-32, 21), at + Vector2(-23, -28), at + Vector2(-4, -42), at + Vector2(16, -14), at + Vector2(29, 22)], Color("#172123"))
	draw_circle(at + Vector2(-5, -33), 19, Color("#292e2b"))
	draw_arc(at + Vector2(-3, -12), 14, 0.22, 2.7, 20, RED, 2, true)
	draw_line(at + Vector2(9, -13), at + Vector2(51, 3), Color("#a45f63"), 2, true)

func _foreman(at: Vector2) -> void:
	_poly([at + Vector2(-75, 72), at + Vector2(-54, -24), at + Vector2(1, -38), at + Vector2(52, 6), at + Vector2(71, 72)], Color("#2a3130"))
	draw_arc(at + Vector2(0, 23), 52, 0.08, 6.1, 44, Color("#8e7753"), 6, true)
	draw_rect(Rect2(at + Vector2(-33, -62), Vector2(67, 40)), Color("#322d29"))
	draw_line(at + Vector2(-42, -29), at + Vector2(42, -29), COPPER, 3, true)
	draw_circle(at + Vector2(12, -17), 4, Color("#e4b775"))
	_badge(at + Vector2(49, 10))
