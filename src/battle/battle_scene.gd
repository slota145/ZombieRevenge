extends Node3D
## Stage P3: a small run. Shows Battle, gives it the wishes of the player, and tells the player what to do next.

const SOUNDS: Dictionary[StringName, AudioStream] = {
	&"swing": preload("res://assets/sounds/swing.ogg"), &"hit": preload("res://assets/sounds/hit.ogg"), &"scream": preload("res://assets/sounds/scream.ogg"),
	&"fall": preload("res://assets/sounds/fall.ogg"), &"bones": preload("res://assets/sounds/bones.ogg"), &"wave": preload("res://assets/sounds/wave.ogg"),
	&"raise": preload("res://assets/sounds/raise.ogg"), &"lord_hurt": preload("res://assets/sounds/lord_hurt.ogg"), &"alarm": preload("res://assets/sounds/alarm.ogg"),
	&"groan": preload("res://assets/sounds/groan.ogg"), &"full": preload("res://assets/sounds/click.ogg"), &"nothing": preload("res://assets/sounds/click.ogg"),
	&"shot": preload("res://assets/sounds/shot.ogg"), &"trap": preload("res://assets/sounds/trap.ogg"), &"puff": preload("res://assets/sounds/puff.ogg"), &"whistle": preload("res://assets/sounds/whistle.ogg"),
	&"boom": preload("res://assets/sounds/boom.ogg"), &"pop": preload("res://assets/sounds/pop.ogg"), &"chest": preload("res://assets/sounds/chest.ogg"),
	&"huntsman": preload("res://assets/sounds/alarm.ogg"), &"patrol": preload("res://assets/sounds/alarm.ogg"), &"kick": preload("res://assets/sounds/hit.ogg"),
	&"freeze": preload("res://assets/sounds/freeze.ogg"), &"gasp": preload("res://assets/sounds/gasp.ogg"), &"alone": preload("res://assets/sounds/groan.ogg"),
	&"grave": preload("res://assets/sounds/skeleton.ogg"),
	&"second": preload("res://assets/sounds/bones.ogg"), &"risen": preload("res://assets/sounds/raise.ogg"),
}
const MUSIC := preload("res://assets/sounds/menu_music.ogg")

var battle: Battle
var stick := TouchStick.new()
var camera := OrbitCamera.new()
var strike := TouchButton.new("BIJ", Vector2(150, 130), 36)
var wave := TouchButton.new("FALA", Vector2(116, 100), 26)
var raise := TouchButton.new("WSTAŃ!", Vector2(150, 100), 28)
var order := TouchButton.new("ATAK!", Vector2(116, 100), 24)
var end: MenuPanel
var hint := UiStyle.label("", 23)

var _lord := MenuFigures.Lord.new()
var _place: FieldView
var _undead := CrowdView.new()
var _living := CrowdView.new(true)
var _effects := Effects.new()
## To the nearest of the living, and to the Huntsman.
var _arrow := Node3D.new()
var _red_arrow := Node3D.new()
var _upgrades: UpgradePanel
var _pause: MenuPanel
var _alarm := ProgressBar.new()
var _alarm_text := UiStyle.label("", 18)
var _boss := VBoxContainer.new()
var _boss_health := ProgressBar.new()
var _ui := Control.new()
var _health := ProgressBar.new()
var _army := UiStyle.label("", 28)
var _left := UiStyle.label("", 20, UiStyle.FADED)
var _players: Array[AudioStreamPlayer] = []
var _last_sound: Dictionary[StringName, float] = {}
var _mouse_strike := false
var _said := 0.0
var _news := 0.0
var _banked := 0
var _health_before := LordState.HEALTH
var _end_in := 1.6
var _time := 0.0
var _phone := TouchStick.on_phone()


