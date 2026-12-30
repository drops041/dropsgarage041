extends Node3D
## (30/12) farol e lanterna de perto, com luz de rua: DROPS_SO=ids|todos  DROPS_FOTO=/tmp/x/%s.png  (id_f = frente, id_t = traseira)  DROPS_ACESO=1
func _ready() -> void:
	get_window().size = Vector2i(800, 450)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	Graficos.ceu_real(env)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = Graficos.EXPO_RUA
	env.glow_enabled = true
	env.glow_intensity = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	Hora.globais(false)
	CarroVisual.usar_reflexo("res://imagens/reflexo/rua.png", 0.75)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 0.8
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 34
	add_child(cam)
	for i in 100:
		await get_tree().process_frame
	var ids := Array(OS.get_environment("DROPS_SO").split(","))
	if ids == ["todos"]:
		ids = Dados.carros.map(func(q): return q["id"])
	for id in ids:
		for i in Dados.carros.size():
			if Dados.carros[i]["id"] != id:
				continue
			var d: Dictionary = Dados.carros[i]
			var c: Dictionary = Dados.cfg(i).duplicate()
			c["neon"] = "off"
			var cv := CarroVisual.new()
			add_child(cv)
			cv.montar(d, c, true)
			if OS.has_environment("DROPS_ACESO") and cv.luzes:
				cv.luzes.farol = true
				cv.luz_do_farol(1.0)
			await get_tree().process_frame
			var cx := cv.caixa_lataria()
			var W := float(d["W"])
			var lz: Dictionary = d.get("luzes", {})
			for lado in ["f", "t"]:
				var s := 1.0 if lado == "f" else -1.0
				var p := Vector3(W * 0.33, 0.7, (cx.end.z if s > 0 else cx.position.z))
				var l: Array = lz.get("farol" if lado == "f" else "tras", [])
				if not l.is_empty():
					p = Vector3(float(l[0][0]), float(l[0][1]), float(l[0][4]))
				p += Vector3(0, cv.corpo.position.y, 0)
				cam.global_position = p + Vector3(0.75, 0.32, s * 1.75) * float(OS.get_environment("DROPS_DIST") if OS.has_environment("DROPS_DIST") else "1.0")
				cam.look_at(p + Vector3(-0.12, -0.02, 0))
				sol.look_at_from_position(Vector3(2, 3, s * 3), Vector3.ZERO)
				for k in 4: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (id + "_" + lado))
			print("ok ", id)
			cv.queue_free()
			await get_tree().process_frame
	get_tree().quit()
