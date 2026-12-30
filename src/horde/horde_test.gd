extends Node3D
## Stage P1: the test of the horde. The player walks with the lord, the horde follows, and at an order it piles up at the
## wall and climbs over. On the top the size of the horde, the height of the wall and the measurement of the device.

const COUNTS: Array[int] = [20, 50, 100, 200, 300, 500, 750, 1000, 1500]
const WALLS: Array[float] = [2.0, 3.0, 4.5, 6.0]
const WALL_NAMES: Array[String] = ["Palisada", "Mur miasta", "Mur zamku", "Mur stolicy"]
const LORD_SPEED := 4.6
const GROAN := preload("res://assets/sounds/groan.ogg")
## [height, distance] of the camera behind the lord.
const VIEWS: Array[Vector2] = [Vector2(8, 9), Vector2(13, 14), Vector2(21, 20)]

var arena: Arena
var horde: Horde
var measure: HordeMeasure
var stick := TouchStick.new()
var order := UiStyle.button("NA MUR!", 30, Vector2(230, 96))
var results: MenuPanel

var _count := 3
var _wall := 1
var _view := 1
var _storming := false
var _lord := MenuFigures.Lord.new()
var _picture := HordeView.new()
var _place := ArenaView.new()
var _camera := Camera3D.new()
var _ui := Control.new()
var _bar := HFlowContainer.new()
var _count_label := UiStyle.label("", 20)
var _wall_label := UiStyle.label("", 20)
var _shadows := UiStyle.button("", 19, Vector2(0, 50))
var _fps := UiStyle.label("", 30)
var _numbers := UiStyle.label("", 19, UiStyle.FADED)
var _corner := VBoxContainer.new()
var _groan := AudioStreamPlayer.new()
var _brain := 0.0
var _said := 0.0
var _measure_time := 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	SoundSettings.prepare()
	DisplayServer.screen_set_keep_on(true)
	add_child(_place)
	add_child(_picture)
	add_child(_lord)
	_camera.fov = 45.0
	add_child(_camera)
	_groan.stream = GROAN
	_groan.bus = SoundSettings.EFFECTS
	add_child(_groan)
	_build_ui()
	restart()


func _exit_tree() -> void:
	DisplayServer.screen_set_keep_on(false)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui.theme = UiStyle.theme()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(stick)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override("h_separation", 20)
	_bar.add_theme_constant_override("v_separation", 8)
	_ui.add_child(_bar)
	var margin := UiStyle.side_margin(get_viewport())
	_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar.offset_left = margin
	_bar.offset_right = -margin
	_bar.offset_top = 14.0
	_small("Menu", go_back)
	_stepper(_count_label, 120, func(by: int) -> void: set_count(_count + by))
	_stepper(_wall_label, 125, func(by: int) -> void: set_wall(_wall + by))
	_shadows.pressed.connect(func() -> void:
		_place.moon.shadow_enabled = not _place.moon.shadow_enabled
		_refresh())
	_bar.add_child(_shadows)
	_shadows.focus_mode = Control.FOCUS_NONE
	_small("Widok", func() -> void: _view = (_view + 1) % VIEWS.size())
	_small("Od nowa", restart)
	UiStyle.shine(_small("Zmierz", start_measure))

	order.focus_mode = Control.FOCUS_NONE
	_ui.add_child(order)
	order.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	order.offset_right = -margin - 10.0
	order.offset_left = order.offset_right - 230.0
	order.offset_bottom = -34.0
	order.offset_top = order.offset_bottom - 96.0
	order.pressed.connect(give_order)
	UiStyle.shine(order)

	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner.add_theme_constant_override("separation", -2)
	_ui.add_child(_corner)
	_corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_corner.position = Vector2(margin, 78)
	for l: Label in [_fps, _numbers]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 6)
		_corner.add_child(l)
	_bar.resized.connect(func() -> void: _corner.position.y = _bar.position.y + _bar.size.y + 8.0)