func _ready() -> void:
	get_tree().quit_on_go_back = false
	SoundSettings.prepare()
	DisplayServer.screen_set_keep_on(true)
	Crypt.prepare()
	battle = Battle.new(randi() % 1000000, Crypt.levels)
	_place = FieldView.new()
	add_child(_place)
	_place.show_field(battle.field, battle.old_bones)
	add_child(_undead)
	add_child(_living)
	_undead.show_crowd(battle.horde, 260)
	_living.show_crowd(battle.people, 260)
	add_child(_lord)
	add_child(_effects)
	for a: Array in [[_arrow, Color("#ffb35c"), 0.85], [_red_arrow, Color("#ff5340"), 1.3]]:
		var part := MenuFigures.part(a[0], Vector3(0, 0.15, 0), [[Vector3(0, 0, 3.3), Vector3(0.24, 0.06, 0.9), Color.WHITE], [Vector3(0, 0, 3.85), Vector3(0.9, 0.06, 0.25), Color.WHITE],
			[Vector3(0, 0, 4.1), Vector3(0.56, 0.06, 0.25), Color.WHITE], [Vector3(0, 0, 4.33), Vector3(0.22, 0.06, 0.2), Color.WHITE]], MenuFigures.glowing(a[1], 0.6))
		part.scale = Vector3(a[2], 1.0, a[2])
		add_child(a[0])
	camera.fov = 45.0
	add_child(camera)
	for i: int in 8:
		var p := AudioStreamPlayer.new()
		p.bus = SoundSettings.EFFECTS
		add_child(p)
		_players.append(p)
	var music := AudioStreamPlayer.new()
	var tune: AudioStreamOggVorbis = MUSIC
	tune.loop = true
	music.stream = tune
	music.bus = SoundSettings.MUSIC
	music.volume_db = -9.0
	add_child(music)
	music.play()
	_build_ui()
	camera.follow(battle.lord.position + Vector3(0, 1.0, -2.0), 1000.0)
	_say()


func _exit_tree() -> void:
	DisplayServer.screen_set_keep_on(false)
	battle.close()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui.theme = UiStyle.theme()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stick.visible = _phone
	_ui.add_child(stick)
	var margin := UiStyle.side_margin(get_viewport())

	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.position = Vector2(margin, 18)
	corner.add_theme_constant_override("separation", 0)
	_ui.add_child(corner)
	_bar(_health, Vector2(300, 26), LordState.HEALTH, Color("#3fae7a"))
	corner.add_child(_health)
	_bar(_alarm, Vector2(300, 18), 100.0, Color("#d98a35"))
	corner.add_child(_alarm)
	corner.add_child(_alarm_text)
	_boss.add_theme_constant_override("separation", 0)
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_of_boss := UiStyle.label("Łowczy", 26)
	name_of_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss.add_child(name_of_boss)
	_bar(_boss_health, Vector2(460, 22), 1.0, Color("#b8402f"))
	_boss.add_child(_boss_health)
	_boss.visible = false
	_ui.add_child(_boss)
	_boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss.offset_top = 10.0
	for l: Label in [_army, _left, hint, _alarm_text, name_of_boss]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 7)
	corner.add_child(_army)
	corner.add_child(_left)

	_ui.add_child(hint)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.offset_left = -260.0
	hint.offset_right = 260.0
	hint.offset_top = 20.0

	var menu := UiStyle.button("Menu", 19, Vector2(0, 50))
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(pause)
	_ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu.offset_right = -margin
	menu.offset_top = 18.0

	# [button, distance of its right lower corner from the corner of the screen]
	for b: Array in [[strike, Vector2(20, 24)], [wave, Vector2(182, 24)], [raise, Vector2(20, 166)], [order, Vector2(182, 136)]]:
		var button: TouchButton = b[0]
		var from: Vector2 = b[1]
		_ui.add_child(button)
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		button.offset_right = -from.x - margin
		button.offset_left = button.offset_right - button.custom_minimum_size.x
		button.offset_bottom = -from.y
		button.offset_top = button.offset_bottom - button.custom_minimum_size.y
	wave.pressed.connect(battle.ask_wave)
	raise.pressed.connect(battle.ask_raise)
	order.pressed.connect(give_order)
	if not _phone:
		strike.note = "lewy przycisk"
		wave.note = "spacja"
		order.note = "F"


func _bar(bar: ProgressBar, side: Vector2, most: float, color: Color) -> void:
	bar.custom_minimum_size = side
	bar.max_value = most
	bar.step = most / 200.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", UiStyle.box(Color(0.04, 0.05, 0.08, 0.85), UiStyle.EDGE, Vector2.ZERO))
	bar.add_theme_stylebox_override("fill", UiStyle.box(color, UiStyle.EDGE, Vector2.ZERO))


## The buttons under the fingers; hidden under every panel.
func _controls(on: bool) -> void:
	for c: Control in [strike, wave, raise, order, hint]:
		c.visible = on
	stick.visible = on and _phone
	_mouse_strike = false


