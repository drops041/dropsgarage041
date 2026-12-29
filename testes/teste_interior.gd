extends Node3D
## (23/12) câmera do INTERIOR em TODOS os carros, original e todo rebaixado: confere se ela está embaixo do teto e fotografa.
## DROPS_FOTO=/tmp/int_%s.png (sem isso só confere os números)  DROPS_SO=saveirog5,golg5 (opcional)
var cam: Camera3D

func _ready() -> void:
	await get_tree().create_timer(2.5).timeout   # a tela de carregando some
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 35, 0)
	add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.6, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.8
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.fov = 78.0
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	var so := OS.get_environment("DROPS_SO")
	var ruins := 0
	for i in Dados.carros.size():
		Dados.idx = i
		var d: Dictionary = Dados.carro()
		if so != "" and not (str(d["id"]) in so.split(",")):
			continue
		var cfg: Dictionary = Dados.cfg().duplicate(true)
		cfg["desgaste"] = {}
		cfg["amassados"] = []
		cfg["ar"] = true
		cfg["reb"] = 14.0
		cfg["reb_tras"] = 14.0
		var v := CarroVisual.new()
		add_child(v)
		v.montar(d, cfg, true)
		v.atualizar(cfg)
		var p := v.olhos_interior()
		var t := v.teto_em(p.z)
		var cx := v.caixa_lataria()
		var w := v.corpo.global_transform * p
		var teto_w: Vector3 = v.corpo.global_transform * Vector3(0, t, p.z)
		var ok := w.y < teto_w.y - 0.2 and (d.has("teto") or t < cx.end.y + 0.01) and t > cx.position.y + cx.size.y * 0.7
		if not ok:
			ruins += 1
		print("int %-14s teto %.2f caixa %.2f corpo %.2f olho %.2f -> %s" % [d["id"], t, cx.end.y, v.corpo.position.y, w.y, "ok" if ok else "RUIM"])
		if OS.has_environment("DROPS_FOTO"):
			var s := signf(float(d["axF"]) - float(d["axR"]))
			var frente := (v.corpo.global_basis * Vector3(0, 0, s)).normalized()
			for k in [["f", 0.0], ["t", 2.6]]:
				var dir := frente.rotated(Vector3.UP, k[1])
				dir = dir.rotated(dir.cross(Vector3.UP).normalized(), -0.3)
				cam.global_position = w
				cam.look_at(w + dir, Vector3.UP)
				for q in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + k[0]))
		v.queue_free()
		await get_tree().process_frame
	print("interior: ", ruins, " ruins")
	get_tree().quit()
