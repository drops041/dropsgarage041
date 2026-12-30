extends Node3D
## (30/12, 30f) só a parede de rodas, de perto e de longe. DROPS_FOTO=/tmp/x_%s.png  DROPS_LONGE_A=60 (rodas inteiras) ou 0.1 (só a malha de longe)
func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.03, 0.035)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a8a097")
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	for p in [Vector3(3.6, 3.9, 16.8), Vector3(3.5, 3.9, 21.8), Vector3(6.4, 3.9, 18.0), Vector3(6.4, 3.9, 24.5)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 10.0
		l.light_energy = 1.2
		l.omni_attenuation = 0.7
		add_child(l)
	var of := Oficina.new()
	of.raiz = Node3D.new()
	add_child(of.raiz)
	of._rack()
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	for v in [["a5", Vector3(3.2, 1.7, 17.0), Vector3(8.6, 1.5, 17.0)], ["a7", Vector3(1.2, 1.7, 16.0), Vector3(8.6, 1.4, 19.5)], ["a20", Vector3(2.4, 1.7, 0.0), Vector3(8.0, 1.4, 20.0)]]:
		cam.global_position = v[1]
		cam.look_at(v[2])
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % v[0])
		print("pd ", v[0], " desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tri ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