## Also the back button of the phone: a run must not end by one wrong touch.
func pause() -> void:
	if end:
		go_back()
		return
	if _pause:
		_go_on()
		return
	if _upgrades:
		return
	_bank()
	_controls(false)
	_pause = MenuPanel.new("Przerwa")
	_pause.add_text("Zombiaki stoją i udają, że to ich pomysł. Zebrane dusze są już w krypcie.", 21, UiStyle.FADED)
	if not battle.levels.is_empty():
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 24)
		for id: Upgrades.Id in battle.levels:
			grid.add_child(UiStyle.label(Upgrades.title(id), 21, Upgrades.color(id)))
			grid.add_child(UpgradePanel.pips(battle.levels[id], Upgrades.color(id), battle.levels[id]))
		_pause.column.add_child(grid)
	var leave := UiStyle.button("Zakończ run")
	leave.pressed.connect(go_back)
	_pause.column.add_child(leave)
	_pause.back.text = "Graj dalej"
	UiStyle.shine(_pause.back)
	_pause.back_pressed.connect(_go_on)
	_ui.add_child(_pause)


func _all_levels() -> int:
	var out := 0
	for level: int in battle.levels.values():
		out += level
	return out


func _go_on() -> void:
	_pause.queue_free()
	_pause = null
	_controls(true)


func _offer_upgrades() -> void:
	_controls(false)
	_upgrades = UpgradePanel.new(battle.offer, battle.levels)
	_upgrades.chosen.connect(_choose)
	_ui.add_child(_upgrades)
	_sound(&"chest")


func _choose(id: Upgrades.Id) -> void:
	if not _upgrades:
		return
	battle.choose(id)
	_upgrades.queue_free()
	_upgrades = null
	_controls(true)
	_tell("%s, poziom %d" % [Upgrades.title(id), battle.levels[id]])
	_effects.ring(battle.lord.position, 4.0)


func give_order() -> void:
	battle.order(Battle.Order.FOLLOW if battle.horde.charging else Battle.Order.CHARGE)
	order.text = "DO MNIE!" if battle.horde.charging else "ATAK!"
	if battle.horde.alive_count > 0:
		_sound(&"groan")


func _process(delta: float) -> void:
	if end or _pause:
		return
	_time += delta
	var step := minf(delta, 0.1)
	battle.way = camera.way(stick.wish())
	battle.strike = strike.held or _mouse_strike or Input.is_physical_key_pressed(KEY_J)
	battle.advance(step)
	if not battle.offer.is_empty() and not _upgrades:
		_offer_upgrades()
	_undead.update(battle.thought_horde)
	_living.update(battle.thought_people)
	_show_lord(delta)
	_show_events()
	_look(delta)
	_said -= delta
	_news -= delta
	if _said <= 0.0:
		_said = 0.1
		_say()
	if battle.over():
		_end_in -= delta
		if _end_in <= 0.0:
			_show_end()


## At the lord, a little ahead; in the fight with the Huntsman at both of them.
func _look(delta: float) -> void:
	var at := battle.lord.position + Vector3(0, 1.0, 0)
	var h := battle.huntsman
	var to := Vector3(battle.people.x[h.me], 0, battle.people.z[h.me]) - battle.lord.position
	to.y = 0.0
	if h.awake and h.alive() and to.length() < 28.0:
		camera.farther = 6.0
		at += (to * 0.4).limit_length(6.0)
	else:
		camera.farther = 0.0
		at += Vector3(0, 0, -2.0).rotated(Vector3.UP, camera.turned)
	camera.follow(at, delta)


