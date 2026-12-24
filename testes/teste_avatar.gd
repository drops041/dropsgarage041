extends Node3D
## (23/12) foto do boneco DROPS de perto: corpo todo, costas, rosto e tênis, com as roupas pedidas.
## DROPS_FOTO=/tmp/av_%s.png   DROPS_ROUPAS='{"nome": {"drops_moletom": "#..."}}' (opcional)  DROPS_VISTAS=corpo,costas,rosto,tenis,mao
func _ready() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 28, 0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	add_child(sol)
	var luz := OmniLight3D.new()
	luz.position = Vector3(-1.6, 1.9, -1.2)
	luz.light_energy = 1.2
	luz.omni_range = 5.0
	add_child(luz)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.38, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	var roupas := {"padrao": {}}
	if OS.has_environment("DROPS_ROUPAS"):
		roupas = JSON.parse_string(OS.get_environment("DROPS_ROUPAS"))
	var so := OS.get_environment("DROPS_VISTAS").split(",") if OS.has_environment("DROPS_VISTAS") else PackedStringArray(["corpo", "costas", "rosto", "tenis"])
	var vistas := {"corpo": [Vector3(0.7, 1.15, 3.7), Vector3(0, 0.92, 0)], "costas": [Vector3(-0.8, 1.2, -3.7), Vector3(0, 0.92, 0)],
		"rosto": [Vector3(0.35, 1.68, 1.05), Vector3(0, 1.62, 0)], "tenis": [Vector3(0.6, 0.35, 1.15), Vector3(0, 0.1, 0)], "mao": [Vector3(1.1, 1.0, 0.9), Vector3(0.2, 0.92, 0)]}
	for nome in roupas:
		var f := Pessoa.ficha("avatar")
		var b: Node3D = Pessoa.criar(str(f["arq"]), float(f["altura"]))
		add_child(b)
		var v: Dictionary = Pessoa.VISUAL_PADRAO.duplicate()
		v.merge(roupas[nome], true)
		Pessoa.vestir(b, v)
		var ap := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var pose := OS.get_environment("DROPS_POSE") if OS.has_environment("DROPS_POSE") else "parado:0"   # ex.: Walk:0.25
		if ap and ap.has_animation("drops/" + pose.get_slice(":", 0)):
			ap.play("drops/" + pose.get_slice(":", 0))
			if float(pose.get_slice(":", 1)) > 0.0:
				ap.seek(ap.current_animation_length * float(pose.get_slice(":", 1)), true)
				ap.pause()
		elif ap:
			print("poses: ", ap.get_animation_list())
		for q in 6:
			await get_tree().process_frame
		for k in so:
			cam.global_position = vistas[k][0]
			cam.look_at(vistas[k][1], Vector3.UP)
			for q in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (nome + "_" + k))
		b.queue_free()
		await get_tree().process_frame
	get_tree().quit()

