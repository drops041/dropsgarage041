extends RefCounted
## (30/12) botões SOM e CÂMERA e a primeira pessoa dirigindo: liga, troca de carro, desce, foto, volta. DROPS_TESTE=dentro
var m: Node
var n := 0
var ruim := 0

func _init(main: Node) -> void:
	m = main

func _ok(o: String, sim: bool, mais := "") -> void:
	if not sim: ruim += 1
	print("de %s %s %s" % ["ok  " if sim else "RUIM", o, mais])

func _escondidos() -> int:
	return m.dentro._vidros.size()

func passo() -> void:
	n += 1
	var c: Transform3D = m.visual.corpo.global_transform
	var local: Vector3 = c.affine_inverse() * m.cam.global_position
	match n:
		5: m.intro = 0.0
		40:
			_ok("começa de fora", not m.dentro.ligada and m.cam.global_position.distance_to(m.carro.global_position) > 1.8, str(m.cam.global_position.distance_to(m.carro.global_position)))      # dentro da oficina a parede puxa a câmera
			m.botoes["camera"].pressed.emit()
			_ok("CÂMERA abre o painel", m.painel_cam.visible and not m.painel_som.visible)
			m.botoes["musica"].pressed.emit()
			_ok("SOM abre e fecha o outro", m.painel_som.visible and not m.painel_cam.visible, str(m.painel_som.size))
			var t: Rect2 = m.painel_som.get_global_rect()
			_ok("não cobre GARAGEM", not t.intersects(m.botoes["garagem"].get_global_rect()))
			m.botoes["camera"].pressed.emit()
			var r: Rect2 = m.painel_cam.get_global_rect()
			_ok("câmera não cobre os botões da direita", not ["garagem", "carro", "descer"].any(func(k): return r.intersects(m.botoes[k].get_global_rect())), str(r))
			m.painel_cam._modos[true].pressed.emit()
			m.botoes["camera"].pressed.emit()
			_ok("fecha clicando de novo", not m.painel_cam.visible)
		60:
			_ok("dentro ligou", m.dentro.ligada and m.primeira_pessoa, str(local.snapped(Vector3.ONE * 0.01)))
			_ok("olho dentro da cabine", absf(local.x) < 0.7 and local.y > 0.5 and local.y < 1.6 and absf(local.z) < 1.2)
			_ok("olhando pra frente", (-m.cam.global_basis.z).dot(c.basis.z) > 0.9)
			_ok("vidro sumiu", _escondidos() > 0, str(_escondidos()))
			Dados.idx = Dados.indice_de("uno")
			m._criar_carro(m.carro.global_position, m.carro.rotation.y)
		100:
			_ok("trocou de carro e continua dentro", m.dentro.ligada and _escondidos() > 0, "%s %d" % [str(local.snapped(Vector3.ONE * 0.01)), _escondidos()])
			_ok("cabeça sumiu", m.dentro._sk != null and m.dentro._sk.get_bone_pose_scale(m.dentro._cab).x < 0.01)
			m.entrar_foto()
		120:
			_ok("modo foto mostra o vidro", not m.dentro.ligada)
			m.sair_foto()
		140:
			_ok("voltou pra dentro", m.dentro.ligada)
			m.descer()
		150: _ok("saindo do carro: câmera de fora", not m.dentro.ligada)
		420:
			_ok("a pé em primeira pessoa", m.pe and m._em_1p)
			m.mudar_camera(false)
		440:
			_ok("a pé normal", not m._em_1p)
			m.entrar_carro_ja()
		470:
			_ok("dirigindo de fora", not m.dentro.ligada and absf(m.cam.fov - 62.0) < 0.1)
			for q in ["musica", "efeitos", "motor"]: Dados.mudar_volume_de(q, 0.5)
			var v := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("VolMotor"))
			_ok("volume do motor", absf(v - linear_to_db(0.625)) < 0.1 and AudioServer.get_bus_send(AudioServer.get_bus_index("Motor")) == &"VolMotor", str(v))
			_ok("raspada no canal dos efeitos", m.faisca._metal.bus == &"Efeitos" and m.som_raspa.bus == &"Efeitos" and m.som_pneu.bus == &"Efeitos")
			print("de FIM ruins ", ruim)
			m.get_tree().quit()
