extends Node3D
## (23/12) foto do som (tampão, paredões) em todas as picapes, por trás e de cima.
## DROPS_FOTO=/tmp/som_%s.png  DROPS_SOM=tampao  DROPS_SO=saveirog5 (opcional)
func _ready() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 200, 0)
	add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.55, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.7
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	await get_tree().create_timer(2.5).timeout      # a tela de carregando some
	var so := OS.get_environment("DROPS_SO")
	for i in Dados.carros.size():
		Dados.idx = i
		var d: Dictionary = Dados.carro()
		if (so == "" and not d.get("tampao", false)) or (so != "" and not (str(d["id"]) in so.split(","))):
			continue
		for som in OS.get_environment("DROPS_SOM").split(","):
			var cfg: Dictionary = Dados.cfg().duplicate(true)
			cfg["desgaste"] = {}
			cfg["amassados"] = []
			cfg["som"] = som
			cfg["cor"] = "#2f6fd0"
			var v := CarroVisual.new()
			add_child(v)
			v.montar(d, cfg, true)
			v.atualizar(cfg)
			var fechado: bool = not d.get("tampao", false)      # carro fechado: olha o porta-malas de trás e de cima
			var z := (float(d["tampa"]["z0"]) + float(d["tampa"]["z1"])) / 2.0 if not fechado else float(d["som"]["z"])
			var y := float(d["tampa"]["y"]) if not fechado else float(d["som"]["y"])
			for k in [["a", Vector3(-2.6, y + 1.5, z - 3.0)], ["c", Vector3(0.0, y + 3.6, z - 0.9)]]:
				cam.global_position = k[1]
				cam.look_at(Vector3(0, y - 0.1, z), Vector3.UP)
				for q in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + som + "_" + k[0]))
			v.queue_free()
			await get_tree().process_frame
	get_tree().quit()
