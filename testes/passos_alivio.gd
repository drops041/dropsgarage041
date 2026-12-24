extends RefCounted
## (24/12) prova de que ficou mais leve sem mudar a imagem: tira foto de vários lugares pra comparar com o jogo SEM as
## mudanças (DROPS_SEM_ALIVIO=1). DROPS_TESTE=alivio  DROPS_FOTO=/tmp/al/%s.png   (tempo parado, pra ninguém se mexer)
var m: Node
var t := 0
var lista: Array = []
var k := -1
var _t0 := 0


func _init(main: Node) -> void:
	m = main
	if OS.has_environment("DROPS_RAIO"):
		m.mapa.raio_carregar = float(OS.get_environment("DROPS_RAIO"))
		m.mapa.raio_descarregar = m.mapa.raio_carregar + 150.0
		m.mapa.distancia_construcoes = m.mapa.raio_carregar + 50.0
	seed(7)
	var o: Transform3D = m.oficina.xf
	var b: Transform3D = m.barracao.xf
	var c: Transform3D = m.concessionaria.xf if m.concessionaria else o
	lista = [["salao", o, Vector3(2.5, 1.7, 14.2), Vector3(4.0, 1.4, 26.0)], ["salao_rua", o, Vector3(2.5, 1.7, 26.0), Vector3(2.4, 1.4, 0.0)],
		["corredor", o, Vector3(1.4, 1.7, 12.5), Vector3(1.4, 1.2, 0.0)], ["cima", o, Vector3(1.4, 6.6, 15.2), Vector3(1.0, 5.6, 28.0)], ["cima_janela", o, Vector3(2.6, 6.5, 26.6), Vector3(3.0, 5.6, 14.0)],
		["cima_vao", o, Vector3(3.6, 6.6, 21.6), Vector3(5.9, 1.0, 17.0)], ["portao", o, Vector3(2.5, 1.8, -8.0), Vector3(2.5, 1.5, 10.0)], ["portao_lado", o, Vector3(9.0, 1.8, -7.0), Vector3(0.5, 1.5, 12.0)],
		["rua_a", o, Vector3(2.0, 2.2, -6.0), Vector3(80.0, 1.0, -7.0)], ["rua_b", o, Vector3(2.0, 2.2, -6.0), Vector3(-80.0, 1.0, -7.0)], ["alto", o, Vector3(20.0, 16.0, -24.0), Vector3(0.0, 2.0, 14.0)], ["fundo", o, Vector3(4.0, 5.0, 46.0), Vector3(0.0, 4.0, 10.0)],
		["barracao", b, Vector3(0, 1.8, 9.0), Vector3(0, 1.6, -14.0)], ["barracao_lado", b, Vector3(12.0, 1.8, 7.0), Vector3(-3.0, 1.2, -12.0)], ["barracao_dentro", b, Vector3(0, 1.8, -26.0), Vector3(0, 1.4, 4.0)],
		["loja", c, Vector3(0, 1.8, 14.0), Vector3(0, 2.4, -6.0)], ["loja_dentro", c, Vector3(4.0, 1.8, -12.0), Vector3(-2.0, 1.4, 6.0)], ["loja_lado", c, Vector3(26.0, 3.0, 10.0), Vector3(0, 3.0, -6.0)]]
	if OS.has_environment("DROPS_SO"):
		var tudo := lista                                 # na ordem pedida (o primeiro lugar aquece: repetir ele no fim)
		lista = []
		for q in OS.get_environment("DROPS_SO").split(","):
			for e in tudo:
				if e[0] == q:
					lista.append([q if lista.all(func(z): return z[0] != q) else q + "_2"] + e.slice(1))


func passo() -> void:
	t += 1
	if t == 30:
		m.intro = 0.0
		m.hud.visible = false
	m.get_viewport().disable_3d = t < 895
	if t == 890:
		Engine.time_scale = 0.0
	if t < 900:
		return
	var ab := OS.has_environment("DROPS_AB")            # no mesmo lugar: com e sem as paredes tapando
	var f := (t - 900) % (6 if ab else 3)
	if ab:
		m.get_viewport().use_occlusion_culling = f < 3
	if f == 0:
		k += 1
		if k >= lista.size():
			m.get_tree().quit()
			return
		var e: Array = lista[k]
		m.cam_teste = Transform3D(Basis(), e[1] * e[2]).looking_at(e[1] * e[3], Vector3.UP)
		m.usar_cam_teste = true
		_t0 = Time.get_ticks_msec()
	elif f in [2, 5]:
		m.get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % (str(lista[k][0]) + ("_sem" if f == 5 else "")))
		print("al %-16s desenhos %5d  triangulos %6.2f M  (%d ms por quadro aqui)" % [lista[k][0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, (Time.get_ticks_msec() - _t0) / 2])
