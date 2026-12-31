extends Node3D
## (30/12) carro de lado, câmera reta (sem perspectiva): compara a roda da frente com a de trás. DROPS_SO=ids DROPS_REB=0,6,18 DROPS_FLANCO=5.5 DROPS_ARO=17
func _ready() -> void:
	get_window().size = Vector2i(1280, 480)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 60, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.75
	add_child(cam)
	cam.global_position = Vector3(8, 0.72, 0)
	cam.rotation_degrees.y = 90
	if OS.has_environment("DROPS_CAM"):      # "x,y,z": câmera normal olhando pro carro, com chão (31/12e)
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 40.0
		var pc := OS.get_environment("DROPS_CAM").split_floats(",")
		cam.look_at_from_position(Vector3(pc[0], pc[1], pc[2]), Vector3(0, 0.55, pc[3] if pc.size() > 3 else 0.0))
		var chao := MeshInstance3D.new()
		chao.mesh = PlaneMesh.new()
		(chao.mesh as PlaneMesh).size = Vector2(40, 40)
		var mc := StandardMaterial3D.new()
		mc.albedo_color = Color(0.32, 0.32, 0.34)
		mc.roughness = 0.9
		chao.material_override = mc
		add_child(chao)
		sol.shadow_enabled = true
	var ids := Array(OS.get_environment("DROPS_SO").split(","))
	if ids == ["todos"]:
		ids = Dados.carros.map(func(q): return q["id"])
	for i in 100:      # espera a tela de abertura sumir
		await get_tree().process_frame
	for id in ids:
		for i in Dados.carros.size():
			if Dados.carros[i]["id"] != id:
				continue
			for r in OS.get_environment("DROPS_REB").split(","):
				var c: Dictionary = Dados.cfg(i).duplicate()
				if OS.has_environment("DROPS_FLANCO"): c["flanco"] = float(OS.get_environment("DROPS_FLANCO"))
				if OS.has_environment("DROPS_ARO"): c["aro"] = float(OS.get_environment("DROPS_ARO"))
				c["rebaixo"] = float(r) if r != "max" else CarroVisual.rebaixo_max(Dados.carros[i], c); c["rebaixo_tras"] = c["rebaixo"]
				if OS.has_environment("DROPS_SOM"): c["som"] = OS.get_environment("DROPS_SOM")
				if OS.has_environment("DROPS_COR"): c["cor"] = OS.get_environment("DROPS_COR"); c["desgaste"] = {}; c["estado"] = "novo"
				var cv := CarroVisual.new()
				add_child(cv)
				cv.montar(Dados.carros[i], c, true)
				if OS.has_environment("DROPS_FURA"):      # pneu rosa: conta quanto aparece por cima do arco (atravessou o para-lama)
					var rosa := StandardMaterial3D.new()
					rosa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					rosa.albedo_color = Color(1, 0, 1)
					for q in cv.rodas:
						for g in q.find_children("*", "MeshInstance3D", true, false):
							(g as MeshInstance3D).material_override = rosa
				for k in 4: await get_tree().process_frame
				print(id, " reb ", r, " raio ", cv.raio(), " arcos ", Dados.carros[i].get("arcos"), " rodas ", cv.rodas.map(func(q): return [q.position.y, q.scale.y]))
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				if OS.has_environment("DROPS_FURA"):
					img.convert(Image.FORMAT_RGBA8)
					var pm := img.get_height() / cam.size
					var tot := [0, 0]
					var alto := [0.0, 0.0]
					for f in 2:
						var a = CarroVisual._arcos.get(id, {}).get(f == 0)
						if a == null: continue
						var topo: float = float(a[0]) + cv.raio() - float(Dados.carros[i]["wy"]) - cv.rebaixo_eixo(f == 0)
						var zc: float = float(Dados.carros[i]["axF" if f == 0 else "axR"])
						for px in range(int((-zc - 0.4) * pm + img.get_width() / 2.0), int((-zc + 0.4) * pm + img.get_width() / 2.0)):
							for py in range(0, int(img.get_height() / 2.0 - (topo + 0.02 - 0.72) * pm)):
								if px < 0 or px >= img.get_width() or py < 0 or py >= img.get_height(): continue
								var q := img.get_pixel(px, py)
								if q.r > 0.8 and q.g < 0.3 and q.b > 0.8:
									tot[f] += 1
									alto[f] = maxf(alto[f], (img.get_height() / 2.0 - py) / pm + 0.72 - topo)
					print("FURA %s frente %d px (%.0f cm) tras %d px (%.0f cm)" % [id, tot[0], alto[0] * 100.0, tot[1], alto[1] * 100.0])
				img.save_png(OS.get_environment("DROPS_FOTO") % (id + "_" + r))
				cv.queue_free()
				await get_tree().process_frame
	get_tree().quit()
