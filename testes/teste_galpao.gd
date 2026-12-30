extends "res://scripts/main.gd"
## (30/12) só o galpão do encontro, com carros e a hora do dia do jogo: fotos (DROPS_FOTO=/tmp/x_%s.png). O jogo inteiro não cabe na memória do teste
func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	if OS.has_environment("DROPS_GRAF"):
		Dados.graficos = OS.get_environment("DROPS_GRAF")
	CarroVisual.usar_reflexo(Hora.reflexo(), Hora.forca_reflexo())
	_ambiente()
	mapa = MapaCIC.new()
	mapa.luzes_dos_postes = false
	mapa.sombras_cidade = true
	mapa.raio_carregar = 260.0
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	mapa.alvo = cam
	Graficos.ajustar(ambiente, sol_luz, false)
	add_child(mapa)
	var gx := mapa.xf("hangar")
	cam.global_position = gx * Vector3(6, 3, GALPAO_Z + 14)
	cam.make_current()
	mapa.carregar_perto(cam.global_position)      # o mapa nasceu com a câmera no zero
	_galpao(gx)
	Hora.postes(mapa)
	ambiente.tonemap_exposure = Hora.expo_rua()
	var ids := ["saveirog5", "golg4", "golg5", "jetta", "versa", "opala", "voyage", "chevette"]
	var neon := ["roxo", "azul", "rosa", "ciano", "off", "roxo", "off", "azul"]
	var k := 0
	for i in Dados.carros.size():
		if k >= 7 or not (Dados.carros[i]["id"] in ids):
			continue
		var c: Dictionary = Dados.cfg(i).duplicate()
		c["neon"] = neon[k]
		c["rebaixo"] = 9.0
		c["rebaixo_tras"] = 9.0
		var cv := CarroVisual.new()
		cv.enfeite = k > 0
		add_child(cv)
		cv.montar(Dados.carros[i], c, true)
		var p := gx * Vector3(-9.0 + 6.0 * (k % 4), 0, 21.0 - 9.0 * floorf(k / 4.0))
		cv.global_position = mapa.no_chao(p, 0.05)
		cv.rotation.y = gx.basis.get_euler().y + deg_to_rad(18.0)
		if cv.luzes:
			cv.luzes.farol = true
		k += 1
	if OS.has_environment("DROPS_SONDA"):
		sonda.global_position = gx * Vector3(0, 2, 18)
	var vistas := {"frente": [7, 1.7, GALPAO_Z + 17.0, 0, 3.4, 0], "dentro": [-13, 1.5, 29, 4, 1.0, 10], "fundo": [2, 2.2, 6, 0, 3.0, -30]}
	for i in 14:
		await get_tree().process_frame
	if OS.has_environment("DROPS_SO"):
		vistas = {OS.get_environment("DROPS_SO"): vistas[OS.get_environment("DROPS_SO")]}
	print("blocos ", mapa._carregados.keys())
	for q in vistas:
		var v: Array = vistas[q]
		cam.global_position = gx * Vector3(v[0], v[1], v[2])
		cam.look_at(gx * Vector3(v[3], v[4], v[5]))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % q)
		print("foto ", q, " ", Time.get_ticks_msec())
	get_tree().quit()


func _process(_dt: float) -> void:
	pass


func _physics_process(_dt: float) -> void:
	pass
