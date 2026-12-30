extends SceneTree
## Draws the icon of the game, Zbyszek with his pot, into assets/icon.png.
## Needs a window: xvfb-run -a godot --path . -s res://tools/make_icon.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1e4a3c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab4d8")
	env.ambient_light_energy = 0.7
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	sun.light_energy = 1.3
	view.add_child(sun)
	var zbyszek := MenuFigures.Zombie.new(1, true)
	view.add_child(zbyszek)
	zbyszek.set_process(false)
	zbyszek.rotation.y = -0.35
	zbyszek.head.rotation = Vector3(0.0, 0.0, 0.14)
	var camera := Camera3D.new()
	camera.fov = 25.0
	camera.position = Vector3(0, 1.5, 2.7)
	view.add_child(camera)
	for i: int in 5:
		await process_frame
	var image := view.get_texture().get_image()
	image.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://assets/icon.png")
	quit()
