extends RefCounted
## (30/12) roda e suspensão na oficina, no jogo de verdade: sobe o carro, tira a roda, enche e murcha a bolsa, instala roda nova
## vendo a troca, põe de volta e desce com roda no chão. DROPS_TESTE=roda  DROPS_SO=id  DROPS_FOTO=/tmp/ro/%s.png (--fixed-fps 30)
var m: Node
var n := 0
var cam: Camera3D
var i := 1                       # roda da frente do lado do passageiro/motorista (0 a 3)

func _init(main: Node) -> void:
	m = main

func _foto(nome: String) -> void:
	if OS.has_environment("DROPS_FOTO"):
		m.get_viewport().get_texture().get_image().save_png(OS.get_environment("DROPS_FOTO") % nome)

func _diz(o: String) -> void:
	var of: Oficina = m.oficina
	var h := []
	for k in m.visual.suspensao._cantos:
		h.append(snappedf((k["TOPO"] as Node3D).position.y, 0.001))
	print("ro %4d %-26s acao '%s' fora %s roda visível %s chão %s alto %s topo %s x %s" % [n, o, of._acao, of.fora, m.rodas_vis[i].visible, of._no_chao.map(func(q): return is_instance_valid(q)),
		of.carro_alto, h, snappedf((m.rodas_vis[i].get_child(0) as Node3D).position.x, 0.01)])

func _do_lado(q: int, longe := 0.8) -> void:
	var r: Vector3 = m.rodas_vis[q].global_position
	var fora: Vector3 = m.carro.global_basis.x * signf((m.carro.global_transform.affine_inverse() * r).x)
	m.pessoa.global_position = r + fora * longe
	m.pessoa.global_position.y = m.mapa.drops_ponto(Vector3.ZERO).y + 0.1

func _camera(dist := 1.9, lado := 0.7, alt := 0.15) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 40
		m.add_child(cam)
	var r: Vector3 = m.rodas_vis[i].global_position
	var fora: Vector3 = m.carro.global_basis.x * signf((m.carro.global_transform.affine_inverse() * r).x)
	cam.global_position = r + fora * dist + m.carro.global_basis.z * lado + Vector3.UP * alt
	cam.look_at(r + Vector3.UP * 0.05)
	cam.current = true

func passo() -> void:
	n += 1
	var of: Oficina = m.oficina
	if cam:
		_camera()
		m.pessoa.visible = false
	match n:
		5:
			m.intro = 0.0
			Dados.idx = Dados.indice_de(OS.get_environment("DROPS_SO") if OS.has_environment("DROPS_SO") else "golg5")
			Dados.mudar("ar", true)
			m._criar_carro(m.carro.global_position, m.carro.rotation.y)
		20:
			var c: Vector3 = m.mapa.drops_ponto(Oficina.ELEV)
			var ez: Vector3 = m.mapa.drops_xf.basis * Oficina.ELEV_EIXO
			m.teletransportar(c - ez * (float(m.dados["axF"]) + float(m.dados["axR"])) / 2.0, atan2(ez.x, ez.z))
		60: m.descer()
		130: m.pessoa.global_position = m.mapa.drops_ponto(Oficina.BOTOEIRA + Vector3(0.5, 0.1, 0.3))
		140:
			_diz("no botão")
			of.interagir()
		330:
			_diz("subiu")
			_do_lado(i)
		340:
			_diz("do lado da roda")
			_camera()
		344: _foto("0_com_roda")
		345: of.interagir()
		396: _foto("1_saindo")
		430:
			_diz("tirou")
			m.ar_alvo = 0.0; m.ar_alvo_t = 0.0
		520: _foto("2_alto"); _diz("ar em cima")
		521: m.ar_alvo = 9.0; m.ar_alvo_t = 9.0
		600: _foto("3_meio")
		601: m.ar_alvo = m.AR_MAX; m.ar_alvo_t = m.AR_MAX
		720: _foto("4_no_chao"); _diz("ar no chão")
		721: m.ar_alvo = 6.0; m.ar_alvo_t = 6.0
		800:
			_diz("vai pôr de volta")
			of.interagir()
		900:
			_diz("pôs")
			for a in of.aros_rack.size():
				if of.aros_rack[a][1] == "fiosolto":
					of._pegar(a)
			if of.segurando == "": of._pegar(3)
		910:
			_diz("com roda na mão")
			of.interagir()
		945: _foto("5_troca_a")
		985: _foto("6_troca_b")
		1010: _foto("7_troca_c")
		1080:
			_foto("8_nova"); _diz("instalou")
			of._soltar()
		1090: _do_lado(i)
		1100: of.interagir()
		1200:
			_diz("tirou de novo")
			_camera(3.2, 1.6, 0.6)
			m.pessoa.global_position = m.mapa.drops_ponto(Oficina.BOTOEIRA + Vector3(0.5, 0.1, 0.3))
		1202: _foto("9_no_chao")
		1210: of.interagir()
		1230: _diz("descendo")
		1420:
			_diz("desceu")
			m.get_tree().quit()