func _small(text: String, action: Callable) -> Button:
	var b := UiStyle.button(text, 19, Vector2(0, 50))
	b.focus_mode = Control.FOCUS_NONE  # the keys move the lord
	b.pressed.connect(action)
	_bar.add_child(b)
	return b


## − what +
func _stepper(what: Label, wide: float, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_bar.add_child(row)
	what.custom_minimum_size.x = wide
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	what.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	what.add_theme_constant_override("outline_size", 6)
	for part: Array in [["–", -1], ["", 0], ["+", 1]]:
		if part[1] == 0:
			row.add_child(what)
			continue
		var by: int = part[1]
		var b := UiStyle.button(part[0], 26, Vector2(54, 50))
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: action.call(by))
		row.add_child(b)


func set_count(number: int) -> void:
	_count = clampi(number, 0, COUNTS.size() - 1)
	restart()


func set_wall(number: int) -> void:
	_wall = clampi(number, 0, WALLS.size() - 1)
	restart()


func restart() -> void:
	_start(COUNTS[_count], WALLS[_wall])


func _start(how_many: int, wall: float) -> void:
	arena = Arena.new(wall)
	_place.show_wall(arena)
	_lord.position = Vector3(0, 0, 9)
	_lord.rotation.y = PI
	horde = Horde.new(arena, how_many, _lord.position)
	_picture.show_horde(horde)
	_storming = false
	_look(1000.0)
	_refresh()


func give_order() -> void:
	_storming = not _storming
	if _storming:
		horde.storm(_lord.position.x)
		_groan.play()
	else:
		horde.call_back()
	_refresh()


func _refresh() -> void:
	_count_label.text = "Horda: %d" % horde.count
	_wall_label.text = WALL_NAMES[WALLS.find(arena.wall)]
	_shadows.text = "Cienie: tak" if _place.moon.shadow_enabled else "Cienie: nie"
	order.text = "DO MNIE!" if _storming else "NA MUR!"
	_place.show_banner(horde.storm_x, arena.wall, _storming)


func _process(delta: float) -> void:
	if results:
		return
	var step := minf(delta, 0.1)
	_move_lord(step)
	horde.leader = _lord.position
	horde.leader_ahead = Vector2(sin(_lord.rotation.y), cos(_lord.rotation.y))
	var start := Time.get_ticks_usec()
	_picture.update(horde.advance(step))
	var brain := (Time.get_ticks_usec() - start) / 1000.0
	_brain = lerpf(_brain, brain, 0.05)
	_look(delta)
	if measure:
		_measure_step(delta, brain)
	_said -= delta
	if _said <= 0.0:
		_said = 0.25
		_fps.text = "%d kl./s" % roundi(Engine.get_frames_per_second())
		_numbers.text = "w kupie: %d   za murem: %d\nmózg hordy: %.1f ms" % [horde.piled, horde.over, _brain]
		if measure:
			_numbers.text = "Mierzę… horda %d (%d z %d)\nNic nie dotykaj, to potrwa około minuty" % [horde.count, measure.number + 1, HordeMeasure.COUNTS.size()]


func _move_lord(delta: float) -> void:
	var way := stick.value
	if way.length() < 0.12:
		way = Vector2.ZERO
	var keys := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	way += keys + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if measure:
		_measure_time += delta
		way = Vector2(cos(_measure_time * 0.9), sin(_measure_time * 0.9)) * 0.6 if not measure.storming() else Vector2.ZERO
	way = way.limit_length(1.0)
	var p := _lord.position
	var here := arena.surface(p.x, p.z)
	if way != Vector2.ZERO:
		var pace := LORD_SPEED * delta * (0.5 if here - p.y > 0.2 else 1.0)
		var to := Vector2(clampf(p.x + way.x * pace, -Arena.HALF_WIDE + 0.5, Arena.HALF_WIDE - 0.5), clampf(p.z + way.y * pace, Arena.FAR + 0.5, Arena.NEAR - 1.0))
		# he is as good at climbing the pile as his subjects are
		for t: Vector2 in [to, Vector2(to.x, p.z), Vector2(p.x, to.y)]:
			if arena.surface(t.x, t.y) <= maxf(here, p.y) + Arena.CLIMB + 0.01:
				p.x = t.x
				p.z = t.y
				break
		_lord.rotation.y = lerp_angle(_lord.rotation.y, atan2(way.x, way.y), minf(delta * 9.0, 1.0))
	here = arena.surface(p.x, p.z)
	p.y = move_toward(p.y, here, (4.0 if here > p.y else Horde.FALL_SPEED) * delta)
	_lord.position = p


