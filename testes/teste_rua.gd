extends Node3D
## (28/12) só o mapa em volta da Drops, com a luz do jogo: fotos da rua (DROPS_FOTO=/tmp/x_%s.png)
var cam: Camera3D
var mapa: MapaCIC
func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	if OS.has_environment("DROPS_GRAF"):
		Dados.graficos = OS.get_environment("DROPS_GRAF")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	Graficos.ceu_real(env)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8a097")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color("c9a58e")
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0009
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("ffb27a")
	sol.light_energy = 1.15
	sol.rotation_degrees = Vector3(-16, -62, 0)
	add_child(sol)
	Graficos.ajustar(env, sol, false)
	sol.shadow_enabled = true
	env.tonemap_exposure = Graficos.EXPO_RUA
	if OS.has_environment("DROPS_SEM_SSIL"):
		env.ssil_enabled = false
	if OS.has_environment("DROPS_SEM_SSAO"):
		env.ssao_enabled = false
	if OS.has_environment("DROPS_SDFGI"):
		env.sdfgi_enabled = true
	mapa = MapaCIC.new()
	mapa.sombras_cidade = true
	mapa.luzes_dos_postes = false
	var bl := OS.get_environment("DROPS_BLOCOS")
	mapa.so_blocos = Array(bl.split(",")) if bl != "" else ["bloco_6_7", "bloco_5_7"]
	mapa.raio_carregar = 300.0
	mapa.camada_fora = Leveza.FORA            # (30f) igual ao jogo
	cam = Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.global_position = Vector3(656, 9, 571)
	mapa.alvo = cam
	add_child(mapa)
	cam.make_current()
	Hora.postes(mapa)
	CarroVisual.usar_reflexo(Hora.reflexo(), Hora.forca_reflexo())
	env.tonemap_exposure = Hora.expo_rua()
	if OS.has_environment("DROPS_CARRO"):      # "id,x,z,giro,neon;..." carro com as luzes do jogo
		for q in OS.get_environment("DROPS_CARRO").split(";"):
			var p := q.split(",")
			for i in Dados.carros.size():
				if Dados.carros[i]["id"] != p[0]:
					continue
				var c: Dictionary = Dados.cfg(i).duplicate()
				c["neon"] = p[4] if p.size() > 4 else "off"
				c["rebaixo"] = 9.0
				c["rebaixo_tras"] = 9.0
				var cv := CarroVisual.new()
				cv.enfeite = p.size() > 5
				add_child(cv)
				cv.montar(Dados.carros[i], c, true)
				cv.global_position = mapa.no_chao(Vector3(float(p[1]), 0, float(p[2])), 0.02)
				cv.rotation.y = deg_to_rad(float(p[3]))
				Hora.movel(cv)
				if cv.luzes:
					cv.luzes.farol = Hora.noite()
				if cv.enfeite:
					cv.luz_do_farol(1.0)
					Hora.farois(cv)
	if OS.has_environment("DROPS_SONDA"):
		var so := ReflectionProbe.new()
		so.size = Vector3(60, 20, 60)
		so.max_distance = 80.0
		so.intensity = 0.9
		so.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(so)
		var ps := OS.get_environment("DROPS_SONDA").split_floats(",")
		so.global_position = mapa.no_chao(Vector3(ps[0], 0, ps[1]), 1.5)
	if OS.has_environment("DROPS_LOJA"):      # o prédio do Drafael, sem os carros
		var cc: Concessionaria = load("res://testes/loja_vazia.gd").new()
		cc.m = self
		add_child(cc)
		for a in cc._andar:
			a.visible = true
	_fotos()

func _fotos() -> void:
	var vistas := {"oeste": [704, 571.5, 610, 572.5, 1.75], "leste": [612, 573.5, 700, 571, 1.75], "norte": [664, 575, 652, 562, 1.7], "sul": [690, 567.5, 678, 579, 1.7],
		"drops": [668, 569, 655, 578, 1.8], "alto": [716, 580, 650, 566, 9.0]}
	if OS.has_environment("DROPS_VISTAS"):
		vistas = JSON.parse_string(OS.get_environment("DROPS_VISTAS"))
	if OS.has_environment("DROPS_CARROS"):
		for nome in mapa.ruas_reais:
			for q in mapa.ruas_reais[nome].get("carros", []):
				var zz := OS.get_environment("DROPS_CARROS").split(",")      # "z0,z1": só os carros desse pedaço (memória)
				if zz.size() < 2 or (nome == "cid" and float(q[3]) > float(zz[0]) and float(q[3]) < float(zz[1])):
					RuaReal.carro(self, q)
	for i in 12:
		await get_tree().process_frame
	for n in find_children("*", "VoxelGI", true, false) + find_children("*", "ReflectionProbe", true, false):
		print("luz: ", n.get_class(), " ", n.global_position, " ", n.size)
		if OS.has_environment("DROPS_SEM_" + n.get_class().to_upper()):
			n.visible = false
	for k in vistas:
		var v: Array = vistas[k]
		var h: float = v[4]
		var p := mapa.no_chao(Vector3(v[0], 0, v[1]), h)
		cam.global_position = p
		var q := mapa.no_chao(Vector3(v[2], 0, v[3]), float(v[5]) if v.size() > 5 else 1.9)
		cam.look_at(q)
		for i in int(OS.get_environment("DROPS_QUADROS")) if OS.has_environment("DROPS_QUADROS") else 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO").replace("%s", k))
		print("foto ", k, " ", Time.get_ticks_msec(), " tri ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
