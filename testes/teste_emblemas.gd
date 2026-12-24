extends Node3D
## (23/12) caça-emblema: fotos de perto da frente, traseira, laterais e painel de todos os carros.
## DROPS_FOTO=/tmp/emb_%s.png  DROPS_SO=golfgti,jetta (opcional)  DROPS_VISTA=F,T,E1,E2,D1,D2,V (opcional)
func _ready() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 0.7
	add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.62, 0.65)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.9
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	await get_tree().create_timer(2.5).timeout
	var so := OS.get_environment("DROPS_SO")
	var quais := OS.get_environment("DROPS_VISTA").split(",") if OS.has_environment("DROPS_VISTA") else PackedStringArray(["F", "T", "E1", "E2", "D1", "D2", "V"])
	for i in Dados.carros.size():
		Dados.idx = i
		var d: Dictionary = Dados.carro()
		if so != "" and not (str(d["id"]) in so.split(",")):
			continue
		var cfg: Dictionary = Dados.cfg().duplicate(true)
		cfg["desgaste"] = {}
		cfg["amassados"] = []
		cfg["som"] = "off"
		cfg["neon"] = "off"
		cfg["cor"] = "#7d8794"
		cfg["acabamento"] = "fosco"
		var v := CarroVisual.new()
		add_child(v)
		v.montar(d, cfg, true)
		v.atualizar(cfg)
		v.corpo.transform = Transform3D()
		var cx := v.caixa_lataria()
		var s := signf(float(d["axF"]) - float(d["axR"]))
		var zf := cx.end.z if s > 0 else cx.position.z
		var zt := cx.position.z if s > 0 else cx.end.z
		var w := float(d["W"]) / 2.0
		var zm := (zf + zt) / 2.0
		var ol := v.olhos_interior()
		var q := absf(zf - zt) / 4.0
		var vs := {"F": [Vector3(0, 0.85, zf + s * 1.6), Vector3(0, 0.6, zf), 40.0], "T": [Vector3(0, 1.15, zt - s * 1.7), Vector3(0, 0.75, zt), 42.0],
			"E1": [Vector3(s * (w + 1.7), 0.75, zm + s * q), Vector3(0, 0.6, zm + s * q), 42.0], "E2": [Vector3(s * (w + 1.7), 0.75, zm - s * q), Vector3(0, 0.6, zm - s * q), 42.0],
			"D1": [Vector3(-s * (w + 1.7), 0.75, zm + s * q), Vector3(0, 0.6, zm + s * q), 42.0], "D2": [Vector3(-s * (w + 1.7), 0.75, zm - s * q), Vector3(0, 0.6, zm - s * q), 42.0],
			"V": [ol + Vector3(0, 0, s * 0.25), ol + Vector3(0, -0.42, s * 1.25), 70.0]}
		for k in quais:
			cam.fov = vs[k][2]
			cam.global_position = vs[k][0]
			cam.look_at(vs[k][1], Vector3.UP)
			for qd in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(d["id"]) + "_" + k))
		v.queue_free()
		await get_tree().process_frame
	get_tree().quit()