func _look(delta: float) -> void:
	var v := VIEWS[_view]
	var middle := _lord.position
	if _storming:  # the lord and the top of the wall, both on the screen
		middle = middle.lerp(Vector3(horde.storm_x, arena.wall, -1.0), 0.45)
	var at := middle + Vector3(0, v.x, v.y)
	_camera.position = _camera.position.lerp(at, minf(delta * 6.0, 1.0))
	_camera.rotation = Vector3(-atan2(v.x - 0.5, v.y + 2.5), 0, 0)


func start_measure() -> void:
	if measure:
		return
	measure = HordeMeasure.new()
	_measure_time = 0.0
	_show_controls(false)
	_start(measure.count(), 4.5)


func _measure_step(delta: float, brain: float) -> void:
	if measure.storming() and not _storming:
		give_order()
	if measure.frame(delta, brain):
		_start(measure.count(), 4.5)
	elif measure.done:
		_show_results(measure)
		_stop_measure()


func _stop_measure() -> void:
	measure = null
	_show_controls(results == null)
	_corner.visible = results == null
	_said = 0.0
	restart()


func _show_controls(on: bool) -> void:
	for c: Control in [_bar, order, stick]:
		c.visible = on


func _show_results(m: HordeMeasure) -> void:
	results = MenuPanel.new("Ile uciągnie ten sprzęt?", 640.0)
	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation", 34)
	table.add_theme_constant_override("v_separation", 2)
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for head: String in ["Horda", "Klatki/s", "Najwolniej", "Mózg"]:
		table.add_child(UiStyle.label(head, 19, UiStyle.FADED))
	for row: HordeMeasure.Row in m.rows:
		var color := UiStyle.SOUL if row.fps >= 55.0 else UiStyle.BONE if row.fps >= 28.0 else Color("#e0806f")
		for text: String in ["%d" % row.count, "%d" % roundi(row.fps), "%d" % roundi(row.slow), "%.1f ms" % row.brain]:
			table.add_child(UiStyle.label(text, 21, color))
	results.column.add_child(table)
	results.add_text("Płynnie (60 kl./s): %s   •   Znośnie (30 kl./s): %s" % [_best(m, 60.0), _best(m, 30.0)], 21)
	results.add_text("%s • cienie: %s • wersja %d" % [_device(), "tak" if _place.moon.shadow_enabled else "nie", Updater.build], 16, UiStyle.FADED)
	results.back_pressed.connect(close_results)
	_ui.add_child(results)


func _best(m: HordeMeasure, fps: float) -> String:
	var most := m.best(fps)
	return "do %d" % most if most > 0 else "poniżej %d" % HordeMeasure.COUNTS[0]


func _device() -> String:
	var name := OS.get_model_name()
	var card := RenderingServer.get_video_adapter_name()
	return card if name in ["", "GenericDevice"] else "%s, %s" % [name, card]


func close_results() -> void:
	if results:
		results.queue_free()
		results = null
		_show_controls(true)
		_corner.visible = true


func go_back() -> void:
	if results:
		close_results()
	elif measure:
		_stop_measure()
	else:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		go_back()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match (event as InputEventKey).physical_keycode:
		KEY_ESCAPE:
			go_back()
		KEY_SPACE:
			if order.visible and results == null:
				give_order()
