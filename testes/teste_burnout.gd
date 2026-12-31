extends Node3D
## (31/12) foto do burnout: carro parado queimando pneu na rua da Drops. DROPS_BO=/tmp/x/%s.png DROPS_SO=saveirog5,chevette DROPS_HORA=molhada|noite|tarde

const DT := 1.0 / 12.0            # rodar com --fixed-fps 12

func _ready() -> void:
	get_window().size = Vector2i(1360, 768)
	Dados.graficos = "alto"
	if OS.has_environment("DROPS_HORA"): Dados.hora = OS.get_environment("DROPS_HORA")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	Graficos.ceu_real(env)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8a097")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_density = 0.0009
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-16, -62, 0)
	add_child(sol)
	Graficos.ajustar(env, sol, false)
	var mapa := MapaCIC.new()
	mapa.luzes_dos_postes = false
	mapa.so_blocos = ["bloco_6_7", "bloco_5_7"]
	mapa.raio_carregar = 300.0
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.global_position = Vector3(656, 9, 571)
	mapa.alvo = cam
	add_child(mapa)
	cam.make_current()
	Hora.postes(mapa)
	CarroVisual.usar_reflexo(Hora.reflexo(), Hora.forca_reflexo())
	env.tonemap_exposure = Hora.expo_rua()
	var ids := OS.get_environment("DROPS_SO").split(",") if OS.has_environment("DROPS_SO") else PackedStringArray(["saveirog5"])
	for id in ids:
		await _um(id, mapa, cam)
	get_tree().quit()

func _um(id: String, mapa: Node3D, cam: Camera3D) -> void:
	var i := Dados.indice_de(id)
	var f: Node = preload("res://testes/falso_burnout.gd").new()
	add_child(f)
	f.mapa = mapa
	f.dados = Dados.carros[i]
	var c: Dictionary = Dados.cfg(i).duplicate()
	c["amassados"] = []
	c["desgaste"] = {}
	f.AR_MAX = CarroVisual.rebaixo_max(f.dados)
	f.rebaixo = minf(8.0 if id == "saveirog5" else 12.0, f.AR_MAX)
	f.rebaixo_t = f.rebaixo
	c["rebaixo"] = f.rebaixo
	c["rebaixo_tras"] = f.rebaixo
	f.carro = VehicleBody3D.new()
	f.carro.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	f.carro.freeze = true
	add_child(f.carro)
	f.corpo_vis = f.carro
	var cv := CarroVisual.new()
	f.visual = cv
	f.carro.add_child(cv)
	cv.montar(f.dados, c, true)
	Hora.movel(cv)
	if cv.luzes: cv.luzes.farol = true
	cv.luz_do_farol(1.0)
	f._susp["y"] = [cv.raio(), cv.raio(), cv.raio(), cv.raio()]
	var bo: Node3D = load("res://scripts/burnout.gd").new()
	add_child(bo)
	bo.iniciar(f)
	bo.tracao = MotorDados.tracao(f.dados)
	bo._carro = f.carro
	bo._mat.set_shader_parameter("forte", 1.3 if bo.tracao == "D" else 0.9)
	bo.set_physics_process(false)
	bo._aquece = 0
	var base: Vector3 = mapa.no_chao(Vector3(690, 0, 571.6), 0.0)
	var yaw := -PI / 2.0
	var zp := float(f.dados["axF"]) if bo.tracao == "T" else float(f.dados["axR"])
	f.carro.global_position = base
	f.carro.rotation.y = yaw
	var piv: Vector3 = f.carro.to_global(Vector3(0, 0, zp))
	var fotos := {12: "comeco", 44: "tras", 46: "lado", 48: "frente", 50: "perto", 74: "zerinho", 88: "cima", 94: "marcas"}
	if OS.has_environment("DROPS_QUAIS"):
		for k in fotos.keys():
			if not fotos[k] in OS.get_environment("DROPS_QUAIS").split(","): fotos.erase(k)
	if OS.has_environment("DROPS_DRIFT"):
		await _drift(f, bo, mapa, cam, id)
		fotos.clear()
	for q in (0 if fotos.is_empty() else fotos.keys().max() + 1):
		if q > 51 and q <= 88: yaw += 2.0 * DT                    # zerinho
		f.carro.rotation.y = yaw
		f.carro.global_position += piv - f.carro.to_global(Vector3(0, 0, zp))
		bo.forca = minf(1.0, q / 6.0)
		if q > 88:
			bo.forca = 0.0
			for p in bo._fum: p.visible = false
		bo.efeitos(DT)
		var o: Vector3 = f.carro.global_position
		var alvo := o + Vector3(0, 0.75, 0)
		if q <= 44: cam.global_position = o + Vector3(6.6, 2.3, 0.4)
		elif q <= 46: cam.global_position = o + Vector3(1.2, 1.2, 5.6)
		elif q <= 48: cam.global_position = o + Vector3(-5.0, 1.1, 2.9)
		elif q <= 51:
			alvo = f.carro.to_global(Vector3(0.8, 0.3, float(f.dados["axR"] if bo.tracao != "D" else f.dados["axF"])))
			cam.global_position = alvo + Vector3(0.3, 0.5, 2.5)
		elif q <= 74: cam.global_position = piv + Vector3(7.0, 3.0, 3.6); alvo = piv + Vector3(0, 0.6, 0)
		else: cam.global_position = piv + Vector3(3.0, 8.5, 3.0); alvo = piv
		cam.look_at(alvo)
		get_viewport().scaling_3d_scale = 1.0 if fotos.has(q) else 0.25
		await get_tree().process_frame
		if fotos.has(q):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_BO") % (id + "_" + fotos[q]))
			print("foto ", id, " ", fotos[q])
	f.carro.queue_free(); f.queue_free(); bo.queue_free()
	await get_tree().process_frame


## (31c) de lado na rua, no freio de mão. DROPS_DRIFT=1, com --fixed-fps 30
func _drift(f: Node, bo: Node3D, mapa: Node3D, cam: Camera3D, id: String) -> void:
	var fotos := {43: "drift_tras", 44: "drift_lado", 45: "drift_cima"}
	var x := 712.0
	for q in 46:
		if q < 44: x -= 13.0 / 30.0
		var ang := 0.75 * smoothstep(0.0, 15.0, q)
		f.carro.global_position = mapa.no_chao(Vector3(x, 0, 571.6 - 0.9 * sin(q * 0.06)), 0.0)
		f.carro.rotation.y = -PI / 2.0 + ang
		bo.desliza = minf(1.0, q / 10.0)
		bo.efeitos(1.0 / 30.0)
		var o: Vector3 = f.carro.global_position
		if q <= 43: cam.global_position = o + Vector3(6.2, 2.2, 0.6); cam.look_at(o + Vector3(0, 0.75, 0))
		elif q == 44: cam.global_position = o + Vector3(5.0, 1.0, 3.4); cam.look_at(o + Vector3(1.0, 0.6, 0))
		else: cam.global_position = o + Vector3(9.0, 9.0, 3.0); cam.look_at(o + Vector3(4.0, 0, 0))
		get_viewport().scaling_3d_scale = 1.0 if fotos.has(q) else 0.25
		await get_tree().process_frame
		if fotos.has(q):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_BO") % (id + "_" + fotos[q]))
			print("foto ", id, " ", fotos[q])