func _show_lord(delta: float) -> void:
	var l := battle.lord
	_lord.position = l.position
	_place.show_lord(l.position)
	_lord.rotation = Vector3(0, l.yaw, 0)
	_lord.doing = l.doing
	_lord.progress = l.progress
	_lord.side = l.side
	_lord.moving = l.moving
	_lord.flash = l.flash
	var down := l.health <= 0.0 and (battle.rising <= 0.0 or battle.rising > 0.6)
	_lord.show_fall(clampf(_lord.fallen + delta * (1.3 if down else -2.0), 0.0, 1.0))
	_effects.show_huntsman(battle.huntsman)
	_effects.show_frost(battle.horde, battle.people.frost)
	_alarm.value = battle.alarm
	_boss.visible = battle.huntsman.awake
	_boss_health.value = battle.huntsman.health()
	hint.offset_top = 78.0 if _boss.visible else 20.0
	if l.health < _health_before - 0.01:
		_sound(&"lord_hurt")
		_effects.bits(l.position + Vector3(0, 1.6, 0), MenuFigures.BONE, 6)
		if _phone:
			Input.vibrate_handheld(40)
	_health_before = l.health
	_health.value = l.health
	var bodies := battle.bodies_in_reach()
	var room := battle.horde.alive_count < battle.limit()
	_undead.show_reach(l.position, 0.0)
	_living.show_reach(l.position, l.raise_reach if room else 0.0)
	_effects.show_lord(l, bodies if room else 0)
	raise.golden = bodies > 0 and room
	raise.note = ("trupów: %d" % bodies if bodies > 0 else "brak trupów") + ("" if _phone else " (R)")
	wave.waiting = l.wave_cool / l.wave_every
	# where the nearest of the living is, when he is not on the screen
	var who := battle.people.nearest(l.position.x, l.position.z, 500.0)
	_arrow.visible = false
	if who >= 0:
		var to := Vector2(battle.people.x[who] - l.position.x, battle.people.z[who] - l.position.z)
		_arrow.visible = to.length() > 11.0
		_arrow.position = l.position
		_arrow.rotation.y = atan2(to.x, to.y)
	var h := battle.huntsman
	var lair := Vector2(battle.people.x[h.me] - l.position.x, battle.people.z[h.me] - l.position.z)
	_red_arrow.visible = h.alive() and lair.length() > 12.0 and battle.people.fallen > 0
	_red_arrow.position = l.position
	_red_arrow.rotation.y = atan2(lair.x, lair.y)


func _show_events() -> void:
	for e: Array in battle.events + battle.horde.events + battle.people.events:
		var what: StringName = e[0]
		var at: Vector3 = e[1]
		_sound(what, at)
		match what:
			&"hit":
				_effects.bits(at, Color("#e9e2cc"), 5, 3.0)
			&"fall":
				_effects.bits(at, Color("#8d7b5e"), 8, 2.5)
			&"bones":
				_effects.bits(at, MenuFigures.BONE, 10, 4.0)
			&"wave":
				_effects.wave(battle.lord)
			&"raise":
				_effects.ring(at, battle.lord.raise_reach)
			&"boom":
				_effects.bits(at, Color("#ff9a3c"), 14, 7.0)
				_effects.bits(at, MenuFigures.SOUL, 10, 5.0)
			&"pop":
				_effects.bits(at, MenuFigures.SOUL, 6, 4.0)
				_effects.head(at)
			&"freeze":
				_effects.bits(at, Color("#a8dcff"), 12, 3.0)
			&"alone":
				_effects.ring(at, 1.6)
				_effects.bits(at, MenuFigures.SOUL, 6, 3.0)
			&"grave":
				_place.open_grave(Vector2(at.x, at.z))
				_effects.bits(at + Vector3(0, 0.3, 1.0), Color("#5a4636"), 12, 4.0)
			&"trap", &"kick":
				_effects.bits(at, Color("#d5dade"), 8, 3.5)
			&"puff":
				_effects.bits(at, Color("#e8ecf0"), 8, 1.5)
				_tell("Łowczy się zasapał! Teraz go dopadnij!")
			&"whistle":
				_tell("Łowczy gwiżdże po pomoc i strzela po trzy strzały naraz!")
			&"huntsman":
				_tell("Łowczy! Uskakuj z czerwonej linii i uważaj na sidła. Zapędź go w róg, w końcu się zasapie.")
				_news = 6.0
			&"patrol":
				_tell("Alarm rośnie: idzie po Ciebie patrol!")
			&"chest":
				_place.open_chest(Vector2(at.x, at.z))
				_effects.bits(at, Color("#b08d45"), 12, 4.0)
			&"second":
				_tell("Druga szansa! Rozsypało się za Ciebie tyle zombiaków: %d." % battle.paid)
			&"risen":
				_effects.ring(at, 6.0)
				_tell("Stoisz! Drugi raz się to nie uda.")
			&"full":
				_tell("Więcej nie utrzymasz. Limit rośnie z każdym pokonanym.")
			&"nothing":
				if battle.horde.alive_count >= battle.limit():
					pass  # told by "full"
				elif battle.graves.any(battle.near_grave):
					_tell("Kości czekają na łopatę. Najpierw zwerbuj kogoś, kto kopie." if battle.old_bones else "Za stare kości na Twoją moc. Może krypta coś poradzi?")
				elif battle.people.fallen == 0:
					_tell("Tu nie ma kogo wskrzesić. Najpierw kogoś połóż.")
	battle.events.clear()
	battle.horde.events.clear()
	battle.people.events.clear()


