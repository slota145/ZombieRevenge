class_name UiStyle
extends RefCounted
## The look of the interface: dark stone, letters of old bone, and the green of souls for what matters now.

const STONE := Color("#1b202c")
const STONE_LIGHT := Color("#2b3244")
const EDGE := Color("#4b556e")
const BONE := Color("#ece3c8")
const FADED := Color("#a9adb8")
const SOUL := Color("#7dffb4")
const TITLE_FONT := preload("res://assets/fonts/Grenze_700Bold.ttf")
const TEXT_FONT := preload("res://assets/fonts/AlegreyaSans_700Bold.ttf")


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = TEXT_FONT
	t.default_font_size = 20
	t.set_color("font_color", "Label", BONE)
	for name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		t.set_color(name, "Button", BONE)
		t.set_color(name, "CheckButton", BONE)
	t.set_stylebox("panel", "PanelContainer", box(Color(STONE, 0.9), EDGE, Vector2(18, 12)))
	var rail := box(Color("#0c0f16"), EDGE, Vector2(0, 5), 2)
	t.set_stylebox("slider", "HSlider", rail)
	var full := box(SOUL.darkened(0.35), EDGE, Vector2(0, 5), 2)
	t.set_stylebox("grabber_area", "HSlider", full)
	t.set_stylebox("grabber_area_highlight", "HSlider", full)
	var knob := _square(26, BONE)
	for name: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		t.set_icon(name, "HSlider", knob)
	t.set_stylebox("normal", "Button", box(Color(STONE, 0.92), EDGE, Vector2(18, 8)))
	t.set_stylebox("hover", "Button", box(STONE_LIGHT, SOUL.darkened(0.25), Vector2(18, 8)))
	t.set_stylebox("pressed", "Button", box(Color("#12161f"), SOUL, Vector2(18, 8)))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), SOUL.darkened(0.15), Vector2(18, 8)))
	return t


static func box(fill: Color, edge: Color, margin: Vector2, border := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(border)
	s.border_width_bottom = border + (2 if border > 2 else 0)
	s.anti_aliasing = false
	s.content_margin_left = margin.x
	s.content_margin_right = margin.x
	s.content_margin_top = margin.y
	s.content_margin_bottom = margin.y
	return s


static func _square(side: int, color: Color) -> ImageTexture:
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	image.fill(EDGE.darkened(0.5))
	image.fill_rect(Rect2i(3, 3, side - 6, side - 6), color)
	return ImageTexture.create_from_image(image)


static func label(text: String, size: int, color := BONE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, font_size := 24, least := Vector2(0, 56)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = least
	b.add_theme_font_size_override("font_size", font_size)
	return b


## The button for what matters now: green.
static func shine(b: Button, on := true) -> void:
	for state: String in ["normal", "hover"]:
		if on:
			b.add_theme_stylebox_override(state, box(Color("#1d4a3a") if state == "normal" else Color("#27644e"), SOUL, Vector2(18, 8)))
		else:
			b.remove_theme_stylebox_override(state)


## Room at the sides for the camera hole of a phone, in units of the interface.
static func side_margin(viewport: Viewport) -> float:
	var out := 24.0
	if OS.has_feature("mobile"):
		var screen := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if safe.size.x > 0 and screen.x > 0.0:
			var hole := maxf(safe.position.x, screen.x - safe.end.x)
			out += clampf(hole, 0.0, screen.x * 0.08) * viewport.get_visible_rect().size.x / screen.x
	return out


## For what cannot be undone: the first press only asks, the second one within three seconds does it.
static func ask_twice(b: Button, question: String, action: Callable) -> void:
	var asked: Array[int] = [-10000]
	var text := b.text
	b.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - asked[0] < 3000:
			action.call()
			return
		asked[0] = Time.get_ticks_msec()
		text = b.text
		b.text = question
		b.get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(b) and b.text == question:
				b.text = text))