## Quieter from far away, and not the same sound many times at once.
func _sound(what: StringName, at := Vector3.INF) -> void:
	if _time - _last_sound.get(what, -1.0) < 0.07:
		return
	_last_sound[what] = _time
	var far := 0.0 if at == Vector3.INF else at.distance_to(battle.lord.position)
	if far > 32.0:
		return
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			p.stream = SOUNDS[what]
			p.volume_db = -far * 0.6
			p.pitch_scale = randf_range(0.88, 1.14)
			p.play()
			return


func _tell(text: String) -> void:
	hint.text = text
	_news = 3.5


func _say() -> void:
	_army.text = "Armia: %d / %d" % [battle.horde.alive_count, battle.limit()]
	_left.text = "Dusze: %d  ·  Żywi: %d  ·  %d kl./s" % [battle.people.souls, battle.people.alive_count, Engine.get_frames_per_second()]
	_alarm_text.text = "Alarm" if battle.alarm < 100.0 else "Alarm: cała okolica Cię szuka!"
	if _news > 0.0:
		return
	if battle.over():
		hint.text = ""
	elif battle.people.fallen == 0:
		hint.text = "Na razie armia to Ty. Idź za strzałką i dopadnij pierwszego chłopa."
	elif battle.raised == 0:
		hint.text = "Twój pierwszy rekrut! Stań przy nim i użyj WSTAŃ!"
	elif battle.most < 6:
		hint.text = "Szukaj samotnych chłopów. Strażników z włóczniami lepiej na razie omijać."
	elif battle.most < 11:
		hint.text = "ATAK! wyśle hordę na żywych, a DO MNIE! zawoła ją z powrotem."
	elif not battle.huntsman.awake and battle.most < 20:
		hint.text = "Czerwona strzałka prowadzi do Łowczego. Zbierz większą hordę, zajrzyj po skrzynie i ruszaj."
	else:
		hint.text = ""


func _show_end() -> void:
	var won := battle.won()
	end = MenuPanel.new("Las jest Twój!" if won else "Kupka kości")
	end.add_text("Łowczy upolowany. Zombiaki kłócą się o jego kapelusz." if won else "Kości do kości, korona na głowę i jeszcze raz.", 21, UiStyle.FADED)
	end.add_text("Czas: %d:%02d\nNajwiększa armia: %d\nWskrzeszeni: %d\nPokonani: %d\nPoziomy ulepszeń: %d" % [int(battle.seconds) / 60, int(battle.seconds) % 60, battle.most, battle.raised, battle.people.fallen, _all_levels()], 23)
	_bank()
	var souls := end.add_text("Do krypty: +%s, razem %d" % [Crypt.count_souls(battle.people.souls), Crypt.souls], 25, UiStyle.SOUL)
	souls.name = "Souls"
	var crypt := UiStyle.button("Do krypty")
	crypt.pressed.connect(go_to_crypt)
	end.column.add_child(crypt)
	var again := UiStyle.button("Jeszcze raz")
	UiStyle.shine(crypt if Crypt.can_buy_anything() else again)
	again.pressed.connect(get_tree().reload_current_scene)
	end.column.add_child(again)
	end.back.text = "Menu"
	end.back_pressed.connect(go_back)
	_controls(false)
	_ui.add_child(end)


## The souls of this run go to the crypt; also in the middle of it, because a phone may close the game at any time.
func _bank() -> void:
	Crypt.add(battle.people.souls - _banked)
	_banked = battle.people.souls


func go_to_crypt() -> void:
	get_tree().change_scene_to_file("res://scenes/crypt.tscn")


func go_back() -> void:
	_bank()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and not end and not _pause:
		pause()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.is_pressed():
		_mouse_strike = false


func _unhandled_input(event: InputEvent) -> void:
	if not _phone and event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		_mouse_strike = true
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (not (_pause or _upgrades or end) or (event as InputEventKey).physical_keycode == KEY_ESCAPE):
		match (event as InputEventKey).physical_keycode:
			KEY_ESCAPE:
				pause()
			KEY_SPACE, KEY_K:
				battle.ask_wave()
			KEY_R, KEY_L:
				battle.ask_raise()
			KEY_F:
				give_order()
